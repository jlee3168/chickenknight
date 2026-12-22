extends "res://wave_mob.gd"

var shadow:=false
var fighter

func configure(p,double:bool,point:Vector2,source:int) -> void:
	shadow=double
	setup(0 if shadow else 2,point)
	max_hp=p.max_health
	hp=max_hp
	if shadow:
		# The player script also loads the wave system. Instantiate it only
		# for this event, after the arena and player are ready.
		fighter=load("res://mirror_fighter.gd").new()
		fighter.prepare(p,source)
		fighter.position=position
		add_child(fighter)
	else:
		scale=Vector2.ONE*1.35
		self_modulate=Color("ff7660")

func scale_for(stage:int,minute:int) -> void:
	if shadow:return
	super.scale_for(stage,minute)
	hp*=5
	max_hp*=5
	walk_speed*=1.85
	attack_rate*=1.35

func take_hit(amount:float,source:Vector2,push_scale:=1.0,bleed:=false,lethal:=false) -> void:
	if not shadow:
		super.take_hit(amount,source,push_scale,bleed,lethal)
		return
	if lethal:
		fighter.health=0
	else:
		if not bleed and fighter.evaded_boss_attack():return
		fighter.absorb_damage(amount)
		if fighter.health<=0 and fighter.revive():
			hp=fighter.health
			return
	if fighter.health<hp:
		super.take_hit(hp-fighter.health,source,push_scale,bleed)
	if hp<=0:
		fighter.axes.reset()
		fighter.orbit.reset()
		fighter.trail.hide()
		fighter.ghost.hide()
		fighter._ground()
		fighter.slash_left=0
		fighter.get_node("Slash").hide()
		fighter.move(Vector2.ZERO,0)
	queue_redraw()

func advance(waves,delta:float,on_screen:bool) -> void:
	if not shadow:
		super.advance(waves,delta,on_screen)
		return
	age+=delta
	if mode==Mode.ARRIVE:
		if age>=0.75:enter(Mode.WALK)
		queue_redraw()
		return
	if hurt>0:_flinch(delta)
	fighter.position=position
	fighter.tick(delta)
	hp=fighter.health
	max_hp=fighter.max_health
	if fighter.dash_left>0:
		position=fighter.position
		queue_redraw()
		return
	var gap:Vector2=(waves.player.position-position)/Ground.SCALE
	if waves.court.descent.visible and not waves.court.descent.layout.clear_line(position,waves.player.position):
		var waypoint:Vector2=waves.court.descent.layout.waypoint(position,waves.player.position)
		fighter.move(((waypoint-position)/Ground.SCALE).normalized()*Ground.SCALE,delta*waves.move_rate)
		position=fighter.position
		queue_redraw()
		return
	var reach:float=fighter.Birds.AXE_RANGE if fighter.bird==fighter.Birds.OWLET else fighter.SLASH_RADIUS*fighter.reach
	var motion:=Vector2.ZERO
	if mode==Mode.WALK and hurt<=0:
		if gap.length()<=reach and fighter.cooldown<=0.18:
			enter(Mode.LOAD)
		elif gap.length()>reach*0.8:
			motion=gap.normalized()*Ground.SCALE
	elif mode==Mode.LOAD:
		if age>=minf(0.18,0.65*fighter.attack_interval()) and fighter.cooldown<=0:
			fighter._slash(gap.normalized()*Ground.SCALE)
			enter(Mode.SWING)
	elif mode==Mode.SWING and age>=minf(0.16,fighter.attack_interval()*0.35):
		enter(Mode.WALK)
	if absf(gap.x)>1:fighter.facing_right=gap.x>0
	if mode!=Mode.WALK or not fighter.try_dash(gap):
		fighter.move(motion,delta*waves.move_rate)
	position=fighter.position
	if fighter.slash_left>0 and not fighter.slash_hit:fighter._check_slash()
	queue_redraw()

func _draw() -> void:
	if not shadow:
		super._draw()
		if hp>0 and mode!=Mode.ARRIVE:
			draw_set_transform(Vector2.ZERO)
			draw_line(Vector2(-11,-50),Vector2(11,-50),Color("ffbd4c"),3)
		return
	if hp<=0:
		modulate.a=1-smoothstep(0,1,age)
		return
	var ranged:bool=fighter.bird==fighter.Birds.OWLET
	var reach:float=fighter.SLASH_RADIUS*fighter.reach
	fighter.modulate=Color(1.8,1.2,1.6) if hurt>0 else Color.WHITE
	if mode==Mode.LOAD and ranged:
		draw_dashed_line(Vector2.UP*16,to_local(fighter.opponent.global_position)+Vector2.UP*10,Color("dc64ffbb"),2,6)
	elif mode==Mode.ARRIVE or (mode==Mode.LOAD and not ranged):
		draw_set_transform(Vector2.UP*10,0,Ground.SCALE)
		draw_circle(Vector2.ZERO,reach,Color("dc64ff66"))
		draw_arc(Vector2.ZERO,reach,0,TAU,40,Color("ffc3ff"),1)
		draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-15,-44,30,4),INK)
	draw_rect(Rect2(-15,-43,30*hp/max_hp,2),Color("e979ff"))
	if fighter.shield>0:
		draw_rect(Rect2(-15,-46,30*fighter.shield/fighter.max_shield,2),Color("88deff"))
	if get_parent().court.get_node("Owl").dev_mode:
		draw_rect(box(),Color.MAGENTA,false,1)
