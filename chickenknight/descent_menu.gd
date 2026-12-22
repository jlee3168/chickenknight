extends Control
const Preview:=preload("res://mutation_preview.gd")
const M:=preload("res://descent_mutations.gd")
const UI:=preload("res://votive_ui.gd")
const Trades:=preload("res://descent_trades.gd")
const B:=preload("res://patron_book.gd")
const R:=preload("res://descent_rooms.gd")
const Units:=preload("res://combat_units.gd")
var heading:String
var note:String
var rows:Array
var action:Callable
var focus:=0
var age:=0.0
var optional:=false
var room:=0
var d
var entrance:UI.ChoiceEntrance
var feedback:=0.0
var bird_clock:=0.0

func _ready():
	process_mode=PROCESS_MODE_ALWAYS
	texture_filter=TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_to_group("cursor_menu")
	entrance=UI.ChoiceEntrance.new(self,paint_card)
	hide()

func present(owner_room,title:String,detail:String,items:Array,done:Callable,skip:=false):
	d=owner_room
	room=d.room
	heading=title
	note=detail
	rows=items
	optional=skip
	action=done
	KeyboardOnly.choices_changed.emit()
	focus=0
	age=0
	bird_clock=d.clock
	feedback=0
	get_tree().paused=true
	show()
	refresh()

func refresh():
	entrance.update(age,rows.size() if rows.size()<=3 else 0)
	queue_redraw()

func _process(dt):
	if not visible:return
	var before:=int(bird_clock*12)
	bird_clock+=dt
	age+=dt
	if age<0.45 or feedback>0:
		feedback=maxf(0,feedback-dt)
		refresh()
	elif before!=int(bird_clock*12) and (room in [R.SHOP,R.SMITH] or M.index(rows[0][0])>=0):queue_redraw()

func first()->int:return (focus/6)*6
func page_size()->int:return mini(6,rows.size()-first())

func box(i:int)->Rect2:
	var dy:=300.0/page_size()
	return Rect2(220+round(20*pow(1-clampf((age-(i-first())*0.025)/0.21,0,1),3)),82+(i-first())*dy,520,dy-4)

func price(i:int)->int:
	return rows[i][2] if rows[i].size()>2 and rows[i][2] is int else 0

func blocked(i:int)->String:
	if price(i)>d.c.house.spendable:return "Need %d more gold"%(price(i)-d.c.house.spendable)
	if rows[i][0]=="Tonic" and d.p.health>=d.p.max_health:return "Health full"
	if rows[i][0]=="Flask" and d.p.potions>=d.p.MAX_FLASKS:return "Flasks full"
	return ""

func choose(i:int):
	if i>=0 and blocked(i)!="":
		focus=i
		feedback=0.45
		refresh()
		return
	hide()
	get_tree().paused=false
	action.call(i)

func _input(e):
	if not visible:return
	get_viewport().set_input_as_handled()
	if age<0.22 and not KeyboardOnly.pad:return
	var take:=-2
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_W,KEY_UP,KEY_A,KEY_LEFT:focus=posmod(focus-1,rows.size())
			KEY_S,KEY_DOWN,KEY_D,KEY_RIGHT:focus=(focus+1)%rows.size()
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E:take=focus
			KEY_ESCAPE:
				if optional:take=-1
				elif rows.back()[0]=="Leave":take=rows.size()-1
			_:if e.keycode>=KEY_1 and e.keycode<KEY_1+page_size():take=first()+e.keycode-KEY_1
	if e is InputEventMouseButton and e.pressed:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			focus=posmod(focus+(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),rows.size())
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if rows.size()<=3:
				var clicked:=entrance.clicked_row(e)
				if clicked>=0:take=clicked
			else:
				for i in range(first(),first()+page_size()):
					if box(i).has_point(e.position-(size/2).round()+Vector2(384,216)):take=i
	refresh()
	if take>=-1:choose(take)

func emblem(canvas:Control,i:int,pt:Vector2,px:int):
	var title:String=rows[i][0]
	var id:=M.index(title)
	if id>=0:Preview.icon(canvas,id,pt,px)
	elif rows[i].size()>2 and rows[i][2] is Texture2D:
		canvas.draw_texture_rect(rows[i][2],Rect2(pt-Vector2.ONE*px*6,Vector2.ONE*px*12),false)
	elif room==R.DUEL and title in B.NAMES:B.seal(canvas,pt,B.NAMES.find(title),px*5)
	else:Trades.icon(canvas,title,room,pt,px)

func paint_card(canvas:Control,i:int):
	if i>=rows.size() or rows.size()>3:return
	var title:String=rows[i][0]
	var color:=Trades.accent(title,room)
	var tag:String="%d gold"%price(i) if price(i)>0 else ""
	var extra:String=blocked(i)
	if extra!="":color=Color("ff9174")
	elif Trades.ART.has(title):extra=Trades.ART[title][2]
	if title=="Temper":tag="Free"
	var id:=M.index(title)
	if id>=0:
		var k:=M.slot(id)
		tag=KeyboardOnly.combat_text(M.KEYS[k])
		var old:int=d.equipped(id)
		extra="Replaces "+M.LIST[old][0] if old>=0 else "Open slot"
		if id==M.RECALL or (k==2 and d.p.forge.slots[4]==M.RECALL):extra+="   •   Recall overrides O"
		if id in [M.UNSHEATHED,M.SWITCH] or (k==0 and d.p.forge.slots[4] in [M.UNSHEATHED,M.SWITCH]):extra+="   •   Stance overrides U"
	var pt:=UI.row(canvas,i,rows.size(),i==focus,color,title,tag,KeyboardOnly.combat_text(rows[i][1]) if id>=0 else rows[i][1],KeyboardOnly.combat_text(extra))
	emblem(canvas,i,pt,4)

func compact(i:int):
	var rect:=box(i)
	var pt:=rect.get_center()
	var y:=pt.y
	var title:String=rows[i][0]
	var accent:=Trades.accent(title,room)
	var warning:=blocked(i)
	var active:=i==focus
	var edge:=UI.GOLD if active else UI.LINE
	if active and warning!="" and feedback>0:edge=Color("ff835e")
	var r:=floorf(rect.size.y/2)
	var face:=PackedVector2Array([Vector2(rect.position.x,y),rect.position+Vector2(r,0),Vector2(rect.end.x-52,rect.position.y),Vector2(rect.end.x-46,rect.position.y+6),Vector2(rect.end.x-46,rect.end.y-6),rect.end-Vector2(52,0),Vector2(rect.position.x+r,rect.end.y),Vector2(rect.position.x,y)])
	draw_colored_polygon(face,Color("413b25") if active else Color("181914"))
	draw_polyline(face,edge,2)
	var x:=rect.position.x+r
	UI.gem(self,Vector2(x,y),r,edge)
	UI.gem(self,Vector2(x,y),r-2,UI.DARK)
	UI.gem(self,Vector2(x,y),r-5,UI.DARK.lerp(accent,0.29))
	emblem(self,i,Vector2(x,y),3 if r>=28 else 2)
	var start:=int(rect.position.x+78)
	UI.label(self,Vector2(start,y-2),title,230,16,UI.PALE if active else UI.IVORY)
	UI.label(self,Vector2(start,y+15),rows[i][1],387,13,UI.ASH)
	var cost:="%d gold"%price(i) if price(i) else ""
	if warning!="":cost+="   •   "+warning
	UI.label(self,Vector2(rect.end.x-227,y-2),cost,171,13,Color("ff9a80") if warning else UI.GOLD,true)
	var cap:=Rect2(rect.end.x-40,y-18,40,36)
	draw_rect(cap,UI.DARK)
	draw_rect(cap,edge,false,2)
	UI.label(self,cap.position+Vector2(0,24),str(i%6+1),40,19,UI.PALE,true,true)

func _draw():
	var footer:="W / S    Select       Enter    Confirm       1–%d    Choose"%page_size()
	if KeyboardOnly.pad:footer="D-pad    Select       A    Confirm"
	if optional or rows.back()[0]=="Leave":footer+=KeyboardOnly.hint("       Esc    Leave","       B    Leave")
	UI.page(self,heading,note+("    •    %d / %d"%[focus+1,rows.size()] if rows.size()>6 else ""),footer)
	var tint:=Trades.accent(rows[focus][0],room)
	UI.shrine(self,tint)
	var id:=M.index(rows[focus][0])
	if id>=0:
		Preview.show_move(self,d.p,id,Vector2(116,178),bird_clock)
		UI.label(self,Vector2(36,264),M.GROUPS[M.slot(id)],160,18,tint,true,true)
	elif room in [R.SMITH,R.SHOP]:
		Trades.bird(self,room,Vector2(116,219),bird_clock)
		UI.label(self,Vector2(36,264),"Puffin Smith" if room==R.SMITH else "Pelican Merchant",160,18,UI.PALE,true,true)
	else:
		emblem(self,focus,Vector2(116,172),7)
		UI.label(self,Vector2(36,264),rows[focus][0],160,18,UI.PALE,true,true)
	var stats:=[["Gold",str(d.c.house.spendable)],["Health","%d / %d"%[roundi(d.p.health*Units.SCALE),roundi(d.p.max_health*Units.SCALE)]],["Flasks","%d / %d"%[d.p.potions,d.p.MAX_FLASKS]],["Mutations","%d / %d"%[d.mutations.size(),M.KEYS.size()]]]
	for j in stats.size():
		UI.label(self,Vector2(39,300+j*21),stats[j][0],73,13,UI.ASH)
		UI.label(self,Vector2(113,300+j*21),stats[j][1],82,13,UI.GOLD,true)
	if rows.size()>3:
		for i in range(first(),first()+page_size()):compact(i)
