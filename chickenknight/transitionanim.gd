extends RefCounted

const KNEEL := preload("res://kneel.png")
const Ground := preload("res://floor_metric.gd")
const BLADE := preload("res://black_scimitar.png")
const REVEAL := preload("res://owl_reveal.png")
const CROW := preload("res://crow.png")
const DARK_CROW := preload("res://crow_dark.png")
const DARK_GRIP := preload("res://dark_grip.png")
const CAPE := preload("res://loose_cape.png")
const HELM := preload("res://fallen_helm.png")
const UNCLASP := 1.28
const UNMASK := 1.84
const TORSO := preload("res://crow_torso.png")
const SPAN := preload("res://eagle_span.png")
const FLAP := preload("res://crow_flap.png")
const THROW := 0.38
const DRAW_START := 3.32
const CLEAR := DRAW_START + 3.6
const UNCROSS := CLEAR + 0.82
const DOWNBEAT := UNCROSS + 0.24
const RISE := UNCROSS + 0.16
const DURATION := UNCROSS + 2.41


static func framing(t: float) -> float:
	return smoothstep(0, 0.75, t) * (1.0 - smoothstep(DURATION - 0.75, DURATION, t))


static func _darken(t: float) -> Color:
	return Color(1, 1, 1, smoothstep(UNMASK + 0.24, 2.74, t))


static func _hand(owl: Node2D, pos: Vector2, t: float) -> void:
	owl.draw_texture(owl.WING_GRIP, pos)
	owl.draw_texture(DARK_GRIP, pos, _darken(t))


static func overhead(t: float) -> float:
	return smoothstep(DRAW_START - 0.17, CLEAR - 0.55, t) * (1.0 - smoothstep(UNCROSS + 0.45, RISE + 1.35, t))


static func wing_frame(t: float) -> int:
	var open := smoothstep(DRAW_START, CLEAR - 0.22, t)
	var fold := smoothstep(UNCROSS + 0.48, RISE + 1.12, t)
	return roundi(23 * open * (1 - fold))


static func _draw_span(owl: Node2D, t: float, frame: int) -> void:
	var index := wing_frame(t)
	var sheet := SPAN
	if t >= UNCROSS and t < UNCROSS + 0.48:
		sheet = FLAP
		index = clampi(floori((t - UNCROSS) * 25), 0, 11)
	var wing := Rect2((index % 6) * 224, floori(index / 6.0) * 208, 224, 208)
	var bow := _bow(t)
	for side in [-1.0, 1.0]:
		var root := Vector2(8 * bow + 25 * side, -87 + 31 * bow)
		owl.draw_set_transform(root.round(), 0, Vector2(side, 1))
		owl.draw_texture_rect_region(sheet, Rect2(0, -130, 224, 208), wing)
	owl.draw_set_transform(Vector2.ZERO)
	var up := smoothstep(2.74, DRAW_START, t) * (1 - smoothstep(CLEAR, RISE, t))
	var pose := roundi(5 * up) if t < RISE else 6 + frame
	owl.draw_texture_rect_region(TORSO, Rect2(-79, -180, 160, 184), Rect2(pose * 160, 0, 160, 184))


static func _bow(t: float) -> float:
	return smoothstep(0.42, 1.28, t) * (1.0 - smoothstep(RISE, RISE + 1.12, t))


static func _blade_tilt(t: float) -> float:
	var cross := smoothstep(CLEAR, CLEAR + 0.23, t)
	var spread := smoothstep(UNCROSS, UNCROSS + 0.53, t)
	var settle := smoothstep(UNCROSS + 0.61, DURATION - 0.75, t)
	return lerpf(2.31, 2.50, cross) - 3.16 * spread + settle


static func _axe_pose(owl: Node2D, t: float) -> Transform2D:
	var wind := smoothstep(0, 0.21, t)
	var toss := smoothstep(0.21, THROW, t)
	var flight := maxf(0, t - THROW)
	var pos := Vector2(0, -30) + Vector2(18, -22) * wind + Vector2(-58, -22) * toss
	pos += Vector2(-615 * flight, -215 * flight + 440 * flight * flight)
	var tilt := lerp_angle(owl.start_angle, -0.86, wind) + 3.8 * toss + flight * 11
	return Transform2D(tilt, pos)


static func _grip(owl: Node2D, hand: float, t: float) -> Vector2:
	var release := _axe_pose(owl, clampf(t, 0, THROW)) * Vector2(hand * 15, 0)
	if t <= THROW:
		return release
	var bow := _bow(t)
	var rest := Vector2(8 * bow + hand * 56, -42 + 23 * bow)
	var mouth := Vector2(9, -70)
	if t < DRAW_START:
		var reach := rest.lerp(mouth + Vector2(hand * 10, -5), smoothstep(2.74, DRAW_START, t))
		return release.lerp(reach, smoothstep(THROW, 0.83, t))
	var pull := smoothstep(DRAW_START, CLEAR, t)
	var length := roundf(20 + 112 * pull)
	var curve := clampf((length - 35) / 95, 0, 1)
	var contact := Vector2(length - 18, 8 * curve - 39 * pow(curve, 3)).rotated(_blade_tilt(t))*Ground.OWL_REACH
	var separation := 10 * (1 - smoothstep(0, 0.32, pull)) - 5 * smoothstep(0.22, 0.8, pull)
	var grip := mouth + Vector2(hand * (separation - contact.x), -contact.y)
	grip = grip.lerp(Vector2(hand * 44, -138), smoothstep(CLEAR, CLEAR + 0.23, t))
	grip = grip.lerp(Vector2(hand * 74, -89 + 31 * bow), smoothstep(UNCROSS, UNCROSS + 0.53, t))
	return grip.lerp(rest, smoothstep(UNCROSS + 0.61, DURATION - 0.75, t))


static func _throw_axe(owl: Node2D, t: float) -> void:
	var pose := _axe_pose(owl, t)
	owl.draw_set_transform(pose.origin.round(), pose.get_rotation())
	owl.draw_texture_rect(owl.HALBERD,Rect2(Vector2(-42,-34)*owl.AXE_SCALE,owl.HALBERD.get_size()*owl.AXE_SCALE),false)
	if t < THROW:
		for hand in [-1, 1]:
			_hand(owl, Vector2(hand * 15 - 12, -13), t)
	owl.draw_set_transform(Vector2.ZERO)


static func draw_blade(layer: Node2D, length := 132.0, anchor := -18.0) -> void:
	var dest := Rect2(Vector2(anchor,-38)*Ground.OWL_REACH,Vector2(length,64)*Ground.OWL_REACH)
	layer.draw_texture_rect_region(BLADE,dest,Rect2(0,0,length,64))


static func _draw_swords(owl: Node2D, t: float) -> void:
	var visible_length := roundf(20 + 112 * smoothstep(DRAW_START, CLEAR, t))
	var tilt := _blade_tilt(t)
	for hand in [-1.0, 1.0]:
		var grip := _grip(owl, hand, t)
		owl.draw_set_transform(grip.round(), hand * tilt, Vector2(hand, 1))
		if t >= DRAW_START:
			draw_blade(owl,visible_length)
		_hand(owl, Vector2(-12, -13), t)
		owl.draw_set_transform(Vector2.ZERO)


static func _downwash(owl: Node2D, age: float) -> void:
	if age < 0 or age >= 0.95:
		return
	var tick := floorf(age * 12) / 12
	for i in 28:
		var u := tick / (0.58 + (i % 5) * 0.09)
		if u >= 1.0:
			continue
		var side := -1 if i % 2 == 0 else 1
		var travel := 1.0 - (1.0 - u) * (1.0 - u)
		var ground := Vector2(side * (30 + i % 7 * 9 + travel * (100 + i % 4 * 26)), sin(i * 7.1) * (7 + travel * 25))
		var chip := ground + Vector2.UP * (4 * u * (1 - u) * (15 + i % 6 * 9))
		var size := 4 + i % 4 * 2
		var fade := 1.0 - smoothstep(0.6, 1.0, u)
		owl.draw_rect(Rect2(ground.round(), Vector2(19, 5)), Color(0.74, 0.65, 0.53, 0.34 * fade))
		owl.draw_rect(Rect2(chip.round(), Vector2(size, size - 1)), Color(0.41, 0.39, 0.47, fade))
		owl.draw_rect(Rect2(chip.round(), Vector2(size, 2)), Color(0.81, 0.76, 0.67, fade))


static func draw(owl: Node2D, t: float) -> void:
	var focus := framing(t)
	var bow := _bow(t)
	var frame := roundi(6 * bow)
	var burst := t - UNCROSS
	owl.draw_rect(Rect2(-2000, -2000, 4000, 4000), Color(0.025, 0.02, 0.06, 0.52 * focus))
	owl.draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.27))
	owl.draw_circle(Vector2.ZERO, 45, Color("08070eb0"))
	owl.draw_set_transform(Vector2.ZERO)
	_draw_reveal(owl, t, frame)
	_downwash(owl, t - DOWNBEAT)
	if t < 1.4:
		_throw_axe(owl, t)
	if t >= THROW:
		_draw_swords(owl, t)
	if burst >= 0 and burst < 0.84:
		var u := burst / 0.84
		var center := Vector2(0, -88)
		owl.draw_circle(center, 8 + 98 * sqrt(u), Color(1, 0.86, 0.4, 0.9 * (1 - u)), false, 3)
		for i in 36:
			var ray := Vector2.from_angle(i * 2.4)
			var point := center + ray * (8 + u * (80 + i % 7 * 17)) + Vector2.DOWN * 70 * u * u
			owl.draw_line(point.round(), (point + ray * (1 - u) * 16).round(), Color(1, 0.82, 0.41, 1 - u), 2)
		if burst < 0.08:
			owl.draw_rect(Rect2(-2000, -2000, 4000, 4000), Color(1, 0.94, 0.68, 0.45 * (1 - burst / 0.08)))

static func _draw_reveal(owl: Node2D, t: float, frame: int) -> void:
	var src := Rect2(frame * 128, 0, 128, 148)
	var dest := Rect2(-63, -144, 128, 148)
	if t < UNCLASP:
		owl.draw_texture_rect_region(KNEEL, dest, src)
		return

	# The loose cloth travels behind the shoulders as the folded wings appear.
	var cloth := (t - UNCLASP) / 1.05
	if cloth < 1.0:
		var flutter := floorf(cloth * 16) / 16
		var center := Vector2(-169 * flutter, -36 - 38 * sin(PI * flutter))
		owl.draw_set_transform(center.round(), -flutter * 1.3)
		var strip := Rect2(floori(cloth * 9) * 156, 0, 156, 112)
		owl.draw_texture_rect_region(CAPE, Rect2(-78, -56, 156, 112), strip,
			Color(1, 1, 1, 1 - smoothstep(0.65, 1, cloth)))
		owl.draw_set_transform(Vector2.ZERO)
	if t < UNMASK:
		owl.draw_texture_rect_region(REVEAL, dest, src)
	elif t >= 2.74 and t < RISE + 1.12:
		_draw_span(owl, t, frame)
	else:
		# Frames 7–15 unfurl the crest, then 6–0 carry it through the rise.
		var plume := mini(8, int((t - UNMASK) * 16))
		var pose := 7 + plume if frame == 6 else frame
		var crow_src := Rect2(pose * 160, 0, 160, 184)
		var crow_dest := Rect2(-79, -180, 160, 184)
		owl.draw_texture_rect_region(CROW, crow_dest, crow_src)
		owl.draw_texture_rect_region(DARK_CROW, crow_dest, crow_src, _darken(t))

	# Start at the bowed helmet socket, then bounce once beside the owl.
	var fall := maxf(0, t - UNMASK)
	if t < 2.93:
		var u := minf(fall / 0.62, 1)
		var bounce := clampf((fall - 0.62) / 0.26, 0, 1)
		var pos := Vector2(9 + 105 * u + 16 * bounce, -65 - 110 * u + 165 * u * u - 13 * sin(PI * bounce))
		owl.draw_set_transform(pos.round(), 4.1 * u + 0.6 * bounce)
		owl.draw_texture(HELM, Vector2(-25, -17), Color(1, 1, 1, 1 - smoothstep(2.75, 2.93, t)))
		owl.draw_set_transform(Vector2.ZERO)
