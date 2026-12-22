extends SceneTree

# Exercise each item alone and every cumulative breakpoint with each of the
# nine patrons' seven gifts and all duos. Keep the same live wave throughout.
const I:=preload("res://blessings.gd")
const S:=I.Sets
const B:=preload("res://patron_book.gd")
var c
var p
var b
var w
var nest
var host
var neighbor
var failures:=0
var builds:=0
var cases:=0
var grants:=0
var tiers:=0
var context:=""

func check(ok:bool,reason:String):
	if ok:return
	failures+=1
	if failures<=20:printerr(context," / ",reason)

func clear():
	nest.bonus_lives=0
	nest.phoenix_lives=0
	b.new_run()
	p.reset_blessings()
	check(p.collected==0 and p.sets.stats.is_empty() and p.sets.counts.count(0)==10,"run reset")

func give(id:int):
	var curse:=I.CURSE_IDS.find(id)
	if curse>=0:
		var source:int=I.CURSE_SOURCES[curse]
		check(p.grant(source),"source")
		p.convert_stack(source,1)
		check(not p.can_receive(source),"can't replace a held curse")
	else:check(p.grant(id),"grant "+str(id))
	check(p.stack_count(id)==1 and not p.can_receive(id),"unique "+str(id))

func add(expected:Dictionary,modifiers:Dictionary,g:int):
	for key in modifiers:
		var stat:String="patron"+str(g) if key=="power" else key
		expected[stat]=expected.get(stat,0.0)+modifiers[key]

func measure(ids:Array):
	var expected:={}
	var pieces:={}
	for id in ids:
		var g:=S.group(id)
		pieces[g]=pieces.get(g,0)+1
		if id>=40:add(expected,S.EXTRA[id-40][4],g)
	for g in S.NAMES.size():
		var n:int=pieces.get(g,0)
		check(p.sets.counts[g]==n,"piece count "+str(g))
		for tier in range(3,n+1):add(expected,S.BONUSES[g][tier-3],g)
	for key in S.TEXT:
		if key!="power":check(is_equal_approx(p.sets.bonus(key),float(expected.get(key,0))),"stat "+key)
	for i in B.NAMES.size():
		var scale:float=1+(expected.get("all",0.0)+expected.get("patron"+str(i),0.0))/100.0
		check(is_equal_approx(p.sets.boon_damage(i),scale),"boon power "+str(i))
	check(p.collected==ids.size()+p.locked_blessings.size(),"inventory count including temporarily stolen gear")
	for k in [1,2]:
		var scale:float=1+expected.get("pierce" if k==1 else "charge",0.0)/100.0
		check(is_equal_approx(p.moves.technique_scale(k),scale),"technique scale")

func exercise(i:int,k:int,pair:=-1):
	b.new_run()
	p.bleeds.clear()
	p.reprisal=false
	p.position=Vector2.ZERO
	p.health=p.max_health*0.35
	p.critical=false
	p.slash_left=0.1
	p.slash_charge=-1
	p.moves.reset()
	p.dash_left=0
	b.now=0
	b.stance=0
	for m in [host,neighbor]:
		m.hp=m.max_hp
		m.recoil=Vector2.ZERO
	host.position=Vector2(22,0)
	neighbor.position=Vector2(58,0)
	w.indexed_count=-1
	if pair<0:
		b.accept([i,k,1 if k<6 else 3,-1])
		check(b.has(i,k),"missing gift")
		check(not b.gift(i,k)[0].is_empty(),"missing gift text")
		if k<4 and b.ELEMENTS.has(i):check(b.infusions.has(i),"missing infusion")
	else:
		var duo:Array=B.PAIRS[pair]
		for god in [duo[0],duo[1]]:b.accept([god,0,0,-1])
		b.accept([duo[0],7,4,pair])
		check(b.pairs.has(pair),"missing duo")
	# Use real damage, set multipliers and hit callbacks, with no kills.
	var hp:float=host.hp
	var direct:float=p.slash_damage()*p.relic.multiplier(host,true)
	w._hit_mob(0,p.slash_damage(),1.0,false)
	check(absf(hp-host.hp-direct)<0.001,"direct damage "+str([i,k,pair]))
	b.attack(-1,Vector2.RIGHT)
	if k==1 or k==2:
		b.techniques.cast(i,k,Vector2.RIGHT)
		var action:Dictionary=b.techniques.active[i+(k-1)*9]
		check(is_equal_approx(action.power,1.25*p.moves.technique_scale(k)),"cast scaling")
	if k==3 or pair>=0:b.travel(Vector2.ZERO,Vector2(15,0),3)
	b.perfect()
	b.reflect(p.position)
	p.absorb_damage(0.5)
	b._physics_process(1.0/60)
	b._physics_process(0.14)
	b._physics_process(0.13)
	check(is_finite(p.damage) and p.damage>0 and p.attack_interval()>0,"damage or speed")
	check(p.health>0 and p.health<=p.max_health and p.shield>=0 and p.shield<=p.max_shield,"HP or shield")
	check(host.hp>0 and host.hp<hp and neighbor.hp>0,"target HP")
	cases+=1

func test_build(ids:Array):
	measure(ids)
	for i in B.NAMES.size():
		for k in 7:exercise(i,k)
	for j in B.PAIRS.size():exercise(-1,-1,j)
	b.new_run()
	p.slash_left=0
	p.health=p.max_health
	builds+=1

func mixed_inventory():
	# Exercise live slot replacements and theft with a full, changing inventory.
	seed(617)
	for run_index in 40:
		context="mixed "+str(run_index)
		clear()
		var ids:=[]
		var pool:=I.ordered_ids().duplicate()
		pool.shuffle()
		for id in pool:
			if id in I.CURSE_IDS:continue
			give(id)
			ids.append(id)
			if ids.size()==I.CAPACITY:break
		for j in 20:
			context="mixed "+str([run_index,j])
			var cards:Array=c.get_node("Route").roll_items()
			check(cards.size()==3,"full inventory offers")
			var incoming:=I.NAMES.find(cards[0])
			var at:=randi_range(0,ids.size()-1)
			check(p.grant(incoming,ids[at]),"swap")
			ids[at]=incoming
			check(p.inventory_full(),"capacity")
			measure(ids)
			if j%5==0:
				p.lock_blessings(ids.slice(0,3))
				measure(ids.slice(3))
				check(not p.grant(I.NAMES.find(cards[1]),ids[0]),"stolen item can't be traded")
				p.lock_blessings([])
				measure(ids)
			# Grant the same offers a player could select, keeping four oaths.
			var patron: int=b.pool().pick_random()
			var rows:Array=b.options(patron,j%2==0)
			b.accept(rows.pick_random())
			check(b.sworn.size()<=4,"oath limit")
			for k in 4:
				if b.slots[k]>=0:check(b.has(b.slots[k],k),"stale slot")
			for god in b.ELEMENTS:
				var best:=0.0
				for k in 4:best=maxf(best,b.power(god,k))
				check(b.infusions.get(god,0.0)==best,"infusion replacement")
			p.collect_xp()
			p.position=Vector2.ZERO
			host.position=Vector2(25,0)
			host.hp=host.max_hp
			neighbor.hp=neighbor.max_hp
			w.indexed_count=-1
			p.slash_left=0.1
			b.attack(-1,Vector2.RIGHT)
			w._hit_mob(0,p.slash_damage(),1.0,false)
			for k in [1,2]:
				if b.slots[k]>=0:b.techniques.cast(b.slots[k],k,Vector2.RIGHT)
			for frame in 5:b._physics_process(1.0/60)
			check(host.hp>0 and host.hp<host.max_hp and is_finite(p.damage),"mixed hit")
			check(p.health>0 and p.health<=p.max_health and p.shield<=p.max_shield,"mixed health")
	print("Full inventories 40, swaps 800")

func _initialize():run.call_deferred()

func run():
	change_scene_to_file("res://courtyard.tscn")
	await scene_changed
	c=current_scene
	p=c.get_node("Player")
	p.evolutions.transient=true
	p.evolutions.profile=ConfigFile.new()
	nest=c.get_node("Life/Nest")
	nest.new_run()
	while not c.can_process():await process_frame
	w=c.waves
	b=c.patrons
	w.new_run(617)
	c.start_stage(1,false)
	c.get_node("Route").reset()
	p.evolutions.unlock_all()
	p.relic.id=-1
	for m in w.mobs:
		m.enter(m.Mode.WALK)
		m.position=Vector2(780,180)
		m.max_hp=10000
		m.hp=m.max_hp
	host=w.mobs[0]
	neighbor=w.mobs[1]
	for id in I.ordered_ids():
		context=I.NAMES[id]
		clear()
		check(not I.description(id).is_empty(),"description")
		give(id)
		test_build([id])
		p.lock_blessings([id])
		check(p.stack_count(id)==0 and p.sets.counts[S.group(id)]==0 and p.collected==1,"disabled slot")
		p.lock_blessings([])
		measure([id])
		check(p.set_stack(id,0) and p.collected==0,"remove")
		measure([])
		grants+=1
	print("Items ",grants,", individual matchups ",cases)
	for g in S.NAMES.size():
		clear()
		var ids:=[]
		for id in I.ordered_ids():
			if S.group(id)!=g or id in [I.GRAVE_TOME,I.CROOKED_REACH]:continue
			context=S.NAMES[g]+" "+str(ids.size()+1)
			give(id)
			ids.append(id)
			if ids.size()<3:continue
			check(not S.effect(g,ids.size()).is_empty(),"tier description")
			test_build(ids)
			p.lock_blessings([id])
			measure(ids.slice(0,-1))
			p.lock_blessings([])
			measure(ids)
			tiers+=1
		check(ids.size()==S.maximum(g),"reachable maximum")
	mixed_inventory()
	check(cases==builds*(9*7+B.PAIRS.size()),"case count")
	print("Sets ",S.NAMES.size(),", tiers ",tiers,", total builds ",builds,", matchups ",cases,", failures ",failures)
	quit(1 if failures else 0)
