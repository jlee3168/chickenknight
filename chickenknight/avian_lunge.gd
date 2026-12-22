extends RefCounted

const Lightning:=preload("res://lightning_fx.gd")

const Ground:=preload("res://floor_metric.gd")
const Art:=preload("res://avian_art.gd")
const TRIGGER:=7.0*70.0
const STALK_SPEED:=42.0
const CHASE_SPEED:=235.0
const SPEED:=3700.0
const KNEEL:=0.25
const HOLD:=1.0
const RISE:=0.11
const FORWARD:=0.32
const REST:=0.85
const LANE:=20.0
const EDGE:=14.0
const REACH:=144.0
const INNER:=114.0
const WIND:=0.22
const SWEEP:=0.26
enum Phase { WALK, BOW, DASH, SLICE, RECOVER, SPIN, COMBO, BREAK }
const FloorBreak:=preload("res://avian_break.gd")
var rupture:FloorBreak
var attacks:=0
const Combo:=preload("res://avian_combo.gd")
var combo:Combo
const ThrowScene:=preload("res://avian_throw.gd")
const Awakening:=preload("res://avian_awakening.gd")
const Ascent:=preload("res://avian_ascent.gd")
const RUSH_COUNT:=5
const RushLines:=preload("res://avian_rush.gd")
var lines:RushLines
var storm:=preload("res://avian_storm.gd").new()
var tempo:=1.0
var energy:=preload("res://avian_waves.gd").new()
var released:=false
var rush:=0
const Magic:=preload("res://avian_magic.gd")
var magic_blade:=false
var cinematic
var boost:=1.0
var swept:=0.0
var spun:=false
var phase:=Phase.WALK
var time:=0.0
var start:=Vector2.ZERO
var axis:=Vector2.RIGHT
var travel:=0.0
var previous:=0.0
var committed:=false
var length:=0.0
var size:=1.0
var resolved:=false
static var turns:Array[ImageTexture]=[]
static var bodies:Array[ImageTexture]=[]
static var blade:ImageTexture
static var fist:ImageTexture
static var resting_fist:ImageTexture

func _init() -> void:
	if bodies.is_empty():
		for view in 5:turns.append(Art.spin_view(view))
		for drop in 4:bodies.append(Art.runner(drop))
		blade=ImageTexture.create_from_image(Art._sword())
		fist=Art.inverted_fist()
		var upright:=fist.get_image().duplicate()
		upright.flip_y()
		resting_fist=ImageTexture.create_from_image(upright)

func begin_rush(bird) -> void:
	boost=1.2
	size=bird.scale.x
	storm.rng.seed=hash([bird.get_parent().court.waves.run_seed,"avian storm"])
	lines=RushLines.new(bird)
	rush=1
	ready_lunge(bird)

func ready_lunge(bird) -> void:
	track(bird,true)
	released=false
	committed=false
	resolved=false
	spun=false
	enter(Phase.BOW)
	if lines:
		lines.teleport(bird,self)
		committed=true

func bow_duration() -> float:
	return 0.36 if rush>1 else KNEEL+HOLD

func walk_speed() -> float:
	return STALK_SPEED if boost==1.0 else CHASE_SPEED*boost*tempo

func recovery_rate() -> float:
	return 1.5 if boost>1 else 1.0

func enter(next:Phase) -> void:
	phase=next
	time=0

func point(distance:float) -> Vector2:
	return start+axis*distance*Ground.SCALE

# Rebase the lane at the current feet each tick. A dash after launch
# commits the knight to the last line so he cannot turn back through it.
func track(bird,closing:bool) -> void:
	start=bird.position
	travel=0
	var offset:Vector2=(bird.player.position-start)/Ground.SCALE
	if not offset.is_zero_approx():
		axis=offset.normalized()
		if absf(axis.x)>0.01:bird.mask_side=signf(axis.x)
	length=maxf(0,offset.length()-84*size) if closing else 0.0

func advance(bird,delta:float) -> bool:
	var player=bird.player
	var court=bird.get_parent().court
	# Telegraphs and trail lifetimes use the original clock, even at low HP.
	if magic_blade:
		storm.rain(bird,delta*court.boss_rate,tempo)
		if player.health<=0:return true
	if lines:
		delta*=court.boss_rate
		lines.advance(bird,delta)
		if player.health<=0:return true
	delta*=tempo
	if not energy.waves.is_empty():
		energy.advance(bird,delta)
		if player.health<=0:return true
	time+=delta*(recovery_rate() if phase==Phase.RECOVER else 1.0)
	match phase:
		Phase.WALK:
			if rush>0:
				if rush<RUSH_COUNT:
					rush+=1
					ready_lunge(bird)
				else:
					if not lines.trails.is_empty() or not lines.strikes.is_empty():return true
					lines=null
					rush=0
					cinematic=Ascent.new()
					cinematic.begin(bird)
				return true
			size=bird.scale.x
			if magic_blade and time<0.65:return true
			if attacks>=2:
				attacks=0
				rupture=FloorBreak.new(bird)
				enter(Phase.BREAK)
				return true
			var gap:=Ground.distance(player.position,bird.position)
			if gap+0.001<TRIGGER*size:
				if gap>REACH*size:return false
				if absf(player.position.x-bird.position.x)>1:bird.mask_side=signf(player.position.x-bird.position.x)
				attacks+=1
				combo=Combo.new()
				combo.begin(bird)
				enter(Phase.COMBO)
				return true
			attacks+=1
			ready_lunge(bird)
		Phase.BREAK:
			if rupture.advance(bird,delta):
				rupture=null
				enter(Phase.WALK)
		Phase.COMBO:
			if combo.advance(bird,delta):
				combo=null
				enter(Phase.WALK)
		Phase.BOW:
			if not lines:track(bird,true)
			if time>=bow_duration():
				enter(Phase.DASH)
				court.get_node("Impact").play(bird,lines!=null)
		Phase.DASH:
			if player.has_dodge_iframes():committed=true
			if not committed:track(bird,true)
			previous=travel
			travel=minf(length,travel+delta*SPEED*boost*(1.0 if lines else court.boss_rate))
			bird.position=point(travel)
			strike(bird,previous,travel,LANE)
			if cinematic:return true
			if travel>=length:
				if lines:
					lines.leave(self)
					enter(Phase.WALK)
				else:enter(Phase.SLICE)
		Phase.SLICE:
			if player.has_dodge_iframes():committed=true
			if not committed and not resolved:
				track(bird,false)
				committed=time*court.boss_rate>=RISE*FORWARD
			if time*court.boss_rate>=RISE*FORWARD:
				if magic_blade and not released:
					energy.emit(bird,axis,PI/5,REACH)
					released=true
				strike(bird,length,length+REACH*size,EDGE)
			if cinematic:return true
			if time*court.boss_rate>=RISE:
				if Ground.distance(player.position,bird.position)<=INNER*size:
					resolved=false
					spun=true
					swept=0
					enter(Phase.SPIN)
				else:enter(Phase.RECOVER)
		Phase.SPIN:
			var progress:=clampf((time*court.boss_rate-WIND)/SWEEP,0,1)
			if progress>0:
				var offset:Vector2=(player.position-bird.position)/Ground.SCALE
				var angle:=fposmod(axis.angle_to(offset)*bird.mask_side,TAU)
				if not resolved and offset.length()<=REACH*size and angle>=swept-0.09 and angle<=progress*TAU+0.09:
					resolved=true
					if not player.evaded_boss_attack():player.take_boss_damage(bird,10*boost)
				swept=progress*TAU
				if progress>=1:
					if magic_blade:energy.emit(bird,axis,PI,REACH)
					enter(Phase.RECOVER)
		Phase.RECOVER:
			if time>=REST:
				enter(Phase.WALK)
	return true

# Test the same projected strips drawn below, sweeping between physics ticks.
func strike(bird,a:float,b:float,half_width:float) -> void:
	if resolved:return
	var p=bird.player
	var local:Vector2=(p.position-start)/Ground.SCALE
	var along:=local.dot(axis)
	if along<a or along>b or absf(local.cross(axis))>half_width*size:return
	resolved=true
	if p.evaded_boss_attack() or p.phoenix_guard>0 or p.boss_hurt_left>0:return
	if lines:
		p.take_boss_damage(bird,9*boost)
		return
	storm.strikes.clear()
	storm.delay=0.5
	cinematic=ThrowScene.new()
	cinematic.begin(bird)
	p.take_boss_damage(bird,14*boost)

func strip(canvas,a:float,b:float,half_width:float,color:Color) -> void:
	if a>=b:return
	var n:=axis.orthogonal()*half_width*size*Ground.SCALE
	var pts:=PackedVector2Array([point(a)-n,point(b)-n,point(b)+n,point(a)+n])
	canvas.draw_colored_polygon(pts,color)
	pts.append(pts[0])
	canvas.draw_polyline(pts,Color("ffb899"),1.5)

func warning(canvas,at:Vector2,color:Color) -> void:
	if phase in [Phase.WALK,Phase.COMBO]:
		canvas.draw_set_transform(at,0,Ground.SCALE)
		canvas.draw_arc(Vector2.ZERO,TRIGGER*size,0,TAU,128,Color("ffd76eaa"),2)
		canvas.draw_set_transform(Vector2.ZERO)
		if combo:combo.warning(canvas,at,color)
	elif phase in [Phase.BOW,Phase.DASH,Phase.SLICE]:
		strip(canvas,travel,length,LANE,color)
		strip(canvas,length,length+REACH*size,EDGE,color)
		if phase==Phase.DASH:
			strip(canvas,previous,travel,LANE,Color("ff4b32"))
		canvas.draw_circle(point(length),4,Color("fff3bc"))
		if rush==0 and phase in [Phase.DASH,Phase.SLICE]:
			canvas.draw_set_transform(point(length),0,Ground.SCALE)
			canvas.draw_circle(Vector2.ZERO,INNER*size,Color("ffdb423d"))
			canvas.draw_arc(Vector2.ZERO,INNER*size,0,TAU,80,Color("ffe04d"),3)
			canvas.draw_set_transform(Vector2.ZERO)
	elif phase==Phase.SPIN:
		canvas.draw_set_transform(at,0,Ground.SCALE)
		canvas.draw_circle(Vector2.ZERO,REACH*size,color)
		canvas.draw_set_transform(Vector2.ZERO)

# Bring the trailing sword around at ground level before cutting upward.
func blade_vector(u:float,side:float) -> Vector2:
	var turn:=PI*(1.0-minf(1.0,u/FORWARD))
	var lift:=maxf(0.0,(u-FORWARD)/(1.0-FORWARD))
	var ground:=axis.rotated(side*turn)*Ground.SCALE
	var high:=Vector2(side*0.30*absf(axis.y),-1).normalized()
	return ground*REACH*cos(lift*PI/2)+high*REACH*sin(lift*PI/2)+Vector2.DOWN*24*(1-lift)

# The accelerating beat resolves to a steady flare for the final tenth of a second.
func eye_power(u:=clampf(time/(KNEEL+HOLD),0,1)) -> float:
	var beat:=0.5-0.5*cos(TAU*(u+1.8*u*u))
	return maxf(0.12+0.22*u+(0.35+0.31*u)*beat,smoothstep(0.88,0.92,u))

func draw_charge(bird,drop:int,charge:=clampf(time/(KNEEL+HOLD),0,1)) -> void:
	var power:=eye_power(charge)
	var flicker:=floori(time*18)
	for side in [-1,1]:
		var eye:=Vector2(Art.visor_pixel(drop,side,13,7))*2+Vector2(-54,-103)
		bird.draw_circle(eye,6+power*7,Color(1,0,0.04,0.19*power))
		bird.draw_circle(eye,3+power*4,Color(1,0.01,0.02,0.36*power))
		if power>0.44:
			Lightning.arc(bird,eye,eye+Vector2(side*(12+15*power),-9),flicker+side,3,power,4)
		for x in range(12,16):
			var at:=Vector2(Art.visor_pixel(drop,side,x,7))*2+Vector2(-55,-104)
			bird.draw_rect(Rect2(at,Vector2(2,2)),Color(power,0,0.02))
		bird.draw_rect(Rect2(eye-Vector2.ONE,Vector2(2,2)),Color("ff2929").lerp(Color("fff6d7"),power)*Color(1,1,1,power))

func draw(bird,impact:bool) -> void:
	if cinematic:
		cinematic.draw(bird,impact)
		return
	if magic_blade and phase==Phase.WALK:
		Magic.idle(bird,self,impact)
		return
	var rate:float=bird.get_parent().court.boss_rate
	if rupture:
		rupture.draw(bird,self,impact)
		return
	if combo:
		combo.draw(bird,self,impact)
		return
	if phase==Phase.SPIN:
		draw_spin(bird,rate,impact)
		return
	var drop:=3
	var swing:=0.0
	var reset:=0.0
	match phase:
		Phase.BOW:drop=mini(3,int(time*4/KNEEL))
		Phase.DASH:drop=2
		Phase.SLICE:
			swing=floorf(time*rate/RISE*6)/6.0
			drop=roundi(2*(1-swing))
		Phase.RECOVER:
			drop=0
			reset=floorf(smoothstep(0.24,REST,time)*7)/7
			swing=1-reset
	if phase==Phase.RECOVER and spun:
		draw_turn(bird,lerp_angle(axis.angle(),PI/2,reset))
	else:
		bird.draw_set_transform(Vector2.ZERO,0,Vector2(bird.mask_side,1))
		bird.draw_texture_rect(bodies[drop],Rect2(-55,-104,110,108),false)
		if phase==Phase.BOW and not impact:draw_charge(bird,drop,time/bow_duration())
		bird.draw_set_transform(Vector2.ZERO)
	var side:float=bird.mask_side
	var rest:=Vector2(side*134,52)
	var grip:=axis*Ground.SCALE*38+Vector2(0,-25)
	var vector:=blade_vector(swing,side)
	if phase==Phase.BOW:
		grip.y-=10*(3-drop)
	elif phase==Phase.SLICE:
		grip.y-=55*smoothstep(FORWARD,1.0,swing)
		if not impact:
			for i in 5:
				var u:=maxf(0,swing-i*0.075)
				var trail:=axis*Ground.SCALE*38+Vector2(0,-25-55*smoothstep(FORWARD,1.0,u))
				var tip:=trail+blade_vector(u,side)
				bird.draw_line(trail,tip,Color(0.84,0.92,1,0.48-i*0.08),16-i*3)
				if i>0:bird.draw_line(tip,grip+vector,Color("eaf6ff99"),2)
	elif phase==Phase.RECOVER:
		grip=grip.lerp(Vector2(6*side,-52),reset)
		grip.y-=55*(1-reset)
		vector=blade_vector(1,side).slerp(rest,reset)
		if spun:
			vector=(axis*Ground.SCALE*REACH).slerp(rest,reset)
			grip=Vector2(0,-43).lerp(Vector2(6*side,-52),reset)
	draw_grip(bird,grip,vector)

func draw_turn(bird,angle:float) -> void:
	var index:=posmod(roundi((PI/2-angle)/(PI/4)),8)
	var view:=mini(index,8-index)
	bird.draw_set_transform(Vector2.ZERO,0,Vector2(-1 if index>4 else 1,1))
	bird.draw_texture_rect(turns[view],Rect2(-51,-104,102,108),false)
	bird.draw_set_transform(Vector2.ZERO)

func draw_spin(bird,rate:float,impact:bool) -> void:
	var side:float=bird.mask_side
	var wind:=smoothstep(0,WIND,time*rate)
	var turn:=floorf(swept*12/TAU)*TAU/12
	var facing:=axis.rotated(side*turn)
	var vector:=blade_vector(1,side).slerp(facing*Ground.SCALE*REACH,wind)
	var grip:Vector2=(axis*Ground.SCALE*38+Vector2.UP*80).lerp(Vector2.UP*43,wind)
	if swept>0 and not impact:
		for i in 10:
			var ray:=axis.rotated(side*maxf(0,turn-i*0.12))*Ground.SCALE
			bird.draw_line(grip,grip+ray*REACH,Color(0.82,0.89,1,0.5-0.048*i),15-i)
	if facing.y<0:draw_grip(bird,grip,vector)
	draw_turn(bird,lerp_angle(PI/2,axis.angle(),wind)+side*turn)
	if facing.y>=0:draw_grip(bird,grip,vector)

func draw_grip(bird,grip:Vector2,vector:Vector2,resting:=false,visible_length:=146.0) -> void:
	var along:=vector.normalized()
	bird.draw_set_transform(grip,vector.angle(),Vector2(vector.length()/144,1))
	bird.draw_texture_rect_region(blade,Rect2(-18,-26,18+visible_length,54),Rect2(0,0,(18+visible_length)/2,27))
	bird.draw_set_transform(Vector2.ZERO)
	if magic_blade:
		if not bird.get_parent().court.impact_frame:
			Magic.arc(bird,grip+along*17,grip+along*minf(visible_length,vector.length()),5,roundi(time*16))
		Magic.gesture(bird,self,grip,vector)
		return
	# Keep knuckles down in screen space, even as the sword rotates.
	for offset in [-8,8]:
		var hand:Vector2=grip+along*offset
		bird.draw_texture_rect(resting_fist if resting else fist,Rect2(hand.round()-Vector2(9,7),Vector2(18,14)),false)
