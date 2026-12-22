extends Node2D

const Items:=preload("res://blessings.gd")
const Ground:=preload("res://floor_metric.gd")
const BASE_AURA_RADIUS:=96.0
const BASE_ORBIT_RADIUS:=49.0
const BASE_ROCK_RADIUS:=8.0
const ATTACKS_PER_ORBIT:=3.0
const AURA_CENTER:=Vector2(0,-8)
var rock_radius:float:
	get:return BASE_ROCK_RADIUS*p.reach
var orbit_radius:float:
	get:return BASE_ORBIT_RADIUS*p.reach
var aura_radius:float:
	get:return BASE_AURA_RADIUS*p.reach
const ROCK:=["..sss...","..wwss..",".swsssb.","swsbbsgb","ssbbaggb",".sbggbb.",".bbbbbb.","...bb..."]
const COLORS:={"s":"9695a3","b":"3a3148","w":"fff3cc","a":"ffcc52","g":"bf6335"}
var angle:=0.0
var charge:=0.0
var sniper_charge:=0.0
const SHOT_TIME:=0.18
const SHOT_WIDTH:=4.0
var glow:=0.0
var contacts: Array[Dictionary]=[]
var flash_time:=0.38
@onready var p:=get_parent()
@onready var court:Node=p.battlefield()

var fx:Array[Dictionary]=[]
var extra_cuts:=0
var cut_timer:=0.0
var trail_time:=0.0

func reset() -> void:
	fx.clear()
	links=0
	sniper_charge=0
	extra_cuts=0
	trail_time=0
	p.reprisal=false
	angle=0
	charge=0
	glow=0
	configure()
	hide()

func configure() -> void:
	var stacks: int=p.stack_count(Items.ROCKS)+p.stack_count(Items.HORIZON)
	contacts.clear()
	if stacks:
		for i in stacks+2:
			contacts.append({})
	if not p.stack_count(Items.AURA):
		charge=0
		glow=0
	queue_redraw()

func floor_point(i: int) -> Vector2:
	var a:=angle+i*TAU/contacts.size()
	return Vector2.from_angle(a)*orbit_radius*Ground.SCALE

func rock(i: int) -> Vector2:
	return (floor_point(i)+Vector2(0,-13+sin(angle*3.0+i)*3)).round()

const FIRE_TIME:=0.72

func phoenix_blast() -> void:
	fx.append({"at":p.position,"time":FIRE_TIME,"phoenix":true})
	show()
	queue_redraw()
	_strike(p.position-global_position,260,5.0,-1)

func _draw_phoenix(at:Vector2,time:float) -> void:
	var t:=floorf((FIRE_TIME-time)*18)/13.0
	var spread:=1-pow(1-minf(1,t*1.7),3)
	var fade:=1-smoothstep(0.34,1,t)
	draw_set_transform(at,0,Ground.SCALE)
	draw_circle(Vector2.ZERO,260*spread,Color(1,0.31,0.04,0.26*fade))
	for i in 3:
		var radius:=maxf(1,spread*260-i*13)
		draw_arc(Vector2.ZERO,radius,0,TAU,56,Color([Color("ff5630"),Color("ffbc38"),Color("fff5bd")][i],fade),7-i*2)
	draw_set_transform(Vector2.ZERO)
	for i in 60:
		var point:=at+Vector2.from_angle(i*2.4)*Ground.SCALE*spread*(74+i*37%181)
		point.y-=sin(t*PI)*(13+i*13%56)
		var size:=ceilf((3+i%5)*fade)
		draw_rect(Rect2(point.round(),Vector2(size,size*2)),Color("ff6622",fade))
		draw_rect(Rect2(point.round(),Vector2(size,size)),Color("fff7a2",fade))

func burst(point:Vector2,radius:float,power:float,color:Color) -> void:
	if power<=0 or not court.get_node("Dagger").taken or court.cleared:return
	fx.append({"at":point,"radius":radius,"color":color,"time":0.23})
	show()
	queue_redraw()
	_strike(point-global_position,radius,power,-1)

func trail(at:Vector2) -> void:
	if trail_time<=0:
		trail_time=0.14
		fx.append({"at":at,"radius":25.0,"color":Color("ff7b39"),"time":0.72,"burn":true,"hits":{}})

const ARC_LIFE:=0.105
var links:=0

func arc_flash(a:Vector2,b:Vector2) -> void:
	# Only the short-lived link is budgeted. Damage resolves separately.
	if links>=12 or a.distance_squared_to(b)<36:return
	links+=1
	fx.append({"at":a,"end":b,"time":ARC_LIFE,"link":true})
	show()
	queue_redraw()

func _effects(delta:float) -> void:
	trail_time=maxf(0,trail_time-delta)
	for i in range(fx.size()-1,-1,-1):
		var effect:=fx[i]
		effect.time-=delta
		if effect.time<=0:
			if effect.has("link"):links-=1
			fx.remove_at(i)
		elif effect.has("burn"):
			_strike(effect.at-global_position,effect.radius,p._total(Items.OVERDRIVE)/100,-1,effect.hits)
	if p.reprisal:
		p.reprisal=false
		burst(p.position,112*p.reach,p._total(Items.RETRIBUTION)/100,Color("c789ff"))
	if extra_cuts>0:
		cut_timer-=delta
		if cut_timer<=0:
			extra_cuts-=1
			cut_timer+=0.07
			burst(p.position+Vector2.UP*8,p.SLASH_RADIUS*p.reach,p._total(Items.BLENDER)/100,Color("fff7dc"))

func _sniper_tick(delta:float) -> void:
	var copies:int=p.stack_count(Items.SNIPER)
	if copies==0:return
	var interval:float=Items.bonus(Items.SNIPER)*p.attack_interval()/copies
	sniper_charge=minf(1,sniper_charge+delta/interval)
	if sniper_charge<1 or p.dash_left>0 or p.stun_left>0:return
	var target=p.axes.nearest(p.global_position,Items.SNIPER_RANGE)
	if target==null:return
	sniper_charge=0
	_fire_sniper(p.axes.aim_point(target))

func _fire_sniper(target:Vector2) -> void:
	var origin:=global_position+Vector2.UP*12
	var dir:=origin.direction_to(target)
	if dir.is_zero_approx():dir=p.last_direction
	# Range limits acquisition only. A shot keeps piercing to the arena edge.
	# Intersect the ray with the arena square in unprojected floor coordinates.
	var inverse:Transform2D=court.FLOOR.affine_inverse()
	var tile:Vector2=inverse*p.global_position
	var step:=inverse.basis_xform(dir)
	var distance:=INF
	for axis in 2:
		if not is_zero_approx(step[axis]):
			var edge:float=signf(step[axis])*court.arena_limit
			distance=minf(distance,(edge-tile[axis])/step[axis])
	var tip:=origin+dir*(maxf(0,distance)+24)
	var side:=dir.orthogonal()*SHOT_WIDTH
	fx.append({"at":origin,"tip":tip,"time":SHOT_TIME})
	p.sniper_impact(PackedVector2Array([origin-side,tip-side,tip+side,origin+side]))

func _draw_sniper(at:Vector2,tip:Vector2,time:float) -> void:
	var fade:=clampf(time/SHOT_TIME,0,1)
	var dir:=at.direction_to(tip)
	draw_line(at,tip,Color("ff8326",fade*0.34),SHOT_WIDTH*2)
	draw_line(at,tip,Color("ffce4a",fade),4)
	draw_line(at,tip,Color("fffce4",fade),2)
	for i in 4:
		var ray:=dir.rotated(i*PI/2)
		draw_line(at,at+ray*roundf(fade*(16 if i%2==0 else 8)),Color("fff4b1",fade),2)

func advance(delta: float) -> void:
	var stones: int=contacts.size()
	var aura: int=p.stack_count(Items.AURA)
	if not court.get_node("Dagger").taken or court.cleared:
		hide()
		return
	_effects(delta)
	if p.is_physics_processing() and not get_tree().paused:_sniper_tick(delta)
	if (stones+aura)==0 and fx.is_empty():
		hide()
		return
	show()
	queue_redraw()
	glow=maxf(0,glow-delta)
	if aura:
		# Distribute the pulses uniformly through the attack cycle.
		var interval: float=Items.bonus(Items.AURA)*p.attack_interval()/aura
		flash_time=minf(0.38,interval*0.86)
		charge+=delta/interval
		if charge>=1:
			var pulses:=floori(charge)
			charge-=pulses
			glow=flash_time
			_strike(AURA_CENTER,aura_radius,pulses/6.0,-1)
	if stones:
		if (court.waves.active or court.waves.mage_summons) and p.stack_count(Items.HORIZON):
			for mob in ([p.opponent] if p.opponent else court.waves.mobs):
				if p.opponent and mob.has_dodge_iframes():continue
				var dist:=Ground.distance(mob.position,p.position)
				if dist<orbit_radius+90 and dist>orbit_radius:
					var next:=Ground.advance(mob.position,p.position,minf(dist-orbit_radius,delta*p._total(Items.HORIZON)))
					mob.position=mob._bounded(next) if p.opponent else next
		# Subdivide fast turns so a rock cannot skip an enemy between frames.
		var turn:float=delta*TAU/(ATTACKS_PER_ORBIT*p.attack_interval())
		var steps:=maxi(1,ceili(turn*orbit_radius/rock_radius))
		for step in steps:
			angle=fmod(angle+turn/steps,TAU)
			for i in contacts.size():
				if not p.is_physics_processing() or get_tree().paused:return
				_strike(rock(i),rock_radius,1.0/Items.bonus(Items.ROCKS),i)

# Sweep the full path between ticks so even long upgraded dashes cannot skip a target.
func meteor(start:Vector2,finish:Vector2,power:float,seen:Dictionary) -> void:
	var center:=(start+finish)*0.5+Vector2.UP*6
	var span:=(finish-start)/Ground.SCALE
	var radius:=span.length()*0.5+11
	var arc:=PackedVector2Array()
	for i in 20:
		var ray:=Vector2.from_angle(i*TAU/20)
		var end:=span*0.5 if ray.dot(span)>=0 else -span*0.5
		arc.append(center+(end+ray*11)*Ground.SCALE)
	_strike(center-global_position,radius,power,-1,seen,arc)

func _strike(center: Vector2,radius: float,power: float,index: int,seen:Dictionary={},arc:=PackedVector2Array()) -> void:
	# Waves reserves zero power for direct player slashes.
	if power<=0:return
	var previous: Dictionary=contacts[index] if index>=0 else seen
	var now: Dictionary={}
	if index>=0:
		contacts[index]=now
	var steps:=12 if index>=0 else 48
	if arc.is_empty():
		for j in steps:
			var offset:=Vector2.from_angle(j*TAU/steps)*radius
			arc.append(global_position+center+(offset if index>=0 else offset*Ground.SCALE))
	if p.opponent:
		if p.touches(arc):
			now[p.opponent]=true
			if not previous.has(p.opponent):p.strike(p.damage*power,true,power)
		if index<0:seen.merge(now)
		return
	if court.waves.active or court.waves.mage_summons:
		court.waves.slash(arc,power,previous,now,global_position+center,radius)
		if index<0:seen.merge(now)
		if court.waves.active:return
	var amount: float=p.damage*power
	if court.in_branch():
		var crow:=court.get_node("Route/Crow")
		var other=crow.partner()
		if other and crow._overlaps(arc,other.global_position):
			now[other]=true
			if not previous.has(other):
				previous[other]=true
				var hp:float=other.health
				other.set_hp(hp-amount*p.relic.multiplier(other))
				p.report_hit(other,hp-other.health,85,true)
		if crow.health>0 and crow._overlaps(arc,crow.global_position):
			now[crow]=true
			if not previous.has(crow):
				previous[crow]=true
				var before: float=crow.health
				crow.set_hp(crow.health-amount*p.relic.multiplier(crow))
				p.report_hit(crow,before-crow.health,142 if crow.assassin else 85,true)
				court.get_node("HUD/Bars").queue_redraw()
	elif court.guard_active():
		var guard:=court.get_node("Guard")
		if guard.overlaps(arc):
			now[guard]=true
			if not previous.has(guard):
				previous[guard]=true
				var before: float=guard.health
				guard.set_hp(guard.health-amount*p.relic.multiplier(guard))
				p.report_hit(guard,before-guard.health,98,true)
	elif court.room==court.Room.ARENA:
		var owl:=court.get_node("Owl")
		var box: Rect2=owl.leg_box()
		var legs:=PackedVector2Array([box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)])
		if not Geometry2D.intersect_polygons(arc,legs).is_empty():
			now[owl]=true
			if not previous.has(owl):
				previous[owl]=true
				var before: float=owl.health
				owl.take_hit(amount*p.relic.multiplier(owl))
				p.report_hit(owl,before-owl.health,145+owl.lift,true)

func _draw() -> void:
	for effect in fx:
		var at:Vector2=effect.at-global_position
		if effect.has("tip"):
			_draw_sniper(at,effect.tip-global_position,effect.time)
			continue
		if effect.has("phoenix"):
			_draw_phoenix(at,effect.time)
			continue
		if effect.has("end"):
			var origin:=at+Vector2.UP*14
			var span:Vector2=effect.end-effect.at
			var bend:=span.orthogonal().normalized()*minf(3,span.length()*0.07)
			var ink:=Color("ff7370" if effect.has("red") else "f4da94")
			ink.a=0.62*minf(1,effect.time/ARC_LIFE)
			draw_polyline([origin,origin+span*0.38+bend,origin+span*0.58-bend,origin+span],ink,1)
			continue
		var fade:=minf(1,effect.time/0.23)
		draw_set_transform(at,0,Ground.SCALE)
		if effect.has("burn"):
			draw_circle(Vector2.ZERO,effect.radius,Color(effect.color,0.35*fade))
			for j in 5:
				draw_rect(Rect2(j*8-18,-4-(j%2)*8,5,10),Color("ffbc59",fade))
		else:
			draw_arc(Vector2.ZERO,effect.radius*(1.0-fade*fade),0,TAU,36,Color(effect.color,fade),4)
		draw_set_transform(Vector2.ZERO)
	if p.stack_count(Items.AURA):
		draw_set_transform(AURA_CENTER,0,Ground.SCALE)
		var fade:=minf(1,glow/flash_time)
		var radius:=aura_radius
		draw_circle(Vector2.ZERO,radius,Color(0.08,0.36,1,0.04+0.25*fade))
		draw_arc(Vector2.ZERO,radius,0,TAU,49,Color(0.2,0.56,1,0.3+0.7*fade),2)
		draw_arc(Vector2.ZERO,radius-3,-PI/2,charge*TAU-PI/2,49,Color("68d8ffba"),2)
		if glow>0:
			draw_arc(Vector2.ZERO,radius*(1-fade*fade),0,TAU,49,Color(0.45,0.88,1,fade),4)
		draw_set_transform(Vector2.ZERO)
	if not contacts.is_empty():
		var size_scale:=Vector2.ONE*(rock_radius/BASE_ROCK_RADIUS)
		for i in contacts.size():
			var at:=rock(i)
			var floor_at:=floor_point(i).round()
			draw_rect(Rect2(floor_at-Vector2(5,1)*size_scale,Vector2(10,3)*size_scale),Color("100f2088"))
			draw_set_transform(at,0,size_scale)
			for y in ROCK.size():
				for x in 8:
					var key: String=ROCK[y][x]
					if key!=".":
						draw_rect(Rect2(Vector2(x-4,y-4)*2,Vector2(2,2)),Color(COLORS[key]))
			draw_set_transform(Vector2.ZERO)
			if court.get_node("Owl").dev_mode:
				draw_arc(at,rock_radius,0,TAU,12,Color("ffbb57"),1)
