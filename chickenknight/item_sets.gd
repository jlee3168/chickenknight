extends RefCounted
const Book:=preload("res://patron_book.gd")
const NAMES:=["Storm Choir","Sun Guard","Night Watch","Carrion Court","Rimebound","Ash Covenant","Gale Riders","Red Chalice","Iron Roost","Eclipse"]
# Stable item IDs retain guide sightings and casino unlocks from earlier runs.
const ORIGINAL:=[2,8,1,6,0,3,6,6,7,4,5,0,7,4,3,2,7,1,8,4,6,3,6,5,1,1,8,1,5,0,3,8,6,5,7,8,2,-1,4,-1]
# Name, tier, set, silhouette, stat bonuses. HP and damage use internal units.
const EXTRA:=[
	["Copper Conductor",0,0,0,{"crit":2,"haste":3}],
	["Static Quill",0,0,1,{"haste":5}],
	["Stormglass",1,0,2,{"crit":5,"crit_damage":10}],
	["Bell of Thunder",1,0,3,{"power":12,"push":15}],
	["Chapel Key",0,1,4,{"defense":5}],
	["Gilt Cuirass",1,1,5,{"defense":10,"hp":6}],
	["Votive Wick",0,1,6,{"regen":0.2,"ward":2}],
	["Quiet Talon",0,2,7,{"crit":3}],
	["Smuggler’s Hood",0,2,8,{"move":3,"crit_damage":8}],
	["Midnight Needle",1,2,0,{"pierce":35}],
	["Mirror Shard",1,2,2,{"power":15,"crit_damage":10}],
	["Tarnished Tithe",0,3,4,{"luck":4}],
	["Bog Lantern",0,3,6,{"pickup":24,"xp":5}],
	["Adder’s Flask",1,3,9,{"affliction":25}],
	["Mire Bell",0,3,3,{"xp":10}],
	["Icebound Coat",0,4,5,{"ward":4}],
	["Glacier Shard",1,4,2,{"power":10,"reach":6}],
	["Hoarfrost Ring",0,4,10,{"reach":5}],
	["Coalheart",0,5,2,{"hp":8}],
	["Cinder Wick",0,5,6,{"damage":0.4}],
	["First Light",1,5,0,{"charge":30}],
	["Firebird Pinion",1,5,1,{"affliction":15,"regen_pct":0.3}],
	["Tailwind Quill",0,6,1,{"move":4,"dash":5}],
	["Barbed Talon",0,7,7,{"wounded":12}],
	["Leech Flask",1,7,9,{"drain":2}],
	["Oath Band",0,7,10,{"hp":5,"resolve":8}],
	["Siege Plate",0,8,5,{"defense":4,"push":12}],
	["Stone Signet",0,8,10,{"thorns":0.6,"hp":4}],
	["Gatebreaker",1,8,4,{"charge":20,"push":25}],
	["Tempest Crown",2,0,8,{"power":25,"crit":5}],
	["Cathedral Bell",2,1,3,{"ward":12,"power":15}],
	["Raven’s Pact",3,2,10,{"pierce":50,"crit_damage":35}],
	["Plague Mask",2,3,8,{"affliction":40,"luck":6}],
	["Winterglass",2,4,9,{"ward":10,"reach":10}],
	["Ember Reliquary",2,5,3,{"charge":35,"power":20}],
	["Sky Talon",2,6,7,{"move":8,"haste":12}],
	["Martyr’s Candle",3,7,6,{"drain":4,"wounded":30}],
	["Eclipse Diadem",3,9,8,{"all":12,"crit":6}],
	["Eclipse Mantle",3,9,5,{"defense":16,"ward":12}],
	["Eclipse Feather",3,9,1,{"move":10,"haste":15}],
	["Eclipse Key",3,9,4,{"luck":16,"xp":25}],
	["Eclipse Seal",3,9,10,{"pierce":50,"charge":50}]
]
# Each breakpoint adds to earlier ones. The rarest sets have larger payoffs.
const BONUSES:=[
	[{"crit":5},{"power":20,"haste":6},{"crit_damage":40},{"haste":5},{"power":15},{"crit":5,"crit_damage":20}],
	[{"defense":10},{"power":20,"ward":5},{"ward":15},{"hp":6},{"power":12},{"defense":8},{"ward":8,"regen_pct":0.3}],
	[{"pierce":25},{"power":25,"crit":4},{"pierce":50},{"crit_damage":15},{"haste":6},{"pierce":25,"crit":4}],
	[{"xp":15},{"power":25,"luck":5},{"affliction":45},{"pickup":16},{"affliction":15},{"luck":5},{"affliction":20,"power":15}],
	[{"ward":6},{"power":20,"reach":5},{"defense":20},{"ward":5},{"reach":6,"power":15}],
	[{"charge":20},{"power":25,"regen_pct":0.3},{"charge":40},{"hp":6},{"charge":15},{"power":15},{"charge":20,"regen_pct":0.3}],
	[{"move":6},{"power":15,"dash":8},{"haste":16},{"dash":6},{"power":15},{"move":4,"haste":8}],
	[{"wounded":20},{"power":25,"drain":1},{"drain":4},{"resolve":10},{"affliction":15},{"wounded":20,"drain":1}],
	[{"push":35},{"power":20,"thorns":1},{"reach":15},{"defense":8},{"thorns":0.6,"reach":5}],
	[{"all":30,"ward":20},{"crit":20,"crit_damage":60},{"all":50,"haste":30,"drain":8}]
]
const TEXT:={"crit":"+%s crit points","crit_damage":"+%s%% crit damage","haste":"+%s%% attack speed","push":"+%s%% knockback","defense":"+%s defense","hp":"+%s max HP","regen":"+%s HP/s","regen_pct":"+%s%% max HP/s","ward":"+%s recharging shield","move":"+%s%% speed","pierce":"+%s%% first technique power","charge":"+%s%% second technique power","power":"+%s%% %s boon damage","all":"+%s%% all boon damage","luck":"+%s luck","pickup":"+%s px XP pickup","xp":"+%s%% XP","affliction":"+%s%% ailment damage","reach":"+%s%% radius","damage":"+%s damage","dash":"+%s%% dash range","wounded":"+%s%% damage below 40%% HP","drain":"+%s%% lifesteal","resolve":"+%s%% attack speed below half HP","thorns":"+%s contact damage"}
static func group(id:int) -> int:return ORIGINAL[id] if id<40 else EXTRA[id-40][2]
static func tint(i:int) -> Color:return Book.tint(i) if i<9 else Color("df9fff")
static func describe(stats:Dictionary,i:int) -> String:
	var words:=PackedStringArray()
	for key in stats:
		var value:float=stats[key]
		if key in ["hp","regen","ward","damage","thorns"]:value*=preload("res://combat_units.gd").SCALE
		words.append(TEXT[key]%[str(int(value)) if value==int(value) else str(value),Book.NAMES[i]] if key=="power" else TEXT[key]%(str(int(value)) if value==int(value) else str(value)))
	return " · ".join(words)
const FINISHERS:=[
	"Lightning chains to 2 extra foes",
	"Reflect for 20 shield for 6s, up to 25% max HP",
	"Shadow echoes heal 3% of damage",
	"Poison applies an extra stack",
	"5 Chill freezes for 1s",
	"Burning kills explode for 75% damage",
	"Thousand Cuts triggers every 2 attacks",
	"Bleed applies an extra stack",
	"U fractures for 3s (+60% next direct hit)",
	""
]
static func maximum(i:int) -> int:return BONUSES[i].size()+2
static func threshold(i:int,n:int) -> bool:return n>=3 and n<=maximum(i)

static func effect(i:int,n:int) -> String:
	var text:=describe(BONUSES[i][n-3],i)
	if n==5 and not FINISHERS[i].is_empty():text+=" · "+FINISHERS[i]
	return text

func crest(i:int) -> bool:return counts[i]>=5

var counts:=PackedInt32Array()
var stats:={}
var patron:=PackedFloat32Array()
func _init() -> void:
	counts.resize(NAMES.size())
	patron.resize(9)
func add(i:int,mods:Dictionary) -> void:
	for key in mods:
		if key=="power":patron[i]+=mods[key]
		else:stats[key]=bonus(key)+mods[key]
func rebuild(player) -> void:
	counts.fill(0)
	patron.fill(0)
	stats.clear()
	for id in player.stacks:
		if id==10 or player.stack_count(id)<=0:continue
		var i:=group(id)
		counts[i]+=1
		if id>=40:add(i,EXTRA[id-40][4])
	if player.stack_count(10)>0:counts[group(10)]+=1
	for i in counts.size():
		for j in clampi(counts[i]-2,0,BONUSES[i].size()):add(i,BONUSES[i][j])
func bonus(key:String) -> float:return stats.get(key,0.0)
func boon_damage(i:int) -> float:return 1+(bonus("all")+(patron[i] if i>=0 and i<9 else 0.0))/100

