extends Node2D


const Ground := preload("res://floor_metric.gd")
const Court := preload("res://courtyard.gd")
const FRAMES_PER_DIRECTION := 8
@export_range(1, 30) var run_fps := 8
const Items := preload("res://blessings.gd")
const Birds := preload("res://hatchlings.gd")
var bird := Birds.CHICK
const ATTACK_INTERVAL := 1.0 / 1.875
const COMBAT_ACTIONS := [&"basic_attack",&"technique_1",&"technique_2"]
const H:=preload("res://heirloom_catalog.gd")
var patrons
var relic:=preload("res://heirloom.gd").new()
const Mutation:=preload("res://descent_mutations.gd")
var forge:=preload("res://mutation_combat.gd").new()
var moves:=preload("res://technique_moves.gd").new()
var attack_tapped:=false
var attack_held:=false
var pending_technique:=-1
const BASE_DASHES:=1
var evolutions:=preload("res://evolutions.gd").new()
var records:=preload("res://run_records.gd").new(evolutions)
var stacks := {}
# Only the event copy has a fixed opponent. Its projectiles and area effects
# use the same geometry as the player's, with a different target.
var opponent:Node2D
func battlefield() -> Node:
	return opponent.get_parent() if opponent else get_parent()

var wager:=1.0
var slot_power:=1.0
var locked_blessings:={}
signal set_activated(group:int,pieces:int)
signal set_lost(group:int,pieces:int)
signal inventory_reset
var sets:=Items.Sets.new()
var item_sort:=0
var regalia:=0

func lock_blessings(ids:Array) -> void:
	# Swap the whole theft in one stat rebuild, without removing the player's gear.
	locked_blessings.clear()
	for id in ids:
		locked_blessings[id]=true
		_stop_item(id)
	_rebuild_stats()
	health=minf(health,max_health)
	orbit.configure()
	$"../HUD/Bars".queue_redraw()

# Eligibility stays independent of free slots so full inventories still get offers.
func can_receive(id:int) -> bool:
	if not Items.available(id) or owned_count(id)>0:return false
	if id==Items.PHOENIX and phoenix_damage>0:return false
	var source:=Items.CURSE_SOURCES.find(id)
	return source<0 or owned_count(Items.CURSE_IDS[source])==0

func orb_available(source:int) -> int:
	return stack_count(source)

func convert_stack(source:int,count:int) -> void:
	var slot:=Items.CURSE_SOURCES.find(source)
	if slot<0 or count!=1 or orb_available(source)==0:return
	var curse:int=Items.CURSE_IDS[slot]
	stacks.erase(source)
	stacks[curse]=1
	_rebuild_stats(curse)
	health=minf(health,max_health)
	records.add("Corruptions",1)

var phoenix_damage:=0
var slash_count:=0
var reprisal:=false
var phoenix_guard:=0.0
# Overlapping boss hurtboxes share a short recovery. Does not grant a dodge or stop paid HP costs.
const BOSS_HIT_RECOVERY:=0.32
var boss_hurt_left:=0.0
# Lucky Egg lives on the nest. Stolen gear still occupies its slot.
var collected:int:
	get:return stacks.size()+int(not stacks.has(Items.EGG) and owned_count(Items.EGG)>0)

var run_heat
var capacity:int:
	get:return 15 if run_heat and run_heat.has(run_heat.PACK) else Items.CAPACITY

func inventory_full() -> bool:
	return collected>=capacity

func gains_set_bonus(id:int,replacing:=-1) -> bool:
	var group:=Items.Sets.group(id)
	if not Items.Sets.threshold(group,sets.counts[group]+1):return false
	if replacing>=0:
		return stack_count(replacing)>0 and Items.Sets.group(replacing)!=group
	if not inventory_full():return true
	# At capacity, a new tier needs an active piece from another set to trade.
	for other in sets.counts.size():
		if other!=group and sets.counts[other]>0:return true
	return false

var damage := 2.0:
	get:
		return (damage + underdog_bonus())*(1+sets.bonus("wounded")/100 if health<max_health*0.4 else 1.0)*combo_scale*wager*slot_power*relic.boost*(patrons.damage_factor() if patrons else 1.0)
var chain_steps:=0
var chain_time:=0.0
const BLEED_INTERVAL:=0.5
const BLEED_TICKS:=4
var bleeds:={}
var axes:=preload("res://homing_axes.gd").new()
var echo_ready:=false
var echo_timer:=0.0
var echo_pose:=Transform2D.IDENTITY
var echo_damage:=0.0
var echo_crit:=false
var echo_right:=true
var ghost:=Node2D.new()
const ECHO_DELAY:=0.14
var shield:=0.0
var max_shield:=0.0
var renewable_shield:=0.0
var shield_delay:=0.0
var defense:=0.0
const XP_DURATION:=5.0
const CHAIN_DURATION:=0.9
const PERFECT_WINDOW:=0.1
const TRAIL_DURATION:=0.36
const CONTACT_PROTECTION:=0.42
var god_mode:=false
var combo:=0
var combo_scale:float:
	get:return 1.0+0.1*floori(combo/5.0)
var combo_age:=0.0
var combo_action:=""

func add_combo(action:String) -> void:
	records.add("Perfect dodges" if action=="PERFECT" else "Critical hits")
	var court:=get_parent()
	if not court.gauntlet and not (court.in_branch() or court.room==Court.Room.ARENA):return
	if combo==0:records.add("Combo chains")
	combo+=1
	if patrons and patrons.pairs.has(9) and combo%5==0:patrons.zone(position,300,0,1,"bolt")
	if combo%5==0:records.sample(self)
	records.add("Combo points")
	records.best("Best combo",combo)
	if not court.gauntlet:records.best("Top combo bonus",court.house.combo_bonus()/10.0)
	combo_age=0
	combo_action=action

var perfect_ready:=false
var dash_rewarded:=false
var trail_left:=0.0
var trail:=Sprite2D.new()
var dash_wake:=Node2D.new()
var cooldown_duration:=ATTACK_INTERVAL
var xp_time:=0.0

var knockback := 1.0
var thorns := 0.0
var crit := 1.0
var multiplier := 1.5
var critical := false
var luck := 0.0
var regen := 0.0
var lifesteal:=0.0
var reach:=1.0:
	get:
		return reach*(1.0+0.1*chain_steps)*combo_scale*(patrons.wing_span() if patrons else 1.0)
var xp_bonus:=0.0
var pickup_range:=Items.PICKUP_RADIUS
var haste:=0.0
var resolve:=0.0
var max_dashes:int:
	get:return BASE_DASHES+extra_dashes+stack_count(Items.FEATHER)
var dashes_spent:=0
var queued_dash:=Vector2.ZERO
var meteor_hits:={}
var dash_origin:=Vector2.ZERO

var facing_right := true
var chick_tilt := 0
var run_frame := 0.0

const BASE_SPEED:=190.0
var speed:float=BASE_SPEED


@export var dash_distance := 116.0
@onready var _base_dash_distance := dash_distance
@export var dash_duration := 0.22
@export var shield_recovery_delay := 1.5
@export var shield_recovery_rate := 25.0
var max_health:=100.0
var health := 100.0
const DASH_DELAY:=0.23
var dash_delay:=0.0
var dash_left := 0.0
var dash_direction := Vector2.RIGHT
const PUSH_TIME := 0.12
const PUSH_DISTANCE := 25.0
const CONTACT_STUN := 0.16
var stun_left := 0.0
var push_left := 0.0
var push_duration:=CONTACT_PROTECTION
var push_cooldown := 0.0
var push_dir := Vector2.ZERO
var push_distance:=PUSH_DISTANCE


var MAX_FLASKS:=3
var extra_dashes:=0
var dash_bonus:=0.0
var vitality:=0.0
var potions:=MAX_FLASKS
var slash_hit := false
var slash_sector := PackedVector2Array()
var slash_left := 0.0
var cooldown := 0.0
var last_direction := Vector2.RIGHT
const SLASH_TIME := 0.16

const SLASH_RADIUS := 52.0
const SLASH_STEPS := 48
var slash_charge:=-1.0


var orbit:=preload("res://orbit.gd").new()

func collect_xp() -> void:
	if stack_count(Items.BOOTS)+stack_count(Items.SHELL)+stack_count(Items.FANG)>0:
		xp_time=XP_DURATION
		_rebuild_stats()

func absorb_damage(amount: float, bypass_defenses:=false) -> void:
	if god_mode or phoenix_guard>0 or (not bypass_defenses and relic.immune()):return
	if not opponent and patrons and patrons.c.descent.enabled and not bypass_defenses:
		amount=patrons.c.descent.incoming(amount)
	var incoming:=amount if bypass_defenses else amount*100.0/(100.0+defense)
	if patrons and not bypass_defenses:incoming=patrons.absorb(incoming)
	var blocked:=0.0 if bypass_defenses else minf(shield,incoming)
	if incoming>blocked and health>0:
		if not opponent and patrons and patrons.c.descent.visible:patrons.c.descent.flawless=false
		combo=0
		records.add("Hits taken")
		records.best("Hardest hit taken",minf(health,incoming-blocked))
	records.add("Shield absorbed",blocked)
	records.add("Damage taken",minf(health,incoming-blocked))
	shield-=blocked
	if incoming>0:shield_delay=shield_recovery_delay
	health=maxf(0,health-(incoming-blocked))
	if health>0:records.sample(self)
	# Apply on the next player tick, outside the enemy attack iteration.
	if health>0 and incoming>0 and stack_count(Items.RETRIBUTION)>0:
		reprisal=true

# Voluntary HP costs bypass defensive shields. Martyrdom refunds the actual payment.
func sacrifice(amount:float) -> void:
	var cost:=clampf(amount,0,health)
	health-=cost
	if cost>0 and patrons and patrons.pairs.has(6):patrons.protect(cost)

func _restore_hp(amount:float) -> void:
	if run_heat and run_heat.has(run_heat.FAMINE):amount*=0.75
	records.add("HP restored",minf(max_health-health,amount))
	var overflow:=maxf(0,health+amount-max_health)
	health=minf(max_health,health+amount)
	if stack_count(Items.FRUIT)>0:
		shield=minf(max_shield,shield+overflow)

func phoenix_revive() -> void:
	phoenix_damage+=int(Items.bonus(Items.PHOENIX))
	set_stack(Items.PHOENIX,stack_count(Items.PHOENIX)-1)
	_restore_hp(max_health)
	phoenix_guard=1.5
	stun_left=0
	push_left=0
	modulate=Color.WHITE
	orbit.phoenix_blast()
	$"../HUD/Bars".queue_redraw()

func tick_blessings(delta: float) -> void:
	if xp_time>0:
		xp_time=maxf(0,xp_time-delta)
		if xp_time==0:
			_rebuild_stats()
	var charging:=maxf(0,delta-shield_delay)
	shield_delay=maxf(0,shield_delay-delta)
	if shield<renewable_shield:
		shield=minf(renewable_shield,shield+charging*renewable_shield*shield_recovery_rate/100.0)

func choose_bird(id: int) -> void:
	bird=id
	reset_passives()
	_equip_sprites()
	_rebuild_stats()


func _equip_sprites() -> void:
	_set_view(0)
	$Slash.z_index=0 if bird==Birds.CHICK else 3


func _set_view(tilt:int) -> void:
	chick_tilt=tilt
	for part in Birds.PARTS.size():
		get_node(Birds.PARTS[part]).texture=Birds.sheet(bird,part,tilt,regalia)
	$Dash.texture=$Runner.texture


func _face(direction:Vector2, reset:=false) -> void:
	if direction.x!=0:facing_right=direction.x>0
	if bird!=Birds.CHICK:return
	# Fold left onto right. The selected sheet supplies the mirrored bank.
	if direction==Vector2.ZERO and not reset:return
	var tilt:=roundi(atan2(direction.y,absf(direction.x))/(PI/4))
	if tilt!=chick_tilt:_set_view(tilt)


func weapon_name() -> String:
	return Birds.WEAPONS[bird]


func clear_combat_input() -> void:
	attack_tapped=false
	attack_held=false
	pending_technique=-1
	moves.cancel()


func _unhandled_input(event:InputEvent) -> void:
	if opponent or not is_physics_processing() or get_tree().paused:return
	if event.is_action_pressed(COMBAT_ACTIONS[0]):
		attack_tapped=true
		attack_held=true
	elif event.is_action_released(COMBAT_ACTIONS[0]):
		attack_held=false
	elif event.is_action_pressed(COMBAT_ACTIONS[1]) and Input.is_action_just_pressed_by_event(COMBAT_ACTIONS[1],event):
		pending_technique=0
	elif event.is_action_pressed(COMBAT_ACTIONS[2]) and Input.is_action_just_pressed_by_event(COMBAT_ACTIONS[2],event):
		pending_technique=1


func _ready() -> void:
	run_heat=get_parent().get("heat") if not opponent else null
	patrons=get_parent().get("patrons") if not opponent else null
	trail.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	trail.hframes=$Dash.hframes
	trail.hide()
	add_child(trail)
	trail.top_level=true
	add_child(ghost)
	ghost.draw.connect(_draw_echo)
	ghost.z_index=2
	add_child(axes)
	add_child(orbit)
	move_child(orbit,1)
	add_child(relic)
	add_child(forge)
	forge.z_index=3
	add_child(moves)
	move_child(moves,$Runner.get_index())
	# The far edge of the slash and the dash wake cross the face when
	# heading north or south. Render them under the Chick's body.
	move_child($Slash,$Runner.get_index())
	$Dash.add_child(dash_wake,false,Node.INTERNAL_MODE_BACK)
	dash_wake.show_behind_parent=true
	dash_wake.use_parent_material=true
	dash_wake.draw.connect(_draw_dash)
	_equip_sprites()
	$Slash.draw.connect(_draw_slash)
	$Hitbox.draw.connect(_draw_hitbox)
	for i in SLASH_STEPS:
		var angle := TAU*i/SLASH_STEPS
		slash_sector.append(Vector2.from_angle(angle) * SLASH_RADIUS)


func _draw_hitbox() -> void:
	if stack_count(Items.SNIPER)>0:
		$Hitbox.draw_set_transform(Vector2.ZERO,0,Ground.SCALE)
		$Hitbox.draw_arc(Vector2.ZERO,Items.SNIPER_RANGE,0,TAU,96,Color("ffcf6baa"),2)
		$Hitbox.draw_set_transform(Vector2.ZERO)
	if bird==Birds.OWLET and forge.shape()<0:
		$Hitbox.draw_set_transform(Vector2.ZERO,0,Ground.SCALE)
		$Hitbox.draw_arc(Vector2.ZERO,Birds.AXE_RANGE,0,TAU,80,Color("a3eaffaa"),2)
		$Hitbox.draw_set_transform(Vector2.ZERO)
	# Enemy attacks test the point at the chicken's feet.
	$Hitbox.draw_rect(Rect2(-4, -4, 8, 8), Color("09213c"))
	$Hitbox.draw_rect(Rect2(-3, -3, 6, 6), Color("4affff"))
	$Hitbox.draw_circle(Vector2.ZERO, 1, Color.WHITE)
	for fx in forge.sparks:
		$Hitbox.draw_colored_polygon(global_transform.affine_inverse()*fx[0],Color("ffa21b65"))
	if not moves.lane.is_empty():
		$Hitbox.draw_colored_polygon(global_transform.affine_inverse()*moves.lane,Color("ffa21b88"))
	if slash_left > 0:
		var sector: PackedVector2Array = $Slash.transform * slash_sector
		$Hitbox.draw_colored_polygon(sector, Color("ffa21b65"))
		sector.append(sector[0])
		$Hitbox.draw_polyline(sector, Color("ffad22"), 2)



func take_boss_damage(source: Node2D, amount: float) -> void:
	if health <= 0 or amount <= 0 or phoenix_guard>0:
		return
	var crow=$"../Route/Crow"
	var boss:bool=source==$"../Owl" or source==crow or source==crow.twin or source==crow.partner()
	if boss and boss_hurt_left>0:return
	if relic.block():return
	amount*=relic.incoming(source)
	if boss:amount*=get_parent().boss_damage()
	var before:float=health+shield+(patrons.shield if patrons else 0.0)
	absorb_damage(amount)
	if health+shield+(patrons.shield if patrons else 0.0)>=before:return
	if boss:boss_hurt_left=BOSS_HIT_RECOVERY
	$"../Impact".play(source)


func has_dodge_iframes() -> bool:
	return (dash_left > 0.0 or forge.arc_time>0) and health > 0.0


func underdog_bonus() -> int:
	if bird!=Birds.CHICK or health<=0:
		return 0
	return clampi(4-ceili(4.0*health/max_health),0,3)


func reset_passives() -> void:
	boss_hurt_left=0.0
	clear_combat_input()
	moves.reset()
	relic.reset()
	reset_dashes()
	cooldown=0
	perfect_ready=false
	dash_rewarded=false
	trail_left=0
	trail.hide()
	chain_steps=0
	chain_time=0
	axes.reset()
	swing_hits=null
	active_swing=null
	bleeds.clear()
	echo_ready=false
	echo_timer=0
	ghost.queue_redraw()


func passive_status() -> String:
	match bird:
		Birds.CHICK:return "Underdog  +%d"%underdog_bonus()
		Birds.GOSLING:return "Territorial  +%d%%"%(chain_steps*10)
		Birds.OWLET:return "Homing axe"
		_:return "Afterimage  "+("Ready" if echo_ready else "—")


# Only direct boss hit tests can award a perfect dash. Several attacks
# can overlap the same dash, including multiple blades and mage clones.
func evaded_boss_attack() -> bool:
	if relic.block():return true
	if not has_dodge_iframes():return false
	if dash_rewarded or dash_left<=0 or dash_duration-dash_left>PERFECT_WINDOW+0.000001:
		return true
	dash_rewarded=true
	relic.perfect()
	if patrons:patrons.perfect()
	perfect_ready=true
	add_combo("PERFECT")
	trail_left=TRAIL_DURATION
	trail.texture=$Dash.texture
	trail.frame=$Dash.frame
	trail.flip_h=$Dash.flip_h
	trail.global_transform=$Dash.global_transform
	trail.modulate=Color(1,0.9,0.63,0.6)
	trail.show()
	if bird==Birds.SPARROW:
		echo_ready=true
		ghost.queue_redraw()
	return true


func _tick_passives(delta:float) -> void:
	if trail_left>0:
		trail_left=maxf(0,trail_left-delta)
		trail.modulate.a=0.6*trail_left/TRAIL_DURATION
		trail.visible=trail_left>0
	if chain_time>0:
		chain_time=maxf(0,chain_time-delta)
		if chain_time==0:
			chain_steps=0
	if echo_timer>0:
		var before:=echo_timer
		echo_timer=maxf(0,echo_timer-delta)
		ghost.queue_redraw()
		if before>SLASH_TIME and echo_timer<=SLASH_TIME:
			var old_crit:=critical
			critical=echo_crit
			_attack_override=echo_damage
			_hit_sector(echo_pose*slash_sector)
			_attack_override=-1
			critical=old_crit


func _draw_echo() -> void:
	if not echo_ready and echo_timer<=0:return
	var tone:=Color(0.5,0.95,1.0,0.65)
	var at:=Vector2(-14 if facing_right else 14,-18)
	if echo_timer>0:
		at=to_local(echo_pose.origin)+Vector2(-10 if echo_right else 10,-8)
	if echo_timer>0 and echo_timer<=SLASH_TIME:
		var phase:=1.0-echo_timer/SLASH_TIME
		var f:=mini(3,int(phase*4))
		var frame:int=(8 if echo_right else 0)+[0,2,0,2][f]
		ghost.draw_texture_rect_region($Runner.texture,Rect2(at-Vector2(32,30),Vector2(64,64)),Rect2(frame*64,0,64,64),tone)
		ghost.draw_set_transform_matrix(global_transform.affine_inverse()*echo_pose)
		ghost.draw_arc(Vector2.ZERO,SLASH_RADIUS,0,TAU,48,Color("7efaff"),2)
		ghost.draw_arc(Vector2.ZERO,SLASH_RADIUS-3,TAU*phase-PI,TAU*phase,24,Color.WHITE,3)
	else:
		var tex:Texture2D=$Standing.texture
		ghost.draw_set_transform(at,0,Vector2(1 if (echo_right if echo_timer>0 else facing_right) else -1,1))
		ghost.draw_texture(tex,-tex.get_size()*0.5,tone)


func _exit_tree() -> void:
	evolutions.flush()


func _process(_delta: float) -> void:
	if evolutions.dirty and Time.get_ticks_msec()>=evolutions.save_after:
		evolutions.flush()
	var highlight: bool = has_dodge_iframes() and $"../Owl".dev_mode
	if $Hitbox.visible:
		$Hitbox.queue_redraw()
	$Dash.self_modulate = Color(0.32, 1.85, 2.0) if highlight else Color.WHITE


func movement_input() -> Vector2:
	var keys:=Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
	if keys!=Vector2.ZERO:return keys
	for device in Input.get_connected_joypads():
		var stick:=Vector2(Input.get_joy_axis(device,JOY_AXIS_LEFT_X),Input.get_joy_axis(device,JOY_AXIS_LEFT_Y))
		if stick.length()>0.27:return stick.normalized()
	return Input.get_vector("ui_left","ui_right","ui_up","ui_down",0.35)


func _physics_process(delta: float) -> void:
	# Preserve even a tap shorter than a physics tick. A release during a pause
	# can be consumed by the menu, so also check whether U is still down.
	attack_held=attack_held and Input.is_action_pressed(COMBAT_ACTIONS[0])
	var attacking:=attack_tapped or attack_held
	attack_tapped=false
	records.tick(delta)
	phoenix_guard=maxf(0,phoenix_guard-delta)
	boss_hurt_left=maxf(0,boss_hurt_left-delta)
	if combo>0:combo_age+=delta
	push_cooldown = maxf(0,push_cooldown-delta)
	cooldown = maxf(0, cooldown - delta)
	_recharge_dash(delta)
	if slash_left > 0:
		slash_left = maxf(0, slash_left - delta)
		$Slash.queue_redraw()
	if health <= 0:
		moves.cancel()
		return
	if not bleeds.is_empty():
		_tick_bleeds(delta)
		if not is_physics_processing() or get_tree().paused:return
	forge.tick(delta)
	if get_tree().paused or not is_physics_processing():return
	if forge.arc_time>0:
		forge.leap(delta)
		return
	tick_blessings(delta)
	_tick_passives(delta)
	if not is_physics_processing() or get_tree().paused:return
	if not axes.shots.is_empty():
		axes.advance(delta)
		if not is_physics_processing() or get_tree().paused:return
	orbit.advance(delta)
	if not is_physics_processing() or get_tree().paused:
		return
	_restore_hp(regen*delta)
	if stun_left>0:
		moves.cancel()
		stun_left=maxf(0,stun_left-delta)
		move(Vector2.ZERO,delta)
		$Runner.hide()
		$Standing.show()
		$Standing.rotation=signf(push_dir.x)*0.2 if stun_left>0 else 0.0
		return
	if relic.grounded():
		move(Vector2.ZERO,delta)
		return
	if relic.on(H.WING):
		var fly:=movement_input().normalized()
		position=_bounded(position+fly*speed*delta*1.5)
		_face(fly)
		$Standing.hide()
		$Runner.show()
		$Runner.frame=(8 if facing_right else 0)+3
		return
	if attacking and forge.slots[4]==Mutation.CANCEL:
		if moves.lunge_left<=moves.RECOVERY and moves.lunge_left>0:moves.cancel()
		if slash_charge>=0:cooldown=0
	if moves.lunge_left>0:
		moves.advance_lunge(delta)
		return
	var direction:=movement_input()
	if not (relic.on(H.BONE) and relic.wish==3) and (dash_left<=0 or forge.slots[3]!=Mutation.FEINT) and queued_dash==Vector2.ZERO and Input.is_action_just_pressed("dodge") and dashes_spent<max_dashes:
		queued_dash=direction.normalized() if direction!=Vector2.ZERO else (Vector2.RIGHT if facing_right else Vector2.LEFT)
	if dash_left<=0 and queued_dash!=Vector2.ZERO:
		_start_dash()
	if dash_left>0:
		_advance_dash(delta)
		return

	$Dash.hide()
	if direction != Vector2.ZERO:
		last_direction = direction.normalized()
	if Input.is_action_just_pressed("heal"):heal()
	if $"../Dagger".taken and not get_parent().cleared:
		if moves.charging():
			moves.advance_charge(delta)
			if moves.charging() and attacking and cooldown<=0 and forge.slots[4]==Mutation.AMBI:_slash(last_direction)
		elif attacking and cooldown<=0:
			_slash(last_direction)
		if not is_physics_processing() or get_tree().paused:return
	if moves.charging() and forge.slots[2]==Mutation.MAIDEN:direction=Vector2.ZERO
	move(direction,delta*0.55 if moves.charging() or forge.spin>0 else delta)
	if slash_left > 0 and not slash_hit:
		_check_slash()


func heal() -> void:
	if potions > 0 and health > 0 and health < max_health:
		records.add("Flasks used")
		potions -= 1
		_restore_hp(40)


# Ground footprints include the chick's feet. Combat hurtboxes extend higher.
const GUARD_RADII := Vector2(27,13)
const BOSS_RADII := Vector2(36,17)


func _bounded(target: Vector2) -> Vector2:
	var court:=get_parent()
	if court.descent.visible:return court.descent.layout.slide(position,target)
	var crow:=$"../Route/Crow"
	if crow.avian and crow.health>0 and crow.lunge.lines:
		target=crow.lunge.lines.bound(target)
	return court.house.outside(court.constrain(target),9.0)


func _displace(offset: Vector2) -> void:
	var court := get_parent()
	var crow := $"../Route/Crow"
	var guard := $"../Guard"
	if court.waves.active:
		position=_bounded(position+offset)
		for soldier in court.waves.soldiers:
			if soldier.health>0:
				var radii: Vector2=soldier.footprint()
				_slide_around(soldier.position,radii,Vector2.ZERO,soldier.summoned())
		if court.waves.events.priest:
			_slide_around(court.waves.events.priest.position,Vector2(24,12),Vector2.ZERO,false)
		_slide_mobs(court.waves.mobs)
		return
	if court.guard_active() and guard.health>0:
		_slide_around(guard.position, GUARD_RADII, offset)
	elif court.in_branch() and (crow.health>0 or crow.partner()):
		if crow.falcon and crow.falcon.rain:
			position=_bounded(position+offset)
			return
		if crow.assassin and (crow.moves.intangible() or (crow.moves.kit and crow.moves.kit.phase==crow.moves.kit.Phase.DASH)):
			position=_bounded(position+offset)
			return
		if crow.assassin and crow.moves.state in [crow.moves.State.ATT2_LUNGE,crow.moves.State.ATT3_LUNGE]:
			position = _bounded(position + offset)
			if ((position-crow.position)/crow.radii).length_squared()<=1:
				contact_push(crow.position)
			return
		if crow.health>0:_slide_around(crow.position,crow.radii,offset)
		if court.waves.mage_summons:_slide_mobs(court.waves.mobs)
		if crow.partner():_slide_around(crow.partner().position,crow.radii,Vector2.ZERO if crow.health>0 else offset)
		if crow.ring.active:
			for copy in crow.ring.copies:
				if copy.visible:
					_slide_around(copy.global_position,crow.radii,Vector2.ZERO)
	elif $"../Priest".visible:
		_slide_around($"../Priest".position,Vector2(24,12),offset,false)
	elif is_physics_processing() and court.room == Court.Room.ARENA and $"../Owl".health > 0 and $"../Owl".lift < 12:
		_slide_around($"../Owl".position, BOSS_RADII*$"../Owl".scale, offset)
	else:
		position = _bounded(position + offset)


func _slide_mobs(mobs:Array) -> void:
	for mob in mobs:
		if not relic.allies.has(mob) and mob.mode!=mob.Mode.ARRIVE and position.distance_squared_to(mob.position)<1600:
			var r:float=mob.RADII[mob.kind]+7
			_slide_around(mob.position,Vector2(r,r*0.5),Vector2.ZERO)


func shield_bash(direction:Vector2,distance:float) -> void:
	if health<=0 or relic.immune() or has_dodge_iframes():return
	push_dir=direction
	push_distance=distance
	push_left=PUSH_TIME
	stun_left=PUSH_TIME
	push_cooldown=CONTACT_PROTECTION
	push_duration=CONTACT_PROTECTION

func contact_push(center: Vector2) -> void:
	if moves.lunge_left>0 or relic.immune():return
	if push_cooldown>0 or health<=0 or has_dodge_iframes() or not is_physics_processing():
		return
	push_distance=PUSH_DISTANCE
	push_dir=((position-center)/Ground.SCALE).normalized()
	if push_dir.is_zero_approx():
		push_dir=Vector2.DOWN
	stun_left=CONTACT_STUN
	push_left=PUSH_TIME
	push_duration=CONTACT_PROTECTION
	push_cooldown=push_duration


func _slide_around(center: Vector2, radii: Vector2, motion: Vector2, hostile := true) -> void:
	if position.distance_to(center) > radii.x + motion.length() + 1:
		position = _bounded(position + motion)
		return
	# Short steps prevent rolls from crossing the footprint in one frame.
	var steps := maxi(1, ceili(motion.length()/6.0))
	for step in steps:
		var target := _bounded(position + motion/steps)
		var local := (target-center)/radii
		if local.length_squared() >= 1.0:
			position = target
			continue
		if hostile:
			contact_push(center)
		var normal := local.normalized() if not local.is_zero_approx() else Vector2.DOWN
		# If a moving boss pins us against a wall, slide to the nearest free side.
		for i in 33:
			var turn := ceili(i/2.0) * PI/16 * (-1 if i%2 else 1)
			var edge := _bounded(center + normal.rotated(turn)*radii*1.0001)
			if ((edge-center)/radii).length_squared() >= 1.0:
				position = edge
				break


func move(direction: Vector2, delta: float) -> void:
	var previous := position
	if delta<=0:
		_ground()
		push_left=0
		push_cooldown=0
		stun_left=0
		$Standing.rotation=0
	elif push_left>0:
		# Ease out in ground space, keeping the same distance on every axis.
		var before:=push_left/PUSH_TIME
		push_left=maxf(0,push_left-delta)
		var after:=push_left/PUSH_TIME
		_displace(push_dir*Ground.SCALE*push_distance*(before*before-after*after))
		direction=Vector2.ZERO
	else:
		_displace(direction.normalized() * speed * delta * (patrons.speed_factor() if patrons else 1.0))

	_face(direction,delta<=0)
	var idle := position.is_equal_approx(previous)
	if not idle and direction!=Vector2.ZERO and stack_count(Items.OVERDRIVE)>0:
		orbit.trail(previous)

	$Standing.visible = idle
	$Standing.flip_h = not facing_right and absi(chick_tilt)!=2
	$Runner.visible = not idle
	if idle:
		run_frame = 0.0
	else:
		run_frame = fmod(run_frame + delta * run_fps, FRAMES_PER_DIRECTION)
	var first_frame := FRAMES_PER_DIRECTION if facing_right else 0
	$Runner.frame = first_frame + int(run_frame)
	if slash_left > 0:
		$Standing.hide()
		$Runner.show()
		$Runner.frame = first_frame + [0,2,0,2][_slash_frame()]


func _roll_crit() -> bool:
	return randf()*100<crit

func _roll_attack() -> void:
	relic.begin_attack()
	critical=perfect_ready or (relic.on(H.BONE) and relic.wish==1) or _roll_crit()
	perfect_ready=false


func _slash(aim: Vector2, charge:=-1.0) -> void:
	if dash_left>0 or not battlefield().get_node("Dagger").taken:
		return
	if bird==Birds.GOSLING:
		chain_steps=mini(5,chain_steps+1) if chain_time>0 else 0
		chain_time=CHAIN_DURATION
	var throwing:=bird==Birds.OWLET and charge<0 and forge.shape()<0
	var axe_count:=stack_count(Items.AXE)+int(throwing)
	var target=axes.nearest(global_position,Birds.AXE_RANGE,true) if axe_count>0 else null
	var radius_scale:=reach*moves.charge_size(charge)
	if throwing:
		if target==null:
			cooldown=0.06
			return
	else:
		records.add("Slashes")
		records.best("Slash radius",SLASH_RADIUS*radius_scale)
		slash_charge=charge
		slash_hit=false
		slash_left=SLASH_TIME
	cooldown_duration=attack_interval()
	cooldown=cooldown_duration
	_roll_attack()
	if charge>=0.999 and relic.on(H.GLOVE):critical=true
	if stack_count(Items.BLENDER)>0:
		slash_count=(slash_count+1)%5
		if slash_count==0:
			orbit.extra_cuts=3
			orbit.cut_timer=0.07
	# A swing and all of its axes share one attack roll. Each enemy can
	# trigger that roll once, even when the projectile lands several swings later.
	swing_hits={} if target!=null and patrons and patrons.enabled and not patrons.c.descent.enabled else null
	if target!=null:
		for i in axe_count:
			var spread:=minf(0.34,2.4/axe_count)
			axes.launch(target,(i-(axe_count-1)*0.5)*spread)
			if relic.on(H.MIRROR):
				axes.launch(target,0)
				axes.shots.back().point=relic.double_at+Vector2.UP*16
				axes.shots.back().damage*=0.6
			records.add("Axes thrown")
	if patrons:patrons.attack(charge,aim)
	if not opponent and patrons and patrons.c.descent.enabled and forge.attack(aim,charge):return
	if throwing:return
	# Rotate on the floor first so even diagonal swings keep the 2:1 projection.
	var bearing := (aim/Ground.SCALE).angle()
	var pose := Transform2D(bearing,Vector2.ZERO).scaled(Ground.SCALE*radius_scale)
	pose.origin = $Slash.position
	$Slash.transform = pose
	$Slash.queue_redraw()
	if echo_ready:
		echo_ready=false
		echo_pose=$Slash.global_transform
		echo_damage=slash_damage()*moves.charge_power(slash_charge)
		echo_crit=critical
		echo_right=facing_right
		echo_timer=ECHO_DELAY+SLASH_TIME
		ghost.queue_redraw()
	relic.on_attack(active_slash(),slash_damage()*moves.charge_power(slash_charge))
	_check_slash()


# A projectile or echo can land after another attack has already rolled its crit.
var _attack_override:=-1.0
var swing_hits=null
var active_swing=null

func repeat_contact(enemy) -> bool:
	return active_swing!=null and active_swing.has(enemy.get_instance_id())

func sniper_impact(arc:PackedVector2Array) -> void:
	# Keep the active melee swing and banked perfect dodge independent of this shot.
	var previous:=critical
	var old_lightning:=relic.lightning
	relic.lightning=false
	critical=true
	if patrons:patrons.stance=-1
	_hit_sector(arc)
	if patrons:patrons.stance=0
	relic.lightning=old_lightning
	critical=previous

func axe_impact(arc:PackedVector2Array,shot:Dictionary) -> bool:
	var old_crit:=critical
	var old_lightning:=relic.lightning
	relic.lightning=shot.get("lightning",false)
	critical=shot.crit
	_attack_override=shot.damage
	active_swing=shot.get("swing",null)
	var hit:=_hit_sector(arc,shot.point,axes.RADIUS*shot.size)
	active_swing=null
	_attack_override=-1
	critical=old_crit
	relic.lightning=old_lightning
	return hit


func slash_damage() -> float:
	if _attack_override>=0:return _attack_override
	return roundi(damage/combo_scale*multiplier)*combo_scale if critical else damage


func active_slash() -> PackedVector2Array:
	return $Slash.global_transform * slash_sector if slash_left>0 else PackedVector2Array()


func _check_slash() -> void:
	if slash_charge>=0:
		_attack_override=slash_damage()*moves.charge_power(slash_charge)
		if patrons and patrons.slots[2]==7:_attack_override*=1+patrons.slot(2)
	if patrons:patrons.stance=2 if slash_charge>=0 else 0
	active_swing=swing_hits
	slash_hit=_hit_sector(active_slash())
	active_swing=null
	if patrons:patrons.stance=0
	_attack_override=-1


func _hit_sector(arc:PackedVector2Array,center:=Vector2.ZERO,radius:=0.0) -> bool:
	var court := get_parent()
	if court.waves.active:
		return court.waves.slash(arc,0.0,{},{},center,radius)
	if court.guard_active() or court.in_branch():
		if $"../Route/Crow".ring.active:
			$"../Route/Crow".ring.cut_bubbles(arc)
		var hit_mob:bool=court.waves.mage_summons and court.waves.slash(arc,0.0,{},{},center,radius)
		var connected:bool=$"../Guard".slash(arc) if court.guard_active() else $"../Route/Crow".take_slash(arc)
		if connected:
			court.get_node("HUD/Bars").queue_redraw()
		return connected or hit_mob
	var owl := get_node("../Owl")
	if court.room != Court.Room.ARENA or owl.health <= 0:
		return false
	var box: Rect2 = owl.leg_box()
	var legs := PackedVector2Array([box.position,Vector2(box.end.x, box.position.y),
		box.end,Vector2(box.position.x, box.end.y)])
	if Geometry2D.intersect_polygons(arc,legs).is_empty():
		return false
	var before:float=owl.health
	owl.take_hit(slash_damage()*relic.multiplier(owl,true))
	report_hit(owl,before-owl.health,145+owl.lift)
	return true


func _slash_frame() -> int:
	return clampi(floori(4*(1-slash_left/SLASH_TIME)),0,3)


func _draw_slash() -> void:
	if slash_left<=0:
		return
	var frame:=_slash_frame()
	var head:=TAU*(frame+1)/4
	var fade:=1.0-frame*0.14
	# Two moving crescents trace the perimeter of the same disk used for damage.
	var edge:=Color("ffbd4d") if slash_charge>=0 else Color("89e2ff")
	if patrons:
		var patron:int=patrons.slots[2 if slash_charge>=0 else 0]
		if patron>=0:edge=preload("res://patron_book.gd").tint(patron)
	if slash_charge>=0:
		moves.burst($Slash,SLASH_RADIUS,clampf(1-slash_left/SLASH_TIME,0,1),edge)
		return
	$Slash.draw_arc(Vector2.ZERO,SLASH_RADIUS-1,0,TAU,SLASH_STEPS,Color(edge,fade),2)
	for half in 2:
		var tip:=head+half*PI
		for layer in 2:
			var points:=PackedVector2Array()
			var width: float=(13 if layer==0 else 8)*(1.0-frame*0.17)
			for j in 25:
				points.append(Vector2.from_angle(tip-PI*j/24.0)*SLASH_RADIUS)
			for j in range(23,0,-1):
				var u:=j/24.0
				points.append(Vector2.from_angle(tip-PI*u)*(SLASH_RADIUS-width*sin(PI*u)*(1.4-u)))
			$Slash.draw_colored_polygon(points,Color(edge,0.7) if layer==0 else Color(1,1,1,fade))

func reset_blessings() -> void:
	vitality=0
	dash_bonus=0
	extra_dashes=0
	MAX_FLASKS=3
	potions=3
	inventory_reset.emit()
	sets.counts.fill(0)
	locked_blessings.clear()
	wager=1.0
	slot_power=1.0
	god_mode=false
	reset_passives()
	combo=0
	stacks.clear()
	phoenix_damage=0
	slash_count=0
	phoenix_guard=0
	reprisal=false
	xp_time=0
	shield_delay=0
	critical=false
	_ground()
	orbit.reset()
	_rebuild_stats()
	health=max_health


func stack_count(id: int) -> int:
	return 0 if locked_blessings.has(id) else owned_count(id)

func owned_count(id:int) -> int:
	if id==Items.EGG:
		if get_parent().gauntlet:return 0
		return $"../Life/Nest".bonus_lives-$"../Life/Nest".phoenix_lives
	return stacks.get(id,0)


func grant(id:int,replacing:=-1) -> bool:
	if not set_stack(id,1,replacing):return false
	records.add("Blessings taken")
	return true

# Validate both sides before changing either slot. Rebuild only once so swapping
# two sources of maximum health or shield cannot temporarily lower their cap.
func set_stack(id:int,count:int,replacing:=-1) -> bool:
	if get_parent().gauntlet or not Items.available(id):return false
	count=clampi(count,0,1)
	if count==owned_count(id) or locked_blessings.has(id):return false
	if count>0 and (id in Items.CURSE_IDS or not can_receive(id)):return false
	if replacing>=0:
		if count!=1 or not inventory_full() or stack_count(replacing)<=0:return false
	elif count>0 and inventory_full():return false
	var old_hp:=max_health
	if replacing>=0:_change_item(replacing,0)
	_change_item(id,count)
	if count>0:evolutions.discover("items",str(id))
	_rebuild_stats(id if count>0 else -1)
	health=clampf(health+maxf(0,max_health-old_hp),0,max_health)
	if id==Items.EGG and count>0:_restore_hp(max_health*Items.bonus(id)/100.0)
	if id in [Items.ROCKS,Items.AURA,Items.HORIZON] or replacing in [Items.ROCKS,Items.AURA,Items.HORIZON]:
		orbit.configure()
	records.sample(self)
	return true

func _change_item(id:int,count:int) -> void:
	if id==Items.EGG:
		$"../Life/Nest".bonus_lives=count+$"../Life/Nest".phoenix_lives
		$"../Wasteland".queue_redraw()
		return
	if count==0:
		stacks.erase(id)
	else:
		stacks[id]=count
	if id==Items.PHOENIX:
		var nest:Node=$"../Life/Nest"
		nest.bonus_lives+=count-nest.phoenix_lives
		nest.phoenix_lives=count
	if count==0:_stop_item(id)

func _stop_item(id:int) -> void:
	# Gear can be traded away or temporarily disabled during a proc.
	match id:
		Items.RAZER:bleeds.clear()
		Items.SNIPER:orbit.sniper_charge=0
		Items.RETRIBUTION:reprisal=false
		Items.BLENDER:
			slash_count=0
			orbit.extra_cuts=0
		Items.OVERDRIVE:
			orbit.trail_time=0
			for j in range(orbit.fx.size()-1,-1,-1):
				if orbit.fx[j].has("burn"):orbit.fx.remove_at(j)

func _total(id: int) -> float:
	return stack_count(id)*Items.bonus(id)


func _rebuild_stats(added:=-1) -> void:
	# Compare the final loadout, including both sides of a swap.
	var gained:=Items.Sets.group(added) if added>=0 else -1
	var before:=sets.counts.duplicate()
	sets.rebuild(self)
	var completed:=0
	for group in sets.counts.size():
		# Multiple tiers can be lost together when the Magpie steals gear.
		for tier in range(mini(Items.Sets.maximum(group),before[group]),maxi(2,sets.counts[group]),-1):
			set_lost.emit(group,tier)
		if sets.crest(group):completed|=1<<group
	if gained>=0 and sets.counts[gained]>before[gained] and Items.Sets.threshold(gained,sets.counts[gained]):
		set_activated.emit(gained,sets.counts[gained])
	if regalia!=completed:
		regalia=completed
		if bird==Birds.CHICK and is_node_ready():_set_view(chick_tilt)
	# Fruit increases storage only. Ward gains fill only the new renewable portion.
	var old_ward:=renewable_shield
	renewable_shield=sets.bonus("ward")+_total(Items.WARD)
	max_shield=renewable_shield+_total(Items.FRUIT)
	shield=minf(max_shield,shield+maxf(0,renewable_shield-old_ward))
	defense=sets.bonus("defense")+(_total(Items.SHELL) if xp_time>0 else 0.0)
	var rush:=_total(Items.BOOTS) if xp_time>0 else 0.0
	damage=Birds.DAMAGE[bird]+sets.bonus("damage")+phoenix_damage+_total(0)+_total(Items.BLOOD_EDGE)+ (roundi(_total(Items.FANG)) if xp_time>0 else 0)
	knockback=1+(sets.bonus("push")+_total(1)+_total(Items.GRAVE_TOME))/100
	thorns=_total(2)+sets.bonus("thorns")
	var movement:=maxf(0.4,1+(sets.bonus("move")+_total(3)+rush-10*stack_count(Items.CROOKED_REACH))/100)
	speed=BASE_SPEED*movement
	crit=minf(100,1+sets.bonus("crit")+_total(Items.DEADEYE)+_total(4)+stack_count(Items.FMJ)*Items.FMJ_CRIT)
	luck=_total(5)+sets.bonus("luck")
	dashes_spent=mini(dashes_spent,max_dashes)
	if dashes_spent==0:dash_delay=0
	dash_distance=_base_dash_distance*maxf(0.4,1+dash_bonus+(_total(7)+sets.bonus("dash"))/100-0.15*stack_count(Items.GRAVE_TOME))
	multiplier=1.5+(_total(Items.FMJ)+sets.bonus("crit_damage"))/100
	lifesteal=_total(12)+sets.bonus("drain")
	reach=Birds.REACH[bird]+(sets.bonus("reach")+_total(13)+_total(Items.CROOKED_REACH))/100
	xp_bonus=_total(14)+sets.bonus("xp")
	pickup_range=Items.PICKUP_RADIUS+sets.bonus("pickup")+_total(Items.MAGNET)
	haste=Birds.HASTE[bird]+sets.bonus("haste")+_total(Items.HASTE)
	resolve=_total(16)+sets.bonus("resolve")
	max_health=maxf(20,100+vitality+sets.bonus("hp")+_total(17)-12*stack_count(Items.BLOOD_EDGE))
	regen=sets.bonus("regen")+max_health*(_total(Items.APPLE)+sets.bonus("regen_pct"))/100.0
	records.sample(self)


func attack_interval() -> float:
	var speed_bonus:float=1+haste/100+(resolve/100 if health<max_health*0.5 else 0)
	var rate:float=patrons.haste(speed_bonus) if patrons else speed_bonus
	var interval:float=ATTACK_INTERVAL/rate/(1.5 if relic.on(H.WRAPS) else 1.0)/combo_scale
	if patrons and patrons.enabled and not patrons.c.descent.enabled:
		# Finish the current swing before starting another.
		return maxf(SLASH_TIME,interval)
	return interval


# Relics, boons and Razer all use passive bonuses. Wave mobs already
# get that multiplier in _hit_mob. Callers check target immunity first.
func passive_hit(enemy,amount:float,height:float,bleed:=false) -> void:
	var waves=get_parent().waves
	if "hp" in enemy:
		var index:int=waves.mobs.find(enemy)
		if index>=0:waves._hit_mob(index,amount,0.0,true,bleed)
		return
	var before:float=enemy.health
	amount*=relic.multiplier(enemy)
	if waves.active:enemy.apply_damage(amount)
	elif enemy==$"../Owl":enemy.take_hit(amount)
	elif enemy==$"../Guard" or enemy==$"../Route/Crow" or enemy==$"../Route/Crow".partner():
		enemy.set_hp(before-amount)
	else:return
	report_hit(enemy,before-enemy.health,height,true,bleed)

func _tick_bleeds(delta:float) -> void:
	var court:=get_parent()
	var amount:float=_total(Items.RAZER)*(1+sets.bonus("affliction")/100)
	for id in bleeds.keys():
		var wound:Dictionary=bleeds[id]
		var enemy=instance_from_id(id)
		if court.cleared or not relic.valid(enemy):
			bleeds.erase(id)
			continue
		# Don't spend ticks while a boss is untargetable.
		if (not court.waves.active or "hp" not in enemy) and not axes.can_track(enemy,INF):continue
		wound.left-=delta
		if wound.left>0.000001:continue
		wound.left+=BLEED_INTERVAL
		wound.ticks-=1
		if wound.ticks<=0:bleeds.erase(id)
		passive_hit(enemy,amount,wound.height,true)
		if not is_physics_processing():return

func report_hit(enemy: Node2D,dealt: float,height: float,passive:=false,bleed:=false) -> void:
	if dealt<=0:
		return
	var id:=enemy.get_instance_id()
	var proc:=not passive and not repeat_contact(enemy)
	if proc and active_swing!=null:active_swing[id]=true
	if relic.id>=0:relic.on_hit(enemy,dealt,not proc)
	var dead:bool=(enemy.hp if "hp" in enemy else enemy.health)<=0
	if dead:
		bleeds.erase(id)
	elif proc and stack_count(Items.RAZER)>0:
		# Refresh duration without postponing a tick on rapid attacks.
		if not bleeds.has(id):bleeds[id]={"left":BLEED_INTERVAL}
		bleeds[id].ticks=BLEED_TICKS
		bleeds[id].height=height
	# Poison buildup on this same hit must see the Razer wound.
	if patrons and (dead or proc):patrons.hit(enemy,not proc)
	records.hit(dealt,passive)
	if critical and proc:add_combo("CRITICAL")
	# Leave space above the enemy for active boon badges.
	var tick_height:=height
	if patrons and patrons.states.has(id):tick_height+=25
	var tick_at:Vector2=enemy.global_position+Vector2.UP*tick_height
	if enemy==$"../Route/Crow" and enemy.ring.active:
		if passive:
			tick_at=enemy.ring.center+Vector2.UP*(170 if enemy.ring.stage_three else 108)
		elif not enemy.ring.in_intro():
			enemy.flash=0.12
	get_parent().damage_ticks.emit(tick_at,dealt,critical and not passive,bleed,passive)
	if health>0 and not passive:
		_restore_hp(dealt*lifesteal/100)
	if dead and enemy.get_parent()!=get_parent().waves:
		var crow=$"../Route/Crow"
		var corvus:bool=crow.echoes!=null and (enemy==crow or enemy in crow.echoes.copies)
		if corvus and (crow.health>0 or crow.partner()):return
		if enemy==$"../Owl" or enemy==crow or corvus:records.add("Bosses slain")
		evolutions.record_kill(self)
		if enemy==$"../Route/Crow" and enemy.magpie:return
		get_parent().house.drop(enemy.position,0.02 if enemy==$"../Guard" else 0.25)


func _ground() -> void:
	forge.reset()
	moves.cancel()
	dash_left=0
	queued_dash=Vector2.ZERO
	$Dash.hide()

func reset_dashes() -> void:
	_ground()
	dashes_spent=0
	dash_delay=0
	meteor_hits.clear()

func _recharge_dash(delta:float) -> void:
	if dash_left>0 or dashes_spent==0:return
	dash_delay-=delta
	while dash_delay<=0.000001 and dashes_spent>0:
		dashes_spent-=1
		dash_delay=dash_delay+DASH_DELAY if dashes_spent>0 else 0.0

func _start_dash() -> void:
	dash_direction=queued_dash
	queued_dash=Vector2.ZERO
	if dashes_spent>=max_dashes:return
	moves.cancel()
	dashes_spent+=1
	dash_delay=DASH_DELAY
	dash_origin=position
	dash_left=dash_duration
	if not opponent and patrons and patrons.c.descent.enabled:forge.dash_start()
	dash_rewarded=false
	meteor_hits.clear()
	slash_left=0
	$Slash.queue_redraw()
	push_left=0
	_face(dash_direction)
	last_direction=dash_direction
	records.add("Dashes")
	$Standing.hide()
	$Runner.hide()
	$Dash.show()

func _advance_dash(delta:float) -> void:
	var start:=position
	dash_left=maxf(0,dash_left-delta)
	var progress:=1.0-dash_left/dash_duration
	var travel:=1.0-pow(1.0-progress,1.6)
	if forge.slots[3]>=0:forge.dash_step(progress,travel)
	else:position=_bounded(dash_origin+dash_direction*dash_distance*travel*(1+0.4*patrons.power(6,3) if patrons else 1.0))
	$Dash.frame=(FRAMES_PER_DIRECTION if facing_right else 0)+[3,3,5,6][mini(3,int(progress*4))]
	dash_wake.queue_redraw()
	if stack_count(Items.METEOR)>0 and not battlefield().cleared:
		orbit.meteor(start,position,_total(Items.METEOR)/100,meteor_hits)
		if not is_physics_processing():return
	if dash_left<=0:
		if patrons:patrons.travel(dash_origin,position,3)
		push_duration=0.1
		push_cooldown=maxf(push_cooldown,push_duration)
		_displace(Vector2.ZERO)

func _draw_dash() -> void:
	var offset:=(dash_origin-position).limit_length(22).round()
	if offset==Vector2.ZERO or dash_left<=0:return
	var tint:=Color("ff8835") if stack_count(Items.METEOR)>0 else Color("99eaff")
	tint.a=0.22*smoothstep(0.0,0.3,dash_left/dash_duration)
	var source:=Rect2($Dash.frame*64,0,64,64)
	dash_wake.draw_texture_rect_region($Dash.texture,Rect2(offset-Vector2(32,32),Vector2(64,64)),source,tint)
