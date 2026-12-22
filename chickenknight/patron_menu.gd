extends Control
const UI:=preload("res://votive_ui.gd")
var entrance:UI.ChoiceEntrance
const B:=preload("res://patron_book.gd")
const GOLD:=Color("ffd797")
const CREAM:=Color("fff2d9")
var system
var choices:=[]
var source:=""
var choosing:=false
var premium:=false
var focus:=0
var age:=0.0
var fade_page:=true

const BACK:=Rect2(27,56,110,25)
var parent_rows:=[]
var parent_focus:=0
var snapshots:={}
var offer_key:=""
var shrine:=[]
var inventory:=preload("res://build_view.gd").new()
func _ready() -> void:
	texture_filter=TEXTURE_FILTER_NEAREST
	add_to_group("cursor_menu")
	entrance=UI.ChoiceEntrance.new(self,_draw_choice)
	add_child(inventory)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	process_mode=Node.PROCESS_MODE_ALWAYS
	hide()

func open(kind:String,i:=-1,enhanced:=false,altar:=[]) -> void:
	if visible or receiving:return
	source=kind
	shrine=altar
	parent_rows=[]
	offer_key=str([kind,i,enhanced,altar,system.c.descent.path,system.c.descent.chamber])
	if not snapshots.has(offer_key):snapshots[offer_key]={}
	fade_page=true
	premium=enhanced
	choosing=i<0
	system.p.clear_combat_input()
	system.c.gallery.overlay.hide()
	system.c.get_node("Life/PriestPrompt").hide()
	get_tree().paused=true
	show()
	KeyboardOnly.choices_changed.emit()
	age=0
	focus=0
	choices=_offers(i)
	preview()

func _offers(i:int) -> Array:
	var cache:Dictionary=snapshots[offer_key]
	if not cache.has(i):cache[i]=roll_patrons() if i<0 else chamber_options(i)
	return cache[i]

func chamber_options(i:int)->Array:
	var offers:Array=system.options(i,premium)
	if source=="chamber":
		var grade:int=system.c.descent.grade
		if grade==3:return [[i,6,3,-1]]
		for row in offers:
			if row[1]<6:row[2]=maxi(row[2],grade)
	return offers

func can_back() -> bool:
	return not parent_rows.is_empty() or source not in ["level","boss","chamber"]

func back() -> void:
	if not parent_rows.is_empty():
		choices=parent_rows
		parent_rows=[]
		choosing=true
		focus=parent_focus
		KeyboardOnly.choices_changed.emit()
		age=0
		fade_page=false
		preview()
	elif can_back():
		hide()
		system.channel(-1)
		get_tree().paused=false

func roll_patrons() -> Array:
	var pool:Array=system.pool()
	var result:=[]
	for j in 3:result.append([system.take(pool)])
	return result

func preview() -> void:
	system.channel(choices[focus][0])
	entrance.update(age,choices.size(),fade_page)
	queue_redraw()

func select(j:int) -> void:
	if j>=choices.size():return
	if choosing:
		var i:int=choices[j][0]
		parent_rows=choices
		parent_focus=j
		choosing=false
		fade_page=false
		choices=_offers(i)
		KeyboardOnly.choices_changed.emit()
		age=0
		focus=0
		preview()
		return
	if source=="shrine":system.shrines.erase(shrine)
	snapshots.clear()
	system.accept(choices[j])
	hide()
	receiving=true

var receiving:=false
func finish_receiving() -> void:
	receiving=false
	get_tree().paused=false
	match source:
		"hub","victory":
			if system.c.descent.enabled:system.c.get_node("Priest").depart()
			else:system.c.get_node("Route").offer_gifts()
		"level":system.c.waves.check_level()
		"boss":system.c.get_node("Priest").depart()

func _process(dt:float) -> void:
	if receiving:
		system.advance_gift(dt)
		if system.gift_time<=0:finish_receiving()
		return
	if not visible:return
	age+=dt
	entrance.update(age,choices.size(),fade_page)
	system.queue_redraw()
	system.c.get_node("Priest").queue_redraw()
	queue_redraw()

func _input(e:InputEvent) -> void:
	if receiving:
		get_viewport().set_input_as_handled()
		return
	if not visible:return
	get_viewport().set_input_as_handled()
	if inventory.handle(e,system.p,choices[focus][0]):return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE,KEY_BACKSPACE]:
		back()
		return
	if e is InputEventMouseButton and e.pressed and (e.button_index==MOUSE_BUTTON_RIGHT or (e.button_index==MOUSE_BUTTON_LEFT and BACK.has_point(e.position-(size/2).round()+Vector2(384,216)))):
		back()
		return
	if UI.reroll_input(e,self):
		var generate:Callable=roll_patrons if choosing else chamber_options.bind(choices[0][0])
		if system.c.house.reroll(choices,generate):
			fade_page=false
			KeyboardOnly.choices_changed.emit()
			age=0
			focus=0
			preview()
		return
	var row:=entrance.clicked_row(e)
	if row>=0:
		select(row)
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_1,KEY_2,KEY_3:select(e.keycode-KEY_1)
			KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D,KEY_UP,KEY_DOWN,KEY_W,KEY_S:
				focus=posmod(focus+(-1 if e.keycode in [KEY_LEFT,KEY_A,KEY_UP,KEY_W] else 1),choices.size())
				preview()
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:select(focus)

func _draw() -> void:
	if choices.is_empty():return
	var i:int=choices[focus][0]
	var light:=B.tint(i)
	UI.page(self,"T H E   N I N E" if choosing else "B E N E D I C T I O N",
		"Choose a patron   ·   %d of 4 sworn"%system.sworn.size() if choosing else "Blessings of Saint "+B.NAMES[i]+("   ·   Sworn" if i in system.sworn else "   ·   Taking a gift commits a slot"),
		"")
	if can_back():
		draw_rect(BACK,UI.DARK)
		draw_rect(BACK,UI.BRONZE,false,1)
		UI.label(self,BACK.position+Vector2(0,17),KeyboardOnly.hint("Esc","B")+"   Back",110,14,UI.PALE,true)
	UI.reward_footer(self,system.c.house,KeyboardOnly.hint("Tab   Items & buffs     ·     W S   Browse     ·     Enter or 1–3   Choose","View   Items & buffs     D-pad / LS   Browse     A   Choose"))
	UI.shrine(self,light)
	B.seal(self,Vector2(116,172),i,47+roundf(sin(age*3)))
	UI.label(self,Vector2(30,267),"Saint "+B.NAMES[i],173,18,light,true,true)
	UI.label(self,Vector2(30,302),B.TITLES[i],173,14,CREAM,true)
	# Keep all four vows visible while comparing both patrons and gifts.
	UI.rule(self,40,315,150)
	UI.label(self,Vector2(32,331),"SWORN   %d / 4"%system.sworn.size(),168,12,UI.GOLD,true)
	for slot in 4:
		var box:=Rect2(31+(slot%2)*86,337+(slot/2)*24,83,21)
		var sworn:int=system.sworn[slot] if slot<system.sworn.size() else -1
		var color:=B.tint(sworn) if sworn>=0 else UI.LINE
		draw_rect(box,UI.DARK.lerp(color,0.15))
		draw_rect(box,color if sworn==i else color.darkened(0.45),false,1)
		if sworn>=0:
			UI.gem(self,box.position+Vector2(9,10),4,color)
			UI.label(self,box.position+Vector2(16,15),B.NAMES[sworn],64,12,color,true)
		else:UI.label(self,box.position+Vector2(0,15),"Open",83,12,UI.ASH,true)

func _draw_choice(canvas:Control,j:int) -> void:
	if j>=choices.size():return
	var row:Array=choices[j]
	var a:int=row[0]
	var ink:=B.tint(a)
	var title:String
	var sub:String
	var desc:String
	var foot:String
	var grade_color:=Color.TRANSPARENT
	if choosing:
		title=B.NAMES[a]
		sub=B.TITLES[a]
		desc=["Chain lightning and electric trails","Reflect projectiles and prevent damage","Shadow doubles and executions","Poison weakens attacks and spreads","Chill, freeze and shatter","Heat blasts, splash damage and rebirth","Rapid attacks and combo rewards","Stack wounds for a rupture or reap them","Knockback and ground tremors"][a]
		if a in system.sworn:
			title+="   ·   SWORN"
			foot="Already sworn   ·   No new slot needed"
			grade_color=ink
		else:foot="New patron   ·   Uses one open slot"
	else:
		var k:int=row[1]
		var pair:=k==7
		var gift:Array=B.PAIRS[row[3]] if pair else system.gift(a,k)
		title=gift[-2]
		desc=gift[-1]
		var upgrade:bool=not pair and system.has(a,k)
		var power:float=system.power(a,k)+0.25 if upgrade else B.POWER[row[2]]
		sub=B.tier(k,power)
		grade_color=B.RANK_INK[B.grade(k,power)]
		foot=B.NAMES[gift[0]]+" + "+B.NAMES[gift[1]] if pair else KeyboardOnly.combat_text(B.SLOTS[k])+"   ·   "+("Upgrade to " if upgrade else "Power ")+"×%.2f"%power
		if k in [1,2] and not system.c.descent.enabled:
			title=KeyboardOnly.hint("I","LT") + "   " + title if k==1 else KeyboardOnly.hint("O","RT") + "   " + title
			foot=("Tap  ·  5s" if k==1 else "Tap  ·  10s")+"  ×%.2f"%power
		if k==6:foot="Legendary miracle"
		if k<4 and system.ELEMENTS.has(a):foot+="   + "+KeyboardOnly.hint("U","RB")+" "+system.ELEMENTS[a]
		if not upgrade and k<4 and not system.independent(a,k) and system.slots[k]>=0:foot+="   ·   Replaces "+system.gift(system.slots[k],k)[0]
	var pt:=UI.row(canvas,j,choices.size(),j==focus,ink,title,sub,desc,foot,grade_color)
	if choosing:B.seal(canvas,pt,a,22)
	elif row[1]==7:
		var duo:Array=B.PAIRS[row[3]]
		B.seal(canvas,pt,duo[0],23,7,duo[1])
	else:B.seal(canvas,pt,a,23,row[1])
	UI.illuminate(canvas,pt,j,age,ink,j==focus)
