extends Node2D
# Short sections give the renderer individual bounds for offscreen masonry.
const INK:=Color("100f1d")
const GOLD:=Color("bb8849")
const STONE:=Color("424159")
const RIM:=Color("69647a")
const COLUMNS:=8
var last:bool
var first:int
var side:int
var count:int
var base:Vector2
var fabric:Color
var blue:bool
var shades:=PackedColorArray()

func configure(start:Vector2,direction:int,col:int,total:int,cloth:Color,cool:bool,rng:RandomNumberGenerator):
	first=col
	count=mini(COLUMNS,total-col)
	last=first+count==total
	side=direction
	base=start+Vector2(48*side,24)*first
	fabric=cloth
	blue=cool
	shades.resize(count*8)
	for i in shades.size():shades[i]=Color("262538").lightened(rng.randf_range(0,0.055))
	show()
	queue_redraw()

func slab(p: Vector2, w: float, color: Color) -> void:
	var a := Vector2(w, 0)
	var b := Vector2(0, w/2)
	draw_colored_polygon(PackedVector2Array([p-a,p-b,p+a,p+b]), color)


func pillar(p: Vector2, h: int) -> void:
	draw_rect(Rect2(p.x-15,p.y-h,30,h), INK)
	for y in range(0,h-15,16):
		draw_rect(Rect2(p.x-11,p.y-y-15,22,14), STONE)
		draw_rect(Rect2(p.x-11,p.y-y-15,4,14), RIM)
		draw_rect(Rect2(p.x+6,p.y-y-15,5,14), Color("29283f"))
	for y in [0,h-12]:
		draw_rect(Rect2(p.x-18,p.y-y-10,36,12), INK)
		draw_rect(Rect2(p.x-16,p.y-y-9,32,6), STONE)
		draw_rect(Rect2(p.x-16,p.y-y-9,32,2), RIM)
	slab(p-Vector2(0,h),18,RIM)
	slab(p-Vector2(0,h),13,STONE)


func torch(p: Vector2) -> void:
	for r in range(52,0,-4):
		draw_circle(p,r,Color(0.15,0.56,1,0.046) if blue else Color(1,0.36,0.08,0.046))
	draw_rect(Rect2(p.x-4,p.y,8,19),INK)
	draw_rect(Rect2(p.x-9,p.y,18,6),GOLD)
	draw_rect(Rect2(p.x-6,p.y+5,12,4),Color("743429"))


func _draw() -> void:
	var step := Vector2(48 * side,24)
	for col in count:
		var foot := base + step*col
		for row in 8:
			var p := foot - Vector2(0,row*16)
			var up := Vector2(0,-15)
			var c:=shades[8*col+row]
			draw_colored_polygon(PackedVector2Array([p,p+step,p+step+up,p+up]),c)
			draw_line(p+up,p+step+up,STONE,2)
			draw_line(p,p+up,INK,2)
	# Finish the wall before placing reliefs across masonry seams.
	for col in range(1,count,2):
		var q := base + step*col
		var banner := PackedVector2Array()
		for v in [Vector2(-24,-111),Vector2(24,-111),Vector2(24,-43),Vector2(0,-22),Vector2(-24,-43)]:
			banner.append(q+Vector2(v.x*side,v.y+v.x/2))
		draw_colored_polygon(banner,fabric)
		draw_polyline(banner,fabric.lightened(0.22),2)
		draw_line(banner[0],banner[1],GOLD,4)
		var sigil := q+Vector2(0,-66)
		for j in [-1,1]:
			draw_line(sigil+Vector2(j*13,-12+j*6*side),sigil+Vector2(0,7),GOLD,3)
			draw_line(sigil+Vector2(j*10,-1+j*5*side),sigil+Vector2(0,13),GOLD,2)
		slab(sigil+Vector2(0,-10),6,Color("ffd782"))
	for col in range(2 if first==0 else 0,count,2):
		var p := base + step*col
		pillar(p,142)
		torch(p+Vector2(0,-46))
	if first==0:pillar(base,144)
	if last:
		pillar(base+step*count,144)
		torch(base+step*count+Vector2.UP*46)
