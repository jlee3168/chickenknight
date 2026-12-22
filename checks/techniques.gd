extends SceneTree
func _initialize():run.call_deferred()
func run():
	change_scene_to_file("res://courtyard.tscn")
	await scene_changed
	var c=current_scene
	c.get_node("Player").evolutions.transient=true
	c.get_node("Life/Nest").new_run()
	while not c.can_process():await process_frame
	var w=c.waves
	w.new_run(617)
	c.start_stage(1,false)
	c.get_node("Route").reset()
	var p=c.get_node("Player")
	p.god_mode=true
	var b=c.patrons
	var mob=w.mobs[0]
	mob.enter(mob.Mode.WALK)
	var home=p.position
	paused=true
	for k in [1,2]:
		for i in 9:
			b.clear_stage()
			b.dev_set(i,k,0,false)
			b.gift_time=0
			p.moves.reset()
			p.position=home
			p.last_direction=Vector2.RIGHT
			mob.position=home+Vector2(42,0)
			mob.hp=10000
			mob.max_hp=10000
			w.indexed_count=-1
			p.pending_technique=k-1
			p.moves._physics_process(0.016)
			var id=i+9*(k-1)
			print("cast ",b.gift(i,k)[0]," ",b.techniques.active.keys())
			assert(b.techniques.active.has(id))
			assert((p.moves.pierce_delay if k==1 else p.moves.charge_delay)==(5 if k==1 else 10))
			if id==11:b.techniques.on_basic()
			for j in 390:
				b._physics_process(1.0/60)
				if j in [0,4,8,16,21,35,40,60,92,156,224,285]:
					await RenderingServer.frame_post_draw
					if j==8 and id==1:assert(b.absorb(20)==0)
				if b.techniques.active.is_empty() and b.effects.is_empty():break
			assert(b.techniques.active.is_empty())
			if id not in [0,5,16]:assert(mob.hp<10000)
	b.clear_stage()
	b.new_run()
	for i in 9:
		var found=false
		for row in b.options(i,false):
			if row[1] in [1,2]:found=true
		assert(found)
	b.accept([2,1,0,-1])
	b.accept([6,2,0,-1])
	p.moves.reset()
	paused=false
	for axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
		var e=InputEventJoypadMotion.new()
		e.device=0
		e.axis=axis
		e.axis_value=1.0
		Input.parse_input_event(e)
		await physics_frame
		await physics_frame
		e=e.duplicate()
		e.axis_value=0
		Input.parse_input_event(e)
		await physics_frame
	print("trigger casts ",b.techniques.active.keys())
	assert(b.techniques.active.has(2) and b.techniques.active.has(15))
	b.clear_stage()
	print("PASS all casts and triggers")
	quit()
