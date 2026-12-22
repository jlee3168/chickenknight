extends Node2D

# This is a transient combat trial. The wave clock, profile and regular player
# controller stay asleep while the trial drives the same arena and actors.
const Arena:=preload("res://courtyard.tscn")
const G:=preload("res://floor_metric.gd")
const H:=preload("res://heirloom_catalog.gd")
const Guard:=preload("res://pilgrimage_guard.gd")
const Shrine:=Vector2(0,134)
const Arms:=preload("res://pilgrimage_arms.gd")
const Attacks:=preload("res://pilgrimage_attacks.gd")
var attack:=Attacks.new()
const Tumble:=preload("res://pilgrimage_roll.gd")
const Gear:=[
	{"weapon":"Thorn dagger","skill":"Quickstep cut","load":24,"poise":12,"shield":6,"distance":119,"roll":0.27,"recovery":0.11,"reach":59,"power":0.84,"tempo":1.18,
	"length":23,"parry":0.18,"bonus":12,"cost":13,"roll_cost":23},
	{"weapon":"Sword & buckler","skill":"Piercing thrust","load":53,"poise":30,"shield":18,"distance":96,"roll":0.32,"recovery":0.19,"reach":75,"power":1.0,"tempo":1.0,
	"length":32,"parry":0.23,"bonus":51,"cost":15,"roll_cost":26},
	{"weapon":"Ember greatsword","skill":"Cleaving advance","load":82,"poise":56,"shield":12,"distance":71,"roll":0.39,"recovery":0.31,"reach":91,"power":1.36,"tempo":0.81,
	"length":41,"parry":0.0,"bonus":18,"cost":17,"roll_cost":29},
	{"weapon":"Vesper spear","skill":"Vaulting lance","load":42,"poise":20,"shield":8,"distance":107,"roll":0.30,"recovery":0.15,"reach":108,"power":0.92,"tempo":1.06,
	"length":46,"parry":0.15,"bonus":40,"cost":14,"roll_cost":25},
	{"weapon":"Crescent axe","skill":"Reaping whirl","load":68,"poise":40,"shield":10,"distance":85,"roll":0.35,"recovery":0.23,"reach":78,"power":1.2,"tempo":0.90,
	"length":34,"parry":0.0,"bonus":13,"cost":16,"roll_cost":28}
]
enum State {FREE,LIGHT,CHARGE,HEAVY,SKILL,ROLL,PARRY,DRINK,STUN,CRITICAL}
const BUTTONS:={
	JOY_BUTTON_RIGHT_SHOULDER:KEY_U,JOY_BUTTON_LEFT_SHOULDER:KEY_F,
	JOY_BUTTON_X:KEY_Q,JOY_BUTTON_B:KEY_SPACE,JOY_BUTTON_Y:KEY_E,
	JOY_BUTTON_A:KEY_P,JOY_BUTTON_RIGHT_STICK:KEY_TAB,JOY_BUTTON_LEFT_STICK:KEY_SHIFT,
	JOY_BUTTON_START:KEY_ESCAPE,JOY_BUTTON_DPAD_LEFT:KEY_A,JOY_BUTTON_DPAD_RIGHT:KEY_D,
	JOY_BUTTON_DPAD_UP:KEY_W,JOY_BUTTON_DPAD_DOWN:KEY_S
}
var court
var p
var cam:Camera2D
var hud
var fx:=Node2D.new()
var rack_art:=Node2D.new()
var menu_stick_ready:=true
var gear_id:=1
var gear:Dictionary:
	get:return Gear[gear_id]
var heirlooms:Array[int]=[]
var choice:=0
var screen:="equip"
var pad:=false
var stick:=Vector2.ZERO
var switch_ready:=true
var triggers:=[false,false]
var sprint_toggle:=false
var sprinting:=false
var velocity:=Vector2.ZERO
const WALK_SPEED:=138.0
const SPRINT_SPEED:=214.0
var locked:Guard
var victim:Guard
var state:=State.FREE
var time:=0.0
var duration:=0.0
var wind:=0.0
var chain:=0
var chain_left:=0.0
var landed:=false
var charge:=0.0
var facing:=Vector2.UP
var aim:=Vector2.UP
var stamina:=100.0
var delay:=0.0
var strain:=0.0
var safe:=0.0
var pending:=0
var roll_input:=Vector2.ZERO
var buffer:=0.0
var held:=false
var notice:=""
var notice_left:=0.0
var hit_stop:=0.0
var critical_from:Vector2
var clock:=0.0
var cleared:=false
var spent:=false

func _ready():
	court=Arena.instantiate()
	p=court.get_node("Player")
	p.evolutions.transient=true
	add_child(court)
	cam=court.get_node("Camera2D")
	court.room=court.Room.WAVES
	court.stage=court.Room.BELFRY
	for node in court.find_children("*","",true,false):
		if node.process_mode==Node.PROCESS_MODE_ALWAYS:node.process_mode=Node.PROCESS_MODE_INHERIT
	for node in court.get_children():
		if node in [p,cam,court.get_node("Dungeon")]:continue
		if node is CanvasItem or node is CanvasLayer:node.hide()
	court.gallery.overlay.hide()
	court.waves.active=true
	court.waves.show()
	court.get_node("Dungeon").queue_redraw()
	court.get_node("Dagger").taken=true
	court.damage_ticks.show()
	court.damage_ticks.process_mode=Node.PROCESS_MODE_PAUSABLE
	p.choose_bird(p.Birds.CHICK)
	p.set_physics_process(true)
	p.show()
	for id in H.LIST.size():
		if H.available(p.evolutions,id):heirlooms.append(id)
	choice=maxi(0,heirlooms.find(p.relic.id))
	cam.process_mode=Node.PROCESS_MODE_PAUSABLE
	cam.zoom=Vector2.ONE*1.18
	court.add_child(rack_art)
	court.move_child(rack_art,p.get_index())
	rack_art.texture_filter=TEXTURE_FILTER_NEAREST
	rack_art.draw.connect(paint_rack)
	court.add_child(fx)
	fx.texture_filter=TEXTURE_FILTER_NEAREST
	fx.z_index=5
	fx.draw.connect(paint)
	var layer:=CanvasLayer.new()
	add_child(layer)
	hud=preload("res://pilgrimage_hud.gd").new()
	hud.trial=self
	layer.layer=20
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad=not Input.get_connected_joypads().is_empty()
	Input.joy_connection_changed.connect(_controller_changed)
	reset_trial()
	screen="equip"

func _controller_changed(_device:int,connected:bool):
	if connected:return
	menu_stick_ready=true
	stick=Vector2.ZERO
	triggers=[false,false]
	sprint_toggle=false
	held=false
	if pad and screen=="":screen="pause"

func reset_trial():
	locked=null
	victim=null
	for foe in court.waves.mobs:
		foe.hide()
		foe.queue_free()
	court.waves.mobs.clear()
	court.damage_ticks.clear()
	for entry in [[0,Vector2(0,25),1],[0,Vector2(-243,6),1],[2,Vector2(218,15),-1]]:
		var foe:=Guard.new()
		court.waves.add_child(foe)
		foe.deploy(self,entry[0],entry[1],entry[2])
		court.waves.mobs.append(foe)
	p.position=Shrine+Vector2.UP*19
	p.health=p.max_health
	p.max_shield=gear.shield
	p.shield=p.max_shield
	p.shield_delay=0
	p.potions=3
	p.damage=10
	p.critical=false
	p.relic.equip(heirlooms[choice])
	p.relic.souls=0
	p.relic.message_time=0
	p.orbit.reset()
	p.slash_left=0
	p.get_node("Slash").queue_redraw()
	p.get_node("Runner").rotation=0
	p.get_node("Runner").position=Vector2(0,-16)
	p.get_node("Shadow").scale=Vector2.ONE
	roll_input=Vector2.ZERO
	velocity=Vector2.ZERO
	sprinting=false
	p.perfect_ready=false
	p.combo=0
	p.move(Vector2.ZERO,0)
	p.rotation=0
	p.modulate=Color.WHITE
	stamina=100
	strain=0
	delay=0
	safe=0
	hit_stop=0
	chain_left=0
	chain=0
	charge=0
	pending=0
	held=false
	sprint_toggle=false
	spent=false
	cleared=false
	facing=Vector2.UP
	aim=facing
	enter(State.FREE,0)
	screen=""
	cam.position=p.position+Vector2.UP*42
	cam.force_update_scroll()
	rack_art.queue_redraw()
	fx.queue_redraw()
	say("Approach the first guard from behind",2.5)

func _input(event:InputEvent):
	var key:=0
	var down:=event.is_pressed()
	if event is InputEventJoypadMotion:
		if event.axis==JOY_AXIS_RIGHT_X:
			if absf(event.axis_value)<0.3:switch_ready=true
			if locked and switch_ready and screen=="" and absf(event.axis_value)>0.72:
				switch_ready=false
				var guards:Array=court.waves.mobs.filter(func(m):return m.hp>0 and not p.relic.allies.has(m) and G.distance(m.position,p.position)<=360)
				guards.sort_custom(func(a,b):return a.position.x<b.position.x)
				if not guards.is_empty():locked=guards[posmod(guards.find(locked)+signi(int(event.axis_value*10)),guards.size())]
			return
		if event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
			stick[event.axis]=event.axis_value
			if stick.length()>0.3:pad=true
			if stick.length()<0.32:menu_stick_ready=true
			if stick.length()>0.68 and menu_stick_ready:
				menu_stick_ready=false
				if screen=="equip":
					if absf(stick.x)>absf(stick.y):gear_id=posmod(gear_id+int(signf(stick.x)),Gear.size())
					else:choice=posmod(choice+int(signf(stick.y)),heirlooms.size())
			return
		if event.axis not in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:return
		var index:=int(event.axis==JOY_AXIS_TRIGGER_RIGHT)
		down=event.axis_value>(0.31 if triggers[index] else 0.55)
		if triggers[index]==down:return
		triggers[index]=down
		key=KEY_I if index else KEY_O
		pad=true
	elif event is InputEventJoypadButton:
		key=BUTTONS.get(event.button_index,0)
		if screen!="" and event.button_index==JOY_BUTTON_A:key=KEY_ENTER
		if screen!="" and event.button_index==JOY_BUTTON_Y:key=KEY_R
		pad=true
	elif event is InputEventKey:
		if event.echo:return
		key=event.physical_keycode if event.physical_keycode else event.keycode
		pad=false
	else:return
	if not key:return
	get_viewport().set_input_as_handled()
	if key==KEY_I:held=down
	if not down:return
	if screen!="":
		if key==KEY_ESCAPE or (pad and key==KEY_SPACE):
			if screen=="pause" and key==KEY_SPACE:screen=""
			else:get_tree().change_scene_to_packed.call_deferred(Arena)
		elif screen=="equip":
			if key in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:gear_id=posmod(gear_id+(1 if key in [KEY_D,KEY_RIGHT] else -1),Gear.size())
			if key in [KEY_W,KEY_S,KEY_UP,KEY_DOWN]:choice=posmod(choice+(1 if key in [KEY_S,KEY_DOWN] else -1),heirlooms.size())
			if key in [KEY_E,KEY_ENTER,KEY_KP_ENTER]:reset_trial()
		elif key in [KEY_E,KEY_ENTER,KEY_KP_ENTER]:
			if screen=="pause":screen=""
			else:screen="equip"
		elif key==KEY_R or (pad and key==KEY_Y):screen="equip"
		return
	match key:
		KEY_ESCAPE:
			screen="pause"
			pending=0
			sprint_toggle=false
		KEY_TAB:locked=null if locked else nearest(360)
		KEY_SHIFT:
			if pad:sprint_toggle=not sprint_toggle
		KEY_E:
			if state!=State.FREE:return
			var rack:=near_weapon()
			if rack>=0:
				equip_weapon(rack)
			elif near_shrine() or cleared:screen="equip"
		KEY_U,KEY_I,KEY_O,KEY_P,KEY_F,KEY_Q,KEY_SPACE:
			pending=key
			if key==KEY_SPACE:roll_input=move_input().normalized()
			buffer=0.22 if key==KEY_SPACE else 0.17

func move_input()->Vector2:
	var strength:=stick.length()
	if strength>0.18:
		var amount:=clampf((strength-0.18)/0.76,0,1)
		return stick.normalized()*lerpf(0.17,1.0,amount)
	return p.movement_input().normalized()

func stride(input:Vector2,speed:float,dt:float)->Vector2:
	var target:=input*speed
	# Brake more sharply than we accelerate. Drop momentum on a hard reversal.
	if velocity.dot(target)<0:velocity=Vector2.ZERO
	velocity=velocity.move_toward(target,dt*(3500 if input==Vector2.ZERO else 2400))
	return velocity*dt

func stand(i:int)->Vector2:
	return Shrine+Vector2((i-2)*56,63)

func near_weapon()->int:
	for i in Gear.size():
		if G.distance(p.position,stand(i))<27:return i
	return -1

func equip_weapon(id:int):
	if gear_id==id:return
	gear_id=id
	chain_left=0
	chain=0
	strain=minf(strain,gear.poise)
	p.max_shield=gear.shield
	p.shield=minf(p.shield,p.max_shield)
	pending=0
	say(gear.weapon+" equipped")

func near_shrine()->bool:return G.distance(p.position,Shrine)<68

func nearest(radius:float):
	var best=null
	for foe in court.waves.mobs:
		if foe.hp<=0 or p.relic.allies.has(foe):continue
		var d:=G.distance(foe.position,p.position)
		if d<radius:
			radius=d
			best=foe
	return best

func critical_target():
	var foe=locked if locked else nearest(52)
	if not foe or G.distance(p.position,foe.position)>52:return null
	var to:Vector2=((foe.position-p.position)/G.SCALE).normalized()
	if facing.dot(to)<0.45:return null
	if foe.opening>0 or (not foe.aware and to.x*foe.facing>0.65):return foe
	return null

func enter(next:int,length:float,startup:=0.0):
	state=next
	time=0
	duration=length
	wind=startup
	landed=false

func say(msg:String,seconds:=0.85):
	notice=msg
	notice_left=seconds

func pay(cost:float)->bool:
	if stamina<cost:
		say("Exhausted",0.45)
		return false
	stamina-=cost
	delay=0.55
	return true

func strike(next:int,index:int):
	attack.select(gear_id,index)
	var length:float=attack.move[Attacks.END]
	if next==State.HEAVY:length+=charge*0.10
	enter(next,length,attack.move[Attacks.CONTACT])

func act(key:int,dir:Vector2):
	aim=facing
	if key!=KEY_U:chain_left=0
	match key:
		KEY_SPACE:
			if p.relic.on(H.BONE) and p.relic.wish==3:return
			if not pay(gear.roll_cost):return
			aim=roll_input if roll_input!=Vector2.ZERO else (dir if dir!=Vector2.ZERO else facing)
			roll_input=Vector2.ZERO
			enter(State.ROLL,gear.roll+gear.recovery)
		KEY_U:
			if not pay(gear.cost):return
			victim=critical_target()
			if victim:
				say("Riposte" if victim.opening>0 else "Backstab")
				victim.pinned=true
				critical_from=p.position
				attack.select(gear_id,Attacks.FINISHERS[gear_id])
				enter(State.CRITICAL,0.78,0.32)
				return
			chain=(chain+1)%3 if chain_left>0 else 0
			strike(State.LIGHT,chain)
			chain_left=duration/gear.tempo+0.36
		KEY_I:
			if pay(30):
				charge=0
				attack.select(gear_id,Attacks.HEAVY)
				enter(State.CHARGE,1.1)
		KEY_O:
			if pay(25):strike(State.SKILL,Attacks.SKILL)
		KEY_F:
			if gear.parry<=0:say(gear.weapon+" cannot parry")
			elif pay(16):enter(State.PARRY,0.56)
		KEY_Q:
			if p.potions>0 and p.health<p.max_health:enter(State.DRINK,0.94,0.58)
		KEY_P:
			if p.relic.cooldown<=0:
				p.relic.intent=true
				enter(State.FREE,0)

func incoming(foe):
	if p.health<=0 or safe>0 or state==State.CRITICAL or (state==State.ROLL and time>=0.025 and time<gear.roll*0.78):return
	var to:Vector2=((foe.position-p.position)/G.SCALE).normalized()
	if state==State.PARRY and time>=0.035 and time<=gear.parry and aim.dot(to)>0.15:
		foe.break_guard()
		hit_stop=0.09
		enter(State.FREE,0)
		say("Parried  ·  Close in for a riposte")
		return
	if p.relic.block():return
	p.absorb_damage(foe.attack_damage*p.relic.incoming(foe))
	p.shield_delay=3.0
	safe=0.38
	strain+=36 if foe.kind==2 else 20
	if strain>=gear.poise:
		strain=0
		enter(State.STUN,0.34)
		pending=0
		chain_left=0
		p.position=court.constrain(p.position-to*G.SCALE*13)
	if p.health<=0:
		p.get_node("Standing").show()
		p.get_node("Runner").hide()
		p.get_node("Shadow").scale=Vector2.ONE
		screen="dead"
		p.rotation=PI/2
		p.position.y-=12

func check_clear():
	for foe in court.waves.mobs:
		if foe.hp>0:return
	cleared=true
	locked=null
	say("Court cleared",2)

func reach()->float:
	if state==State.SKILL:return gear.reach+gear.bonus
	if state==State.HEAVY:return gear.reach+charge*21
	return gear.reach+(9 if chain==2 else 0)

func arc_width()->float:
	var width:=absf(attack.move[Attacks.ANGLE])
	return width+charge*0.14 if state==State.HEAVY else width

func impact():
	landed=true
	if state==State.DRINK:
		p.heal()
		return
	p.relic.begin_attack()
	if state==State.CRITICAL:
		p.critical=true
		victim.pinned=false
		victim.opening=0
		victim.posture=0
		victim.enter(victim.Mode.REST)
		victim.trial_hit(p.damage*5*gear.power*p.relic.multiplier(victim),0)
		p.critical=false
		hit_stop=0.115
		return
	var power:float=[1.0,1.1,1.55][chain]
	var force:float=[11,13,18][chain]
	if state==State.HEAVY:
		power=1.8+charge*1.65
		force=24+charge*28
	elif state==State.SKILL:
		power=1.85
		force=26
	p.critical=(p.relic.on(H.GLOVE) and state==State.HEAVY and charge>=1) or (p.relic.on(H.BONE) and p.relic.wish==1)
	var amount:float=p.damage*power*gear.power*(2 if p.critical else 1)
	var arc:=PackedVector2Array([p.position])
	for i in 29:arc.append(p.position+aim.rotated(arc_width()*(i/14.0-1))*G.SCALE*reach())
	for foe in court.waves.mobs:
		if foe.hp<=0 or p.relic.allies.has(foe):continue
		var offset:Vector2=(foe.position-p.position)/G.SCALE
		var radius:float=foe.RADII[foe.kind]
		if offset.length()>reach()+radius:continue
		var margin:=asin(minf(1,radius/maxf(radius,offset.length())))
		if absf(aim.angle_to(offset))>arc_width()+margin:continue
		hit_stop=attack.contact(foe.position+Vector2.UP*16)
		foe.trial_hit(amount*p.relic.multiplier(foe),force*gear.power)
	p.relic.on_attack(arc,amount)
	p.critical=false

# Sweep a lunging strike against each guard's footprint before moving.
# A fast step can otherwise cross the center and push us behind the target.
func attack_step(distance:float)->Vector2:
	if distance<=0:return Vector2.ZERO
	for foe in court.waves.mobs:
		if foe.hp<=0 or p.relic.allies.has(foe):continue
		var gap:Vector2=(foe.position-p.position)/G.SCALE
		var ahead:=gap.dot(aim)
		if ahead<=0:continue
		var radius:float=foe.RADII[foe.kind]+7
		var side:=absf(gap.cross(aim))
		if side>=radius:continue
		distance=minf(distance,maxf(0,ahead-sqrt(radius*radius-side*side)))
	return aim*distance

func _physics_process(dt:float):
	hud.queue_redraw()
	if screen!="":return
	if hit_stop>0:
		hit_stop-=dt
		return
	clock+=dt
	notice_left-=dt
	delay-=dt
	safe-=dt
	chain_left-=dt
	strain=maxf(0,strain-dt*6)
	p.shield_delay=maxf(0,p.shield_delay-dt)
	if p.shield_delay==0:p.shield=minf(p.max_shield,p.shield+p.max_shield*dt*0.35)
	var movement:=move_input()
	var dir:=movement.normalized()
	if locked and (locked.hp<=0 or G.distance(p.position,locked.position)>445 or p.relic.allies.has(locked)):locked=null
	if state in [State.FREE,State.CHARGE]:
		if locked:facing=((locked.position-p.position)/G.SCALE).normalized()
		elif dir!=Vector2.ZERO:facing=dir
		if state==State.CHARGE:aim=facing
	if pending and state==State.FREE and not p.relic.grounded() and not p.relic.on(H.WING):
		act(pending,dir)
		pending=0
	buffer-=dt
	if buffer<=0:
		pending=0
		roll_input=Vector2.ZERO
	var casting:bool=p.relic.intent
	p.relic._physics_process(dt)
	p.orbit.advance(dt)
	if casting and p.relic.message_time>0:say(p.relic.notice)
	if p.slash_left>0:
		p.slash_left=maxf(0,p.slash_left-dt)
		p.get_node("Slash").queue_redraw()
	if dir==Vector2.ZERO and sprinting:sprint_toggle=false
	if stamina>=20:spent=false
	sprinting=state==State.FREE and movement.length()>0.55 and (sprint_toggle or Input.is_physical_key_pressed(KEY_SHIFT)) and not spent and not p.relic.grounded()
	if sprinting:
		stamina=maxf(0,stamina-19*dt)
		delay=0.4
		if stamina==0:
			sprint_toggle=false
			spent=true
	if delay<=0 and state in [State.FREE,State.DRINK]:stamina=minf(100,stamina+32*dt)
	var tempo:float=gear.tempo*(1.5 if p.relic.on(H.WRAPS) else 1) if state in [State.LIGHT,State.HEAVY,State.SKILL] else 1.0
	var prev:=time
	time+=dt*tempo
	var motion:=Vector2.ZERO
	if state not in [State.FREE,State.CHARGE] or p.relic.grounded():velocity=Vector2.ZERO
	match state:
		State.FREE:
			if not p.relic.grounded():motion=stride(movement,SPRINT_SPEED if sprinting else WALK_SPEED,dt)
		State.ROLL:
			var roll:float=gear.roll
			motion=aim*gear.distance*(Tumble.travel(time/roll)-Tumble.travel(prev/roll))
		State.CHARGE:
			charge=minf(1,time/duration)
			motion=stride(movement,48.0,dt)
			if not held or charge>=1:strike(State.HEAVY,Attacks.HEAVY)
		State.LIGHT,State.HEAVY,State.SKILL:
			motion=attack_step(attack.step_at(time)-attack.step_at(prev))
		State.CRITICAL:
			p.position=critical_from.lerp(victim.position-aim*G.SCALE*12,smoothstep(0,wind,time)*(1-smoothstep(0.43,0.74,time)))
	p.position=court.constrain(p.position+motion*G.SCALE)
	if state not in [State.ROLL,State.CRITICAL]:
		for foe in court.waves.mobs:
			if foe.hp<=0:continue
			var gap:Vector2=(p.position-foe.position)/G.SCALE
			if gap.length()<foe.RADII[foe.kind]+7:
				p.position=court.constrain(foe.position+(gap.normalized() if gap.length()>0 else -facing)*G.SCALE*(foe.RADII[foe.kind]+7))
	if not landed and time>=wind and state in [State.LIGHT,State.HEAVY,State.SKILL,State.DRINK,State.CRITICAL]:impact()
	if state!=State.FREE and time>=duration:
		if state==State.CRITICAL:victim=null
		enter(State.FREE,0)
	animate(dir,motion,dt)
	for foe in court.waves.mobs:
		foe.tick(dt*p.relic.slow())
		if p.health<=0:break
	var center:Vector2=p.position+Vector2.UP*38
	if locked:center+=((locked.position-p.position)*0.33).limit_length(103)
	cam.position=cam.position.lerp(center,1-exp(-dt*14))
	rack_art.queue_redraw()
	fx.queue_redraw()

func animate(dir:Vector2,motion:Vector2,dt:float):
	var look:=facing if state==State.FREE else aim
	p._face(look)
	var idle=p.get_node("Standing")
	var run=p.get_node("Runner")
	run.visible=motion!=Vector2.ZERO or attack.active(self)
	idle.visible=not run.visible
	idle.flip_h=not p.facing_right and absi(p.chick_tilt)!=2
	var cadence:=clampf(velocity.length()/12.0,5,18)
	if run.visible:p.run_frame=fmod(p.run_frame+dt*cadence,p.FRAMES_PER_DIRECTION)
	run.frame=(p.FRAMES_PER_DIRECTION if p.facing_right else 0)+(int(p.run_frame) if dir!=Vector2.ZERO else (2 if landed else 0))
	p.modulate=Color("ff8888") if safe>0.22 else Color.WHITE
	p.rotation=0
	var rolling:bool=state==State.ROLL and time<gear.roll
	p.get_node("Shadow").scale=Vector2.ONE
	if rolling:
		run.hide()
		idle.hide()
		p.get_node("Shadow").scale=Vector2.ONE*(1-0.32*sin(PI*time/gear.roll))
	elif not p.relic.on(H.WING):
		run.rotation=0
		run.position=Vector2(0,-16)
		if attack.active(self):attack.pose(self,run)

func paint_rack():
	var near:=near_weapon()
	for i in Gear.size():
		var at:=stand(i)
		var glow:Color=Arms.TINT[i]
		var selected:=near==i or gear_id==i
		rack_art.draw_set_transform(at,0,G.SCALE)
		rack_art.draw_circle(Vector2.ZERO,22,Color("100e1caa"))
		rack_art.draw_circle(Vector2.ZERO,20,Color(glow,0.85 if selected else 0.32),false,2)
		rack_art.draw_set_transform(at)
		rack_art.draw_rect(Rect2(-14,-6,28,7),Color("171323"))
		rack_art.draw_rect(Rect2(-12,-6,24,2),glow if selected else Color("89725a"))
		var center:=at+Vector2(0,-23+2*sin(clock*2+i)-(16 if near==i else 0))
		for radius in [21,15,10]:rack_art.draw_circle(center-at,radius,Color(glow,0.10 if selected else 0.04))
		if gear_id==i:rack_art.draw_colored_polygon([Vector2(0,2),Vector2(4,6),Vector2(0,10),Vector2(-4,6)],Color("ffdd86"))
		Arms.display(rack_art,i,center,42)

func paint():
	var c:=fx
	c.draw_set_transform(Shrine,0,G.SCALE)
	for r in [28,23,12]:
		c.draw_circle(Vector2.ZERO,r,Color("d3aa5b"),false,2)
	for j in 8:
		var v:=Vector2.from_angle(j*PI/4)
		c.draw_line(v*23,v*32,Color("ffdf95"),3)
	c.draw_set_transform(Shrine)
	for j in 12:
		var u:=fmod(clock*0.72+j*0.618,1.0)
		c.draw_rect(Rect2(sin(j*2.4)*18,-u*32,2,3),Color(1,0.84,0.45,1-u))
	if p.health<=0:return
	if state==State.ROLL and time<gear.roll:
		Tumble.draw(c,p.position,aim,time/gear.roll,gear.distance)
		return
	if p.slash_left>0:return
	var pos:Vector2=p.position+Vector2.UP*12
	var gold:=Color("ffdd86")
	if attack.active(self):
		attack.draw(c,self,pos)
		if state==State.CRITICAL and landed:
			c.draw_set_transform(victim.position+Vector2.UP*17)
			var slash:=Vector2(34,-26)*Vector2(signf(aim.x) if aim.x!=0 else 1,1)
			var fade:=1-smoothstep(wind,wind+0.30,time)
			c.draw_line(-slash,slash,Color(Arms.TINT[gear_id],fade),5)
			c.draw_line(-slash,slash,Color(1,1,0.93,fade),2)
			for j in 8:
				var ray:=Vector2.from_angle(j*TAU/8)
				c.draw_line(ray*9,ray*(17+38*(1-fade)),Color(1,0.76,0.26,fade),2)
		return
	if gear_id==1:
		var shield:Vector2=(pos+(aim*G.SCALE*16 if state==State.PARRY else Vector2(-6 if facing.x>=0 else 6,2))).round()
		c.draw_texture(Arms.sprite(5),shield-Vector2(7,7))
	var angle:float=facing.angle()+Attacks.REST[gear_id]*(-1 if facing.x<0 else 1)
	var length:float=gear.length
	if state==State.PARRY:
		c.draw_set_transform(pos,0,G.SCALE)
		c.draw_arc(Vector2.ZERO,27,aim.angle()-1.2,aim.angle()+1.2,20,gold if time<gear.parry else Color("746452"),4)
	elif state==State.DRINK:
		c.draw_set_transform(pos)
		c.draw_circle(Vector2(9,-9),5,Color("ff6840"))
		if landed:c.draw_circle(Vector2.ZERO,21,gold,false,2)
		return
	var ray:=Vector2.from_angle(angle)*G.SCALE
	Arms.wield(c,gear_id,pos+ray*10,ray.angle(),length*lerpf(0.72,1.0,ray.length()))
