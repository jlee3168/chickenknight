extends Node2D
const H:=preload("res://heirloom_catalog.gd")
const Gold:=Color("ffd789")
const Ink:=Color("13101e")
var lift:=PackedFloat32Array()
var shimmer:=0.0
var test:=false
var near:=-1
var selecting:=false
var cursor:=0
var overlay:=CanvasLayer.new()
var ui:=Control.new()
var button:=Button.new()
var boons:=Button.new()
@onready var c:=get_parent()
@onready var p:Node=c.get_node("Player")
@onready var owl:Node=c.get_node("Owl")

func _ready() -> void:
	lift.resize(H.LIST.size())
	add_child(overlay)
	overlay.layer=4
	overlay.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.draw.connect(panel)
	ui.add_child(button)
	button.text="[H] Heirlooms"
	button.size=Vector2(125,27)
	button.focus_mode=Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size",13)
	button.pressed.connect(open)
	button.hide()
	ui.add_child(boons)
	boons.text="[B] Patron boons"
	boons.size=button.size
	boons.focus_mode=Control.FOCUS_NONE
	boons.add_theme_font_size_override("font_size",13)
	boons.pressed.connect(func():c.patrons.dev.open())
	boons.hide()
	c.move_child.call_deferred(self,c.get_node("Player").get_index())

func setup_test() -> void:
	test=true
	show()
	process_mode=Node.PROCESS_MODE_PAUSABLE

func displaying() -> bool:
	return test or (c.room==c.Room.LOBBY and not c.get_node("Priest").departing)

func stand(i:int) -> Vector2:
	var col:=i%10
	return Vector2((col-4.5)*47+(-36 if col<5 else 36),-101+56*(i/10))

func _process(_dt:float) -> void:
	var last:=near
	near=-1
	var available:bool=p.is_physics_processing() and p.health>0 and (test or c.get_node("HUD").visible)
	overlay.visible=available or selecting
	if displaying() and available:
		for i in H.LIST.size():
			if p.position.distance_to(stand(i))<23:
				near=i
				break
	if displaying():
		shimmer+=_dt
		for i in lift.size():
			lift[i]=move_toward(lift[i],1.0 if i==near or i==p.relic.id else 0.0,_dt*5)
	if last!=near or displaying():queue_redraw()
	button.visible=not test and owl.dev_mode and available and not selecting
	button.position=Vector2(ui.size.x-186,ui.size.y-96) if c.waves.active else Vector2(15,ui.size.y-(260 if c.room==c.Room.PEREGRINE else 252))
	boons.visible=button.visible
	boons.position=button.position+Vector2(0,32 if c.waves.active else -32)
	ui.queue_redraw()

func open() -> void:
	if get_tree().paused:return
	selecting=true
	ui.add_to_group("cursor_menu")
	cursor=maxi(0,p.relic.id)
	p.clear_combat_input()
	process_mode=Node.PROCESS_MODE_ALWAYS
	get_tree().paused=true
	ui.mouse_filter=Control.MOUSE_FILTER_STOP

func close() -> void:
	selecting=false
	ui.remove_from_group("cursor_menu")
	get_tree().paused=false
	process_mode=Node.PROCESS_MODE_PAUSABLE if test else Node.PROCESS_MODE_INHERIT
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	boons.visible=button.visible
	boons.position=button.position+Vector2(0,32 if c.waves.active else -32)
	ui.queue_redraw()

func cell(i:int) -> Rect2:
	return Rect2((ui.size/2).round()+Vector2(-275+55*(i%10),-92+53*(i/10)),Vector2(51,49))

func _input(e:InputEvent) -> void:
	if selecting:
		if e is InputEventMouseButton and e.pressed:
			if e.button_index==MOUSE_BUTTON_RIGHT:close()
			elif e.button_index==MOUSE_BUTTON_LEFT:
				for i in H.LIST.size():
					if cell(i).has_point(e.position):
						cursor=i
						ui.queue_redraw()
						break
				if Rect2(ui.size/2+Vector2(-100,139),Vector2(200,30)).has_point(e.position):
					p.relic.equip(cursor)
					close()
		if e is InputEventKey and e.pressed and not e.echo:
			match e.keycode:
				KEY_ESCAPE:close()
				KEY_LEFT,KEY_A:cursor=posmod(cursor-1,20)
				KEY_RIGHT,KEY_D:cursor=posmod(cursor+1,20)
				KEY_UP,KEY_DOWN,KEY_W,KEY_S:cursor=(cursor+10)%20
				KEY_P,KEY_ENTER:
					p.relic.equip(cursor)
					close()
		get_viewport().set_input_as_handled()
		return
	if not e is InputEventKey or not e.pressed or e.echo:return
	if (test or (button.visible and owl.dev_mode)) and not get_tree().paused and e.keycode in [KEY_H,KEY_B]:
		get_viewport().set_input_as_handled()
		if e.keycode==KEY_H:open()
		else:c.patrons.dev.open()
		return
	if test and e.keycode==KEY_9:
		owl.dev_mode=not owl.dev_mode
		get_viewport().set_input_as_handled()
	if e.keycode!=KEY_P or not p.is_physics_processing() or get_tree().paused:return
	if near>=0 and displaying():
		p.relic.equip(near,not test)
	elif p.relic.id>=0 and not c.cleared:
		p.relic.intent=true
	get_viewport().set_input_as_handled()

func diamond(a:Vector2,r:float,tint:Color) -> void:
	var x:=Vector2(r,0)
	var y:=Vector2(0,r*0.5)
	draw_colored_polygon(PackedVector2Array([a-x,a-y,a+x,a+y]),tint)

func _draw() -> void:
	if not displaying():return
	var tick:=floori(shimmer*15)
	for i in H.LIST.size():
		var a:=stand(i).round()
		var chosen:bool=i==p.relic.id
		var focus:=i==near
		var trim:=Color("e5afff") if focus else (Gold if chosen else Color("a17649"))
		var t:=tick*(0.12+0.009*(i%5))+i*1.8
		var bob:=roundf(sin(t)*3)
		# Flush stone inlay and a gilt eight-point seal in the floor plane.
		diamond(a,23,Ink)
		diamond(a,21,trim)
		diamond(a,19,Color("65378b") if focus else (Color("9e633b") if chosen else Color("685055")))
		diamond(a,16,Color("ad62dc") if focus else Color("97806c"))
		draw_set_transform(a,0,Vector2(1,0.5))
		draw_circle(Vector2.ZERO,11,Color("462645"))
		draw_arc(Vector2.ZERO,10,0,TAU,24,trim,2)
		for j in 8:
			draw_line(Vector2.from_angle(j*PI/4)*4,Vector2.from_angle(j*PI/4)*9,trim,2)
		draw_circle(Vector2.ZERO,7+bob*0.5,Color("130d24bc"))
		draw_set_transform(Vector2.ZERO)
		var rise:=smoothstep(0,1,lift[i])
		if not test and not H.available(p.evolutions,i):
			var lock:=a+Vector2(0,-24+bob-roundf(20*rise))
			draw_arc(lock,4,PI,TAU,8,trim,2)
			draw_rect(Rect2(lock-Vector2(7,0),Vector2(14,11)),Ink)
			draw_rect(Rect2(lock-Vector2(6,-1),Vector2(12,9)),trim)
			draw_rect(Rect2(lock+Vector2(-1,3),Vector2(2,4)),Ink)
			continue
		var at:=a+Vector2(roundf(sin(t*0.5)*1.4),-26+bob-roundf(14*rise))
		var light:=Color("c55bff") if focus else (Gold if chosen else Color(H.LIST[i][4]))
		if rise>0:
			for side in [-1,1]:
				var foot:=a+Vector2(6*side,0)
				draw_colored_polygon([foot,a,at,at+Vector2(side*14,0)],Color(light,0.2*rise))
			draw_set_transform(a,0,Vector2(1,0.5))
			for j in 3:
				var ang:=tick*0.12+j*TAU/3
				draw_arc(Vector2.ZERO,14,ang,ang+1.3,9,Color(trim,rise),2)
			draw_set_transform(Vector2.ZERO)
		for radius in [20,16,13]:
			draw_circle(at,radius,Color(light,0.055+0.11*rise+0.02*sin(t)))
		for j in (8 if focus else 3):
			var h:=posmod(tick+i*7+j*13,34)
			var x:=roundf(sin(t*0.5+j*2.4)*(6+h*0.32))
			draw_rect(Rect2(a+Vector2(x,-h),Vector2.ONE*(2 if focus else 1)),Color(trim,sin(h*PI/34)))
		var zoom:=1.0+0.5*rise
		draw_set_transform(at,0,Vector2.ONE*zoom)
		H.icon(self,i,Vector2.ZERO)
		draw_set_transform(Vector2.ZERO)
		var glint:=posmod(tick+13*i,53)
		if glint<9:
			var l:=roundf(sin(glint*PI/9)*4)
			var pt:=at+Vector2(6,-6)*zoom
			draw_line(pt-Vector2.UP*l,pt+Vector2.UP*l,Color.WHITE,1)
			draw_line(pt-Vector2.RIGHT*l,pt+Vector2.RIGHT*l,Color.WHITE,1)

func text_at(s:String,at:Vector2,px:int,col:Color,width:int=580) -> void:
	ui.draw_string(ThemeDB.fallback_font,at-Vector2(width/2,0),s,HORIZONTAL_ALIGNMENT_CENTER,width,px,col)

func panel() -> void:
	var mid:Vector2=(ui.size/2).round()
	if selecting:
		ui.draw_rect(Rect2(Vector2.ZERO,ui.size),Color("090715ef"))
		text_at("HEIRLOOMS",mid+Vector2(0,-116),21,Gold)
		for i in H.LIST.size():
			var box:=cell(i)
			ui.draw_rect(box,Color("31223a"))
			ui.draw_rect(box,Gold if i==cursor else Color("494157"),false,2)
			H.icon(ui,i,box.get_center(),3)
	var id:=cursor if selecting else near
	if id>=0:
		var row:Array=H.LIST[id]
		var center:=mid+Vector2(0,106 if selecting else 115)
		var rect:=Rect2(center-Vector2(280,66),Vector2(560,132))
		ui.draw_rect(rect,Ink)
		ui.draw_rect(rect,Gold,false,1)
		H.icon(ui,id,center+Vector2(-245,-30),4)
		text_at(row[0],center+Vector2(0,-40),18,Gold)
		text_at("%s   ·   %ds cooldown"%[row[1],row[2]],center+Vector2(0,-19),14,Color(row[4]))
		ui.draw_multiline_string(ThemeDB.fallback_font,center+Vector2(-260,4),row[3],HORIZONTAL_ALIGNMENT_CENTER,520,14,2,Color.WHITE)
		if not selecting and not test and not H.available(p.evolutions,id):
			text_at("Locked   ·   "+H.requirement(id,p.records.lifetime),center+Vector2(0,51),14,Gold)
			return
		var equip:=KeyboardOnly.hint("[ P ]","[ LB ]")+"  Equip heirloom"
		if id==p.relic.id:equip="Equipped   \u00b7   Step away to use "+KeyboardOnly.hint("P","LB")
		if selecting:equip=KeyboardOnly.hint("[ P ]  Equip     \u00b7     Esc  Cancel","[ A ]  Equip     \u00b7     B  Cancel")
		text_at(equip,center+Vector2(0,51),14,Gold)
	elif displaying() and (test or (not c.keepsakes.near and (not c.house.visible or (p.position.y>0 and not c.house.near)))):
		text_at("Approach an heirloom to inspect it",mid+Vector2(0,100 if not test else -160),13,Gold)
	if not selecting and p.relic.message_time>0 and near<0:
		text_at(p.relic.notice,mid+Vector2(0,92),16,Gold)
