extends RefCounted

const Ground:=preload("res://floor_metric.gd")
const Knight:=preload("res://avian_lunge.gd")
const FX:=preload("res://lightning_fx.gd")
const BLADE:=55.0
const EXTENSION:=17.0+BLADE
const REACH:=EXTENSION*2.0
const COMBO_SPEED:=1.55
const SLAM_WIDTH:=52.0
const READY:=0.72
const CUT:=0.20
const Combo:=preload("res://avian_combo.gd")
const FAR:=260.0
const IMPACT_RADIUS:=72.0
enum Phase { IDLE, BOW, DASH, SLICE, RECOVER, COMBO }
var cut_index:=0
var slam:=false
var impact_point:=Vector2.ZERO
var prior_angle:=0.0
var phase:=Phase.IDLE
var time:=0.0
var axis:=Vector2.DOWN
var remaining:=0.0
var resolved:=false
var foot_lift:=0.0
const STEP_TIME:=0.30
const STANDOFF:=64.0

func enter(next:Phase):
	phase=next
	time=0

func step(bird,dt:float):
	var p=bird.player
	if phase==Phase.COMBO:dt*=COMBO_SPEED
	time+=dt
	match phase:
		Phase.IDLE:
			if time<READY:return
			var distance:=Ground.distance(bird.position,p.position)
			if distance>=FAR:enter(Phase.BOW)
			elif distance<=REACH:begin_combo(bird)
			else:bird.position=Ground.advance(bird.position,p.position,110*dt)
		Phase.COMBO:
			combo_step(bird,dt)
		Phase.BOW:
			var gap:Vector2=(p.position-bird.position)/Ground.SCALE
			if not gap.is_zero_approx():axis=gap.normalized()
			remaining=maxf(0,gap.length()-REACH*0.6)
			if time>=Knight.KNEEL+Knight.HOLD:
				if gap.length()<FAR:
					phase=Phase.IDLE
					return
				slam=false
				resolved=false
				enter(Phase.DASH)
				bird.get_parent().court.get_node("Impact").play(bird)
		Phase.DASH:
			var travel:=minf(remaining,Knight.SPEED*dt)
			strike(bird,travel,Knight.LANE)
			bird.position+=axis*Ground.SCALE*travel
			remaining-=travel
			if remaining<=0:enter(Phase.SLICE)
		Phase.SLICE:
			if time>=CUT*Knight.FORWARD:strike(bird,REACH,Knight.EDGE)
			if time>=CUT:enter(Phase.RECOVER)
		Phase.RECOVER:
			if time>=Knight.REST:enter(Phase.IDLE)

func begin_combo(bird):
	foot_lift=0
	cut_index=0
	resolved=false
	slam=false
	aim(bird)
	enter(Phase.COMBO)

func aim(bird):
	var gap:Vector2=(bird.player.position-bird.position)/Ground.SCALE
	if not gap.is_zero_approx():axis=gap.normalized()
	impact_point=axis*clampf(gap.length(),58,REACH)*Ground.SCALE

func progress(at:float) -> float:
	return clampf((at-Combo.WIND[cut_index])/Combo.ACTIVE[cut_index],0,1)

func sweep(u:float) -> float:
	return axis.angle()+lerpf(-Combo.HALF_ARC,Combo.HALF_ARC,u)*(1 if cut_index==0 else -1)

func approach(bird,dt:float):
	var wind:float=Combo.WIND[cut_index]
	var start:=wind-STEP_TIME
	var end:=wind-0.025
	var u:=smoothstep(start,end,time)
	var prior:=smoothstep(start,end,time-dt)
	foot_lift=0
	if u>prior:
		var gap:Vector2=(bird.player.position-bird.position)/Ground.SCALE
		# Commit the last part of the stride so a lateral dash still works.
		if time-dt<wind-0.14:aim(bird)
		var reach:=285.0 if bird.veyra.stage_four else 220.0
		if cut_index==2:reach+=64
		var advance:=minf(reach*(u-prior),maxf(0,gap.dot(axis)-STANDOFF))
		if advance>0:
			bird.position=bird.get_parent().court.constrain(bird.position+axis*Ground.SCALE*advance)
			foot_lift=roundf(5*sin(PI*u))*(-1 if cut_index==1 else 1)
		impact_point=axis*clampf(gap.dot(axis)-advance,58,REACH)*Ground.SCALE
	elif time<start:aim(bird)

func combo_step(bird,dt:float):
	approach(bird,dt)
	var p=bird.player
	var u:=progress(time)
	if cut_index<2:
		var local:Vector2=(p.position-bird.position)/Ground.SCALE
		var offset:=axis.angle_to(local)*(1 if cut_index==0 else -1)
		var crossed:=(offset+Combo.HALF_ARC)/(2*Combo.HALF_ARC)
		if not resolved and u>0 and local.length()<=REACH and crossed>=progress(time-dt) and crossed<=u:
			resolved=true
			if not p.evaded_boss_attack():p.take_boss_damage(bird,9)
		if u>=1:
			prior_angle=sweep(1)
			cut_index+=1
			resolved=false
			time=0
	elif u>=1:
		slam=true
		enter(Phase.RECOVER)
		var local:Vector2=(p.position-bird.position)/Ground.SCALE
		var end:=impact_point/Ground.SCALE
		var nearest:=axis*clampf(local.dot(axis),0,end.length())
		if local.distance_to(nearest)<=SLAM_WIDTH or local.distance_to(end)<=IMPACT_RADIUS:
			if not p.evaded_boss_attack():p.take_boss_damage(bird,17)

func strike(bird,distance:float,width:float):
	if resolved or distance<=0:return
	var player=bird.player
	var local:Vector2=(player.position-bird.position)/Ground.SCALE
	if local.dot(axis)<0 or local.dot(axis)>distance or absf(local.cross(axis))>width:return
	resolved=true
	if not player.evaded_boss_attack():player.take_boss_damage(bird,14)

func warning(canvas,at:Vector2,color:Color):
	if phase==Phase.IDLE:
		canvas.draw_set_transform(at,0,Ground.SCALE)
		canvas.draw_arc(Vector2.ZERO,FAR,0,TAU,96,Color("ffd76e"),2)
		canvas.draw_set_transform(Vector2.ZERO)
	if phase==Phase.COMBO:
		canvas.draw_set_transform(at,0,Ground.SCALE)
		if cut_index<2:
			var pts:=PackedVector2Array([Vector2.ZERO])
			for i in 49:
				pts.append(Vector2.from_angle(sweep(lerpf(progress(time),1,i/48.0)))*REACH)
			canvas.draw_colored_polygon(pts,color)
		else:
			var end:=impact_point/Ground.SCALE
			canvas.draw_line(Vector2.ZERO,end,color,2*SLAM_WIDTH)
			canvas.draw_circle(Vector2.ZERO,SLAM_WIDTH,color)
			canvas.draw_circle(end,IMPACT_RADIUS,color)
		canvas.draw_set_transform(Vector2.ZERO)
	if phase not in [Phase.BOW,Phase.DASH,Phase.SLICE]:return
	var end:=at+axis*remaining*Ground.SCALE
	if remaining>0:
		var n:=axis.orthogonal()*Knight.LANE*Ground.SCALE
		canvas.draw_colored_polygon([at-n,end-n,end+n,at+n],color)
	var edge:=axis.orthogonal()*Knight.EDGE*Ground.SCALE
	var tip:=end+axis*REACH*Ground.SCALE
	canvas.draw_colored_polygon([end-edge,tip-edge,tip+edge,end+edge],color)

# Shift the shoulders over the planted talons through windup and follow-through.
func weight_shift() -> float:
	if phase==Phase.RECOVER and slam:
		return axis.x*(1-smoothstep(0.12,0.55,time))
	if phase!=Phase.COMBO:return 0.0
	var wind:=smoothstep(0,Combo.WIND[cut_index],time)
	var u:=progress(time)
	var lead:=1.0 if axis.y>=0 else -1.0
	if cut_index==2:
		return lerpf(lead,-0.45*axis.x,wind)+1.45*axis.x*u
	var direction_sign:=lead if cut_index==0 else -lead
	return direction_sign*((wind if cut_index==0 else 1.0)-2*smoothstep(0,1,u))

func crouch() -> float:
	match phase:
		Phase.COMBO:return progress(time) if cut_index==2 else 0.5*sin(progress(time)*PI)
		Phase.RECOVER:return 1.0-smoothstep(0.12,0.55,time) if slam else 0.0
		Phase.BOW:return smoothstep(0,Knight.KNEEL,time)
		Phase.DASH:return 1.0
		Phase.SLICE:return 1.0-smoothstep(0,CUT,time)
	return 0.0

func eyes(canvas,drop:float):
	if phase not in [Phase.BOW,Phase.COMBO]:return
	var u:=minf(1,time/(Combo.WIND[cut_index] if phase==Phase.COMBO else Knight.KNEEL+Knight.HOLD))
	var power:=maxf(smoothstep(0.82,0.98,u),u*(0.65-0.35*cos(TAU*(u+2*u*u))))
	for side in [-1,1]:
		var eye:=Vector2(32+side*4.5,27+drop)
		canvas.draw_circle(eye,5,Color(FX.RED,0.48*power))
		canvas.draw_rect(Rect2(eye-Vector2(2,1),Vector2(4,2)),FX.RED.lerp(Color.WHITE,power))
		if power>0.4:FX.arc(canvas,eye,eye+Vector2(side*13,-5),int(time*20),1.5,power)

# The bronze blade swings from a trailing guard through the projected attack lane.
func direction(u:float) -> Vector2:
	var side:=1.0 if axis.x>=0 else -1.0
	var turn:=PI*(1.0-minf(1,u/Knight.FORWARD))
	var high:=smoothstep(Knight.FORWARD,1,u)
	return axis.rotated(side*turn)*Ground.SCALE*cos(high*PI/2)+Vector2(side*0.22,-1)*sin(high*PI/2)

func weapon(canvas,origin:Vector2,idle_hand:Vector2,idle_angle:float) -> Vector2:
	if phase==Phase.COMBO or (phase==Phase.RECOVER and slam):
		return combo_weapon(canvas,origin,idle_hand,idle_angle)
	var u:=clampf(time/CUT,0,1) if phase==Phase.SLICE else 1.0 if phase==Phase.RECOVER else 0.0
	var blend:=smoothstep(0,0.45,time) if phase==Phase.BOW else 1.0-smoothstep(0.13,Knight.REST,time) if phase==Phase.RECOVER else 1.0
	var v:=direction(u)
	var hand:=idle_hand.lerp(Vector2(32,52+9*crouch())+v*17,blend).round()
	if phase==Phase.SLICE:
		for i in 6:
			var trail:=direction(maxf(0,u-i*0.045))
			canvas.draw_line(hand,hand+trail*BLADE,Color(1,0.08,0.06,0.55-i*0.08),5)
	if phase==Phase.DASH:
		FX.arc(canvas,hand,hand-axis*Ground.SCALE*75,int(time*30),2.5)
	canvas.weapon_transform(origin+hand,lerp_angle(idle_angle,v.angle(),blend),Vector2(lerpf(1,v.length(),blend),1))
	return hand

func combo_weapon(canvas,origin:Vector2,idle_hand:Vector2,idle_angle:float) -> Vector2:
	var recovering:=phase==Phase.RECOVER
	var u:=1.0 if recovering else progress(time)
	var wind:=smoothstep(0,Combo.WIND[cut_index]*0.78,time)
	var blend:=1-smoothstep(0.18,Knight.REST,time) if recovering else wind if cut_index==0 else 1.0
	var pivot:=Vector2(32,52)
	var v:=Vector2.from_angle(lerp_angle(prior_angle,sweep(u),wind) if cut_index==1 else sweep(u))*Ground.SCALE
	if cut_index==2:
		# At impact the blade tip and bolt share the same projected floor point.
		var raised:=Vector2(0.18,-1)
		var end:=impact_point/2-origin
		var landed:=(end-Vector2(32,58))/EXTENSION
		# Keep the blade visible when the target projects directly behind the hilt.
		if landed.length()<0.42:
			landed=Vector2(0.42 if axis.x>=0 else -0.42,landed.y)
		var lowered:=end-landed*EXTENSION
		v=landed if recovering else (Vector2.from_angle(prior_angle)*Ground.SCALE).lerp(raised,wind)
		if u>0:
			var angle:=lerp_angle(raised.angle(),landed.angle(),u)
			v=Vector2.from_angle(angle)*lerpf(1,landed.length(),u)
			pivot=pivot.lerp(lowered,u)
	else:
		if u>0:
			for i in 9:
				var ray:=Vector2.from_angle(sweep(maxf(0,u-i*0.023)))*Ground.SCALE
				canvas.draw_line(pivot+ray*17,pivot+ray*EXTENSION,Color(1,0.08,0.06,0.58-i*0.064),5)
	var hand:=idle_hand.lerp(pivot+v*17,blend).round()
	canvas.weapon_transform(origin+hand,lerp_angle(idle_angle,v.angle(),blend),Vector2(lerpf(1,v.length(),blend),1))
	return hand

func charged_blade(canvas):
	if phase!=Phase.RECOVER:return
	var fade:=1-smoothstep(0.38,Knight.REST,time)
	for side in [-1,1]:
		FX.arc(canvas,Vector2(5,0),Vector2(BLADE,0),int(time*24)+side,1.6,fade,side*4)

func lightning(canvas):
	if not slam or phase!=Phase.RECOVER or time>=0.44:return
	var at:=impact_point/2
	var fade:=1-smoothstep(0.04,0.44,time)
	FX.strike(canvas,at,int(time*24),fade)
	canvas.draw_set_transform(at,0,Ground.SCALE)
	canvas.draw_arc(Vector2.ZERO,IMPACT_RADIUS*0.5,0,TAU,48,Color(FX.RED,fade),2)
	canvas.draw_set_transform(Vector2.ZERO)
