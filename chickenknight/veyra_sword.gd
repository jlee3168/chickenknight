extends "res://veyra_crosshatch.gd"

const Attack:=preload("res://veyra_lunge.gd")
const GUARD:=Vector2(16,-30)
const READY_ANGLE:=-0.88
const FIRST_CUT:=0.42
const CUT_TIME:=0.32
const SLAM:=FIRST_CUT+3*CUT_TIME+0.17
const COMBOS:=1.93
const GAP:=0.24
const TRACK:=0.18
const LOCK:=0.24
const RAD:=38.0
const SPEED:=490.0
var head_shift:=Vector2.ZERO
var combo:=Attack.new()
var repeats:=0
var pulse_origin:=Vector2.ZERO
var aim:=Vector2.RIGHT
var marks:Array[Vector2]=[]
var passed:=[false,false,false]

func height() -> float:
	return 0.0

func hit(bird,damage:int):
	if cooldown<=0 and not bird.player.evaded_boss_attack():
		bird.player.take_boss_damage(bird,damage)
		cooldown=0.23

func radius(i:int) -> float:
	return (time-FIRST_CUT-(i+0.48)*CUT_TIME)*SPEED

func step(bird,dt:float):
	var before:=time
	time+=dt
	cooldown=maxf(0,cooldown-dt)
	if barrage.step(bird,before,time,0,cooldown<=0,false):cooldown=0.38
	var pos:Vector2=bird.player.position
	var local:Vector2=(pos-bird.position)/Ground.SCALE
	if time<FIRST_CUT:pulse_origin=bird.position
	var pulse_distance:=Ground.distance(pos,pulse_origin)
	# ATT3.1 — each planted cut sheds one expanding wave.
	for i in 3:
		var r:=radius(i)
		if not passed[i] and r>=0 and absf(pulse_distance-r)<=10:
			passed[i]=true
			hit(bird,6)
	# ATT3.2 — track briefly, then leave each warning locked before impact.
	if time<SLAM-0.18 and local.length()>0:aim=local.normalized()
	if before<SLAM and time>=SLAM and local.distance_to(aim*124)<RAD:hit(bird,10)
	for i in 5:
		var age:=time-SLAM-i*GAP
		if age<0:break
		if marks.size()==i:marks.append(pos)
		if age<TRACK:marks[i]=pos
		if age>=TRACK+LOCK and age-dt<TRACK+LOCK and Ground.distance(pos,marks[i])<=RAD:
			hit(bird,7)
	# ATT2 — two accelerated sweep/sweep/slam chains during the storm.
	if time>=COMBOS and time<TOUCHDOWN:
		if repeats==0 or (repeats<2 and combo.slam and combo.time>=0.11):
			combo.begin_combo(bird)
			repeats+=1
		if combo.phase==Attack.Phase.COMBO:
			combo.step(bird,dt*1.95)
		else:combo.time+=dt
	if time>=SLOT:
		time-=SLOT
		cycle+=1
		marks.clear()
		passed.fill(false)
		repeats=0
		combo=Attack.new()

func marker(canvas,point:Vector2,age:float):
	if age>=0.23:return
	canvas.draw_set_transform(point,0,Ground.SCALE)
	var u:=clampf(1+age/(TRACK+LOCK),0,1)
	canvas.draw_circle(Vector2.ZERO,RAD,Color(1,0.01,0.07,0.13+0.32*u))
	canvas.draw_arc(Vector2.ZERO,RAD,0,TAU,40,FX.RED,2)
	canvas.draw_arc(Vector2.ZERO,maxf(1,RAD*(1-u)),0,TAU,40,Color.WHITE,2)
	canvas.draw_set_transform(Vector2.ZERO)
	if age>=0:FX.strike(canvas,point,int(time*30),1-age/0.23)

func floor_fx(canvas,bird):
	var debug:bool=bird.get_parent().court.get_node("Owl").dev_mode
	barrage.floor_fx(canvas,debug)
	canvas.draw_set_transform(pulse_origin,0,Ground.SCALE)
	for i in 3:
		var r:=radius(i)
		if r<=0:continue
		var path:=PackedVector2Array()
		for j in 161:
			var a:=j*TAU/160
			path.append(Vector2.from_angle(a)*(r+minf(r*0.2,3)*sin(a*47+int(time*32))))
		FX.stroke(canvas,path,FX.RED,5,1-smoothstep(4.5,SLOT,time))
		if debug:canvas.draw_arc(Vector2.ZERO,r,0,TAU,128,Color("ff183964"),20)
	canvas.draw_set_transform(Vector2.ZERO)
	if time>=SLAM-0.32:marker(canvas,pulse_origin+aim*124*Ground.SCALE,time-SLAM)
	for i in marks.size():marker(canvas,marks[i],time-SLAM-i*GAP-TRACK-LOCK)
	if debug and combo.phase==Attack.Phase.COMBO:combo.warning(canvas,bird.position,Color("ff12347f"))

func blade(c):
	var tick:=int(c.bolt_time*30)
	c.draw_line(Vector2(-13,0),Vector2(7,0),Color("46091c"),5)
	c.draw_line(Vector2(-13,0),Vector2(7,0),FX.RED,2)
	for side in [-1,1]:
		var edge:=PackedVector2Array([Vector2(4,0),Vector2(10,side*7),Vector2(27,side*4),Vector2(25,side*7),Vector2(55,0)])
		c.draw_colored_polygon(edge,Color("cb0327"))
		FX.stroke(c,edge,FX.RED,2,1)
		FX.arc(c,Vector2(3,0),Vector2(12,side*14),tick,2)
	FX.arc(c,Vector2.ZERO,Vector2(55,0),tick,3)
	c.draw_circle(Vector2(4,0),3,Color.WHITE)

func pose_key(fallback:int) -> int:
	if time>=FIRST_CUT and time<FIRST_CUT+3*CUT_TIME:
		return -10-floori((time-FIRST_CUT)*8/CUT_TIME)
	if time>=SLAM-0.17 and time<SLAM+0.06:
		return -50-floori((time-SLAM)*30)
	if combo.phase==Attack.Phase.COMBO and combo.progress(combo.time)>0:
		return -70-int(combo.progress(combo.time)*4)
	return fallback

func draw(c):
	var angle:=READY_ANGLE
	var swinging:=time>=FIRST_CUT and time<SLAM-0.17
	var dip:=maxf(bow(),smoothstep(SLAM-0.12,SLAM,time)*(1-smoothstep(SLAM,COMBOS,time)))
	var lean:=aim.x*dip
	var hand:=GUARD+Vector2.DOWN*roundf(14*dip)
	if time<FIRST_CUT:
		var wind:=smoothstep(0,FIRST_CUT,time)
		lean=wind
		angle=lerpf(READY_ANGLE,-0.32,wind)
		hand+=Vector2(5,-4)*wind
	elif swinging:
		var beat:=(time-FIRST_CUT)/CUT_TIME
		var side:=1 if floori(beat)%2==0 else -1
		var cut:=smoothstep(0.12,0.84,fmod(beat,1))
		lean=side*(1-2*cut)
		dip=0.27*sin(PI*cut)
		angle=PI/2-lean*(PI/2+0.32)
		hand=Vector2(lean*21,-34+13*sin(PI*cut)).round()
		for i in 8:
			var v:=Vector2.from_angle(angle-side*i*0.15)*Ground.SCALE
			c.draw_line(hand+v*5,hand+v*55,Color(1,0.02,0.09,0.55*(1-i/8.0)*sin(PI*cut)),6)
	elif time<COMBOS:
		lean-=1-smoothstep(SLAM-0.17,SLAM,time)
	elif time<TOUCHDOWN:
		lean=combo.weight_shift()
		dip=maxf(dip,combo.crouch()*0.68)
	head_shift=Vector2(roundf(lean*5),roundf(dip*15))
	barrage.body(c,0,dip,lean,combo.foot_lift)
	if time>=COMBOS and time<TOUCHDOWN:
		var origin:=Vector2(-32,-73)
		c.draw_set_transform(origin)
		hand=origin+combo.combo_weapon(c,origin,GUARD-origin,READY_ANGLE)
	elif time>=SLAM-0.17 and time<COMBOS:
		var u:=smoothstep(SLAM-0.17,SLAM,time)*(1-smoothstep(SLAM+0.1,COMBOS,time))
		var tip:=aim*62*Ground.SCALE
		var lift:=smoothstep(SLAM-0.17,SLAM-0.07,time)
		hand=Vector2(-21,-34).lerp(GUARD,lift).lerp(Vector2(aim.x*9,-16-10*minf(aim.y,0)),u)
		var v:=tip-hand
		c.weapon_transform(hand,lerp_angle(lerpf(-PI+0.32,-PI/2,lift),v.angle(),u),Vector2(lerpf(1,v.length()/55,u),1))
	else:
		var v:=Vector2.from_angle(angle)*Ground.SCALE if swinging else Vector2.from_angle(angle+dip*1.16)
		c.weapon_transform(hand,v.angle(),Vector2(v.length(),1))
	blade(c)
	c.draw_set_transform(Vector2.ZERO)
	for side in [-1,1]:c.part(Rect2(8,43,9,7),hand.round()+Vector2(side*4,0)-Vector2(12,46))
	combo.lightning(c)
