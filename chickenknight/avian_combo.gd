extends RefCounted

const Ground:=preload("res://floor_metric.gd")
const WIND:=[0.58,0.32,0.76]
const ACTIVE:=[0.24,0.24,0.15]
const HALF_ARC:=115.0*PI/180.0
const REACH:=166.0
const SLAM_WIDTH:=39.0
const REST:=1.1
var index:=0
var clock:=0.0
var aim:=Vector2.RIGHT
var size:=1.0
var resolved:=false
var side:=1.0
var previous_angle:=0.0

func wind() -> float:
	return WIND[index]

func progress() -> float:
	return clampf((clock-wind())/ACTIVE[index],0,1)

func after() -> float:
	return clock-wind()-ACTIVE[index]

func angle(u:float) -> float:
	return aim.angle()+side*(1 if index==0 else -1)*lerpf(-HALF_ARC,HALF_ARC,u)

func begin(bird) -> void:
	size=bird.scale.x
	side=bird.mask_side
	previous_angle=Vector2(side*134,52).angle()
	target(bird)

func target(bird) -> void:
	var offset:Vector2=(bird.player.position-bird.position)/Ground.SCALE
	if not offset.is_zero_approx():aim=offset.normalized()

func advance(bird,dt:float) -> bool:
	var p=bird.player
	var court=bird.get_parent().court
	var old:=progress()
	var recovering:=index==2 and after()>=0
	clock+=dt*court.boss_rate*1.25*(bird.lunge.recovery_rate() if recovering else 1.0)
	if clock<wind()-0.12:
		target(bird)
		var step:=minf(160*dt*court.boss_rate*bird.lunge.boost,maxf(0,Ground.distance(bird.position,p.position)-94*size))
		bird.position=Ground.advance(bird.position,p.position,step)
	var local:Vector2=(p.position-bird.position)/Ground.SCALE/size
	if index<2:
		if progress()>0 and not resolved and local.length()<=REACH:
			var offset:=aim.angle_to(local)*side*(1 if index==0 else -1)
			if offset>=lerpf(-HALF_ARC,HALF_ARC,old) and offset<=lerpf(-HALF_ARC,HALF_ARC,progress()):
				resolved=true
				if not p.evaded_boss_attack():p.take_boss_damage(bird,9*bird.lunge.boost)
		if after()>=0:
			if bird.lunge.magic_blade:bird.lunge.energy.emit(bird,aim,HALF_ARC,REACH)
			previous_angle=angle(1)
			index+=1
			clock=0
			resolved=false
	else:
		if after()>=0 and not resolved:
			resolved=true
			var closest:=aim*clampf(local.dot(aim),0,REACH)
			if local.distance_to(closest)<=SLAM_WIDTH and not p.evaded_boss_attack():
				p.take_boss_damage(bird,17*bird.lunge.boost)
		if after()>=REST:return true
	return false

func shake() -> Vector2:
	if index!=2 or after()<0:return Vector2.ZERO
	var t:=after()
	return (Vector2(2*sin(t*90),4*cos(t*108))*maxf(0,1-t/0.22)).round()

func warning(canvas,at:Vector2,color:Color) -> void:
	if after()>=0:return
	canvas.draw_set_transform(at,0,Ground.SCALE*size)
	var pts:=PackedVector2Array()
	if index<2:
		pts.append(Vector2.ZERO)
		for i in 49:
			pts.append(Vector2.from_angle(angle(lerpf(progress(),1,i/48.0)))*REACH)
	else:
		for end in 2:
			for i in 21:
				var theta:=aim.angle()+PI*(i/20.0+0.5-end)
				pts.append(aim*REACH*end+Vector2.from_angle(theta)*SLAM_WIDTH)
	canvas.draw_colored_polygon(pts,color)
	pts.append(pts[0])
	canvas.draw_polyline(pts,Color("ffbd97"),2)
	canvas.draw_set_transform(Vector2.ZERO)

func draw(bird,move,impact:bool) -> void:
	var u:=progress()
	var charge:=clampf(clock/wind(),0,1)
	var turn:=smoothstep(0,0.8,charge)
	var grip:=Vector2.UP*44
	var tip:Vector2
	var drop:=1
	if index<2:
		var direction:=lerp_angle(previous_angle,angle(u),turn)
		var ray:=Vector2.from_angle(direction)*Ground.SCALE
		grip+=ray*22
		tip=ray*144
		if u>0 and not impact:
			for i in 8:
				var trail:=Vector2.from_angle(angle(maxf(0,u-i*0.035)))*Ground.SCALE
				bird.draw_line(Vector2.UP*44+trail*22,Vector2.UP*44+trail*REACH,Color(0.76,0.86,1,0.48-i*0.055),16-i)
	else:
		var reset:=smoothstep(0.42,REST,after())
		var down:=u*u
		drop=roundi((1-turn)+3*down*(1-reset))
		grip=grip.lerp(Vector2(side*22,-101),turn).lerp(aim*Ground.SCALE*22+Vector2.UP*18,down)
		var high:=Vector2(-side*30,-141)
		var low:=aim*Ground.SCALE*144+Vector2.DOWN*18
		tip=(Vector2.from_angle(previous_angle)*Ground.SCALE*144).slerp(high,turn)
		if u>0:
			tip=high.lerp(low,down)+Vector2(side*100,-12)*sin(PI*down)
			if after()<0.07 and not impact:
				for i in 7:
					var t:=maxf(0,down-0.09*i)
					var tail:=high.lerp(low,t)+Vector2(side*100,-12)*sin(PI*t)
					bird.draw_line(grip,grip+tail,Color(1,0.86,0.68,0.54-i*0.07),18-i*2)
		tip=tip.slerp(Vector2(side*134,52),reset)
		grip=grip.lerp(Vector2(side*6,-52),reset)
	var behind:=index<2 and tip.y<0
	if behind:move.draw_grip(bird,grip,tip)
	if index<2 and u>0:
		move.draw_turn(bird,angle(u))
	else:
		bird.draw_set_transform(Vector2.ZERO,0,Vector2(side,1))
		bird.draw_texture_rect(move.bodies[drop],Rect2(-55,-104,110,108),false)
		if clock<wind() and not impact:move.draw_charge(bird,drop,charge)
		bird.draw_set_transform(Vector2.ZERO)
	if not behind:move.draw_grip(bird,grip,tip)
	if index==2 and after()>=0 and after()<0.56 and not impact:
		var t:=floorf(after()*16)/9
		for i in 19:
			var ray:=Vector2.from_angle(i*2.4)*Ground.SCALE
			var base:Vector2=aim*Ground.SCALE*(REACH-i%4*34)+ray*(6+t*(36+i%5*16))
			var chip:Vector2=(base+Vector2.UP*4*t*(1-t)*(14+i%6*7)).round()
			var block:=Vector2(4+i%5,4+i%3)
			bird.draw_rect(Rect2(base,block*Ground.SCALE),Color("100e1b85"))
			bird.draw_rect(Rect2(chip,block),Color("242033"))
			bird.draw_rect(Rect2(chip,block-Vector2.ONE),Color("726b80"))
			bird.draw_rect(Rect2(chip,Vector2(block.x-1,2)),Color("ffb457") if i%3==0 else Color("bbb2c3"))
