extends Button

var prompt:=ConfirmationDialog.new()
@onready var hud:=get_parent()

func _ready() -> void:
	name="ResetGame"
	text="Reset Game"
	tooltip_text="Clear all saved progress and return to the title screen"
	focus_mode=Control.FOCUS_NONE
	size=Vector2(150,30)
	add_theme_font_size_override("font_size",13)
	add_theme_color_override("font_color",Color("ff9696"))
	hide()
	add_child(prompt)
	prompt.add_to_group("cursor_menu")
	prompt.process_mode=Node.PROCESS_MODE_ALWAYS
	prompt.title="Reset entire game?"
	prompt.dialog_text="End this run and permanently erase all unlocks,\ngold, field guide discoveries and lifetime records?"
	prompt.ok_button_text="Erase progress"
	prompt.cancel_button_text="Cancel"
	prompt.dialog_hide_on_ok=false
	prompt.confirmed.connect(_confirm)
	prompt.canceled.connect(_cancel)
	pressed.connect(_open)

func _open() -> void:
	if not hud.boss.dev_mode or get_tree().paused or not is_visible_in_tree():return
	if hud.court.impact_frame or hud.court.get_node("Impact").pending:return
	get_tree().paused=true
	prompt.popup_centered()
	prompt.get_cancel_button().grab_focus()

func _cancel() -> void:
	prompt.hide()
	get_tree().paused=false

func _confirm() -> void:
	if not prompt.visible or not hud.boss.dev_mode:return
	var tracker=hud.player.evolutions
	var tree:=get_tree()
	var error:int=tracker.reset_progress()
	if error==OK:
		error=tree.reload_current_scene()
	if error==OK:
		tree.paused=false
	else:
		prompt.dialog_text="Reset could not finish. "+error_string(error)
