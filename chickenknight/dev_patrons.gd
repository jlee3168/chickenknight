extends Control
const B:=preload("res://patron_book.gd")
const UI:=preload("res://votive_ui.gd")
const DUOS:=9
const PER_PAGE:=7
var system
var patron:=0
var pick:=0
var rank:=0
var message:=""

func _ready() -> void:
	texture_filter=TEXTURE_FILTER_NEAREST
	add_to_group("cursor_menu")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	process_mode=Node.PROCESS_MODE_ALWAYS
	hide()

func open() -> void:
	if get_tree().paused or not (system.c.gallery.test or system.c.get_node("Owl").dev_mode):return
	system.p.clear_combat_input()
	system.c.gallery.overlay.hide()
	system.c.get_node("Life/PriestPrompt").hide()
	get_tree().paused=true
	message=""
	show()
	queue_redraw()

func close() -> void:
	hide()
	get_tree().paused=false

func count() -> int:return B.PAIRS.size() if patron==DUOS else 7
func gift(k:int) -> Array:return B.PAIRS[k] if patron==DUOS else system.gift(patron,k)
func current(k:int) -> bool:return system.pairs.has(k) if patron==DUOS else system.has(patron,k)
func choose_group(i:int) -> void:
	patron=posmod(i,DUOS+1)
	pick=0
	message=""
	queue_redraw()

func choose(k:int) -> void:
	pick=posmod(k,count())
	message=""
	queue_redraw()

func apply(remove:=false) -> void:
	if not (system.c.gallery.test or system.c.get_node("Owl").dev_mode):return
	if remove and not current(pick):return
	system.dev_set(patron,pick,rank,remove)
	message=("Removed   ·   " if remove else "Applied   ·   ")+gift(pick)[-2]
	queue_redraw()

func left(i:int) -> Rect2:return Rect2(28,84+i*30,151,28)
func middle(k:int) -> Rect2:return Rect2(187,84+(k%PER_PAGE)*43,309,41)
func action(k:int) -> Rect2:
	if k<3:return Rect2(514+k*74,242,71,32)
	if k==3:return Rect2(514,284,219,37)
	if k==4:return Rect2(514,330,219,28)
	if k==5:return Rect2(664,15,74,25)
	return Rect2(206 if k==6 else 445,63,34,19)

func _input(e:InputEvent) -> void:
	if not visible:return
	get_viewport().set_input_as_handled()
	if e is InputEventMouseButton and e.pressed:
		var point:Vector2=e.position-(size/2).round()+Vector2(384,216)
		if e.button_index==MOUSE_BUTTON_RIGHT:close()
		elif e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			choose(pick+(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1))
		elif e.button_index==MOUSE_BUTTON_LEFT:
			for i in 10:
				if left(i).has_point(point):
					choose_group(i)
					return
			for k in count():
				if k/PER_PAGE==pick/PER_PAGE and middle(k).has_point(point):
					choose(k)
					return
			for j in 8:
				if not action(j).has_point(point):continue
				match j:
					0,1,2:
						if patron!=DUOS and pick<6:
							rank=j
							message=""
							queue_redraw()
					3:apply()
					4:apply(true)
					5:close()
					6,7:
						if patron==DUOS:choose(posmod(pick/PER_PAGE+(1 if j==7 else -1),ceili(float(count())/PER_PAGE))*PER_PAGE)
				return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:close()
			KEY_LEFT,KEY_A:choose_group(patron-1)
			KEY_RIGHT,KEY_D:choose_group(patron+1)
			KEY_DOWN,KEY_S:choose(pick+1)
			KEY_UP,KEY_W:choose(pick-1)
			KEY_PAGEUP,KEY_PAGEDOWN:
				if patron==DUOS:choose(posmod(pick/PER_PAGE+(1 if e.keycode==KEY_PAGEDOWN else -1),ceili(float(count())/PER_PAGE))*PER_PAGE)
			KEY_1,KEY_2,KEY_3:
				rank=e.keycode-KEY_1
				message=""
				queue_redraw()
			KEY_ENTER,KEY_KP_ENTER:apply()
			KEY_DELETE,KEY_BACKSPACE:apply(true)

func chip(rect:Rect2,title:String,lit:=false,ink:=UI.GOLD) -> void:
	draw_rect(rect,Color("48402a") if lit else UI.DARK)
	draw_rect(rect,ink if lit else UI.LINE,false,1)
	UI.label(self,rect.position+Vector2(1,rect.size.y*0.5+5),title,int(rect.size.x)-2,13,ink,true)

var last_idle:=-1
func _process(_delta:float) -> void:
	if is_visible_in_tree() and last_idle!=B.idle_frame():
		last_idle=B.idle_frame()
		queue_redraw()

func _draw() -> void:
	var duo:=patron==DUOS
	var entry:=gift(pick)
	var primary:int=entry[0] if duo else patron
	var ink:=B.tint(primary)
	UI.page(self,"P A T R O N   B O O N S","" if duo else "Dev mode    ·    Temporary grants",message if message!="" else "A D   Patron      W S   Boon      1 – 3   Rarity      Enter   Apply      Del   Remove")
	chip(action(5),"Esc")
	for i in 10:
		var rect:=left(i)
		var tint:=UI.GOLD if i==DUOS else B.tint(i)
		draw_rect(rect,UI.DARK.lerp(tint,0.22 if i==patron else 0.01))
		if i==patron:draw_rect(rect,UI.GOLD,false,1)
		var at:=rect.position+Vector2(18,14)
		if i==DUOS:
			UI.gem(self,at-Vector2(4,0),7,tint)
			UI.gem(self,at+Vector2(4,0),7,Color("b895ff"))
		else:B.seal(self,at,i,10)
		UI.label(self,at+Vector2(20,5),"Duo boons" if i==DUOS else B.NAMES[i],109,14,tint)
	if duo:
		chip(action(6),"Pg↑")
		chip(action(7),"Pg↓")
		UI.label(self,Vector2(250,77),"Duo boons   ·   %d / %d"%[pick/PER_PAGE+1,ceili(float(count())/PER_PAGE)],180,12,UI.GOLD,true)
	for k in count():
		if k/PER_PAGE!=pick/PER_PAGE:continue
		var rect:=middle(k)
		var row:=gift(k)
		var tint:=B.tint(row[0]) if duo else ink
		draw_rect(rect,Color("46432b") if k==pick else UI.DARK)
		draw_rect(rect,UI.GOLD if k==pick else Color("3a392d"),false,1)
		var pt:=rect.position+Vector2(24,20)
		UI.gem(self,pt,18,tint)
		UI.gem(self,pt,16,UI.DARK)
		if duo:B.seal(self,pt,row[0],15,7,row[1])
		else:B.seal(self,pt,patron,15,k)
		UI.label(self,pt+Vector2(24,-2),row[-2],224,14,UI.IVORY)
		UI.label(self,pt+Vector2(24,14),B.NAMES[row[0]]+" + "+B.NAMES[row[1]] if duo else B.SLOTS[k],212,12,tint)
		if current(k):UI.label(self,pt+Vector2(224,6),"On" if duo or k==6 else "×%.2f"%system.power(patron,k),55,12,UI.GOLD,true)
	UI.panel(self,Rect2(504,84,239,299),ink)
	B.seal(self,Vector2(591 if duo else 623,119),primary,24)
	if duo:B.seal(self,Vector2(655,119),entry[1],24)
	UI.label(self,Vector2(511,165),entry[-2],225,18,ink,true,true)
	UI.paragraph(self,Vector2(517,186),entry[-1],212,13,UI.IVORY,true,3)
	if duo or pick==6:
		chip(Rect2(514,242,219,32),"Tier V   ·   Duo" if duo else "Tier IV   ·   Legendary",true)
	else:
		for j in 3:chip(action(j),B.RANKS[j],rank==j,[UI.IVORY,Color("88c6ff"),Color("dba2ff")][j])
	chip(action(3),"Apply boon" if duo or pick==6 else "Tier %s   ·   Set power ×%.2f"%[["I","II","III"][rank],B.POWER[rank]],true)
	chip(action(4),"Remove boon",false,UI.ASH if current(pick) else UI.LINE)
	if not duo and pick<4 and not system.independent(patron,pick) and system.slots[pick]>=0 and not current(pick):
		UI.label(self,Vector2(513,375),"Replaces "+system.gift(system.slots[pick],pick)[0],220,12,UI.GOLD,true)
