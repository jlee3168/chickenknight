extends RefCounted
const Ground := preload("res://floor_metric.gd")

const Clock := preload("res://pose_clock.gd")
const Rift:=preload("res://avian_intro.gd")
const ARRIVAL := 2.5
const END := 8.5
const GOLD := Color("ffda58")
const WHITE := Color("fff8bd")
const DARK := Color("080a15")
var time := 0.0
var veyra
var aurelius
var garden:Node2D
var long_intro := false
var avian:=false
var magpie


func begin(route, assassin: bool) -> void:
	if route.court.room==route.court.Room.GARDEN:
		garden=route.court.garden
		garden.pose(0)
	aurelius=route.get_node("Crow").aurelius
	veyra=route.get_node("Crow").veyra
	long_intro = assassin
	avian=route.get_node("Crow").avian
	magpie=route.get_node("Crow").magpie
	var p = route.player
	p.set_physics_process(false)
	p.get_node("Dash").hide()
	p.move(Vector2.ZERO,0)
	p.get_node("Standing").hide()
	p.get_node("Shadow").hide()
	route.court.get_node("HUD").hide()


# Dev room jumps need the final scene pose as well as restored input.
func skip(route) -> void:
	if veyra:veyra.pose(veyra.END)
	if garden:garden.pose(garden.END)
	finish(route)


func finish(route) -> void:
	var p = route.player
	var sprite = p.get_node("Standing")
	sprite.region_enabled = false
	sprite.position = Vector2(0,-18)
	sprite.show()
	p.get_node("Shadow").show()
	p.set_physics_process(true)
	route.court.get_node("HUD").show()
	route.court.get_node("HUD/Bars").queue_redraw()
	route.get_node("Crow").queue_redraw()


func advance(route, delta: float) -> bool:
	var frame := Clock.frame(time)
	time += delta
	if veyra:veyra.pose(time)
	if garden:garden.pose(time)
	if time >= (garden.END if garden else aurelius.END if aurelius else veyra.END if veyra else magpie.INTRO if magpie else Rift.END if avian else END if long_intro else ARRIVAL):
		finish(route)
		return true
	if frame != Clock.frame(time):
		var t := Clock.sample(time)
		var sprite = route.player.get_node("Standing")
		# Expose the original sprite from crest to feet at the seal's surface.
		var h := roundi(36*smoothstep(0.92,1.94,t))
		sprite.visible = h>0
		sprite.region_enabled = h<36
		sprite.region_rect = Rect2(0,0,24,maxi(1,h))
		sprite.position.y = -h*0.5
		route.player.get_node("Shadow").visible = h==36
		route.get_node("Crow").queue_redraw()
	return false


func camera(route, cam: Camera2D) -> void:
	if garden:
		garden.camera(route,cam,time)
		return
	if aurelius:
		aurelius.camera(route,cam,time)
		return
	if veyra:
		veyra.camera(route,cam,time)
		return
	if magpie:
		cam.position=route.court._fight_camera(route.origin)
		magpie.camera(route.get_node("Crow"),cam,time)
		return
	if avian:
		Rift.camera(route,cam,time)
		return
	var focus := smoothstep(1.82,2.88,time) if long_intro else 0.0
	var back := smoothstep(7.68,END,time) if long_intro else smoothstep(1.75,ARRIVAL,time)
	var close: Vector2 = route.player.position+Vector2(0,-14)
	var shot: Vector2 = close.lerp(route.origin+Vector2(0,-72),focus)
	shot.x -= 54*smoothstep(4.9,5.65,time)*(1-smoothstep(6.25,7.12,time))
	var target: Vector2 = route.court._fight_camera(route.origin)
	if route.court.descent.visible:
		cam.position=shot.lerp(route.player.position+Vector2.UP*30,back).round()
		cam.zoom=Vector2.ONE*lerpf(2.35,0.84,back)
		return
	cam.position = shot.lerp(target,back).round()
	cam.zoom = Vector2.ONE*lerpf(lerpf(2.35,1.73,focus),1,back)


func seal(route) -> void:
	draw_seal(route,route.player.position,time)


static func draw_seal(route: Node2D,p: Vector2,elapsed: float) -> void:
	var t := Clock.sample(elapsed)
	if t<0 or t >= ARRIVAL:
		return
	var alpha := 1-smoothstep(1.8,ARRIVAL,t)
	route.draw_set_transform(p,0,Vector2(1,0.48))
	var rise := smoothstep(0.45,1.12,t)
	for i in 8:
		route.draw_circle(Vector2.ZERO,62-i*5,Color(GOLD,0.048*rise*alpha))
	for radius in [46,41,23]:
		var arc := clampf((t-(46-radius)*0.017)/0.65,0,1)
		if arc>0:
			route.draw_arc(Vector2.ZERO,radius,-PI/2,TAU*arc-PI/2,72,Color(GOLD,alpha),2)
	for i in 6:
		var a := Vector2.from_angle(i*PI/3-PI/2)*39
		var b := a.rotated(2*PI/3)
		var f := clampf((t-0.36-i*0.08)*4,0,1)
		if f>0:
			route.draw_line(a,a.lerp(b,f),Color(WHITE,alpha),1.6)
			route.draw_circle(a,3,Color(GOLD,alpha))
	for i in 24:
		if i > t*27:break
		var ray := Vector2.from_angle(i*PI/12)
		route.draw_line(ray*47,ray*(53 if i%3==0 else 49),Color(WHITE,alpha),2)
	route.draw_set_transform(p)
	for i in 16:
		var f := fposmod(t*0.83+i*0.387,1)
		var x := roundf(sin(i*3.81)*34)
		route.draw_rect(Rect2(x,-f*57,2,4),Color(WHITE,alpha*rise*(1-f)))
	for i in 9:
		route.draw_circle(Vector2(0,-12),41-i*4,Color(GOLD,0.065*rise*alpha))
	route.draw_set_transform(Vector2.ZERO)


func reveal(c) -> void:
	var t := Clock.sample(time)
	var spread := smoothstep(2.45,3.62,t)
	var vanish := 1-smoothstep(6.2,7.6,t)
	var crane := smoothstep(4.33,5.18,t)
	var draw := smoothstep(6.12,6.79,t)
	var stance := smoothstep(6.76,7.59,t)
	# The cast shadow widens from the blade's point and curls into a pool.
	c.draw_set_transform(Vector2.ZERO,0,Vector2(1,0.42))
	var cast := Vector2(92,67)*(1+0.32*spread)
	c.draw_line(Vector2.ZERO,cast,Color(DARK,vanish),4+8*spread)
	c.draw_line(cast*0.78+Vector2(-6,10),cast*0.78+Vector2(6,-10),Color(DARK,vanish),6)
	if spread>0 and vanish>0:
		var sweep := TAU*spread
		var pool := PackedVector2Array([Vector2.ZERO])
		for i in 57:
			pool.append(Vector2.from_angle(0.63+sweep*i/56)*(83+3*sin(i*2+t*5)))
		c.draw_colored_polygon(pool,Color(DARK,vanish))
		c.draw_arc(Vector2.ZERO,87,0.63,0.63+sweep,64,Color(c.BLUE,vanish),2)
	c.draw_set_transform(Vector2.ZERO)
	var bob := roundi(8*(1-crane)+5*stance)
	if t>=4.0:
		c._assassin(bob,t*Clock.FPS,stance,crane,t)
	if t>=6.0:
		c._wing(t,bob)
	c.draw_set_transform(Vector2.ZERO)
	# The feathered grip floats with the rapier.
	var angle := PI/2-0.32*draw
	var hand := -Vector2.from_angle(angle)*(81+64*draw)*Ground.BOSS_REACH
	if t>6.76:
		angle = lerpf(angle,PI/2+1.71,stance)+0.16*sin(PI*stance)
		hand = hand.lerp(c.Moves.GUARD+Vector2.DOWN*bob,stance)+Vector2(-13,0)*sin(PI*stance)
	if t>=5.65 and t<6.08:
		var grip: Vector2 = (c._body_pose(t,bob)*Vector2(-24,-58)).lerp(hand,smoothstep(5.65,6.08,t))
		c.draw_circle(grip,7,c.INK)
		for j in 3:
			var finger := grip+Vector2(-4+j*3,-4)
			c.draw_line(finger,finger+Vector2(1,7),c.BLUE,2)
	if stance>0 and stance<1:
		c.draw_arc(hand,144*Ground.BOSS_REACH,angle-0.6,angle,18,Color("acf3ed99"),4)
	c.draw_set_transform(hand,angle-PI,Vector2.ONE*Ground.BOSS_REACH)
	c._blade(81+64*draw,t>=6.08)
	# Keep the planted rapier behind the wrap until the wing clears it.
	if t>3.42 and t<6.0:
		c.draw_set_transform(Vector2.ZERO)
		c._wing(t,bob)
