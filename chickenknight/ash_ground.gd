extends Node2D

const Court := preload("res://courtyard.gd")
const CHAR := Color("1c1b23")
const DUST := Color("898585")
var rng := RandomNumberGenerator.new()


func _draw() -> void:
	rng.seed = 831
	draw_rect(Rect2(-2400,-1200,4800,3600),Color("48454b"))
	# Broken paving and drifts of ash share the dungeon floor's 2:1 grid.
	for row in range(-2,53):
		for col in range(-10,11):
			var p := Court.FLOOR * Vector2(col+row%2, -col) + Vector2(0,48*floori(row/2.0))
			var t := clampf(0.95-absf(p.x)/440,0,1)
			var stone := Color("3a373f").lerp(Color("807b7b"), t*0.78+rng.randf_range(0,0.18))
			var a := Vector2(48,0)
			var b := Vector2(0,24)
			draw_colored_polygon(PackedVector2Array([p-a,p-b,p+a,p+b]),stone)
			if rng.randf()<0.48:
				draw_line(p-a,p-b,Color("b8b1a52b"),2)
				draw_line(p-b,p+a,Color("16141b35"),2)
			if rng.randf()<0.31:
				draw_polyline(PackedVector2Array([p-a,p+Vector2(-19,3),p+Vector2(-8,-3),p+Vector2(10,3)]),Color("302a323e"),2)
			for k in 8:
				var point := p+Vector2(rng.randi_range(-40,40),rng.randi_range(-18,18))
				draw_rect(Rect2(point,Vector2(rng.randi_range(2,15),rng.randi_range(1,3))),Color("dad5c61c") if k%2 else Color("201c252c"))
	# Low clouds of soot, tracks and splintered timbers along both flanks.
	for i in 330:
		var p := Vector2(rng.randi_range(-720,720),rng.randi_range(10,1100))
		var r := rng.randi_range(12,73)
		draw_set_transform(p,0,Vector2(1,0.44))
		draw_circle(Vector2.ZERO,r,Color("c6c2b616") if i%3 else Color("140f191c"))
	draw_set_transform(Vector2.ZERO)
	for i in 2000:
		var side := 1 if i%2 else -1
		var p := Vector2(side*rng.randi_range(56,680),rng.randi_range(8,1120))
		var size := rng.randi_range(2,9)
		if absf(p.x)<135:size=3
		draw_rect(Rect2(p,Vector2(size*2,size)),Color("25232c96"))
		draw_rect(Rect2(p+Vector2(2,-2),Vector2(size,size/2)),DUST)
	for i in 78:
		var p := Vector2((1 if i%2 else -1)*rng.randi_range(161,620),rng.randi_range(40,1100))
		var end := p+Vector2.from_angle(rng.randf_range(0,TAU))*rng.randi_range(22,85)
		draw_line(p,end,CHAR,rng.randi_range(3,9))
		draw_line(p+Vector2.UP*2,end+Vector2.UP*2,Color("68514a"),2)
	_castle()
	for s in [-1,1]:
		for y in [290,650,1030]:
			var foot := Vector2(s*rng.randi_range(375,468),y+s*48)
			_ruin(foot,s)


func _ruin(p: Vector2, side: int) -> void:
	var beam := Vector2(side*61,-184)
	for j in 5:
		var start := p+Vector2(side*j*22,11*j)
		var end := start+beam*rng.randf_range(0.43,1.24)
		draw_line(start,end,CHAR,19)
		draw_line(start-Vector2(side*8,0),end-Vector2(side*8,0),Color("46383a"),3)
	draw_line(p+Vector2(-65*side,9),p+beam,CHAR,14)
	draw_line(p+Vector2(-26*side,-76),p+Vector2(159*side,17),CHAR,16)
	draw_line(p+Vector2(-26*side,-80),p+Vector2(159*side,13),Color("62463f"),3)


func _castle() -> void:
	for side in [-1,1]:
		for i in 23:
			var p := Vector2(side*(110+i*48),i*24)
			var h := rng.randi_range(7,12)
			for j in h:
				var q := p-Vector2(0,j*18)
				var up := Vector2(0,-18)
				var next := Vector2(side*48,24)
				var c := Color("292832").lightened(rng.randf_range(0,0.075))
				draw_colored_polygon(PackedVector2Array([q,q+up,q+up+next,q+next]),c)
				draw_line(q,q+next,CHAR,2)
				draw_line(q,q+up,CHAR,1)
			if i%3==0:
				draw_rect(Rect2(p-Vector2(9,187),Vector2(18,192)),CHAR)
		for col in [0,1]:
			var center := Vector2(side*(164+232*col),36+col*113)
			draw_set_transform(center)
			draw_rect(Rect2(-67,-448,134,443),CHAR)
			for j in 24:
				for k in 4:
					var c := Color("22212b").lightened(rng.randf_range(0,0.06))
					draw_rect(Rect2(-63+k*32,-22-j*18,30,16),c)
			for h in [30,123,263,391]:
				draw_rect(Rect2(-75,-h,150,16),CHAR)
				draw_rect(Rect2(-75,-h,150,3),Color("575361"))
			for j in [-1,1]:
				draw_rect(Rect2(j*28-5,-196,10,44),Color("0f1017"))
				draw_rect(Rect2(j*28-2,-190,3,33),Color("cf6b36"))
			draw_set_transform(Vector2.ZERO)
