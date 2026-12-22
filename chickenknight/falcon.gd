extends "res://crow_art.gd"

# Local origin between the talons, like the other arena bosses.
const Clock := preload("res://pose_clock.gd")
const DOWN := Color("fff0c8")
const BUFF := Color("e8c894")
const FAWN := Color("ad8062")
const GOLD := Color("f4ab32")
const LIGHT := Color("ffde68")
const BRONZE := Color("aa5426")
const WRAP := Color("fffae4")
const FOLD := Color("aab5bf")
const RED := Color("b33335")
const FIRE := Color("ff6540")
const WINE := Color("631f35")
const RIM := Color("829eb9")
const PERIOD := 48
var elapsed := 0.0
const Ground:=preload("res://floor_metric.gd")
const BODY_SCALE:=0.90
const Grapple:=preload("res://falcon_grapple.gd")
const SNAP_KICKS:=[7,13]
const SPIN_KICK:=[12]
const THROW:=[8]
const SHOOT:=[11]
const STRAIGHT:=[6,10,18]
const UPPERCUT:=[6,10,16]
const Rain:=preload("res://falcon_rain.gd")
enum Turn { FIRST, LEFT, RIGHT, STORM }
enum Move { BOX, KICK, GRAB }
var turn:=Turn.FIRST
var move:=Move.BOX
const Slam:=preload("res://falcon_slam.gd")
var slam:Slam
var rain:Rain
var second_attack:bool:
	get:return turn in [Turn.LEFT,Turn.RIGHT]
var blink_from:=Vector2.ZERO
var flash_time:=0.0
var recovering:=0.0
var contacts:Array:
	get:
		if move==Move.KICK:return SPIN_KICK if second_attack else SNAP_KICKS
		if move==Move.GRAB:return SHOOT if second_attack else THROW
		return UPPERCUT if second_attack else STRAIGHT
const REACH:=[135.0,144.0,184.0]
const MELEE_RATE:=1.12
const WIDTH:=[21.0,21.0,29.0]
const DAMAGE:=[4.0,4.0,10.0]
const END:=32
const Kick:=preload("res://falcon_roundhouse.gd")
var kick:Kick
var phase:=1
var boxing:=false
var combo:=false
var direction:=Vector2.DOWN
var facing:=1.0
var debug_hitbox:=false
var stride:=0.0
var punch:=-1
var extension:=0.0
var step_lift:=0.0
var coil:=0.0
var recoil:=0.0
var rise:=0.0

func style() -> String:
	return "Boxing" if phase==1 else "Taekwondo" if phase==2 else "Judo & Wrestling"

func enter_phase(b,next:int) -> void:
	var prior:=phase
	if next==phase or b.health<=0:return
	phase=next
	combo=false
	reset_cycle()
	elapsed=0
	if next>prior and not b.get_parent().intro:
		if next==2:kick=Kick.new()
		elif next==3:kick=Grapple.new()
		if kick:kick.begin(b)
	queue_redraw()

func _input(event:InputEvent) -> void:
	if kick is Grapple and event is InputEventKey and (event.keycode==KEY_E or event.physical_keycode==KEY_E):
		kick.key(event)
		get_viewport().set_input_as_handled()

func reach(i:int) -> float:
	if move==Move.KICK:return 130 if second_attack else 101+i*17
	if move==Move.GRAB:return 70 if second_attack else 60
	return 106.0 if second_attack and i==2 else REACH[i]

func width(i:int) -> float:
	if move==Move.KICK:return 42 if second_attack else 24
	if move==Move.GRAB:return 30 if second_attack else 23
	return 38.0 if second_attack and i==2 else WIDTH[i]

func _drive(t:float) -> float:
	if move==Move.KICK:return 18*smoothstep(0.64,0.94,t) if second_attack else 12*smoothstep(0.76,1.05,t)
	if move==Move.GRAB:return 84*smoothstep(0.52,0.92,t) if second_attack else 15*smoothstep(0.33,0.62,t)
	if second_attack:
		return 12*smoothstep(1.16,1.34,t)-10*smoothstep(1.58,1.92,t)
	return 20*smoothstep(1.34,1.54,t)-14*smoothstep(1.66,1.98,t)


func _face(gap:Vector2) -> void:
	if gap.length_squared()>0.01:direction=gap.normalized()
	if absf(direction.x)>0.12:
		facing=-signf(direction.x)
		scale=Vector2(facing,1)

func reset_cycle() -> void:
	slam=null
	if rain:
		rain.hide()
		rain.queue_free()
		rain=null
	position=Vector2.ZERO
	turn=Turn.FIRST
	move=Move.BOX
	flash_time=0
	recovering=0
	combo=false
	elapsed=0
	queue_redraw()

func next_turn() -> void:
	turn+=1
	move=Move.BOX
	combo=false
	elapsed=0
	queue_redraw()

func _start_combo(b) -> void:
	var size:float=b.scale.x
	var p:Vector2=b.player.position
	if second_attack:
		var side:float=-1 if turn==Turn.LEFT else 1
		var court=b.get_parent().court
		blink_from=b.position
		var spot:Vector2=court.constrain(p+Vector2.RIGHT*side*97*size)
		if Ground.distance(spot,p)<57*size:
			spot=court.constrain(p-Vector2.RIGHT*side*97*size)
		if Ground.distance(spot,p)<57*size:spot=p.move_toward(Vector2.ZERO,85*size)
		b.position=spot
		flash_time=0.21
	var gap:Vector2=(p-b.position)/Ground.SCALE
	_face(gap)
	combo=true
	elapsed=0
	stride=clampf(gap.length()-69*size,0,92*size)
	queue_redraw()

# Local ground-space circles. The same centers and radii drive the dev overlay.
func zones(kind:Move) -> Array:
	if kind==Move.KICK and phase>=2 and move==Move.BOX:
		return [Vector3(-76,0,77),Vector3(30,0,75),Vector3(reach(2),0,57)]
	if kind==Move.GRAB and phase==3 and move!=Move.GRAB:
		return [Vector3(0,0,96),Vector3(-107,0,70),Vector3(0,106,66),Vector3(0,-106,66),Vector3(130,0,68)]
	return []

func _follow(gap:Vector2) -> bool:
	var local:=gap.rotated(-direction.angle())
	for kind in [Move.KICK,Move.GRAB]:
		for circle in zones(kind):
			if local.distance_to(Vector2(circle.x,circle.y))>circle.z:continue
			move=kind
			elapsed=0
			_face(gap)
			stride=clampf(gap.length()-(49 if kind==Move.GRAB else 75),0,126)*get_parent().scale.x
			if kind==Move.GRAB and second_attack:stride=maxf(0,stride-66*get_parent().scale.x)
			queue_redraw()
			return true
	return false

func step(b,delta:float) -> void:
	boxing=true
	var court=b.get_parent().court
	var gap:Vector2=(b.player.position-b.position)/Ground.SCALE
	var size:float=b.scale.x
	var previous:=Clock.frame(elapsed)
	flash_time=maxf(0,flash_time-delta)
	if slam and slam.advance(b,delta):slam=null
	if recovering>0:
		var pose:=Clock.frame(recovering)
		recovering=maxf(0,recovering-delta)
		if pose!=Clock.frame(recovering) or recovering==0:queue_redraw()
		return
	if turn==Turn.STORM:
		if not rain:
			rain=Rain.new()
			add_child(rain)
			rain.begin(court)
		rain.advance(b,delta)
		_face(gap)
		elapsed=rain.time
		position.y=-rain.height()*size
		if rain.time>=Rain.END:
			reset_cycle()
			slam=Slam.new(b)
			recovering=Slam.RECOVERY
		elif previous!=Clock.frame(elapsed):queue_redraw()
		return
	if not combo:
		elapsed+=delta
		_face(gap)
		if second_attack:
			if elapsed>=0.12:_start_combo(b)
		elif gap.length()>(reach(0)+width(0)+32)*size:
			var speed:=minf(620,345+gap.length()*0.36)
			b.position=court.constrain(Ground.advance(b.position,b.player.position,speed*delta))
		elif elapsed>=0.24:_start_combo(b)
		if previous!=Clock.frame(elapsed):queue_redraw()
		return
	var old:=elapsed
	elapsed+=delta*MELEE_RATE*(1.85 if move!=Move.BOX else 1.65 if second_attack else 1.24)
	var frame:=Clock.frame(elapsed)
	if move==Move.BOX:
		if frame<4 or frame==8 or frame in ([12,13] if second_attack else [14,15]):_face(gap)
	elif frame<4 or (move==Move.KICK and frame==9 and not second_attack):_face(gap)
	var travel:=stride*(smoothstep(0.04,0.41,elapsed)-smoothstep(0.04,0.41,old))
	travel+=size*(_drive(elapsed)-_drive(old))
	if move==Move.GRAB:travel=minf(travel,maxf(0,gap.length()-37*size))
	b.position=court.constrain(b.position+direction*Ground.SCALE*travel)
	var relative:Vector2=(b.player.position-b.position)/Ground.SCALE/size
	for i in contacts.size():
		if previous<contacts[i] and frame>=contacts[i] and in_punch(relative,i) and not b.player.evaded_boss_attack():
			if move==Move.GRAB:
				if b.player.boss_hurt_left>0:continue
				kick=Grapple.new()
				kick.kind=Grapple.Kind.TAKEDOWN if second_attack else Grapple.Kind.HIP_THROW
				kick.begin(b)
				return
			var damage:float=DAMAGE[i] if move==Move.BOX else (12.0 if second_attack else 6.0)
			b.player.take_boss_damage(b,damage)
	var check:int=contacts.back()+2
	if previous<check and frame>=check and _follow(relative):return
	if frame>=check+(3 if second_attack else 8):next_turn()
	elif previous!=frame:queue_redraw()

# Start the boxing capsule at the feet, without a damage cap behind the back.
func _start_distance(i:int) -> float:
	return width(i) if move==Move.BOX else 0.0

func _projected_tip(i:int) -> Vector2:
	return Vector2(direction.x*facing,direction.y)*Ground.SCALE*reach(i)

func in_punch(relative:Vector2,i:int) -> bool:
	var nearest:=direction*clampf(relative.dot(direction),_start_distance(i),reach(i))
	return relative.distance_to(nearest)<=width(i)

func warning(layer,b,danger:Color,dev:bool) -> void:
	if slam:slam.draw(layer,danger,dev)
	if rain:
		rain.warnings(layer)
		return
	if not combo:return
	var frame:=Clock.frame(elapsed)
	if dev and frame<=contacts.back()+2:
		layer.draw_set_transform(b.position,0,Ground.SCALE*b.scale)
		for kind in [Move.GRAB,Move.KICK]:
			for circle in zones(kind):
				var at:=Vector2(circle.x,circle.y).rotated(direction.angle())
				var tint:=Color("ffae34") if kind==Move.GRAB else Color("ffe458")
				layer.draw_circle(at,circle.z,Color(tint,0.14))
				layer.draw_arc(at,circle.z,0,TAU,32,Color(tint,0.85),2)
		layer.draw_set_transform(Vector2.ZERO)
	for i in contacts.size():
		if frame>contacts[i]+1:continue
		var normal:Vector2=direction.orthogonal()*width(i)
		var end:Vector2=direction*reach(i)
		layer.draw_set_transform(b.position,0,Ground.SCALE*b.scale)
		var tint:Color=danger if dev else layer.pulse(1.0-(contacts[i]-frame)/6.0)
		var area:=PackedVector2Array()
		for j in 17:area.append(direction*_start_distance(i)+normal.rotated(-PI*j/16))
		for j in 17:area.append(end-normal.rotated(-PI*j/16))
		layer.draw_colored_polygon(area,tint)
		layer.draw_set_transform(Vector2.ZERO)
		return

func _boxing_pose(frame:int) -> void:
	punch=-1
	extension=0
	coil=0
	recoil=0
	step_lift=0
	rise=0
	if not boxing:return
	if kick is Grapple:return
	if kick:
		coil=smoothstep(0.12,0.54,kick.time)-smoothstep(0.54,0.83,kick.time)
		recoil=smoothstep(0.68,0.83,kick.time)-smoothstep(0.97,1.53,kick.time)
		return
	if not combo:
		step_lift=sin(frame*PI/5.0)
		return
	step_lift=sin(PI*minf(frame/5.0,1))
	if move!=Move.BOX:
		var hit:int=contacts.back()
		coil=smoothstep(1,hit-2,frame)-smoothstep(hit-2,hit,frame)
		recoil=smoothstep(hit,hit+2,frame)-smoothstep(hit+2,hit+8,frame)
		for at in contacts:
			extension=maxf(extension,smoothstep(at-2,at,frame)-smoothstep(at,at+3,frame))
		return
	coil=smoothstep(12,16,frame)-smoothstep(16,18,frame)
	recoil=smoothstep(19,22,frame)-smoothstep(22,30,frame)
	if second_attack:
		coil=smoothstep(11,14,frame)-smoothstep(14,16,frame)
		rise=smoothstep(15,17,frame)-smoothstep(18,22,frame)
		step_lift=-rise
	for i in contacts.size():
		var offset:int=frame-contacts[i]
		if offset>=-1 and offset<=(4 if i==2 else 2):
			punch=i
			extension=([0.34,1.0,0.62,0.12] if i<2 else [0.36,1.0,0.96,0.58,0.28,0.08])[offset+1]
			if second_attack and i==2:
				extension=[0.35,1.0,1.0,1.0,0.66,0.28][offset+1]
			break


func _ready() -> void:
	# Center the standalone scene preview without moving arena instances.
	if get_tree().current_scene==self:
		position=(get_viewport_rect().size/2).round()+Vector2.DOWN*64

func _process(delta:float) -> void:
	if boxing:return
	var previous:=Clock.frame(elapsed)
	elapsed+=delta
	if previous!=Clock.frame(elapsed):queue_redraw()

func _landing_pose() -> float:
	if recovering<=0:return 0.0
	var t:=Clock.sample(Slam.RECOVERY-recovering)
	return (1.0+0.20*sin(t*23)*maxf(0,1-t*3))*(1-smoothstep(0.47,Slam.RECOVERY,t))

func _draw() -> void:
	var frame:=Clock.frame(elapsed)%PERIOD
	_boxing_pose(frame)
	var cycle:=TAU*frame/PERIOD
	var breath:=sin(2*cycle)
	var shift:=roundi(3*sin(cycle))
	var guard:=smoothstep(5,13,frame)-smoothstep(30,40,frame)
	var hip:=Vector2(shift,-46+roundi(breath))
	var chest:=hip+Vector2(shift-3,-32+roundi(2*breath-guard))
	if boxing:
		guard=1
		hip+=Vector2(roundi(5*coil-6*extension+4*recoil),roundi(3*coil+2*recoil))
		chest+=Vector2(roundi(9*coil-(17 if punch==2 else 9)*extension+8*recoil),roundi(7*coil+4*extension+6*recoil))
		if move==Move.BOX and second_attack:
			hip.y+=roundi(7*coil-6*rise)
			chest.y+=roundi(10*coil-16*rise)
	if move==Move.GRAB and combo:
		chest+=Vector2(-12,16)*coil
		hip.y+=9*coil
	if move==Move.KICK and combo:
		chest.x+=23*extension
		chest.y-=10*extension
	var bowed:=_landing_pose()
	hip+=Vector2(-4,8)*bowed
	chest+=Vector2(-14,22)*bowed
	if not kick is Grapple:
		draw_set_transform(Vector2(0,rain.height() if rain else 0.0),0,Vector2(1,0.25))
		draw_circle(Vector2.ZERO,49,Color("09071499"))
	if flash_time>0:
		draw_set_transform(Vector2.ZERO)
		var from:=to_local(blink_from)
		for j in 6:
			var end:=Vector2(0,-19-16*j)
			draw_line(from+end,end,Color(GOLD,flash_time*2.4),4-j%3)
	draw_set_transform(hip,0,Vector2(1.18,0.59))
	# Keep the tail clear of the floating talons.
	for j in 2:
		var x:=29+8*j
		poly([0,0,18,-6,x+10,29-j*6,x+9,36-j*6,x-3,31-j*6],INK)
		poly([6,1,17,-4,x+8,29-j*6,x+7,32-j*6],NAVY)
	var kicking:bool=kick!=null and not kick is Grapple and Clock.frame(kick.time) in range(6,16)
	var tkd:bool=move==Move.KICK and combo and frame>=3 and frame<=contacts.back()+4
	var fold:=smoothstep(0,0.40,rain.time)*(1-smoothstep(Rain.LAND,Rain.END,rain.time)) if rain else 0.0
	_skirt(hip,fold)
	if not kicking and not tkd:_talon(hip,1,fold)
	_talon(hip,-1,fold)
	if kicking:kick.draw_leg(self,hip)
	if tkd:_kick_pose(hip,frame)
	draw_set_transform(chest)
	_torso(chest)
	_sash(cycle,hip)
	draw_set_transform(chest+Vector2(-4-roundi(guard*2),-26-roundi(breath))+Vector2(-8,9)*bowed,-0.52*bowed)
	if (kicking and Clock.frame(kick.time) in [6,7,8]) or (tkd and second_attack and frame in [8,9,10]):
		draw_set_transform(chest+Vector2(0,-24),0,Vector2(-1,1))
	_head(frame==34 and not combo and not rain)
	if boxing:
		var power:=1.0 if rain or second_attack else 0.53
		for x in [-16,-2]:
			var eye:=Vector2(x,-7)
			for radius in [5,10,15]:
				draw_circle(eye,radius*power,Color(1,0.24,0.015,0.26*power))
			draw_line(eye-Vector2(3,0),eye+Vector2(3,-1),GOLD,3)
			draw_circle(eye,1.6,WRAP)
	var lead:=1 if punch==2 else -1
	_hand(chest,-lead,cycle)
	_hand(chest,lead,cycle)
	if kick is Grapple:kick.draw_impact(self)
	if debug_hitbox and not rain and not kick:
		draw_set_transform(Vector2.ZERO)
		draw_rect(get_parent().hurtbox,Color("ff53d2"),false,2)

func _skirt(hip:Vector2,fold:float) -> void:
	# Short split hakama. The folds bunch up over the knees in meditation.
	for s in [-1,1]:
		draw_set_transform(hip,0,Vector2(s*(1+0.18*fold),1-0.28*fold))
		poly([-2,-7,21,-8,34,6,41,17,22,22,6,19,0,11],INK)
		poly([1,-4,20,-5,36,15,22,19,7,16],BLACK)
		poly([12,-4,20,-4,34,14,23,17],NAVY)
		poly([5,-4,10,1,16,15,8,14],NAVY)
		line(20,-4,32,10,BLUE,2)
		line(8,15,22,18,RED,2)
		line(22,18,36,14,RED,2)
		line(29,15,34,14,LIGHT,1)
	if fold>0.1:
		for s in [-1,1]:
			draw_set_transform(hip,0,Vector2(s,1))
			var knee:=Vector2(38,17)
			var ankle:=knee.lerp(Vector2(-19,35+3*s),fold)
			for pair in [[INK,20],[NAVY,15],[BLUE,4]]:
				draw_line(knee,ankle,pair[0],pair[1])
				draw_circle(knee,pair[1]*0.5,pair[0])

func _talon(hip:Vector2,s:int,fold:float) -> void:
	var foot:=Vector2(32*s,0 if s<0 else -4)
	if boxing and not rain:
		var lift:=maxf(0,-s*step_lift)
		foot+=Vector2(-roundi(8*lift),-roundi(8*lift))
	foot=foot.lerp(hip+Vector2(-24*s,23+3*s),fold)
	draw_set_transform(foot.round(),-s*fold*1.05,Vector2(s,1))
	poly([-10,-14,7,-15,9,-8,16,-5,20,1,6,-1,-4,0,-14,1,-12,-6,-8,-8],INK)
	poly([-7,-12,5,-13,6,-6,-6,-5],BRONZE)
	line(-7,-11,5,-12,WRAP,3)
	line(-6,-8,6,-9,RED,2)
	for j in 3:
		var x:=j*9-10
		poly([-1,-8,x+4,-6,x+8,0,x+3,-1,x,2,x-2,-4],INK)
		poly([0,-8,x+3,-6,x+5,-3,x+1,-4,x,-2,x-1,-5],GOLD)
		line(x,-5,x+2,-5,LIGHT,2)
		line(x+4,-3,x+6,-2,SILVER)

func _sash(t:float,hip:Vector2) -> void:
	var flap:=roundi(4*sin(t*2))
	draw_set_transform(hip+Vector2(15,-5),0.15)
	poly([0,-5,17,0,32,flap-2,48,flap+2,40,flap+4,43,flap+10,29,flap+6,16,10,0,6],INK)
	poly([0,-3,17,2,32,flap,43,flap+2,36,flap+4,39,flap+7,29,flap+4,16,8,0,4],RED)
	line(3,0,17,4,FIRE,2)
	line(19,4,31,flap+1,FIRE)
	draw_set_transform(hip)
	poly([-19,-14,0,-10,20,-14,19,-1,1,4,-20,-2],INK)
	poly([-18,-12,-2,-9,18,-12,17,-3,0,2,-18,-4],RED)
	poly([-17,-11,0,-8,15,-10,0,-5],FIRE)
	line(-15,-4,15,-8,WINE,2)
	poly([9,-9,16,-11,21,-6,17,0,10,-1,7,-5],WINE)
	poly([10,-8,16,-9,19,-6,15,-2,10,-3],RED)
	line(11,-7,15,-8,FIRE,2)

func _torso(chest_pos:Vector2) -> void:
	poly([-14,-23,15,-24,33,-10,25,10,20,26,1,29,-19,25,-24,11,-32,-10],INK)
	for s in [-1,1]:
		draw_set_transform(chest_pos,0,Vector2(s,1))
		poly([0,-19,17,-20,30,-10,22,8,17,25,0,27],BUFF)
		poly([1,-12,14,-17,27,-9,19,1,5,5,1,2],DOWN)
		poly([0,4,7,6,22,1,15,9,2,8],FAWN)
		poly([1,9,17,10,11,24,0,25],DOWN)
		for y in [10,17]:
			poly([9,y,21,y-2,16,y+3,12,y+4],NAVY)
		# Short shoulder feathers leave clear air around the hands.
		poly([13,-17,25,-16,35,-8,34,8,27,4,23,11,19,0],INK)
		poly([16,-15,25,-13,32,-7,31,3,26,-2,23,5],NAVY)
		poly([16,-15,24,-14,31,-7,24,-10,22,-5],BLUE)
		line(19,-15,25,-13,RIM,2)

func _head(blink:bool) -> void:
	# Cream throat and the peregrine's dark moustache.
	poly([-18,-4,15,-5,22,14,13,12,16,19,6,16,0,22,-8,15,-14,16,-13,12,-20,10],INK)
	poly([-16,-2,14,-3,18,11,10,9,13,16,4,13,-1,19,-8,12,-12,14,-11,6],BUFF)
	poly([-16,-5,12,-2,13,8,6,6,9,12,1,10,-2,15,-6,9,-12,9],WRAP)
	poly([-20,0,-20,-11,-14,-20,-3,-24,9,-23,17,-18,24,-19,19,-13,26,-12,18,-7,21,2,15,1,14,9,9,6,6,13,1,4,-9,0,-17,6],INK)
	poly([-18,-8,-13,-18,-3,-22,9,-21,16,-16,20,-17,16,-12,21,-12,14,-7,17,-1,11,-4,8,4,1,-2,-12,-6],NAVY)
	poly([-17,-11,-12,-18,-3,-21,7,-20,15,-15,7,-16,11,-12,1,-15,4,-10,-6,-13,-9,-8],BLUE)
	line(-12,-18,-3,-21,RIM,2)
	line(-3,-21,6,-20,RIM)
	poly([11,-5,17,-8,14,-2,16,3,11,1,9,6],DOWN)
	poly([-18,-11,-12,-7,-11,-4,-17,-5],GOLD)
	poly([-9,-6,7,-12,3,-4,-4,-2],GOLD)
	if not blink:
		draw_circle(Vector2(-1,-7),4,INK)
		draw_rect(Rect2(-4,-8,2,2),WRAP)
		draw_rect(Rect2(-16,-8,2,2),INK)
	line(-10,-6,7,-13,INK,2)
	line(-18,-12,-11,-7,INK,2)
	poly([-9,-8,-2,-1,-8,3,-12,3,-13,9,-17,6,-19,0,-16,-5],INK)
	poly([-10,-6,-4,-1,-9,1,-14,1,-15,5,-17,1,-15,-3],GOLD)
	poly([-10,-6,-6,-2,-14,0,-16,2,-15,-3],LIGHT)
	line(-13,-2,-11,-3,BRONZE,2)
	poly([-10,8,-3,11,4,9,-3,14],BUFF)
	poly([3,7,8,5,6,9],FAWN)
	poly([-17,1,-13,0,-14,6],BLUE)

func _hand(chest:Vector2,s:int,t:float) -> void:
	var palm:=chest+Vector2(s*55,-6+roundi(3*sin(t*2+s)))
	var strike:=punch>=0 and s==(1 if punch==2 else -1)
	var turn:=0.14*s
	if boxing:
		if s<0:palm+=Vector2(-4,-6)
		else:palm+=Vector2(roundi(6*coil),-3)
		if move==Move.BOX and second_attack and s>0:palm+=Vector2(-24,34)*coil
		if move==Move.KICK:palm+=Vector2(12,24*s)*extension
		if move==Move.GRAB and combo:
			var origin:=palm
			palm=palm.lerp(_projected_tip(0)+Vector2(s*19,-24),extension)
			if extension>0.15:_smear(origin,palm,true)
	if rain:palm+=Vector2(s*14,-36+roundi(5*sin(t*3)))
	if recovering>0:palm=palm.lerp(Vector2(s*56-9,-15),minf(1,_landing_pose()))
	if kick is Grapple:
		palm=palm.lerp(kick.player_local+Vector2(s*17,0),kick.grip)
	if kick:
		palm+=Vector2(-s*23*coil+20*recoil,22*s*recoil)
	if strike and second_attack and punch==2:
		var base:=_projected_tip(2)+Vector2(0,-22)
		var progress:=clampf((Clock.frame(elapsed)-contacts[2])/2.0,0,1)
		var start:=chest+Vector2(34,28)
		var tip:=_arc_point(base,progress)
		palm=start.lerp(tip,extension).round()
		turn=-0.38+progress*0.64
		if progress==0:_smear(start,palm,true)
		elif extension>0.6:_rising_smear(base,progress)
	elif strike:
		var target:=_projected_tip(punch)+Vector2(0,-19)
		var start:=palm
		palm=start.lerp(target,extension).round()
		turn=lerp_angle(turn,(target-start).angle()+PI/2,extension)
		if extension>0.3:
			var trail:=palm.move_toward(start,reach(punch)*0.86)
			_smear(trail,palm,punch==2)
	elif punch==2:
		palm+=Vector2(3,16)*extension
	draw_set_transform(palm,turn,Vector2.ONE*(1+extension*0.16 if strike else 1.0))
	# A compact wrapped fist with gold knuckles and a tucked thumb.
	poly([-14,-7,-9,-14,7,-14,14,-7,14,6,8,13,-7,13,-14,6],INK)
	poly([-11,-6,-7,-11,7,-11,11,-6,11,1,-11,1],GOLD)
	for x in [-4,2,8]:line(x,-11,x,-6,BRONZE,2)
	line(-7,-10,1,-10,LIGHT,2)
	poly([-11,-3,11,-6,11,5,6,10,-6,10,-11,5],FOLD)
	poly([-11,-3,8,-5,-6,8,-11,4],WRAP)
	line(-9,3,10,-1,BLUE,2)
	line(-6,6,9,3,WRAP,2)
	draw_set_transform(palm,turn,Vector2(s,1))
	poly([-14,-5,-10,-7,-4,-2,-6,4,-13,5],INK)
	line(-11,-4,-8,0,GOLD,4)

func _arc_point(base:Vector2,u:float) -> Vector2:
	return base+Vector2(-9*sin(PI*u),-111*u)

func _rising_smear(base:Vector2,u:float) -> void:
	draw_set_transform(Vector2.ZERO)
	for i in 10:
		var a:=_arc_point(base,u*i/10)
		var b:=_arc_point(base,u*(i+1)/10)
		var weight:float=(i+1)/10.0
		draw_line(a,b,Color(FIRE,0.25+0.55*weight),4+22*weight)
		draw_line(a,b,WRAP,2+10*weight)
		draw_line(a+Vector2.LEFT*19,b+Vector2.LEFT*19,LIGHT,2)
	if u==1:
		for j in 5:
			var ray:=Vector2.UP.rotated((j-2)*0.49)
			var tip:=_arc_point(base,u)
			draw_line(tip+ray*15,tip+ray*(29 if j%2 else 23),LIGHT,3)

func _smear(start:Vector2,end:Vector2,heavy:bool) -> void:
	var length:=start.distance_to(end)
	if length<8:return
	draw_set_transform(start,(end-start).angle())
	var width:=17 if heavy else 10
	for s in [-1,1]:
		for j in 3:
			var y:int=s*(width+4*j)
			var tail:float=-12-j*6 if heavy else j*7
			poly([tail,y,length-4,y*0.55,length*0.53,y+s*3],Color(FIRE if heavy else FOLD,0.76-j*0.15))
		line(length*0.24,s*width,length-5,s*9,WRAP,2)
	poly([-12,0,length,-width,length,width],Color(WRAP,0.48))
	if heavy and extension>0.9:
		for j in 5:
			var angle:float=(j-2)*0.61
			var ray:=Vector2.from_angle(angle)
			draw_line(Vector2(length,0)+ray*13,Vector2(length,0)+ray*(30 if j%2 else 22),LIGHT,3)

func _kick_pose(hip:Vector2,frame:int) -> void:
	var second:=not second_attack and frame>=10
	var target:=_projected_tip(1 if second else 0)+Vector2(0,-22 if second or second_attack else -34)
	var foot:=hip+Vector2(-16,16)
	if second_attack:
		var angle:float=lerpf(-2.9,0,smoothstep(6,12,frame))
		foot=hip+Vector2(-38,16).rotated(angle)
		if frame in [10,11,12,13]:
			draw_set_transform(hip)
			var end:=(target-hip).angle()
			for j in 3:
				draw_arc(Vector2.ZERO,(target-hip).length()-j*7,end+angle-1.9,end+angle,22,[FIRE,LIGHT,WRAP][j],5-j)
	foot=foot.lerp(target,extension)
	if extension>0.15:_smear(hip,foot,true)
	draw_set_transform(Vector2.ZERO)
	var along:=(foot-hip).normalized()
	draw_circle(foot,11,INK)
	draw_circle(foot,8,BRONZE)
	var normal:=along.orthogonal()
	draw_line(foot-normal*10,foot+normal*10,RED,4)
	for j in [-1,0,1]:
		var toe:Vector2=foot+along*12+normal*j*8
		draw_line(foot,toe,INK,7)
		draw_line(foot,toe,GOLD,4)
		draw_line(toe,toe+along*5+normal*2,INK,3)
