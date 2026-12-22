extends Control
const UI:=preload("res://votive_ui.gd")
const Heat:=preload("res://run_heat.gd")
const FIRE:=Color("ff935c")
@onready var nest=get_parent()
@onready var heat=nest.court.heat
var cursor:=0
var draft:=0
const ALL:=Heat.ALL
const ROW:=43

func _ready():
	add_to_group("cursor_menu")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()

func open():
	cursor=Heat.COST.size()
	draft=heat.selected
	nest.menu.hide()
	nest.get_node("Play").hide()
	show()
	queue_redraw()

func cancel():
	hide()
	nest.show_title()

func activate():
	if cursor==Heat.COST.size():
		heat.selected=draft
		hide()
		nest.new_run()
	else:
		draft^=1<<cursor
		queue_redraw()

func _input(e:InputEvent):
	if not is_visible_in_tree():return
	var count:=Heat.COST.size()
	if e is InputEventKey and e.pressed:
		match e.keycode:
			KEY_UP,KEY_W,KEY_LEFT:cursor=posmod(cursor-1,count+1)
			KEY_DOWN,KEY_S,KEY_RIGHT,KEY_TAB:cursor=posmod(cursor+1,count+1)
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
				if not e.echo:activate()
			KEY_ESCAPE:cancel()
			KEY_R:draft=0
			KEY_K,KEY_M:draft=ALL
		get_viewport().set_input_as_handled()
		queue_redraw()
	elif e is InputEventMouseMotion or (e is InputEventMouseButton and e.pressed):
		var pt:Vector2=e.position-(size/2).round()+Vector2(384,216)
		var index:=-1
		if Rect2(35,83,698,ROW*count).has_point(pt):index=floori((pt.y-83)/ROW)
		elif Rect2(482,350,249,35).has_point(pt):index=count
		if index>=0:
			cursor=index
			queue_redraw()
		if e is InputEventMouseButton:
			get_viewport().set_input_as_handled()
			if e.button_index==MOUSE_BUTTON_RIGHT or Rect2(36,350,84,35).has_point(pt):cancel()
			elif e.button_index==MOUSE_BUTTON_LEFT:
				if index>=0:activate()
				elif Rect2(208,350,101,35).has_point(pt):
					draft=ALL
					queue_redraw()
				elif Rect2(124,350,84,35).has_point(pt):
					draft=0
					queue_redraw()

static func star(c:Control,at:Vector2,lit:bool,r:=8.0):
	var points:=PackedVector2Array()
	for j in 10:
		points.append(at+Vector2.from_angle(j*PI/5-PI/2)*r*(1.0 if j%2==0 else 0.48))
	c.draw_colored_polygon(points,UI.GOLD if lit else Color("514b40"))
	if lit:UI.gem(c,at,2,UI.IVORY)

func _draw():
	var total:=Heat.score(draft)
	var dev:bool=nest.menu.dev_button.button_pressed
	var tip:="Dev Mode   ·   Practice only, no stars or gold" if dev else "Clear all five bosses to earn a star for each checked vow and 10 gold per Heat"
	UI.page(self,"Trial of Heat",tip,KeyboardOnly.hint("↑ ↓   Choose        Enter   Select        M   Max Heat        R   Reset        Esc   Back","D-pad   Choose        A   Select        Y   Max Heat        X   Reset        B   Back"))
	for i in Heat.COST.size():
		var y:=83+i*ROW
		var checked:bool=(draft & (1<<i))!=0
		var box:=Rect2(35,y,698,39)
		draw_rect(box,Color("453529") if cursor==i else Color("28221e") if checked else Color("191a17"))
		if cursor==i:draw_rect(box,UI.GOLD,false)
		y+=6
		draw_rect(Rect2(47,y+6,15,15),FIRE if checked else UI.LINE,false)
		if checked:draw_polyline(PackedVector2Array([Vector2(50,y+13),Vector2(54,y+17),Vector2(61,y+8)]),FIRE,2)
		UI.label(self,Vector2(74,y+19),Heat.NAMES[i],142,17,UI.IVORY,false,true)
		UI.label(self,Vector2(220,y+18),Heat.NOTES[i],405,15,UI.PALE if checked else UI.ASH)
		UI.label(self,Vector2(635,y+19),"+%d"%Heat.COST[i],48,17,FIRE,true)
		star(self,Vector2(708,y+13),heat.stars & (1<<i)!=0)
	for j in 2:
		draw_rect(Rect2(36+88*j,350,84,35),UI.LINE,false)
		UI.label(self,Vector2(36+88*j,373),["Back","Reset"][j],84,16,UI.PALE,true)
	draw_rect(Rect2(208,350,101,35),FIRE,false)
	UI.label(self,Vector2(208,373),"Max Heat",101,17,FIRE,true)
	UI.label(self,Vector2(313,374),"%d Heat     ·     %d gold"%[total,0 if dev else total*Heat.GOLD],164,17,FIRE,true,true)
	draw_rect(Rect2(482,350,249,35),UI.GOLD if cursor==Heat.COST.size() else UI.BRONZE)
	UI.label(self,Vector2(483,374),"Start Max Heat" if draft==ALL else "Start run",247,21,UI.DARK,true,true)
