extends Node2D

# Project the platform and standing scenery independently so the horizon
# stays behind the knight as the camera turns.
const Birds:=preload("res://hatchlings.gd")
const FLAME:=Color("ffb645")
const DARK:=Color("101321")
const RIM:=Color("997447")
var cursor:=Vector2.ZERO
var look:=Vector2.ZERO
var clock:=0.0
var hero:=Sprite2D.new()
var bird:=-1
var pivot:=Vector2.ZERO
var pitch:=0.46
var yaw:=0.0

func _ready() -> void:
	cursor=get_parent().get_local_mouse_position()
	show_behind_parent=true
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(hero)
	hero.material=get_parent().player.get_node("Standing").material
	hero.scale=Vector2(3,3)

func _input(event:InputEvent) -> void:
	if event is InputEventMouseMotion:
		cursor=get_parent().get_global_transform_with_canvas().affine_inverse()*event.position

func _process(dt:float) -> void:
	if not is_visible_in_tree():return
	var menu:=get_parent()
	var half:Vector2=menu.size/2
	if half.x<=0 or half.y<=0:return
	var target:Vector2=(cursor/half-Vector2.ONE).clampf(-1,1)
	look=look.lerp(target,1-exp(-5*dt))
	clock+=dt
	position=half.round()
	scale=Vector2.ONE*maxf(half.x/384,half.y/216)
	yaw=-look.x*0.15
	pitch=0.46+look.y*0.067
	pivot=Vector2(142,65)-look*Vector2(21,12)
	if bird!=menu.selected:
		bird=menu.selected
		hero.texture=Birds.sheet(bird,0)
	hero.position=pivot.round()+Vector2(0,-54+roundf(sin(clock*2.5)))
	queue_redraw()

func ground(x:float,z:float,h:=0.0) -> Vector2:
	var a:=Vector2(x,z).rotated(yaw)
	var depth:=1.0/(1.0-a.y*0.00078)
	return (pivot+Vector2(a.x,a.y*pitch-h)*depth).round()

func ring(r:float,col:Color,w:float) -> void:
	var pts:=PackedVector2Array()
	for i in 81:
		var v:=Vector2.from_angle(TAU*i/80)*r
		pts.append(ground(v.x,v.y))
	draw_polyline(pts,col,w)

func block(x:float,z:float,y:float,w:float,h:float,ink:Color) -> void:
	draw_colored_polygon([ground(x-w,z,y),ground(x+w,z,y),ground(x+w,z,y+h),ground(x-w,z,y+h)],ink)

func column(x:float,z:float) -> void:
	block(x,z,0,28,610,DARK)
	for j in 15:
		block(x,z,42*j,25,40,Color("303045"))
		block(x-16,z,42*j,5,40,Color("434256"))
		block(x+14,z,42*j,8,40,Color("212237"))
	for h in [0,22,176,185,346]:
		block(x,z,h,34,13,DARK)
		block(x,z,h+3,33,8,Color("504757"))
		block(x,z,h+10,33,2,RIM)
	block(x,z,205,18,165,Color("652139"))
	block(x,z,205,13,165,Color("892d43"))
	var at:=ground(x,z,239)
	for side in [-1,1]:
		for j in 3:draw_line(at+Vector2(0,j*4),at+Vector2(side*(12-j*3),-9+j*5),Color("edba67"),2)

func fire(x:float,z:float,h:float) -> void:
	var at:=ground(x,z,h)
	var flick:=sin(floorf(clock*10)+x)
	block(x,z,0,7,h,DARK)
	for j in 3:block(x,z,h-15+j*5,11+j*3,4,Color("835332") if j==1 else DARK)
	for j in 10:draw_circle(at,62-j*6+flick*2,Color(1,0.42,0.08,0.043))
	for j in 7:
		var tip:=at+Vector2(roundf(4*sin(j+clock*5)),0)
		draw_rect(Rect2(tip+Vector2(-8+j,-4*j),Vector2(16-j*2,5)),Color("fe7136") if j>3 else FLAME)
	draw_rect(Rect2(at-Vector2(4,12),Vector2(9,13)),Color("fffbc2"))
	for j in 6:
		var t:=fmod(clock*0.57+j*0.18,1)
		draw_rect(Rect2((at+Vector2(sin(j+5*t)*12,-12-62*t)).round(),Vector2(2,2)),Color(FLAME,1-t))

func _draw() -> void:
	if bird<0:return
	draw_rect(Rect2(-410,-230,820,460),Color("111527"))
	var sky:=Vector2(145,-144)-look*5
	for j in 20:draw_circle(sky,236-j*10,Color(0.32,0.6,0.96,0.035))
	for j in 95:
		var pos:=Vector2((j*79)%790-390,(j*j*13)%199-216)-look*8
		draw_rect(Rect2(pos.round(),Vector2.ONE*2),Color(0.8,0.89,1,0.5+0.32*sin(clock+j)))
	draw_circle(sky,38,Color("dce6db"))
	draw_circle(sky+Vector2(12,-7),33,Color("7590b5"))
	for j in 17:
		var x:float=j*51-405-look.x*10
		var y:float=-59+sin(j*14)*24-look.y*7
		draw_rect(Rect2(x,y,55,146),Color("292b47"))
		for k in 4:draw_rect(Rect2(x+k*14,y-6,8,8),Color("292b47"))
		if j%3==0:
			draw_rect(Rect2(x,y-50,29,60),Color("22243b"))
			draw_colored_polygon([Vector2(x-4,y-50),Vector2(x+14,y-103),Vector2(x+33,y-50)],DARK)
			for k in 2:draw_rect(Rect2(x+6+k*12,y-38,3,11),Color("b3a177"))
	for j in range(-11,7):
		for k in range(-6,4):
			var x:=j*76.0+(38 if k%2 else 0)
			var z:=k*76.0
			var pts:=PackedVector2Array([ground(x-38,z),ground(x,z-76),ground(x+38,z),ground(x,z+76),ground(x-38,z)])
			draw_colored_polygon(pts,Color("202237").lightened(0.017*(posmod(j*13+k*17,4))))
			draw_polyline(pts,Color("36394b"),1)
	for j in range(-11,6):
		var x:=j*74.0
		block(x,-373,0,37,59,DARK)
		block(x,-373,6,35,48,Color("39394e"))
		block(x,-373,50,37,4,Color("72616a"))
		if j%2==0:block(x,-373,59,25,24,DARK)
	for x in [-436,-172,172,436]:
		column(x,-309)
		fire(x,-285,104)
	for r in [189,182,156,151,102,96]:
		ring(r,DARK,6)
		ring(r,RIM if r in [182,151,96] else Color("535067"),2)
	for j in 32:
		var d:=Vector2.from_angle(j*TAU/32)
		draw_line(ground(d.x*161,d.y*161),ground(d.x*176,d.y*176),RIM,2)
		if j%2:continue
		var tip:=d*(150 if j%4==0 else 108)
		for side in [-1,1]:
			var edge:Vector2=d*57+d.orthogonal()*23*side
			draw_colored_polygon([pivot,ground(edge.x,edge.y),ground(tip.x,tip.y)],Color("526184") if side>0 else Color("323956"))
	for j in 8:draw_circle(pivot+Vector2.UP*46,112-j*12,Color("ffcf6410"))
	draw_colored_polygon([ground(-100,-260,333),ground(20,-260,333),ground(97,0),ground(-91,0)],Color("ffe8a815"))
	draw_set_transform(pivot,0,Vector2(1,0.3))
	draw_circle(Vector2.ZERO,49,Color("0c101dda"))
	draw_set_transform(Vector2.ZERO)
	for x in [-215,215]:fire(x,142,55)
	for j in 54:
		var y:=fmod(j*67+clock*12,306)
		var p:=Vector2(j*127%528-122+sin(clock+j)*12,180-y)-look*34
		draw_rect(Rect2(p.round(),Vector2(2,2)),Color(FLAME,0.66*sin(y*PI/306)))
	for j in 18:draw_rect(Rect2(-400,-225,338+j*6,450),Color(0.02,0.03,0.055,0.14))
