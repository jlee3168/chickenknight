extends RefCounted

const Art:=preload("res://magpie_art.gd")
const Ground:=preload("res://floor_metric.gd")
const Items:=preload("res://blessings.gd")
const Clock:=preload("res://pose_clock.gd")
const Coin:=preload("res://magpie_coin.gd")
var coin:=Coin.new()
var machine_rng:=RandomNumberGenerator.new()
var slot_time:=0.0
var dealer_power:=1.0
var rolls:=[1.0,1.0]
const POWERS:=[0.5,0.75,1.0,1.25,1.5,2.0]
const EFFECTS:=["Coins","Cross","Shockwave"]
const ATTACK_ROLL:=1.42
const POWER_ROLL:=1.1
const DIGIT_STOP:=0.5
const SLOT_END:=ATTACK_ROLL+2*POWER_ROLL
const INTRO:=6.9
const DIE_STOP:=0.87
const MAX_STREAK:=3
const HOT_TIME:=4.11
const MAX_HOT_STACK:=2 # One extension per streak keeps the shield and healing bounded.
const HOT_REGEN:=0.01 # Fraction of max HP per second of shield time.
const HOT_RESERVE:=0.10
var healing_left:=HOT_RESERVE
const HOT_SPIN:=HOT_TIME/3.0
const HOT_LOCK:=0.8
var hot_rng:=RandomNumberGenerator.new()
var hot_reels:=[0,1,2]
var hot_stack:=0
var aura_clock:=0.0
var spin_start:=0.0
var locked:=false
var force_next:=false
var jackpot_at:=-10.0
var barrage_end:=0.0
var stagger:=1.5
const TESTS:=["Jackpot · Three machines","Loaded Dice","Loaded Dice · Seven","Loaded Dice · Doubles","Hot Streak · Barrage","Hot Streak · Force jackpot"]
var streak:=0
var streak_gain:=0
enum { REST, TOSS, DICE, REELS, STEAL, OFFER, RESULT, BUST, PANIC, DEATH, DONE, HOT }
enum { HALF, DROP, LANE, RING, ALL, ROLLER }
const NAMES:=["The Gilded Magpie","Coin Toss","Loaded Dice","Jackpot","House Advantage","Double or Nothing","Double or Nothing","Bankruptcy","Bankruptcy","Last Coin","Defeated","Hot Streak"]
const SCALE:=Vector2(1,0.5)
var state:=REST
var time:=0.0
var clock:=0.0
var side:=1.0
var walking:=false
var broke:=false
var rng:=RandomNumberGenerator.new()
var rain_rng:=RandomNumberGenerator.new()
const FALL_TIME:=0.66
var hazards:Array[Dictionary]=[]
var turns:=0
var shield_until:=0.0
var stakes:=0
var wheel_delay:=1.0
var wheel_angle:=0.0
var repeat_symbol:=-1
var echoing:=false
var next:=0.0
var remaining:=0
var dice:=[1,1]
var reels:=[0,1,2]
var panic_round:=0
var last_interest:=false
var result:=""
const THEFT_SIZE:=3
# Most recent draw drives the four attacks. The player retains the full
# set of unavailable item types across later rolls and wagers.
var stolen:Array[int]=[]
var wager_time:=0.0
var prize:=Vector2.ZERO
var old_z:=0
var loot_flash:=0.0
var cooldown:=0.0

func _init(c) -> void:
	rng.seed=hash([c.get_parent().court.waves.run_seed,"Gilded Magpie"])
	coin.rng.seed=hash([rng.seed,"toss"])
	hot_rng.seed=hash([rng.seed,"hot streak"])
	machine_rng.seed=hash([rng.seed,"multipliers"])
	rain_rng.seed=hash([rng.seed,"coin rain"])

func frozen() -> bool:
	return state in [BUST,DEATH,OFFER,RESULT]

func protected() -> bool:
	return frozen() or time<shield_until

func update_stakes(c) -> void:
	var hp:float=c.health/c.max_health
	var level:=3 if hp<=c.get_parent().court.heat.threshold(0.25) else 2 if hp<=0.5 else 1 if hp<=0.75 else 0
	if stakes!=level:
		if level>0 and c.health>0:
			c.player.evolutions.discover("foes",["","magpie_double","magpie_loaded","magpie_bust"][level])
		stakes=level
		wheel_delay=0.85

func earn_streak(points:int) -> void:
	streak_gain=mini(MAX_STREAK-streak,points)
	streak+=streak_gain

func enter(mode:int) -> void:
	hot_stack=0
	force_next=false
	streak_gain=0
	shield_until=0
	repeat_symbol=-1
	echoing=false
	time=0
	state=mode
	walking=false
	remaining=0

func pose() -> float:
	if state==BUST:return smoothstep(0,0.46,time)*(1-smoothstep(0.85,1.66,time))
	if state in [TOSS,DICE,STEAL,REELS,PANIC]:
		return smoothstep(0,0.35,time)*(1-smoothstep(0.84,1.12,time))+0.2*absf(sin(time*8))
	return 0.0

func clear_slots(c) -> void:
	slot_time=0
	dealer_power=1
	c.player.slot_power=1

func clear_wager(c) -> void:
	c.player.wager=1.0
	wager_time=0

func return_items(c) -> void:
	stolen.clear()
	if not c.player.locked_blessings.is_empty():c.player.lock_blessings([])

func freeze(c) -> void:
	var p=c.player
	old_z=c.z_index
	c.z_index=5
	p.set_physics_process(false)
	p.move(Vector2.ZERO,0)
	p.slash_left=0
	p.get_node("Slash").queue_redraw()
	p.get_node("Hitbox").hide()
	hazards.clear()

func thaw(c) -> void:
	c.z_index=old_z
	c.player.set_physics_process(true)
	c.player.get_node("Hitbox").visible=c.get_parent().court.get_node("Owl").dev_mode
	c.get_parent().court.get_node("HUD").show()

func reset(c,keep_items:=false) -> void:
	clear_slots(c)
	coin.bank=0
	streak=0
	c.get_parent().court.house.held_gold=0
	if frozen():thaw(c)
	clear_wager(c)
	if not keep_items:return_items(c)
	hazards.clear()

func health_changed(c,dev:bool) -> void:
	if dev:
		reset(c,true)
		enter(REST)
		if c.health>c.max_health*c.get_parent().court.heat.threshold(0.25):broke=false
	update_stakes(c)
	if c.health<=0 or (not broke and c.health<=c.max_health*c.get_parent().court.heat.threshold(0.25)):
		c.get_parent().court.house.held_gold=0
		clear_slots(c)
		streak=0
		clear_wager(c)
		return_items(c)
		freeze(c)
		c.get_parent().court.get_node("HUD").hide()
		c.flash=0
		if c.health<=0:
			enter(DEATH)
			var court=c.get_parent().court
			side=1 if c.position.x>=0 else -1
			var at:Vector2=c.position+Vector2(-side*117,4)*c.scale
			prize=(court.house.outside(court.constrain(at),12)-c.position)/c.scale
		else:
			broke=true
			enter(BUST)
	else:c.flash=0.12
	c.queue_redraw()

func camera(c,cam:Camera2D,intro_time:=-1.0) -> void:
	var focus:Vector2=c.position+Vector2.UP*49
	if intro_time>=0:
		var pan:=smoothstep(1.8,2.85,intro_time)
		var back:=smoothstep(5.95,INTRO,intro_time)
		cam.position=c.player.position.lerp(focus,pan).lerp(cam.position,back).round()
		cam.zoom=Vector2.ONE*lerpf(lerpf(2.35,1.95,pan),cam.zoom.x,back)
	elif state==TOSS:
		var zoom:=smoothstep(0,0.34,time)
		cam.zoom*=1.0-0.18*zoom
	elif state in [BUST,DEATH]:
		var duration:=3.14 if state==DEATH else 2.05
		var weight:=smoothstep(0,0.36,time)*(1-smoothstep(duration-0.54,duration,time))
		if state==DEATH:focus+=prize*0.45+Vector2.DOWN*18
		else:focus+=Vector2(4*sin(time*122),3*sin(time*87))*(1-smoothstep(0.56,0.91,time))
		cam.position=cam.position.lerp(focus,weight).round()
		cam.zoom=cam.zoom.lerp(Vector2.ONE*2.22,weight)

func choose(c,accept:bool) -> void:
	if state!=OFFER:return
	enter(RESULT)
	if not accept:result="No bet"
	else:
		c.player.wager=2.0 if rng.randi_range(0,1)==1 else 0.5
		wager_time=9
		result="Double damage" if c.player.wager>1 else "Half damage"
	c.queue_redraw()

func steal(c) -> void:
	stolen.clear()
	var pool:Array=[]
	for id in c.player.stacks:
		if c.player.orb_available(id)==0:continue
		if id not in [Items.EGG,Items.PHOENIX,17,Items.FRUIT,Items.WARD] and id not in Items.CURSE_IDS:pool.append(id)
	if pool.is_empty() or broke:
		if not c.player.locked_blessings.is_empty():c.player.lock_blessings([])
		result="No loot!   ·   Counterfeit coins"
		return
	for i in mini(THEFT_SIZE,pool.size()):
		stolen.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
	c.player.lock_blessings(stolen)
	result="Stole %d   ·   Held until next theft or Bankruptcy"%stolen.size()

func test_coin(c,id:int) -> void:
	var court=c.get_parent().court
	if not court.get_node("Owl").dev_mode or c.get_parent().intro or c.health<=0 or c.player.health<=0 or state in [BUST,DEATH,DONE]:return
	if id==Coin.LABELS.size()+5 and state==HOT and time<shield_until:
		if not locked:
			hot_reels.fill(hot_reels[0])
			return
		if spin_start+HOT_SPIN+HOT_LOCK<shield_until:
			force_next=true
			return
	if frozen():thaw(c)
	clear_wager(c)
	clear_slots(c)
	hazards.clear()
	cooldown=0
	wheel_delay=12
	if id<Coin.LABELS.size():
		start(c,TOSS,id)
		return
	match id-Coin.LABELS.size():
		0:start(c,REELS)
		1,2,3:start(c,DICE,id-Coin.LABELS.size())
		4,5:start(c,HOT,id-Coin.LABELS.size())

func spin_hot() -> void:
	locked=false
	for i in 3:hot_reels[i]=hot_rng.randi_range(0,2)
	if force_next:hot_reels.fill(hot_reels[0])
	force_next=false

func advance_hot(c,dt:float) -> void:
	# Split the tick at each reel stop so the higher rate starts exactly on a win.
	var cursor:=time
	while cursor<time+dt and cursor<shield_until:
		var event:=spin_start+(HOT_SPIN if locked else HOT_LOCK)
		var stop:=minf(event,minf(time+dt,shield_until))
		var active:=stop-cursor
		# Preserve progress even if a defensive build sees many Hot Streaks.
		var heal:=minf(healing_left,HOT_REGEN*hot_stack*active)
		heal=minf(heal,maxf(0,(c.max_health-c.health)/c.max_health))
		c.health=minf(c.max_health,c.health+c.max_health*heal)
		healing_left-=heal
		aura_clock+=active*(1.0+0.25*(hot_stack-1))
		cursor=stop
		if stop<event or stop>=shield_until:break
		if locked:
			spin_start=event
			spin_hot()
		else:
			locked=true
			if hot_stack<MAX_HOT_STACK and hot_reels[0]==hot_reels[1] and hot_reels[1]==hot_reels[2]:
				hot_stack+=1
				shield_until+=HOT_TIME
				jackpot_at=event

func start(c,mode:int,forced:=-1) -> void:
	enter(mode)
	match mode:
		TOSS:
			coin.begin(self,forced)
			c.flash=0
			coin.landing=c.get_parent().court.constrain(c.position+Vector2(-side*52,12))
		DICE:
			dice=[rng.randi_range(1,6),rng.randi_range(1,6)]
			if forced==2:dice=[3,4]
			if forced==3:dice[1]=dice[0]
			next=0.96
			remaining=dice[0]+dice[1]
		REELS:
			for i in 3:reels[i]=rng.randi_range(0,2)
			for i in 2:rolls[i]=POWERS[machine_rng.randi_range(0,POWERS.size()-1)]
			next=SLOT_END
			remaining=3
		STEAL:
			steal(c)
			next=0.87
			remaining=4
		OFFER:
			clear_wager(c)
			freeze(c)
		HOT:
			streak=0
			stagger=3.0 if c.get_parent().court.wave_stage else 1.5
			shield_until=HOT_TIME
			barrage_end=HOT_TIME
			hot_stack=1
			spin_start=0
			jackpot_at=-10
			aura_clock=0
			force_next=forced==5
			spin_hot()
			c.flash=0
			next=0.45
			remaining=9
		PANIC:
			panic_round+=1
			next=0.22
			remaining=12
	if mode in [DICE,REELS,STEAL]:
		var court=c.get_parent().court
		shield_until=next
		if court.wave_stage:shield_until*=0.35
		elif court.gauntlet:shield_until*=0.65
		c.flash=0

func warning(kind:int,at:Vector2,axis:Vector2,delay:float,width:float,power:float) -> void:
	hazards.append({"kind":kind,"at":at,"axis":axis,"age":-delay,"delay":delay,"width":width,"damage":power,"spent":false})

# Keep each original aim point. Add one nearby impact and two across the
# diamond, using a separate random stream so the reels and dice stay seeded.
func rain(c,at:Vector2,aim:Vector2,delay:float,width:float,power:float) -> void:
	var court=c.get_parent().court
	var limit:float=court.arena_limit-width/67.88
	for i in 4:
		var spot:=at
		if i==1:
			var ray:=Vector2.from_angle(rain_rng.randf_range(0,TAU))
			var offset:=ray*SCALE*rain_rng.randf_range(width*2.3,width*5.5)
			spot=at+offset
			if court.constrain(spot).distance_to(spot)>0.1:spot=court.constrain(at-offset)
		elif i>=2:
			spot=court.FLOOR*Vector2(rain_rng.randf_range(-limit,limit),rain_rng.randf_range(-limit,limit))
		warning(DROP,spot,aim,delay*FALL_TIME,width,power)
		if state==PANIC and i==0:
			hazards[-1].origin=c.position+Vector2(-side*34,-52)*c.scale

func triple() -> bool:
	return reels[0]==reels[1] and reels[1]==reels[2]

# Two sets of spokes pivot around a fixed point. The second cuts the first gaps.
func roulette(c) -> void:
	var center:Vector2=c.player.position
	var width:float=18*c.scale.x
	for i in 4:
		var axis:=Vector2.from_angle(wheel_angle+i*PI/4)
		warning(LANE,center,axis,0.72 if i%2==0 else 1.19,width,7)
		hazards[-1].wheel=true
	wheel_angle=fmod(wheel_angle+0.53,PI)
	wheel_delay=1.85 if broke else 2.55

func cast(c) -> void:
	var court=c.get_parent().court
	var p:Vector2=c.player.position
	var size:float=c.scale.x
	var aim:Vector2=((p-c.position)/SCALE).normalized()
	if aim.is_zero_approx():aim=Vector2.RIGHT
	match state:
		TOSS:
			coin.strike(self,c)
			return
		DICE:
			if remaining==dice[0]+dice[1]:
				if dice[0]==dice[1]:
					earn_streak(2)
					warning(RING,c.position,aim,0.62,19*size,9)
				elif remaining>=7:earn_streak(1)
			if stakes>=1 and remaining%3==0:
				warning(LANE,p,aim,0.59,24*size,8)
			rain(c,p,aim,0.69,53*size,6)
			next+=0.22
		REELS:
			if remaining==3:
				dealer_power=rolls[0]
				c.player.slot_power=rolls[1]
				slot_time=9
			if remaining==3 and triple():
				earn_streak(MAX_STREAK)
				var player=c.player
				var hp:float=player.health
				player.absorb_damage(hp*0.5,true)
				if player.health<hp:court.get_node("Impact").play(c)
			if remaining==3 and not triple():
				if reels[0]==reels[1] or reels[0]==reels[2]:repeat_symbol=reels[0]
				elif reels[1]==reels[2]:repeat_symbol=reels[1]
				if repeat_symbol>=0:earn_streak(1)
			var symbol:int=repeat_symbol if echoing else reels[3-remaining]
			match symbol:
				0:
					for i in 5:
						var at:=p if i==0 else p+Vector2.from_angle(i*PI/2)*103*SCALE
						rain(c,court.constrain(at),aim,0.75,42*size,5)
				1:
					for s in [-1,1]:warning(LANE,p,aim.rotated(s*PI/4),0.83,26*size,7)
				2:warning(RING,c.position,aim,0.7,15*size,6)
			if remaining==1 and repeat_symbol>=0 and not echoing:
				remaining+=1
				echoing=true
			next+=0.61
		STEAL:
			var item:=-1 if stolen.is_empty() else stolen[(4-remaining)%stolen.size()]
			var reach:=1.42 if item in [13,Items.AURA,Items.ROCKS,Items.HORIZON] else 1.0
			var power:=8 if item in [0,Items.RAZER,Items.FMJ,4,Items.DEADEYE] else 5
			if item in [Items.AXE,Items.SNIPER,Items.METEOR,Items.FEATHER,7]:
				warning(LANE,p,aim,0.65,32*size,power)
			elif item in [Items.ROCKS,Items.AURA,Items.HORIZON]:
				warning(RING,c.position,aim,0.63,14*size*reach,power)
			else:rain(c,p,aim,0.7,54*size*reach,power)
			next+=0.33 if item in [3,Items.HASTE,Items.BOOTS] else 0.42
		HOT:
			# Accelerating coin volleys alternate with diagonal cuts and two waves.
			var beat:=9-remaining
			rain(c,p,aim,0.72,46*size,5)
			if beat in [0,3]:warning(RING,c.position,aim,0.52,16*size,7)
			if beat%2==1:warning(LANE,p,aim.rotated(PI/4 if beat%4==1 else -PI/4),0.57,20*size,7)
			next+=0.48-0.03*beat
		PANIC:
			var spread:=Vector2.from_angle(rng.randf_range(0,TAU))*rng.randf_range(50,190)*SCALE
			rain(c,p if remaining%3==0 else court.constrain(p+spread),aim,0.59,44*size,6)
			if remaining in [12,8,4]:
				warning(HALF,Vector2.ZERO,Vector2.RIGHT if (panic_round+remaining/4)%2==0 else Vector2.LEFT,0.78,0,10)
				hazards[-1].flip=4-int(remaining/4)
			if remaining%6==0:warning(LANE,p,aim,0.78,23*size,6)
			next+=0.11
	remaining-=1

func resolve(c,dt:float) -> void:
	var p=c.player
	cooldown=maxf(0,cooldown-dt)
	for i in range(hazards.size()-1,-1,-1):
		var h:=hazards[i]
		var old:float=h.age
		h.age+=dt
		var v:Vector2=(p.position-h.at)/SCALE
		var live:bool=old<0 and h.age>=0
		var contact:=false
		match h.kind:
			HALF:contact=v.dot(h.axis)>=0
			ALL:contact=true
			ROLLER:
				live=h.age>=0
				if live:
					coin.roll(h,c.get_parent().court,minf(dt,h.age))
					contact=Ground.distance(p.position,h.at)<=h.width
			DROP:contact=v.length()<=h.width
			LANE:contact=absf(v.cross(h.axis))<=h.width and absf(v.dot(h.axis))<=480
			RING:
				live=h.age>=0 and h.age<=1.65
				contact=v.length()>=old*530-h.width and v.length()<=h.age*530+h.width
		if live and contact and not h.spent:
			h.spent=true
			var dodged:bool=p.evaded_boss_attack() if cooldown<=0 else false
			if dodged and h.kind in [ALL,HALF,ROLLER]:coin.bank=mini(4,coin.bank+1)
			if cooldown<=0 and not dodged:
				cooldown=0.22
				var before:float=p.health
				p.take_boss_damage(c,h.damage*dealer_power)
				var court=c.get_parent().court
				if not broke and not court.gauntlet and p.health<before and court.house.spendable>0:
					if court.house.held_gold<3:
						court.house.held_gold+=1
						loot_flash=0.55
				if p.health<=0:return
		if h.age>(h.finish if h.kind==ROLLER else 1.65 if h.kind==RING else 0.24):hazards.remove_at(i)

func advance(c,delta:float) -> void:
	var court=c.get_parent().court
	var p=c.player
	var dt:float=delta if frozen() else delta*court.boss_rate
	loot_flash=maxf(0,loot_flash-dt)
	clock+=dt
	if state==HOT:advance_hot(c,dt)
	time+=dt
	c.queue_redraw()
	court.get_node("HUD/Bars").queue_redraw()
	if state==DEATH:
		if time>=3.14:
			thaw(c)
			enter(DONE)
			c.hide()
			if not court.gauntlet:
				court.house.drops.append(c.position+prize*c.scale)
				court.house.queue_redraw()
		return
	if state==BUST:
		if time>=2.05:
			thaw(c)
			start(c,PANIC)
		return
	if state==OFFER:return
	if state==RESULT:
		if time>1.2:
			thaw(c)
			enter(REST)
		return
	if state==DONE:return
	if wager_time>0:
		wager_time-=dt
		if wager_time<=0:p.wager=1.0
	if slot_time>0:
		slot_time-=dt
		if slot_time<=0:clear_slots(c)
	if state!=HOT and stakes>=2 and not coin.stunned(self) and not coin.puzzled(self):
		wheel_delay-=dt
		if wheel_delay<=0:roulette(c)
	resolve(c,dt)
	if p.health<=0:return
	if state==HOT:
		if time>=barrage_end and barrage_end<shield_until:
			next=barrage_end+0.45
			barrage_end+=HOT_TIME
			remaining=9
		if remaining>0 and time>=next and time<shield_until:cast(c)
		if time>=shield_until+stagger:
			wheel_delay=1.0
			enter(REST)
		return
	var gap:=Ground.distance(c.position,p.position)
	if absf(p.position.x-c.position.x)>6:side=signf(c.position.x-p.position.x)
	walking=not (state==TOSS and coin.mode in [Coin.EDGE,Coin.LUCKY]) and gap>77 and (state==REST or gap>198 or broke)
	if walking:
		var pace:=550 if broke else 257+42*stakes
		c.position=Ground.advance(c.position,p.position,minf(gap-68,pace*dt*c.get_parent().court.heat.movement()))
	if state==REST:
		if time>=(0.26 if broke else 0.58-0.1*stakes):
			if streak>=MAX_STREAK:
				start(c,HOT)
			elif broke:
				last_interest=coin.bank>0 and not last_interest
				start(c,TOSS if last_interest else PANIC)
			else:
				var cycle:=[TOSS,DICE,REELS,STEAL,OFFER]
				start(c,cycle[turns%cycle.size()])
				turns+=1
	elif remaining>0:
		if time>=next:cast(c)
	elif time>next+0.3:
		for h in hazards:
			if not h.has("wheel"):return
		if wheel_delay>3:wheel_delay=1
		enter(REST)

func floor_fx(layer,c,debug:bool,danger:Color) -> void:
	var court=c.get_parent().court
	var view:Rect2=layer.get_canvas_transform().affine_inverse()*layer.get_viewport_rect()
	for h in hazards:
		if h.kind==DROP and not h.has("origin") and not view.grow(165).has_point(h.at):continue
		var u:=clampf(1+h.age/h.delay,0,1)
		var alpha:=1-smoothstep(0.05,0.24,h.age)
		var tint:=Color(1,0.1,0.18,(0.13+u*0.28+0.08*cos(u*TAU*3))*alpha)
		if debug:tint=Color(danger,danger.a*alpha)
		var edge:=Color(1,0.46+0.4*u,0.21,alpha)
		match h.kind:
			ROLLER:
				var at:Vector2=h.at
				if h.age<0:layer.draw_line(at,at+h.axis*SCALE*270,edge,3)
				else:
					var box:=PackedVector2Array()
					for corner in [Vector2(-4,-4),Vector2(4,-4),Vector2(4,4),Vector2(-4,4),Vector2(-4,-4)]:
						box.append(court.FLOOR*(h.center+corner))
					layer.draw_polyline(box,Color(Art.Gold,0.42),2)
				layer.draw_set_transform(at,0,SCALE)
				layer.draw_circle(Vector2.ZERO,h.width,Color(1,0.1,0.1,0.46))
				layer.draw_set_transform(Vector2.ZERO)
				Coin.disc(layer,at+Vector2.UP*h.width,true,PI/2 if h.age<0 else h.age*19,h.width)
			HALF,ALL:
				var w:float=court.arena_limit*96
				var a:=Vector2(0,-w/2)
				layer.draw_colored_polygon(PackedVector2Array([a,h.axis*w,-a]),tint)
				if h.kind==ALL:layer.draw_colored_polygon(PackedVector2Array([a,-h.axis*w,-a]),tint)
				layer.draw_line(a,-a,edge,4)
				if h.age>=0:
					var rise:=sin(PI*clampf(h.age/0.24,0,1))
					var origin:Vector2=c.player.position.snapped(Vector2(48,24))
					for x in range(-12,13):
						for y in range(-8,9):
							var pos:=origin+Vector2(48*x+24*(y%2),24*y)
							if h.kind==HALF and pos.dot(h.axis)<0:continue
							if not view.has_point(pos) or absf(pos.x)+2*absf(pos.y)>w:continue
							layer.draw_colored_polygon(PackedVector2Array([pos+Vector2.LEFT*10,pos+Vector2.UP*rise*43,pos+Vector2.RIGHT*10]),Art.Gold)
							layer.draw_line(pos,pos+Vector2.UP*rise*40,Art.Ivory,3)
				for i in range(-5,6):
					var at:=Vector2(0,c.player.position.y+32*i)
					layer.draw_polyline([at+h.axis*12+Vector2.UP*8,at+h.axis*22,at+h.axis*12+Vector2.DOWN*8],edge,3)
			DROP:
				layer.draw_set_transform(h.at,0,SCALE)
				layer.draw_circle(Vector2.ZERO,h.width,tint)
				layer.draw_circle(Vector2.ZERO,h.width,edge,false,3)
				layer.draw_circle(Vector2.ZERO,h.width*(1.7-0.7*u),edge,false,2)
				layer.draw_set_transform(Vector2.ZERO)
				if h.age<0:
					var coin_at:Vector2=h.at+Vector2.UP*(1-u)*145
					if h.has("origin"):
						coin_at=h.origin.lerp(h.at,u)+Vector2.UP*270*u*(1-u)
					Art.coin(layer,coin_at,clock*15,9)
				else:
					for i in 8:
						var ray:=Vector2.from_angle(i*PI/4)*SCALE
						layer.draw_line(h.at+ray*12,h.at+ray*h.width,edge,3)
			LANE:
				layer.draw_set_transform(h.at,0,SCALE)
				if h.has("wheel"):
					if not debug:tint=Color(1,0.54,0.04,alpha*(0.08+0.42*u*u))
					edge=Color(Art.Ivory,alpha*(0.26+0.74*u))
					layer.draw_circle(Vector2.ZERO,48,edge,false,2)
				var ray:Vector2=h.axis*480
				layer.draw_line(-ray,ray,tint,h.width*2)
				layer.draw_line(-ray,ray,edge,2 if h.age<0 else 10)
			RING:
				layer.draw_set_transform(h.at,0,SCALE)
				var r:=maxf(2,h.age*530) if h.age>=0 else 22+45*(1-u)
				layer.draw_circle(Vector2.ZERO,r,Color(1,0.14,0.1,0.41),false,2*h.width)
				layer.draw_circle(Vector2.ZERO,r,Art.Gold,false,4)
				for i in 16:layer.draw_circle(Vector2.from_angle(TAU*i/16)*r,4,Art.Ivory)
		layer.draw_set_transform(Vector2.ZERO)

func draw(c) -> void:
	var intro=c.get_parent().intro
	if intro:
		Art.actor(c,self,intro.time,true)
		return
	Art.actor(c,self,time if frozen() else clock)
	if time<shield_until:
		var center:=Vector2(0,-44)
		var radius:=(78.0 if state==HOT else 58.0)+roundf(2*sin(clock*10))
		c.draw_circle(center,radius,Color(Art.Gold,0.05 if state==HOT else 0.14))
		c.draw_circle(center,radius,Art.Gold,false,2)
		c.draw_arc(center,radius+4,-PI/2,TAU*(1-time/shield_until)-PI/2,48,Art.Ivory,3)
		for i in 6:Art.coin(c,center+Vector2.from_angle(clock*3+i*TAU/6)*radius,clock*10+i,5)
	if loot_flash>0:
		var u:=1-loot_flash/0.55
		var from:Vector2=(c.player.position-c.position)/c.scale
		Art.coin(c,from.lerp(Vector2(0,-36),u)+Vector2.UP*210*u*(1-u),clock*13)
	var at:=Vector2(0,-114)
	var tick:=Clock.frame(time)
	if state==TOSS:
		coin.actor(self,c)
	elif state==DICE:
		for i in 2:
			var roll:=clampf(time/DIE_STOP,0,1)
			Art.die(c,at+Vector2((2*i-1)*16,-97*roll*(1-roll)),dice[i] if roll==1 else (tick+i*3)%6+1)
	elif state==HOT and time<shield_until:
		var elapsed:=time-spin_start
		var win:=time-jackpot_at<0.54
		c.draw_rect(Rect2(-49,-150,98,34),Art.Ivory if win else Art.Gold)
		for i in 3:
			var pos:=Vector2((i-1)*31,-133)
			var rolling:=elapsed<HOT_LOCK-(2-i)*0.23
			c.draw_rect(Rect2(pos-Vector2(14,15),Vector2(28,30)),Art.Plum if win else Art.Ink)
			Art.symbol(c,pos,(tick+i)%3 if rolling else hot_reels[i])
			if win:c.draw_rect(Rect2(pos-Vector2(14,15),Vector2(28,30)),Art.Gold,false,2)
	elif state==REELS:
		if time>=ATTACK_ROLL and time<SLOT_END:
			var row:=0 if time<ATTACK_ROLL+POWER_ROLL else 1
			var elapsed:=time-ATTACK_ROLL-row*POWER_ROLL
			var digits:="%03d"%roundi(rolls[row]*100)
			var tint:=Art.Red if row==0 else Art.Jade
			c.draw_rect(Rect2(-55,-135,110,36),Art.Gold)
			c.draw_rect(Rect2(-52,-132,104,30),Art.Ink)
			for i in 3:
				var stop:=DIGIT_STOP-0.13*(2-i)
				var digit:=digits[i] if elapsed>=stop else str((tick*7+i*3)%10)
				var x:=-48+26*i
				c.draw_rect(Rect2(x,-130,24,26),Art.Plum)
				c.draw_string(ThemeDB.fallback_font,Vector2(x,-110),digit,HORIZONTAL_ALIGNMENT_CENTER,24,20,tint if elapsed>=stop else Art.Ivory)
			c.draw_circle(Vector2(-23,-108),2,Art.Ivory)
			c.draw_string(ThemeDB.fallback_font,Vector2(32,-110),"×",HORIZONTAL_ALIGNMENT_LEFT,18,18,tint)
			return
		c.draw_rect(Rect2(-49,-137,98,34),Art.Gold)
		for i in 3:
			var pos:=at+Vector2((i-1)*31,0)
			c.draw_rect(Rect2(pos-Vector2(14,15),Vector2(28,30)),Art.Ink)
			Art.symbol(c,pos,(tick+i)%3 if time<0.34+i*0.23 else reels[i])
			if (echoing and reels[i]==repeat_symbol) or (not echoing and i==3-remaining):c.draw_rect(Rect2(pos-Vector2(14,15),Vector2(28,30)),Art.Ivory,false,2)
	elif state==STEAL and not stolen.is_empty():
		for i in stolen.size():
			var target:=at+Vector2.RIGHT*(i-(stolen.size()-1)*0.5)*32
			var pos:Vector2=((c.player.position-c.position)/c.scale+Vector2.UP*28).lerp(target,smoothstep(0,0.78,time))
			var rect:=Rect2(pos-Vector2.ONE*14,Vector2.ONE*28)
			c.draw_texture_rect(Items.icon(stolen[i]),rect,false)
			if remaining<4 and i==(3-remaining)%stolen.size():c.draw_rect(rect.grow(1),Art.Gold,false,1)
	if c.get_parent().court.get_node("Owl").dev_mode and not protected():
		c.draw_rect(c.hurtbox,Color("ff53d2"),false,2)

func dice_banner(h) -> void:
	var total:int=dice[0]+dice[1]
	var doubles:bool=dice[0]==dice[1]
	var center:=Vector2(h.size.x/2,h.size.y*0.25)
	var hold:=1.32 if not doubles else 1.85
	var shrink:=1.0-smoothstep(DIE_STOP+hold-0.15,DIE_STOP+hold,time)
	if shrink<=0:return
	if time<DIE_STOP:
		h._wave_title("Loaded Dice",time,DIE_STOP,"Rolling…",Art.Ivory)
	else:
		var detail:="%d coins"%(total*4)
		if doubles:detail="Total %d   ·   %d coins + Shockwave"%[total,total*4]
		h._wave_title("Doubles!" if doubles else "Total  %d"%total,time-DIE_STOP+0.08,hold+0.08,detail,Color("ff9374") if doubles else Art.Ivory)
	for i in 2:
		var side:=2*i-1
		var u:=clampf((time-i*0.08)/(DIE_STOP-0.08),0,1)
		var travel:=1.0-pow(1.0-u,2)
		var lift:=absf(sin(u*PI*3))*43*(1.0-u)
		var at:=center+Vector2(side*lerpf(255,148,travel),-lift)
		var angle:=side*TAU*1.5*(1.0-travel)
		var face:int=dice[i] if u>=1 else 1+(floori(time*22)+i*3)%6
		h.draw_set_transform(at.round(),angle,Vector2.ONE*shrink*(1.55+lift*0.01))
		h.draw_rect(Rect2(-14,-13,28,29),Art.Gold if doubles and time>=DIE_STOP else Art.Plum)
		Art.die(h,Vector2.ZERO,face)
		h.draw_set_transform(Vector2.ZERO)

func streak_overlay(h) -> void:
	if state in [DEATH,DONE,BUST]:return
	var at:=Vector2(roundf(h.size.x*0.9)-4,roundf(h.size.y*0.89)-13)
	var caption:="Hot Streak"
	if state==HOT:
		if time<shield_until:
			caption="×%d   +%d%% HP/s   %.1fs"%[hot_stack,hot_stack if healing_left>0 else 0,shield_until-time]
			if time-jackpot_at<1.18:
				var detail:="+4.11s   ·   +%d%% HP/s"%hot_stack if healing_left>0 else "+4.11s   ·   No healing left"
				h._wave_title("Jackpot ×%d"%hot_stack,time-jackpot_at,1.18,detail,Art.Ivory)
			else:h._wave_title("Hot Streak",time,1.38,"Invulnerable   ·   Dodge!",Art.Ivory)
		else:
			caption="Staggered"
			h._wave_title("Cash Out",time-shield_until,stagger,"Shield down   ·   Attack!",Color("86ffbc"))
	elif streak==MAX_STREAK:caption="Hot Streak ready!"
	elif streak_gain>0:caption+="   +%d"%streak_gain
	h.draw_string_outline(ThemeDB.fallback_font,at-Vector2(220,-5),caption,HORIZONTAL_ALIGNMENT_RIGHT,155,14,4,Art.Ink)
	h.draw_string(ThemeDB.fallback_font,at-Vector2(220,-5),caption,HORIZONTAL_ALIGNMENT_RIGHT,155,14,Art.Ivory)
	for i in MAX_STREAK:
		var pos:=at-Vector2(10+19*(MAX_STREAK-1-i),0)
		h.draw_circle(pos,9,Art.Ink)
		h.draw_circle(pos,7,Art.Gold,false,1)
		if i<streak or (state==HOT and time<shield_until):
			Art.coin(h,pos,clock*6 if streak==MAX_STREAK or state==HOT else 0,8)

func slot_banner(h) -> void:
	if time<ATTACK_ROLL:
		var detail:="Rolling attacks…"
		if time>=0.8:
			detail="%s  ·  %s  ·  %s"%[EFFECTS[reels[0]],EFFECTS[reels[1]],EFFECTS[reels[2]]]
		h._wave_title("Jackpot",time,ATTACK_ROLL,detail,Art.Ivory)
	elif time<SLOT_END:
		var row:=0 if time<ATTACK_ROLL+POWER_ROLL else 1
		var age:=time-ATTACK_ROLL-row*POWER_ROLL
		var value:float=rolls[row]
		var detail:="Rolling…"
		var color:=Art.Ivory
		if age>=DIGIT_STOP:
			var change:=roundi((value-1)*100)
			detail=str(value)+"×   "+("No change" if change==0 else "%+d%% damage"%change)
			if change!=0:color=Color("86ffbc") if (change>0)==(row==1) else Color("ff8378")
		h._wave_title("Magpie Damage" if row==0 else "Your Damage",age,POWER_ROLL,detail,color)
	elif time<SLOT_END+1.65:
		var title:="Triple Match" if triple() else "Pair Repeats" if repeat_symbol>=0 else "Payout"
		h._wave_title(title,time-SLOT_END,1.65,"Magpie %s×    You %s×"%[str(rolls[0]),str(rolls[1])],Art.Ivory)

func overlay(h) -> void:
	var center:=Vector2(h.size.x/2,0)
	if state in [OFFER,RESULT]:
		var panel:=Rect2(center+Vector2(-172,h.size.y*0.5-61),Vector2(344,122))
		h.draw_rect(panel.grow(4),Art.Ink)
		h.draw_rect(panel,Art.Plum)
		h.draw_rect(panel.grow(-4),Art.Gold,false,2)
		text(h,"Double or Nothing",panel.position.y+32,21)
		if state==OFFER:
			text(h,"Even odds  ·  Double or half damage for 9s",panel.position.y+62,14)
			text(h,KeyboardOnly.hint("[Y]  Take the bet       [N]  Pass","[A]  Take the bet       [B]  Pass"),panel.position.y+94,16)
		elif result=="No bet" or time>0.65:text(h,result,panel.position.y+80,18)
		else:Art.coin(h,Vector2(center.x,panel.position.y+82),time*19,15)
		return
	streak_overlay(h)
	var title:String=NAMES[state]
	if state==DICE:dice_banner(h)
	if state==HOT and time>=shield_until:title="Cash Out"
	if state in [TOSS,PANIC]:
		coin.banner(self,h)
		if state==TOSS and coin.index>0 and coin.count>1:title=Coin.LABELS[coin.mode]
	if state==REELS:
		slot_banner(h)
		if time<SLOT_END:
			title="Jackpot   ·   %d/3"%(1 if time<ATTACK_ROLL else 2 if time<ATTACK_ROLL+POWER_ROLL else 3)
			if time>=ATTACK_ROLL+POWER_ROLL:text(h,"Magpie ×"+str(rolls[0]),48,14)
	if slot_time>0 and (state!=REELS or time>=SLOT_END+1.65):text(h,"Magpie ×%s    /    You ×%s    ·    %ds"%[str(dealer_power),str(rolls[1]),ceili(slot_time)],46 if state in [DICE,HOT] else 64 if state in [TOSS,PANIC] else 84,14)
	if coin.bank>0 and state not in [DICE,HOT,REELS,DEATH,DONE]:
		if state in [TOSS,PANIC]:title+="   ·   +%d coins"%coin.bank
		else:text(h,"Compound Interest   +%d"%coin.bank,110,13)
	if state==REELS and remaining<3 and triple():title="JACKPOT   ·   Triple match   ·   ½ HP"
	if state==DICE and time>=DIE_STOP:title+="   ·   %d + %d = %d"%[dice[0],dice[1],dice[0]+dice[1]]
	if state==DICE and time>=DIE_STOP and dice[0]==dice[1]:title+="   ·   Doubles!"
	if state==REELS and repeat_symbol>=0:title+="   ·   Pair repeats"
	if state==STEAL:title+="   ·   "+result
	if state==REST:title=""
	if time<shield_until:title+="   ·   Shielded"
	if state!=HOT and stakes>=2 and not frozen() and wheel_delay<=3:title="Roulette" if title=="" else title+"   ·   Roulette"
	if title!="":text(h,title,28,15)
	if wager_time>0:text(h,result+"   %ds"%ceili(wager_time),46 if state in [TOSS,PANIC] else 64,13)

func text(h,msg:String,y:float,px:int) -> void:
	var pos:=Vector2(0,y)
	var font=ThemeDB.fallback_font
	h.draw_string_outline(font,pos,msg,HORIZONTAL_ALIGNMENT_CENTER,h.size.x,px,4,Art.Ink)
	h.draw_string(font,pos,msg,HORIZONTAL_ALIGNMENT_CENTER,h.size.x,px,Art.Ivory)
