extends RefCounted
# The same 768 x 432 altar layout is used for priest, wave and developer choices.
const GOLD:=Color("f7cf66")
const GAIN:=Color("8af4aa")
const PALE:=Color("fff4cc")
const IVORY:=Color("fffdf1")
const BRONZE:=Color("a88a4b")
const ASH:=Color("bfbfae")
const DARK:=Color("10110f")
const LINE:=Color("686550")
static var serif:FontVariation
const BODY=preload("res://fonts/AlegreyaSans-Bold.ttf")

static func font(head:=false) -> Font:
	if not head:return BODY
	if not serif:
		serif=FontVariation.new()
		serif.base_font=preload("res://fonts/Grenze.ttf")
		serif.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):650}
	return serif

static func label(c:Control,at:Vector2,msg:String,w:int,px:int,ink:Color,center:=false,head:=false) -> void:
	var f:=font(head)
	while px>10 and f.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	c.draw_string(f,at,msg,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,w,px,ink)

static func paragraph(c:Control,at:Vector2,msg:String,w:int,px:=14,ink:=ASH,center:=false,lines:=2) -> void:
	c.draw_multiline_string(ThemeDB.fallback_font,at,msg,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,w,px,lines,ink,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND)

static func gem(c:Control,pt:Vector2,r:float,col:Color) -> void:
	if r<=0 or col.a<=0:return
	if r<1.5:
		c.draw_rect(Rect2(pt-Vector2.ONE*r,Vector2.ONE*2*r),col)
		return
	c.draw_colored_polygon([pt+Vector2.UP*r,pt+Vector2.RIGHT*r,pt+Vector2.DOWN*r,pt+Vector2.LEFT*r],col)

static func rule(c:Control,x:int,y:int,w:int) -> void:
	c.draw_line(Vector2(x,y),Vector2(x+w,y),BRONZE,1)
	for k in [x,x+w]:
		gem(c,Vector2(k,y),4,GOLD)
		gem(c,Vector2(k,y),2,DARK)

static func page(c:Control,title:String,subtitle:String,foot:String) -> void:
	c.draw_rect(Rect2(Vector2.ZERO,c.size),Color("08070de6"))
	c.draw_set_transform((c.size/2).round()-Vector2(384,216))
	c.draw_rect(Rect2(13,8,742,415),Color("080907"))
	c.draw_rect(Rect2(15,9,738,412),LINE,false,1)
	c.draw_colored_polygon([Vector2(5,5),Vector2(763,5),Vector2(745,49),Vector2(23,49)],Color("35382e"))
	for i in 64:
		c.draw_rect(Rect2(22+(i*157)%721,7+(i*131)%40,2,1),Color("f3d18221"))
	for side in [-1,1]:
		var x:int=384+side*230
		rule(c,x-92,27,184)
		gem(c,Vector2(x,27),10,BRONZE)
		gem(c,Vector2(x,27),8,DARK)
		gem(c,Vector2(x,27),4,GOLD)
	c.draw_line(Vector2(19,46),Vector2(749,46),Color("827649"),2)
	rule(c,11,50,746)
	label(c,Vector2(249,36),title,270,26,IVORY,true,true)
	label(c,Vector2(24,71),subtitle,720,16,Color("e4d6ad"),true,true)
	rule(c,31,392,706)
	label(c,Vector2(25,412),foot,718,13,PALE,true)

static func meter(c:Control, x: int, y: int, w: int, h: int, value: float, fill: Color, shine: Color) -> void:
	var rect := Rect2(x, y, w, h)
	c.draw_rect(rect.grow(3), Color("0b0911"))
	c.draw_rect(rect.grow(2), Color("98744d"))
	c.draw_rect(rect.grow(1), Color("211823"))
	var width := roundi(w * clampf(value / 100, 0, 1))
	c.draw_rect(Rect2(x, y, width, h), fill.darkened(0.38))
	c.draw_rect(Rect2(x, y, width, h - 2), fill)
	c.draw_rect(Rect2(x, y, width, 1), shine)
	for end in [x - 3, x + w + 2]:
		for offset in range(-4, 5):
			var radius := 4 - absi(offset)
			var point := Vector2(end - radius, y + floori(h / 2.0) + offset)
			c.draw_rect(Rect2(point, Vector2(radius * 2 + 1, 1)), Color("bb945e"))
		c.draw_rect(Rect2(end - 1, y + floori(h / 2.0) - 1, 3, 3), Color("493139"))

static func panel(c:Control,box:Rect2,accent:Color) -> void:
	c.draw_rect(box,DARK.lerp(accent,0.05))
	c.draw_rect(box,LINE,false,1)
	c.draw_rect(box.grow(-4),Color("39382b"),false,1)
	for x in [box.position.x+4,box.end.x-4]:
		for y in [box.position.y+4,box.end.y-4]:gem(c,Vector2(x,y),4,accent)

static func shrine(c:Control,col:Color) -> void:
	panel(c,Rect2(25,83,183,298),GOLD)
	var center:=Vector2(116,172)
	for j in 11:c.draw_circle(center,75-j*5,Color(col,0.032))
	for j in 32:
		var dir:=Vector2.from_angle(j*TAU/32)
		c.draw_line(center+dir*45,center+dir*(72 if j%2==0 else 60),Color(col,0.4),1)
	for r in [54,76]:
		c.draw_arc(center,r,0,TAU,64,Color(col,0.55),1)
	for side in [-1,1]:
		var x:int=116+side*74
		c.draw_line(Vector2(x,171),Vector2(x,244),BRONZE,1)
		gem(c,Vector2(x,245),4,GOLD)
	rule(c,47,279,139)

const REROLL_BOX:=Rect2(501,396,240,22)

static func reroll_input(event:InputEvent,canvas:Control) -> bool:
	if event is InputEventKey:return event.pressed and not event.echo and event.keycode==KEY_R
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var point:Vector2=event.position-(canvas.size/2).round()+Vector2(384,216)
		return REROLL_BOX.has_point(point)
	return false

static func reward_footer(c:Control,house,hint:String,skip:=false) -> void:
	label(c,Vector2(26,412),hint,278 if skip else 465,14,PALE,true,true)
	var ready:bool=house.reroll_balance()>=house.REROLL_COST
	c.draw_rect(REROLL_BOX,Color("362f1c") if ready else DARK)
	c.draw_rect(REROLL_BOX,BRONZE if ready else LINE,false,1)
	label(c,Vector2(505,412),KeyboardOnly.hint("[R]","[X]")+"  Reroll   %d %s    ·    Have %d"%[house.REROLL_COST,house.reroll_currency(),house.reroll_balance()],232,13,GOLD if ready else ASH,true)


# Keep the frame still while each card, seal and keycap arrive together.
class ChoiceEntrance:
	var page:Control
	var total:=0
	var cards:Array[Control]=[]

	func _init(parent:Control,paint:Callable) -> void:
		page=parent
		for j in 3:
			var card:=Control.new()
			card.mouse_filter=Control.MOUSE_FILTER_IGNORE
			page.add_child(card)
			card.draw.connect(paint.bind(card,j))
			cards.append(card)

	func update(age:float,count:int,fade_page:=true) -> void:
		total=count
		page.self_modulate.a=smoothstep(0.0,0.14,age) if fade_page else 1.0
		var origin:=(page.size/2).round()-Vector2(384,216)
		for j in cards.size():
			var card:=cards[j]
			var t:=clampf((age-j*0.045)/0.21,0,1)
			card.visible=j<count and t>0
			if not card.visible:continue
			card.position=origin+Vector2(roundf(16*pow(1-t,3)),0)
			card.modulate.a=smoothstep(0.0,0.85,t)
			card.queue_redraw()

	func clicked_row(event:InputEvent) -> int:
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			for j in cards.size():
				var card:=cards[j]
				if not card.visible or card.modulate.a<=0.1:continue
				var point:Vector2=card.get_global_transform_with_canvas().affine_inverse()*event.position
				if row_box(j,total).has_point(point):return j
		return -1

	static func row_box(j:int,count:int) -> Rect2:
		return Rect2(219,84+j*102+(3-count)*51,523,94)

static func row(c:Control,j:int,count:int,focus:bool,accent:Color,title:String,tag:String,desc:String,note:String,tag_color:=Color.TRANSPARENT,new_bonus:=false) -> Vector2:
	var box:=ChoiceEntrance.row_box(j,count)
	var y:=int(box.position.y)
	var trim:=GOLD if focus else LINE
	var bg:=Color("47432a") if focus else Color("1a1b17")
	if new_bonus:
		bg=Color("234930") if focus else Color("132d20")
		if not focus:trim=GAIN.darkened(0.25)
	var shape:=PackedVector2Array([Vector2(221,y+47),Vector2(267,y),Vector2(685,y),Vector2(694,y+9),Vector2(694,y+86),Vector2(686,y+94),Vector2(267,y+94),Vector2(221,y+47)])
	c.draw_colored_polygon(shape,bg)
	c.draw_colored_polygon([Vector2(516,y+2),Vector2(681,y+2),Vector2(692,y+12),Vector2(692,y+83),Vector2(683,y+92),Vector2(474,y+92)],Color("fffacd09"))
	c.draw_polyline(shape,trim,2)
	c.draw_line(Vector2(271,y+3),Vector2(422,y+3),PALE if focus else Color("34372d"),2)
	var pt:=Vector2(266,y+47)
	gem(c,pt,40,trim)
	gem(c,pt,38,DARK)
	gem(c,pt,34,accent)
	gem(c,pt,32,DARK.lerp(accent,0.22))
	label(c,Vector2(313,y+24),title,244,18,IVORY)
	label(c,Vector2(558,y+23),tag,129,13,accent if tag_color.a==0 else tag_color,true)
	paragraph(c,Vector2(313,y+45),desc,370,13,Color("e1e1d8"))
	label(c,Vector2(313,y+83),note,367,14,GAIN if new_bonus else GOLD if focus else Color("d3ad71"),false,true)
	var key:=Rect2(698,y+21,42,52)
	c.draw_rect(key,bg)
	c.draw_rect(key,trim,false,2)
	label(c,Vector2(699,y+55),KeyboardOnly.hint(str(j+1),"A" if focus else ""),40,23,GOLD if focus else PALE,true,true)
	return pt

static func style_button(b:Button,px:=14,head:=false) -> void:
	b.add_theme_font_override("font",font(head))
	b.add_theme_font_size_override("font_size",px)
	b.add_theme_color_override("font_color",PALE)
	b.add_theme_color_override("font_focus_color",IVORY)
	b.add_theme_color_override("font_hover_color",IVORY)
	b.add_theme_color_override("font_pressed_color",GOLD)
	for state in ["normal","hover","focus","pressed","hover_pressed"]:
		var box:=StyleBoxFlat.new()
		box.bg_color=Color("151815ec") if state=="normal" else Color("474128") if state=="focus" else Color("302e20")
		box.border_color=LINE if state=="normal" else GOLD if state=="focus" else BRONZE
		box.set_border_width_all(1)
		box.border_width_left=4 if state=="focus" else 1
		box.set_content_margin_all(2)
		b.add_theme_stylebox_override(state,box)

# Draw over the finished choice without adding focusable controls.
static func illuminate(c:Control,pt:Vector2,j:int,age:float,ink:Color,selected:bool) -> void:
	var t:=age-0.105*j
	if t<0:return
	var y:=pt.y-47
	var shine:=clampf(t/0.65,0,1)
	if shine<1:
		var x:=lerpf(306,682,shine)
		var fade:=sin(shine*PI)
		for k in 5:
			var top:=clampf(x+24-k*10,269,681)
			var bottom:=clampf(x-17-k*10,269,681)
			c.draw_line(Vector2(top,y+3),Vector2(bottom,y+91),Color(ink,fade*0.12*(5-k)/5),10)
		if fade>0.05:gem(c,Vector2(x,y+2),5*fade,PALE)
		gem(c,pt,32,Color(ink,0.2*fade))
	if not selected:return
	var phase:=fposmod(t*0.56,1)
	var corners:=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
	for side in 2:
		var step:=phase*4+side*2
		var idx:=int(step)%4
		var spark:Vector2=pt+corners[idx].lerp(corners[(idx+1)%4],fmod(step,1))*40
		c.draw_circle(spark,7,Color(GOLD,0.17))
		gem(c,spark,3,PALE)
		c.draw_line(spark-Vector2(0,6),spark+Vector2(0,6),PALE,1)
	var length:=65+sin(t*3)*14
	for h in [y+1,y+93]:
		var x:=276+phase*(399-length)
		c.draw_line(Vector2(x,h),Vector2(x+length,h),Color(PALE,sin(phase*PI)*0.92),2)
