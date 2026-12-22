extends Node

signal input_changed
# A stick held through a change of choices must return to neutral first.
signal choices_changed
var pad:=false:
	set(value):
		if pad==value:return
		pad=value
		input_changed.emit()

const COMBAT_KEYS:={"U":"RB","I":"LT","O":"RT","Space":"B","P":"LB"}

# Only translate standalone key names in combat instructions.
func combat_text(message:String) -> String:
	if not pad:return message
	var words:=message.split(" ")
	for i in words.size():
		var key:=words[i].trim_suffix(",").trim_suffix(".")
		if COMBAT_KEYS.has(key):words[i]=COMBAT_KEYS[key]+words[i].substr(key.length())
	return " ".join(words)

func hint(keyboard:String,controller:String) -> String:
	return controller if pad else keyboard

func _ready() -> void:
	ThemeDB.fallback_font=preload("res://fonts/AlegreyaSans-Medium.ttf")
	process_mode=Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode=Input.MOUSE_MODE_HIDDEN
	pad=not Input.get_connected_joypads().is_empty()
	get_tree().scene_changed.connect(_install_controller)
	# Launching directly into the main scene can skip scene_changed.
	_install_controller.call_deferred()
	var attack:=InputEventJoypadButton.new()
	attack.device=-1
	attack.button_index=JOY_BUTTON_RIGHT_SHOULDER
	InputMap.action_add_event("basic_attack",attack)
	for axis in [JOY_AXIS_TRIGGER_RIGHT,JOY_AXIS_TRIGGER_LEFT]:
		var trigger:=InputEventJoypadMotion.new()
		trigger.device=-1
		trigger.axis=axis
		trigger.axis_value=1.0
		InputMap.action_add_event("technique_2" if axis==JOY_AXIS_TRIGGER_RIGHT else "technique_1",trigger)
	var view:=InputEventJoypadButton.new()
	view.device=-1
	view.button_index=JOY_BUTTON_BACK
	InputMap.add_action("show_map")
	InputMap.action_add_event("show_map",view)

func _install_controller() -> void:
	var scene:=get_tree().current_scene
	# Pilgrimage handles its own lock-on, sprint and equipment controls.
	if not scene or scene.scene_file_path=="res://pilgrimage.tscn":return
	if scene.has_node("XboxController"):return
	var controller:=preload("res://controller.gd").new()
	controller.name="XboxController"
	scene.add_child(controller)

# Only active menu controls opt into pointer input. Paused effects like
# receiving a boon and hidden title scenes in Sandbox keep the cursor hidden.
func menu_open() -> bool:
	for boss in get_tree().get_nodes_in_group("dev_cursor"):
		if boss.dev_mode:return true
	# Standalone HUD buttons accept clicks without taking movement from the gamepad.
	for button in get_tree().get_nodes_in_group("cursor_button"):
		if button.is_visible_in_tree() and button.can_process():return true
	return controller_menu_open()

func controller_menu_open() -> bool:
	for menu in get_tree().get_nodes_in_group("cursor_menu"):
		if menu is Window:
			if menu.visible:return true
		elif menu.is_visible_in_tree() and menu.can_process():return true
	return false

func _process(_dt:float) -> void:
	var mode:=Input.MOUSE_MODE_VISIBLE if menu_open() else Input.MOUSE_MODE_HIDDEN
	if Input.mouse_mode!=mode:Input.mouse_mode=mode

func _input(event:InputEvent) -> void:
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventGesture:
		if not menu_open():get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey or not event.pressed:return
	# Custom menus consume their own keys first. Give native button grids the
	# same movement without changing input actions or capturing seed text.
	var owner:=get_viewport().gui_get_focus_owner()
	if not owner or not owner.is_visible_in_tree():return
	if owner is LineEdit and event.keycode in [KEY_A,KEY_D]:return
	var sides:={KEY_W:SIDE_TOP,KEY_A:SIDE_LEFT,KEY_S:SIDE_BOTTOM,KEY_D:SIDE_RIGHT}
	if not sides.has(event.keycode):return
	var next:=owner.find_valid_focus_neighbor(sides[event.keycode])
	if next:
		next.grab_focus()
		get_viewport().set_input_as_handled()
