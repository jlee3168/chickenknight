extends RefCounted

const OWL := preload("res://owl.png")
const CrowArmor := preload("res://crow_armor.gd")


static func draw(layer: Node2D,body: Transform2D,owl: bool,v: int,
		opacity := 1.0,spread := 1.0,bow := 0.0) -> void:
	layer.draw_set_transform_matrix(body)
	var ink := Color("17171f",opacity)
	var armor := Color("c6bca6") if owl else Color("202330")
	var trim := Color("c69b55") if owl else Color("62667b")
	var cloth := Color("b8b6b2") if owl else Color("181c27")
	armor.a = opacity
	trim.a = opacity
	cloth.a = opacity
	if owl:
		var height := roundf(lerpf(108,148,spread))
		layer.draw_texture_rect_region(OWL,Rect2(-63,-77,128,height),Rect2((v*2)*128,0,128,height),Color("cac1af",opacity))
		for j in range(4,-1,-1):
			var w := 21-j*2
			var y := -26+j*9
			layer.draw_colored_polygon([Vector2(-w,y),Vector2(0,y+4),Vector2(w,y),Vector2(w,y+8),Vector2(0,y+15),Vector2(-w,y+8)],armor.darkened(0.08*(j+v%2)))
			layer.draw_line(Vector2(-w,y+8),Vector2(0,y+15),trim,2)
			layer.draw_line(Vector2(w,y+8),Vector2(0,y+15),trim,2)
	else:
		layer.draw_texture_rect_region(CrowArmor.BODY,Rect2(-31,20,64,48),Rect2(48,136,64,48),Color("898391"))
		CrowArmor.torso(layer,body.translated_local(Vector2(0,-36)),Color("aaa3a6"))
	for s in [-1,1]:
		var arm := body * Transform2D(s*lerpf(0.12,0.25+posmod(v*3+s,5)*0.31,spread),Vector2(s*29 if owl else s*40,-19))
		layer.draw_set_transform_matrix(arm)
		for k in 4:
			var end := Vector2(k*6-10,25+v*3+posmod(k+v,3)*6)
			layer.draw_line(Vector2(k*4-6,0),end,ink,8)
			layer.draw_line(Vector2(k*4-6,0),end,cloth,5)
		layer.draw_rect(Rect2(-12,-8,24,14),armor)
		layer.draw_rect(Rect2(-12,-8,24,3),trim)
		if (v+s)%2==0:layer.draw_rect(Rect2(-7,-13,14,5),trim)
	# Turn each mask independently and vary the bill, crest and visor.
	var head := body*Transform2D((v-2)*0.38*spread+bow,Vector2((v-2)*3,-41))
	layer.draw_set_transform_matrix(head)
	var bill := 7+v*2 if owl else 17+v*3
	var face := Color("ded5bf") if owl else Color("303546")
	face.a = opacity
	for j in 4:
		var tip := Vector2(-20-j*3,-14+5*j-v*2)
		layer.draw_line(Vector2(-6,0),tip,ink,7)
		layer.draw_line(Vector2(-6,0),tip,cloth,4)
	layer.draw_rect(Rect2(-14,-13,28,25),ink)
	layer.draw_rect(Rect2(-12,-16,22,8),armor)
	layer.draw_rect(Rect2(-14,-10,26,16),face)
	layer.draw_rect(Rect2(-11,-5,24,8),ink)
	layer.draw_rect(Rect2(2,-3,8,2),trim)
	layer.draw_colored_polygon([Vector2(9,0),Vector2(11+bill,6),Vector2(8+bill,11),Vector2(8,6)],trim)
	if v%2==0:
		layer.draw_rect(Rect2(-15,-12,30,4),trim)
		layer.draw_line(Vector2(-8,-11),Vector2(-16,-21),armor,5)
	else:
		layer.draw_rect(Rect2(-13,-14,10,24),armor)
		layer.draw_rect(Rect2(-12,-9,5,5),trim)


