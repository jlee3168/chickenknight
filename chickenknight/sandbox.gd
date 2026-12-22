extends Node2D
const Units:=preload("res://combat_units.gd")

const Duelist:=preload("res://sandbox_side.gd")
const Court:=preload("res://courtyard.gd")
const Falcon:=preload("res://falcon.gd")
const PALETTE:=[Color("ffcf75"),Color("8ce2e3")]
const WINE:=Color("381a2d")
const INK:=Color("200f20")
const CREAM:=Color("fff0d5")
const GOLD:=Color("dda155")
const TIME_LIMIT:=180.0
const SPEEDS:=[1,2,4]
var selected:=[Court.Room.AVIAN,Court.Room.ARENA]
var sides:Array[Duelist]=[]
var quick:=false
var speed:=0
var stopped:=false
var elapsed:=0.0
var result:=""
var preview_time:=0.0
var font:=preload("res://votive_ui.gd").font(true)
var portraits:={}
var falcons:=[]
var buttons:=[]
var arena:PackedScene
@onready var ui:Control=$Overlay/UI
@onready var camera:Camera2D=$Camera2D

func _ready() -> void:
	arena=load("res://courtyard.tscn")
	ui.draw.connect(_paint)
	ui.resized.connect(_layout)
	for i in range(1,Court.FOE_KEYS.size()):
		portraits[i]=load("res://guide_media/"+Court.FOE_KEYS[i]+".res")
	for i in 2:
		var bird:=Falcon.new()
		ui.add_child(bird)
		bird.scale=Vector2.ONE*0.68
		falcons.append(bird)
	_layout()

func title(id:int) -> String:
	return Court.PRACTICE[id] if id in Court.PRACTICE else Court.STAGES[id]

func _button(text:String,x:int,y:int,w:int,action:Callable,tint:=GOLD,active:=false,h:=31) -> void:
	var b:=Button.new()
	b.text=text
	b.focus_mode=Control.FOCUS_NONE
	b.position=Vector2(x,y)+((ui.size-Vector2(768,432))/2).round()
	b.size=Vector2(w,h)
	var style:=StyleBoxFlat.new()
	style.bg_color=tint if active else Color("2a1526")
	style.border_color=tint if active else Color(tint,0.42)
	style.set_border_width_all(1)
	var hover:=style.duplicate() as StyleBoxFlat
	hover.bg_color=CREAM if active else Color("533045")
	hover.border_color=CREAM
	b.add_theme_stylebox_override("normal",style)
	b.add_theme_stylebox_override("hover",hover)
	b.add_theme_stylebox_override("pressed",hover)
	b.add_theme_color_override("font_color",INK if active else tint)
	b.add_theme_color_override("font_hover_color",INK if active else CREAM)
	b.add_theme_color_override("font_pressed_color",INK if active else CREAM)
	b.add_theme_font_override("font",font)
	b.add_theme_font_size_override("font_size",19 if h>34 else 15)
	b.pressed.connect(action)
	ui.add_child(b)
	buttons.append(b)

func _layout() -> void:
	for b in buttons:
		b.hide()
		b.queue_free()
	buttons.clear()
	for f in falcons:
		f.hide()
		f.set_process(false)
	if sides.is_empty():
		_button("Esc  Menu",18,15,90,leave)
		for i in 2:
			var x:=float(197+374*i)
			falcons[i].position=Vector2(x,190)+((ui.size-Vector2(768,432))/2).round()
			falcons[i].visible=selected[i]==Court.Room.PEREGRINE
			falcons[i].set_process(falcons[i].visible)
			for k in 6:
				_button(title(k+1),int(x)-162+(k%2)*165,242+int(k/2)*36,159,choose.bind(i,k+1),PALETTE[i],selected[i]==k+1)
		_button("[T] Gauntlet · 1000 HP" if quick else "[T] Standard · 8000 HP",168,371,205,_toggle_rules,CREAM,false,39)
		_button("Enter   Start fight",394,371,205,start,GOLD,true,39)
	else:
		_button("‹  Bosses",78,387,110,select_bosses)
		_button("Rematch  [R]",195,387,142,start)
		if result=="":
			_button("Resume" if stopped else "Pause",344,387,102,pause_match)
			_button("[T]  ×%d"%SPEEDS[speed],453,387,106,cycle_speed)
		else:
			_button("[T] Switch sides",344,387,215,_swap,GOLD,true)
		_button("Main menu",566,387,124,leave)
	ui.queue_redraw()

func _toggle_rules() -> void:
	quick=not quick
	_layout()

func choose(i:int,id:int) -> void:
	selected[i]=id
	_layout()

func select_bosses() -> void:
	for s in sides:s.dispose()
	sides.clear()
	_layout()

func start() -> void:
	for s in sides:s.dispose()
	sides.clear()
	result=""
	stopped=false
	elapsed=0
	for i in 2:
		var s:=Duelist.new()
		s.spawn(self,arena,selected[i],i,quick)
		sides.append(s)
	_frame_fight(1.0)
	_layout()

func leave() -> void:
	get_tree().change_scene_to_file("res://courtyard.tscn")

func pause_match() -> void:
	if sides.is_empty() or result!="":return
	stopped=not stopped
	_layout()

func _swap() -> void:
	selected.reverse()
	start()

func cycle_speed() -> void:
	speed=(speed+1)%SPEEDS.size()
	_layout()

func _input(event:InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:return
	match event.keycode:
		KEY_ESCAPE:
			if sides.is_empty():
				get_viewport().set_input_as_handled()
				leave()
				return
			select_bosses()
		KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:
			if sides.is_empty():
				var team:=0 if event.keycode in [KEY_LEFT,KEY_RIGHT] else 1
				choose(team,1+posmod(selected[team]-1+(1 if event.keycode in [KEY_RIGHT,KEY_DOWN] else -1),6))
		KEY_T:
			if sides.is_empty():_toggle_rules()
			elif result=="":cycle_speed()
			else:_swap()
		KEY_SPACE:pause_match()
		KEY_R:
			if not sides.is_empty():start()
		KEY_ENTER,KEY_KP_ENTER:
			if sides.is_empty():start()
		_:return
	get_viewport().set_input_as_handled()

func _physics_process(delta:float) -> void:
	if sides.is_empty():
		preview_time+=delta
		ui.queue_redraw()
		return
	if stopped or result!="":return
	for i in SPEEDS[speed]:
		tick(delta)
		if result!="":break
	_frame_fight(0.22)
	ui.queue_redraw()

func tick(dt:float) -> void:
	elapsed+=dt
	var a:=sides[0]
	var b:=sides[1]
	var freeze_a:=a.cinematic()
	var freeze_b:=b.cinematic()
	# Snapshot both targets before either attack. Resolve simultaneous hits
	# together, including draws, regardless of which slot acts first.
	a.aim_at(b)
	b.aim_at(a)
	var dealt_a:=a.step(dt) if not freeze_b or freeze_a else 0.0
	var dealt_b:=b.step(dt) if not freeze_a or freeze_b else 0.0
	if freeze_a and not freeze_b:b.boss.position=a.target.position
	if freeze_b and not freeze_a:a.boss.position=b.target.position
	a.receive(dealt_b)
	b.receive(dealt_a)
	if a.boss.health<=0 or b.boss.health<=0 or elapsed>=TIME_LIMIT:
		var diff:float=a.boss.health-b.boss.health
		if is_zero_approx(diff):result="Draw"
		else:
			var winner:=0 if diff>0 else 1
			result=title(selected[winner])+" wins"
			if selected[0]==selected[1]:result=("Gold" if winner==0 else "Blue")+" wins"
		for s in sides:
			if s.boss.health<=0:s.boss.hide()
		_layout()

func _frame_fight(weight:float) -> void:
	var a:Vector2=sides[0].boss.position
	var b:Vector2=sides[1].boss.position
	# Leave headroom for the raised axe and the three-way split.
	var top:=minf(a.y,b.y)-154
	for s in sides:
		if s.owl and s.boss.phase==s.boss.Phase.ASCEND:
			var height:=lerpf(154,410*s.boss.scale.y,s.boss.transition_focus())
			top=minf(top,s.boss.position.y-height)
	var bottom:=maxf(a.y,b.y)+50
	var fit:=minf(1.14,minf((ui.size.x-66)/(absf(a.x-b.x)+235),(ui.size.y-105)/(bottom-top)))
	var center:=Vector2((a.x+b.x)/2,(top+bottom)/2)
	camera.zoom=camera.zoom.lerp(Vector2.ONE*fit,weight if fit>=camera.zoom.x else 1.0)
	camera.position=camera.position.lerp(center,1.0 if camera.position.distance_to(center)>100 else weight)
	camera.force_update_scroll()

func _label(text:String,x:float,y:float,size:int,color:=CREAM) -> void:
	var at:=Vector2(x-font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2,y).round()
	ui.draw_string_outline(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,INK)
	ui.draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _diamond(x:float,y:float,r:float,color:Color) -> void:
	var p:=Vector2(x,y)
	ui.draw_colored_polygon(PackedVector2Array([p+Vector2.LEFT*r,p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r]),color)

func _paint() -> void:
	var base:=((ui.size-Vector2(768,432))/2).round()
	if sides.is_empty():
		ui.draw_rect(Rect2(Vector2.ZERO,ui.size),WINE)
		ui.draw_set_transform(base)
		_label("Boss Sandbox",384,45,34,PALETTE[0])
		_label("← →  Left boss    ·    ↑ ↓  Right boss    ·    3-minute duel",384,70,16)
		_label("VS",384,160,26,GOLD)
		for i in 2:
			var x:=197+374*i
			var id:int=selected[i]
			var color:Color=PALETTE[i]
			ui.draw_circle(Vector2(x,141),67,Color("281323"))
			ui.draw_arc(Vector2(x,141),67,0,TAU,80,Color(color,0.4),1)
			for dx in [-1,1]:
				ui.draw_line(Vector2(x+dx*68,141),Vector2(x+dx*135,141),Color(color,0.5),1)
				_diamond(x+dx*135,141,4,color)
			if portraits.has(id):
				var sheet:Texture2D=portraits[id]
				var f:=int(preview_time*10)%maxi(1,int(sheet.resource_name))
				var crop:=Rect2(f%8*376,int(f/8)*184,376,184)
				ui.draw_texture_rect_region(sheet,Rect2(x-141,72,282,138),crop)
			_label(title(id),x,230,20,color)
	else:
		for i in 2:
			if sides[i].boss.health<=0:continue
			var feet:Vector2=get_canvas_transform()*sides[i].boss.position
			ui.draw_set_transform(feet,0,Vector2(1,0.5))
			ui.draw_arc(Vector2.ZERO,22,0.16,PI-0.16,16,INK,5)
			ui.draw_arc(Vector2.ZERO,22,0.16,PI-0.16,16,PALETTE[i],3)
			ui.draw_set_transform(Vector2.ZERO)
			_diamond(feet.x,feet.y+11,5,INK)
			_diamond(feet.x,feet.y+11,3,PALETTE[i])
		ui.draw_set_transform(base)
		for i in 2:
			var x:=25+i*400
			var hp:float=sides[i].boss.health
			var full:float=sides[i].court.boss_hp
			_label(title(selected[i])+"    "+str(ceili(hp*Units.SCALE))+" / "+str(int(full*Units.SCALE)),x+159,29,19,PALETTE[i])
			ui.draw_rect(Rect2(x-2,36,322,12),INK)
			var width:=roundf(318*hp/full)
			ui.draw_rect(Rect2(x+(318-width)*i,38,width,8),PALETTE[i])
		var left:=maxi(0,ceili(TIME_LIMIT-elapsed))
		_label("%d:%02d"%[int(left/60),left%60],384,43,19)
		if result!="" or stopped:
			var banner_y:=60 if result!="" else 181
			ui.draw_rect(Rect2(-base.x,banner_y,ui.size.x,54),Color("180e20dc"))
			_label(result if result!="" else "Paused",384,banner_y+37,29,PALETTE[0])
	ui.draw_set_transform(Vector2.ZERO)
