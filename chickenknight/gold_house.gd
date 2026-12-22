extends Node2D

const Ground:=preload("res://floor_metric.gd")
const INK:=Color("160e21")
const BRASS:=Color("a85524")
const GOLD:=Color("ffd34f")
const LIGHT:=Color("fff3ac")
const FLASK_RATE:=0.01
var flask_drops:Array[Vector2]=[]
var flask_rng:=RandomNumberGenerator.new()
const SILVER_RATE:=0.15
var silver:=0
var silver_drops:Array[Vector2]=[]
# Only coins already lying on the floor when the statue wakes are pulled.
var pulled_silver:=0
var silver_rng:=RandomNumberGenerator.new()
var gold:=0:
	set(value):
		gold=maxi(0,value)
		if is_node_ready():
			var store=player.evolutions
			store.profile.set_value("meta","gold",gold)
			store.save()
			get_node("../HUD/Bars").queue_redraw()
# A living Magpie can hold coins out of play, never out of the save.
var held_gold:=0
var spendable:int:
	get:return maxi(0,gold-held_gold)
const Roulette:=preload("res://roulette.gd")
const TABLE:=Vector2(0,-170)
var roulette:=Roulette.new()
var at_table:=false
var machine:=Vector2.ZERO
var sites:={}
var drops:Array[Vector2]=[]
var drop_rng:=RandomNumberGenerator.new()
var prize_rng:=RandomNumberGenerator.new()
var near:=false
var clock:=0.0
@onready var court:=get_parent()
@onready var player:=$"../Player"

func _ready() -> void:
	roulette.house=self
	var overlay:=CanvasLayer.new()
	overlay.layer=38
	add_child(overlay)
	overlay.add_child(roulette)
	gold=player.evolutions.profile.get_value("meta","gold",0)

func new_run(seed_value:int) -> void:
	sites.clear()
	silver=0
	silver_drops.clear()
	pulled_silver=0
	flask_drops.clear()
	flask_rng.seed=hash([seed_value,"flasks"])
	silver_rng.seed=hash([seed_value,"silver"])
	drops.clear()
	hide()
	drop_rng.seed=hash([seed_value,"coins"])
	prize_rng.seed=hash([seed_value,"prizes"])

func place(boss_room:bool) -> void:
	silver_drops.clear()
	pulled_silver=0
	flask_drops.clear()
	drops.clear()
	near=false
	at_table=false
	visible=not court.gauntlet and not court.descent.enabled
	if not visible:return
	if boss_room:
		machine=court.FLOOR*Vector2.ONE*(2-court.arena_limit)
	elif court.stage==0:
		machine=Vector2(184,48)
	else:
		var w=court.waves
		if not sites.has(court.stage):
			var points:PackedVector2Array=w._points("slot machine",16,220,590)
			for at in points:
				if w.orb and Ground.distance(at,w.orb.position)<180:continue
				if w.chests.any(func(chest):return Ground.distance(at,chest.position)<165):continue
				sites[court.stage]=at
				break
		machine=sites.get(court.stage,Vector2(320,100))
	queue_redraw()

# Resolve contact at the cabinet base, in ground coordinates.
const BASE_RADIUS:=30.0
func outside(at:Vector2,radius:float) -> Vector2:
	if not visible or court.gauntlet:return at
	if court.room==court.Room.LOBBY:
		at=court.constrain(TABLE+Roulette.outside(at-TABLE,radius))
	var limit:=BASE_RADIUS+radius
	var gap:=(at-machine)/Ground.SCALE
	if gap.length_squared()>=limit*limit:return at
	var normal:=Vector2.DOWN if gap.is_zero_approx() else gap.normalized()
	var edge:Vector2=court.constrain(machine+normal*Ground.SCALE*limit)
	if Ground.distance(edge,machine)<limit-0.01:
		return machine+(-machine/Ground.SCALE).normalized()*Ground.SCALE*limit
	return edge

func drop_flask(at:Vector2) -> void:
	if visible and court.waves.active and flask_rng.randf()<FLASK_RATE:
		flask_drops.append(at)
		queue_redraw()

func magnetize_silver() -> void:
	pulled_silver=silver_drops.size()

func drop_silver(at:Vector2,guaranteed:=false) -> void:
	if visible and court.waves.active and (guaranteed or silver_rng.randf()<SILVER_RATE):
		silver_drops.append(at)
		queue_redraw()

func drop(at:Vector2,chance:float) -> void:
	if visible and not court.gauntlet and drop_rng.randf()<chance:
		drops.append(at)

const REROLL_COST:=10
# Descent has no silver drops. Keep its existing wallet.
func reroll_balance() -> int:
	return spendable if court.descent.enabled else silver

func reroll_currency() -> String:
	return "gold" if court.descent.enabled else "silver"

# Pay only for a different set. A small pool can repeat in another order.
func reroll(current:Array,generate:Callable) -> bool:
	if current.is_empty() or reroll_balance()<REROLL_COST:return false
	for attempt in 8:
		var fresh:Array=generate.call()
		if fresh.size()!=current.size():continue
		for option in fresh:
			if option not in current:
				current.assign(fresh)
				if court.descent.enabled:gold-=REROLL_COST
				else:
					silver-=REROLL_COST
					court.get_node("HUD/Bars").queue_redraw()
				return true
	return false

func spin_price() -> int:
	return 1 if court.room==court.Room.LOBBY else 10

# In tenths of a percentage point. Never apply a streak to wave machines.
func combo_bonus() -> int:
	if court.gauntlet or not (court.in_branch() or court.room==court.Room.ARENA):return 0
	return clampi(player.combo,0,20)

func table_reach() -> bool:
	return court.room==court.Room.LOBBY and Roulette.clearance(player.position-TABLE).length()<=86

func in_reach() -> bool:
	return visible and not court.gauntlet and player.health>0 and player.is_physics_processing() and not court.get_node("Route").intro and not court.get_node("Impact").pending and not court.impact_frame and not court.get_node("Owl").in_transition() and not court.get_node("Guard").cinematic and (Ground.distance(player.position,machine)<=83 or table_reach())

func interact() -> bool:
	if not in_reach() or player.stun_left>0 or player.dash_left>0 or get_tree().paused:return false
	if table_reach():
		court.gallery.overlay.hide()
		roulette.open()
	else:court.get_node("HUD/Bars/Reel").open()
	return true

func _process(delta:float) -> void:
	if not visible:return
	var last:=floori(clock*10)
	clock+=delta
	if court.room==court.Room.LOBBY or last!=floori(clock*10):queue_redraw()
	var ready_now:=in_reach()
	if ready_now!=near or at_table!=table_reach():
		at_table=table_reach()
		near=ready_now
		court.get_node("HUD/Bars").queue_redraw()
	if not player.is_physics_processing() or player.health<=0:return
	for i in range(flask_drops.size()-1,-1,-1):
		if player.potions>=player.MAX_FLASKS:break
		if Ground.distance(flask_drops[i],player.position)>72:continue
		flask_drops[i]=flask_drops[i].move_toward(player.position,delta*320)
		if flask_drops[i].distance_squared_to(player.position)<16:
			player.potions+=1
			flask_drops.remove_at(i)
			court.get_node("HUD/Bars").queue_redraw()
		queue_redraw()
	for i in range(silver_drops.size()-1,-1,-1):
		var pulled:=i<pulled_silver
		var distance:=Ground.distance(silver_drops[i],player.position)
		if not pulled and distance>72:continue
		var speed:=maxf(580,distance*3) if pulled else 320.0
		silver_drops[i]=silver_drops[i].move_toward(player.position,delta*speed)
		if silver_drops[i].distance_squared_to(player.position)<16:
			silver+=1
			silver_drops.remove_at(i)
			if pulled:pulled_silver-=1
			court.get_node("HUD/Bars").queue_redraw()
		queue_redraw()
	var collected:=0
	for i in range(drops.size()-1,-1,-1):
		if Ground.distance(drops[i],player.position)>72:continue
		drops[i]=drops[i].move_toward(player.position,delta*320)
		if drops[i].distance_to(player.position)<4:
			collected+=1
			drops.remove_at(i)
		queue_redraw()

	if collected>0:
		gold+=collected
		player.records.add("Gold collected",collected)

static func flask(canvas:CanvasItem,pos:Vector2,filled:=true) -> void:
	canvas.draw_rect(Rect2(pos + Vector2(3, 0), Vector2(6, 6)), Color("d8af69"))
	canvas.draw_rect(Rect2(pos + Vector2(1, 4), Vector2(10, 12)), Color("19151f"))
	canvas.draw_rect(Rect2(pos + Vector2(0, 6), Vector2(12, 8)), Color("c2b69e"))
	canvas.draw_rect(Rect2(pos + Vector2(2, 5), Vector2(8, 9)), Color("332736"))
	if filled:
		canvas.draw_rect(Rect2(pos + Vector2(2, 8), Vector2(8, 6)), Color("cb273d"))
		canvas.draw_rect(Rect2(pos + Vector2(3, 8), Vector2(2, 3)), Color("ffad8f"))

static func silver_coin(canvas:CanvasItem,at:Vector2) -> void:
	canvas.draw_rect(Rect2(at-Vector2(4,6),Vector2(8,12)),INK)
	canvas.draw_rect(Rect2(at-Vector2(6,4),Vector2(12,8)),INK)
	canvas.draw_rect(Rect2(at-Vector2(3,5),Vector2(6,10)),Color("d4e3ff"))
	canvas.draw_rect(Rect2(at-Vector2(5,3),Vector2(10,6)),Color("d4e3ff"))
	canvas.draw_rect(Rect2(at-Vector2(2,3),Vector2(5,7)),Color("7587ad"))
	canvas.draw_rect(Rect2(at-Vector2(2,3),Vector2(2,5)),Color.WHITE)

static func coin(canvas:CanvasItem,at:Vector2) -> void:
	canvas.draw_rect(Rect2(at-Vector2(5,7),Vector2(10,14)),INK)
	canvas.draw_rect(Rect2(at-Vector2(7,5),Vector2(14,10)),INK)
	canvas.draw_rect(Rect2(at-Vector2(4,6),Vector2(8,12)),GOLD)
	canvas.draw_rect(Rect2(at-Vector2(6,4),Vector2(12,8)),GOLD)
	canvas.draw_rect(Rect2(at-Vector2(4,4),Vector2(8,8)),BRASS)
	canvas.draw_rect(Rect2(at-Vector2(1,3),Vector2(2,6)),LIGHT)
	canvas.draw_rect(Rect2(at-Vector2(4,5),Vector2(4,2)),Color.WHITE)

func _draw() -> void:
	var frame:=floori(clock*10)
	var view:Rect2=(get_canvas_transform().affine_inverse()*get_viewport_rect()).grow(128)
	for at in silver_drops:
		if not view.has_point(at):continue
		var pos:=at.round()+Vector2(5,-8+roundf(2*sin(frame*0.4)))
		draw_circle(pos,11,Color("c0e2ff40"))
		silver_coin(self,pos)
	for at in drops:
		if not view.has_point(at):continue
		var pos:=at.round()+Vector2(0,-10+roundf(2*sin(frame*0.4)))
		draw_circle(pos,13,Color("ffbb3440"))
		coin(self,pos)
	for at in flask_drops:
		if not view.has_point(at):continue
		var pos:=at.round()+Vector2(0,-14+roundf(2*sin(frame*0.4)))
		draw_circle(pos,14,Color("ff345654"))
		flask(self,pos-Vector2(6,8))
	if court.gauntlet:return
	if court.room==court.Room.LOBBY:roulette.table(self,TABLE,clock)
	if not view.has_point(machine):return
	# Project both horizontal edges onto the same axes as the arena tiles.
	draw_set_transform(machine,0,Ground.SCALE)
	draw_circle(Vector2.ZERO,37,Color("100c1caa"))
	var face:=machine+Vector2(-10,5)
	draw_set_transform_matrix(Transform2D(Vector2(1,-0.5),Vector2.DOWN,face+Vector2(0,27)))
	draw_rect(Rect2(27,-63,20,66),INK)
	draw_rect(Rect2(28,-61,18,62),Color("592036"))
	draw_rect(Rect2(42,-61,2,62),BRASS)
	draw_set_transform_matrix(Transform2D(Vector2(1,0.5),Vector2(-1,0.5),face+Vector2(20,-73)))
	draw_rect(Rect2(-27,0,54,20),INK)
	draw_rect(Rect2(-25,2,50,16),BRASS)
	draw_rect(Rect2(-23,4,46,12),Color("a73839"))
	draw_set_transform_matrix(Transform2D(Vector2(1,0.5),Vector2.DOWN,face))
	draw_rect(Rect2(21,-34,13,4),BRASS)
	draw_rect(Rect2(30,-48,4,17),GOLD)
	draw_rect(Rect2(27,-54,10,10),Color("f63344"))
	draw_rect(Rect2(29,-53,4,3),LIGHT)
	draw_rect(Rect2(-27,-63,54,66),INK)
	draw_rect(Rect2(-25,-61,50,62),BRASS)
	draw_rect(Rect2(-23,-59,46,51),Color("762033"))
	draw_rect(Rect2(-19,-70,38,14),INK)
	draw_rect(Rect2(-17,-68,34,10),GOLD)
	coin(self,Vector2(0,-64))
	draw_rect(Rect2(-23,-47,46,25),INK)
	for i in 3:
		var x:=-21+15*i
		draw_rect(Rect2(x,-45,13,20),LIGHT)
		draw_rect(Rect2(x+2,-41,9,3),Color("c12835"))
		for j in 5:draw_rect(Rect2(x+8-j,-38+2*j,3,2),Color("c12835"))
	draw_rect(Rect2(-12,-17,24,6),INK)
	draw_rect(Rect2(-10,-16,20,2),GOLD)
	for i in 7:
		draw_rect(Rect2(-23+7*i,-54,4,4),LIGHT if (frame+i)%3==0 else BRASS)
	if court.get_node("Owl").dev_mode:
		draw_set_transform(machine,0,Ground.SCALE)
		draw_circle(Vector2.ZERO,BASE_RADIUS,Color("51faff"),false,1)
	draw_set_transform(Vector2.ZERO)
