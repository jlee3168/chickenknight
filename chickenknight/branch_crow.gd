extends "res://assassin_art.gd"

const Ground := preload("res://floor_metric.gd")
const Ring := preload("res://mage_ring.gd")
var ring: Ring
var defeat := preload("res://mage_defeat.gd").new()

const PoseClock := preload("res://pose_clock.gd")
const Spell := preload("res://mage_orb.gd")
var spell: Spell
var casts:Array[Spell]=[]
const FIRST_SUMMON:=0.35
const SUMMON_INTERVAL:=5.0
var summon_left:=FIRST_SUMMON
var max_health := 0
# The fight uses a 100 HP phase script, but each final twin has its own bar.
var max_hp:float:
	get:return Echoes.TWIN_HP if echoes and echoes.final_pair else max_health
var health := 0.0
var assassin := false
const AvianArt := preload("res://avian_art.gd")
const AvianDeath:=preload("res://avian_death.gd")
const Lunge:=preload("res://avian_lunge.gd")
var lunge:Lunge
const Magpie:=preload("res://magpie.gd")
var magpie:Magpie
var avian := false
var armor:=ShaderMaterial.new()
var dragging := false
var drag_tick := 0.0
const STRIDE := [0,1,2,1,0,3,4,3]
static var knight_idle:Array[ImageTexture]=[]
static var knight_frames:Array[ImageTexture]=[]
const Falcon:=preload("res://falcon.gd")
var falcon:Falcon
var veyra:Node2D
const Aurelius:=preload("res://aurelius.gd")
var aurelius:Aurelius
const StaffFight:=preload("res://garden_staff.gd")
var staff_fight:StaffFight
const Echoes:=preload("res://garden_echo.gd")
var echoes:Echoes
var reveal:Reveal
var twin
var phantom:=false

func _remove_twin() -> void:
	if twin:
		twin.hide()
		twin.clear_shadows()
		twin.queue_free()
		twin=null

func _start_duet(split:bool) -> void:
	player.evolutions.discover("foes","assassin_twin" if split else "assassin_jade")
	if not twin:
		twin=get_script().new()
		twin.phantom=true
		get_parent().add_child(twin)
		twin.set_physics_process(false)
		twin.spawn(position,true)
		twin.shadow_ink.set_shader_parameter("phantom",true)
	twin.clear_shadows()
	twin.material=twin.shadow_ink
	twin.shadow_ink.set_shader_parameter("scatter",0.0)
	twin.shadow_ink.set_shader_parameter("shade",0.0)
	twin.moves=Moves.new()
	twin.moves.phase_two=true
	twin.moves.att3_enabled=true
	reveal=Reveal.new()
	reveal.split=split
	reveal.begin(self)
	if not split:twin.reveal=reveal

func _start_pair_att50() -> void:
	moves.start_att50(self)
	twin.moves.start_att50(twin)
	twin.moves.time=-0.32

func _wisps() -> void:
	var t:=PoseClock.sample(age)
	var lift:float=moves.kit.lift if moves.kit else 0
	for i in 4:
		draw_circle(Vector2(0,-61-lift),54+i*10,Color(0.08,1,0.53,0.045))
	for i in 19:
		var u:=fposmod(t*(0.66+0.06*(i%4))+i*0.618,1)
		var side:=1 if i%2 else -1
		var root:=Vector2(side*(16+i*13%38),-10-i*23%92-lift)
		var prev:=root
		for j in 6:
			var a:=u*(j+1)/6.0
			var point:=(root+Vector2(side*a*21+sin(9*a+i+t*3)*7,-78*a)).round()
			draw_line(prev,point,Color(0.08,1,0.52,(1-u)*0.42),7-j)
			prev=point
		draw_rect(Rect2(prev,Vector2(3,4)),Color(0.4,1,0.73,1-u))

const Echo:=preload("res://assassin_echo.gd")
var shadows:Array[Echo]=[]
var shadow_ink:=ShaderMaterial.new()

func clear_shadows() -> void:
	for ghost in shadows:
		ghost.hide()
		ghost.queue_free()
	shadows.clear()
	material=null

func leave_shadow(keep:bool) -> void:
	for ghost in shadows:
		if ghost.fade<0:ghost.fade=0
	if keep:
		var ghost:=Echo.new()
		add_child(ghost)
		ghost.capture(self)
		shadows.append(ghost)

func advance_shadows(delta:float) -> void:
	for i in range(shadows.size()-1,-1,-1):
		var ghost:=shadows[i]
		ghost.advance(delta)
		if ghost.is_queued_for_deletion():shadows.remove_at(i)

func feather_burst(at:Vector2, progress:float, angle:float) -> void:
	var t:=floorf(progress*9)/9.0
	if t<=0 or t>=1:return
	draw_set_transform((at-global_position)/scale)
	for j in 22:
		var dir:=Vector2.from_angle(j*2.4+angle)
		var origin:=Vector2(24*sin(j*8.7),-14-(j*17)%87)
		var tip:=origin+dir*Vector2(1,0.65)*(45+j%6*11)*t+Vector2(0,44*t*t-22*t)
		var axis:=Vector2.from_angle(angle+j*1.7+t*(5+j%4))
		_feather(tip.round(),(tip+axis*(25+j%9)*(1-t)).round(),4,BLACK,BLUE,2)
	draw_set_transform(Vector2.ZERO)

func _shadow_pose() -> void:
	var vanish:bool=moves.state==Moves.State.ATT50
	if moves.shadow_run:
		material=shadow_ink
		shadow_ink.set_shader_parameter("shade",smoothstep(0,0.23,moves.time) if vanish else 0.82 if moves.state==Moves.State.ATT2_CHARGE else 0.48)
		shadow_ink.set_shader_parameter("scatter",smoothstep(0.08,0.4,moves.time) if vanish else 0.0)
		if vanish:feather_burst(global_position,moves.time/moves.FADE_INTO_SHADOW,moves.aim)
	else:
		material=null
		if moves.state==Moves.State.RECOIL and moves.index==moves.SHADOW_COUNT:
			feather_burst(global_position,moves.time/Echo.LIFE,moves.aim)
	for ghost in shadows:
		if ghost.fade>0.1:feather_burst(ghost.global_position,(ghost.fade-0.1)/Echo.LIFE,ghost.moves.blade)

var radii := Vector2.ZERO
var hurtbox := Rect2()
var age := 0.0
var last_pose:=Vector3i(-1,-1,-1)
var flash := 0.0



func _ready() -> void:
	shadow_ink.shader=preload("res://assassin_shadow.gdshader")
	player=$"../../Player"
	for i in Ring.CASTERS:
		var cast:=Spell.new()
		casts.append(cast)
		add_child(cast)
	spell=casts[0]
	ring = Ring.new()
	add_child(ring)
	add_child(defeat)


func _unhandled_key_input(event:InputEvent) -> void:
	if magpie and magpie.state==Magpie.OFFER and not get_tree().paused and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_Y,KEY_N]:
		magpie.choose(self,event.keycode==KEY_Y)
		get_viewport().set_input_as_handled()

func clear() -> void:
	if echoes:echoes.clear()
	echoes=null
	staff_fight=null
	aurelius=null
	if veyra:
		veyra.hide()
		veyra.queue_free()
		veyra=null
	if magpie:
		magpie.reset(self)
		magpie=null
	if lunge and lunge.cinematic:lunge.cinematic.finish(self)
	avian=false
	lunge=null
	if falcon:
		if falcon.kick:falcon.kick.finish(self)
		falcon.hide()
		falcon.queue_free()
		falcon=null
	_remove_twin()
	if reveal:
		reveal.unlock(self)
		reveal=null
	clear_shadows()
	defeat.cancel()
	ring.stop(self)
	health = 0
	hide()


func spawn(at: Vector2, is_assassin: bool,peregrine:=false) -> void:
	ring.stop(self)
	summon_left=FIRST_SUMMON
	position = at
	assassin = is_assassin
	avian=get_parent().court.room==get_parent().court.Room.AVIAN
	moves = Moves.new() if assassin else null
	scale=Vector2.ONE*get_parent().court.boss_scale
	max_health = get_parent().court.boss_hp
	health = max_health
	age = 0
	last_pose=Vector3i(-1,-1,-1)
	mask_side = 1.0
	flash = 0
	radii = (Ground.ASSASSIN_RADII if assassin else Ground.MAGE_RADII)*scale
	hurtbox = Ground.ASSASSIN_BOX if assassin else Ground.MAGE_BOX
	if get_parent().court.room==get_parent().court.Room.GARDEN:
		scale=Vector2.ONE
		radii=Vector2(30,15)
		hurtbox=Rect2(-29,-55,58,57)
		staff_fight=StaffFight.new()
	elif get_parent().court.room==get_parent().court.Room.AURELIUS:
		scale=Vector2.ONE
		aurelius=Aurelius.new()
		player.z_index=2
		radii=Vector2(32,16)
		hurtbox=Rect2(-30,-55,60,57)
	elif get_parent().court.room==get_parent().court.Room.VEYRA:
		# Full pixel scale for the sprite, collision and hurtbox in Olympus.
		scale=Vector2.ONE
		veyra=preload("res://veyra.gd").new()
		veyra.scale=Vector2.ONE*2
		add_child(veyra)
		radii=Vector2(32,16)*scale
		hurtbox=Rect2(-28,-52,56,54)
	elif get_parent().court.room==get_parent().court.Room.MAGPIE:
		magpie=Magpie.new(self)
		radii=Vector2(22,11)*scale
		hurtbox=Rect2(-20,-37,40,40)
	elif avian:
		armor.shader=preload("res://avian_armor.gdshader")
		armor.set_shader_parameter("fury",0.0)
		material=armor
		lunge=Lunge.new()
		if knight_frames.is_empty():
			knight_frames=AvianArt.frames()
			knight_idle=AvianArt.idle_frames()
		dragging=false
		drag_tick=0
		radii=Vector2(20,10)*scale
		hurtbox=Rect2(-18,-35,36,37)
	elif peregrine:
		scale*=Falcon.BODY_SCALE
		falcon=Falcon.new()
		add_child(falcon)
		radii=Vector2(34,17)*scale
		hurtbox=Rect2(-28,-48,56,50)
	modulate = Color.WHITE
	self_modulate = Color.WHITE
	show()
	queue_redraw()


func partner():
	return echoes.partner() if echoes else null

func take_slash(sector: PackedVector2Array) -> bool:
	var other=partner()
	var hit_other:bool=other!=null and _overlaps(sector,other.global_position)
	if hit_other:
		var hp:float=other.health
		other.set_hp(hp-player.slash_damage()*player.relic.multiplier(other,true))
		player.report_hit(other,hp-other.health,85)
	if health<=0:return hit_other
	if ring.active and not ring.stage_three:
		for i in ring.copies.size():
			var copy := ring.copies[i]
			if copy.visible and _overlaps(sector,copy.global_position):
				ring.disperse(i)
	if not _overlaps(sector,global_position):return hit_other
	if aurelius and aurelius.attack.counter(self):return true
	var before:=health
	set_hp(health-player.slash_damage()*player.relic.multiplier(self,true))
	player.report_hit(self,before-health,142 if assassin else 112 if avian else 85)
	return true


func encounter_active() -> bool:
	if partner() or (echoes and echoes.departure):return true
	if aurelius and aurelius.departing:return true
	if veyra and veyra.reveal:return true
	if magpie:return magpie.state!=Magpie.DONE
	if avian:return health>0 or lunge.cinematic!=null
	return health>0 or defeat.visible

func avian_protected() -> bool:
	return avian and (lunge.cinematic!=null or lunge.rupture!=null)

func avian_lift() -> float:
	if not avian:return 0.0
	return lunge.rupture.height() if lunge.rupture else 0.0

func veyra_airborne() -> bool:
	return veyra != null and veyra.crowned and veyra.hatch.height() > 0

# Shared by hitboxes, targeted attacks and status ticks. Health belongs
# to the individual body, since a surviving twin can outlive the main one.
func vulnerable() -> bool:
	if ring.in_intro() or (echoes and echoes.casting):return false
	if aurelius and (aurelius.transitioning() or aurelius.airborne()):return false
	if veyra and (veyra.reveal or veyra_airborne()):return false
	if (magpie and magpie.protected()) or avian_protected() or phantom or reveal or (falcon and (falcon.kick or falcon.rain)) or (assassin and moves.intangible()):return false
	return true

func _overlaps(sector: PackedVector2Array,at: Vector2) -> bool:
	if not vulnerable():return false
	var box := Rect2(at+(hurtbox.position+Vector2.UP*avian_lift())*scale,hurtbox.size*scale)
	var shape := PackedVector2Array([box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)])
	return not Geometry2D.intersect_polygons(sector,shape).is_empty()


func set_hp(value: float, dev_override:=false) -> void:
	if echoes and echoes.casting:return
	if aurelius and aurelius.transitioning():return
	if veyra and veyra.reveal:return
	if not dev_override and (veyra_airborne() or (aurelius and aurelius.airborne())) and value<health:return
	if (lunge and lunge.cinematic) or phantom or reveal or (falcon and (falcon.kick or (falcon.rain and not dev_override))):return
	if avian_protected() and not dev_override:return
	if magpie and magpie.protected() and not dev_override:return
	var previous := health
	health = clampf(value,0,max_health)
	if health<0.00001:
		health=0
	if staff_fight:
		flash=0.12
		if dev_override and health==0 and echoes and echoes.final_pair:
			if partner():
				if previous>0:echoes.fallen(self,position)
				partner().set_hp(0)
			else:echoes.fallen(self,position)
			return
		if dev_override and echoes and (echoes.final_pair or health>75 or health==0):
			echoes.clear()
			echoes=null
			staff_fight=StaffFight.new()
		if not (dev_override and health==0):
			var split:bool=health<=25 and (dev_override or (echoes!=null and not echoes.final_pair))
			if split or (not echoes and health<=75):
				if not dev_override:health=25 if split else 75
				staff_fight=StaffFight.new()
				if not echoes:echoes=Echoes.new()
				echoes.begin(self,split)
				staff_fight.side=echoes.look
		visible=health>0
		if previous>0 and health==0 and echoes and echoes.final_pair:
			echoes.fallen(self,position)
		get_parent().court.get_node("HUD/Bars").queue_redraw()
		return
	if aurelius:
		flash=0.12
		if previous>50 and health<=50 and (health>0 or not dev_override):
			if not dev_override:health=50
			aurelius.begin_reveal(self)
		elif previous>25 and health<=25 and aurelius.awake and not dev_override:
			health=25
		elif health>25 and previous<=25 and aurelius.awake:
			aurelius.attack=preload("res://aurelius_twins.gd").new()
		if health>50 and aurelius.awake:
			aurelius=Aurelius.new()
		if health==0 and previous>0:aurelius.depart(self)
		visible=health>0 or aurelius.departing
		get_parent().court.get_node("HUD/Bars").queue_redraw()
		return
	if veyra:
		if previous>25 and health<=25 and (veyra.crowned or dev_override) and (health>0 or not dev_override):
			if not dev_override:health=25
			veyra.start_fusion()
		elif health>25 and veyra.stage_four:
			veyra.stage_four=false
			veyra.hatch=preload("res://veyra_crosshatch.gd").new()
		if health>50 and veyra.crowned:
			veyra.crowned=false
			veyra.armored=health<=80
		if health>80 and veyra.armored:
			veyra.armored=false
			veyra.volley=preload("res://veyra_volley.gd").new()
		if veyra.stage_four:flash=0.12
		elif previous>50 and health<=50 and (health>0 or not dev_override) and (veyra.armored or dev_override):
			if not dev_override:health=50
			veyra.start_crown()
		elif previous>80 and health<=80 and (health>0 or not dev_override):
			if not dev_override:health=80
			veyra.start_reveal()
		else:flash=0.12
		if previous>0 and health==0 and veyra.stage_four:
			veyra.depart(false)
		visible=health>0 or veyra.reveal!=null
		get_parent().court.get_node("HUD/Bars").queue_redraw()
		return
	if magpie:
		if previous>0 or health>0:magpie.health_changed(self,dev_override)
		return
	if avian:
		var fury:=clampf(1.0-2.0*health/max_health,0,1)
		armor.set_shader_parameter("fury",fury)
		if health==0 and previous>0:
			lunge=Lunge.new()
			lunge.cinematic=AvianDeath.new()
			lunge.cinematic.begin(self)
			return
		var threshold:=max_health*0.75
		var storm:float=max_health*get_parent().court.heat.threshold(0.5)
		if health>0 and health<=storm and previous>storm:
			lunge=Lunge.new()
			lunge.tempo=1.0+0.4*fury
			player.evolutions.discover("foes","avian_storm")
			lunge.begin_rush(self)
			dragging=false
			queue_redraw()
			return
		if health>storm and previous<=storm:
			lunge=Lunge.new()
			if health<=threshold:lunge.boost=1.2
		if health>0 and health<=threshold and previous>threshold:
			var count:=lunge.attacks
			lunge=Lunge.new()
			lunge.attacks=count
			player.evolutions.discover("foes","avian_rage")
			lunge.cinematic=Lunge.Awakening.new()
			lunge.cinematic.begin(self)
			queue_redraw()
			return
		if health>threshold and lunge.boost>1:lunge=Lunge.new()
		lunge.tempo=1.0+0.4*fury
		flash=0.12
		visible=health>0
		queue_redraw()
		return
	if not assassin and not falcon and health<=max_health*0.60:
		get_parent().court.waves.dismiss_mages_guard()
	if health==0 and previous>0 and not assassin and not falcon:
		defeat.begin(self)
		return
	if not ring.active:flash = 0.12
	if assassin:
		if health<=0 or (health>max_health*0.5 and moves.phase_two):
			_remove_twin()
			clear_shadows()
			moves=Moves.new()
		elif health<=max_health*get_parent().court.heat.threshold(0.25) and not moves.enchanted:
			_start_duet(false)
		elif moves.enchanted and health>max_health*get_parent().court.heat.threshold(0.25):
			# Dev HP controls can restore the twin phase after the sacrifice.
			_start_duet(true)
		elif health<=max_health*0.5 and not moves.phase_two:
			_start_duet(true)
	if falcon:
		if health<=0 or dev_override:falcon.reset_cycle()
		falcon.enter_phase(self,3 if health<=roundi(max_health/3.0) else 2 if health<=roundi(max_health*2.0/3) else 1)
		if falcon.kick:flash=0
	elif not assassin:
		if health>0 and health<=max_health*get_parent().court.heat.threshold(0.30):
			if not ring.stage_three:
				player.evolutions.discover("foes","choir")
				ring.begin_three(self)
		elif health>0 and health<=max_health*0.60:
			if ring.stage_three:ring.stop(self)
			if not ring.active:
				spell.reset()
				player.evolutions.discover("foes","mirror")
				ring.begin(self)
		elif ring.active:
			ring.stop(self)
			summon_left=FIRST_SUMMON
			position = Vector2.ZERO
	if assassin:
		moves.att3_enabled=health>0 and health<=max_health*0.75
		if moves.att3_enabled and not moves.enchanted:
			player.evolutions.discover("foes","assassin_fence")
	if health == 0:
		spell.reset()
		player.modulate = Color.WHITE
		hide()
	queue_redraw()


func status_speed(body) -> float:
	return player.patrons.slow(body) if player.patrons else 1.0

func _physics_process(delta: float) -> void:
	if staff_fight:
		if not get_parent().intro and encounter_active() and player.health>0:
			var dt:float=delta*player.relic.slow()
			if echoes and echoes.final_pair:dt*=Echoes.SPEED
			if health>0 and (not echoes or not echoes.casting):staff_fight.step(self,dt*status_speed(self))
			if echoes:echoes.step(self,delta if echoes.casting else dt)
			queue_redraw()
		return
	if aurelius:
		if not get_parent().intro and (health>0 or aurelius.departing) and player.health>0:
			if aurelius.transitioning():
				aurelius.reveal.step(self,delta)
				return
			aurelius.attack.step(self,delta*player.relic.slow()*status_speed(self))
			queue_redraw()
		return
	if veyra and veyra.reveal:
		veyra.reveal.step(self,delta)
		return
	var real_dt:=delta
	delta*=player.relic.slow()*status_speed(self)
	if veyra:
		if not get_parent().intro and health>0 and player.health>0:
			var move=veyra.hatch if veyra.crowned else veyra.volley if veyra.armored else veyra.attack
			# The crowned attack and recovery cycle is timed in gameplay seconds.
			move.step(self,delta if veyra.crowned else delta*get_parent().court.boss_rate)
			veyra.refresh_pose(delta)
		return
	if magpie:
		if not get_parent().intro and player.health>0 and magpie.state!=Magpie.DONE:
			magpie.advance(self,delta)
		return
	if lunge and lunge.cinematic:
		lunge.cinematic.advance(self,delta)
		if not lunge.cinematic and player.health<=0:get_parent().court.lose_life()
		return
	if reveal:
		reveal.time+=delta
		if reveal.split:reveal.sidestep(self)
		else:reveal.sacrifice(self)
		if reveal.time>=(Reveal.SPLIT_END if reveal.split else Reveal.END):
			reveal.finish(self)
			reveal=null
		return
	if falcon and falcon.kick:
		falcon.kick.advance(self,delta)
		return
	if defeat.visible:
		defeat.advance(self,delta)
		return
	if health<=0 or player.health<=0 or get_parent().intro:
		return
	if avian:
		if lunge.advance(self,delta):
			dragging=false
			return
		var court=get_parent().court
		var old:=position
		var gap:=Ground.distance(position,player.position)
		var pace:=minf(lunge.walk_speed()*delta*court.boss_rate*court.heat.movement(),maxf(0,gap-120*scale.x))
		position=Ground.advance(position,player.position,pace)
		dragging=old.distance_squared_to(position)>0.0001
		if dragging:
			drag_tick+=Ground.distance(old,position)/35.0
			if absf(player.position.x-position.x)>32:
				mask_side=-signf(player.position.x-position.x)
		return
	if not ring.in_intro():delta*=get_parent().court.boss_rate
	if falcon:
		falcon.step(self,delta)
	elif ring.active:
		ring.step(self,delta)
	elif not assassin:
		var wave=get_parent().court.waves
		# Count active combat time independently of the spell and slow clocks.
		summon_left-=real_dt
		if summon_left<=0.000001:
			summon_left+=SUMMON_INTERVAL
			wave.raise_mages_guard(position)
		if wave.mage_summons:
			wave.advance_mobs(real_dt,real_dt*player.relic.slow()*get_parent().court.boss_rate)
			if player.health<=0:return
		spell.step(self,delta,1.0)
	else:
		moves.step(self,delta)
		if twin and player.health>0:
			twin.moves.step(twin,delta)


func _process(delta: float) -> void:
	if not visible or defeat.visible:
		return
	if magpie and magpie.frozen():return
	if lunge and (lunge.cinematic is AvianDeath or lunge.cinematic is Lunge.Awakening or lunge.cinematic is Lunge.Ascent):return
	z_index = 5 if (reveal and not phantom) or (echoes and echoes.casting) else 1 if player.position.y < global_position.y else 0
	flash = maxf(0,flash-delta)
	self_modulate = Color(1.6,0.55,0.55) if flash>0 else Color.WHITE
	if staff_fight:return
	if aurelius:
		if not get_parent().intro and aurelius.advance(delta):queue_redraw()
		return
	if veyra:
		veyra.self_modulate=self_modulate
		veyra.show_hitbox($"../../Owl".dev_mode and not veyra_airborne(),hurtbox)
		return
	if falcon:
		falcon.self_modulate=self_modulate
		falcon.debug_hitbox=not falcon.kick and not falcon.rain and $"../../Owl".dev_mode and not get_parent().court.impact_frame
		return
	if get_parent().intro:
		return
	age += delta
	if magpie:return
	var pose:Vector3i
	if avian:
		if lunge.phase==Lunge.Phase.WALK:
			pose=Vector3i(int(mask_side),PoseClock.frame(drag_tick) if dragging else -1,PoseClock.frame(age))
		else:
			# Fast blade frames need finer sampling than the walking cycle.
			pose=Vector3i(2,lunge.phase,int(lunge.time*60))
	elif reveal:
		pose=Vector3i(-2,0,PoseClock.frame(reveal.time))
	elif assassin:
		pose=moves.pose_stamp()
	else:
		# Staff contact gets its own frame even between idle ticks.
		var tick:=ring.pose_tick if ring.active else PoseClock.frame(age)
		pose=Vector3i(-3,int(spell.slam_time()>=0),tick)
	if pose!=last_pose:
		last_pose=pose
		queue_redraw()


func _draw() -> void:
	if staff_fight:
		if not get_parent().intro:
			if echoes and echoes.casting:
				echoes.draw(self,get_parent().court.garden)
				return
			staff_fight.draw(self,get_parent().court.garden)
			if $"../../Owl".dev_mode:draw_rect(hurtbox,Color("ff53d2"),false,2)
		return
	if aurelius:
		aurelius.draw(self,get_parent().intro)
		if $"../../Owl".dev_mode and not get_parent().intro and not aurelius.transitioning() and not aurelius.airborne():draw_rect(hurtbox,Color("ff53d2"),false,2)
		return
	if veyra and (not veyra.reveal or veyra.reveal.get_script()==preload("res://veyra_crown.gd") or veyra.reveal.time<veyra.reveal.STRIKE) and veyra.t>=veyra.STRIKE and not get_parent().court.impact_frame:
		draw_set_transform(Vector2.ZERO,0,Vector2(1,0.34))
		draw_circle(Vector2.ZERO,43,Color("3a274563"))
		draw_circle(Vector2.ZERO,31,Color("30203f63"))
	if defeat.visible or falcon or veyra:
		return
	var intro = get_parent().intro
	if magpie:
		magpie.draw(self)
		return
	if intro and avian:
		intro.Rift.draw(self,intro.time)
		return
	if intro and assassin:
		intro.reveal(self)
		return
	var tick := ring.pose_tick if ring.active else PoseClock.frame(age)
	var breath := roundi(sin(tick*PI/10))
	var impact: bool = get_parent().court.impact_frame
	if lunge and lunge.cinematic is AvianDeath:
		lunge.draw(self,impact)
		return
	if not impact:
		draw_set_transform(Vector2.ZERO,0,Vector2(1,0.25))
		draw_circle(Vector2.ZERO,radii.x/scale.x+4,Color("090714b0"))
	draw_set_transform(Vector2.ZERO)
	if phantom and not impact and not (moves.state==Moves.State.ATT50 and moves.time>0.18):_wisps()
	if reveal and not reveal.split:
		reveal.draw(self)
		return
	if avian and (lunge.cinematic or lunge.magic_blade or lunge.phase!=Lunge.Phase.WALK):
		lunge.draw(self,impact)
	elif avian:
		var stride:=PoseClock.frame(drag_tick)
		var step:int=STRIDE[stride%STRIDE.size()] if dragging else 0
		draw_set_transform(Vector2.ZERO,0,Vector2(mask_side,1))
		var tip:=Vector2(AvianArt.SCRAPE)*2+Vector2(-34,-104)
		if not impact:
			draw_line(tip-Vector2(66,0),tip,Color("100e1b66"),4)
		var sprite:=knight_frames[3*step+breath+1] if dragging else knight_idle[(tick >> 1)%knight_idle.size()]
		draw_texture_rect(sprite,Rect2(-35,-104,192,124),false)
		if dragging and not impact:
			for i in 3:
				var t:=(stride+i*2)%7
				var spark:=tip+Vector2(t*3,-t*(6-t)*0.8+i)
				draw_rect(Rect2(spark.round(),Vector2(3,2)),Color("ffe9a2") if t<3 else Color("df7733"))
	elif assassin:
		_shadow_pose()
		if phantom and not moves.shadow_run:
			material=shadow_ink
			shadow_ink.set_shader_parameter("shade",0.0)
			shadow_ink.set_shader_parameter("scatter",0.0)
		if moves.kit:
			var bob:=breath+moves.kit.bob()
			_assassin(bob,tick,moves.kit.stance())
			moves.kit.draw_weapon(self,bob,impact)
			if not impact:moves.kit.draw_fx(self)
		else:
			var bob := breath+moves.crouch()-roundi(absf(side_step)*9)
			_assassin(bob,tick,moves.stance())
			moves.rapier(self,bob,impact)
			_blade()
	else:
		var charge := ring.eye_charge() if ring.active and not ring.stage_three else spell.eye_charge()
		var t := spell.slam_time()
		if ring.active:
			charge=maxf(charge,spell.pulse_charge())
		_mage(breath,tick,ring.lift if ring.active else 0,ring.facing if ring.active else 1,charge,t,spell.staff_pose(t))
	draw_set_transform(Vector2.ZERO)
	if not avian_protected() and not phantom and $"../../Owl".dev_mode and not impact and not (assassin and moves.intangible()):
		draw_rect(Rect2(hurtbox.position+Vector2.UP*avian_lift(),hurtbox.size),Color("ff53d2"),false,2)
		if ring.active:
			for copy in ring.copies:
				if copy.visible:
					draw_rect(Rect2(copy.position+hurtbox.position,hurtbox.size),Color("ff53d2"),false,2)
