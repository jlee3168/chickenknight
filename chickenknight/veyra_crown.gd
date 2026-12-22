extends "res://veyra_reveal.gd"

const SHED:=1.25
const SPLIT:=3.85
const IGNITE:=5.65
const CROWNED:=6.95
const FINISH:=8.65

func step(bird,dt:float):
	time+=dt
	bird.veyra.refresh_pose(dt)
	if time<FINISH:return
	var court=bird.get_parent().court
	bird.veyra.armored=false
	bird.veyra.crowned=true
	bird.veyra.bolt_time=fmod(time,0.96)
	bird.veyra.reveal=null
	bird.veyra.queue_redraw()
	bird.player.set_physics_process(true)
	bird.player.get_node("Hitbox").visible=court.get_node("Owl").dev_mode
	court.get_node("HUD").show()
	bird.queue_redraw()

func camera(bird,cam):
	var focus:=smoothstep(0,1.05,time)*(1-smoothstep(7.62,FINISH,time))
	var close:=smoothstep(2.15,SPLIT,time)*(1-smoothstep(SPLIT,SPLIT+0.5,time))
	var rise:=smoothstep(4.85,IGNITE+0.4,time)
	cam.position=start.lerp(bird.position+Vector2.UP*(56+20*rise),focus)
	cam.zoom=start_zoom.lerp(Vector2.ONE*(2.1+0.55*close+0.32*rise),focus)
	for hit in [SHED,SPLIT,CROWNED]:
		var age:float=time-hit
		if age>=0 and age<0.31:
			var force:=7 if hit==CROWNED else 4
			cam.position+=Vector2(sin(age*92),cos(age*81))*force*pow(1-age/0.31,2)
	cam.position=cam.position.round()

func storm_light(c,t:float):
	var dark:=smoothstep(0,SHED,t)*(1-smoothstep(CROWNED,FINISH,t))
	c.draw_rect(Rect2(-600,-400,1200,800),Color("190921",dark*(0.28+0.38*smoothstep(SPLIT,CROWNED,t))))
	var charge:=smoothstep(SHED,SPLIT,t)*(1-smoothstep(CROWNED,CROWNED+0.6,t))
	if charge<=0:return
	for i in 42:
		var u:=fposmod(t*0.58+i*0.381,1)
		var x:=(1-u*0.72)*sin(i*14.31+t)*100
		c.draw_rect(Rect2(roundf(x),roundf(12-u*103),1,2),Color(1,0.16,0.1,charge*sin(u*PI)))
	for hit in [SPLIT,CROWNED]:
		var age:float=time-hit
		if age<0 or age>0.7:continue
		var fade:=1-age/0.7
		c.draw_set_transform(Vector2.ZERO,0,Ground.SCALE)
		c.draw_arc(Vector2.ZERO,12+145*(1-fade*fade),0,TAU,96,Color(1,0.1,0.12,fade),4*fade+1)
		c.draw_set_transform(Vector2.ZERO)
		if hit==CROWNED:
			for side in [-1,1]:
				FX.arc(c,Vector2(0,-63),Vector2(side*60,-215),int(t*24)+side,6,fade,side*15)
			if age<0.14:c.draw_rect(Rect2(-600,-400,1200,800),Color(1,0.84,0.74,0.82*(1-age/0.14)))

func draw(c):
	var t:=Clock.sample(time)
	var origin:=Vector2(-32,-73)
	var frame:=int(time/0.12)%8
	var gather:=smoothstep(2.28,3.46,t)
	var spread:=smoothstep(SPLIT,SPLIT+1.06,t)
	var lift:=smoothstep(IGNITE,CROWNED,t)
	var flash:=maxf(0,1-absf(time-SPLIT)/0.13)
	storm_light(c,time)
	if lift>=1:
		c.draw_texture_rect_region(c.Storm,Rect2(origin,Vector2(64,74)),Rect2(frame*64,0,64,74))
		return
	# Use the uncovered torso and electrified eyes directly from the storm strip.
	c.draw_set_transform(origin)
	c.draw_texture_rect_region(c.Storm,Rect2(15,17,34,26),Rect2(frame*64+15,17,34,26))
	c.part(Rect2(18,43,29,7))
	c.part(Rect2(15,50,28,12))
	c.part(Rect2(12,62,40,11))
	if t<SHED:c.armor(origin,Vector2.ZERO,Vector2.ZERO)
	else:
		var u:=clampf((t-SHED)/1.44,0,1)
		if u<1:
			for side in [-1,1]:
				for i in 3:
					var at:=Vector2(side*(9+u*(54+i*21)),-31+u*42-sin(u*PI)*(18+i*13))
					c.draw_set_transform(at,side*u*(4+i))
					c.draw_colored_polygon([Vector2(-7,-4),Vector2(7,-4),Vector2(4,4),Vector2(-2,7),Vector2(-7,2)],c.INK)
					c.draw_colored_polygon([Vector2(-6,-3),Vector2(6,-3),Vector2(3,3),Vector2(-2,6),Vector2(-6,1)],c.GOLD)
					c.draw_rect(Rect2(-5,-3,10,2),Color("fff6ab"))
	for side in [-1,1]:
		var hand:=Vector2(side*lerpf(21,4,gather*(1-spread)),-27-9*gather+6*spread).round()
		if side<0 or t>=SPLIT:
			c.weapon_transform(hand,c.BOLT_ANGLE,Vector2(-side,1))
			c.master_bolt(time)
		c.draw_set_transform(Vector2.ZERO)
		c.part(Rect2(8,43,9,7),hand-Vector2(12,46))
		if gather>0:
			var anchor:=Vector2(0,lerpf(-36,-64,smoothstep(4.95,IGNITE,t)))
			FX.arc(c,hand,anchor,int(time*20)+side,1.5+lift,gather,side*(5+12*lift))
	c.draw_set_transform(Vector2.ZERO)
	if flash>0:c.draw_circle(Vector2(0,-36),32*flash,Color(1,0.85,0.7,flash))
	if time>=IGNITE:
		var w:=maxi(1,roundi(16*lift))
		c.draw_texture_rect_region(c.Storm,Rect2(-w,-73,w*2,17),Rect2(frame*64+32-w,0,w*2,17))
		FX.arc(c,Vector2(0,-60),Vector2(0,-230),int(time*25),5,1-lift)
