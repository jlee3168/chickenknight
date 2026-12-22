extends "res://wave_mob.gd"

# Use wave hit detection and damage modifiers, without AI, rewards or knockback.
var total:=0.0
var latest:=0.0
var hits:=0
var samples:Array[Vector2]=[]
var window_damage:=0.0
const WINDOW:=3.0

func _ready() -> void:
	setup(2,Vector2(54,0))
	mode=Mode.WALK
	max_hp=100000000.0
	hp=max_hp
	process_mode=Node.PROCESS_MODE_PAUSABLE

func reset_meter() -> void:
	hits=0
	total=0
	latest=0
	window_damage=0
	samples.clear()

func take_hit(amount:float,_source:Vector2,_push_scale:=1.0,_bleed:=false,_lethal:=false) -> void:
	if amount<=0:return
	hp-=amount
	total+=amount
	latest=amount
	hits+=1
	samples.append(Vector2(age,amount))
	window_damage+=amount
	hurt=0.15
	queue_redraw()

func _physics_process(dt:float) -> void:
	age+=dt
	hp=max_hp
	position=Vector2(54,0)
	if hurt>0:
		hurt=maxf(0,hurt-dt)
		queue_redraw()
	while not samples.is_empty() and age-samples[0].x>=WINDOW:
		window_damage-=samples.pop_front().y
	if samples.is_empty():window_damage=0

func _draw() -> void:
	var wood:=Color("915436")
	var straw:=Color("e5b864")
	var edge:=Color("261921")
	draw_set_transform(Vector2.ZERO,0,Vector2(1,0.5))
	draw_circle(Vector2.ZERO,23,Color("0b0d18af"))
	draw_set_transform(Vector2.ZERO)
	for side in [-1,1]:
		draw_line(Vector2(0,-10),Vector2(side*14,0),edge,7)
		draw_line(Vector2(0,-10),Vector2(side*14,0),wood,4)
	draw_set_transform(Vector2.ZERO,sin(hurt*40)*hurt*0.8)
	draw_rect(Rect2(-4,-39,8,35),edge)
	draw_rect(Rect2(-2,-39,4,35),wood)
	draw_rect(Rect2(-22,-32,44,8),edge)
	draw_rect(Rect2(-21,-31,42,5),wood)
	for side in [-1,1]:
		for j in 3:
			draw_line(Vector2(side*17,-28),Vector2(side*(24+j%2*2),-32+j*4),straw,2)
		draw_rect(Rect2(side*17-2,-33,4,10),Color("b28651"))
	draw_rect(Rect2(-9,-49,18,14),edge)
	draw_rect(Rect2(-8,-48,16,12),straw)
	draw_rect(Rect2(-11,-46,22,4),Color("8b2932"))
	for x in [-5,3]:draw_rect(Rect2(x,-42,2,3),edge)
	for j in 3:draw_line(Vector2(0,-47),Vector2(-5+j*5,-53+j%2*3),straw,2)
	for j in 6:
		var ink:Color=[edge,straw,Color("a12f3a"),Color("fff3c7"),Color("b13636"),Color("ffcc78")][j]
		draw_circle(Vector2(0,-24),14-j*2.5,Color.WHITE if hurt>0.105 else ink)
