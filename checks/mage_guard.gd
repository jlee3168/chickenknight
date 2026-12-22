extends "res://../checks/boss_balance.gd"

func run():
	await load_court()
	var types:={}
	for trial in 12:
		start_fight(1,1,EARLY[trial%2],trial+100)
		check(crow.max_health==1400 and crow.health==1400,"doubled roguelike HP")
		for i in 30:crow._physics_process(DT)
		check(w.mobs.size()==3 and w.mage_summons and not w.active,"summon count")
		for m in w.mobs:
			types[m.kind]=true
			check(m.raised and is_equal_approx(m.max_hp,m.HP[m.kind]*4.0) and m.hp==m.max_hp,"summon HP")
			check(not p.axes.can_track(m,INF),"still rising")
		for i in 50:crow._physics_process(DT)
		var target=w.mobs[0]
		check(p.axes.nearest(target.position,INF)==target,"can target raised enemy")
		var before:float=target.hp
		p.passive_hit(target,1.0,45)
		check(target.hp<before,"passive hit")
		before=target.hp
		var at:Vector2=target.position
		var arc:=PackedVector2Array([at+Vector2(-32,-60),at+Vector2(32,-60),at+Vector2(32,10),at+Vector2(-32,10)])
		check(p._hit_sector(arc) and target.hp<before,"direct hit")
		var xp:int=w.xp
		for j in range(w.mobs.size()-1,-1,-1):w._hit_mob(j,10000.0)
		for i in 60:crow._physics_process(DT)
		check(w.mobs.is_empty() and w.beads.is_empty() and w.xp==xp and w.clock==0,"no early respawn or wave rewards")
		p.god_mode=true
		p.thorns=0
		for i in 180:crow._physics_process(DT)
		check(w.mobs.is_empty(),"no new summons before 5.35 seconds")
		crow._physics_process(DT)
		check(w.mobs.size()==3,"second trio after five seconds")
		for i in 299:crow._physics_process(DT)
		check(w.mobs.size()==3,"survivors remain")
		crow._physics_process(DT)
		check(w.mobs.size()==6,"third trio joins survivors")
		crow.set_hp(crow.max_health*0.6)
		check(not w.visible and w.arrows.is_empty() and w.fallen.is_empty(),"cleanup")
		for i in 480:crow._physics_process(DT)
		check(not w.mage_summons and w.mobs.is_empty(),"no summons in mirror circle")
		paused=true
		await process_frame
		paused=false
	start_fight(1,0,["Chick"],3721)
	check(crow.max_health==200,"doubled gauntlet HP")
	c.gauntlet=false
	c.wave_stage=false
	check(c.boss_hp==1600,"doubled non-wave HP")
	check(types.size()==3,"all three enemy types represented")
	print("Mage guard checks, failures ",failures)
	quit(1 if failures else 0)
