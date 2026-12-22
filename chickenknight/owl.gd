extends Node2D

const Ground := preload("res://floor_metric.gd")

const PoseClock := preload("res://pose_clock.gd")

const HolyReveal := preload("res://holy_reveal.gd")
const TransitionAnim := preload("res://transitionanim.gd")
const LEG_BOX := Rect2(-28, -48, 56, 50)
const LAND_SHEET := preload("res://owl_land.png")
const BOW_START := 0.075
const BOW_END := 1.15
const LAND_TIME := BOW_END + 0.4
const BOW_TRIGGER := 102.0 * Ground.OWL_REACH
const BOW_SPIN := 0.4
const DEBRIS_TIME := 0.9
var debris_age := DEBRIS_TIME
const REAR_FLASH := 0.32
const JAB_WIDTH := 20.0 * Ground.OWL_REACH
const EXTENSION := 30.0 * Ground.OWL_REACH
const MOTION := preload("res://owl_motion.png")
const JAB_LOAD := 0.39
const JAB_TRAVEL := 0.18
const JAB_RECOVERY := 2.8
const COMBO_RECOVERY := 1.3
const COMBO_SPIN := 0.36
const COMBO_LOAD := 0.36
var attack_count := 0
var jab_start: Vector2
var jab_end: Vector2

const WINGS := preload("res://pinions.png")
const TAKEOFF_DISTANCE := 460.0
const PURSUIT_DISTANCE := 405.0
const DRILL_DISTANCE := 510.0
const LAND_DISTANCE := 112.0
var airborne := false
var flight_time := 0.0
var lift := 0.0

const TURN := preload("res://owl_turn.png")
const LOOK := preload("res://owl_look.png")
const REAR_RECOVERY := 2.2
const SPIN_TIME := 0.56
const BODY := preload("res://owl.png")
const WING_GRIP := preload("res://wing_grip.png")
const HALBERD := preload("res://crescent.png")
const HALF_ARC := 1.36
const REACH := 120.0 * Ground.OWL_REACH
const SWEEP_EXTENT := HALF_ARC + BLADE_MARGIN
const EDGE_TOLERANCE := 12.0 * Ground.OWL_REACH
const BLADE_MARGIN := 0.22
const FLOOR_CENTER := Vector2(0, -14)
const WINDUP := 0.75
const BASE_RATE := 1.2
const ATTACK_RATE := BASE_RATE * Ground.OWL_SPEED
const BOW_WINDUP := 0.4 * ATTACK_RATE
const AXE_SCALE := Ground.OWL_REACH*1.2
# The painted tip is at x=155, the pivot at x=42.
const AXE_REACH := (155.0-42.0)*AXE_SCALE
const JAB_DISTANCE := 114.0*Ground.OWL_RANGE
const COMBO_DISTANCE := 174.0*Ground.OWL_RANGE
const SPIN_DELAY := 0.5
const SPIN_CUT := 0.32
const DUAL_LOAD := 0.56
const DUAL_CUT := 0.15
const DUAL_GAP := 0.28
const DUAL_REST := 1.42
enum Dual { APPROACH, LOAD, FIRST, GAP, SECOND, SPIN_WAIT, SPIN, REST, LEAP, SLAM_REST, BOOMERANG, DRILL_LOAD, DRILL, DRILL_REST }

# Att2.4 — long-range drill
const DRILL_WINDUP := 0.66
const DRILL_RATE := 1.5 * Ground.OWL_SPEED
const DRILL_SPEED := 850.0 * DRILL_RATE
const DRILL_REPEAT_WINDOW := 1.5
const DRILL_STACK_LIMIT := 2
const DRILL_REPEAT_MULTIPLIER := 1.2
var drill_speed := DRILL_SPEED
var since_drill := INF
var boosted_drills := 0
const DRILL_REACH := 128.0 * Ground.OWL_REACH
const DRILL_WIDTH := 34.0 * Ground.OWL_REACH
const DRILL_RECOVERY := 0.85
const DRILL_OVERSHOOT := 130.0 * Ground.OWL_RANGE
const DrillCourt := preload("res://courtyard.gd")
var drill_duration := 0.0
var drill_turns := 1
var drill_end := Vector2.ZERO
const Boomerang := preload("res://boomerang.gd")
var holy_axes := preload("res://holy_axes.gd").new()
var blades := Boomerang.new()
var foreground := Node2D.new()
# Att2.2 — twin scimitar slam
const SLAM_TIME := 0.66
const SLAM_REST_TIME := 2.5
const SLAM_RADIUS := 82.0 * Ground.OWL_REACH
var phase_two_count := 0
var leap_start := Vector2.ZERO
var tracking_slam := false
var slam_point := Vector2.ZERO
var dual := Dual.APPROACH
var blade_spread := HALF_ARC

const SWING := 0.24
const BACKSWING_TIME := 0.10
# Local +X points along Attack 1's locked aim.
const REAR_ZONE := Rect2(Vector2(-96,-48)*Ground.OWL_REACH,Vector2(96,96)*Ground.OWL_REACH)
const RECOVERY := 1.4
enum Phase { WALK, WIND_UP, SWEEP, REST, BACKSWING, ATTACK3OPP, ATTACK4COMBO, COMBO_LUNGE, LAND, ATT5BOWSLASH, ASCEND, TRANSITION, CROW }

@export var player: Node2D
@export var pace := 46.0
@export var damage := 20.0
@export var warning: Polygon2D
var dev_mode := false:
	set(value):
		dev_mode=value
		if value and is_node_ready() and arena.get("heat"):arena.heat.eligible=false
var phase := Phase.WALK
var elapsed := 0.0
var stride := 0.0
var aim := PI
var angle := PI + 0.48
var start_angle := 0.0
var side := -1.0
var hit := false
var flash := 0.0
var max_hp:float:
	get:return arena.boss_hp
var holy_hp:float:
	get:return max_hp*0.5
var reveal_hp:float:
	get:return max_hp*arena.heat.threshold(0.25)
var throw_hp:float:
	get:return max_hp*arena.heat.threshold(0.1)
var health:=float(DrillCourt.BOSS_HP)
var hurt_left := 0.0
var rear_recoil := false
var gaze := 0.0
@onready var arena: Node = get_parent()
var spawn: Vector2
var pivot := Vector2(0, -30)


func _ready() -> void:
	add_to_group("dev_cursor")
	spawn = position
	add_child(holy_axes)
	holy_axes.show_behind_parent = true
	holy_axes.clear()
	add_child(foreground)
	foreground.z_index = 2
	foreground.draw.connect(_draw_foreground)
	$Hitbox.draw.connect(_draw_hitbox)


func show_danger() -> bool:
	return dev_mode or player.relic.slow()<1


func _draw_hitbox() -> void:
	$Hitbox.draw_rect(LEG_BOX, Color("ff39dc38"))
	$Hitbox.draw_rect(LEG_BOX, Color("230b26"), false, 4)
	$Hitbox.draw_rect(LEG_BOX, Color("ff52df"), false, 2)


func leg_box() -> Rect2:
	return Rect2(global_position + (Vector2(0, -lift) + LEG_BOX.position)*scale, LEG_BOX.size*scale)


func _process(_delta: float) -> void:
	$Hitbox.position = Vector2(0, -lift)


var last_pose_tick := -999


func _refresh_pose() -> void:
	var tick := PoseClock.frame(elapsed)
	if phase==Phase.CROW and dual==Dual.SPIN:
		tick = floori(elapsed*8/SPIN_CUT)
	if tick != last_pose_tick:
		last_pose_tick = tick
		queue_redraw()


func _enter(next: Phase) -> void:
	if next == Phase.REST:
		rear_recoil = phase == Phase.BACKSWING
	elif next == Phase.WALK:
		rear_recoil = false
	airborne = false
	lift = 0.0
	last_pose_tick = -999
	phase = next
	elapsed = 0.0
	start_angle = angle


func in_transition() -> bool:
	return phase in [Phase.ASCEND,Phase.TRANSITION]


func transition_duration() -> float:
	return HolyReveal.DURATION if phase==Phase.ASCEND else TransitionAnim.DURATION


func transition_focus() -> float:
	return smoothstep(0,0.75,elapsed)*(1-smoothstep(transition_duration()-0.75,transition_duration(),elapsed))


func throwing() -> bool:
	return phase == Phase.CROW and dual == Dual.BOOMERANG


func grab_focus() -> float:
	return blades.focus(elapsed) if throwing() else 0.0


func dev_quarter_health() -> void:
	if not dev_mode or health <= reveal_hp or player.health <= 0 or in_transition():
		return
	take_hit(health - reveal_hp)


func dev_half_health() -> void:
	if dev_mode and health > holy_hp and player.health > 0 and not in_transition():
		take_hit(health - holy_hp)


func holy_stage() -> bool:
	return health>reveal_hp and health<=holy_hp and phase!=Phase.CROW and not in_transition()


func dev_set_health(value: float) -> void:
	if throwing():
		_finish_throw()
	if value==0:
		take_hit(health)
		return
	holy_axes.clear()
	warning.hide()
	health = max_hp * value / 100.0
	if value==10:
		_enter(Phase.CROW)
		_start_throw()
	elif value==25 or value==50:
		transitionanim(value==50)
	else:
		_enter(Phase.WALK)
	queue_redraw()


func transitionanim(ascend := false) -> void:
	holy_axes.clear()
	_enter(Phase.ASCEND if ascend else Phase.TRANSITION)
	if ascend:
		player.evolutions.discover("foes","holy")
		holy_axes.summon(self)
		holy_axes.hide()
	warning.hide()
	$Hitbox.hide()
	player.hide()
	player.set_physics_process(false)
	player._ground()
	player.slash_left = 0
	player.get_node("Slash").queue_redraw()
	player.move(Vector2.ZERO, 0)
	modulate = Color.WHITE
	hurt_left = 0.0
	flash = 0.0
	player.modulate = Color.WHITE
	queue_redraw()


func _finish_transition() -> void:
	since_drill = INF
	boosted_drills = 0
	phase_two_count = 0
	dual = Dual.APPROACH
	if phase==Phase.ASCEND:
		_enter(Phase.WALK)
		angle = aim-side*0.48
		holy_axes.from_reveal = true
		holy_axes.show()
		holy_axes.queue_redraw()
	else:
		_enter(Phase.CROW)
	player.show()
	player.set_physics_process(true)
	$Hitbox.visible = dev_mode
	player.get_node("Hitbox").visible = dev_mode
	if health<=throw_hp:
		_start_throw()


func take_hit(amount: float) -> void:
	if health <= 0 or amount <= 0 or in_transition() or throwing():
		return
	var before := health
	health = maxf(1 if testing() else 0, health - amount)
	if health>0 and not testing():
		if phase==Phase.CROW:
			if before>throw_hp and health<=throw_hp:
				_start_throw()
				return
		elif health<=reveal_hp:
			transitionanim()
			return
		elif before>holy_hp and health<=holy_hp:
			transitionanim(true)
			return
	hurt_left = 0.085
	if health <= 0:
		holy_axes.clear()
		warning.hide()
		hide()
		player.modulate = Color.WHITE
		set_physics_process(false)


func _attack_rate() -> float:
	if phase in [Phase.WALK,Phase.ASCEND,Phase.TRANSITION]:
		return 1.0
	if phase == Phase.CROW:
		match dual:
			Dual.SPIN_WAIT, Dual.BOOMERANG:
				return Ground.OWL_SPEED
			Dual.APPROACH, Dual.DRILL:
				return 1.0
			Dual.DRILL_LOAD:
				return DRILL_RATE
	return ATTACK_RATE


func _physics_process(delta: float) -> void:
	hurt_left = maxf(0, hurt_left - delta)
	modulate = Color(1.18, 0.63, 0.63) if hurt_left > 0 else Color.WHITE
	if not in_transition() and player.health>0:delta*=arena.boss_rate*player.relic.slow()*(player.patrons.slow(self) if player.patrons else 1.0)
	elapsed += delta * _attack_rate()
	if in_transition():
		if elapsed >= transition_duration():
			_finish_transition()
		_refresh_pose()
		return
	debris_age += delta
	flash = maxf(0, flash - delta)
	player.modulate = Color("ff776b") if flash > 0 else Color.WHITE
	if player.health <= 0 and testing():
		get_parent().lose_life()
		return
	if player.health <= 0:
		if throwing():
			_finish_throw()
		warning.hide()
		if flash <= 0:
			get_parent().lose_life()
		return
	if holy_stage():
		holy_axes.advance(self,delta*Ground.OWL_SPEED)
		if player.health<=0:
			return
	var offset := (player.position - position)/Ground.SCALE/scale
	player.z_index = 1 if offset.y >= 0 else 0
	var target := offset - FLOOR_CENTER/Ground.SCALE
	if testing() and (phase == Phase.WALK or (phase == Phase.CROW and dual == Dual.APPROACH)):
		warning.hide()
		# Both idle states reset elapsed only after their attack finishes recovering.
		if loop_tests and active_test >= 0 and elapsed >= TEST_REPEAT_DELAY and not holy_axes.visible:
			test_attack(active_test)
		_refresh_pose()
		return
	match phase:
		Phase.CROW:
			_dual_slice(target, delta)
		Phase.WALK:
			var distance := target.length()
			if not airborne and (distance > TAKEOFF_DISTANCE or (elapsed > 1.4 and distance > PURSUIT_DISTANCE)):
				airborne = true
				flight_time = 0.0
			if airborne:
				flight_time += delta
				var envelope := smoothstep(0, 0.22, flight_time) * smoothstep(LAND_DISTANCE, 149, distance)
				lift = roundf(envelope * (23 - 6 * sin(flight_time * TAU / 0.6)))
				if distance <= LAND_DISTANCE:
					debris_age = 0.0
					_enter(Phase.LAND)
					_update_warning()
					_refresh_pose()
					return
			else:
				stride += delta * 6.2
			if absf(offset.x) > 3:
				side = signf(offset.x)
			aim = target.angle()
			angle = lerp_angle(angle, aim - side * 0.48, minf(delta * 8, 1))
			if not airborne and target.length() <= 98 * Ground.OWL_REACH:
				hit = false
				_enter(Phase.WIND_UP)
			else:
				var speed := pace * (1.0 - 0.75 * cos(2 * stride))
				if airborne:
					speed = lerpf(pace, player.speed * 1.45, smoothstep(0, 0.25, flight_time))
				position += offset.normalized() * Ground.SCALE * speed * delta * arena.heat.movement()
		Phase.LAND:
			if _bowed() and offset.length() <= BOW_TRIGGER:
				gaze = offset.angle()
				aim = gaze
				hit = false
				_enter(Phase.ATT5BOWSLASH)
				elapsed = -BOW_WINDUP
			elif elapsed >= LAND_TIME:
				_enter(Phase.WALK)
		Phase.WIND_UP:
			angle = lerp_angle(start_angle, aim - side * HALF_ARC, smoothstep(0, WINDUP * 0.8, elapsed))
			if elapsed >= WINDUP:
				attack_count += 1
				if attack_count % 3 == 0:
					gaze = offset.angle()
					_enter(Phase.ATTACK4COMBO)
				else:
					_enter(Phase.SWEEP)
		Phase.SWEEP, Phase.BACKSWING:
			if elapsed < 0:
				_update_warning()
				_refresh_pose()
				return
			var rear := phase == Phase.BACKSWING
			var duration := BACKSWING_TIME if rear else SWING
			var progress := minf((elapsed + 0.000001) / duration, 1.0)
			_sweep_hit(target, progress, rear)
			if progress >= 1.0:
				if not testing() and not rear and _near_sweep_edge(target):
					_start_jab(offset)
				elif not testing() and not rear and REAR_ZONE.has_point(target.rotated(-aim)):
					hit = false
					gaze = offset.angle()
					_enter(Phase.BACKSWING)
					elapsed = -REAR_FLASH
				else:
					_enter(Phase.REST)
		Phase.ATT5BOWSLASH:
			var wind_angle:=aim-side*HALF_ARC
			if elapsed<0:
				angle=lerp_angle(start_angle,wind_angle,smoothstep(-BOW_WINDUP,0,elapsed))
			else:
				var previous:=TAU*clampf((elapsed-delta*ATTACK_RATE)/BOW_SPIN,0,1)
				var current:=TAU*minf(elapsed/BOW_SPIN,1.0)
				var bearing:=wrapf((target.angle()-wind_angle)*side,0,TAU)
				start_angle=wind_angle
				angle=wind_angle+side*current
				_check_arc(target,bearing,previous,current)
				if elapsed>=BOW_SPIN:
					_enter(Phase.REST)
		Phase.ATTACK4COMBO:
			var previous := (angle - start_angle) * side
			var current := TAU * minf(elapsed / COMBO_SPIN, 1.0)
			angle = start_angle + side * current
			var bearing := wrapf((target.angle() - start_angle) * side, 0.0, TAU)
			_check_arc(target,bearing,previous,current)
			if elapsed >= COMBO_SPIN:
				_start_jab(offset, true)
		Phase.ATTACK3OPP, Phase.COMBO_LUNGE:
			_update_jab(delta)
		Phase.REST:
			var duration := REAR_RECOVERY if rear_recoil else RECOVERY
			var settle := _recovery(duration)
			angle = lerp_angle(start_angle, aim - side * 0.48, settle)
			if rear_recoil:
				angle += side * 0.52 * sin(PI * clampf(elapsed / 0.5, 0, 1))
			if elapsed >= duration:
				_enter(Phase.WALK)
	if player.is_physics_processing() and not player.has_dodge_iframes() and lift < 12 and health > 0 and player.health > 0:
		player._slide_around(position, player.BOSS_RADII*scale, Vector2.ZERO)
	_update_warning()
	_refresh_pose()


# Both attacks use the same reach and angular tolerance.
func _sweep_hit(target: Vector2, progress: float, rear: bool) -> void:
	var previous := (angle - aim) * side
	# Continue through the rear semicircle without a second windup.
	var current := lerpf(HALF_ARC, TAU - HALF_ARC, progress) if rear else lerpf(-HALF_ARC, HALF_ARC, progress)
	angle = aim + side * current
	var bearing := angle_difference(aim, target.angle()) * side
	if rear:
		bearing = wrapf(bearing, 0.0, TAU)
	_check_arc(target, bearing, previous, current)


func _check_arc(target: Vector2, bearing: float, previous: float, current: float) -> void:
	var radius:=REACH if phase==Phase.CROW else AXE_REACH
	if not hit and target.length() <= radius and bearing >= previous - BLADE_MARGIN and bearing <= current + BLADE_MARGIN:
		_strike()


func _dual_step(next: Dual) -> void:
	last_pose_tick = -999
	dual = next
	elapsed = 0
	if next in [Dual.FIRST, Dual.SECOND]:
		hit = false
		blade_spread = HALF_ARC if next == Dual.FIRST else 0.0
	elif next == Dual.SPIN:
		hit = false


func _dual_slice(target: Vector2, delta: float) -> void:
	# A charge locks in its stack at windup. Restart the timer on landing.
	if dual not in [Dual.DRILL_LOAD, Dual.DRILL]:
		since_drill += delta
		if since_drill > DRILL_REPEAT_WINDOW + 0.000001:
			boosted_drills = 0
	match dual:
		Dual.BOOMERANG:
			if blades.advance(self, delta*Ground.OWL_SPEED):
				_finish_throw()
			foreground.queue_redraw()
		Dual.DRILL_LOAD:
			if elapsed >= DRILL_WINDUP:
				_dual_step(Dual.DRILL)
		Dual.DRILL:
			var previous := position
			position = Ground.advance(position,drill_end, drill_speed * delta)
			var local: Vector2 = ((player.position - previous)/Ground.SCALE/scale).rotated(-aim)
			var reach := DRILL_REACH + Ground.distance(previous,position)/scale.x
			if not hit and local.x >= 0 and local.x <= reach and absf(local.y) <= DRILL_WIDTH:
				_strike()
			if position.is_equal_approx(drill_end):
				since_drill = 0.0
				if boosted_drills >= DRILL_STACK_LIMIT and player.health > 0:
					_start_slam(true)
				else:
					_dual_step(Dual.DRILL_REST)
		Dual.DRILL_REST:
			if elapsed >= DRILL_RECOVERY:
				_dual_step(Dual.APPROACH)
		Dual.APPROACH:
			if Ground.distance(position,player.position) >= DRILL_DISTANCE:
				_aim_drill()
				hit = false
				_dual_step(Dual.DRILL_LOAD)
			elif target.length() > 98 * Ground.OWL_REACH:
				stride += delta * 6.2
				position += target.normalized() * Ground.SCALE * pace * delta
			else:
				aim = target.angle()
				side = -1.0 if target.x < 0 else 1.0
				phase_two_count += 1
				if phase_two_count % 4 == 0:
					_start_slam(false)
				else:
					_dual_step(Dual.LOAD)
		Dual.LEAP:
			if tracking_slam and elapsed<SLAM_TIME*0.5:
				slam_point = player.position
			var t := minf(elapsed / SLAM_TIME, 1.0)
			position = leap_start.lerp(slam_point + Vector2.UP * 30*scale, smoothstep(0, 0.92, t))
			lift = roundf(98 * (1 - pow((t - 0.6) / (0.6 if t < 0.6 else 0.4), 2)))
			if elapsed + 0.000001 >= SLAM_TIME:
				lift = 0
				debris_age = 0
				_dual_step(Dual.SLAM_REST)
				if Ground.distance(player.position,slam_point) <= SLAM_RADIUS*scale.x:
					_strike()
		Dual.SLAM_REST:
			if elapsed + 0.000001 >= SLAM_REST_TIME:
				_dual_step(Dual.APPROACH)
		Dual.LOAD:
			if elapsed >= DUAL_LOAD:
				_dual_step(Dual.FIRST)
		Dual.FIRST, Dual.SECOND:
			var progress := minf((elapsed + 0.000001) / DUAL_CUT, 1.0)
			# Fold both sides of the arc together so the blades share one hit per pass.
			var previous := blade_spread
			blade_spread = HALF_ARC * (1.0 - progress if dual == Dual.FIRST else progress)
			var bearing := absf(angle_difference(aim, target.angle()))
			_check_arc(target, bearing, minf(previous, blade_spread), maxf(previous, blade_spread))
			if progress >= 1:
				_dual_step(Dual.GAP if dual == Dual.FIRST else Dual.SPIN_WAIT)
		Dual.SPIN_WAIT:
			if elapsed+0.000001 >= SPIN_DELAY:
				if target.length() <= REACH:
					_dual_step(Dual.SPIN)
					_strike()
				else:
					_dual_step(Dual.REST)
					elapsed = SPIN_DELAY * BASE_RATE
		Dual.SPIN:
			if elapsed >= SPIN_CUT:
				_dual_step(Dual.REST)
		Dual.GAP:
			if elapsed >= DUAL_GAP:
				_dual_step(Dual.SECOND)
		Dual.REST:
			if elapsed >= DUAL_REST:
				_dual_step(Dual.APPROACH)


func _start_slam(tracking: bool) -> void:
	boosted_drills = 0
	since_drill = INF
	tracking_slam = tracking
	leap_start = position
	slam_point = player.position
	hit = false
	_dual_step(Dual.LEAP)


func _strike() -> void:
	hit = true
	if not player.evaded_boss_attack():
		player.take_boss_damage(self,damage)
		flash = 0.16 if player.health > 0 else 0.65


func _near_sweep_edge(target: Vector2) -> bool:
	# Measure from the same origin and angle as Attack 1's floor warning.
	var local := target.rotated(-aim)
	var radius := local.length()
	if radius < EDGE_TOLERANCE:
		return false
	if absf(local.angle()) <= SWEEP_EXTENT and absf(radius - AXE_REACH) <= EDGE_TOLERANCE:
		return true
	# Mirror the two straight sides onto one finite segment.
	local.y = absf(local.y)
	var tip := Vector2.from_angle(SWEEP_EXTENT) * AXE_REACH
	var nearest := Geometry2D.get_closest_point_to_segment(local, Vector2.ZERO, tip)
	return local.distance_to(nearest) <= EDGE_TOLERANCE


func _start_jab(offset: Vector2, combo := false) -> void:
	if absf(offset.x) > 0.01:
		side = signf(offset.x)
	aim = offset.angle() if not offset.is_zero_approx() else Vector2(side, 0).angle()
	hit = false
	jab_start = position
	# Shorten travel at the first diamond edge without changing the locked aim.
	var direction := Vector2.from_angle(aim)*Ground.SCALE
	var distance := (COMBO_DISTANCE if combo else JAB_DISTANCE)*scale.x
	for normal in [Vector2(1, 2), Vector2(-1, 2), Vector2(1, -2), Vector2(-1, -2)]:
		var approach := direction.dot(normal)
		if approach > 0.0001:
			distance = minf(distance, (96.0*arena.arena_limit - position.dot(normal)) / approach)
	jab_end = position + direction * maxf(0, distance)
	_enter(Phase.COMBO_LUNGE if combo else Phase.ATTACK3OPP)


func _jab_load() -> float:
	return COMBO_LOAD if phase == Phase.COMBO_LUNGE else JAB_LOAD


func _recovery(duration: float, start := 0.0) -> float:
	return smoothstep(duration*0.5,duration,elapsed-start)


func _jab_recovery() -> float:
	return COMBO_RECOVERY if phase==Phase.COMBO_LUNGE else JAB_RECOVERY


func _jab_extension() -> float:
	var finish := _jab_load()+JAB_TRAVEL
	return smoothstep(_jab_load(),finish,elapsed)*(1-_recovery(_jab_recovery(),finish))


func _update_jab(delta: float) -> void:
	var load_time := _jab_load()
	angle = lerp_angle(start_angle, aim, smoothstep(0, load_time, elapsed))
	var finish := load_time + JAB_TRAVEL
	if elapsed >= load_time:
		var previous := position
		position = jab_start.lerp(jab_end, smoothstep(load_time, finish, elapsed))
		var target := ((player.position - previous)/Ground.SCALE/scale).rotated(-aim)
		var reach := AXE_REACH + Ground.distance(position,previous)/scale.x + EXTENSION * _jab_extension()
		if not hit and elapsed - delta*ATTACK_RATE <= finish and absf(target.y) <= JAB_WIDTH and target.x >= 0 and target.x <= reach:
			_strike()
	angle = lerp_angle(angle,aim-side*0.48,_recovery(_jab_recovery(),finish))
	if elapsed >= finish + _jab_recovery():
		_enter(Phase.WALK)


# Hold visual poses between frames. Collision still uses the continuous sweep.
func _pose_angle() -> float:
	match phase:
		Phase.SWEEP, Phase.BACKSWING:
			var rear := phase == Phase.BACKSWING
			var duration := BACKSWING_TIME if rear else SWING
			var steps := 3.0 if rear else 6.0
			var t := roundf(maxf(0, elapsed) * steps / duration) / steps
			var arc := lerpf(HALF_ARC, TAU - HALF_ARC, t) if rear else lerpf(-HALF_ARC, HALF_ARC, t)
			return aim + side * arc
		Phase.WIND_UP:
			var t := floorf(elapsed * 6 / WINDUP) / 5.0
			return lerp_angle(start_angle, aim - side * HALF_ARC, smoothstep(0, 1, t))
	return snappedf(angle, TAU / 64.0)


func _trail(pose: float, radius: float, width: float, color: Color, sweep_sign := 0.0) -> void:
	var trail_side: float = side if sweep_sign == 0 else sweep_sign
	var arc := minf(2.1 if phase == Phase.BACKSWING else 1.22, (pose - aim) * side + HALF_ARC)
	if phase == Phase.ATT5BOWSLASH:
		arc = minf(2.4, (pose - start_angle) * side)
	if phase == Phase.CROW:
		arc = HALF_ARC - blade_spread if dual == Dual.FIRST else blade_spread
		if dual == Dual.SPIN:
			arc = minf(PI,TAU*elapsed/SPIN_CUT)
	if arc <= 0:
		return
	var origin:=pivot if phase==Phase.CROW else FLOOR_CENTER
	var points := PackedVector2Array()
	for i in range(25):
		var t := i / 24.0
		points.append(origin + Vector2.from_angle(pose - trail_side * arc * t) * Ground.SCALE * radius)
	for i in range(24, -1, -1):
		var t := i / 24.0
		points.append(origin + Vector2.from_angle(pose - trail_side * arc * t) * Ground.SCALE * (radius - width * Ground.OWL_REACH * (1 - t)))
	draw_colored_polygon(points, color)


func _wing_frame() -> int:
	var frame := int(flight_time * 8)
	if frame >= 8:
		frame = 2 + (frame - 8) % 6
	if flight_time > 0.2 and lift < 12:
		frame = 8 if lift > 6 else 9
	return frame


func _draw_wings(frame: int) -> void:
	for direction in [-1, 1]:
		draw_set_transform(Vector2(direction * 21, -90 - lift), 0, Vector2(direction, 1))
		draw_texture_rect_region(WINGS, Rect2(0, -112, 144, 224), Rect2(frame * 144, 0, 144, 224))
	draw_set_transform(Vector2.ZERO)


# The sheet uses 12 marching poses, 6 anticipation poses, 4 swing
# poses and 4 recovery poses. Hold the lowest pose after impact.
func _body_frame() -> int:
	match phase:
		Phase.WALK:
			return 2 * (int(stride * 6 / TAU) % 6)
		Phase.WIND_UP:
			return 12 + mini(5, int(elapsed * 6 / WINDUP))
		Phase.SWEEP:
			return 18 + mini(3, int(elapsed * 4 / SWING))
		Phase.REST:
			var duration := REAR_RECOVERY if rear_recoil else RECOVERY
			return 22 + roundi(3*_recovery(duration))
	return 0


func _draw_spin(time: float) -> void:
	# Helmet locks on first. Feet pivot and cape flares through the follow-through.
	# One held glance, then twelve evenly spaced turning poses.
	var frame := clampi(int((time - 0.04) * 13 / (SPIN_TIME - 0.04)), 0, 12)
	var t := frame * TAU / 12
	draw_set_transform(Vector2.ZERO, 0, Vector2(side, 1))
	draw_texture_rect_region(TURN, Rect2(-63, -144, 128, 148), Rect2(frame * 128, 0, 128, 148))
	var neck := Vector2(roundf(5*cos(t) + 2*sin(t)), roundf(3*cos(t) + 2*sin(t))) * 2
	neck.x *= side
	var facing := lerp_angle(gaze, PI / 2, smoothstep(0.25, SPIN_TIME, time))
	var view := roundi(angle_difference(PI / 2, facing) / (PI / 4))
	draw_set_transform(neck, 0, Vector2(-1 if view > 0 else 1, 1))
	draw_texture_rect_region(LOOK, Rect2(-31, -128, 64, 48), Rect2(absi(view) * 64, 0, 64, 48))
	if (phase == Phase.BACKSWING and elapsed < 0) or holy_stage():
		match absi(view):
			0: _pulse_eyes(Vector2(0,-103))
			1: _pulse_eyes(Vector2(9,-103),7)
			2: _pulse_eyes(Vector2(8,-103),0)


func _unhandled_key_input(event: InputEvent) -> void:
	if not in_transition() and event.is_action_pressed("toggle_dev_mode"):
		if testing():
			resume_fight()
		dev_mode = not dev_mode
		$Hitbox.visible = dev_mode
		player.get_node("Hitbox").visible = dev_mode
		_update_warning()
		get_viewport().set_input_as_handled()


func _eye_charge() -> float:
	match phase:
		Phase.WIND_UP:
			return elapsed / WINDUP
		Phase.BACKSWING:
			if elapsed < 0:
				return 1.0 + elapsed / REAR_FLASH
		Phase.ATTACK3OPP, Phase.COMBO_LUNGE:
			if elapsed < _jab_load():
				return elapsed / _jab_load()
		Phase.ATT5BOWSLASH:
			if elapsed<0:
				return 1.0+elapsed/BOW_WINDUP
		Phase.LAND:
			if elapsed <= BOW_END:
				return minf(1.0, elapsed / BOW_START)
	return -1.0


# Eye centers in the six windup poses, relative to the feet.
const WIND_EYES := [Vector2(0,-101), Vector2(-4,-99), Vector2(-6,-97),
	Vector2(-10,-99), Vector2(-10,-105), Vector2(-8,-107)]


func _pulse_eyes(center: Vector2, spacing := 9.0) -> void:
	var charge := _eye_charge()
	if holy_stage() and not arena.impact_frame:
		var power := 0.65+0.2*sin(holy_axes.age*10)+0.3*maxf(0,charge)
		for d in [-1,1]:
			var eye := center+Vector2(d*spacing,0)
			draw_circle(eye,9,Color(1,0.52,0.04,0.25*power))
			draw_circle(eye,5,Color(1,0.64,0.02,0.78*power))
			draw_rect(Rect2(eye-Vector2(3,2),Vector2(6,4)),Color("ffdc39"))
			draw_rect(Rect2(eye-Vector2(2,1),Vector2(4,2)),Color("ffffcc"))
			if spacing==0:
				break
		return
	if charge < 0 or arena.impact_frame:
		return
	var pulse := 0.5 + 0.5 * cos(charge * TAU * 2.25)
	var power := clampf(0.16 + charge * 0.72 + pulse * 0.29, 0, 1)
	for d in [-1,1]:
		var eye := center + Vector2(d * spacing,0)
		draw_circle(eye, 3 + 5 * power, Color(1,1,1,0.19 * power))
		draw_circle(eye, 2 + 2 * power, Color(1,1,1,0.52 * power))
		draw_rect(Rect2(eye - Vector2(2,1),Vector2(4,2)),Color(1,1,1,power))
		if spacing == 0:
			break


func _lift_spin_leg(source: Rect2) -> void:
	# The body's mirrored transform selects the leading leg for either spin.
	var amount := smoothstep(0.04,0.52,elapsed)
	var knee := Vector2(roundf(6 * amount), -roundf(21 * amount))
	# Draw around the lifted cutout, leaving transparent space below the hem.
	for part in [Rect2(0,0,128,104), Rect2(0,104,66,44), Rect2(94,104,34,44)]:
		draw_texture_rect_region(BODY, Rect2(part.position + Vector2(-63,-144),part.size),
			Rect2(source.position + part.position,part.size))
	draw_rect(Rect2(3,-40,28,32),Color("24242a"))
	for i in 4:
		draw_rect(Rect2(3+i*7,-39,4,30),Color("474851"))
	draw_rect(Rect2(3,-10,28,2),Color("b36729"))
	var leg := Rect2(source.position + Vector2(66,104),Vector2(28,44))
	draw_texture_rect_region(BODY,Rect2(Vector2(3,-40) + knee,leg.size),leg)


func _update_warning() -> void:
	if not show_danger() or health <= 0 or player.health <= 0 or arena.impact_frame:
		warning.hide()
		return
	var origin := position + FLOOR_CENTER*scale
	var direction := aim
	var radius := REACH if phase==Phase.CROW else AXE_REACH
	var extent := PI
	var lane := 0.0
	var progress := 0.0
	var waves := 1.0
	var sweep_triggers := false
	match phase:
		Phase.CROW:
			if dual in [Dual.APPROACH, Dual.REST, Dual.SLAM_REST, Dual.BOOMERANG, Dual.DRILL_REST]:
				warning.hide()
				return
			if dual in [Dual.DRILL_LOAD, Dual.DRILL]:
				origin = position
				radius = Ground.distance(position,drill_end)/scale.x + DRILL_REACH
				lane = DRILL_WIDTH
				progress = elapsed / DRILL_WINDUP if dual == Dual.DRILL_LOAD else 1.0
			elif dual in [Dual.SPIN_WAIT,Dual.SPIN]:
				progress = elapsed/SPIN_DELAY if dual == Dual.SPIN_WAIT else 1.0
			elif dual == Dual.LEAP:
				origin = slam_point
				radius = SLAM_RADIUS
				progress = elapsed / SLAM_TIME
			else:
				extent = SWEEP_EXTENT
				progress = elapsed / DUAL_LOAD if dual == Dual.LOAD else 1.0 + elapsed / DUAL_CUT
		Phase.LAND:
			if not dev_mode or elapsed > BOW_END:
				warning.hide()
				return
			origin = position
			radius = BOW_TRIGGER
			# The bow is a proximity trap. Stay bright while it is armed.
			progress = elapsed / BOW_START
			waves = 0.22
		Phase.ATT5BOWSLASH:
			progress=1.0+elapsed/BOW_WINDUP
		Phase.WIND_UP, Phase.SWEEP, Phase.ATTACK4COMBO:
			var spin := phase == Phase.ATTACK4COMBO or (phase == Phase.WIND_UP and (attack_count + 1) % 3 == 0)
			if not spin:
				extent = SWEEP_EXTENT
				sweep_triggers = not testing()
			progress = elapsed / WINDUP if phase == Phase.WIND_UP else 1.0 + elapsed / WINDUP
			waves = 2.0
		Phase.BACKSWING:
			direction += PI
			extent = PI - HALF_ARC + BLADE_MARGIN
			progress = 1.0 + elapsed / REAR_FLASH
		Phase.ATTACK3OPP, Phase.COMBO_LUNGE:
			if elapsed > _jab_load() + JAB_TRAVEL:
				warning.hide()
				return
			origin = position
			radius = Ground.distance(position,jab_end)/scale.x + AXE_REACH + EXTENSION
			lane = JAB_WIDTH
			progress = elapsed / _jab_load()
		_:
			warning.hide()
			return
	var shader := warning.material as ShaderMaterial
	shader.set_shader_parameter("red_only",not dev_mode)
	shader.set_shader_parameter("sweep_triggers", sweep_triggers)
	shader.set_shader_parameter("bow_trigger", _bowed())
	shader.set_shader_parameter("spin_trigger", phase == Phase.CROW and dual in [Dual.LOAD,Dual.FIRST,Dual.GAP,Dual.SECOND,Dual.SPIN_WAIT])
	shader.set_shader_parameter("spin_wait", phase == Phase.CROW and dual == Dual.SPIN_WAIT)
	shader.set_shader_parameter("edge_tolerance", EDGE_TOLERANCE*scale.x)
	shader.set_shader_parameter("rear_zone", Vector4(REAR_ZONE.position.x, REAR_ZONE.position.y, REAR_ZONE.end.x, REAR_ZONE.end.y)*scale.x)
	shader.set_shader_parameter("attack_origin", origin)
	shader.set_shader_parameter("axis", Vector2.from_angle(direction))
	shader.set_shader_parameter("reach", radius*scale.x)
	shader.set_shader_parameter("half_angle", extent)
	shader.set_shader_parameter("lane_radius", lane*scale.x)
	shader.set_shader_parameter("urgency", clampf(progress, 0, 1))
	shader.set_shader_parameter("wave", fposmod(progress * waves, 1.0))
	warning.show()


func _bowed() -> bool:
	return phase == Phase.LAND and elapsed >= BOW_START and elapsed <= BOW_END


func _landing_frame() -> int:
	if phase==Phase.ATT5BOWSLASH:
		return 3+roundi(5*smoothstep(-BOW_WINDUP,0,elapsed))
	if elapsed < BOW_START:
		return int(elapsed * 3 / BOW_START)
	return 3 + roundi(5 * smoothstep(BOW_END, LAND_TIME, elapsed))


func _draw_landing_dust() -> void:
	# Six held poses. Keep the burst running when the bow is interrupted.
	var frame := floori(debris_age * 6 / DEBRIS_TIME)
	for i in 10:
		var t := frame / float(4 + i % 3)
		if t >= 1.0:
			continue
		var direction := Vector2.from_angle(i * TAU / 10 + 0.18)
		var ground := direction * Vector2(1, 0.35) * (26 + t * (52 + i % 4 * 10))
		var rise := 4 * t * (1 - t) * (16 + i % 4 * 9)
		var chip := (ground - Vector2(0, rise)).snapped(Vector2(2, 2))
		var size := 6 + 2 * (i % 3)
		draw_rect(Rect2(chip, Vector2(size, size - 2)), Color("898091") if i % 2 else Color("675f70"))
		if frame < 4:
			draw_rect(Rect2(ground.round(), Vector2(14 - frame * 2, 6)), Color("b3a28b88"))


# Breathe during the recovery hold and while standing in the attack tester.
func _idle_breath() -> float:
	if airborne:
		return 0.0
	var hold := 0.0
	if phase==Phase.REST and not rear_recoil:
		hold = RECOVERY * 0.5
	elif phase==Phase.CROW and dual==Dual.REST:
		hold = DUAL_REST * 0.5
	if hold>0.0 and elapsed<hold:
		return roundf(2*sin(PI*PoseClock.sample(elapsed)/hold))
	if testing() and (phase==Phase.WALK or (phase==Phase.CROW and dual==Dual.APPROACH)):
		return roundf(2*sin(PoseClock.sample(elapsed)*PI))
	return 0.0


func _draw() -> void:
	if arena.room == arena.Room.ENTRANCE:
		_draw_entry(arena.intro_time)
		return
	if phase == Phase.CROW:
		_draw_dual()
		return
	if phase==Phase.ASCEND:
		HolyReveal.draw(self,elapsed)
		return
	if in_transition():
		TransitionAnim.draw(self, elapsed)
		return
	if not arena.impact_frame:
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.28))
		draw_circle(Vector2.ZERO, 39, Color("09081799"))
		draw_set_transform(Vector2.ZERO)
	var rising:=phase==Phase.ATT5BOWSLASH and elapsed<0
	if phase == Phase.LAND or rising:
		var frame := _landing_frame()
		if not rising and elapsed < 0.1:
			_draw_wings(8 if elapsed < 0.05 else 9)
		draw_set_transform(Vector2.ZERO, 0, Vector2(side, 1))
		draw_texture_rect_region(LAND_SHEET, Rect2(-63, -144, 128, 148), Rect2(frame * 128, 0, 128, 148))
		draw_set_transform(Vector2.ZERO)
		if elapsed <= BOW_END or holy_stage():
			var eye_y := [-103,-95,-77,-69,-69,-77,-89,-97,-103][frame] as int
			_pulse_eyes(Vector2(0,eye_y), 8 if frame >= 2 else 9)
	elif airborne or phase in [Phase.ATTACK3OPP, Phase.COMBO_LUNGE]:
		var frame := 10 + roundi(3 * _jab_extension())
		if airborne:
			frame = _wing_frame()
			_draw_wings(frame)
		draw_set_transform(Vector2(0, -lift), 0, Vector2(side, 1))
		draw_texture_rect_region(MOTION, Rect2(-63, -144, 128, 148), Rect2(frame * 128, 0, 128, 148))
		if not airborne:
			_pulse_eyes(Vector2(-6,-97))
	elif phase == Phase.ATT5BOWSLASH:
		_draw_spin(SPIN_TIME * elapsed / BOW_SPIN)
	elif phase == Phase.ATTACK4COMBO:
		_draw_spin(SPIN_TIME * elapsed / COMBO_SPIN)
	elif phase == Phase.BACKSWING:
		_draw_spin(elapsed)
	elif rear_recoil and elapsed + BACKSWING_TIME < SPIN_TIME:
		_draw_spin(elapsed + BACKSWING_TIME)
	else:
		draw_set_transform(Vector2(0, -lift+_idle_breath()), 0, Vector2(side, 1))
		var source := Rect2(_body_frame() * 128, 0, 128, 148)
		if phase == Phase.WIND_UP and (attack_count + 1) % 3 == 0:
			_lift_spin_leg(source)
		else:
			draw_texture_rect_region(BODY, Rect2(-63, -144, 128, 148), source)
		if phase == Phase.WIND_UP:
			_pulse_eyes(WIND_EYES[_body_frame() - 12])
		elif holy_stage():
			var f := _body_frame()
			var center := Vector2(0,-101)
			if f<12:
				center.y = [-101,-103,-105,-103,-101,-103][f/2]
			elif f>=18:
				center = [Vector2(-4,-101),Vector2(6,-97),Vector2(10,-93),Vector2(12,-89),Vector2(10,-91),Vector2(6,-95),Vector2(4,-99),Vector2(0,-101)][f-18]
			_pulse_eyes(center)
	draw_set_transform(Vector2.ZERO)
	if debris_age < DEBRIS_TIME and not arena.impact_frame:
		_draw_landing_dust()
	var pose := _pose_angle()
	if elapsed >= 0 and not arena.impact_frame and phase in [Phase.SWEEP, Phase.BACKSWING, Phase.ATTACK4COMBO, Phase.ATT5BOWSLASH]:
		_trail(pose, AXE_REACH, 42, Color("e9b74d94"))
		_trail(pose, AXE_REACH+1, 10, Color("ffffff"))
		_trail(pose, 100*AXE_SCALE, 5, Color("ffe8a0"))
		_trail(pose, 81*AXE_SCALE, 3, Color("fff6dd"))
	var grip_origin := FLOOR_CENTER - Vector2(0, lift-_idle_breath())
	if phase == Phase.WIND_UP:
		grip_origin.x += side * roundf(30 * sin(PI * elapsed / WINDUP))
	if phase == Phase.LAND or rising:
		grip_origin.y += 18 * sin(PI * _landing_frame() / 8.0)
	if phase in [Phase.ATTACK3OPP, Phase.COMBO_LUNGE]:
		var extension:=_jab_extension()
		grip_origin=grip_origin.lerp(Vector2.ZERO,smoothstep(0,_jab_load(),elapsed)*(1-_recovery(_jab_recovery(),_jab_load()+JAB_TRAVEL)))
		grip_origin+=Vector2.from_angle(aim)*Ground.SCALE*EXTENSION*extension
		if elapsed>=_jab_load() and elapsed<=_jab_load()+JAB_TRAVEL:
			pose=aim
	var shaft := Vector2.from_angle(pose)*Ground.SCALE
	if phase in [Phase.ATTACK3OPP, Phase.COMBO_LUNGE]:
		# Project the entire thrust into the same lane as the collision test.
		var thrust:=Transform2D(pose,Vector2(AXE_SCALE,side*JAB_WIDTH/34.0),0,Vector2.ZERO).scaled(Ground.SCALE)
		thrust.origin=grip_origin
		draw_set_transform_matrix(thrust)
	else:
		draw_set_transform(grip_origin, shaft.angle(), Vector2(shaft.length(), side)*AXE_SCALE)
	draw_texture(HALBERD, Vector2(-42, -34))
	for grip in [-15, 15]:
		var center: Vector2 = grip_origin + shaft * grip
		draw_set_transform(center, shaft.angle(), Vector2(signf(grip), side))
		draw_texture(WING_GRIP, Vector2(-12, -16))


func _draw_dual() -> void:
	if not arena.impact_frame:
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.27))
		draw_circle(Vector2.ZERO, 45, Color("08070eb0"))
		draw_set_transform(Vector2.ZERO)
	if throwing():
		blades.body(self)
		return
	if dual in [Dual.DRILL_LOAD, Dual.DRILL, Dual.DRILL_REST]:
		_draw_drill()
		return
	if dual in [Dual.LEAP, Dual.SLAM_REST]:
		_draw_slam()
		return
	var spinning := dual == Dual.SPIN
	var cutting := dual in [Dual.FIRST, Dual.SECOND, Dual.SPIN]
	var turn := side * TAU * floorf(elapsed*8/SPIN_CUT)/8 if spinning else 0.0
	var load := smoothstep(0, DUAL_LOAD, elapsed) if dual == Dual.LOAD else 1.0
	if dual == Dual.APPROACH:
		load = 0
	elif dual == Dual.REST:
		load = 1 - _recovery(DUAL_REST)
	var pose := roundi(load * (2 if cutting else 1))
	if dual == Dual.APPROACH:
		pose = roundi(absf(sin(stride)))
		if testing():
			pose = int(_idle_breath()>0)
	if spinning:
		draw_set_transform(Vector2(0,-63+roundf(4*sin(turn)*sin(turn))))
		_draw_crow_turn(turn,true)
		draw_set_transform(Vector2.ZERO)
	else:
		TransitionAnim._draw_reveal(self, TransitionAnim.DURATION, pose)
	var axis := Vector2.from_angle(aim+turn)
	var lateral := axis.orthogonal() * -1.0
	for hand: float in [-1.0, 1.0]:
		var grip := TransitionAnim._grip(self, hand, TransitionAnim.DURATION)
		var rot := hand * TransitionAnim._blade_tilt(TransitionAnim.DURATION)
		# Keep the hands apart so the blades form an X across the centerline.
		var direction := aim + turn + hand * blade_spread
		var offset := lateral * Ground.SCALE * hand * 26.0
		var tip := Vector2.from_angle(direction) * Ground.SCALE * REACH
		var crossed := 1.0 - blade_spread / HALF_ARC
		var blade_angle := (tip - offset).angle() - hand * crossed * 0.30
		grip = grip.lerp(pivot + offset, load) + Vector2.DOWN*_idle_breath()
		rot = lerp_angle(rot, blade_angle + (PI if hand < 0 else 0.0), load)
		var length_scale := lerpf(1,(Vector2.from_angle(direction)*Ground.SCALE).length(),load)
		draw_set_transform(grip.round(), rot, Vector2(hand*length_scale, 1))
		TransitionAnim.draw_blade(self)
		draw_set_transform(grip.round(), rot, Vector2(hand, 1))
		TransitionAnim._hand(self, Vector2(-12, -13), TransitionAnim.DURATION)
		draw_set_transform(Vector2.ZERO)
		if cutting and not arena.impact_frame:
			var sweep_sign := side if spinning else (-hand if dual == Dual.FIRST else hand)
			_trail(direction, REACH, 24, Color("7771b599"), sweep_sign)
			_trail(direction, REACH, 7, Color("f5efff"), sweep_sign)


func _draw_slam() -> void:
	var landed := dual == Dual.SLAM_REST
	var t := 1.0 if landed else elapsed / SLAM_TIME
	var rise := smoothstep(0, 0.48, t)
	var drop := smoothstep(0.66, 1, t)
	var recover := _recovery(SLAM_REST_TIME) if landed else 0.0
	var frame := roundi((2 * rise + 3 * drop) * (1 - recover))
	var sink := roundf(12 * (1 - smoothstep(0.14, 0.62, elapsed))) if landed else 0.0
	draw_set_transform(Vector2.DOWN * (sink - lift))
	TransitionAnim._draw_reveal(self, TransitionAnim.DURATION, frame)
	draw_set_transform(Vector2.ZERO)
	if landed and not arena.impact_frame:
		if debris_age < DEBRIS_TIME:
			_draw_landing_dust()
			TransitionAnim._downwash(self, debris_age)
		if elapsed < 0.18:
			var u := elapsed / 0.18
			draw_set_transform(Vector2(0,30),0,Ground.SCALE)
			draw_circle(Vector2.ZERO, SLAM_RADIUS * sqrt(u), Color(1, 0.92, 0.78, 1-u), false, 5)
	for hand: float in [-1.0, 1.0]:
		var rest := TransitionAnim._grip(self, hand, TransitionAnim.DURATION)
		var grip := rest.lerp(Vector2(hand * 54, -110), rise)
		grip = grip.lerp(Vector2(hand * 40, -67), drop).lerp(rest, recover)
		var tilt := TransitionAnim._blade_tilt(TransitionAnim.DURATION)
		var rot := lerpf(tilt, -1.05, rise)
		rot = lerpf(lerpf(rot, 2.05, drop), tilt, recover)
		var center := grip + Vector2.DOWN * (sink - lift)
		if drop > 0 and not landed and not arena.impact_frame:
			draw_arc(center, 103*Ground.OWL_REACH, hand * (rot - 1.25) + (PI if hand < 0 else 0.0),
				hand * rot + (PI if hand < 0 else 0.0), 14, Color("dedcffa0"), 9)
		draw_set_transform(center.round(), hand * rot, Vector2(hand, 1))
		TransitionAnim.draw_blade(self)
		TransitionAnim._hand(self, Vector2(-12, -13), TransitionAnim.DURATION)
		draw_set_transform(Vector2.ZERO)


func _start_throw() -> void:
	boosted_drills = 0
	since_drill = INF
	lift = 0
	warning.hide()
	_dual_step(Dual.BOOMERANG)
	blades.begin(self)


func _finish_throw() -> void:
	blades.release(self)
	_dual_step(Dual.APPROACH)
	foreground.queue_redraw()


func _draw_foreground() -> void:
	if throwing():
		blades.draw(self, foreground)


func _aim_drill() -> void:
	var offset: Vector2 = (player.position - position)/Ground.SCALE
	aim = offset.angle()
	# Clip the extension along the locked ray so diagonal charges stay straight.
	var grid := DrillCourt.FLOOR.affine_inverse()
	var target: Vector2 = grid * player.position
	var step := grid * (offset.normalized()*Ground.SCALE)
	var extra := DRILL_OVERSHOOT
	for i in 2:
		if absf(step[i]) > 0.00001:
			var edge:float = signf(step[i]) * arena.arena_limit
			extra = minf(extra, maxf(0, (edge - target[i]) / step[i]))
	drill_end = player.position + offset.normalized() * Ground.SCALE * extra
	# Lock speed at windup, including recovery in the repeat window.
	drill_speed = DRILL_SPEED
	if since_drill <= DRILL_REPEAT_WINDOW + 0.000001:
		drill_speed *= DRILL_REPEAT_MULTIPLIER
		boosted_drills += 1
	else:
		boosted_drills = 0
	drill_duration = Ground.distance(position,drill_end) / drill_speed
	drill_turns = maxi(1, roundi(drill_duration * 3.0 * DRILL_RATE))


func _draw_drill() -> void:
	var flying := dual == Dual.DRILL
	var lean := 1.0
	if dual == Dual.DRILL_LOAD:
		lean = smoothstep(0, DRILL_WINDUP * 0.85, elapsed)
	elif dual == Dual.DRILL_REST:
		lean = 1 - _recovery(DRILL_RECOVERY)
	var axis := Vector2.from_angle(aim)
	var across := axis.rotated(PI / 2)*Ground.SCALE
	axis *= Ground.SCALE
	# Sample the roll with the other poses. Finish on a complete turn.
	var spin := TAU * drill_turns * clampf(elapsed / drill_duration, 0, 1) if flying else 0.0
	var hub := Vector2(0, -26)
	var pitch := wrapf(axis.angle() + PI / 2, -PI, PI) * lean
	var center := Vector2(0, -64).lerp(hub - axis * 42, lean)
	# Turn side-on during the windup, then roll about the locked charge axis.
	spin += lean * PI / 3
	if flying and not arena.impact_frame:
		for i in 7:
			var offset := across * (i - 3) * 10
			var tail := center + offset - axis * (22 + 12 * sin(spin + i))
			draw_line(tail, tail - axis * (44 + 24 * cos(i + spin)), Color("b9a4ff88"), 3)
	draw_set_transform(center.round(), pitch)
	_draw_crow_turn(spin)
	draw_set_transform(Vector2.ZERO)
	for hand: float in [-1.0, 1.0]:
		var grip := TransitionAnim._grip(self, hand, TransitionAnim.DURATION)
		var orbit := across * (31 * cos(spin)) + axis * (10 * sin(spin))
		grip = grip.lerp(hub + hand * orbit, lean)
		var rot := hand * TransitionAnim._blade_tilt(TransitionAnim.DURATION)
		var tip := hub + axis * DRILL_REACH
		var blade_angle := (tip - grip).angle() + hand * 0.31
		rot = lerp_angle(rot, blade_angle + (PI if hand < 0 else 0.0), lean)
		draw_set_transform(grip.round(), rot, Vector2(hand, 1))
		TransitionAnim.draw_blade(self)
		TransitionAnim._hand(self, Vector2(-12, -13), TransitionAnim.DURATION)
		draw_set_transform(Vector2.ZERO)
	if flying and not arena.impact_frame:
		for i in 3:
			var streak := PackedVector2Array()
			for j in 13:
				var a := spin + j * PI / 12 + i * 1.4
				streak.append(hub + axis * (i * 43 + 12 * sin(a)) + across * (42 - i * 10) * cos(a))
			draw_polyline(streak, Color("f3eaffcd"), 3)


# Layer the standing crow around its longitudinal axis. Sprite coordinates
# below are from the first 160 x 184 frame, centered at (79, 116).
func _draw_crow_turn(turn: float, spinning := false) -> void:
	var front := cos(turn)
	var depth := sin(turn)
	var near_side := 1 if depth >= 0 else -1
	for flank: int in [-near_side, near_side]:
		var leg := Rect2(48 if flank < 0 else 80, 138, 30, 44)
		var foot_x := roundf(flank * 16 * front)
		var step := roundf(flank * depth * 5)
		draw_texture_rect_region(TransitionAnim.DARK_CROW, Rect2(foot_x - 15, 18 + step, 30, 44), leg)
	_draw_turn_wing(-near_side, front, depth, spinning)
	# Clip the hidden edge of the plate without rescaling the visible pixels.
	draw_rect(Rect2(-23, -27, 46, 51), Color("222b41"))
	if front > 0.01:
		var width := maxf(2, roundf(50 * front))
		var x := roundf(-depth * 14 - width / 2)
		draw_texture_rect_region(TransitionAnim.DARK_CROW, Rect2(x, -22, width, 44), Rect2(54 + (50 - width if depth > 0 else 0), 94, width, 44))
	else:
		for flank: int in [-1, 1]:
			draw_texture_rect_region(TransitionAnim.DARK_CROW, Rect2(flank * 11 - 16, -20, 32, 64),
				Rect2(22 if flank < 0 else 104, 100, 32, 64))
	_draw_turn_wing(near_side, front, depth, spinning)
	if spinning and front<0.99:
		# Turn the beak away with the breastplate, exposing the nape from behind.
		var x := roundf(-depth*8)
		draw_circle(Vector2(x,-44),18,Color("111426"))
		draw_circle(Vector2(x,-46),15,Color("28324a"))
		for j in range(-2,3):
			var feather := Vector2(x+j*7,-48+abs(j)*2)
			draw_line(feather,feather+Vector2(depth*8,-14),Color("171c30"),5)
		if front>=-0.01:
			var eye := Vector2(x-signf(depth)*10,-43)
			draw_rect(Rect2(eye-Vector2(4,3),Vector2(8,7)),Color("080a17"))
			draw_rect(Rect2(eye-Vector2(1,1),Vector2(3,3)),Color("fff2c0"))
			var beak := Vector2(x-signf(depth)*12,-38)
			draw_colored_polygon([beak,beak+Vector2(-signf(depth)*14,8),beak+Vector2(0,11)],Color("080b18"))
		return
	# The crest, eyes and beak share the pitch but never the roll.
	var head := TransitionAnim.DARK_CROW
	draw_texture_rect_region(head, Rect2(-25, -62, 50, 26), Rect2(54, 54, 50, 26))
	draw_texture_rect_region(head, Rect2(-19, -36, 38, 6), Rect2(60, 80, 38, 6))
	draw_texture_rect_region(head, Rect2(-11, -30, 22, 8), Rect2(68, 86, 22, 8))


func _draw_turn_wing(flank: int, front: float, depth: float, spinning: bool) -> void:
	var z := flank * depth
	var width := 32
	var x := roundf(flank * 41 * front - width / 2)
	var y := roundf(-36 - z * 4)
	var src := Rect2(22 if flank < 0 else 104, 80, 32, 84)
	var shade := 1.0 + minf(0, z) * 0.42
	if spinning:
		var shoulder := Vector2(roundf(flank*31*front),y+10)
		var spread := -flank*0.72*front
		var body := Vector2(0,-63+roundf(4*depth*depth))
		draw_line(Vector2(shoulder.x*0.65,y+14),shoulder,Color("252e45"),18)
		draw_set_transform(body+shoulder,spread)
		draw_texture_rect_region(TransitionAnim.DARK_CROW,Rect2(-16,-10,width,84),src,Color(shade,shade,shade))
		draw_set_transform(body)
	else:
		draw_texture_rect_region(TransitionAnim.DARK_CROW, Rect2(x, y, width, 84), src, Color(shade, shade, shade))


func _draw_entry(time: float) -> void:
	var t := PoseClock.sample(time)
	var land: float = get_parent().LAND
	var approach := smoothstep(1.0, land, t)
	var age := t - land
	draw_set_transform(Vector2.ZERO, 0, Vector2(1,0.28))
	draw_circle(Vector2.ZERO, 12 + 29 * approach, Color(0.04,0.03,0.09,0.68 * approach))
	draw_set_transform(Vector2.ZERO)
	if t < 0.9:
		return
	var height := roundf(338 * (1 - approach))
	var fall := Vector2.UP * height
	var reach := smoothstep(3.86,5.02,t)
	var free_at: float=get_parent().AXE_FREE
	var beat: float=get_parent().WING_BEAT
	var pull := smoothstep(5.42,free_at,t)
	var strain:=sin(PI*pull)
	var snap:=smoothstep(free_at,beat,t)
	var rebound:=smoothstep(beat,beat+0.38,t)
	var flex:=strain*(0.13+0.035*sin(t*14))+0.07*pull-0.76*snap+0.45*rebound
	var settle := smoothstep(8.28,9.16,t)
	var spread := smoothstep(3.12,4.02,t) * (1 - smoothstep(beat,8.65,t))
	if spread > 0:
		_draw_entry_primaries(spread,flex)
	var wing_frame := [2,3,4,5,6,7,6,5][int(t * 9) % 8] as int
	for hand: int in [-1,1]:
		var frame := wing_frame
		if age >= 0:
			frame = 7 + mini(2, int(age * 9))
			if age > 0.34:
				if hand > 0 or spread <= 0:
					continue
				frame = roundi(lerpf(9,6,spread))
		var unfold:=spread if hand<0 else 0.0
		draw_set_transform(Vector2(hand * 21,-90) + fall,(0.37+flex)*unfold,Vector2(hand*(1+unfold),1+0.48*unfold))
		var region := Rect2(frame * 144,0,144,224)
		draw_texture_rect_region(WINGS,Rect2(0,-112,144,224),region)
		if hand < 0 and spread > 0:
			draw_texture_rect_region(WINGS,Rect2(0,-112,144,224),region,Color(0.045,0.035,0.1,spread * 0.96))
	draw_set_transform(fall)
	var body_rect := Rect2(-63,-144,128,148)
	if age < 0:
		draw_texture_rect_region(MOTION,body_rect,Rect2(wing_frame*128,0,128,148))
	else:
		var pose := roundi(3 * smoothstep(0,0.1,age) + 5 * smoothstep(0.36,0.86,age))
		draw_texture_rect_region(LAND_SHEET,body_rect,Rect2(pose*128,0,128,148))
		if age < 0.85:
			TransitionAnim._downwash(self,age)
	_draw_entry_feathers(t,free_at)
	# Hold the wing high while the opposite hand crosses the breastplate.
	var left := Vector2(-39,-48).lerp(Vector2(-62,-73),spread)
	var socket := Vector2(-210,-103)+Vector2(18,-9)*strain
	var right := Vector2(39,-48).lerp(socket + Vector2.LEFT * 108,reach)
	right.y -= roundf(16 * sin(PI * reach))
	if t >= 5.42:
		right = (socket + Vector2.LEFT * 108).lerp(Vector2(48,-68),pull)
	var raise := smoothstep(free_at,8.48,t)
	var tilt := lerpf(PI, TAU - 1.18,raise)
	tilt = lerpf(tilt, TAU - 0.62,settle)
	var axis := Vector2.from_angle(tilt)
	var grip := (right - axis * 15).lerp(Vector2(46,-84),raise).lerp(pivot,settle)
	# Clip both the hand and the weapon at the same fixed feather edge.
	if t >= 5.42:
		var exposed := clampf(roundf((grip.x-socket.x)/AXE_SCALE + 42),0,HALBERD.get_width())
		if raise > 0:
			exposed = HALBERD.get_width()
		draw_set_transform(grip.round(),tilt,Vector2.ONE*AXE_SCALE)
		draw_texture_rect_region(HALBERD,Rect2(-42,-34,exposed,68),Rect2(0,0,exposed,68))
		draw_set_transform(Vector2.ZERO)
		right = grip + axis * 15
		left = left.lerp(grip - axis * 15,smoothstep(free_at,8.48,t))
	draw_set_transform(left.round()+fall,(tilt-TAU)*raise,Vector2(-1,1))
	draw_texture(WING_GRIP,Vector2(-12,-16))
	draw_set_transform(Vector2.ZERO)
	var hidden := clampf(roundf(socket.x - right.x + 12),0,24)
	if hidden < 24:
		draw_set_transform(right.round()+fall,(tilt-TAU)*raise)
		draw_texture_rect_region(WING_GRIP,Rect2(hidden-12,-16,24-hidden,26),Rect2(hidden,0,24-hidden,26))
	draw_set_transform(Vector2.ZERO)
	if t > 4.68 and t < 7.95:
		var intensity := smoothstep(4.68,5.35,t) * (1 - smoothstep(7.45,7.95,t))
		for i in 12:
			var u := fposmod(t * 0.95 + i * 0.37,1.0)
			var mote := socket + Vector2(-6 - 38*u, sin(7.0*i)*(8 + u*30))
			draw_rect(Rect2(mote.round(),Vector2(3,2)),Color(1,0.75,0.32,intensity*(1-u)))


func _draw_entry_feathers(t: float,free_at: float) -> void:
	# Two waves of loose feathers, a trickle during the pull and a burst on release.
	for i in 36:
		var burst:=i>=12
		var age:=t-(free_at+(i%3)*0.04 if burst else 5.62+i*0.17)
		if age<0 or age>1.2:
			continue
		var dir:=Vector2.from_angle(2.15+fposmod(i*2.4,3.4))
		var speed:=(170+13*(i%10))*(1.0 if burst else 0.52)
		var at:=Vector2(-210,-85)+dir*speed*age+Vector2(14*sin(age*9+i),145*age*age)
		var turn:=dir.angle()+age*(4+i%5)*(-1 if i%2 else 1)
		var alpha:=1-smoothstep(0.65,1.2,age)
		draw_set_transform(at.round(),turn,Vector2(1,0.4+0.6*absf(cos(turn)))*(0.65+0.16*(i%4)))
		draw_colored_polygon([Vector2(-10,0),Vector2(-4,-3),Vector2(4,-3),Vector2(10,0),Vector2(3,3),Vector2(0,1),Vector2(1,3),Vector2(-5,2)],Color("080811",alpha))
		draw_line(Vector2(-12,0),Vector2(5,-1),Color("434058",alpha),1)
	draw_set_transform(Vector2.ZERO)


func _draw_entry_primaries(spread: float,flex: float) -> void:
	# Keep a solid shadow under the primaries as the wing fans up and out.
	var shoulder:=Vector2(-26,-90)
	var hinge:=Transform2D(flex,Vector2.ZERO)
	hinge.origin=shoulder-hinge*shoulder
	draw_set_transform_matrix(hinge)
	var outline:=PackedVector2Array()
	for edge in [Vector2(-26,-96),Vector2(-150,-194),Vector2(-356,-204),
			Vector2(-311,-109),Vector2(-231,-25),Vector2(-89,-33),Vector2(-26,-60)]:
		outline.append(shoulder.lerp(edge,spread))
	draw_colored_polygon(outline,Color("0b0b18"))
	for i in range(12,-1,-1):
		var root:=Vector2(-30,-97+4*i)
		var end:=Vector2(-440+12*i+1.08*i*i,-251+20*i)
		var tip:=root.lerp(end,spread)
		var shaft:=tip-root
		var edge:=shaft.orthogonal().normalized()*(-23*spread)
		var middle:=root+shaft*0.6
		var feather:=PackedVector2Array([root,middle-edge,tip,tip-shaft*0.21+edge*0.85,middle+edge,root+edge])
		draw_colored_polygon(feather,Color("121322") if i%2 else Color("181928"))
		draw_polyline(feather,Color("080811"),2)
		draw_line(middle-edge*0.78,tip,Color("484662"),2)
	# Overlapping dark barbs form the pocket behind the hand.
	for i in 8:
		var base:=Vector2(-97,-78+4*i)
		var tip:=Vector2(-347+15*i,-190+23*i)
		var middle:=base.lerp(tip,0.61)
		draw_set_transform_matrix(hinge*Transform2D(0,Vector2.ONE*spread,0,shoulder*(1-spread)))
		draw_colored_polygon([base,middle+Vector2.UP*22,tip,middle+Vector2.DOWN*20],Color("070713dc"))
	draw_set_transform(Vector2.ZERO)


# Manual trials reuse the combat state machine, stopping at its next idle state.
const TEST_MOVES := [
	"1   Basic sweep", "2   Backswing", "3   Edge lunge", "4   Spin right",
	"5   Bow slash", "2.1   Dual slice", "2.2   Slam", "2.2   Forced slam",
	"2.3   Boomerang", "2.3   Talon grab", "2.4   Drill", "2.4   Boosted drill",
	"4   Spin left", "2.1   Spin follow-up", "II   Holy axes",
]
const TEST_REPEAT_DELAY := 0.75
var loop_tests := false
var active_test := -1
var fight_snapshot := {}


func testing() -> bool:
	return not fight_snapshot.is_empty()


func open_tests() -> void:
	if testing() or not dev_mode or in_transition() or health <= 0 or player.health <= 0:
		return
	fight_snapshot = {
		"crow": phase == Phase.CROW, "boss_pos": position, "hp": health,
		"player_pos": player.position, "player_hp": player.health,
		"potions": player.potions, "count": attack_count, "dual_count": phase_two_count,
	}
	_stage_test()


func _stage_test() -> void:
	player.axes.reset()
	player.bleeds.clear()
	holy_axes.clear()
	if throwing():
		_finish_throw()
	_enter(Phase.WALK)
	dual = Dual.APPROACH
	warning.hide()
	foreground.queue_redraw()
	attack_count = 0
	phase_two_count = 0
	boosted_drills = 0
	since_drill = INF
	flight_time = 0
	debris_age = DEBRIS_TIME
	hit = false
	flash = 0
	hurt_left = 0
	player.modulate = Color.WHITE
	player.health = player.max_health
	player.potions = player.MAX_FLASKS
	player._ground()
	player.slash_left = 0
	player.cooldown = 0
	player.reset_dashes()
	player.get_node("Slash").queue_redraw()
	player.move(Vector2.ZERO, 0)
	queue_redraw()


func resume_fight() -> void:
	if not testing():
		return
	_stage_test()
	loop_tests = false
	active_test = -1
	var saved := fight_snapshot
	fight_snapshot = {}
	if saved.crow:
		_enter(Phase.CROW)
	position = saved.boss_pos
	health = saved.hp
	if holy_stage():
		holy_axes.summon(self)
	player.position = saved.player_pos
	player.health = saved.player_hp
	player.potions = saved.potions
	attack_count = saved.count
	phase_two_count = saved.dual_count


func test_attack(index: int) -> void:
	if not testing() or index < 0 or index >= TEST_MOVES.size():
		return
	active_test = index
	_stage_test()
	position = Vector2(-60, 0)
	player.position = Vector2(18, -14)
	health = max_hp if index < 5 else reveal_hp
	side = 1
	aim = 0
	angle = -0.48
	gaze = 0
	if index == 12:
		index = 3
		side = -1
		aim = PI
		angle = PI + 0.48
		player.position = position + Vector2(-78,-14)
		health = max_hp
	if index==14:
		health = holy_hp
		holy_axes.summon(self)
	elif index >= 5:
		_enter(Phase.CROW)
	match index:
		0, 3:
			attack_count = 2 if index == 3 else 0
			_enter(Phase.WIND_UP)
		1:
			aim = PI
			angle = aim + HALF_ARC
			_enter(Phase.BACKSWING)
			elapsed = -REAR_FLASH
		2:
			_start_jab((player.position - position)/Ground.SCALE)
		4:
			player.position = position + Vector2(48, 0)
			_enter(Phase.LAND)
		5:
			_dual_step(Dual.LOAD)
		13:
			blade_spread = HALF_ARC
			_dual_step(Dual.SPIN_WAIT)
		6, 7:
			_start_slam(index == 7)
		8, 9:
			health = throw_hp
			player.position = position + Vector2(170 if index == 8 else 32, 0)
			_start_throw()
			if index == 9:
				# Start at release so the grab cannot be skipped by moving away.
				elapsed = Boomerang.LOAD
				blades._grab(self)
		10, 11:
			position = Vector2(-210, 0)
			player.position = Vector2(80, 0)
			if index == 11:
				since_drill = 0
			_aim_drill()
			_dual_step(Dual.DRILL_LOAD)
	_update_warning()
	_refresh_pose()
