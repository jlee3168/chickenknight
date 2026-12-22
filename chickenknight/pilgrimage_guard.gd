extends "res://wave_mob.gd"

const Arms:=preload("res://pilgrimage_arms.gd")
var trial
var aware:=false
var posture:=0.0
var capacity:=35.0
var opening:=0.0
var quiet:=0.0
var pinned:=false

func deploy(controller,type:int,at:Vector2,side:int):
	trial=controller
	attack_warnings=false
	setup(type,at)
	facing=side
	max_hp=86 if kind==2 else 54
	hp=max_hp
	capacity=55 if kind==2 else 32
	attack_damage=29 if kind==2 else 17
	walk_speed=61 if kind==2 else 84
	enter(Mode.WALK)

func break_guard():
	aware=true
	opening=1.65
	posture=capacity
	hurt=0
	enter(Mode.REST)

func trial_hit(amount:float,force:float,passive:=false):
	if hp<=0:return
	var before:=hp
	aware=true
	quiet=0
	take_hit(amount,trial.p.position,0.45)
	if hp>0:
		if opening<=0:
			posture+=force
			if posture>=capacity:break_guard()
			elif mode==Mode.LOAD and force>=24:enter(Mode.REST)
		else:posture=capacity
	trial.p.report_hit(self,before-hp,status_height(),passive)
	if hp<=0:trial.check_clear()

func tick(dt:float):
	if hp<=0:
		if fall(dt):hide()
		return
	queue_redraw()
	if pinned:return
	if hurt>0:_flinch(dt)
	if opening>0:
		opening=maxf(0,opening-dt)
		if opening==0:
			posture=0
			enter(Mode.WALK)
		return
	quiet+=dt
	if quiet>1.6:posture=maxf(0,posture-dt*10)
	var gap:Vector2=(trial.p.position-position)/Ground.SCALE
	var d:=gap.length()
	if not aware:
		aware=(d<200 and gap.normalized().x*facing>0.15) or (trial.sprinting and d<170)
	if not aware or trial.p.relic.allies.has(self):return
	age+=dt
	z_index=2 if position.y>trial.p.position.y else 0
	match mode:
		Mode.WALK:
			facing=1 if gap.x>=0 else -1
			if d<REACH[kind]*0.87:
				aim=gap.angle()
				begin_attack(d)
			else:
				step+=10*dt
				position+=gap.normalized()*Ground.SCALE*walk_speed*dt
		Mode.LOAD:
			if age<wind_time()*0.53:
				aim=gap.angle()
				facing=1 if gap.x>=0 else -1
			if age>=wind_time():
				enter(Mode.SWING)
				if Geometry2D.is_point_in_polygon(trial.p.position-position,sector()):
					trial.incoming(self)
		Mode.SWING:
			if age>=0.18:enter(Mode.REST)
		Mode.REST:
			if age>=0.83:enter(Mode.WALK)

func draw_trial_weapon(grip:Vector2,angle:float,length:float):
	Arms.wield(self,4 if kind==2 else 1,grip,angle,maxf(length,26 if kind==2 else 16))

func _draw():
	super._draw()
	if hp<=0:return
	draw_set_transform(Vector2.ZERO)
	var top:=-status_height()
	draw_rect(Rect2(-14,top,28,4),INK)
	draw_rect(Rect2(-13,top+1,26*posture/capacity,2),Color("ffcc65"))
	if opening>0:
		draw_arc(Vector2(0,top-9),5,-PI/2,-PI/2+TAU*opening/1.65,20,Color("ffe185"),2)
		draw_circle(Vector2(0,top-9),2,Color.WHITE)
	if trial.locked==self:
		var at:=Vector2(0,-status_height()*0.46)
		draw_circle(at,6,INK,false,3)
		draw_circle(at,6,Color("fff3b9"),false,1)
		draw_circle(at,2,Color.WHITE)
