extends Node2D

const FLOOR := Transform2D(Vector2(48, 24), Vector2(-48, 24), Vector2.ZERO)
const Heirlooms:=preload("res://heirloom_catalog.gd")
const BOSS_HP := 800
var descent:=preload("res://descent.gd").new()
var gauntlet:=false
var god_gauntlet:=false
var olympus:Node2D
var garden:Node2D
const GOD_STAGES:=["Mount Olympus","Red Falcon Veyra","Aurelius","Hanging Garden"]
var fight_names:Array:
	get:return GOD_STAGES if god_gauntlet else run_names
var run_names:Array=STAGES.duplicate()
var boss_order:Array[int]=[0,1,2,3,4,5]

# Wave progression uses room IDs. Gauntlet and Descent retain their original routes.
const WAVE_ROUTE:=[Room.LOBBY,Room.BELFRY,Room.MAGPIE,Room.AVIAN,Room.ROOST,Room.ARENA]
func plan_bosses() -> void:
	boss_order.assign([0,1,2,3,4,5] if gauntlet or descent.enabled else WAVE_ROUTE)
	for i in boss_order.size():run_names[i]=STAGES[boss_order[i]]
	$HUD/Bars/Rooms.get_popup().clear()

func boss_room()->int:
	return boss_order[stage] if wave_stage else stage

func stage_hp()->int:
	return 1000+300*(stage-1) if wave_stage else BOSS_HP*2

func boss_damage()->float:
	# The standard gauntlet has no inventory defense or boon shields.
	if gauntlet and not god_gauntlet:return BOSS_DAMAGE_SCALE*0.85
	return BOSS_DAMAGE_SCALE*(0.7+0.15*(stage-1)) if wave_stage else BOSS_DAMAGE_SCALE

var wave_stage:=false
var boss_hp:int:
	get:
		var mage:=not god_gauntlet and boss_room()==Room.BELFRY
		if gauntlet:return 200 if mage else 100
		if not wave_stage:return BOSS_HP*2 if mage else BOSS_HP
		return roundi(stage_hp()*1.4) if mage else stage_hp()
var boss_rate:float:
	get:return 0.8 if gauntlet else 1.0
var boss_scale:float:
	get:return 0.85 if gauntlet else 1.0
const BOSS_DAMAGE_SCALE := 2.0
const ARENA_SCALE := 8
const HALF_SIZE := 5 * ARENA_SCALE
const ARENA_LIMIT := 4.5 * ARENA_SCALE
# The floor perimeter is half a tile outside the walkable diamond.
var arena_limit:float:
	get:return HALF_SIZE-0.5 if wave_stage else ARENA_LIMIT
const PoseClock := preload("res://pose_clock.gd")
const CASTLE_GATE := 0
const START := Vector2(0,88)
const HUB_SIZE := 6
var crossing := -1.0
var gate_entry := Vector2.ZERO
# Run stages share their index with the corresponding boss room.
enum Room { LOBBY, BELFRY, MAGPIE, ROOST, AVIAN, ARENA, PEREGRINE, ENTRANCE, WAVES, VEYRA, AURELIUS, GARDEN }
const GOD_ROOMS:=[Room.LOBBY,Room.VEYRA,Room.AURELIUS,Room.GARDEN]
const STAGES := ["Star Vault", "Crow Mage", "Gilded Magpie", "Crow Assassin", "Avian Knight", "Sir Owlknight"]
const DEV_BOSS_OFFSET:=100
const FOE_KEYS := ["", "mage", "magpie", "assassin", "avian", "owl"]
const LAND := 2.65
const INTRO_END := 9.5
const AXE_FREE := 94.0/12.0
const WING_BEAT := AXE_FREE+0.25
const AvianDeath:=preload("res://avian_death.gd")
const PRACTICE := {Room.PEREGRINE:"Peregrine"}
var damage_ticks:=preload("res://damage_ticks.gd").new()
var house:=preload("res://gold_house.gd").new()
var patrons:=preload("res://patrons.gd").new()
var gallery:=preload("res://heirloom_gallery.gd").new()
var heat:=preload("res://run_heat.gd").new()
var keepsakes:=preload("res://boss_keepsakes.gd").new()
var waves := preload("res://waves.gd").new()
var room := Room.LOBBY
var stage := 0
var cleared := false
var intro_time := 0.0
var impact_frame := false
var flame_tick := 0


func _ready() -> void:
	add_child(descent)
	move_child(descent,$Dungeon.get_index()+1)
	add_child(heat)
	add_child(keepsakes)
	move_child(keepsakes,$Dungeon.get_index()+1)
	add_child(gallery)
	add_child(patrons)
	add_child(damage_ticks)
	house.name="House"
	house.hide()
	add_child(house)
	move_child(house,$Route.get_index())
	add_child(waves)
	waves.reset()
	var corners := PackedVector2Array()
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		corners.append(FLOOR * (corner*HALF_SIZE))
	$Warning.polygon = corners
	$Life.add_child(preload("res://dev_keys.gd").new())
	$Life/Nest.show_title()


func lose_life() -> void:
	$Life/Nest.lose_life()


func in_branch() -> bool:
	return room in [Room.GARDEN,Room.AURELIUS,Room.VEYRA,Room.ROOST,Room.BELFRY,Room.AVIAN,Room.MAGPIE] or room in PRACTICE


func guard_active() -> bool:
	return $Guard.visible and $Dagger.taken


func dev_start_room(index: int) -> void:
	# The extra shortcuts enter the normal fight without a five-minute wait.
	var direct:=index>=DEV_BOSS_OFFSET
	if direct:
		index-=DEV_BOSS_OFFSET
		if index<=0 or index>=STAGES.size():return
	if not $Owl.dev_mode or impact_frame or $Impact.pending or index<0 or (index>=STAGES.size() and index not in PRACTICE):return
	if gauntlet:
		if index==Room.LOBBY or (god_gauntlet and index>=GOD_ROOMS.size()):return
		$Player.combo=0
	start_stage(index,true,false,direct)
	if direct or gauntlet or index in PRACTICE:_skip_boss_intro()


func jump_to_boss(id:int) -> void:
	# The picker uses stable room IDs. Resolve the wave stage only at entry.
	var target:=id
	if god_gauntlet:
		target=GOD_ROOMS.find(id)
		if target<=0:return
	elif id not in PRACTICE:
		if id<=Room.LOBBY or id>Room.ARENA:return
		if not gauntlet and not descent.enabled:target=boss_order.find(id)
		if target<=0:return
	$Player.clear_combat_input()
	if gauntlet:$Player.combo=0
	start_stage(target,true,false,true)
	_skip_boss_intro()


func _skip_boss_intro() -> void:
	if $Route.intro:
		$Route.intro.skip($Route)
		$Route.intro=null
		$Route.queue_redraw()
	if room==Room.ENTRANCE:
		$Owl.show()
		$Owl.lift=0
		_finish_entrance()
	_process(0)
	$Camera2D.force_update_scroll()


func start_stage(index: int, dev: bool, advance := false, retry_boss := false, start_time:=0.0) -> void:
	if dev:heat.eligible=false
	var keep_flasks:=descent.visible and stage==index
	var flasks:int=$Player.potions
	descent.hide()
	damage_ticks.clear()
	keepsakes.reset()
	waves.reset()
	var hp: float = $Player.health
	if $Owl.testing():
		$Owl.resume_fight()
	$Route.reset()
	$Guard.reset()
	$Dagger.reset()
	crossing = -1
	$Priest.reset()
	$Life/GateFade.hide()
	stage = index
	wave_stage = not gauntlet and not descent.enabled and index>0 and index<STAGES.size()
	patrons.clear_stage()
	patrons.channel(patrons.voice)
	gallery.queue_redraw()
	room = index
	cleared = false
	intro_time = 0
	$Dagger.taken = true
	$Dagger.hide()
	$Wasteland.hide()
	var in_garden:bool=god_gauntlet and GOD_ROOMS[stage]==Room.GARDEN
	if in_garden and not garden:
		garden=load("res://hanging_garden.gd").new()
		add_child(garden)
		move_child(garden,0)
	if garden:garden.visible=in_garden
	var on_olympus:bool=god_gauntlet and not in_garden
	if on_olympus and not olympus:
		olympus=load("res://olympus.tscn").instantiate()
		add_child(olympus)
		move_child(olympus,0)
	if olympus:olympus.visible=on_olympus
	$Dungeon.visible=not god_gauntlet
	$Guard.hide()
	$Owl._stage_test()
	$Owl.scale=Vector2.ONE*boss_scale
	$Owl.health = boss_hp
	$Owl.position = $Owl.spawn
	$Owl.hide()
	$Owl.modulate = Color.WHITE
	$Owl.dev_mode = dev
	$Owl/Hitbox.hide()
	$Owl.set_physics_process(false)
	$Owl.set_process_unhandled_key_input(true)
	$Player/Hitbox.visible = dev
	$Player.show()
	$Player/Shadow.show()
	$Player.reset_passives()
	if not gauntlet:$Player.combo=0
	$Player.orbit.reset()
	$Player.z_index = 0
	$Player.position = START
	$Player.move(Vector2.ZERO,0)
	$Player.set_physics_process(true)
	if advance:
		$Player.health = $Player.max_health if gauntlet else hp
		$Player.potions = flasks if keep_flasks else $Player.MAX_FLASKS
	if gauntlet:
		$Player.potions=$Player.MAX_FLASKS
		$Player.stun_left=0
		$Player.push_left=0
		$Player.push_cooldown=0
	$HUD/Bars/Rewards.hide()
	$HUD.show()
	if room==Room.LOBBY:
		# Use the same peaceful priest interaction as a cleared stage.
		cleared=true
		if gauntlet:house.hide()
		else:house.place(false)
		$Priest.appear()
		$Priest.advance(3.1)
	else:
		if gauntlet or retry_boss or index in PRACTICE:
			begin_boss()
		elif start_time>=300:
			summon_boss_priest()
		else:
			room=Room.WAVES
			$Player.position=Vector2(0,94)
			$Route.arrive(false)
			if descent.enabled:descent.enter(index)
			else:waves.begin(start_time)
	$Dungeon.queue_redraw()
	$HUD/Bars.queue_redraw()
	queue_redraw()


func summon_boss_priest() -> void:
	room=Room.WAVES
	$Priest.appear(true)


func begin_boss() -> void:
	descent.hide()
	patrons.clear_stage()
	house.place(true)
	$Player.reset_passives()
	$Player.orbit.reset()
	$Priest.reset()
	$Life/GateFade.hide()
	$Owl.set_process_unhandled_key_input(true)
	$Player/Hitbox.visible=$Owl.dev_mode
	room=GOD_ROOMS[stage] if god_gauntlet else boss_room()
	if not god_gauntlet and room not in PRACTICE:
		$Player.evolutions.discover("foes",FOE_KEYS[boss_room()])
	$Player._ground()
	$Player.slash_left=0
	$Player/Slash.queue_redraw()
	$Player.z_index=0
	$Player.modulate=Color.WHITE
	$Player.move(Vector2.ZERO,0)
	if in_branch():
		$Route.enter(room==Room.ROOST,room==Room.PEREGRINE)
	else:
		$Player.position=Vector2(0,150)
		room=Room.ENTRANCE
		$Route.arrive(false)
		$Owl.set_process_unhandled_key_input(false)
		$Player/Hitbox.hide()
	$Dungeon.queue_redraw()
	$HUD/Bars.queue_redraw()
	queue_redraw()


func constrain(point: Vector2) -> Vector2:
	if descent.visible:return descent.bound(point)
	var limit:=HUB_SIZE-0.5 if room==Room.LOBBY else arena_limit
	return FLOOR * (FLOOR.affine_inverse()*point).clampf(-limit,limit)


func summon_priest() -> void:
	crossing = 0
	gate_entry = $Player.position
	$Player.set_physics_process(false)
	$Player._ground()
	$Player.slash_left = 0
	$Player/Slash.queue_redraw()
	$Player/Hitbox.hide()
	$Owl.set_process_unhandled_key_input(false)
	$HUD.hide()
	$Priest.begin(gate_entry)
	$Player.facing_right = $Priest.position.x>gate_entry.x
	$Player.move(Vector2.ZERO,0)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_E or event.physical_keycode==KEY_E:
			if keepsakes.boss:
				keepsakes.requested=true
				get_viewport().set_input_as_handled()
				return
			if descent.interact():
				get_viewport().set_input_as_handled()
				return
			if $Dagger.in_reach() and $Player.stun_left<=0:
				$Dagger.pull()
			elif not (patrons.interact() or house.interact() or waves.interact() or $Priest.interact()):
				return
			get_viewport().set_input_as_handled()


func _finish_boss_rewards() -> void:
	if gauntlet:
		if stage==fight_names.size()-1:
			$Life/Nest.win()
		else:
			start_stage(stage+1,$Owl.dev_mode,true)
	elif descent.enabled:
		if stage==STAGES.size()-1:$Life/Nest.win()
		else:$Priest.appear()
	else:
		$Route.queue_rare()


func _physics_process(delta: float) -> void:
	if keepsakes.boss:
		if keepsakes.advance(delta):_finish_boss_rewards()
		return
	if $Priest.escort:
		$Priest.advance($Priest.clock+delta)
		if $Priest.clock>=$Priest.END:
			$Player.potions=$Player.MAX_FLASKS
			begin_boss()
		return
	if cleared:
		$Priest.advance($Priest.clock+delta)
		if $Priest.departing and $Priest.clock>=$Priest.END:
			start_stage(stage+1,$Owl.dev_mode,true)
		return
	if $Route.intro:
		return
	if waves.active:
		waves.advance(delta)
		if descent.visible and not get_tree().paused:descent.advance(delta)
		return
	if room != Room.ENTRANCE:
		if cleared or $Player.health<=0 or $Route.intro or $Guard.cinematic or impact_frame or $Impact.pending:
			return
		# A practice win stays in the room for a rematch, outside the run order.
		if room in PRACTICE:return
		if guard_active() and $Guard.health>0:
			return
		if in_branch() and $Route/Crow.encounter_active():
			return
		if room==Room.ARENA and $Owl.health>0:
			return
		cleared = true
		heat.defeated()
		if not god_gauntlet and stage>0 and stage<FOE_KEYS.size() and $Player.records.active and not $Owl.testing():
			Heirlooms.award($Player.evolutions,Heirlooms.CLEARS[FOE_KEYS[boss_room()]])
			# Use the actual defeated room, since stages and room IDs differ.
			if (wave_stage or gauntlet) and not descent.enabled and room in [Room.BELFRY,Room.MAGPIE,Room.ROOST,Room.AVIAN,Room.ARENA]:
				keepsakes.drop(room,$Owl.position if room==Room.ARENA else $Route/Crow.position)
				return
		_finish_boss_rewards()
		return
	$Owl.show()
	$HUD.hide()
	$Player.set_physics_process(false)
	var last := PoseClock.frame(intro_time)
	intro_time += delta
	if last != PoseClock.frame(intro_time):
		$Owl.queue_redraw()
		queue_redraw()
	if intro_time >= INTRO_END:
		_finish_entrance()


func _finish_entrance() -> void:
	intro_time = INTRO_END
	$Owl/Hitbox.visible = $Owl.dev_mode
	$Player/Hitbox.visible = $Owl.dev_mode
	room = Room.ARENA
	$Owl.angle = -0.62
	$Owl.side = 1
	$Owl.debris_age = $Owl.DEBRIS_TIME
	$Owl.set_physics_process(true)
	$Owl.set_process_unhandled_key_input(true)
	$Owl.queue_redraw()
	$Player.set_physics_process(true)
	$HUD.show()
	queue_redraw()


# Keep the fighter and opponent framed at normal range, following the
# player at the far ends instead of shrinking the whole dungeon to fit.
func _fight_camera(enemy: Vector2) -> Vector2:
	var gap: Vector2 = enemy - $Player.position
	var span := get_viewport_rect().size
	var zoom := clampf(minf(span.x/(absf(gap.x)+180),span.y/(absf(gap.y)+282)),0.60,1.0)
	$Camera2D.zoom = Vector2.ONE*zoom
	var reach := span*0.5/zoom-Vector2(88,141)
	return $Player.position+(gap*0.5).clamp(-reach,reach)+Vector2(0,-36)


func _process(_delta: float) -> void:
	if room==Room.ENTRANCE and $Route.intro:
		$Route.intro.camera($Route,$Camera2D)
		return
	var tick := Time.get_ticks_msec() / 125
	if tick != flame_tick:
		flame_tick = tick
		queue_redraw()
	if room==Room.LOBBY:
		if $Priest.departing:
			$Priest.arena_camera($Camera2D)
		else:
			var pos:Vector2=$Player.position
			var pan:=signf(pos.x)*maxf(absf(pos.x)-242.0,0)
			$Camera2D.position=Vector2(pan,-68-97*smoothstep(0,185,-pos.y)+maxf(0,pos.y-98)).round()
			$Camera2D.zoom=Vector2.ONE*0.88
		return
	if waves.active:
		if $Route.intro:
			$Route.intro.camera($Route,$Camera2D)
		elif descent.visible:
			$Camera2D.zoom=Vector2.ONE*0.84
			var target:Vector2=$Player.position+Vector2.UP*30
			var camera:Camera2D=$Camera2D
			if _delta<=0 or camera.position.distance_squared_to(target)>200*200:
				camera.position=target
			else:
				camera.position=camera.position.lerp(target,1.0-exp(-16.0*_delta))
		else:
			$Camera2D.zoom=Vector2.ONE
			$Camera2D.position=($Player.position+Vector2.UP*30).round()
		return
	if keepsakes.boss:
		$Camera2D.position=_fight_camera(keepsakes.landing)
		return
	if cleared or $Priest.escort:
		$Priest.arena_camera($Camera2D)
		return
	if in_branch():
		if $Route/Crow.echoes and $Route/Crow.echoes.casting:
			$Route/Crow.echoes.camera($Route/Crow,$Camera2D)
			return
		if $Route/Crow.aurelius and $Route/Crow.aurelius.transitioning() and not $Route.intro:
			$Route/Crow.aurelius.reveal.camera($Route/Crow,$Camera2D)
			return
		if $Route/Crow.veyra and $Route/Crow.veyra.reveal:
			$Route/Crow.veyra.reveal.camera($Route/Crow,$Camera2D)
			return
		if $Route/Crow.defeat.visible:
			$Route/Crow.defeat.frame_camera($Camera2D)
			return
		if $Route.intro:
			$Route.intro.camera($Route,$Camera2D)
		else:
			var crow := $Route/Crow
			if crow.lunge and crow.lunge.lines and crow.health>0:
				$Camera2D.position=crow.lunge.lines.focus
				$Camera2D.zoom=Vector2.ONE*crow.lunge.lines.ZOOM
				return
			var ring = crow.ring
			var branch_center:=_fight_camera(ring.center if ring.active else crow.position)
			if crow.aurelius and crow.aurelius.awake:
				var twins=crow.aurelius.attack
				if twins.move==twins.Move.SUNFALL:
					branch_center+=twins.solar.camera_offset(twins.time)
					$Camera2D.zoom*=1.0-0.24*twins.solar.height(twins.time)/132.0
			if crow.veyra and crow.veyra.crowned:branch_center.y-=crow.veyra.hatch.height()*0.5
			if crow.assassin and crow.moves.phase_two:
				# Frame every approach without following each teleport.
				var moves=crow.moves
				var wide:=0.0
				if moves.shadow_run:
					wide=smoothstep(0,0.48,moves.time) if moves.state==moves.State.ATT50 else 1.0
				elif moves.state==moves.State.RECOIL and moves.index==moves.SHADOW_COUNT:
					wide=1-smoothstep(0,0.55,moves.time)
				branch_center=branch_center.lerp($Player.position+Vector2.UP*50,wide)
				$Camera2D.zoom=$Camera2D.zoom.lerp(Vector2.ONE*0.81,wide)
			if crow.assassin and crow.moves.kit:
				var kit=crow.moves.kit
				branch_center=branch_center.lerp(kit.frame_center,kit.blend)
				$Camera2D.zoom=$Camera2D.zoom.lerp(Vector2.ONE*kit.DANCE_ZOOM,kit.blend)
			$Camera2D.position=branch_center.round()
			if crow.staff_fight:
				var fight=crow.staff_fight
				if crow.echoes:
					var bounds:=Rect2($Player.position,Vector2.ZERO)
					if crow.health>0:bounds=bounds.expand(crow.position)
					for copy in crow.echoes.copies:
						if copy.visible:
							bounds=bounds.expand(copy.position)
							if crow.health<=0 or copy.fight.camera_weight()>fight.camera_weight():fight=copy.fight
					var span:=get_viewport_rect().size
					$Camera2D.zoom=Vector2.ONE*clampf(minf(span.x/(bounds.size.x+180),span.y/(bounds.size.y+282)),0.60,1)
					$Camera2D.position=(bounds.get_center()+Vector2.UP*60).round()
				var wide:float=fight.camera_weight()
				$Camera2D.zoom*=1-0.32*wide
				$Camera2D.position+=Vector2.UP*100*wide+fight.shake()
			if crow.lunge and crow.lunge.rupture and crow.health>0:
				$Camera2D.position+=crow.lunge.rupture.shake()+Vector2.UP*crow.lunge.rupture.height()*0.45
			if crow.lunge and crow.lunge.combo:
				$Camera2D.position+=crow.lunge.combo.shake()
			if crow.lunge and crow.lunge.cinematic:
				crow.lunge.cinematic.camera(crow,$Camera2D)
				return
			if crow.magpie:
				crow.magpie.camera(crow,$Camera2D)
				return
			if crow.falcon and crow.falcon.kick:
				crow.falcon.kick.camera($Camera2D)
				return
			if crow.reveal:
				crow.reveal.frame_camera(crow,$Camera2D)
				return
			if crow.falcon:
				if crow.falcon.slam:$Camera2D.position+=crow.falcon.slam.shake()
			elif not crow.assassin:
				$Camera2D.position += crow.spell.shake()
			if ring.stage_three:
				var wide := smoothstep(-ring.CHOIR_INTRO,0,ring.timer)
				var gap:Vector2=$Player.position-ring.center
				var span:=get_viewport_rect().size
				var zoom:=clampf(minf(span.x/(maxf(312,absf(gap.x))+394),span.y/(maxf(156,absf(gap.y))+300)),0.60,1.0)
				var shift:=gap-gap.clamp(Vector2(-312,-156),Vector2(312,156))
				var focus:Vector2=ring.center+shift/2+Vector2.UP*36
				$Camera2D.position=$Camera2D.position.lerp(focus,wide).round()
				$Camera2D.zoom=$Camera2D.zoom.lerp(Vector2.ONE*zoom,wide)
			elif ring.in_intro():
				var focus := smoothstep(0,0.55,ring.timer+ring.INTRO)*smoothstep(0,0.5,-ring.timer)
				$Camera2D.zoom *= 1+0.25*focus
		return
	if room == Room.ENTRANCE:
		var entry := smoothstep(0.48, 1.6, intro_time)
		var exit := smoothstep(INTRO_END - 0.72, INTRO_END, intro_time)
		var shot := Vector2($Player.position.x * 0.65, 52).lerp($Owl.position + Vector2(0,-84), entry)
		var fan:=smoothstep(3.12,4.02,intro_time)*(1-smoothstep(7.85,8.65,intro_time))
		var raise:=smoothstep(7.84,8.48,intro_time)*(1-smoothstep(8.48,9.30,intro_time))
		shot+=Vector2(-148,-40)*fan+Vector2(0,-81)*raise
		# Follow the downstroke so the lowest feathers stay inside the frame.
		var downstroke:=smoothstep(AXE_FREE,WING_BEAT,intro_time)*(1-smoothstep(WING_BEAT,WING_BEAT+0.37,intro_time))
		shot.y+=106*downstroke
		$Camera2D.position = shot.lerp(_fight_camera($Owl.position), exit).round()
		$Camera2D.zoom = (Vector2.ONE * (1 + 0.45 * entry - 0.39*maxf(fan,raise)-0.25*downstroke)).lerp($Camera2D.zoom,exit)
		var beat:=intro_time-WING_BEAT
		if beat>=0 and beat<0.24:
			var shake:=1-beat/0.24
			$Camera2D.position+=Vector2(2*sin(beat*92),5*cos(beat*83)).round()*shake
		for strike in [0.33, LAND]:
			var age: float = intro_time - strike
			if age >= 0 and age < 0.24:
				$Camera2D.position.y += roundf(6 * cos(age*96) * (1-age/0.24))
		return
	var center := _fight_camera($Owl.position)
	var fight_zoom: float = $Camera2D.zoom.x
	var focus: float = $Owl.transition_focus() if $Owl.in_transition() else 0.0
	var t: float = $Owl.elapsed if $Owl.in_transition() else 0.0
	if $Owl.phase==$Owl.Phase.ASCEND:
		var size := get_viewport_rect().size
		var sky := smoothstep(0.6,1.55,t)*(1-smoothstep(2.08,3.0,t))
		var zoom := minf(size.x/530.0,(size.y-76)/(335.0+92*sky))
		$Camera2D.zoom = Vector2.ONE*lerpf(fight_zoom,zoom,focus)
		$Camera2D.position = center.lerp($Owl.position+Vector2(0,-139-46*sky),focus).round()
		var shock: float = t-$Owl.HolyReveal.STRIKE
		if shock>=0 and shock<0.28:
			$Camera2D.position += Vector2(4*sin(shock*91),7*cos(shock*104))*(1-shock/0.28)
		return
	var overhead: float = $Owl.TransitionAnim.overhead(t)
	# Leave room for both wing tips and the raised hilts inside the letterbox.
	var viewport := get_viewport_rect().size
	var wide := minf(1.38, minf(viewport.x / 536.0, (viewport.y - 76) / 238.0))
	$Camera2D.zoom = Vector2.ONE * lerpf(lerpf(fight_zoom,1.85,focus), wide, overhead)
	$Camera2D.position = center.lerp($Owl.position + Vector2(0, -56 - 33 * overhead), focus).round()
	var grab: float = $Owl.grab_focus()
	if grab > 0:
		$Camera2D.position = center.lerp($Owl.position + Vector2(0, -64), grab).round()
		$Camera2D.zoom = Vector2.ONE * lerpf(fight_zoom,1.65,grab)
	if $Owl.in_transition():
		var burst: float = $Owl.elapsed - $Owl.TransitionAnim.DOWNBEAT
		if burst >= 0 and burst < 0.23:
			$Camera2D.position += Vector2(2 * sin(burst * 85), 4 * cos(burst * 100)) * (1 - burst / 0.23)


func _draw() -> void:
	if impact_frame:
		var red:bool=$Impact.lightning_flash
		draw_rect(Rect2(-10000, -10000, 20000, 20000), Color("ff2037") if red else Color.WHITE)
		var crow=$Route/Crow
		if crow.lunge and crow.lunge.cinematic is AvianDeath:
			crow.lunge.cinematic.impact_bolt(self,crow)
		elif red:preload("res://lightning_fx.gd").strike(self,$Route/Crow.position,$Route/Crow.lunge.rush)
		return
	if god_gauntlet:return
	draw_set_transform(Vector2.ZERO)
	var view:Rect2=(get_canvas_transform().affine_inverse()*get_viewport_rect()).grow(160)
	var blue:=in_branch()
	for base: Vector2 in $Dungeon.lights:
		if not view.has_point(base):continue
		var phase: int = posmod(flame_tick + int(base.x / 48), 4)
		var lean := [1, 0, -1, 0][phase] as int
		for row in range(13 + phase):
			var width := maxi(0, 5 - absi(row - 4) / 2)
			var point := base + Vector2(lean * (row / 5), -row - 1)
			draw_rect(Rect2(point - Vector2(width, 0), Vector2(width * 2 + 1, 1)), Color("4179ed") if blue else Color("f35520"))
			if width > 1:
				draw_rect(Rect2(point - Vector2(width - 1, 0), Vector2(width * 2 - 1, 1)), Color("61d8ff") if blue else Color("ffaf35"))
			if row < 6:
				draw_rect(Rect2(point - Vector2(1, 0), Vector2(3, 1)), Color("fff0a4"))
		draw_rect(Rect2(base + Vector2(lean * 3, -17 - phase * 2), Vector2(1, 2)), Color("ffa335"))


func dev_enemy_hp(percent: int) -> void:
	if not $Owl.dev_mode or $Owl.testing() or cleared or impact_frame or $Impact.pending or not $HUD.visible:
		return
	if room in [Room.VEYRA,Room.AURELIUS,Room.GARDEN]:
		if percent in [0,25,50,75,80,100]:$Route/Crow.set_hp(percent,true)
		return
	if room in [Room.PEREGRINE,Room.AVIAN,Room.MAGPIE]:
		var allowed:=[0,33,67,100] if room==Room.PEREGRINE else [0,25,50,75,100]
		if percent in allowed and $Player.health>0:
			if $Route/Crow.health<=0 and percent>0:
				start_stage(stage,true,false,true)
			var fraction:=2.0/3 if percent==67 else 1.0/3 if percent==33 else percent/100.0
			$Route/Crow.set_hp(roundi($Route/Crow.max_health*fraction),true)
			$HUD/Bars.queue_redraw()
		return
	if percent==25 and room not in [Room.VEYRA,Room.BELFRY,Room.ROOST,Room.ARENA]:
		return
	if percent==10 and room!=Room.ARENA:
		return
	if percent in [60,30] and room!=Room.BELFRY:return
	if percent not in [0,10,25,30,50,60,75,100] or $Player.health<=0 or $Owl.in_transition():
		return
	var ratio := percent/100.0
	if in_branch() and ($Route/Crow.health>0 or $Route/Crow.defeat.visible):
		if (percent==60 and $Route/Crow.ring.active) or (percent==30 and $Route/Crow.ring.stage_three):
			$Route/Crow.set_hp($Route/Crow.max_health)
		$Route/Crow.set_hp(roundi($Route/Crow.max_health*ratio))
	if guard_active() and $Guard.health>0:
		$Guard.set_hp($Guard.HP*ratio)
	if room==Room.ARENA and $Owl.health>0:
		$Owl.dev_set_health(percent)
	$HUD/Bars.queue_redraw()
