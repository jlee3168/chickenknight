extends RefCounted

const Ground:=preload("res://floor_metric.gd")
const Gold:=Color("ffbd34")
const White:=Color("fff6c2")
const NEAR:=150.0
const REACH:=325.0
const ARC:=PI*0.75
const WIND:=0.33
const CUT:=0.24
const REST:=1.2
const TURN:=0.083
const LOAD:=TURN+0.12
const TRAVEL:=0.18
const WIDTH:=32.0
const JAB:=224.0
const PERIOD:=0.62
const TRACK:=0.32
const FALL:=0.19
const RADIUS:=34.0
const BRACE:=0.42
const RUSH_SPEED:=970.0
const BASH_WIDTH:=44.0
const BASH_FRONT:=58.0
const PUNCH_BACK:=154.0
const DRAW_BACK:=0.22
const STAB:=0.14
const LONG_REACH:=392.0
const RELEASE:=0.45
const RETURN_AT:=RELEASE+7*PERIOD
const SHIELD_RADIUS:=28.0
var flying:=false
var disc:Vector2
var flight:Vector2
var trail:Array[Vector2]=[]
var spark:Vector2
var bounce_age:=1.0
enum Mode { IDLE, VOLLEY, SWEEP, RECOIL, COUNTER, CHARGE, THRUST, BOOMERANG }
var mode:=Mode.IDLE
var time:=0.0
var facing:=Vector2.DOWN
var prior:=Vector2.DOWN
var start:Vector2
var finish:Vector2
var swept:=false
var cooldown:=0.0
var throws:=0
var drops:=0

class Spear:
	var point:Vector2
	var dir:Vector2
	var age:=0.0
	var guided:=false
	var speed:=520.0
	var sky:=false
	var offset:Vector2

var spears:Array[Spear]=[]

func enter(next:Mode):
	mode=next
	time=0.0
	swept=false
	throws=0
	drops=0

func target(bird) -> Vector2:
	return (bird.player.position-bird.position)/Ground.SCALE

func counter(bird) -> bool:
	if mode==Mode.COUNTER and time<LOAD+TRAVEL:return true
	if mode!=Mode.RECOIL:return false
	var offset:=target(bird)
	if absf(facing.angle_to(offset))<=ARC:return false
	prior=facing
	facing=offset.normalized()
	start=bird.position
	finish=bird.get_parent().court.constrain(start+facing*Ground.SCALE*minf(145,maxf(0,offset.length()-54)))
	enter(Mode.COUNTER)
	bird.queue_redraw()
	return true

func hit(bird,damage:int):
	var p=bird.player
	if p.health<=0 or cooldown>0 or p.evaded_boss_attack():return
	cooldown=0.34
	p.take_boss_damage(bird,damage)

func update_spears(bird,dt:float,motion:=Vector2.ZERO):
	var feet:Vector2=bird.player.position
	for i in range(spears.size()-1,-1,-1):
		var s:=spears[i]
		var prev:=s.age
		s.age+=dt
		if s.sky:
			if s.age<TRACK:s.point=bird.get_parent().court.constrain(feet+s.offset)
			if prev<TRACK+FALL and s.age>=TRACK+FALL and Ground.distance(s.point,feet)<=RADIUS:
				hit(bird,4)
			if s.age>=TRACK+FALL+0.32:spears.remove_at(i)
		else:
			var old:=s.point
			var aim:Vector2=(feet-old)/Ground.SCALE
			if s.guided:
				# Commit to a predicted intercept for the last stretch so a dash can evade it.
				if aim.length()>115 and aim.dot(s.dir)>0:
					var intercept:=aim+motion*minf(0.3,aim.length()/s.speed)
					s.dir=s.dir.rotated(clampf(s.dir.angle_to(intercept),-dt*5.5,dt*5.5))
			elif s.age<0.42:s.dir=s.dir.rotated(clampf(s.dir.angle_to(aim),-dt*2.35,dt*2.35))
			s.point+=s.dir*Ground.SCALE*s.speed*dt
			var near:=Geometry2D.get_closest_point_to_segment(feet/Ground.SCALE,old/Ground.SCALE,s.point/Ground.SCALE)
			if (feet/Ground.SCALE).distance_to(near)<=13:
				hit(bird,5)
				spears.remove_at(i)
			elif s.age>=6:spears.remove_at(i)

func line_up(bird):
	var offset:=target(bird)
	if not offset.is_zero_approx():facing=offset.normalized()
	start=bird.position
	finish=bird.get_parent().court.constrain(start+facing*Ground.SCALE*minf(850,offset.length()+95))

func begin_charge(bird):
	enter(Mode.CHARGE)
	line_up(bird)

func rush(bird,dt:float):
	if time<BRACE-0.12:line_up(bird)
	if time<BRACE:return
	var offset:=target(bird)
	var distance:=minf(RUSH_SPEED*minf(dt,time-BRACE),Ground.distance(bird.position,finish))
	var along:=offset.dot(facing)
	var contact:=along>=0 and along<=distance+BASH_FRONT and absf(offset.cross(facing))<=BASH_WIDTH
	if contact:distance=clampf(along-BASH_FRONT,0,distance)
	bird.position=Ground.advance(bird.position,finish,distance)
	if contact:
		var p=bird.player
		if cooldown<=0 and not p.evaded_boss_attack():
			p.take_boss_damage(bird,6)
			if not p.god_mode and p.phoenix_guard<=0:p.shield_bash(facing,PUNCH_BACK)
			cooldown=0.18
	if contact or bird.position.is_equal_approx(finish):
		enter(Mode.THRUST)

func stab_length() -> float:
	return LONG_REACH*smoothstep(DRAW_BACK,DRAW_BACK+STAB,time)

func throw_spear(bird):
	var s:=Spear.new()
	s.point=bird.position+Vector2(-42,0)
	s.dir=((bird.player.position-s.point)/Ground.SCALE).normalized()
	spears.append(s)
	throws+=1

func rain(bird):
	for i in 5:
		var s:=Spear.new()
		s.sky=true
		if i>0:
			var angle:=drops*0.56+(i-1)*PI/2
			s.offset=Vector2.from_angle(angle)*Ground.SCALE*(116 if drops%2==0 else 165)
		s.point=bird.get_parent().court.constrain(bird.player.position+s.offset)
		spears.append(s)
	drops+=1

func boomerang(bird,dt:float):
	var court=bird.get_parent().court
	var feet:Vector2=bird.player.position
	var hand:Vector2=court.constrain(bird.position+Vector2(40,0))
	if time<RELEASE:return
	if not flying:
		flying=true
		disc=hand
		flight=((feet-disc)/Ground.SCALE).normalized()
		if flight.is_zero_approx():flight=Vector2.DOWN
	if throws<7 and time>=RELEASE+0.43+throws*PERIOD:throw_spear(bird)
	var old:=disc
	trail.push_front(old)
	if trail.size()>9:trail.pop_back()
	bounce_age+=dt
	if time>=RETURN_AT:
		disc=Ground.advance(old,hand,dt*1150)
	else:
		var next:=old+flight*Ground.SCALE*dt*690
		disc=court.constrain(next)
		var normal:Vector2=(next-disc)/Ground.SCALE
		var back:Vector2=(feet-disc)/Ground.SCALE
		# Rebound near the fight even when the outer walls are several screens away.
		if normal.length()>0.01:
			flight=flight.bounce(normal.normalized())
			bounce_age=0
		elif back.length()>355 and back.dot(flight)<0:
			flight=back.normalized().rotated(0.065*sin(time*7))
			bounce_age=0
		if bounce_age==0:spark=disc
	var near:=Geometry2D.get_closest_point_to_segment(feet/Ground.SCALE,old/Ground.SCALE,disc/Ground.SCALE)
	if (feet/Ground.SCALE).distance_to(near)<=SHIELD_RADIUS:hit(bird,7)
	if time>=RETURN_AT and disc.is_equal_approx(hand):
		flying=false
		trail.clear()
		enter(Mode.IDLE)

func step(bird,dt:float):
	cooldown=maxf(0,cooldown-dt)
	update_spears(bird,dt)
	var offset:=target(bird)
	if mode in [Mode.IDLE,Mode.VOLLEY] and offset.length()<=NEAR:
		facing=offset.normalized() if offset.length()>0 else Vector2.DOWN
		enter(Mode.SWEEP)
	var before:=time
	time+=dt
	match mode:
		Mode.IDLE:
			if time>=0.56:enter(Mode.VOLLEY)
		Mode.VOLLEY:
			facing=offset.normalized()
			if throws<5 and time>=0.43+throws*PERIOD:
				throw_spear(bird)
			if drops<14 and time>=0.16+drops*0.215:rain(bird)
			if time>=3.55:begin_charge(bird)
		Mode.SWEEP:
			if time<WIND-0.12 and offset.length()>0:facing=offset.normalized()
			var angle:=facing.angle_to(offset)
			if not swept and time>=WIND and offset.length()<=REACH and angle>=arc_at(before) and angle<=arc_at(time):
				swept=true
				hit(bird,10)
			if time>=WIND+CUT:enter(Mode.RECOIL)
		Mode.RECOIL:
			if time>=REST:begin_charge(bird)
		Mode.COUNTER:
			if time>=LOAD and before<LOAD+TRAVEL:
				var old:Vector2=bird.position
				bird.position=start.lerp(finish,smoothstep(LOAD,LOAD+TRAVEL,time))
				if not swept and absf(offset.cross(facing))<=WIDTH and offset.dot(facing)>=0 and offset.dot(facing)<=JAB+Ground.distance(old,bird.position):
					swept=true
					hit(bird,12)
			if time>=LOAD+TRAVEL+0.84:begin_charge(bird)
		Mode.CHARGE:
			rush(bird,dt)
		Mode.THRUST:
			if not swept and time>=DRAW_BACK and before<DRAW_BACK+STAB:
				var along:=offset.dot(facing)
				if along>=0 and along<=stab_length() and absf(offset.cross(facing))<=WIDTH:
					swept=true
					hit(bird,11)
			if time>=DRAW_BACK+STAB+0.8:enter(Mode.BOOMERANG)
		Mode.BOOMERANG:
			if offset.length()>0:facing=offset.normalized()
			boomerang(bird,dt)

func arc_at(t:float) -> float:
	return lerpf(-ARC,ARC,clampf((t-WIND)/CUT,0,1))

func floor_fx(c,bird,debug:bool):
	if flying:
		c.draw_set_transform(disc,0,Ground.SCALE)
		c.draw_circle(Vector2.ZERO,SHIELD_RADIUS,Color("ff3030bb") if debug else Color("36122c88"))
		c.draw_arc(Vector2.ZERO,SHIELD_RADIUS,0,TAU,24,Gold,2)
	for s in spears:
		c.draw_set_transform(s.point,0,Ground.SCALE)
		if s.sky:
			var u:=minf(1,s.age/(TRACK+FALL))
			var tint:=Color("ff392e") if debug or s.age>=TRACK else Gold
			c.draw_circle(Vector2.ZERO,RADIUS,Color(tint,0.14+u*0.26))
			c.draw_arc(Vector2.ZERO,RADIUS,0,TAU,32,tint,2)
			c.draw_arc(Vector2.ZERO,maxf(1,RADIUS*(1-u)),0,TAU,32,White,2)
		else:c.draw_circle(Vector2.ZERO,13,Color("ff3030bb") if debug else Color("36122c77"))
	c.draw_set_transform(bird.position,0,Ground.SCALE)
	if mode==Mode.SWEEP or (mode==Mode.RECOIL and debug):
		var rear:=mode==Mode.RECOIL
		var path:=PackedVector2Array([Vector2.ZERO])
		for i in 65:
			var angle:=lerpf(ARC,TAU-ARC,i/64.0) if rear else lerpf(arc_at(time),ARC,i/64.0)
			path.append(Vector2.from_angle(facing.angle()+angle)*REACH)
		c.draw_colored_polygon(path,Color("ffdc3280") if rear else Color(1,0.09,0.03,0.12+0.25*minf(1,time/WIND)))
	elif mode==Mode.CHARGE:
		var end:Vector2=(finish-bird.position)/Ground.SCALE+facing*BASH_FRONT
		c.draw_line(Vector2.ZERO,end,Color(1,0.12,0.04,0.11+0.27*minf(1,time/BRACE)),BASH_WIDTH*2)
	elif mode==Mode.THRUST and time<DRAW_BACK+STAB:
		c.draw_line(Vector2.ZERO,facing*LONG_REACH,Color("ff312077"),WIDTH*2)
	elif mode==Mode.COUNTER and time<LOAD+TRAVEL:
		c.draw_line(Vector2.ZERO,(finish-bird.position)/Ground.SCALE+JAB*facing,Color("ff312077"),WIDTH*2)
	elif debug and show_near_ring() and mode in [Mode.IDLE,Mode.VOLLEY]:
		c.draw_arc(Vector2.ZERO,NEAR,0,TAU,64,Gold,2)
	c.draw_set_transform(Vector2.ZERO)

func show_near_ring() -> bool:
	return true
