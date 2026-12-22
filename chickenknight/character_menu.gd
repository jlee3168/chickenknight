extends Control
const Units:=preload("res://combat_units.gd")

const Birds := preload("res://hatchlings.gd")
const GOLD := Color("f5ce85")
const PALE := Color("fff3d9")
const TRAITS := ["20% larger slash radius","50% larger slash radius","+50% damage","30% faster attacks"]
var selected := 0
var choosing:=false
var seed_box:=LineEdit.new()
var random_button:=Button.new()
var dev_button:=Button.new()
var boss_picker:=Button.new()
var modes:=Button.new()
var mode_page:=false
var unlock_button:=Button.new()
var unlocks:=preload("res://unlock_menu.gd").new()
var descent_button:=Button.new()
var pilgrimage_button:=Button.new()
var sandbox_button:=Button.new()
var god_button:=Button.new()
var gauntlet_button:=Button.new()
var stats_button:=Button.new()
var guide_button:=Button.new()
var guide:=preload("res://field_guide.gd").new()
var change_button:=Button.new()
var back:=Button.new()
const TECHNIQUE_LABELS:=["I   Pierce \u00b7 5s","O   Charge \u00b7 10s","P   Hub item"]
var technique_slots:=HBoxContainer.new()
var basic:=Label.new()
var previews: Array[Sprite2D] = []
const UI:=preload("res://votive_ui.gd")
var arena:=preload("res://title_arena.gd").new()
var lettering:=UI.font(true)
var preview_id:=-1
var run_frame:=0.0
@onready var player := get_node("../../../Player")

func _ready() -> void:
	add_to_group("cursor_menu")
	KeyboardOnly.input_changed.connect(queue_redraw)
	name="Characters"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(arena)
	set_process(false)
	for id in Birds.NAMES.size():
		var sprite:=Sprite2D.new()
		sprite.texture=Birds.sheet(id,0)
		sprite.material=player.get_node("Standing").material
		sprite.scale=Vector2.ONE*3
		sprite.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(sprite)
		previews.append(sprite)
	seed_box.placeholder_text="Enter seed"
	seed_box.alignment=HORIZONTAL_ALIGNMENT_CENTER
	seed_box.max_length=12
	seed_box.text_changed.connect(func(_text): queue_redraw())
	seed_box.text_submitted.connect(func(_text): get_parent()._play())
	boss_picker.text=KeyboardOnly.hint("Boss rooms  [F1]","Boss rooms  [LS]")
	KeyboardOnly.input_changed.connect(func():boss_picker.text=KeyboardOnly.hint("Boss rooms  [F1]","Boss rooms  [LS]"))
	boss_picker.pressed.connect(func():get_node("../../DevKeys").open())
	dev_button.toggle_mode=true
	dev_button.tooltip_text="Start Play or Boss Gauntlet with developer controls enabled."
	dev_button.toggled.connect(_dev_label)
	_dev_label(false)
	random_button.text="Random seed"
	random_button.pressed.connect(func():
		seed_box.clear()
		get_node("../Play").grab_focus()
		queue_redraw())
	unlock_button.text="Unlockables"
	unlock_button.pressed.connect(unlocks.open)
	descent_button.text="Descent"
	descent_button.tooltip_text="Clear seven chambers per region, choose your gates and confront each of five bosses."
	descent_button.pressed.connect(get_parent().new_run.bind(false,true))
	pilgrimage_button.text="Pilgrimage"
	pilgrimage_button.tooltip_text="Combat trial   ·   Stamina, posture and directional attacks"
	pilgrimage_button.pressed.connect(func():get_tree().change_scene_to_file("res://pilgrimage.tscn"))
	sandbox_button.text="Sandbox"
	sandbox_button.tooltip_text="Practice techniques and test boons against a training dummy."
	sandbox_button.pressed.connect(func():get_tree().change_scene_to_file("res://movement_test.tscn"))
	god_button.text="God Gauntlet"
	god_button.tooltip_text="Mount Olympus   ·   Red Falcon Veyra   ·   3 lives"
	god_button.pressed.connect(get_parent().new_run.bind(true,false,true))
	gauntlet_button.text="Boss Gauntlet"
	gauntlet_button.tooltip_text="%d bosses   ·   3 lives   ·   3 flasks per fight"%(get_parent().court.STAGES.size()-1)
	gauntlet_button.pressed.connect(get_parent().new_run.bind(true))
	stats_button.text="All-Time Stats"
	stats_button.pressed.connect(get_parent().records.open.bind(true))
	guide_button.text="Field Guide"
	guide_button.pressed.connect(guide.open.bind(0))
	change_button.text="Characters"
	change_button.pressed.connect(characters.bind(true))
	modes.text="Gamemode"
	modes.pressed.connect(_modes.bind(true))
	back.text="Back"
	back.pressed.connect(_back)
	for node in [modes,seed_box,random_button,change_button,gauntlet_button,god_button,pilgrimage_button,sandbox_button,descent_button,guide_button,stats_button,unlock_button,boss_picker,dev_button,back]:
		add_child(node)
		node.set_anchors_preset(Control.PRESET_CENTER)
		node.add_theme_font_size_override("font_size",15)
		node.add_theme_color_override("font_color",PALE)
	for b in [get_node("../Play"),gauntlet_button,god_button,pilgrimage_button,sandbox_button,descent_button]:
		UI.style_button(b,15 if b in [god_button,gauntlet_button] else 20,true)
	for b in [modes,change_button,guide_button,stats_button,unlock_button,random_button,boss_picker,dev_button]:
		UI.style_button(b,15)
	UI.style_button(back)
	seed_box.add_theme_font_size_override("font_size",13)
	for state in ["normal","focus"]:
		seed_box.add_theme_stylebox_override(state,random_button.get_theme_stylebox(state))
	_setup_techniques()
	add_child(unlocks)
	add_child(guide)
	resized.connect(_layout)
	_layout()

func _setup_techniques() -> void:
	add_child(technique_slots)
	technique_slots.hide()
	technique_slots.add_theme_constant_override("separation",8)
	technique_slots.add_child(basic)
	basic.custom_minimum_size=Vector2(87,34)
	basic.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	basic.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	basic.add_theme_font_size_override("font_size",14)
	basic.add_theme_color_override("font_color",GOLD)
	basic.tooltip_text="Tap U to attack once. Hold to repeat."
	basic.mouse_filter=Control.MOUSE_FILTER_STOP
	for title in TECHNIQUE_LABELS:
		var slot:=Label.new()
		technique_slots.add_child(slot)
		slot.custom_minimum_size=Vector2(108,34)
		slot.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		slot.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		slot.add_theme_font_size_override("font_size",13)
		slot.add_theme_color_override("font_color",GOLD if title!="P   Hub item" else Color("ddbb9d"))
		slot.text=title

func _dev_label(enabled:bool) -> void:
	queue_redraw()
	dev_button.text="Dev Mode  %s  [9]" % ("ON" if enabled else "OFF")

func _layout() -> void:
	var base:=(size/2).round()-Vector2(384,216)
	var play:=get_node("../Play") as Button
	play.text="Play" if choosing else "Play Roguelike"
	var rows:=_rows()
	for j in rows.size():
		var row:Array=rows[j]
		for k in row.size():
			var b:Control=row[k]
			b.position=base+Vector2(41+k*132,132+j*37)
			b.size=Vector2(258 if row.size()==1 else 126,32)
	if not mode_page:back.position=base+Vector2(186,363)
	if not mode_page:back.size=Vector2(94,32)
	technique_slots.position=base+Vector2(298,357)
	if choosing:
		play.position=base+Vector2(46,363)
		play.size=Vector2(130,32)
	queue_redraw()

func valid_seed() -> bool:
	if seed_box.text.length()>8:
		return false
	for digit in seed_box.text.to_upper():
		if not digit in "0123456789ABCDEF":
			return false
	return true

func requested_seed() -> int:
	return -1 if seed_box.text.is_empty() else seed_box.text.hex_to_int()

func _rows()->Array:
	if mode_page:return [[gauntlet_button,god_button],[pilgrimage_button],[descent_button],[sandbox_button],[boss_picker,dev_button],[back]]
	return [[get_node("../Play")],[change_button],[modes],[guide_button,unlock_button],[stats_button],[seed_box,random_button]]

func _back():
	if mode_page:_modes(false)
	else:characters(false)

func _modes(open:bool):
	mode_page=open
	choosing=false
	for control in [get_node("../Play"),modes,change_button,guide_button,unlock_button,stats_button,seed_box,random_button]:control.visible=not open
	for control in [gauntlet_button,god_button,pilgrimage_button,sandbox_button,descent_button,boss_picker,dev_button,back]:control.visible=open
	_layout()
	if open:gauntlet_button.grab_focus()
	else:modes.grab_focus()

func characters(open: bool) -> void:
	_modes(false)
	choosing=open
	var play:=get_node("../Play") as Button
	_preview(-1)
	arena.visible=not open
	_layout()
	for control in [modes,seed_box,random_button,change_button,guide_button,stats_button,unlock_button]:
		control.visible=not open
	back.visible=open
	technique_slots.visible=open
	if play.is_visible_in_tree():play.grab_focus()
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	if guide.visible:
		guide.navigate(event.keycode)
		if event.keycode in [KEY_TAB,KEY_ESCAPE,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_Q,KEY_E,KEY_W,KEY_S,KEY_A,KEY_D]:get_viewport().set_input_as_handled()
		return
	if unlocks.visible:
		unlocks.navigate(event.keycode)
		get_viewport().set_input_as_handled()
		return
	if mode_page and event.keycode==KEY_ESCAPE:
		_modes(false)
		get_viewport().set_input_as_handled()
		return
	# A click on the background can leave the title without a focused button.
	if KeyboardOnly.pad and not get_viewport().gui_get_focus_owner() and event.keycode in [KEY_ENTER,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
		_rows()[0][0].grab_focus()
	if not choosing and event.keycode in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]:
		var focus:=get_viewport().gui_get_focus_owner()
		if focus==seed_box and event.keycode in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:return
		var rows:=_rows()
		for i in rows.size():
			var col:int=rows[i].find(focus)
			if col<0:continue
			if event.keycode in [KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT]:
				if rows[i].size()==2:rows[i][1-col].grab_focus()
				else:rows[-1 if i!=rows.size()-1 else 0][0].grab_focus()
			else:
				var row:Array=rows[posmod(i+(-1 if event.keycode in [KEY_UP,KEY_W] else 1),rows.size())]
				row[mini(col,row.size()-1)].grab_focus()
			break
		get_viewport().set_input_as_handled()
		return
	if seed_box.has_focus():
		if event.keycode==KEY_ESCAPE:
			get_node("../Play").grab_focus()
		return
	if not choosing and event.is_action_pressed("toggle_dev_mode"):
		dev_button.button_pressed=not dev_button.button_pressed
		get_viewport().set_input_as_handled()
		return
	if event.keycode==KEY_ESCAPE and choosing:
		characters(false)
		get_viewport().set_input_as_handled()
		return
	var cursor:=preview_id if choosing and preview_id>=0 else selected
	match event.keycode:
		KEY_LEFT, KEY_A, KEY_W, KEY_UP: select(posmod(cursor-1,4))
		KEY_RIGHT, KEY_D, KEY_S, KEY_DOWN: select((cursor+1)%4)
		KEY_1,KEY_2,KEY_3,KEY_4: select(event.keycode-KEY_1)
		_:return
	get_viewport().set_input_as_handled()

func select(id: int) -> void:
	if not choosing:characters(true)
	if player.evolutions.character_unlocked(id):
		selected=id
	_preview(id)
	get_node("../Play").grab_focus()
	queue_redraw()

func _preview(id: int) -> void:
	if id==preview_id:return
	if preview_id>=0:
		var previous:=previews[preview_id]
		previous.hframes=1
		previous.texture=Birds.sheet(preview_id,0)
	preview_id=id
	run_frame=0
	set_process(id>=0)
	if id>=0:
		var sprite:=previews[id]
		sprite.texture=Birds.sheet(id,1)
		sprite.hframes=player.FRAMES_PER_DIRECTION*2
		sprite.frame=player.FRAMES_PER_DIRECTION
	queue_redraw()

func _process(delta: float) -> void:
	if preview_id<0 or not is_visible_in_tree():return
	run_frame=fmod(run_frame+delta*player.run_fps,player.FRAMES_PER_DIRECTION)
	previews[preview_id].frame=player.FRAMES_PER_DIRECTION+int(run_frame)

func _gui_input(e:InputEvent) -> void:
	if not choosing or not e is InputEventMouseButton or not e.pressed or e.button_index!=MOUSE_BUTTON_LEFT:return
	for i in previews.size():
		if card(i).has_point(e.position):
			select(i)
			accept_event()
			return

func card(id: int) -> Rect2:
	return Rect2((size*0.5).round()+Vector2(-343+176*id,-113),Vector2(158,181))

func label(text: String, at: Vector2, px: int, color: Color, serif:=false) -> void:
	var font:Font=lettering if serif else ThemeDB.fallback_font
	var start:=at-Vector2(340,0)
	if serif:
		draw_string(font,start+Vector2(0,3),text,HORIZONTAL_ALIGNMENT_CENTER,680,px,Color("281020"))
		draw_string(font,start+Vector2(0,1),text,HORIZONTAL_ALIGNMENT_CENTER,680,px,Color("a15333"))
	draw_string(font,start,text,HORIZONTAL_ALIGNMENT_CENTER,680,px,color)

func grouped(value: int) -> String:
	var digits:=str(value)
	for i in range(digits.length()-3,0,-3):
		digits=digits.insert(i,",")
	return digits

func _draw() -> void:
	var mid:=(size*0.5).round()
	for preview in previews:preview.visible=choosing
	if not choosing:
		draw_set_transform(mid-Vector2(384,216))
		draw_rect(Rect2(24,16,292,400),Color("090b0edd"))
		draw_rect(Rect2(24,16,292,400),UI.BRONZE,false,1)
		draw_rect(Rect2(29,21,282,390),Color("39392d"),false,1)
		for x in [29,311]:
			for y in [21,411]:UI.gem(self,Vector2(x,y),5,UI.GOLD)
		preload("res://title_logo.gd").lettering(self)
		UI.rule(self,49,121,242)
		UI.gem(self,Vector2(170,121),8,UI.DARK)
		UI.gem(self,Vector2(170,121),5,UI.GOLD)
		var heat=player.get_parent().heat
		if not mode_page:
			UI.label(self,Vector2(40,368),"Dev Mode   ·   Practice only" if dev_button.button_pressed else ("Heat available" if heat.unlocked else "Clear Roguelike to unlock Heat"),260,14,UI.ASH,true)
			if heat.unlocked:
				UI.panel(self,Rect2(390,347,286,59),UI.BRONZE)
				UI.label(self,Vector2(391,368),"Heat mastery    ·    Best %d"%heat.best,284,17,UI.GOLD,true,true)
				for i in heat.COST.size():preload("res://heat_menu.gd").star(self,Vector2(453+32*i,387),heat.stars & (1<<i)!=0,10)
		else:UI.label(self,Vector2(40,368),"Gamemode",260,18,UI.GOLD,true,true)
		UI.rule(self,49,379,242)
		if valid_seed():
			UI.label(self,Vector2(35,399),Birds.NAMES[selected]+"     ·     "+grouped(player.get_parent().house.gold)+" gold",270,15,UI.PALE,true,true)
		else:UI.label(self,Vector2(36,398),"Seed needs 1–8 digits from 0–9 or A–F",268,13,Color("ffb293"),true)
		return
	UI.page(self,"C H A R A C T E R S","", KeyboardOnly.hint("A D   Choose     ·     Enter   Play     ·     Esc   Back","D-pad   Choose     A   Play     B   Back"))
	draw_set_transform(Vector2.ZERO)
	var kills:int=player.evolutions.lifetime_kills()
	label(grouped(kills)+" lifetime kills",mid+Vector2(-173,-141),16,GOLD)
	label("←  →   Choose      ·      "+KeyboardOnly.hint("Enter","A")+"   Play "+Birds.NAMES[selected],mid+Vector2(143,-141),13,PALE)
	for id in previews.size():
		var locked:bool=not player.evolutions.character_unlocked(id)
		previews[id].modulate=Color("897080") if locked else Color.WHITE
		var center:=card(id).position+Vector2(79,0)
		UI.panel(self,card(id).grow(3),GOLD if id==selected else UI.LINE)
		var active:=id==selected
		var running:=id==preview_id
		draw_set_transform(center+Vector2(0,117),0,Vector2(1,0.14))
		draw_circle(Vector2.ZERO,48,Color("281020"))
		draw_set_transform(center+Vector2(34,96),PI-0.21,Vector2.ONE*2)
		Birds.weapon(self,id,1)
		draw_set_transform(Vector2.ZERO)
		# Running frames have 16 pixels below their center, standing frames have 18.
		previews[id].position=center+Vector2(-15,69 if running else 63)
		label(Birds.NAMES[id],center+Vector2(0,147),26,Color.WHITE if active or running else GOLD,true)
		if locked:
			var goal:int=Birds.KILL_GOALS[id]
			label("Locked · "+grouped(goal)+" kills",center+Vector2(0,170),13,PALE)
			var start:=center+Vector2(-66,177)
			draw_rect(Rect2(start,Vector2(132,3)),Color("281020"))
			draw_rect(Rect2(start,Vector2(floor(132.0*kills/goal),3)),GOLD)
		else:
			label(Birds.WEAPONS[id],center+Vector2(0,170),14,PALE)
		if active:
			for side in [-1,1]:
				var gem:=center+Vector2(67*side,139)
				draw_colored_polygon([gem+Vector2.UP*6,gem+Vector2.RIGHT*4,gem+Vector2.DOWN*6,gem+Vector2.LEFT*4],GOLD)
				draw_circle(gem,2,Color("c13035"))
	var detail:=preview_id if preview_id>=0 else selected
	label(TRAITS[detail],mid+Vector2(0,90),16,GOLD)
	var stats := "%d damage     •     %s     •     %.2f attacks/s" % [
		Birds.DAMAGE[detail]*Units.SCALE,"%d px homing radius"%Birds.AXE_RANGE if detail==Birds.OWLET else "%.1f px radius"%(player.SLASH_RADIUS*Birds.REACH[detail]),
		(1+Birds.HASTE[detail]/100.0)/player.ATTACK_INTERVAL]
	label(stats,mid+Vector2(0,110),14,PALE)
	label(Birds.PASSIVES[detail]+"   ·   "+Birds.DESCRIPTIONS[detail],mid+Vector2(0,133),15,GOLD)
	basic.text=KeyboardOnly.hint("U","RB")+("   Axe" if selected==Birds.OWLET else "   Slash")
	for i in 3:
		var slot:=technique_slots.get_child(i+1) as Label
		slot.text=KeyboardOnly.combat_text(TECHNIQUE_LABELS[i])
