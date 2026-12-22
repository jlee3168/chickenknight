extends RefCounted
const FX:=preload("res://lightning_fx.gd")
const Clock:=preload("res://pose_clock.gd")
const STRIKE:=2.25
const CROWN:=7.25
const Ground:=preload("res://floor_metric.gd")
const STAND:=9.75
const SET:=10.65
const SPAN:=preload("res://eagle_span.png")
const FLAP:=preload("res://crow_flap.png")
const BURGUNDY:=Color(2.55,0.40,0.63)
const BEAT:=11.92
const LIFT:=BEAT+0.23
const CUT:=LIFT+0.58
const END:=CUT+0.46
var time:=0.0
var seat:Vector2
var start:Vector2
var start_zoom:Vector2
var landing:Vector2

func begin(bird):
	var court=bird.get_parent().court
	var p=bird.player
	seat=court.olympus.throne.position
	var cam=court.get_node("Camera2D")
	start=cam.position
	start_zoom=cam.zoom
	# Start in the chick's facing direction, then fan out if a wall blocks it.
	var front:Vector2=(p.last_direction/Ground.SCALE).normalized()
	if front.is_zero_approx():front=Vector2.RIGHT if p.facing_right else Vector2.LEFT
	for offset in [0,1,-1,2,-2,3,-3,4]:
		var direction:=front.rotated(offset*PI/4)
		var candidate:Vector2=court.constrain(p.position+direction*142*Ground.SCALE)
		if Ground.distance(candidate,p.position)>=132:
			landing=candidate
			break
	p.set_physics_process(false)
	p.clear_combat_input()
	p.slash_left=0
	p.get_node("Slash").queue_redraw()
	p.get_node("Hitbox").hide()
	p.move(Vector2.ZERO,0)
	court.get_node("HUD").hide()
	bird.flash=0
	bird.veyra.frame=0

func step(bird,dt:float):
	time+=dt
	bird.veyra.refresh_pose(dt)
	bird.queue_redraw()
	if time>=END:
		var court=bird.get_parent().court
		bird.position=landing
		bird.player.set_physics_process(true)
		bird.player.get_node("Hitbox").visible=court.get_node("Owl").dev_mode
		court.get_node("HUD").show()
		bird.veyra.armored=true
		bird.veyra.arrival=0.0
		bird.veyra.reveal=null
		bird.veyra.queue_redraw()
		court.get_node("Impact").play(bird)

func camera(bird,cam):
	var focus:=smoothstep(0,0.55,time)
	var pan:=smoothstep(2.85,7.08,time)
	var close:Vector2=bird.position+Vector2.UP*35
	cam.position=start.lerp(close,focus).lerp(seat+Vector2.UP*78,pan)
	var z:=lerpf(2.55,1.8,pan)-0.8*sin(pan*PI)+0.19*smoothstep(CROWN,10.1,time)
	cam.zoom=start_zoom.lerp(Vector2.ONE*z,focus)
	var prep:=smoothstep(STAND,SET,time)
	cam.position.y+=prep*68
	cam.zoom=cam.zoom.lerp(Vector2.ONE*2.35,prep)
	var wide:=smoothstep(SET-0.12,BEAT-0.32,time)
	cam.zoom=cam.zoom.lerp(Vector2.ONE*1.22,wide)
	cam.position.y-=wide*80+smoothstep(LIFT,CUT,time)*75
	if time>=CUT:
		cam.position=bird.get_parent().court._fight_camera(landing).round()
		return
	for hit in [STRIKE,CROWN,BEAT+0.24]:
		var age:float=time-hit
		if age>=0 and age<0.42:
			cam.position+=Vector2(sin(age*113),cos(age*82))*(1-age/0.42)*(7 if hit==CROWN else 4)
	cam.position=cam.position.round()

func bolt(c,age:float,massive:bool):
	if age<0 or age>0.7:return
	var tick:=int(age*30)
	var fade:=1-smoothstep(0.08,0.7,age)
	FX.strike(c,Vector2.ZERO,tick,fade)
	if massive:
		for side in [-1,1]:
			FX.arc(c,Vector2(0,-8),Vector2(side*44,-300),tick+side,10,fade,side*36)
		FX.arc(c,Vector2.ZERO,Vector2(0,-330),tick,18,fade)
	if age<0.13:c.draw_rect(Rect2(-1200,-900,2400,1800),Color(1,0.86,0.8,1-age/0.13))

func draw(c):
	var t:=Clock.sample(time)
	var origin:=Vector2(-32,-73)
	if t<STRIKE+0.08:
		var kneel:=smoothstep(0.26,0.78,t)
		var fall:=smoothstep(1.04,1.6,t)
		var dip:=roundf(13*kneel)
		c.draw_set_transform(origin)
		c.part(Rect2(12,61,19,12),Vector2(-4,0)*kneel)
		c.part(Rect2(32,61,20,12),Vector2(4,0)*kneel)
		# Fold forward from the knees, then leave the broken guard still.
		var pivot:=Vector2(0,-6)
		c.draw_set_transform(pivot+(origin+Vector2(0,dip)-pivot).rotated(-1.5*fall),-1.5*fall)
		c.part(Rect2(15,30,34,13))
		c.part(Rect2(18,43,29,7))
		c.part(Rect2(15,50,37,12))
		c.sheath(Vector2(40,50))
		c.part(Rect2(22,16,20,19),Vector2(0,roundf(7*kneel)))
		c.draw_rect(Rect2(24,26+roundf(7*kneel),16,2),c.INK)
		c.draw_set_transform(origin)
		c.part(Rect2(8,43,9,7),Vector2(-13*fall,22*kneel))
		c.part(Rect2(47,43,9,7),Vector2(-5*fall,22*kneel))
		c.draw_set_transform(Vector2(-21,-25+26*kneel),2.85+0.32*kneel)
		c.blade(c.attack.BLADE-11)
	c.draw_set_transform(Vector2.ZERO)
	bolt(c,time-STRIKE,false)
	if time<CROWN:return
	var pos:Vector2=(seat-c.get_parent().position)/2
	if time<STAND:
		c.seated(pos,t-CROWN)
		c.draw_set_transform(pos)
		bolt(c,time-CROWN,true)
		return
	if time>=CUT:
		# A few red filaments converge just before the gameplay impact frame.
		var target:Vector2=(landing-c.get_parent().position)/2
		var charge:=smoothstep(CUT,END,time)
		for side in [-1,1]:
			FX.arc(c,target,target+Vector2(side*24,-98*charge),int(t*24)+side,1.6,charge,side*7)
		return
	var base:=pos+Vector2.DOWN*22*smoothstep(STAND+0.35,SET,t)
	var fly:=clampf((t-LIFT)/(CUT-LIFT),0,1)
	var at:=base+Vector2.DOWN*roundf(5*smoothstep(BEAT-0.21,LIFT,t)-340*fly*fly)
	c.draw_set_transform(base,0,Vector2(1,0.32))
	c.draw_circle(Vector2.ZERO,20*(1-fly),Color("36112c88"))
	if t>=SET:
		wings(c,at,t-SET)
	c.seated(at,t-CROWN,smoothstep(STAND,SET,t))
	if t>=SET:
		var power:=smoothstep(SET,BEAT,t)
		c.weapon_transform(at+Vector2(-20,-27),c.BOLT_ANGLE,Vector2.ONE*maxf(0.01,power))
		c.master_bolt(time)
		c.draw_set_transform(at)
		for side in [-1,1]:
			FX.arc(c,Vector2(0,-52),Vector2(side*18,-4),int(t*24)+side,2.5,power,side*14)
			if fly>0:
				FX.arc(c,Vector2(side*12,-8),Vector2(side*22,fly*110),int(t*24)+side,2,1-fly,side*8)

func wings(c,at:Vector2,elapsed:float):
	var index:=roundi(23*smoothstep(0,0.98,elapsed))
	var sheet:=SPAN
	if elapsed>=1.23:
		index=clampi(floori((elapsed-1.23)*20),0,11)
		sheet=FLAP
	var region:=Rect2(index%6*224,floori(index/6.0)*208,224,208)
	for side in [-1,1]:
		c.draw_set_transform(at+Vector2(side*11,-38),0,Vector2(side*0.56,0.56))
		c.draw_texture_rect_region(sheet,Rect2(0,-130,224,208),region,BURGUNDY)
