extends Node2D

const Ground := preload("res://floor_metric.gd")

const Armor := preload("res://crow_armor.gd")
const SIZE := 0.70
const HP := 12.5
const RANGE := 65.0
const WINDUP := 0.68
const IMPACT := 2.0
const DEATH_END := 3.1
var fall_side := 1.0
var cinematic := false
var witness_start := Vector2.ZERO
enum State { WAIT, LIMP, WIND, HOLD, THROW, REST, DOWN }
var state := State.WAIT
var health := HP
var max_health:float:
	get:return HP
var elapsed := 0.0
var stride := 0.0
var aim := 0.0
var missed := false
var caught_at := Vector2.ZERO
var release_at := Vector2.ZERO
var fling := Vector2.ZERO
var hand := 1.0
var hurt := 0.0
@onready var court := get_parent()
@onready var player := get_node("../Player")


func _ready() -> void:
	$"../Player/Grip".draw.connect(_draw_grip)


func _release_player() -> void:
	$"../Player/Grip".hide()
	$"../Player/Standing".position = Vector2(0,-18)
	$"../Player/Standing".rotation = 0
	player.set_physics_process(true)


func reset() -> void:
	cinematic = false
	if state in [State.HOLD, State.THROW]:
		_release_player()
	position = Vector2.ZERO
	health = HP
	stride = 0
	hurt = 0
	_enter(State.WAIT)


func _enter(next: State) -> void:
	missed = state==State.WIND and next==State.REST
	state = next
	elapsed = 0
	queue_redraw()
	court.get_node("HUD/Bars").queue_redraw()


const OPEN_TIME := 1.55
func opening() -> float:
	return smoothstep(IMPACT+0.4,IMPACT+0.4+OPEN_TIME,elapsed) if state == State.DOWN else 0.0


func overlaps(sector: PackedVector2Array) -> bool:
	if health <= 0:
		return false
	var area := PackedVector2Array()
	for corner in [Vector2(-20,-36),Vector2(20,-36),Vector2(20,4),Vector2(-20,4)]:
		area.append(position+corner)
	return not Geometry2D.intersect_polygons(sector,area).is_empty()

func slash(sector: PackedVector2Array) -> bool:
	if not overlaps(sector):
		return false
	var before:=health
	set_hp(health-player.slash_damage()*player.relic.multiplier(self,true))
	player.report_hit(self,before-health,98)
	return true


func set_hp(value: float) -> void:
	health = clampf(value,0,max_health)
	hurt = 0.1
	if health <= 0:
		if state in [State.HOLD,State.THROW]:
			_release_player()
		_enter(State.DOWN)
		cinematic = true
		witness_start = player.position
		fall_side = -1 if player.position.x > position.x else 1
		player.set_physics_process(false)
		court.get_node("HUD").hide()
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not court.guard_active() or court.get_node("Route").intro or court.cleared:
		return
	if state!=State.DOWN and player.patrons:delta*=player.patrons.slow(self)
	var frame := floori(elapsed*12)
	elapsed += delta
	hurt = maxf(0,hurt-delta)
	if frame != floori(elapsed*12):
		queue_redraw()
	var offset: Vector2 = (player.position-position)/Ground.SCALE
	match state:
		State.DOWN:
			if cinematic and elapsed >= 0.15 and player.slash_left > 0:
				player.slash_left = 0
				player.get_node("Slash").queue_redraw()
				player.move(Vector2.ZERO,0)
			if cinematic and elapsed < 0.72:
				var step := Vector2(-fall_side*42,8)*smoothstep(0.16,0.65,elapsed)
				player.position = court.constrain(witness_start+step)
				player.facing_right = fall_side > 0
				player.last_direction = Vector2.RIGHT*fall_side
				player.get_node("Standing").flip_h = fall_side < 0
			if cinematic and elapsed >= DEATH_END:
				_end_death()
		State.WAIT:
			if player.health>0 and offset.length()<186:
				_enter(State.LIMP)
		State.LIMP:
			if offset.length() <= 49:
				aim = offset.angle()
				_enter(State.WIND)
			else:
				stride = fposmod(stride+delta,1.04)
				# A strong plant followed by a short drag of the injured foot.
				var pace := 85.0 if stride<0.32 else (28.0 if stride<0.67 else 6.0)
				position += offset.normalized()*Ground.SCALE*pace*delta
				position = position.clamp(Vector2(-242,36),Vector2(242,265))
		State.WIND:
			if elapsed >= WINDUP:
				if offset.length() > RANGE or absf(angle_difference(aim,offset.angle())) > 1.35 or player.has_dodge_iframes():
					_enter(State.REST)
					return
				caught_at = player.position
				hand = -1 if offset.x < 0 else 1
				player.set_physics_process(false)
				player.slash_left = 0
				$"../Player/Slash".queue_redraw()
				$"../Player/Dash".hide()
				player.move(Vector2.ZERO,0)
				$"../Player/Grip".show()
				_enter(State.HOLD)
		State.HOLD:
			var reach := smoothstep(0,0.23,elapsed)
			player.position = court.constrain(caught_at.lerp(position+Vector2(29*hand,5),reach))
			$"../Player/Standing".position.y = -18-36*reach
			$"../Player/Standing".rotation = -hand*0.35*reach
			$"../Player/Grip".queue_redraw()
			if elapsed >= 0.5:
				release_at = player.position
				fling = Vector2(clampf(-position.x*0.7+hand*38,-90,90),138)*Ground.SCALE
				$"../Player/Grip".hide()
				_enter(State.THROW)
		State.THROW:
			var t := minf(1,elapsed/0.52)
			player.position = court.constrain(release_at+fling*t)
			$"../Player/Standing".position.y = -18-36*(1-t)-31*sin(PI*t)
			$"../Player/Standing".rotation = hand*lerpf(-0.35,TAU,floorf(t*8)/8)
			if t >= 1:
				_release_player()
				_enter(State.REST)
				player.take_boss_damage(self,12)
		State.REST:
			if elapsed>=1.18:
				_enter(State.LIMP)


func _draw_grip() -> void:
	var grip := $"../Player/Grip"
	var center: Vector2 = $"../Player/Standing".position + Vector2(0,4)
	# Keep the feathered palm at the catch point as the chick rises.
	grip.draw_set_transform(center+Vector2(-7*hand,0),-0.35*hand,Vector2(hand,1)*0.71)
	grip.draw_texture(preload("res://dark_grip.png"),Vector2(-12,-13))
	grip.draw_set_transform(Vector2.ZERO)
	for i in 3:
		var finger := center+Vector2(-9*hand,4*i-4)
		grip.draw_line(finger,finger+Vector2(13*hand,-2),Color("151927"),4)
		grip.draw_line(finger+Vector2(11*hand,-2),finger+Vector2(15*hand,0),Color("afb7c9"),2)


func _end_death() -> void:
	cinematic = false
	court.summon_priest()


func frame_camera(camera: Camera2D) -> void:
	if not cinematic:
		return
	var focus := smoothstep(0,0.64,elapsed)*(1-smoothstep(2.45,DEATH_END,elapsed))
	var center := position+Vector2(10*fall_side,-31+32*smoothstep(1.45,2.1,elapsed))
	camera.position = camera.position.lerp(center,focus).round()
	camera.zoom = Vector2.ONE*(1+1.28*focus)
	if elapsed >= IMPACT and elapsed < IMPACT+0.2:
		camera.position.y += roundf(3*cos((elapsed-IMPACT)*85)*(1-(elapsed-IMPACT)/0.2))


func _draw() -> void:
	if state == State.DOWN:
		_draw_defeat()
		return
	if not court.impact_frame:
		draw_set_transform(Vector2.ZERO,0,Vector2(1,0.34))
		draw_circle(Vector2.ZERO,31,Color("11111bb0"))
	draw_set_transform(Vector2.ZERO)
	var limp := sin(PI*minf(1,stride/0.5)) if state == State.LIMP else 0.0
	var wind := state == State.WIND or (state == State.THROW and elapsed < 0.2)
	var tint := Color("ff8877") if hurt>0 else Color.WHITE
	var root := Transform2D(0.08+0.12*limp,Vector2(0,4*limp)).scaled_local(Vector2.ONE*SIZE)
	for side in [-1,1]:
		var foot := root*Transform2D(-0.26 if side==1 else 0.0,Vector2(side*16,-44))
		draw_set_transform_matrix(foot)
		draw_texture_rect_region(Armor.BODY,Rect2(-15,-2,30,46),Rect2(48 if side<0 else 80,136,30,46),tint)
		if side==1:
			for j in 3:
				draw_line(Vector2(-6,10+5*j),Vector2(6,14+5*j),Color("bfab93"),4)
			draw_rect(Rect2(-4,15,6,5),Color("7a2532"))
	var breath := roundf(2*sin(floorf(elapsed*12)*TAU/24)) if state in [State.WAIT,State.REST] else 0.0
	Armor.torso(self, root.translated_local(Vector2(0,(-88 if wind else -100)+breath)), tint, wind)
	draw_set_transform(Vector2.ZERO)
	_draw_fists(tint)
	if court.get_node("Owl").dev_mode and not court.impact_frame:
		draw_rect(Rect2(-20,-36,40,40),Color("ff53d2"),false,2)


# Sample both ends of each smear at the same 12 fps as the body.
func _fist_pose(side: float, tick: int) -> Vector2:
	var rest:=Vector2(32*side,-19)
	var forward:=Vector2.from_angle(aim)
	var spread:=forward.orthogonal()*side
	var ready:=rest+Vector2(5*side,-15)
	var reach:=(forward*RANGE+spread*9)*Ground.SCALE+Vector2(0,-14)
	match state:
		State.WIND:
			if tick<6:
				return rest.lerp(ready,clampf(tick/5.0,0,1))
			if tick==6:
				return ready-forward*Ground.SCALE*9
			if tick==7:
				return ready.lerp(reach,0.52)+spread*9
			return reach
		State.REST:
			if missed:
				if tick<0:
					return ready.lerp(reach,0.52)+spread*9
				return reach.lerp(rest,smoothstep(0,3,tick))
		State.HOLD:
			if tick<0:
				return reach
			var catch_pos:=caught_at-position+Vector2(-7*hand,-14)
			if side==hand:
				return catch_pos.lerp(Vector2(22*hand,-45),smoothstep(0,3,tick))
			return reach.lerp(rest,smoothstep(-1,3,tick))
		State.THROW:
			if side==hand:
				var lifted:=Vector2(22*hand,-45)
				var release:=lifted+fling.normalized()*32
				if tick<0:
					return lifted
				return release.lerp(rest,smoothstep(1,4,tick))
	return rest


func _draw_fists(tint: Color) -> void:
	var tick:=floori(elapsed*12)
	if state!=State.WIND and state!=State.HOLD and not (state==State.THROW and tick<4) and not (state==State.REST and missed and tick<3):
		return
	for side: float in [-1.0,1.0]:
		var tip:=_fist_pose(side,tick).round()
		var tail:=_fist_pose(side,tick-1).round()
		if tick==0 and state==State.REST and missed:
			tail=Vector2(37*side,-34)
		var motion:=tip-tail
		if motion.length()>7 and not court.impact_frame:
			var normal:=motion.normalized().orthogonal()
			# Tapered dark feather streaks with a broken silver leading edge.
			for j in range(-1,2):
				var offset:=normal*j*4
				var start:=(tail+offset*0.4+motion*absf(j)*0.28).round()
				var end:=(tip+offset).round()
				draw_line(start,end,Armor.INK,4)
				draw_line(start.lerp(end,0.2).round(),end,Armor.STEEL if j else Armor.FOLD,2)
				if j==side:
					draw_line(start.lerp(end,0.48).round(),end,Armor.EDGE,2)
		# The player's grip layer takes over the hand that actually caught it.
		if state==State.HOLD and side==hand:
			continue
		draw_set_transform(tip,0,Vector2(side,1)*SIZE)
		draw_texture(preload("res://dark_grip.png"),Vector2(-12,-13),tint)
		draw_set_transform(Vector2.ZERO)


func _draw_defeat() -> void:
	draw_defeat(self,elapsed,fall_side,hurt)


static func draw_defeat(layer: Node2D,seconds: float,direction: float,wound := 0.0) -> void:
	var t := floorf(seconds*12)/12
	var knee := smoothstep(0.18,0.66,t)
	var bow := smoothstep(0.65,1.31,t)
	var pitch := pow(smoothstep(1.46,IMPACT,t),2)
	var bounce := 3*sin(PI*clampf((t-IMPACT)/0.22,0,1))
	var shade := Color("ff8877") if wound > 0 else Color.WHITE
	layer.draw_set_transform(Vector2(14*direction*pitch,9*pitch),0,Vector2(1,0.34+0.16*pitch))
	layer.draw_circle(Vector2.ZERO,31+12*pitch,Color("11111ba0"))
	# The bandaged leg folds first. The other knee holds the weight until the fall.
	for side in [-1,1]:
		var fold := knee if side == 1 else smoothstep(0.46,0.92,t)*0.54+0.46*pitch
		var joint := Vector2(side*12,-30+23*fold)
		layer.draw_set_transform(joint,-side*(1.3*fold)+(-0.26 if side==1 else 0.0),Vector2.ONE*SIZE)
		layer.draw_texture_rect_region(Armor.BODY,Rect2(-15,-2,30,46),Rect2(48 if side<0 else 80,136,30,46),shade)
		if side == 1:
			for j in 3:
				layer.draw_line(Vector2(-6,10+5*j),Vector2(6,14+5*j),Color("bfab93"),4)
	if pitch < 0.58:
		var chest := Vector2(direction*(4*bow+24*pitch),-70+21*knee+7*bow+42*pitch)
		var pose := Transform2D(direction*(0.08+0.09*bow+0.56*pitch),chest)
		Armor.torso(layer,pose.scaled_local(Vector2.ONE*SIZE),shade,bow>0.5,bow+pitch)
		return
	# Back of the mantle and crest cover the face as the beak hits the dirt.
	var floor_pose := Transform2D(-direction*0.72,Vector2(13*direction,4-bounce))
	layer.draw_set_transform_matrix(floor_pose)
	for side in [-1,1]:
		var arm := floor_pose*Transform2D(-side*0.57,Vector2(side*18,7))
		layer.draw_set_transform_matrix(arm)
		layer.draw_texture_rect_region(Armor.BODY,Rect2(-10,0,21,35),Rect2(22 if side<0 else 106,101,32,60),Color("aaaaba"))
		layer.draw_line(Vector2(-9,11),Vector2(9,11),Armor.STEEL,4)
		layer.draw_set_transform_matrix(floor_pose)
		layer.draw_line(Vector2(side*10,-11),Vector2(side*18,16),Armor.INK,19)
	layer.draw_colored_polygon([Vector2(-19,-10),Vector2(0,-16),Vector2(19,-10),Vector2(27,19),Vector2(0,25),Vector2(-27,19)],Armor.CLOTH)
	for side in [-1,1]:
		layer.draw_line(Vector2(side*15,-9),Vector2(-side*12,13),Armor.HIDE,3)
		layer.draw_line(Vector2(side*23,17),Vector2(side*12,10),Armor.STEEL,4)
	var head := Vector2(0,lerpf(9,26,pitch))
	layer.draw_circle(head,15,Armor.INK)
	layer.draw_circle(head,12,Armor.CLOTH)
	for i in range(-2,3):
		var tip := head+Vector2(i*7,-19+abs(i)*3)
		layer.draw_line(head+Vector2(i*4,3),tip,Armor.INK,5)
		layer.draw_line(head+Vector2(i*4,3),tip,Armor.FOLD,2)
	layer.draw_set_transform(Vector2.ZERO)
	var dust := clampf((t-IMPACT)/0.5,0,1)
	if dust > 0 and dust < 1:
		for i in 10:
			var offset := Vector2((i-4.5)*12*dust,-sin(PI*dust)*(6+i%4*4))
			layer.draw_rect(Rect2((floor_pose*head+offset).round(),Vector2(5,3)),Color(0.83,0.75,0.66,1-dust))
