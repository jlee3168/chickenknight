extends "res://player.gd"

# A private copy of the combatant. Waves drives it in place of the input loop.
# Neither the copied inventory nor its extra lives touch the player's save.
var rng:=RandomNumberGenerator.new()
var dash_wait:=0.0
var wound_left:=0
var wound_timer:=0.0
var thorn_timer:=0.0
var flask_delay:=0.0
var waves:Node

func prepare(p,seed_value:int) -> void:
	opponent=p
	evolutions.transient=true
	rng.seed=seed_value
	waves=p.get_parent().waves
	for part in ["Shadow","Runner","Standing","Dash","Slash","Hitbox"]:
		add_child(p.get_node(part).duplicate(0))
	bird=p.bird
	stacks=p.stacks.duplicate()
	stacks[Items.EGG]=p.owned_count(Items.EGG)
	phoenix_damage=p.phoenix_damage
	xp_time=p.xp_time
	slash_count=p.slash_count
	perfect_ready=p.perfect_ready
	echo_ready=p.echo_ready
	chain_steps=p.chain_steps
	chain_time=p.chain_time
	combo=p.combo
	potions=p.potions
	top_level=true

func _ready() -> void:
	super._ready()
	set_process(false)
	$Hitbox.hide()
	$Standing.show()
	$Standing.rotation=0
	$Dash.hide()
	$Runner.hide()
	$Slash.position=Vector2(0,-10)
	for sprite in [$Runner,$Standing,$Dash]:
		sprite.material=null
		sprite.self_modulate=Color("b979ff")
	axes.modulate=Color("ff8bff")
	orbit.modulate=Color("ffb0ff")
	_rebuild_stats()
	health=max_health
	shield=opponent.shield
	shield_delay=opponent.shield_delay
	orbit.configure()

func _physics_process(_delta:float) -> void:
	pass

func owned_count(id:int) -> int:
	return stacks.get(id,0)

func _roll_crit() -> bool:
	return rng.randf()*100<crit

func add_combo(_action:String) -> void:
	# Like the player, the rival cannot build boss combos in a wave.
	pass

func _bounded(point:Vector2) -> Vector2:
	return waves.court.constrain(point)

func _displace(offset:Vector2) -> void:
	position=_bounded(position+offset)

func touches(arc:PackedVector2Array) -> bool:
	var at:Vector2=opponent.global_position
	var box:=PackedVector2Array([at+Vector2(-6,-21),at+Vector2(6,-21),at+Vector2(6,3),at+Vector2(-6,3)])
	return not Geometry2D.intersect_polygons(arc,box).is_empty()

func _hit_sector(arc:PackedVector2Array,_center:=Vector2.ZERO,_radius:=0.0) -> bool:
	if not touches(arc):return false
	strike(slash_damage())
	return true

func strike(amount:float,passive:=false,push:=1.0) -> void:
	if amount<=0 or opponent.health<=0 or opponent.has_dodge_iframes():return
	var before:float=opponent.health
	waves.damage(amount)
	var dealt:float=before-opponent.health
	if dealt<=0:return
	if not passive:
		_restore_hp(dealt*lifesteal/100.0)
		if stack_count(Items.RAZER)>0:
			if wound_left==0:wound_timer=BLEED_INTERVAL
			wound_left=BLEED_TICKS
	if push>0 and knockback>1:
		var direction:=((opponent.position-position)/Ground.SCALE).normalized()
		opponent._displace(direction*Ground.SCALE*9*(knockback-1)*push)

func revive() -> bool:
	if stack_count(Items.PHOENIX)>0:
		stacks[Items.PHOENIX]-=1
		phoenix_damage+=int(Items.bonus(Items.PHOENIX))
		_rebuild_stats()
		health=max_health
		orbit.phoenix_blast()
	elif stack_count(Items.EGG)>0:
		stacks[Items.EGG]-=1
		_rebuild_stats()
		health=max_health
	else:return false
	phoenix_guard=1.5
	opponent.bleeds.erase(get_parent().get_instance_id())
	return true

func tick(delta:float) -> void:
	phoenix_guard=maxf(0,phoenix_guard-delta)
	cooldown=maxf(0,cooldown-delta)
	dash_wait=maxf(0,dash_wait-delta)
	_recharge_dash(delta)
	if slash_left>0:
		slash_left=maxf(0,slash_left-delta)
		$Slash.queue_redraw()
	tick_blessings(delta)
	_tick_passives(delta)
	_restore_hp(regen*delta)
	flask_delay=maxf(0,flask_delay-delta)
	if health<=max_health*0.5 and potions>0 and flask_delay<=0 and dash_left<=0:
		heal()
		flask_delay=3.0
	if not axes.shots.is_empty():axes.advance(delta)
	orbit.advance(delta)
	if wound_left>0:
		wound_timer-=delta
		if wound_timer<=0:
			wound_timer+=BLEED_INTERVAL
			wound_left-=1
			if not opponent.has_dodge_iframes():opponent.absorb_damage(_total(Items.RAZER))
	thorn_timer-=delta
	if thorns>0 and thorn_timer<=0 and Ground.distance(position,opponent.position)<=20:
		thorn_timer=0.5
		strike(thorns,true,0)
	if dash_left>0:
		_advance_dash(delta)
		if dash_left<=0:$Dash.hide()

func try_dash(gap:Vector2) -> bool:
	if dash_wait>0 or dashes_spent>=max_dashes or cooldown<=0.08:return false
	var distance:=gap.length()
	if distance>dash_distance+SLASH_RADIUS*reach:return false
	if distance>opponent.SLASH_RADIUS*opponent.reach+28 and not stack_count(Items.METEOR):return false
	if opponent.cooldown>0.09 and not stack_count(Items.METEOR):return false
	queued_dash=(gap*Ground.SCALE).normalized() if distance>0 else Vector2.RIGHT
	_start_dash()
	dash_wait=0.33 if dashes_spent<max_dashes else 1.15
	return true
