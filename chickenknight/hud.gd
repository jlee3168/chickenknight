extends Control
const Units:=preload("res://combat_units.gd")
const UI:=preload("res://votive_ui.gd")
var entrance:UI.ChoiceEntrance
var highlighted:=0
var choice_age:=0.0
var fade_rewards:=true
const Items := preload("res://blessings.gd")

@export var player: Node2D
@export var boss: Node2D
const House:=preload("res://gold_house.gd")
var script_font:=UI.font(true)
var last_values := Vector3.ZERO
var last_shield:=0.0
var drill_stacks := -1
var boss_picker:=Button.new()
var random_build:=MenuButton.new()
var build_roller:=preload("res://dev_build.gd").new()


var dagger_prompt := false
var controls_prompt := false
var guard_hp := -1.0
var cinematic := false
var grab_bars := false


@onready var court := get_node("../..")


@onready var exchange:=preload("res://item_exchange.gd").new(player)
var inventory:=preload("res://build_view.gd").new()
func _ready() -> void:
	KeyboardOnly.input_changed.connect(queue_redraw)
	var icons:=preload("res://status_icons.gd").new()
	add_child(icons)
	move_child(icons,0)
	add_child(preload("res://arena_map.gd").new())
	add_child(preload("res://pause_sheet.gd").new())
	var grant:=Button.new()
	grant.name="Blessings"
	grant.text="Pick items"
	grant.focus_mode=Control.FOCUS_NONE
	grant.add_theme_font_size_override("font_size",13)
	grant.hide()
	add_child(grant)
	move_child(grant,$Rewards.get_index())
	grant.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	grant.size=Vector2(174,32)
	var spawn:=MenuButton.new()
	spawn.name="SpawnStatue"
	spawn.hide()
	spawn.text="Spawn statue"
	spawn.add_theme_font_size_override("font_size",13)
	spawn.focus_mode=Control.FOCUS_NONE
	add_child(spawn)
	move_child(spawn,$Rewards.get_index())
	spawn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	spawn.size=Vector2(174,32)
	for id in court.waves.STATUE_NAMES.size():
		spawn.get_popup().add_item(court.waves.STATUE_NAMES[id],id)
	spawn.get_popup().id_pressed.connect(court.waves.dev_statue)
	var gambles:=MenuButton.new()
	gambles.name="Gambles"
	gambles.text="Test gamble   ▾"
	gambles.focus_mode=Control.FOCUS_NONE
	gambles.add_theme_font_size_override("font_size",13)
	gambles.size=Vector2(174,32)
	gambles.hide()
	add_child(gambles)
	move_child(gambles,$Rewards.get_index())
	var outcomes=preload("res://magpie_coin.gd").LABELS
	for id in outcomes.size():gambles.get_popup().add_item(outcomes[id],id)
	var tests=preload("res://magpie.gd").TESTS
	for id in tests.size():gambles.get_popup().add_item(tests[id],outcomes.size()+id)
	gambles.get_popup().id_pressed.connect(func(id:int):
		var crow=court.get_node("Route/Crow")
		if crow.magpie and not get_tree().paused:crow.magpie.test_coin(crow,id))
	var rooms_test:=MenuButton.new()
	rooms_test.name="DescentRooms"
	rooms_test.text="Descent rooms  ▾"
	rooms_test.flat=false
	rooms_test.focus_mode=Control.FOCUS_NONE
	rooms_test.add_theme_font_size_override("font_size",13)
	rooms_test.size=Vector2(174,32)
	rooms_test.hide()
	add_child(rooms_test)
	move_child(rooms_test,$Rewards.get_index())
	const R=preload("res://descent_rooms.gd")
	var popup:=rooms_test.get_popup()
	popup.max_size.y=420
	for group in R.TYPES.size():
		for i in R.NAMES.size():
			if R.category(i)==group:popup.add_item(R.TYPES[group]+"   /   "+R.NAMES[i],i)
	popup.id_pressed.connect(court.descent.jump)
	var events:=MenuButton.new()
	events.name="Events"
	events.text="Stage event"
	events.focus_mode=Control.FOCUS_NONE
	events.add_theme_font_size_override("font_size",13)
	events.size=Vector2(174,32)
	events.hide()
	add_child(events)
	move_child(events,$Rewards.get_index())
	for title in court.waves.E.NAMES:events.get_popup().add_item(title)
	events.get_popup().add_item("Stop event")
	events.get_popup().id_pressed.connect(court.waves.events.force)
	random_build.name="RandomBuild"
	random_build.flat=false
	random_build.text="Random build"
	random_build.tooltip_text="Replace this run's items and boons with a random loadout."
	random_build.focus_mode=Control.FOCUS_NONE
	random_build.add_theme_font_size_override("font_size",13)
	random_build.size=Vector2(140,30)
	random_build.hide()
	add_child(random_build)
	move_child(random_build,$Rewards.get_index())
	for count in [12,20]:
		random_build.get_popup().add_item("Replace with 20 items + %d boons"%count,count)
	random_build.get_popup().id_pressed.connect(func(count:int):build_roller.roll(court,count))
	var unlock:=Button.new()
	unlock.name="UnlockAll"
	unlock.text="Unlock All"
	unlock.tooltip_text="Permanently unlock characters, guide entries and all casino items"
	unlock.focus_mode=Control.FOCUS_NONE
	unlock.add_theme_font_size_override("font_size",13)
	unlock.size=Vector2(108,30)
	unlock.hide()
	add_child(unlock)
	move_child(unlock,$Rewards.get_index())
	unlock.pressed.connect(player.evolutions.unlock_all)
	var reset:=preload("res://dev_reset.gd").new()
	add_child(reset)
	move_child(reset,$Rewards.get_index())
	var god:=Button.new()
	god.name="GodMode"
	god.toggle_mode=true
	god.focus_mode=Control.FOCUS_NONE
	god.size=Vector2(150,30)
	god.add_theme_font_size_override("font_size",13)
	god.add_theme_color_override("font_pressed_color",Color("7dffb4"))
	god.tooltip_text="Stays active after closing dev mode. Toggle here to turn off. Resets on a new run."
	god.hide()
	add_child(god)
	move_child(god,$Rewards.get_index())
	god.toggled.connect(func(enabled:bool):
		if boss.dev_mode:player.god_mode=enabled
		queue_redraw())
	var rich:=Button.new()
	rich.name="SetGold"
	rich.text="Set gold to 999"
	rich.focus_mode=Control.FOCUS_NONE
	rich.add_theme_font_size_override("font_size",13)
	rich.size=Vector2(150,30)
	rich.hide()
	add_child(rich)
	move_child(rich,$Rewards.get_index())
	rich.pressed.connect(func():court.house.gold=999)
	var menu:=preload("res://dev_blessings.gd").new()
	add_child(menu)
	grant.pressed.connect(menu.open)
	add_child(preload("res://corruption_menu.gd").new())
	add_child(preload("res://prize_reel.gd").new())
	$Rewards/List.hide()
	$Rewards.color=Color.TRANSPARENT
	$Rewards.texture_filter=TEXTURE_FILTER_NEAREST
	$Rewards.add_to_group("cursor_menu")
	$Rewards.draw.connect(_draw_rewards)
	entrance=UI.ChoiceEntrance.new($Rewards,_draw_choice)
	$Rewards.add_child(inventory)
	for i in 3:
		var choice := Button.new()
		choice.custom_minimum_size.y = 58
		choice.add_theme_font_size_override("font_size",14)
		choice.focus_mode=Control.FOCUS_NONE
		choice.mouse_filter=Control.MOUSE_FILTER_IGNORE
		$Rewards/List.add_child(choice)
	var rooms := $Rooms.get_popup() as PopupMenu
	_configure_rooms()
	rooms.add_theme_font_size_override("font_size", 13)
	rooms.id_pressed.connect(court.dev_start_room)
	for minute in range(1,6):
		$Minutes.get_popup().add_item("%d:00   %s" % [minute,"Boss" if minute==5 else court.waves.wave_title(minute)],minute)
	$Minutes.get_popup().id_pressed.connect(func(mark: int): court.waves.skip(mark))
	for label in boss.TEST_MOVES:
		$Tests/Moves.add_item(label)
	$Tests/Moves.get_popup().add_theme_font_size_override("font_size", 13)
	$Tests/Open.pressed.connect(boss.open_tests)
	$Tests/Loop.toggled.connect(func(enabled: bool): boss.loop_tests = enabled)
	$Tests/Moves.item_selected.connect(func(_index: int): boss.active_test = -1)
	$Tests/Run.pressed.connect(func(): boss.test_attack($Tests/Moves.selected))
	$Tests/Resume.pressed.connect(boss.resume_fight)
	_configure_health()
	$EnemyHP.get_popup().id_pressed.connect(court.dev_enemy_hp)
	$QuarterHealth.pressed.connect(boss.dev_quarter_health)
	boss_picker.add_to_group("cursor_button")
	boss_picker.focus_mode=Control.FOCUS_NONE
	boss_picker.hide()
	UI.style_button(boss_picker,13)
	boss_picker.pressed.connect(func():court.get_node("Life/DevKeys").open())
	add_child(boss_picker)
	add_child(exchange)


func _configure_health() -> void:
	var menu:PopupMenu=$EnemyHP.get_popup()
	var practice:bool=court.room==court.Room.PEREGRINE
	var values:=[100,60,30,0] if court.room==court.Room.BELFRY else [100,80,75,50,25,0] if court.room in [court.Room.VEYRA,court.Room.AURELIUS,court.Room.GARDEN] else [100,67,33,0] if practice else [100,75,50,25,0] if court.room in [court.Room.AVIAN,court.Room.MAGPIE] else [100,75,50,25,10,0]
	if menu.item_count==values.size() and menu.get_item_id(1)==values[1]:return
	menu.clear()
	for percent in values:
		menu.add_item("Enemy HP   %d%%" % percent,percent)

func _configure_rooms() -> void:
	var rooms:PopupMenu=$Rooms.get_popup()
	if court.god_gauntlet:
		if rooms.item_count!=court.fight_names.size()-1:
			rooms.clear()
			for index in range(1,court.fight_names.size()):
				rooms.add_item(court.fight_names[index],index)
			$Rooms.text="Select boss  ▾"
		return
	var first:=1 if court.gauntlet else 0
	var shortcuts:int=0 if court.gauntlet else court.STAGES.size()-1
	if rooms.item_count==court.STAGES.size()-first+court.PRACTICE.size()+shortcuts:return
	rooms.clear()
	for index in range(first,court.STAGES.size()):
		rooms.add_item(court.fight_names[index],index)
	for id in court.PRACTICE:
		rooms.add_item(court.PRACTICE[id]+"   ·   Practice",id)
	for index in range(1,shortcuts+1):
		rooms.add_item("Boss   ·   "+court.fight_names[index],court.DEV_BOSS_OFFSET+index)
	$Rooms.text="Select boss  ▾" if court.gauntlet else "Start stage  ▾"

var heartbeat:=0.0

func _process(_delta: float) -> void:
	if $Rewards.visible:
		choice_age+=_delta
		entrance.update(choice_age,court.get_node("Route").offers.size(),fade_rewards)
		$Rewards.queue_redraw()
	var danger:=clampf(1.0-2.0*player.health/player.max_health,0,1)
	var glow:ColorRect=$"../HealthGlow"
	glow.visible=danger>0 and not court.impact_frame and not court.cleared
	if glow.visible:
		heartbeat=fmod(heartbeat+_delta*lerpf(0.85,1.85,danger),1.0)
		glow.color.a=danger*(0.48+0.25*pow(0.5+0.5*cos(heartbeat*TAU),4))
	_configure_rooms()
	_configure_health()
	boss_picker.visible=court.room==court.Room.LOBBY and not boss.dev_mode and not $Rewards.visible
	if boss_picker.visible:
		boss_picker.text=KeyboardOnly.hint("Boss rooms  [F1]","Boss rooms  [LS]")
		boss_picker.size=Vector2(146,28)
		boss_picker.position=Vector2(size.x-157,8)
	var tracker=player.evolutions
	if not tracker.notices.is_empty():
		tracker.notice_time-=_delta
		if tracker.notice_time<=0:
			tracker.notices.pop_front()
			tracker.notice_time=3.5
		queue_redraw()
	var testing: bool = boss.testing()
	var combat: bool = court.room == court.Room.ARENA
	$Minutes.visible = court.waves.active and not court.descent.enabled and boss.dev_mode and not $Rewards.visible
	$DescentRooms.visible=court.descent.enabled and boss.dev_mode and not $Rewards.visible and not boss.in_transition()
	$DescentRooms.position=Vector2(size.x-186,156 if court.waves.active else 340)
	$Events.visible=$Minutes.visible
	$Events.position=Vector2(size.x-186,156)
	$UnlockAll.visible=boss.dev_mode and not $Rewards.visible and not boss.in_transition()
	$UnlockAll.position=Vector2(size.x-186,192) if court.waves.active else Vector2(15,size.y-84)
	$ResetGame.visible=$UnlockAll.visible and player.health>0
	$ResetGame.position=Vector2(size.x-186,300) if court.waves.active else Vector2(15,size.y-192)
	$GodMode.visible=$UnlockAll.visible
	$GodMode.position=Vector2(size.x-186,264) if court.waves.active else Vector2(15,size.y-156)
	$GodMode.set_pressed_no_signal(player.god_mode)
	$GodMode.text="God Mode   ON" if player.god_mode else "God Mode   OFF"
	$SetGold.visible=$UnlockAll.visible and not court.gauntlet
	$SetGold.position=Vector2(size.x-186,228) if court.waves.active else Vector2(15,size.y-120)
	$SpawnStatue.visible=$Minutes.visible
	$SpawnStatue.position=Vector2(size.x-186,120)
	if not court.waves.active:
		# Leave room for the boss name above its health bar.
		var lift:=30 if court.room==court.Room.PEREGRINE else 22
		for control in [$GodMode,$SetGold,$UnlockAll,$ResetGame]:control.position.y-=lift
	$Rooms.visible = not $Rewards.visible and boss.dev_mode and not boss.in_transition() and boss.grab_focus() <= 0
	$Tests.visible = combat and boss.dev_mode and not boss.in_transition() and boss.health > 0 and player.health > 0
	$Tests.offset_top = 48 if testing else 120
	$Tests/Open.visible = not testing
	$Tests/Moves.visible = testing
	$Tests/Loop.visible = testing
	$Tests/Loop.set_pressed_no_signal(boss.loop_tests)
	$Tests/Run.visible = testing
	$Tests/Resume.visible = testing
	if $EnemyHP.get_popup().item_count==6 and $EnemyHP.get_popup().get_item_id(4)==10:
		$EnemyHP.get_popup().set_item_disabled(3,not combat and not court.in_branch())
		$EnemyHP.get_popup().set_item_disabled(4,not combat)
	$EnemyHP.visible = not court.waves.active and $Rooms.visible and not testing and not court.cleared and player.health>0 and (court.room!=court.Room.LOBBY or court.guard_active() and guard_hp>0)
	$Gambles.visible=$EnemyHP.visible and court.room==court.Room.MAGPIE and not court.get_node("Route").intro
	$Gambles.position=Vector2(size.x-186,84 if court.gauntlet else 120)
	$QuarterHealth.visible = combat and not testing and boss.dev_mode and boss.health > boss.reveal_hp and player.health > 0 and not boss.in_transition()
	$Blessings.visible=$Rooms.visible and player.health>0 and not court.gauntlet and not court.descent.enabled
	$Blessings.position=Vector2(size.x-186,(204 if testing else 158) if $Tests.visible else 84)
	random_build.visible=$Blessings.visible
	random_build.disabled=not player.locked_blessings.is_empty()
	random_build.position=Vector2(15,size.y-84) if court.waves.active else $UnlockAll.position+Vector2(114,0)
	if boss.grab_focus() > 0 or grab_bars:
		grab_bars = boss.grab_focus() > 0
		queue_redraw()
	if boss.in_transition() or cinematic:
		cinematic = boss.in_transition()
		queue_redraw()
	var show_stacks: bool = boss.dev_mode and boss.phase == boss.Phase.CROW and boss.health > 0 and player.health > 0
	var stacks: int = boss.boosted_drills if show_stacks else -1
	if drill_stacks != stacks:
		drill_stacks = stacks
		queue_redraw()
	var first_life: bool = court.get_node("Life/Nest").egg == 0
	var show_controls: bool = first_life and court.room == court.Room.LOBBY and not court.get_node("Dagger").taken
	if controls_prompt != show_controls:
		controls_prompt = show_controls
		queue_redraw()
	var nearby: bool = first_life and court.get_node("Dagger").in_reach()
	if nearby != dagger_prompt:
		dagger_prompt = nearby
		queue_redraw()
	var guard = court.get_node("Guard")
	var fighting_guard: bool = court.guard_active() and guard.health > 0
	var current_hp: float = guard.health if fighting_guard else -1.0
	if current_hp != guard_hp:
		guard_hp = current_hp
		queue_redraw()
	var values := Vector3(player.health,player.potions,boss.health)
	if values != last_values or player.shield!=last_shield:
		last_shield=player.shield
		last_values = values
		queue_redraw()


func _draw() -> void:
	if grab_bars:
		var bars := roundf(30 * boss.grab_focus())
		draw_rect(Rect2(0, 0, size.x, bars), Color.BLACK)
		draw_rect(Rect2(0, size.y - bars, size.x, bars), Color.BLACK)
		return
	if cinematic:
		var height := roundf(38 * boss.transition_focus())
		draw_rect(Rect2(0, 0, size.x, height), Color.BLACK)
		draw_rect(Rect2(0, size.y - height, size.x, height), Color.BLACK)
		return
	court.waves.events.overlay(self)
	court.waves.twin_event.overlay(self)
	if court.heat.mask and not court.gauntlet:_text("%d Heat"%court.heat.score(court.heat.mask),Vector2(240,24),13)
	if boss.dev_mode:_text(KeyboardOnly.hint("F1","LS")+"   Dev tools",Vector2(238 if player.max_shield>0 else 16,34),12)
	UI.meter(self,16, 14, 212, 9, player.health*100/player.max_health, Color("bd3041"), Color("ff7561"))
	if player.max_shield>0:
		UI.meter(self,16,30,160,6,player.shield*100/player.max_shield,Color("3694d9"),Color("8cfbff"))
		_text("%.1f"%(player.shield*Units.SCALE),Vector2(184,38),11)
	for i in player.MAX_FLASKS:
		House.flask(self,Vector2(14+i*18,46),i<player.potions)
	_text(KeyboardOnly.hint("Q","X")+"  Heal",Vector2(72,59),12)
	if player.god_mode:
		_text("GOD MODE",Vector2(140 if court.descent.visible else 279,59),11)
	if not court.gauntlet and not court.descent.enabled:
		House.coin(self,Vector2(147,54))
		_text(str(court.house.spendable),Vector2(159,59),14)
		if court.house.held_gold>0:_text("−%d held"%court.house.held_gold,Vector2(189,59),12)
		if court.waves.active:
			House.silver_coin(self,Vector2(217,54))
			_text(str(court.house.silver),Vector2(228,59),14)
		if court.house.near:
			_text("[ E ]   Tabby’s roulette   ·   Bet gold" if court.house.at_table else "[ E ]   Gilded Roost   ·   %d gold per spin"%court.house.spin_price(),Vector2(size.x/2-135,size.y-70),15)
	if not player.evolutions.notices.is_empty():
		var at:=Vector2(size.x/2-145,size.y-69 if court.descent.visible else 65)
		draw_rect(Rect2(at,Vector2(290,29)),Color("201328ef"))
		draw_rect(Rect2(at,Vector2(290,29)),Items.COLORS[Items.Tier.EVOLVED],false,1)
		_text("Unlocked   ·   "+player.evolutions.notices[0],at+Vector2(14,19),14)
	if drill_stacks >= 0:
		_text("Att2.4 stacks  %d/%d" % [drill_stacks, boss.DRILL_STACK_LIMIT], Vector2(15, 134), 13)
	var slot:=0
	for id in Items.inventory_order(player.item_sort):
		if player.owned_count(id)==0:continue
		# Seven per row fits all twenty slots beside the stage clock.
		var row_end:=mini(player.collected,slot-slot%7+7)
		var center:=Vector2(size.x-25-30*(row_end-slot-1)-(188 if boss.dev_mode else 0),51+30*int(slot/7))
		draw_rect(Rect2(center-Vector2(13,13),Vector2(26,26)),Color("100d16cf"))
		draw_texture_rect(Items.icon(id),Rect2(center-Vector2(12,12),Vector2(24,24)),false)
		draw_rect(Rect2(center+Vector2(-13,12),Vector2(26,2)),Items.COLORS[Items.RARITY[id]])
		if player.locked_blessings.has(id):draw_line(center-Vector2(12,12),center+Vector2(12,12),Color("ff4040"),3)
		slot+=1
	if court.stage>0 and not court.gauntlet and court.room not in court.PRACTICE:
		_progress()
	if not boss.dev_mode:
		var lives: int = 1+court.get_node("Life/Nest").bonus_lives
		var tag := "Stage %d / %d    •    %d %s" % [court.stage,court.fight_names.size()-1,lives,"life" if lives==1 else "lives"]
		if court.gauntlet:
			tag="Boss %d / %d    •    %d %s"%[court.stage,court.fight_names.size()-1,lives,"life" if lives==1 else "lives"]
		if court.room==court.Room.GARDEN:tag="Hanging Garden"
		if court.room in court.PRACTICE:tag=court.PRACTICE[court.room]+" practice"
		if court.stage==0:
			tag = "" if court.room==court.Room.LOBBY else court.fight_names[0]
		_text(tag,Vector2(size.x-162,24),14)
	if dagger_prompt:
		var y := roundf(size.y * 0.5)
		draw_rect(Rect2(14,y-22,157,44),Color("100d16dc"))
		draw_rect(Rect2(14,y-22,2,44),Color("d6ad65"))
		_text("Pull "+player.weapon_name().to_lower(),Vector2(25,y-4),14)
		_text(KeyboardOnly.hint("E","Y")+"   ·   Pick up",Vector2(25,y+13),12)
	elif controls_prompt:
		var y := roundf(size.y * 0.5)
		draw_rect(Rect2(14,y-34,177,68),Color("100d16dc"))
		draw_rect(Rect2(14,y-34,2,68),Color("d6ad65"))
		_text("Move",Vector2(25,y-15),13)
		_text(KeyboardOnly.hint("WASD / Arrows","LS / D-pad"),Vector2(82,y-15),13)
		_text("Attack",Vector2(25,y+4),13)
		_text(KeyboardOnly.hint("U","RB")+"   Tap / hold",Vector2(82,y+4),13)
		_text("Dash",Vector2(25,y+23),13)
		_text(KeyboardOnly.hint("Space","B"),Vector2(82,y+23),13)
	if court.waves.active:
		var lift:=0
		var active:Array=court.waves.soldiers.filter(func(unit):return unit.summoned())
		if active.size()>3:
			# Keep the centre clear when a whole group of statues wakes.
			var columns:=mini(5,ceili(active.size()/3.0))
			var width:=floorf((size.x-40)/columns)
			for i in active.size():
				var unit=active[i]
				var at:=Vector2(23+width*(i%columns),size.y-51-25*int(i/columns))
				draw_rect(Rect2(at-Vector2(3,16),Vector2(width-4,23)),Color("120d1edb"))
				_text(unit.title,at-Vector2(0,3),11)
				draw_rect(Rect2(at,Vector2((width-10)*unit.health/unit.max_health,3)),Color("d84b52"))
				lift=25*(1+int(i/columns))
		else:
			for soldier in active:
				_boss_bar(soldier.title,soldier.health,soldier.max_health,lift)
				lift+=32
		if not court.waves.events.near_altar() and (court.waves.near_orb or court.waves.nearby_chest or court.waves.nearby):
			var msg: String="[ E ]   Dark orb   ·   %d HP   ·   %d/%d uses left"%[court.waves.ORB_COST*Units.SCALE,court.waves.orb_remaining(),court.waves.ORB_USES] if court.waves.near_orb else court.waves.nearby_chest.prompt(court.house.silver) if court.waves.nearby_chest else "[ E ]   "+court.waves.nearby.prompt()
			var x:=roundf((size.x-ThemeDB.fallback_font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x)/2)
			_text(msg,Vector2(x,roundf(size.y*0.89)-lift-12),15)
		return
	if court.cleared:
		return
	if court.room == court.Room.LOBBY or court.in_branch():
		var crow := court.get_node("Route/Crow")
		if guard_hp > 0 and (court.in_branch() or court.get_node("Guard").state!=court.get_node("Guard").State.WAIT):
			_boss_bar("Injured Crow Soldier", guard_hp, court.get_node("Guard").HP, 33 if crow.health>0 else 0)
		if crow.staff_fight:
			var title:="Corvus, the Forgotten Crow"
			if crow.echoes and not crow.echoes.casting:
				crow.echoes.bars(self,crow,title)
			else:_boss_bar(title,crow.health,crow.max_health)
			return
		if crow.aurelius:
			_boss_bar("Aurelius, the Golden Owl" if crow.aurelius.awake else "Aurelius, Spear of Veyra",crow.health,crow.max_health)
			return
		if crow.veyra:
			_boss_bar("Veyra, God of Birds" if crow.veyra.armored or crow.veyra.crowned else court.fight_names[court.stage],crow.health,crow.max_health)
			return
		if crow.magpie:
			crow.magpie.overlay(self)
			_boss_bar("The Gilded Magpie" if crow.health>0 else "The Gilded Magpie defeated",crow.health,crow.max_health)
			return
		if crow.avian:
			_boss_bar("Avian Knight" if crow.health>0 else "Avian Knight defeated",crow.health,crow.max_health)
			return
		if crow.falcon:
			var caption:="Peregrine   ·   %s   ·   Phase %d / 3"%[crow.falcon.style(),crow.falcon.phase] if crow.health>0 else "Peregrine defeated"
			_boss_bar(caption,crow.health,crow.max_health)
			return
		if crow.health>0:
			var title = court.fight_names[court.stage]
			if crow.ring.active:
				title = "Crow Mage   ·   The Choir" if crow.ring.stage_three else "Crow Mage   ·   Mirror Circle"
			_boss_bar(title,crow.health,crow.max_health)
		if not court.get_node("Dagger").taken:
			_text("Claim the "+player.weapon_name().to_lower(),Vector2(size.x/2-62,size.y-22),14)
		return
	if not boss.visible and boss.health > 0:
		return
	var title := "Sir Owlknight" if boss.health > 0 else "Sir Owlknight defeated"
	if boss.holy_stage():
		title = "Sir Owlknight   ·   II"
	elif boss.phase == boss.Phase.CROW:
		title = "The Black Crow   ·   III" if boss.health > 0 else "The Black Crow defeated"
	_boss_bar(title, boss.health, boss.max_hp)


func _boss_bar(title: String, health: float, maximum := 100.0, lift := 0) -> void:
	preload("res://boss_bar.gd").paint(self, title, health, maximum, lift)


func _text(label: String, pos: Vector2, font_size: int) -> void:
	if KeyboardOnly.pad:label=label.replace("[ E ]","[ Y ]")
	preload("res://boss_bar.gd").label_text(self, label, pos, font_size)





func _progress() -> void:
	var w=court.waves
	var y:=size.y-12
	draw_rect(Rect2(0,y-2,size.x,14),Color("101323"))
	draw_rect(Rect2(0,y,size.x,10),Color("1c365c"))
	var width:=roundf(size.x*w.xp/w.needed())
	draw_rect(Rect2(0,y,width,10),Color("3173d7"))
	draw_rect(Rect2(0,y,width,2),Color("91e4ff"))
	_text("Lv. %d    %d / %d XP" % [w.level,w.xp,w.needed()],Vector2(12,y-5),12)
	if not w.active:
		return
	if court.descent.visible:
		court.descent.caption(self)
		return
	_text(KeyboardOnly.hint("Hold Tab","Hold View")+"   Map",Vector2(size.x-108,y-6),13)
	var sec:=floori(w.clock)
	var title: String=w.wave_title(w.minute)
	var msg: String="%s    ·    %d:%02d" % [title.to_upper(),sec/60,sec%60]
	var font:=ThemeDB.fallback_font
	var mid:=size.x/2
	var urgency:=smoothstep(50,60,fmod(w.clock,60))
	var red:=Color("ff383b")
	draw_rect(Rect2(mid-100,9,200,42),Color("100e1de6"))
	draw_rect(Rect2(mid-100,9,200,1),Color("c6a261").lerp(red,urgency))
	draw_string(font,Vector2(mid-100,27),msg,HORIZONTAL_ALIGNMENT_CENTER,200,14,Color("ffdfa2").lerp(red,urgency))
	draw_string(font,Vector2(mid-100,43),court.fight_names[court.stage],HORIZONTAL_ALIGNMENT_CENTER,200,11,Color("c6cee1").lerp(Color("ff6868"),urgency))
	var loot=w.pickups
	if loot.notice>=0:
		_wave_title(loot.NAMES[loot.notice],loot.age,loot.NOTICE_TIME,loot.DETAILS[loot.notice],loot.TINT[loot.notice])
	elif w.banner_age<w.BANNER_TIME and (w.events.id<0 or w.events.age>2.1):
		_wave_title(w.banner_title,w.banner_age,w.BANNER_TIME)


func _wave_title(title: String, age: float, duration: float, detail:="", accent:=Color.WHITE) -> void:
	var pulse:=fmod(age*3.0/duration,1.0)
	var fade:=smoothstep(0,0.18,pulse)*(1-smoothstep(0.52,1.0,pulse))
	var flash:=1-smoothstep(0.18,0.55,pulse)
	var gamble:=not detail.is_empty()
	if gamble:
		fade=smoothstep(0,0.09,age)*(1-smoothstep(duration-0.12,duration,age))
		flash=1-smoothstep(0.03,0.34,age)
	var ink:=Color("240a18",fade)
	var gold:=Color("ffbc65").lerp(Color.WHITE,flash)
	gold.a=fade
	var anchor:=Vector2(size.x/2,size.y*0.25) if gamble else size/2
	draw_set_transform(anchor.round(),0,Vector2.ONE*(1+0.12*flash))
	for side in [-1,1]:
		var x: int=side*113
		draw_colored_polygon([Vector2(x,0),Vector2(x+side*50,-2),Vector2(x+side*89,0),Vector2(x+side*50,2)],ink)
		draw_line(Vector2(x,0),Vector2(x+side*81,0),gold,1)
		draw_colored_polygon([Vector2(x-side*9,0),Vector2(x,-5),Vector2(x+side*9,0),Vector2(x,5)],gold)
	var base:=Vector2(-125,19)
	var px:=mini(67,int(67*211/maxf(1,script_font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,67).x)))
	if gamble:
		base.y=roundf(px*0.29)
		var font:=ThemeDB.fallback_font
		var line:=Vector2(-180,53)
		var label_px:=mini(22,int(22*355/maxf(1,font.get_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x)))
		draw_string_outline(font,line,detail,HORIZONTAL_ALIGNMENT_CENTER,360,label_px,7,ink)
		draw_string(font,line,detail,HORIZONTAL_ALIGNMENT_CENTER,360,label_px,Color(accent,fade))
	draw_string_outline(script_font,base,title,HORIZONTAL_ALIGNMENT_CENTER,250,px,12,Color(0.65,0.02,0.04,fade*0.48))
	draw_string_outline(script_font,base,title,HORIZONTAL_ALIGNMENT_CENTER,250,px,5,ink)
	draw_string(script_font,base,title,HORIZONTAL_ALIGNMENT_CENTER,250,px,gold)
	draw_set_transform(Vector2.ZERO)


func show_rewards(offers: Array,event_name:="") -> void:
	player.clear_combat_input()
	court.gallery.overlay.hide()
	var route:=court.get_node("Route")
	if not event_name.is_empty():
		$Rewards/List/Hint.text = "%s survived   •   Level %d   •   Heal 100 HP"%[event_name,court.waves.level]
	elif route.rare_reward:
		$Rewards/List/Hint.text = "Victory    •    Choose a statue reward"
	elif route.chest_reward and route.chest_tier==Items.TRASH_CHEST:
		$Rewards/List/Hint.text = "Trash chest    •    Free reward"
	elif route.chest_reward:
		$Rewards/List/Hint.text = "%s chest    •    One matching choice guaranteed"%Items.TIERS[route.chest_tier] if route.chest_tier>0 else "Common chest    •    Choose an item" if route.chest_tier==0 else "Treasure Rain    •    Choose a free blessing"
	elif route.leveling:
		$Rewards/List/Hint.text = "Level %d reached    •    Heal 100 HP    •    Choose an item"%court.waves.level
	elif court.stage==0:
		$Rewards/List/Hint.text = "Priest’s blessing    •    Next up  "+court.fight_names[1]
	elif court.stage==court.STAGES.size()-1:
		$Rewards/List/Hint.text = "All stages cleared    •    Final blessing"
	else:
		$Rewards/List/Hint.text = "Stage %d cleared    •    Next up  %s" % [court.stage,court.fight_names[court.stage+1]]
	KeyboardOnly.choices_changed.emit()
	highlighted=0
	fade_rewards=true
	choice_age=0
	entrance.update(0,offers.size())
	$Rewards.show()
	$Rewards.queue_redraw()

func _draw_rewards() -> void:
	var offers:Array=court.get_node("Route").offers
	if offers.is_empty():return
	var canvas:Control=$Rewards
	var id:=Items.NAMES.find(offers[highlighted])
	var ink:Color=Items.COLORS[Items.RARITY[id]]
	UI.page(canvas,"I T E M S     %d / %d"%[player.collected,player.capacity],$Rewards/List/Hint.text,
		"")
	var controls:=KeyboardOnly.hint("Tab  Items     Enter or 1-%d  "%offers.size(),"D-pad / LS  Browse   View  Items   A  ")
	UI.reward_footer(canvas,court.house,controls+("Compare" if player.inventory_full() else "Claim"),true)
	var paid:bool=court.get_node("Route").chest_reward and court.get_node("Route").chest_tier>=0
	canvas.draw_rect(SKIP_BOX,UI.DARK)
	canvas.draw_rect(SKIP_BOX,UI.BRONZE,false,1)
	UI.label(canvas,Vector2(314,412),KeyboardOnly.hint("[K]","[Y]")+(" Skip · No refund" if paid else " Skip item"),176,13,UI.PALE,true)
	var gain:bool=player.gains_set_bonus(id)
	UI.shrine(canvas,UI.GAIN if gain else ink)
	canvas.draw_texture_rect(Items.icon(id),Rect2(68,124,96,96),false)
	UI.label(canvas,Vector2(33,266),Items.NAMES[id],167,17,UI.IVORY,true,true)
	
	var group:=Items.Sets.group(id)
	var next:int=player.sets.counts[group]+1
	UI.label(canvas,Vector2(32,303),Items.Sets.NAMES[group],169,16,Items.Sets.tint(group),true,true)
	var limit:=Items.visible_limit(group,player.evolutions,next)
	var summary:="Unlock more pieces at the casino"
	if next>Items.Sets.maximum(group):summary="Full set"
	elif maxi(3,next)<=limit:summary=("Next at 3" if next<3 else "At %d"%next)+" pieces\n"+Items.Sets.effect(group,maxi(3,next))
	UI.paragraph(canvas,Vector2(36,322),summary,161,11,UI.GAIN if gain else UI.IVORY,true,4)

func _draw_choice(canvas:Control,j:int) -> void:
	var offers:Array=court.get_node("Route").offers
	if j>=offers.size():return
	var item:=Items.NAMES.find(offers[j])
	var tier:int=Items.RARITY[item]
	var group:=Items.Sets.group(item)
	var n:int=player.sets.counts[group]+1
	var gain:bool=player.gains_set_bonus(item)
	var note:String=Items.Sets.NAMES[group]+"   ·   %d → %d pcs"%[n-1,n]
	if gain:note+="    ✦ New set bonus"
	var pt:=UI.row(canvas,j,offers.size(),j==highlighted,Items.COLORS[tier],
		"FMJ (Full Metal Jacket)" if item==Items.FMJ else Items.NAMES[item],
		Items.TIERS[tier],Items.description(item),note,Color.TRANSPARENT,gain)
	canvas.draw_texture_rect(Items.icon(item),Rect2(pt-Vector2(18,18),Vector2(36,36)),false)
	UI.illuminate(canvas,pt,j,choice_age,Items.COLORS[tier],j==highlighted)

const SKIP_BOX:=Rect2(311,396,182,22)

func _choose(index: int) -> void:
	if index>=court.get_node("Route").offers.size():
		return
	if player.inventory_full():
		highlighted=index
		exchange.open(Items.NAMES.find(court.get_node("Route").offers[index]),_exchanged,true)
		return
	$Rewards.hide()
	court.get_node("Route").choose(index)
	queue_redraw()


func _exchanged(result:int) -> void:
	if result==exchange.BACK:return
	$Rewards.hide()
	court.get_node("Route").finish_offer()
	queue_redraw()

func _input(event:InputEvent) -> void:
	if exchange.visible or not $Rewards.is_visible_in_tree():return
	var choices:Array=court.get_node("Route").offers
	if highlighted<choices.size() and inventory.handle(event,player,Items.Sets.group(Items.NAMES.find(choices[highlighted]))):return
	var skip:bool=event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_K
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		skip=SKIP_BOX.has_point(event.position-($Rewards.size/2).round()+Vector2(384,216))
	if skip:
		get_viewport().set_input_as_handled()
		$Rewards.hide()
		court.get_node("Route").finish_offer()
		queue_redraw()
		return
	if UI.reroll_input(event,$Rewards):
		get_viewport().set_input_as_handled()
		var route:=court.get_node("Route")
		if court.house.reroll(route.offers,route.roll_items):
			KeyboardOnly.choices_changed.emit()
			highlighted=0
			fade_rewards=false
			choice_age=0
			entrance.update(0,route.offers.size(),false)
			$Rewards.queue_redraw()
		return
	if event is InputEventMouse:
		get_viewport().set_input_as_handled()
		var row:=entrance.clicked_row(event)
		if row>=0:_choose(row)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			_choose(highlighted)
			return
		if event.keycode in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_W,KEY_S,KEY_A,KEY_D]:
			get_viewport().set_input_as_handled()
			highlighted=posmod(highlighted+(1 if event.keycode in [KEY_DOWN,KEY_RIGHT,KEY_S,KEY_D] else -1),court.get_node("Route").offers.size())
			$Rewards.queue_redraw()
			return
		for i in 3:
			if event.keycode==KEY_1+i:
				get_viewport().set_input_as_handled()
				_choose(i)
				return
