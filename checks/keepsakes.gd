extends "res://../checks/boss_balance.gd"
# Run against an isolated profile. --images renders hub and pickup examples.
var trophies
var images:=false

func snapshot(tag:String):
	if not images:return
	for i in 8:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/keepsakes-"+tag+".png")

func key(code:int):
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	root.push_input(event,true)
	event.pressed=false
	root.push_input(event,true)

func pad():
	var event:=InputEventJoypadButton.new()
	event.button_index=JOY_BUTTON_Y
	event.pressed=true
	root.push_input(event,true)
	event.pressed=false
	root.push_input(event,true)

func run():
	await load_court()
	trophies=c.keepsakes
	p.evolutions.notices.clear()
	p.evolutions.notice_time=0.0
	trained=true
	images=OS.get_cmdline_user_args().has("--images")
	check(p.evolutions.transient,"isolated profile")
	for i in range(1,6):check(trophies.owned(i)==0,"fresh case")
	await snapshot("empty")
	if images:
		for id in range(1,6):
			p.evolutions.profile.set_value(trophies.SECTION,c.FOE_KEYS[id],2 if id%2 else 1)
		await snapshot("gallery")
		for id in range(1,6):
			p.position=p._bounded(trophies.bay(id)+Vector2(-signi(trophies.BAYS[id])*38,23))
			for n in 8:await RenderingServer.frame_post_draw
			check(trophies.near==id,"mantel access "+str(id))
		p.position=trophies.bay(2)+Vector2(35,22)
		await snapshot("inspect")
		p.position=trophies.bay(3)+Vector2(-42,28)
		await snapshot("hilt")
		p.evolutions.profile.erase_section(trophies.SECTION)
		p.position=c.START
		if OS.get_cmdline_user_args().has("--preview"):
			quit(failures)
			return
	# Opt in to a real profile write only inside the disposable test directory.
	var disk:=OS.get_cmdline_user_args().has("--disk")
	if disk:
		var path:=ProjectSettings.globalize_path("res://.godot/keepsake-profile/").replace("\\","/").to_lower()
		if not OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(path):
			printerr("Use an isolated .godot/keepsake-profile APPDATA for --disk")
			quit(2)
			return
		p.evolutions.transient=false
	# Leaving a drop behind must not unlock it.
	start_fight(2,1,EARLY[0],3721)
	trophies.drop(2,crow.position)
	c.start_stage(0,false)
	check(trophies.owned(2)==0 and trophies.boss==0,"unclaimed drop discarded")
	# Start from an actual completed encounter, including each death cinematic.
	for room in [1,2,3,4,5]:
		var slot:=5 if room!=4 else 3
		fight(room,slot,BUILDS[11],3721)
		if enemy.health>0:
			check(false,"test build lost")
			continue
		for frame in 1400:
			if trophies.boss:break
			if room!=5:crow._physics_process(DT)
			c.get_node("Impact").pending=false
			c._physics_process(DT)
		check(trophies.boss==room and trophies.rank==2,"actual boss drop")
		check(trophies.owned(room)==0 and not paused,"no award before pickup")
		check(route.offers.is_empty(),"reward waits for pickup")
		if trophies.boss!=room:break
		if room==1:
			p.position=p._bounded(trophies.landing+Vector2(-96,32))
			for i in 38:
				c._physics_process(DT)
			check(trophies.owned(room)==0,"still on ground")
			await snapshot("drop")
			pad()
			check(trophies.requested,"Y collects")
		elif room==2:
			key(KEY_E)
			check(trophies.requested,"E collects")
		else:p.position=trophies.landing
		for frame in 100:
			c._physics_process(DT)
			if not trophies.boss:break
		check(trophies.owned(room)==2 and not trophies.boss,"gold after pickup")
		check(route.rare_reward and not route.offers.is_empty(),"rare offer restored")
		route.finish_offer()
		check(c.get_node("Priest").visible,"priest restored")
		print("Wave pickup ",room," stage ",slot)
		paused=true
		await process_frame
		paused=false
	# Persistence and downgrade protection.
	var data:String=p.evolutions.profile.encode_to_text()
	p.evolutions.profile=ConfigFile.new()
	if disk:
		check(p.evolutions.profile.load(p.evolutions.SAVE)==OK,"read from disk")
		print("Loaded keepsakes from isolated player profile")
	else:check(p.evolutions.profile.parse(data)==OK,"read profile")
	for id in range(1,6):check(trophies.owned(id)==2,"persisted gold")
	start_fight(1,0,["Chick"],3721)
	trophies.drop(1,crow.position)
	for i in 100:
		if trophies.advance(DT):break
	check(trophies.owned(1)==2 and not trophies.boss,"repeat silver keeps gold")
	p.evolutions.profile.erase_section(trophies.SECTION)
	for room in range(1,6):
		fight(room,0,["Chick"],3872 if room==2 else 3721)
		check(enemy.health<=0,"gauntlet build")
		for i in 1400:
			if trophies.boss:break
			if room!=5:crow._physics_process(DT)
			c.get_node("Impact").pending=false
			c._physics_process(DT)
		check(trophies.boss==room and trophies.rank==1,"gauntlet drop")
		if trophies.boss!=room:break
		check(trophies.owned(room)==0 and c.stage==room and not nest.won,"wait before advance")
		p.position=trophies.landing
		for i in 100:
			c._physics_process(DT)
			if not trophies.boss:break
		check(trophies.owned(room)==1,"silver saved")
		check(nest.won if room==5 else c.stage==room+1,"gauntlet advances")
		print("Gauntlet pickup ",room)
		if room!=5:
			paused=true
			await process_frame
			paused=false
	c.gauntlet=false
	trophies.drop(1,p.position)
	check(trophies.owned(1)==1,"silver until collected")
	trophies.pick_up()
	check(trophies.owned(1)==2,"silver to gold")
	if disk:
		var fresh=load("res://evolutions.gd").new()
		for id in range(1,6):
			var saved:int=fresh.profile.get_value(trophies.SECTION,c.FOE_KEYS[id],0)
			check(saved==(2 if id==1 else 1),"reload mixed ranks")
		p.evolutions.transient=true
	trophies.reset()
	print("Keepsake failures ",failures)
	quit(1 if failures else 0)
