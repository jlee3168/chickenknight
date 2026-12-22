extends Node2D

const Lightning:=preload("res://lightning_fx.gd")

const E:=preload("res://event_catalog.gd")
const Items:=preload("res://blessings.gd")
const Ground:=preload("res://floor_metric.gd")
const Rival:=preload("res://event_rival.gd")
const Axe:=preload("res://crescent.png")
var id:=-1
var plan:=Vector2i(-1,-1)
var spent:={}
var rng:=RandomNumberGenerator.new()
var age:=0.0
var next:=0.0
var duration:=0.0
var altar:=Vector2.ZERO
var wind:=Vector2.ZERO
var drops:Array[Dictionary]=[]
var marks:Array[Dictionary]=[]
var extras:Array[Node2D]=[]
var awakened:Array[Node2D]=[]
var graves:Array[Dictionary]=[]
var rain:Array[Node2D]=[]
var priest:Node2D
var hud
@onready var w=get_parent()
@onready var p=w.player
@onready var court=w.court

func begin() -> void:
	plan=E.schedule(w.run_seed,court.stage)
	if spent.has(court.stage) or plan.y<w.clock:plan.x=-1
	graves.clear()

func force(index:int) -> void:
	if w.active and court.get_node("Owl").dev_mode and not court.get_node("Route").intro and not get_tree().paused:
		if index==E.NAMES.size():stop()
		else:start(index)

func stop() -> void:
	if id==E.AWAKEN:
		for unit in awakened:
			if unit.summoned():
				unit.position=unit.get_meta("pedestal")
				unit.enter(unit.State.STATUE)
				unit.queue_redraw()
	if id==E.GOLD:
		for mob in w.mobs:mob.self_modulate=Color.WHITE
	for chest in rain:
		w.chests.erase(chest)
		if w.nearby_chest==chest:w.nearby_chest=null
		chest.queue_free()
	for mob in extras:
		if is_instance_valid(mob) and mob in w.mobs:
			w.mobs.erase(mob)
			mob.queue_free()
	if is_instance_valid(priest):priest.queue_free()
	priest=null
	rain.clear()
	extras.clear()
	awakened.clear()
	marks.clear()
	wind=Vector2.ZERO
	id=-1
	queue_redraw()
	if hud:hud.queue_redraw()

func reset() -> void:
	stop()
	drops.clear()
	graves.clear()
	plan=Vector2i(-1,-1)

func spawn_at(distance:float) -> Vector2:
	var at:Vector2
	for attempt in 12:
		at=court.constrain(p.position+Vector2.from_angle(rng.randf()*TAU)*Ground.SCALE*distance)
		if Ground.distance(at,p.position)>distance*0.72 and not w.occupied(at):break
	return at

func start(index:int) -> void:
	stop()
	hud=court.get_node("HUD/Bars")
	id=index
	spent[court.stage]=true
	plan.x=-1
	age=0
	next=0
	duration=E.LENGTH[id]
	rng.seed=hash([w.run_seed,court.stage,"encounter",id])
	p.evolutions.discover("events",str(id))
	match id:
		E.AWAKEN:
			for unit in w.soldiers:
				if unit.kind==0 and unit.state==unit.State.STATUE:
					unit.set_meta("pedestal",unit.position)
					unit.activate()
					awakened.append(unit)
		E.SACRIFICE:altar=spawn_at(106)
		E.HUNT,E.DOUBLE:
			var mob:=Rival.new()
			mob.configure(p,id==E.DOUBLE,spawn_at(228),rng.randi())
			add_extra(mob)
			p.evolutions.discover("foes","double" if mob.shadow else "hunter")
		E.DIVINE:
			priest=preload("res://dove_priest.gd").new()
			priest.name="VisitingPriest"
			court.add_child(priest)
			priest.arena=true
			priest.show()
			p.evolutions.discover("foes","priest")
		E.MIST:
			for grave in graves:raise_spirit(grave)
			graves.clear()
		E.GOLD:
			for mob in w.mobs:mob.self_modulate=Color(1.9,1.32,0.36)
	hud.queue_redraw()

func add_extra(mob) -> void:
	mob.scale_for(court.stage,w.minute)
	w.mobs.append(mob)
	w.add_child(mob)
	extras.append(mob)

func raise_spirit(grave:Dictionary) -> void:
	var spirit=w.Mob.new()
	spirit.setup(grave.kind,grave.at)
	add_extra(spirit)
	spirit.hp*=0.5
	spirit.self_modulate=Color(0.45,1.4,1.6,0.6)
	p.evolutions.discover("foes","spirit")

func kill(mob) -> void:
	if mob in extras:return
	var grave:={"at":mob.position,"kind":mob.kind}
	if id==E.MIST:raise_spirit(grave)
	else:
		graves.append(grave)
		if graves.size()>48:graves.pop_front()

func reward(at:Vector2) -> void:
	if id==E.GOLD and rng.randf()<0.06:
		var pools:Array=p.evolutions.drop_pools(p)
		pools[Items.Tier.EVOLVED].clear()
		var weights:=Items.odds(p.luck,false,false,pools,-1,p.collected)
		var tier:=0
		var roll:=rng.randf()*100
		while tier<Items.Tier.MYTHIC and roll>=weights[tier]:
			roll-=weights[tier]
			tier+=1
		if pools[tier].is_empty():return
		drops.append({"at":at,"item":item_for(tier)})

func item_for(tier:int) -> int:
	var ids:Array[int]=[]
	for i in Items.ordered_ids():
		if Items.RARITY[i]==tier and p.evolutions.enabled(i) and p.can_receive(i):ids.append(i)
	return ids[rng.randi_range(0,ids.size()-1)] if not ids.is_empty() else -1

func altar_tier() -> int:
	return Items.Tier.RARE if p.evolutions.drop_pools(p)[Items.Tier.LEGENDARY].is_empty() else Items.Tier.LEGENDARY

func near_altar() -> bool:
	return id==E.SACRIFICE and Ground.distance(p.position,altar)<66 and not p.evolutions.drop_pools(p)[altar_tier()].is_empty()

func _award(prize:int) -> void:
	if p.inventory_full():hud.exchange.open(prize)
	else:p.grant(prize)

func sacrifice() -> void:
	var prize:=item_for(altar_tier())
	if prize<0:return
	p.sacrifice(p.health*0.4)
	_award(prize)
	stop()

# Only natural completion awards a level. Reset, death and dev skips use stop().
func finish() -> void:
	var completed:=id
	stop()
	if completed in E.HOSTILE and w.active and p.health>0 and not court.gauntlet:
		w.level_up(E.NAMES[completed])

func advance(delta:float) -> void:
	if plan.x>=0 and w.clock>=plan.y:start(plan.x)
	for i in range(drops.size()-1,-1,-1):
		if Ground.distance(p.position,drops[i].at)<36:
			var prize:int=drops[i].item
			if not p.can_receive(prize):prize=item_for(Items.RARITY[prize])
			drops.remove_at(i)
			queue_redraw()
			if prize>=0:_award(prize)
			if get_tree().paused:return
	if id<0:return
	age+=delta
	if duration>0 and age>=duration:
		finish()
		return
	if id in [E.HUNT,E.DOUBLE] and (not is_instance_valid(extras[0]) or extras[0].hp<=0):
		finish()
		return
	if id==E.AWAKEN and age>2 and not awakened.any(func(unit):return unit.summoned()):
		finish()
		return
	if age>=next:cast()
	if id==E.WIND:
		p._displace(wind*delta)
		for m in w.mobs:m.position=court.constrain(m.position+wind*delta)
		for shot in w.arrows:shot.point+=wind*delta
	if id==E.DIVINE:
		priest.position=court.house.outside(court.constrain(p.position+Vector2(-90,-42)),17)
		priest.clock=4+age
		priest.queue_redraw()
	for i in range(marks.size()-1,-1,-1):
		var m:=marks[i]
		m.t+=delta
		var gap:Vector2=(p.position-m.at)/Ground.SCALE
		if m.t>=m.delay and not m.hit:
			match id:
				E.ARROWS:
					if gap.length()<=44:w.damage(14)
					m.hit=true
				E.PLAGUE:
					if gap.length()<=pool(m):w.damage(8)
				E.DIVINE:
					for j in range(w.mobs.size()-1,-1,-1):
						if Ground.distance(w.mobs[j].position,m.at)<96:w._hit_mob(j,24)
					m.hit=true
				E.STAMPEDE:
					if absf(gap.y)<24 and absf(gap.x)<20:w.damage(18)
					m.at.x+=m.dir*delta*330
				E.JUDGMENT:
					if absf(gap.cross(m.dir))<24 and absf(gap.dot(m.dir))<650:w.damage(22)
				E.TREASURE:
					var chest=w.Chest.new()
					chest.position=m.at
					w.chests.append(chest)
					rain.append(chest)
					w.add_child(chest)
					m.hit=true
		if m.t>=m.end:marks.remove_at(i)
	hud.queue_redraw()
	queue_redraw()

func pool(m:Dictionary) -> float:
	return 20+68*smoothstep(0,4,m.t)

func mark(at:Vector2,delay:float,life:float,dir=null) -> void:
	marks.append({"at":at,"delay":delay,"end":delay+life,"t":0.0,"hit":false,"dir":dir})

func cast() -> void:
	next=age+1
	match id:
		E.ARROWS:
			next=age+1.45
			mark(p.position,0.92,0.26)
			for i in 9:mark(spawn_at(rng.randf_range(60,330)),1+i*0.045,0.26)
		E.PLAGUE:
			mark(spawn_at(95),0.5,9)
			if marks.size()>2:mark(court.constrain(marks[-2].at+Vector2.from_angle(rng.randf()*TAU)*Ground.SCALE*80),0.6,5)
		E.STAMPEDE:
			next=age+3.5
			var side:=1 if int(age/3.5)%2==0 else -1
			var gap:=rng.randi_range(-2,2)
			for i in range(-7,8):
				if i!=gap:mark(p.position+Vector2(-side*425,i*24),0.85,2.65,side)
			p.evolutions.discover("foes","guard")
		E.DIVINE:
			var closest:=370.0
			var at:Vector2=p.position
			for m in w.mobs:
				var d:=Ground.distance(m.position,p.position)
				if d<closest:
					closest=d
					at=m.position
			if closest<370:mark(at,0.24,0.32)
		E.TREASURE:
			next=age+2.1
			if duration-age>2:mark(spawn_at(rng.randf_range(90,280)),0.75,0.1)
		E.WIND:
			next=age+2.5
			wind=Vector2.from_angle(rng.randf()*TAU)*Ground.SCALE*100
		E.JUDGMENT:
			next=age+2.4
			var angle:=rng.randf()*PI
			for i in 3:mark(p.position,1.15+i*0.24,0.25,Vector2.from_angle(angle+i*PI/3))

func _draw() -> void:
	for d in drops:
		draw_circle(d.at,19,Color("ffcd5855"))
		draw_texture_rect(Items.icon(d.item),Rect2(d.at-Vector2(12,18),Vector2(24,24)),false)
	if id<0:return
	var ink:=Color(E.INKS[id])
	if id==E.SACRIFICE:
		draw_rect(Rect2(altar-Vector2(19,16),Vector2(38,22)),Color("21162b"))
		draw_rect(Rect2(altar-Vector2(24,20),Vector2(48,6)),ink)
		E.emblem(self,altar+Vector2(0,-34+sin(age*4)*3),id,3,ink)
	if id==E.WIND:
		for j in 40:
			var point:Vector2=p.position+Vector2(posmod(j*189,850)-425,posmod(j*89,470)-235)+wind*(fmod(age+j*0.35,2)-1)
			draw_line(point,point+wind*0.27,Color(ink,0.65),1)
	for m in marks:
		var at:Vector2=m.at
		var t:float=minf(1,m.t/m.delay)
		var warning:=Color("ff394a",0.2+t*0.46)
		draw_set_transform(at,0,Ground.SCALE)
		match id:
			E.PLAGUE,E.ARROWS,E.DIVINE,E.TREASURE:
				var radius:=pool(m) if id==E.PLAGUE else (96.0 if id==E.DIVINE else 44.0)
				draw_circle(Vector2.ZERO,radius,warning if id==E.ARROWS else Color(ink,0.4))
				draw_circle(Vector2.ZERO,radius,ink,false,2)
				draw_set_transform(at)
				if id==E.ARROWS:
					var tip:=Vector2(0,-145*(1-t))
					draw_line(tip+Vector2(7,-30),tip,Color("ffe2a0"),2)
					draw_colored_polygon([tip+Vector2(-4,-8),tip+Vector2(4,-7),tip],Color.WHITE)
				if id==E.DIVINE and t>=1:
					Lightning.strike(self,Vector2.ZERO,floori(t*14),1,ink)
				if id==E.TREASURE and t<1:E.emblem(self,Vector2.UP*184*(1-t),id,4,ink)
			E.STAMPEDE:
				if t<1:draw_line(Vector2.ZERO,Vector2(m.dir*860,0),warning,21)
				else:
					draw_set_transform(at,0,Vector2(m.dir,1))
					draw_texture_rect(w.Mob.sheets[0],Rect2(-16,-32,32,32),false)
					draw_line(Vector2(-8,-14),Vector2(-38,-16),ink,2)
			E.JUDGMENT:
				draw_line(m.dir*-650,m.dir*650,warning if t<1 else ink,48)
				draw_line(m.dir*-650,m.dir*650,Color.WHITE,3 if t<1 else 10)
				draw_set_transform(at-m.dir*245*Ground.SCALE,m.dir.angle())
				draw_texture_rect(Axe,Rect2(-52,-33,104,66),false)
	draw_set_transform(Vector2.ZERO)

func overlay(layer:Control) -> void:
	if id<0:return
	var ink:=Color(E.INKS[id])
	var mid:=layer.size/2
	if id==E.ECLIPSE:
		var eye:=mid+Vector2(0,12) # Wave camera follows 30 px above the feet.
		# Scanlines leave the centre transparent even on very wide displays.
		for i in 5:
			var radius:=92+i*9
			var shadow:=Color(0.016,0.012,0.036,0.52)
			var top:=roundf(eye.y)-radius
			var bottom:=roundf(eye.y)+radius
			layer.draw_rect(Rect2(0,0,layer.size.x,maxf(0,top)),shadow)
			layer.draw_rect(Rect2(0,bottom,layer.size.x,maxf(0,layer.size.y-bottom)),shadow)
			for y in range(-radius,radius,2):
				var span:=roundf(sqrt(radius*radius-y*y))
				layer.draw_rect(Rect2(0,top+radius+y,maxf(0,eye.x-span),2),shadow)
				layer.draw_rect(Rect2(eye.x+span,top+radius+y,maxf(0,layer.size.x-eye.x-span),2),shadow)
	else:
		layer.draw_rect(Rect2(Vector2.ZERO,layer.size),Color(ink,0.11 if id==E.BLOOD else 0.04))
	var pos:=Vector2(mid.x-100,92 if self==w.twin_event else 55)
	layer.draw_rect(Rect2(pos,Vector2(200,32)),Color("150f20e8"))
	E.emblem(layer,pos+Vector2(17,16),id,2,ink)
	preload("res://status_icons.gd").dial(layer,pos+Vector2(17,16),age/duration if duration>0 else -1.0,ink,13)
	layer.draw_string(ThemeDB.fallback_font,pos+Vector2(36,21),E.NAMES[id],HORIZONTAL_ALIGNMENT_LEFT,164,14,ink)
	if age<2.1 and self!=w.twin_event:layer._wave_title(E.NAMES[id],age,2.1)
	if near_altar():
		layer.draw_rect(Rect2(mid+Vector2(-152,108),Vector2(304,29)),Color("150f20ed"))
		layer._text("[ E ]   Offer 40% HP for a %s blessing"%Items.TIERS[altar_tier()],mid+Vector2(-141,128),13)
