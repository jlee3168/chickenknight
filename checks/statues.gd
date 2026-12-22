extends SceneTree

var failures:=0

func check(ok:bool,what:String):
	if not ok:
		printerr(what)
		failures+=1

func _initialize():run.call_deferred()

func run():
	change_scene_to_file("res://courtyard.tscn")
	await scene_changed
	var c=current_scene
	var p=c.get_node("Player")
	p.evolutions.transient=true
	c.get_node("Life/Nest").new_run()
	while not c.can_process():await process_frame
	var w=c.waves
	# Pick a seed that used to produce the eleventh, boss-shaped shrine.
	var rng:=RandomNumberGenerator.new()
	var old_seed:=1
	while true:
		rng.seed=hash([old_seed,"boss statues"])
		if rng.randi_range(0,9)==0:break
		old_seed+=1
	w.new_run(old_seed)
	var hud=c.get_node("HUD/Bars")
	check(hud.get_node("SpawnStatue").get_popup().item_count==3,"Developer menu")
	for stage in range(1,6):
		c.start_stage(stage,false)
		c.get_node("Route").reset()
		var counts:=[0,0,0]
		for unit in w.soldiers:
			if unit.kind in [0,1,2]:counts[unit.kind]+=1
			else:check(false,"Unexpected statue "+str(unit.kind))
		check(counts==[9,5,5],"Stage %d counts %s"%[stage,counts])
		await process_frame
	if OS.get_cmdline_user_args().has("--images"):
		Input.action_press("show_map")
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		check(hud.get_node("ArenaMap").visible,"Map should be visible")
		root.get_texture().get_image().save_png("res://.godot/check-statues.png")
		Input.action_release("show_map")
	var prior:int=w.mobs.size()
	w.soldiers[9].activate()
	check(w.mobs.size()>prior,"Swarm summon")
	w.beads.append({"speed":0.0,"point":Vector2.ZERO,"value":10,"born":w.clock})
	c.house.silver_drops.append(Vector2.ZERO)
	w.soldiers[10].activate()
	check(w.beads.back().speed>0 and c.house.pulled_silver>0,"Magnet pickup")
	c.start_stage(5,false)
	c.get_node("Route").reset()
	check(w.soldiers.size()==17,"Used shrines on retry")
	w.events.start(w.E.AWAKEN)
	check(w.events.awakened.size()==9,"The Awakening should only raise soldiers")
	print("Seed ",old_seed,", five stages, Swarm, Magnet, retry and Awakening. Errors ",failures)
	quit(1 if failures else 0)
