extends Node2D

const INK := Color("0d101e")
const BLACK := Color("171b2a")
const NAVY := Color("253145")
const BLUE := Color("40556a")
const EDGE := Color("749199")
const SILVER := Color("bfdbd6")
const BONE := Color("e3d7c9")
const ASH := Color("847d91")
const VIOLET := Color("cb98ff")

func poly(points: Array, color: Color) -> void:
	var p := PackedVector2Array()
	for i in range(0,points.size(),2):
		p.append(Vector2(points[i],points[i+1]))
	draw_colored_polygon(p,color)


func line(x:float,y:float,u:float,v:float,c:Color,w:=1.0) -> void:
	draw_line(Vector2(x,y),Vector2(u,v),c,w)



func _mage(bob: int,tick: int,lift := 0.0, facing := 1.0, charge := 0.0,
		slam := -4.0, staff := Transform2D.IDENTITY) -> void:
	var grasp := smoothstep(-2.0,-1.5,slam)*(1-smoothstep(0.2,1.05,slam))
	var brace := smoothstep(-1.5,-0.55,slam)*(1-smoothstep(-0.2,0,slam))
	var recoil := smoothstep(-0.2,0,slam)*(1-smoothstep(0.14,1.05,slam))
	var lean := Vector2(4*recoil,5*recoil-3*brace).round()
	var mirror := Vector2(facing,1)
	var offset := Vector2.UP*lift
	var tuck := roundf(lift*0.3)
	_mage_body(Transform2D(0,mirror,0,offset+Vector2(0,bob)),tuck,lean,charge)
	var rod := Transform2D(0,mirror,0,offset)*staff
	draw_set_transform_matrix(rod)
	_shaft(tick)
	for side in [-1,1]:
		var grip := Vector2(26,-29+bob) if side>0 else Vector2(-23,-18-bob)
		var hold := Vector2(26,-33 if side>0 else -17)
		grip = grip.lerp(hold,grasp)
		var hand := Transform2D(0.1*side,Vector2(side,1)*0.49,0,grip)
		draw_set_transform_matrix(rod*hand)
		draw_texture(preload("res://dark_grip.png"),Vector2(-12,-13))
	draw_set_transform_matrix(rod)
	_crystal(tick)


func _shaft(tick: int) -> void:
	line(25,0,27,-55,INK,4)
	line(24,0,26,-55,ASH)
	for j in 5:
		var x := 29+roundi(sin(tick*0.3+j)*2)
		line(27,-49,x,-44+j*4,INK)
		draw_circle(Vector2(x,-44+j*4),1.5,VIOLET if j%2 else ASH)


func _crystal(tick: int) -> void:
	draw_circle(Vector2(27,-54),7+sin(tick*0.4),Color("bc84ff33"))
	poly([22,-54,27,-61,31,-54,27,-47],INK)
	poly([24,-54,27,-59,29,-54,27,-50],VIOLET)
	line(27,-57,27,-54,Color.WHITE,2)


func _mage_body(root: Transform2D,tuck: float,lean: Vector2,charge: float) -> void:
	# Folded wings, a hunched spine and a ragged train.
	for s in [-1,1]:
		draw_set_transform_matrix(root*Transform2D(0,Vector2(s,1),0,Vector2.ZERO))
		poly([1,-34,9,-53,19,-61,22,-52,21,-25,15,-9,11,-22,5,-12],INK)
		for j in 4:
			var x := 18-j*4
			poly([x,-57+j*5,x+2,-46+j*4,x-2,-16-j*2,x-5,-25],Color("322c45") if j%2 else BLACK)
			line(x,-57+j*5,x-4,-49+j*5,ASH)
		line(3,-21,8,-12,INK,6)
		line(8,-12,5+tuck,-5-tuck,ASH,3)
		line(5+tuck,-5-tuck,11,-tuck,INK,4)
		line(5+tuck,-5-tuck,12,-1-tuck,BONE)
	draw_set_transform_matrix(root.translated(lean))
	poly([-9,-40,8,-35,6,-20,14,-8,3,-12,-5,-5,-22,0,-13,-20],INK)
	poly([-8,-32,-3,-22,-13,-8,-6,-12,0,-24],NAVY)
	for i in 4:
		line(1,-38,-12+i*4,-55+i,INK,3)
		line(1,-39,-12+i*4,-55+i,ASH)
	for j in 4:
		var p := Vector2(-10+j*4,-42+abs(j-2)*2)
		draw_circle(p,3,INK)
		draw_circle(p,2,BONE)
		draw_rect(Rect2(p.x-1,p.y,2,1),INK)
	poly([-8,-38,1,-44,13,-39,17,-29,8,-26,-4,-30],ASH)
	poly([-6,-38,2,-41,12,-38,6,-34],BONE)
	poly([6,-33,13,-35,20,-25,21,-16,16,-24,7,-27],INK)
	line(13,-34,20,-23,ASH,2)
	draw_circle(Vector2(7,-34),4,INK)
	draw_circle(Vector2(7,-34),2,VIOLET)
	if charge>0:
		var pulse := charge*(0.55+0.45*pow(sin(PI*charge*2.5),2))
		var eye := Vector2(7,-34)
		for radius in [15,10,6]:
			draw_circle(eye,radius*pulse,Color(0.73,0.15,1,0.35*pulse))
		draw_line(eye-Vector2.RIGHT*12*pulse,eye+Vector2.RIGHT*12*pulse,Color("eaacff"),2)
		draw_circle(eye,2+pulse,Color("f1caff"))
	draw_circle(Vector2(8,-35),1,Color.WHITE)
