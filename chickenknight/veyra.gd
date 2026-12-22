extends Node2D

const Strip:=preload("res://veyra-calm.png")
const FX:=preload("res://lightning_fx.gd")
const Clock:=preload("res://pose_clock.gd")
const STRIKE:=2.75
const RISE_END:=5.14
const END:=RISE_END+2.11
const GRIP_Y:=[0,-1,-2,-2,-1,0,1,1]
const BLADE_TILT:=[0.0,0.025,0.055,0.075,0.055,0.015,-0.025,-0.035]
const INK:=Color("200e19")
const GOLD:=Color("ffb746")
const Reveal:=preload("res://veyra_reveal.gd")
var reveal:Reveal
var armored:=false
var crowned:=false
var stage_four:=false
var hatch:=preload("res://veyra_crosshatch.gd").new()
const Storm:=preload("res://veyra-storm.png")
const BOLT_ANGLE:=-PI/2
var bolt_time:=0.0
var bolt_transform:=Transform2D.IDENTITY
var arrival:=1.0
var volley:=preload("res://veyra_volley.gd").new()
var attack:=preload("res://veyra_lunge.gd").new()
var t:=0.0
var idle:=0.0
var frame:=0
var grip_tick:=0
var box:=Rect2()

func depart(lost:bool):
	reveal=preload("res://veyra_departure.gd").new()
	reveal.lost=lost
	reveal.begin(get_parent())
	queue_redraw()

func start_fusion():
	stage_four=true
	crowned=true
	armored=false
	var sword:=preload("res://veyra_sword.gd").new()
	sword.barrage=hatch.barrage
	hatch=sword
	reveal=preload("res://veyra_fusion.gd").new()
	reveal.begin(get_parent())
	queue_redraw()

func start_crown():
	hatch=preload("res://veyra_crosshatch.gd").new()
	volley=preload("res://veyra_volley.gd").new()
	reveal=preload("res://veyra_crown.gd").new()
	reveal.begin(get_parent())
	queue_redraw()

func start_reveal():
	attack=preload("res://veyra_lunge.gd").new()
	reveal=Reveal.new()
	reveal.begin(get_parent())
	queue_redraw()

func pose(seconds:float):
	var sample:=Clock.sample(seconds)
	if sample!=t:
		if t<STRIKE and sample>=STRIKE:get_parent().queue_redraw()
		t=sample
		queue_redraw()

func camera(route,cam:Camera2D,seconds:float):
	var pan:=smoothstep(1.55,2.65,seconds)
	var back:=smoothstep(END-0.8,END,seconds)
	var target:Vector2=route.court._fight_camera(Vector2.ZERO)
	var close:Vector2=route.player.position+Vector2.UP*14
	var shake:=1.0-smoothstep(STRIKE,STRIKE+0.4,seconds)
	var kick:=Vector2(sin(seconds*103),cos(seconds*77))*5*shake if seconds>=STRIKE else Vector2.ZERO
	cam.position=(close.lerp(Vector2(0,-46),pan).lerp(target,back)+kick).round()
	cam.zoom=Vector2.ONE*lerpf(2.35,1.0,back)

var pose_time:=0.0
var last_pose:=-1

func refresh_pose(delta:float):
	pose_time+=delta
	var key:=Clock.frame(pose_time)
	# Fast turns and short contact frames must survive the stepped animation.
	if stage_four and not reveal:
		key=hatch.pose_key(key)
	elif not armored and not crowned and not reveal:
		if attack.phase==attack.Phase.COMBO and attack.progress(attack.time)>0:
			key=-100-int(attack.progress(attack.time)*5)
		elif attack.phase==attack.Phase.SLICE:
			key=-200-int(attack.time/attack.CUT*5)
	if key!=last_pose:
		last_pose=key
		queue_redraw()

func _process(delta:float):
	if t<END:return
	if armored or crowned or reveal:
		bolt_time=fmod(bolt_time+delta,0.96)
	if reveal:return
	if arrival<0.55:
		arrival+=delta
	idle=fmod(idle+delta,1.44)
	var next:=int(idle/0.18)%8
	if next!=grip_tick:
		grip_tick=next
		frame=next/2

func show_hitbox(enabled:bool,area:Rect2):
	var next:=area if enabled else Rect2()
	if box!=next:
		box=next
		queue_redraw()

# Source coordinates are relative to a 64 x 74 frame, anchored between the talons.
func part(region:Rect2,shift:=Vector2.ZERO):
	var src:=region
	src.position.x+=frame*64
	draw_texture_rect_region(Strip,Rect2(region.position+shift,region.size),src)

func _draw():
	if reveal:
		reveal.draw(self)
		return
	if crowned:
		hatch.draw(self)
		if stage_four:
			var halo:Vector2=Vector2(0,-62)+hatch.head_shift
			for side in [-1,1]:
				FX.arc(self,halo+Vector2(side*7,0),halo+Vector2(side*23,-9),int(bolt_time*24)+side,1.5,0.85)
		if box.has_area():draw_rect(Rect2(box.position/scale,box.size/scale),Color("ff53d2"),false,1)
		return
	var age:=t-STRIKE
	var tick:=Clock.frame(t)
	if age<0:
		var glow:=smoothstep(-0.65,0,age)
		if glow>0:
			draw_rect(Rect2(-900,-500,1800,1000),Color("220e38",0.38*glow))
			FX.arc(self,Vector2(-16,-200),Vector2(0,-155+130*glow),tick,2,glow,9,FX.RED)
		return
	var bow:=1.0-smoothstep(3.65,RISE_END,t)
	var exhausted:=smoothstep(0.0,0.28,volley.rest)*smoothstep(0.0,0.2,volley.REST_TIME-volley.rest)
	var lean:=attack.weight_shift()
	var dip:=roundf(10*bow+6*attack.crouch()+9*exhausted)
	var draw_time:=t-RISE_END
	var reach:=smoothstep(0,0.4,draw_time)
	var pull:=smoothstep(0.53,1.08,draw_time)
	var swing:=smoothstep(1.08,1.43,draw_time)
	var rest:=smoothstep(1.43,1.84,draw_time)
	var origin:=Vector2(-32,-73)
	draw_set_transform(origin)
	# Fold the rear shin under the skirt and plant the forward talon.
	part(Rect2(12,61,19,12),Vector2(-3,1)*bow+Vector2.UP*maxf(0,attack.foot_lift))
	if bow>0:
		var knee:=Vector2(39,60+dip)
		var foot:=Vector2(48+6*bow,68)
		draw_line(knee,foot,INK,7)
		draw_line(knee,foot,Color("a55936"),4)
		part(Rect2(38,66,14,7),Vector2(6*bow,0))
	else:part(Rect2(32,61,20,12),Vector2.UP*maxf(0,-attack.foot_lift))
	var pivot:=Vector2(32,42+dip)
	var chest:=Vector2(roundf(lean*5),0)
	draw_set_transform(origin+pivot+chest-pivot.rotated(lean*0.13),lean*0.13)
	part(Rect2(15,30,34,13),Vector2(0,dip))
	draw_set_transform(origin+Vector2(roundf(lean*3),0))
	part(Rect2(18,43,29,7),Vector2(0,dip))
	draw_set_transform(origin+Vector2(roundf(lean*1.5),0))
	part(Rect2(15,50,28 if armored else 37,12),Vector2(0,dip))
	draw_set_transform(origin+chest)
	# Draw the head lower over the collar while the chin is tucked.
	part(Rect2(22,16,20,19),Vector2(0,dip+roundf(6*bow)))
	if bow>0.6:
		draw_rect(Rect2(25,26+dip+roundf(6*bow),4,2),INK)
		draw_rect(Rect2(35,26+dip+roundf(6*bow),4,2),INK)
	if armored:armor(origin,Vector2(0,dip),Vector2.ZERO)
	attack.eyes(self,dip)
	draw_set_transform(origin+Vector2(roundf(lean*1.5),0))
	if not armored:sheath(Vector2(40,50+dip))
	draw_set_transform(origin)
	var hand:=Vector2(12,46).lerp(Vector2(13,69),bow).lerp(Vector2(37,45),reach)
	hand+=Vector2(-20,-20)*pull
	hand=hand.lerp(Vector2(8,40),swing).lerp(volley.GRIP,rest)
	hand.y+=GRIP_Y[grip_tick]
	if armored:
		var cast:=smoothstep(0.25,0.0,volley.timer)
		hand.y+=roundf(13*exhausted-5*cast)
		hand+=Vector2(0,6)*volley.recoil/0.14
	if pull>0:
		# Cover the baked-in grip, leaving the bronze scabbard at the belt.
		if not armored:
			draw_set_transform(origin+Vector2(roundf(lean*3),0))
			draw_rect(Rect2(35,42,5,6),Color("f3cc96"))
			draw_line(Vector2(35,44),Vector2(40,49),Color("922430"),2)
		var angle:float=BOLT_ANGLE-1.15*exhausted if armored else lerpf(PI/4,3.47,swing)-rest*0.63+BLADE_TILT[grip_tick]
		if attack.phase==attack.Phase.IDLE:weapon_transform(origin+hand.round(),angle)
		else:hand=attack.weapon(self,origin,hand,angle)
		if armored:
			master_bolt(bolt_time)
		else:
			blade(roundf((attack.BLADE-11)*pull))
			attack.charged_blade(self)
		draw_set_transform(origin)
	part(Rect2(8,43,9,7),hand.round()-Vector2(12,46))
	part(Rect2(47,43,9,7),Vector2(-7*reach*(1-swing)+lean*6,dip+4*reach*(1-swing)+lean*4).round())
	draw_set_transform(Vector2.ZERO)
	if armored:volley.draw(self,origin+hand.round())
	else:attack.lightning(self)
	if armored and arrival<0.55:
		FX.strike(self,Vector2.ZERO,int(arrival*30),1-smoothstep(0.02,0.55,arrival))
	if age<0.92:
		var fade:=1-smoothstep(0.0,0.92,age)
		if age<0.34:FX.strike(self,Vector2.ZERO,tick,1-smoothstep(0.08,0.34,age),FX.RED)
		if age<0.1:draw_rect(Rect2(-900,-500,1800,1000),Color(Color.WHITE,0.85))
		for i in 24:
			var ray:=Vector2.from_angle(i*2.4)*Vector2(1,0.46)
			var pos:=ray*(18+age*(42+i%7*11))
			pos.y-=absf(sin(age*PI*1.25))*(i%5+1)*4
			draw_rect(Rect2(pos.round(),Vector2(3,2)),Color(FX.RED if i%2 else INK,fade))
	if box.has_area():draw_rect(Rect2(box.position/scale,box.size/scale),Color("ff53d2"),false,1)

func sheath(at:Vector2):
	var tip:=at+Vector2(12,12)
	draw_line(at,tip,INK,5)
	draw_line(at,tip,Color("78371f"),4)
	draw_line(at+Vector2(0.5,-0.5),tip+Vector2(0.5,-0.5),Color("b35c27"),2)
	draw_line(at+Vector2(1,-1),tip+Vector2(1,-1),Color("ee9e46"),1)
	for i in [0,10,12]:
		var center:=at+Vector2(i,i)
		var n:=Vector2(0.5,-0.5)*(4 if i==0 else 3)
		draw_line(center-n,center+n,INK,2)
		draw_line(center-n,center+n,GOLD,1)

func blade(length:float):
	draw_rect(Rect2(-4,-1,10,3),INK)
	draw_rect(Rect2(4,-8,4,17),INK)
	draw_rect(Rect2(5,-7,2,15),GOLD)
	draw_colored_polygon([Vector2(7,-4),Vector2(6+length,-4),Vector2(11+length,0),Vector2(6+length,4),Vector2(7,4)],INK)
	draw_colored_polygon([Vector2(7,-3),Vector2(6+length,-3),Vector2(9+length,0),Vector2(6+length,3),Vector2(7,3)],Color("bd652b"))
	draw_rect(Rect2(7,-2,length,2),GOLD)
	draw_rect(Rect2(7,-3,length,1),Color("fff2bb"))

func armor(base:Vector2,drop:Vector2,tilt:Vector2):
	# Cover the original strip's diagonal hilt with the right edge of the cuirass.
	draw_set_transform(base+drop)
	draw_colored_polygon([Vector2(34,42),Vector2(42,42),Vector2(45,48),Vector2(42,55),Vector2(36,50)],INK)
	draw_colored_polygon([Vector2(35,43),Vector2(41,43),Vector2(43,48),Vector2(41,51),Vector2(36,49)],Color("ab5927"))
	draw_rect(Rect2(38,47,5,1),GOLD)
	for side in [-1,1]:
		draw_set_transform(base+drop+Vector2(32,37),0,Vector2(side,1))
		for j in 8:
			draw_rect(Rect2(9+j/3,-3+j,6,2),[Color("fff7b0"),GOLD,GOLD,Color("ab5927"),INK,GOLD,Color("ab5927"),INK][j])
	draw_set_transform(base+drop)
	for j in 3:
		draw_colored_polygon([Vector2(24+j,37+j*4),Vector2(40-j,37+j*4),Vector2(32,44+j*4)],Color("9f4e1d"))
		draw_colored_polygon([Vector2(24+j,37+j*4),Vector2(40-j,37+j*4),Vector2(32,42+j*4)],GOLD)
		draw_rect(Rect2(27+j,37+j*4,5,1),Color("fff4a5"))
	draw_texture_rect_region(Storm,Rect2(Vector2(22,21)+tilt,Vector2(20,10)),Rect2(int(bolt_time/0.12)*64+22,21,20,10))
	draw_set_transform(base)

func seated(pos:Vector2,elapsed:float,stand:=0.0):
	var rise:=roundf(sin(elapsed*3.2))
	var lean:=1-stand
	var base:=pos+Vector2(-32,-73+(4+rise)*lean).round()
	var tilt:=Vector2(5*lean,0).round()
	draw_set_transform(base)
	part(Rect2(15,30,34,13))
	part(Rect2(18,43,29,7))
	part(Rect2(15,50,28,12),Vector2.UP*4*lean)
	part(Rect2(22,16,20,19),tilt)
	if lean>0:
		for side in [-1,1]:
			draw_set_transform(pos,0,Vector2(side,1))
			draw_line(Vector2(7,-19),Vector2(14,-15),INK,11*lean)
			draw_line(Vector2(7,-19),Vector2(14,-15),Color("9c3926"),8*lean)
	draw_set_transform(pos+Vector2(-32,-73))
	part(Rect2(12,61,19,12),Vector2(-4,0)*lean)
	part(Rect2(32,61,20,12),Vector2(4,0)*lean)
	armor(base,Vector2.ZERO,tilt)
	draw_set_transform(pos)
	if lean>0:
		draw_line(Vector2(26,-28),Vector2(19,-38),INK,7*lean)
		draw_line(Vector2(26,-28),Vector2(19,-38),GOLD,4*lean)
	part(Rect2(47,43,9,7),Vector2(18,-38+rise).lerp(Vector2(20,-27),stand)-Vector2(51,46))
	part(Rect2(8,43,9,7),Vector2(-26,-27).lerp(Vector2(-20,-27),stand)-Vector2(12,46))

func master_bolt(seconds:float):
	# Isolate the two ends of the left bolt around its fist at (10,43).
	# Split the regions where the storm sprite's cape and feet enter the strip.
	var x:=int(seconds/0.12)%8*64
	var reach:=1.0
	if attack.phase!=attack.Phase.IDLE:
		reach=attack.BLADE/32.0
		if attack.phase==attack.Phase.RECOVER:
			reach=lerpf(reach,1.0,smoothstep(0.18,attack.Knight.REST,attack.time))
	draw_set_transform_matrix(bolt_transform*Transform2D(PI/2,Vector2.ZERO))
	draw_texture_rect_region(Storm,Rect2(-10,-32*reach,15,29*reach),Rect2(x,11,15,29))
	draw_texture_rect_region(Storm,Rect2(-10,4,17,7),Rect2(x,47,17,7))
	draw_texture_rect_region(Storm,Rect2(-10,11,16,6),Rect2(x,54,16,6))
	draw_texture_rect_region(Storm,Rect2(-10,17,12,8),Rect2(x,60,12,8))

func weapon_transform(at:Vector2,angle:float,extent:=Vector2.ONE):
	bolt_transform=Transform2D(angle,extent,0,at)
	draw_set_transform_matrix(bolt_transform)
