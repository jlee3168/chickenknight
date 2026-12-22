extends "res://../checks/late_game.gd"

# Fixed-step fights. Use --trace for the actual damage sequence, --basic for periodic rolls.
const EARLY:=[
	["Edge",[0,8,11,13,20,36,25,9],"70 71 72 30"],
	["Ice",[0,9,13,19,25,55,36,20],"40 41 52 50"]
]
const DIRECTIONS:=["ui_right","ui_left","ui_down","ui_up"]
var crow
var enemy
var room_id:int
var basic:=false
var trace:=false
var trained:=false
var limit:=7200
var next_dash:=0
var next_heal:=0
var trial_seed:=0

func steer(dir:Vector2):
	var values:=[dir.x,-dir.x,dir.y,-dir.y]
	for i in 4:
		if values[i]>0:Input.action_press(DIRECTIONS[i],values[i])
		else:Input.action_release(DIRECTIONS[i])

func start_fight(room:int,slot:int,build:Array,trial:int):
	steer(Vector2.ZERO)
	trial_seed=trial
	seed(trial)
	current=build[0]+" room "+str(room)
	room_id=room
	c.god_gauntlet=room in c.GOD_ROOMS
	c.gauntlet=c.god_gauntlet or slot==0
	nest.bonus_lives=0
	nest.phoenix_lives=0
	p.reset_blessings()
	p.relic.id=-1
	p.stun_left=0
	p.push_left=0
	p.push_cooldown=0
	p.last_direction=Vector2.RIGHT
	w.new_run(trial)
	b.new_run()
	b.now=0.0
	c.boss_order.assign([0,1,2,3,4,5])
	var stage:int=room
	if c.god_gauntlet:stage=c.GOD_ROOMS.find(room)
	elif slot>0 and room<=5:
		stage=slot
		c.boss_order[room]=stage
		c.boss_order[stage]=room
	c.start_stage(stage,false,false,true)
	if route.intro:
		route.intro.finish(route)
		route.intro=null
	if room==5:
		owl.show()
		c._finish_entrance()
		owl.lift=0
	enemy=owl if room==5 else crow
	check(c.room==room and enemy.health>0,"boss spawn")
	if not c.gauntlet:equip_build(build)
	p.relic.equip(p.H.MIRROR)
	p.health=p.max_health
	next_dash=0
	next_heal=0
	seed(trial)
	b.rng.seed=trial
	if trace:print(current," start ",p.position," ",enemy.position," HP ",p.health," ",enemy.health," dagger ",c.get_node("Dagger").taken)

func cue()->String:
	match room_id:
		1:return "ring" if crow.ring.active else "spell"
		2:return "pie "+str(crow.magpie.state)
		3:return "blade "+str(crow.moves.state)+" "+str(snappedf(crow.moves.time,0.01))
		4:return "avian "+str(crow.lunge.phase)+" "+str(snappedf(crow.lunge.time,0.01))
		5:return "owl "+str(owl.phase)+" "+str(snappedf(owl.elapsed,0.01))
		6:return "falcon "+str(crow.falcon.phase)+" "+str(snappedf(crow.falcon.elapsed,0.01))
		11:return "staff "+str(snappedf(crow.staff_fight.time,0.01))
	return "god"

func roll_now(frame:int)->bool:
	if basic:return frame%90==40
	# Vary the timing of practiced rolls between runs and successive combos.
	var jitter:=0.033*sin(float(trial_seed)+floorf(frame/60.0))
	match room_id:
		3:
			for body in [crow,crow.twin]:
				if not body:continue
				var m=body.moves
				if m.state==m.State.ATT1_CHARGE and m.time>=m.WIND-0.015+jitter:return true
				if m.state==m.State.ATT2_CHARGE and m.time>=m.charge_time()-0.075+jitter:return true
				if m.state==m.State.ATT3_CHARGE and m.time>=m.ATT3_WIND-0.07+jitter:return true
			return false
		4:
			var a=crow.lunge
			if a.phase==a.Phase.BOW:return a.time>=a.bow_duration()-0.08+jitter
			if a.phase==a.Phase.SPIN:return a.time>=a.WIND-0.09+jitter
			if a.phase==a.Phase.COMBO and a.combo:
				var contact:float=a.combo.wind()+(0.15 if a.combo.index==2 else 0.1)
				return a.combo.clock>=contact-0.11+jitter and a.combo.clock<contact
			if a.phase==a.Phase.BREAK and a.rupture:
				for t in [a.rupture.LAND,a.rupture.LAND+1.05,a.rupture.BREAK]:
					if a.rupture.clock>t-0.09+jitter and a.rupture.clock<t:return true
			return false
		5:
			if trained:
				if owl.phase==owl.Phase.ATT5BOWSLASH:return owl.elapsed>-0.08+jitter and owl.elapsed<0
				if owl.phase in [owl.Phase.ATTACK3OPP,owl.Phase.COMBO_LUNGE]:
					return owl.elapsed>=owl._jab_load()-0.09+jitter and owl.elapsed<owl._jab_load()
				if owl.holy_axes.visible:
					var beams=owl.holy_axes
					for j in beams.origins.size():
						var age:float=beams.age-j*beams.STAGGER
						if age>=beams.FIRE-0.08+jitter and age<beams.FIRE:return true
			if owl.phase==owl.Phase.WIND_UP:return owl.elapsed>=owl.WINDUP-0.02+jitter
			if owl.phase==owl.Phase.SWEEP:return owl.elapsed<0.08
			if owl.phase==owl.Phase.BACKSWING:return owl.elapsed>=-0.05+jitter
			if owl.phase!=owl.Phase.CROW:return false
			match owl.dual:
				owl.Dual.LEAP:return owl.elapsed>owl.SLAM_TIME-0.12+jitter
				owl.Dual.LOAD:return owl.elapsed>owl.DUAL_LOAD-0.08+jitter
				owl.Dual.SPIN_WAIT:return owl.elapsed>owl.SPIN_DELAY-0.12+jitter
				owl.Dual.DRILL_LOAD:return owl.elapsed>owl.DRILL_WINDUP-0.07+jitter
				owl.Dual.BOOMERANG:return frame%67==0
			return false
		6:
			var f=crow.falcon
			for contact in f.contacts:
				if absf(f.elapsed-contact/12.0+0.085-jitter)<0.03:return true
			return false
		9:
			var v=crow.veyra
			if not v.armored and v.attack.phase==v.attack.Phase.COMBO:
				var t:float=v.attack.Combo.WIND[v.attack.cut_index]
				return v.attack.time>=t-0.015+jitter and v.attack.time<t+0.06
		10:
			var sun=crow.aurelius
			var a=sun.attack
			if sun.awake:
				if a.move==a.Move.FRENZY:return a.time>a.FLURRY-0.09+jitter and a.time<a.FLURRY+0.9
			elif a.mode==a.Mode.SWEEP:return a.time>a.WIND-0.03+jitter
		11:
			var staff=crow.staff_fight
			for moment in [staff.WIND,staff.SECOND+staff.WIND,staff.SLAM,staff.END+staff.HEAVY_HIT]:
				if staff.time>moment-0.095+jitter and staff.time<moment:return true
			return false
	return frame%78==trial_seed%78

func play(frame:int):
	var target=enemy
	if room_id==11 and crow.health<=0 and crow.partner():target=crow.partner()
	var gap:Vector2=target.global_position-p.global_position
	var face:=gap.normalized()
	var dir:=face if gap.length()>40 else Vector2.ZERO
	if room_id==1 and gap.length()<110:dir=(face*0.4+face.orthogonal()).normalized()
	if trained and room_id==1:
		dir=face if gap.length()>36 else Vector2.ZERO
		if gap.length()<90 and frame%144<42:dir=(face*0.55+face.orthogonal()).normalized()
	if frame%5==0:steer(dir)
	if frame>=next_heal and p.potions>0 and p.health<=p.max_health-38 and p.dash_left<=0 and p.stun_left<=0:
		p.heal()
		next_heal=frame+60
	if frame>=next_dash and p.dash_left<=0 and p.dashes_spent<p.max_dashes and p.stun_left<=0 and roll_now(frame):
		p.queued_dash=face if gap.length()>75 else face.orthogonal()
		next_dash=frame+24
	p.attack_tapped=true
	if gap.length()<180:
		if frame%300==26:p.pending_technique=0
		if frame%600==56:p.pending_technique=1
		if frame%30==0 and p.relic.cooldown<=0 and p.relic.active<=0:p.relic.intent=true
	p.moves._physics_process(DT)
	p._physics_process(DT)
	b._physics_process(DT)
	p.relic._physics_process(DT)

func pin_press(hold:bool):
	var key:=InputEventKey.new()
	key.keycode=KEY_E
	key.pressed=true
	crow.falcon.kick.key(key)
	if not hold:
		key.pressed=false
		crow.falcon.kick.key(key)

func fight(room:int,slot:int,build:Array,trial:int):
	start_fight(room,slot,build,trial)
	var hits:=0
	var burst:=0
	var last:=-100
	var dmg:=0.0
	var worst:=0.0
	var frame:=0
	var result:="timeout"
	var pressed_pin:=false
	for i in limit:
		frame=i
		if room==6 and crow.falcon.kick and "pinning" in crow.falcon.kick and crow.falcon.kick.pinning and (i%15==0 if trained else i%5==0):
			var hold:bool=trained and trial%2==0
			if not hold or not pressed_pin:pin_press(hold)
			pressed_pin=true
		var hp:float=p.health+p.shield+b.shield
		enemy._physics_process(DT)
		c.get_node("Impact").pending=false
		if room==2:
			if crow.magpie.state==crow.magpie.OFFER:crow.magpie.choose(crow,false)
			check(p.locked_blessings.size()<=crow.magpie.THEFT_SIZE,"theft cap")
		var diff:float=hp-p.health-p.shield-b.shield
		if diff>0.01:
			hits+=1
			if frame-last<20:burst+=1
			last=frame
			dmg+=diff
			worst=maxf(worst,diff)
			if trace:print("hit ",snappedf(i*DT,0.01)," ",cue()," -",roundi(diff)," hp ",roundi(p.health)," boss ",roundi(enemy.health)," gap ",roundi(p.global_position.distance_to(enemy.global_position)))
		if p.health<=0:
			if b.revive():pass
			elif p.stack_count(I.PHOENIX)>0:p.phoenix_revive()
			else:
				result="lost"
				break
		if p.is_physics_processing():play(frame)
		if enemy.health<=0 and (room!=11 or not crow.partner()):
			result="won"
			break
		if trace and i%600==599:print("frame ",i," ",p.is_physics_processing()," ",cue()," ",p.position," ",enemy.position," HP ",p.health," ",enemy.health)
	var left:float=enemy.health
	if room==11:
		if crow.echoes and crow.echoes.final_pair:
			if crow.partner():left+=crow.partner().health
		else:left+=65
	check(result!="won" or left<0.001,"premature victory")
	if trained and room==6:check(pressed_pin,"no escape attempt")
	print("FIGHT|",room,"|",slot,"|",build[0],"|",trial,"|",result,"|",snappedf(frame*DT,0.1),"|",roundi(left),"|",roundi(p.health),"|",p.potions,"|",hits,"|",burst,"|",roundi(worst),"|",roundi(dmg))
	steer(Vector2.ZERO)

func load_court():
	change_scene_to_file("res://courtyard.tscn")
	await scene_changed
	c=current_scene
	w=c.waves
	p=c.get_node("Player")
	b=c.patrons
	route=c.get_node("Route")
	owl=c.get_node("Owl")
	crow=route.get_node("Crow")
	nest=c.get_node("Life/Nest")
	p.evolutions.transient=true
	p.evolutions.profile=ConfigFile.new()
	nest.new_run()
	while not c.can_process():await process_frame
	p.evolutions.unlock_all()
	p.choose_bird(0)

func run():
	await load_court()
	var args:=OS.get_cmdline_user_args()
	basic=args.has("--basic")
	trained=args.has("--trained")
	trace=args.has("--trace")
	var count:=1
	var rooms:=[1,2,3,4,5,6,9,10,11]
	for arg in args:
		if arg.begins_with("--seeds="):count=int(arg.get_slice("=",1))
		if arg.begins_with("--seconds="):limit=int(arg.get_slice("=",1))*60
		if arg.begins_with("--rooms="):
			rooms.clear()
			for r in arg.get_slice("=",1).split(","):rooms.append(int(r))
	for room in rooms:
		var slots:=[1,5] if room<=5 else [6] if room==6 else [0]
		if args.has("--rush") and room<=5:slots=[0]
		if args.has("--wide") and room<=5:slots=[5]
		for slot in slots:
			var builds:Array=EARLY if slot==1 else [["Chick"]] if slot==0 else [BUILDS[11],BUILDS[9],BUILDS[10],BUILDS[6]]
			if args.has("--wide") and slot==5:builds=BUILDS
			if args.has("--quick"):builds=[builds[0]]
			for arg in args:
				if arg.begins_with("--build=") and slot==5:builds=[BUILDS[int(arg.get_slice("=",1))]]
			for build in builds:
				for n in count:
					fight(room,slot,build,3721+n*151)
					paused=true
					await process_frame
					paused=false
	print("Completed, failures ",failures)
	quit(1 if failures else 0)
