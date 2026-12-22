extends Control
const UI:=preload("res://votive_ui.gd")
const Motion:=preload("res://roulette_motion.gd")
const TRACK:=Rect2(-160,-50,213,19)
const INKS:=[Color("cf3047"),Color("171725"),Color("078957")]
const SCALE:=Vector2(1,0.5)
const TILT:=-PI/4
const TOP:=Vector2(0,-23)
const HUB:=Vector2(-65,0)
const R:=46.0
const WOOD:=Color("522331")
const GOLD:=Color("e8b85f")
const DARK:=Color("170f1c")
const FELT:=Color("0b644f")
const RED:=-2
const BLACK:=-1
const CAT:=[
	"...dd...........dd...",
	"..dkkd.........dkkd..",
	"..dkpkdddddddddkpkd..",
	"..dkppkbbtktbbkppkd..",
	"..dkppkkbtktbkkppkd..",
	".dkkkbbkkkwkkkbbkkkd.",
	".dkkkkkkkwwwkkkkkkkd.",
	"dkkkddddkwwwkddddkkkd",
	"dkbdhhddwwwwwdhhddbkd",
	"dkkdgdddwwwwwdgdddkkd",
	"dkksgggswwwwwsgggskkd",
	"dkpppswwwwpwwwwspppkd",
	"dksswwwwwwdwwwwwwsskd",
	".dkswwwwddwddwwwwskd.",
	".dkkswwwwwwwwwwwskkd.",
	"dkksswwwwwwwwwwwsskkd",
	".dkkkswswwwwwswskkkd.",
	"dkkbksswwwwwwwsskbkkd",
	".dkktkswswwwswsktkkd.",
	".dkbkkskswwwskskkbkd.",
	"dkkkkkkksswsskkkkkkkd",
	".dkkbkkkkswskkkkbkkd.",
	"..ddddddddddddddddd.."
]
const FUR:={"d":Color("090912"),"k":Color("21202a"),"t":Color("684335"),"b":Color("432c28"),"p":Color("d8897d"),"g":Color("edb744"),"w":Color("fff8e6"),"s":Color("bcbac0"),"h":Color.WHITE}
const PAW:=["..ddd..",".dkkkd.","dkswwsd","dswwwwd","dwwwwwd",".dswsd.","..ddd.."]
const TAIL:=["..ddd..",".dkkkd.","dkkkkkd","dkkkkkd",".dkkkd.","..ddd.."]
var house
var stake:=1
var dragging:=false
var typing:=false
var bet:=RED
var net:=0
var landed:=-1
var wager:=0
var motion:=Motion.new()
var rng:=RandomNumberGenerator.new()
var focus:=0.0
var closing:=false
var origin:=Vector2.ZERO
var clock:=0.0
var was_spinning:=false
var wheel_zoom:=0.0

static func project(point:Vector2) -> Vector2:
	return point.rotated(TILT)*SCALE

static func local_point(offset:Vector2) -> Vector2:
	return (offset/SCALE).rotated(-TILT)

# The collision and interaction boundary follows the rounded rail.
static func clearance(offset:Vector2) -> Vector2:
	var local:=local_point(offset)
	return local-local.clamp(Vector2(-86,-17),Vector2(86,17))

static func outside(offset:Vector2,padding:float) -> Vector2:
	var delta:=clearance(offset)
	var limit:=37+padding
	if delta.length()>=limit:return offset
	var normal:=delta.normalized() if delta!=Vector2.ZERO else Vector2.DOWN
	return offset+project(normal*(limit-delta.length()))

func _ready() -> void:
	add_to_group("cursor_menu")
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()

func table_at()->Vector2:
	return house.court.descent.station if house.court.descent.visible else house.TABLE

func open() -> void:
	if visible or get_tree().paused:return
	house.player.clear_combat_input()
	house.court.get_node("HUD").hide()
	origin=house.court.get_node("Camera2D").position
	get_tree().paused=true
	focus=0
	closing=false
	landed=-1
	stake=mini(1,house.spendable)
	dragging=false
	typing=false
	clock=house.clock
	motion.rotor=clock*0.38
	motion.result=-1
	motion.speed=0.38
	motion.angle=-PI/2
	motion.radius=Motion.RAIL
	show()

static func color_of(n:int) -> int:
	if n==0:return 2
	return 0 if Motion.ORDER.find(n)%2 else 1

func payout() -> int:return 2 if bet<0 else 36

func spin() -> void:
	var cost:int=stake
	if motion.running or closing or not visible or cost<1 or house.spendable<cost:return
	dragging=false
	typing=false
	wager=cost
	house.gold-=cost
	landed=-1
	motion.launch(rng)
	was_spinning=true

func _settle() -> void:
	was_spinning=false
	landed=motion.result
	var win:bool=landed==bet if bet>=0 else color_of(landed)==bet+2
	var prize:=wager*payout() if win else 0
	if prize:house.gold+=prize
	net=prize-wager
	stake=mini(stake,house.spendable)

func _process(dt:float) -> void:
	if not visible:return
	clock+=dt
	motion.advance(dt)
	if was_spinning and not motion.running:_settle()
	focus=move_toward(focus,0 if closing else 1,dt*2.1)
	var blend:=smoothstep(0,1,focus)
	var cam:Camera2D=house.court.get_node("Camera2D")
	var zoom:=minf(size.x/265,size.y/195)
	var aim:Vector2=table_at()+TOP+Vector2(0,3)
	wheel_zoom=move_toward(wheel_zoom,1 if motion.running else 0,dt*1.25)
	var closeup:=smoothstep(0,1,wheel_zoom)
	cam.zoom=Vector2.ONE*lerpf(1,zoom*(1+closeup*0.53),blend)
	cam.position=origin.lerp(aim.lerp(table_at()+TOP+project(HUB)+Vector2(0,-6),closeup),blend)
	cam.force_update_scroll()
	house.queue_redraw()
	if house.court.descent.visible:house.court.descent.queue_redraw()
	queue_redraw()
	if closing and focus==0:
		hide()
		house.court.get_node("HUD").show()
		get_tree().paused=false

func cell(n:int) -> Rect2:
	if n==0:return Rect2(-13,-35,11,39)
	if n<0:return Rect2(-2+(n+2)*55,9,54,21)
	return Rect2(-2+9*((n-1)/3),-35+13*(2-(n-1)%3),9,13)

func _set_stake(value:int) -> void:
	stake=clampi(value,mini(1,house.spendable),house.spendable)

func _slide(x:float) -> void:
	_set_stake(roundi(lerpf(1,house.spendable,clampf((x-TRACK.position.x)/TRACK.size.x,0,1))))

func _input(e:InputEvent) -> void:
	if not visible:return
	get_viewport().set_input_as_handled()
	if motion.running or closing:return
	if e is InputEventKey and e.pressed:
		var key:int=e.keycode
		if key in [KEY_W,KEY_UP,KEY_S,KEY_DOWN]:
			_set_stake(stake+(1 if key in [KEY_W,KEY_UP] else -1)*(10 if e.shift_pressed else 1))
			typing=false
		elif key in [KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT]:
			bet=wrapi(bet+(-1 if key in [KEY_A,KEY_LEFT] else 1),RED,37)
			typing=false
		elif not e.echo:
			if (key>=KEY_0 and key<=KEY_9) or (key>=KEY_KP_0 and key<=KEY_KP_9):
				var digit:=key-KEY_0 if key<=KEY_9 else key-KEY_KP_0
				_set_stake((stake*10 if typing else 0)+digit)
				typing=true
			elif key==KEY_BACKSPACE:_set_stake(stake/10);typing=true
			elif key==KEY_ESCAPE:closing=true
			elif key in [KEY_ENTER,KEY_KP_ENTER]:spin()
	elif e is InputEventMouse:
		var pt:Vector2=e.position-Vector2(size.x/2,size.y)
		if e is InputEventMouseMotion and dragging:_slide(pt.x)
		if e is InputEventMouseButton:
			typing=false
			if not e.pressed:dragging=false
			elif e.button_index==MOUSE_BUTTON_RIGHT:closing=true
			elif e.button_index==MOUSE_BUTTON_LEFT:
				if TRACK.grow(6).has_point(pt):dragging=true;_slide(pt.x)
				elif Rect2(78,-58,175,32).has_point(pt):spin()
				elif Rect2(260,-58,90,32).has_point(pt):closing=true
				else:
					var world:Vector2=house.get_canvas_transform().affine_inverse()*e.position
					var local:=local_point(world-table_at()-TOP)
					for n in range(RED,37):
						if cell(n).has_point(local):bet=n
	queue_redraw()

func _draw() -> void:
	var center:=size.x/2
	draw_rect(Rect2(0,0,size.x,30),Color("0c0b12e8"))
	UI.label(self,Vector2(14,21),"TABBY’S ROULETTE",175,14,GOLD,false,true)
	UI.label(self,Vector2(size.x-161,21),"%d gold"%house.spendable,144,15,GOLD,true)
	var msg:="Single zero   ·   37 pockets"
	if motion.running:msg="Ball in play"
	elif landed>=0:msg="%d   %s     ·     %+d gold"%[landed,["Red","Black","Green"][color_of(landed)],net]
	UI.label(self,Vector2(center-180,22),msg,360,17,UI.IVORY,true)
	draw_set_transform(Vector2(center,size.y))
	draw_rect(Rect2(-center,-63,size.x,63),Color("0b0a10ef"))
	var name_tag:String=["Red","Black"][bet+2] if bet<0 else "Green 0" if bet==0 else "Number "+str(bet)
	UI.label(self,Vector2(-366,-36),name_tag+"  ×"+str(payout())+"    ·    %d gold"%stake,192,14,UI.GOLD,true)
	var from:=Vector2(TRACK.position.x,-41)
	var end:=Vector2(TRACK.end.x,-41)
	var thumb:=from.lerp(end,maxi(0,stake-1)/float(maxi(1,house.spendable+(wager if motion.running else 0)-1)))
	draw_line(from,end,Color("6b5945"),5)
	draw_line(from,thumb,GOLD,4)
	UI.gem(self,thumb,9,UI.GOLD)
	UI.gem(self,thumb,5,WOOD)
	draw_rect(Rect2(78,-58,175,32),FELT if stake>0 and not motion.running else UI.DARK)
	UI.label(self,Vector2(78,-37),"Spinning…" if motion.running else ("Bet %d • Return %d"%[stake,stake*payout()] if stake else "No gold"),175,13,UI.PALE,true)
	UI.label(self,Vector2(260,-37),"Esc   Leave",90,13,UI.ASH,true)
	UI.label(self,Vector2(-355,-8),"Felt or A D   Bet    ·    Drag, type or W S   Stake    ·    Enter   Spin    ·    Return includes stake",710,13,UI.ASH,true)

static func oval(c:Node2D,center:Vector2,r:float,tint:Color) -> void:
	var points:=PackedVector2Array()
	for j in 80:points.append(center+Vector2.from_angle(j*TAU/80)*r*SCALE)
	c.draw_colored_polygon(points,tint)

static func rail(c:Node2D,at:Vector2,r:float,ink:Color) -> void:
	var points:=PackedVector2Array()
	for j in 4:
		var corner:=Vector2(86 if j in [0,3] else -86,17 if j<2 else -17)
		for k in 10:points.append(at+project(corner+Vector2.from_angle((j+k/9.0)*PI/2)*r))
	c.draw_colored_polygon(points,ink)

func _wheel(c:Node2D,center:Vector2,t:float) -> void:
	var rotor:=motion.rotor if visible else t*0.38
	for band in [[1.04,DARK],[1.01,GOLD],[0.98,WOOD],[0.94,DARK],[0.85,Color("90502c")],[0.83,Color("513028")],[0.70,GOLD],[0.68,DARK]]:
		oval(c,center,R*band[0],band[1])
	for j in 8:
		var pt:=center+Vector2.from_angle(j*TAU/8)*SCALE*R*0.80
		c.draw_colored_polygon([pt+Vector2(-1,0),pt+Vector2(0,-1.6),pt+Vector2(1,0),pt+Vector2(0,1)],GOLD)
	for j in 37:
		var a:=rotor+Motion.ARC*j
		var l:=Vector2.from_angle(a-Motion.ARC*0.48)*SCALE*R
		var r:=Vector2.from_angle(a+Motion.ARC*0.48)*SCALE*R
		var number:int=Motion.ORDER[j]
		var color:Color=INKS[color_of(number)]
		if visible and landed==number:color=color.lightened(0.35)
		c.draw_colored_polygon([center+l*0.68,center+r*0.68,center+r*0.31,center+l*0.31],color)
		c.draw_line(center+l*0.45,center+l*0.67,Color("b38954"),0.33)
		if visible and wheel_zoom>0.5:
			var base:=center+Vector2.from_angle(a)*SCALE*R*0.376
			c.draw_set_transform_matrix(Transform2D(Vector2.from_angle(a+PI/2)*SCALE*0.115,-Vector2.from_angle(a)*SCALE*0.15,base))
			c.draw_string(UI.font(),Vector2(-12,5),str(number),HORIZONTAL_ALIGNMENT_CENTER,24,15,Color.WHITE)
			c.draw_set_transform(Vector2.ZERO)
	for band in [[0.32,GOLD],[0.30,WOOD],[0.26,Color("ad5726")],[0.19,GOLD],[0.15,DARK]]:
		oval(c,center,R*band[0],band[1])
	var spindle:=center+Vector2.UP*6
	c.draw_line(center,spindle,GOLD,3)
	for j in 4:
		var end:=spindle+Vector2.from_angle(rotor+j*PI/2)*SCALE*10
		c.draw_line(spindle,end,GOLD,1)
		c.draw_circle(end,1.3,UI.PALE)
	c.draw_circle(spindle,2.4,GOLD)
	c.draw_circle(spindle-Vector2.ONE*0.6,1.2,UI.IVORY)
	var ball:=motion.angle if visible and (motion.running or landed>=0) else -PI/2+0.36*sin(t*2.5)
	var ground:=center+Vector2.from_angle(ball)*SCALE*R*(motion.radius if visible else Motion.RAIL)
	var pos:=ground+Vector2.UP*(1.6+(motion.height*R if visible else 0.0))
	oval(c,ground,2.3,Color("080306bd"))
	c.draw_circle(pos,1.94,DARK)
	c.draw_circle(pos,1.57,Color("e2d9be"))
	c.draw_circle(pos-Vector2.ONE*0.42,1.09,Color.WHITE)

func table(c:Node2D,at:Vector2,t:float) -> void:
	var time:=clock if visible else t
	var top:=at+TOP
	var center:=top+project(HUB)
	var base:=(center+Vector2(-12,-29+roundf(sin(time*2.5)))).round()
	rail(c,at,40,Color("09071394"))
	for i in 14:
		var tail:=base+Vector2(-20-i*2,14-i*1.84+sin(i*0.28+time*2)*i*0.37)
		_pixels(c,(tail-Vector2(7,6)).round(),TAIL,false,"w" if i>=12 else ("b" if i%5<2 else "k"))
	_pixels(c,base-Vector2(21,40),CAT,fmod(time,4.4)<0.15)
	for side in [-1,1]:
		for i in 8:
			for slope in [-1,1]:
				c.draw_rect(Rect2(base+Vector2((13+i*2)*side-1,-13+slope*(1+i/3)),Vector2(2,1)),FUR.s)
	for layer in [[21,36,DARK],[18,36,WOOD],[13,36,Color("a35c35")],[11,36,DARK],[9,37,GOLD],[8,37,WOOD],[3,37,DARK],[1,36,Color("a25932")],[0,35,Color("713228")],[0,32,GOLD],[0,31,Color("083938")],[0,29,FELT]]:
		rail(c,top+Vector2(0,layer[0]),layer[1],layer[2])
	_wheel(c,center,time)
	for j in 2:
		var paw:=center+Vector2(-37,-16) if j==0 else center+Vector2(15*sin(time*2.5) if not visible or (not motion.running and landed<0) else 14,-24+sin(time*3))
		_pixels(c,paw.round()-Vector2(7,7),PAW)
	var axes:=Transform2D(project(Vector2.RIGHT),project(Vector2.DOWN),top)
	c.draw_set_transform_matrix(axes)
	for n in range(RED,37):
		var rect:=cell(n)
		var tint:Color=INKS[n+2 if n<0 else color_of(n)]
		c.draw_rect(rect,tint)
		c.draw_rect(rect,Color("f6dfab"),false,0.51)
		var text:String=["RED","BLACK"][n+2] if n<0 else str(n)
		c.draw_set_transform_matrix(axes*Transform2D(0,Vector2(0.37,0.49),0,rect.get_center()))
		c.draw_string(UI.font(),Vector2(-50,5),text,HORIZONTAL_ALIGNMENT_CENTER,100,17 if n<0 else 16,UI.IVORY)
		c.draw_set_transform_matrix(axes)
		if visible and n==bet:c.draw_rect(rect.grow(-0.7),GOLD,false,1.2)
	c.draw_set_transform(Vector2.ZERO)
	# Stack individual coins for small bets, then compress larger piles.
	var coins:=9 if not visible else mini(36,stake) if stake<=12 else mini(36,12+roundi(log(stake/12.0)*6))
	for j in 4:
		var stack:=top+project(Vector2(4+j*11,39))
		var count:=clampi(coins-j*9,0,9)
		for h in count:
			var coin:=stack+Vector2.UP*h*1.15
			oval(c,coin,4.4,WOOD)
			oval(c,coin+Vector2.UP*0.45,4.1,GOLD)
			if h==count-1:
				oval(c,coin+Vector2.UP*0.7,3.0,Color("be722d"))
				oval(c,coin+Vector2.UP*0.9,2.1,UI.GOLD)
	if visible and stake>0:
		var chip_at:=top+project(cell(bet).get_center()+Vector2(3,5))
		oval(c,chip_at,4.7,DARK)
		oval(c,chip_at+Vector2.UP,4.4,GOLD)
		oval(c,chip_at+Vector2.UP,2.8,Color("ac6627"))
		oval(c,chip_at+Vector2.UP,1.7,UI.IVORY)

static func _pixels(c:Node2D,origin:Vector2,rows:Array,blink:=false,coat:="k") -> void:
	for y in rows.size():
		var row:String=rows[y]
		for x in row.length():
			var ch:=row[x]
			if ch==".":continue
			if blink and y>=7 and y<=10 and (x in range(3,8) or x in range(13,18)):ch="d" if y==9 else "k"
			if ch=="k":ch=coat
			c.draw_rect(Rect2(origin+Vector2(x,y)*2,Vector2(2,2)),FUR[ch])
