extends "res://veyra_reveal.gd"

const MERGE:=2.35
const FINISH:=4.45

func step(bird,dt:float):
	time+=dt
	bird.veyra.refresh_pose(dt)
	if time<FINISH:return
	var court=bird.get_parent().court
	bird.veyra.reveal=null
	bird.veyra.queue_redraw()
	bird.player.set_physics_process(true)
	bird.player.get_node("Hitbox").visible=court.get_node("Owl").dev_mode
	court.get_node("HUD").show()
	bird.queue_redraw()

func camera(bird,cam):
	var focus:=smoothstep(0,1.3,time)*(1-smoothstep(3.48,FINISH,time))
	var rise:=smoothstep(MERGE-0.25,MERGE+0.48,time)
	cam.zoom=start_zoom.lerp(Vector2.ONE*(1.68-0.25*rise),focus)
	cam.position=start.lerp(bird.position+Vector2.UP*(80+52*rise),focus)
	var age:=time-MERGE
	if age>=0 and age<0.38:
		cam.position+=Vector2(sin(age*108),cos(age*93))*7*pow(1-age/0.38,2)
	cam.position=cam.position.round()

func draw(c):
	var sword=c.hatch
	var tick:=int(time*30)
	var age:=time-MERGE
	var dark:=smoothstep(0,0.8,time)*(1-smoothstep(2.7,FINISH,time))
	c.draw_rect(Rect2(-900,-500,1800,1000),Color("140720",0.74*dark))
	var lift:=smoothstep(0.22,1.18,time)
	var close:=smoothstep(1.1,2.05,time)
	var lower:=smoothstep(3.15,FINISH,time)
	var grip:=Vector2(19*smoothstep(0,0.30,age),-31-13*lift).lerp(sword.GUARD,lower)
	sword.barrage.body(c,0,1-smoothstep(0,0.85,time))
	var gap:=(22+13*lift)*(1-close)
	if age<0:
		for side in [-1,1]:
			var hand:=grip+Vector2(side*gap,0)
			c.weapon_transform(hand,-PI/2+side*0.3*lift*(1-close),Vector2(-side,1))
			c.master_bolt(c.bolt_time)
			c.draw_set_transform(Vector2.ZERO)
		for i in 3:
			var point:=grip+Vector2(0,-27+i*20)
			FX.arc(c,point-Vector2(gap,0),point+Vector2(gap,0),tick+i,2,lift)
		for i in 32:
			var dist:=fposmod(time*0.75+i*0.618,1)
			var at:=grip+Vector2.from_angle(i*2.4)*dist*104
			c.draw_rect(Rect2(at.round(),Vector2(2,2)),Color(1,0.2,0.12,lift*(1-dist)))
		c.draw_circle(grip,close*10,Color(1,0.87,0.72,close))
	else:
		c.weapon_transform(grip,lerpf(-PI/2+0.17*smoothstep(0,0.30,age),sword.READY_ANGLE,lower),Vector2(0.5+smoothstep(0,0.24,age)-0.5*lower,1))
		sword.blade(c)
		c.draw_set_transform(Vector2.ZERO)
		if age<0.55:
			FX.strike(c,grip,tick,1-age/0.55)
			c.draw_arc(grip,8+age*210,0,TAU,80,Color(FX.RED,1-age/0.55),3)
			c.draw_rect(Rect2(-900,-500,1800,1000),Color(1,0.92,0.83,0.94*(1-smoothstep(0,0.15,age))))
	for side in [-1,1]:
		c.part(Rect2(8,43,9,7),grip+Vector2(side*(gap+4*close),0)-Vector2(12,46))
