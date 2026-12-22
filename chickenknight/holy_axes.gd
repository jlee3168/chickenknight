extends Node2D

const Ground := preload("res://floor_metric.gd")
const AXE := preload("res://crescent.png")
const STAGGER := 0.48
const LOCK := 0.62
const FIRE := 1.08
const BURN := 0.24
const FADE := 0.32
const VOLLEY := STAGGER*2+FIRE+BURN+FADE
const PERIOD := 5.0
const WIDTH := 21.0*Ground.OWL_RANGE
const GOLD := Color("ffb825")
const LIGHT := Color("fff8bc")
var age := 0.0
var origins: Array[Vector2] = []
var rays: Array[Vector2] = []
var hits: Array[bool] = []
var volley := 0
var from_reveal := false


func clear() -> void:
	hide()
	origins.clear()
	rays.clear()
	hits.clear()
	age = 0
	volley = 0
	from_reveal = false


func summon(boss) -> void:
	age = 0
	origins.clear()
	rays.clear()
	hits.clear()
	var target: Vector2 = boss.player.position
	var angle: float = ((boss.position-target)/Ground.SCALE).angle()+PI/3+volley*0.43
	for i in 3:
		var offset := Vector2.from_angle(angle+TAU*i/3)*245*Ground.SCALE
		var source: Vector2 = boss.get_parent().constrain(target+offset)
		# Avoid placing an emitter on the chick when backed against an edge.
		if Ground.distance(source,target)<120:
			source = boss.get_parent().constrain(target-offset)
		origins.append(source)
		rays.append(((target-source)/Ground.SCALE).normalized())
		hits.append(false)
	volley += 1
	position = -boss.position/boss.scale
	show()
	queue_redraw()


func advance(boss,delta: float) -> void:
	age += delta
	position = -boss.position/boss.scale
	if age>=PERIOD and not boss.testing():
		from_reveal = false
		summon(boss)
		return
	if age>=VOLLEY:
		hide()
		return
	for i in origins.size():
		var t := age-i*STAGGER
		var target: Vector2 = (boss.player.position-origins[i])/Ground.SCALE
		if t<LOCK and target.length()>1:
			rays[i] = target.normalized()
		if t<FIRE or t>=FIRE+BURN or hits[i]:
			continue
		var along := target.dot(rays[i])
		if along>=0 and along<=beam_length(i) and absf(target.cross(rays[i]))<=WIDTH*boss.scale.x:
			# A beam that crosses a roll is spent, even if the roll ends during its fade.
			hits[i] = true
			if boss.player.evaded_boss_attack():continue
			boss.player.take_boss_damage(boss,boss.damage*0.65)
			boss.flash = 0.65 if boss.player.health<=0 else 0.16
			break
	queue_redraw()


func beam_length(i: int) -> float:
	var length := 4000.0*Ground.OWL_RANGE
	var court := get_parent().get_parent()
	var grid: Transform2D = court.FLOOR.affine_inverse()
	var start := grid*origins[i]
	var step := grid.basis_xform(rays[i]*Ground.SCALE)
	for axis in 2:
		if absf(step[axis])>0.00001:
			var edge: float = signf(step[axis])*court.HALF_SIZE
			length = minf(length,(edge-start[axis])/step[axis])
	return length


func _draw() -> void:
	var boss := get_parent()
	if boss.get_parent().impact_frame:
		return
	for i in origins.size():
		var t := age-i*STAGGER
		if (t<0 and not from_reveal) or t>=FIRE+BURN+FADE:
			continue
		var alpha := (1.0 if from_reveal else smoothstep(0,0.22,t))*(1-smoothstep(FIRE+BURN,FIRE+BURN+FADE,t))
		var charge := smoothstep(0,FIRE,t)
		var burning := t>=FIRE and t<FIRE+BURN
		var ray := rays[i]
		var pose := Transform2D(ray.angle(),Vector2.ZERO).scaled(Ground.SCALE)
		pose.origin = origins[i]/global_scale
		draw_set_transform_matrix(pose)
		var length := beam_length(i)/global_scale.x
		if boss.show_danger() and t>=0 and t<FIRE+BURN:
			var tint:=Color(1,0.03,0.06,0.55+0.18*sin(age*10)) if boss.dev_mode else preload("res://danger_floor.gd").pulse(t/FIRE)
			draw_rect(Rect2(0,-WIDTH,length,WIDTH*2),tint)
		if burning:
			draw_rect(Rect2(0,-WIDTH,length,WIDTH*2),Color(GOLD,0.82))
			draw_rect(Rect2(0,-12,length,24),LIGHT)
			draw_rect(Rect2(0,-6,length,12),Color.WHITE)
		elif t>=0 and t<FIRE:
			draw_line(Vector2.ZERO,Vector2(length,0),Color(LIGHT,alpha*(0.3+0.6*charge)),2)
			for flank in [-1,1]:
				var y: float = flank*WIDTH*(1-charge)
				draw_line(Vector2(0,y),Vector2(length,y),Color(GOLD,alpha*0.6),2)
		draw_set_transform(origins[i]/global_scale)
		var radius := 21+8*charge
		draw_circle(Vector2.ZERO,radius+9,Color(GOLD,alpha*0.18))
		draw_arc(Vector2.ZERO,radius,0,TAU,24,Color(LIGHT,alpha),2)
		for j in 8:
			var spoke := Vector2.from_angle(j*PI/4+floorf(t*12)/12)
			draw_line(spoke*radius,spoke*(radius+6),Color(GOLD,alpha),2)
		var recoil := 15*(1-smoothstep(FIRE,FIRE+BURN,t)) if burning else 0.0
		draw_set_transform(origins[i]/global_scale,(ray*Ground.SCALE).angle())
		draw_texture(AXE,Vector2(-126-recoil,-34),Color(1.9,1.38,0.46,alpha))
		draw_circle(Vector2(-recoil,0),4+6*charge,Color(LIGHT,alpha))
		draw_set_transform(Vector2.ZERO)
