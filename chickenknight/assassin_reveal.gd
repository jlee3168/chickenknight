extends RefCounted

const Clock:=preload("res://pose_clock.gd")
const END:=4.25
const STRIKE:=1.25
var side:=1.0
const SPLIT_END:=1.85
var split:=false
var origin:=Vector2.ZERO
var destination:=Vector2.ZERO

func sidestep(c) -> void:
	var t:=Clock.sample(time)
	var u:=smoothstep(0.28,1.17,t)
	c.position=origin.lerp(destination,u)
	c.side_step=signf(destination.x-origin.x)*sin(TAU*u)*0.7
	c.twin.modulate.a=smoothstep(0.1,0.64,t)
	c.moves.blade=lerp_angle(initial_angle+PI,0.32,u)
	c.twin.moves.blade=lerp_angle(initial_angle+PI,PI-0.32,u)

const GREEN:=Color("31ff97")
const WHITE:=Color("e4ffdc")
const INK:=Color("0b1520")
var time:=0.0
var initial_hand:=Vector2.ZERO
var initial_angle:=0.0
var initial_camera:=Vector2.ZERO
var initial_zoom:=Vector2.ONE

func begin(c) -> void:
	var court=c.get_parent().court
	var camera=court.get_node("Camera2D")
	initial_camera=camera.position
	initial_zoom=camera.zoom
	origin=c.position
	var offset:Vector2=Vector2.RIGHT*176*c.scale.x
	destination=court.constrain(origin+offset)
	var left:Vector2=court.constrain(origin-offset)
	if left.distance_to(origin)>destination.distance_to(origin):destination=left
	if not split:
		# Keep the pair level even if the threshold is crossed at a corner.
		side=1.0 if destination.x>=origin.x else -1.0
		var span:float=206*c.scale.x
		var tile:Vector2=court.FLOOR.affine_inverse()*origin
		var limit:float=court.arena_limit-span/96.0
		origin=court.FLOOR*tile.clampf(-limit,limit)
		c.position=origin
		destination=origin+Vector2.RIGHT*side*span
		c.face_override=-side
		c.twin.face_override=side
	c.twin.position=origin if split else destination
	c.twin.modulate.a=0.0 if split else 1.0
	var pose:Transform2D=c.moves.rapier_pose(c.moves.crouch())
	initial_hand=pose.origin
	initial_angle=c.moves.blade-PI if split else pose.get_rotation()
	c.clear_shadows()
	c.moves=c.Moves.new()
	c.moves.phase_two=true
	c.moves.att3_enabled=true
	c.player.set_physics_process(false)
	c.player._ground()
	c.player.slash_left=0
	c.player.get_node("Slash").queue_redraw()
	c.player.move(Vector2.ZERO,0)
	c.player.modulate=Color.WHITE
	court.get_node("HUD").hide()
	c.z_index=5
	c.flash=0
	c.self_modulate=Color.WHITE

func unlock(c) -> void:
	c.side_step=0
	c.look_up=0
	c.face_override=0
	c.player.set_physics_process(true)
	c.get_parent().court.get_node("HUD").show()
	c.queue_redraw()

func finish(c) -> void:
	unlock(c)
	c.twin.reveal=null
	c.twin.look_up=0
	if split:
		c._start_pair_att50()
		return
	c._remove_twin()
	arm(c)

func arm(c) -> void:
	c.moves.enchanted=true
	c.moves.blade=PI-0.22
	c.moves.aim=((c.player.position-c.position)/Vector2(1,0.5)).angle()
	c.moves.enter(c.Moves.State.READY)
	c.moves.kit=c.Moves.RapierMoves.new()

func frame_camera(c,cam:Camera2D) -> void:
	if split:
		var focus:=smoothstep(0,0.5,time)
		var release:=smoothstep(1.32,SPLIT_END,time)
		var mid:Vector2=origin.lerp(c.position,0.5)+Vector2.UP*64*c.scale.y
		cam.position=initial_camera.lerp(mid,focus).lerp(cam.position,release).round()
		cam.zoom=initial_zoom.lerp(Vector2.ONE*1.62/c.scale.x,focus).lerp(cam.zoom,release)
		return
	var enter:=smoothstep(0,0.55,time)
	var release:=smoothstep(3.55,END,time)
	var center:Vector2=origin.lerp(destination,0.5)+Vector2.UP*61*c.scale.y
	var zoom:Vector2=Vector2.ONE*1.8/c.scale.x
	var hit:=1-smoothstep(STRIKE,STRIKE+0.23,time)
	if time>=STRIKE:center.y+=sin((time-STRIKE)*94)*hit*3
	cam.position=initial_camera.lerp(center,enter).lerp(cam.position,release).round()
	cam.zoom=initial_zoom.lerp(zoom,enter).lerp(cam.zoom,release)

func sacrifice(c) -> void:
	var t:=Clock.sample(time)
	var lunge:=smoothstep(1.0,STRIKE,t)-smoothstep(2.18,3.14,t)
	c.position=origin+Vector2.RIGHT*side*c.scale.x*roundf(26*lunge)
	c.side_step=0.65*side*lunge
	var fall:=smoothstep(STRIKE,STRIKE+0.85,t)
	c.twin.position=destination+Vector2(side*fall*12,fall*6)*c.scale
	c.twin.shadow_ink.set_shader_parameter("scatter",smoothstep(1.58,2.56,t))
	c.twin.modulate.a=1-smoothstep(2.14,2.56,t)
	if t>=2.56:c.twin.hide()

static func fist(c,at:Vector2,side:float) -> void:
	c.draw_set_transform(at.round(),0,Vector2(side,1))
	c.poly([-10,-5,-6,-10,5,-9,11,-2,7,9,-6,10,-11,4],INK)
	for j in 3:
		var x:float=-7+j*5
		c.line(x,-5,x+2,5,c.BLUE,4)
		c.line(x,-6,x+1,-3,c.SILVER,2)
	c.line(3,4,8,0,c.EDGE,3)

func draw(c) -> void:
	var t:=Clock.sample(time)
	if c.phantom:
		var fall:=smoothstep(STRIKE,2.1,t)
		c.look_up=0.35*fall
		c._assassin(roundi(29*fall),Clock.frame(time),0.4+fall)
		c.draw_set_transform(Vector2(side*29,-40+fall*34),-side*(1.25+fall),Vector2.ONE*1.5)
		c._blade()
		return
	var wind:=smoothstep(0.16,1.0,t)
	var stab:=smoothstep(1.0,STRIKE,t)
	var recover:=smoothstep(2.18,3.14,t)
	var settle:=smoothstep(3.2,END,t)
	var bob:=roundi(8*wind+5*stab-13*recover)
	c._assassin(bob,Clock.frame(time),0.35+0.8*(wind-recover))
	var point:=Vector2(side,0)
	var hand:=initial_hand.lerp(Vector2(-side*29,-63),wind)
	hand=hand.lerp(Vector2(side*36,-60),stab)
	hand=hand.lerp(Vector2(-side*14,-68),recover)
	var angle:=lerp_angle(initial_angle,point.angle()-PI+side*0.58,wind)
	angle=lerp_angle(angle,point.angle()-PI,stab)
	angle-=side*0.46*recover
	angle=lerp_angle(angle,-0.11,settle)
	hand=hand.lerp(Vector2(-46,-69),settle)
	var blade_tip:=hand+Vector2.LEFT.rotated(angle)*217.5
	var wound:Vector2=(destination-c.position)/c.scale+Vector2.UP*54
	var coat:=smoothstep(1.82,3.19,t)
	c.draw_set_transform(Vector2.ZERO)
	if t>=STRIKE and t<STRIKE+0.44:
		var flare:=1-smoothstep(STRIKE,STRIKE+0.44,t)
		c.draw_line(wound-point*112,wound+point*86,Color(GREEN,flare),10*flare)
		c.draw_line(wound-Vector2.UP*49*flare,wound+Vector2.UP*49*flare,WHITE,3)
		c.draw_circle(wound,18*flare,WHITE)
	if t>=STRIKE and t<3.4:
		c.feather_burst(destination,(t-STRIKE)/1.2,point.angle())
		for i in 45:
			var u:=clampf((t-STRIKE-i%13*0.064)/1.25,0,1)
			if u<=0 or u>=1:continue
			var base:=wound+Vector2.from_angle(i*2.4)*(14+i%5*9)
			var end:=blade_tip.lerp(hand,coat*(i%9)/9.0)
			var spark:=base.lerp(end,u)+Vector2.UP*sin(PI*u)*(28+8*(i%7))
			c.draw_line(spark.round(),spark.lerp(end,0.09).round(),GREEN,3)
			c.draw_circle(spark.round(),2,WHITE)
	c.draw_set_transform(hand.round(),angle,Vector2.ONE*1.5)
	c._blade(145.0,true,coat)
	fist(c,Vector2(-side*36,-42+bob),-side)
	c.draw_set_transform(Vector2.ZERO)
