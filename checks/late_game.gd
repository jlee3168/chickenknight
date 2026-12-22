extends SceneTree
# Use a fixed 60 Hz clock, isolated save data and the same encounters for each loadout.
const I:=preload("res://blessings.gd")
const B:=preload("res://patron_book.gd")
const DT:=1.0/60.0
const BUILDS:=[
	["Storm Choir",[4,11,29,40,41,42,43,69,0,15,36,47,48,8,12,20,75,59,23,22],"00 04 05 06 01 02 03 50 54 40 d0 d1"],
	["Ash Covenant",[23,28,33,58,59,60,61,74,10,53,72,51,30,21,8,12,4,11,20,36],"50 54 55 56 51 52 53 30 34 35 36 d3"],
	["Carrion Court",[5,14,21,30,51,52,53,54,72,8,12,16,63,64,61,9,55,13,36,20],"30 34 35 36 31 32 33 70 75 40 d5 d15"],
	["Rimebound",[9,13,19,55,56,57,73,0,15,36,47,48,49,50,4,11,29,20,23,59],"40 41 42 43 44 45 46 50 55 00 d0 d4"],
	["Gale Riders",[3,6,7,20,22,32,62,75,0,15,36,47,48,8,12,16,63,64,31,23],"60 61 62 63 64 65 66 00 05 85 d9 d13"],
	["Iron Roost",[1,18,26,31,66,67,68,2,17,24,25,27,44,45,46,70,19,9,13,20],"80 81 82 83 84 85 86 40 00 14 d12 d14"],
	["Red Chalice",[34,8,12,16,63,64,65,76,20,22,32,75,53,61,72,36,4,11,29,23],"70 71 72 73 74 75 76 30 35 15 d5 d6"],
	["Night Watch",[0,15,36,47,48,49,50,71,4,11,29,40,41,42,43,69,20,32,75,8],"20 21 22 23 24 25 26 00 05 70 d2 d7"],
	["Sun Guard",[2,17,24,25,27,44,45,46,70,9,13,19,55,56,57,73,30,72,53,64],"10 11 12 13 14 15 16 30 35 50 d17 d11"],
	["Eclipse caster",[77,78,79,80,81,0,15,36,47,48,49,50,71,23,28,58,59,60,61,74],"00 05 50 55 40 41 52 03 20 d0 d4 d2"],
	["Eclipse tank",[77,78,79,80,81,2,17,24,25,27,44,45,46,70,30,9,19,55,56,73],"10 11 12 13 14 15 16 30 34 35 36 d17"],
	["Crit axes",[77,78,79,80,81,4,11,29,40,41,42,43,69,15,36,47,48,71,34,75],"20 24 25 26 00 01 05 63 72 d2 d7 d9"],
	["Frost venom",[30,51,52,53,54,72,9,13,19,55,56,57,73,23,58,59,61,74,8,36],"30 34 35 36 40 44 45 46 31 42 43 d15"],
	["XP skirmish",[3,6,7,20,22,32,62,75,21,23,24,51,52,54,14,8,16,64,9,36],"60 64 65 66 63 30 31 50 52 55 35 d3"],
	["Orbit swarm",[18,26,31,66,68,19,9,13,55,57,20,22,32,62,75,28,23,59,36,0],"80 84 85 86 00 04 03 51 52 50 d1 d14"],
	["Mixed basics",[0,1,2,3,4,6,7,8,9,11,12,13,14,16,17,18,19,20,21,25],"00 01 04 05 06 30 32 33 34 35 40 d15"]
]
var c
var w
var p
var b
var nest
var route
var owl
var failures:=0
var current:=""
var live:=false

func _initialize():run.call_deferred()

func check(ok:bool,why:String):
	if not ok:
		failures+=1
		if failures<15:printerr(current," ",why)

func setup(build:Array,trial:int,boss:bool):
	current=build[0]
	nest.bonus_lives=0
	nest.phoenix_lives=0
	p.reset_blessings()
	p.relic.id=-1
	p.stun_left=0
	p.push_left=0
	p.push_cooldown=0
	p.last_direction=Vector2.RIGHT
	w.new_run(trial)
	c.boss_order.assign([0,1,2,3,4,5])
	b.new_run()
	b.now=0.0
	c.start_stage(5,false,false,boss,0.0 if boss else 240.0)
	if route.intro:
		route.intro.finish(route)
		route.intro=null
	if boss:
		owl.show()
		c._finish_entrance()
		owl.position=Vector2.ZERO
		owl.lift=0
		p.position=Vector2(-32,0)
	else:
		w.level=35
		w.events.plan.x=-1
		p.position=Vector2.ZERO
		# Same ring of approaching units with different enemy types mixed throughout.
		var targets:Array=w.mobs.duplicate()
		targets.shuffle()
		for j in targets.size():
			var m=targets[j]
			m.position=Vector2.from_angle(j*2.39996)*Vector2(1,0.5)*(80+sqrt(j+0.5)*21)
			m.enter(m.Mode.WALK)
		w.indexed_count=-1
	check(build[1].size()==20 and build[2].split(" ").size()==12,"loadout size")
	equip_build(build)
	seed(trial)
	b.rng.seed=trial

func equip_build(build:Array):
	for id in build[1]:
		var curse:=I.CURSE_IDS.find(id)
		if curse<0:check(p.grant(id),"grant "+str(id))
		else:
			var source:int=I.CURSE_SOURCES[curse]
			check(p.grant(source),"curse source")
			p.convert_stack(source,1)
		check(p.stack_count(id)==1,"missing item "+str(id))
	check(p.collected==build[1].size(),"inventory")
	for token in build[2].split(" "):
		if token.begins_with("d"):
			var duo:=int(token.substr(1))
			var pair:Array=B.PAIRS[duo]
			check(pair[0] in b.sworn and pair[1] in b.sworn,"missing oath "+token)
			b.accept([pair[0],7,4,duo])
		else:
			var god:=int(token[0])
			var slot:=int(token[1])
			if slot==6:check(b.has(god,4) and b.has(god,5) and (b.slots.has(god) or b.has(god,0)),"miracle "+token)
			b.accept([god,slot,3 if slot==6 else 1,-1])
	check(b.sworn.size()<=4 and b.powers.size()+b.pairs.size()==build[2].split(" ").size(),"illegal gifts")
	check(b.slots[1]>=0 and b.slots[2]>=0,"techniques")
	b.gift_time=0.0
	p.health=p.max_health
	p.critical=false

func step(frame:int,boss:bool):
	if boss and live:
		# Let the full boss AI, attacks, knockback and cinematics run.
		owl._physics_process(DT)
		c.get_node("Impact").pending=false
		if not p.is_physics_processing():return
		var gap:Vector2=owl.position-p.position
		p.last_direction=gap.normalized()
		if gap.length()>40 and p.dash_left<=0 and p.stun_left<=0:
			p._displace(gap.normalized()*minf(gap.length()-40,p.speed*DT))
		if p.health<p.max_health*0.55 and p.potions>0 and frame%30==0:p.heal()
		if p.dash_left<=0 and p.dashes_spent<p.max_dashes:
			if (owl.phase==owl.Phase.SWEEP and not owl.hit) or (owl.phase==owl.Phase.BACKSWING and owl.elapsed>=-0.04 and not owl.hit):
				p.queued_dash=p.last_direction
			elif owl.phase==owl.Phase.CROW and frame%100==0:p.queued_dash=p.last_direction
	elif boss:
		# Fix contact distance and skip immunity cinematics to measure damage uptime.
		if owl.in_transition():owl._finish_transition()
		if owl.throwing():owl._finish_throw()
		p.position=Vector2(-32,0)
		p.last_direction=Vector2.RIGHT
	else:
		if frame%135==85:p.queued_dash=Vector2.RIGHT if p.position.x<0 else Vector2.LEFT
		p.last_direction=Vector2.RIGHT if p.position.x<=0 else Vector2.LEFT
		w.pickups.drops.clear()
		w.advance(DT)
	if p.health<=0:
		if b.revive():pass
		elif p.stack_count(I.PHOENIX)>0:p.phoenix_revive()
		else:return
	p.attack_tapped=true
	if frame%300==2:p.pending_technique=0
	if frame%600==24:p.pending_technique=1
	p.moves._physics_process(DT)
	p._physics_process(DT)
	b._physics_process(DT)

func simulate(build:Array,trial:int,boss:bool):
	setup(build,trial,boss)
	var base:int=w.mobs.size()
	var peak:=0
	var last:=0
	var start:=Time.get_ticks_usec()
	var duration:=1800 if live else 900 if boss else 720
	for frame in duration:
		step(frame,boss)
		last=frame+1
		peak=maxi(peak,b.due.size()+b.hidden_zones.size())
		if paused or p.health<=0 or (boss and owl.health<=0) or (not boss and w.mobs.is_empty()):break
	check(not paused,"unexpected menu")
	check(is_finite(p.health) and p.shield<=p.max_shield,"health/shield")
	var ms:float=(Time.get_ticks_usec()-start)/1000.0
	var score:float=owl.max_hp-owl.health if boss else base-w.mobs.size()
	print("RESULT|%s|%d|%s|%.2f|%.2f|%.2f|%d|%d|%.1f|%.1f|%d"%[current,trial,"boss" if boss else "wave",score,last*DT,100*p.health/p.max_health,peak,p.combo,ms,b.shield+p.shield,base])

func run():
	change_scene_to_file("res://courtyard.tscn")
	await scene_changed
	c=current_scene
	w=c.waves
	p=c.get_node("Player")
	b=c.patrons
	route=c.get_node("Route")
	owl=c.get_node("Owl")
	nest=c.get_node("Life/Nest")
	p.evolutions.transient=true
	p.evolutions.profile=ConfigFile.new()
	nest.new_run()
	while not c.can_process():await process_frame
	p.evolutions.unlock_all()
	p.choose_bird(0)
	var args:=OS.get_cmdline_user_args()
	live=args.has("--fight")
	var cases:=BUILDS.duplicate(true)
	if args.has("--variants"):
		cases=[BUILDS[11]]
		for change in [[34,0],[36,19],[15,19],[81,19],[75,19],["72","42"],["00","40"]]:
			var variant:Array=BUILDS[11].duplicate(true)
			variant[0]+=" without "+str(change[0])
			if change[0] is int:variant[1][variant[1].find(change[0])]=change[1]
			else:
				variant[2]=variant[2].replace(change[0],change[1])
				if change[0]=="72":variant[2]=variant[2].replace("d7","45")
				if change[0]=="00":variant[2]=variant[2].replace("01 05","41 74").replace("d2 d7 d9","d7 45 44")
			cases.append(variant)
	for trial in [617,9001,31817]:
		for build in cases:
			if not args.has("--waves"):simulate(build,trial,true)
			if not live and not args.has("--boss"):simulate(build,trial,false)
			paused=true
			await process_frame
			paused=false
		if args.has("--quick"):break
	print("Late game failures ",failures)
	quit(1 if failures else 0)
