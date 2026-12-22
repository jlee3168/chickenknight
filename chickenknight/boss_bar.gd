extends RefCounted

static func paint(canvas: Control, title: String, health: float, maximum := 100.0, lift := 0) -> void:
	var inset := roundi(canvas.size.x * 0.10)
	var y := roundi(canvas.size.y * 0.89)-lift
	var width := roundi(canvas.size.x) - 2 * inset
	label_text(canvas, title, Vector2(inset, y - 8), 15)
	meter(canvas,Rect2(inset,y,width,5),health,maximum)

static func meter(canvas:Control,track:Rect2,health:float,maximum:float):
	var width:=track.size.x
	canvas.draw_rect(track.grow(2), Color("100c0b"))
	canvas.draw_rect(track.grow(1), Color("a18558"))
	canvas.draw_rect(track, Color("281a19"))
	track.size.x = roundf(width * clampf(health / maximum, 0, 1))
	if track.size.x > 0:
		canvas.draw_rect(track, Color("68141b"))
		track.size.y = 4
		canvas.draw_rect(track, Color("a92229"))
		track.size.y = 1
		canvas.draw_rect(track, Color("de6550"))


static func label_text(canvas: Control, label: String, pos: Vector2, font_size: int) -> void:
	canvas.draw_string_outline(ThemeDB.fallback_font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color("120e15"))
	canvas.draw_string(ThemeDB.fallback_font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("ffe5af"))
