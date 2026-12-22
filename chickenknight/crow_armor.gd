extends RefCounted

const BODY := preload("res://crow_dark.png")
const INK := Color("10121c")
const CLOTH := Color("272a37")
const FOLD := Color("404452")
const STEEL := Color("727989")
const EDGE := Color("c4c9cf")
const HIDE := Color("755952")

# Coordinates relative to the top of the breastplate, shared by both poses.
static func torso(canvas: Node2D, origin: Transform2D, tint: Color, wind := false, bow := 0.0) -> void:
	canvas.draw_set_transform_matrix(origin)
	var plate := func(points: Array, color: Color):
		var vertices := PackedVector2Array()
		for i in range(0,points.size(),2):
			vertices.append(Vector2(points[i],points[i+1]))
		canvas.draw_colored_polygon(vertices,color*tint)
	var frame := 320 if wind else 0
	for side in [-1,1]:
		var x := -57 if side < 0 else 23
		canvas.draw_texture_rect_region(BODY,Rect2(x,21,35,64),Rect2(frame+79+x,101+(12 if wind else 0),35,64),tint)
	plate.call([-31,8,31,8,21,55,10,56,0,78,-10,56,-21,55],INK)
	plate.call([-26,11,26,11,17,49,0,69,-17,49],CLOTH)
	for side in [-1,1]:
		canvas.draw_set_transform_matrix(origin.scaled_local(Vector2(side,1)))
		# Layered mantle and hooked silver vambrace.
		plate.call([13,8,28,-4,41,-1,54,13,58,32,47,26,38,31,23,19],INK)
		plate.call([17,9,29,-2,40,1,51,13,54,23,39,18,33,23],FOLD)
		plate.call([27,7,42,10,54,23,40,18,34,24],CLOTH)
		plate.call([20,7,33,14,37,24,29,19,31,26,23,19],STEEL)
		plate.call([20,7,32,14,34,18,27,15],EDGE)
		plate.call([53,30,56,45,46,63,37,50,36,38,44,44],INK)
		plate.call([52,33,53,45,46,59,40,49,39,43,45,48],STEEL)
		plate.call([52,33,50,46,45,53,44,48],EDGE)
		plate.call([-21,36,17,10,21,15,-18,42],INK)
		plate.call([-20,36,17,12,19,15,-18,40],HIDE)
		plate.call([0,44,23,38,29,58,18,52,12,57],STEEL)
		plate.call([0,44,23,38,25,44,19,42,10,47],EDGE)
		plate.call([0,36,12,44,0,58],INK)
		plate.call([0,39,9,44,0,54],EDGE)
		plate.call([0,43,5,46,0,51],STEEL)
	canvas.draw_set_transform_matrix(origin)
	plate.call([-23,2,23,2,16,16,0,28,-18,15],INK)
	plate.call([-22,3,22,3,13,15,0,23,-17,13],FOLD)
	plate.call([-18,6,0,14,18,6,0,20],CLOTH)
	# Narrow the crop below the cheeks to exclude the original pauldrons.
	if bow > 0:
		canvas.draw_set_transform_matrix(origin.translated_local(Vector2(0,12*bow)))
	var top := 53 if not wind else 65
	canvas.draw_texture_rect_region(BODY,Rect2(-25,-27,50,26),Rect2(frame+54,top,50,26),tint)
	canvas.draw_texture_rect_region(BODY,Rect2(-20,-1,40,9),Rect2(frame+59,top+26,40,9),tint)
	canvas.draw_texture_rect_region(BODY,Rect2(-10,8,20,6),Rect2(frame+69,top+35,20,6),tint)
