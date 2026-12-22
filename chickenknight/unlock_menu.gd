extends Control

const UI:=preload("res://votive_ui.gd")
const Items:=preload("res://blessings.gd")
const H:=preload("res://heirloom_catalog.gd")
const B:=preload("res://patron_book.gd")
const Birds:=preload("res://hatchlings.gd")
const TABS:=["Casino items","Heirlooms","Patron seals","Characters"]
var ids:Array[int]=[]
var tab:=0
var cursor:=0
var tabs:Array[Button]=[]
@onready var player=get_parent().player
@onready var profile=player.evolutions

func _ready() -> void:
	name="UnlockItems"
	texture_filter=TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()
	for id in Items.ordered_ids():
		if Items.RARITY[id]>=Items.Tier.LEGENDARY:ids.append(id)
	for j in 5:
		var b:=Button.new()
		add_child(b)
		b.set_anchors_preset(PRESET_CENTER)
		b.position=size/2+Vector2(-358+144*j,-161)
		b.size=Vector2(139,26)
		UI.style_button(b,13)
		if j==0:
			b.text="‹   Back"
			b.pressed.connect(close)
		else:
			b.text=TABS[j-1]
			b.pressed.connect(section.bind(j-1))
			tabs.append(b)

func open() -> void:
	var home:=get_parent()
	for node in home.get_children():
		if node is Control:node.hide()
	get_node("../../Play").hide()
	show()
	section(0)

func close() -> void:
	hide()
	get_parent().characters(false)
	get_node("../../Play").show()
	get_parent().unlock_button.grab_focus()

func section(i:int) -> void:
	tab=posmod(i,TABS.size())
	cursor=0
	tabs[tab].grab_focus()
	queue_redraw()

func count() -> int:return [ids.size(),H.LIST.size(),B.NAMES.size(),Birds.NAMES.size()][tab]

func earned(i:int) -> bool:
	match tab:
		0:return profile.unlocked(ids[i])
		1:return H.available(profile,i)
		2:return B.unlocked(profile,i)
		_:return profile.character_unlocked(i)

func toggle() -> void:
	if tab==0 and earned(cursor):
		profile.toggle(ids[cursor])
		queue_redraw()

func navigate(key:int) -> void:
	match key:
		KEY_TAB,KEY_E:section(tab+1)
		KEY_Q:section(tab-1)
		KEY_ESCAPE:close()
		KEY_LEFT,KEY_A:cursor=posmod(cursor-1,count())
		KEY_RIGHT,KEY_D:cursor=posmod(cursor+1,count())
		KEY_UP,KEY_W:cursor=posmod(cursor-columns(),count())
		KEY_DOWN,KEY_S:cursor=posmod(cursor+columns(),count())
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:toggle()
	queue_redraw()

func columns() -> int:return 5 if tab==0 else 4

func cell(i:int) -> Rect2:
	if tab==0:return Rect2(36+62*(i%5),124+42*(i/5),59,39)
	return Rect2(39+77*(i%4),127+49*(i/4),69,43)

func _gui_input(e:InputEvent) -> void:
	if not e is InputEventMouseButton or not e.pressed or e.button_index!=MOUSE_BUTTON_LEFT:return
	var pt:Vector2=e.position-(size/2).round()+Vector2(384,216)
	for j in count():
		if cell(j).has_point(pt):
			cursor=j
			queue_redraw()
			return
	if Rect2(452,342,198,32).has_point(pt):toggle()

func icon(i:int,pt:Vector2,big:bool) -> void:
	match tab:
		0:
			var r:=44 if big else 17
			draw_texture_rect(Items.icon(ids[i]),Rect2(pt-Vector2.ONE*r,Vector2.ONE*2*r),false)
		1:H.icon(self,i,pt,9 if big else 3)
		2:B.seal(self,pt,i,41 if big else 16)
		3:
			var tex:=Birds.sheet(i,0)
			var extent:=tex.get_size()*(2.3 if big else 0.88)
			draw_texture_rect(tex,Rect2(pt-extent/2,extent),false)

var last_idle:=-1
func _process(_delta:float) -> void:
	if is_visible_in_tree() and tab==2 and last_idle!=B.idle_frame():
		last_idle=B.idle_frame()
		queue_redraw()

func _draw() -> void:
	var enabled:=earned(cursor)
	var total:=0
	for j in count():total+=int(earned(j))
	UI.page(self,"U N L O C K A B L E S","","WASD   Inspect       Q E   Section       "+("Enter   Toggle drop       " if tab==0 else "")+"Esc   Back")
	UI.panel(self,Rect2(24,88,329,297),UI.BRONZE)
	UI.panel(self,Rect2(362,88,382,297),UI.GOLD)
	UI.label(self,Vector2(39,113),TABS[tab].to_upper()+"    ·    %d / %d"%[total,count()],300,14,UI.PALE,true)
	for j in count():
		var rect:=cell(j)
		var lit:=earned(j)
		draw_rect(rect,Color("49432a") if j==cursor else Color("23251e"))
		draw_rect(rect,UI.GOLD if j==cursor else UI.LINE,false,2 if j==cursor else 1)
		icon(j,rect.get_center(),false)
		if not lit:draw_rect(rect.grow(-2),Color("080812aa"))
		elif tab==0 and not profile.enabled(ids[j]):draw_line(rect.position+Vector2(10,32),rect.end-Vector2(12,37),Color("ff7469"),2)
		else:UI.gem(self,rect.end-Vector2(7,7),3,UI.GOLD)
	var title:String
	var desc:String
	var goal:String
	var accent:=UI.GOLD
	match tab:
		0:
			var id:=ids[cursor]
			title=Items.NAMES[id]
			accent=Items.COLORS[Items.RARITY[id]]
			desc=Items.TIERS[Items.RARITY[id]]+"   ·   "+Items.Sets.NAMES[Items.Sets.group(id)]+"\n"+Items.description(id)
			goal="Eclipse · Five Mythic pieces exclusive to the hub casino." if Items.Sets.group(id)==9 and not enabled else "Win this item at the hub casino." if not enabled else "Convert "+Items.NAMES[Items.CURSE_SOURCES[Items.CURSE_IDS.find(id)]]+" at a Dark Orb." if id in Items.CURSE_IDS else "Enable this item to include it in future drops."
		1:
			title=H.LIST[cursor][0]
			desc=H.LIST[cursor][1]+"   ·   "+str(H.LIST[cursor][2])+"s cooldown\n"+H.LIST[cursor][3]
			goal=H.requirement(cursor,player.records.lifetime)
			accent=Color(H.LIST[cursor][4])
		2:
			title=B.NAMES[cursor]+"   ·   "+B.GIFTS[cursor][6][0]
			desc=B.GIFTS[cursor][6][1]
			var condition:=B.seal_progress(cursor,player.records.lifetime)
			goal="%s    %d / %d\nOr win a seal at the hub casino."%condition
			accent=B.tint(cursor)
		3:
			title=Birds.NAMES[cursor]
			desc=Birds.PASSIVES[cursor]+"\n"+Birds.DESCRIPTIONS[cursor]
			goal="Available from the start" if cursor==0 else "Enemies slain    %d / %d"%[profile.lifetime_kills(),Birds.KILL_GOALS[cursor]]
	var at:=Vector2(553,152)
	for j in 5:draw_circle(at,53-j*7,Color(accent,0.045))
	icon(cursor,at,true)
	UI.label(self,Vector2(374,222),title,358,20,accent,true,true)
	UI.paragraph(self,Vector2(379,246),desc,348,13,UI.IVORY,true,3)
	UI.rule(self,401,292,303)
	UI.paragraph(self,Vector2(377,313),goal,352,13,UI.ASH,true,2)
	var state:="Unlocked" if enabled else "Locked"
	if enabled and tab==0:
		state="Drops on   ·   Disable" if profile.enabled(ids[cursor]) else "Drops off   ·   Enable"
		draw_rect(Rect2(452,342,198,32),Color("49432a"))
		draw_rect(Rect2(452,342,198,32),UI.GOLD,false,1)
	UI.label(self,Vector2(453,363),state,196,14,UI.GOLD if enabled else UI.ASH,true)
