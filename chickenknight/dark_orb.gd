extends Node2D

const INK:=Color("10081d")
const PINK:=Color("ff5cad")
var tick:=-1

func _process(_delta:float) -> void:
	var frame:=floori(get_parent().clock*10)
	if tick!=frame:
		tick=frame
		queue_redraw()

func _draw() -> void:
	var phase:=tick*PI/16
	draw_set_transform(Vector2.ZERO,0,Vector2(1,0.5))
	draw_circle(Vector2.ZERO,23,Color("120921ce"))
	draw_arc(Vector2.ZERO,21,0,TAU,24,Color("9b3378"),2)
	for i in 6:
		var at:=(Vector2.from_angle(phase/4+i*TAU/6)*21).round()
		draw_rect(Rect2(at-Vector2.ONE*2,Vector2.ONE*4),PINK)
	draw_set_transform(Vector2(0,-30+roundf(3*sin(phase))))
	for i in 5:
		draw_circle(Vector2.ZERO,29-3*i+2*sin(phase),Color("e628a314"))
	for y in range(-7,8):
		var w:=roundi(sqrt(54-y*y))
		draw_rect(Rect2(-w*2,2*y,4*w,2),PINK)
		if abs(y)<7:draw_rect(Rect2(2-2*w,2*y,4*w-4,2),INK)
	draw_rect(Rect2(-7,-1,14,2),Color("833873"))
	draw_rect(Rect2(-4,-3,8,6),PINK)
	draw_rect(Rect2(-1,-4,2,8),Color("ffefdc"))
	for i in 8:
		var t:=(tick+7*i)%24
		var pos:=Vector2(roundf(19*sin(i*4+t*0.1)),22-2*t)
		draw_rect(Rect2(pos,Vector2(2,2)),PINK if t<17 else Color("85307c"))
