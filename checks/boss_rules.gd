extends "res://../checks/boss_balance.gd"

# Focused assertions for edge cases that don't occur in every seeded fight.
func check_hits():
	start_fight(5,0,["Chick"],922)
	p.relic.equip(-1)
	var start:float=p.health
	p.take_boss_damage(owl,10.0)
	var hurt:float=p.health
	check(is_equal_approx(start-hurt,17.0),"gauntlet scaling")
	p.take_boss_damage(owl,20.0)
	check(p.health==hurt and not p.dash_rewarded,"hit overlap")
	p.absorb_damage(2.0,true)
	check(p.health==hurt-2.0,"payment during hit recovery")
	for i in 20:p._physics_process(DT)
	p.take_boss_damage(owl,10.0)
	check(p.health==hurt-19.0,"recovery ends")
	p.reset_passives()
	check(p.boss_hurt_left==0,"recovery reset")
	p.health=start
	p.shield=20
	p.take_boss_damage(owl,10)
	p.take_boss_damage(owl,10)
	check(is_equal_approx(p.shield,3) and p.health==start,"overlapping shield hits")
	p.shield=0
	p.reset_passives()
	owl.phase=owl.Phase.CROW
	owl._start_slam(true)
	owl.elapsed=owl.SLAM_TIME*0.6
	var lock:Vector2=owl.slam_point
	p.position+=Vector2.RIGHT*10
	owl._dual_slice(Vector2.ZERO,DT)
	check(owl.slam_point==lock,"late aim lock")
	p.dash_left=0.1
	owl.elapsed=owl.SLAM_TIME
	owl._dual_slice(Vector2.ZERO,DT)
	check(owl.hit and p.health==start,"rolling the drill finisher")
	p.dash_left=0.0
	owl._start_slam(true)
	owl.elapsed=owl.SLAM_TIME
	owl._dual_slice(Vector2.ZERO,DT)
	check(p.health<start,"standing in the slam")

func check_dealer():
	start_fight(2,5,BUILDS[10],623)
	var dealer=crow.magpie
	dealer.steal(crow)
	var first:Array=dealer.stolen.duplicate()
	check(first.size()==3,"first theft")
	dealer.steal(crow)
	check(dealer.stolen.size()==3 and p.locked_blessings.size()==3,"second theft")
	for id in first:check(p.stack_count(id)==1,"previous theft returned")
	dealer.return_items(crow)
	check(p.locked_blessings.is_empty() and p.collected==20,"full inventory restored")
	crow.health=crow.max_health*0.5
	for n in 3:
		dealer.start(crow,dealer.HOT,5)
		for i in 510:
			if dealer.time>=dealer.shield_until:break
			dealer.hot_reels.fill(0)
			dealer.advance_hot(crow,DT)
			dealer.time+=DT
		check(dealer.hot_stack==2 and is_equal_approx(dealer.shield_until,8.22),"jackpot limit")
	check(is_equal_approx(crow.health,crow.max_health*0.60),"bounded total healing")

func run():
	await load_court()
	check_hits()
	check_dealer()
	print("Boss rules, failures ",failures)
	quit(1 if failures else 0)
