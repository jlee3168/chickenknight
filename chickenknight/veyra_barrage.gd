extends RefCounted

const FX:=preload("res://lightning_fx.gd")
const Ground:=preload("res://floor_metric.gd")
const RISE:=0.76
const PERIOD:=0.47
const PULSE:=0.27
const SWIPES:=6
const SPOKES:=14
const RELEASE:=0.23
const THROW:=0.54
const PLANT:=THROW+0.30
const RADIUS:=5.0
const SPEED:=275.0

class Spark:
	var point:Vector2
	var velocity:Vector2
	var age:=0.0
	var lift:float
	var touched:=false

	# The crest expands as it travels. Share its ground path with collision and the debug overlay.
	func crest() -> PackedVector2Array:
		var axis:=(velocity/Ground.SCALE).normalized()
		var span:=lerpf(3,18,smoothstep(0.08,0.55,age))
		var center:=point/Ground.SCALE
		var path:=PackedVector2Array()
		for i in range(-2,3):
			var u:=i*0.5
			path.append(center+span*(axis.orthogonal()*u-axis*0.34*u*u))
		return path

var sparks:Array[Spark]=[]

func step(bird,before:float,time:float,height:float,can_hit:bool,emit_swipes:=true) -> bool:
	var dt:=time-before
	var player=bird.player
	var feet:Vector2=player.position/Ground.SCALE
	var hit:=false
	var court=bird.get_parent().court
	var tiles:Transform2D=court.FLOOR.affine_inverse()
	for i in range(sparks.size()-1,-1,-1):
		var s:=sparks[i]
		s.age+=dt
		s.point+=s.velocity*dt
		var tile:Vector2=tiles*s.point
		if maxf(absf(tile.x),absf(tile.y))>court.HALF_SIZE+0.35:
			sparks.remove_at(i)
			continue
		if s.age<0.21 or s.touched or feet.distance_squared_to(s.point/Ground.SCALE)>32*32:continue
		var path:=s.crest()
		for j in range(1,path.size()):
			var nearest:=Geometry2D.get_closest_point_to_segment(feet,path[j-1],path[j])
			if feet.distance_squared_to(nearest)>RADIUS*RADIUS:continue
			s.touched=true
			if can_hit and not hit and not player.evaded_boss_attack():
				hit=true
				player.take_boss_damage(bird,4)
			break
	if not emit_swipes:return hit
	for i in SWIPES:
		var release:=RISE+i*PERIOD+RELEASE
		if before>=release or time<release:continue
		var side:=-1 if i%2==0 else 1
		var source:Vector2=bird.position+Vector2(side*22,0)
		var aim:Vector2=(player.position-source)/Ground.SCALE
		for j in SPOKES:
			var spark:=Spark.new()
			spark.point=source
			spark.lift=height+62
			var angle:=aim.angle()+(j+0.45*(i%2))*TAU/SPOKES
			spark.velocity=Vector2.from_angle(angle)*Ground.SCALE*SPEED
			sparks.append(spark)
	return hit

func floor_fx(canvas,debug:bool):
	var screen:Rect2=canvas.get_canvas_transform().affine_inverse()*canvas.get_viewport_rect()
	screen=screen.grow(30)
	canvas.draw_set_transform(Vector2.ZERO,0,Ground.SCALE)
	for s in sparks:
		if not screen.has_point(s.point):continue
		if debug and s.age>=0.21 and not s.touched:
			canvas.draw_polyline(s.crest(),Color("fa1824bb"),RADIUS*2)
		else:
			canvas.draw_polyline(s.crest(),Color("5e08224d"),4)
	canvas.draw_set_transform(Vector2.ZERO)
	draw_sparks(canvas)

func draw_sparks(c):
	var screen:Rect2=c.get_canvas_transform().affine_inverse()*c.get_viewport_rect()
	screen=screen.grow(32)
	for s in sparks:
		if not screen.has_point(s.point-Vector2(0,lerpf(s.lift,4,smoothstep(0,0.21,s.age)))):continue
		var tick:=int(s.age*12)
		var path:=s.crest()
		var lift:=lerpf(s.lift,4,smoothstep(0,0.21,s.age))
		for i in path.size():
			path[i]=path[i]*Ground.SCALE-Vector2(0,lift)
		var wake:=-s.velocity/SPEED*8
		FX.stroke(c,path,FX.RED,3.2,0.95)
		FX.arc(c,path[0]+wake,path[4]+wake,tick,2.2,0.55)
		FX.arc(c,path[0],path[2],tick,2.4)
		FX.arc(c,path[2],path[4],tick+1,2.4)

func body(c,height:float,bow:float,lean:=0.0,foot_lift:=0.0):
	var frame:=int(c.bolt_time/0.12)*64
	var origin:=Vector2(-32,-73-height/2)
	# Separate the two weapons from the central strip while the hands move.
	for region in [Rect2(12,64,20,10),Rect2(32,64,20,10),Rect2(16,55,35,9),Rect2(17,41,30,14),Rect2(15,31,34,10),Rect2(15,0,34,31)]:
		var dip:=0 if region.position.y>=64 else 15 if region.position.y==0 else 9
		var weight:=clampf((64-region.position.y)/30.0,0,1)
		var shift:=Vector2(roundf(5*lean*weight),roundf(bow*dip))
		if region.position.y==64:shift.y-=maxf(0,foot_lift if region.position.x<32 else -foot_lift)
		var tilt:=lean*0.14 if region.position.y==31 else 0.0
		var pivot:Vector2=origin+region.get_center()
		c.draw_set_transform(pivot+shift,tilt)
		c.draw_texture_rect_region(c.Storm,Rect2(-region.size/2,region.size),Rect2(region.position+Vector2(frame,0),region.size))
	c.draw_set_transform(Vector2.ZERO)

func draw(c,time:float,height:float,last:float,bow:float,planting:bool):
	body(c,height,bow)
	var index:=floori((time-RISE)/PERIOD)
	var beat:=time-RISE-index*PERIOD
	var raise:=smoothstep(THROW-0.45,THROW,time) if planting else 0.0
	var toss:=smoothstep(THROW,PLANT,time) if planting else 0.0
	var recall:=smoothstep(last,last+0.40,time)
	for side in [-1,1]:
		var hand:=Vector2(side*22,-30-height/2)
		var angle:=-PI/2
		if not planting and index>=0 and index<SWIPES and side==(-1 if index%2==0 else 1):
			var cut:=smoothstep(0.11,0.32,beat)
			var reset:=smoothstep(0.32,PERIOD,beat)
			var swipe:=sin(PI*cut)
			hand+=Vector2(-side*11*swipe,-9*sin(beat*PI/PERIOD)+8*swipe)
			angle+=side*(2.65*cut-0.65*smoothstep(0,0.11,beat))*(1-reset)
			if swipe>0:
				for j in 6:
					c.draw_line(hand,hand+Vector2.from_angle(angle-side*j*0.13)*32,Color(1,0.04,0.1,swipe*(0.54-j*0.08)),4)
		hand.y+=roundf(16*bow)
		angle+=side*bow*1.23
		hand.y+=(-raise*23+toss*34)*(1-recall)
		var embedded:=Vector2(side*42,-22)
		var weapon:=hand.lerp(embedded,toss*(1-recall))
		angle+=side*PI*toss*(1-recall)
		c.weapon_transform(weapon.round(),angle,Vector2(-side,1))
		c.master_bolt(c.bolt_time)
		# Bridge the grip hidden by the fist in the source sprite.
		if toss>0 and recall<1:
			c.draw_rect(Rect2(-2,-4,4,9),FX.RED)
			c.draw_rect(Rect2(-1,-4,2,9),Color.WHITE)
		c.draw_set_transform(Vector2.ZERO)
		c.part(Rect2(8,43,9,7),hand.round()-Vector2(12,46))
		if planting and time>=PLANT and time<last:
			var tick:int=int(time*30)+side
			var foot:=Vector2(side*42,0)
			var pulse:=fmod(time-PLANT,PULSE)/PULSE
			FX.arc(c,hand,weapon,tick,1.6,0.88,side*6)
			c.draw_set_transform(foot,0,Ground.SCALE)
			c.draw_arc(Vector2.ZERO,4+38*pulse,0,TAU,48,Color(1,0.1,0.12,1-pulse),2)
			c.draw_set_transform(Vector2.ZERO)
			if time-PLANT<0.28:FX.strike(c,foot,tick,1-(time-PLANT)/0.28)
