extends Control

const UI:=preload("res://votive_ui.gd")
const Items:=preload("res://blessings.gd")
const Sets:=Items.Sets
const Book:=Sets.Book
var player
var sandbox:bool
var pending:Array[Vector2i]=[]
var age:=0.0

func _init(p,practice:bool) -> void:
	name="SetBanner"
	player=p
	sandbox=practice
	p.set_activated.connect(_enqueue)
	p.set_lost.connect(_enqueue.bind(true))
	p.inventory_reset.connect(_reset)

func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_reset()

func _reset() -> void:
	pending.clear()
	age=0
	hide()
	set_process(false)

func _enqueue(group:int,pieces:int,lost:=false) -> void:
	# Negative tiers are losses. Cancel reversed trades still waiting in the queue.
	var entry:=Vector2i(group,-pieces if lost else pieces)
	var opposite:=pending.find(Vector2i(group,-entry.y))
	if opposite>=0:
		pending.remove_at(opposite)
		if opposite==0:
			age=0
			hide()
	if not pending.has(entry):pending.append(entry)
	set_process(true)

func _process(delta:float) -> void:
	# Rewards can be chained, and priest teleports temporarily hide the HUD.
	if get_tree().paused or not get_parent().is_visible_in_tree():return
	var top:=67
	if not sandbox:
		var hud=get_parent().get_parent()
		var w=hud.court.waves
		if hud.cinematic or hud.grab_bars or hud.get_node("Rewards").visible or not player.evolutions.notices.is_empty() or (w.active and w.pickups.notice>=0):
			hide()
			return
		if hud.boss.dev_mode:top=132
		elif w.active and w.events.id>=0:top=94
	else:top=18
	# Batch prizes may have replaced a piece again before closing the menu.
	while not pending.is_empty():
		var current:=pending[0]
		var active:bool=player.sets.counts[current.x]>=absi(current.y)
		if active==(current.y>0):break
		pending.pop_front()
		age=0
	if pending.is_empty():
		_reset()
		return
	var duration:=2.15 if pending[0].y<0 else 3.45 if pending[0].y in [5,Sets.maximum(pending[0].x)] else 2.5
	age+=delta
	if age>=duration:
		pending.pop_front()
		age=0
		hide()
		if pending.is_empty():set_process(false)
		return
	position.y=top
	modulate.a=smoothstep(0,0.16,age)*(1-smoothstep(duration-0.36,duration,age))
	show()
	queue_redraw()

func _draw() -> void:
	if pending.is_empty():return
	var group:=pending[0].x
	var pieces:=pending[0].y
	if pieces<0:
		_draw_loss(group,-pieces)
		return
	var complete:=pieces==Sets.maximum(group)
	var full:=pieces==5 or complete
	var ink:=Sets.tint(group)
	var light:=ink.lightened(0.36)
	var enter:=smoothstep(0,0.24,age)
	var flash:=1-smoothstep(0.18,0.68,age)
	var rise:=roundf(12*(1-enter))
	var half:=155 if full else 148
	var h:=38 if full else 35
	draw_set_transform(Vector2(roundf(size.x/2),h-rise))
	# Stepped ends, illuminated rails and a crest that flares on arrival.
	var plate:=Color("0b0a13").lerp(ink,0.11+0.16*flash)
	draw_rect(Rect2(-half+5,-h,2*half-10,2*h),plate)
	draw_rect(Rect2(-half,-h+5,2*half,2*h-10),plate)
	for side in [-1,1]:
		var y:int=side*h
		var span:=roundf((half-5)*enter)
		draw_line(Vector2(-span,y),Vector2(span,y),ink.lerp(Color.WHITE,flash),2)
		if full:
			draw_line(Vector2(-span,y-3*side),Vector2(span,y-3*side),Color(UI.GOLD,0.65),1)
			var sweep:=smoothstep(0.24,1.15,age)
			if sweep>0 and sweep<1:
				UI.gem(self,Vector2(lerpf(-span,span,sweep),y),5*sin(PI*sweep),UI.PALE)
		for end in [-1,1]:
			UI.gem(self,Vector2(end*span,y),3,light)
	var seal:=Vector2(-half+h,0)
	var radius:=h-5
	if full:
		# Two ripples and a fan of sparks for the crest and the final tier.
		for j in 2:
			var t:=clampf((age-0.15*j)/0.72,0,1)
			if t<=0 or t>=1:continue
			var r:=22+40*t
			var gap:=acos(minf(1,34/r))
			draw_arc(seal,r,gap,TAU-gap,40,Color(light,1-t),2)
		for j in 24:
			var t:=clampf((age-0.04*(j%5))/0.86,0,1)
			if t<=0 or t>=1:continue
			var dir:=Vector2.from_angle(TAU*j/24)
			var pt:=seal+dir*(25+(24+j%4*6)*sqrt(t))+Vector2.DOWN*12*t*t
			if pt.x>seal.x+34:continue
			UI.gem(self,pt.round(),3*(1-t),light if j%2 else UI.GOLD)
		for j in 12:
			var v:=Vector2.from_angle(j*TAU/12+age*0.6)
			draw_line(seal+v*26,seal+v*(33+5*flash),Color(ink,0.75),2)
	UI.gem(self,seal,radius,UI.GOLD if full else ink)
	UI.gem(self,seal,radius-2,Color("151221"))
	var side:=roundf((54 if full else 43)*(1+flash*0.18))
	var portrait:=Book.symbol(group) if group<Book.NAMES.size() else Items.icon(81)
	draw_texture_rect(portrait,Rect2((seal-Vector2.ONE*side/2).round(),Vector2.ONE*side),false)
	var x:=-half+2*h
	var width:=half-x-8
	var title:String=Sets.NAMES[group]
	UI.label(self,Vector2(x,-h+21),title,width-72,19 if full else 17,light,false,true)
	UI.label(self,Vector2(half-80,-h+20),"FULL SET" if complete else "CREST" if pieces==5 else "%d PIECES"%pieces,72,12,UI.GOLD if full else light,true)
	var limit:=Items.visible_limit(group,player.evolutions,pieces)
	for j in limit:
		var lit:=j<pieces and age>0.05*j
		var start:=x+floori(width*j/float(limit))
		var stop:=x+floori(width*(j+1)/float(limit))-3
		draw_rect(Rect2(start,-h+26,stop-start,2),ink.lerp(Color.WHITE,flash) if lit else UI.LINE)
	UI.paragraph(self,Vector2(x,-h+43),Sets.effect(group,pieces),width,12,UI.IVORY,false,2)

func _draw_loss(group:int,pieces:int) -> void:
	var red:=Color("ff6369")
	var pulse:=1-smoothstep(0.12,0.48,age)
	var fall:=smoothstep(1.78,2.15,age)
	draw_set_transform(Vector2(roundf(size.x/2),roundf(27-7*pulse+9*fall)))
	var plate:=Color("240c14").lerp(red,0.16*pulse)
	draw_rect(Rect2(-126,-27,252,54),plate)
	draw_rect(Rect2(-130,-23,260,46),plate)
	for side in [-1,1]:
		var span:=roundf(126*(1-fall))
		draw_line(Vector2(-span,side*27),Vector2(span,side*27),red,1)
		UI.gem(self,Vector2(span,side*27),2,red)
		UI.gem(self,Vector2(-span,side*27),2,red)
	var seal:=Vector2(-105,0)
	UI.gem(self,seal,22,red)
	UI.gem(self,seal,20,UI.DARK)
	var portrait:=Book.symbol(group) if group<Book.NAMES.size() else Items.icon(81)
	draw_texture_rect(portrait,Rect2(seal-Vector2(16,16),Vector2(32,32)),false,Color("ff9898"))
	var cut:=Vector2(14,-14)
	var tip:=seal-cut+2*cut*smoothstep(0.08,0.30,age)
	draw_line(seal-cut,tip,UI.DARK,5)
	draw_line(seal-cut,tip,red.lerp(Color.WHITE,pulse),2)
	UI.label(self,Vector2(-78,-10),Sets.NAMES[group],118,15,Color("ffb5af"),false,true)
	UI.label(self,Vector2(40,-10),"LOST  %d-PC"%pieces,82,12,red,true)
	UI.paragraph(self,Vector2(-78,6),Sets.effect(group,pieces),200,11,UI.IVORY,false,2)
