extends Node2D
const M:=preload("res://descent_mutations.gd")
const G:=preload("res://floor_metric.gd")
const S:=G.SCALE
const UP:=Vector2(0,-9)
@onready var p=get_parent()
var slots:=[-1,-1,-1,-1,-1]
var cuts:=[]
var sparks:=[]
var sequence:=[]
var last:=-1
var heavy:=false
var wind:=0.0
var spin:=0.0
var needle:=0
var delay:=0.0
var timed:=false
var carry:=-1.0
var away:=false
var weapon:=Vector2.ZERO
var arc_time:=0.0
var arc_from:=Vector2.ZERO
var arc_to:=Vector2.ZERO
var arc_power:=0.0

var pivot:=Vector2.ZERO
var goal:=Vector2.ZERO
var reversed:=false
var turn:=1.0
var retrace:=0.0
var back:=Vector2.ZERO

var hook_time:=0.0
var hook_tip:=Vector2.ZERO

var airborne:=false
var blades:=[]
var echo_time:=0.0
var echo_at:=Vector2.ZERO
var echo_frame:=0

func configure(ids:Array):
	slots.fill(-1)
	for id in ids:slots[M.slot(id)]=id
	heavy=false
	reset()

func reset():
	cuts.clear()
	blades.clear()
	echo_time=0
	contacts.clear()
	marked.clear()
	route.clear()
	needle=0
	timed=false
	sparks.clear()
	sequence.clear()
	last=-1
	wind=0
	spin=0
	delay=0
	carry=-1
	away=false
	arc_time=0

	retrace=0
	hook_time=0
	restore_pose()
	queue_redraw()

func restore_pose():
	if airborne:
		var sprite=p.get_node("Dash")
		sprite.rotation=0
		sprite.position=pivot_pose
		sprite.hide()
		airborne=false

var pivot_pose:=Vector2.ZERO
func lift(t:float,flip:bool):
	var sprite=p.get_node("Dash")
	if not airborne:
		pivot_pose=sprite.position
		airborne=true
	sprite.show()
	p.get_node("Standing").hide()
	p.get_node("Runner").hide()
	sprite.position=pivot_pose+Vector2.UP*roundf(40*sin(PI*t))
	sprite.rotation=TAU*t*(1 if p.facing_right else -1) if flip else 0.0

func shape()->int:
	if away:return M.RECALL
	if slots[4]==M.SWITCH:return M.COMPASS if heavy else M.NEEDLE
	if slots[4]==M.UNSHEATHED:
		if last==1:return M.NEEDLE
		if last==2:return M.COMPASS
		if last==3:return M.WHIRL
	return slots[0]

func register(k:int):
	if k!=0:last=k
	if slots[4]!=M.DANCE or k==3:return
	if sequence.size()==3:
		sequence.clear()
		for j in 3:
			cut(disc(p.position+UP,70+j*24),p.damage*0.85,k,0.06+j*0.09)
	elif k in sequence:sequence.clear()
	sequence.append(k)

func disc(center:Vector2,r:float)->PackedVector2Array:
	var a:=PackedVector2Array()
	for j in 28:a.append(center+Vector2.from_angle(TAU*j/28)*S*r)
	return a

func lane(at:Vector2,end:Vector2,width:float)->PackedVector2Array:
	if at.distance_squared_to(end)<0.0001:return disc(at,width)
	var n:=((end-at)/S).normalized().orthogonal()*S*width
	return PackedVector2Array([at-n,end-n,end+n,at+n])

func cone(center:Vector2,dir:Vector2,r:float,angle:float,inner:=0.0)->PackedVector2Array:
	var a:=PackedVector2Array()
	for i in 25:a.append(center+dir.rotated(angle*(i/24.0-0.5))*S*r)
	if inner>0:
		for i in range(24,-1,-1):a.append(center+dir.rotated(angle*(i/24.0-0.5))*S*inner)
	else:a.append(center)
	return a

func cut(poly:PackedVector2Array,dmg:float,k:int,wait:=0.0,seen:={},follow:=false):
	var mark={"poly":poly,"dmg":dmg,"k":k,"wait":wait,"seen":seen,"crit":p.critical,"offset":p.position if follow else null}
	cuts.append(mark)

func resolve(a:Dictionary):
	var poly:PackedVector2Array=a.poly
	if a.offset!=null:poly=Transform2D(0,(p.position-a.offset)*a.get("return_weight",1.0))*poly
	var prev:bool=p.critical
	p.critical=a.crit
	p._attack_override=a.dmg
	p.patrons.stance=a.k
	var c=p.battlefield()
	if a.has("marked"):
		for enemy in a.marked:
			if not is_instance_valid(enemy) or not c.waves.active:continue
			var index:int=c.waves.mobs.find(enemy)
			if index>=0:
				c.waves._hit_mob(index,a.dmg,1,false)
				sparks.append([disc(enemy.position+UP,17),0.16,Color("92f7ff")])
	elif c.waves.active:
		var contacts:={}
		c.waves.slash(poly,0.0,a.seen,contacts)
		a.seen.merge(contacts)
	elif a.seen.is_empty() and p._hit_sector(poly):a.seen.boss=true
	p._attack_override=-1
	p.critical=prev
	p.patrons.stance=0
	var patron:int=p.patrons.slots[a.k]
	var ink:Color=p.patrons.B.tint(patron) if patron>=0 else Color(M.COLORS[a.k])
	sparks.append([poly,0.16,ink])

func tick(dt:float):
	if not p.patrons or not p.patrons.c.descent.enabled or p.patrons.c.descent.mutations.is_empty():return
	echo_time=maxf(0,echo_time-dt)
	for i in range(blades.size()-1,-1,-1):
		blades[i].age+=dt
		if blades[i].age>blades[i].life:blades.remove_at(i)
	if shape()==M.WHIRL and p.attack_held:
		spin=minf(1,spin+dt*0.7)
	else:spin=0
	retrace=maxf(0,retrace-dt)
	hook_time=maxf(0,hook_time-dt)
	for i in range(sparks.size()-1,-1,-1):
		sparks[i][1]-=dt
		if sparks[i][1]<=0:sparks.remove_at(i)
	var pending:=cuts
	cuts=[]
	for a in pending:
		a.wait-=dt
		if a.wait<=0 and not p.battlefield().cleared and p.is_physics_processing():resolve(a)
		elif a.wait>0:cuts.append(a)
	queue_redraw()

func attack(aim:Vector2,charge:float)->bool:
	var k:=0 if charge<0 else 2
	var id:int=shape() if k==0 else slots[2]
	if k==2 and slots[4]==M.RECALL:id=M.RECALL
	register(k)
	if k==2 and slots[4]==M.SWITCH:heavy=not heavy
	if id<0:return false
	var dir:=(aim/S).normalized()
	if dir.is_zero_approx():dir=Vector2.RIGHT
	var center:Vector2=p.position+UP
	var r:float=p.SLASH_RADIUS*p.reach*p.moves.charge_size(charge)
	var dmg:float=p.slash_damage()*p.moves.charge_power(charge)
	if k==2 and p.patrons.slots[2]==7:dmg*=1+p.patrons.slot(2)
	var rate:=1.0
	var first:=cuts.size()
	match id:
		M.COMPASS:
			var great:bool=slots[4]==M.SWITCH
			cut(cone(center,dir,r*(1.85 if great else 1.4),PI),dmg*(1.6 if great else 1.18),0)
			if great:rate=1.4
		M.SCISSORS:
			for side in [-1,1]:
				var seen:={}
				for j in 4:
					cut(lane(center,center+dir.rotated(side*(3-j)*0.28)*S*r*1.45,12),dmg*0.68,0,j*0.035,seen)
		M.CHAIN:
			blades.append({"age":0.0,"life":0.39,"start":center,"end":center+dir*S*r*2.25,"radius":r*0.28,"chain":true})
			for i in 2:
				var seen:={}
				for j in 6:
					var n:=j if i==0 else 5-j
					cut(disc(center+dir*S*r*(0.25+0.4*n),r*0.35),dmg*0.72,0,(i*6+j)*0.033,seen)
		M.WHIRL:
			r*=0.83+spin*0.95
			var seen:={}
			for j in 8:cut(cone(center,dir.rotated(j*PI/4),r,PI/3),dmg*0.49,0,j*p.attack_interval()*0.045,seen,true)
			rate=0.4
		M.NEEDLE:
			cut(lane(center,center+dir.rotated((needle%3-1)*0.29)*S*r*1.7,10),dmg*0.72,0)
			needle+=1
			rate=0.5
		M.CLEAVER:
			cut(lane(center,center+dir*S*r,15),dmg,0,0.1)
			cut(cone(center+dir*S*r*0.45,dir,r*1.5,1.85),dmg*1.2,0,0.19)
			rate=1.42
		M.SPLIT:
			var seen:={}
			for side in [-1,1]:cut(cone(center,dir.rotated(side*PI/2),r*1.85,PI,r*0.95),dmg*1.5,0,0,seen)
		M.LEAP:cut(disc(center,r*1.3),dmg,2)
		M.DRAW:
			var mid:=center+dir*S*r*0.62
			var edge:=dir.orthogonal()*S*r*2.5
			cut(lane(mid-edge,mid+edge,r*0.54),dmg,2)
		M.PENDULUM:cut(cone(center,dir,r*1.55,PI*1.45),dmg,2)
		M.WHEEL:
			var end:Vector2=p._bounded(p.position+dir*S*r*1.7)+UP
			blades.append({"age":0.0,"life":2.5,"start":center,"end":end,"radius":r*0.54,"chain":false})
			for j in 6:cut(disc(center.lerp(end,(j+1)/6.0),32),dmg*0.18,2,j*0.04)
			for j in 10:cut(disc(end,r*0.62),dmg*0.29,2,0.24+j*0.2)
			reel(end,dmg,2.24)
		M.CROSS:
			for side in [-1,1]:
				var edge:=dir.rotated(side*PI/4)*S*r*1.65
				cut(lane(center-edge,center+edge,19),dmg*0.8,2,0.045*(1+side))
		M.OVER:
			cut(disc(center,r),dmg,2)
			if timed:
				for i in 2:cut(disc(center,r*(1.35+i*0.4)),dmg*0.75,2,0.12*(i+1))
			timed=false
		M.MAIDEN:
			var seen:={}
			for j in 9:
				var radial:=Vector2.from_angle(j*TAU/9)*S*r*1.75
				for i in 5:cut(lane(center+radial*(5-i)/5,center+radial*(4-i)/5,15),dmg*1.45,2,i*0.065,seen)
		M.RECALL:
			if k==0:
				cut(cone(center,dir,36,1.8),dmg*0.6,0)
				rate=0.39
			else:
				away=true
				weapon=p._bounded(p.position+dir*S*r*2.3)
				cut(lane(center,weapon+UP,17),dmg,2)
	if cuts.size()>first:
		p.relic.on_attack(cuts[first].poly.duplicate(),dmg)
		if p.echo_ready:
			p.echo_ready=false
			p.ghost.queue_redraw()
			echo_at=center
			echo_time=p.ECHO_DELAY+0.24
			echo_frame=8 if p.facing_right else 0
			# Preserve shared hit lists within each echo, independent of the first swing.
			var repeat=cuts.slice(first).duplicate(true)
			var groups:=[]
			var copies:=[]
			for j in repeat.size():
				var original=cuts[first+j].seen
				var group:=0
				while group<groups.size() and not is_same(groups[group],original):group+=1
				if group==groups.size():
					groups.append(original)
					copies.append({})
				repeat[j].seen=copies[group]
				repeat[j].wait+=p.ECHO_DELAY
				repeat[j].offset=null
			cuts.append_array(repeat)
	p.cooldown_duration*=rate
	p.cooldown=p.cooldown_duration
	p.slash_left=0
	p.get_node("Slash").queue_redraw()
	return true

func reel(end:Vector2,dmg:float,wait:float):
	var seen:={}
	for i in 8:
		var t:=(i+1)/8.0
		cut(disc(end.lerp(p.position+UP,t),31),dmg*0.68,2,wait+i*0.034,seen,true)
		cuts.back().return_weight=t

func charging(dt:float):
	if slots[4]==M.RECALL:return
	var dir:Vector2=(p.last_direction/S).normalized()
	if slots[2]==M.PENDULUM:
		delay-=dt
		if delay<=0:
			delay=0.34
			turn=-turn
			for i in 6:
				cut(lane(p.position+UP,p.position+UP+dir.rotated(turn*(i-2.5)*0.46)*S*80,13),p.damage*0.12,2,i*0.05,{},true)
	if slots[2]==M.OVER and p.moves.power>=1:wind+=dt

func window()->float:return maxf(0.035,0.16-wind*0.046)
func perfect()->bool:return wind>0 and absf(fmod(wind,0.68)-0.34)<window()

func release(power:float):
	timed=perfect()
	if slots[2]==M.LEAP and slots[4]!=M.RECALL:
		arc_time=0.32
		arc_power=power
		arc_from=p.position
		arc_to=p._bounded(p.position+(p.last_direction/S).normalized()*S*(50+145*power))
	else:p._slash(p.last_direction,power)

func leap(dt:float):
	arc_time=maxf(0,arc_time-dt)
	var t:=1-arc_time/0.32
	p.position=arc_from.lerp(arc_to,t)
	lift(t,false)
	if arc_time==0:
		restore_pose()
		p._slash(p.last_direction,arc_power)
		p.move(Vector2.ZERO,dt)

func first_enemy(dir:Vector2,length:float):
	var c=p.battlefield()
	var pool:Array=[]
	if c.waves.active:
		pool.append_array(c.waves.mobs)
		pool.append_array(c.waves.soldiers)
	else:
		var e=p.axes.nearest(p.position,length+35)
		if e:pool.append(e)
	var closest=null
	var best:=length+1
	for e in pool:
		if not p.axes.can_track(e,length+35):continue
		var delta:Vector2=(e.position-p.position)/S
		var along:=delta.dot(dir)
		if along<0 or along>=best or absf(delta.cross(dir))>(23 if "hp" in e else 38):continue
		if c.descent.visible and not c.descent.layout.clear_line(p.position,e.position):continue
		best=along
		closest=e
	return closest

func dash_start():
	register(3)
	reversed=false
	var dir:Vector2=(p.dash_direction/S).normalized()
	var length:float=p.dash_distance*(1+0.4*p.patrons.power(6,3))
	goal=p.position+dir*S*length
	pivot=p.position
	match slots[3]:
		M.ANCHOR,M.EXCHANGE:
			var e=first_enemy(dir,length)
			if e:
				if slots[3]==M.EXCHANGE and "hp" in e:
					goal=e.position
					e.position=p.position
				else:goal=e.position+dir*S*48
		M.SLIP:
			var e=p.axes.nearest(p.position,200)
			if e:
				pivot=e.position
				turn=signf(((p.position-pivot)/S).cross(dir))
				if turn==0:turn=1
		M.VAULT:
			var d=p.battlefield().descent
			if d.visible:
				while length>0 and not d.layout.fits(d.layout.inverse*goal):
					length=maxf(0,length-4)
					goal=p.position+dir*S*length
			else:goal=p._bounded(goal)

func dash_step(t:float,travel:float):
	var at:Vector2=p.dash_origin.lerp(goal,travel)
	match slots[3]:
		M.FEINT:
			if not reversed and t>0.1 and Input.is_action_just_pressed("dodge"):
				p.dash_direction*=-1
				p.last_direction=p.dash_direction
				p._face(p.dash_direction)
				reversed=true
				goal=p.position-(goal-p.dash_origin)*0.85
				pivot=p.position
				turn=travel
			if reversed:at=pivot.lerp(goal,(travel-turn)/maxf(0.001,1-turn))
		M.VAULT:
			lift(t,true)
			p.position=at
			if p.dash_left<=0:restore_pose()
			return
		M.SLIP:
			if not pivot.is_equal_approx(p.dash_origin):
				var v:Vector2=(p.dash_origin-pivot)/S
				at=pivot+v.rotated(turn*travel*minf(PI,G.distance(goal,p.dash_origin)/maxf(25,v.length())))*S
				p._face(pivot-at)
				p.last_direction=(pivot-at).normalized()
		M.BRAKE:
			if not Input.is_action_pressed("dodge") and t<1:
				p.dash_left=0
				cut(disc(at+UP,45*p.reach),p.damage*0.85,3)
	p.position=p._bounded(at)

var route:=[]

var origin:=Vector2.ZERO
var bounced:=0
var returning:=false
var marked:=[]
var contacts:={}
var arrived:=false
func begin_pierce(m,reverse:bool):
	register(1)
	route.clear()
	marked.clear()
	contacts.clear()
	bounced=0
	returning=reverse
	arrived=false
	origin=p.position

	retrace=0
	var dir:Vector2=m.axis
	if away:route.append(weapon)
	elif reverse:route.append(back)
	elif slots[1]==M.ZIG:
		var at:=origin
		for angle in [0.65,-0.88,0.65]:
			at+=dir.rotated(angle)*S*88
			route.append(at)
	elif slots[1]==M.GRAPPLE:
		var e=first_enemy(dir,275)
		hook_tip=e.position if e else p._bounded(origin+dir*S*275)
		hook_time=0.11
		route.append(hook_tip)
	else:route.append(origin+dir*S*m.DISTANCE)
	next_leg(m)

func next_leg(m):
	m.struck.clear()

	m.axis=((route.front()-p.position)/S).normalized()
	p._face(m.axis*S)
	var duration:=maxf(0.04,G.distance(p.position,route.front())/950.0)
	m.lunge_left=duration+m.RECOVERY

func advance_pierce(m,dt:float):
	if hook_time>0:return
	m.queue_redraw()
	var prev:float=m.lunge_left
	m.lunge_left=maxf(0,prev-dt)
	p.get_node("Runner").frame=(8 if p.facing_right else 0)+3
	if arrived:
		m.lane.clear()
		if m.lunge_left<=0:p.move(Vector2.ZERO,dt)
		return
	var from:Vector2=p.position
	var to:Vector2=G.advance(from,route.front(),dt*950)
	var wall:=false
	for j in maxi(1,ceili(G.distance(from,to)/4)):
		var at:=G.advance(p.position,to,4)
		if p._bounded(at).distance_to(at)>0.02:
			wall=true
			break
		p.position=at
	var strip:=lane(from+UP,p.position+UP+m.axis*S*22,12*p.reach)
	if not m.axis.is_zero_approx():
		m.lane=strip.duplicate()
		if slots[1]==M.PASSING:
			var w=p.battlefield().waves
			if w.active:
				for mob in w.mobs:
					if not contacts.has(mob) and not p.relic.allies.has(mob) and mob.overlaps(strip):
						contacts[mob]=true
			marked.append(strip)
		else:
			var a={"poly":strip,"dmg":m.damage,"crit":p.critical,"seen":m.struck,"k":1,"offset":null}
			resolve(a)
			contacts.merge(m.struck)
			if p.relic.on(p.H.MIRROR):
				var copy:=Transform2D(0,p.relic.double_at-p.position)*strip
				p.orbit._strike(Vector2.ZERO,0,m.damage*0.6/p.damage,-1,m.reflected,copy)
	if slots[1]==M.SKEWER:
		for e in contacts:
			if typeof(e)==TYPE_OBJECT and is_instance_valid(e) and "hp" in e and e.hp>0:e.position=p._bounded(p.position+m.axis*S*17)
	var drill:bool=slots[1]==M.DRILL and not contacts.is_empty()
	if not wall and not drill and G.distance(p.position,route.front())>0.01 and m.lunge_left>m.RECOVERY:return
	route.pop_front()
	if wall and slots[1]==M.BOUNCE and bounced<3:
		var e=p.axes.nearest(p.position,320)
		if e:
			bounced+=1
			p.patrons.travel(m.start,p.position,1,m.struck)
			m.start=p.position
			route.append(p.position+((e.position-p.position)/S).normalized()*S*165)
	elif wall:route.clear()
	if not route.is_empty():
		next_leg(m)
		return
	arrived=true
	m.lunge_left=m.RECOVERY
	if slots[1]==M.PASSING:
		if p.battlefield().waves.active:
			cut(lane(origin+UP,p.position+UP+m.axis*S*22,12*p.reach),m.damage*1.3,1,0.08)
			cuts.back().marked=contacts.keys()
		else:
			for poly in marked:cut(poly,m.damage*1.3,1,0.08,contacts)
	if drill:
		for i in 4:cut(disc(p.position+UP+m.axis*S*19,36),m.damage*0.32,1,i*0.062)
		m.lunge_left+=0.22
	if slots[1]==M.SKEWER:
		for e in contacts:
			if typeof(e)==TYPE_OBJECT and is_instance_valid(e) and "hp" in e and e.hp>0:
				e.recoil=m.axis*S*85
				e.hurt=0.18
	if slots[1]==M.RETURN and not returning:
		back=origin
		retrace=1
	p.patrons.travel(m.start,p.position,1,contacts)
	p._displace(Vector2.ZERO)
	finish_carry()

func finish_carry():
	if carry>=0:
		var power:=carry
		carry=-1
		release(power)

func _draw():
	if echo_time>0 and echo_time<=0.24:
		var at:Vector2=echo_at-p.position
		draw_texture_rect_region(p.get_node("Runner").texture,Rect2(at-Vector2(32,40),Vector2(64,64)),Rect2((echo_frame+int(echo_time*28))*64,0,64,64),Color(0.45,0.9,1,echo_time*3))
	for blade in blades:
		var fraction:float=blade.age/blade.life
		var tip:Vector2=blade.start.lerp(blade.end,minf(1,blade.age/0.24))
		if blade.chain:
			tip=blade.start.lerp(blade.end,1-absf(2*fraction-1))
			draw_dashed_line(UP,tip-p.position,Color("fbb66d"),2,5)
		elif blade.age>2.24:tip=blade.end.lerp(p.position+UP,(blade.age-2.24)/0.26)
		draw_set_transform(tip-p.position,0,S)
		var r:float=blade.radius
		draw_circle(Vector2.ZERO,r,Color("251a32ab"))
		draw_arc(Vector2.ZERO,r,0,TAU,24,Color("fff5b7"),2)
		for j in 8:
			var v:=Vector2.from_angle(blade.age*12+j*TAU/8)
			draw_line(v*r,v.rotated(0.35)*r*1.22,Color("fff8dc"),2)
		draw_set_transform(Vector2.ZERO)
	for fx in sparks:
		var a:PackedVector2Array=fx[0]
		var alpha:float=fx[1]/0.16
		var local:=Transform2D(0,-p.position)*a
		draw_colored_polygon(local,Color(fx[2],alpha*0.23))
		local.append(local[0])
		draw_polyline(local,Color(fx[2],alpha*0.75),3)
		draw_polyline(local,Color(Color.WHITE,alpha),1)
	if airborne:draw_set_transform(Vector2.ZERO,0,S);draw_circle(Vector2.ZERO,12,Color("0b081cb0"));draw_set_transform(Vector2.ZERO)
	if hook_time>0:
		draw_line(UP,hook_tip-p.position+UP,Color("fbc671"),2)
		draw_circle(hook_tip-p.position+UP,5,Color.WHITE)
	if away:
		var pt:Vector2=weapon-p.position+UP
		draw_line(pt+Vector2(-8,7),pt+Vector2(9,-11),Color.WHITE,4)
		draw_line(pt+Vector2(-9,-4),pt+Vector2(3,6),Color.GOLD,3)
		draw_dashed_line(UP,pt,Color("ffc75277"),1,5)
	if retrace>0:draw_dashed_line(UP,back-p.position+UP,Color("8bfff9",retrace),2,4)
	if slots[2]==M.OVER and p.moves.charging() and wind>0:
		draw_rect(Rect2(-36,-46,72,6),Color.BLACK)
		draw_rect(Rect2(-100*window()/0.68,-45,200*window()/0.68,4),Color.GOLD)
		draw_rect(Rect2(-35+68*fmod(wind,0.68)/0.68,-47,2,8),Color.WHITE)
	if slots[4]==M.DANCE:
		for j in 3:draw_circle(Vector2(7*j-7,-39),2,Color.GOLD if j<sequence.size() else Color("594634"))
