extends "res://../checks/boss_balance.gd"

# The two pilots share the same build, healing, target and attack inputs.
var rush:=false

func steer(dir:Vector2):
	if rush and enemy and is_instance_valid(enemy) and dir!=Vector2.ZERO:
		var gap:Vector2=enemy.global_position-p.global_position
		dir=gap.normalized() if gap.length()>32 else Vector2.ZERO
	elif not rush and enemy and is_instance_valid(enemy) and dir!=Vector2.ZERO:
		var spell=crow.spell
		var gap:Vector2=enemy.global_position-p.global_position
		var face:=gap.normalized()
		var distance:=gap.length()
		# Step out as the staff aims, circle past the landing, then close again.
		if not crow.ring.active and spell.time>=0 and spell.time<spell.CHARGE:
			dir=-face if distance<105 else face.orthogonal()
		elif not crow.ring.active and (spell.time>=spell.CHARGE and spell.time<spell.CHARGE+spell.FLIGHT or not spell.shots.is_empty()):
			dir=(face.orthogonal()+face*0.32).normalized()
		else:
			dir=face if distance>40 else Vector2.ZERO
	super.steer(dir)

func roll_now(_frame:int)->bool:
	if rush:return false
	var spell=crow.spell
	var gap:Vector2=spell.to_local(p.global_position)
	if spell.wave_radius>=0:
		var distance:float=((gap-spell.wave_center)/spell.FLOOR_SCALE).length()
		if absf(distance-spell.wave_radius)<52:return true
	return spell.next_wave-spell.clock<0.08 and (gap/spell.FLOOR_SCALE).length()<60

func run():
	await load_court()
	for trial in [3721,3872,4023]:
		w.new_run(trial)
		check(c.boss_order==[0,1,2,4,3,5],"fixed route")
		for stage in range(1,6):
			check(c.fight_names[stage]==c.STAGES[c.boss_order[stage]],"boss name")
	for aggressive in [true,false]:
		rush=aggressive
		print("Close pressure" if rush else "Circle and dodge pulse")
		for build in EARLY:
			for trial in [3721,3872,4023]:
				fight(1,1,build,trial)
				paused=true
				await process_frame
				paused=false
	print("Mage checks, failures ",failures)
	quit(1 if failures else 0)
