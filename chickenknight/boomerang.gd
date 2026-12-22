extends RefCounted

const Ground := preload("res://floor_metric.gd")

const PoseClock := preload("res://pose_clock.gd")

# Att2.3. Positions use arena coordinates, with the blade centers on the floor.
const Art := preload("res://transitionanim.gd")
const Court := preload("res://courtyard.gd")
const LOAD := 1.0
const RECALL := LOAD + 9.0
const COUNT := 4
const AIR_LIMIT := 480.0
const SPREAD := 54.0 * PI / 180.0
const CATCH := 1.45
const GRAB_RETURN_RATE := 5.0
const GRAB := 64.0 * Ground.OWL_REACH
# The spinning sprite is 132 pixels across, centered on its midpoint.
const RADIUS := 66.0 * Ground.OWL_REACH
const SPEED := 700.0
var separated := {}
var entered := [false,false,false,false]
const HOLD := Vector2(32, -28)
const RELEASE := 1.03
const TOSS := 0.55
var points := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var velocity := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var origins := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var struck := [false, false, false, false]
var cooldown := 0.0
var caught := -1.0
var recall := RECALL
var grab_from := Vector2.ZERO
var destination := Vector2.ZERO
var facing := 1.0


var blade_radius:=RADIUS

func begin(b) -> void:
	caught = -1
	recall = RECALL
	separated.clear()
	cooldown = 0
	blade_radius=RADIUS*b.scale.x
	var aim: float = ((b.player.position - b.position)/Ground.SCALE).angle()
	for i in COUNT:
		var hand := (i%2)*2-1
		points[i] = b.position + Vector2(hand * 32, -12)*b.scale
		entered[i]=false
		_aim(i,b.player.position,aim)
		struck[i] = false


# Two blades leave each hand. Narrow the fan for distant throws so all
# four can enter the local bounce area without snapping to its edge.
func _aim(i: int, target: Vector2, aim: float) -> void:
	var gap: Vector2=(target-points[i])/Ground.SCALE
	var hand:=(i%2)*2-1
	var fan:=minf(SPREAD,asin(minf(1.0,AIR_LIMIT*0.85/maxf(gap.length(),1))))
	var angle:=gap.angle()+hand*fan*(1.0 if i<2 else 0.33)*(1 if sin(aim)<0 else -1)
	velocity[i]=Vector2.from_angle(angle)*SPEED


func focus(t: float) -> float:
	if caught < 0:
		return 0
	return smoothstep(0, 0.26, t - caught) * (1 - smoothstep(RELEASE - 0.1, RELEASE + 0.33, t - recall))


func _bounce(i: int, delta: float, target: Vector2) -> void:
	var p: Vector2 = points[i]/Ground.SCALE + velocity[i] * delta
	var radial:=p-target
	var dist:=radial.length()
	if dist<=AIR_LIMIT:
		entered[i]=true
	elif entered[i]:
		var outward:=radial/dist
		p-=outward*(dist-AIR_LIMIT)
		if velocity[i].dot(outward)>0:
			velocity[i]=velocity[i].bounce(outward)
	elif velocity[i].dot(radial)>=0:
		# A moving chick or a wall can cause a far throw to miss the circle.
		velocity[i]=-radial.normalized()*SPEED
	# The columns of FLOOR run along the sides of the diamond.
	for edge in [Court.FLOOR.x, Court.FLOOR.y]:
		var normal: Vector2 = (edge/Ground.SCALE).orthogonal().normalized()
		var limit := absf(normal.x) * Court.FLOOR.x.x * 2 * Court.HALF_SIZE - blade_radius
		if p.dot(normal) < 0:
			normal = -normal
		var over := p.dot(normal) - limit
		if over > 0:
			p -= 2 * over * normal
			if velocity[i].dot(normal) > 0:
				velocity[i] = velocity[i].bounce(normal)
	points[i] = p*Ground.SCALE


func _flight(delta: float, player_pos: Vector2) -> void:
	var target:=player_pos/Ground.SCALE
	var steps := maxi(1,ceili(delta*SPEED/(blade_radius*0.2)))
	for step in steps:
		for i in COUNT:
			_bounce(i,delta/steps,target)
		for i in COUNT:
			for j in range(i+1,COUNT):
				# Each pair starts overlapped and arms independently.
				var pair:=i*COUNT+j
				var gap: Vector2=(points[j]-points[i])/Ground.SCALE
				var distance:=gap.length()
				if distance>=blade_radius*2:
					separated[pair]=true
				elif separated.has(pair) and distance>0:
					var normal:=gap/distance
					var push:=normal*(blade_radius-distance*0.5)*Ground.SCALE
					points[i]-=push
					points[j]+=push
					if normal.dot(velocity[i]-velocity[j])>0:
						velocity[i]=velocity[i].bounce(normal)
						velocity[j]=velocity[j].bounce(normal)
					_bounce(i,0,target)
					_bounce(j,0,target)
	for i in COUNT:
		origins[i]=points[i]


func _grab(b) -> void:
	var p = b.player
	caught = b.elapsed
	# Interrupt the bounce immediately, even on the very first flight frame.
	recall = caught
	for i in COUNT:
		origins[i]=points[i]
	grab_from = p.position
	facing = -1 if p.position.x < b.position.x else 1
	destination = Vector2(-385 if b.position.x >= 0 else 385, 0)*Court.ARENA_SCALE
	p.set_physics_process(false)
	p.slash_left = 0
	p._ground()
	p.get_node("Slash").queue_redraw()
	p.get_node("Shadow").hide()
	p.move(Vector2.ZERO, 0)


func release(b) -> void:
	if caught >= 0:
		b.player.rotation = 0
		b.player.get_node("Shadow").show()
		b.player.set_physics_process(true)
		b.player._displace(Vector2.ZERO)
	caught = -1


func _damage(b, amount: float) -> void:
	b.player.take_boss_damage(b,amount)
	b.flash = 0.65 if b.player.health <= 0 else 0.16


func advance(b, delta: float) -> bool:
	var p = b.player
	var t: float = b.elapsed
	if t < LOAD:
		var aim: float=((p.position-b.position)/Ground.SCALE).angle()
		for i in COUNT:
			_aim(i,p.position,aim)
		return false
	cooldown = maxf(0, cooldown - delta)
	if caught < 0 and t < RECALL and p.boss_hurt_left<=0 and Ground.distance(p.position,b.position) <= GRAB*b.scale.x and not p.evaded_boss_attack():
		_grab(b)
	var age := t - recall
	var flight_step := clampf(minf(t, recall) - maxf(t - delta, LOAD), 0, delta)
	var held: Vector2 = b.position + Vector2(HOLD.x * facing, HOLD.y)*b.scale
	if caught >= 0:
		p.z_index = 1
		p.get_node("Shadow").hide()
		p.position = grab_from.lerp(held, smoothstep(0, 0.22, (t - caught)*GRAB_RETURN_RATE))
		p.rotation = facing * 0.34
		if age >= RELEASE:
			var u := clampf((age - RELEASE) / TOSS, 0, 1)
			p.position = held.lerp(destination, u) + Vector2.UP * 230 * u * (1 - u)
			p.rotation += TAU * PoseClock.sample(u * TOSS) / TOSS
			if u >= 1:
				return true
	if caught < 0 and flight_step > 0:
		_flight(flight_step,p.position)
	for i in COUNT:
		if age >= 0:
			var hand := (i%2)*2-1
			var end: Vector2 = b.position + (Art._grip(b, hand, Art.DURATION) + Vector2.DOWN * 14)*b.scale
			if caught >= 0:
				var returning := age*GRAB_RETURN_RATE
				var contact := 0.27 + i * 0.09
				var hit_point := held + Vector2.UP * 2
				points[i] = origins[i].lerp(hit_point, smoothstep(0, contact, returning))
				if returning >= contact:
					points[i] = hit_point.lerp(end, smoothstep(contact, CATCH, returning))
					if not struck[i]:
						struck[i] = true
						# Control is locked through the whole grab. Resolve the four blades as one hit.
						if i==0:_damage(b, 12)
						if p.health <= 0:
							return true
			else:
				points[i] = origins[i].lerp(end, smoothstep(0, CATCH, age))
		if caught < 0 and cooldown <= 0 and Ground.distance(p.position,points[i]) <= blade_radius and not p.evaded_boss_attack():
			cooldown = 0.45
			_damage(b, 10)
			if p.health <= 0:
				return true
	return caught < 0 and age >= CATCH


func body(b) -> void:
	var wind := smoothstep(0,0.68,b.elapsed)
	var cast := smoothstep(0.78,LOAD,b.elapsed)
	var reach := 1.0-smoothstep(LOAD,LOAD+0.35,b.elapsed)
	var charge := wind*(1-cast)
	Art._draw_reveal(b,Art.DURATION,3 if caught>=0 else roundi(3*charge))
	if charge>0 and not b.get_parent().impact_frame:
		var center := Vector2(0,-94+24*charge)
		for i in 12:
			var a := Vector2.from_angle(i*TAU/12+b.elapsed)
			var start := center+a*Vector2(1,0.55)*(95-74*charge)
			b.draw_line(start.round(),(start+a*13).round(),Color(0.82,0.76,1,charge),2)
	for hand: float in [-1.0, 1.0]:
		var grip := Art._grip(b, hand, Art.DURATION)
		var tilt := hand * Art._blade_tilt(Art.DURATION)
		grip = grip.lerp(Vector2(hand * 43, -83), wind * reach)
		grip = grip.lerp(Vector2(hand * 32, -26), cast * reach)
		tilt = lerp_angle(tilt, hand * -2.24, wind)
		tilt = lerp_angle(tilt, (velocity[int(hand > 0)]*Ground.SCALE).angle() + (PI if hand < 0 else 0.0), cast)
		tilt = lerp_angle(tilt, hand * Art._blade_tilt(Art.DURATION), 1 - reach)
		b.draw_set_transform(grip.round(), tilt, Vector2(hand, 1))
		if b.elapsed < LOAD:
			Art.draw_blade(b)
			if cast>0:
				var extra: float=(velocity[int(hand>0)+2]*Ground.SCALE).angle()+(PI if hand<0 else 0.0)
				b.draw_set_transform(grip.round(),lerp_angle(tilt,extra,cast),Vector2(hand,1))
				Art.draw_blade(b)
				b.draw_set_transform(grip.round(),tilt,Vector2(hand,1))
		Art._hand(b, Vector2(-12, -13), Art.DURATION)
		b.draw_set_transform(Vector2.ZERO)


func draw(b, layer: Node2D) -> void:
	var t: float = b.elapsed
	if b.dev_mode and caught < 0 and t < RECALL:
		layer.draw_set_transform(Vector2.ZERO,0,Ground.SCALE)
		layer.draw_arc((b.player.position-b.position)/Ground.SCALE/b.scale,AIR_LIMIT/b.scale.x,0,TAU,96,Color("a2dfff99"),2)
		layer.draw_circle(Vector2.ZERO, GRAB, Color("ffc52740"))
		layer.draw_arc((b.player.position-b.position)/Ground.SCALE/b.scale,AIR_LIMIT/b.scale.x,0,TAU,96,Color("a2dfff99"),2)
		layer.draw_circle(Vector2.ZERO, GRAB, Color("ffcf4a"), false, 2)
		layer.draw_set_transform(Vector2.ZERO)
	if t < LOAD:
		return
	if caught >= 0 and t < recall + RELEASE:
		var foot: Vector2 = (b.player.position - b.position)/b.scale + Vector2(0, -13)
		var knee := Vector2(facing * 17, -19)
		layer.draw_line(knee, foot, Color("181726"), 14)
		layer.draw_line(knee, foot, Color("555063"), 7)
		for j in range(-1, 2):
			var root := foot + Vector2(j * 7, -4)
			var claw := PackedVector2Array([root, root + Vector2(j * 3, 6), root + Vector2(j, 12)])
			layer.draw_polyline(claw, Color("161626"), 6)
			layer.draw_polyline(claw, Color("e8c16c"), 2)
	for i in COUNT:
		var hand := (i%2)*2-1
		var center: Vector2 = (points[i] - b.position)/b.scale - Vector2(0, 14)
		var settle := smoothstep(0.61, CATCH, (t - recall)*(GRAB_RETURN_RATE if caught>=0 else 1.0))
		var spin := PoseClock.sample(t) * 24.3 * hand + (PI/2 if i>=2 else 0.0)
		var rot := lerp_angle(spin, hand * Art._blade_tilt(Art.DURATION), snappedf(settle, 0.25))
		var projection := Ground.SCALE.lerp(Vector2.ONE,settle)
		if settle < 1:
			layer.draw_set_transform(center,0,projection)
			layer.draw_arc(Vector2.ZERO, RADIUS, rot, rot + hand * 4.1, 20, Color("ddd3ffa0"), 4)
		var pose := Transform2D(rot,Vector2(hand,1),0,Vector2.ZERO).scaled(projection)
		pose.origin = center.round()
		layer.draw_set_transform_matrix(pose)
		Art.draw_blade(layer,132,lerpf(-66,-18,settle))
		layer.draw_set_transform(Vector2.ZERO)
