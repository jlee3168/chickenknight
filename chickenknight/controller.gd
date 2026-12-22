extends Node

# Added last so modal menus receive the translated key before consuming the pad event.
const ARROWS:={JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,
	JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT}
const MENU:={JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_START:KEY_ESCAPE,
	JOY_BUTTON_BACK:KEY_TAB,JOY_BUTTON_RIGHT_SHOULDER:KEY_TAB,JOY_BUTTON_LEFT_SHOULDER:KEY_TAB,
	JOY_BUTTON_X:KEY_R,JOY_BUTTON_Y:KEY_K,JOY_BUTTON_RIGHT_STICK:KEY_F}
const FIELD:={JOY_BUTTON_A:KEY_E,JOY_BUTTON_Y:KEY_E,JOY_BUTTON_LEFT_SHOULDER:KEY_P,
	JOY_BUTTON_START:KEY_ESCAPE}
const ACTIONS:={JOY_BUTTON_B:"dodge",JOY_BUTTON_X:"heal"}
var held:={}
var stick:=Vector2.ZERO
var direction:=0
var dpad_direction:=0
var wait_for_center:=false
var repeat_at:=0
var translating:=false

func _ready() -> void:
	process_mode=PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(_connection)
	KeyboardOnly.choices_changed.connect(_reset_navigation)

func _reset_navigation() -> void:
	direction=0
	dpad_direction=0
	wait_for_center=stick.length()>=0.35

func _connection(_id:int,connected:bool) -> void:
	if connected:
		KeyboardOnly.pad=true
		return
	_release()
	if Input.get_connected_joypads().is_empty():KeyboardOnly.pad=false

func _release() -> void:
	for action in held.values():Input.action_release(action)
	held.clear()
	stick=Vector2.ZERO
	_reset_navigation()

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_EXIT_TREE:_release()

func _menu() -> bool:
	return get_tree().paused or get_parent().scene_file_path=="res://sandbox.tscn" or KeyboardOnly.controller_menu_open()

func _key(code:int,shift:=false) -> void:
	# Local events keep menu presses out of the global combat action state.
	var viewport:=get_viewport()
	translating=true
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.pressed=down
		event.shift_pressed=shift
		viewport.push_input(event,true)
	translating=false
	viewport.set_input_as_handled()

func _process(_delta:float) -> void:
	if (direction or dpad_direction) and Time.get_ticks_msec()>=repeat_at:
		if not _menu():
			_reset_navigation()
			return
		_key(dpad_direction if dpad_direction else _stick_direction())
		repeat_at=Time.get_ticks_msec()+155

func _stick_direction() -> int:
	if absf(stick.y)>absf(stick.x):return KEY_DOWN if stick.y>0 else KEY_UP
	return KEY_RIGHT if stick.x>0 else KEY_LEFT

func _motion(event:InputEventJoypadMotion) -> void:
	if absf(event.axis_value)>0.5:KeyboardOnly.pad=true
	if event.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
		if _menu():get_viewport().set_input_as_handled()
		return
	stick[event.axis]=event.axis_value
	if stick.length()<0.35:
		direction=0
		wait_for_center=false
	if not _menu():
		direction=0
		return
	get_viewport().set_input_as_handled()
	if dpad_direction or wait_for_center or stick.length()<0.65:return
	var next:=_stick_direction()
	if direction==next:return
	if direction:
		# The two axes arrive separately. A diagonal flick is one step.
		if (direction in [KEY_UP,KEY_DOWN])!=(next in [KEY_UP,KEY_DOWN]):return
	direction=next
	repeat_at=Time.get_ticks_msec()+400
	_key(direction)

func _input(event:InputEvent) -> void:
	if event is InputEventKey and not translating and event.pressed:
		KeyboardOnly.pad=false
		return
	if event is InputEventJoypadMotion:
		_motion(event)
		return
	if not event is InputEventJoypadButton:return
	KeyboardOnly.pad=true
	var button:int=event.button_index
	if not event.pressed and ARROWS.get(button,0)==dpad_direction:
		dpad_direction=0
	if held.has(button) and not event.pressed:
		Input.action_release(held[button])
		held.erase(button)
	var menu:=_menu()
	if not menu and button==JOY_BUTTON_RIGHT_SHOULDER:return
	get_viewport().set_input_as_handled()
	if not event.pressed:return
	if button==JOY_BUTTON_LEFT_STICK and get_parent().has_node("Life/DevKeys"):
		_key(KEY_F1)
		return
	if menu:
		_reset_navigation()
		if ARROWS.has(button):
			dpad_direction=ARROWS[button]
			repeat_at=Time.get_ticks_msec()+400
		var code:int=ARROWS.get(button,MENU.get(button,0))
		if get_parent().scene_file_path=="res://sandbox.tscn":
			code={JOY_BUTTON_START:KEY_SPACE,JOY_BUTTON_Y:KEY_T}.get(button,code)
		if code:_key(code,button==JOY_BUTTON_LEFT_SHOULDER)
		return
	var crow=get_parent().get_node_or_null("Route/Crow")
	if crow and crow.magpie and crow.magpie.state==crow.Magpie.OFFER and button in [JOY_BUTTON_A,JOY_BUTTON_B]:
		_key(KEY_Y if button==JOY_BUTTON_A else KEY_N)
	elif ACTIONS.has(button):
		# B closing a menu must never count as a dodge on the first resumed frame.
		held[button]=ACTIONS[button]
		Input.action_press(held[button])
	elif FIELD.has(button):_key(FIELD[button])
