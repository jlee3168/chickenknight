extends Control

const UI:=preload("res://votive_ui.gd")
const Items:=preload("res://blessings.gd")
const E:=preload("res://event_catalog.gd")
const Book:=preload("res://field_entries.gd")
const GOLD:=Color("ffd68c")
const CREAM:=Color("fff2d4")
const MUTED:=Color("c6c5b1")
const BORDER:=Color("736445")
const INK:=Color("151612")
const FRAME:=Vector2(376,184)
const H:=preload("res://heirloom_catalog.gd")
const B:=preload("res://patron_book.gd")
const TABS:=["Item sets","Events","Bestiary","Heirlooms","Patrons","Training","Descent"]
var manual:=preload("res://mutation_preview.gd").new()
const PAD_KEYS:=["RB","LT","RT","B","LB","Y","KB","Y","View","Y","X","RB"]
const LESSONS:=[
	["Basic attack","U","Tap to attack once or hold to repeat. Chick, Gosling and Sparrow strike in a circle. Owlet throws an axe at a target within 240 pixels."],
	["Pierce","I","Lunge for 150% damage and apply your elemental effects along the path. Recharges in 5 seconds."],
	["Charged slash","O","Hold 1s for a burst with triple damage and 75% more radius. Each active ailment adds 15% damage. Recharges in 10s."],
	["Dash","Space","Dash through an attack to avoid damage. A perfect boss dodge primes a critical hit. Each bird starts with one charge. Dash Feather adds another."],
	["Heirlooms","P","Approach a display and press P to equip one heirloom. Step away and press P to use its ability. The dial shows its cooldown."],
	["Patron boons","E","Approach a winged seal. Browse with W and S and confirm with Enter or a number. The small emblem beside each technique shows its patron. White, blue and violet rims indicate Common, Rare and Epic."],
	["Sandbox","B","Test any boon with B. A and D switch patrons, W and S select a boon, 1–3 set rarity, and Enter applies it. H opens heirlooms. 9 enables dev tools. F1 picks items. T clears damage stats. R restarts practice."],
	["Descent","E","Choose a path through six chambers before each boss. Hold Tab for the map. Walk to a gate and press E for a stat upgrade or a patron boon. Leveling restores 100 HP and offers a boon. Repeating a known boon adds 0.25 power. See the Descent tab for rooms and weapon mutations."],
	["Wave stages","Tab","Survive five minutes before each boss. Face the Mage, Magpie, Avian Knight, Assassin and Owlknight in order. Boss HP and damage rise each stage. Reinforcements arrive every minute, with a swarm at three minutes. Hold Tab to check discovered chests and statues. Collect XP to gain levels, heal 100 HP and choose a blessing."],
	["Item sets","K","Each item is unique. Bonuses stack from 3 pieces to the last compatible item. Unlock gear to reveal more tiers. Tab inspects items and buffs during choices. F sorts. Five pieces dress the Chick. K skips an offer without refunding silver. R spends 10 silver to reroll. Win 30 additional items in the hub casino."],
	["Recovery","Q","Drink a flask to heal up to 400 HP. Collect dropped flasks from enemies or travel through a priest portal to refill your supply. Gauntlet stages restore full health."],
	["Status effects","U","Elemental gifts also infuse your basic attack. Mix elements to combine effects."]]

var section:=0
var current:=0
var move:=-1
var age:=0.0
var ids:Array[int]=[]
var known:Array[bool]=[]
# Member lists hold indices into ids, preserving the selected item on redraw.
var members:Array[Array]=[]
var discoveries:Array[int]=[]
var bookmarks:Array[int]=[]
var portraits:Dictionary={}
var film:Texture2D
var tabs:Array[Button]=[]
# The roster indexes groups. Discovery and artwork are indexed by individual forms.
var roster_rects:Array[Rect2]=[]
var move_rects:Array[Rect2]=[]
var move_keys:Array[String]=[]
var move_forms:Array[int]=[]
var reading:=RichTextLabel.new()
@onready var profile=get_parent().player.evolutions

func button(title:String,at:Vector2,width:int,action:Callable) -> Button:
	var b:=Button.new()
	add_child(b)
	b.set_anchors_preset(PRESET_CENTER)
	b.position=(size/2).round()+at
	b.size=Vector2(width,26)
	b.text=title
	UI.style_button(b,13)
	b.add_theme_font_size_override("font_size",15)
	b.add_theme_color_override("font_color",GOLD)
	b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	b.pressed.connect(action)
	return b

func _ready() -> void:
	name="FieldGuide"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter=TEXTURE_FILTER_NEAREST
	hide()
	set_process(false)
	button("‹   Back",Vector2(-359,-161),83,close)
	for i in TABS.size():tabs.append(button(TABS[i],Vector2(-269+90*i,-161),86,open.bind(i)))
	_setup_reading()

func _setup_reading() -> void:
	add_child(reading)
	reading.hide()
	reading.set_anchors_preset(PRESET_CENTER)
	reading.position=(size/2).round()+Vector2(6,42)
	reading.size=Vector2(346,119)
	reading.bbcode_enabled=true
	reading.add_theme_color_override("default_color",CREAM)
	reading.add_theme_font_size_override("normal_font_size",14)
	reading.add_theme_constant_override("line_separation",1)
	reading.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	var bar:=reading.get_v_scroll_bar()
	for state in ["scroll","grabber","grabber_highlight","grabber_pressed"]:
		var style:=StyleBoxFlat.new()
		style.bg_color=Color("512c40") if state=="scroll" else GOLD if state=="grabber" else CREAM
		style.content_margin_left=4
		style.content_margin_right=4
		bar.add_theme_stylebox_override(state,style)

func sheet(key:String) -> Texture2D:
	return load("res://guide_media/"+key+".res") as Texture2D

func open(index:int) -> void:
	var home=get_parent()
	for control in home.get_children():
		if control is Control:control.hide()
	get_node("../../Play").hide()
	show()
	set_process(true)
	section=index
	reading.hide()
	reading.position=(size/2).round()+Vector2(6,42)
	reading.size=Vector2(346,119)
	reading.clear()
	film=null
	ids.clear()
	known.clear()
	portraits.clear()
	match section:
		0:
			members.clear()
			discoveries.clear()
			bookmarks.clear()
			for group in Items.Sets.NAMES.size():
				members.append([])
				discoveries.append(0)
				bookmarks.append(-1)
			ids=Items.ordered_ids().duplicate()
			ids.sort_custom(func(a,b):
				if Items.RARITY[a]!=Items.RARITY[b]:return Items.RARITY[a]<Items.RARITY[b]
				return Items.NAMES[a].naturalnocasecmp_to(Items.NAMES[b])<0)
			for index_in_guide in ids.size():
				var id:=ids[index_in_guide]
				var group:=Items.Sets.group(id)
				members[group].append(index_in_guide)
				known.append(profile.known("items",str(id)))
				if known.back():
					discoveries[group]+=1
					if bookmarks[group]<0:bookmarks[group]=index_in_guide
			for group in members.size():
				if bookmarks[group]<0:bookmarks[group]=members[group][0]
		1:
			for id in E.NAMES.size():
				ids.append(id)
				known.append(profile.known("events",str(id)))
		2:_open_roster()
		5,6:
			ids.assign(range(LESSONS.size()))
			known.resize(ids.size())
			known.fill(true)
		4:
			for id in B.NAMES.size():
				ids.append(id)
				known.append(B.unlocked(profile,id))
		3:
			for id in H.LIST.size():
				ids.append(id)
				known.append(H.available(profile,id))
	current=-1
	var first:=0
	if section==0:first=bookmarks[0]
	elif section==2:
		for i in ids.size():
			if known[ids[i]]:
				first=i
				break
	else:first=maxi(0,known.find(true))
	select(first)
	tabs[index].grab_focus()

func _open_roster() -> void:
	roster_rects.clear()
	var y:=88
	for i in Book.FOES.size():
		var row:Array=Book.FOES[i]
		var key:String=row[0]
		var seen:bool=profile.known("foes",key)
		# Older saves tracked the twin but had no separate 75% discovery.
		if key=="assassin_fence" and profile.known("foes","assassin_twin"):seen=true
		known.append(seen)
		if not Book.ROSTER.has(key):continue
		if Book.SECTIONS.has(key):y+=17
		var height:=21 if row[2]>0 else 16
		ids.append(i)
		portraits[i]=sheet(row[1])
		roster_rects.append(Rect2(23,y,166,height))
		y+=height

func close() -> void:
	hide()
	set_process(false)
	portraits.clear()
	film=null
	var home=get_parent()
	home.characters(false)
	get_node("../../Play").show()
	home.guide_button.grab_focus()

func select(i:int) -> void:
	if i==current:return
	current=i
	if section==0:bookmarks[Items.Sets.group(ids[i])]=i
	if section==4:_patron_notes()
	elif section==2:
		_list_moves()
		_show_move(-1)
	queue_redraw()

func _list_moves() -> void:
	move_keys.clear()
	move_forms.clear()
	move_rects.clear()
	var first:=ids[current]
	if not known[first]:return
	var end:=ids[current+1] if current+1<ids.size() else Book.FOES.size()
	for form in range(first,end):
		# One sealed row per unseen phase conceals the number and names of its moves.
		var keys:Array=Book.FOES[form][3] if known[form] else [""]
		for key in keys:
			move_forms.append(form)
			move_keys.append(key)
	var height:=mini(28,int(272/maxi(1,move_keys.size())))
	for j in move_keys.size():
		move_rects.append(Rect2(195,109+j*height,175,height))

func _show_move(j:int) -> void:
	move=j
	age=0
	film=null
	var form:=ids[current] if j<0 else move_forms[j]
	if not portraits.has(form):portraits[form]=sheet(Book.FOES[form][1])
	var key:String=Book.FOES[form][0] if j<0 else move_keys[j]
	reading.visible=known[form]
	reading.clear()
	if known[form]:
		var entry:Array=Book.ROSTER[key] if j<0 else Book.MOVES[key]
		if j>=0:film=sheet(key)
		var body:String=entry[-2]
		if not entry[-1].is_empty():
			body+="\n[color=#99e6c5]"+entry[-1]+"[/color]"
		if Book.NOTES.has(key):
			body+=_format_notes(Book.NOTES[key])
		if j<0 and Book.FOES[form][2]>0:
			body+="\n\n[color=#ffd68c]READING THE GUIDE[/color]\nHP marks when a move first appears. The previews use wave-mode timing and damage before defense. In Gauntlet, bosses are 15% smaller and their combat clocks run at 80% speed."
		reading.text=body
		reading.get_v_scroll_bar().value=0
	queue_redraw()

func _format_notes(notes:String) -> String:
	# A single line break separates a heading from its paragraph.
	var formatted:=""
	for block in notes.split("\n\n"):
		var lines:=block.split("\n",true,1)
		var heading:=lines[0] if lines.size()>1 else "Field notes" if formatted.is_empty() else ""
		formatted+="\n\n"
		if not heading.is_empty():formatted+="[color=#ffd68c]"+heading.to_upper()+"[/color]\n"
		formatted+=lines[-1]
	return formatted

func cycle(step:int) -> void:
	if section!=2 or move_keys.is_empty():return
	# Include the overview as the first keyboard stop.
	_show_move(posmod(move+1+step,move_keys.size()+1)-1)

func columns() -> int:
	return [10,4,1,5,3,1][section]

func cell(i:int) -> Rect2:
	if section==3:return Rect2(31+59*(i%5),122+54*(i/5),54,49)
	if section==5:return Rect2(31,90+i*25,287,23)
	if section==2:return roster_rects[i]
	if section==4:return Rect2(31+(i%3)*94,123+(i/3)*72,89,66)
	var n:=columns()
	var stride:=int(300/n) if section!=1 else 65
	return Rect2(31+(i%n)*(75 if section==1 else stride),124+int(i/n)*stride,stride-5,stride-5)

func _gui_input(e:InputEvent) -> void:
	if not e is InputEventMouseButton or not e.pressed or e.button_index!=MOUSE_BUTTON_LEFT:return
	var point:Vector2=e.position-(size/2).round()+Vector2(384,216)
	if section==6:
		manual.click(point)
		age=0
		queue_redraw()
		return
	if section==0:
		for group in members.size():
			if _set_row(group).has_point(point):
				select(bookmarks[group])
				accept_event()
				return
		var row:=members[Items.Sets.group(ids[current])]
		for slot in row.size():
			if _piece_box(slot,row.size()).has_point(point):
				select(row[slot])
				accept_event()
				return
		return
	for i in ids.size():
		if cell(i).has_point(point):
			if section==2 and current==i:_show_move(-1)
			else:select(i)
			accept_event()
			return
	if section==2:
		for j in move_rects.size():
			if move_rects[j].has_point(point):
				_show_move(j)
				accept_event()
				return

func navigate(key:int) -> void:
	if key==KEY_TAB:
		open((section+1)%TABS.size())
		return
	if section==6:
		if key==KEY_ESCAPE:close()
		else:manual.navigate(key)
		age=0
		queue_redraw()
		return
	if section==0:
		var group:=Items.Sets.group(ids[current])
		var row:=members[group]
		match key:
			KEY_UP,KEY_W:select(bookmarks[posmod(group-1,members.size())])
			KEY_DOWN,KEY_S:select(bookmarks[posmod(group+1,members.size())])
			KEY_LEFT,KEY_A:select(row[posmod(row.find(current)-1,row.size())])
			KEY_RIGHT,KEY_D:select(row[posmod(row.find(current)+1,row.size())])
			KEY_ESCAPE:close()
		return
	if section==2:
		match key:
			KEY_LEFT,KEY_A,KEY_Q:cycle(-1)
			KEY_RIGHT,KEY_D,KEY_E:cycle(1)
			KEY_PAGEUP,KEY_PAGEDOWN:
				reading.get_v_scroll_bar().value+=(-1 if key==KEY_PAGEUP else 1)*120
			KEY_UP,KEY_W:select(posmod(current-1,ids.size()))
			KEY_DOWN,KEY_S:select(posmod(current+1,ids.size()))
			KEY_ESCAPE:close()
		return
	match key:
		KEY_PAGEUP,KEY_PAGEDOWN:
			if section==4:reading.get_v_scroll_bar().value+=(-1 if key==KEY_PAGEUP else 1)*165
		KEY_ESCAPE:close()
		KEY_LEFT,KEY_A:select(posmod(current-1,ids.size()))
		KEY_RIGHT,KEY_D:select(posmod(current+1,ids.size()))
		KEY_UP,KEY_W:select(posmod(current-columns(),ids.size()))
		KEY_DOWN,KEY_S:select(posmod(current+columns(),ids.size()))

func _process(delta:float) -> void:
	if section not in [0,2,4,6]:return
	var old:=int(age*12)
	age+=delta
	if old!=int(age*12):queue_redraw()

func text_line(at:Vector2,txt:String,px:int,ink:Color,width:float=-1) -> void:
	draw_string(ThemeDB.fallback_font,at,txt,HORIZONTAL_ALIGNMENT_CENTER if width>0 else HORIZONTAL_ALIGNMENT_LEFT,width,px,ink)

func paragraph(y:int,txt:String,px:int) -> void:
	draw_multiline_string(ThemeDB.fallback_font,Vector2(365,y),txt,HORIZONTAL_ALIGNMENT_LEFT,370,px,-1,CREAM,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND)

func frame(tex:Texture2D,t:int) -> Rect2:
	var i:=t%maxi(1,int(tex.resource_name))
	return Rect2(Vector2(i%8,int(i/8))*FRAME,FRAME)

func portrait(i:int,at:Vector2,width:int) -> void:
	var tex:Texture2D=portraits[i]
	var region:=frame(tex,int(age*10))
	region.position.x+=96
	region.size.x=184
	var ink:=Color.WHITE if known[i] else Color(0.03,0.025,0.04,0.94)
	if known[i] and Book.FOES[i][0]=="spirit":ink=Color(0.45,1.4,1.6,0.6)
	draw_texture_rect_region(tex,Rect2(at-Vector2.ONE*width*0.5,Vector2.ONE*width),region,ink)

func _draw() -> void:
	if current<0 or ids.is_empty():return
	var foot:="W S   Foe      A D   Move      PgUp / PgDn   Notes" if section==2 else "WASD   Inspect      PgUp / PgDn   Read" if section==4 else "WASD   Inspect"
	if section==6:foot="A D   Category       W S   Entry"
	if section==0:foot="W S   Change set       A D   Inspect piece"
	UI.page(self,"D E S C E N T" if section==6 else "F I E L D   G U I D E","",foot+"       Tab   Section       Esc   Back")
	UI.rule(self,117+90*section,83,82)
	if section==6:
		manual.draw(self,get_parent().player,age)
		return
	if section==0:
		_item_sets()
		return
	if section==5:
		for j in ids:
			var rect:=cell(j)
			draw_rect(rect,Color("474128") if j==current else INK)
			UI.label(self,rect.position+Vector2(10,20),LESSONS[j][0],205,15,UI.PALE if j==current else MUTED)
			UI.label(self,rect.position+Vector2(218,20),KeyboardOnly.hint(LESSONS[j][1],PAD_KEYS[j]),58,14,GOLD,true)
		UI.panel(self,Rect2(328,89,416,296),GOLD)
		if current==11:
			_status_key()
			return
		var lesson:Array=LESSONS[current]
		UI.gem(self,Vector2(536,149),40,UI.BRONZE)
		UI.gem(self,Vector2(536,149),37,UI.DARK)
		UI.label(self,Vector2(506,155),KeyboardOnly.hint(lesson[1],PAD_KEYS[current]),60,19,GOLD,true,true)
		UI.label(self,Vector2(344,219),lesson[0],384,23,UI.IVORY,true,true)
		UI.rule(self,390,234,292)
		var description:String=lesson[2]
		if KeyboardOnly.pad:
			match current:
				4:description=description.replace("press P","press LB")
				5:description="Approach a winged seal and press Y. Browse with the D-pad and confirm with A. The emblem beside each technique shows its patron."
				7,8:description=description.replace("Hold Tab","Hold View").replace("press E","press Y")
				9:description="View inspects items and buffs. Click the right stick to sort. Y skips an offer without a refund. X spends 10 silver to reroll."
		UI.paragraph(self,Vector2(355,260),description,362,15,UI.ASH,true,7)
		return
	if section==4:
		_patron_page()
		return
	if section==2:
		_bestiary()
		return
	text_line(Vector2(31,110),"DISCOVERED    %d / %d"%[known.count(true),ids.size()],13,GOLD)
	UI.panel(self,Rect2(346,89,398,296),GOLD)
	for i in ids.size():
		var rect:=cell(i)
		var center:=rect.get_center().round()
		var edge:=BORDER
		draw_rect(rect,INK if known[i] else Color("262722"))
		if section==3:
			H.icon(self,i,center,4)
			if known[i]:edge=Color(H.LIST[i][4])
			else:draw_rect(rect,Color("10110fac"))
		elif known[i]:
			edge=Color(E.INKS[i])
			E.emblem(self,center,i,4,edge)
		if section!=3 and not known[i]:text_line(Vector2(rect.position.x,center.y+7),"?",19,MUTED,rect.size.x)
		draw_rect(rect,edge,false,1)
		if i==current:draw_rect(rect.grow(2),GOLD,false,2)
	if section==3:
		var row:Array=H.LIST[current]
		H.icon(self,current,Vector2(547,147),9)
		text_line(Vector2(346,210),row[0],21,CREAM,402)
		text_line(Vector2(346,238),"%s   ·   %ds cooldown"%[row[1],row[2]],15,Color(row[4]),402)
		paragraph(269,row[3],15)
		text_line(Vector2(346,349),"UNLOCKED" if known[current] else "LOCKED",13,GOLD if known[current] else MUTED,402)
		text_line(Vector2(346,374),H.requirement(current,get_parent().player.records.lifetime),14,CREAM,402)
		text_line(Vector2(31,356),"Equip one at a display in the hub.",14,CREAM)
		text_line(Vector2(31,377),"Press P in combat to use its ability.",14,MUTED)
	elif not known[current]:
		text_line(Vector2(346,184),"?",56,MUTED,402)
		text_line(Vector2(346,277),"???",24,GOLD,402)
		text_line(Vector2(346,312),"Experience this event to reveal it.",14,MUTED,402)
	else:_detail()

func _set_row(group:int) -> Rect2:
	return Rect2(30,117+26*group,207,25)

func _piece_box(slot:int,count:int) -> Rect2:
	return Rect2(496-count*24+slot*48+3,132,42,42)

func _status_key() -> void:
	const FX:=preload("res://patron_fx.gd")
	const rows:=[
		[B.STORM,"Lightning","Jumps instantly to 3 more foes."],
		[B.ROT,"Poison","4 ticks. Each stack weakens hits by 4%."],
		[B.FIRE,"Burn","Blast at 3 heat or after 1.2s. Splashes."],
		[B.BLOOD,"Bleed","Burst at 8 wounds or after a 2s pause."],
		[B.ICE,"Chill","Each stack slows movement and attacks."],
		[FX.FROZEN,"Freeze","Stops mobs. Slows bosses by 20%."],
		[B.STONE,"Armor Break","Take 25% more damage for 4s."],
		[FX.FRACTURE,"Fracture","Next direct hit within 3s deals +60%."]
	]
	UI.label(self,Vector2(345,114),"STATUS EFFECTS",180,16,GOLD,false,true)
	UI.label(self,Vector2(508,114),"Base strength",218,13,UI.ASH,true)
	for j in rows.size():
		var id:int=rows[j][0]
		var tint:=Color("bbfaff") if id==FX.FROZEN else GOLD if id==FX.FRACTURE else B.tint(id)
		var y:=124+j*29
		draw_rect(Rect2(342,y,389,27),INK.lerp(tint,0.08))
		draw_texture_rect(FX.badge_texture(id),Rect2(348,y+4,18,18),false,tint)
		UI.label(self,Vector2(374,y+18),rows[j][1],86,13,tint,false,true)
		UI.label(self,Vector2(463,y+18),rows[j][2],263,13,CREAM)
	UI.label(self,Vector2(345,374),"Bosses resist half of Poison’s weakening effect.",380,13,UI.ASH)

func _item_sets() -> void:
	var id:=ids[current]
	var group:=Items.Sets.group(id)
	var tint:=Items.Sets.tint(group)
	UI.panel(self,Rect2(23,89,221,296),UI.BRONZE)
	UI.panel(self,Rect2(251,89,493,296),UI.BRONZE)
	UI.label(self,Vector2(38,108),"DISCOVERED",120,13,GOLD)
	UI.label(self,Vector2(163,108),"%d / %d"%[known.count(true),ids.size()],69,14,CREAM,true)
	for j in members.size():
		var box:=_set_row(j)
		var color:=Items.Sets.tint(j)
		var found:=discoveries[j]
		if j==group:
			draw_rect(box,Color(color,0.15))
			draw_rect(box,color,false,1)
			draw_rect(Rect2(box.position,Vector2(3,box.size.y)),color)
		var center:=box.position+Vector2(17,12)
		if j<B.NAMES.size():B.seal(self,center,j,9)
		else:
			draw_circle(center,8,color)
			draw_circle(center+Vector2(3,-2),7,INK)
		UI.label(self,box.position+Vector2(33,17),Items.Sets.NAMES[j],125,14,CREAM if group==j else MUTED)
		UI.label(self,box.position+Vector2(157,17),"%d / %d"%[found,members[j].size()],46,13,color if found else MUTED,true)
	UI.label(self,Vector2(269,116),Items.Sets.NAMES[group],209,22,tint,false,true)
	var patron:String="All patrons" if group==9 else B.NAMES[group]+"   ·   "+B.TITLES[group]
	draw_string(UI.font(true),Vector2(473,115),patron,HORIZONTAL_ALIGNMENT_RIGHT,253,15,CREAM)
	var row:=members[group]
	for slot in row.size():
		var index:int=row[slot]
		var piece:=ids[index]
		var rect:=_piece_box(slot,row.size())
		var rarity:Color=Items.COLORS[Items.RARITY[piece]]
		draw_rect(rect,Color(rarity,0.13) if known[index] else INK)
		draw_rect(rect,rarity if known[index] else BORDER,false,1)
		if index==current:
			draw_rect(rect.grow(2),GOLD,false,2)
			UI.gem(self,rect.get_center()+Vector2.DOWN*24,4,GOLD)
		if known[index]:draw_texture_rect(Items.icon(piece),rect.grow(-3),false)
		else:UI.label(self,rect.position+Vector2(0,29),"?",42,20,MUTED,true,true)
	var tier:int=Items.RARITY[id]
	var source:="Hub casino" if tier>=Items.Tier.LEGENDARY else "Base pool"
	if id in Items.CURSE_IDS:source="Dark Orb · "+Items.NAMES[Items.CURSE_SOURCES[Items.CURSE_IDS.find(id)]]
	UI.label(self,Vector2(269,204),Items.NAMES[id] if known[current] else "???",226,18,CREAM)
	UI.label(self,Vector2(495,204),Items.TIERS[tier]+"   ·   "+source,232,13,Items.COLORS[tier],true)
	var note:="Win at the hub casino to unlock." if not profile.unlocked(id) else "Collect this item to identify it."
	UI.paragraph(self,Vector2(269,226),Items.description(id) if known[current] else note,455,14,UI.ASH,false,2)
	UI.rule(self,269,245,455)
	UI.label(self,Vector2(269,262),"SET BONUSES",160,13,GOLD)
	UI.label(self,Vector2(425,262),"Source and curse share one slot" if group in [4,8] else "Bonuses add together during a run",300,12,MUTED,true)
	var limit:=Items.visible_limit(group,profile)
	if limit<3:
		UI.label(self,Vector2(269,312),"Unlock three compatible pieces to reveal this set.",455,14,MUTED)
	var step:=mini(32,116/maxi(1,limit-2))
	for n in range(3,limit+1):
		var y:=275+step*(n-3)
		UI.gem(self,Vector2(284,y),8,tint)
		UI.gem(self,Vector2(284,y),7,INK)
		UI.label(self,Vector2(270,y+4),str(n),28,11,tint,true)
		UI.label(self,Vector2(307,y+4),Items.Sets.effect(group,n),419,13,CREAM)

func _detail() -> void:
	var i:=ids[current]
	var at:=Vector2(547,157)
	for j in 6:draw_circle(at,60-j*6,Color(GOLD,0.022))
	if section==1:
		var ink:=Color(E.INKS[i])
		E.emblem(self,at,i,10,ink)
		text_line(Vector2(346,236),E.NAMES[i],21,CREAM,402)
		var duration:="%d seconds"%E.LENGTH[i] if E.LENGTH[i]>0 else "Until defeated or stage ends"
		text_line(Vector2(346,265),E.RARITY[E.tier(i)]+"    ·    "+duration,14,ink,402)
		paragraph(300,E.DETAILS[i]+(" Survive for a free level." if i in E.HOSTILE else ""),15)

func _bestiary() -> void:
	draw_rect(Rect2(23,88,166,296),INK)
	draw_rect(Rect2(195,88,175,296),INK)
	UI.panel(self,Rect2(375,88,370,297),UI.BRONZE)
	for i in ids.size():
		var form:=ids[i]
		var key:String=Book.FOES[form][0]
		var rect:=roster_rects[i]
		var y:=int(rect.get_center().y)
		if Book.SECTIONS.has(key):
			draw_rect(Rect2(23,rect.position.y-17,166,17),Color("282820"))
			text_line(Vector2(27,rect.position.y-4),Book.SECTIONS[key],11,GOLD)
		if current==i:
			draw_rect(rect,Color("48412a"))
			draw_rect(Rect2(rect.position,Vector2(3,rect.size.y)),GOLD)
		var art:=form
		if i==current and move>=0 and known[move_forms[move]]:art=move_forms[move]
		portrait(art,Vector2(39,y),int(rect.size.y)+4)
		var label:String=Book.ROSTER[key][0] if known[form] else "???"
		text_line(Vector2(54,y+5),label,12,CREAM if known[form] else MUTED)
	var boss:bool=Book.FOES[ids[current]][2]>0
	draw_rect(Rect2(195,88,175,19),Color("282820"))
	if boss:text_line(Vector2(201,102),"HP",11,GOLD)
	text_line(Vector2(234 if boss else 199,102),"ABILITIES",11,GOLD)
	for j in move_keys.size():
		var rect:=move_rects[j]
		var form:=move_forms[j]
		var y:=int(rect.get_center().y)+5
		if j==move:
			draw_rect(rect,Color("48412a"))
			draw_rect(Rect2(rect.end.x-3,rect.position.y,3,rect.size.y),GOLD)
		if j==0 or move_forms[j-1]!=form:
			if j!=0:draw_line(rect.position,Vector2(rect.end.x,rect.position.y),BORDER)
			if boss:text_line(Vector2(193,y),str(Book.FOES[form][2])+"%",11,GOLD,35)
		var title:String=Book.MOVES[move_keys[j]][0] if known[form] else "???"
		text_line(Vector2(234 if boss else 199,y),title,13,GOLD if j==move else CREAM if known[form] else MUTED)
	if move_keys.is_empty():text_line(Vector2(190,232),"—" if known[ids[current]] else "???",17,MUTED,179)
	_page()

func _page() -> void:
	var form:=ids[current] if move<0 else move_forms[move]
	var row:Array=Book.FOES[form]
	if not known[form]:
		portrait(form,Vector2(566,179),177)
		text_line(Vector2(376,288),"???",23,GOLD,379)
		text_line(Vector2(376,324),"Encounter this form to reveal its moves.",14,MUTED,379)
		return
	if film:
		var title:String=Book.MOVES[move_keys[move]][0]
		text_line(Vector2(390,111),title,18,GOLD)
		if row[2]>0:
			text_line(Vector2(652,111),"Opening" if row[2]==100 else "At %d%% HP"%row[2],13,MUTED,88)
		var area:=Rect2(430,116,260,124)
		draw_rect(area,Color("35404a"))
		draw_texture_rect_region(film,area,frame(film,int(age*12)))
		if move_keys[move]=="wager":
			text_line(Vector2(376,253),"Example wager   ·   Y accepts, N declines",12,MUTED,379)
		else:
			for i in 4:
				draw_rect(Rect2(416+78*i,245,7,7),Color(["74d9a3","ff544b","ff53d2","4affff"][i]))
				text_line(Vector2(427+78*i,254),["Safe","Danger","Body","Player"][i],12,MUTED)
	else:
		var entry:Array=Book.ROSTER[row[0]]
		text_line(Vector2(376,114),entry[0],19,GOLD,379)
		portrait(form,Vector2(560,176),116)
		text_line(Vector2(376,248),entry[1],13,MUTED,379)
	draw_rect(Rect2(390,256,340,1),BORDER)

func _patron_notes() -> void:
	var i:=current
	var ink:String=B.COLORS[i]
	reading.position=(size/2).round()+Vector2(-42,-63)
	reading.size=Vector2(388,218)
	var notes:="Choose up to four patrons per run. In wave runs, tap a technique key to cast its equipped boon. Descent keeps armory moves with patron modifiers. Elemental gifts also affect basic hits. Different effects combine. The strongest rank of each applies.\n\nI  Common ×1   ·   II  Rare ×1.25   ·   III  Epic ×1.5\nIV  Legendary   ·   V  Duo\n\n"
	for k in 7:
		var gift:Array=B.gift(i,k)
		notes+="[color=#"+ink+"]"+KeyboardOnly.combat_text(B.SLOTS[k])+"   ·   "+gift[0]+"[/color]\n"+gift[1]+"\n\n"
	var goal:=B.seal_progress(i,get_parent().player.records.lifetime)
	notes+="[color=#ffda89]Legendary seal   ·   "+("Unlocked" if known[i] else "Locked")+"[/color]\n%s   %d / %d   ·   or win a hub casino seal.\nEquip a technique and both passives from this patron for a chance to receive the Legendary.\n\n"%goal
	notes+="[color=#ffda89]Duo miracles[/color]\nSwear to both patrons to enter the draw.\n"
	for row in B.PAIRS:
		if i!=row[0] and i!=row[1]:continue
		var other:int=row[0] if i==row[1] else row[1]
		notes+="\n[color=#"+B.COLORS[other]+"]"+B.NAMES[other]+"   ·   "+row[2]+"[/color]\n"+row[3]+"\n"
	reading.clear()
	for line in notes.split("\n"):
		for k in 7:
			if line.begins_with("[color=#"+ink+"]"+KeyboardOnly.combat_text(B.SLOTS[k])+"   ·   "+B.gift(i,k)[0]+"["):
				reading.add_image(B.symbol(i,k),24,24)
		for pair in B.PAIRS:
			if line.ends_with("   ·   "+pair[2]+"[/color]"):reading.add_image(B.symbol(pair[0],7,pair[1]),24,24)
		reading.append_text(line+"\n")
	reading.show()
	reading.scroll_to_line(0)

func _patron_page() -> void:
	text_line(Vector2(31,109),"LEGENDARY SEALS   %d / 9"%known.count(true),13,GOLD)
	for i in ids:
		var rect:=cell(i)
		draw_rect(rect,INK)
		draw_rect(rect,B.tint(i) if current==i else BORDER,false,2)
		B.seal(self,rect.get_center()+Vector2(0,-8),i,21)
		text_line(Vector2(rect.position.x,rect.end.y-9),B.NAMES[i],13,B.tint(i),rect.size.x)
		if known[i]:draw_circle(rect.position+Vector2(10,10),3,GOLD)
	UI.panel(self,Rect2(324,89,420,296),UI.BRONZE)
	text_line(Vector2(324,116),"Saint "+B.NAMES[current]+"   ·   "+B.TITLES[current],18,B.tint(current),424)
	text_line(Vector2(324,139),"Legendary    ·    "+("Unlocked" if known[current] else "Locked"),13,GOLD,424)
	text_line(Vector2(31,359),"Gold dots mark unlocked seals.",14,CREAM)
	text_line(Vector2(31,380),"Hub casino   ·   2% bonus chance per spin",13,MUTED)
