extends "res://../checks/boss_jump.gd"

func run():
	images=OS.get_cmdline_user_args().has("--images")
	await title()
	var h=c.heat
	var sheet=nest.heat_menu
	var menu=nest.menu
	var w=c.waves
	var gold:int=c.house.gold
	check(not h.unlocked,"new profile locked")
	await shot("home")
	pad(JOY_BUTTON_DPAD_DOWN)
	pad(JOY_BUTTON_DPAD_DOWN)
	pad(JOY_BUTTON_A)
	check(menu.mode_page and menu.sandbox_button.visible,"mode submenu")
	await shot("gamemode")
	pad(JOY_BUTTON_B)
	check(not menu.mode_page and not menu.gauntlet_button.visible,"back from modes")
	nest.new_run()
	while not c.can_process():await process_frame
	check(not h.mask and h.eligible,"normal start")
	for i in range(1,6):
		c.start_stage(i,false,false,true)
		c._skip_boss_intro()
		h.defeated()
		if i<5:
			h.finish()
			check(not h.unlocked and not h.payout,"no early reward")
	nest.win()
	check(h.unlocked and h.stars==0,"unlock after clear")
	nest.records.close()
	await process_frame
	pad(JOY_BUTTON_A)
	check(sheet.visible,"open heat")
	pad(JOY_BUTTON_Y)
	check(sheet.draft==63,"max heat preset")
	await shot("heat")
	pad(JOY_BUTTON_X)
	check(sheet.draft==0,"reset vows")
	var mouse:=InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.pressed=true
	for row in 6:
		mouse.position=(sheet.size/2).round()+Vector2(0,83+row*43+19-216)
		root.push_input(mouse,true)
		check(sheet.draft==(1<<(row+1))-1,"mouse row "+str(row))
	mouse.position=(sheet.size/2).round()+Vector2(0,341-216)
	root.push_input(mouse,true)
	check(sheet.draft==63 and sheet.visible,"space below last row")
	mouse.pressed=false
	root.push_input(mouse,true)
	sheet.cursor=6
	pad(JOY_BUTTON_DPAD_DOWN)
	pad(JOY_BUTTON_A)
	check(sheet.draft==62,"toggle first vow")
	pad(JOY_BUTTON_B)
	check(not sheet.visible and h.selected==0,"cancel checklist")
	key(KEY_ENTER)
	key(KEY_M)
	key(KEY_ENTER)
	check(h.mask==63 and h.score(h.mask)==12,"start max heat")
	for i in 220:
		if c.can_process():break
		await process_frame
	check(c.can_process(),"starting from heat")
	if not c.can_process():
		quit(1)
		return
	p.god_mode=true
	p.health=40
	p._restore_hp(40)
	check(p.health==70,"reduced heal")
	var n:=0
	for item in p.Items.ordered_ids():
		if p.grant(item):n+=1
		if n>=16:break
	check(n==15 and p.inventory_full(),"inventory limit")
	c.start_stage(1,false,true)
	var elite:=0
	for m in w.mobs:
		if m.elite:elite+=1
	check(elite==floori(w.mobs.size()/5.0) and elite>0,"elites")
	check(w.events.plan.x!=w.twin_event.plan.x and w.events.plan.y==w.twin_event.plan.y,"convergence")
	w.clock=w.events.plan.y
	w.advance(0.016)
	check(w.events.id>=0 and w.twin_event.id>=0,"two events live")
	check(is_equal_approx(w.move_rate,1.2),"movement")
	await shot("pair")
	for i in range(1,6):
		c.start_stage(i,false,false,true)
		c._skip_boss_intro()
		var actor=c.get_node("Owl" if i==5 else "Route/Crow")
		var hp:float=actor.health
		if i==1:
			actor.set_hp(hp*0.39)
			check(actor.ring.stage_three,"early choir")
		if i==5:check(is_equal_approx(actor.throw_hp,0.2*hp),"early throw")
		actor.health=0
		if i==2:actor.magpie.state=actor.Magpie.DONE
		c._physics_process(0.016)
		check(c.cleared and h.cleared==i,"room clear "+str(i))
		h.defeated()
		check(h.cleared==i,"only one credit per boss")
		if i<5:
			h.finish()
			check(c.house.gold==gold,"no partial gold")
	nest.win()
	h.finish()
	check(c.house.gold==gold+120 and h.stars==63 and h.best==12,"exactly one payout")
	var saved:=ConfigFile.new()
	check(saved.parse(p.evolutions.profile.encode_to_text())==OK,"reopen profile")
	p.evolutions.profile=saved
	h.stars=0
	h.read_profile()
	check(h.stars==63 and saved.get_value("meta","gold")==gold+120,"persistent glory")
	nest.records.open(false)
	await shot("victory")
	nest.records.close()
	await shot("stars")
	h.begin(true,true)
	check(not h.eligible,"no dev reward")
	h.begin(false,false)
	check(not h.mask and p.capacity==20,"no modifier leakage")
	print("Heat failures ",failures)
	quit(1 if failures else 0)
