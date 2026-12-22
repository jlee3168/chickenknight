extends SceneTree
const I:=preload("res://blessings.gd")
const S:=I.Sets
var errors:=0
var gained:=[]
var lost:=[]

func check(ok:bool,message:String):
	if not ok:
		errors+=1
		printerr(message)

func _initialize():run.call_deferred()

func capture(label:String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/check-"+label+".png")

func run():
	change_scene_to_file("res://courtyard.tscn")
	await scene_changed
	var c=current_scene
	var p=c.get_node("Player")
	var tracker=p.evolutions
	tracker.transient=true
	tracker.profile=ConfigFile.new()
	c.get_node("Life/Nest").new_run()
	while not c.can_process():await process_frame
	var w=c.waves
	w.new_run(617)
	c.start_stage(1,false)
	var r=c.get_node("Route")
	r.reset()
	paused=true
	var base:=[]
	for i in S.NAMES.size():base.append(I.visible_limit(i,tracker))
	check(base==[6,6,6,5,6,5,6,5,5,0],"Fresh limits "+str(base))
	tracker.unlock_prize(69)
	check(I.visible_limit(0,tracker)==7,"Seventh Storm tier missing")
	tracker.unlock_all()
	p.set_activated.connect(func(g,n):gained.append([g,n]))
	p.set_lost.connect(func(g,n):lost.append([g,n]))
	for g in S.NAMES.size():
		var members:=[]
		for id in I.ordered_ids():
			if S.group(id)==g and not id in [35,38]:members.append(id)
		var limit:=S.maximum(g)
		check(I.visible_limit(g,tracker)==limit and members.size()==limit,S.NAMES[g]+" maximum")
		gained.clear()
		lost.clear()
		for id in members:
			if id==34:
				p.grant(0)
				p.convert_stack(0,1)
				check(not p.can_receive(0),"Conflicting curse")
			else:check(p.grant(id),"Could not grant "+str(id))
			check(not p.can_receive(id),"Duplicate "+str(id))
		check(p.sets.counts[g]==limit and gained.size()==limit-2,S.NAMES[g]+" tiers")
		check(p.sets.crest(g),"Missing crest")
		if g==1:
			check(is_equal_approx(p.regen,0.596) and is_equal_approx(p.max_health,132.0),"Sun Guard maximum stats")
		if g==4 or g==8:
			p.convert_stack(13 if g==4 else 1,1)
			check(p.sets.counts[g]==limit,"Same-set curse lost tier")
		p.lock_blessings([members.back()])
		check(p.sets.counts[g]==limit-1 and lost.has([g,limit]),"Magpie "+S.NAMES[g])
		p.lock_blessings([])
		check(p.sets.counts[g]==limit,"Restored count")
		c.get_node("Life/Nest").bonus_lives=0
		c.get_node("Life/Nest").phoenix_lives=0
		p.reset_blessings()
	# Full inventory, including two nearly complete sets.
	for id in [2,17,24,25,27,44,45,46,4,11,29,40,41,42,43,69,0,47,48,3]:
		check(p.grant(id),"Full inventory "+str(id))
	var h=c.get_node("HUD/Bars")
	check(p.inventory_full() and p.gains_set_bonus(70,69),"Missing upgrade")
	check(not p.gains_set_bonus(70,44),"Same-set swap should be neutral")
	r.leveling=true
	seed(617)
	var upgrades:=0
	var premium:=0
	for j in 500:
		var options=r.roll_items()
		check(options.size()==3 and options[0]!=options[1] and options[1]!=options[2],"Duplicates")
		if options.any(func(name):return p.gains_set_bonus(I.NAMES.find(name))):upgrades+=1
		for key in options:
			var id:=I.NAMES.find(key)
			check(p.can_receive(id) and not id in I.CURSE_IDS,"Invalid reward")
			if I.RARITY[id]>0:premium+=1
	print("Full build, 500 offers with an upgrade ",upgrades,". Non-Common cards ",premium," / 1500")
	r.leveling=false
	r.chest_reward=true
	for tier in range(1,5):
		r.chest_tier=tier
		for i in 12:
			var cards:Array=r.roll_items()
			check(cards.any(func(key):return I.RARITY[I.NAMES.find(key)]==tier),"Missing chest tier")
	r.chest_reward=false
	var pools:Array=tracker.drop_pools(p)
	var chest=w.chests.front()
	chest.tier=I.Tier.MYTHIC
	pools[I.Tier.MYTHIC].clear()
	check(chest.cost(chest.offer_tier(pools))==4,"Exhausted chest")
	r.leveling=true
	r.offers=r.roll_items()
	var old:Array=r.offers.duplicate()
	c.house.silver=10
	check(c.house.reroll(r.offers,r.roll_items) and c.house.silver==0 and old!=r.offers,"Reroll")
	var images:=OS.get_cmdline_user_args().has("--images")
	if images:
		h.show_rewards(r.offers,"")
		h.inventory.player=p
		h.inventory.target=1
		h.inventory.show()
		await capture("sets")
		h.inventory.buffs=true
		h.inventory.queue_redraw()
		await capture("buffs")
		h.inventory.hide()
	h.exchange.open(70)
	check(h.exchange._loses_bonus(69),"No set loss warning")
	if images:await capture("trade")
	h.exchange.hide()
	check(p.grant(70,69) and p.collected==20 and p.sets.counts[1]==9 and p.sets.counts[0]==7,"Swap")
	if images:
		h.get_node("Rewards").hide()
		var guide=c.find_child("FieldGuide",true,false)
		var ancestor=guide.get_parent()
		while ancestor and ancestor!=c:
			if ancestor.has_method("show"):ancestor.show()
			ancestor=ancestor.get_parent()
		h.hide()
		guide.open(0)
		guide.select(guide.ids.find(70))
		await capture("guide")
		tracker.profile=ConfigFile.new()
		guide.open(0)
		guide.select(guide.ids.find(70))
		await capture("locked")
		guide.open(5)
		guide.select(11)
		await capture("status-key")
	# The technique queue is independent of the passive visual limit.
	var b=c.patrons
	for j in b.FX_LIMIT:b.zone(p.position,20,5,0.2,"blast")
	b.technique_zone(p.position,100,4,1.5,"shatter")
	check(b.effects.back().kind=="shatter","Technique lost due to visual cap")
	print("Set and loot checks. Errors ",errors)
	quit(1 if errors else 0)
