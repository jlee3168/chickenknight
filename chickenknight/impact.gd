extends Node

# Advance on rendered frames even while the arena's simulation is stopped.
const SHAKE := [Vector2(4, -2), Vector2(-4, 2), Vector2(3, 2),
	Vector2(-3, -2), Vector2(2, 1), Vector2(-2, 0), Vector2(1, -1),
	Vector2(-1, 0), Vector2.ZERO]

@onready var arena := get_parent()
@onready var player: Node2D = $"../Player"
@onready var owl: Node2D = $"../Owl"
@onready var camera: Camera2D = $"../Camera2D"
const GOD_SHAKE:=[Vector2(2,-1),Vector2(-2,1),Vector2(1,0),Vector2.ZERO]
var shake:=SHAKE
var flash_frames:=2
var frame := -1
var pending := false
var player_color: Color
var attacker: Node2D
var attacker_color: Color
var hud_color:Color
var hidden_items: Array[Node] = []


var lightning_flash:=false

func play(source: Node2D,lightning:=false) -> void:
	if arena.impact_frame:return
	var brief:bool=arena.get("god_gauntlet") or player.get("god_mode")
	shake=GOD_SHAKE if brief else SHAKE
	flash_frames=1 if brief else 2
	lightning_flash=lightning
	attacker = source
	pending = true


func _process(_delta: float) -> void:
	if pending:
		pending = false
		frame = 0
		arena.process_mode = Node.PROCESS_MODE_DISABLED
		player_color = player.modulate
		attacker_color = attacker.modulate
		player.modulate = Color.BLACK
		attacker.modulate = Color.BLACK
		_set_flash(true)
	elif frame == flash_frames:
		player.modulate = player_color
		attacker.modulate = attacker_color
		_set_flash(false)
		arena.process_mode = Node.PROCESS_MODE_INHERIT
		# The main boss already handles its own death delay and practice resets.
		if player.health <= 0 and attacker != owl:
			var crow=$"../Route/Crow"
			if not (attacker==crow and crow.lunge and crow.lunge.cinematic):
				arena.lose_life()

	if frame >= 0:
		camera.offset = shake[frame]
		camera.force_update_scroll()
		frame += 1
		if frame == shake.size():
			frame = -1


func _set_flash(active: bool) -> void:
	arena.impact_frame = active
	if active:$"../HUD/HealthGlow".hide()
	# Hiding the HUD closes its open popup windows and loses their focus.
	if active:
		if arena.get("olympus") and arena.olympus.visible:
			hidden_items.append(arena.olympus)
			arena.olympus.hide()
		hud_color=$"../HUD/Bars".modulate
		$"../HUD/Bars".modulate.a=0.0
	else:
		$"../HUD/Bars".modulate=hud_color
	if active:
		for other in [$"../Guard",$"../Route/Crow",$"../Route/Crow".twin]:
			if other and other != attacker and other.visible:
				hidden_items.append(other)
				other.hide()
		for item in $"../Route/Crow".casts + [arena.damage_ticks, $"../DangerFloor", $"../Route/Crow".ring, $"../Wasteland", $"../Priest", $"../Player/Hitbox", $"../Owl/Hitbox", $"../Player/Shadow",
				$"../Warning", $"../Dagger", $"../Dagger/Light"]:
			if item.visible:
				hidden_items.append(item)
				item.hide()
	else:
		for item in hidden_items:
			item.show()
		hidden_items.clear()
		if attacker == owl:
			owl._update_warning()
	arena.queue_redraw()
	attacker.queue_redraw()
