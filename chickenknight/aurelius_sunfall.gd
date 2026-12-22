extends RefCounted

const Clock:=preload("res://pose_clock.gd")
const Ground:=preload("res://floor_metric.gd")
const SPAN:=preload("res://eagle_span.png")
const FLAP:=preload("res://crow_flap.png")
const GOLD:=Color("ffbe2d")
const LIGHT:=Color("fff8cf")
const THROW:=1.82
const IMPACT:=2.14
const LAND:=3.0
const END:=LAND+1.52
const BAND:=27.0
var active:=false
var radius:=-1.0
var touched:=false

func release():
	radius=0
	touched=false

func advance(bird,attack,dt:float):
	if radius<0:return
	var old:=radius
	radius+=dt*880
	var d:=Ground.distance(bird.position,bird.player.position)
	if not touched and d>=old-BAND and d<=radius+BAND:
		touched=true
		attack.hit(bird,13)
	if radius>6900 or radius>d+1250:radius=-1

func height(t:float) -> float:
	return 132*smoothstep(0.47,1.24,t)*(1-smoothstep(IMPACT+0.15,LAND,t))

func camera_offset(t:float) -> Vector2:
	var stamp:=t-LAND if t>=LAND else t-IMPACT
	var shake:=sin(stamp*102)*5*(1-smoothstep(0,0.24,stamp)) if stamp>=0 else 0.0
	return Vector2.UP*(height(t)*0.43+shake)

func floor_fx(c,bird,t:float,debug:bool):
	c.draw_set_transform(bird.position,0,Ground.SCALE)
	if t>=0 and t<IMPACT:
		var u:=smoothstep(0.5,IMPACT,t)
		for i in 3:
			c.draw_arc(Vector2.ZERO,42+i*12+(1-u)*170,0,TAU,64,Color(LIGHT,u),3)
		for side in [-1,1]:
			c.draw_circle(Vector2(side*48,0),20,Color(GOLD,u*0.8))
	if radius>=0:
		var tint:=Color("ff392e") if debug else GOLD
		var n:=clampi(ceili(radius*0.55),64,512)
		c.draw_arc(Vector2.ZERO,maxf(1,radius),0,TAU,n,Color(tint,0.48),BAND*2)
		for j in 4:
			var r:=radius-j*12
			if r>0:c.draw_arc(Vector2.ZERO,r,0,TAU,n,Color(LIGHT,1-j*0.21),7-j)
		for j in 64:
			var v:=Vector2.from_angle(j*TAU/64)
			c.draw_line(v*radius,v*(radius+12+j%4*6),LIGHT,3)
	c.draw_set_transform(Vector2.ZERO)

func draw(c,art,time:float):
	c.draw_set_transform(Vector2.ZERO)
	var t:=Clock.sample(time)
	var h:=height(t)
	var at:=Vector2.UP*h
	var spread:=smoothstep(0,0.66,t)*(1-smoothstep(2.55,LAND,t))
	var power:=smoothstep(0.3,THROW,time)*(1-smoothstep(IMPACT,LAND,time))
	var sun:=at+Vector2.UP*85
	c.draw_rect(Rect2(-1800,-1000,3600,2000),Color("642235",power*0.32))
	for i in 12:c.draw_circle(sun,168-i*10,Color(GOLD,power*0.086))
	for i in 32:
		var v:=Vector2.from_angle(i*TAU/32+0.2*t)
		var length:float=148 if i%4==0 else 114 if i%2==0 else 92
		c.draw_colored_polygon([sun+v.rotated(-0.08)*65,sun+v*length,sun+v.rotated(0.08)*65],Color(LIGHT,power))
	for r in [59,65,71]:c.draw_arc(sun,r,0,TAU,64,Color(LIGHT,power),4)
	wings(c,at,spread,t>=0.67 and t<2.55,t-0.67)
	if time>=LAND:
		landing(c,art,time-LAND)
		return
	c.draw_set_transform(at,0,Vector2(-2,2))
	art.piece(c,Rect2(18,40,7,26),Vector2(32,73))
	c.draw_set_transform(at,0,Vector2.ONE*2)
	art.piece(c,Rect2(18,58,28,15),Vector2(32,73))
	art.piece(c,Rect2(17,65,33,8),Vector2(32,73))
	art.piece(c,Rect2(17,37,26,22),Vector2(32,73))
	art.reveal.face(c,0,false,power,art.idle)
	var raise:=smoothstep(0.56,1.5,t)
	var strike:=smoothstep(THROW-0.18,THROW,time)
	var fall:=smoothstep(THROW,IMPACT,time)
	for side in [-1,1]:
		var hand:=at+Vector2(side*(42+30*raise-24*strike),-61-58*raise+85*strike)
		var angle:float=side*lerpf(0.16,PI,smoothstep(0.86,1.66,t))
		var shaft:=Vector2.UP.rotated(angle)*155
		var tip:Vector2=(hand+shaft*0.5).lerp(Vector2(side*48,10),fall)
		if time>=THROW:
			tip=Vector2(side*48,lerpf(-88,10,fall))
			shaft=Vector2.DOWN*155
		art.spear(c,tip,shaft)
		if time>=THROW and time<IMPACT:c.draw_line(tip,tip+Vector2.UP*240,Color(LIGHT,0.55),12)
		c.draw_set_transform(hand,0,Vector2.ONE*2)
		art.piece(c,Rect2(7,39,9,7),Vector2(11,42))
	c.draw_set_transform(Vector2.ZERO)
	var age:=time-IMPACT
	if age>=0 and age<0.55:
		c.draw_rect(Rect2(-1500,-900,3000,1800),Color(LIGHT,0.45*(1-smoothstep(0,0.18,age))))
		for i in 28:
			var p:=Vector2.from_angle(i*2.4)*Ground.SCALE*(12+age*(90+i%7*46))
			p.y-=sin(age*PI/0.55)*(22+i%5*14)
			c.draw_rect(Rect2(p.round(),Vector2(6,6)),LIGHT if i%2 else GOLD)

static func wings(c,at:Vector2,spread:float,flap:bool,flap_time:float,tint:=Color(3.5,2.3,0.65)):
	var index:=floori(flap_time*15)%12 if flap else roundi(23*spread)
	var region:=Rect2(index%6*224,floori(index/6.0)*208,224,208)
	for side in [-1,1]:
		c.draw_set_transform(at+Vector2(side*16,-72),0,Vector2(side*0.86,0.86))
		c.draw_texture_rect_region(FLAP if flap else SPAN,Rect2(0,-130,224,208),region,Color(tint,spread))

func landing(c,art,age:float):
	var t:=Clock.sample(age)
	var kneel:=1-smoothstep(0.58,1.08,t)
	var sink:=roundf(22*kneel+6*(1-smoothstep(0,0.25,t)))
	var bow:=1-smoothstep(0.42,0.94,t)
	var pull:=smoothstep(0.6,0.99,t)
	var turn:=smoothstep(1.0,1.46,t)
	# One planted foot and a folded leg with the shoulder plate reused as a greave.
	c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*2)
	art.piece(c,Rect2(17,65,16,8),Vector2(32,73))
	if kneel==0:art.piece(c,Rect2(33,65,17,8),Vector2(32,73))
	var torso:=Vector2(-4*kneel,sink)
	c.draw_set_transform(torso,0,Vector2.ONE*2)
	art.piece(c,Rect2(17,37,26,31-sink/2),Vector2(32,73))
	c.draw_set_transform(torso+Vector2.DOWN*bow*9,0,Vector2.ONE*2)
	art.reveal.face(c,bow,false,0.22,art.idle)
	if kneel>0:
		c.draw_set_transform(Vector2(18,-6),0,Vector2.ONE*2)
		art.piece(c,Rect2(19,37,11,7),Vector2(25,41))
		c.draw_set_transform(Vector2(-20,-17),0,Vector2.ONE*2)
		art.piece(c,Rect2(19,37,11,7),Vector2(25,41))
	for side in [-1,1]:
		var hand:=Vector2(side*48,-34-13*smoothstep(0,0.33,t)-43*pull)
		hand=hand.lerp(Vector2(side*42,-62),turn)
		var shaft:=Vector2.DOWN.rotated(-side*(PI-0.16)*turn)
		var tip:=hand+shaft*lerpf(57,75,turn)
		if t<0.6:tip=Vector2(side*48,10)
		art.spear(c,tip,shaft*lerpf(155,104,turn))
		c.draw_set_transform(hand,0,Vector2.ONE*2)
		art.piece(c,Rect2(7,39,9,7),Vector2(11,42))
	c.draw_set_transform(Vector2.ZERO)
	if age<0.67:
		var u:=t/0.67
		c.draw_set_transform(Vector2.ZERO,0,Ground.SCALE)
		c.draw_arc(Vector2.ZERO,32+u*102,0,TAU,40,Color(LIGHT,0.55*(1-u)),4)
		c.draw_set_transform(Vector2.ZERO)
		for j in 20:
			var v:=Vector2.from_angle(j*2.4)
			var pos:=v*Ground.SCALE*(19+u*(50+j%6*14))
			pos.y-=sin(u*PI)*(12+j%5*8)
			var size:=Vector2(6+j%5,4+j%4)*(1-u*0.7)
			c.draw_rect(Rect2(pos.round(),size),Color("845352"))
			c.draw_rect(Rect2(pos.round(),Vector2(size.x,2)),Color("ffdfa3"))
