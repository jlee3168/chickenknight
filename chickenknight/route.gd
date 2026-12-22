extends Node2D


const Intro := preload("res://branch_intro.gd")
var intro: Intro
const origin := Vector2.ZERO
const Items := preload("res://blessings.gd")
var chest_reward := false
var chest_tier:=-1
var offers := []
var leveling := false
var rare_reward:=false
var rare_pending:=0

func queue_rare() -> void:
	if court.gauntlet:return
	rare_pending+=1
	if offers.is_empty():offer_gifts(false,false,true)

@onready var court := get_parent()
@onready var player := get_node("../Player")


func reset() -> void:
	rare_pending=0
	rare_reward=false
	leveling=false
	chest_reward=false
	$Crow.set_physics_process(true)
	if intro:
		intro.finish(self)
		intro = null
	$Crow.clear()
	offers.clear()
	queue_redraw()


func enter(assassin: bool,peregrine:=false) -> void:
	$Crow.spawn(origin,assassin,peregrine)
	player.position = Vector2(0,94)
	arrive(assassin)


func arrive(assassin: bool) -> void:
	intro = Intro.new()
	intro.begin(self,assassin)


func offer_gifts(level_up := false, chest := false, rare:=false,event_name:="",tier_hint:=-1) -> void:
	if court.gauntlet:return
	rare_reward=rare
	if rare:rare_pending-=1
	leveling=level_up
	chest_reward=chest
	chest_tier=tier_hint
	offers=roll_items()
	if offers.is_empty():
		finish_offer()
		return
	player.slash_left = 0
	player.get_node("Slash").queue_redraw()
	player.set_physics_process(false)
	player.modulate = Color.WHITE
	if leveling or chest_reward or rare_reward:
		court.get_node("HUD/Bars").process_mode=Node.PROCESS_MODE_ALWAYS
		get_tree().paused=true
	court.get_node("HUD/Bars").show_rewards(offers,event_name)


func roll_items() -> Array:
	var result:=[]
	var pools:Array=player.evolutions.drop_pools(player)
	var focused:=randf()<0.7
	for i in (2 if rare_reward else 3):
		var tier:=-1
		if rare_reward:
			# Don't lose a statue reward when every Rare is already equipped.
			for t in [Items.Tier.RARE,Items.Tier.LEGENDARY,Items.Tier.MYTHIC,Items.Tier.EVOLVED,Items.Tier.COMMON]:
				if not pools[t].is_empty():
					tier=t
					break
		elif i==0 and chest_reward and chest_tier>0 and not pools[chest_tier].is_empty():
			tier=chest_tier
		else:
			tier=Items.roll(player.luck,chest_reward,not leveling and not chest_reward,pools,chest_tier,player.collected)
		if tier<0 or pools[tier].is_empty():break
		var pool:Array=pools[tier]
		# Rerolls prefer unseen cards in the same tier. Focus at most one
		# card on a new set breakpoint without changing its rolled rarity.
		var choices:=pool
		if not offers.is_empty():
			var unseen:=pool.filter(func(item):return not offers.has(Items.NAMES[item]))
			if not unseen.is_empty():choices=unseen
		if focused:
			var upgrades:=choices.filter(func(item):return player.gains_set_bonus(item))
			if not upgrades.is_empty():
				choices=upgrades
				focused=false
		var id:int=choices.pick_random()
		pool.erase(id)
		result.append(Items.NAMES[id])
	var order:=Items.ordered_ids()
	result.sort_custom(func(a: String,b: String) -> bool:
		return order.find(Items.NAMES.find(a))<order.find(Items.NAMES.find(b))
	)
	return result

func choose(index: int) -> void:
	if index < 0 or index >= offers.size():
		return
	player.grant(Items.NAMES.find(offers[index]))
	finish_offer()

func finish_offer() -> void:
	offers.clear()
	if rare_pending>0:
		offer_gifts(false,false,true)
		return
	if leveling or chest_reward or rare_reward:
		leveling=false
		chest_reward=false
		rare_reward=false
		get_tree().paused=false
		court.get_node("HUD/Bars").process_mode=Node.PROCESS_MODE_INHERIT
		player.set_physics_process(true)
		if court.waves.active:court.waves.check_level()
		elif court.cleared:court.get_node("Priest").appear()
		return
	if court.stage==court.STAGES.size()-1:
		court.get_node("Priest").reset()
		court.get_node("Life/Nest").win()
		return
	court.get_node("Priest").depart()


func _physics_process(delta: float) -> void:
	if intro:
		if intro.advance(self,delta):
			intro = null
		queue_redraw()


func _draw() -> void:
	if intro:
		intro.seal(self)
