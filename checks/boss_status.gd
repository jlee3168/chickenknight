extends SceneTree

const B:=preload("res://patron_book.gd")
const Units:=preload("res://combat_units.gd")
var c
var p
var b
var route
var crow
var owl
var rendered:=0
var tests:=0
var failures:=0
var fight:=""

func _initialize():run.call_deferred()

func check(ok:bool,label:String):
	tests+=1
	if not ok:
		failures+=1
		printerr(fight," / ",label)

func expect(value:float,want:float,label:String):
	check(absf(value-want)<0.001,"%s, got %.4f vs %.4f"%[label,value,want])

func tick(n:=1):
	for i in n:b._physics_process(1.0/60)

func enter(room:int):
	fight=c.Room.keys()[room]
	c.god_gauntlet=room in c.GOD_ROOMS
	c.gauntlet=c.god_gauntlet
	var stage:int=c.GOD_ROOMS.find(room) if c.gauntlet else c.boss_order.find(room)
	c.start_stage(stage if stage>=0 else room,false,false,true)
	if route.intro:
		route.intro.finish(route)
		route.intro=null
	if room==c.Room.ARENA:
		owl.show()
		c._finish_entrance()
	check(c.room==room,"room")
	# Exercise the same modifiers even in practice and god fights.
	b.enabled=true
	b.powers.clear()
	b.powers[B.SHADE*7+5]=1.0
	b.infusions.clear()
	b.stance=0
	p.damage=1

func exercise(e,maximum:float):
	check(p.axes.can_track(e,INF),"target available")
	var hp:float=e.health
	expect(Units.health_fraction(e),hp/maximum,"full health")
	e.health=maximum*0.25
	expect(b.factor(e,true),1,"execution threshold")
	e.health-=0.1
	expect(b.factor(e,true),1.30,"execution bonus")
	b.infusions[B.ROT]=1.0
	p.report_hit(e,0.1,85)
	expect(b.state(e).poison,1,"hit continued through execution feedback")
	b.infusions.clear()
	e.health=hp
	b.clear_stage()
	var power:float=p.damage
	for i in 5:
		b.status(e,B.ICE)
		b.status(e,B.ROT)
	expect(b.slow(e),0.8,"boss chill cap")
	expect(p.relic.incoming(e),0.9,"venom weakness")
	b.techniques.contact("shatter",e,e.position)
	expect(b.slow(e),0.8,"freeze resistance")
	b.status(e,B.BLOOD)
	b.status(e,B.FIRE)
	tick(61)
	expect(hp-e.health,0.75*power,"first poison tick")
	tick(12)
	expect(hp-e.health,1.50*power,"ignition")
	tick(49)
	expect(hp-e.health,2.85*power,"bleed and second tick")
	tick(120)
	expect(hp-e.health,4.35*power,"remaining poison")
	expect(b.slow(e),1,"chill expired")
	expect(p.relic.incoming(e),1,"poison expired")
	b.zone(e.global_position,24,B.STORM,0.35,"chain")
	tick()
	expect(hp-e.health,4.70*power,"lightning")
	b.powers[B.STONE*7+5]=1.0
	b.state(e).armor=b.now+4
	b.techniques.contact("fault",e,e.position)
	expect(b.factor(e,true),1.85,"armor break and fracture")
	p.report_hit(e,0.1,85)
	expect(b.factor(e,true),1.25,"fracture spent")
	# Razer should see the same armor break on a boss as on a wave mob.
	p.stacks[p.Items.RAZER]=1
	p.report_hit(e,0.1,85)
	var before:float=e.health
	p._tick_bleeds(p.BLEED_INTERVAL)
	expect(before-e.health,p._total(p.Items.RAZER)*1.25,"Razer and armor break")
	p.stacks.erase(p.Items.RAZER)
	p.bleeds.clear()
	b.powers.erase(B.STONE*7+5)
	b.clear_stage()
	before=e.health
	p.relic.strike(e,0.35,true)
	expect(before-e.health,0.35,"targeted lightning")

func mage():
	crow.set_hp(crow.max_health*0.7)
	check(not crow.ring.active,"opening phase at 70%")
	crow.set_hp(crow.max_health*0.5)
	check(not p.axes.can_track(crow,INF),"ring intro")
	crow.ring.step(crow,crow.ring.INTRO+0.1)
	var image=crow.ring.copies[0]
	check(image.is_visible_in_tree(),"image spawned")
	check(not p.relic.valid(image),"image has no health")
	check(p.axes.nearest(image.global_position,INF,true)==image,"axe can disperse image")
	check(p.axes.nearest(image.global_position,INF)==crow,"status targets real mage")
	p.position=image.global_position
	check(p.relic.nearest(INF)==crow,"heirloom ignores image")
	expect(b.factor(image),1,"images never qualify for Executioner")
	exercise(crow,crow.max_health)

func iron_roost():
	for id in [1,18,26,31,66]:check(p.grant(id),"Iron Roost piece")
	b.dev_set(B.STONE,0,0,false)
	b.dev_set(B.STONE,6,0,false)
	var hp:float=owl.health
	p.report_hit(owl,1,145)
	expect(b.factor(owl,true),1.6,"boss resists push but takes fracture")
	tick(9)
	expect(hp-owl.health,0.65*p.damage*p.sets.boon_damage(B.STONE),"stone shockwave on boss")
	expect(b.factor(owl,true),1.6,"shockwave leaves fracture")
	for id in [1,18,26,31,66]:p.set_stack(id,0)
	b.dev_set(B.STONE,0,0,true)
	b.dev_set(B.STONE,6,0,true)
	b.clear_stage()

func transition(threshold:float):
	crow.health=threshold+0.01
	for i in 3:b.status(crow,B.FIRE)
	for i in 8:b.status(crow,B.BLOOD)
	b.status(crow,B.ROT)
	b.state(crow).tick=b.now
	tick()
	check(not p.axes.can_track(crow,INF),"transition protects boss")
	expect(b.state(crow).bleed,8,"pending bleed preserved")
	expect(b.state(crow).rot,4,"pending venom preserved")
	var hp:float=crow.health
	p.relic.strike(crow,4)
	expect(crow.health,hp,"protected from relic")

func garden():
	crow.set_hp(75)
	crow.echoes.step(crow,4)
	for copy in crow.echoes.copies:
		check(not p.axes.can_track(copy,INF),"decoy")
	crow.set_hp(25)
	crow.echoes.step(crow,4)
	var other=crow.partner()
	check(other!=null,"real twin")
	exercise(crow,45)
	exercise(other,45)
	var t1:float=crow.staff_fight.time
	var t2:float=other.fight.time
	for i in 5:b.status(other,B.ICE)
	crow._physics_process(0.05)
	var twin_step:float=0.05*crow.Echoes.SPEED
	expect(crow.staff_fight.time-t1,twin_step,"unchilled sibling")
	expect(other.fight.time-t2,twin_step*0.8,"independent twin slow")
	var hp1:float=crow.health
	var hp2:float=other.health
	b.zone(crow.global_position,900,B.ROT,0.1,"plague")
	tick()
	expect(hp1-crow.health,0.1*p.damage,"area hits primary")
	expect(hp2-other.health,0.1*p.damage,"area hits partner")
	expect(b.state(other).poison,1,"area applies to partner")
	crow.set_hp(0)
	check(p.axes.nearest(other.global_position,INF)==other,"lone survivor")
	b.zone(other.global_position,25,B.STORM,0.35,"chain")
	tick()
	expect(hp2-other.health,0.45*p.damage,"lightning hits survivor")
	other.health=13.0
	p.position=other.position
	p.relic.equip(p.relic.H.SWORD)
	p.relic.use()
	expect(other.health,13.0-9*p.damage,"sword uses twin health bar")
	p.relic.equip(-1)
	p.relic.strike(other,100)
	check(crow.echoes.departure!=null,"final kill")

func draw_effects(layer:Node2D):
	rendered+=1
	var FX=load("res://patron_fx.gd")
	for i in 9:
		for j in 32:
			FX.finish(layer,{"at":Vector2(i*27,j*7),"age":j/32.0,"life":1.0,"i":i})

func draw_gems(layer:Control):
	rendered+=1
	var UI=load("res://votive_ui.gd")
	for i in 60:UI.gem(layer,Vector2(45.1+i*3.21,22.7),i*0.05,Color.WHITE)

func run():
	change_scene_to_file("res://courtyard.tscn")
	await scene_changed
	c=current_scene
	p=c.get_node("Player")
	p.evolutions.transient=true
	c.get_node("Life/Nest").new_run()
	while not c.can_process():await process_frame
	c.waves.new_run(617)
	b=c.patrons
	route=c.get_node("Route")
	crow=route.get_node("Crow")
	owl=c.get_node("Owl")
	fight="Crow soldier"
	c.start_stage(1,false)
	route.reset()
	var soldier=c.waves.soldiers.front()
	soldier.activate()
	check(not p.axes.can_track(soldier,INF),"protected during rise")
	soldier.enter(soldier.State.WALK)
	b.powers[B.SHADE*7+5]=1.0
	p.damage=1
	exercise(soldier,soldier.max_health)
	for room in range(c.Room.BELFRY,c.Room.GARDEN+1):
		if room in [c.Room.ENTRANCE,c.Room.WAVES]:continue
		enter(room)
		if room==c.Room.ARENA:
			exercise(owl,owl.max_hp)
			iron_roost()
			owl.phase=owl.Phase.CROW
			owl.dual=owl.Dual.BOOMERANG
			check(not p.axes.can_track(owl,INF),"owl throw")
			owl.phase=owl.Phase.WALK
			owl.dual=owl.Dual.SPIN
			owl.health=owl.holy_hp+0.01
			for i in 3:b.status(owl,B.FIRE)
			for i in 8:b.status(owl,B.BLOOD)
			tick()
			check(not p.axes.can_track(owl,INF),"owl transition")
			expect(b.state(owl).bleed,8,"owl pending bleed")
			p.stacks[p.Items.RAZER]=1
			p.report_hit(owl,0.1,85)
			p._tick_bleeds(p.BLEED_INTERVAL)
			expect(p.bleeds[owl.get_instance_id()].ticks,p.BLEED_TICKS,"Razer held")
			owl._finish_transition()
			var hp:float=owl.health
			tick()
			expect(hp-owl.health,p.damage*6,"pending rupture resumes once")
			p._tick_bleeds(p.BLEED_INTERVAL)
			expect(hp-owl.health,p.damage*6+p._total(p.Items.RAZER),"Razer resumes")
			p.stacks.erase(p.Items.RAZER)
		else:
			exercise(crow,crow.max_health)
			match room:
				c.Room.BELFRY:mage()
				c.Room.ROOST:transition(crow.max_health*0.5)
				c.Room.AVIAN:
					transition(crow.max_health*0.75)
					enter(room)
					crow.set_hp(crow.max_health*0.5)
					check(p.axes.can_track(crow,INF),"rush remains vulnerable")
					exercise(crow,crow.max_health)
				c.Room.MAGPIE:transition(crow.max_health*0.25)
				c.Room.PEREGRINE:transition(roundi(crow.max_health*2.0/3))
				c.Room.VEYRA:transition(80)
				c.Room.AURELIUS:
					for i in 5:b.status(crow,B.ICE)
					crow._physics_process(0.05)
					expect(crow.aurelius.attack.time,0.04,"slowed attack clock")
					transition(50)
				c.Room.GARDEN:garden()
		print(fight," checked")
	enter(c.Room.ARENA)
	fight="Guard"
	var guard=c.get_node("Guard")
	guard.show()
	exercise(guard,guard.HP)
	check(not p.axes.can_track(owl,INF),"stale target")
	check(not b.states.size(),"clean stage")
	if DisplayServer.get_name()!="headless":
		paused=true
		var layer:=Node2D.new()
		var gems:=Control.new()
		c.add_child(layer)
		c.add_child(gems)
		layer.draw.connect(draw_effects.bind(layer))
		gems.draw.connect(draw_gems.bind(gems))
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		check(rendered>=2,"visual effects rendered")
	print("Boss checks ",tests,", failures ",failures)
	quit(1 if failures else 0)
