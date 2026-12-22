extends "res://aurelius_reveal.gd"

const Sun:=preload("res://aurelius_sunfall.gd")
const SPREAD:=2.05
const LAUNCH:=3.22
const FINISH:=4.58

func step(bird,dt:float):
	time+=dt
	bird.queue_redraw()
	if time>=FINISH:
		bird.hide()
		bird.aurelius.departing=false
		bird.aurelius.reveal=null

func camera(bird,cam):
	var focus:=smoothstep(0,0.62,time)
	var wide:=smoothstep(SPREAD-0.2,LAUNCH,time)
	var follow:=smoothstep(LAUNCH+0.48,FINISH,time)
	var target:Vector2=origin+Vector2.UP*(70+65*wide)
	cam.position=start.lerp(target,focus).lerp(bird.player.position+Vector2.UP*18,follow).round()
	cam.zoom=zoom.lerp(Vector2.ONE*lerpf(2.12,1.13,wide),focus).lerp(Vector2.ONE*1.9,follow)

func draw(c,art):
	var t:=Clock.sample(time)
	var bow:=smoothstep(0.58,1.08,t)*(1-smoothstep(1.62,2.23,t))
	var spread:=smoothstep(SPREAD,LAUNCH,t)
	var fly:=smoothstep(LAUNCH,LAUNCH+0.88,t)
	var at:=Vector2.UP*roundf(770*fly*fly)
	var torso:=at+Vector2.DOWN*roundf(13*bow)
	c.draw_set_transform(Vector2.ZERO,0,Sun.Ground.SCALE)
	c.draw_circle(Vector2.ZERO,39,Color("422042",0.34*(1-fly)))
	if spread>0:Sun.wings(c,torso,spread,t>=LAUNCH,t-LAUNCH)
	c.draw_set_transform(torso,0,Vector2.ONE*2)
	art.piece(c,Rect2(17,37,26,31),Vector2(32,73))
	c.draw_set_transform(at,0,Vector2.ONE*2)
	art.piece(c,Rect2(17,65,33,8),Vector2(32,73))
	c.draw_set_transform(torso+Vector2.DOWN*roundf(10*bow),0,Vector2.ONE*2)
	face(c,bow,t>=0.4,1-smoothstep(0,0.4,t),art.idle)
	for side in [-1,1]:
		var hand:=torso+Vector2(side*(42-30*bow),-62+22*bow)
		c.draw_set_transform(hand,0,Vector2.ONE*2)
		art.piece(c,Rect2(7,39,9,7),Vector2(11,42))
	c.draw_set_transform(Vector2.ZERO)
	if t>=LAUNCH:
		var u:=time-LAUNCH
		for j in 26:
			var v:=Vector2.from_angle(j*2.4)
			var pos:=v*Sun.Ground.SCALE*(32+u*(65+j%6*22))
			pos.y-=u*(60+j%5*45)
			c.draw_rect(Rect2(pos.round(),Vector2(4,9)),Color(LIGHT,1-smoothstep(0.3,1.25,u)))
