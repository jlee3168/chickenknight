extends Node2D
const G:=preload("res://floor_metric.gd")
const B:=preload("res://patron_book.gd")
const Art:=preload("res://descent_art.gd")
const Mob:=preload("res://wave_mob.gd")
const NAMES:=["","The Sunken Choir","Gilt Catacombs","Garden of Thorns","The Cinder Forge","Midnight Eyrie"]
const UPGRADES:=["Iron Beak","Quick Quills","Wide Wings"]
const DETAILS:=["+25% damage","+20% attack speed","+15% attack radius"]
var layout:=preload("res://descent_layout.gd").new()
var enabled:=false
var region:=0
var chamber:=0
var path:=0
var stacks:=[0,0,0]
var open:=false
var clock:=0.0
var near:=-1
var gates:=[]
var rng:=RandomNumberGenerator.new()
@onready var c:=get_parent()
@onready var p:=c.get_node("Player")

const Trades:=preload("res://descent_trades.gd")
const ThemeArt:=preload("res://descent_themes.gd")
var skin:=0
var preview_id:=-1
var preview_age:=0.0
var preview_gate:=-1
const R:=preload("res://descent_rooms.gd")
const Rival:=preload("res://event_rival.gd")
var menu:=preload("res://descent_menu.gd").new()
var w
var room:=0
var seen:={}
var forced:=-1
var rewards:=[]
var grade:=0
var finished:=false
var fighting:=false
var station:=Vector2.ZERO
var objects:=[]
var hazards:=[]
var returns:=[]
var hunter
var timer:=0.0
var cooldown:=0.0
var tick:=0.0
var round_no:=1
var flawless:=true
var dodged:=false
var message:=""
var hint:=""
var hint_left:=0.0
var mutations:=[]
var curses:=[]
var might:=0.0
var companion:=0
var haunted:=false
var spirit:=0.0
var target:=Vector2.ZERO
var ice:=Vector2.ZERO
var last_pos:=Vector2.ZERO
var dispute:=[]
var ally_tick:=0.0

var ward:=0
var glimpsed:=false

var charges:=0
var patron_trial:=-1

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	hide()
	var layer:=CanvasLayer.new()
	layer.layer=34
	add_child(layer)
	layer.add_child(menu)

func reset(active:bool):
	enabled=active
	stacks.fill(0)
	region=0
	chamber=0
	path=0
	room=0
	forced=-1
	seen.clear()
	mutations.clear()
	p.forge.configure([])
	curses.clear()
	might=0
	ward=0
	companion=0
	haunted=false
	glimpsed=false

	hide()

func bound(point:Vector2)->Vector2:return layout.bound(point)

func jump(id:int):
	if not enabled or get_tree().paused:return
	forced=id
	c.start_stage(clampi(c.stage,1,5),true,true)
	c.get_node("Route")._physics_process(10)

func enter(index:int):
	p.forge.reset()
	if region!=index:
		region=index
		chamber=0
		path=0
		room=R.SHRINE
		haunted=false
	if forced>=0:
		room=forced
		forced=-1
	elif companion>0 and index==region:companion-=1
	w=c.waves
	spirit=0
	open=false
	finished=false
	fighting=false
	near=-1
	clock=0
	objects.clear()
	hazards.clear()
	rewards.clear()
	returns.clear()
	hunter=null
	message=""
	hint_left=0
	timer=0
	tick=0
	cooldown=1.5
	round_no=1
	flawless=true
	dodged=false
	charges=0
	ice=Vector2.ZERO
	ally_tick=0
	patron_trial=-1
	show()
	c.house.hide()
	c.house.near=false
	w.active=true
	w.minute=mini(chamber,3)
	w.show()
	p.z_index=3
	rng.seed=hash([w.run_seed,index,chamber,path])
	var pool:Array=c.patrons.pool()
	skin=room
	preview_gate=-1
	preview_id=-1
	preview_age=0
	if room==R.UNKNOWN:
		var veil:Array=[R.PIT,R.MIRROR,R.BELLS,R.GOLD,R.DEN,R.ABYSS,R.NEST,R.OSSUARY]
		room=veil[rng.randi()%veil.size()]
	if room>=R.WAR and room<=R.SECRET:seen[room]=true
	var excluded:=seen.duplicate()
	excluded[room]=true
	gates=R.routes(w.run_seed,index,chamber,path,excluded,pool)
	if glimpsed and gates.size()==2 and chamber<5:
		for other in [R.POWER,R.REACH,R.HASTE]:
			if other not in gates:
				gates.append(other)
				break
	layout.generate(c.FLOOR,w.run_seed,index,chamber,path,20,skin)
	p.position=layout.entry
	last_pos=p.position
	station=layout.spawns[0]
	for q in layout.ground:
		var at:=layout.world(q)
		if G.distance(at,p.position)<G.distance(station,p.position) and G.distance(at,p.position)>96 and layout.clear_line(p.position,at):station=at
	if room==R.EXIT:
		gates=[R.EXIT]
		finished=true
	elif room in [R.SMITH,R.REST,R.SHOP,R.DEN,R.LIBRARY,R.CONFESS,R.BLOOD,R.DEBT,R.FORGOTTEN,R.SACRIFICE,R.WAR,R.PRISON,R.MIMIC,R.KNIGHT,R.DUEL,R.SECRET]:
		message="Approach the seal   ·   E"
		if room==R.SMITH:message="Visit the puffin blacksmith"
		if room==R.SHOP:message="Visit the pelican merchant"
		if room==R.DUEL:
			var eligible:=R.PAIRS.filter(func(pair):return pool.has(pair[0]) and pool.has(pair[1]))
			if eligible.is_empty() or c.patrons.sworn.size()==3:
				var vows:Array=c.patrons.sworn
				dispute=[vows[0],vows[1]]
			else:dispute=eligible[rng.randi()%eligible.size()].duplicate()
		if room==R.MIMIC:
			objects.assign(layout.spawns.slice(0,10))
			objects[0]=station
	elif room==R.SILENCE:
		message="Stand still for 5 seconds"
	else:
		fighting=true
		if room>=R.STORM and room<=R.STONE:patron_trial=room-R.STORM
		if room==R.TIME:timer=45
		if room==R.NEST:
			timer=40
			var tile:=layout.cell_at(p.position)
			for offset in [Vector2i.LEFT,Vector2i.UP,Vector2i(-1,-1)]:objects.append(layout.world(tile+offset))
			target=objects[0]
		if room==R.BELLS:objects.assign(layout.spawns.slice(3,6))
		if room==R.STONE:
			for tile in layout.props:
				if layout.props[tile]<2:objects.append(layout.world(tile))
		if room==R.HUNT:hunter=rival(false,layout.spawns[6])
		if room==R.MIRROR:rival(true,layout.spawns[0])
		elif room==R.GOLD:
			timer=20
			spawn(7)
		elif room in [R.BELLS,R.NEST,R.PIT]:spawn(4+index)
		else:spawn(6+mini(chamber,4)+index)
		if room==R.BLACK_SUN:timer=1
	c.get_node("Dungeon").queue_redraw()
	queue_redraw()

func rival(mirror:bool,at:Vector2):
	var foe:=Rival.new()
	foe.configure(p,mirror,at,rng.randi())
	foe.scale_for(region,0)
	w.add_child(foe)
	w.mobs.append(foe)
	return foe

func spawn(n:int):
	for j in n:
		var kind:=1 if j%5==1 else (2 if j%5==3 else 0)
		if room in [R.NEST,R.GOLD]:kind=0
		if room==R.ARMORY:kind=2 if j%2 else 1
		var at:Vector2=layout.spawns[(j+round_no*3)%20]
		if G.distance(at,p.position)<160:at=layout.spawns[(j+10)%20]
		add_guard(kind,at)

func add_guard(kind:int,at:Vector2,echo:=false):
	var m:=Mob.new()
	m.setup(kind,at)
	m.scale_for(region,mini(chamber,3))
	m.prepare_descent(region,w.mobs.size())
	if room==R.LIFE or room==R.ARMORY:m.max_hp*=1.35
	if room==R.HASTE:m.walk_speed*=1.35
	if room==R.GOLD:
		m.modulate=Color("ffd144")
		m.walk_speed*=1.3
	if echo:
		m.set_meta("echo",true)
		m.modulate=Color("9f77debb")
		m.max_hp*=0.55
	m.hp=m.max_hp
	w.add_child(m)
	w.mobs.append(m)

func announce(s:String):
	hint=s
	hint_left=3

func strike(arc:PackedVector2Array):
	if not fighting or room not in [R.BELLS,R.STONE,R.FIRE]:return
	if room in [R.BELLS,R.STONE]:
		for at in objects.duplicate():
			if Geometry2D.is_point_in_polygon(at,arc):
				objects.erase(at)
				c.patrons.flare(at,8,80)
				if room==R.STONE:
					layout.shatter(at)
					c.get_node("Dungeon").queue_redraw()
					c.patrons.zone(at,170,8,3)
	for a in returns.duplicate():
		if room==R.FIRE and Geometry2D.is_point_in_polygon(a[0],arc):
			returns.erase(a)
			c.patrons.flare(a[0],5,64)

func killed(m):
	if room==R.TIME and timer>0:timer+=0.5
	if room==R.GOLD:c.house.gold+=3
	if room==R.BLACK_SUN:p._restore_hp(4)
	if room==R.NEST and objects.size()>0 and G.distance(m.position,target)<80:charges=maxi(0,charges-1)
	if room in [R.SHADE,R.FIRE] and not m.has_meta("echo"):
		returns.append([m.position,m.kind,clock+(2.4 if room==R.FIRE else 0.65)])

func clear_foes():
	for m in w.mobs:m.queue_free()
	w.mobs.clear()
	w.indexed_count=-1
	hunter=null

func end_fight():
	fighting=false
	w.arrows.clear()
	hazards.clear()
	objects.clear()
	w.magnetize()
	finished=true
	message=""

func gift(i:=-1,quality:=0):rewards.append([i,quality])

func vitality(n:float):
	p.vitality+=n
	p._rebuild_stats()
	if n>0:p._restore_hp(n)

func victory():
	if room==R.OSSUARY and round_no==1:
		round_no+=1
		spawn(6+region)
		return
	var eggs:=objects.size()
	end_fight()
	match room:
		R.POWER,R.HASTE,R.REACH:
			stacks[room-1]+=1
			announce(DETAILS[room-1])
		R.LIFE:
			vitality(p.max_health*0.1)
			announce("Vitality increased")
		R.GOLD:announce("Treasury cleared")
		R.OSSUARY:empower(0.5)
		R.ARMORY:forge()
		R.TIME:
			if timer>0:gift(-1,2)
			else:announce("Time expired")
		R.PIT:pit()
		R.GLASS:
			gift(-1,1 if flawless else 0)
			if flawless:gift(-1,2 if dodged else 1)
		R.HUNT:
			p.dash_bonus+=0.15
			p._rebuild_stats()
			announce("+15% dash range")
		R.BELLS:
			empower(0.5)
			empower(0.5)
		R.NEST:
			if eggs==3:c.get_node("Life/Nest").bonus_lives+=1
			if eggs>0:gift(-1,1)
			announce("%d eggs saved"%eggs+("   +1 life" if eggs==3 else ""))
		R.ABYSS:abyss()
		R.MIRROR:empower(-1)
		R.BLACK_SUN:gift(-1,3)
		R.WAR:
			gift(-1,1)
			if charges==2:gift(-1,2)
		R.PRISON:
			companion=4
			announce("Freed ally for three chambers")
		R.MIMIC:gift(-1,1)
		R.DUEL:
			gift(dispute[0],1)
			gift(dispute[1],1)
		_:gift(patron_trial,1 if patron_trial>=0 else 0)

const M:=preload("res://descent_mutations.gd")
const MODS:=M.LIST

func equipped(id:int)->int:
	for old in mutations:
		if M.slot(old)==M.slot(id):return old
	return -1

func equip(id:int):
	var old:=equipped(id)
	if old>=0:mutations.erase(old)
	mutations.append(id)
	p.forge.configure(mutations)
	announce(MODS[id][0])

func ask(rows:Array,action:Callable,optional:=false,detail:=""):
	p.clear_combat_input()
	menu.present(self,R.NAMES[room],detail if detail!="" else "Gold    %d     •     %s"%( [c.house.spendable,NAMES[region]] ),rows,action,optional)

func forge(replace:=-1):
	var ids:=[]
	var rows:=[]
	for i in MODS.size():
		if i not in mutations and (replace<0 or M.slot(i)==M.slot(replace)):ids.append(i)
	while ids.size()>3:ids.remove_at(rng.randi()%ids.size())
	for i in ids:rows.append(MODS[i])
	ask(rows,func(j):equip(ids[j]),false,"One per slot    •    Select a move to preview it")

func empower(amount:float):
	var keys:Array=c.patrons.powers.keys()
	if keys.is_empty():gift(-1,2);return
	var k:int=keys[rng.randi()%keys.size()]
	c.patrons.powers[k]+=amount if amount>0 else c.patrons.powers[k]
	c.patrons.refresh_infusions()
	announce(B.GIFTS[k/7][k%7][0]+" empowered")
	c.patrons.flare(p.position,k/7,100)

func pit():
	if round_no==5:
		c.house.gold+=30
		gift(-1,3)
		return
	ask([["Cash out","Keep %d gold and a boon."%(round_no*4)],["Fight again","Risk the purse. Round five pays 30 gold + Legendary."]],func(j):
		if j==0:
			c.house.gold+=round_no*4
			gift(-1,mini(round_no-1,2))
		else:
			round_no+=1
			finished=false
			fighting=true
			spawn(3+round_no*2+region),false,"Colosseum    •    Round %d of 5 complete"%round_no)

func abyss():
	ask([["Hollow Bone","+50% damage. Take 25% more damage."],["Frantic Heart","+40% attack speed. Take 30% more damage."],["Broken Wings","+45% radius. Take 20% more damage."]],func(j):
		curses.append(j)
		stacks[j]+=[2,2,3][j],false,"Choose a curse. A Confessional can lift it.")

func pay(n:int)->bool:
	if c.house.spendable<n:
		announce("Need %d gold"%n)
		return false
	c.house.gold-=n
	return true

func serve():
	finished=true
	message=""
	match room:
		R.SMITH:
			if mutations.is_empty():forge()
			else:ask([["Temper","Add a free weapon mutation."],["Reforge","Reroll "+MODS[mutations.back()][0]+" and gain +25% damage.",5]],func(j):
				if j==1:
					if not pay(menu.price(j)):finished=false;return
					var old:int=mutations.back()
					stacks[0]+=1
					forge(old)
				else:forge())
		R.REST:
			ask([["Roost","Recover 50% of maximum HP."],["Refill","Restore all healing flasks."],["Strengthen","Gain 100 maximum HP and heal 100 HP."],["Sanctuary","Ignore the next two damaging hits."]],func(j):
				match j:
					0:p._restore_hp(p.max_health*0.5)
					1:p.potions=p.MAX_FLASKS
					2:vitality(10)
					3:ward+=2
			)
		R.SHOP:
			ask([["Tonic","Recover 300 HP.",3],["Flask","Refill all flasks.",5],["Patron gift","Choose a Rare or better boon.",10],["Mutation","Choose a new weapon mutation.",15],["Leave","Continue the descent."]],func(j):
				if j==4:return
				finished=false
				if not pay(menu.price(j)):return
				match j:
					0:p._restore_hp(30)
					1:p.potions=p.MAX_FLASKS
					2:gift(-1,1)
					3:forge()
			)
		R.DEN:
			ask([["Roulette","Place a bet at the tabby’s table."],["Three reels","2 gold   •   Pair pays 3, triple grants an Epic boon."],["Double or nothing","5 gold   •   Even odds to win 10."],["Leave","Keep your winnings."]],func(j):
				if j==3:return
				finished=false
				if j==0:c.house.roulette.open()
				elif j==1 and pay(2):
					var a:=rng.randi_range(1,5)
					var b:=rng.randi_range(1,5)
					var x:=rng.randi_range(1,5)
					var result:="%d  |  %d  |  %d    "%[a,b,x]
					if a==b and b==x:gift(-1,2)
					elif a==b or a==x or b==x:c.house.gold+=3;announce(result+"+3 gold")
					else:announce(result+"Miss")
				elif j==2 and pay(5):
					if rng.randi()%2:c.house.gold+=10;announce("Won 10 gold")
					else:announce("Lost 5 gold"))
		R.LIBRARY:
			ask([["Rewrite","Trade a boon for an Epic choice."],["Atlas","Reveal an extra gate in future chambers."],["Hidden stair","Open a secret route from this library."]],func(j):
				if j==0:surrender(false)
				elif j==1:glimpsed=true
				elif chamber<6:
					if R.SECRET not in gates:gates[mini(2,gates.size()-1)]=R.SECRET
				else:c.house.gold+=12;gift(-1,2))
		R.CONFESS:
			ask([["Absolve","Lift your last curse, keeping its power." if curses else "No curse to lift."],["Tithe","Give up a boon to restore all health." if c.patrons.powers else "No boon to surrender."],["Renounce","Leave a patron and choose another." if c.patrons.sworn else "No patron to renounce."],["Leave","Keep your vows."]],func(j):
				if j==0:
					if curses.is_empty():announce("No curses to lift")
					else:curses.pop_back()
				if j==1:surrender(true)
				if j==2:renounce(false))
		R.BLOOD,R.DEBT,R.SACRIFICE,R.FORGOTTEN:
			ask([["Accept","The price lasts for the rest of this run." if room!=R.DEBT else "Spend all %d saved gold for +%d%% power."%[c.house.spendable,mini(100,int(c.house.spendable*2.5))]],["Decline","Leave without paying."]],func(j):
				if j==1:return
				match room:
					R.BLOOD:
						if p.max_health<25:announce("Too little vitality");return
						vitality(-p.max_health*0.2)
						p.health=minf(p.health,p.max_health)
						gift(-1,2)
					R.DEBT:
						var value:int=c.house.spendable
						if pay(value):might+=minf(1,value*0.025)
					R.SACRIFICE:
						if p.MAX_FLASKS<1:announce("No flask left");return
						p.MAX_FLASKS-=1
						p.potions=mini(p.potions,p.MAX_FLASKS)
						p.extra_dashes+=1
					R.FORGOTTEN:renounce(true)
			,false,R.NOTES[room])
		R.WAR:
			ask([["Side with owls","Defeat crow infantry."],["Side with crows","Defeat armored owl wardens."],["Fight both","Win two boons."],["Slip away","No reward."]],func(j):
				if j==3:return
				charges=j
				begin()
				for k in (12 if j==2 else 6):
					add_guard(k%3 if j==2 else j*2,layout.spawns[k]))
		R.PRISON:
			begin()
			rival(false,station)
			spawn(3)
		R.MIMIC:
			objects.remove_at(closest())
			charges+=1
			if rng.randf()<charges*0.09:
				begin()
				rival(false,p.position)
				announce("Mimic!")
			else:
				c.house.gold+=2
				finished=objects.is_empty()
				announce("+2 gold")
		R.KNIGHT:
			ask([["Take the blade","Gain a mutation. His spirit will hunt you at the boss."],["Pay respects","Leave him undisturbed."]],func(j):
				if j==0:haunted=true;forge())
		R.DUEL:
			ask([[B.NAMES[dispute[0]],"Endure the wrath of "+B.NAMES[dispute[1]]],[B.NAMES[dispute[1]],"Endure the wrath of "+B.NAMES[dispute[0]]]],func(j):
				if j==1:dispute.reverse()
				patron_trial=dispute[1]
				begin()
				spawn(10))
		R.SECRET:c.house.gold+=12;gift(-1,2)

func surrender(heal:bool):
	var keys:Array=c.patrons.powers.keys()
	var rows:=[]
	for k in keys:rows.append([B.GIFTS[k/7][k%7][0],B.NAMES[k/7],B.symbol(k/7,k%7)])
	if rows.is_empty():announce("No boon to surrender");return
	ask(rows,func(j):
		if j<0:finished=false;return
		var key:int=keys[j]
		c.patrons.dev_set(key/7,key%7,0,true)
		if heal:p._restore_hp(p.max_health)
		else:gift(-1,2),true,"Choose the boon to surrender")

func renounce(forbidden:bool):
	var rows:=[]
	for i in c.patrons.sworn:rows.append([B.NAMES[i],"Remove all their gifts and shared miracles.",B.symbol(i)])
	if rows.is_empty():announce("No patron to renounce");return
	ask(rows,func(j):
		if j<0:finished=false;return
		var i:int=c.patrons.sworn.pop_at(j)
		for k in 7:c.patrons.dev_set(i,k,0,true)
		for k in c.patrons.pairs.keys():
			if i in B.PAIRS[k].slice(0,2):c.patrons.pairs.erase(k)
		gift(-1,3 if forbidden else 1),true,"Choose a patron to renounce")

func begin():
	finished=false
	fighting=true
	open=false
	near=-1
	message=""

func closest()->int:
	var best:=-1
	for i in objects.size():
		if G.distance(objects[i],p.position)<106 and layout.clear_line(objects[i],p.position):best=i
	return best

func accessible()->bool:
	if room==R.MIMIC:return closest()>=0
	return G.distance(p.position,station)<115 and layout.clear_line(p.position,station)

func interact()->bool:
	if not visible or not p.is_physics_processing() or not rewards.is_empty():return false
	if fighting and room==R.BELLS and closest()>=0:
		var at:Vector2=objects.pop_at(closest())
		c.patrons.flare(at,8,80)
		return true
	if near<0 and not fighting and not finished and room!=R.SILENCE and accessible():
		serve()
		return true
	if not open or near<0 or not w.beads.is_empty():return false
	if gates[near]==R.EXIT:
		w.reset()
		c.damage_ticks.clear()
		hide()
		c.get_node("Dungeon").queue_redraw()
		c.summon_boss_priest()
	else:
		room=gates[near]
		path=path*3+near
		chamber+=1
		c.start_stage(region,c.get_node("Owl").dev_mode,true)
	return true

func advance(dt:float):
	if not visible or p.health<=0:return
	var prev:=int(clock*15)
	clock+=dt
	hint_left-=dt
	if prev!=int(clock*15):
		queue_redraw()
		c.get_node("HUD/Bars").queue_redraw()
	update_preview(dt)
	if fighting:
		combat(dt)
		return
	if not rewards.is_empty():
		if not w.beads.is_empty():w.magnetize();return
		var reward:Array=rewards.pop_front()
		grade=reward[1]
		var i:int=reward[0]
		if i>=0 and not c.patrons.pool().has(i):i=-1
		c.patrons.menu.open("chamber",i,grade>0)
		return
	if not finished and room==R.SILENCE:
		timer=timer+dt if p.position.distance_to(last_pos)<0.1 else 0
		last_pos=p.position
		if timer>=5:
			finished=true
			gift(-1,2)
			return
	open=(finished or room in [R.MIMIC,R.SHOP,R.DEN]) and w.beads.is_empty()
	near=-1
	if open:
		for j in gates.size():
			if G.distance(p.position,layout.gates[j])<100 and layout.clear_line(p.position,layout.gates[j]):near=j

# Read a gate before committing to its shorter interaction radius.
func update_preview(dt:float):
	var best:=-1
	var distance:=INF
	for j in gates.size():
		var gap:=G.distance(p.position,layout.gates[j])
		if gap> (230 if j==preview_gate else 205) or gap>=distance:continue
		if not layout.clear_line(p.position,layout.gates[j]):continue
		distance=gap
		best=j
	var before:=preview_age
	if best!=preview_gate or (best>=0 and gates[best]!=preview_id):
		preview_gate=best
		if best>=0:
			preview_age=0
			preview_id=gates[best]
		queue_redraw()
	preview_age=move_toward(preview_age,1.0 if best>=0 else 0.0,dt*(3.2 if best>=0 else 6.0))
	if preview_age!=before:c.get_node("HUD/Bars").queue_redraw()

func gate_card(h:Control):
	var id:=preview_id
	var u:=smoothstep(0,0.78,preview_age)
	var reveal:=smoothstep(0.22,1.0,preview_age)
	var ink:=ThemeArt.accent(id)
	var usable:=int(h.size.x)-(196 if c.get_node("Owl").dev_mode else 0)
	var width:=mini(504,usable-32)
	var font:=ThemeDB.fallback_font
	var y0:=62.0-7*(1-u) if fighting else h.size.y-174+21*(1-u)
	var pos:=Vector2((usable-width)/2,y0).round()
	var box:=Rect2(pos,Vector2(width,64))
	h.draw_rect(box.grow(2),Color("070611",u*0.94))
	h.draw_rect(box,Color(ink,0.09*u))
	for y in [0,64]:
		var mid:=pos+Vector2(width/2,y)
		h.draw_line(mid-Vector2(width*0.5*u,0),mid+Vector2(width*0.5*u,0),Color(ink,u*0.84),2)
	var pt:=pos+Vector2(34,32)
	var pulse:=sin(PI*preview_age)
	for side in [-1,1]:
		var tip:=pos+Vector2(width*0.5*(1+side*u),32)
		h.draw_colored_polygon([tip+Vector2(-6,0),tip+Vector2(0,-10),tip+Vector2(6,0),tip+Vector2(0,10)],Color(ink,u))
		for j in 3:
			var spark:=pt+Vector2(side*(18+j*4+16*preview_age),14-j*12-10*preview_age)
			h.draw_rect(Rect2(spark.round(),Vector2(3,3)),Color(ink,pulse))
	h.draw_colored_polygon([pt+Vector2.UP*28,pt+Vector2.RIGHT*28,pt+Vector2.DOWN*28,pt+Vector2.LEFT*28],Color(ink,0.22*u))
	var symbol:=B.symbol(id-R.STORM) if id>=R.STORM and id<=R.STONE else ThemeArt.relief(id)
	h.draw_texture_rect(symbol,Rect2(pt-Vector2(18,16),Vector2(36,32)).grow(round(5*pulse)),false,Color(1,1,1,u))
	h.draw_string(font,pos+Vector2(68+round(14*(1-u)),21),R.NAMES[id],HORIZONTAL_ALIGNMENT_LEFT,width-166,16,Color(ink,u))
	var prompt:="Sealed" if not open else (KeyboardOnly.hint("[E]","[Y]")+"  Enter" if near==preview_gate and near>=0 else "Approach")
	h.draw_string(font,pos+Vector2(width-106,21),prompt,HORIZONTAL_ALIGNMENT_RIGHT,92,13,Color(1,0.93,0.77,u))
	h.draw_multiline_string(font,pos+Vector2(68,40+round(5*(1-reveal))),R.NOTES[id],HORIZONTAL_ALIGNMENT_LEFT,width-78,12,2,Color(1,1,1,reveal))

func combat(dt:float):
	timer-=dt
	cooldown-=dt
	tick-=dt
	ally_tick-=dt
	if companion>0 and ally_tick<=0 and w.mobs.size()>0:
		ally_tick=1.6
		p.orbit.arc_flash(p.position+Vector2(32,-24),w.mobs[0].position)
		c.patrons.zone(w.mobs[0].position,96,1,1.5,"bolt",0.2)
	for a in returns.duplicate():
		if a[2]<=clock:
			add_guard(a[1],a[0],true)
			returns.erase(a)
	if room==R.HUNT and w.mobs.size()==1 and w.mobs.front()==hunter:clear_foes()
	if room in [R.NEST,R.BELLS]:
		if cooldown<=0 and not objects.is_empty():
			if w.mobs.size()<16:spawn(3)
			round_no+=1
			cooldown=4
		if room==R.NEST and not objects.is_empty():
			target=objects[0]
			if tick<=0:
				for m in w.mobs:
					if G.distance(m.position,target)<55:
						charges+=1
						tick=1
						if charges>=6:
							objects.pop_front()
							charges=0
						break
			if timer<=0 or objects.is_empty():clear_foes()
			else:return
		elif not objects.is_empty():return
	if room==R.GOLD and timer<=0:clear_foes()
	if w.mobs.is_empty() and returns.is_empty():
		victory()
		return
	if room==R.BLACK_SUN and timer<=0:
		timer=1
		p.absorb_damage(2,true)
	if patron_trial>=0:trial(dt)

func sunlight()->Vector2:
	return bound(station+Vector2.from_angle(clock*0.8)*G.SCALE*190)

func blocked(m)->bool:
	if m==hunter:return true
	if room==R.SUN and G.distance(m.position,sunlight())<124:return true
	if room==R.ICE and not m.has_meta("thawed"):
		m.set_meta("thawed",true)
		c.patrons.flare(m.position,4,60)
		return true
	return false

func trial(dt:float):
	if room==R.WIND:p.position=layout.slide(p.position,p.position+Vector2.from_angle(floor(clock/3)*2.4)*G.SCALE*dt*92)
	if room==R.ICE:
		var move:Vector2=p.position-last_pos
		ice=ice.lerp(move.limit_length(3),0.12)
		p.position=layout.slide(p.position,p.position+ice*0.48)
		last_pos=p.position
	if room not in [R.STORM,R.ROT,R.STONE,R.DUEL]:return
	if cooldown<=0:
		cooldown=1.25 if room!=R.DUEL else 0.95
		hazards.append([p.position,clock+0.9])
		if room==R.STONE:hazards.append([bound(p.position+Vector2.from_angle(rng.randf()*TAU)*G.SCALE*120),clock+0.9])
	for a in hazards.duplicate():
		var left:float=a[1]-clock
		if left>0:continue
		var radius:=68.0
		if room==R.ROT:radius=minf(118,40-left*28)
		if G.distance(a[0],p.position)<radius:w.damage(6 if room==R.ROT else 13)
		if room==R.ROT and left> -4:continue
		if room==R.STORM:c.patrons.zone(a[0],185,0,2,"chain")
		if room==R.STONE and not p.has_dodge_iframes() and G.distance(a[0],p.position)<200:p.stun_left=maxf(p.stun_left,0.08)
		c.patrons.flare(a[0],patron_trial,90)
		hazards.erase(a)

func _physics_process(dt):
	if not enabled or not haunted or visible or c.cleared or not p.is_physics_processing() or not (c.in_branch() or c.room==c.Room.ARENA):return
	spirit-=dt
	if spirit<=0:
		spirit=6
		target=p.position
		c.patrons.flare(target,2,135)
	elif spirit<=5 and spirit+dt>5:
		c.patrons.flare(target,7,130)
		if G.distance(target,p.position)<130 and not p.evaded_boss_attack():p.absorb_damage(12)

func incoming(amount:float)->float:
	if ward>0 and amount>0:ward-=1;return 0
	var factor:=1.0
	for i in curses:factor+=[0.25,0.30,0.20][i]
	return amount*factor

func caption(h:Control):
	var line:=message
	if fighting:
		line="%d foes"%w.mobs.size()
		match room:
			R.TIME,R.GOLD:line+="    %ds left"%maxi(0,ceili(timer))
			R.NEST:line="%d eggs    %ds    Shell %d/6"%[objects.size(),ceili(timer),6-charges]
			R.BELLS:line=KeyboardOnly.hint("[E]","[Y]")+"   Ring bell" if closest()>=0 else line+"    %d bells left"%objects.size()
			R.GLASS:line+="    "+("Flawless" if flawless else "Glass broken")
			R.HUNT:line="Avoid the hunter    •    %d prey"%maxi(0,w.mobs.size()-1)
			R.PIT:line+="    Round %d / 5"%round_no
			R.BLACK_SUN:line+="    Kill to heal"
			R.DUEL:line+="    Wrath of "+B.NAMES[patron_trial]
	elif open:line="Visit the pelican or choose a gate" if room==R.SHOP and not finished else "Choose a gate"
	if not fighting and not finished and room!=R.SILENCE and accessible():
		match room:
			R.SHOP:line=KeyboardOnly.hint("[E]","[Y]")+"   Trade with the pelican"
			R.SMITH:line=KeyboardOnly.hint("[E]","[Y]")+"   Forge with the puffin"
			R.MIMIC:line=KeyboardOnly.hint("[E]","[Y]")+"   Open chest   •   %d%% risk"%((charges+1)*9)
			_:line=KeyboardOnly.hint("[E]","[Y]")+"   Interact"
	if hint_left>0:line=hint
	if near>=0:line="Choose a gate"
	elif not rewards.is_empty() or finished and not w.beads.is_empty():line="Gathering experience…"
	var center:=h.size.x/2
	var ink:=ThemeArt.accent(skin)
	h.draw_rect(Rect2(center-157,7,314,48),Color("0b0b15ee"))
	h.draw_line(Vector2(center-157,7),Vector2(center+157,7),ink,2)
	h.draw_string(ThemeDB.fallback_font,Vector2(center-157,26),"%s    %d / 7"%[R.NAMES[room],chamber+1],HORIZONTAL_ALIGNMENT_CENTER,314,15,ink)
	h.draw_string(ThemeDB.fallback_font,Vector2(center-157,45),line,HORIZONTAL_ALIGNMENT_CENTER,314,12,Color.WHITE)
	if preview_age>0:gate_card(h)
	elif near<0 and (clock<5 or (not finished and not fighting)):
		h.draw_rect(Rect2(center-274,59,548,23),Color("0b0b15df"))
		h.draw_string(ThemeDB.fallback_font,Vector2(center-274,75),R.NOTES[room],HORIZONTAL_ALIGNMENT_CENTER,548,12,ink)
	h.draw_string(ThemeDB.fallback_font,Vector2(h.size.x-188,h.size.y-18),"%d gold    •    Tab   Map"%c.house.spendable,HORIZONTAL_ALIGNMENT_CENTER,180,13,Color("ffdfad"))

func floor_art(layer:Node2D):Art.floor_art(layer,region,layout,skin)

func ring(at:Vector2,r:float,ink:Color):
	draw_set_transform(at,0,G.SCALE)
	draw_circle(Vector2.ZERO,r,Color(ink,0.16))
	draw_arc(Vector2.ZERO,r,0,TAU,48,ink,2)
	draw_set_transform(Vector2.ZERO)

func marker(at:Vector2,id:int):
	var ink:=ThemeArt.accent(id)
	ring(at,34,ink)
	var pt:=at-Vector2(0,23+round(2*sin(clock*3)))
	for j in 4:draw_circle(pt,31-j*6,Color(ink,0.048))
	if id==R.BELLS:
		for x in [-1,1]:draw_rect(Rect2(at+Vector2(x*25-2,-54),Vector2(5,54)),Color("876044"))
		draw_rect(Rect2(at-Vector2(32,57),Vector2(64,5)),Color("bc9264"))
		draw_line(at-Vector2(0,54),pt,ink,2)
		draw_set_transform(pt,sin(clock*3)*0.12)
		ThemeArt.stamp(self,id,Vector2.ZERO,3)
		draw_set_transform(Vector2.ZERO)
	else:ThemeArt.stamp(self,id,pt,3)

func _draw():
	if not visible:return
	Art.ambient(self,region,clock,layout,skin)
	if c.get_node("Owl").dev_mode:layout.draw_hitboxes(self)
	var gate_view:Rect2=(get_canvas_transform().affine_inverse()*get_viewport_rect()).grow(260)
	for j in gates.size():
		if not gate_view.has_point(layout.gates[j]):continue
		var id:int=gates[j]
		if preview_gate==j:
			var glow:=ThemeArt.accent(id)
			for k in 2:
				var u:=fmod(clock*0.75+0.5*k,1.0)
				draw_set_transform(layout.gates[j],0,G.SCALE)
				draw_arc(Vector2.ZERO,52+u*40,0,TAU,40,Color(glow,(1-u)*preview_age*0.8),3)
				draw_set_transform(Vector2.ZERO)
		Art.door(self,layout.gates[j],clock,ThemeArt.accent(id),R.NAMES[id],open,near==j,id,-1 if j==0 else 1)
	if room in [R.SMITH,R.SHOP]:
		draw_set_transform(station,0,Vector2(1,0.28))
		draw_circle(Vector2.ZERO,39,Color("090813ad"))
		draw_set_transform(Vector2.ZERO)
		Trades.bird(self,room,station,clock)
		if not finished and accessible():
			var key:=station+Vector2(0,-116+round(2*sin(clock*4)))
			draw_rect(Rect2(key-Vector2(11,10),Vector2(22,20)),Color("14111af0"))
			draw_rect(Rect2(key-Vector2(11,10),Vector2(22,20)),Color("eac272"),false,1)
			draw_string(ThemeDB.fallback_font,key+Vector2(-10,5),"E",HORIZONTAL_ALIGNMENT_CENTER,20,14,Color.WHITE)
	elif not fighting and not finished and room not in [R.MIMIC,R.SILENCE]:
		if room==R.DEN:c.house.roulette.table(self,station,clock)
		else:marker(station,room)
	for at in objects:
		if room==R.STONE:ring(at,41,B.tint(8))
		elif room==R.NEST:
			ring(at,28,Color("ffbc65") if at==target else Color.WHITE)
			for y in 10:
				var width:int=[2,4,5,6,7,7,7,6,5,3][y]
				draw_rect(Rect2(at.x-width,at.y-20+2*y,2*width,2),Color("ffefd3") if y<7 else Color("cc965c"))
			if at==target:draw_rect(Rect2(at.x-12,at.y-25,24-4*charges,3),Color("82eeaa"))
		else:marker(at,room)
	for a in returns:marker(a[0],room)
	if companion>0 and fighting and Mob.sheets.size()>1:
		var ally:Vector2=p.position+Vector2(32,-24+round(sin(clock*4)*3))
		draw_texture_rect(Mob.sheets[1],Rect2(ally-Vector2(14,18),Vector2(28,36)),false,Color("a2ffe3ee"))
	if fighting and room==R.SUN:ring(sunlight(),124,B.tint(1))
	if fighting and room==R.WIND:
		var wind:=Vector2.from_angle(floor(clock/3)*2.4)*G.SCALE
		for j in 48:
			var at:Vector2=p.position+Vector2(j*257%840-420,j*91%450-225)+wind*fmod(clock*150,100)
			draw_line(at,at+wind*20,Color("b5fff898"),2)
	if fighting and room==R.ICE:
		for m in w.mobs:
			if not m.has_meta("thawed"):ring(m.position,29,B.tint(4))
	for a in hazards:
		var left:float=a[1]-clock
		var radius:=minf(118,40-maxf(-4,minf(left,0))*28) if room==R.ROT else 68.0
		ring(a[0],radius,B.tint(patron_trial))
		if left>0:
			ring(a[0],radius*left/0.9,Color.WHITE)
			if room==R.STONE:
				var at:Vector2=a[0]-Vector2(0,round(left*185))
				draw_rect(Rect2(at-Vector2(12,10),Vector2(24,20)),Color("55475b"))
				draw_rect(Rect2(at-Vector2(9,14),Vector2(14,9)),Color("cab295"))
