extends ColorRect

const Items := preload("res://blessings.gd")
const GOLD := Color("ffdb89")
var host
const Exchange:=preload("res://item_exchange.gd")
var exchange:Exchange
var selected := 0
var filter:=OptionButton.new()
var toggle:Button
var rarity:=Label.new()
var amount := SpinBox.new()
var gifts: Array[Button] = []
var effect := Label.new()
var owned := Label.new()
var status := Label.new()
var panel := Control.new()

func _button(title: String, x: int, y: int, width: int, action: Callable) -> Button:
	var b:=Button.new()
	b.text=title
	b.position=Vector2(x,y)
	b.size=Vector2(width,32)
	b.add_theme_font_size_override("font_size",13)
	b.pressed.connect(action)
	panel.add_child(b)
	return b

func _label(node: Label, title: String, x: int, y: int) -> void:
	node.text=title
	node.position=Vector2(x,y)
	node.add_theme_font_size_override("font_size",14)
	node.add_theme_color_override("font_color",GOLD)
	panel.add_child(node)

func _ready() -> void:
	if not host:host=get_parent()
	add_to_group("cursor_menu")
	name="GrantMenu"
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color=Color("090815f5")
	hide()
	add_child(panel)
	panel.custom_minimum_size=Vector2(696,404)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_MINSIZE)
	_label(Label.new(),"DEV   /   PICK ITEMS",0,6)
	filter.position=Vector2(192,0)
	filter.size=Vector2(219,32)
	filter.add_item("All sets")
	for group in Items.Sets.NAMES:filter.add_item(group)
	filter.item_selected.connect(_filter)
	panel.add_child(filter)
	toggle=_button("Equip",425,0,124,_toggle)
	_button("Resume   ·   Esc",556,0,140,close)
	var gift_group:=ButtonGroup.new()
	gifts.resize(Items.NAMES.size())
	var scroll:=ScrollContainer.new()
	scroll.position=Vector2(0,39)
	scroll.size=Vector2(420,359)
	scroll.follow_focus=true
	panel.add_child(scroll)
	var grid:=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",1)
	scroll.add_child(grid)
	for i in Items.inventory_order(0):
		if i in Items.CURSE_IDS:continue
		var b:=_button(Items.NAMES[i],0,0,195,_select.bind(i))
		b.reparent(grid,false)
		b.custom_minimum_size=Vector2(195,22)
		b.clip_text=true
		b.add_theme_color_override("font_color",Items.COLORS[Items.RARITY[i]])
		b.add_theme_font_size_override("font_size",12)
		b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		b.size.y=18
		b.icon=Items.icon(i)
		b.add_theme_constant_override("icon_max_width",13)
		b.toggle_mode=true
		b.button_group=gift_group
		b.add_theme_color_override("font_pressed_color",GOLD)
		b.add_theme_color_override("icon_pressed_color",GOLD)
		gifts[i]=b
	_button("Fill empty slots",425,365,270,_add_all)
	_label(rarity,"",424,64)
	_label(Label.new(),"Item effect",424,118)
	_label(effect,"",424,154)
	effect.size=Vector2(272,48)
	effect.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_label(owned,"",424,209)
	_label(Label.new(),"Owned (0 or 1)",424,251)
	amount.min_value=0
	amount.max_value=1
	amount.step=1
	amount.position=Vector2(575,244)
	amount.size=Vector2(120,34)
	amount.get_line_edit().select_all_on_focus=true
	panel.add_child(amount)
	_button("Apply",424,289,271,_apply_total)
	_label(status,"",424,329)
	status.size=Vector2(271,36)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	exchange=Exchange.new(host.player,_swap)
	add_child(exchange)

func open() -> void:
	var hud=host
	if not hud.boss.dev_mode or get_tree().paused or hud.get_node("Rewards").visible or hud.court.get_node("Impact").pending:
		return
	get_tree().paused=true
	show()
	_select(selected)
	gifts[selected].grab_focus()

func close() -> void:
	if visible:
		hide()
		get_tree().paused=false

func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode==KEY_SPACE and get_viewport().gui_get_focus_owner()!=null and get_viewport().gui_get_focus_owner() in gifts:
		_select(gifts.find(get_viewport().gui_get_focus_owner()))
		if not event.echo:_toggle()
		get_viewport().set_input_as_handled()
	elif visible and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

func _select(id: int) -> void:
	selected=id
	gifts[id].button_pressed=true
	var tier: int=Items.RARITY[id]
	rarity.text=Items.TIERS[tier]+"   /   "+Items.NAMES[id]
	rarity.add_theme_color_override("font_color",Items.COLORS[tier])
	effect.text=Items.Sets.NAMES[Items.Sets.group(id)]+" · "+Items.description(id)
	status.text="Space to equip or remove."
	_refresh()

func _refresh() -> void:
	var count: int=host.player.owned_count(selected)
	owned.text=("Spare lives    " if selected==Items.EGG else "Owned    ")+str(count)+"    ·    %d / %d slots"%[host.player.collected,host.player.capacity]
	toggle.text="Remove" if count else "Swap" if host.player.inventory_full() else "Equip"
	for id in Items.ordered_ids():
		if gifts[id]:gifts[id].text=("✓ " if host.player.owned_count(id)>0 else "")+Items.NAMES[id]
	amount.max_value=maxi(1,count)
	amount.value=count
	amount.get_line_edit().text=str(count)

func _add_all() -> void:
	var hud=host
	if not visible or not hud.boss.dev_mode:
		return
	for id in Items.ordered_ids():
		if hud.player.inventory_full():break
		if id in Items.CURSE_IDS:continue
		hud.player.set_stack(id,1)
	hud.queue_redraw()
	_refresh()
	status.text="Slots filled. Curses require a Dark Orb."

func _apply_total() -> void:
	var hud=host
	if not visible or not hud.boss.dev_mode:
		return
	amount.apply()
	var count:=int(amount.value)
	if count>0 and hud.player.inventory_full() and hud.player.can_receive(selected):
		exchange.open(selected,_swap_done,true)
		return
	hud.player.set_stack(selected,count)
	hud.queue_redraw()
	_refresh()
	status.text="Set %s to %d"%[Items.NAMES[selected],count] if hud.player.owned_count(selected)==count else "Unavailable after use or corruption."

# Sandbox and developer swaps bypass the run's reward counter.
func _swap(incoming:int,outgoing:int) -> bool:
	return host.player.set_stack(incoming,1,outgoing)

func _swap_done(result:int) -> void:
	_refresh()
	host.queue_redraw()
	status.text="Equipped "+Items.NAMES[selected] if result==Exchange.SWAP else "Inventory unchanged."

func _filter(index:int) -> void:
	var first:=-1
	for id in Items.inventory_order(0):
		if not gifts[id]:continue
		gifts[id].visible=index==0 or Items.Sets.group(id)==index-1
		if gifts[id].visible and first<0:first=id
	if first>=0:
		_select(first)
		gifts[first].grab_focus()

func _toggle() -> void:
	amount.value=1 if host.player.owned_count(selected)==0 else 0
	amount.get_line_edit().text=str(int(amount.value))
	_apply_total()
