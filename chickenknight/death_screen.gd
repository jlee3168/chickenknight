extends Control

const Birds:=preload("res://hatchlings.gd")
const DURATION:=1.15
# Forward offset, height above the floor, angle, body compression.
const POSES:=[
	Vector4(0,18,0,1),Vector4(-2,17,-0.12,0.95),Vector4(-2,16,-0.07,0.93),
	Vector4(0,14,0.14,0.81),Vector4(1,13,0.23,0.76),Vector4(2,13,0.26,0.78),
	Vector4(4,13,0.48,0.86),Vector4(7,12,0.89,0.95),Vector4(11,10,1.28,1),
	Vector4(14,6,1.64,1),Vector4(15,9,1.42,1),Vector4(16,7,1.57,1)
]
var time:=0.0
var body:=Sprite2D.new()
var feet:=Vector2.ZERO
var facing:=1
var was_visible:=true
var hud_visible:=true
@onready var hud:=get_node("../../../HUD")
@onready var player:=get_node("../../../Player")

func _ready() -> void:
	name="DeathScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(body)
	body.material=player.get_node("Standing").material
	hide()
	set_process(false)

func open() -> void:
	time=0
	hud_visible=hud.visible
	hud.hide()
	was_visible=player.visible
	player.hide()
	facing=1 if player.facing_right else -1
	body.texture=Birds.sheet(player.bird,0)
	body.flip_h=facing<0
	show()
	set_process(true)
	_pose()

func _process(delta:float) -> void:
	time+=delta
	_pose()
	if time>=DURATION:
		set_process(false)
		hide()
		player.visible=was_visible
		hud.visible=hud_visible
		get_parent().resolve_death()

func _pose() -> void:
	feet=player.get_global_transform_with_canvas().origin.round()
	var pose:Vector4=POSES[mini(floori(time*16),POSES.size()-1)]
	body.position=feet+Vector2(facing*pose.x,-pose.y)
	body.scale=Vector2(1,pose.w)
	body.rotation=facing*pose.z
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.035,0.012,0.055,0.56*smoothstep(0,0.95,time)))
	draw_set_transform(Vector2(body.position.x,feet.y),0,Vector2(1,0.25))
	draw_circle(Vector2.ZERO,11+5*smoothstep(0.3,0.6,time),Color("11091caa"))
	draw_set_transform(Vector2.ZERO)
	var impact:=clampf((time-9.0/16)/0.34,0,1)
	if impact>0 and impact<1:
		for j in 10:
			var dir:=Vector2.from_angle(j*2.4)
			var at:=feet+Vector2(facing*14,0)+dir*Vector2(29,6)*impact
			at.y-=sin(PI*impact)*(4+j%4*3)
			draw_rect(Rect2(at.round(),Vector2.ONE*(2+j%2)),Color(0.94,0.8,0.63,0.8*(1-impact)))
