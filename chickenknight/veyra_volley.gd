extends RefCounted

const Ground:=preload("res://floor_metric.gd")
const FX:=preload("res://lightning_fx.gd")
const COUNT:=8
const INTERVAL:=0.26
const WINDUP:=0.44
const FLASH:=0.18
const RADIUS:=14.0
const ESCAPE:=125.0
const BLINK_DELAY:=0.2
# The warning and damage use the floor beneath the raised fist.
const GRIP:=Vector2(11,47)
class Lane:
	var start:Vector2
	var tip:Vector2
	var age:=-WINDUP
	func _init(bird):
		var court=bird.get_parent().court
		start=bird.position+Vector2((GRIP.x-32)*bird.veyra.scale.x,0)
		var aim:Vector2=(bird.player.position-start)/Ground.SCALE
		var ray:Vector2=aim.normalized()*Ground.SCALE if not aim.is_zero_approx() else Vector2.DOWN
		var distance:=INF
		var inv:Transform2D=court.FLOOR.affine_inverse()
		var tile:=inv*start
		var step:=inv*ray
		for i in 2:
			if absf(step[i])>0.00001:
				distance=minf(distance,(signf(step[i])*court.HALF_SIZE-tile[i])/step[i])
		tip=start+ray*distance

	func contains(pos:Vector2) -> bool:
		var feet:=pos/Ground.SCALE
		var nearest:=Geometry2D.get_closest_point_to_segment(feet,start/Ground.SCALE,tip/Ground.SCALE)
		return feet.distance_squared_to(nearest)<=RADIUS*RADIUS

	func mark(canvas,color:Color):
		canvas.draw_set_transform(start,0,Ground.SCALE)
		var end:=(tip-start)/Ground.SCALE
		canvas.draw_line(Vector2.ZERO,end,color,RADIUS*2)
		for point in [Vector2.ZERO,end]:canvas.draw_circle(point,RADIUS,color)
		canvas.draw_set_transform(Vector2.ZERO)

	func draw(canvas,tick:int):
		if age<0:
			var u:=1+age/WINDUP
			mark(canvas,Color(1,0.015,0.05,0.12+0.45*u))
			var edge:=((tip-start)/Ground.SCALE).normalized().orthogonal()*Ground.SCALE*RADIUS
			for side in [-1,1]:
				canvas.draw_line(start+edge*side,tip+edge*side,Color(1,0.13+u*0.25,0.19,0.35+0.6*u),1.5)
			canvas.draw_line(start,tip,Color(1,0.77,0.6,u*u),2)
		else:
			var fade:=1-age/FLASH
			mark(canvas,Color(1,0.08,0.04,0.45*fade))
			# Short sections keep the forks dense even across the entire arena.
			var sections:=maxi(1,ceili(start.distance_to(tip)/480))
			for i in sections:
				var a:=start.lerp(tip,float(i)/sections)
				var b:=start.lerp(tip,float(i+1)/sections)
				FX.arc(canvas,a,b,tick+i,5.5,fade)
				FX.arc(canvas,a,b,tick+i+12,2.2,fade*0.8)
			canvas.draw_line(start,tip,Color(1,0.95,0.88,fade*fade),2)

const Storm:=preload("res://avian_storm.gd")
const FIELD_RADIUS:=94.0
const RAIN_TIME:=3.5
const REST_TIME:=1.8
var storm:Storm
var rain_left:=0.0
var rest:=0.0
var flash_time:=0.0
var field_timer:=1.3
var sky_timer:=0.0
var lanes:Array[Lane]=[]
var shots:=0
var timer:=1.05
var recoil:=0.0
var escape_cd:=0.75
var blink:=0.0
var departure:=Vector2.ZERO
var clock:=0.0

func teleport(bird):
	var p:Vector2=bird.player.position
	var court=bird.get_parent().court
	var away:Vector2=(bird.position-p)/Ground.SCALE
	if away.is_zero_approx():away=Vector2.UP
	departure=bird.position
	for i in 8:
		var angle:=PI/4*([0,1,-1,2,-2,3,-3,4][i] as int)
		var spot:Vector2=court.constrain(p+away.normalized().rotated(angle)*340*Ground.SCALE)
		if Ground.distance(spot,p)<285:continue
		bird.position=spot
		break
	bird.veyra.arrival=0
	escape_cd=3.6
	timer=maxf(timer,0.45)

func step(bird,dt:float):
	clock+=dt
	if rest>0:
		rest=maxf(0,rest-dt)
		return
	if storm:
		rain_left-=dt
		if rain_left<=0:
			storm=null
			lanes.clear()
			rest=REST_TIME
			blink=0
			timer=0.65
			return
		advance_storm(bird,dt)
		if bird.player.health<=0:return
	recoil=maxf(0,recoil-dt)
	escape_cd=maxf(0,escape_cd-dt)
	var p=bird.player
	for i in range(lanes.size()-1,-1,-1):
		var lane:=lanes[i]
		var before:=lane.age
		lane.age+=dt
		if before<0 and lane.age>=0:
			recoil=0.14
			if lane.contains(p.position) and not p.evaded_boss_attack():
				p.take_boss_damage(bird,5)
				if p.health<=0:return
		if lane.age>=FLASH:lanes.remove_at(i)
	if shots==COUNT:
		if not lanes.is_empty():return
		shots=0
		rain_left=RAIN_TIME
		sky_timer=0
		field_timer=1.3
		flash_time=0
		storm=Storm.new()
		storm.rng.seed=hash([bird.get_parent().court.waves.run_seed,"veyra storm"])
		storm.delay=0
		timer=1.65
		return
	if blink>0:
		blink=maxf(0,blink-dt)
		if blink==0:teleport(bird)
		return
	if escape_cd<=0 and Ground.distance(bird.position,p.position)<ESCAPE:
		# Finish discharging the locked lanes before moving the caster.
		if lanes.is_empty():blink=BLINK_DELAY
		return
	if storm:return
	timer-=dt
	if timer>0:return
	lanes.append(Lane.new(bird))
	shots+=1
	timer+=INTERVAL

func warning(canvas,at:Vector2,color:Color):
	canvas.draw_set_transform(at,0,Ground.SCALE)
	if rest<=0 and escape_cd<=0:canvas.draw_arc(Vector2.ZERO,ESCAPE,0,TAU,64,Color("ffdc52"),2)
	canvas.draw_set_transform(Vector2.ZERO)
	for lane in lanes:
		if lane.age<=0:lane.mark(canvas,color)

func draw(c,fist:Vector2):
	var bird=c.get_parent()
	var tick:=int(clock*24)
	for lane in lanes:
		var ground:Vector2=(lane.start-bird.position)/c.scale
		if lane.age<0:
			var charge:=1+lane.age/WINDUP
			c.draw_circle(fist,4+charge*5,Color(1,0,0.05,charge*0.32))
			FX.arc(c,fist,ground,tick,1.4,charge*0.7)
		else:
			var fade:=1-lane.age/FLASH
			FX.arc(c,fist,ground,tick,3.4,fade)
			c.draw_circle(fist,5,Color(1,0.94,0.85,fade))
	if blink>0:
		for side in [-1,1]:
			FX.arc(c,Vector2(0,-54),Vector2(side*16,-3),tick+side,2.4,1,side*16)
	if escape_cd>3.3:
		c.draw_set_transform((departure-bird.position)/2)
		FX.strike(c,Vector2.ZERO,tick,(escape_cd-3.3)/0.3)
	c.draw_set_transform(Vector2.ZERO)

# ATT2.2 starts once the final lane has discharged.
func advance_storm(bird,dt:float):
	var court=bird.get_parent().court
	storm.rain(bird,dt,2.25)
	sky_timer-=dt
	if sky_timer<=0:
		sky_timer+=0.19
		var limit:float=court.ARENA_LIMIT-1
		var tile:=Vector2(storm.rng.randf_range(-limit,limit),storm.rng.randf_range(-limit,limit))
		storm.strikes.append({"at":court.FLOOR*tile,"radius":Storm.RADIUS,"age":-Storm.WARNING})
	flash_time=maxf(0,flash_time-dt)
	field_timer-=dt
	if field_timer<=0:
		field_timer+=1.6
		flash_time=0.22
		var p=bird.player
		if Ground.distance(bird.position,p.position)<=FIELD_RADIUS and not p.evaded_boss_attack():
			p.take_boss_damage(bird,5)

func floor_fx(canvas,bird):
	for lane in lanes:lane.draw(canvas,int(clock*32))
	if not storm:return
	storm.draw_storm(canvas)
	var charge:=smoothstep(0.85,0,field_timer)
	var power:=maxf(charge,flash_time/0.22)
	canvas.draw_set_transform(bird.position,0,Ground.SCALE)
	canvas.draw_circle(Vector2.ZERO,FIELD_RADIUS,Color(1,0.02,0.08,0.06+0.23*power))
	canvas.draw_arc(Vector2.ZERO,FIELD_RADIUS,0,TAU,64,Color(1,0.1,0.18,0.42+power*0.5),2)
	var tick:=int(clock*18)
	for i in 8:
		var a:=i*TAU/8+clock*1.3
		FX.arc(canvas,Vector2.from_angle(a)*FIELD_RADIUS,Vector2.from_angle(a+TAU/8)*FIELD_RADIUS,tick+i,3,0.45+power*0.55,6)
		if flash_time>0:
			FX.arc(canvas,Vector2.ZERO,Vector2.from_angle(a)*FIELD_RADIUS,tick+i,5,power)
	canvas.draw_set_transform(Vector2.ZERO)
