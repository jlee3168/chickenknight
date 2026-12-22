extends Node2D

const Ground := preload("res://floor_metric.gd")

@onready var court := get_parent()
@onready var owl := $"../Owl"
@onready var crow := $"../Route/Crow"
@onready var guard := $"../Guard"
var danger := Color.RED
var enabled := false


static func pulse(urgency:float) -> Color:
	var beat:=0.5+0.5*sin(Time.get_ticks_msec()*0.012)
	return Color(1,0.035,0.065,0.10+0.54*clampf(urgency,0,1)+0.18*beat)


func _process(_delta: float) -> void:
	var was_enabled:=enabled
	var follow_up:bool=crow.falcon!=null and (crow.falcon.slam!=null or crow.falcon.rain!=null or crow.falcon.move!=crow.falcon.Move.BOX)
	enabled = crow.staff_fight!=null or crow.aurelius!=null or (crow.veyra!=null and (crow.veyra.armored or crow.veyra.crowned)) or crow.magpie!=null or (crow.avian and (not crow.lunge.storm.strikes.is_empty() or crow.lunge.rupture!=null or crow.lunge.lines!=null or not crow.lunge.energy.waves.is_empty())) or follow_up or owl.show_danger() or (court.in_branch() and crow.assassin and crow.moves.kit!=null)
	if enabled or was_enabled:queue_redraw()


func _draw() -> void:
	if not enabled or court.impact_frame or court.cleared or not $"../HUD".visible or $"../Player".health<=0:
		return
	var beat := 0.5+0.5*sin(Time.get_ticks_msec()*0.009)
	danger = Color(1,0.035,0.065,0.48+0.25*beat)
	if not owl.dev_mode:danger=pulse(1)
	var safe := Color(0.12,0.96,0.38,0.13+0.14*beat)
	if court.room==court.Room.LOBBY:
		if not court.guard_active() or guard.health<=0 or guard.state==guard.State.WAIT:
			return
		draw_rect(Rect2(-264,0,528,court.START.y+68),safe)
		if guard.state==guard.State.WIND:
			var sector := PackedVector2Array([guard.position])
			for i in 41:
				sector.append(guard.position+Vector2.from_angle(guard.aim-1.35+2.7*i/40)*guard.RANGE*Ground.SCALE)
			draw_colored_polygon(sector,danger)
		return
	if court.room==court.Room.ARENA:
		# The Owlknight shader handles directional attacks and yellow follow-ups.
		if $"../Warning".visible or owl.health<=0 or owl.in_transition():
			return
		if owl.dev_mode:draw_colored_polygon($"../Warning".polygon,safe)
		if owl.throwing() and owl.blades.caught<0:
			if owl.elapsed<owl.blades.RECALL:
				draw_set_transform(owl.position,0,Ground.SCALE*owl.scale)
				draw_circle(Vector2.ZERO,owl.blades.GRAB,danger if owl.dev_mode else pulse(owl.elapsed/owl.blades.LOAD))
			if owl.elapsed>=owl.blades.LOAD:
				for point in owl.blades.points:
					draw_set_transform(point,0,Ground.SCALE*owl.scale)
					draw_circle(Vector2.ZERO,owl.blades.RADIUS,danger)
		return
	if court.waves.active:return
	if not court.in_branch() or (crow.health<=0 and not crow.partner()):
		return
	if crow.aurelius and crow.aurelius.transitioning():return
	if owl.dev_mode:draw_colored_polygon($"../Warning".polygon,safe)
	if crow.staff_fight:
		if crow.health>0 and not court.get_node("Route").intro:crow.staff_fight.floor_fx(self,crow,owl.dev_mode)
		if crow.echoes and not crow.echoes.casting:
			for copy in crow.echoes.copies:
				if copy.visible and not copy.fight.decoy:copy.fight.floor_fx(self,copy,owl.dev_mode)
		return
	if crow.aurelius:
		crow.aurelius.attack.floor_fx(self,crow,owl.dev_mode)
		return
	if crow.veyra:
		if crow.veyra.crowned:
			crow.veyra.hatch.floor_fx(self,crow)
			return
		if crow.veyra.armored:crow.veyra.volley.floor_fx(self,crow)
		if owl.dev_mode:
			var move=crow.veyra.volley if crow.veyra.armored else crow.veyra.attack
			move.warning(self,crow.position,danger)
	elif crow.magpie:
		crow.magpie.floor_fx(self,crow,owl.dev_mode,danger)
	elif crow.avian:
		crow.lunge.energy.draw(self,owl.dev_mode,danger)
		if crow.lunge.lines:
			crow.lunge.lines.draw(self,crow.lunge,owl.dev_mode,danger)
			return
		if crow.lunge.rupture:crow.lunge.rupture.floor_fx(self,owl.dev_mode,danger)
		elif owl.show_danger():crow.lunge.warning(self,crow.position,danger)
		crow.lunge.storm.draw_storm(self)
	elif crow.falcon:
		crow.falcon.warning(self,crow,danger,owl.dev_mode)
	elif crow.assassin:
		_assassin_area(crow,danger)
		if crow.twin:_assassin_area(crow.twin,danger)
	elif crow.ring.stage_three:
		for spell in crow.casts:
			if spell.visible:_mage(spell)
	elif crow.ring.active:
		_mage(crow.spell)
		for bubble in crow.ring.bubbles:
			if bubble.live:
				var point:Vector2=bubble.point+Vector2.DOWN*17
				var urgency:=1.0-point.distance_to(crow.player.position)/130
				draw_circle(point,(crow.ring.BUBBLE_RADIUS+1)*crow.scale.x,danger if owl.dev_mode else pulse(urgency))
	else:
		_mage(crow.spell)


func _mage(spell) -> void:
	if owl.dev_mode:
		spell.draw_wave(self,spell.global_position,danger,spell.global_scale)
	elif spell.wave_radius>=0:
		var center:Vector2=spell.to_global(spell.wave_center)
		var distance:float=((crow.player.position-center)/spell.FLOOR_SCALE/spell.global_scale).length()
		draw_set_transform(center,0,spell.FLOOR_SCALE*spell.global_scale)
		draw_arc(Vector2.ZERO,maxf(1,spell.wave_radius),0,TAU,384,pulse(1-absf(distance-spell.wave_radius)/260),spell.WAVE_HALF*2)
		draw_set_transform(Vector2.ZERO)
	for pool in spell.pools:
		draw_set_transform(spell.to_global(pool.center),0,spell.FLOOR_SCALE*spell.global_scale)
		draw_circle(Vector2.ZERO,pool.radius,danger)
	draw_set_transform(Vector2.ZERO)
	if spell.time>=spell.CHARGE and spell.time<spell.CHARGE+spell.flight_time:
		draw_set_transform(spell.to_global(spell.target),0,spell.FLOOR_SCALE*spell.global_scale)
		var t: float = (spell.time-spell.CHARGE)/spell.flight_time
		draw_circle(Vector2.ZERO,spell.POOL_RADIUS,danger if owl.dev_mode else pulse(t))
		draw_set_transform(Vector2.ZERO)
		if owl.dev_mode and spell.altitude(t)<=spell.HEIGHT:
			draw_circle(spell.to_global(spell.ground(t)),spell.RADIUS*spell.global_scale.x,danger)
	for shot in spell.shots:
		var tint:=danger if owl.dev_mode else pulse((spell.clock-shot.start)/spell.seek_time)
		draw_circle(spell.to_global(shot.aim),spell.SEEK_RADIUS*spell.global_scale.x,tint)
		draw_set_transform(spell.to_global(shot.aim),0,spell.FLOOR_SCALE*spell.global_scale)
		draw_circle(Vector2.ZERO,spell.POOL_RADIUS/2,tint)
		draw_set_transform(Vector2.ZERO)

func _assassin_area(actor,tint:Color) -> void:
	if actor.assassin and actor.moves.kit:
		actor.moves.kit.floor_art(self,actor,tint if owl.show_danger() else Color.TRANSPARENT)
		return
	if actor.assassin:
		draw_set_transform(actor.position,0,Ground.SCALE*actor.scale)
		var moves=actor.moves
		if not owl.dev_mode:
			if moves.state==moves.State.ATT1_CHARGE:tint=pulse(moves.time/moves.WIND)
			if moves.state==moves.State.ATT2_CHARGE:tint=pulse(moves.time/moves.charge_time())
			if moves.state==moves.State.ATT3_CHARGE:tint=pulse(moves.time/moves.ATT3_WIND)
		moves.debug_area(actor,self,tint)
