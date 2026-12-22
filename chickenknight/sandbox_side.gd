extends RefCounted

# Each controller expects its own courtyard and a Player to aim at. The hidden
# player stands at the opposing boss's feet. Only the duel clock advances AI.
const Throw:=preload("res://avian_throw.gd")
const Grapple:=preload("res://falcon_grapple.gd")
var court
var boss
var target
var owl:bool
var kind:int
var start_hp:float
var floor_fx
var impact

func spawn(host:Node,scene:PackedScene,id:int,side:int,quick:bool) -> void:
	kind=id
	court=scene.instantiate()
	target=court.get_node("Player")
	target.evolutions.transient=true
	target.evolutions.profile=ConfigFile.new()
	court.get_node("Camera2D").enabled=false
	host.add_child(court)
	court.process_mode=Node.PROCESS_MODE_DISABLED
	for node in court.find_children("*","",true,false):
		if node.process_mode in [Node.PROCESS_MODE_ALWAYS,Node.PROCESS_MODE_WHEN_PAUSED]:
			node.process_mode=Node.PROCESS_MODE_INHERIT
	for path in ["Life","HUD/Bars","Wasteland","Guard","Priest","Dagger","Player","Owl","Warning"]:
		court.get_node(path).hide()
	court.get_node("Dungeon").visible=side==0
	court.gauntlet=quick
	court.room=id
	court.stage=id
	court.intro_time=court.INTRO_END
	court.waves.run_seed=randi()
	court.get_node("Dagger").taken=true
	impact=court.get_node("Impact")
	floor_fx=court.get_node("DangerFloor")
	target.max_health=court.boss_hp
	target.health=court.boss_hp
	target.set_physics_process(true)
	var at:=Vector2(-150,16) if side==0 else Vector2(150,-16)
	target.position=-at
	owl=id==court.Room.ARENA
	if owl:
		boss=court.get_node("Owl")
		boss.position=at
		boss.spawn=at
		boss.health=court.boss_hp
		boss.scale=Vector2.ONE*court.boss_scale
		boss.show()
	else:
		boss=court.get_node("Route/Crow")
		boss.spawn(at,id==court.Room.ROOST,id==court.Room.PEREGRINE)
	boss.set_physics_process(true)

func holds_target() -> bool:
	if owl:return boss.throwing() and boss.blades.caught>=0
	return (boss.avian and boss.lunge.cinematic is Throw) or (boss.falcon and boss.falcon.kick!=null)

func cinematic() -> bool:
	return not target.is_physics_processing() or holds_target()

func aim_at(enemy) -> void:
	if not holds_target():target.position=enemy.boss.position
	start_hp=enemy.boss.health
	target.health=start_hp

func automate() -> void:
	if owl:return
	var m=boss.magpie
	if m and m.state==m.OFFER and m.time>=0.6:m.choose(boss,true)
	if boss.falcon and boss.falcon.kick is Grapple:
		var pin=boss.falcon.kick
		if pin.prompt:pin.prompt.hide()
		if pin.pinning and pin.release<0 and pin.time>2.3:pin.release=pin.time

func step(dt:float) -> float:
	automate()
	boss._physics_process(dt)
	automate()
	boss._process(dt)
	if not owl:
		if boss.twin:boss.twin._process(dt)
		if boss.falcon:boss.falcon._process(dt)
	floor_fx._process(dt)
	target.hide()
	impact.pending=false
	return maxf(0,start_hp-target.health)

func receive(damage:float) -> void:
	if damage<=0:return
	# An opposing Magpie can change the attacker's multiplier through a wager.
	damage*=target.slot_power*target.wager
	if owl:
		boss.take_hit(damage)
	elif not boss.ring.in_intro() and not (boss.assassin and boss.moves.intangible()):
		boss.set_hp(boss.health-damage)

func dispose() -> void:
	court.hide()
	court.queue_free()
