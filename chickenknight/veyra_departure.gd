extends "res://veyra_reveal.gd"

const Birds:=preload("res://hatchlings.gd")
const Fall:=preload("res://death_screen.gd")
const SPREAD:=1.85
const TAKEOFF:=SPREAD+1.46
const FINISH:=TAKEOFF+0.95
const Portal:=preload("res://branch_intro.gd")
var seal:Node2D
var lost:=false
var chick:=Sprite2D.new()
var look:=1.0
var pause:=0.0

func begin(bird):
	super.begin(bird)
	var p=bird.player
	pause=1.9 if lost else 0.35
	look=clampf((p.position.x-bird.position.x)/40.0,-1,1)
	p.hide()
	chick.texture=Birds.sheet(p.bird,0)
	chick.material=p.get_node("Standing").material
	chick.flip_h=look>0 or (look==0 and not p.facing_right)
	chick.z_index=3
	if not lost:
		seal=Node2D.new()
		bird.add_child(seal)
		seal.position=p.position-bird.position
		seal.draw.connect(draw_portal)
	bird.add_child(chick)
	pose_chick(bird)

func pose_chick(bird):
	var index:=0
	if lost:
		# Hold the final collapse pose, then brace and stand up.
		index=clampi(floori(time*16),0,11)
		if time>=1.02:
			var rise:=[11,10,8,7,6,4,3,1,0]
			index=rise[mini(8,Clock.frame(time-1.02))]
	var pose:Vector4=Fall.POSES[index]
	var facing:=-1 if chick.flip_h else 1
	chick.global_position=bird.player.global_position+Vector2(facing*pose.x,-pose.y)
	chick.global_scale=Vector2(1,pose.w)
	chick.rotation=facing*pose.z

func draw_portal():
	Portal.draw_seal(seal,Vector2.ZERO,time-pause-FINISH)

func step(bird,dt:float):
	time+=dt
	pose_chick(bird)
	bird.veyra.refresh_pose(dt)
	var elapsed:=time-pause-FINISH
	if elapsed<0:return
	if not lost:
		seal.queue_redraw()
		var vanish:=smoothstep(0.94,1.72,Clock.sample(elapsed))
		chick.global_position.y-=28*vanish
		chick.modulate=Color(1+2*vanish,1+vanish,1,1-vanish)
		if elapsed<Portal.ARRIVAL:return
		seal.queue_free()
	var court=bird.get_parent().court
	chick.queue_free()
	if lost:bird.player.show()
	bird.hide()
	bird.veyra.reveal=null
	if lost:court.get_node("HUD").show()
	if lost:court.get_node("Life/Nest").finish_loss(true)

func camera(bird,cam):
	var t:=time-pause
	var focus:=smoothstep(0,0.55,time)
	var close:=smoothstep(-0.15,0.65,t)
	var wide:=smoothstep(SPREAD-0.2,SPREAD+0.85,t)
	var target:Vector2=bird.position+Vector2.UP*(67+48*wide)
	var gap:Vector2=bird.player.position-bird.position
	var midpoint:Vector2=bird.position+gap*0.5+Vector2.UP*50
	var framing:=minf(1.8,minf(700/(absf(gap.x)+158),375/(absf(gap.y)+160)))
	var first:Vector2=bird.player.position+Vector2.UP*20 if lost else midpoint
	cam.position=start.lerp(first,focus).lerp(target,close).lerp(midpoint,wide*0.26*clampf(280/maxf(1,gap.length()),0,1)).round()
	cam.zoom=start_zoom.lerp(Vector2.ONE*(2.2 if lost else framing),focus).lerp(Vector2.ONE*2.1,close).lerp(Vector2.ONE*1.1,wide)

	if not lost:
		var follow:=smoothstep(TAKEOFF+0.48,FINISH+0.55,t)
		cam.position=cam.position.lerp(bird.player.position+Vector2.UP*18,follow).round()
		cam.zoom=cam.zoom.lerp(Vector2.ONE*2.35,follow)

func draw(c):
	var t:=Clock.sample(time-pause)
	var fly:=clampf((t-TAKEOFF)/0.62,0,1)
	if fly>=1:return
	var brace:=smoothstep(TAKEOFF-0.24,TAKEOFF,t)
	var at:=Vector2.DOWN*roundf(5*brace-425*fly*fly)
	if t>=SPREAD:wings(c,at,t-SPREAD)
	var focus:=smoothstep(0,0.52,t)*(1-smoothstep(SPREAD,SPREAD+0.63,t))
	var shake:=clampf((t-0.54)/1.06,0,1)
	var sway:=sin(shake*TAU*2)*sin(shake*PI) if lost else 0.0
	var nod:=0.0 if lost else smoothstep(0.52,0.88,t)*(1-smoothstep(1.13,1.62,t))
	var head:=Vector2(roundf(look*focus*3+5*sway),roundf(3*focus+absf(sway)*2+7*nod))
	var origin:=at+Vector2(-32,-73)
	var frame:=int(c.bolt_time/0.12)*64
	c.draw_set_transform(origin)
	for region in [Rect2(12,64,40,10),Rect2(16,55,35,9),Rect2(17,41,30,14),Rect2(15,31,34,10)]:
		c.draw_texture_rect_region(c.Storm,region,Rect2(region.position+Vector2(frame,0),region.size))
	var pivot:=Vector2(32,30)
	var tilt:=sway*0.17
	c.draw_set_transform(origin+pivot+head-pivot.rotated(tilt),tilt)
	c.draw_texture_rect_region(c.Storm,Rect2(15,0,34,31),Rect2(frame+15,0,34,31))
	c.draw_set_transform(at)
	for side in [-1,1]:
		var hand:=Vector2(side*(20+roundf(5*brace)),-24+roundf(5*focus))
		c.part(Rect2(8,43,9,7),hand-Vector2(12,46))
	c.draw_set_transform(Vector2.ZERO)
