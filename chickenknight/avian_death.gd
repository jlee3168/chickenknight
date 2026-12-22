extends RefCounted

const Lightning:=preload("res://lightning_fx.gd")
const Clock:=preload("res://pose_clock.gd")
const Art:=preload("res://avian_art.gd")
const KNEE:=0.66
const STRIKE:=1.72
const END:=2.86
var time:=0.0
var side:=1.0
var old_z:int
static var kneeling:ImageTexture

func begin(bird) -> void:
	var p=bird.player
	old_z=bird.z_index
	side=bird.mask_side
	bird.z_index=6
	bird.dragging=false
	bird.flash=0
	bird.self_modulate=Color.WHITE
	p.set_physics_process(false)
	p.slash_left=0
	p.get_node("Slash").queue_redraw()
	p.get_node("Hitbox").hide()
	p.move(Vector2.ZERO,0)
	bird.get_parent().court.get_node("HUD").hide()
	if not kneeling:
		var img:Image=bird.lunge.bodies[3].get_image()
		# Replace the planted foot with a second knee against the floor.
		img.fill_rect(Rect2i(0,46,55,8),Color.TRANSPARENT)
		for x in [12,34]:
			Art._paint(img,["..xxxxx..",".xlwlmmx.","xlmlmmsdx","xmmssdddx","xsddddddx",".xxxxxxx."],Vector2i(x,46),false)
		kneeling=ImageTexture.create_from_image(img)
	bird.queue_redraw()

func advance(bird,dt:float) -> void:
	var before:=time
	time+=dt
	bird.lunge.time=time
	if before<STRIKE and time>=STRIKE:
		bird.get_parent().court.get_node("Impact").play(bird)
	bird.queue_redraw()
	if time>=END:finish(bird)

func finish(bird) -> void:
	var court=bird.get_parent().court
	bird.hide()
	bird.z_index=old_z
	bird.lunge.cinematic=null
	bird.player.set_physics_process(true)
	bird.player.get_node("Hitbox").visible=court.get_node("Owl").dev_mode
	court.get_node("HUD").show()
	court.get_node("HUD/Bars").queue_redraw()

func camera(bird,cam:Camera2D) -> void:
	var weight:=smoothstep(0,0.48,time)*(1-smoothstep(END-0.63,END,time))
	var focus:Vector2=bird.position+Vector2(14*side,-60)
	cam.position=cam.position.lerp(focus,weight).round()
	cam.zoom=cam.zoom.lerp(Vector2.ONE*(1.88-0.4*smoothstep(STRIKE,STRIKE+0.16,time)),weight)
	var shock:=time-STRIKE
	if shock>=0:
		cam.position+=(Vector2(sin(shock*101),cos(shock*128))*9*(1-smoothstep(0,0.35,shock))).round()

func impact_bolt(layer,bird) -> void:
	var head:Vector2=bird.position+Vector2(24*side,-58)*bird.scale
	Lightning.arc(layer,head,head+Vector2(-46*side,-640),12,25,1,15)
	Lightning.strike(layer,head,12)

func draw(bird,impact:bool) -> void:
	var tick:=Clock.frame(time)
	var t:=Clock.sample(time)
	var age:=time-STRIKE
	var head:=Vector2(24*side,-58)
	if age>=0 and not impact:
		var fade:=1-smoothstep(0.03,0.36,age)
		if fade>0:
			Lightning.arc(bird,Vector2.ZERO,head,12,19,fade)
			Lightning.arc(bird,head,head+Vector2(-46*side,-640),12,22,fade,15)
			Lightning.strike(bird,Vector2.ZERO,tick,fade)
		var u:=clampf(age/0.79,0,1)
		for i in 32:
			var ray:=Vector2.from_angle(i*2.4)
			var pos:=head*0.55+ray*Vector2(120,63)*u+Vector2.UP*90*u*(1-u)
			bird.draw_rect(Rect2(pos.round(),Vector2(2+i%3,5)),Color(1,0.1+0.28*(i%3),0.11,1-u))
		return
	var sink:=smoothstep(0.15,0.42,t)+2*smoothstep(0.49,KNEE,t)
	var drop:=roundi(sink)
	var move=bird.lunge
	if not impact:
		bird.draw_set_transform(Vector2.ZERO,0,Vector2(1,0.25))
		bird.draw_circle(Vector2.ZERO,26,Color("090714b0"))
		bird.draw_set_transform(Vector2.ZERO)
		if time>=KNEE and time<KNEE+0.54:move.FloorBreak.chips(bird,Vector2.ZERO,time-KNEE,9)
	bird.draw_set_transform(Vector2.ZERO,0,Vector2(side,1))
	bird.draw_texture_rect(kneeling if drop==3 else move.bodies[drop],Rect2(-55,-104,110,108),false)
	if not impact:move.draw_charge(bird,drop,smoothstep(KNEE,STRIKE,time))
	bird.draw_set_transform(Vector2.ZERO)
	var fall:=smoothstep(0.11,0.74,t)
	var grip:=Vector2(side*56,-88).lerp(Vector2(side*14,-8),fall)
	move.draw_grip(bird,grip,Vector2.from_angle(lerpf(0.67,0.05,fall))*Vector2(side,1)*144,true)
	if not impact and time>0.94:
		var power:=smoothstep(0.94,STRIKE,time)
		for s in [-1,1]:
			Lightning.arc(bird,head,Vector2(54*s,-4),tick+s,4,power,16*s)
