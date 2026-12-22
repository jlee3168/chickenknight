extends Control

const HATCH := 1.52
const WHITE := 2.54
const END := 3.03
const SHELL := Color("fff0c2")
const SHADOW := Color("bb7d55")
const CRACK := Color("55333b")
@onready var court := get_node("../..")
const Birds := preload("res://hatchlings.gd")
var death_screen:=preload("res://death_screen.gd").new()
var records:=preload("res://record_book.gd").new()
var heat_menu:=preload("res://heat_menu.gd").new()
var menu:=preload("res://character_menu.gd").new()
var title := true
var egg := 0
var bonus_lives := 0
var phoenix_lives := 0
var time := 0.0
var checkpoint := 0
var retry_boss := false
var retry_time:=0.0
var won := false
var failed:=false
var restored := false
var dev := false
var from_death := false


func _ready() -> void:
	add_child(menu)
	add_child(heat_menu)
	add_child(records)
	add_child(death_screen)
	move_child(menu,0)
	$Play.pressed.connect(_play)


func _play() -> void:
	if court.heat.unlocked and menu.valid_seed():
		heat_menu.open()
	else:new_run()


func show_title() -> void:
	title=true
	won=false
	court.heat.read_profile()
	heat_menu.hide()
	menu.show()
	menu.characters(false)
	court.process_mode = Node.PROCESS_MODE_DISABLED
	set_process(false)
	$Play.show()
	$Play.grab_focus()
	queue_redraw()


func new_run(gauntlet:=false,descent:=false,gods:=false,dev_room:=0) -> void:
	if not gauntlet and not menu.valid_seed():
		menu.characters(false)
		menu.seed_box.grab_focus()
		return
	court.heat.begin(not gauntlet and not descent,dev_room>0 or menu.dev_button.button_pressed)
	court.gauntlet=gauntlet
	court.god_gauntlet=gods
	court.descent.reset(descent)
	failed=false
	title = false
	menu.hide()
	if not court.get_node("Player").evolutions.character_unlocked(menu.selected):
		menu.selected=Birds.CHICK
	court.get_node("Player").choose_bird(menu.selected)
	egg = 0
	bonus_lives = 2 if gauntlet else 0
	phoenix_lives = 0
	checkpoint = 1 if gods else court.Room.LOBBY
	retry_boss = false
	retry_time=0
	court.get_node("Player").evolutions.begin_run()
	court.waves.new_run(-1 if gauntlet else menu.requested_seed())
	court.patrons.new_run()
	court.get_node("HUD/Bars/ArenaMap").reset()
	won = false
	court.get_node("Player").reset_blessings()
	court.get_node("Player").relic.load_equipped()
	court.get_node("Player").relic.souls=0
	court.get_node("Player").records.begin(court.get_node("Player"))
	$Play.text = "Play"
	dev = dev_room>0 or menu.dev_button.button_pressed
	if dev_room>0:
		$Play.hide()
		set_process(false)
		hide()
		court.process_mode=Node.PROCESS_MODE_INHERIT
		court.jump_to_boss(dev_room)
		return
	_begin(false)


func lose_life() -> void:
	if visible:
		return
	var practice:bool=court.get_node("Owl").testing()
	var p:=court.get_node("Player")
	if not practice and p.health<=0 and court.patrons.revive():return
	if not practice and phoenix_lives>0 and p.health<=0:
		p.records.add("Lives lost")
		p.phoenix_revive()
		return
	var boss=court.get_node("Route/Crow")
	if court.god_gauntlet and boss.veyra and boss.veyra.stage_four and p.health<=0:
		if not boss.veyra.reveal:boss.veyra.depart(true)
		return
	finish_loss(false)

func finish_loss(animated:bool) -> void:
	var practice:bool=court.get_node("Owl").testing()
	var p:=court.get_node("Player")
	court.process_mode=Node.PROCESS_MODE_DISABLED
	set_process(false)
	show()
	if not practice:
		p.records.add("Lives lost")
		if bonus_lives==0:p.records.finish(p,true)
	if animated:resolve_death()
	else:death_screen.open()

func resolve_death() -> void:
	var owl:=court.get_node("Owl")
	if owl.testing():
		owl._stage_test()
		hide()
		court.process_mode=Node.PROCESS_MODE_INHERIT
		return
	if bonus_lives==0:
		failed=true
		won=true
		records.open(false)
		return
	egg+=1
	bonus_lives-=1
	phoenix_lives=mini(phoenix_lives,bonus_lives)
	court.get_node("Player")._rebuild_stats()
	retry_time=court.waves.clock+60 if court.waves.active and not court.descent.enabled else 0.0
	dev = court.get_node("Owl").dev_mode
	checkpoint = court.stage
	retry_boss = checkpoint>0 and not court.waves.active
	_begin(true)


func win() -> void:
	if not failed:court.heat.finish()
	var p:=court.get_node("Player")
	p.records.finish(p,failed)
	won = true
	_begin(true)


func _begin(death: bool) -> void:
	from_death = death
	time = 0
	restored = false
	court.process_mode = Node.PROCESS_MODE_DISABLED
	$Play.hide()
	show()
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	time += delta
	queue_redraw()
	if won:
		if time >= 1.05:
			records.open(false)
			set_process(false)
		return
	if time >= WHITE and not restored:
		restored = true
		court.start_stage(checkpoint,dev,false,retry_boss,retry_time)
		# Frame the new room before the white flash clears.
		court._process(0)
		court.get_node("Camera2D").force_update_scroll()
	if time >= END:
		hide()
		set_process(false)
		court.process_mode = Node.PROCESS_MODE_INHERIT


func _straw(front: bool) -> void:
	var colors := [Color("412335"),Color("74402e"),Color("aa6238"),Color("dfa052")]
	if not front:
		for row in range(-7,12):
			var half := roundf(39 * sqrt(maxf(0,1-pow((row-1)/11.0,2))))
			draw_rect(Rect2(-half,row,half*2,1),colors[0 if row<4 else 1])
	for i in 132:
		var a := i*2.4
		if (sin(a)>0) != front:
			continue
		var p := Vector2(cos(a)*(34+i%7),sin(a)*7 + (i%5)*0.8 + 3)
		var tangent := Vector2(-sin(a),0.19*cos(a))
		for j in range(-8,9):
			var bit := (p+tangent*j+Vector2(0,j*0.12*((i%3)-1))).round()
			draw_rect(Rect2(bit,Vector2(3,1)),colors[(i*7+int(j>3))%4])


# The hatching egg is drawn last in front of the remaining eggs and shells.
func egg_slots() -> Array[Vector3i]:
	# X, depth and hatch order. Keep one spent shell beside the next chick.
	var slots: Array[Vector3i]=[Vector3i(0,0,egg)]
	if egg>0:
		slots.append(Vector3i(-23,0,egg-1))
	var spots: Array[Vector2i]=[Vector2i(23,0),Vector2i(-23,0),Vector2i(-11,-12),
		Vector2i(11,-12),Vector2i(0,-24),Vector2i(-22,-24),Vector2i(22,-24)]
	var left:=bonus_lives
	for spot in spots:
		if left==0:
			break
		if egg>0 and spot==Vector2i(-23,0):
			continue
		slots.append(Vector3i(spot.x,spot.y,egg+1+bonus_lives-left))
		left-=1
	return slots

func _egg(x: int, depth: int, index: int, t: float) -> void:
	var current := index == egg
	var broken := index < egg or (current and t >= HATCH)
	var shake := 0
	if current and t>0.75 and not broken:
		shake = 1 if int(t*12)%2 else -1
	var p := Vector2(x+shake,5+depth)
	var widths := [3,5,6,7,8,8,9,9,10,10,10,10,10,10,10,10,10,9,9,8,7,6,4]
	for i in widths.size():
		var w: int = widths[i]
		for j in range(-w,w):
			if broken and i < 15+absi(j+10)%4:
				continue
			var col := SHELL
			if j>=w-3 or i>=18: col = Color("e2b275")
			if j==w-1 or i>=21: col = SHADOW
			if j<0 and i<10 and j<-w+4: col = Color.WHITE
			if (i*17+j*13+index*27)%89 == 0: col = Color("c19163")
			draw_rect(Rect2(p+Vector2(j,i-22),Vector2.ONE),col)
	if not current:
		return
	if not broken:
		var crack := [0,1,2,1,0,-1,-2,-1,0,1,2,3,2,1,0]
		for i in int(crack.size()*smoothstep(0.77,HATCH,t)):
			draw_rect(Rect2(p+Vector2(crack[i],i-22),Vector2(2,1)),CRACK)
		return
	var u := clampf((t-HATCH)/0.64,0,1)
	for i in 10:
		var q := Vector2((i-4.5)*(1+u*5),-8-u*36+u*u*(18+i*2))
		draw_rect(Rect2(q.round()+Vector2(x,0),Vector2(2,2)),SHELL)
	var bird: int = court.get_node("Player").bird
	var chick := Vector2(x,-roundf(9*smoothstep(0,0.44,t-HATCH)))
	draw_rect(Rect2(chick+Vector2(-4,2),Vector2(8,8)),Color(Birds.SHADES[bird]))
	draw_rect(Rect2(chick+Vector2(-3,4),Vector2(6,5)),Color(Birds.COATS[bird]))
	for side in [-1,1]:
		draw_rect(Rect2(chick+Vector2(side*5-1,3),Vector2(3,4)),Color(Birds.SHADES[bird]))
	draw_rect(Rect2(chick+Vector2(-6,-5),Vector2(12,9)),Color(Birds.SHADES[bird]))
	draw_rect(Rect2(chick+Vector2(-5,-7),Vector2(10,11)),Color(Birds.COATS[bird]))
	draw_rect(Rect2(chick+Vector2(-2,-9),Vector2(3,3)),Color(Birds.COATS[bird]))
	for side in [-1,1]:
		draw_rect(Rect2(chick+Vector2(side*3,-4),Vector2(1,2)),CRACK)
	draw_rect(Rect2(chick+Vector2(-1,-2),Vector2(3,2)),Color("f58b35"))


func _draw() -> void:
	var screen := Rect2(Vector2.ZERO,size)
	if title:
		draw_rect(screen,Color.BLACK)
		return
	if won:
		draw_rect(screen,Color(0.025,0.02,0.06,smoothstep(0,0.8,time)*0.92))
		return
	if time<WHITE:
		draw_rect(screen,Color(0,0,0,smoothstep(0,0.34,time) if from_death else 1.0))
		if from_death and time<0.35:
			return
		var t := floorf(time*12)/12
		draw_set_transform((size/2).round(),0,Vector2(4,4))
		_straw(false)
		var slots:=egg_slots()
		for i in range(slots.size()-1,-1,-1):
			_egg(slots[i].x,slots[i].y,slots[i].z,t)
		_straw(true)
		draw_set_transform(Vector2.ZERO)
		if bonus_lives+1+int(egg>0)>slots.size():
			draw_string(ThemeDB.fallback_font,Vector2(0,size.y/2+88),"%d lives"%(bonus_lives+1),HORIZONTAL_ALIGNMENT_CENTER,size.x,16,SHELL)
		var glow := smoothstep(2.0,WHITE,time)
		if glow>0:
			var source := size/2+Vector2(slots[0].x*4,-48)
			for i in range(8,0,-1):
				draw_circle(source,glow*i*29,Color(1,0.93,0.72,0.13*glow))
		draw_rect(screen,Color(1,1,1,glow))
	else:
		draw_rect(screen,Color(1,1,1,1-smoothstep(WHITE+0.08,END,time)))
