extends "res://assassin_art.gd"

# A frozen pose with no combat or collision logic.
var fade:=-1.0
const LIFE:=0.36

func capture(crow) -> void:
	player=crow.player
	moves=Moves.new()
	moves.phase_two=true
	moves.enchanted=crow.moves.enchanted
	moves.shadow_run=true
	moves.state=Moves.State.ATT2_LUNGE
	moves.time=0.18
	moves.blade=crow.moves.blade
	mask_side=-signf(cos(moves.blade))
	material=ShaderMaterial.new()
	material.shader=preload("res://assassin_shadow.gdshader")
	material.set_shader_parameter("shade",1.0)
	material.set_shader_parameter("phantom",crow.phantom)
	show_behind_parent=true
	top_level=true
	global_transform=crow.global_transform
	self_modulate.a=0.72

func advance(delta:float) -> void:
	if fade<0:return
	fade+=delta
	if fade>=LIFE+0.1:
		hide()
		queue_free()
		return
	material.set_shader_parameter("scatter",smoothstep(0.1,LIFE+0.1,Moves.PoseClock.sample(fade)))

func _draw() -> void:
	_assassin(4,0,1.4)
	moves.rapier(self,4,false)
	_blade()
