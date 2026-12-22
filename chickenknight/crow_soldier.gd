extends Node2D

const PoseClock:=preload("res://pose_clock.gd")
const Scaling:=preload("res://enemy_scaling.gd")

const Ground := preload("res://floor_metric.gd")
const Armor := preload("res://crow_armor.gd")
const Fallen := preload("res://wounded_crow.gd")
const GRIP := preload("res://dark_grip.png")
const GOLD := Color("ffda81")
const STONE := Color("9eabbc")
const BASE := Color("454358")
const BODY := Rect2(-21,-39,42,43)
const HP := 120
const XP := 600
const REACH := 120.0*Ground.BOSS_REACH
const ATTACK_RATE := 1.2
enum State { STATUE, RISE, WALK, WIND, SWEEP, REST, DOWN }
var state := State.STATUE
var title := ""
var kind:=0

var slot:=0
var health := float(HP)
var max_health:=float(HP)
var damage_scale:=1.0
var pace_scale:=1.0
var attack_rate:=ATTACK_RATE
var age := 0.0
var hurt := 0.0
var aim := 0.0
var side := 1.0
var pose := PI/2
var start := PI/2
var hit := false
@onready var waves := get_parent()
@onready var owl := get_node("../../Owl")

func prompt() -> String:
	return "Summon "+title

func activate() -> void:
	waves.player.evolutions.discover("foes","soldier")
	enter(State.RISE)

func footprint() -> Vector2:
	return Vector2(46,23) if not summoned() else Vector2(27,13)

func scale_for(stage: int,minute: int) -> void:
	var next_hp:=HP*Scaling.health(stage,minute)
	health=health*next_hp/max_health
	max_health=next_hp
	damage_scale=0.5*waves.court.BOSS_DAMAGE_SCALE*Scaling.damage(stage,minute)
	pace_scale=Scaling.movement(stage,minute)
	attack_rate=ATTACK_RATE*Scaling.attack_speed(stage,minute)

func enter(next: State) -> void:
	start=pose
	age=0
	state=next
	queue_redraw()

func summoned() -> bool:
	return state!=State.STATUE and health>0

func overlaps(arc: PackedVector2Array) -> bool:
	if not summoned() or state==State.RISE:
		return false
	var r:=BODY
	var box:=PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
	return not Geometry2D.intersect_polygons(arc,global_transform*box).is_empty()

func struck(arc: PackedVector2Array,amount: float) -> bool:
	if not overlaps(arc):
		return false
	apply_damage(amount)
	return true

func apply_damage(amount:float) -> void:
	if health<=0:return
	health=maxf(0,health-amount)
	if health<0.00001:
		health=0
	hurt=0.12
	if health==0:
		enter(State.DOWN)
		waves.defeated[Vector2i(waves.court.stage,slot)]=true
		waves.reward_kill(XP,position)
		waves.court.get_node("Route").queue_rare()
	queue_redraw()

func advance(delta: float) -> void:
	if state==State.STATUE and not get_viewport_rect().grow(240).has_point(get_global_transform_with_canvas().origin):
		return
	if state==State.DOWN and age>3.2:
		return
	var tick:=PoseClock.frame(age)
	age+=delta*(attack_rate*(1.5 if waves.events.id==waves.E.BLOOD else 1.0) if state in [State.WIND,State.SWEEP,State.REST] else 1.0)
	hurt=maxf(0,hurt-delta)
	if state in [State.WIND,State.SWEEP] or (state==State.REST and age<0.24) or tick!=PoseClock.frame(age) or hurt>0:
		queue_redraw()
	var target: Vector2=(waves.player.position-position-owl.FLOOR_CENTER)/Ground.SCALE
	match state:
		State.STATUE:
			return
		State.RISE:
			pose=lerp_angle(PI/2,0.4,smoothstep(0.18,0.9,age))
			if age>=1.05:
				enter(State.WALK)
		State.WALK:
			aim=target.angle()
			side=1 if target.x>=0 else -1
			pose=lerp_angle(pose,aim-side*0.48,minf(1,delta*8))
			if target.length()<=98*Ground.BOSS_REACH:
				hit=false
				enter(State.WIND)
			else:
				position+=target.normalized()*Ground.SCALE*owl.pace*pace_scale*delta*waves.court.heat.movement()*(1-0.55*cos(age*12))
				position=waves.court.constrain(position)
		State.WIND:
			pose=lerp_angle(start,aim-side*owl.HALF_ARC,smoothstep(0,owl.WINDUP*0.8,age))
			if age>=owl.WINDUP:
				# lerp_angle may end a full turn away on the left side.
				pose=aim-side*owl.HALF_ARC
				enter(State.SWEEP)
		State.SWEEP:
			var previous:=angle_difference(aim,pose)*side
			var current:=lerpf(-owl.HALF_ARC,owl.HALF_ARC,smoothstep(0,owl.SWING,age))
			pose=aim+side*current
			var bearing:=angle_difference(aim,target.angle())*side
			if not hit and target.length()<=REACH and bearing>=previous-owl.BLADE_MARGIN and bearing<=current+owl.BLADE_MARGIN:
				hit=true
				waves.damage(owl.damage*damage_scale,self)
			if age>=owl.SWING:
				enter(State.REST)
		State.REST:
			pose=lerp_angle(start,aim-side*0.48,smoothstep(owl.RECOVERY/2,owl.RECOVERY,age))
			if age>=owl.RECOVERY:
				enter(State.WALK)
		State.DOWN:
			modulate.a=1-smoothstep(2.45,3.1,age)
			if age>=3.1:
				hide()

func _draw() -> void:
	if state==State.DOWN:
		Fallen.draw_defeat(self,age,side,hurt)
		return
	var stone:=state==State.STATUE
	var rising:=state==State.RISE
	var t:=PoseClock.sample(age)
	var release:=smoothstep(0,0.7,t) if rising else (0.0 if stone else 1.0)
	var tint:=STONE.lerp(Color.WHITE,release)
	if hurt>0:
		tint=Color("ff8178")
	draw_set_transform(Vector2.ZERO,0,Ground.SCALE)
	draw_circle(Vector2.ZERO,40,Color("08091799"))
	if stone or rising:
		draw_circle(Vector2.ZERO,46+release*52,Color(GOLD,0.6*(1-release)),false,2)
		for i in 8:
			var pt:=Vector2.from_angle(i*PI/4)*46
			draw_rect(Rect2(pt-Vector2(2,3),Vector2(4,6)),Color(GOLD,1-release))
	draw_set_transform(Vector2.ZERO)
	if stone:
		draw_rect(Rect2(-39,-8,78,19),Armor.INK)
		draw_rect(Rect2(-36,-7,72,15),BASE)
		draw_rect(Rect2(-38,-9,76,4),STONE)
		draw_rect(Rect2(-32,4,64,2),Armor.STEEL)
	elif rising:
		for i in 15:
			var pt:=Vector2((i-7)*(5+release*7),-sin(PI*release)*(7+7*(i%5)))
			draw_rect(Rect2(pt,Vector2(6,5)),Color(STONE,1-release))
	var stride:=roundf(3*sin(t*7)) if state==State.WALK else 0.0
	var base:=Vector2(0,-8*(1-release))
	for flank in [-1,1]:
		draw_set_transform(base+Vector2(flank*12,-31+flank*stride),0,Vector2.ONE*0.7)
		draw_texture_rect_region(Armor.BODY,Rect2(-15,-2,30,46),Rect2(48 if flank<0 else 80,136,30,46),tint)
	var wind:=state==State.WIND
	var sweep:=state==State.SWEEP
	var load_up:=smoothstep(0,owl.WINDUP*0.8,age) if wind else 0.0
	var progress:=smoothstep(0,owl.SWING,age) if sweep else 0.0
	var follow:=1.0-smoothstep(0,owl.RECOVERY*0.7,age) if state==State.REST else 0.0
	var twist:float=-load_up if wind else (progress*2-1 if sweep else follow)
	var breath:=roundf(2*sin(t*TAU)) if state==State.REST else 0.0
	var lean:=Vector2.from_angle(aim)*Ground.SCALE*twist*7
	var center:=base+Vector2(0,-70+absf(stride)+breath+absf(twist)*5)+lean
	var pivot:=base+Vector2(0,-36+absf(twist)*4)+lean
	var behind:=sin(pose)<-0.1
	if behind:_weapon(pivot,tint,release)
	Armor.torso(self,Transform2D(twist*side*0.09,center).scaled_local(Vector2.ONE*0.7),tint,wind)
	draw_set_transform(Vector2.ZERO)
	if wind or stone:
		for flank in [-1,1]:
			var eye:=center+Vector2(flank*5,-6)
			draw_circle(eye,4+3*sin(t*22),Color(GOLD,0.48))
			draw_rect(Rect2(eye-Vector2(2,1),Vector2(4,2)),Color.WHITE)
	if owl.dev_mode:
		draw_rect(BODY,Color("ff5fd2"),false,1)
		if wind or state==State.SWEEP:
			var sector:=PackedVector2Array([owl.FLOOR_CENTER])
			for i in 41:
				sector.append(owl.FLOOR_CENTER+Vector2.from_angle(aim+owl.SWEEP_EXTENT*(i/20.0-1))*Ground.SCALE*REACH)
			draw_colored_polygon(sector,Color(1,0.05,0.08,0.4+0.13*sin(age*12)))
	if not behind:_weapon(pivot,tint,release)

func _weapon(pivot:Vector2,tint:Color,release:float) -> void:
	var fade:=1.0-smoothstep(0,0.16,age) if state==State.REST else 1.0
	if state==State.SWEEP or (state==State.REST and fade>0):
		draw_set_transform(pivot,0,Ground.SCALE)
		var trail:=minf(1.55,absf(angle_difference(start,pose))) if state==State.SWEEP else 1.55*fade
		if trail>0.01:
			var rim:=PackedVector2Array()
			for j in 13:
				var u:=j/12.0
				var ray:=Vector2.from_angle(pose-side*trail*u)
				rim.append(ray*(REACH-3))
				if j==0:continue
				var prev:=Vector2.from_angle(pose-side*trail*(j-1)/12.0)
				var inner:=lerpf(76,REACH-5,u)
				var prior:=lerpf(76,REACH-5,(j-1)/12.0)
				draw_colored_polygon([prev*prior,prev*REACH,ray*REACH,ray*inner],Color(0.77,0.86,1,0.55*fade*(1-u)))
			draw_polyline(rim,Color(0.92,0.97,1,0.9*fade),4)
	var axis:=Vector2.from_angle(pose)*Ground.SCALE
	var length:=lerpf(0.4,axis.length(),release)
	draw_set_transform(pivot,axis.angle(),Vector2(length,1))
	draw_line(Vector2(-28,0),Vector2(24,0),Armor.INK,9)
	draw_colored_polygon([Vector2(17,-10),Vector2(149,-7),Vector2(180,0),Vector2(149,7),Vector2(17,10)],Armor.INK)
	draw_colored_polygon([Vector2(20,-8),Vector2(148,-5),Vector2(176,0),Vector2(148,5),Vector2(20,8)],Armor.EDGE*tint)
	draw_colored_polygon([Vector2(20,-5),Vector2(168,0),Vector2(20,1)],Armor.STEEL*tint)
	draw_line(Vector2(19,-19),Vector2(19,19),Armor.INK,8)
	draw_line(Vector2(19,-17),Vector2(19,17),GOLD*tint,4)
	draw_circle(Vector2(19,0),5,Armor.CLOTH)
	draw_circle(Vector2(19,0),3,GOLD)
	for hand in [-1,1]:
		var grip: Vector2=pivot+axis.normalized()*hand*9
		draw_set_transform(grip.round(),axis.angle(),Vector2(hand,side)*0.82)
		draw_texture(GRIP,Vector2(-12,-13),tint)
		for i in 3:
			var y:=i*4-4
			draw_line(Vector2(-5,y),Vector2(4,y+2),Armor.INK,3)
			draw_line(Vector2(4,y+2),Vector2(7,y),Armor.EDGE*tint,2)
