extends "res://crow_art.gd"

const PoseClock:=preload("res://pose_clock.gd")
const RingArt := preload("res://mage_ring.gd")
const GRIP := preload("res://dark_grip.png")
const BURST := 4.25
const CRUMBLE := 6.05
const END := 7.8
const ORB := Vector2(27,-54)
const GLOW := Color("aa41ff")
var elapsed := 0.0
var side := 1.0
var height := 0.0
var shot := Vector2.ZERO
var zoom := Vector2.ONE
var witness := Vector2.ZERO
var retreat := Vector2.ZERO
var puffs: Array[Vector2] = []


func _ready() -> void:
	z_index = 4
	hide()


func cancel() -> void:
	hide()
	puffs.clear()


func begin(mage) -> void:
	var court = mage.get_parent().court
	var camera = court.get_node("Camera2D")
	shot = camera.position
	zoom = camera.zoom
	elapsed = 0
	side = mage.ring.facing
	height = mage.ring.lift
	puffs.clear()
	if mage.ring.active:
		for copy in mage.ring.copies:
			if not copy.visible:
				continue
			puffs.append(mage.to_local(copy.global_position)+Vector2.UP*(copy.height+26))
	mage.ring.stop(mage)
	mage.ring._lock(mage)
	witness = mage.player.position
	retreat = witness
	if witness.distance_to(mage.position)<68:
		# Keep the falling silhouette clear of the chick even beside a wall.
		var away: Vector2 = (witness-mage.position).normalized()
		if away.is_zero_approx():
			away = Vector2.DOWN
		for turn in [0,1,-1,2,-2,3]:
			var point: Vector2 = court.constrain(mage.position+away.rotated(turn*PI/3)*72)
			if point.distance_to(mage.position)>64:
				retreat = point
				break
	mage.player.facing_right = retreat.x<mage.position.x+side*15
	mage.player.get_node("Standing").flip_h = not mage.player.facing_right
	mage.player.modulate = Color.WHITE
	mage.player.get_node("Hitbox").hide()
	court.get_node("Owl").set_process_unhandled_key_input(false)
	mage.self_modulate = Color.WHITE
	mage.queue_redraw()
	show()
	queue_redraw()


func advance(mage,delta: float) -> void:
	elapsed += delta
	mage.player.position = witness.lerp(retreat,smoothstep(0.05,0.52,elapsed)).round()
	queue_redraw()
	if elapsed>=END:
		cancel()
		mage.hide()
		var court = mage.get_parent().court
		court.get_node("Owl").set_process_unhandled_key_input(true)
		court.get_node("HUD").show()
		court.get_node("HUD/Bars").queue_redraw()


func frame_camera(cam: Camera2D) -> void:
	var close := smoothstep(0.33,1.28,elapsed)
	var pull := smoothstep(2.6,4.12,elapsed)
	var wide := smoothstep(BURST,BURST+0.62,elapsed)
	var back := smoothstep(7.02,END,elapsed)
	var focus := Vector2(6*side,-27).lerp(ORB*Vector2(side,1),pull)
	focus.y -= 18*wide
	focus.y += 57*smoothstep(5.53,7.16,elapsed)
	cam.position = shot.lerp(global_position+focus,close).lerp(global_position+Vector2.UP*36,back).round()
	cam.zoom = zoom.lerp(Vector2.ONE*(2.45+pull*0.6-wide*1.38),close).lerp(Vector2.ONE,back)
	var shock := elapsed-BURST
	if shock>=0 and shock<0.23:
		cam.position += (Vector2(4*sin(shock*104),6*cos(shock*91))*(1-shock/0.23)).round()


func _draw() -> void:
	var t := PoseClock.sample(elapsed)
	if t<0.58:
		for p in puffs:
			RingArt.draw_puff(self,p+Vector2.UP*t*38,t/0.58)
	_fall(Transform2D(0,Vector2(side,1),0,Vector2.ZERO),t)


func _fall(mirror: Transform2D,t: float) -> void:
	var tick := PoseClock.frame(t)
	var drop := minf(1,t/0.42)
	var air := height*(1-drop*drop)
	var brace := smoothstep(0.26,0.72,t)
	var fall := smoothstep(1.56,2.15,t)
	var pull := smoothstep(2.64,3.96,t)
	var rod := mirror.translated_local(Vector2.UP*air)
	draw_set_transform_matrix(mirror.scaled_local(Vector2(1,0.27)))
	draw_circle(Vector2.ZERO,22*(1-pull),Color("090714ac"))
	if t<7.33:
		draw_circle(Vector2(25,0),8,Color("1a072699"))
	if pull<1:
		var angle := 0.4*brace+1.15*fall
		var pivot := Vector2(-8*brace-18*fall,-air-20*fall)
		var pos := pivot.lerp(ORB,pull)+Vector2(-9,-16)*sin(PI*pull)
		var scale_down := Vector2(1,1-0.24*brace)*(1-pull)
		var body := Transform2D(angle+pull*1.5,scale_down,0,pos)
		_mage_body(mirror*body,roundf(air*0.3),Vector2(0,5*brace),0)
		for flank in [-1,1]:
			var hand := Vector2(26,-29-air) if flank>0 else Vector2(-23,-18-air)
			var grip := Vector2(26,-26 if flank>0 else -15)
			hand = hand.lerp(grip,brace).lerp(Vector2(6+flank*13,-3),fall)
			hand = hand.lerp(ORB,pull)
			draw_set_transform_matrix(mirror*Transform2D(flank*0.12,Vector2(flank,1)*0.49*(1-pull),0,hand))
			draw_texture(GRIP,Vector2(-12,-13))
	if t<CRUMBLE:
		draw_set_transform_matrix(rod)
		_shaft(tick)
		_crystal(tick)
		if t>=2.42 and t<BURST:
			_absorb(t)
	else:
		draw_set_transform_matrix(mirror)
		_dissolve(t-CRUMBLE)
	if t>=BURST:
		draw_set_transform_matrix(mirror)
		_release(t-BURST,mirror)


func _absorb(t: float) -> void:
	var power := smoothstep(2.42,4.16,t)
	for i in 20:
		var u := clampf((t-2.42-i*0.032)/1.03,0,1)
		var p := Vector2(-25+i*2,-6).lerp(ORB,u)
		p.x += sin(u*TAU+i)*15*sin(PI*u)
		draw_rect(Rect2(p.round(),Vector2(3,3)),Color(VIOLET,sin(u*PI)))
	for i in 5:
		draw_circle(ORB,(32-i*5)*power,Color(GLOW,0.15))
	draw_circle(ORB,10*power,Color("f9daff"))
	draw_arc(ORB,6+42*(1-power),0,TAU,44,Color(VIOLET,power),2)


func _release(t: float,mirror: Transform2D) -> void:
	if t<0.75:
		var u := t/0.75
		draw_circle(ORB,54*(1-u),Color(GLOW,0.6*(1-u)))
		draw_circle(ORB,24*(1-u),Color("fff2ff"))
		draw_arc(ORB,10+104*sqrt(u),0,TAU,72,Color(VIOLET,1-u),4)
		for i in 36:
			var ray := Vector2.from_angle(i*TAU/36)
			var point := ORB+ray*(16+(60+i%6*12)*sqrt(u))
			draw_line(point,point-ray*(17-14*u),Color(GLOW if i%2 else Color.WHITE,1-u),3)
	for i in 7:
		var age := t-i*0.14
		if age<0 or age>2.2:
			continue
		var path := [0,-1,1,-2,2,-3,3][i] as int
		var p := ORB+Vector2(path*(23+age*22)*sin(minf(age,1)*PI/2)+sin(age*6+i)*6,-age*(75+i*3))
		var size := smoothstep(-0.1,0.24,age)
		draw_set_transform_matrix(mirror*Transform2D(0,Vector2.ONE*size,0,p.round()))
		_spirit(age,1-smoothstep(1.3,2.18,age))


func _spirit(t: float,alpha: float) -> void:
	var flap := [-9,-4,4,8,1,-5][floori(t*10)%6] as int
	var pale := Color("f7edff",alpha)
	var lilac := Color("d797ff",alpha)
	draw_circle(Vector2.ZERO,14,Color(GLOW,0.2*alpha))
	poly([-5,0,5,0,3,8,0,12,-3,8],lilac)
	for sign_x in [-1,1]:
		for j in 4:
			var tip := Vector2(sign_x*(18-j*2),flap+j*3)
			draw_line(Vector2(sign_x*3,j),tip,pale if j<2 else lilac,3)
	poly([-7,-8,-3,-5,3,-5,7,-8,6,0,0,5,-6,0],pale)
	for x in [-3,3]:
		draw_circle(Vector2(x,-1),2,Color("7435a1",alpha))
	poly([-1,1,1,1,0,4],Color("ffc266",alpha))


func _dissolve(t: float) -> void:
	# Break the shaft from the ground up, leaving the fractured orb until last.
	for i in 32:
		var orb := i>=25
		var base := ORB+Vector2((i%3-1)*3,(i-28)*1.5) if orb else Vector2(25+i*0.08,-i*2)
		var u := smoothstep(0.022*i,0.022*i+0.66,t)
		if u>=1:
			continue
		var p := base.lerp(Vector2(25+sin(i*4)*17,0),u)
		p.x += sin(i*3)*7*sin(PI*u)
		draw_rect(Rect2(p.round(),Vector2(4,3)),Color(VIOLET if orb else ASH,1-u))
		draw_rect(Rect2(p.round(),Vector2(2,2)),Color(GLOW if u>0 else INK,1-u))


