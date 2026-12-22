extends RefCounted

const Ground:=preload("res://floor_metric.gd")
const Storm:=preload("res://avian_awakening.gd")
const RELEASE:=0.52
const IMPACT:=1.63
const END:=3.92
var time:=0.0
var side:=1.0
var radius:=0.0
var old_z:int

func begin(bird) -> void:
	var court=bird.get_parent().court
	side=bird.mask_side
	old_z=bird.z_index
	bird.z_index=6
	bird.flash=0
	bird.self_modulate=Color.WHITE
	var p=bird.player
	p.set_physics_process(false)
	p.slash_left=0
	p.get_node("Slash").queue_redraw()
	p.get_node("Hitbox").hide()
	p.move(Vector2.ZERO,0)
	court.get_node("HUD").hide()
	var origin:Vector2=bird.position+Vector2(side*74,12)*bird.scale
	for corner in court.get_node("Warning").polygon:
		radius=maxf(radius,Ground.distance(origin,corner))

func advance(bird,dt:float) -> void:
	time+=dt
	bird.lunge.time=time
	bird.queue_redraw()
	if time>=END:finish(bird)

func finish(bird) -> void:
	var court=bird.get_parent().court
	bird.player.set_physics_process(true)
	bird.player.get_node("Hitbox").visible=court.get_node("Owl").dev_mode
	court.get_node("HUD").show()
	bird.z_index=old_z
	bird.lunge.cinematic=null
	bird.lunge.magic_blade=true
	bird.lunge.enter(bird.lunge.Phase.WALK)
	bird.queue_redraw()

func camera(bird,cam:Camera2D) -> void:
	var t:=time-IMPACT
	var weight:=smoothstep(0,0.34,time)*(1-smoothstep(END-0.48,END,time))
	var pan:=smoothstep(RELEASE,0.94,time)*(1-smoothstep(1.22,IMPACT,time))
	var focus:Vector2=bird.position+Vector2(side*36,-73-115*pan)
	cam.position=cam.position.lerp(focus,weight).round()
	var zoom:=1.23-0.42*pan-0.46*smoothstep(-0.06,0.14,t)+0.65*smoothstep(0.42,1.32,t)
	cam.zoom=cam.zoom.lerp(Vector2.ONE*zoom,weight)
	if t>=0:cam.position+=(Vector2(sin(87*t),cos(116*t))*7*maxf(0,1-t/0.31)).round()

func draw(bird,_impact:bool) -> void:
	var move=bird.lunge
	var t:=time-IMPACT
	var plant:=Vector2(side*74,12)
	if t>=0:
		bird.draw_set_transform(plant)
		Storm.pulse(bird,t,radius/bird.scale.x)
		bird.draw_set_transform(Vector2.ZERO)
		if t<0.55:move.FloorBreak.chips(bird,plant,t,24)
	var recall:=smoothstep(0.61,1.46,t)
	var sweep:=smoothstep(1.38,2.22,t)
	var wind:=smoothstep(0.14,RELEASE,time)
	var hands:=Vector2(side*8,-51).lerp(Vector2(side*20,-96),wind)
	var rest:=Vector2(side*134,52)
	var launch:=rest.slerp(Vector2(side*18,-143),wind)
	if time<RELEASE:
		bird.draw_texture_rect(move.bodies[1],Rect2(-55,-104,110,108),false)
		move.draw_grip(bird,hands,launch)
		return
	move.Magic.stance(bird,move,false,clampf(t*3,0,1))
	var u:=clampf((time-RELEASE)/(IMPACT-RELEASE),0,1)
	var angle:=lerpf(Vector2(side*18,-143).angle(),PI/2 if side>0 else -3*PI/2,smoothstep(0,0.75,u))
	var grip:=hands.lerp(plant-Vector2.DOWN*144,u)+Vector2.UP*189*4*u*(1-u)
	var depth:=60*smoothstep(0,0.075,t)*(1-recall)
	grip.y+=depth
	grip.y-=31*recall
	grip=grip.lerp(move.Magic.orbit(side,0),sweep)+Vector2(side*44,-12)*sin(PI*sweep)
	angle+=side*(TAU-1.12)*sweep
	var length:=164-depth
	bird.draw_set_transform(grip,angle)
	bird.draw_texture_rect_region(move.blade,Rect2(-18,-26,length,54),Rect2(0,0,length/2,27))
	bird.draw_set_transform(Vector2.ZERO)
	var flick:=(t-0.55)/0.44 if t<1.38 else (t-1.38)/0.46
	var stroke:=Vector2(3,-23) if t<1.38 else Vector2(-24,-4)
	move.Magic.guide(bird,grip,Vector2.from_angle(angle)*144,side,flick,stroke)
	if depth>0:bird.draw_line(plant+Vector2.LEFT*16,plant+Vector2.RIGHT*16,Color("ff4940"),3)
