extends ColorRect
const Units:=preload("res://combat_units.gd")

const Items:=preload("res://blessings.gd")
var details:=Label.new()
var choices:Array[Button]=[]
@onready var hud:=get_parent()

func _ready() -> void:
	add_to_group("cursor_menu")
	name="Corruption"
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color=Color("100719f2")
	hide()
	var panel:=VBoxContainer.new()
	add_child(panel)
	panel.custom_minimum_size=Vector2(672,380)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_MINSIZE)
	panel.add_theme_constant_override("separation",10)
	for line in ["Dark Orb","Exchange one item for its cursed form. The original leaves the reward pool."]:
		var label:=Label.new()
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.text=line
		label.add_theme_font_size_override("font_size",25 if line=="Dark Orb" else 14)
		label.add_theme_color_override("font_color",Color("ff97ca") if line=="Dark Orb" else Color("f4dcbd"))
		panel.add_child(label)
	details.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	details.add_theme_font_size_override("font_size",14)
	details.add_theme_color_override("font_color",Color("ff97ca"))
	panel.add_child(details)
	var grid:=GridContainer.new()
	grid.columns=1
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",10)
	panel.add_child(grid)
	for i in Items.CURSE_SOURCES.size():
		var id:int=Items.CURSE_IDS[i]
		var button:=Button.new()
		button.custom_minimum_size=Vector2(672,70)
		button.icon=Items.icon(id)
		button.add_theme_constant_override("icon_max_width",28)
		button.add_theme_font_size_override("font_size",13)
		for state in ["normal","hover","pressed","disabled"]:
			var box:=StyleBoxFlat.new()
			box.bg_color=Color("30132d") if state=="normal" else Color("1c1525") if state=="disabled" else Color("582043")
			box.border_color=Color("533449") if state=="disabled" else Items.COLORS[Items.Tier.CURSED]
			box.set_border_width_all(1)
			box.content_margin_left=8
			button.add_theme_stylebox_override(state,box)
		button.pressed.connect(trade.bind(i))
		grid.add_child(button)
		choices.append(button)
	var leave:=Button.new()
	leave.text="Leave the orb    ·    Esc"
	leave.pressed.connect(close)
	panel.add_child(leave)

func open() -> void:
	var waves=hud.court.waves
	if get_tree().paused or not waves.orb_in_reach():return
	details.text="%d / %d uses left    ·    %d HP per trade    ·    %.1f HP available"%[waves.orb_remaining(),waves.ORB_USES,waves.ORB_COST*Units.SCALE,hud.player.health*Units.SCALE]
	if hud.player.health<waves.ORB_COST:details.text+="    ·    Not enough HP"
	elif hud.player.health==waves.ORB_COST:details.text+="    ·    Lethal"
	for i in choices.size():
		var source:int=Items.CURSE_SOURCES[i]
		var id:int=Items.CURSE_IDS[i]
		var count:int=hud.player.orb_available(source)
		if not hud.player.evolutions.enabled(id):
			choices[i].disabled=true
			choices[i].text=Items.NAMES[id]+"   ·   "+("Disabled in Unlock Items" if hud.player.evolutions.unlocked(id) else "Locked at the hub casino")
			continue
		choices[i].disabled=count==0 or hud.player.health<waves.ORB_COST
		choices[i].text="%s  →  %s\n%s"%[Items.NAMES[source],Items.NAMES[id],Items.description(id)]
	get_tree().paused=true
	show()
	for choice in choices:
		if not choice.disabled:
			choice.grab_focus()
			break

func trade(i:int) -> void:
	if visible and hud.court.waves.corrupt(i):
		close()
		if hud.player.health<=0:hud.court.lose_life()

func close() -> void:
	hide()
	get_tree().paused=false
	hud.queue_redraw()

func _input(event:InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()
