extends Control

# Draw above both the title and combat HUD. Reuse each encounter's existing controls.
const UI:=preload("res://votive_ui.gd")
@onready var hud:=$"../../HUD/Bars"
@onready var nest:=$"../Nest"
@onready var court:=get_node("../..")
var jumps:=MenuButton.new()
var tools:Array[Button]=[]
var cursor:=0
var option:=-1

func _ready() -> void:
	add_to_group("cursor_menu")
	name="DevKeys"
	jumps.text="Jump to boss"
	jumps.hide()
	add_child(jumps)
	jumps.get_popup().id_pressed.connect(jump)
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()

func title_open()->bool:
	return nest.title and nest.menu.is_visible_in_tree() and not nest.menu.choosing and not nest.menu.guide.visible and not nest.menu.unlocks.visible

func can_open()->bool:
	if get_tree().paused or visible or court.impact_frame or court.get_node("Impact").pending:return false
	if nest.title:return title_open()
	return not nest.visible and hud.is_visible_in_tree() and not hud.get_node("Rewards").visible and (court.room==court.Room.LOBBY or hud.boss.dev_mode)

func build_jumps():
	var list:=jumps.get_popup()
	list.clear()
	var lobby:bool=nest.title or court.room==court.Room.LOBBY
	if not court.god_gauntlet:
		var order:Array=court.WAVE_ROUTE if nest.title else court.boss_order
		for id in order.slice(1):
			list.add_item(court.STAGES[id],id)
		for id in court.PRACTICE:
			list.add_item(court.PRACTICE[id]+"   ·   Practice",id)
	if lobby or court.god_gauntlet:
		for stage in range(1,court.GOD_ROOMS.size()):
			var id:int=court.GOD_ROOMS[stage]
			var title:String="Corvus" if id==court.Room.GARDEN else court.GOD_STAGES[stage]
			list.add_item(title+"   ·   God Gauntlet",id)

func jump(id:int):
	var gods:bool=id in court.GOD_ROOMS
	if nest.title or gods!=court.god_gauntlet:
		nest.new_run(gods,false,gods,id)
	else:
		court.jump_to_boss(id)

func open() -> void:
	if not can_open():return
	build_jumps()
	tools.assign([jumps])
	if hud.boss.dev_mode and not nest.title:
		for parent in [hud,hud.get_node("Tests")]:
			for child in parent.get_children():
				if child is Button and child!=hud.boss_picker and child.is_visible_in_tree() and not child.disabled:
					if child==hud.random_build:tools.insert(1,child)
					else:tools.append(child)
	cursor=0
	option=0 if nest.title or court.room==court.Room.LOBBY else -1
	hud.player.clear_combat_input()
	get_tree().paused=true
	show()
	queue_redraw()

func back():
	if option>=0 and tools.size()>1:option=-1
	else:close()

func close() -> void:
	hide()
	get_tree().paused=false

func activate() -> void:
	var button:=tools[cursor]
	if button is MenuButton or button is OptionButton:
		var choices:PopupMenu=button.get_popup()
		if option<0:
			if button==jumps:option=maxi(0,choices.get_item_index(court.room))
			elif choices.item_count>0:option=maxi(0,button.selected) if button is OptionButton else 0
			return
		if choices.is_item_disabled(option) or choices.is_item_separator(option):return
		close()
		if button is OptionButton:
			button.select(option)
			button.item_selected.emit(option)
		else:choices.id_pressed.emit(choices.get_item_id(option))
	else:
		close()
		if button.toggle_mode:button.button_pressed=not button.button_pressed
		button.pressed.emit()

func _input(e:InputEvent) -> void:
	if visible and e is InputEventMouseButton and e.pressed:
		get_viewport().set_input_as_handled()
		var index:=cursor if option<0 else option
		var count:int=tools.size() if option<0 else tools[cursor].get_popup().item_count
		if e.button_index==MOUSE_BUTTON_RIGHT:
			back()
		elif e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			index=posmod(index+(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),count)
			if option<0:cursor=index
			else:option=index
		elif e.button_index==MOUSE_BUTTON_LEFT:
			var point:Vector2=e.position-(size/2).round()+Vector2(384,216)
			var start:=clampi(index-4,0,maxi(0,count-9))
			for j in mini(9,count-start):
				if Rect2(118,86+j*33,532,30).has_point(point):
					if option<0:cursor=start+j
					else:option=start+j
					activate()
					break
		queue_redraw()
		return
	if not e is InputEventKey or not e.pressed:return
	if not visible:
		if e.keycode!=KEY_F1 or e.echo or not can_open():return
		open()
	else:
		var step:=-1 if e.keycode in [KEY_UP,KEY_LEFT,KEY_W,KEY_A] or e.shift_pressed else 1
		match e.keycode:
			KEY_ESCAPE,KEY_F1:
				if not e.echo:
					back()
			KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_TAB,KEY_W,KEY_S,KEY_A,KEY_D:
				if option>=0:option=posmod(option+step,tools[cursor].get_popup().item_count)
				else:cursor=posmod(cursor+step,tools.size())
			KEY_ENTER,KEY_KP_ENTER:
				if not e.echo:activate()
		queue_redraw()
	get_viewport().set_input_as_handled()

func _draw() -> void:
	if tools.is_empty():return
	var button:=tools[cursor]
	var list:PackedStringArray=[]
	var index:=cursor
	if option<0:
		for tool in tools:list.append(tool.text+("   ✓" if tool.button_pressed else ""))
	else:
		var choices:PopupMenu=button.get_popup()
		for j in choices.item_count:list.append(choices.get_item_text(j))
		index=option
	var controls:=KeyboardOnly.hint("W S   Select       Enter   Apply       Esc   Back","D-pad   Select       A   Apply       B   Back")
	UI.page(self,"D E V   T O O L S","Encounter controls" if option<0 else button.text,controls+"       ·       %d / %d"%[index+1,list.size()])
	var start:=clampi(index-4,0,maxi(0,list.size()-9))
	for j in mini(9,list.size()-start):
		var y:=86+j*33
		var lit:=index==start+j
		draw_rect(Rect2(118,y,532,30),Color("49452b") if lit else Color("1e201b"))
		if lit:
			draw_rect(Rect2(118,y,532,30),UI.GOLD,false,1)
			UI.gem(self,Vector2(138,y+15),6,UI.GOLD)
		UI.label(self,Vector2(153,y+21),list[start+j],462,15,UI.PALE if lit else UI.ASH,true)
