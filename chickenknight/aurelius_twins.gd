extends "res://aurelius_attack.gd"

const Clock:=preload("res://pose_clock.gd")
const CLOSE:=174.0
const FAR:=535.0
const PAIRS:=7
const RATE:=0.29
const CAST:=0.63
const FLURRY:=0.4
const BEAT:=0.205
const CUTS:=6
const RANGE:=201.0
const HALF_WIDTH:=124.0
enum Move { READY, BARRAGE, CRESCENT, FRENZY, REST, SUNFALL }
const Sun:=preload("res://aurelius_sunfall.gd")
var solar:=Sun.new()
var previous_feet:=Vector2.INF
var until_sun:=0
var wave_hit:=false
var move:=Move.READY
var lag:=0.0
var wave:=false
var center:Vector2
var ray:Vector2
var wave_age:=0.0
var last_cut:=-1

func rest(seconds:float):
	move=Move.REST
	time=0
	lag=seconds

func curve(x:float) -> float:
	return -46*pow(x/HALF_WIDTH,2)

func advance_wave(bird,dt:float):
	var feet:Vector2=bird.player.position
	var offset:Vector2=(feet-center)/Ground.SCALE
	var side:=offset.dot(ray.orthogonal())
	var reach:=offset.dot(ray)-curve(side)
	var travel:=dt*1260
	center+=ray*Ground.SCALE*travel
	wave_age+=dt
	if not wave_hit and absf(side)<=HALF_WIDTH and reach>=-15 and reach<=travel+15:
		wave_hit=true
		hit(bird,10)
	elif wave_age>1.25:wave=false

func step(bird,dt:float):
	cooldown=maxf(0,cooldown-dt)
	var feet:Vector2=bird.player.position
	var motion:=Vector2.ZERO
	if previous_feet.is_finite() and dt>0:
		motion=((feet-previous_feet)/Ground.SCALE/dt).limit_length(410)
	previous_feet=feet
	update_spears(bird,dt,motion)
	solar.advance(bird,self,dt)
	if bird.health<=25 and not solar.active:
		solar.active=true
		spears.clear()
		wave=false
		begin_sun()
	if wave:advance_wave(bird,dt)
	var offset:=target(bird)
	time+=dt
	match move:
		Move.SUNFALL:
			if time>=Sun.IMPACT and not swept:
				swept=true
				solar.release()
			if time>=Sun.END:
				move=Move.READY
				time=0
		Move.READY:
			if time<0.32:return
			time=0
			throws=0
			drops=0
			last_cut=-1
			swept=false
			if solar.active:
				if until_sun==0:
					begin_sun()
					return
				until_sun-=1
			facing=offset.normalized() if offset.length()>0 else Vector2.DOWN
			move=Move.BARRAGE if offset.length()>FAR else Move.FRENZY if offset.length()<=CLOSE else Move.CRESCENT
		Move.BARRAGE:
			if not offset.is_zero_approx():facing=offset.normalized()
			if throws<PAIRS and time>=0.36+RATE*throws:
				for side in [-1,1]:
					var s:=Spear.new()
					s.point=bird.position+Vector2(42*side,0)
					s.dir=((bird.player.position-s.point)/Ground.SCALE).normalized().rotated(side*0.065)
					s.speed=1080
					s.guided=true
					spears.append(s)
				throws+=1
			if drops<14 and time>=0.13+drops*0.15:rain(bird)
			if time>=2.55:rest(1.15)
		Move.CRESCENT:
			if time<CAST-0.2 and not offset.is_zero_approx():facing=offset.normalized()
			if not swept and time>=CAST:
				swept=true
				center=bird.position
				ray=facing
				wave_hit=false
				wave_age=0
				wave=true
			if time>=CAST+0.38:rest(1.0)
		Move.FRENZY:
			var cut:=floori((time-FLURRY)/BEAT)
			if cut>=CUTS:rest(1.35)
			elif cut>=0 and cut!=last_cut:
				last_cut=cut
				if offset.length()<=RANGE:hit(bird,6)
		Move.REST:
			if time>=lag:
				move=Move.READY
				time=0

func begin_sun():
	move=Move.SUNFALL
	time=0
	swept=false
	until_sun=2

func arc_points(at:Vector2,dir:Vector2) -> PackedVector2Array:
	var points:=PackedVector2Array()
	for j in 33:
		var x:=lerpf(-HALF_WIDTH,HALF_WIDTH,j/32.0)
		points.append(at+(dir*curve(x)+dir.orthogonal()*x)*Ground.SCALE)
	return points

func floor_fx(c,bird,debug:bool):
	super.floor_fx(c,bird,debug)
	solar.floor_fx(c,bird,time if move==Move.SUNFALL else -1,debug)
	c.draw_set_transform(bird.position,0,Ground.SCALE)
	if move==Move.FRENZY:
		c.draw_circle(Vector2.ZERO,RANGE,Color(1,0.1,0.04,0.15+0.15*absf(sin(time*PI/BEAT))))
		c.draw_arc(Vector2.ZERO,RANGE,0,TAU,64,Gold,2)
	elif move==Move.CRESCENT and time<CAST:
		c.draw_line(Vector2.ZERO,facing*850,Color(1,0.1,0.04,0.12+0.2*time/CAST),HALF_WIDTH*2)
	elif debug and move in [Move.READY,Move.REST]:
		for r in [CLOSE,FAR]:c.draw_arc(Vector2.ZERO,r,0,TAU,64,Gold,2)
	c.draw_set_transform(Vector2.ZERO)
	if wave:c.draw_polyline(arc_points(center,ray),Color("ff3427aa") if debug else Color("b2763555"),18)

func draw_twins(c,art):
	if move==Move.SUNFALL:
		solar.draw(c,art,time)
		return
	var t:=Clock.sample(time)
	var tired:=sin(PI*time/lag) if move==Move.REST else 0.0
	var dip:=roundf(tired*7)
	var cross:=0.0
	var open:=0.0
	var spin:=0.0
	var wind:=0.0
	var cast:=0.0
	if move==Move.CRESCENT:
		cross=smoothstep(0,0.4,t)
		open=smoothstep(CAST-0.11,CAST+0.09,time)
		dip=roundf(5*cross-4*open)
	elif move==Move.FRENZY:
		spin=smoothstep(0,FLURRY,t)
		dip=roundf(spin*(4+2*sin(t*PI/BEAT)))
	elif move==Move.BARRAGE:
		var beat:=fposmod(t-0.36+0.19,RATE)
		if t<2.28:
			wind=sin(PI*beat/RATE)
			cast=smoothstep(0.11,0.2,beat)*(1-smoothstep(0.2,RATE,beat))
			dip=roundf(4*cast-2*wind)
	art.body(c,dip,0,0,Vector2.DOWN,0,true)
	c.draw_set_transform(Vector2(0,dip*2),0,Vector2.ONE*2)
	art.reveal.face(c,tired,false,0.23+wind*0.35,art.idle)
	for side in [-1,1]:
		var hand:=Vector2(side*21,-31+dip)
		var tip:=hand+Vector2(side*6,-37)
		if move==Move.CRESCENT:
			hand.x=side*(21-13*cross+24*open)
			tip=hand+Vector2(side*(6-32*cross+62*open),-37+25*open)
		elif move==Move.BARRAGE:
			hand+=Vector2(side*3,-11)*wind+facing*Ground.SCALE*16*cast
			tip=hand+Vector2(side*6,-37).lerp(facing*Ground.SCALE*38,cast)
		elif move==Move.FRENZY:
			var angle:float=facing.angle()+side*(1.42+maxf(0,time-FLURRY)*PI/BEAT)
			var pivot:=Vector2(0,-22)
			var dir:=Vector2.from_angle(angle)*Ground.SCALE
			hand=hand.lerp(pivot+dir*30,spin)
			tip=tip.lerp(pivot+dir*RANGE/2,spin)
			c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*2)
			if time>=FLURRY:
				for i in 9:
					var trail:=dir/Ground.SCALE
					c.draw_line(pivot,pivot+trail.rotated(-side*i*0.12)*Ground.SCALE*RANGE/2,Color(Gold,0.52-i*0.055),5)
		if cast<0.85:art.spear(c,tip*2,(tip-hand)*2.8)
		c.draw_set_transform(hand.round()*2,0,Vector2.ONE*2)
		art.piece(c,Rect2(7,39,9,7),Vector2(11,42))
	c.draw_set_transform(Vector2.ZERO)
	if wave:
		var flash:=1-smoothstep(0,0.28,wave_age)
		art.halo(c,Vector2.UP*56,36+wave_age*155,wave_age*6,flash)
		for j in 6:
			var path:=arc_points(center-c.position-ray*Ground.SCALE*j*8+Vector2.UP*18,ray)
			c.draw_polyline(path,Color(Gold,0.7-j*0.11),13)
			if j==0:c.draw_polyline(path,White,6)

func show_near_ring() -> bool:
	return false
