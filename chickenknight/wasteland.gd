extends Node2D

# Ground coordinates run south from the castle threshold.
const INK := Color("17171f")
const ASH := Color("352532")
const IRON := Color("696071")
const BRASS := Color("ab814f")
const LIGHT := Color("ffdd93")
const RED := Color("692e36")
const BLUE := Color("252637")
const FallenArt := preload("res://fallen_art.gd")
const Ground := preload("res://ash_ground.gd")
var tick := 0
var gate_distance := 810.0
var last_gate := -1.0

# Floor anchors, body rotation, faction and unique armor/face variation.
const FALLEN := [
	[-191,118,0.54,true,0],[124,173,-1.92,false,1],
	[292,277,2.42,true,2],[-97,328,1.16,false,3],
	[-255,468,-0.95,true,1],[155,499,2.76,false,2],
	[254,625,-1.23,true,3],[-232,681,2.20,false,0],
	[118,772,1.05,true,4],[-293,874,-2.40,false,4],
]


const PROPS := [[-280,210,0],[197,336,1],[-172,605,1],[332,899,0],
		[112,414,2],[-303,380,3],[255,551,3],[-158,211,4],[164,688,4],
		[-322,765,4],[-114,525,2],[314,780,2],[-145,911,3],[310,157,4]]
const CAGES := [Vector2(-174,799), Vector2(260,430)]
const CAGE_BASE := [Vector2(-58,-16),Vector2(19,22),Vector2(65,0),Vector2(-12,-38)]
const OPEN_BASE := [Vector2(-78,-21),Vector2(26,30),Vector2(88,0),Vector2(-16,-51)]
const DOOR_END := Vector2(90,57)
const NEST := Vector2(-191,787)
const PILES := [Vector2(227,456),Vector2(-255,809)]
var front := Node2D.new()
var footprints: Array[PackedVector2Array] = []


func _ready() -> void:
	front.position = CAGES[0]
	add_child(front)
	front.draw.connect(_front_bars)
	# Only the bars and the swung-out door block movement in the starting cage.
	for ends in [[0,1],[0,3],[3,2],[1,-1]]:
		var a: Vector2 = CAGES[0]+OPEN_BASE[ends[0]]
		var b: Vector2 = CAGES[0]+(DOOR_END if ends[1]<0 else OPEN_BASE[ends[1]])
		var n := (b-a).orthogonal().normalized()*2
		_add_base(PackedVector2Array([a-n,b-n,b+n,a+n]))
	for center in [CAGES[1]]:
		var base := PackedVector2Array()
		for corner in CAGE_BASE:
			base.append(center + corner)
		_add_base(base)
	for prop in PROPS:
		var radius := Vector2(7,5)
		if prop[2] == 3:
			radius = Vector2(24,10)
		elif prop[2] < 2:
			radius = Vector2(15,7)
		_oval(Vector2(prop[0],prop[1]),radius)

	for pile in PILES:
		_oval(pile+Vector2.UP*9,Vector2(47,15))
	var ground := Ground.new()
	ground.show_behind_parent = true
	add_child(ground)


func _process(_delta: float) -> void:
	if not visible:
		return
	var local: Vector2 = $"../Player".position-CAGES[0]
	var rail := OPEN_BASE[0].lerp(OPEN_BASE[1],clampf((local.x+78)/104,0,1))
	front.z_index = 2 if local.x<=OPEN_BASE[1].x+12 and local.y<=rail.y else 0
	var next_tick := int(Time.get_ticks_msec()/100)
	if next_tick != tick or absf(gate_distance-last_gate)>3:
		tick = next_tick
		last_gate = gate_distance
		queue_redraw()


func box(x: float,y: float,w: float,h: float,c: Color) -> void:
	draw_rect(Rect2(roundf(x),roundf(y),roundf(w),roundf(h)),c)


func poly(points: Array, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points),c)


func _draw() -> void:
	_castle()
	for prop in PROPS:
		var side := signf(prop[0])
		draw_set_transform(Vector2(prop[0],prop[1]),0,Vector2(-side,1))
		match prop[2]:
			0,1: _banner(prop[2]==0)
			2: _sword()
			3: _wheel()
			4: _spear()
	for bird in FALLEN:
		_fallen(Vector2(bird[0],bird[1]),bird[2],bird[3],bird[4])
	draw_set_transform(Vector2.ZERO)
	for center in CAGES:
		_cage(center)
	_pile(PILES[0],1)
	_pile(PILES[1],-1)
	_hen(Vector2(-74,821),1,-0.10,0)
	for p in [Vector2(-101,15),Vector2(103,15),Vector2(262,220),Vector2(-185,396),
			Vector2(322,532),Vector2(-314,606),Vector2(234,729),Vector2(-341,920),Vector2(168,939)]:
		draw_set_transform(p,0,Vector2.ONE*(0.7 if p.y==15 else 1.0))
		_fire(int(p.x))
	draw_set_transform(Vector2.ZERO)
	_mist()
	draw_set_transform(Vector2.ZERO)
	if $"../Owl".dev_mode:
		for shape in footprints:
			draw_colored_polygon(shape,Color("ffae3735"))
			draw_polyline(shape + PackedVector2Array([shape[0]]),Color("ffb64f"),2)


func _mist() -> void:
	for i in 62:
		var x := posmod(i*197+tick*(1+i%2),1580)-790
		var y := posmod(i*241,1250)-198
		draw_set_transform(Vector2(x,y),0,Vector2(1,0.22))
		for j in 4:
			draw_circle(Vector2.ZERO,165-j*34,Color("ced3d708"))
	draw_set_transform(Vector2.ZERO)
	for i in 72:
		var age := (tick+i*39)%120
		box(posmod(i*179+age*2,1230)-615,posmod(i*151-age*3,1090),2,3,Color("ffb470a0"))


func _castle() -> void:
	box(-106,-485,212,485,INK)
	for row in 26:
		for col in 6:
			box(-102+col*34,-468+row*18,32,16,Color("282731") if (row+col)%3 else Color("31313a"))
	for width in [94,82,72,61,52]:
		var c := INK if width in [94,72,52] else (IRON if width==82 else ASH)
		poly([Vector2(-width,0),Vector2(-width,-87),Vector2(0,-87-width),Vector2(width,-87),Vector2(width,0)],c)
	for i in 6:
		box(-50,i*-4-4,100,3,Color("685959").darkened(i*0.14))
	for side in [-1,1]:
		for j in range(6):
			box(side*77-10,-14-j*14,20,2,INK)
		for j in 3:
			draw_line(Vector2(side*(42-j*10),-226),Vector2(0,-188-j*8),BRASS,4)
	_portcullis()


func _rubble(seed_value: int) -> void:
	var w := 6+seed_value%17
	box(-w,-2,2*w,5,Color("242129"))
	box(-w,-7,w+5,6,ASH)
	box(-w,-7,w,2,Color("785050"))
	for i in 5:
		var x := i*6-12
		draw_line(Vector2(x,0),Vector2(x+i-3,-6-(i*seed_value)%12),INK,2)


func _sword() -> void:
	poly([Vector2(-4,0),Vector2(10,-51),Vector2(21,-48),Vector2(2,1)],IRON)
	draw_line(Vector2(-3,0),Vector2(11,-50),Color("c2a28c"),2)
	draw_line(Vector2(0,-55),Vector2(32,-46),INK,7)
	draw_line(Vector2(1,-56),Vector2(31,-47),BRASS,3)
	draw_line(Vector2(16,-52),Vector2(22,-72),INK,6)
	draw_circle(Vector2(22,-72),4,BRASS)


func _spear() -> void:
	draw_line(Vector2.ZERO,Vector2(26,-90),INK,4)
	draw_line(Vector2(1,0),Vector2(27,-90),Color("86513a"),1)
	poly([Vector2(20,-92),Vector2(34,-113),Vector2(30,-88),Vector2(24,-84)],IRON)
	draw_line(Vector2(20,-92),Vector2(34,-113),LIGHT,2)
	draw_line(Vector2(20,-87),Vector2(31,-84),BRASS,3)


func _wheel() -> void:
	var center := Vector2(0,-17)
	for i in 8:
		draw_line(center,center+Vector2.from_angle(TAU*i/8)*24,INK,4)
	draw_arc(center,24,-0.7,4.4,19,INK,7)
	draw_arc(center,26,-0.7,4.4,19,Color("975134"),2)
	draw_circle(center,6,BRASS)
	_rubble(13)


func _banner(owl: bool) -> void:
	draw_line(Vector2.ZERO,Vector2(14,-142),INK,6)
	draw_line(Vector2(-3,-2),Vector2(11,-142),BRASS,2)
	var flutter := roundf(5*sin(tick*0.62))
	var fabric := RED if owl else BLUE
	for i in 21:
		var tear: int = [6,0,12,22,9,2,7][i%7]
		var x := 16+i*3
		var y := -130+roundf(i*0.8+sin(i*0.32+tick*0.4)*i*0.24)
		var h := 49-i-tear
		box(x,y,3,h,fabric)
		box(x,y,3,2,BRASS)
		if i%5==0:box(x,y+5,2,h-9,Color("190f243f"))
		if i%6==0:box(x,y+h-1,2,9+flutter,INK)
	if owl:
		for side in [-1,1]:
			draw_line(Vector2(38,-97),Vector2(38+side*14,-116),LIGHT,4)
			box(36+side*10,-109,4,4,LIGHT)
		box(35,-114,6,7,BRASS)
	else:
		for i in 3:
			draw_line(Vector2(28+i*6,-99),Vector2(41+i*6,-120+i*3),IRON,3)
		draw_line(Vector2(26,-101),Vector2(44,-105),Color("b4aec5"),2)
	_rubble(27)


func _fire(seed_value: int) -> void:
	var base := Vector2(0,-21)
	for j in range(8,0,-1):
		draw_circle(base,j*10,Color("ff5d1911"))
	for j in 6:
		var age := posmod(tick*3+j*19+seed_value,112)
		var smoke := Vector2(age*0.36+j*4-11,-age-38).round()
		draw_circle(smoke,8+age*0.18,Color(0.075,0.05,0.092,0.42*(1-age/112.0)))
	for i in range(-3,4):
		var h := 5+(3-absi(i))*3+posmod(i*13+seed_value+tick*7,10)
		for j in h:
			var lean := roundf(j*0.26+2*sin(j*0.4+i+tick*0.9))*2
			var half := maxf(1,roundf(8*(1-j/float(h))))
			var c := Color("cf351d") if j>h*0.72 else Color("ff791e")
			box(i*6+lean-half,-j*3,half*2,3,c)
			if j<h*0.52:
				box(i*6+lean-half/2,-j*3,half,3,Color("ffde64"))
	box(-21,0,41,3,Color("ffc053"))
	box(-14,4,25,2,Color("ff7635"))


func _portcullis() -> void:
	# Sample travel in whole pixels and clip the bars to the pointed arch.
	var distance := gate_distance
	var lift := roundf(94 * $"../Guard".opening() * (1 - smoothstep(48,435,distance)))
	if get_parent().crossing>=0:
		lift = roundf(94* $"../Guard".opening()*(1-$"../Priest".closure()))
	for x in range(-45,46,15):
		var top := -136 + absi(x)
		var bottom := -10 - lift
		if bottom < top:
			continue
		box(x-4,top,8,bottom-top,Color("514151"))
		box(x-3,top,2,bottom-top,Color("a67a64"))
		poly([Vector2(x-5,bottom),Vector2(x+5,bottom),Vector2(x,bottom+10)],Color("846052"))
	for row in [19,53,88]:
		var y: float = -row-lift
		var width := minf(51,137+y)
		if width < 3:
			continue
		box(-width,y,width*2,8,Color("56383a"))
		box(-width,y,width*2,2,BRASS)
		for x in range(-45,46,15):
			if absf(x)<width:
				box(x-1,y+3,3,3,LIGHT)


func _nest() -> void:
	box(-22,1,44,7,Color("30282a"))
	for i in range(-4,5):
		box(i*5-3,-5+absf(i),8,9,Color("683926"))
	var slots: Array=$"../Life/Nest".egg_slots()
	slots.reverse()
	for slot in slots:
		var depth:=roundi(slot.y*0.5)
		var x:=roundi(slot.x*0.5)
		var h := 5 if slot.z <= $"../Life/Nest".egg else 13
		box(x-4,depth-h,8,h,SHELL_COLOR)
		box(x-3,depth-h-2,5,3,SHELL_COLOR)
		box(x+2,depth-h+2,2,h-2,Color("ba8055"))
	for i in range(-4,5):
		var y := 3-roundf(i*i/3.0)
		box(i*5-4,y,9,4,Color("9e5930"))
		box(i*5-4,y,8,1,LIGHT)
		box(i*5-1,y+4,7,2,Color("622d20"))

const SHELL_COLOR := Color("ffe4ae")


func _fallen(p: Vector2, tilt: float, owl: bool, v: int) -> void:
	var root := Transform2D(Vector2(1,0),Vector2(0,0.64),p)
	draw_set_transform_matrix(root)
	draw_circle(Vector2.ZERO,36,Color("1b182142"))
	var body := root * Transform2D(tilt,Vector2.ZERO).scaled_local(Vector2.ONE*0.78)
	FallenArt.draw(self,body,owl,v)


func _front_bars() -> void:
	_bars(front,OPEN_BASE[0],OPEN_BASE[1])


func _bars(layer: Node2D,start: Vector2,end: Vector2) -> void:
	var up := Vector2(0,-87)
	for j in 8:
		var foot := start.lerp(end,j/8.0).round()
		layer.draw_line(foot,foot+up,INK,4)
		layer.draw_line(foot+Vector2.RIGHT,foot+up+Vector2.RIGHT,Color("62606a"),1)
	for y in [0,0.18,0.84,1]:
		layer.draw_line(start+up*y,end+up*y,INK,7)
		layer.draw_line(start+up*y+Vector2.UP*3,end+up*y+Vector2.UP*3,IRON,2)


func _cage(p: Vector2) -> void:
	draw_set_transform(p)
	var opened := p == CAGES[0]
	var base := OPEN_BASE if opened else CAGE_BASE
	var a: Vector2 = base[0]
	var b: Vector2 = base[1]
	var c: Vector2 = base[2]
	var d: Vector2 = base[3]
	var up := Vector2(0,-87)
	poly([a,b,c,d],Color("242128"))
	var walls := [[a,d],[d,c],[a,b]]
	if not opened:
		walls.append([b,c])
	for side in walls:
		if opened and side[0] == a and side[1] == b:
			draw_set_transform(NEST)
			_nest()
			draw_set_transform(p)
		var start: Vector2 = side[0]
		var end: Vector2 = side[1]
		if not opened or start!=a or end!=b:
			_bars(self,start,end)
	for j in 6:
		var t := j/5.0
		draw_line(a.lerp(d,t)+up,b.lerp(c,t)+up,INK,5)
	for post in [a,b,c,d]:
		draw_line(post,post+up,INK,8)
		for y in [0,0.84,1]:
			box(post.x-3,post.y+y*up.y-2,5,4,BRASS)
	if opened:
		draw_line(b+up,c+up,INK,6)
		# The loose end sags below the upper hinge.
		var free := DOOR_END
		for j in 7:
			var t := j/6.0
			var bottom := b.lerp(free,t)
			draw_line(bottom,bottom+up+Vector2.DOWN*10*t,INK,5)
			draw_line(bottom+Vector2.RIGHT,bottom+up+Vector2.DOWN*10*t+Vector2.RIGHT,IRON,1)
		for height in [0.0,0.22,0.9,1.0]:
			var edge: Vector2 = free+(up+Vector2.DOWN*10)*height
			draw_line(b+up*height,edge,INK,6)
			draw_line(b+up*height-Vector2(0,2),edge-Vector2(0,2),IRON,2)
		for height in [0.18,0.87]:
			draw_circle(b+up*height,4,BRASS)
		box(free.x-6,free.y-42,10,12,BRASS)
		return
	box(-21,-47,13,15,BRASS)
	box(-17,-43,5,7,INK)
	for i in 9:
		draw_circle(Vector2(19+i*5,22+sin(i*0.45)*8),3,INK,false,2)


func _pile(p: Vector2, side: int) -> void:
	_hen(p+Vector2(-23,-22),side,-0.21,2)
	_hen(p+Vector2(20,-15),-side,0.15,1)
	_hen(p+Vector2(4,-3),side,-0.32,0)
	_hen(p+Vector2(-28,3),-side,0.19,1)


func _hen(p: Vector2, side: int, angle: float, variant: int) -> void:
	draw_set_transform(p,angle,Vector2(side,1))
	var white := Color("e8dfcd") if variant!=1 else Color("c4c0b9")
	var shade := Color("968b88")
	box(-31,0,60,5,Color("31232b"))
	for j in 4:
		var end := Vector2(-38-j*2,-19+j*6)
		draw_line(Vector2(-12,-8),end,shade,7)
		draw_line(Vector2(-12,-9),end,white,4)
	box(-25,-18,38,19,shade)
	box(-21,-22,30,21,white)
	box(-25,-17,14,12,white)
	for j in 3:
		draw_line(Vector2(4,-14),Vector2(-24+j*6,-10+j*4),shade,6)
		draw_line(Vector2(4,-16),Vector2(-24+j*6,-12+j*4),white,4)
	box(9,-16,15,16,white)
	box(12,-18,10,3,white)
	box(16,-10,7,2,INK)
	box(15,-9,2,2,INK)
	box(23,-6,7+variant,4,Color("ce8741"))
	box(11,-20,13,4,RED)
	for j in 3:
		box(12+j*4,-22-variant,3,4+variant,RED)
	box(20,-3,4,5,RED)
	for j in 2:
		draw_line(Vector2(-13+j*6,-1),Vector2(-20+j*6,4),BRASS,2)


func _oval(center: Vector2, radius: Vector2) -> void:
	var shape := PackedVector2Array()
	for i in 12:
		shape.append(center + Vector2.from_angle(i*TAU/12)*radius)
	_add_base(shape)


func _add_base(shape: PackedVector2Array) -> void:
	# Expand each floor outline by the radius of the chicken's feet.
	var outline := Geometry2D.offset_polygon(shape, 6, Geometry2D.JOIN_ROUND)[0]
	if Geometry2D.is_polygon_clockwise(outline):
		outline.reverse()
	footprints.append(outline)


func slide_past_props(start: Vector2, target: Vector2, limits: Rect2) -> Vector2:
	var point := start
	var motion := target-start
	# Sweep the whole step, including fast rolls, then slide along the first edge hit.
	for pass_index in 4:
		if motion.length_squared() < 0.000001:
			break
		var fraction := 1.0
		var normal := Vector2.ZERO
		# A deflection off a prop must also respect the edges of the field.
		for axis in 2:
			if is_zero_approx(motion[axis]):
				continue
			var bound := limits.end[axis] if motion[axis]>0 else limits.position[axis]
			var distance := (bound-point[axis])/motion[axis]
			if distance >= 0 and distance < fraction:
				fraction = distance
				normal = Vector2.ZERO
				normal[axis] = -signf(motion[axis])
		for shape in footprints:
			for i in shape.size():
				var a := shape[i-1]
				var b := shape[i]
				var edge := b-a
				var n := edge.orthogonal().normalized()
				if motion.dot(n) >= 0:
					continue
				var crossing = Geometry2D.segment_intersects_segment(point,point+motion,a,b)
				if crossing == null:
					continue
				var t := point.distance_to(crossing) / motion.length()
				if t <= fraction:
					fraction = t
					normal = n
		point += motion*fraction
		if normal == Vector2.ZERO:
			break
		point = (point + normal*0.02).clamp(limits.position,limits.end)
		motion = (motion*(1-fraction)).slide(normal)
	# At a tight corner the boundary can pin the foot against a prop.
	for shape in footprints:
		if Geometry2D.is_point_in_polygon(point,shape):
			return start
	return point
