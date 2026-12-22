extends SceneTree

var failures:=0
var c
var nest
var dev
var p
var images:=false

func _initialize():
	run.call_deferred()

func check(ok:bool,issue:String):
	if not ok:
		failures+=1
		printerr("FAIL ",issue)

func key(code:int):
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func pad(button:int):
	var e:=InputEventJoypadButton.new()
	e.button_index=button
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func click(button:Button):
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=button.get_global_rect().get_center()
	e.global_position=e.position
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func stick_down():
	for strength in [0.0,1.0,0.0]:
		var e:=InputEventJoypadMotion.new()
		e.axis=JOY_AXIS_LEFT_Y
		e.axis_value=strength
		root.push_input(e,true)
		await process_frame

func shot(tag:String):
	if not images:return
	for i in 3:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/dev-"+tag+".png")

func title():
	paused=false
	change_scene_to_file("res://courtyard.tscn")
	await scene_changed
	c=current_scene
	nest=c.get_node("Life/Nest")
	dev=c.get_node("Life/DevKeys")
	p=c.get_node("Player")
	p.evolutions.transient=true
	p.evolutions.profile=ConfigFile.new()
	for i in 4:await process_frame
	nest.menu.seed_box.text="5EED"
	check(nest.title and not c.can_process(),"initial title")
	check(nest.menu.modes.is_visible_in_tree() and not nest.menu.boss_picker.visible,"roguelike menu")

func arrived(room:int):
	var label:="room "+str(room)
	check(c.room==room,label+" identity, got "+str(c.room))
	check(not dev.visible and not paused and not nest.visible and c.can_process(),label+" resumed")
	check(not c.waves.active and not c.get_node("Route").intro,label+" skipped waves and opening")
	check(p.is_physics_processing() and c.get_node("HUD").visible and p.health>0,label+" playable")
	check(c.get_node("Owl").dev_mode,label+" dev controls enabled")
	var enemy=c.get_node("Owl" if room==5 else "Route/Crow")
	check(enemy.visible and enemy.health>0 and enemy.is_physics_processing(),label+" boss ready")
	if room<=5 and not c.gauntlet:
		check(c.stage==[0,1,2,4,3,5].find(room),label+" route stage")
		check(c.fight_names[c.stage]==c.STAGES[room],label+" route name")
	if room==11:check(not c.garden.idle.visible and c.garden.broken,"garden final pose")
	print("Jump ",room," stage ",c.stage," hp ",enemy.health)

func run():
	images=OS.get_cmdline_user_args().has("--images")
	var ids:=[1,2,4,3,5,6,9,10,11]
	for i in ids.size():
		await title()
		if i==0:
			await shot("title")
			click(nest.menu.modes)
			click(nest.menu.boss_picker)
			check(dev.visible,"title click")
			key(KEY_ESCAPE)
			key(KEY_ESCAPE)
			key(KEY_F1)
			check(paused and dev.visible and dev.option==0,"F1 from title")
			key(KEY_ESCAPE)
			check(not paused and not dev.visible and nest.title,"title cancel")
		if i%2==0:pad(JOY_BUTTON_LEFT_STICK)
		else:key(KEY_F1)
		check(dev.visible and paused and dev.jumps.get_popup().item_count==9,"title picker")
		if not dev.visible:break
		for j in i:
			if i==2:await stick_down()
			elif i%2==0:pad(JOY_BUTTON_DPAD_DOWN)
			else:key(KEY_DOWN)
		check(dev.option==i,"menu cursor "+str(i))
		if i==2:await shot("picker")
		if i%2==0:pad(JOY_BUTTON_A)
		else:key(KEY_ENTER)
		arrived(ids[i])
		for j in 4:await process_frame
		if i==0:
			await shot("mage")
			var mage=c.get_node("Route/Crow")
			for frame in 45:mage._physics_process(1.0/60)
			check(c.waves.mage_summons and c.waves.mobs.size()==3,"three purple summons")
			await shot("summoning")
			for frame in 28:mage._physics_process(1.0/60)
			await shot("raised")
			c.dev_enemy_hp(60)
			check(c.waves.mobs.is_empty() and not c.waves.mage_summons,"dismiss before split")
			check(mage.ring.in_intro(),"split at 60%")
			mage.ring.step(mage,mage.ring.INTRO+0.01)
			mage.set_hp(mage.max_health*0.31)
			check(mage.ring.active and not mage.ring.in_intro(),"mirror circle above 30%")
			p.god_mode=true
			while mage.ring.timer<5.98:
				mage.ring.step(mage,1.0/60)
			check(mage.ring.copies.size()==5 and mage.spell.pulse_charge()>0.6,"real staff charges")
			await shot("mirror")
			while mage.ring.timer<6.9:
				mage.ring.step(mage,1.0/60)
			check(mage.spell.wave_radius>0,"pulse in mirror circle")
			await shot("pulse")
			c.dev_enemy_hp(30)
			check(mage.ring.stage_three and mage.ring.in_intro(),"choir at 30%")
			mage.ring.step(mage,mage.ring.CHOIR_INTRO+0.01)
			for j in 134:mage.ring.step(mage,1.0/60)
			for cast in mage.casts:
				check(cast.visible and is_equal_approx(cast.wave_speed,294.0) and is_equal_approx(cast.seek_time,0.90) and is_equal_approx(cast.damage_rate,0.70),"choir tuning")
			await shot("choir")
			c.dev_enemy_hp(100)
			check(not mage.ring.active and mage.spell.travel_rate==1.0 and mage.spell.damage_rate==1.0,"reset opening")
			var hud=c.get_node("HUD/Bars")
			var gifts=c.patrons
			var slots:={}
			for trial in 24:
				c.dev_enemy_hp(30)
				mage.ring.step(mage,mage.ring.CHOIR_INTRO+0.01)
				slots[mage.ring.real_slot]=true
				c.dev_enemy_hp(100)
			check(slots.size()>1,"choir target varies")
			for n in 32:
				var count:=12 if n%2==0 else 20
				if n<2:
					pad(JOY_BUTTON_LEFT_STICK)
					pad(JOY_BUTTON_DPAD_DOWN)
					check(dev.tools[dev.cursor]==hud.random_build,"random build menu")
					pad(JOY_BUTTON_A)
					if n:pad(JOY_BUTTON_DPAD_DOWN)
					pad(JOY_BUTTON_A)
				else:hud.build_roller.roll(c,count)
				check(p.collected==20 and gifts.powers.size()+gifts.pairs.size()==count,"item and gift counts")
				check(gifts.sworn.size()==4 and not gifts.slots.has(-1),"four active slots")
				check(p.god_mode and c.room==1 and not paused,"reroll preserves combat")
				for duo in gifts.pairs:
					var pair:Array=gifts.B.PAIRS[duo]
					check(pair[0] in gifts.sworn and pair[1] in gifts.sworn,"eligible duo")
			await shot("build")
			p.god_mode=false
			key(KEY_F1)
			check(dev.visible and dev.option<0 and dev.tools.size()>1,"existing combat tools")
			key(KEY_ENTER)
			check(dev.option==0,"quick repeat")
			key(KEY_DOWN)
			key(KEY_ENTER)
			arrived(2)
		if i==4:await shot("owl")
		if i==8:await shot("corvus")
	await title()
	nest.new_run()
	while not c.can_process():await process_frame
	for i in 3:await process_frame
	check(not c.get_node("Owl").dev_mode and c.room==0,"normal Star Vault")
	await shot("lobby")
	check(not c.get_node("XboxController")._menu(),"lobby movement enabled")
	click(c.get_node("HUD/Bars").boss_picker)
	check(dev.visible,"lobby click")
	key(KEY_ESCAPE)
	key(KEY_F1)
	check(dev.visible and dev.option==0,"Star Vault F1")
	pad(JOY_BUTTON_B)
	check(not dev.visible and not paused and not c.get_node("Owl").dev_mode,"Star Vault cancel")
	pad(JOY_BUTTON_LEFT_STICK)
	for i in 4:pad(JOY_BUTTON_DPAD_DOWN)
	pad(JOY_BUTTON_A)
	arrived(5)
	c.dev_start_room(0)
	for i in 3:await process_frame
	check(c.room==0,"return to lobby")
	key(KEY_F1)
	check(dev.visible and dev.option==0,"dev lobby shortcut")
	key(KEY_ESCAPE)
	check(dev.visible and dev.option<0,"full dev tools")
	key(KEY_ESCAPE)
	c.dev_start_room(c.DEV_BOSS_OFFSET+c.boss_order.find(3))
	arrived(3)
	c.dev_start_room(0)
	c.jump_to_boss(1)
	arrived(1)
	await title()
	nest.new_run(true)
	while not c.can_process():await process_frame
	for i in 3:await process_frame
	key(KEY_F1)
	key(KEY_DOWN)
	key(KEY_ENTER)
	arrived(2)
	check(c.gauntlet and c.stage==2,"gauntlet mode kept")
	print("Boss jump failures ",failures)
	quit(1 if failures else 0)
