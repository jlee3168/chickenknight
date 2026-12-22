extends Node2D

const RELEASE := 1.84
const LAND := 2.33
const END := 4.15
const BEAK := Vector2(7,-18)
const BEND := 0.55
const Birds := preload("res://hatchlings.gd")
@onready var court := get_parent()
@onready var player := $"../Player"
@onready var sprite := $"../Player/Standing"
var elapsed := -1.0
var taken := false
var glow := 0.0
var start := Vector2.ZERO
var grip := Vector2.ZERO
var angle := 0.0


func reset() -> void:
	position = Vector2(0,court.CASTLE_GATE+730)
	if elapsed >= 0:
		_restore()
	taken = false
	glow = 0
	grip = Vector2(0,-Birds.GRIP_HEIGHT[player.bird])
	angle = 0
	queue_redraw()


func _restore() -> void:
	elapsed = -1
	sprite.region_enabled = false
	sprite.rotation = 0
	sprite.position = Vector2(0,-18)
	player.set_physics_process(true)
	court.get_node("HUD").show()


func _process(_delta: float) -> void:
	var rim := $Light/Rim
	rim.visible = court.room == court.Room.LOBBY and not taken and glow > 0
	if rim.visible:
		var flash := smoothstep(1.35,RELEASE,elapsed)*(1-smoothstep(RELEASE,2.65,elapsed))
		rim.color.a = (0.19*glow+0.48*flash)*(1-smoothstep(LAND,3.55,elapsed))


func frame_camera(camera: Camera2D) -> void:
	if elapsed < 0:
		return
	var focus := smoothstep(0,0.65,elapsed)*(1-smoothstep(3.43,END,elapsed))
	camera.zoom = Vector2.ONE*(1+1.65*focus)
	camera.position = camera.position.lerp(position+Vector2(-6,-18),focus).round()


func in_reach() -> bool:
	return court.room == court.Room.LOBBY and not taken and elapsed < 0 and player.health > 0 and player.dash_left <= 0 and position.distance_to(player.position) <= 38


func pull() -> void:
	player.slash_left = 0
	player.get_node("Slash").queue_redraw()
	start = player.position
	player.set_physics_process(false)
	player.facing_right = true
	player.last_direction = Vector2.RIGHT
	player.move(Vector2.ZERO,0)
	court.get_node("HUD").hide()
	elapsed = 0


func _physics_process(delta: float) -> void:
	visible = court.room == court.Room.LOBBY and not taken
	if not visible:
		return
	queue_redraw()
	if elapsed < 0:
		var distance := position.distance_to(player.position)
		glow = 1-smoothstep(22,100,distance)
		return
	elapsed += delta
	var t := floorf(elapsed*12)/12
	# Bend only as far as the exposed grip, keeping the feet on the road.
	var bend := acos(Birds.GRIP_HEIGHT[player.bird]/BEAK.length())-atan2(BEAK.x,-BEAK.y)
	var feet := position - Vector2(BEAK.rotated(bend).x,0)
	player.position = start.lerp(feet,smoothstep(0,0.48,t))
	var lean := bend*smoothstep(0.45,0.85,t)
	var lift := 0.0
	for beat in [0.9,1.35]:
		var strain := sin(PI*clampf((t-beat)/0.38,0,1))
		lean -= 0.14*strain
		lift += 0.8*strain
	var pull := smoothstep(RELEASE,2.08,t)
	var fall := smoothstep(2.08,LAND,t)
	var bounce := sin(PI*clampf((t-LAND)/0.25,0,1))
	var rise := smoothstep(3.08,3.5,t)
	var seated := fall-rise
	player.position.x -= 17*smoothstep(RELEASE,LAND,t)+3*fall
	lean -= (1.08+bend-BEND)*pull+0.37*fall-0.41*smoothstep(LAND,2.66,t)-0.49*rise
	lean += 0.34*sin(PI*rise)
	lift += 12*(pull-fall)+3*bounce-6*seated
	# Tuck the standing legs away and kick both feet forward on landing.
	sprite.region_enabled = seated > 0.45
	sprite.region_rect = Rect2(0,0,24,30)
	sprite.rotation = lean
	var pivot := Vector2(0,-lift)
	sprite.position = Vector2(0,-21 if sprite.region_enabled else -18).rotated(lean)+pivot
	if t >= 0.85:
		grip = player.position-position+BEAK.rotated(lean)+pivot
		angle = -1.94*pull-0.36*fall+0.66*smoothstep(LAND,2.66,t)
	if elapsed >= END:
		taken = true
		hide()
		_restore()


func _draw() -> void:
	if taken:
		return
	var t := floorf(elapsed*12)/12
	var gold := Color("ffd477")
	var ink := Color("211a23")
	if t < RELEASE:
		draw_line(Vector2(-7,0),Vector2(6,0),ink,3)
		draw_line(Vector2(2,0),Vector2(6,4),ink,1)
	if t >= RELEASE:
		var burst := clampf((t-RELEASE)/0.65,0,1)
		for i in 9:
			var p := Vector2((i-4)*6*burst,35*burst*burst-(26+i%3*13)*burst)
			draw_rect(Rect2(p.round(),Vector2(3,3)),Color(gold,1-burst))
	if sprite.region_enabled:
		var base: Vector2 = player.position-position
		var kick := 5*(1-smoothstep(LAND,2.72,t))
		for i in 2:
			var foot := base+Vector2(3+i*5,-1-i*3-kick)
			draw_line(base+Vector2(-4,-4),foot,Color("b6682c"),3)
			draw_rect(Rect2(foot-Vector2(1,4),Vector2(3,5)),Color("f39334"))
		var dust := clampf((t-LAND)/0.42,0,1)
		for i in 6:
			var offset := Vector2((-1 if i%2 else 1)*(8+i*3)*dust,-sin(PI*dust)*(3+i))
			draw_rect(Rect2(base+offset,Vector2(4,2)),Color(0.89,0.78,0.66,1-dust))
	if t >= 3.52:
		return
	draw_set_transform(grip,angle)
	for radius in [19,14,9]:
		draw_circle(Vector2.ZERO,radius,Color(gold,glow*0.065))
	Birds.weapon(self,player.bird,smoothstep(RELEASE,2.08,t),-grip.y)
	var shine := glow*(0.55+0.45*sin(Time.get_ticks_msec()*0.006))
	if t >= 3.25:
		shine = 1
	draw_line(Vector2(-5,-6),Vector2(5,-6),Color(gold,shine),1)
	draw_line(Vector2(0,-11),Vector2(0,-1),Color(Color.WHITE,shine),1)
