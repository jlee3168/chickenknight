extends RefCounted
const Units:=preload("res://combat_units.gd")

# Each entry is also the label on the records screen.
const COMBAT:=[
	"Hits taken","Hardest hit taken","Critical hit rate","Lives lost","Play time","Bosses slain","Enemies slain","Best combo","Combo chains","Combo points",
	"Damage dealt","Damage taken","Biggest hit","Hits landed","Critical hits","Perfect dodges","Slashes","Axes thrown","Dashes","Flasks used","HP restored"]
const BUILD:=[
	"Attack speed","Slash damage","Slash radius","Critical chance","Critical damage","Knockback","Thorns","Luck","Defense","Max shield",
	"Max HP","Move speed","Dash distance","Dash charges","Regeneration","Lifesteal","Low HP haste"]
const LOOT:=[
	"Highest level","XP collected","XP bonus","Pickup range","Shield absorbed","Blessings taken","Chests opened","Corruptions",
	"Gold collected","Spins","Spin wins","Gold left","Most blessings","Top combo bonus","Best run kills"]
const H:=preload("res://heirloom_catalog.gd")
var pending_goals:={}
const B:=preload("res://patron_book.gd")
var pending_seals:={}
var current:={}
var lifetime:={}
var active:=false
var store
var seconds:=0.0
var linked:=false

func _init(tracker) -> void:
	store=tracker
	lifetime=store.profile.get_value("meta","records",{})
	for old in ["Dodge rolls","Dodge distance"]:
		var key:="Dashes" if old=="Dodge rolls" else "Dash distance"
		if lifetime.has(old) and not lifetime.has(key):lifetime[key]=lifetime[old]
	lifetime["Enemies slain"]=store.lifetime_kills()
	for id in H.GOALS:
		if H.available(store,id):continue
		var goal:Array=H.GOALS[id]
		if lifetime.get(goal[0],0)>=goal[1]:H.award(store,id,false)
		else:pending_goals[goal[0]]=id

	for i in B.GOALS.size():
		if not B.unlocked(store,i):pending_seals[B.GOALS[i][0]]=i

func check_goal(key:String) -> void:
	if pending_seals.has(key):
		var patron:int=pending_seals[key]
		if lifetime[key]>=B.GOALS[patron][1]:
			pending_seals.erase(key)
			if not store.profile.get_value("patron_seals",str(patron),false):
				store.profile.set_value("patron_seals",str(patron),true)
				if store.notices.is_empty():store.notice_time=3.5
				store.notices.append("Seal of "+B.NAMES[patron])
				store.flush()
	if not pending_goals.has(key):return
	var id:int=pending_goals[key]
	if lifetime[key]>=H.GOALS[id][1]:
		H.award(store,id)
		pending_goals.erase(key)

func begin(p) -> void:
	current.clear()
	seconds=0
	active=true
	add("Runs started")
	sample(p)
	if not p.get_parent().gauntlet:best("Highest level",1)

func finish(p,failed:bool) -> void:
	if not active:return
	sample(p)
	if not p.get_parent().gauntlet:best("Gold left",p.get_parent().house.gold)
	add("Defeats" if failed else "Victories")
	active=false
	store.flush()

func tick(delta:float) -> void:
	if not active:return
	seconds+=delta
	if seconds>=1:
		add("Play time",floori(seconds))
		seconds-=floori(seconds)

func _save() -> void:
	# ConfigFile holds this dictionary by reference for the life of the run.
	if not linked:
		store.profile.set_value("meta","records",lifetime)
		linked=true
	store.dirty=true

# Hit counters share a single profile update, even in a crowded slash.
func hit(dealt:float,passive:bool) -> void:
	if not active:return
	current["Damage dealt"]=current.get("Damage dealt",0.0)+dealt
	lifetime["Damage dealt"]=lifetime.get("Damage dealt",0.0)+dealt
	current["Hits landed"]=current.get("Hits landed",0.0)+1
	lifetime["Hits landed"]=lifetime.get("Hits landed",0.0)+1
	if not passive:
		current["Direct hits"]=current.get("Direct hits",0.0)+1
		lifetime["Direct hits"]=lifetime.get("Direct hits",0.0)+1
	_save()
	check_goal("Damage dealt")
	if dealt>current.get("Biggest hit",0.0):best("Biggest hit",dealt)

func add(key:String,amount:float=1.0) -> void:
	if not active or amount<=0:return
	current[key]=current.get(key,0)+amount
	lifetime[key]=lifetime.get(key,0)+amount
	_save()
	check_goal(key)

func best(key:String,value:float,lowest:=false) -> void:
	if not active:return
	if current.has(key) and (current[key]<=value if lowest else current[key]>=value):return
	current[key]=value
	if not lifetime.has(key) or (lifetime[key]>value if lowest else lifetime[key]<value):
		lifetime[key]=value
		_save()
		check_goal(key)

func sample(p) -> void:
	if not active or p.get_parent().gauntlet:return
	var values:=[1.0/p.attack_interval(),p.damage,p.SLASH_RADIUS*p.reach,p.crit,p.multiplier*100,p.knockback*100,p.thorns,p.luck,p.defense,p.max_shield,
		p.max_health,p.speed,p.dash_distance,p.max_dashes,p.regen,p.lifesteal,p.resolve]
	for i in BUILD.size():best(BUILD[i],values[i])
	best("XP bonus",p.xp_bonus)
	best("Pickup range",p.pickup_range)
	best("Most blessings",p.collected)

static func format_stat(key:String,value:float) -> String:
	if key in Units.STATS:value*=Units.SCALE
	if key=="Critical hit rate":return String.num(value,1).trim_suffix(".0")+"%"
	if key=="Play time":return "%d:%02d:%02d"%[int(value/3600),int(value/60)%60,int(value)%60]
	var unit:=""
	if key in ["Critical chance","Critical damage","Knockback","Lifesteal","Low HP haste","XP bonus","Top combo bonus"]:unit="%"
	if key in ["Attack speed","Regeneration"]:unit="/s"
	if key in ["Move speed"]:unit=" px/s"
	if key in ["Slash radius","Dash distance","Pickup range"]:unit=" px"
	var digits:=String.num(value,2).trim_suffix(".0")
	var point:=digits.find(".")
	for i in range((point if point>=0 else digits.length())-3,0,-3):
		digits=digits.insert(i,",")
	return digits+unit
