extends RefCounted

const Clock:=preload("res://pose_clock.gd")
const OPEN:=5.25
const END:=7.25
const GOLD:=Color("ffbd34")
const LIGHT:=Color("fff6c2")
const INK:=Color("281421")
var time:=0.0
var origin:Vector2
var start:Vector2
var zoom:Vector2

func begin(bird):
	var court=bird.get_parent().court
	var cam=court.get_node("Camera2D")
	origin=bird.position
	start=cam.position
	zoom=cam.zoom
	var p=bird.player
	p.set_physics_process(false)
	p.clear_combat_input()
	p.slash_left=0
	p.get_node("Slash").queue_redraw()
	p.get_node("Hitbox").hide()
	p.move(Vector2.ZERO,0)
	court.get_node("HUD").hide()
	bird.flash=0
	bird.queue_redraw()

func step(bird,dt:float):
	time+=dt
	bird.queue_redraw()
	if time>=END:
		var court=bird.get_parent().court
		bird.player.set_physics_process(true)
		bird.player.get_node("Hitbox").visible=court.get_node("Owl").dev_mode
		court.get_node("HUD").show()
		bird.aurelius.awake=true

func camera(bird,cam):
	var focus:=smoothstep(0,0.85,time)
	var back:=smoothstep(6.18,END,time)
	var close:=smoothstep(2.4,5.15,time)
	var center:=origin+Vector2.UP*(69+17*close)
	cam.position=start.lerp(center,focus).lerp(bird.get_parent().court._fight_camera(origin),back)
	var scale:=2.12+0.85*close-0.55*smoothstep(OPEN,OPEN+0.32,time)
	cam.zoom=zoom.lerp(Vector2.ONE*scale,focus*(1-back))
	for strike in [0.67,1.58,OPEN]:
		var age:float=time-strike
		if age>=0 and age<0.23:
			cam.position+=Vector2(sin(age*85),cos(age*113))*4*(1-age/0.23)

const SUN_SHEET:=preload("res://aurelius_sun.png")

func face(c,bow:float,closed:bool,glow:float,idle:=0.0):
	var frame:=floori(idle/0.18)%8
	var y:float=-68+roundf(bow*3)
	c.draw_texture_rect_region(SUN_SHEET,Rect2(-20,y,40,28),Rect2(frame*64+12,5,40,28))
	c.draw_texture_rect_region(SUN_SHEET,Rect2(-12,y+28,24,5),Rect2(frame*64+20,33,24,5))
	for side in [-1,1]:
		var eye:=Vector2(side*5.5,y+23)
		if closed:
			c.draw_rect(Rect2(eye+Vector2(-4,-3),Vector2(8,7)),Color("bd7023"))
			c.draw_line(eye+Vector2(-3*side,0),eye+Vector2(3*side,1),INK,2)
		elif glow>0:
			for i in 5:c.draw_circle(eye,10-i*2,Color(GOLD,0.19*glow))
			c.draw_line(eye-Vector2(side*4,0),eye+Vector2(side*26*glow,0),Color(LIGHT,glow),1)
			c.draw_rect(Rect2(eye-Vector2(3,1),Vector2(6,3)),Color(Color.WHITE,glow))

func relics(c,art,t:float):
	var rest:Vector2=(origin-c.position)/2
	var drop:=clampf((t-0.17)/0.5,0,1)
	var pos:=rest+Vector2(20+37*drop,-26+26*drop*drop-10*sin(drop*PI))
	c.draw_set_transform(pos.round()*2,0,Vector2(2,1))
	c.draw_circle(Vector2.ZERO,13,Color("32183677"))
	art.shield_at(c,pos,drop*1.56)
	if t>=4.25:
		c.draw_set_transform((rest+Vector2(31,-3))*2,1.25,Vector2.ONE*2)
		art.piece(c,Rect2(17,0,30,37),Vector2(32,25))
	c.draw_set_transform(Vector2.ZERO)

func draw(c,art):
	var t:=Clock.sample(time)
	var bow:=smoothstep(1.98,2.8,t)*(1-smoothstep(3.83,4.79,t))
	var lift:=smoothstep(2.85,3.58,t)
	var remove:=smoothstep(3.48,4.25,t)

	var catch:=smoothstep(0.83,1.42,t)
	var settle:=smoothstep(1.58,2.17,t)
	var age:=time-OPEN
	var glow:=smoothstep(0,0.09,age)*(1-smoothstep(0.46,1.48,age))
	var dip:=roundf(bow*8+4*sin(settle*PI))
	var shade:=smoothstep(0,1.4,time)*(1-smoothstep(5.7,END,time))
	c.draw_rect(Rect2(-1400,-900,2800,1800),Color(INK,0.61*shade))
	if glow>0:
		c.draw_set_transform(Vector2.ZERO,0,Vector2(1,0.5))
		c.draw_arc(-origin/Vector2(1,0.5),232,0,TAU,96,Color(GOLD,glow),6)
		c.draw_set_transform(Vector2(0,-84),0,Vector2.ONE*2)
		for i in 9:c.draw_circle(Vector2.ZERO,64-i*5,Color(GOLD,0.115*glow))
		for j in 32:
			var v:=Vector2.from_angle(j*TAU/32)
			var r:float=(71 if j%4==0 else 53 if j%2==0 else 44)*(0.65+0.35*smoothstep(0,0.3,age))
			c.draw_colored_polygon([v.rotated(-0.08)*31,v*r,v.rotated(0.08)*31],Color(LIGHT,glow))
		for r in [29,32,35]:c.draw_arc(Vector2.ZERO,r,0,TAU,64,Color(LIGHT,glow),1)
		c.draw_rect(Rect2(-800,-500,1600,1000),Color(LIGHT,0.48*(1-smoothstep(0,0.19,age))))
	relics(c,art,t)
	c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*2)
	art.body(c,dip,0,0.6*(1-smoothstep(1.72,2.08,t)),Vector2.DOWN,0,true)
	if lift>0:
		c.draw_set_transform(Vector2(0,dip*2),0,Vector2.ONE*2)
		face(c,bow,t<OPEN,glow)
	var helm:=Vector2(0,-45+dip+4*bow-26*lift).lerp(Vector2(31,-3),remove*remove)
	if t<4.25:
		c.draw_set_transform(helm*2,remove*1.25,Vector2.ONE*2)
		art.piece(c,Rect2(17,0,30,37),Vector2(32,25) if remove>0 else Vector2(32,28))
		c.draw_set_transform((helm+Vector2.DOWN*45)*2,0,Vector2.ONE*2)
		if lift==0:art.visor(c,0.75*(1-smoothstep(1.72,2.08,t)))
	var hand:=Vector2(-21,-31+dip)
	art.spear(c,(hand+Vector2(-6,-37))*2,Vector2(-24,-148))
	c.draw_set_transform(hand*2,0,Vector2.ONE*2)
	art.piece(c,Rect2(7,39,9,7),Vector2(11,42))
	var right:=Vector2(21,-30-20*catch+21*settle+dip)
	if t>=1.0:
		var fall:=clampf((t-1.0)/0.58,0,1)
		var tip:=right+Vector2(6,-37-170*(1-fall*fall))
		if fall<1:
			c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*2)
			c.draw_line(Vector2(21,-210),right,Color(GOLD,0.32),6)
		art.spear(c,tip*2,Vector2(24,-148))
	c.draw_set_transform(right*2,0,Vector2.ONE*2)
	art.piece(c,Rect2(7,39,9,7),Vector2(11,42))
	c.draw_set_transform(Vector2.ZERO)
	if lift>0 and remove<1:art.halo(c,helm*2,36,t*2,sin(PI*(lift+remove)/2))
	for beat in [0.67,1.58,4.25]:
		var u:float=(time-beat)/0.42
		if u>=0 and u<1:
			art.halo(c,Vector2(114,0) if beat==0.67 else right*2 if beat==1.58 else Vector2(62,-6),12+35*u,u,1-u)
