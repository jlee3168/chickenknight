extends Node2D

# All masonry follows the same two ground axes as movement and ricochets.
const Court := preload("res://courtyard.gd")
const INK := Color("100f1d")
const GOLD := Color("bb8849")
const STONE := Color("424159")
const RIM := Color("69647a")
var fabric := Color("76253d")
var lights: Array[Vector2] = []
var rng := RandomNumberGenerator.new()


func slab(p: Vector2, w: float, color: Color) -> void:
	var a := Vector2(w, 0)
	var b := Vector2(0, w/2)
	draw_colored_polygon(PackedVector2Array([p-a,p-b,p+a,p+b]), color)


const Wall:=preload("res://arena_wall.gd")
var sections:Array[Wall]=[]

# Submit the inset diamonds together. One full-size slab underneath supplies
# the grout, instead of drawing another 6,400 individual borders.
func _tiles(center:Vector2,n:int):
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	var cracks:=PackedVector2Array()
	var base:=Color("1c2639").lerp(fabric,0.045)
	var count:=4*n*n
	points.resize(4*count)
	colors.resize(4*count)
	indices.resize(6*count)
	var i:=0
	var k:=0
	for x in range(-n,n):
		for y in range(-n,n):
			var p:=center+Court.FLOOR*Vector2(x+0.5,y+0.5)
			var shade:=base.lightened(rng.randf_range(0,0.021))
			points[i]=p-Vector2(46,0)
			points[i+1]=p-Vector2(0,23)
			points[i+2]=p+Vector2(46,0)
			points[i+3]=p+Vector2(0,23)
			colors[i]=shade
			colors[i+1]=shade
			colors[i+2]=shade
			colors[i+3]=shade
			indices[k]=i
			indices[k+1]=i+1
			indices[k+2]=i+2
			indices[k+3]=i
			indices[k+4]=i+2
			indices[k+5]=i+3
			i+=4
			k+=6
			if rng.randf()<0.08:
				cracks.append(p+Vector2(-24,-12))
				cracks.append(p+Vector2(-6,-6))
				cracks.append(p+Vector2(-6,-6))
				cracks.append(p+Vector2(-10,0))
				cracks.append(p+Vector2(-10,0))
				cracks.append(p+Vector2(6,6))
	slab(center,n*96,Color("283146"))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,points,colors)
	if not cracks.is_empty():draw_multiline(cracks,Color("1b2537"),1)

func room(center: Vector2, n: int) -> void:
	var w := n*96
	for i in [72,48,30,26,12,8,0]:
		slab(center+Vector2(0,i),w,Color("171625") if i in [72,26,8,0] else Color("2b2b40"))
	_tiles(center,n)
	_floor_emblem(center)
	# Tint only the inlaid floor art. Characters, tells and boundary walls stay clear.
	slab(center,w,Color("1c2537db") if get_parent().stage!=0 else Color("1c253799"))
	var section:=0
	for s in [-1,1]:
		for y in [-1,1]:
			var a := center+Vector2(0,y*(w/2-10))
			var b := center+Vector2(s*(w-20),0)
			draw_line(a,b,INK,10)
			draw_line(a,b,Color("98744e"),2)
			for k in range(1,n*2):
				slab(a.lerp(b,float(k)/(n*2)),6,GOLD)
		var start := center+Vector2(0,-w/2)
		for col in range(0,n*2,Wall.COLUMNS):
			sections[section].configure(start,s,col,n*2,fabric,get_parent().in_branch(),rng)
			section+=1
		for col in range(2,n*2+1,2):
			lights.append(start+Vector2(48*s,24)*col+Vector2.UP*46)

func _floor_emblem(center:Vector2) -> void:
	if get_parent().stage==0:
		_star_vault(center)
		return
	if get_parent().room==Court.Room.MAGPIE:
		preload("res://magpie_art.gd").room(self,center)
		return
	if get_parent().room==Court.Room.AVIAN:
		_crimson_court(center)
		return
	if get_parent().in_branch():
		var tint := Color("71c9ad") if get_parent().room==Court.Room.ROOST else Color("c18adc")
		for width in [134,124,96,90]:
			slab(center,width,tint if width in [134,96] else INK)
		slab(center,21,tint)
		for side in [-1,1]:
			_ember_chapel(Vector2(side*480,0))
		return
	# Inlaid winged sun, projected onto the floor.
	draw_set_transform(center,0,Vector2(1,0.5))
	for r in [110,103,88]:
		draw_circle(Vector2.ZERO,r,Color("252338"),false,6)
		draw_circle(Vector2.ZERO,r,Color("a68150"),false,2)
	for j in 16:
		var ray := Vector2.from_angle(j*TAU/16)
		draw_line(ray*90,ray*101,GOLD,4)
	for s in [-1,1]:
		for j in 4:
			var p := Vector2(s*16,j*12-22)
			draw_colored_polygon(PackedVector2Array([p,p+Vector2(s*(65-j*12),-18),p+Vector2(s*(47-j*10),-1),p+Vector2(0,8)]),Color("97724f"))
	draw_set_transform(Vector2.ZERO)
	slab(center,18,GOLD)
	slab(center,11,INK)


func _star_vault(center: Vector2) -> void:
	var silver := Color("b8d8ed")
	draw_set_transform(center,0,Vector2(1,0.5))
	draw_circle(Vector2.ZERO,123,Color("222840"))
	for radius in [122,115,78,32]:
		draw_circle(Vector2.ZERO,radius,Color("6384a9"),false,2)
	for i in 16:
		var ray := Vector2.from_angle(i*TAU/16)
		var tip := ray * (108 if i%2 == 0 else 62)
		var wing := ray.orthogonal() * 12
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO,ray*24+wing,tip]),silver)
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO,ray*24-wing,tip]),Color("4f6595"))
		draw_circle(ray*94,3,GOLD)
	draw_set_transform(Vector2.ZERO)
	slab(center,15,INK)
	slab(center,9,silver)
	for side in [-1,1]:
		for i in 4:
			var p := center + Vector2(side*(143+i*41),0)
			slab(p,24,INK)
			slab(p,19,Color("577da5"))
			slab(p,12,Color("263150"))
			slab(p,6,silver)


func _ember_chapel(center: Vector2) -> void:
	for side in [-1,1]:
		for row in [-1,1]:
			var shrine := center + Vector2(side*176, row*46)
			slab(shrine,53,INK)
			slab(shrine,47,GOLD)
			slab(shrine,42,Color("472134"))
			for i in range(-2,3):
				var foot := shrine + Vector2(i*12,0)
				var height := 26 - absi(i)*7
				draw_rect(Rect2(foot.x-3,foot.y-height,6,height),Color("f7d69c"))
				draw_rect(Rect2(foot.x-3,foot.y-height,2,height),Color("bf7953"))
				var flame := foot - Vector2(0,height+4)
				draw_circle(flame,15,Color("fc6a1e32"))
				draw_circle(flame,7,Color("ff963454"))
				draw_rect(Rect2(flame-Vector2(1,3),Vector2(3,6)),Color("fffac1"))
	for width in [112,104,99,71,66]:
		slab(center,width,GOLD if width in [104,71] else INK)
	for i in range(-2,3):
		var base := center + Vector2(14*i,15-absi(i)*4)
		var h := 51-absi(i)*10
		draw_colored_polygon(PackedVector2Array([base,base+Vector2(-9,-11),base+Vector2(4*i,-h),base+Vector2(10,-9)]),Color("d5552d"))
		slab(base-Vector2(0,10),7,Color("ffcf68"))


func _crimson_court(center: Vector2) -> void:
	var silver:=Color("afa6ac")
	draw_set_transform(center,0,Vector2(1,0.5))
	draw_circle(Vector2.ZERO,162,Color("251c2d"))
	for radius in [160,151,121]:
		draw_circle(Vector2.ZERO,radius,silver if radius==151 else fabric,false,3)
	for i in 32:
		var ray:=Vector2.from_angle(TAU*i/32)
		draw_line(ray*129,ray*143,silver if i%4==0 else fabric,4)
	for side in [-1,1]:
		for j in 5:
			var root:=Vector2(side*14,36-j*15)
			var tip:=Vector2(side*(75+7*j),12-j*14)
			draw_colored_polygon(PackedVector2Array([root,tip,tip+Vector2(-side*22,15),root+Vector2(0,10)]),silver if j==4 else fabric)
	draw_set_transform(Vector2.ZERO)
	slab(center,24,silver)
	slab(center,19,fabric)
	for side in [-1,1]:
		for j in 6:
			var at:=center+Vector2(side*(190+42*j),0)
			slab(at,19,silver)
			slab(at,15,INK)
			slab(at,10,fabric)


func _draw() -> void:
	rng.seed=882
	lights.clear()
	for section in sections:section.hide()
	if get_parent().descent.visible:
		get_parent().descent.floor_art(self)
		return
	draw_rect(Rect2(-5000,-3000,10000,6000),Color("0b0a16"))
	const FABRICS:=[Color("284771"),Color("62377a"),Color("8c2149"),Color("236254"),Color("ac3148"),Color("76253d"),Color("992f31")]
	fabric=FABRICS[get_parent().boss_room()]
	var depth:int=get_parent().stage
	var sanctum:bool=get_parent().descent.enabled and depth in range(1,6)
	if sanctum:fabric=preload("res://descent_art.gd").tint(depth).darkened(0.4)
	room(Vector2.ZERO,Court.HUB_SIZE if get_parent().stage==0 else Court.HALF_SIZE)
	if sanctum:preload("res://descent_art.gd").sanctum(self,depth)
	get_parent().queue_redraw()

func _ready() -> void:
	for i in 2*ceili(2.0*Court.HALF_SIZE/Wall.COLUMNS):
		var wall:=Wall.new()
		wall.hide()
		sections.append(wall)
		add_child(wall)
	add_child(preload("res://arena_light.gd").new())
