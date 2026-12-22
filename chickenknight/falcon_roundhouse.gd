extends RefCounted

const Clock:=preload("res://pose_clock.gd")
const HIT:=10.0/Clock.FPS
const FLIGHT:=0.82
const END:=2.05
var time:=0.0
var start:Vector2
var plant:Vector2
var origin:Vector2
var contact:Vector2
var landing:Vector2
var side:=1.0
var old_z:int
var debug:bool

func begin(b) -> void:
	var court=b.get_parent().court
	var p=b.player
	var f=b.falcon
	start=b.position
	origin=p.position
	# Stage the kick side-on. Leave enough space to land even at a corner.
	side=-1 if p.position.x<start.x else 1
	if absf(p.position.x+side*470)+2*absf(p.position.y)>court.ARENA_LIMIT*96:
		side=-signf(p.position.x) if absf(p.position.x)>1 else 1
	var margin:float=88*b.scale.x
	var limit:float=court.ARENA_LIMIT-(margin+8)/96.0
	var grid:Vector2=court.FLOOR.affine_inverse()*p.position
	contact=court.FLOOR*grid.clampf(-limit,limit)
	plant=contact-Vector2.RIGHT*side*margin
	landing=court.constrain(contact+Vector2.RIGHT*side*470-contact.normalized()*35)
	if landing.distance_to(contact)<310:
		landing=contact.move_toward(Vector2.ZERO,470)
	f.combo=false
	f.boxing=true
	f.elapsed=0
	f._face(Vector2.RIGHT*side)
	f.queue_redraw()
	p.set_physics_process(false)
	p.slash_left=0
	p._ground()
	p.get_node("Slash").queue_redraw()
	p.move(Vector2.ZERO,0)
	old_z=p.z_index
	p.z_index=3
	debug=p.get_node("Hitbox").visible
	p.get_node("Hitbox").hide()
	court.get_node("HUD").hide()

func advance(b,delta:float) -> void:
	var p=b.player
	var f=b.falcon
	var old:=Clock.frame(time)
	time+=delta
	if Clock.frame(time)!=old:f.queue_redraw()
	b.position=start.lerp(plant,smoothstep(0,0.38,time))
	p.position=origin.lerp(contact,smoothstep(0,0.38,time))
	if time<HIT:return
	var u:=clampf((time-HIT-0.07)/FLIGHT,0,1)
	var fly:float=1-pow(1-u,1.65)
	var height:=4*u*(1-u)
	p.position=contact.lerp(landing,fly)
	var sprite=p.get_node("Standing")
	sprite.position.y=-18-roundf(93*height)
	sprite.rotation=side*(TAU*2*floorf(u*10)/10+0.55*(1-smoothstep(0.72,1,u)))
	p.get_node("Shadow").scale=Vector2.ONE*(1-0.52*height)
	if time>=END:finish(b)

func finish(b) -> void:
	var p=b.player
	p.get_node("Standing").rotation=0
	p.get_node("Standing").position.y=-18
	p.get_node("Shadow").scale=Vector2.ONE
	p.get_node("Hitbox").visible=debug
	p.z_index=old_z
	p.set_physics_process(true)
	b.get_parent().court.get_node("HUD").show()
	b.falcon.kick=null
	b.falcon.elapsed=0
	b.falcon.queue_redraw()

func camera(cam:Camera2D) -> void:
	var focus:=smoothstep(0,0.42,time)*(1-smoothstep(HIT,HIT+0.38,time))
	cam.zoom*=1+0.42*focus
	if time>=HIT and time<HIT+0.18:
		var frame:=floori((time-HIT)*36)
		cam.position+=Vector2(side*5,3)*(1 if frame%2==0 else -1)*(1-frame/7.0)

func draw_leg(f,hip:Vector2) -> void:
	var frame:=Clock.frame(time)
	var index:=clampi(frame-5,0,11)
	# Tuck, pivot past the camera, snap out at frame ten, then fold back.
	var feet:=[Vector2(32,0),Vector2(43,-21),Vector2(51,-40),Vector2(34,-52),Vector2(-30,-48),Vector2(-88,-18),Vector2(-86,-21),Vector2(-66,-36),Vector2(-25,-44),Vector2(14,-35),Vector2(28,-17),Vector2(32,0)]
	var foot:Vector2=feet[index]
	var knee:=hip.lerp(foot,0.5)+Vector2(0,-5-17*sin(PI*index/11.0))
	if index in [5,6]:knee=hip.lerp(foot,0.55)
	f.draw_set_transform(Vector2.ZERO)
	if index in [4,5,6,7]:
		# Fan the trail out behind the talons on the arena's projected plane.
		var angle:=lerpf(0.30,2.94,smoothstep(3,5,index))
		var fade:=1-smoothstep(5,8,index)
		for j in 3:
			var radius:=Vector2(89-j*6,41-j*4)
			var prev:=foot
			for k in 12:
				var u:float=(k+1)/12.0
				var next:=Vector2(0,-25)+Vector2.from_angle(angle+u*2.1)*radius
				var color:Color=f.WRAP if j==0 else f.FIRE
				color.a=fade*(1-0.9*u)
				f.draw_line(prev,next,color,1+(7-j)*(1-u))
				prev=next
	f.draw_circle(foot,11,f.INK)
	f.draw_circle(foot,8,f.BRONZE)
	var axis:=(foot-knee).normalized()
	var normal:=axis.orthogonal()
	f.draw_line(foot-normal*9,foot+normal*9,f.RED,4)
	for j in [-1,0,1]:
		var toe:Vector2=foot+axis*12+normal*j*9
		f.draw_line(foot,toe,f.INK,7)
		f.draw_line(foot,toe,f.GOLD,4)
		f.draw_line(toe,toe+axis*5+normal*2,f.INK,3)
	if index in [5,6]:
		for j in 9:
			var ray:=Vector2.from_angle(TAU*j/9)
			f.draw_line(foot+ray*14,foot+ray*(34 if j%2 else 24),f.LIGHT,3)
