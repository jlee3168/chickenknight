extends RefCounted

const Ground:=preload("res://floor_metric.gd")
const Clock:=preload("res://pose_clock.gd")
const PURPLE:=Color("9c48ff")
const LIGHT:=Color("edd2ff")
const WIND:=0.39
const CUT:=0.2
const SECOND:=0.66
const SPIN:=SECOND+WIND+CUT
const DROP:=SPIN+0.79
const SLAM:=DROP+0.16
const END:=SLAM+1.15
const HEAVY_HIT:=1.32
const HEAVY_END:=2.85
const LENGTH:=68*1.7*3
const WIDTH:=24.0
const FAR:=440.0
const LOCK:=0.36
const FIRE:=0.55
const FULL:=FIRE+0.12
const RETRACT:=FULL+0.12
const RESET:=RETRACT+0.24
const RECOVER:=RESET+0.38
const LANE:=18.0
var thrust:=-1.0
var wall:=0.0
var decoy:=false
var slot:=-1
var heavy_wave:=false
const ARC:=1.86
const REACH:=156.0
const STEP:=103.0
const BAND:=22.0
var time:=-0.6
var facing:=Vector2.DOWN
var step_length:=0.0
var struck:=false
var origin:Vector2
var radius:=-1.0
var wave_hit:=false
var side:=1

func strike(bird,damage:int):
	if not decoy and not bird.player.evaded_boss_attack():
		bird.player.take_boss_damage(bird,damage)

func angle(t:float)->float:
	return lerpf(-ARC,ARC,smoothstep(WIND,WIND+CUT,t))

func step(bird,dt:float):
	var court=bird.get_parent().court
	var feet:Vector2=bird.player.position
	var old:=time
	time+=dt
	if radius>=0:
		var d:=Ground.distance(origin,feet)
		var last:=radius
		var band:=36.0 if heavy_wave else BAND
		radius+=(960 if heavy_wave else 780)*dt
		if not wave_hit and d>=last-band and d<=radius+band:
			wave_hit=true
			strike(bird,12 if heavy_wave else 9)
		if radius>d+850:radius=-1
	if time<0:return
	if time>=END+HEAVY_END:
		time=0
		old=-dt
	# Choose the ranged attack between combos, never interrupt a swing or slam.
	if thrust>=0 or ((old<0 or (old<END and time>=END)) and Ground.distance(feet,bird.position)>FAR):
		if thrust<0:
			thrust=0
			struck=false
		time=0
		step_thrust(bird,dt)
		return
	if time>=END:
		var t:=time-END
		if t<HEAVY_HIT-0.38:
			var aim:Vector2=(feet-bird.position)/Ground.SCALE
			if not aim.is_zero_approx():facing=aim.normalized()
			side=1 if facing.x>=0 else -1
		if old<END+HEAVY_HIT and t>=HEAVY_HIT:
			var offset:Vector2=(feet-bird.position)/Ground.SCALE
			var nearest:=facing*clampf(offset.dot(facing),0,LENGTH)
			origin=bird.position+facing*Ground.SCALE*LENGTH*0.5
			radius=0
			heavy_wave=true
			# One dodge covers the shaft and its expanding front at contact.
			wave_hit=offset.distance_to(nearest)<=WIDTH
			if wave_hit:strike(bird,15)
		return
	if time<SPIN:
		var second:=time>=SECOND
		var t:=time-(SECOND if second else 0.0)
		var dir:=(feet-Vector2(bird.position))/Ground.SCALE
		if t<WIND-0.11 and not dir.is_zero_approx():facing=dir.normalized()
		if t-dt<WIND-0.11:
			struck=false
			side=1 if facing.x>=0 else -1
			step_length=clampf(dir.length()-48,0,STEP)
		var advance:=smoothstep(WIND-0.11,WIND+0.09,t)-smoothstep(WIND-0.11,WIND+0.09,t-dt)
		bird.position=court.constrain(bird.position+facing*Ground.SCALE*advance*step_length)
		if t>=WIND and t-dt<WIND+CUT and not struck:
			var delta:Vector2=(feet-bird.position)/Ground.SCALE
			var a:=facing.angle_to(delta)*(-1 if second else 1)
			if delta.length()<=REACH and a>=angle(t-dt)-0.13 and a<=angle(t)+0.13:
				struck=true
				strike(bird,5)
	elif old<SLAM and time>=SLAM:
		heavy_wave=false
		origin=bird.position+Vector2(side*41,0)
		radius=0
		wave_hit=false

func shake()->Vector2:
	if time>=END:
		var u:=time-END-HEAVY_HIT
		if u<0 or u>0.38:return Vector2.ZERO
		return Vector2(sin(u*98),cos(u*116))*8*pow(1-u/0.38,2)
	var age:=time-SLAM
	if age<0 or age>0.26:return Vector2.ZERO
	return Vector2(sin(age*115),cos(age*87))*4*(1-age/0.26)

func floor_fx(c,bird,debug:bool):
	if time>=END and time<END+HEAVY_HIT:
		c.draw_set_transform(bird.position,0,Ground.SCALE)
		var power:=smoothstep(0.22,HEAVY_HIT,time-END)
		var tint:=Color.RED if debug else PURPLE
		c.draw_line(Vector2.ZERO,facing*LENGTH,Color(tint,0.12+0.34*power),2*WIDTH)
		for end in [Vector2.ZERO,facing*LENGTH]:c.draw_circle(end,WIDTH,Color(tint,0.24*power))
		for s in [-1,1]:
			var edge:=facing.orthogonal()*WIDTH*float(s)
			c.draw_line(edge,edge+facing*LENGTH,Color(LIGHT,power),2)
	if thrust>=0 and thrust<FULL:
		c.draw_set_transform(bird.position,0,Ground.SCALE)
		var power:=smoothstep(0,FIRE,thrust)
		var tint:=Color.RED if debug else PURPLE
		c.draw_line(Vector2.ZERO,facing*wall,Color(tint,0.14+power*0.31),LANE*2)
		for s in [-1,1]:
			var edge:=facing.orthogonal()*float(s)*LANE
			c.draw_line(edge,edge+facing*wall,Color(LIGHT if thrust>=LOCK else tint,0.72),2)
	if debug and thrust<0 and time>=0 and time<SPIN:
		c.draw_set_transform(bird.position,0,Ground.SCALE)
		var points:=PackedVector2Array([Vector2.ZERO])
		for i in 33:
			points.append(facing.rotated(lerpf(-ARC,ARC,i/32.0))*REACH)
		c.draw_colored_polygon(points,Color("ff322e66"))
	if radius>=0:
		c.draw_set_transform(origin,0,Ground.SCALE)
		var n:=clampi(ceili(radius*0.47),48,512)
		c.draw_arc(Vector2.ZERO,maxf(1,radius),0,TAU,n,Color("ff27278a") if debug else Color("7923d59a"),72 if heavy_wave else BAND*2)
		if heavy_wave:
			c.draw_arc(Vector2.ZERO,radius+24,0,TAU,n,LIGHT,4)
			c.draw_arc(Vector2.ZERO,radius+34,0,TAU,n,PURPLE,7)
		for i in 4:
			var r:=radius-i*9
			if r>0:c.draw_arc(Vector2.ZERO,r,0,TAU,n,LIGHT if i==0 else PURPLE,5-i)
		for j in 48:
			var v:=Vector2.from_angle(j*TAU/48)
			c.draw_line(v*radius,v*(radius+8+6*(j%3)),LIGHT,3)
	c.draw_set_transform(Vector2.ZERO)

func draw(c,art):
	draw_pose(c,art)
	c.draw_set_transform(Vector2.ZERO)

func draw_pose(c,art):
	if thrust>=0:
		draw_thrust(c,art)
		return
	if time>=END:
		draw_heavy(c,art,time-END)
		return
	var phase:=time-(SECOND if time>=SECOND else 0.0)
	var cutting:=time>=0 and time<SPIN
	var sign_dir:=-1 if time>=SECOND else 1
	var swing:=angle(phase)*sign_dir
	var reach:=facing.rotated(swing)*Ground.SCALE
	var lift:=sin(PI*smoothstep(WIND-0.16,WIND+0.08,phase)) if cutting else 0.0
	var spin:=smoothstep(SPIN,DROP,time)
	var slam:=smoothstep(DROP,SLAM,time)
	var recovery:=1-smoothstep(SLAM+0.32,END,time)
	var glow:=smoothstep(SPIN,SLAM,time)*recovery
	var lean:=reach*6 if cutting else Vector2(side*3,6)*slam*recovery
	var frame:=floori(art.elapsed/0.18)%8
	c.draw_set_transform(Vector2.ZERO,0,Ground.SCALE)
	c.draw_circle(Vector2.ZERO,45,Color("18233177"))
	c.draw_set_transform(Vector2.ZERO,0,Vector2(side,1)*1.7)
	art.figure(c,frame,art.END,1.0,Vector2(side*lean.x,7+lean.y+lift*3).round(),sign_dir,roundf(lift*5))
	c.draw_set_transform(Vector2.ZERO)
	var center:=Vector2(side*24,-33)
	var rotation:=0.0
	var stretch:=1.0
	if cutting:
		var u:=smoothstep(0,WIND-0.06,phase) if sign_dir==1 else 1.0
		var pivot:=Vector2(0,-44)
		center=center.lerp((pivot+reach*71)/1.7,u)
		rotation=lerp_angle(0,reach.angle()-PI/2,u)
		stretch=lerpf(1,reach.length()*1.48,u)
		if phase>=WIND:
			for i in 9:
				var v:=facing.rotated(angle(phase-i*0.008)*sign_dir)*Ground.SCALE
				c.draw_line(pivot,pivot+v*REACH,Color(PURPLE,0.52-0.055*i),9)
				c.draw_line(pivot+v*133,pivot+v*REACH,Color(LIGHT,0.65-0.065*i),5)
	elif time>=SPIN:
		var pull:=smoothstep(SPIN,SPIN+0.14,time)
		var last:=facing.rotated(-ARC)*Ground.SCALE
		center=((Vector2(0,-44)+last*71)/1.7).lerp(Vector2(side*14,-42),pull)
		center=center.lerp(Vector2(side*24,-61),smoothstep(DROP-0.21,DROP,time)).lerp(Vector2(side*24,-33),slam)
		rotation=lerp_angle(last.angle()-PI/2,0,pull)+TAU*2*spin*side
		if time<DROP:
			for i in 8:
				var a:=smoothstep(SPIN,DROP,time-i*0.012)*TAU*2*side
				var v:=Vector2.DOWN.rotated(a)*58
				c.draw_line(center*1.7-v,center*1.7+v,Color(PURPLE,0.34-i*0.04),6)
	art.staff(c,center,rotation,glow,stretch)
	var age:=time-SLAM
	if age>=0 and age<0.45:
		var u:=age/0.45
		for j in 18:
			var p:Vector2=origin-c.position+Vector2.from_angle(j*2.4)*Ground.SCALE*(9+u*92)
			p.y-=sin(u*PI)*(18+j%5*9)
			c.draw_rect(Rect2(p.round(),Vector2(4,9)),Color(LIGHT if j%2 else PURPLE,1-u))

func camera_weight()->float:
	return smoothstep(END,END+0.72,time)*(1-smoothstep(END+1.75,END+HEAVY_END,time))

func draw_heavy(c,art,t:float):
	var age:=t-HEAVY_HIT
	var grow:=smoothstep(0.24,0.97,t)*(1-smoothstep(0.56,1.19,age))
	var grip:=smoothstep(0,0.27,t)*(1-smoothstep(1.09,1.5,age))
	var down:=smoothstep(HEAVY_HIT-0.2,HEAVY_HIT,t)
	var follow:=down*(1-smoothstep(0.66,1.47,age))
	var tilt:=facing*Ground.SCALE
	var wind:=smoothstep(0,0.7,t)*(1-down)
	var lean:=Vector2(-4*wind+6*follow,7-5*wind+9*follow)
	c.draw_set_transform(Vector2.ZERO,0,Ground.SCALE)
	c.draw_circle(Vector2.ZERO,45,Color("18233177"))
	c.draw_set_transform(Vector2.ZERO,0,Vector2(side,1)*1.7)
	art.figure(c,floori(art.elapsed/0.18)%8,art.END,1.0,lean.round(),1,roundf(6*wind))
	c.draw_set_transform(Vector2.ZERO)
	# Rotate the long end around the lower grip, then lay the shaft along the floor.
	var raised:=Vector2.UP.rotated(-side*0.39)
	var angle:=lerp_angle(-PI/2,raised.angle(),wind)
	angle=lerp_angle(angle,tilt.angle(),follow)
	var length:=LENGTH/3*(1+2*grow)*lerpf(1,tilt.length(),follow)
	var base:=Vector2(side*40,0).lerp(Vector2(side*21,-70),wind).lerp(Vector2.ZERO,follow)
	var center:=base+Vector2.from_angle(angle)*length/2
	if t>HEAVY_HIT-0.2 and age<0.11:
		for j in 9:
			var prev:=smoothstep(HEAVY_HIT-0.2,HEAVY_HIT,t-j*0.013)
			var ray:=Vector2.from_angle(lerp_angle(raised.angle(),tilt.angle(),prev))
			var tip:=base+ray*LENGTH*lerpf(1,tilt.length(),prev)
			c.draw_line(base,tip,Color(PURPLE,0.47-j*0.05),13)
			c.draw_line(tip-ray*32,tip,Color(LIGHT,0.65-j*0.07),8)
	art.staff(c,center/1.7,angle+PI/2,grow,length/(68*1.7),grip,1+2*grow)
	if age<0 or age>1.05:return
	var shaft:=tilt*LENGTH
	if age<0.21:
		c.draw_line(Vector2.ZERO,shaft,Color(LIGHT,0.9*(1-age/0.21)),31)
	for j in 84:
		var u:=minf(1,Clock.sample(age)/(0.48+0.08*(j%8)))
		if u>=1:continue
		var along:=fmod(j*0.618,1.0)
		var scatter:=Vector2.from_angle(j*2.4)*Ground.SCALE
		var p:=shaft*along+scatter*(12+u*(47+j%9*12))
		p.y-=4*u*(1-u)*(28+j%7*15)
		c.draw_set_transform(p.round(),j+u*9,Vector2.ONE*(1-u*u))
		var w:=4+j%9
		c.draw_colored_polygon([Vector2(-w,-3),Vector2(1,-w),Vector2(w,0),Vector2(3,w),Vector2(-w,3)],Color("382844"))
		c.draw_colored_polygon([Vector2(-w,-3),Vector2(1,-w),Vector2(w,0),Vector2(-2,2)],LIGHT if j%7==0 else PURPLE if j%3==0 else Color("84978c"))
	c.draw_set_transform(Vector2.ZERO)

func extension()->float:
	return clampf((thrust-FIRE)/(FULL-FIRE),0,1)*(1-smoothstep(RETRACT,RESET,thrust))

func step_thrust(bird,dt:float):
	var offset:Vector2=(bird.player.position-bird.position)/Ground.SCALE
	var before:=thrust
	thrust+=dt
	if before<LOCK:
		if not offset.is_zero_approx():facing=offset.normalized()
		side=1 if facing.x>=0 else -1
		# Intersect the aim ray with the diamond in the arena's tile coordinates.
		var court=bird.get_parent().court
		var inverse:Transform2D=court.FLOOR.affine_inverse()
		var tile:Vector2=inverse*bird.position
		var ray:=inverse.basis_xform(facing*Ground.SCALE)
		wall=INF
		for axis in 2:
			if absf(ray[axis])>0.000001:
				var boundary:float=signf(ray[axis])*court.ARENA_LIMIT
				wall=minf(wall,(boundary-tile[axis])/ray[axis])
	if not struck and thrust>=FIRE and before<FULL:
		var reach:=lerpf(88,wall,extension())
		if absf(offset.cross(facing))<=LANE and offset.dot(facing)>=0 and offset.dot(facing)<=reach:
			struck=true
			strike(bird,11)
	if thrust>=RECOVER:
		thrust=-1
		time=-dt

func draw_thrust(c,art):
	var wind:=smoothstep(0,LOCK,thrust)
	var push:=smoothstep(FIRE-0.06,FIRE+0.06,thrust)*(1-smoothstep(RETRACT,RESET,thrust))
	var recoil:=sin(PI*smoothstep(RETRACT,RECOVER,thrust))
	var grip:=wind*(1-smoothstep(RESET,RECOVER,thrust))
	var lean:=roundf(-4*grip+11*push-3*recoil)
	var dip:=roundf(7+4*grip+4*push-5*recoil)
	c.draw_set_transform(Vector2.ZERO,0,Ground.SCALE)
	c.draw_circle(Vector2.ZERO,45,Color("18233177"))
	c.draw_set_transform(Vector2.ZERO,0,Vector2(side,1)*1.7)
	art.figure(c,floori(art.elapsed/0.18)%8,art.END,1.0,Vector2(lean,dip),1,roundf(5*recoil))
	c.draw_set_transform(Vector2.ZERO)
	var dir:=facing*Ground.SCALE
	var ext:=extension()
	var glow:=smoothstep(0.1,FIRE,thrust)*(1-smoothstep(RETRACT,RESET,thrust))
	var base:=Vector2(side*41,0).lerp(Vector2.UP*45+dir*(-27+42*push-14*recoil),grip)
	var shaft:=Vector2.from_angle(lerp_angle(-PI/2,dir.angle(),grip))*lerpf(115.6,dir.length()*115.6,grip)
	shaft=shaft.lerp(dir*wall+Vector2.UP*14-base,ext)
	var tip:=base+shaft
	# Keep the ferrules and grip normal-sized as the shaft shoots across the floor.
	c.draw_set_transform(base,shaft.angle())
	var span:=shaft.length()
	c.draw_rect(Rect2(0,-9,span,18),Color(PURPLE,0.45*glow))
	c.draw_rect(Rect2(0,-4,span,8),Color("100e1c"))
	c.draw_rect(Rect2(0,-1,span,3),Color("8251bd").lerp(LIGHT,glow))
	for end in [0.0,span-21]:
		for i in 3:
			var x:float=end+i*8
			c.draw_rect(Rect2(x,-6,5,12),PURPLE)
			c.draw_rect(Rect2(x,-4,3,7),LIGHT)
	if ext>0:
		for i in [-1,1]:
			c.draw_line(Vector2(0,0),Vector2(span,i*13),Color(PURPLE,0.55*ext),3)
	for i in (2 if grip>0.1 else 1):
		var hand:=base+shaft.normalized()*lerpf(57.8,13+i*27,grip)
		c.draw_set_transform(hand.round(),0,Vector2.ONE*1.7)
		c.draw_texture_rect_region(art.armor_sheet(),Rect2(-4,-3,9,7),Rect2(41,22,9,7))
	c.draw_set_transform(Vector2.ZERO)
	if ext>0:c.draw_circle(tip,8,Color(LIGHT,ext))
