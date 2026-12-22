extends Node2D
const Units:=preload("res://combat_units.gd")
const B:=preload("res://patron_book.gd")
const G:=preload("res://floor_metric.gd")
const Menu:=preload("res://patron_menu.gd")
const FX:=preload("res://patron_fx.gd")
const GIFT_DURATION:=0.88
var gift_time:=0.0
var gift_ids:=[]
var flares:=[]
var finishes:=[]
var damage_source:=-1
var menu:=Menu.new()
var dev:=preload("res://dev_patrons.gd").new()
var rng:=RandomNumberGenerator.new()
var sworn:Array[int]=[]
var slots:=[-1,-1,-1,-1]
var powers:={}
const ELEMENTS:={B.STORM:"Lightning",B.ROT:"Poison",B.ICE:"Chill",B.FIRE:"Burn",B.BLOOD:"Bleed"}
var infusions:={}

func independent(i:int,k:int) -> bool:
	return k==0 and ELEMENTS.has(i)

func refresh_infusions() -> void:
	infusions.clear()
	for i in ELEMENTS:
		var strength:=power(i,0)
		for k in range(1,4):
			strength=maxf(strength,power(i,k))
		if strength>0:infusions[i]=strength

func infusion_names() -> String:
	var names:=PackedStringArray()
	for i in infusions:names.append(ELEMENTS[i])
	return " + ".join(names)

var pairs:={}
var shrines:=[]
var offered:={}
var effects:=[]
# Timed overflow keeps its combat schedule without taking a visible slot.
var hidden_zones:Array[Dictionary]=[]
# FIFO of due pulses. Large overlapping explosions can otherwise spend
# an entire frame resolving several hundred contacts on the same tick.
var due:Array[Dictionary]=[]
var contacts_left:=0
var direct_hits:=0
const FX_LIMIT:=180
const STATUS_BATCH:=48
const CONTACTS_PER_TICK:=88
var states:={}
var timers:={}
var voice:=-1
var cuts:=0
var bolts:=0
var blood:=0
var shield:=0.0
var decoy:=Vector2.ZERO
var picked_stage:=-1
var revived:=false
var stance:=0
var now:=0.0
var enabled:=false
var techniques:=preload("res://patron_techniques.gd").new()

func gift(i:int,k:int) -> Array:
	return B.GIFTS[i][k] if c.descent.enabled else B.gift(i,k)
@onready var c:=get_parent()
@onready var p:=c.get_node("Player")

func _ready() -> void:
	techniques.setup(self)
	var layer:=CanvasLayer.new()
	layer.layer=32
	add_child(layer)
	layer.add_child(menu)
	menu.system=self
	layer.add_child(dev)
	dev.system=self
	z_index=3

func new_run() -> void:
	enabled=not c.gauntlet
	rng.seed=hash([c.waves.run_seed,"chapel"])
	sworn.clear()
	slots.fill(-1)
	powers.clear()
	infusions.clear()
	pairs.clear()
	offered.clear()
	cuts=0
	bolts=0
	blood=0
	picked_stage=-1
	clear_stage()
	channel(-1)

func clear_stage() -> void:
	techniques.active.clear()
	menu.snapshots.clear()
	if picked_stage!=c.stage:
		picked_stage=c.stage
		revived=false
	shrines.clear()
	flares.clear()
	finishes.clear()
	gift_time=0
	effects.clear()
	hidden_zones.clear()
	due.clear()
	direct_hits=0
	states.clear()
	timers.clear()
	shield=0
	queue_redraw()

func channel(i:int) -> void:
	voice=i
	c.get_node("Priest").queue_redraw()
	c.get_node("Dungeon").modulate=Color.WHITE if i<0 or c.stage!=0 else Color.WHITE.lerp(B.tint(i),0.45)
	queue_redraw()

func has(i:int,k:int) -> bool:return powers.has(i*7+k)
func power(i:int,k:int) -> float:return powers.get(i*7+k,0.0)
func slot(k:int) -> float:return power(slots[k],k)
func ready(key:String) -> bool:return timers.get(key,0.0)<=now

func pool() -> Array:
	if sworn.size()>=4:return sworn.duplicate()
	return range(9)

func take(list:Array):
	return list.pop_at(rng.randi_range(0,list.size()-1))

func options(i:int,premium:bool) -> Array:
	var choices:=[]
	var ordinary:=[]
	for k in 6:
		if not has(i,k):ordinary.append(k)
	var bonus:=clampf(p.luck/500.0,0,0.12)+(0.12 if premium else 0.0)
	var roll:=rng.randf()
	if (slots.has(i) or has(i,0)) and has(i,4) and has(i,5) and not has(i,6) and B.unlocked(p.evolutions,i) and roll<0.03+bonus*0.4:
		choices.append([i,6,3,-1])
	var combos:=[]
	for j in B.PAIRS.size():
		var pair:Array=B.PAIRS[j]
		if i in [pair[0],pair[1]] and sworn.has(pair[0]) and sworn.has(pair[1]) and not pairs.has(j):combos.append(j)
	if not combos.is_empty() and (rng.randf()<0.06+bonus or ordinary.size()<3):
		choices.append([i,7,4,take(combos)])
	if c.descent.enabled and choices.size()<3:
		var known:=[]
		for k in 6:
			if has(i,k):known.append(k)
		if not known.is_empty():choices.append([i,take(known),2,-1])
	# Guarantee a technique choice while both triggers are unfilled.
	if not c.descent.enabled and slots[1]<0 and slots[2]<0 and choices.size()<3:
		var first:=rng.randi_range(1,2)
		ordinary.erase(first)
		roll=rng.randf()
		choices.append([i,first,2 if roll<0.1+bonus else 1 if roll<0.35+bonus else 0,-1])
	while choices.size()<3 and not ordinary.is_empty():
		var k:int=take(ordinary)
		roll=rng.randf()
		choices.append([i,k,2 if roll<0.1+bonus else 1 if roll<0.35+bonus else 0,-1])
	# When the pool is short, strengthen a known technique instead of duplicating it.
	var upgrades:=[]
	for k in 6:
		if has(i,k) and [i,k,2,-1] not in choices:upgrades.append(k)
	while choices.size()<3 and not upgrades.is_empty():choices.append([i,take(upgrades),2,-1])
	return choices

# Test grants affect this run's live slots without changing oaths or save data.
func dev_set(i:int,k:int,rank:int,remove:bool) -> void:
	if i==B.NAMES.size():
		if remove:pairs.erase(k)
		else:pairs[k]=true
	else:
		var key:=i*7+k
		if remove:
			powers.erase(key)
			if k<4 and slots[k]==i:slots[k]=-1
		else:
			if k<4 and not independent(i,k):
				powers.erase(slots[k]*7+k)
				slots[k]=i
			powers[key]=1.0 if k==6 else B.POWER[rank]
		if k==6:
			if i==1:timers.erase("guard")
			if i==4:timers.winter=now+8
			if i==5:revived=false
		if i==1 and k==5 and remove:shield=0
		if i==2 and k==3 and remove:timers.erase("decoy")
	refresh_infusions()
	if not remove:begin_gift(i,k if i==B.NAMES.size() else -1)
	else:gift_time=0
	if powers.is_empty() and pairs.is_empty():
		techniques.active.clear()
		effects.clear()
		hidden_zones.clear()
		due.clear()
		states.clear()
		timers.clear()
		shield=0
	enabled=not c.gauntlet or not powers.is_empty() or not pairs.is_empty()
	queue_redraw()

func begin_gift(i:int,pair:=-1) -> void:
	gift_ids=B.PAIRS[pair].slice(0,2) if pair>=0 else [i]
	gift_time=GIFT_DURATION
	queue_redraw()

func advance_gift(dt:float) -> void:
	gift_time=maxf(0,gift_time-dt)
	queue_redraw()

func _process(delta:float) -> void:
	if gift_time>0 and not menu.receiving:advance_gift(delta)

func accept(row:Array) -> void:
	var i:int=row[0]
	var k:int=row[1]
	if not sworn.has(i):
		if sworn.size()>=4:return
		sworn.append(i)
	if k==7:pairs[row[3]]=true
	else:
		if k<4 and not independent(i,k):
			if slots[k]!=i:powers.erase(slots[k]*7+k)
			slots[k]=i
		powers[i*7+k]=power(i,k)+0.25 if has(i,k) else B.POWER[row[2]]
		if i==4 and k==6:timers.winter=now+8
	refresh_infusions()
	begin_gift(i,row[3] if k==7 else -1)
	channel(i)
	p.evolutions.discover("patrons",str(i))
	if k==7:p.evolutions.discover("duos",str(row[3]))

func spawn_shrine(minute:int) -> void:
	var key:int=c.stage*10+minute
	if not enabled or minute<1 or minute>4 or offered.has(key):return
	offered[key]=true
	var pos:Vector2=c.constrain(p.position+Vector2.from_angle(rng.randf()*TAU)*G.SCALE*150)
	shrines.append([pos,take(pool()),minute==3])

func interact() -> bool:
	if not enabled or not c.waves.active or not p.is_physics_processing() or get_tree().paused:return false
	for shrine in shrines:
		if G.distance(p.position,shrine[0])<=88:
			var i:int=shrine[1] if pool().has(shrine[1]) else take(pool())
			shrine[1]=i
			menu.open("shrine",i,shrine[2],shrine)
			return true
	return false

func damage_factor() -> float:
	var factor:=1.0
	if c and c.descent.enabled:
		factor+=c.descent.might+0.25*c.descent.stacks[0]
		if c.descent.visible and c.descent.room==c.descent.R.CRIMSON:factor+=1-p.health/p.max_health
	if has(7,5) and p.health<p.max_health*0.4:factor+=0.35*power(7,5)
	if pairs.has(13):factor+=0.2*p.speed/p.BASE_SPEED*speed_factor()
	return factor

func speed_factor() -> float:return 1+0.05*floori(p.combo/10.0)*power(6,5)
func momentum_strength() -> float:
	return 0.2*power(B.WIND,4)

func haste(base:=1.0) -> float:
	# Red Bargain adds attack speed once, including on high-haste builds.
	var rate:=base
	if techniques.active.has(techniques.FRENZY):rate+=0.5*techniques.active[techniques.FRENZY].power
	if not ready("haste"):rate*=1.0+momentum_strength()
	if c and c.descent.enabled:rate*=1+0.2*c.descent.stacks[1]
	return rate

func wing_span() -> float:
	return 1+0.15*c.descent.stacks[2] if c and c.descent.enabled else 1.0
func guard() -> bool:return slots[1]==1 and p.moves.lunge_left>0

func absorb(n:float) -> float:
	if techniques.parry():return 0
	if has(1,6) and ready("guard"):
		timers.guard=now+20
		zone(p.position,50,1,0)
		return 0
	var amount:=minf(shield,n)
	shield-=amount
	if n>amount and has(1,4):zone(p.position,125,1,power(1,4))
	return n-amount

func protect(amount:float) -> void:
	flare(p.position,1,34)
	shield+=amount
	timers.shield=now+6

func perfect() -> void:
	if has(1,5):protect(5*power(1,5))
	if has(6,6):
		flare(p.position,6,55)
		p.moves.pierce_delay=0
		p.moves.charge_delay=0
	if pairs.has(16):zone(p.position,180,0,1,"bolt")

func reflect(at:Vector2) -> bool:
	var dash:bool=slots[3]==1 and p.dash_left>0
	var slash:bool=slots[0]==1 and not ready("reflect")
	if not dash and not slash:return false
	if G.distance(p.position,at)>(60 if dash else p.SLASH_RADIUS*p.reach):return false
	zone(at,360,1,slot(3 if dash else 0),"reflect")
	if p.sets.crest(B.SUN):
		# Reflected volleys share a limit. Larger sacrifice shields are left alone.
		var room:float=p.max_health*0.25-shield
		if room>0:protect(minf(2,room))
	if pairs.has(10):zone(at,100,2,0.5,"echo",0.15)
	if pairs.has(11):zone(at,100,5,1)
	return true

func revive() -> bool:
	if not has(5,6) or revived:return false
	revived=true
	flare(p.position,5,90)
	p.health=p.max_health*0.4
	p.phoenix_guard=1.5
	p.orbit.phoenix_blast()
	return true

func attack(charge:float,dir:Vector2) -> void:
	if not enabled or c.cleared:return
	var k:=0 if charge<0 else 2
	var i:int=slots[k]
	var mult:float=slot(k)*p.moves.technique_scale(k)
	var at:Vector2=p.position
	var r:float=p.SLASH_RADIUS*p.reach*p.moves.charge_size(charge)
	if i>=0:
		if p.slash_left>0 and k==0:
			flares.append({"kind":"sweep","at":at+p.get_node("Slash").position,"i":i,"age":0.0,"life":0.39 if k==2 else 0.26,"r":r,"angle":(dir/G.SCALE).angle(),"heavy":k==2})
		else:flare(at,i,30)
	if has(7,5) and p.health<p.max_health*0.4:flare(at,7,31)
	if has(6,5) and p.combo>=10:flare(at,6,36)
	if has(2,6):
		for side in [-1,1]:zone(at+Vector2(side*37,0),r,2,0.3,"echo",0.12)
	if k==0:
		if i==1:timers.reflect=now+p.SLASH_TIME*mult
		techniques.on_basic()
		cuts+=1
		if i==2:zone(at,r,2,0.4*mult,"echo",0.25)
		if i==6 and cuts%(2 if p.sets.crest(B.WIND) else 3)==0:
			for j in 2:zone(at,r*0.8,6,0.55*mult,"wave",0.1+j*0.11)
		return
	match i:
		0:
			for j in 5:zone(at+Vector2.from_angle(j*TAU/5)*G.SCALE*r*0.65,r,0,mult,"bolt",j*0.08)
		1:zone(at,r*1.3,1,2.5*mult,"axe",0.16)
		2:
			for j in 3:zone(at+Vector2.from_angle(j*TAU/3)*G.SCALE*45,r,2,0.7*mult,"echo",0.1+j*0.08)
		3:zone(at,r*1.4,3,0.22*mult,"cloud",0,5)
		4:zone(at,r*1.6,4,mult,"freeze")
		5:zone(at,r*1.8,5,1.7*mult,"wave")
		6:
			for j in 8:zone(at+dir*G.SCALE*(j+1)*46,46,6,mult,"wind",j*0.05)
		7:
			p.sacrifice(p.health*0.05)
			zone(at,r,7,0)
		8:
			for j in 3:zone(at,r*(1+j*0.45),8,mult,"wave",j*0.23)

func travel(start:Vector2,end:Vector2,k:int,hits:Dictionary={}) -> void:
	if not enabled or c.cleared:return
	var i:int=slots[k]
	var mult:float=slot(k)*p.moves.technique_scale(k)
	if k==3:
		timers.haste=now+2
		if has(6,4):flare(start,6,40)
		if pairs.has(8):zone(start,95,2,1,"echo",0.15)
	if i<0:return
	if k==3:flares.append({"kind":"wake","at":start,"end":end,"i":i,"age":0.0,"life":0.24})
	flare(end,i,29)
	if k==1:
		match i:
			0,5:zone(end,112,i,1.5*mult,"blast")
			2:
				for j in 5:zone(start.lerp(end,j/4.0),42,2,0.5*mult,"echo",0.12+j*0.035)
			6:p.moves.pierce_delay=maxf(0,p.moves.pierce_delay-minf(3,hits.size()*mult))
			8:
				for mob in hits:
					if typeof(mob)==TYPE_OBJECT and is_instance_valid(mob) and "hp" in mob:mob.position=end
				zone(end,110,8,1.3*mult)
	elif i==2:
		decoy=start
		timers.decoy=now+mult
		zone(start,18,2,0,"decoy",0,mult)
	elif i==3:zone(start,75,3,0.25*mult,"cloud",0,2)
	elif i==8:zone(end,92,8,mult)
	if (k==1 and i in [3,4]) or (k==3 and i in [0,4,5,7]):
		for j in 5:
			var trail:=i!=7 and not (k==1 and i==4)
			zone(start.lerp(end,j/4.0),36,i,0.32*mult,"trail" if trail else "spike",0,(1.5 if i==0 else 2.0) if trail else 0.3)

func state(e) -> Dictionary:
	var key:int=e.get_instance_id()
	if not states.has(key):
		states[key]={"enemy":e,"tick":INF,"poison":0,"rot":0,"fire":0,"ignite":INF,"bleed":0,"rupture":INF,"ice":0,"freeze":0.0,"armor":0.0,"chill":0.0,"fracture":0.0,"wounds":0,"expiry":now+5}
	return states[key]

func slow(e) -> float:
	if not enabled or states.is_empty():return 1
	var s:Dictionary=states.get(e.get_instance_id(),{})
	if s.is_empty():return 1
	var mob:bool="hp" in e
	if s.freeze>now:return 0.0 if mob else 0.8
	if s.chill<=now:return 1
	return maxf(0.35 if mob else 0.8,1-s.ice*0.08*float(infusions.get(4,1.0))-0.15*power(4,5))

# Venom weakens outgoing hits. Soldiers and bosses resist half the debuff.
func outgoing(e) -> float:
	if not enabled or states.is_empty():return 1.0
	var s:Dictionary=states.get(e.get_instance_id(),{})
	if s.is_empty():return 1.0
	return 1.0-s.poison*(0.04 if "hp" in e else 0.02)

func factor(e,direct:=false) -> float:
	if not enabled:return 1
	var f:=1.0
	var s:Dictionary=states.get(e.get_instance_id(),{})
	if stance==2:
		var wounds:bool=p.bleeds.has(e.get_instance_id())
		if not s.is_empty():
			wounds=wounds or s.bleed>0
			f+=0.15*(int(s.poison>0)+int(s.fire>0)+int(s.chill>now or s.freeze>now)+int(s.armor>now)+int(s.get("fracture",0.0)>now))
		if wounds:f+=0.15
	if not s.is_empty():
		if s.armor>now:f+=0.25*power(8,5)
		if direct and s.fracture>now:f+=0.60
		if s.poison>=5:f+=0.25*power(3,5)
	if has(B.SHADE,5) and Units.health_fraction(e)<0.25:f+=0.3*power(B.SHADE,5)
	if has(2,4):
		var facing:float=e.facing if "facing" in e else e.mask_side if "mask_side" in e else cos(e.aim) if "aim" in e else -1
		if (p.position.x-e.global_position.x)*facing<0:f+=0.4*power(2,4)
	return f

func status(e,i:int,from_lightning:=false,from_kill:=false) -> void:
	if i not in [3,4,5,7]:return
	var s:=state(e)
	s.expiry=now+5
	var at:Vector2=e.global_position
	match i:
		3:
			if s.poison==0:s.tick=now+1
			var buildup:=1+int(p.sets.crest(B.ROT))
			if pairs.has(5) and (s.bleed>0 or p.bleeds.has(e.get_instance_id())):buildup*=2
			s.poison=mini(5,s.poison+buildup)
			s.rot=4
		4:
			if s.fire>0 and pairs.has(4):zone(at,42,4,2)
			s.ice=mini(5,s.ice+1) if s.chill>now else 1
			s.chill=now+3
			if s.ice==5 and p.sets.crest(B.ICE):
				s.freeze=maxf(s.freeze,now+1)
				s.ice=0
		5:
			if s.chill>now and pairs.has(4):zone(at,42,5,2)
			# A short, fixed fuse. Hits raise heat without restarting the timer.
			if s.fire==0:
				s.ignite=now+1.2
				s.arc_on_burn=false
				s.secondary=from_kill
			if not from_kill:s.secondary=false
			# A fire-triggered Plasma bolt can burn, but cannot fuel itself forever.
			if not from_lightning and pairs.has(1):s.arc_on_burn=true
			s.fire=mini(3,s.fire+1)
			if s.fire==3:s.ignite=now
			if pairs.has(3) and s.poison>0:
				s.poison=0
				zone(at,95,5,1.8,"blast")
		7:
			var prior:int=s.bleed
			var wounds:=1+int(p.sets.crest(B.BLOOD))
			if techniques.active.has(techniques.FRENZY):wounds*=2
			s.bleed=mini(8,s.bleed+wounds)
			s.wounds+=s.bleed-prior
			s.rupture=now if s.bleed>=8 else now+2.0
			if s.wounds>=5:
				s.wounds-=5
				if has(7,6):zone(at,86,7,1.5)

func hit(e,passive:bool) -> void:
	if not enabled or c.cleared:return
	if powers.is_empty() and states.is_empty() and not p.sets.crest(B.STONE):return
	var at:Vector2=e.global_position
	var dead:bool=(e.hp if "hp" in e else e.health)<=0
	var s:Dictionary=states.get(e.get_instance_id(),{})
	var source:int=damage_source if passive else slots[stance] if stance in [0,1,2] else -1
	if dead and source>=0 and finishes.size()<18 and G.distance(at,p.position)<620:
		finishes.append({"at":at+Vector2.UP*14,"i":source,"age":0.0,"life":0.46})
	if dead and not s.is_empty():
		if s.fire>0 and (has(5,4) or p.sets.crest(B.FIRE)):
			var blast:=power(B.FIRE,4)+(0.75 if p.sets.crest(B.FIRE) else 0.0)
			# A fire kill can spread heat. Its secondary kills still explode,
			# but cannot ignite an unlimited wave of fresh targets.
			if s.get("secondary",false):death_zone(at,75,B.FIRE,0.5*blast,"afterburn")
			else:death_zone(at,100,B.FIRE,blast,"blast")
		if s.poison>0:
			if has(3,4):death_zone(at,100*power(3,4),3,0.2,"spread",s.poison)
			if pairs.has(17):
				p._restore_hp(1)
				flare(p.position,1,21)
		if s.freeze>now and has(4,4):death_zone(at,120,4,1.5*power(4,4),"pulse")
		if s.bleed>0:
			blood+=1
			if blood%10==0 and has(7,4):
				p._restore_hp(power(7,4))
				flare(p.position,7,26)
	if not passive and not s.is_empty() and s.fracture>now:
		s.fracture=0.0
		impact(at,B.STONE)
	if passive or stance<0:return
	direct_hits+=1
	var k:=stance
	if k in [0,1,2] and slots[k]>=0:impact(at,slots[k])
	if k in [0,2] and has(8,5) and not dead:
		state(e).expiry=now+5
		state(e).armor=now+4
		flare(at,8,21)
	if has(B.SHADE,5) and Units.health_fraction(e)<0.25:
		flare(at,2,24)
	if k==1 and slots[1]==7 and not s.is_empty() and s.bleed>0:
		zone(at,38,7,s.bleed*slot(1)*p.moves.technique_scale(1))
		s.bleed=0
	if k in [0,1]:
		# Resolve wounds before poison regardless of the order gifts were taken.
		if not dead and infusions.has(B.BLOOD) and not (k==1 and slots[1]==B.BLOOD):
			status(e,B.BLOOD)
		for element in infusions:
			if element==B.STORM:
				zone(at,185,0,0.35*infusions[element],"chain",0,0.27,e.get_instance_id())
			elif not dead and element!=B.BLOOD:
				status(e,element)
	if k!=0:return
	# A boss can resist displacement without losing the impact of the hit.
	if not dead and p.sets.crest(B.STONE) and (slots[0]==B.STONE or p.knockback>1):
		var target:=state(e)
		target.fracture=now+3
		target.expiry=maxf(target.expiry,now+3)
	if has(B.STONE,6):zone(at,72,B.STONE,0.65,"wave",0.12)
	if "hp" in e:
		if slots[0]==8:e.recoil*=1+1.5*slot(0)
		if has(8,4):zone(at,45,8,0.5*power(8,4),"collision",0.08,0.25,e.get_instance_id())
		if pairs.has(14):zone(at,110,0,0.7,"chain")
		if pairs.has(12) and not s.is_empty() and s.chill>now:zone(at,100,4,1.2)

func impact(at:Vector2,i:int) -> void:
	if flares.size()<16 and G.distance(at,p.position)<620:
		flares.append({"kind":"impact","at":at+Vector2.UP*12,"i":i,"age":0.0,"life":0.29})

func flare(at:Vector2,i:int,r:float) -> void:
	if flares.size()<16:flares.append({"at":at,"i":i,"r":r,"age":0.0,"life":0.27})

# A kill can trigger a blast and a poison spread. When all visual slots
# are occupied, keep the one-shot damage without another overlapping ring.
func death_zone(at:Vector2,r:float,i:int,amount:float,kind:String,stacks:=0) -> void:
	var f:={"at":at,"r":r,"i":i,"power":amount,"kind":kind,"age":0.0,"life":0.32,"next":0.0,"exclude":0}
	if kind=="blast":f.from_kill=true
	if stacks>0:f.stacks=stacks
	if effects.size()<FX_LIMIT:effects.append(f)
	else:due.append(f)

# Manually cast techniques must land even when a passive chain fills the screen.
func technique_zone(at:Vector2,r:float,i:int,amount:float,kind:="pulse",delay:=0.0,duration:=0.32) -> void:
	zone(at,r,i,amount,kind,delay,duration,0,true)

func zone(at:Vector2,r:float,i:int,amount:float,kind:="pulse",delay:=0.0,duration:=0.32,exclude:=0,cast:=false) -> void:
	var full:=effects.size()>=FX_LIMIT and not cast
	if full and amount<=0:return
	var f:={"at":at,"r":r,"i":i,"power":amount,"kind":kind,"age":-delay,"life":duration,"next":0.0,"exclude":exclude,"cast":cast}
	# Skip visuals under load, never the hit. Timed zones still need their clock.
	if not full:effects.append(f)
	elif delay<=0 and kind not in ["trail","cloud"]:due.append(f)
	else:hidden_zones.append(f)

func boon_hit(e,amount:float,i:int,scaled:=false) -> void:
	var prior:=damage_source
	damage_source=i
	p.relic.strike(e,amount if scaled else amount*p.sets.boon_damage(i),false,false)
	damage_source=prior

func resolve(f:Dictionary) -> bool:
	var targets:Array=[]
	var ids:Array=[]
	var radius_sq:float=f.r*f.r
	var wave=c.waves
	var center:Vector2=f.at
	var lookup:Array=[]
	var offset:=0
	var short_chain:bool=f.kind in ["chain","blink","bolt","reflect","repeat"]
	if f.has("remaining"):
		if not wave.active or f.remaining.is_empty():return true
		lookup=f.remaining
		ids=f.indices
		offset=f.offset
		targets=wave.soldiers
	elif wave.active:
		var extent:Vector2=G.SCALE*f.r
		ids=wave._candidates(Rect2(center-extent,extent*2),true,short_chain)
		lookup=wave.indexed_mobs
		targets=wave.soldiers
	elif c.guard_active():targets.append(c.get_node("Guard"))
	elif c.in_branch():
		var crow=c.get_node("Route/Crow")
		targets.append(crow)
		if wave.mage_summons:targets.append_array(wave.mobs)
		var partner=crow.partner()
		if partner:targets.append(partner)
	elif c.room==c.Room.ARENA:targets.append(c.get_node("Owl"))
	var left:=3+2*int(p.sets.crest(B.STORM))+roundi(2*power(0,4)) if f.kind in ["chain","blink"] else 1 if f.kind in ["bolt","reflect","repeat"] else 1000
	if f.kind=="cinder":left=f.get("splashes",3)
	var source:=center
	var mobs:Array=wave.mobs
	var can_strike:bool=wave.active and p.relic.can_use()
	var scale_hit:float=p.sets.boon_damage(f.i)
	var apply_contact:bool=f.kind in ["ember","plague","ram","pull","fault","harvest","shatter"]
	# Descending indices, just like waves.slash: a removal never shifts an unvisited mob.
	for n in range(offset,ids.size()+targets.size()):
		# Save the original grid snapshot, never a live array index. Newly
		# spawned enemies can't be hit by the second half of an old pulse.
		if contacts_left<=0 and n<ids.size() and wave.active and not short_chain:
			f.remaining=lookup
			f.indices=ids
			f.offset=n
			if f.kind=="cinder":f.splashes=left
			return false
		var index:int=ids[n] if n<ids.size() else -1
		var e=lookup[index] if index>=0 else targets[n-ids.size()]
		if not is_instance_valid(e) or (index>=0 and e.hp<=0):continue
		var gap:Vector2=(e.global_position-center)/G.SCALE
		if gap.length_squared()>radius_sq or e.get_instance_id()==f.exclude or not p.axes.can_track(e,INF):continue
		var dest:Vector2=e.global_position
		if f.kind=="reflect":impact(dest,B.SUN)
		if f.kind=="collision" and f.exclude!=0:
			var moving=instance_from_id(f.exclude)
			if not is_instance_valid(moving) or G.distance(moving.global_position,dest)>32:continue
		if f.kind=="cloud" and pairs.has(3) and state(e).fire>0:
			f.age=f.life
			zone(f.at,f.r*1.4,5,2,"blast")
			break
		if f.kind in ["trail","spike","cloud","spread","blast"] or f.kind=="echo" and pairs.has(18):
			status(e,3 if f.kind=="echo" else f.i,false,f.get("from_kill",false))
			if f.has("stacks"):state(e).poison=maxi(state(e).poison,f.stacks)
		if f.kind=="freeze":
			status(e,4)
			state(e).freeze=now+2*maxf(1,power(4,2))
		if (f.i==B.STORM and f.kind!="overload") or (f.kind=="echo" and pairs.has(2)):
			if (f.kind=="chain" or (f.kind=="blink" and source!=f.at)) and source!=dest:p.orbit.arc_flash(source,dest)
			source=dest
			bolts+=1
			if bolt_budget>0 and p.relic.id>=0 and f.kind not in ["chain","blink","repeat"]:
				bolt_budget-=1
				p.relic.effect("bolt",dest,0.15)
			if pairs.has(1):status(e,B.FIRE,true)
			if pairs.has(0) and state(e).chill>now:
				state(e).chill=0
				zone(dest,70,4,1.5)
			if bolts%5==0 and has(B.STORM,5):zone(dest,85,B.STORM,power(B.STORM,5),"overload")
			if f.kind!="repeat" and has(0,6) and rng.randf()<0.25:
				zone(dest,40,B.STORM,0.35 if f.kind=="echo" else f.power,"repeat",0.12)
			if f.kind=="echo":boon_hit(e,p.damage*0.35,B.STORM)
		if f.i==B.FIRE and f.kind=="blast" and pairs.has(1) and not f.has("plasma"):
			# One bolt per explosion, including when the hit list spans frames.
			f.plasma=true
			zone(center,105,B.STORM,0.5,"bolt",0.1)
		if f.kind=="wave" and f.i==5:status(e,5)
		if f.kind not in ["cloud","trail","chain","blink","repeat"]:impact(dest,f.i)
		var before:float=e.hp if "hp" in e else e.health
		var bonus:=techniques.contact(f.kind,e,f.at) if apply_contact else 1.0
		var amount:float=p.damage*f.power*bonus*scale_hit
		if index>=0 and (index>=mobs.size() or mobs[index]!=e):index=mobs.find(e)
		if index>=0 and can_strike and not e.is_queued_for_deletion() and e.hp>0:
			# A passive wave hit never draws a relic link or procs another direct strike.
			var prior:=damage_source
			damage_source=f.i
			wave._hit_mob(index,amount,0.0,true)
			damage_source=prior
		else:boon_hit(e,amount,f.i,true)
		if f.kind=="echo" and (pairs.has(7) or p.sets.crest(B.SHADE)):
			var after:float=e.hp if "hp" in e else e.health
			p._restore_hp(maxf(0,before-after)*(0.05*int(pairs.has(7))+0.03*int(p.sets.crest(B.SHADE))))
		contacts_left-=1
		left-=1
		if left<=0 or get_tree().paused:break
	f.erase("remaining")
	f.erase("indices")
	f.erase("offset")
	return true


func _advance_zones(zones:Array,dt:float,hidden:=false) -> void:
	for j in range(zones.size()-1,-1,-1):
		var f:Dictionary=zones[j]
		if f.has("queued"):continue
		f.age+=dt
		if f.age>=f.life:
			zones.remove_at(j)
			continue
		if f.age<f.next or f.power<=0:continue
		var repeats:bool=f.kind in ["cloud","trail"]
		f.next+=0.6 if repeats else 99
		f.queued=true
		if f.get("cast",false):due.push_front(f)
		else:due.append(f)
		if hidden and not repeats:zones.remove_at(j)

var bolt_budget:=0
func _physics_process(dt:float) -> void:
	if enabled and c.stage==0 and voice>=0:queue_redraw()
	if not enabled or not p.is_physics_processing() or c.cleared or p.health<=0 or c.get_node("Route").intro:return
	now+=dt
	bolt_budget=2
	techniques.step(dt)
	for group in [flares,finishes]:
		for j in range(group.size()-1,-1,-1):
			group[j].age+=dt
			if group[j].age>=group[j].life:group.remove_at(j)
	if ready("shield"):shield=0
	if has(4,6) and ready("winter"):
		timers.winter=now+8
		zone(p.position,240,4,1,"freeze")
	var ticking:=0
	for key in states.keys():
		var s:Dictionary=states[key]
		var e=s.enemy
		if now>s.expiry or not p.relic.valid(e):
			states.erase(key)
			continue
		var poison_due:bool=s.poison>0 and now>=s.tick
		var ignite:bool=s.fire>0 and now>=s.ignite
		var rupture:bool=s.bleed>0 and now>=s.rupture
		if not poison_due and not ignite and not rupture:continue
		# Stagger synchronized damage over a few frames without resetting
		# any of the three independent clocks or delaying a boss.
		if c.waves.active and "hp" in e:
			if ticking>=STATUS_BATCH:continue
			ticking+=1
		if not p.axes.can_track(e,INF):continue
		var strength:float=1+p.sets.bonus("affliction")/100
		if ignite:
			var heat:float=(0.75+0.30*(s.fire-1))*(1+0.10*s.fire*power(B.FIRE,5))
			var burst:float=heat*float(infusions.get(B.FIRE,1.0))*strength
			# The splash skips its host and cannot ignite a second fuse.
			zone(e.global_position,80,B.FIRE,burst*0.5,"cinder",0,0.26,key)
			if pairs.has(1) and s.get("arc_on_burn",false):
				zone(e.global_position,105,B.STORM,0.5,"bolt",0.1)
			boon_hit(e,p.damage*burst,B.FIRE)
			s.fire=0
			if get_tree().paused:return
			if not p.relic.valid(e) or (not c.waves.active and not p.axes.can_track(e,INF)):continue
		if rupture:
			var wound:float=s.bleed*(0.75 if s.bleed>=8 else 0.60)
			impact(e.global_position,B.BLOOD)
			boon_hit(e,p.damage*wound*float(infusions.get(B.BLOOD,1.0))*strength,B.BLOOD)
			s.bleed=0
			if get_tree().paused:return
			if not p.relic.valid(e) or (not c.waves.active and not p.axes.can_track(e,INF)):continue
		if poison_due:
			s.tick+=1
			if has(B.ROT,6):zone(e.global_position,70,B.ROT,0.1,"spread",0,0.24,key)
			if pairs.has(15) and s.chill>now:s.expiry+=1
			else:s.rot-=1
			boon_hit(e,p.damage*s.poison*0.15*float(infusions.get(B.ROT,1.0))*strength,B.ROT)
			if s.rot<=0:s.poison=0
		if get_tree().paused:return
	_advance_zones(effects,dt)
	if not hidden_zones.is_empty():_advance_zones(hidden_zones,dt,true)
	# Basic attacks always land immediately. Share their workload with the
	# secondary damage budget, retaining some progress even on a huge swing.
	contacts_left=maxi(8,CONTACTS_PER_TICK-ticking/2-direct_hits)
	direct_hits=0
	# Reserve time for animation and loot even for a wave of single-target bolts.
	var pulses_left:=48
	while not due.is_empty() and (not c.waves.active or (contacts_left>0 and pulses_left>0)):
		var f:Dictionary=due.front()
		if not resolve(f):break
		f.erase("queued")
		due.pop_front()
		pulses_left-=1
		if get_tree().paused:return
	queue_redraw()

func _draw() -> void:
	if not enabled:return
	if voice>=0 and c.stage==0:
		var light:=B.tint(voice)
		var phase:float=menu.age if menu.visible else c.get_node("Priest").clock
		for side in [-1,1]:
			var root:=Vector2(side*190,0)
			var sway:=roundf(10*sin(phase*1.5+side))
			draw_colored_polygon([root+Vector2(-38,0),root+Vector2(38,0),root+Vector2(side*110+sway+14,-260),root+Vector2(side*110+sway-14,-260)],Color(light,0.12))
			for j in 4:
				var point:=root+Vector2(30*side,j*14-66)
				draw_circle(point,10,Color(light,0.1))
				draw_line(point,point+Vector2.UP*(4+roundf(2*sin(phase*7+j))),light,2)
		for j in 5:draw_circle(Vector2.UP*48,38+j*14,Color(light,0.04))
		for j in 18:
			var h:=fmod(phase*19+j*47,130)
			var pos:=Vector2(sin(j*31+h*0.025)*82,-h)
			draw_rect(Rect2(pos.round(),Vector2(2,2)),Color(light,sin(h*PI/130)))
	for shrine in shrines:
		var pt:Vector2=shrine[0]
		FX.shrine(self,pt,shrine[1],shrine[2],now,G.distance(p.position,pt)<=88)
	if gift_time>0:FX.receive(self,p.position,gift_ids,1-gift_time/GIFT_DURATION)
	var busy:=effects.size()>24 or finishes.size()>8 or states.size()>60
	var bursts:=0
	for f in flares:
		if busy and f.get("kind","")=="impact":
			bursts+=1
			if bursts>3:continue
		match f.get("kind",""):
			"sweep":FX.sweep(self,f)
			"wake":FX.wake(self,f.i,f.at+Vector2.UP*10,f.end+Vector2.UP*10,f.age/f.life)
			"impact":FX.burst(self,f)
			_:FX.zone(self,f,now)
	if c.cleared:return
	techniques.paint()
	if slots[2]>=0 and p.moves.charging():
		FX.gather(self,slots[2],p.position,p.SLASH_RADIUS*p.reach*p.moves.charge_size(p.moves.power),p.moves.power,now)
	if slots[3]>=0 and p.dash_left>0:
		FX.wake(self,slots[3],p.dash_origin+Vector2.UP*10,p.position+Vector2.UP*10,0)
	if has(2,6):
		for side in [-1,1]:
			var tex:Texture2D=p.get_node("Standing").texture
			draw_texture(tex,p.position+Vector2(37*side,roundf(sin(now*4)*2))-tex.get_size()/2,Color(0.62,0.42,1,0.5))
	if shield>0:
		var center:Vector2=p.position+Vector2.UP*14
		draw_arc(center,22,0,TAU,24,Color(B.tint(1),0.6),1)
		for j in 3:
			var a:=now*2+j*TAU/3
			draw_arc(center,22,a,a+1.0,8,B.tint(1),2)
			FX.star(self,center+Vector2.from_angle(a)*22,2,Color.WHITE)
	var view:=get_canvas_transform().affine_inverse()*get_viewport_rect().grow(180)
	var detail:=1 if busy else 10
	var painted:={}
	var crowded:=effects.size()>24
	for f in effects:
		if f.age<0 or f.kind in ["ember","pull","plague","fault","blade"]:continue
		if f.kind in ["chain","reflect","bolt","repeat","blink"] or not view.has_point(f.at):continue
		if crowded and f.life<=0.5 and f.kind not in ["axe","echo"]:
			var cell:=Vector2i((f.at/Vector2(70,35)).floor())
			if painted.has(cell) or painted.size()>=16:continue
			painted[cell]=true
		if detail>0 and G.distance(f.at,p.position)<620:
			FX.zone(self,f,now)
			detail-=1
		var col:=B.tint(f.i)
		var ratio:float=f.age/f.life
		var r:float=f.r*(1 if f.life>0.5 else 1-pow(1-ratio,3))
		if f.kind in ["echo","decoy"]:
			var body:=p.get_node("Standing")
			draw_texture(body.texture,f.at-body.texture.get_size()/2,Color(col,0.85*(1-ratio)))
		if f.kind=="axe":
			var tip:Vector2=f.at+Vector2.UP*maxf(0,80-ratio*260)
			draw_line(tip,tip+Vector2.UP*62,col,4)
			for side in [-1,1]:draw_arc(tip+Vector2(side*12,-14),15,(-1 if side>0 else PI-1),(1 if side>0 else PI+1),12,col,7)
		draw_set_transform(f.at,0,G.SCALE)
		draw_circle(Vector2.ZERO,r,Color(col,(0.055 if crowded else 0.115)*(1-ratio)))
		draw_arc(Vector2.ZERO,r,0,TAU,24,Color(col,(0.28 if crowded else 0.58)*(1-ratio)),1.5)
		draw_set_transform(Vector2.ZERO)
	for j in mini(finishes.size(),2 if busy else 18):FX.finish(self,finishes[j])
	if states.is_empty():return
	var dense:=states.size()>24
	var badges:={}
	for s in states.values():
		var enemy=s.enemy
		if not p.relic.valid(enemy) or not view.has_point(enemy.global_position):continue
		if dense and "hp" in enemy:
			# Keep a readable row per cluster. Bosses always get full-size marks.
			var bucket:=Vector2i((enemy.position/Vector2(55,30)).floor())
			if badges.has(bucket):continue
			badges[bucket]=true
		var height:=76.0
		if enemy.has_method("status_height"):height=enemy.status_height()
		elif enemy==c.get_node("Owl"):height=145+enemy.lift
		elif enemy==c.get_node("Route/Crow"):
			if enemy.ring.active:
				# One status state, mirrored across silhouettes so badges cannot reveal the target.
				if not enemy.ring.in_intro():
					for body in [enemy]+enemy.ring.copies:
						if body.visible:FX.ailments(self,s,now,body.global_position.round(),(85+enemy.ring.lift)*enemy.scale.y,true)
				continue
			height=142 if enemy.assassin else 112+enemy.avian_lift() if enemy.avian else 85
		elif "slot" in enemy:height=104
		FX.ailments(self,s,now,enemy.global_position.round(),height*enemy.scale.y,dense and "hp" in enemy)
