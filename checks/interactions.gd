extends SceneTree

const I:=preload("res://blessings.gd")
const S:=I.Sets
const B:=preload("res://patron_book.gd")
var p
var b
var w
var c
var host
var tests:=0
var errors:=0

func check(ok:bool,label:String):
	tests+=1
	if not ok:
		errors+=1
		if errors<=30:printerr(label)

func expect(value:float,want:float,label:String):
	check(absf(value-want)<0.001,"%s, got %.4f vs %.4f"%[label,value,want])

func _initialize():run.call_deferred()

func advance(n:=1):
	for j in n:b._physics_process(1.0/60)

func reset(ids:=[]):
	var nest=c.get_node("Life/Nest")
	nest.bonus_lives=0
	nest.phoenix_lives=0
	p.reset_blessings()
	p.position=Vector2.ZERO
	b.new_run()
	b.now=0
	b.stance=0
	for id in ids:check(p.grant(id),"grant "+str(id))
	for e in w.mobs:
		e.enter(e.Mode.WALK)
		e.position=Vector2(590,100)
		e.hp=1000
		e.max_hp=1000
	host.position=Vector2.ZERO
	w.indexed_count=-1

func items():
	reset([I.FRUIT])
	expect(p.shield,0,"Fruit starts as overflow capacity")
	p.shield=0
	p._restore_hp(3)
	expect(p.shield,3,"Fruit stores overflow")
	p.grant(I.WARD)
	expect(p.shield,8,"Ward joins existing overflow")
	p.shield=0
	p.tick_blessings(10)
	expect(p.shield,5,"Ward recharges only renewable amount")
	p.absorb_damage(5)
	p.tick_blessings(1.5)
	expect(p.shield,0,"Ward waits 1.5s after damage")
	p.tick_blessings(1)
	expect(p.shield,1.25,"Ward restores 25 percent per second")
	p.absorb_damage(1.25)
	p.tick_blessings(1)
	expect(p.shield,0,"Another hit resets the Ward delay")
	p.tick_blessings(1.5)
	expect(p.shield,1.25,"Only time beyond the delay counts")
	p.tick_blessings(3)
	expect(p.shield,5,"Ward fully recharges in 5.5s")
	p.grant(I.APPLE)
	p.grant(17)
	expect(p.regen,1.2,"Apple and Vital Heart")
	p._restore_hp(p.regen)
	expect(p.shield,6.2,"Apple overflows")
	p.set_stack(I.FRUIT,0)
	expect(p.shield,5,"Fruit removal clamps shield")
	reset([I.BOOTS,I.FANG,I.SHELL])
	var base:float=p.damage
	p.collect_xp()
	p.tick_blessings(4.5)
	p.collect_xp()
	p.tick_blessings(1)
	expect(p.defense,18,"Shell refreshed")
	expect(p.speed,p.BASE_SPEED*1.12,"Boots refreshed")
	expect(p.damage,base+2,"Fang refreshed")
	p.tick_blessings(4)
	expect(p.damage,base,"Fang expired")
	expect(p.defense,0,"Shell expired")
	reset([I.OVERDRIVE,I.BLENDER,I.RETRIBUTION,I.RAZER])
	p.orbit.trail(p.position)
	p.orbit.extra_cuts=1
	p.orbit.cut_timer=0
	p.reprisal=true
	p.report_hit(host,1,45)
	p.lock_blessings([I.OVERDRIVE,I.BLENDER,I.RETRIBUTION,I.RAZER])
	p.orbit._effects(0.02)
	expect(host.hp,1000,"stolen effects cannot become full basic attacks")
	check(p.bleeds.is_empty(),"stolen Razer leaves no phantom bleed")
	p.lock_blessings([])
	p.orbit._effects(0.02)
	expect(host.hp,1000,"returned gear does not replay old damage")
	reset([I.OVERDRIVE])
	p.orbit.trail(p.position)
	p.set_stack(I.OVERDRIVE,0)
	p.orbit._effects(0.02)
	expect(host.hp,1000,"sold trail does no damage")
	reset([I.ROCKS,I.HORIZON])
	expect(p.orbit.contacts.size(),4,"combined rocks")
	p.lock_blessings([I.HORIZON])
	expect(p.orbit.contacts.size(),3,"three rocks remain")
	p.lock_blessings([])
	expect(p.orbit.contacts.size(),4,"rocks returned")
	reset([I.PHOENIX,I.EGG])
	b.dev_set(B.FIRE,6,0,false)
	p.health=0
	c.get_node("Life/Nest").lose_life()
	expect(p.health,0.4*p.max_health,"Rebirth first")
	expect(p.collected,2,"Rebirth spends no items")
	p.health=0
	c.get_node("Life/Nest").lose_life()
	expect(p.health,p.max_health,"Phoenix second")
	expect(p.collected,1,"one life remains")
	expect(p.sets.counts[B.FIRE],1,"Ash Covenant updated")
	check(not p.can_receive(I.PHOENIX),"Phoenix consumed for run")

func stacks():
	reset([5,14,21,51,53])
	b.pairs[5]=true
	b.status(host,B.BLOOD)
	b.status(host,B.ROT)
	expect(b.state(host).poison,4,"Septicemia doubles Carrion Court")
	b.status(host,B.ROT)
	expect(b.state(host).poison,5,"poison cap")
	reset([I.RAZER])
	b.accept([B.ROT,0,0,-1])
	b.pairs[5]=true
	p.report_hit(host,1,45)
	expect(b.state(host).poison,2,"Septicemia sees a Razer wound")
	reset([8,12,16,63,64])
	b.accept([B.BLOOD,2,0,-1])
	b.techniques.cast(B.BLOOD,2,Vector2.RIGHT)
	b.status(host,B.BLOOD)
	expect(b.state(host).bleed,4,"Red Bargain doubles Red Chalice")
	b.status(host,B.BLOOD)
	expect(b.state(host).bleed,8,"wound cap")
	advance()
	expect(b.state(host).bleed,0,"eight wounds burst")
	reset([4,11,29,40])
	b.dev_set(B.STORM,5,0,false)
	b.bolts=4
	b.zone(host.position,5,B.STORM,1,"bolt")
	advance(2)
	expect(1000-host.hp,2*p.damage*1.2,"Overload uses Storm Choir power")
	expect(b.bolts,5,"Overload cannot count itself")
	reset([0,15,36,47,48])
	b.pairs[7]=true
	p.health=p.max_health-30
	var hp:float=p.health
	b.zone(host.position,5,B.SHADE,1,"echo")
	advance()
	expect(p.health-hp,(1000-host.hp)*0.08,"Blood Brothers and Night Watch")
	reset([I.RAZER,53,61,72])
	p.report_hit(host,1,40)
	p._tick_bleeds(0.5)
	expect(1000-host.hp,1.8,"Razer and three ailment items")
	reset([I.WARD])
	b.dev_set(B.SUN,1,0,false)
	b.techniques.cast(B.SUN,1,Vector2.RIGHT)
	p.shield=2
	p.shield_delay=0
	p.absorb_damage(50)
	expect(p.shield,2,"Sun Parry protects item shield")
	expect(p.shield_delay,0,"parried damage does not interrupt recharge")
	expect(b.shield,5,"Sun Parry shield")
	reset([3,6,7,20,22])
	b.accept([B.WIND,0,0,-1])
	for j in 2:b.attack(-1,Vector2.RIGHT)
	expect(b.effects.size(),2,"Gale Riders accelerates Thousand Cuts")
	reset([9,13,19,55,56])
	for j in 5:b.status(host,B.ICE)
	expect(b.slow(host),0,"Rimebound freeze")
	reset([1,18,26,31,66])
	b.hit(host,false)
	expect(b.factor(host,true),1.6,"Iron Roost fracture")
	reset([2,17,24,25,27])
	b.accept([B.SUN,0,0,-1])
	b.timers.reflect=b.now+0.1
	check(b.reflect(p.position),"successful reflection")
	expect(b.shield,2,"Sun Guard reflection shield")
	reset([77,78,79,80,81])
	for i in 9:expect(p.sets.boon_damage(i),1.92,"Eclipse all boons "+str(i))
	reset([23,28,33,58,59])
	b.status(host,B.FIRE)
	host.hp=0
	b.hit(host,true)
	check(b.effects.any(func(f):return f.kind=="blast"),"Ash Covenant death explosion")

func duos():
	# Each duo gets a specific trigger and outcome in addition to the catalog sweep.
	reset()
	b.pairs[0]=true
	b.status(host,B.ICE)
	b.zone(host.position,40,B.STORM,1,"bolt")
	advance(2)
	expect(1000-host.hp,2.5*p.damage,"Superconductivity")
	expect(b.slow(host),1,"Superconductivity spent chill")
	reset()
	b.pairs[1]=true
	b.status(host,B.FIRE)
	advance(82)
	expect(b.bolts,1,"Plasma calls a bolt from ordinary ignition")
	expect(b.state(host).fire,1,"Plasma bolt applies burn")
	advance(180)
	expect(b.bolts,1,"Plasma cannot loop")
	expect(b.state(host).fire,0,"Plasma settles")
	reset()
	b.pairs[2]=true
	b.pairs[18]=true
	b.zone(host.position,45,B.SHADE,1,"echo")
	advance()
	expect(1000-host.hp,1.35*p.damage,"Black Lightning")
	expect(b.state(host).poison,1,"Pale Host")
	reset()
	b.pairs[3]=true
	b.status(host,B.ROT)
	b.status(host,B.FIRE)
	expect(b.state(host).poison,0,"Chemical Warfare consumes poison")
	advance()
	expect(1000-host.hp,1.8*p.damage,"Chemical Warfare blast")
	reset()
	b.pairs[4]=true
	b.status(host,B.ICE)
	b.status(host,B.FIRE)
	advance()
	expect(1000-host.hp,2*p.damage,"Thermal Shock")
	reset()
	b.pairs[5]=true
	b.accept([B.ROT,0,0,-1])
	b.accept([B.BLOOD,0,0,-1])
	b.hit(host,false)
	expect(b.state(host).poison,2,"Septicemia on simultaneous poison and wound")
	reset()
	b.pairs[6]=true
	b.accept([B.BLOOD,2,0,-1])
	b.techniques.cast(B.BLOOD,2,Vector2.RIGHT)
	expect(b.shield,8,"Martyrdom and Red Bargain")
	p.sacrifice(5)
	expect(b.shield,13,"Martyrdom and other sacrifices")
	reset()
	b.pairs[8]=true
	b.travel(host.position,Vector2.RIGHT*100,3)
	advance(10)
	expect(1000-host.hp,p.damage,"Afterimage")
	reset()
	b.pairs[9]=true
	c.room=c.Room.ARENA
	p.combo=4
	p.add_combo("CRITICAL")
	c.room=c.Room.WAVES
	check(b.effects.any(func(f):return f.kind=="bolt"),"Thunderstorm fifth point")
	reset()
	b.pairs[10]=true
	b.pairs[11]=true
	b.accept([B.SUN,3,0,-1])
	p.dash_left=0.1
	check(b.reflect(host.position),"Divine Step")
	p.dash_left=0
	advance(10)
	expect(1000-host.hp,2.5*p.damage,"Fallen Angel and Seraphim")
	reset([1])
	b.pairs[12]=true
	b.pairs[14]=true
	b.accept([B.STONE,0,0,-1])
	b.status(host,B.ICE)
	w._hit_mob(0,1,1,false)
	var recoil:Vector2=host.recoil
	check(not recoil.is_zero_approx(),"Crushing Edge knockback")
	check(b.effects.any(func(f):return f.i==B.ICE),"Avalanche")
	check(b.effects.any(func(f):return f.kind=="chain"),"Railgun")
	advance()
	check(host.recoil.is_equal_approx(recoil),"passive hit preserves knockback")
	reset([3])
	b.pairs[13]=true
	expect(b.damage_factor(),1.208,"Terminal Velocity and Celsius")
	reset()
	b.pairs[15]=true
	b.status(host,B.ROT)
	b.status(host,B.ICE)
	advance(61)
	expect(b.state(host).rot,4,"Preservation keeps poison duration")
	expect(1000-host.hp,0.15*p.damage,"Preservation still deals damage")
	reset()
	b.pairs[16]=true
	b.perfect()
	advance()
	expect(1000-host.hp,p.damage,"Storm Ward")
	reset()
	b.pairs[17]=true
	p.health=50
	b.status(host,B.ROT)
	host.hp=0
	b.hit(host,true)
	expect(p.health,51,"Absolution")

func late_builds():
	reset([2,17,24,25,27])
	b.accept([B.SUN,3,0,-1])
	p.dash_left=0.1
	for j in 80:b.reflect(p.position)
	expect(b.shield,p.max_health*0.25,"reflection shield cap")
	b.protect(10)
	b.reflect(p.position)
	expect(b.shield,p.max_health*0.25+10,"other shielding retained")
	p.dash_left=0
	advance(362)
	expect(b.shield,0,"reflection guard expires")

	reset([20,22,32,62,75,77,78,79,80,81])
	b.accept([B.BLOOD,2,1,-1])
	b.techniques.cast(B.BLOOD,2,Vector2.RIGHT)
	var frenzy:float=0.5*1.25*1.5
	expect(p.attack_interval(),p.ATTACK_INTERVAL/(1+p.haste/100+frenzy),"additive Red Bargain")
	p.combo=100
	expect(p.attack_interval(),p.SLASH_TIME,"swing duration floor")

	reset([I.AXE,8,12,16,63,64])
	b.accept([B.BLOOD,0,0,-1])
	b.accept([B.ROT,0,0,-1])
	p.perfect_ready=true
	p._slash(Vector2.RIGHT)
	check(p.axes.shots.size()==1,"bonus axe launched")
	var first:Dictionary=p.axes.shots[0]
	var hp:float=host.hp
	expect(b.state(host).bleed,2,"Red Chalice on swing")
	expect(b.state(host).poison,1,"poison on swing")
	p.axe_impact(p.active_slash(),first)
	check(host.hp<hp,"bonus axe still deals damage")
	expect(b.state(host).bleed,2,"same swing cannot double wounds")
	expect(b.state(host).poison,1,"same swing cannot double poison")
	p._slash(Vector2.RIGHT)
	expect(b.state(host).poison,2,"new attack applies poison")
	p.axe_impact(p.active_slash(),first)
	expect(b.state(host).poison,2,"old axe remembers its swing")
	var another=w.mobs[1]
	host.position=Vector2(500,100)
	another.position=Vector2.ZERO
	w.indexed_count=-1
	p.axe_impact(p.active_slash(),first)
	expect(b.state(another).poison,1,"new target gets infusion")
	p.slash_left=0

	reset()
	b.pairs[1]=true
	for j in 5:w.mobs[j].position=Vector2(8*j,0)
	b.zone(Vector2.ZERO,80,B.FIRE,0.25,"blast")
	advance(10)
	expect(b.bolts,1,"one Plasma bolt per explosion")

	reset()
	b.accept([B.FIRE,4,0,-1])
	var middle=w.mobs[1]
	var far=w.mobs[2]
	middle.position=Vector2(80,0)
	middle.hp=0.1
	far.position=Vector2(140,0)
	b.status(host,B.FIRE)
	host.hp=0
	b.hit(host,true)
	advance(3)
	expect(middle.hp,0,"primary fire blast")
	expect(1000-far.hp,0.5*p.damage,"secondary blast damage")
	expect(b.state(far).fire,0,"secondary cannot reignite")

func queues():
	reset()
	for j in b.FX_LIMIT:b.zone(Vector2(700,0),5,B.WIND,0)
	b.zone(host.position,50,B.STORM,1,"chain")
	b.zone(host.position,50,B.SHADE,1,"echo",0.1)
	check(b.effects.size()==b.FX_LIMIT,"overflow stays outside visual slots")
	advance()
	expect(1000-host.hp,p.damage,"full visuals retain lightning")
	advance(7)
	expect(1000-host.hp,2*p.damage,"full visuals retain delayed echo")
	reset()
	for j in 8:w.mobs[j].position=Vector2(j,0)
	var f:={"at":Vector2.ZERO,"r":40.0,"i":B.FIRE,"power":1.0,"kind":"cinder","exclude":0}
	for pass_index in 10:
		b.contacts_left=1
		if b.resolve(f):break
	expect(w.mobs.filter(func(m):return m.hp<1000).size(),3,"sliced burn splash stops at three")
	reset([4,11,29,40,41])
	for j in 10:w.mobs[j].position=Vector2(j,0)
	b.accept([B.STORM,4,0,-1])
	b.zone(Vector2.ZERO,50,B.STORM,1,"chain",0,0.27,host.get_instance_id())
	advance()
	expect(w.mobs.filter(func(m):return m.hp<1000).size(),7,"Storm Choir and Conductivity")
	expect(host.hp,1000,"chain excludes host")

func run():
	change_scene_to_file("res://courtyard.tscn")
	await scene_changed
	c=current_scene
	p=c.get_node("Player")
	p.evolutions.transient=true
	p.evolutions.profile=ConfigFile.new()
	c.get_node("Life/Nest").new_run()
	while not c.can_process():await process_frame
	w=c.waves
	w.new_run(617)
	c.start_stage(1,false)
	c.get_node("Route").reset()
	p.evolutions.unlock_all()
	host=w.mobs[0]
	b=c.patrons
	items()
	stacks()
	duos()
	queues()
	late_builds()
	print("Interactions ",tests,", failures ",errors)
	quit(1 if errors else 0)
