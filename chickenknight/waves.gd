extends Node2D
const Items:=preload("res://blessings.gd")

const E:=preload("res://event_catalog.gd")
var pickups:=preload("res://wave_pickups.gd").new()
var events:=preload("res://stage_events.gd").new()

func _ready() -> void:
	Mob.prepare_sprites()
	add_child(events)
	add_child(twin_event)

const origin:=Vector2.ZERO
const Shrine:=preload("res://wave_statue.gd")
const STATUE_NAMES:=["Crow Soldier","Swarm","Magnet"]
var shrines:={}
var banner_title:=""
var dev_slot:=-1
const Chest := preload("res://blessing_chest.gd")
const Soldier := preload("res://crow_soldier.gd")
const Mob := preload("res://wave_mob.gd")
const Ground := preload("res://floor_metric.gd")
const PACKS := [[10,3,1],[14,4,2],[18,6,3],[54,10,5],[24,8,4]]
const ARROW_RADIUS := 7.0
var active := false
var mage_summons:=false
var move_rate:=1.0
var twin_event:=preload("res://stage_events.gd").new()
var elite_count:=0
var clock := 0.0
var minute := 0
const SWARM_MINUTE:=3
const BANNER_TIME:=2.1
var banner_age:=BANNER_TIME
const JOIN_RADIUS:=112.0
const JOIN_STEP:=0.08
var join_timer:=0.0
var join_pending:=false
var beads: Array[Dictionary]=[]
var xp := 0
var level := 1
const PROTECTION:=0.62
var immunity := 0.0
var debug_visible := false
var chase_target:=Vector2.ZERO
var attack_speed:=1.0
var soldiers: Array[Soldier] = []
var run_seed := 0
var layouts := {}
var defeated := {}
var loot := {}
const Orb:=preload("res://dark_orb.gd")
const ORB_CHANCE:=0.65
const ORB_USES:=10
const ORB_COST:=5
var orb_charges:={}
var orb_sites:={}
var orb:Orb
var near_orb:=false
var chests: Array[Chest] = []
var nearby_chest: Chest
var nearby: Soldier
var mobs: Array[Mob] = []
var fallen: Array[Mob] = []
var arrows: Array[Dictionary] = []
@onready var court := get_parent()
@onready var player := $"../Player"

func _process(_delta: float) -> void:
	if active and debug_visible!=court.get_node("Owl").show_danger():
		debug_visible=court.get_node("Owl").show_danger()
		for mob in mobs+soldiers:
			mob.queue_redraw()
		queue_redraw()


func new_run(requested_seed: int = -1) -> void:
	var source:=RandomNumberGenerator.new()
	source.randomize()
	run_seed = source.randi() if requested_seed<0 else requested_seed
	court.plan_bosses()
	seed(run_seed)
	pickups.rng.seed=hash([run_seed,"wave pickups"])
	court.house.new_run(run_seed)
	events.spent.clear()
	twin_event.spent.clear()
	layouts.clear()
	shrines.clear()
	dev_slot=-1
	defeated.clear()
	loot.clear()
	orb_sites.clear()
	orb_charges.clear()
	level = 1
	xp = 0


func wave_title(mark: int) -> String:
	if mark==SWARM_MINUTE:
		return "Swarm"
	return "Wave %d" % (mark if mark>SWARM_MINUTE else mark+1)


func needed() -> int:
	return roundi(60*pow(1.32,level-1))

func reset(keep_statues := false) -> void:
	events.reset()
	twin_event.reset()
	elite_count=0
	pickups.reset()
	if not keep_statues:
		_clear_orb()
		nearby=null
		nearby_chest=null
		for chest in chests:
			chest.hide()
			chest.queue_free()
		chests.clear()
		for soldier in soldiers:
			soldier.hide()
			soldier.queue_free()
		soldiers.clear()
	active=false
	_clear_mobs()
	beads.clear()
	join_timer=0
	banner_age=BANNER_TIME
	clock=0
	minute=0

func _clear_mobs() -> void:
	mage_summons=false
	for mob in mobs+fallen:
		mob.hide()
		mob.queue_free()
	mobs.clear()
	indexed_mobs.clear()
	cells.clear()
	indexed_count=-1
	fallen.clear()
	arrows.clear()
	immunity=0
	player.modulate=Color.WHITE
	hide()
	queue_redraw()

# Each group joins any survivors without restarting the wave clock or loot.
func raise_mages_guard(at:Vector2) -> void:
	if active:return
	mage_summons=true
	show()
	var away:float=((at-player.position)/Ground.SCALE).angle()
	var heading:=away+randf_range(-0.32,0.32)
	for i in 3:
		var mob:=Mob.new()
		var dir:=Vector2.from_angle(heading+TAU*i/3)
		mob.setup(randi_range(0,2),court.constrain(at+dir*Ground.SCALE*165))
		mob.scale_for(1,0)
		mob.max_hp*=4.0
		mob.hp=mob.max_hp
		mob.raised=true
		mob.seen=true
		mob.facing=-1 if player.position.x<mob.position.x else 1
		mobs.append(mob)
		add_child(mob)
	indexed_count=-1

func dismiss_mages_guard() -> void:
	if mage_summons:_clear_mobs()

func _plan_events():
	events.begin()
	if not court.heat.has(court.heat.EVENTS) or court.descent.enabled or events.spent.has(court.stage):return
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([run_seed,court.stage,"heat events"])
	if events.plan.x<0:
		events.plan=Vector2i(rng.randi_range(0,E.NAMES.size()-1),75 if clock<=75 else 247)
	if events.plan.y<clock:return
	# The second challenge uses independent hazards with no shared altar, loot or enemy ownership.
	var choices:=[E.ARROWS,E.PLAGUE,E.STAMPEDE,E.JUDGMENT]
	choices.erase(events.plan.x)
	twin_event.plan=Vector2i(choices[rng.randi_range(0,choices.size()-1)],events.plan.y)

func begin(start_time:=0.0) -> void:
	clock=start_time
	active=true
	show()
	player.z_index=3
	_place_statues()
	_place_specials()
	_place_chests()
	_place_orb()
	court.house.place(false)
	_plan_events()
	spawn_pack(floori(clock/60))


# Use the same spaced layout on retries, with one find close to spawn.
func _points(kind: String, count: int, spacing: float, near: float) -> PackedVector2Array:
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([run_seed,court.stage,kind])
	var points:=PackedVector2Array()
	var limit: float=court.arena_limit-2
	for i in count:
		for attempt in 120:
			var point: Vector2=court.FLOOR*Vector2(rng.randf_range(-limit,limit),rng.randf_range(-limit,limit))
			if i==0:
				point=player.position+Vector2.from_angle(rng.randf()*TAU)*Ground.SCALE*near
			if Ground.distance(point,player.position)<195:
				continue
			var clear:=true
			for other in points:
				if Ground.distance(point,other)<spacing:
					clear=false
					break
			for soldier in soldiers:
				if Ground.distance(point,soldier.position)<210:
					clear=false
			if clear:
				points.append(point.round())
				break
	return points

func _place_statues() -> void:
	if not layouts.has(court.stage):
		layouts[court.stage]=_points("statues",9,640,275)
	for i in layouts[court.stage].size():
		if defeated.has(Vector2i(court.stage,i)):
			continue
		var soldier:=Soldier.new()
		soldier.slot=i
		soldier.title="Crow Soldier "+["I","II","III","IV","V","VI","VII","VIII","IX"][i]
		soldier.position=layouts[court.stage][i]
		soldiers.append(soldier)
		add_child(soldier)

func _place_specials() -> void:
	if not shrines.has(court.stage):
		shrines[court.stage]=_points("shrines",10,380,410)
	for i in shrines[court.stage].size():
		if not defeated.has(Vector2i(court.stage,9+i)):
			_add_statue(1+i%2,shrines[court.stage][i],9+i)

func _add_statue(kind: int,at: Vector2,slot: int) -> Soldier:
	var statue: Soldier=Soldier.new() if kind==0 else Shrine.new()
	statue.kind=kind
	statue.slot=slot
	statue.title=STATUE_NAMES[kind]
	statue.position=at
	soldiers.append(statue)
	add_child(statue)
	statue.scale_for(court.stage,minute)
	return statue

func dev_statue(kind: int) -> void:
	if kind<0 or kind>=STATUE_NAMES.size():return
	if not active or not court.get_node("Owl").dev_mode or get_tree().paused or court.get_node("Route").intro:
		return
	for i in 128:
		var at: Vector2=player.position+Vector2.from_angle(i*2.4)*Ground.SCALE*(75+floori(i/16.0)*85)
		if Ground.distance(at,court.constrain(at))>1 or Ground.distance(at,court.house.machine)<110:continue
		var free:=true
		for chest in chests:
			if Ground.distance(at,chest.position)<100:free=false
		for statue in soldiers:
			if Ground.distance(at,statue.position)<150:free=false
		if free:
			_add_statue(kind,at,dev_slot)
			dev_slot-=1
			return

func _place_chests() -> void:
	if not loot.has(court.stage):
		var spots: Array[Dictionary]=[]
		var tiers:Array[int]=[]
		for i in Items.TRASH_COUNT:tiers.append(Items.TRASH_CHEST)
		var pools:Array=player.evolutions.drop_pools()
		for tier in Items.CHEST_COUNTS.size():
			# Never charge a premium for an unavailable reward.
			for i in Items.CHEST_COUNTS[tier]:
				tiers.append(Items.Tier.COMMON if pools[tier].is_empty() else tier)
		var rng:=RandomNumberGenerator.new()
		rng.seed=hash([run_seed,court.stage,"chest tiers"])
		for point in _points("chests",Items.CHESTS_PER_STAGE,300,315):
			var tier:int=tiers.pop_at(rng.randi_range(0,tiers.size()-1))
			spots.append({"point":point,"opened":false,"tier":tier})
		loot[court.stage]=spots
	for spot in loot[court.stage]:
		var chest:=Chest.new()
		chest.position=spot.point
		chest.tier=spot.tier
		chest.opened=spot.opened
		chests.append(chest)
		add_child(chest)


func _place_orb() -> void:
	var stage:int=court.stage
	if not orb_sites.has(stage):
		var rng:=RandomNumberGenerator.new()
		rng.seed=hash([run_seed,stage,"dark orb"])
		orb_sites[stage]=null
		if rng.randf()<ORB_CHANCE:
			for point in _points("orb sites",12,240,720):
				if chests.any(func(chest):return Ground.distance(point,chest.position)<160):continue
				orb_sites[stage]=point
				break
	if orb_sites[stage]!=null and not orb:
		if not orb_charges.has(stage):orb_charges[stage]=ORB_USES
		orb=Orb.new()
		orb.position=orb_sites[stage]
		add_child(orb)

func _clear_orb() -> void:
	if orb:
		orb.hide()
		orb.queue_free()
		orb=null
	near_orb=false

func orb_remaining() -> int:
	return orb_charges.get(court.stage,0)

func corrupt(i:int) -> bool:
	if not orb_in_reach() or orb_remaining()<=0 or player.health<ORB_COST or court.gauntlet:return false
	if i<0 or i>=Items.CURSE_SOURCES.size():return false
	if not player.evolutions.enabled(Items.CURSE_IDS[i]):return false
	var source:int=Items.CURSE_SOURCES[i]
	var count:int=player.orb_available(source)
	if count<=0:return false
	# Direct HP payment bypasses shields and defense, just like the sacrifice altar.
	player.sacrifice(ORB_COST)
	player.convert_stack(source,count)
	player.evolutions.discover("items",str(Items.CURSE_IDS[i]))
	orb_charges[court.stage]=orb_remaining()-1
	if orb_remaining()==0:
		orb_sites[court.stage]=null
		_clear_orb()
	return true

func orb_in_reach() -> bool:
	return active and orb!=null and not court.get_node("Route").intro and player.health>0 and Ground.distance(player.position,orb.position)<=72

func chest_in_reach() -> Chest:
	if active and not court.get_node("Route").intro and player.health>0:
		for chest in chests:
			if not chest.opened and Ground.distance(player.position,chest.position)<=60:
				return chest
	return null


func interact() -> bool:
	if not active or player.stun_left>0 or player.has_dodge_iframes():
		return false
	if events.near_altar():
		events.sacrifice()
		return true
	if orb_in_reach():
		court.get_node("HUD/Bars/Corruption").open()
		return true
	var chest:=chest_in_reach()
	if not chest:
		return summon()
	var pools:Array=player.evolutions.drop_pools(player)
	if not pools.slice(0,5).any(func(pool):return not pool.is_empty()):return true
	var offered:=chest.offer_tier(pools)
	var price:=chest.cost(offered)
	if court.house.silver<price:return true
	court.house.silver-=price
	player.records.add("Chests opened")
	chest.opened=true
	chest.queue_redraw()
	if not chest in events.rain:loot[court.stage][chests.find(chest)].opened=true
	nearby_chest=null
	court.get_node("Route").offer_gifts(false,true,false,"",offered)
	court.get_node("HUD/Bars").queue_redraw()
	return true


func statue_in_reach() -> Soldier:
	if active and not court.get_node("Route").intro and player.health>0:
		for soldier in soldiers:
			if soldier.state==Soldier.State.STATUE and Ground.distance(player.position,soldier.position)<=94:
				return soldier
	return null


func summon() -> bool:
	var soldier:=statue_in_reach()
	if not soldier:
		return false
	soldier.activate()
	nearby=null
	court.get_node("HUD/Bars").queue_redraw()
	return true

func skip(mark: int) -> void:
	if not active or court.get_node("Route").intro or not court.get_node("Owl").dev_mode or get_tree().paused:
		return
	reset(mark<5)
	clock=mark*60
	if mark==5:
		court.patrons.shrines.clear()
		court.summon_boss_priest()
	else:
		active=true
		show()
		_plan_events()
		spawn_pack(mark)
		court.patrons.spawn_shrine(mark)

func spawn_pack(mark: int) -> void:
	minute=mark
	banner_title=wave_title(mark)
	banner_age=0
	for soldier in soldiers:
		soldier.scale_for(court.stage,minute)
	for mob in mobs:
		mob.scale_for(court.stage,minute)
	_spawn_mobs(mark)

func summon_swarm() -> void:
	banner_title="Swarm"
	banner_age=0
	_spawn_mobs(SWARM_MINUTE)

func magnetize() -> void:
	for bead in beads:
		if bead.speed>0 or _fresh_xp(bead):
			bead.speed=maxf(600,bead.speed)

# A temporary grid tracks only spawn exclusions. Its cell is at least as
# wide as the largest radius, so a candidate can touch just nine cells.
const SPAWN_CELL:=Vector2(96,48)

func _reserve(grid:Dictionary,at:Vector2,radius:float):
	var cell:=Vector2i((at/SPAWN_CELL).floor())
	if not grid.has(cell):grid[cell]=[]
	grid[cell].append(Vector3(at.x,at.y,radius))

func _blocked_spawn(grid:Dictionary,point:Vector2)->bool:
	var cell:=Vector2i((point/SPAWN_CELL).floor())
	for x in range(cell.x-1,cell.x+2):
		for y in range(cell.y-1,cell.y+2):
			var group=grid.get(Vector2i(x,y))
			if group==null:continue
			for obstacle:Vector3 in group:
				if Ground.distance(Vector2(obstacle.x,obstacle.y),point)<obstacle.z:return true
	return false

func _spawn_mobs(mark: int) -> void:
	var reserved:={}
	_reserve(reserved,court.house.machine,95)
	if orb:_reserve(reserved,orb.position,90)
	for chest in chests:_reserve(reserved,chest.position,64)
	for soldier in soldiers:_reserve(reserved,soldier.position,84)
	for m in mobs:_reserve(reserved,m.position,45)
	var grid: Transform2D=court.FLOOR
	var limit: float=court.arena_limit-0.5
	for kind in 3:
		var count: int=PACKS[mark][kind]
		if count>0:
			count+=(court.stage-1)*[3,1,0][kind]
		count*=4
		for i in count:
			var point:=Vector2.ZERO
			for attempt in 20:
				if i<count/2:
					point=court.constrain(player.position+Vector2.from_angle(randf()*TAU)*randf_range(235,550)*Ground.SCALE)
				else:
					point=grid*Vector2(randf_range(-limit,limit),randf_range(-limit,limit))
				if Ground.distance(point,player.position)>195 and not _blocked_spawn(reserved,point):
					break
			if Ground.distance(point,player.position)<150:
				point=Vector2(0,300 if player.position.y<0 else -300)
			_reserve(reserved,point,45)
			var mob:=Mob.new()
			mob.setup(kind,point)
			if events.id==E.GOLD:mob.self_modulate=Color(1.9,1.32,0.36)
			if court.heat.has(court.heat.ELITES):
				elite_count+=1
				if elite_count%5==0:
					mob.elite=true
					mob.veteran=true
					mob.pattern=1
			mob.scale_for(court.stage,minute)
			mobs.append(mob)
			add_child(mob)
	court.get_node("HUD/Bars").queue_redraw()

func occupied(point: Vector2) -> bool:
	if Ground.distance(court.house.machine,point)<95:return true
	if orb and Ground.distance(orb.position,point)<90:return true
	for chest in chests:
		if Ground.distance(chest.position,point)<64:
			return true
	for soldier in soldiers:
		if Ground.distance(soldier.position,point)<84:
			return true
	for mob in mobs:
		if Ground.distance(mob.position,point)<45:
			return true
	return false

func damage(amount: float,source=null) -> void:
	if court.descent.visible and player.has_dodge_iframes() and player.dash_duration-player.dash_left<=player.PERFECT_WINDOW:court.descent.dodged=true
	if mage_summons and (player.boss_hurt_left>0 or player.phoenix_guard>0):return
	if immunity>0 or player.has_dodge_iframes() or player.health<=0:
		return
	if player.relic.block():return
	if court.descent.visible and court.descent.room==court.descent.R.CRIMSON and is_instance_valid(source) and "hp" in source:amount*=2-source.hp/source.max_hp
	immunity=PROTECTION
	player.absorb_damage(amount*player.relic.incoming(source))
	if mage_summons:player.boss_hurt_left=player.BOSS_HIT_RECOVERY
	player.modulate=Color("ff7563")

func fire(point: Vector2,angle: float,amount: float,source=null) -> void:
	arrows.append({"source":source,"damage":amount,"point":point,"dir":Vector2.from_angle(angle),"life":2.4})

func advance(delta: float) -> void:
	if player.health<=0:
		court.lose_life()
		return
	var last:=floori(clock)
	clock+=delta
	if not court.descent.enabled and clock>=300-0.000001:
		if events.id>=0:
			events.finish()
			if get_tree().paused:return
		if twin_event.id>=0:
			twin_event.finish()
			if get_tree().paused:return
		reset()
		court.summon_boss_priest()
		return
	if not court.descent.enabled and clock+0.000001>=(minute+1)*60:
		court.patrons.spawn_shrine(minute+1)
		spawn_pack(minute+1)
	var flashing:=banner_age<BANNER_TIME
	banner_age=minf(BANNER_TIME,banner_age+delta)
	if last!=floori(clock) or flashing or fmod(clock,60)>=50:
		court.get_node("HUD/Bars").queue_redraw()
	if not court.descent.enabled:
		events.advance(delta)
		if not get_tree().paused and court.heat.has(court.heat.EVENTS):twin_event.advance(delta)
	if get_tree().paused:return
	pickups.advance(self,delta)
	if get_tree().paused:return
	_collect_beads(delta)
	if get_tree().paused:
		return
	var close_chest:=chest_in_reach()
	if close_chest!=nearby_chest or near_orb!=orb_in_reach():
		near_orb=orb_in_reach()
		nearby_chest=close_chest
		court.get_node("HUD/Bars").queue_redraw()
	var candidate:=statue_in_reach()
	if nearby!=candidate:
		nearby=candidate
		court.get_node("HUD/Bars").queue_redraw()
	var enemy_dt:float=delta*player.relic.slow()
	for soldier in soldiers:
		soldier.advance(enemy_dt*court.patrons.slow(soldier) if soldier.summoned() else enemy_dt)
		if soldier.summoned():
			soldier.position=court.constrain(soldier.position)
	advance_mobs(delta,enemy_dt)

func advance_mobs(delta:float,enemy_dt:float) -> void:
	move_rate=court.heat.movement()
	immunity=maxf(0,immunity-delta)
	if immunity<0.45:player.modulate=Color.WHITE
	for i in range(fallen.size()-1,-1,-1):
		if fallen[i].fall(delta):
			fallen[i].queue_free()
			fallen.remove_at(i)
	var viewport:=get_viewport_rect()
	var view_to_world:=get_canvas_transform().affine_inverse()
	var view:=Rect2(view_to_world*viewport.position,Vector2.ZERO).expand(view_to_world*viewport.end)
	var drawn:=view.grow(140)
	indexed_count=-1
	var allies:Dictionary=player.relic.allies
	var hero:Vector2=player.position
	chase_target=hero if player.patrons.ready("decoy") else player.patrons.decoy
	attack_speed=1.5 if events.id==E.BLOOD else 1.0
	var has_status:bool=not court.patrons.states.is_empty()
	var can_push:bool=not player.has_dodge_iframes() and player.push_cooldown<=0
	var touching:Mob=null
	for i in range(mobs.size()-1,-1,-1):
		var mob:=mobs[i]
		if allies.has(mob):continue
		mob.thorn_delay-=delta
		if player.thorns>0 and mob.thorn_delay<=0 and mob.mode!=Mob.Mode.ARRIVE and not player.has_dodge_iframes() and Ground.distance(mob.position,player.position)<=Mob.RADII[mob.kind]+9:
			mob.thorn_delay=0.5
			_hit_mob(i,player.thorns)
			if mob.hp<=0:
				continue
		if not mob.seen and view.has_point(mob.position) and not mob in events.extras:
			mob.seen=true
			player.evolutions.discover("foes",["guard","archer","warden"][mob.kind])
		mob.advance(self,enemy_dt*court.patrons.slow(mob) if has_status else enemy_dt,drawn.has_point(mob.position))
		# Reverse iteration leaves the first contact in the original array order.
		if can_push and mob.position.distance_squared_to(hero)<900 and mob.mode!=Mob.Mode.ARRIVE:
			if Ground.distance(mob.position,hero)<Mob.RADII[mob.kind]+8:touching=mob
	if touching:player.contact_push(touching.position)
	# Avoid building the attack grid unless a slash or boon actually needs it.
	indexed_count=-1
	for i in range(arrows.size()-1,-1,-1):
		var shot:=arrows[i]
		shot.life-=delta
		var old: Vector2=shot.point
		shot.point+=shot.dir*300*Ground.SCALE*enemy_dt
		if court.descent.visible and not court.descent.layout.clear_line(old,shot.point):
			arrows.remove_at(i)
			continue
		if court.patrons.reflect(shot.point):
			arrows.remove_at(i)
			continue
		var nearest:=Geometry2D.get_closest_point_to_segment(player.position/Ground.SCALE,old/Ground.SCALE,shot.point/Ground.SCALE)
		if court.descent.visible and nearest.distance_to(player.position/Ground.SCALE)<=ARROW_RADIUS and player.has_dodge_iframes() and player.dash_duration-player.dash_left<=player.PERFECT_WINDOW:
			court.descent.dodged=true
		if nearest.distance_to(player.position/Ground.SCALE)<=ARROW_RADIUS and not player.has_dodge_iframes():
			damage(shot.damage,shot.get("source"))
			arrows.remove_at(i)
		elif shot.life<=0 or Ground.distance(shot.point,court.constrain(shot.point))>3:
			arrows.remove_at(i)
	queue_redraw()

# Keep the lookup in spawn order for the whole movement tick. A chain
# can kill dozens of targets between queries without rebuilding the grid.
var indexed_mobs:Array[Mob]=[]
const CELL:=Vector2(36,18)
var cells:Dictionary={}
var indexed_count:=-1
# Index attacks without making other enemies or scenery solid to pursuers.
func _rebuild_crowd() -> void:
	cells.clear()
	indexed_mobs=mobs.duplicate()
	for i in mobs.size():
		var m:=mobs[i]
		var key:=Vector2i((m.position/CELL).floor())
		if not cells.has(key):cells[key]=[]
		cells[key].append(i)
	indexed_count=mobs.size()

func _candidates(bounds:Rect2,stable:=false,short_chain:=false) -> Array:
	var lo:=Vector2i((bounds.position/CELL).floor())
	var hi:=Vector2i((bounds.end/CELL).floor())
	if (hi.x-lo.x+1)*(hi.y-lo.y+1)>mobs.size():
		if not stable:return range(mobs.size()-1,-1,-1)
		if indexed_count!=mobs.size():_rebuild_crowd()
		return range(indexed_mobs.size()-1,-1,-1)
	if indexed_count!=mobs.size() or (not stable and indexed_mobs.size()!=mobs.size()):_rebuild_crowd()
	# A broad chain stops at its first few valid hits. In a dense crowd,
	# iterating in spawn order is cheaper than sorting hundreds of IDs.
	if short_chain and (hi.x-lo.x+1)*(hi.y-lo.y+1)>=cells.size():
		return range(indexed_mobs.size()-1,-1,-1)
	var ids:=[]
	for x in range(lo.x,hi.x+1):
		for y in range(lo.y,hi.y+1):
			var group=cells.get(Vector2i(x,y))
			if group!=null:ids.append_array(group)
	ids.sort()
	ids.reverse()
	return ids

func slash(arc: PackedVector2Array, power:=0.0, previous: Dictionary={}, contacts: Dictionary={}, center:=Vector2.ZERO, radius:=0.0) -> bool:
	if court.descent.visible:court.descent.strike(arc)
	var passive:=power>0
	var amount: float=player.damage*power if passive else player.slash_damage()
	var hit:=false
	var chain:bool=not passive and player.critical and player.stack_count(Items.DEADEYE)>0
	var origin:=Vector2.ZERO
	var chain_target:=false
	for soldier in soldiers:
		var before:=soldier.health
		if previous.has(soldier):
			if soldier.overlaps(arc):
				contacts[soldier]=true
			continue
		if soldier.struck(arc,amount*player.relic.multiplier(soldier,not passive)):
			if chain and not player.repeat_contact(soldier):
				origin=soldier.position
				chain_target=true
			contacts[soldier]=true
			player.report_hit(soldier,before-soldier.health,104,passive)
			hit=true
	var bounds:=Rect2(center,Vector2.ZERO).grow(radius)
	if radius<=0 and not arc.is_empty():
		bounds=Rect2(arc[0],Vector2.ZERO)
		for vertex in arc:bounds=bounds.expand(vertex)
	bounds=bounds.grow_individual(26,6,26,51)
	for i in _candidates(bounds):
		var mob:=mobs[i]
		if player.relic.allies.has(mob) or not bounds.has_point(mob.position):
			continue
		if court.descent.visible and not passive and not court.descent.layout.clear_line(player.position,mob.position):continue
		if not mob.overlaps(arc):
			continue
		contacts[mob]=true
		if previous.has(mob):
			continue
		hit=true
		if chain and not player.repeat_contact(mob):
			origin=mob.position
			chain_target=true
		_hit_mob(i,amount,power if passive else 1.0,passive)
	if chain_target:
		for bounce in player.stack_count(Items.DEADEYE):
			var best:=-1
			var nearest:=200.0
			for j in mobs.size():
				var next:=mobs[j]
				if contacts.has(next) or player.relic.allies.has(next) or next.mode==Mob.Mode.ARRIVE:
					continue
				var gap:=Ground.distance(origin,next.position)
				if gap<nearest:
					best=j
					nearest=gap
			if best<0:break
			var target:=mobs[best]
			contacts[target]=true
			player.orbit.arc_flash(origin,target.position)
			origin=target.position
			_hit_mob(best,amount,0.5)
	if hit:
		court.get_node("HUD/Bars").queue_redraw()
	return hit

func _hit_mob(i: int,amount: float,push_scale:=1.0,passive:=true,bleed:=false,lethal:=false) -> void:
	var mob:=mobs[i]
	if mob.has_method("trial_hit"):
		mob.trial_hit(amount*player.relic.multiplier(mob,not passive),amount,passive)
		return
	if court.descent.visible and not lethal and court.descent.blocked(mob):return
	var before:=mob.hp
	mob.take_hit(amount*player.relic.multiplier(mob,not passive),player.position,push_scale,bleed,lethal)
	player.report_hit(mob,before-mob.hp,Mob.sheets[mob.kind].get_height()*2+18,passive,bleed)
	if mob.hp<=0:
		if not mob.raised:
			if court.descent.visible:court.descent.killed(mob)
			events.kill(mob)
			court.house.drop_silver(mob.position,pickups.silver_left>0)
			court.house.drop_flask(mob.position)
			pickups.drop(mob.position)
			reward_kill(Mob.XP[mob.kind],mob.position,[0.02,0.04,0.08][mob.kind])
		if indexed_count==mobs.size():indexed_count-=1
		else:indexed_count=-1
		mobs.remove_at(i)
		fallen.append(mob)

func detonate() -> void:
	arrows.clear()
	# Use normal kills for XP, drops, event spawns and queued statue rewards.
	while not mobs.is_empty():
		_hit_mob(mobs.size()-1,mobs.back().hp,0.0,true,false,true)
	for soldier in soldiers:
		if not soldier.summoned():continue
		var hp:=soldier.health
		# A nuke strips half a full bar, but leave the last hit to the player.
		var blast:=minf(soldier.max_health*0.5,maxf(0,hp-1.0))
		if blast>0:
			soldier.apply_damage(blast)
			player.report_hit(soldier,hp-soldier.health,104,true)
	queue_redraw()

func reward_kill(base: int, at: Vector2, coin_chance:=0.25) -> void:
	court.house.drop(at,coin_chance)
	events.reward(at)
	if events.id==E.BLOOD:base*=2
	player.evolutions.record_kill(player)
	# Keep the kill's original XP bonus, even if another blessing is taken first.
	var value:=roundi(base*(1+player.xp_bonus/100))
	join_pending=true
	beads.append({"point":at,"value":value,"speed":0.0,"born":clock,"parts":[[clock,value]]})
	queue_redraw()

# Each drop still expires individually, even after it joins a larger bead.
func _fresh_xp(bead:Dictionary) -> bool:
	if clock-bead.born<=30:return bead.value>0
	bead.born=clock
	for i in range(bead.parts.size()-1,-1,-1):
		var part:Array=bead.parts[i]
		if clock-part[0]>30:
			bead.value-=part[1]
			bead.parts.remove_at(i)
		else:
			bead.born=minf(bead.born,part[0])
	return bead.value>0

func _join_beads() -> void:
	# Combine tight clusters first on mass deaths. Keep each part's own
	# birth time and XP and leave magnetized drops on their original path.
	if beads.size()>64:
		var prior:=beads.size()
		var clusters:={}
		for j in range(beads.size()-1,-1,-1):
			var next:=beads[j]
			if next.speed>0:continue
			var bucket:=Vector2i((next.point/Vector2(54,27)).floor())
			if not clusters.has(bucket):
				clusters[bucket]=next
				continue
			var pile:Dictionary=clusters[bucket]
			pile.value+=next.value
			pile.point=pile.point.lerp(next.point,float(next.value)/pile.value)
			pile.parts.append_array(next.parts)
			pile.born=minf(pile.born,next.born)
			beads.remove_at(j)
		join_pending=true
		if beads.size()<prior:return
	# Pair nearby stationary drops once per tick using ground-plane cells.
	join_pending=false
	var bead_cells:={}
	for i in range(beads.size()-1,-1,-1):
		var bead:=beads[i]
		if bead.speed>0:continue
		var cell:=Vector2i((bead.point/Ground.SCALE/JOIN_RADIUS).floor())
		var nearest:=JOIN_RADIUS
		var other:Dictionary={}
		var key:=cell
		for dx in range(-1,2):
			for dy in range(-1,2):
				var at:=cell+Vector2i(dx,dy)
				if not bead_cells.has(at):continue
				for candidate in bead_cells[at]:
					var gap:=Ground.distance(candidate.point,bead.point)
					if gap<nearest:
						nearest=gap
						other=candidate
						key=at
		if other.is_empty():
			if not bead_cells.has(cell):bead_cells[cell]=[]
			bead_cells[cell].append(bead)
			continue
		join_pending=true
		bead_cells[key].erase(other)
		var total:int=bead.value+other.value
		var center:Vector2=bead.point.lerp(other.point,float(other.value)/total)
		var step:=JOIN_STEP*(48+80*(1-nearest/JOIN_RADIUS))
		bead.point=Ground.advance(bead.point,center,step)
		other.point=Ground.advance(other.point,center,step)
		if Ground.distance(bead.point,other.point)<=7:
			other.point=center
			other.value=total
			other.parts.append_array(bead.parts)
			other.born=minf(bead.born,other.born)
			beads.remove_at(i)

func _bead_color(value:int) -> Color:
	if value>=500:return Color("ff6552")
	if value>=100:return Color("cf80ff")
	if value>=50:return Color("51caff")
	if value>=25:return Color("ffdc38")
	return Color("49ff90")

func _collect_beads(delta: float) -> void:
	var gained:=0
	for i in range(beads.size()-1,-1,-1):
		var bead:=beads[i]
		if bead.speed==0:
			if not _fresh_xp(bead):
				beads.remove_at(i)
				continue
			if player.position.distance_squared_to(bead.point)>player.pickup_range*player.pickup_range:
				continue
			bead.speed=48.0
		bead.speed+=delta*1250
		bead.point=bead.point.move_toward(player.position,bead.speed*delta)
		if bead.point.distance_squared_to(player.position)<=4:
			gained+=bead.value
			beads.remove_at(i)
	join_timer-=delta
	if join_timer<=0 and beads.size()>1 and join_pending:
		join_timer=JOIN_STEP
		_join_beads()
	if gained>0:
		player.collect_xp()
		if events.id==E.DOUBLE and not events.extras.is_empty():
			var rival=events.extras[0]
			if is_instance_valid(rival) and rival.hp>0:rival.fighter.collect_xp()
		player.records.add("XP collected",gained)
		xp+=gained
		queue_redraw()
		court.get_node("HUD/Bars").queue_redraw()
		check_level()

func _draw_beads() -> void:
	var inverse:=get_canvas_transform().affine_inverse()
	var view:=Rect2(inverse*Vector2.ZERO,Vector2.ZERO).expand(inverse*get_viewport_rect().end).grow(24)
	for bead in beads:
		if not view.has_point(bead.point):continue
		var age: float=clock-bead.born
		var pulse:=0.5+0.5*sin(age*5+bead.point.x*0.1)
		var color:=_bead_color(bead.value)
		var pos: Vector2=bead.point.round()
		Mob.Motion.fill(self,Rect2(pos+Vector2(-4,0),Vector2(8,2)),Color("101019a0"))
		pos.y-=4+roundf(pulse*2)
		var glow:=roundi(pulse*6)
		draw_texture_rect_region(Mob.Motion.atlas,Rect2(pos-Vector2(12,12),Vector2(24,24)),Rect2(26*glow,130,24,24),color)
		Mob.Motion.fill(self,Rect2(pos-Vector2(1,2),Vector2(2,3)),Color.WHITE)

func check_level() -> void:
	if get_tree().paused or xp<needed():
		return
	xp-=needed()
	level_up()

func level_up(event_name:="") -> void:
	level+=1
	player._restore_hp(10)
	player.records.best("Highest level",level)
	if court.descent.enabled:court.patrons.menu.open("level")
	else:court.get_node("Route").offer_gifts(true,false,false,event_name)

func _draw() -> void:
	_draw_beads()
	pickups.draw(self)
	if arrows.is_empty():return
	var debug:bool=court.get_node("Owl").dev_mode
	var view:Rect2=(get_canvas_transform().affine_inverse()*get_viewport_rect()).grow(48)
	for shot in arrows:
		if not view.has_point(shot.point):continue
		var dir: Vector2=shot.dir*Ground.SCALE
		draw_set_transform(shot.point+Vector2.UP*10,dir.angle())
		Mob.Motion.fill(self,Rect2(-19,-1,19,2),Color("f5b062"))
		draw_texture_rect_region(Mob.Motion.atlas,Rect2(-4,-3,8,7),Rect2(180,85,8,7),Color("fff4c8"))
		draw_set_transform(shot.point+Vector2.UP*10+Vector2(-21,-3).rotated(dir.angle()),dir.angle()+0.54)
		Mob.Motion.fill(self,Rect2(0,-1,6,2),Color("eee4ec"))
		if debug:
			draw_set_transform(shot.point,0,Ground.SCALE)
			draw_circle(Vector2.ZERO,ARROW_RADIUS,Color("ff263cc0"))
