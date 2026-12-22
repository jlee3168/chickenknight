extends RefCounted

const PoseClock := preload("res://pose_clock.gd")
const Ground := preload("res://floor_metric.gd")

enum State { READY, ATT1_CHARGE, ATT1_SWEEP, RESET, ATT2_CHARGE, ATT2_LUNGE, RECOIL, ATT50, ATT3_CHARGE, ATT3_LUNGE }
const ATT3_DISTANCE:=665.0
const ATT3_SPEED:=2050.0
const ATT3_WIND:=0.28
var att3_enabled:=false
const SHADOW_COUNT:=5
const FADE_INTO_SHADOW:=0.54
var phase_two:=false
var enchanted:=false
const RapierMoves:=preload("res://rapier_moves.gd")
var kit:RapierMoves

var shadow_run:=false
var shadow_angle:=0.0
var next_shadow:=false
var last_player:=Vector2.INF
var player_velocity:=Vector2.ZERO

# Hold each pose like Owlknight, but never skip a short thrust, strike or teleport.
func pose_stamp() -> Vector3i:
	if kit:
		return Vector3i(100+kit.phase,kit.count*2+int(kit.struck),PoseClock.frame(kit.time))
	return Vector3i(state,index,PoseClock.frame(time))

func intangible() -> bool:
	return shadow_run or (kit!=null and kit.intangible())

func start_att50(crow) -> void:
	phase_two=true
	shadow_run=true
	next_shadow=false
	index=0
	shadow_angle=((crow.position-crow.player.position)/Ground.SCALE).angle()
	enter(State.ATT50)

func shadow_entry(crow) -> void:
	# Select an intercept once, then leave the whole windup to change course.
	var court=crow.get_parent().court
	var lead:float=charge_time()+(286.0-REACH)*crow.scale.x/2150.0
	var target:Vector2=court.constrain(crow.player.position+player_velocity*lead)
	var partner=crow.get_parent().get_node("Crow") if crow.phantom else crow.twin
	var previous:=shadow_angle
	var first:=randf_range(0,TAU)
	var best:=-INF
	for attempt in 32:
		var angle:=first+attempt*TAU/32
		var point:Vector2=target+Vector2.from_angle(angle)*Ground.SCALE*286*crow.scale.x
		if court.constrain(point).distance_to(point)>0.01:continue
		# Opposite directions still cover the same lane. Favor crossing axes.
		var score:=absf(sin(angle-previous))+randf()*0.65
		if partner and partner.moves.shadow_run:
			score+=2.0*absf(sin(angle-partner.moves.shadow_angle))
		if score>best:
			crow.position=point
			shadow_angle=angle
			best=score
	aim=((target-crow.position)/Ground.SCALE).angle()
	blade=aim
	start=crow.position
	end=court.constrain(target+Vector2.from_angle(aim)*Ground.SCALE*112*crow.scale.x)
	enter(State.ATT2_CHARGE)

func leg_lift() -> float:
	if shadow_run or index!=0:return 0.0
	if state==State.ATT2_CHARGE:return smoothstep(0.0,0.29,time)
	if state==State.ATT2_LUNGE:return 1.0-smoothstep(0,0.09,time)
	return 0.0

const ARC := PI*1.5
const REACH := 165.0 * Ground.BOSS_REACH
const WIND := 0.85
const SWEEP := 0.30
const LANE_HALF := 10.0 * Ground.BOSS_REACH
const DASH_SPEED := 1300.0
const RECOIL_TIME := 1.5
var state := State.READY
var time := 0.0
var aim := PI/2
var index := 0
var hit := false
var start := Vector2.ZERO
var end := Vector2.ZERO
var previous_angle := 0.0
var blade := PI/2+1.71
var flash := 0.0


func enter(next: State) -> void:
	state = next
	time = 0
	hit = false
	previous_angle = blade


func charge_time() -> float:
	if shadow_run:return 0.52 if index==0 else 0.35
	return 0.56 if index == 0 else 0.36


func plan_lunge(crow) -> void:
	start = crow.position
	var direction := Vector2.from_angle(aim)*Ground.SCALE
	# Clip the ray to the diamond rather than bending the dash along a wall.
	var reach := minf(265*crow.scale.x, Ground.distance(start,crow.player.position)+68*crow.scale.x)
	if state==State.ATT3_CHARGE:reach=ATT3_DISTANCE*crow.scale.x
	var route = crow.get_parent()
	var grid: Transform2D = route.court.FLOOR.affine_inverse()
	var local: Vector2 = grid*(start-route.origin)
	var ray := grid.basis_xform(direction)
	for axis in 2:
		if not is_zero_approx(ray[axis]):
			var bound: float = signf(ray[axis])*route.court.arena_limit
			reach = minf(reach,(bound-local[axis])/ray[axis])
	end = start+direction*maxf(0,reach)


func strike(crow, damage: float) -> void:
	var p = crow.player
	if hit:return
	hit = true
	if p.evaded_boss_attack() or p.boss_hurt_left>0:return
	p.take_boss_damage(crow,damage)
	flash = 0.14
	p.modulate = Color("ff8476")


func step(crow, delta: float) -> void:
	var p = crow.player
	if phase_two and not kit:
		if last_player.is_finite() and delta>0:
			var velocity:Vector2=(p.position-last_player)/delta
			# Ignore dash and teleport spikes. Delta includes the gauntlet slowdown.
			player_velocity=velocity if velocity.length()<=p.speed*1.3 else Vector2.ZERO
		last_player=p.position
	var offset: Vector2 = (p.position-crow.position)/Ground.SCALE/crow.scale
	if flash > 0:
		flash = maxf(0,flash-delta)
		if flash == 0:
			p.modulate = Color.WHITE
	var last := time
	time += delta
	if phase_two:crow.advance_shadows(delta)
	if kit:
		kit.step(crow,delta)
		return
	match state:
		State.ATT50:
			if time>=FADE_INTO_SHADOW:shadow_entry(crow)
		State.READY:
			if time >= 0.75:
				aim = offset.angle()
				enter(State.ATT1_CHARGE)
		State.ATT1_CHARGE:
			if time < WIND*0.55:
				aim = offset.angle()
			blade = lerp_angle(previous_angle,aim-ARC/2,smoothstep(0,WIND*0.8,time))
			if time >= WIND:
				enter(State.ATT1_SWEEP)
		State.ATT1_SWEEP:
			var low := ARC*minf(1,last/SWEEP)
			var high := ARC*minf(1,time/SWEEP)
			blade = aim-ARC/2+high
			var bearing := wrapf(offset.angle()-aim+ARC/2,0,TAU)
			if bearing >= low and bearing <= high and offset.length() <= REACH:
				strike(crow,16)
			if time >= SWEEP:
				if att3_enabled:
					aim=offset.angle()
					enter(State.ATT3_CHARGE)
					plan_lunge(crow)
				else:
					enter(State.RESET)
		State.ATT3_CHARGE:
			blade=lerp_angle(previous_angle,aim,smoothstep(0,0.18,time))
			if time>=ATT3_WIND:
				enter(State.ATT3_LUNGE)
		State.RESET:
			if time >= 0.78:
				index = 0
				aim = offset.angle()
				enter(State.ATT2_CHARGE)
				plan_lunge(crow)
		State.ATT2_CHARGE:
			if not shadow_run and time < charge_time()-0.16:
				aim = offset.angle()
			blade = lerp_angle(previous_angle,aim,smoothstep(0,charge_time()-0.10,time))
			if not shadow_run:plan_lunge(crow)
			if time >= charge_time():
				enter(State.ATT2_LUNGE)
		State.ATT2_LUNGE,State.ATT3_LUNGE:
			var fencing:=state==State.ATT3_LUNGE
			var speed:=ATT3_SPEED if fencing else 2150.0 if shadow_run else DASH_SPEED
			var old: Vector2 = crow.position
			crow.position = Ground.advance(old,end,speed*delta*crow.get_parent().court.heat.movement())
			var local := offset.rotated(-aim)
			var distance:float = Ground.distance(old,crow.position)/crow.scale.x
			if absf(local.y) <= LANE_HALF and local.x >= 0 and local.x <= distance+REACH:
				strike(crow,12 if fencing else 8 if shadow_run else 10)
			if crow.position.is_equal_approx(end) and time >= 0.10:
				if fencing:
					enter(State.RESET)
					return
				index += 1
				if shadow_run:
					crow.leave_shadow(index<SHADOW_COUNT)
					if index<SHADOW_COUNT:
						shadow_entry(crow)
					else:
						shadow_run=false
						enter(State.RECOIL)
				elif index == 3:
					next_shadow=phase_two
					enter(State.RECOIL)
				else:
					aim = ((p.position-crow.position)/Ground.SCALE/crow.scale).angle()
					enter(State.ATT2_CHARGE)
					plan_lunge(crow)
		State.RECOIL:
			blade = lerp_angle(previous_angle,PI-0.22,smoothstep(0.32,RECOIL_TIME,time))
			if time >= RECOIL_TIME-0.000001:
				if next_shadow:
					start_att50(crow)
				else:
					aim = offset.angle()
					enter(State.ATT1_CHARGE)


func stance() -> float:
	match state:
		State.ATT3_CHARGE:return 0.2
		State.ATT3_LUNGE:return 1.9
		State.ATT1_CHARGE: return 1-smoothstep(0,WIND,time)
		State.ATT1_SWEEP: return smoothstep(0,SWEEP,time)
		State.ATT2_CHARGE: return lerpf(1.0 if index==0 else 1.4,0.25,smoothstep(0,charge_time(),time))
		State.RECOIL: return 1+0.4*(1-smoothstep(0,0.48,time))
		State.ATT2_LUNGE: return lerpf(0.25,1.4,smoothstep(0,0.09,time))
	return 1.0


func crouch() -> int:
	match state:
		State.READY: return 5
		State.ATT3_CHARGE:return roundi(12*smoothstep(0,ATT3_WIND,time))
		State.ATT3_LUNGE:return 13
		State.ATT1_CHARGE: return roundi(5+4*smoothstep(0,WIND,time))
		State.ATT1_SWEEP: return roundi(9*(1-smoothstep(0,SWEEP,time)))
		State.ATT2_CHARGE: return roundi(lerpf(0 if index==0 else 7,11,smoothstep(0,charge_time(),time)))
		State.ATT2_LUNGE: return roundi(11-4*smoothstep(0,0.09,time))
		State.RECOIL: return roundi(7+7*smoothstep(0,0.18,time)-9*smoothstep(0.72,RECOIL_TIME,time))
	return 0


func eyes(crow, eye: Vector2) -> void:
	if not phase_two and state != State.ATT1_CHARGE:
		return
	var t := minf(1,time/WIND)
	var pulse := 0.35+0.65*pow(sin(PI*(2.5*t+t*t)),2)
	var strength := pulse*(0.4+0.6*t)
	if phase_two:strength=0.84+0.16*pulse
	for radius in [16,11,6]:
		crow.draw_circle(eye,radius*strength,Color(0.05,1,0.38,0.27*strength))
	crow.draw_line(eye-Vector2(14,0)*strength,eye+Vector2(14,0)*strength,Color(0.2,1,0.4,strength),1)
	crow.draw_circle(eye,2,Color("daffdf"))


const GUARD:=Vector2(-34,-62)
const SWING_CENTER:=Vector2(0,-26)

# The floating fist crosses the collar, while the point traces the projected
# attack arc at chick height. Lead vertical cuts with the outside shoulder.
func blade_pose(bob:float,reach:float,pull:=0.0,guard:=0.0,lift:=0.0) -> Transform2D:
	var axis:=Vector2.from_angle(blade)
	var sideways:=38-22*absf(axis.y)-38*pull
	var hand:=Vector2(axis.x*sideways-axis.y*40,-70+bob+6*absf(axis.y)-5*pull)
	var tip:=SWING_CENTER+axis*Ground.SCALE*(165*reach-48*pull)
	# Short blink cuts stay close to the chest even when pointing upstage.
	if reach<1.0:
		tip=hand+axis*Ground.SCALE*145*reach
	var rest:=GUARD+Vector2.DOWN*bob
	hand=hand.lerp(rest,guard)-Vector2.DOWN*lift
	tip=tip.lerp(rest+axis*Ground.SCALE*145*reach,guard)-Vector2.DOWN*lift
	var back:=hand-tip
	return Transform2D(back.angle(),Vector2(back.length()/145,reach),0,hand.round())


func rapier_pose(bob:int) -> Transform2D:
	var pull:=0.0
	var guard:=0.0
	match state:
		State.READY:guard=1.0
		State.ATT1_CHARGE:guard=1.0-smoothstep(0,0.32,time)
		State.ATT2_CHARGE:pull=smoothstep(0,charge_time(),time)
		State.ATT3_CHARGE:pull=smoothstep(0,ATT3_WIND,time)
		State.ATT2_LUNGE,State.ATT3_LUNGE:pull=1.0-smoothstep(0,0.06,time)
		State.RECOIL:guard=smoothstep(0.8,RECOIL_TIME,time)
	return blade_pose(bob,Ground.BOSS_REACH,pull,guard)


func rapier(crow, bob: int, impact: bool) -> void:
	var pose:=rapier_pose(bob)
	crow.draw_set_transform(Vector2.ZERO)
	if not impact and state==State.ATT1_SWEEP:
		crow.draw_set_transform(SWING_CENTER,0,Ground.SCALE)
		var tail := maxf(aim-ARC/2,blade-1.38)
		for i in 4:
			crow.draw_arc(Vector2.ZERO,REACH-i*7*Ground.BOSS_REACH,tail+i*0.12*(blade-tail),blade,24,Color(0.48,1,0.79,0.8-i*0.18),4+i)
	elif not impact and state in [State.ATT2_LUNGE,State.ATT3_LUNGE]:
		var direction:=Vector2.from_angle(blade)*Ground.SCALE
		if state==State.ATT3_LUNGE:
			for j in 5:
				var streak:=pose.origin+Vector2(0,24-12*j)
				crow.draw_line(streak-direction*(170-j*22),streak,Color(0.45,1,0.79,0.68-0.11*j),3)
		for i in [-1,1]:
			var edge:Vector2=pose.y.normalized()*i*7
			crow.draw_line(pose.origin+edge-direction*67,pose*Vector2(-135,0)+edge,Color("c6fff299"),2)
	elif not impact and state in [State.ATT2_CHARGE,State.ATT3_CHARGE]:
		crow.draw_circle(pose*Vector2(-17,0),4,Color("e5fffc"))
	crow.draw_set_transform_matrix(pose)


func debug_area(crow,layer: Node2D,danger: Color) -> void:
	if state in [State.ATT1_CHARGE,State.ATT1_SWEEP]:
		var points := PackedVector2Array([Vector2.ZERO])
		for j in 49:
			points.append(Vector2.from_angle(aim-ARC/2+ARC*j/48)*REACH)
		layer.draw_colored_polygon(points,danger)
	elif state in [State.ATT2_CHARGE,State.ATT2_LUNGE,State.ATT3_CHARGE,State.ATT3_LUNGE]:
		var normal := Vector2.from_angle(aim).orthogonal()*LANE_HALF
		var tip: Vector2 = (end-crow.position)/Ground.SCALE/crow.scale+Vector2.from_angle(aim)*REACH
		layer.draw_colored_polygon([normal,tip+normal,tip-normal,-normal],danger)
