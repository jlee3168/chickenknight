extends RefCounted

const Lightning:=preload("res://lightning_fx.gd")

const Ground:=preload("res://floor_metric.gd")
const SCALE:=Ground.SCALE
const Clock:=preload("res://pose_clock.gd")
const JADE:=Color("34ff9c")
const INK:=Color("070411")
# ATT2.1 uses RISE through LAND. ATT2.2 uses WIND through REST.
enum Phase { RISE, AIR, LAND, WIND, DASH, CUTS, SIGILS, BLINK, REST }
const AIR_RADIUS:=37.0
const CUT_RADIUS:=165.0*Ground.BOSS_REACH
const DANCE_ZOOM:=0.68
const JITTER:=0.05
var intervals:Array[float]=[]
var telegraph:=0.95
var spot_radius:=0.0
const HALF_LANE:=19.0
const LUNGE_WIND:=0.46
const CUT_HIT:=0.16
const CUT_ARC:=PI*1.5
var phase:=Phase.RISE
var time:=0.0
var count:=0
var lift:=0.0
var aim:=0.0
var target:=Vector2.ZERO
var start:=Vector2.ZERO
var finish:=Vector2.ZERO
var spots:Array[Vector2]=[]
var bolts:Array[Dictionary]=[]
var frame_center:=Vector2.ZERO
var blend:=0.0
var struck:=false

func enter(next:Phase) -> void:
	phase=next
	time=0
	count=0
	struck=false

func intangible() -> bool:
	return lift>15 or phase==Phase.BLINK

func charge() -> float:
	return 0.48 if count==0 else 0.34

func zap(c,at:Vector2,radius:float,angle:float,damage:int) -> void:
	bolts.append({"at":at,"age":0.0,"angle":angle,"size":radius*c.scale.x})
	c.moves.hit=false
	if Ground.distance(c.player.position,at)<=radius*c.scale.x:
		c.moves.strike(c,damage)

func pattern(c) -> void:
	var court=c.get_parent().court
	var p:Vector2=c.player.position
	# Fit four rows of projected circles to the locked camera. Each circle
	# reaches all four corners of its cell, including on wider displays.
	var cell:Vector2=c.get_viewport_rect().size/(4.0*DANCE_ZOOM)
	spot_radius=(cell/SCALE).length()*(0.5+JITTER)+2.0
	var grid:Vector2=court.FLOOR.affine_inverse()*p
	var margin:float=(cell.x+2*cell.y)*1.5/96.0
	var limit:float=maxf(0,court.arena_limit-margin)
	var desired:Vector2=court.FLOOR*grid.clampf(-limit,limit)
	# Anchor one cell to the chick and bias the other cells towards open ground.
	var anchor:=((p-desired)/cell+Vector2(1.5,1.5)).round().clampf(0,3)
	frame_center=(p+(Vector2(1.5,1.5)-anchor)*cell).round()
	var remaining:Array[Vector2]=[]
	for id in 16:
		var tile:=Vector2(id%4,int(id/4))
		var jitter:=Vector2(randf_range(-JITTER,JITTER),randf_range(-JITTER,JITTER))
		var point:=p+(tile-anchor+jitter)*cell
		remaining.append(court.constrain(point))
	# Prefer distant strikes back to back, leaving local space to reposition.
	spots.clear()
	intervals.clear()
	telegraph=randf_range(0.78,1.06)
	while not remaining.is_empty():
		var pick:=randi_range(0,remaining.size()-1)
		if not spots.is_empty():
			var best:=-1.0
			for i in remaining.size():
				var gap:=Ground.distance(remaining[i],spots.back())
				var score:=minf(gap,spot_radius*2.1)+randf()*spot_radius*0.25
				if score>best:
					best=score
					pick=i
		spots.append(remaining.pop_at(pick))
		intervals.append(randf_range(0.10,0.16))
	enter(Phase.SIGILS)

func step(c,delta:float) -> void:
	var m=c.moves
	var p:Vector2=c.player.position
	var court=c.get_parent().court
	var s:float=c.scale.x
	var gap:Vector2=(p-c.position)/SCALE
	for i in range(bolts.size()-1,-1,-1):
		bolts[i].age+=delta
		if bolts[i].age>=0.21:bolts.remove_at(i)
	time+=delta
	match phase:
		Phase.RISE:
			lift=roundf(53*smoothstep(0.11,0.5,time))
			aim=gap.angle()
			m.blade=lerp_angle(m.blade,aim-1.4,minf(1,delta*10))
			if time>=0.5:
				target=p
				enter(Phase.AIR)
		Phase.AIR:
			lift=53+roundf(3*sin(Clock.sample(time)*12))
			var wind:=charge()
			if time<wind-0.18:
				target=p
				aim=gap.angle()
			var side:=1 if count%2==0 else -1
			m.blade=aim+side*lerpf(-1.4,1.4,smoothstep(wind-0.09,wind+0.04,time))
			if not struck and time>=wind:
				struck=true
				zap(c,target,AIR_RADIUS,side*0.87,7)
			if time>=wind+0.055:
				count+=1
				time=0
				struck=false
				target=p
				if count==5:enter(Phase.LAND)
		Phase.LAND:
			lift=roundf(53*(1-smoothstep(0,0.23,time)))
			m.blade=lerp_angle(m.blade,PI-0.22,minf(1,delta*8))
			if time>=1.02:
				enter(Phase.WIND)
				start=c.position
				aim=gap.angle()
				finish=court.constrain(start+Vector2.from_angle(aim)*SCALE*clampf(gap.length()-65*s,95*s,780*s))
		Phase.WIND:
			if time<0.21:aim=gap.angle()
			m.blade=lerp_angle(m.blade,aim,minf(1,delta*16))
			var reach:=clampf(gap.length()-65*s,95*s,780*s)
			if time<0.23:
				finish=court.constrain(start+Vector2.from_angle(aim)*SCALE*reach)
			if time>=LUNGE_WIND:
				m.hit=false
				enter(Phase.DASH)
		Phase.DASH:
			var old:Vector2=c.position
			c.position=Ground.advance(old,finish,2100*delta)
			var near:=Geometry2D.get_closest_point_to_segment(p/SCALE,old/SCALE,c.position/SCALE+Vector2.from_angle(aim)*CUT_RADIUS*s)
			if near.distance_to(p/SCALE)<=HALF_LANE*s:m.strike(c,9)
			if c.position==finish and time>=0.09:
				enter(Phase.CUTS)
				aim=((p-c.position)/SCALE).angle()
		Phase.CUTS:
			var side:=1 if count%2==0 else -1
			m.blade=aim+side*lerpf(-CUT_ARC/2,CUT_ARC/2,smoothstep(0.09,0.23,time))
			if time>=CUT_HIT and not struck:
				struck=true
				m.hit=false
				if gap.length()<=CUT_RADIUS*s and absf(angle_difference(aim,gap.angle()))<=CUT_ARC/2:
					m.strike(c,6)
			if time>=0.265:
				count+=1
				struck=false
				time=0
				aim=gap.angle()
				if count==3:
					pattern(c)
		Phase.SIGILS:
			blend=smoothstep(0,0.32,time)
			if time>=telegraph:enter(Phase.BLINK)
		Phase.BLINK:
			if count>0:
				m.blade=aim+lerpf(-1.15,1.15,smoothstep(0,intervals[count],time))
			if time>=intervals[count]:
				start=c.position
				aim=((spots[count]-start)/SCALE).angle()
				m.blade=aim
				c.leave_shadow(true)
				c.position=spots[count]
				zap(c,c.position,spot_radius/s,aim,9)
				m.blade=aim-1.15
				time-=intervals[count]
				count+=1
				if count==spots.size():
					c.leave_shadow(false)
					enter(Phase.REST)
		Phase.REST:
			blend=1-smoothstep(0.18,0.72,time)
			m.blade=lerp_angle(m.blade,PI-0.22,minf(1,delta*7))
			if time>=1.65:enter(Phase.RISE)
	m.aim=aim

func stance() -> float:
	match phase:
		Phase.AIR,Phase.CUTS:return 0.9+0.45*sin(time*15)
		Phase.DASH,Phase.BLINK:return 1.8
		Phase.WIND,Phase.SIGILS:return 0.35
	return 1.0

func bob() -> int:
	if phase==Phase.LAND:return roundi(12*sin(PI*smoothstep(0.17,0.5,time)))
	if phase==Phase.WIND:return roundi(11*smoothstep(0,0.36,time))
	if phase==Phase.REST:return roundi(12*(1-smoothstep(0.22,1.3,time)))
	return 5 if phase in [Phase.DASH,Phase.CUTS,Phase.BLINK] else 0

func mark(layer,point:Vector2,radius:float,power:float,angle:float,debug:Color) -> void:
	layer.draw_set_transform(point,0,SCALE)
	var alpha:=0.28+0.72*power
	layer.draw_circle(Vector2.ZERO,radius,Color(JADE,0.21*alpha))
	if debug.a>0:layer.draw_circle(Vector2.ZERO,radius,debug)
	for i in 3:layer.draw_arc(Vector2.ZERO,radius+i*3,0,TAU,40,Color(JADE,alpha/(1+i)),3)
	var end:=Vector2.from_angle(angle)*radius
	layer.draw_line(-end,end,Color(JADE,alpha),3)
	layer.draw_arc(Vector2.ZERO,radius*(1-power)+1,0,TAU,30,Color("cdffda",alpha),2)

func opening_warning(layer,area:PackedVector2Array,debug:Color) -> void:
	if debug.a>0:
		layer.draw_colored_polygon(area,debug)
		return
	var progress:=clampf(time/(CUT_HIT if phase==Phase.CUTS else LUNGE_WIND),0,1)
	if phase==Phase.DASH:progress=1.0
	var cycles:=2.0 if phase==Phase.WIND else 1.0
	var pulse:=0.5+0.5*cos(TAU*cycles*progress)
	var fill:=JADE.lerp(Color("004629"),progress)
	fill.a=0.28+0.38*progress+0.22*pulse
	layer.draw_colored_polygon(area,fill)
	var edge:=JADE.lerp(Color("0aba66"),progress)
	edge.a=0.5+0.45*pulse
	area.append(area[0])
	layer.draw_polyline(area,edge,2+2*pulse)

func floor_art(layer,c,debug:Color) -> void:
	var s:float=c.scale.x
	match phase:
		Phase.AIR:
			if not struck:mark(layer,target,AIR_RADIUS*s,minf(1,time/charge()),0.87 if count%2==0 else -0.87,debug)
		Phase.WIND,Phase.DASH:
			var axis:=Vector2.from_angle(aim)
			var edge:=axis.orthogonal()*HALF_LANE*s
			var tip:Vector2=(finish-c.position)/SCALE+axis*CUT_RADIUS*s
			layer.draw_set_transform(c.position,0,SCALE)
			opening_warning(layer,[edge,tip+edge,tip-edge,-edge],debug)
		Phase.CUTS:
			if not struck:
				var fan:=PackedVector2Array([Vector2.ZERO])
				for j in 25:fan.append(Vector2.from_angle(aim+CUT_ARC*(j/24.0-0.5))*CUT_RADIUS*s)
				layer.draw_set_transform(c.position,0,SCALE)
				opening_warning(layer,fan,debug)
		Phase.SIGILS,Phase.BLINK:
			var until:float=(telegraph if phase==Phase.SIGILS else 0.0)-time
			for i in range(count,spots.size()):
				until+=intervals[i]
				var power:=1.0-smoothstep(0.0,0.55,until)
				if i==count:
					mark(layer,spots[i],spot_radius,0.42+0.58*power,i*2.4,debug)
				else:
					layer.draw_set_transform(spots[i],0,SCALE)
					layer.draw_circle(Vector2.ZERO,spot_radius,debug if debug.a>0 else Color(JADE,0.035+0.15*power))
					layer.draw_arc(Vector2.ZERO,spot_radius,0,TAU,60,Color(JADE,0.2+0.65*power),3)
	layer.draw_set_transform(Vector2.ZERO)

func draw_fx(c) -> void:
	if phase==Phase.BLINK and count>0:
		c.draw_set_transform(Vector2.ZERO)
		var from:Vector2=(start-c.position)/c.scale
		for i in 4:
			var y:=Vector2.UP*(30+i*9)
			c.draw_line(from+y,y,Color(JADE,0.7*(1-clampf(time/intervals[count],0,1))),4-i)
	for bolt in bolts:
		var alpha:float=1-smoothstep(0.07,0.21,bolt.age)
		var radius:float=bolt.size/c.scale.x
		var origin:Vector2=(bolt.at-c.position)/c.scale+Vector2.UP*14
		if radius<=AIR_RADIUS:
			sky_bolt(c,origin+Vector2.DOWN*14,bolt,alpha)
			continue
		if radius>60:
			c.draw_set_transform(origin,0,SCALE)
			for j in 3:
				c.draw_arc(Vector2.ZERO,radius-5*j,bolt.angle-1.65,bolt.angle+1.65,24,Color(JADE,alpha*(0.9-0.25*j)),4)
		c.draw_set_transform(origin,bolt.angle)
		Lightning.arc(c,Vector2.LEFT*radius*1.68,Vector2.RIGHT*radius*1.68,Clock.frame(bolt.age),14,alpha,0,JADE,true)
	c.draw_set_transform(Vector2.ZERO)

func draw_weapon(c,bounce:int,impact:bool) -> void:
	var reach:=0.86 if phase==Phase.BLINK else CUT_RADIUS/165
	var pull:=smoothstep(0,LUNGE_WIND,time) if phase==Phase.WIND else 0.0
	if phase==Phase.DASH:pull=1.0-smoothstep(0,0.06,time)
	var pose:Transform2D=c.moves.blade_pose(bounce,reach,pull,0,lift)
	c.draw_set_transform(c.Moves.SWING_CENTER+Vector2.UP*lift,0,SCALE)
	if not impact and phase in [Phase.AIR,Phase.CUTS]:
		var t:=time-(charge() if phase==Phase.AIR else CUT_HIT)
		if absf(t)<0.10:
			var tail:float=c.moves.blade+(-1.8 if count%2==0 else 1.8)
			for i in 4:
				c.draw_arc(Vector2.ZERO,(160-i*9)*reach,minf(tail,c.moves.blade),maxf(tail,c.moves.blade),28,Color(JADE,0.75-i*0.16),5)
	c.draw_set_transform_matrix(pose)
	c._blade()

func sky_bolt(c,at:Vector2,bolt:Dictionary,alpha:float) -> void:
	c.draw_set_transform(at)
	var height:float=c.get_viewport_rect().size.y/c.get_canvas_transform().get_scale().y/c.scale.y+90
	Lightning.arc(c,Vector2.ZERO,Vector2(signf(bolt.angle)*height*0.1,-height),Clock.frame(bolt.age),15,alpha,0,JADE,true)
	for i in 9:
		var axis:=Vector2.from_angle(i*TAU/9)*SCALE
		c.draw_line(axis*6,axis*(20+bolt.age*145),Color(INK,alpha),4)
		c.draw_line(axis*15,axis*(26+bolt.age*155),Color(JADE,alpha),2)
