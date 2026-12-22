extends Control

const UI:=preload("res://votive_ui.gd")
const Stats:=preload("res://run_records.gd")
const Birds:=preload("res://hatchlings.gd")
const GOLD:=Color("ffda89")
const PALE:=Color("ffeed4")
const TABS:=["Combat","Build records","Loot & progress"]
var tabs:Array[Button]=[]
var back:=Button.new()
var retry:=Button.new()
var page:=0
var all_time:=false
var combat_only:=false
@onready var nest:=get_parent()
@onready var court:=get_node("../../..")
@onready var player:=court.get_node("Player")

func _ready() -> void:
	add_to_group("cursor_menu")
	name="Records"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()
	for i in TABS.size():
		var tab:=Button.new()
		tab.text=TABS[i]
		tab.toggle_mode=true
		tab.pressed.connect(select.bind(i))
		tabs.append(tab)
		_button(tab,Vector2((i-1)*174,-119))
	back.text="Menu    ·    Esc"
	back.pressed.connect(close)
	_button(back,Vector2(0,149))
	retry.text="Play again"
	retry.pressed.connect(replay)
	_button(retry,Vector2(88,149))

func _button(button:Button,at:Vector2) -> void:
	add_child(button)
	button.set_anchors_preset(Control.PRESET_CENTER)
	button.size=Vector2(164,29)
	button.position=size/2+at-button.size/2
	UI.style_button(button,14)
	button.add_theme_color_override("font_pressed_color",GOLD)

func open(history:bool) -> void:
	all_time=history
	combat_only=not history and court.gauntlet
	nest.menu.hide()
	nest.get_node("Play").hide()
	for tab in tabs:tab.visible=not combat_only
	retry.visible=not history
	back.position.x=size.x/2-(82 if history else 170)
	retry.position.x=size.x/2+6
	show()
	select(0)
	back.grab_focus()

func select(index:int) -> void:
	page=index
	for i in tabs.size():tabs[i].set_pressed_no_signal(i==page)
	queue_redraw()

func close() -> void:
	hide()
	nest.won=false
	nest.title=true
	nest.get_node("Play").text="Play"
	nest.show_title()

func replay() -> void:
	hide()
	if court.wave_stage and court.heat.unlocked:
		nest.show_title()
		nest._play()
	else:nest.new_run(court.gauntlet,court.descent.enabled,court.god_gauntlet)

func _input(event:InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:return
	if event.keycode==KEY_ESCAPE:close()
	elif retry.visible and event.keycode in [KEY_W,KEY_S,KEY_UP,KEY_DOWN]:
		if retry.has_focus():back.grab_focus()
		else:retry.grab_focus()
	elif not combat_only and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
		select(posmod(page+(1 if event.keycode in [KEY_RIGHT,KEY_D] else -1),tabs.size()))
	else:return
	get_viewport().set_input_as_handled()

func _draw() -> void:
	var data:Dictionary=player.records.lifetime if all_time else player.records.current
	var heading:="L I F E T I M E"
	var caption:="%d runs started    ·    %d victories    ·    %d defeats"%[data.get("Runs started",0),data.get("Victories",0),data.get("Defeats",0)]
	if not all_time:
		heading="D E F E A T" if nest.failed else "V I C T O R Y"
		caption=("God Gauntlet    ·    " if court.god_gauntlet else "Gauntlet    ·    " if combat_only else "Descent    ·    " if court.descent.enabled else "")+Birds.NAMES[player.bird]+"    ·    "+(court.PRACTICE[court.stage] if court.stage in court.PRACTICE else court.fight_names[court.stage])
		if not combat_only:caption+="    ·    Level %d    ·    Seed %08X"%[court.waves.level,court.waves.run_seed]
	if not all_time and court.wave_stage and not nest.failed:
		if court.heat.payout>0:caption="Five bosses cleared    ·    %d Heat    ·    +%d gold    ·    Best %d"%[court.heat.score(court.heat.mask),court.heat.payout,court.heat.best]
		elif court.heat.cleared==5:caption+="    ·    Heat unlocked"
	UI.page(self,heading,caption,("" if combat_only else "A D   Tabs       ")+("W S   Actions       " if not all_time else "")+"Esc   Main menu")
	if combat_only:UI.label(self,Vector2(34,103),"COMBAT RECORD",700,15,GOLD,true)
	else:UI.rule(self,130+174*page,114,160)
	var keys:Array=[Stats.COMBAT,Stats.BUILD,Stats.LOOT][page].duplicate()
	if combat_only:keys[6]="Direct hits"
	var split:=ceili(keys.size()/2.0)
	var height:=minf(25,214.0/split)
	for j in 2:UI.panel(self,Rect2(24+363*j,119,356,226),UI.BRONZE)
	for i in keys.size():
		var key:String=keys[i]
		var pos:=Vector2(33+363*int(i/split),roundf(126+height*(i%split)))
		if i%split%2==0:draw_rect(Rect2(pos,Vector2(338,height-1)),Color("292920"))
		var amount:float=data.get(key,0)
		if key=="Critical hit rate":amount=100.0*data.get("Critical hits",0)/maxf(1,data.get("Direct hits",0))
		var value:=Stats.format_stat(key,amount)
		var baseline:=pos+Vector2(9,roundf(height*0.5)+5)
		UI.label(self,baseline,key,188,14,UI.ASH)
		draw_string(UI.font(),baseline+Vector2(189,0),value,HORIZONTAL_ALIGNMENT_RIGHT,132,14,GOLD)
