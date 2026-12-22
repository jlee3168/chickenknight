extends Node2D

const INK := Color("110f1b")
const VELVET := Color("25202e")
const FOLD := Color("413642")
const BRONZE := Color("93603a")
const GOLD := Color("dcaa57")
const LIGHT := Color("ffe5a1")
const COLORS := {
	"#":INK,"v":VELVET,"f":FOLD,"b":BRONZE,"g":GOLD,"+":LIGHT,
	"w":Color("fff5dc"),"s":Color("d5c9bb"),"a":Color("948791"),
	"r":Color("af4034"),"o":Color("e88e4e")
}
const HEAD := [
	".......+.......",
	"......bgb......",
	".g..#bgggb#..g.",
	".b##bg+ggbb##b.",
	"..bgfffffffbg..",
	"..g+gggrggg+g..",
	"..#bbgggggbb#..",
	"..#swwwwwwws#..",
	".#aswwwwwwwsa#.",
	".#swsswwwssws#.",
	".#sw##sws##ws#.",
	".#as#awwwa#sa#.",
	"..#sww+ggwws#..",
	"..#assbooass#..",
	"...#swabaws#...",
	"....aswwssa....",
	"....a.sws.a....",
	"......asa......",
	".......a......."
]
var clock := 0.0
@onready var court := get_parent()


const Portal := preload("res://branch_intro.gd")
const END := 7.8
const GATE_WAIT := 5.08
const ARRIVAL := 2.85
var departing := false
var arena := false
var escort := false
var from_shot := Vector2.ZERO
var from_zoom := Vector2.ONE
@onready var prompt := $"../Life/PriestPrompt"
var rise := 0
var book := Node2D.new()


func _ready() -> void:
	hide()
	add_child(book)
	book.draw.connect(_draw_book)


func reset() -> void:
	hide()
	prompt.hide()
	departing = false
	arena = false
	escort = false
	clock = 0


func appear(to_boss := false) -> void:
	$"../Player".evolutions.discover("foes","priest")
	arena = true
	escort = to_boss
	position = Vector2.ZERO
	if escort:
		var chick: Vector2 = $"../Player".position
		position = court.constrain(chick+Vector2(-86 if chick.x>=0 else 86,0))
		$"../Player".facing_right = position.x>chick.x
		$"../Owl".set_process_unhandled_key_input(false)
	_freeze_player()
	show()
	advance(0)


func _freeze_player() -> void:
	var cam := $"../Camera2D"
	from_shot = cam.position
	from_zoom = cam.zoom
	var p := $"../Player"
	p.set_physics_process(false)
	p.slash_left = 0
	p.get_node("Slash").queue_redraw()
	p._ground()
	p.orbit.hide()
	p.move(Vector2.ZERO,0)
	$"../HUD".hide()
	p.get_node("Hitbox").hide()


func depart() -> void:
	departing = true
	prompt.hide()
	_freeze_player()
	$"../Owl".set_process_unhandled_key_input(false)
	advance(GATE_WAIT)


func _departure_camera(camera: Camera2D) -> void:
	var chick: Vector2 = $"../Player".position
	var focus := smoothstep(GATE_WAIT,6.32,clock)
	var close := smoothstep(6.32,7.5,clock)
	var shot := (position+chick)*0.5+Vector2.UP*32
	var gap := (position-chick).abs()+Vector2(110,120)
	var fit := get_viewport_rect().size/gap
	var wide := minf(1.65,minf(fit.x,fit.y))
	camera.position = from_shot.lerp(shot,focus).lerp(chick+Vector2.UP*14,close).round()
	camera.zoom = from_zoom.lerp(Vector2.ONE*wide,focus).lerp(Vector2.ONE*2.35,close)


func near() -> bool:
	# Allow the initial blessing from the roguelike spawn at (0, 88).
	var start_hub:bool=court.room==court.Room.LOBBY and not court.gauntlet and not court.descent.enabled
	return position.distance_to($"../Player".position)<=(96 if start_hub else 76)


func interact() -> bool:
	if not visible or not prompt.visible:
		return false
	if not near() or departing or clock<(ARRIVAL if arena else GATE_WAIT):
		return false
	prompt.hide()
	if court.gauntlet:depart()
	elif court.patrons.enabled and court.stage<court.STAGES.size()-1:
		court.patrons.menu.open("hub" if court.stage==0 else "victory",-1,court.stage>0)
	else:$"../Route".offer_gifts()
	return true


func arena_camera(camera: Camera2D) -> void:
	if departing:
		_departure_camera(camera)
		return
	var focus := smoothstep(0,1,clock)
	var back := smoothstep(2.25,ARRIVAL,clock)
	if escort:
		var shot: Vector2 = (position+$"../Player".position)*0.5+Vector2.UP*38
		camera.position = from_shot.lerp(shot,focus).round()
		camera.zoom = from_zoom.lerp(Vector2.ONE*1.9,focus)
		return
	var gameplay: Vector2 = court._fight_camera(position)
	var zoom := camera.zoom
	camera.position = from_shot.lerp(Vector2.UP*38,focus).lerp(gameplay,back).round()
	camera.zoom = from_zoom.lerp(Vector2.ONE*2.1,focus).lerp(zoom,back)


func begin(chick: Vector2) -> void:
	$"../Player".evolutions.discover("foes","priest")
	position = Vector2(-86 if chick.x>=0 else 86,68)
	z_index = 2
	show()
	advance(0)


func closure() -> float:
	return smoothstep(3.65,4.56,clock)


func advance(elapsed: float) -> void:
	var previous := clock
	clock = elapsed
	var t := floorf(clock*12)/12
	rise = roundi(48*(1-smoothstep(1.0,2.12,t)))
	book.position = Vector2(3,roundf(-25-11*smoothstep(2.15,3.1,t)+2*sin(t*4)))
	book.modulate.a = smoothstep(2.08,2.7,t)
	book.queue_redraw()
	queue_redraw()
	if not departing and escort:
		if clock>=ARRIVAL:
			if court.patrons.enabled:court.patrons.menu.open("boss",-1,true)
			else:depart()
		return
	if not departing:
		var ready_at := ARRIVAL if arena else GATE_WAIT
		var p := $"../Player"
		z_index = 1 if p.position.y<position.y else 0
		if previous<ready_at and clock>=ready_at:
			$"../Owl".set_process_unhandled_key_input(true)
			p.set_physics_process(true)
			p.get_node("Hitbox").visible = $"../Owl".dev_mode
			$"../HUD".show()
			$"../HUD/Bars".queue_redraw()
		prompt.visible = clock>=ready_at and $"../Route".offers.is_empty()
		prompt.text = KeyboardOnly.hint("[ E ]","[ Y ]")+"   Receive blessing" if near() else "Approach the priest"
		if court.room==court.Room.LOBBY:
			prompt.visible = prompt.visible and not court.house.in_reach()
			prompt.text = KeyboardOnly.hint("[ E ]","[ Y ]")+"   Choose a blessing and begin" if near() else "Approach the priest to begin"
		if court.gauntlet and court.room==court.Room.LOBBY:prompt.text=KeyboardOnly.hint("[ E ]","[ Y ]")+"   Begin Gauntlet" if near() else "Approach the priest to begin"
		if court.descent.enabled:prompt.text=KeyboardOnly.hint("[ E ]","[ Y ]")+"   Choose a boon and descend" if near() else "Approach the priest"
		if court.gallery.near>=0 or court.keepsakes.near:prompt.hide()
		if arena:
			return
	if not arena:
		$"../Wasteland".queue_redraw()
	var fade := $"../Life/GateFade"
	fade.visible = clock>7.14
	fade.color = Color(1,0.92,0.66,smoothstep(7.14,7.71,clock))
	var sink := smoothstep(6.49,7.52,t)
	var sprite := $"../Player/Standing"
	if sink>0:
		var h := maxi(1,roundi(36*(1-sink)))
		sprite.region_enabled = true
		sprite.region_rect = Rect2(0,0,24,h)
		sprite.position.y = -h/2.0
		sprite.visible = h>1
		$"../Player/Shadow".hide()


func frame_camera(camera: Camera2D,chick: Vector2) -> void:
	if departing:
		_departure_camera(camera)
		return
	var focus := smoothstep(0,1,clock)
	var gate := smoothstep(2.55,3.65,clock)
	var departure := smoothstep(4.94,6.32,clock)
	var close := smoothstep(6.32,7.5,clock)
	var shot := (position+Vector2.UP*39).lerp(Vector2(position.x*0.42,-28),gate)
	shot = shot.lerp((position+chick)*0.5+Vector2.UP*29,departure).lerp(chick+Vector2.UP*14,close)
	camera.position = camera.position.lerp(shot,focus).round()
	var wide := minf(1.5,320.0/(absf(chick.y-position.y)+112))
	camera.zoom = Vector2.ONE*lerpf(1,lerpf(lerpf(2.15,1.48,gate),wide,departure),focus)
	camera.zoom = camera.zoom.lerp(Vector2.ONE*2.35,close)
	var impact := clock-4.56
	if impact>=0 and impact<0.24:
		camera.position.y += roundf(5*cos(impact*96)*(1-impact/0.24))


func box(x: int,y: int,w: int,h: int,c: Color) -> void:
	if y+rise<=0:
		draw_rect(Rect2(x,y,w,mini(h,1-y-rise)),c)


func _draw() -> void:
	Portal.draw_seal(self,Vector2.ZERO,clock-0.32)
	if not arena or departing:
		_draw_magic()
		Portal.draw_seal(self,to_local($"../Player".global_position),clock-5.55)
	if rise>=48:
		return
	var tick := floori(clock*8)
	var breath := 1 if tick%28 < 10 else 0
	draw_set_transform(Vector2.ZERO,0,Vector2(1,0.28))
	draw_circle(Vector2.ZERO,33,Color("09081399"))
	draw_set_transform(Vector2(0,rise*2),0,Vector2(2,2))
	# Floor-length vestments, pleats and the central stole.
	for j in 26:
		var w := 9+floori(5*pow(j/25.0,3))
		box(-w,-25+j,2*w+1,1,INK)
		for side in [-1,1]:
			box(side*(w-3)-1,-25+j,3,1,VELVET)
			box(side*(w-5),-25+j,1,1,FOLD)
		box(-2,-25+j,5,1,BRONZE)
		box(-1,-25+j,3,1,VELVET)
	for y in [-16,-10,-4]:
		box(-1,y,3,2,BRONZE)
		box(0,y,1,1,LIGHT)
	# Heavy, gold-edged shoulder mantle.
	for x in range(-13,14):
		var top := -31+floori(x*x/17.0)+breath
		var hem := -17-floori(abs(x)*0.37)+breath
		box(x,top,1,hem-top+2,INK)
		box(x,top+1,1,hem-top-1,VELVET)
		box(x,hem,1,1,GOLD if x%3 else BRONZE)
		if x%3==0:
			box(x,top+2,1,2,FOLD)
	# Wrapped processional staff and hanging black cloth.
	box(-17,-43,3,44,INK)
	box(-16,-43,1,43,BRONZE)
	for y in range(-38,-14,3):
		box(-17,y,3,1,FOLD)
	box(-24,-40,17,3,INK)
	box(-24,-40,17,1,BRONZE)
	for x in range(-7,8):
		var bottom := -31-floori(x*x/7.0)
		box(-16+x,bottom-3,1,4,INK)
		box(-16+x,bottom-2,1,1,FOLD)
		box(-16+x,bottom,1,1,BRONZE)
	for j in 6:
		var w := mini(j,5-j)
		box(-16-w,-46+j,2*w+1,1,BRONZE)
		box(-16,-46+j,1,1,LIGHT)
	box(-18,-19,6,4,INK)
	box(-17,-19,4,2,COLORS.s)
	box(-16,-17,3,1,COLORS.a)
	# Silver-white plumage and a slow blink.
	for row in HEAD.size():
		for col in HEAD[row].length():
			var key: String = HEAD[row][col]
			if key == ".":continue
			if tick%37==0 and row==11 and col in [4,5,9,10]:
				key = "s"
			box(col-7,row-39+breath,1,1,COLORS[key])
	if court.patrons.voice>=0:
		var ink:=preload("res://patron_book.gd").tint(court.patrons.voice)
		for eye in [-2,3]:
			var at:=Vector2(eye,-28+breath)
			draw_circle(at,4,Color(ink,0.25))
			draw_circle(at,2,Color(ink,0.55))
			box(eye-1,-29+breath,2,2,ink)
			box(eye,-29+breath,1,1,Color.WHITE)
	box(-1,-20+breath,3,3,BRONZE)
	box(0,-20+breath,1,2,LIGHT)
	# A votive carried in the folded wing.
	box(5,-16,7,3,INK)
	box(5,-16,7,1,GOLD)
	box(7,-20,2,4,COLORS.s)
	box(6,-19,1,2,COLORS.w)
	box(6,-15,4,1,COLORS.a)
	if rise>21:
		return
	draw_circle(Vector2(8,-21),6+tick%3,Color("ffa13522"))
	box(7,-23,2,3,COLORS.o)
	box(7+tick%2,-24,1,2,GOLD)
	box(7,-22,1,2,LIGHT)


func _draw_magic() -> void:
	var t := floorf(clock*12)/12
	var gate := Vector2(0,-108+closure()*91)-position
	var chick := to_local($"../Player".global_position)
	for phase in range(1 if arena or clock>=GATE_WAIT else 0,2):
		var age := t-(2.8 if phase==0 else 5.12)
		if age<0 or age>2.5:
			continue
		var end := gate if phase==0 else chick
		var power := smoothstep(0,0.4,age)*(1-smoothstep(1.8,2.5,age))
		if phase==0:
			power *= 1-smoothstep(4.56,GATE_WAIT,clock)
		for i in 3:
			var from := book.position
			for j in range(1,29):
				var u := j/28.0
				if u>smoothstep(0,0.72,age):
					break
				var p := book.position.lerp(end,u)
				p.y -= sin(u*PI)*(38+13*i)
				p.x += sin(u*PI)*sin(15*u+t*7+i)*8
				draw_line(from,p,Color(GOLD,0.21*power),5)
				draw_line(from,p,Color(LIGHT,0.93*power),1)
				if (j+floori(t*18)+i)%6==0:
					draw_rect(Rect2(p-Vector2.ONE,Vector2(3,3)),Color(Color.WHITE,power))
				from = p
		if phase==0 and age>0.68:
			for i in 5:
				draw_line(gate+Vector2(-49,i),gate+Vector2(49,i),Color(GOLD,power*0.7),2)
			for i in range(-3,4):
				var base := gate+Vector2(i*15,0)
				draw_line(base,base+Vector2.UP*minf(62,closure()*92),Color(LIGHT,power),2)
				draw_circle(base,5,Color(GOLD,0.6*power))
			draw_arc(gate,19,0,TAU,32,Color(LIGHT,power),2)
			for i in 6:
				var ray := Vector2.from_angle(i*PI/3+t)
				draw_line(gate+ray*18,gate+ray.rotated(2*PI/3)*18,Color(LIGHT,power),1)


func _draw_book() -> void:
	var t := floorf(clock*12)/12
	var turn := smoothstep(2.1,3.26,t)+smoothstep(4.8,5.8,t)
	var width := cos(TAU*turn)
	book.draw_circle(Vector2.ZERO,26,Color("ffd06425"))
	book.draw_set_transform(Vector2.ZERO,sin(turn*TAU)*0.28,Vector2(maxf(0.08,absf(width)),1))
	for side in [-1,1]:
		var x := -18 if side<0 else 0
		book.draw_rect(Rect2(x,-10,18,23),INK)
		book.draw_rect(Rect2(x+1,-9,16,21),GOLD)
		book.draw_rect(Rect2(x+2,-8,14,19),Color("673443"))
		if width<0:
			book.draw_circle(Vector2(x+9,1),4,GOLD,false,1)
			continue
		book.draw_rect(Rect2(x+2,-9,14,18),LIGHT)
		for j in 5:
			book.draw_rect(Rect2(x+4,-6+j*3,7+(j*5)%4,1),BRONZE)
	book.draw_line(Vector2(0,-10),Vector2(0,13),BRONZE,2)
	if width>0:
		var page := cos(TAU*t*1.5)
		book.draw_colored_polygon([Vector2(0,-9),Vector2(15*page,-12),Vector2(15*page,6),Vector2(0,10)],Color("fff7d4"))
		book.draw_line(Vector2(15*page,-12),Vector2(15*page,6),GOLD,1)
