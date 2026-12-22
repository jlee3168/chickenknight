extends Node

# Sandbox runs the player and combat systems independently of the campaign clock.
const Arena := preload("res://courtyard.tscn")
var court
var dummy
var chick: Node2D
var camera: Camera2D
var tools:VBoxContainer
var picker
var owl

func _ready() -> void:
	_spawn()

func _spawn() -> void:
	court = Arena.instantiate()
	chick = court.get_node("Player")
	camera = court.get_node("Camera2D")
	chick.evolutions.transient = true
	add_child(court)
	# Leave the run controller stopped at the title. Only the real player and
	# camera need to tick, including when the player crosses the arena center.
	court.room = court.Room.WAVES
	court.stage = court.Room.BELFRY
	for node in court.find_children("*", "", true, false):
		if node.process_mode == Node.PROCESS_MODE_ALWAYS:
			node.process_mode = Node.PROCESS_MODE_INHERIT
	for node in court.get_children():
		if node in [chick, camera, court.get_node("Dungeon")]:continue
		if node is CanvasItem or node is CanvasLayer:
			node.hide()
	court.gallery.setup_test()
	court.waves.active=true
	court.waves.show()
	dummy=preload("res://training_dummy.gd").new()
	court.waves.add_child(dummy)
	court.waves.mobs.append(dummy)
	court.damage_ticks.show()
	court.damage_ticks.process_mode=Node.PROCESS_MODE_PAUSABLE
	court.patrons.show()
	court.patrons.process_mode=Node.PROCESS_MODE_PAUSABLE
	court.patrons.dev.process_mode=Node.PROCESS_MODE_ALWAYS
	court.get_node("Dagger").taken = true
	chick.process_mode = Node.PROCESS_MODE_PAUSABLE
	var overlay:=CanvasLayer.new()
	overlay.process_mode=Node.PROCESS_MODE_PAUSABLE
	court.add_child(overlay)
	var icons:=preload("res://status_icons.gd").new()
	icons.test_player=chick
	overlay.add_child(icons)
	var meter:=preload("res://training_meter.gd").new()
	meter.dummy=dummy
	meter.gallery=court.gallery
	overlay.add_child(meter)
	owl=court.get_node("Owl")
	tools=VBoxContainer.new()
	overlay.add_child(tools)
	tools.position=Vector2(12,12)
	picker=preload("res://dev_blessings.gd").new()
	picker.host=court.get_node("HUD/Bars")
	var panel:=CanvasLayer.new()
	panel.layer=35
	court.add_child(panel)
	panel.add_child(picker)
	for title in ["[F1] Pick items","[B] Patron boons","[H] Heirlooms"]:
		var button:=Button.new()
		button.text=title
		button.focus_mode=Control.FOCUS_NONE
		button.pressed.connect([picker.open,court.patrons.dev.open,court.gallery.open][tools.get_child_count()])
		tools.add_child(button)
	tools.hide()
	chick.choose_bird(chick.Birds.CHICK)
	chick.position = Vector2.ZERO
	chick.move(Vector2.ZERO, 0)
	camera.process_mode = Node.PROCESS_MODE_PAUSABLE
	camera.position = Vector2.UP * 30
	camera.force_update_scroll()

func _process(_delta: float) -> void:
	tools.visible=owl.dev_mode and not get_tree().paused
	chick.get_node("Hitbox").visible=owl.dev_mode
	camera.position = (chick.position + Vector2.UP * 30).round()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo or get_tree().paused:return
	match event.keycode:
		KEY_F1:picker.open()
		KEY_T: dummy.reset_meter()
		KEY_R: _restart.call_deferred()
		KEY_ESCAPE: get_tree().change_scene_to_packed(Arena)

func _restart() -> void:
	var scripts:Array[GDScript]=[chick.moves.get_script(),chick.get_script()]
	court.free()
	# A plain scene reload keeps the old GDScript resources cached.
	if OS.has_feature("editor"):
		for script in scripts:
			var saved := FileAccess.get_file_as_string(script.resource_path)
			var previous := script.source_code
			if saved != previous:
				script.source_code = saved
				if script.reload() != OK:
					script.source_code = previous
					script.reload()
					push_warning("Combat changes did not compile. Using the last working version.")
	_spawn()
