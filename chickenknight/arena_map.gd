extends Control

const EXTENT:=Vector2(288,144)
const GOLD:=Color("ffd071")
const BLUE:=Color("91baff")
const MINT:=Color("66ffce")
var explored: Dictionary={}
var texture: ImageTexture
var scale_map:=1.0
var last:=Rect2i()
var stage:=-1
@onready var court:=get_node("../../..")
@onready var hud:=get_parent()

func _ready() -> void:
	name="ArenaMap"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()


func reset() -> void:
	hide()
	texture=null
	explored.clear()
	stage=-1

func point(world: Vector2) -> Vector2:
	return EXTENT+world*scale_map

func _process(_delta: float) -> void:
	if not court.waves.active or not hud.player.can_process() or not hud.player.is_physics_processing() or court.get_node("Impact").pending:
		hide()
		return
	if court.descent.visible:
		visible=(Input.is_key_pressed(KEY_TAB) or Input.is_action_pressed("show_map"))
		if visible:queue_redraw()
		return
	if stage!=court.stage:
		stage=court.stage
		scale_map=EXTENT.x/(96*court.arena_limit)
		last=Rect2i()
		if not explored.has(stage):
			explored[stage]=Image.create(576,288,false,Image.FORMAT_RGBA8)
	# Record the actual viewport, independent of the HUD and the player's speed.
	var view: Rect2=hud.player.get_canvas_transform().affine_inverse()*get_viewport_rect()
	var box:=Rect2i(Vector2i(point(view.position).ceil()),Vector2i((view.size*scale_map).floor()))
	var held:=(Input.is_key_pressed(KEY_TAB) or Input.is_action_pressed("show_map"))
	var opening:=held and not visible
	visible=held
	if held:queue_redraw()
	if box==last and not opening:
		return
	last=box
	var fog: Image=explored[stage]
	fog.fill_rect(box.intersection(Rect2i(0,0,576,288)),Color("46465f"))

	if held:
		if texture==null:texture=ImageTexture.create_from_image(fog)
		else:texture.update(fog)

func _input(event:InputEvent) -> void:
	if event is InputEventKey and event.keycode==KEY_TAB and court.waves.active and not get_tree().paused:
		if not event.pressed:hide()
		get_viewport().set_input_as_handled()

func discovered(pos: Vector2) -> bool:
	var pixel:=Vector2i(point(pos))
	return explored[stage].get_pixelv(pixel.clamp(Vector2i.ZERO,Vector2i(575,287))).a>0

func marker(pos: Vector2,kind: int,trim:=GOLD) -> void:
	draw_circle(pos,7,Color("12121f"))
	match kind:
		0:
			draw_rect(Rect2(pos-Vector2(5,4),Vector2(10,8)),trim)
			draw_line(pos-Vector2(5,1),pos+Vector2(5,-1),Color("683c28"),2)
			draw_rect(Rect2(pos-Vector2(1,2),Vector2(2,4)),Color.WHITE)
		1:
			draw_circle(pos+Vector2.UP*3,2.5,BLUE)
			draw_rect(Rect2(pos-Vector2(3,1),Vector2(6,4)),BLUE)
			draw_rect(Rect2(pos+Vector2(-5,3),Vector2(10,2)),BLUE)
		2:
			draw_circle(pos,5,MINT)
			draw_circle(pos,2,Color.WHITE)

		6:
			preload("res://gold_house.gd").coin(self,pos)
		5:
			draw_circle(pos,6,Color("ff5cad"))
			draw_circle(pos,4,Color("180923"))
			draw_rect(Rect2(pos-Vector2(1,2),Vector2(2,4)),Color.WHITE)
		3,4:
			var tint: Color=court.waves.Shrine.TINT[kind-2]
			if kind==4:
				draw_arc(pos,4,0,PI,10,tint,2)
				for s in [-1,1]:draw_line(pos+Vector2(4*s,0),pos+Vector2(4*s,-4),tint,2)
			else:
				for s in [-1,0,1]:draw_line(pos+Vector2(3*s,4),pos+Vector2(3*s,-5+abs(s)*2),tint,2)

func _draw() -> void:
	if court.descent.visible:
		_chamber()
		return
	if not visible or not texture:
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color("080714bf"))
	draw_set_transform(size/2-EXTENT)
	var diamond:=PackedVector2Array([Vector2(288,0),Vector2(576,144),Vector2(288,288),Vector2(0,144),Vector2(288,0)])
	draw_colored_polygon(diamond,Color("101324de"))
	draw_polygon(diamond,PackedColorArray([Color("ffffff68")]),PackedVector2Array([Vector2(0.5,0),Vector2(1,0.5),Vector2(0.5,1),Vector2(0,0.5),Vector2(0.5,0)]),texture)
	draw_polyline(diamond,GOLD,1)
	# At an edge the camera also sees the void. Outline only playable ground.
	var view:=Rect2(last)
	var corners:=PackedVector2Array([view.position,Vector2(view.end.x,view.position.y),view.end,Vector2(view.position.x,view.end.y)])
	for clipped in Geometry2D.intersect_polygons(diamond.slice(0,4),corners):
		clipped.append(clipped[0])
		draw_polyline(clipped,Color("aad0ff88"),1)
	for chest in court.waves.chests:
		if not chest.opened and discovered(chest.position):
			marker(point(chest.position),0,chest.tint)
	for soldier in court.waves.soldiers:
		if soldier.state==soldier.State.STATUE:
			marker(point(soldier.position),1 if soldier.kind==0 else soldier.kind+2)
	if court.waves.orb:
		marker(point(court.waves.orb.position),5)
	marker(point(court.house.machine),6)
	for shrine in court.patrons.shrines:
		preload("res://patron_book.gd").seal(self,point(shrine[0]),shrine[1],8)
	marker(point(hud.player.position),2)
	var font:=ThemeDB.fallback_font
	draw_rect(Rect2(99,-64,378,52),Color("100e1d"))
	draw_line(Vector2(113,-12),Vector2(463,-12),GOLD,1)
	draw_string(font,Vector2(0,-29),"STAGE %d    /    %s"%[stage,court.fight_names[stage].to_upper()],HORIZONTAL_ALIGNMENT_CENTER,576,18,GOLD)
	var names:=["Chest","Soldier","You","Swarm","Magnet","Dark orb","Slots"]
	for i in names.size():
		var pos:=Vector2(56+132*(i%4)+66*int(i/4),311+20*int(i/4))
		marker(pos,i)
		draw_string(font,pos+Vector2(13,5),names[i],HORIZONTAL_ALIGNMENT_LEFT,-1,13)
	draw_string(font,Vector2(0,352),"Colored seals mark patron shrines   ·   Release "+KeyboardOnly.hint("Tab","View")+" to hide map",HORIZONTAL_ALIGNMENT_CENTER,576,12,GOLD)

func _chamber() -> void:
	var d=court.descent
	var l=d.layout
	var scale_px:float=minf(size.x*0.77,size.y*1.38)/((l.extent.x+l.extent.y+1)*96.0)
	var r:=48*scale_px
	var dx:=Vector2(r,0)
	var dy:=Vector2(0,r/2)
	draw_rect(Rect2(Vector2.ZERO,size),Color("030617ad"))
	for q:Vector2i in l.tiles:
		var pt:Vector2=size/2+l.world(q)*scale_px
		var color:=Color("566880dd") if l.ground.has(q) else Color("141627")
		draw_colored_polygon([pt-dx,pt-dy,pt+dx,pt+dy],color)
		if l.props.has(q):draw_circle(pt,2,Color("a6b9c9"))
	for mob in court.waves.mobs:
		draw_circle(size/2+mob.position*scale_px,3,Color("ff7774"))
	for obj in d.objects:draw_circle(size/2+obj*scale_px,5,GOLD)
	if not d.finished and not d.fighting and d.room not in [d.R.MIMIC,d.R.SILENCE]:draw_circle(size/2+d.station*scale_px,5,GOLD)
	for j in d.gates.size():
		var at:Vector2=size/2+l.gates[j]*scale_px
		var id:int=d.gates[j]
		var hue:Color=d.R.hue(id)
		draw_circle(at,8,Color("080a15"))
		draw_circle(at,6,hue,false,2)
		var text:String=d.R.NAMES[id]
		var pos:=at-Vector2(78,13)
		draw_string_outline(ThemeDB.fallback_font,pos,text,HORIZONTAL_ALIGNMENT_CENTER,156,14,5,Color.BLACK)
		draw_string(ThemeDB.fallback_font,pos,text,HORIZONTAL_ALIGNMENT_CENTER,156,14,hue)
	var here:Vector2=size/2+hud.player.position*scale_px
	draw_circle(here,7,Color.BLACK)
	draw_circle(here,5,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(0,size.y-22),"White   You       •       Red   Enemies       •       Rings   Gates",HORIZONTAL_ALIGNMENT_CENTER,int(size.x),14,GOLD)
