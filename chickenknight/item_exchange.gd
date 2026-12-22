extends Control

const UI:=preload("res://votive_ui.gd")
const Items:=preload("res://blessings.gd")
const Sets:=Items.Sets
const WARNING:=Color("ff796c")
const LIST_TOP:=119
const LIST_HEIGHT:=252
const BACK_BOX:=Rect2(236,396,155,22)
const SKIP_BOX:=Rect2(398,396,135,22)
const SWAP_BOX:=Rect2(541,396,194,22)
enum { BACK, SKIP, SWAP, SKIP_REST }
enum Trade { LOSS, NEUTRAL, GAIN }

var incoming:int
var held:Array[int]=[]
# Each set occupies one row. The last boundary is the end of the inventory.
var boundaries:Array[int]=[]
var cursor:=0
var can_back:=false
var remaining:=1
var was_paused:=false
var finished:Callable
var player
var swap:Callable

func _init(p,replace:=Callable()) -> void:
	player=p
	swap=replace if replace.is_valid() else p.grant

func _ready() -> void:
	name="ItemExchange"
	add_to_group("cursor_menu")
	process_mode=PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter=TEXTURE_FILTER_NEAREST
	hide()

func open(item:int,done:=Callable(),back:=false,left:=1) -> void:
	incoming=item
	finished=done
	can_back=back
	remaining=left
	was_paused=get_tree().paused
	get_tree().paused=true
	player.clear_combat_input()
	held.clear()
	boundaries.clear()
	for id in Items.inventory_order(0):
		if player.owned_count(id)==0:continue
		if held.is_empty() or Sets.group(id)!=Sets.group(held.back()):
			boundaries.append(held.size())
		held.append(id)
	boundaries.append(held.size())
	cursor=0
	var best:=-1
	for i in held.size():
		if not player.stack_count(held[i]):continue
		var trade:=_trade(held[i])
		if trade>best:
			best=trade
			cursor=i
		if trade==Trade.GAIN:break
	show()
	queue_redraw()

func _finish(result:int) -> void:
	if result==SWAP and not swap.call(incoming,held[cursor]):return
	hide()
	get_tree().paused=was_paused
	get_parent().queue_redraw()
	# Completing one offer may immediately open another (queued boss loot or spins).
	var done:=finished
	finished=Callable()
	if done.is_valid():done.call(result)

func _loses_bonus(id:int) -> bool:
	var group:=Sets.group(id)
	return player.stack_count(id)>0 and group!=Sets.group(incoming) and Sets.threshold(group,player.sets.counts[group])

func _trade(id:int) -> Trade:
	# A trade can grant one bonus and break another. Prioritize the warning.
	if _loses_bonus(id):return Trade.LOSS
	return Trade.GAIN if player.gains_set_bonus(incoming,id) else Trade.NEUTRAL

func _move_row(step:int) -> void:
	var row:=boundaries.bsearch(cursor,false)-1
	var column:=cursor-boundaries[row]
	row=posmod(row+step,boundaries.size()-1)
	cursor=mini(boundaries[row]+column,boundaries[row+1]-1)

func _row_y(row:int) -> int:
	return LIST_TOP+row*LIST_HEIGHT/(boundaries.size()-1)

func _cell(i:int) -> Rect2:
	var row:=boundaries.bsearch(i,false)-1
	var height:=_row_y(row+1)-_row_y(row)
	var pitch:=mini(42,mini(height,204/(boundaries[row+1]-boundaries[row])))
	return Rect2(170+pitch*(i-boundaries[row]),_row_y(row)+(height-pitch)/2+2,pitch-4,pitch-4)

func _input(event:InputEvent) -> void:
	if not visible:return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_A,KEY_LEFT:cursor=posmod(cursor-1,held.size())
			KEY_D,KEY_RIGHT:cursor=(cursor+1)%held.size()
			KEY_W,KEY_UP:_move_row(-1)
			KEY_S,KEY_DOWN:_move_row(1)
			KEY_ENTER,KEY_KP_ENTER:_finish(SWAP)
			KEY_K:_finish(SKIP)
			KEY_ESCAPE:
				if can_back:_finish(BACK)
			KEY_X,KEY_R:
				if event.keycode==KEY_R and not KeyboardOnly.pad:return
				if remaining>1:_finish(SKIP_REST)
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT and can_back:_finish(BACK)
		if event.button_index!=MOUSE_BUTTON_LEFT:return
		var pt:Vector2=event.position-(size/2).round()+Vector2(384,216)
		for i in held.size():
			if _cell(i).has_point(pt):
				cursor=i
				queue_redraw()
				return
		if SWAP_BOX.has_point(pt):_finish(SWAP)
		elif SKIP_BOX.has_point(pt):_finish(SKIP)
		elif BACK_BOX.has_point(pt):
			if can_back:_finish(BACK)
			elif remaining>1:_finish(SKIP_REST)

func _button(rect:Rect2,msg:String,ink:Color) -> void:
	draw_rect(rect,UI.DARK.lerp(ink,0.12))
	draw_rect(rect,ink.darkened(0.3),false)
	UI.label(self,rect.position+Vector2(0,16),msg,int(rect.size.x),13,ink,true)

func _draw() -> void:
	var locked:bool=player.stack_count(held[cursor])==0
	var hint:="Choose an item to replace or skip this reward."
	if remaining>1:hint+="    ·    %d prizes left"%remaining
	UI.page(self,"S W A P   I T E M",hint,"")
	UI.panel(self,Rect2(25,83,358,298),UI.GOLD)
	UI.label(self,Vector2(40,106),"Inventory    %d / %d"%[held.size(),player.capacity],164,17,UI.PALE,false,true)
	if player.gains_set_bonus(incoming):
		UI.label(self,Vector2(196,105),"+ Gain bonus",84,13,UI.GAIN,true)
		UI.label(self,Vector2(283,105),"! Lose bonus",87,13,WARNING,true)
	else:
		UI.label(self,Vector2(211,105),"!   Loses a set bonus",158,13,WARNING,true)
	UI.rule(self,42,113,323)
	for row in boundaries.size()-1:
		var start:=boundaries[row]
		var group:=Sets.group(held[start])
		var color:=Sets.tint(group)
		var active:int=player.sets.counts[group]
		var y:=_row_y(row)
		var height:=_row_y(row+1)-y
		var mid:=y+height/2
		var selected:=cursor>=start and cursor<boundaries[row+1]
		draw_rect(Rect2(35,y+1,338,height-2),UI.DARK.lerp(color,0.15 if selected else 0.05))
		draw_rect(Rect2(35,y+2,3,height-4),UI.GOLD if selected else color.darkened(0.35))
		UI.label(self,Vector2(44,mid+5),Sets.NAMES[group],96,14,color)
		UI.gem(self,Vector2(153,mid),10,color)
		if active<3:UI.gem(self,Vector2(153,mid),9,UI.DARK)
		UI.label(self,Vector2(143,mid+4),str(active),20,12,UI.DARK if active>=3 else color,true)
	for i in held.size():
		var box:=_cell(i)
		var id:=held[i]
		var selected:=i==cursor
		var trade:=_trade(id)
		var risk:=trade==Trade.LOSS
		var gain:=trade==Trade.GAIN
		draw_rect(box,Color("421c20") if risk else Color("123d25") if gain else UI.DARK)
		draw_texture_rect(Items.icon(id),box.grow(-2),false)
		draw_rect(box,WARNING if risk else UI.GAIN if gain else UI.LINE,false,1)
		if gain or risk:
			var mark:=Vector2(box.end.x-5,box.position.y+5)
			draw_circle(mark,5,Color("a42225") if risk else Color("116339"))
			if risk:
				draw_rect(Rect2(mark.x-1,mark.y-3,2,4),UI.IVORY)
				draw_rect(Rect2(mark.x-1,mark.y+2,2,1),UI.IVORY)
			else:
				draw_rect(Rect2(mark.x-1,mark.y-3,2,6),UI.GAIN)
				draw_rect(Rect2(mark.x-3,mark.y-1,6,2),UI.GAIN)
		if selected:draw_rect(box.grow(2),UI.GOLD,false,2)
		if not player.stack_count(id):
			draw_rect(box,Color("130c17aa"))
			draw_line(box.position+Vector2(3,3),box.end-Vector2(3,3),UI.ASH,2)
	_card(incoming,83,true,locked)
	_card(held[cursor],235,false,locked)
	UI.label(self,Vector2(29,412),KeyboardOnly.hint("WASD / Arrows   Select","D-pad / LS   Select"),200,13,UI.PALE,true)
	if can_back:_button(BACK_BOX,KeyboardOnly.hint("[Esc]","[B]")+"  Back",UI.PALE)
	elif remaining>1:_button(BACK_BOX,"[X]  Skip remaining",UI.PALE)
	_button(SKIP_BOX,KeyboardOnly.hint("[K]","[Y]")+"  Skip",UI.PALE)
	_button(SWAP_BOX,"Locked" if locked else KeyboardOnly.hint("[Enter]","[A]")+"  Swap",UI.LINE if locked else UI.GOLD)

func _card(id:int,y:int,take:bool,locked:bool) -> void:
	var group:=Sets.group(id)
	var tier:int=Items.RARITY[id]
	var ink:Color=Items.COLORS[tier]
	var gain:bool=take and player.gains_set_bonus(incoming,held[cursor])
	UI.panel(self,Rect2(393,y,350,146),UI.GAIN if gain else ink)
	draw_texture_rect(Items.icon(id),Rect2(405,y+14,52,52),false)
	UI.label(self,Vector2(466,y+23),("TAKE" if take else "GIVE UP")+"     ·     "+Items.TIERS[tier],260,12,ink)
	UI.label(self,Vector2(466,y+45),Items.NAMES[id],260,20,UI.IVORY,false,true)
	UI.paragraph(self,Vector2(466,y+63),Items.description(id),260,12,UI.ASH,false,2)
	draw_line(Vector2(409,y+84),Vector2(727,y+84),UI.LINE)
	var before:int=player.sets.counts[group]
	var same:=Sets.group(incoming)==Sets.group(held[cursor])
	var after:=before if same or locked else before+(1 if take else -1)
	var delta:="   ·   %d → %d pieces"%[before,after] if after!=before else "   ·   %d pieces"%before
	UI.label(self,Vector2(409,y+102),Sets.NAMES[group]+delta,318,14,Sets.tint(group))
	var note:="Set bonuses unchanged"
	var color:=UI.ASH
	if locked:note="Select another item. The Magpie holds this one."
	elif gain:
		note="Gain   "+Sets.effect(group,after)
		color=UI.GAIN
	elif not take and _loses_bonus(id):
		note="Lose   "+Sets.effect(group,before)
		color=WARNING
	UI.paragraph(self,Vector2(409,y+119),note,318,12,color,false,2)
