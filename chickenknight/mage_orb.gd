extends Node2D

const PoseClock:=preload("res://pose_clock.gd")

# Att1 launches from the staff. Ground travel and altitude are independent.
const CHARGE := 0.55
const FLIGHT := 0.95
const HEIGHT := 36.0
const RADIUS := 16.0
const FLOOR_SCALE := Vector2(1,0.5)
const POOL_RADIUS := 76.0
const LINGER := 3.2
const VOLLEY := 4.0
const GAP := 0.17
const SEEK_TIME := 0.63
const COMMIT := 0.20
const SEEK_RADIUS := 32.0
const WAVE_FIRST := 4.75
const WAVE_PERIOD := 8.0
const WAVE_SPEED := 420.0
# Only travel scales. The staff animation, aiming window and pool lifetime stay in real cast time.
var travel_rate := 1.0
var damage_rate := 1.0
var flight_time:float:
	get:return FLIGHT/travel_rate
var seek_time:float:
	get:return SEEK_TIME/travel_rate
var wave_speed:float:
	get:return WAVE_SPEED*travel_rate
const WAVE_HALF := 14.0
const CLOSE_RANGE := 110.0
const PUSH_DISTANCE := 105.0
const WAVE_CHARGE := 2.0
const RECOVER := 1.05
var facing := 1.0
var hover := 0.0
var last_origin := Vector2.ZERO
var wave_center := Vector2.ZERO
var launch_floor := Vector2.ZERO
var pool_clock := 0.0
var launch := Vector2(27,-54)
var wave_radius := -1.0
var wave_hit := false
var next_wave := WAVE_FIRST
var clock := 0.0
var next_shot := VOLLEY
var basic_due := 0.35
var volley_due := VOLLEY
var shot_index := 0
var pools: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var pool_cooldown := 0.0
const BURST := 0.2
var time := 0.0
var target := Vector2.ZERO
var hit := false
var shadow := Node2D.new()


func _ready() -> void:
	show_behind_parent = true
	add_child(shadow)
	shadow.show_behind_parent = true
	shadow.z_as_relative = false
	shadow.z_index = 0
	shadow.draw.connect(_draw_shadow)
	reset()


func reset() -> void:
	travel_rate=1.0
	damage_rate=1.0
	position = Vector2.ZERO
	facing = 1.0
	clock = 0
	hover = 0
	last_origin = global_position
	wave_center = Vector2.ZERO
	launch_floor = Vector2.ZERO
	pool_clock = 0
	launch = Vector2(27,-54)
	wave_radius = -1
	wave_hit = false
	next_wave = WAVE_FIRST
	basic_due = 0.35
	volley_due = VOLLEY
	next_shot = _cast_time(volley_due,1.15)
	shot_index = 0
	pools.clear()
	shots.clear()
	pool_cooldown = 0
	time = -0.35
	hit = false
	hide()


# Signed time from staff contact. Snap the pose to the sprite cadence.
func slam_time() -> float:
	var t := clock-next_wave
	if t+WAVE_PERIOD<RECOVER:
		t += WAVE_PERIOD
	return PoseClock.sample(t)


func staff_pose(t: float) -> Transform2D:
	var grip := smoothstep(-WAVE_CHARGE,-1.5,t)*(1-smoothstep(0.2,RECOVER,t))
	var raise := smoothstep(-1.5,-0.55,t)*(1-smoothstep(-0.2,0,t))
	var plant := smoothstep(-0.2,0,t)*(1-smoothstep(0.2,RECOVER,t))
	var foot := Vector2(25-9*grip-16*plant,-24*raise).round()
	foot.y += hover*plant
	var pose := Transform2D(0.13*grip+0.24*plant,foot)
	return pose.translated_local(Vector2(-25,0))


func staff_tip() -> Vector2:
	return (staff_pose(slam_time())*Vector2(27,-54))*Vector2(facing,1)+Vector2.UP*hover


func ground(t: float) -> Vector2:
	return launch_floor.lerp(target,t)


func altitude(t: float) -> float:
	return (-launch.y+420*t)*(1-t)


# Keep the original cadence outside the slam. Stagger casts deferred by the windup.
func _cast_time(due: float,delay: float) -> float:
	if due>=next_wave-WAVE_CHARGE and due<next_wave+RECOVER:
		return next_wave+RECOVER+delay
	return due


func shake() -> Vector2:
	var age := wave_radius/wave_speed
	if age<0 or age>=0.22:
		return Vector2.ZERO
	return (Vector2(2*sin(age*90),4*cos(age*108))*(1-age/0.22)).round()


# The caster moves, but launched projectiles and landed spells stay in world space.
func track_caster(point: Vector2,side: float,height: float) -> void:
	var shift := (last_origin-point)/global_scale
	global_position = point
	last_origin = point
	facing = side
	hover = height
	target += shift
	launch_floor += shift
	wave_center += shift
	for pool in pools:
		pool.center += shift
	for shot in shots:
		shot.tip += shift
		shot.floor_point += shift
		shot.aim += shift


func step(mage,delta: float,rate := 1.0) -> void:
	pool_clock += delta
	clock += delta*rate
	var player = mage.player
	var here: Vector2 = to_local(player.global_position)
	var vulnerable: bool = not player.has_dodge_iframes()
	pool_cooldown = maxf(0,pool_cooldown-delta)
	var previous := time
	time += delta*rate
	if time>=CHARGE+flight_time+BURST:
		basic_due += VOLLEY
		time = clock-_cast_time(basic_due,0.0)
		hit = false
	show()
	if previous<CHARGE:
		launch = staff_tip()
		launch_floor = Vector2(launch.x,0)
	if previous<CHARGE and time>=CHARGE:
		target = here
	if previous<CHARGE+flight_time and time>=CHARGE+flight_time:
		if player.patrons and player.patrons.reflect(to_global(target)):
			hit=true
		else:pools.append({"center":target,"end":pool_clock+LINGER,"radius":POOL_RADIUS})
		if not hit and ((here-target)/FLOOR_SCALE).length()<=POOL_RADIUS and not player.evaded_boss_attack():
			player.take_boss_damage(mage,20*damage_rate)
			pool_cooldown = 0.75
	for pool in pools.duplicate():
		if pool_clock>=pool.end:
			pools.erase(pool)
		elif vulnerable and pool_cooldown<=0 and ((here-pool.center)/FLOOR_SCALE).length()<=pool.radius:
			player.take_boss_damage(mage,6*damage_rate)
			pool_cooldown = 0.75
	_volley(mage,here)
	_wave(mage,here)
	var t := clampf((time-CHARGE)/flight_time,0,1)
	if not hit and previous<CHARGE+flight_time and altitude(t)<=HEIGHT:
		if here.distance_to(ground(t))<=RADIUS and not player.evaded_boss_attack():
			hit = true
			pool_cooldown = 0.75
			player.take_boss_damage(mage,20*damage_rate)
	queue_redraw()
	shadow.queue_redraw()


func pulse_charge() -> float:
	return clampf(1-(next_wave-clock)/WAVE_CHARGE,0,1)


# In the mirror circle the real staff is the tell. The pulse stays where it landed.
func mirror_step(mage,delta:float) -> void:
	track_caster(mage.position,mage.ring.facing,mage.ring.lift)
	clock+=delta
	show()
	_wave(mage,to_local(mage.player.global_position))
	shadow.queue_redraw()


func eye_charge() -> float:
	var charge := time/CHARGE if time>=0 and time<CHARGE else 0.0
	charge = maxf(charge,pulse_charge())
	return clampf(maxf(charge,1-(next_shot-clock)/CHARGE),0,1)


func _wave(mage,here: Vector2) -> void:
	if clock>=next_wave:
		wave_center = Vector2.ZERO
		wave_hit = false
		next_wave += WAVE_PERIOD
	if clock<next_wave-WAVE_PERIOD:
		return
	var radius := (clock-next_wave+WAVE_PERIOD)*wave_speed
	var court = mage.get_parent().court
	# A pulse from the mirror circle must reach the far corner.
	var reach := 0.0
	for corner in court.get_node("Warning").polygon:
		reach = maxf(reach,((to_local(corner)-wave_center)/FLOOR_SCALE).length())
	wave_radius = radius if radius<=reach+WAVE_HALF else -1.0
	if wave_radius>=0 and not wave_hit:
		if absf(((here-wave_center)/FLOOR_SCALE).length()-wave_radius)<=WAVE_HALF and not mage.player.evaded_boss_attack():
			wave_hit = true
			var player = mage.player
			var ready:bool=player.boss_hurt_left<=0
			player.take_boss_damage(mage,18*damage_rate)
			# A missed dodge at melee range costs the opening after the slam.
			if ready and player.boss_hurt_left>0 and wave_radius<=CLOSE_RANGE:
				var away:=((here-wave_center)/FLOOR_SCALE).normalized()
				player.shield_bash(Vector2.DOWN if away.is_zero_approx() else away,PUSH_DISTANCE)


func draw_wave(layer: Node2D,center: Vector2,tint: Color,factor:=Vector2.ONE) -> void:
	if wave_radius<0:
		return
	layer.draw_set_transform(center+wave_center*factor,0,FLOOR_SCALE*factor)
	var r := maxf(1,wave_radius)
	layer.draw_arc(Vector2.ZERO,r,0,TAU,384,tint,WAVE_HALF*2)
	layer.draw_arc(Vector2.ZERO,r+WAVE_HALF-2,0,TAU,384,Color("ffe4ff"),3)
	layer.draw_arc(Vector2.ZERO,r,0,TAU,384,tint.lightened(0.45),5)
	layer.draw_set_transform(Vector2.ZERO)


# Att2 tracks through the rise, then commits for the final descent.
func _volley(mage,here: Vector2) -> void:
	while clock+0.00001>=next_shot:
		shots.append({"start":next_shot,"aim":here,"tip":staff_tip(),"floor_point":Vector2(staff_tip().x,0)})
		shot_index = (shot_index+1)%3
		if shot_index:
			next_shot += GAP
		else:
			volley_due += VOLLEY
			next_shot = _cast_time(volley_due,1.15)
	for shot in shots.duplicate():
		var age: float = clock-shot.start
		if age<SEEK_TIME-COMMIT:
			shot.aim = here
		if age>=seek_time:
			shots.erase(shot)
			if mage.player.patrons and mage.player.patrons.reflect(to_global(shot.aim)):continue
			pools.append({"center":shot.aim,"end":pool_clock+LINGER,"radius":POOL_RADIUS/2})
			if here.distance_to(shot.aim)<=SEEK_RADIUS and not mage.player.evaded_boss_attack():
				pool_cooldown = 0.75
				mage.player.take_boss_damage(mage,9*damage_rate)


func _draw_fields() -> void:
	var tick := floori(clock*10)
	for pool in pools:
		var center: Vector2 = pool.center
		var fade := clampf((pool.end-pool_clock)*3,0.25,1)
		var radius: float = pool.radius
		shadow.draw_set_transform(center,0,FLOOR_SCALE)
		shadow.draw_circle(Vector2.ZERO,radius,Color("481078",0.62*fade))
		shadow.draw_arc(Vector2.ZERO,radius,0,TAU,48,Color("d88bff",fade),2)
		shadow.draw_arc(Vector2.ZERO,radius-5,0,TAU,48,Color("9b46ed",fade),2)
		for i in 16:
			var ray := Vector2.from_angle(i*PI/8)
			var r := (tick*4+i*27)%int(radius-8)
			shadow.draw_rect(Rect2((ray*r).round(),Vector2(3,5)),Color("efbaff",fade))
			shadow.draw_line(ray*(radius-12),ray*(radius-6),Color("e1a3ff",fade),2)
		shadow.draw_set_transform(Vector2.ZERO)
	for shot in shots:
		var t := clampf((clock-shot.start)/seek_time,0,1)
		var p: Vector2 = shot.floor_point.lerp(shot.aim,t)
		shadow.draw_set_transform(p,0,Vector2(1,0.5))
		shadow.draw_circle(Vector2.ZERO,10,Color("130623bc"))
		shadow.draw_set_transform(Vector2.ZERO)
		if clock-shot.start>=SEEK_TIME-COMMIT:
			shadow.draw_arc(shot.aim,SEEK_RADIUS,0,TAU,24,Color("ff86f8"),2)


func _draw_shadow() -> void:
	if not get_node("../../../Owl").show_danger():
		_draw_fields()
		draw_wave(shadow,Vector2.ZERO,Color("ae36ffbd"))
	shadow.draw_set_transform(wave_center)
	if wave_radius>=0 and wave_radius<wave_speed*0.55:
		var t := floorf(wave_radius/wave_speed*14)/8
		for i in 14:
			var ray := Vector2.from_angle(i*TAU/14)*FLOOR_SCALE
			var floor_pos := (ray*t*(42+i%4*14)).round()
			var chip := floor_pos+Vector2.UP*roundf(4*t*(1-t)*(10+i%5*5))
			var size := Vector2(3+i%4,3+i%3)
			shadow.draw_rect(Rect2(floor_pos,size*Vector2(1,0.45)),Color("180e2855"))
			shadow.draw_rect(Rect2(chip,size),Color("302342"))
			shadow.draw_rect(Rect2(chip,size-Vector2(1,1)),Color("9682ad") if i%2 else Color("605577"))
			shadow.draw_rect(Rect2(chip,Vector2(size.x-1,1)),Color("ccaaed"))
	if wave_radius>=0 and wave_radius<84:
		var age := wave_radius/84
		for i in 12:
			var ray := Vector2.from_angle(i*PI/6)*FLOOR_SCALE
			var spark := ray*age*62+Vector2.UP*36*age*(1-age)
			shadow.draw_rect(Rect2(spark.round(),Vector2(3,4)),Color("f6dbff",1-age))
	shadow.draw_set_transform(Vector2.ZERO)
	if time<CHARGE or time>=CHARGE+flight_time:
		return
	var t := (time-CHARGE)/flight_time
	var p := ground(t).round()
	var low := 1-altitude(t)/160
	shadow.draw_set_transform(p,0,Vector2(1,0.46))
	shadow.draw_circle(Vector2.ZERO,10+low*6,Color("090516",0.45+low*0.45))
	shadow.draw_circle(Vector2.ZERO,7+low*4,Color("261037"))
	shadow.draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	for shot in shots:
		var progress := clampf((clock-shot.start)/seek_time,0,1)
		for i in range(3,-1,-1):
			var u := maxf(0,progress-i*0.045)
			var tip: Vector2 = shot.tip
			var pos := (tip.lerp(shot.aim,u)-Vector2.DOWN*280*u*(1-u)).round()
			draw_circle(pos,9-i*2,Color("e63aff88"))
			if i==0:
				draw_circle(pos,6,Color("fa84ff"))
				draw_circle(pos,3,Color.WHITE)
	if time<0:
		return
	var t := clampf((time-CHARGE)/flight_time,0,1)
	var p := (ground(t)-Vector2.DOWN*altitude(t)).round()
	var burst := (time-CHARGE-flight_time)/BURST
	if burst>=0:
		var frame := floorf(burst*5)/5
		for i in 8:
			var ray := Vector2.from_angle(i*PI/4)
			draw_rect(Rect2(p+ray*(6+frame*18)-Vector2.ONE,Vector2.ONE*3),Color("dfafff",1-frame))
		return
	var size := 3+floorf(7*minf(time/CHARGE,1))
	for i in 3:
		var u := maxf(0,t-0.024*(3-i))
		var trail := ground(u)-Vector2.DOWN*altitude(u)
		draw_circle(trail.round(),size*(0.45+i*0.18),Color("b052ff66"))
	draw_circle(p,size+6,Color("ac41ff38"))
	draw_circle(p,size,Color("6721c7"))
	draw_circle(p,size-2,Color("b347ff"))
	draw_circle(p-Vector2.ONE,size*0.53,Color("e4aaff"))
	draw_rect(Rect2(p-Vector2(3,4),Vector2(3,3)),Color.WHITE)
