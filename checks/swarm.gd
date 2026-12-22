extends SceneTree
# From the project folder with isolated APPDATA, run Godot with
# --disable-vsync --fixed-fps 60 --script ../checks/swarm.gd
# Append -- --kills for mass deaths or -- --cascade to trigger a chain
# reaction in a crowd that is already burning and poisoned.
func _initialize():run.call_deferred()

func run():
	change_scene_to_file("res://courtyard.tscn")
	await scene_changed
	var c=current_scene
	c.get_node("Life/Nest").new_run()
	while not c.can_process():await process_frame
	var w=c.waves
	w.new_run(617)
	c.start_stage(1,false)
	c.get_node("Route").reset()
	var p=c.get_node("Player")
	p.god_mode=true
	var b=c.patrons
	w.spawn_pack(3)
	for pair in [[3,0],[5,0],[7,0],[0,0],[0,4],[0,5],[5,4],[3,4],[3,6],[5,1],[3,2]]:
		b.dev_set(pair[0],pair[1],0,false)
	b.pairs[1]=true
	b.gift_time=0
	p.grant(8)
	p.grant(13)
	p.grant(20)
	var cascade:=OS.get_cmdline_user_args().has("--cascade")
	var kills:=cascade or OS.get_cmdline_user_args().has("--kills")
	var index:=0
	for m in w.mobs:
		m.position=p.position+Vector2.from_angle(index*2.4)*Vector2(1,0.5)*sqrt(index+1.0)*16
		m.enter(m.Mode.WALK)
		m.hp=3.2 if kills else 100000.0
		m.max_hp=m.hp
		index+=1
	w.indexed_count=-1
	if kills:
		w.level=35
		var initial=w.mobs.duplicate()
		var expected:=0
		for m in initial:expected+=roundi(m.XP[m.kind]*(1+p.xp_bonus/100))
		var baseline:int=w.xp
		# Warm the renderer before the first hit, keeping combat at time zero.
		paused=true
		for frame in 25:await process_frame
		paused=false
		if cascade:
			for m in initial:
				b.status(m,3)
				b.status(m,5)
			b.zone(p.position,140,0,2.0,"chain")
			b.zone(p.position,54,5,2.0,"blast")
		else:
			b.zone(p.position,320,0,0.1,"chain")
			b.zone(p.position,320,3,0.45,"spread")
			b.zone(p.position,320,5,0.5,"blast")
			b.zone(p.position,320,5,2.0,"blast",0.12)
		var samples:=[]
		var tick:=Time.get_ticks_usec()
		var last:int=initial.size()
		var slow:=[]
		for frame in 108:
			await process_frame
			var stamp:=Time.get_ticks_usec()
			var elapsed:=(stamp-tick)*0.001
			tick=stamp
			samples.append(elapsed)
			if elapsed>16.67 or last!=w.mobs.size() or frame<12:
				slow.append("%d:%.2fms/%d kills/%d fx"%[frame,elapsed,last-w.mobs.size(),b.effects.size()])
			last=w.mobs.size()
		samples.sort()
		print("p95 %.2fms worst %.2fms frames over 16.67ms: %d"%[samples[102],samples.back(),samples.filter(func(ms):return ms>16.67).size()])
		print(slow.slice(0,28))
		var alive:=0
		for m in initial:
			if is_instance_valid(m) and m.hp>0:alive+=1
		var awarded:int=w.xp-baseline
		for bead in w.beads:awarded+=bead.value
		print("XP accounted for ",awarded," / ",expected)
		print("swarm kills ",initial.size()-alive," of ",initial.size()," hits ",p.records.current.get("Hits landed")," damage ",p.records.current.get("Damage dealt")," states ",b.states.size()," paused? ",paused)
		quit(1 if alive or not b.states.is_empty() or not b.due.is_empty() or not b.hidden_zones.is_empty() or awarded!=expected else 0)
		return
	var times=[]
	var t:=Time.get_ticks_usec()
	var max_labels:=0
	var max_states:=0
	var max_zones:=0
	var max_due:=0
	var spikes:=[]
	var swings:=[]
	for j in 260:
		if j>=20 and j%20==0:
			var previous:int=p.records.current.get("Hits landed",0)
			var stamp:=Time.get_ticks_usec()
			p._slash(Vector2.RIGHT)
			swings.append("%.2fms / %d"%[(Time.get_ticks_usec()-stamp)/1000.0,p.records.current.get("Hits landed",0)-previous])
		if j==45:p.pending_technique=0
		if j==120:p.pending_technique=1
		await process_frame
		var end:=Time.get_ticks_usec()
		if j>=20:
			times.append((end-t)*0.001)
			max_labels=maxi(max_labels,c.damage_ticks.ticks.size())
			max_states=maxi(max_states,b.states.size())
			max_zones=maxi(max_zones,b.effects.size())
			max_due=maxi(max_due,b.due.size())
			if times.back()>16.67:spikes.append("%d:%.1fms %d pending"%[j,times.back(),b.due.size()])
		t=end
	times.sort()
	var total=times.reduce(func(a,b):return a+b)
	print("Slash cost / hits ",swings)
	print("Peak due ",max_due,", frames >16.67ms ",spikes.size()," ",spikes.slice(0,10))
	print("swarm ",w.mobs.size()," peak labels ",max_labels," peak states ",max_states," zones ",max_zones," frames ",times.size()," fps ",1000*times.size()/total," p95 ms ",times[228]," worst ms ",times.back()," hits ",p.records.current.get("Hits landed")," damage ",p.records.current.get("Damage dealt"))
	quit()

