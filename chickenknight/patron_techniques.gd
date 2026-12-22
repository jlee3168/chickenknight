extends RefCounted

const B:=preload("res://patron_book.gd")
const G:=preload("res://floor_metric.gd")
const S:=G.SCALE
enum {FLASH, PARRY, RETURN, MINE, FAN, ORBIT, BLADE, HARVEST, RAM,
	STORM, HAVEN, TWIN, PLAGUE, SHATTER, METEOR, CYCLONE, FRENZY, FAULT}
const LIFE:=[0.32,0.65,1.6,6.0,0.42,2.8,0.95,0.45,0.38,
	3.1,4.0,4.0,3.6,0.5,0.82,2.4,5.0,1.1]
var active:={}
var b
var p

func setup(system):
	b=system
	p=b.p

func cast(i:int,k:int,aim:Vector2):
	var id:=i+9*(k-1)
	var dir:Vector2=(aim/S).normalized()
	if dir.is_zero_approx():dir=Vector2.RIGHT
	var origin:Vector2=p.position
	var power:float=b.slot(k)*p.moves.technique_scale(k)
	var a:={"origin":origin,"at":origin,"dir":dir,"power":power,"age":0.0,"next":0.0}
	active[id]=a
	b.flare(origin,i,22)
	match id:
		FLASH, RAM:
			# Test the whole route so a blink cannot cross a map barrier.
			for j in (40 if id==FLASH else 22):
				var goal:Vector2=p.position+dir*S*4
				if p._bounded(goal).distance_to(goal)>0.01:break
				p.position=goal
			p._displace(Vector2.ZERO)
			a.at=p.position
			if id==FLASH:
				b.technique_zone(origin,84,i,0.9*power,"blink")
				b.technique_zone(a.at,92,i,1.3*power,"blink")
			else:
				b.technique_zone(a.at,98,i,1.7*power,"ram")
				b.protect(4*power)
		RETURN:
			b.decoy=origin
			b.timers.decoy=b.now+LIFE[id]
		FAN:
			for side in [-1,0,1]:
				var ray:=dir.rotated(side*0.44)
				for n in 4:b.technique_zone(origin+ray*S*(43+n*43),29,i,0.48*power,"spike",n*0.07)
		HARVEST:b.technique_zone(origin,180,i,power,"harvest")
		STORM, PLAGUE, METEOR, CYCLONE:
			var target=p.axes.nearest(origin,330)
			if target:a.at=target.global_position
			elif id!=STORM:a.at=origin+dir*S*110
			if id==METEOR:b.technique_zone(a.at,125,i,5.0*power,"blast",0.76)
		SHATTER:b.technique_zone(origin,245,i,power,"shatter")
		FRENZY:
			p.sacrifice(p.health*0.08)
		FAULT:
			for n in 6:
				b.technique_zone(origin+dir*S*(48+n*48),46+n*4,i,(0.9+n*0.32)*power,"fault",n*0.14)

func parry() -> bool:
	if not active.has(PARRY):return false
	var power:float=active[PARRY].power
	active.erase(PARRY)
	b.technique_zone(p.position,155,B.SUN,3.2*power,"axe")
	b.protect(5*power)
	return true

func on_basic():
	if active.has(TWIN):
		var a:Dictionary=active[TWIN]
		b.technique_zone(a.at,100,B.SHADE,0.85*a.power,"echo",0.12)

func step(dt:float):
	if active.is_empty():return
	for id in active.keys():
		var a:Dictionary=active[id]
		a.age+=dt
		var t:float=minf(1,a.age/LIFE[id])
		if id==BLADE:
			if t<0.5:a.at=a.origin+a.dir*S*235*sin(PI*t)
			else:a.at=G.advance(a.at,p.position,dt*680)
		elif id==STORM:
			if a.age>=a.next:
				var enemy=p.axes.nearest(a.at,430)
				if enemy:a.goal=enemy.global_position
			a.at=G.advance(a.at,a.get("goal",p.position),dt*170)
		elif id==PLAGUE:
			a.at=G.advance(a.at,p.position,dt*70)
		if a.age>=a.next:
			a.next+=pulse(id,a,t)
		if t>=1:
			active.erase(id)
			if id==RETURN:
				b.technique_zone(p.position,108,B.SHADE,2.4*a.power,"echo")
				p._displace(a.origin-p.position)
				b.flare(p.position,B.SHADE,46)

func pulse(id:int,a:Dictionary,t:float) -> float:
	var m:float=a.power
	match id:
		MINE:
			if a.age>0.25 and (t>=0.96 or nearby(a.at,70)):
				b.technique_zone(a.at,130,B.ROT,1.8*m,"blast")
				b.technique_zone(a.at,105,B.ROT,0.35*m,"cloud",0,2)
				active.erase(id)
			return 0.1
		ORBIT:
			for j in 3:b.technique_zone(spark(a,j),29,B.FIRE,0.38*m,"ember")
			return 0.15
		BLADE:
			b.technique_zone(a.at,38,B.WIND,0.57*m,"blade")
			return 0.065
		STORM:
			b.technique_zone(a.at,134,B.STORM,0.95*m,"bolt")
			return 0.38
		HAVEN:
			if a.age<LIFE[id] and G.distance(p.position,a.at)<=105:p._restore_hp(p.max_health*0.015*m)
			b.technique_zone(a.at,105,B.SUN,0.38*m)
			return 0.5
		PLAGUE:
			b.technique_zone(a.at,48+t*125,B.ROT,0.34*m,"plague")
			return 0.4
		CYCLONE:
			b.technique_zone(a.at,155,B.WIND,0.35*m,"pull")
			return 0.2
	return 99

func nearby(at:Vector2,r:float) -> bool:
	var e=p.axes.nearest(at,G.distance(at,p.position)+r)
	return e!=null and G.distance(e.global_position,at)<=r

func spark(a:Dictionary,j:int) -> Vector2:
	return p.position+Vector2.from_angle(a.age*4.5+j*TAU/3)*S*76

# Resolve the conditional parts once per enemy, using the same hit filtering as boons.
func contact(kind:String,e,at:Vector2) -> float:
	match kind:
		"ember":b.status(e,B.FIRE)
		"plague":b.status(e,B.ROT)
		"ram","pull":
			if "hp" in e:
				var dest:Vector2=at if kind=="pull" else e.position+(e.position-at).normalized()*90
				e.position=b.c.constrain(G.advance(e.position,dest,18 if kind=="pull" else 90))
				b.c.waves.indexed_count=-1
		"fault":
			var s:Dictionary=b.state(e)
			s.fracture=b.now+3
			s.expiry=b.now+5
		"harvest":
			var s:Dictionary=b.state(e)
			var stacks:int=s.bleed
			s.bleed=0
			if stacks>0:p._restore_hp(p.max_health*0.0025*stacks)
			return 1.0+stacks*0.85
		"shatter":
			var s:Dictionary=b.state(e)
			var stacks:int=s.ice if s.chill>b.now else 0
			b.status(e,B.ICE)
			s.freeze=maxf(s.freeze,b.now+1.6)
			return 1.4+stacks*0.8
	return 1.0

# Draw a swept edge from two arcs, with a bright tip and a transparent tail.
func crescent(at:Vector2,r:float,angle:float,arc:float,w:float,col:Color):
	var edge:=PackedVector2Array()
	for j in 13:
		var d:=Vector2.from_angle(angle-arc*j/12.0)
		edge.append(at+d*r)
	for j in range(11,0,-1):
		var d:=Vector2.from_angle(angle-arc*j/12.0)
		edge.append(at+d*(r-w*sin(PI*j/12.0)))
	b.draw_colored_polygon(edge,col)
	b.draw_arc(at,r,minf(angle,angle-arc*0.6),maxf(angle,angle-arc*0.6),10,Color("fff8dd",col.a),1.4)

func gem(at:Vector2,axis:Vector2,size:float,col:Color):
	var d:=axis*size
	var n:=d.orthogonal()*0.38
	b.draw_colored_polygon([at-d,at+n,at+d,at-n],col)
	b.draw_colored_polygon([at-d,at+n,at+d],Color("fff9e8",col.a*0.7))

func paint():
	for id in active:
		var a:Dictionary=active[id]
		var age:float=a.age
		var t:float=clampf(age/LIFE[id],0,1)
		var fade:=minf(1,(LIFE[id]-age)*7)
		var col:=Color(B.tint(id%9),fade)
		var core:=col.lerp(Color(1,1,0.93,fade),0.78)
		var at:Vector2=a.at
		if id in [PARRY,ORBIT,FRENZY]:at=p.position
		var dir:Vector2=a.dir
		var spin:=age*TAU
		b.draw_set_transform(at,0,S)
		match id:
			FLASH:
				var gap:Vector2=(a.origin-at)/S
				for j in 4:
					var v:=gap*((j+1)/4.0)
					var opacity:=pow(1-t,2)*(1.0-j*0.18)
					gem(v+Vector2.UP*16,dir,18,Color(col,opacity))
					for side in [-1,1]:
						var side_v:=dir.orthogonal()*float(side)
						var base:=v+side_v*(8+17*t)
						b.draw_line(base-dir*9,base+dir*4,Color(core,opacity),1.5)
				crescent(Vector2.UP*8,24+t*21,dir.angle()+0.9,1.8,7,col)
			RAM:
				var side:=dir.orthogonal()
				var v:=dir*(24-14*t)
				b.draw_arc(v,36+55*t,dir.angle()-1.1,dir.angle()+1.1,24,Color(col,1-t),4)
				b.draw_colored_polygon([v+side*24,v+side*17+dir*11,v+dir*19,v-side*17+dir*11,v-side*24,v-dir*5],col)
				gem(v+dir*7,dir,10,core)
			PARRY:
				var r:=42.0-19*sin(minf(1,age*7)*PI)
				for sign_x in [-1,1]:
					var angle:float=PI*0.5+sign_x*(1.55+t*0.8)
					crescent(Vector2.UP*12,r,angle,sign_x*2.35,7,col)
					gem(Vector2.UP*12+Vector2.from_angle(angle)*r,Vector2.UP,10,core)
				b.draw_arc(Vector2.ZERO,38,-PI/2,TAU*(1-t)-PI/2,40,core,1)
			FRENZY:
				var beat:=pow(maxf(0,sin(spin*1.8)),3)
				for j in 7:
					var d:=Vector2.from_angle(j*TAU/7+t*TAU)
					gem(d*(31+beat*6),d,8+4*beat,col)
				b.draw_arc(Vector2.ZERO,46,-PI/2,TAU*(1-t)-PI/2,44,col,1.5)
			RETURN,TWIN:
				var phase:=age*5
				b.draw_arc(Vector2.ZERO,28,0,TAU*(1-t),36,col,2)
				if id==TWIN:
					for j in 2:crescent(Vector2.ZERO,34,phase+PI*j,1.6,4,col)
				else:
					for j in 4:
						var d:=Vector2.from_angle(j*PI/2-phase)
						gem(d*(32-9*t),d,6,col)
				b.draw_set_transform(at,0)
				var tex:Texture2D=p.get_node("Standing").texture
				var top:Vector2=-tex.get_size()/2+Vector2.UP*(2+roundf(2*sin(phase)))
				b.draw_texture(tex,top,Color(col,0.76*fade))
				for j in 5:
					var offset:=fposmod(phase*0.25+j*0.2,1)
					b.draw_rect(Rect2(sin(j*81+age)*13,-38*offset,2,4),Color(core,fade*(1-offset)))
			MINE:
				var armed:=smoothstep(0,0.25,age)
				b.draw_arc(Vector2.ZERO,70,0,TAU*(1-t),40,Color(col,0.38*fade),1)
				for j in 6:
					var d:=Vector2.from_angle(j*TAU/6+t*4)
					gem(d*(7+7*armed),d,12,col)
				b.draw_circle(Vector2.ZERO,9,Color("152921",fade))
				b.draw_circle(Vector2.ZERO,5+2*sin(age*10),core)
			FAN:
				for j in [-1,0,1]:
					var d:=dir.rotated(j*0.44)
					for n in 4:
						var local:=clampf((age-0.07*n)/0.2,0,1)
						if local<=0.005 or local>=0.995:continue
						var base:=d*(43+n*43)
						var tip:=base+Vector2.UP*27*sin(local*PI)+d*16
						gem(tip,(d+Vector2.UP*1.6).normalized(),20*sin(local*PI),col)
						b.draw_line(base,tip,Color(core,1-local),2)
			ORBIT:
				for j in 3:
					var v:Vector2=(spark(a,j)-at)/S
					crescent(Vector2.ZERO,78,v.angle(),0.95,6,col)
					for q in 4:
						var pt:=v.rotated(-0.095*q)+Vector2.UP*(13+q*3+sin(spin*3+j+q)*4)
						b.draw_circle(pt,8-q*1.6,col if q else core)
			BLADE:
				b.draw_circle(Vector2.ZERO,16,Color("15222a",fade))
				for j in 3:
					crescent(Vector2.ZERO,32,j*TAU/3+t*24,1.95,11,col)
				gem(Vector2.ZERO,Vector2.from_angle(spin),10,core)
			HARVEST:
				for j in 6:
					var a0:=j*TAU/6+1.9*t
					var r:=20+160*pow(1-t,1.6)
					crescent(Vector2.ZERO,r,a0,0.91,7,col)
					gem(Vector2.from_angle(a0)*r,Vector2.from_angle(a0+0.8),10,col)
			SHATTER:
				var r:=245.0*(1-pow(1-t,3))
				b.draw_arc(Vector2.ZERO,r,0,TAU,52,Color(core,1-t),2)
				for j in 18:
					var d:=Vector2.from_angle(j*TAU/18)
					var base:=d*r*(0.86+0.14*sin(j*18.0))
					b.draw_line(base-d*30,base,Color(col,0.4*fade),2)
					gem(base+Vector2.UP*(sin(PI*t)*24),d,11+7*t,col)
			STORM:
				var pulse:=fmod(age,0.38)/0.38
				for j in 5:
					var v:=Vector2(j*11-22,-92+sin(spin+j)*6)
					b.draw_circle(v,14,col)
					b.draw_circle(v+Vector2.UP*5,13,Color("392535",fade))
				if pulse<0.48:
					b.draw_polyline([Vector2(4,-84),Vector2(-10,-50),Vector2(6,-53),Vector2(0,-10)],Color(core,fade*(1-pulse*2)),2)
				b.draw_arc(Vector2.ZERO,13+32*pulse,0,TAU,22,Color(col,fade*(1-pulse)),2)
			HAVEN:
				b.draw_circle(Vector2.ZERO,105,Color(col,0.08*fade))
				b.draw_arc(Vector2.ZERO,105,0,TAU*(1-t),60,col,2)
				for j in 6:
					var d:=Vector2.from_angle(j*TAU/6+t)
					var v:=d*83+Vector2.UP*(sin(2*spin)*7)
					b.draw_line(v-Vector2.UP*9,v+Vector2.UP*9,core,2)
					b.draw_line(v-Vector2.RIGHT*6,v+Vector2.RIGHT*6,core,2)
					b.draw_arc(Vector2.ZERO,95,d.angle()-0.4,d.angle()+0.4,10,col,1)
			PLAGUE:
				var r:=48+t*125
				b.draw_circle(Vector2.ZERO,r,Color(col,0.085*fade))
				for j in 13:
					var f:=fposmod(age*1.25+j*0.39,1)
					var base:=Vector2.from_angle(j*2.4+t)*r*(0.4+0.5*absf(sin(j*6.7)))
					var pos:=base+Vector2.UP*f*44
					b.draw_arc(pos,4+6*f,0,TAU,12,Color(col,fade*(1-f)),2)
					b.draw_circle(pos+Vector2(-2,-3),1.6,Color(core,fade*(1-f)))
			CYCLONE:
				for j in 6:
					var u:=fposmod(t*4+j/6.0,1)
					crescent(Vector2.UP*44*u,155-129*u,spin*1.3+j,2.7,6,Color(col,fade*(1-u*0.75)))
			METEOR:
				var fall:=minf(1,age/0.76)
				b.draw_arc(Vector2.ZERO,125,0,TAU,48,Color(col,fade*0.65),2)
				for j in 4:
					var angle:=j*PI/2+t*1.6
					b.draw_arc(Vector2.ZERO,124-110*fall,angle,angle+1,13,core,2)
				var v:=Vector2(62,-337)*(1-fall*fall)
				for j in 5:
					var tail:=v+Vector2(j*9-19,0)
					b.draw_colored_polygon([tail-Vector2.RIGHT*7,tail+Vector2(19,-74+30*sin(36*age+j)),tail+Vector2.RIGHT*7],col)
				b.draw_circle(v,24,col)
				b.draw_circle(v,18,core)
				gem(v,Vector2.UP,17,Color("c35321",fade))
			FAULT:
				for j in 6:
					var h:=sin(PI*clampf((age-j*0.14)/0.4,0,1))
					if h<0.001:continue
					var v:=dir*(48+j*48)
					var tip:=v+Vector2(-5,-(62+j*9)*h)
					b.draw_colored_polygon([v-Vector2.RIGHT*18,tip,v+Vector2.RIGHT*18],col)
					b.draw_colored_polygon([v,tip,v+Vector2.RIGHT*18],Color("644435",fade))
					b.draw_line(v-Vector2.RIGHT*18,tip,core,2)
					for side in [-1,1]:gem(v+Vector2(24*side,-31*h),Vector2.UP,6,col)
		b.draw_set_transform(Vector2.ZERO)
