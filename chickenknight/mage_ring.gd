extends Node2D

const PoseClock:=preload("res://pose_clock.gd")
var pose_tick:=-1
const Spell:=preload("res://mage_orb.gd")
const CASTERS := 4
const CAST_DELAY := 0.6
var stage_three := false
const PERIOD := Spell.WAVE_PERIOD
const SLAM := 6.6
const HOLD := SLAM-Spell.WAVE_CHARGE
const VOLLEYS := 2
const ORBIT_SPEED := TAU/48.0
var angle := 0.0
var facing := 1.0
var pops: Array[Dictionary] = []
const RADIUS := 156.0
const STAFF := Vector2(27,-54)
const CHARGE := 0.95
const FIRE := 1.35
const COUNT := 6
const SPLIT_GAP := 0.22
const TRAVEL := 0.55
const RISE := 0.65
const OUTER_RADIUS := RADIUS*2
const CHOIR_INTRO := TRAVEL+(CASTERS-1)*SPLIT_GAP+0.38
const INTRO := RISE+(COUNT-2)*SPLIT_GAP+TRAVEL+0.12
const CAST_PERIOD := 2.0
var lift := 0.0
var start := Vector2.ZERO
var trails: Array[ImageMage] = []
var active := false
var center := Vector2.ZERO
var real_slot := 0
var timer := 0.0
var copies: Array[ImageMage] = []
var bubbles: Array[Dictionary] = []
var dispersed := {}
var returning := {}
var smoke: Array[Dictionary] = []
const BUBBLE_RADIUS := 11

class ImageMage extends "res://crow_art.gd":
	var tick := 0
	var height := 0.0
	var charge := 0.0
	var ghost := false
	var direction := 1.0
	var cast_time := -4.0
	var rod := Transform2D.IDENTITY

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO,0,Vector2(1,0.25))
		if not ghost:
			draw_circle(Vector2.ZERO,21,Color("090714b0"))
		draw_set_transform(Vector2.ZERO)
		_mage(roundi(sin(tick*PI/10)),tick,height,direction,charge,cast_time,rod)


func _ready() -> void:
	z_index = 3
	for i in COUNT-1:
		var copy := ImageMage.new()
		copy.z_as_relative = false
		add_child(copy)
		copies.append(copy)
	# Reserve one pair for each slot, including the new real mage.
	for i in COUNT:
		for j in 2:
			var echo := ImageMage.new()
			echo.ghost = true
			echo.hide()
			echo.modulate = Color(1.6,1.1,2.7,0.3-j*0.13)
			echo.z_as_relative = false
			add_child(echo)
			trails.append(echo)
	hide()


func in_intro() -> bool:
	return active and timer<0


func _resume(mage) -> void:
	mage.player.set_physics_process(true)
	mage.get_parent().court.get_node("HUD").show()


func stop(mage) -> void:
	if in_intro():
		_resume(mage)
	stage_three=false
	for cast in mage.casts:cast.reset()
	for copy in copies:
		copy.hide()
		copy.cast_time=-4.0
		copy.rod=Transform2D.IDENTITY
		copy.self_modulate=Color.WHITE
	pops.clear()
	for echo in trails:
		echo.hide()
	dispersed.clear()
	returning.clear()
	smoke.clear()
	facing = 1.0
	active = false
	lift = 0
	bubbles.clear()
	hide()


func _safe_center(mage,radius := RADIUS) -> Vector2:
	var court = mage.get_parent().court
	# Leave enough space for the full projected ring at a wall.
	var limit: float = court.arena_limit-radius*sqrt(2.0)/96.0
	return court.FLOOR*(court.FLOOR.affine_inverse()*mage.player.position).clampf(-limit,limit)


func _lock(mage) -> void:
	var player = mage.player
	player.set_physics_process(false)
	player.slash_left = 0
	player._ground()
	player.get_node("Slash").queue_redraw()
	player.move(Vector2.ZERO,0)
	mage.get_parent().court.get_node("HUD").hide()


func begin(mage) -> void:
	active = true
	angle = 0
	_lock(mage)
	start = mage.position
	timer = -INTRO
	mage.spell.next_wave=SLAM
	center = _safe_center(mage)
	real_slot = randi_range(0,COUNT-1)
	show()
	_place(mage)


func _slot(index: int) -> Vector2:
	return center+Vector2.from_angle(angle+index*TAU/COUNT)*Vector2(1,0.5)*RADIUS


func _direction(point: Vector2) -> float:
	return -1.0 if get_parent().player.position.x<point.x else 1.0


func _staff(index: int) -> Vector2:
	var point := _slot(index)
	return point+(STAFF*Vector2(_direction(point),1)+Vector2.UP*lift)*global_scale


func _flight(from: Vector2,to: Vector2,t: float) -> Vector2:
	var f := smoothstep(0,TRAVEL,t)
	return from.lerp(to,f)+Vector2.UP*roundf(22*sin(PI*f))


func eye_charge() -> float:
	if timer<0 or timer>=VOLLEYS*CAST_PERIOD:return 0.0
	var cast := fmod(timer,CAST_PERIOD)
	return smoothstep(FIRE-CHARGE,FIRE,cast) if cast<FIRE else 0.0


func _refill() -> void:
	returning.clear()
	if dispersed.is_empty():
		real_slot = (real_slot+randi_range(1,COUNT-1))%COUNT
		return
	var missing := dispersed.keys()
	missing.shuffle()
	var survivors := []
	for slot in COUNT:
		if not dispersed.has(slot):
			survivors.append(slot)
	survivors.shuffle()
	real_slot = missing[0]
	for i in missing.size():
		returning[missing[i]] = {"source":survivors[i%survivors.size()],"delay":i*0.12}
	dispersed.clear()


func _ready_to_cast(slot: int) -> bool:
	return not dispersed.has(slot) and (not returning.has(slot) or timer>=returning[slot].delay+TRAVEL)


func _trail(pair: int,origin: Vector2,dest: Vector2,t: float,tick: int) -> void:
	for j in 2:
		var echo := trails[pair*2+j]
		var lag := t-(j+1)*0.06
		echo.visible = lag>=0 and lag<TRAVEL
		if echo.visible:
			var point := _flight(origin,dest,lag)
			echo.position = to_local(point)
			if echo.tick!=tick or echo.direction!=_direction(point):
				echo.direction = _direction(point)
				echo.height = lift
				echo.tick = tick
				echo.queue_redraw()


func _place(mage) -> void:
	var elapsed := timer+INTRO
	var tick := PoseClock.frame(mage.age)
	pose_tick=tick
	# Preserve the original staff trajectory used for projectile origins.
	lift = roundf((14+3*sin(floori(mage.age*8)*PI/8))*smoothstep(0,RISE,elapsed))
	mage.position = start.lerp(_slot(real_slot),smoothstep(0.25,RISE,elapsed))
	if returning.has(real_slot):
		var source := _slot(returning[real_slot].source)
		mage.position = _flight(source,_slot(real_slot),timer)
		_trail(COUNT-1,source,_slot(real_slot),timer,tick)
	var side := _direction(mage.position)
	if facing!=side:
		facing = side
		mage.queue_redraw()
	for i in copies.size():
		var copy := copies[i]
		var t := elapsed-RISE-i*SPLIT_GAP
		var slot := (real_slot+i+1)%COUNT
		var dest := _slot(slot)
		var origin: Vector2 = mage.position
		if returning.has(slot):
			t = timer-returning[slot].delay
			origin = _slot(returning[slot].source)
		copy.visible = t>=0 and not dispersed.has(slot)
		copy.position = to_local(_flight(origin,dest,t))
		copy.z_index = 1 if mage.player.position.y<copy.global_position.y else 0
		copy.modulate = Color(1.6,1.1,2.7,0.5).lerp(Color.WHITE,smoothstep(0,TRAVEL,t))
		var direction := _direction(copy.global_position)
		if copy.tick!=tick or copy.direction!=direction:
			copy.charge = eye_charge()
			copy.direction = direction
			copy.tick = tick
			copy.height = lift
			copy.queue_redraw()
		_trail(i,origin,dest,t if copy.visible else -1.0,tick)
	queue_redraw()


func step(mage,delta: float) -> void:
	if stage_three:
		_final_step(mage,delta)
		return
	var previous := timer
	timer += delta
	if previous<0 and timer>=0:
		# Hide the original caster among the completed afterimages.
		real_slot = randi_range(0,COUNT-1)
		_resume(mage)
	for i in range(smoke.size()-1,-1,-1):
		smoke[i].age += delta
		if smoke[i].age>=0.48:
			smoke.remove_at(i)
	for i in range(pops.size()-1,-1,-1):
		pops[i].age += delta
		if pops[i].age>=0.18:
			pops.remove_at(i)
	if timer>=PERIOD-0.00001:
		timer = maxf(0,timer-PERIOD)
		_refill()
	# After two volleys the circle settles so players can read the real staff
	# and dash in during recovery before the illusions change places.
	if timer>=0 and timer<HOLD:
		angle = fposmod(angle+ORBIT_SPEED*minf(timer,delta),TAU)
		center = center.move_toward(_safe_center(mage),delta*54)
	_place(mage)
	if timer>=0:mage.spell.mirror_step(mage,delta if previous>=0 else timer)
	for cast_index in VOLLEYS:
		var fire_at := FIRE+cast_index*CAST_PERIOD
		if previous<fire_at and timer>=fire_at:
			for i in COUNT:
				if not _ready_to_cast(i):
					continue
				bubbles.append({"point":_staff(i),"live":i==real_slot})
	var aim: Vector2 = mage.player.position+Vector2.UP*17
	var arc: PackedVector2Array = mage.player.active_slash()
	# Store arena positions so a swap never teleports a projectile.
	for i in range(bubbles.size()-1,-1,-1):
		var bubble := bubbles[i]
		bubble.point = bubble.point.move_toward(aim,delta*103)
		if mage.player.patrons and mage.player.patrons.reflect(bubble.point):
			bubbles.remove_at(i)
			continue
		if not arc.is_empty() and _cut(i,arc):
			continue
		if bubble.point.distance_to(aim)<= (BUBBLE_RADIUS+1)*global_scale.x:
			bubbles.remove_at(i)
			if bubble.live and not mage.player.evaded_boss_attack():
				mage.player.take_boss_damage(mage,18)


func disperse(index: int) -> void:
	if stage_three:return
	var copy := copies[index]
	if not copy.visible or in_intro():
		return
	dispersed[(real_slot+index+1)%COUNT] = true
	copy.hide()
	smoke.append({"point":copy.global_position+Vector2.UP*(lift+26),"age":0.0})
	queue_redraw()


func _draw_smoke() -> void:
	for puff in smoke:
		var t := floorf(puff.age*15)/7
		var center := to_local(puff.point)+Vector2.UP*roundf(19*t)
		draw_puff(self,center,t)


static func draw_puff(layer: Node2D,center: Vector2,t: float) -> void:
	for i in 12:
		var ray := Vector2.from_angle(i*TAU/12)
		var p := (center+ray*(7+t*(22+i%3*5))*Vector2(1,0.85)).round()
		var r := maxf(1,roundf((13+i%4)*(1-t)))
		layer.draw_circle(p,r,Color("44156e",1-t))
		layer.draw_circle(p+Vector2.UP*3,r*0.72,Color("9946d6",1-t))
		layer.draw_rect(Rect2(p+ray*6,Vector2(3,3)),Color("e5afff",1-t))


func cut_bubbles(arc: PackedVector2Array) -> void:
	for i in range(bubbles.size()-1,-1,-1):
		_cut(i,arc)


func _cut(index: int,arc: PackedVector2Array) -> bool:
	var bubble := bubbles[index]
	var point: Vector2 = bubble.point
	var radius := BUBBLE_RADIUS*global_scale.x
	if not Geometry2D.is_point_in_polygon(point,arc):
		var overlaps := false
		for i in arc.size():
			var nearest := Geometry2D.get_closest_point_to_segment(point,arc[i-1],arc[i])
			if point.distance_squared_to(nearest)<=radius*radius:
				overlaps = true
				break
		if not overlaps:
			return false
	bubbles.remove_at(index)
	pops.append({"point":point,"age":0.0})
	queue_redraw()
	return true


func _bubble(p: Vector2,r: float) -> void:
	draw_circle(p,r+4,Color("a832ff38"))
	draw_circle(p,r,Color("7640c290"))
	draw_arc(p,r,0,TAU,24,Color("ddaaff"),2)
	draw_arc(p,r*0.72,PI,PI*1.5,8,Color("fff5ff"),2)
	draw_circle(p+Vector2(0.34,0.4)*r,2,Color("eba6ff"))


func _draw() -> void:
	if not active or stage_three:
		return
	_draw_smoke()
	for pop in pops:
		var radius := 7+floorf(pop.age*24)*4
		for j in 8:
			var point := to_local(pop.point)+Vector2.from_angle(j*PI/4)*radius
			draw_rect(Rect2(point.round(),Vector2(3,3)),Color("ffdcff"))
	var cast := fmod(timer,CAST_PERIOD)
	if timer>=0 and timer<VOLLEYS*CAST_PERIOD and cast>=FIRE-CHARGE and cast<FIRE:
		var charge := smoothstep(FIRE-CHARGE,FIRE,cast)
		for i in COUNT:
			if not _ready_to_cast(i):
				continue
			var p := to_local(_staff(i))
			_bubble(p,3+charge*(BUBBLE_RADIUS-3))
			for j in 5:
				var ray := Vector2.from_angle(j*TAU/5+timer*4)
				draw_rect(Rect2(p+ray*(30-17*charge),Vector2(2,2)),Color("f5ceff"))
	for bubble in bubbles:
		_bubble(to_local(bubble.point).round(),BUBBLE_RADIUS)


func begin_three(mage) -> void:
	stop(mage)
	active=true
	stage_three=true
	_lock(mage)
	start=mage.position
	center=_safe_center(mage,OUTER_RADIUS)
	angle=((start-center)/Vector2(1,0.5)).angle()
	timer=-CHOIR_INTRO
	real_slot=0
	for cast in mage.casts:
		cast.travel_rate=0.70
		cast.damage_rate=0.70
	show()
	_final_step(mage,0.0)


func _outer(slot:int) -> Vector2:
	return center+Vector2.from_angle(angle+slot*TAU/CASTERS)*Vector2(1,0.5)*OUTER_RADIUS


func _final_step(mage,delta:float) -> void:
	var previous:=timer
	timer+=delta
	var elapsed:=timer+CHOIR_INTRO
	if previous<0 and timer>=0:
		# Assign the real body only once the four silhouettes have settled.
		real_slot=randi_range(0,CASTERS-1)
		_resume(mage)
	if timer>=0:
		angle=fposmod(angle+ORBIT_SPEED*delta,TAU)
		center=center.move_toward(_safe_center(mage,OUTER_RADIUS),54*delta)
	pose_tick=PoseClock.frame(mage.age)
	lift=roundf(14+3*sin(floori(mage.age*8)*PI/8))*smoothstep(0,0.46,elapsed)
	for i in CASTERS:
		var slot:=(real_slot+i)%CASTERS
		var dest:=_outer(slot)
		var t:=elapsed-slot*SPLIT_GAP
		var point:=_flight(start,dest,t)
		var side:=_direction(point)
		_trail(slot,start,dest,t,pose_tick)
		var cast:Spell=mage.casts[i]
		if i==0:
			mage.position=point
			facing=side
		# Stagger by physical slot, never by which body owns the HP bar.
		if timer>=0:
			cast.track_caster(point,side,lift)
			var dt:=minf(delta,timer-slot*CAST_DELAY)
			if dt>0:cast.step(mage,dt)
		if i==0:continue
		var copy:=copies[i-1]
		copy.visible=t>=0
		copy.position=to_local(point)
		copy.z_index=1 if mage.player.position.y<point.y else 0
		copy.height=lift
		copy.direction=side
		copy.tick=pose_tick
		copy.modulate=Color(1.6,1.1,2.7,0.45).lerp(Color.WHITE,smoothstep(0,TRAVEL,t))
		copy.charge=cast.eye_charge()
		copy.cast_time=cast.slam_time()
		copy.rod=cast.staff_pose(copy.cast_time)
		copy.queue_redraw()
