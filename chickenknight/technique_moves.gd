extends Node2D

const M:=preload("res://descent_mutations.gd")
const Book:=preload("res://patron_book.gd")
const Ground:=preload("res://floor_metric.gd")
const THRUST_TIME:=0.15
const RECOVERY:=0.12
const DISTANCE:=128.0
const CHARGE_TIME:=1.0
const PIERCE_COOLDOWN:=5.0
const CHARGE_COOLDOWN:=10.0
var pierce_delay:=0.0
var charge_delay:=0.0

@onready var p:=get_parent()
var lunge_left:=0.0
var start:=Vector2.ZERO
var axis:=Vector2.RIGHT
var damage:=0.0
var struck:={}
var reflected:={}
var lane:=PackedVector2Array()
var winding_up:=false
var power:=0.0
var charge_clock:=0.0
var released:=false
var custom:=false
func _ready() -> void:
	process_physics_priority=-1
	set_physics_process(not p.opponent)

func reset() -> void:
	cancel()
	pierce_delay=0
	charge_delay=0

func cancel() -> void:
	p.forge.carry=-1
	lunge_left=0
	struck.clear()
	lane.clear()
	winding_up=false
	queue_redraw()

func _physics_process(delta:float) -> void:
	if not p.is_physics_processing() or p.health<=0 or p.battlefield().cleared:
		if charging() or lunge_left>0:cancel()
		p.pending_technique=-1
		return
	pierce_delay=maxf(0,pierce_delay-delta)
	charge_delay=maxf(0,charge_delay-delta)
	var slot:int=p.pending_technique
	p.pending_technique=-1
	if p.relic.grounded() or p.relic.on(p.H.WING):return
	if slot<0 or p.forge.arc_time>0 or p.dash_left>0 or p.stun_left>0 or lunge_left>0:return
	if not p.battlefield().get_node("Dagger").taken:return
	# Descent retains its armory moves and the original modifiers for those moves.
	if p.patrons and p.patrons.enabled and not p.patrons.c.descent.enabled:
		var k:=slot+1
		var i:int=p.patrons.slots[k]
		if i>=0:
			if (pierce_delay if k==1 else charge_delay)>0.000001 or charging():return
			if k==1:pierce_delay=PIERCE_COOLDOWN
			else:charge_delay=CHARGE_COOLDOWN
			var direction:Vector2=p.movement_input().normalized()
			if direction.is_zero_approx():direction=p.last_direction
			p.patrons.techniques.cast(i,k,direction)
			return
	if slot==1 and p.forge.away:
		p.forge.away=false
		p.forge.reel(p.forge.weapon+Vector2.UP*9,p.damage*2,0)
		return
	if slot==0 and (pierce_delay<=0.000001 or p.forge.retrace>0):
		if p.forge.slots[4]==M.HALF and charging():
			p.forge.carry=power
			charge_delay=CHARGE_COOLDOWN
		if p.forge.slots[4]==M.CANCEL:p.cooldown=0
		var aim:Vector2=p.movement_input().normalized()
		lunge(p.last_direction if aim.is_zero_approx() else aim)
	elif slot==1 and charge_delay<=0.000001:
		if p.forge.slots[4]==M.CANCEL:p.cooldown=0
		charge()

func _wind_down() -> void:
	p.slash_left=0
	p.get_node("Slash").queue_redraw()
	winding_up=false
	queue_redraw()

func lunge(aim:Vector2) -> void:
	if p.forge.retrace<=0:pierce_delay=PIERCE_COOLDOWN
	_wind_down()
	p._face(aim)
	p.last_direction=aim
	p._roll_attack()
	damage=p.slash_damage()*1.5*technique_scale(1)
	axis=(aim/Ground.SCALE).normalized()
	start=p.position
	reflected.clear()
	lunge_left=THRUST_TIME+RECOVERY
	custom=p.forge.slots[1]>=0 or p.forge.away
	if custom:p.forge.begin_pierce(self,p.forge.retrace>0)
	else:p.forge.register(1)
	struck.clear()
	p.get_node("Standing").hide()
	p.get_node("Runner").show()
	p.get_node("Dash").hide()

func advance_lunge(delta:float) -> void:
	if custom:
		p.forge.advance_pierce(self,delta)
		return
	var previous:=lunge_left
	lunge_left=maxf(0,lunge_left-delta)
	queue_redraw()
	var frame:=clampi(int((THRUST_TIME+RECOVERY-lunge_left)*6/THRUST_TIME),0,5)
	p.get_node("Runner").frame=(p.FRAMES_PER_DIRECTION if p.facing_right else 0)+[0,3,3,5,6,0][frame]
	if previous<=RECOVERY:
		lane.clear()
		if lunge_left==0:p.move(Vector2.ZERO,delta)
		return
	var before:Vector2=p.position
	var t0:=clampf((previous-RECOVERY)/THRUST_TIME,0,1)
	var t1:=maxf(0,(lunge_left-RECOVERY)/THRUST_TIME)
	var step:=DISTANCE*(t0*t0-t1*t1)
	# Stop at the first obstacle rather than letting the wall slide bend the thrust.
	var pieces:=ceili(step/4)
	for i in pieces:
		var next:Vector2=p.position+axis*Ground.SCALE*step/pieces
		if p._bounded(next).distance_to(next)>0.01:
			lunge_left=RECOVERY
			break
		p.position=next
	var from:Vector2=before+Vector2.UP*10
	var tip:Vector2=p.position+Vector2.UP*10+axis*Ground.SCALE*22
	var side:Vector2=axis.orthogonal()*Ground.SCALE*12*p.reach
	lane=PackedVector2Array([from-side,tip-side,tip+side,from+side])
	# Sweep only the strip crossed this tick. Never hit a target twice per lunge.
	if p.patrons:p.patrons.stance=1
	p._attack_override=damage
	var court:Node=p.battlefield()
	if court.waves.active:
		var contacts:={}
		court.waves.slash(lane,0.0,struck,contacts)
		struck.merge(contacts)
	elif struck.is_empty() and p._hit_sector(lane):
		struck["boss"]=true
	p._attack_override=-1
	if p.patrons:p.patrons.stance=0
	if p.relic.on(p.H.MIRROR) and p.is_physics_processing():
		var copy:=lane.duplicate()
		for i in copy.size():copy[i]+=p.relic.double_at-p.position
		p.orbit._strike(Vector2.ZERO,0,damage*0.6/p.damage,-1,reflected,copy)
	if lunge_left<=RECOVERY and p.is_physics_processing():
		if p.patrons:p.patrons.travel(start,p.position,1,struck)
		p._displace(Vector2.ZERO)
		p.forge.finish_carry()

func charge() -> void:
	if charging():return
	_wind_down()
	winding_up=true
	charge_clock=0.0
	p.forge.wind=0
	p.forge.delay=0
	power=0
	released=false

func charging() -> bool:
	return winding_up

func charge_size(amount:float) -> float:
	return 1.0+0.75*maxf(0,amount)

func technique_scale(k:int) -> float:
	if k not in [1,2]:return 1.0
	return 1.0+p.sets.bonus("pierce" if k==1 else "charge")/100.0

func charge_power(amount:float) -> float:
	return 1.0 if amount<0 else (1.0+2.0*amount)*technique_scale(2)

func advance_charge(delta:float) -> void:
	charge_clock+=delta
	if not Input.is_action_pressed(p.COMBAT_ACTIONS[2]):released=true
	if not released:
		power=minf(1.0,power+delta/CHARGE_TIME)
		p.forge.charging(delta)
	elif p.cooldown<=0 or p.forge.slots[4]==M.AMBI:
		winding_up=false
		charge_delay=CHARGE_COOLDOWN
		p.forge.release(power)
	queue_redraw()

func _draw() -> void:
	if lunge_left>0:_smear()
	if charging():_charge_ring()

func _smear() -> void:
	var ink:=Book.tint(p.patrons.slots[1]) if p.patrons and p.patrons.slots[1]>=0 else Color("6bdbff")
	var forward:=axis*Ground.SCALE
	var crosswise:=axis.orthogonal()*Ground.SCALE
	var center:=Vector2.UP*10
	var fade:=minf(1,lunge_left/RECOVERY)
	var length:=minf(80,Ground.distance(start,p.position))
	var runner:Sprite2D=p.get_node("Runner")
	var source:=Rect2(runner.frame*64,0,64,64)
	for i in [3,2,1]:
		var offset:Vector2=(runner.position-forward*length*i*0.26).round()
		draw_texture_rect_region(runner.texture,Rect2(offset-Vector2(32,32),Vector2(64,64)),source,Color(0.55,0.9,1.0,fade*0.12*(4-i)))
	# A foreshortened spear with a split guard and two receding chevrons.
	var tip:=center+forward*(6+22*fade)
	for side in [-1,1]:
		var normal:Vector2=crosswise*side*p.reach*fade
		var wing:=center-forward*8+normal*12
		var travel:=1-clampf((lunge_left-RECOVERY)/THRUST_TIME,0,1)
		var chip:=center-forward*(length*0.45)+normal*(10+travel*12)
		draw_line(chip,chip-forward*(6+11*travel),Color(ink,fade*0.82),2)
		draw_line(wing,wing-forward*(8+14*travel),Color(ink,fade*0.55),1.5)
		draw_colored_polygon([tip,wing,center-forward*length],Color(ink,0.68*fade))
		draw_colored_polygon([tip,center+normal*6,center-forward*16],Color("fffde5",fade))
		draw_line(wing,center-forward*2,Color(ink,fade),2)
		for j in 2:
			var base:=center-forward*length*(0.38+j*0.44)
			draw_line(base+normal*5,base+normal*15-forward*7,Color(ink,fade*(0.8-j*0.3)),2)

func burst(canvas:Node2D,r:float,t:float,ink:Color) -> void:
	var front:=r*(1.0-0.8*pow(1.0-t,3))
	var fade:=1.0-t
	canvas.draw_circle(Vector2.ZERO,r,Color(ink,0.18*fade))
	canvas.draw_arc(Vector2.ZERO,r,0,TAU,64,Color(ink,fade),2)
	canvas.draw_arc(Vector2.ZERO,front,0,TAU,64,Color("fff6d8",fade),1+4*fade)
	for j in 8:
		var d:=Vector2.from_angle(j*TAU/8+t*0.48)
		var n:=d.orthogonal()*(2+4*fade)
		var base:=d*front*0.8
		var tip:=d*r
		var flake:=d*(front+6+sin(j*9.0)*4)
		canvas.draw_line(flake,flake+d*6*fade,Color("fff8d2",fade),1.5)
		canvas.draw_colored_polygon([tip,base+n,d*front*0.25,base-n],Color(ink,fade))
		canvas.draw_colored_polygon([tip,base+n*0.55,d*front*0.42],Color("fffce6",fade))

func _charge_ring() -> void:
	var radius:float=p.SLASH_RADIUS*p.reach*charge_size(power)
	var ink:=Book.tint(p.patrons.slots[2]) if p.patrons and p.patrons.slots[2]>=0 else Color("ffbd4d")
	var gold:=ink.lerp(Color("fffacb"),power)
	draw_set_transform(Vector2.UP*10,0,Ground.SCALE)
	draw_circle(Vector2.ZERO,radius,Color(ink,0.05+power*0.09))
	draw_arc(Vector2.ZERO,radius,0,TAU,64,Color(ink,0.63),2)
	if power>0:draw_arc(Vector2.ZERO,radius,-PI/2,power*TAU-PI/2,64,gold,4)
	for i in 8:
		var dir:=Vector2.from_angle(i*TAU/8+charge_clock*1.35+power*0.5)
		var wind:=fposmod(charge_clock*1.4+i*0.37,1.0)
		var mote:=dir.rotated(-0.4)*(radius*(1.14-0.55*wind))
		draw_circle(mote,1.0+1.3*power,Color(gold,sin(wind*PI)))
		if power>=0.999:
			draw_line(dir*(radius+5),dir*(radius+10+3*sin(charge_clock*12)),gold,1.5)
		var side:=dir.orthogonal()*(2+power*3)
		var base:=dir*(radius-4)
		draw_colored_polygon([dir*(radius+4),base+side,dir*radius*(0.82-0.42*power),base-side],gold)
		draw_arc(Vector2.ZERO,radius*0.68,dir.angle()+0.1,dir.angle()+0.62,10,Color(ink,0.8),2)
	draw_set_transform(Vector2.ZERO)
