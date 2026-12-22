extends SceneTree
const B:=preload("res://patron_book.gd")
var b
var p
var w
var host
var neighbor
var errors:=0

func _initialize():run.call_deferred()

func expect(actual:float,expected:float,key:String):
	if absf(actual-expected)>0.001:
		printerr(key," expected ",expected," got ",actual)
		errors+=1

func advance(steps:int):
	for i in steps:b._physics_process(1.0/60)

func reset():
	b.clear_stage()
	b.now=0.0
	b.powers.clear()
	b.pairs.clear()
	b.infusions.clear()
	host.hp=100
	neighbor.hp=100
	w.indexed_count=-1

func run():
	change_scene_to_file("res://courtyard.tscn")
	await scene_changed
	var c=current_scene
	p=c.get_node("Player")
	p.evolutions.transient=true
	c.get_node("Life/Nest").new_run()
	while not c.can_process():await process_frame
	w=c.waves
	w.new_run(617)
	c.start_stage(1,false)
	c.get_node("Route").reset()
	paused=true
	b=c.patrons
	host=w.mobs[0]
	neighbor=w.mobs[1]
	for e in [host,neighbor]:
		e.enter(e.Mode.WALK)
		e.max_hp=100
	host.position=p.position+Vector2(90,0)
	neighbor.position=host.position+Vector2(46,0)
	var power:float=p.damage
	reset()
	for j in 6:b.status(host,B.ROT)
	expect(p.relic.incoming(host),0.80,"Venom weakens")
	for j in 5:b.status(c.get_node("Owl"),B.ROT)
	expect(p.relic.incoming(c.get_node("Owl")),0.90,"Boss resists venom")
	advance(241)
	expect(100-host.hp,3*power,"4 ticks at five stacks")
	expect(p.relic.incoming(host),1,"Venom expires")
	reset()
	b.status(host,B.BLOOD)
	advance(90)
	expect(host.hp,100,"No bleed ticks")
	b.status(host,B.BLOOD)
	advance(45)
	expect(host.hp,100,"Fresh wound delays rupture")
	advance(76)
	expect(100-host.hp,1.2*power,"Two wounds")
	for j in 8:b.status(host,B.BLOOD)
	advance(1)
	expect(100-host.hp,7.2*power,"Immediate eight wounds")
	expect(b.state(host).bleed,0,"Wounds spent")
	reset()
	for j in 3:b.status(host,B.BLOOD)
	expect(b.techniques.contact("harvest",host,host.position),3.55,"Reap")
	advance(130)
	expect(host.hp,100,"Reap spent wounds once")
	reset()
	b.status(host,B.FIRE)
	advance(60)
	expect(host.hp,100,"Burn delay")
	b.status(host,B.FIRE)
	advance(13)
	expect(100-host.hp,1.05*power,"Heat did not reset fuse")
	expect(100-neighbor.hp,0.525*power,"Splash")
	reset()
	for j in 3:b.status(host,B.FIRE)
	advance(1)
	expect(100-host.hp,1.35*power,"Immediate three heat")
	advance(85)
	expect(100-neighbor.hp,0.675*power,"Splash cannot reignite")
	reset()
	for j in 5:b.status(host,B.ICE)
	expect(b.slow(host),0.60,"Five chill")
	b.techniques.contact("shatter",host,host.position)
	expect(b.slow(host),0,"Freeze")
	advance(190)
	expect(b.slow(host),1,"Thaw")
	reset()
	b.powers[8*7+5]=1.0
	b.state(host).armor=4
	b.techniques.contact("fault",host,host.position)
	expect(b.factor(host),1.25,"Armor boosts passive hits")
	expect(b.factor(host,true),1.85,"Fracture adds 60%")
	w._hit_mob(w.mobs.find(host),1,0,false)
	expect(b.factor(host,true),1.25,"Fracture spent")
	reset()
	b.zone(host.position,185,B.STORM,0.35,"chain",0,0.27,host.get_instance_id())
	advance(1)
	expect(host.hp,100,"Lightning excludes source")
	expect(100-neighbor.hp,power*0.35,"Instant lightning")
	reset()
	# Executioner must use the same threshold for its hit bonus and visual.
	# Mobs use hp/max_hp, soldiers health/max_health, the Owl health/max_hp.
	b.powers[B.SHADE*7+5]=1.0
	host.hp=24
	expect(b.factor(host,true),1.3,"Executioner on wave mob")
	var soldier=w.soldiers.front()
	soldier.health=soldier.max_health*0.20
	expect(b.factor(soldier,true),1.3,"Executioner on soldier")
	c.start_stage(c.boss_order.find(c.Room.ARENA),false,false,true)
	var owl=c.get_node("Owl")
	owl.health=owl.max_hp*0.25
	expect(b.factor(owl,true),1,"Executioner threshold")
	owl.health-=1
	expect(b.factor(owl,true),1.3,"Executioner on Owl")
	b.infusions[B.ROT]=1.0
	p.report_hit(owl,1,145,false)
	expect(b.flares.size(),1,"Executioner hit feedback on Owl")
	expect(b.state(owl).poison,1,"Owl hit continued into status processing")
	print("Status checks. Errors ",errors)
	quit(1 if errors else 0)
