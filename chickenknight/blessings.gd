extends RefCounted
const Units:=preload("res://combat_units.gd")

const CAPACITY:=20
const Sets:=preload("res://item_sets.gd")
static var NAMES := ["Pencil Sharpener","Knockback Book","Thorns Book","Celsius","Sniper Lens","16-Leaf Clover","Dash Feather","Armadillo Plush","Razer Blade","Golden Apple","Lucky Egg","FMJ","Vlad’s Left Nut","Crutches","Fortune Ore","Sunpiercer","Last Resolve","Vital Heart","Regirock’s Blessing","Chadlite Aura","Quick Cog","Magnet","Wind Boots","Ember Fang","Iron Shell","Crystal Ward",
	"Event Horizon","Divine Retribution","Overdrive","Deadeye","Forbidden Fruit","Meteor","Blender","Phoenix",
	"Blood Edge","Grave Tome","Owlet’s Throwing Axe","","Crooked Reach",""]
enum { BLOOD_EDGE=34, GRAVE_TOME, CROOKED_REACH=38 }
const CURSE_IDS:=[BLOOD_EDGE,GRAVE_TOME,CROOKED_REACH]
const CURSE_SOURCES := [0,1,13]
const FIRST_EVOLVED:=26
enum { HORIZON=26, RETRIBUTION, OVERDRIVE, DEADEYE, FRUIT, METEOR, BLENDER, PHOENIX }
const BOOTS:=22
const FANG:=23
const SHELL:=24
const WARD:=25
const MAGNET:=21
const PICKUP_RADIUS:=36.0 # Standing sprite height in pixels.
const RAZER:=8
const AXE:=36
const SNIPER:=15
const SNIPER_RANGE:=360.0
const HASTE:=20
const ROCKS:=18
const AURA:=19
const FEATHER := 6
const APPLE := 9
const EGG := 10

enum Tier { COMMON, RARE, LEGENDARY, MYTHIC, EVOLVED, CURSED }
static var RARITY := [0,0,0,0,0,3,1,0,1,1,2,0,2,0,1,3,0,2,1,0,0,2,0,1,0,1,4,4,4,4,4,4,4,4,5,5,1,5,5,5]
const TIERS := ["Common","Rare","Legendary","Mythic","Evolved","Cursed"]
const COLORS := [Color("60b5ff"),Color("ff595d"),Color("ffda56"),Color("52ffdf"),Color("ce94ff"),Color("ff5cad")]
const FMJ:=11
const FMJ_CRIT:=1.0
const EFFECTS := [
	"+%.2f attack damage",
	"+%d%% knockback against wave mobs",
	"Deal %.2f contact damage per mob every 0.5s",
	"+%d%% movement speed",
	"+%d percentage points of crit chance",
	"+%d luck",
	"+%d dash charge",
	"+%d%% dash distance, same duration",
	"Hits bleed for %d damage every 0.5s for 2s",
	"Regenerate %.1f%% of max HP per second",
	"+1 life and heal %d%% of max HP immediately",
	"+%d%% crit damage and +1 point of crit chance",
	"Heal %d%% of direct attack damage dealt",
	"+%d%% of base attack radius",
	"+%d%% XP from mob and statue kills",
	"Piercing crit · 360 px lock-on · %d attack intervals",
	"+%d%% attack speed below half health",
	"+%d current and max HP",
	"3 orbiting rocks · 1/%d damage per hit",
	"+1 pulse per %d attack intervals · 1/6 damage",
	"+%d%% attack speed",
	"+%d px XP pickup range (3× range)",
	"+%d%% movement speed for 5s on XP pickup",
	"+%d damage for 5s on XP pickup",
	"+%d defense for 5s on XP pickup",
	"+%d shield, recharges after 1.5s without damage",
	"Orbiting rocks pull nearby mobs at %d px/s",
	"Taking a hit releases a %d%% damage pulse",
	"Moving leaves a trail dealing %d%% damage",
	"+%d crit points and crits chain to another mob",
	"Store excess healing as up to %d bonus shield",
	"Dash through enemies for %d%% attack damage",
	"Every fifth attack adds three %d%% damage cuts",
	"Revive in place at full HP with a blast and +%d damage",
	"+%d damage, −120 max HP",
	"+%d%% knockback, −15%% base dash distance",
	"+%d homing axe per attack within 240 px",
	"",
	"+%d%% base attack radius, −10%% move speed",
	"",
]

# Item values are independent of drop rarity. IDs match the sprite table.
const VALUES := [
	0.75, # Pencil Sharpener
	25, # Knockback Book
	0.75, # Thorns Book
	4, # Celsius
	3, # Sniper Lens
	12, # 16-Leaf Clover
	1, # Dash Feather
	8, # Armadillo Plush
	1, # Razer Blade
	1.0, # Golden Apple, percent of max HP per second
	40, # Lucky Egg
	25, # FMJ
	5, # Vlad’s Left Nut
	8, # Crutches
	25, # Fortune Ore
	4, # Sunpiercer
	25, # Last Resolve
	20, # Vital Heart
	6, # Regirock’s Blessing
	8, # Chadlite Aura
	6, # Quick Cog
	72, # Magnet
	12, # Wind Boots
	2, # Ember Fang
	18, # Iron Shell
	5, # Crystal Ward
	120,100,50,5,15,125,60,2,
	3,120,1,0,35,0,
]

# Display order is independent of the stable IDs used for stats and icons.
static var display_order: Array[int] = []

# Preserve saved field guide IDs when items leave the game.
static func _static_init() -> void:
	for row in Sets.EXTRA:
		NAMES.append(row[0])
		RARITY.append(row[1])

static func available(id:int) -> bool:
	return id>=0 and id<NAMES.size() and NAMES[id]!=""

static func ordered_ids() -> Array[int]:
	if display_order.is_empty():
		for id in NAMES.size():
			if available(id):display_order.append(id)
		display_order.sort_custom(func(a: int,b: int) -> bool:
			if RARITY[a]!=RARITY[b]:
				return RARITY[a]>RARITY[b]
			return NAMES[a].naturalnocasecmp_to(NAMES[b])<0
		)
	return display_order

# Higher tiers appear as soon as the collection contains enough compatible
# items. Disabling a prize doesn't forget its unlock. A curse that replaces
# an item in the same set is an alternative, never a second slot.
static func visible_limit(group:int,tracker,held:=0) -> int:
	var count:=0
	for id in ordered_ids():
		if Sets.group(id)!=group or not tracker.unlocked(id):continue
		var curse:=CURSE_IDS.find(id)
		if curse>=0 and Sets.group(CURSE_SOURCES[curse])==group:continue
		count+=1
	return mini(Sets.maximum(group),maxi(held,count))

static func description(id:int) -> String:
	if id>=40:return Sets.describe(Sets.EXTRA[id-40][4],Sets.group(id))
	var amount:=bonus(id)
	if id in [0,2,RAZER,17,FANG,WARD,FRUIT,PHOENIX,BLOOD_EDGE]:amount*=Units.SCALE
	return EFFECTS[id]%amount

static func bonus(id: int) -> float:
	return VALUES[id] if id<40 else 0.0

# Stage chest distribution, indexed by Tier. Curses stay exclusive to the orb.
const CHESTS_PER_STAGE:=60
const TRASH_CHEST:=-2
const TRASH_COUNT:=6
const TRASH_COLOR:=Color("a7a9b6")
const CHEST_COUNTS:=[34,12,3,1,4]
const CHEST_COSTS:=[4,7,13,18,10]

static func odds(luck: float, chest: bool, priest:bool, pools:Array, chest_tier:=-1,held:=0) -> Array:
	if chest and chest_tier==TRASH_CHEST and not pools[0].is_empty():return [100.0,0.0,0.0,0.0,0.0]
	var shift := luck/(100.0+luck)
	var extra:=float(4 if priest else 3 if chest else 2) if not pools[Tier.EVOLVED].is_empty() else 0.0
	var rare:=2.5+5.5*shift if chest else 2.0+5.0*shift
	var legendary:=0.4+1.6*shift if chest else 0.25+1.25*shift
	if priest and not chest:
		rare*=4
		legendary*=4
	# Early game unchanged. Scale only the random slots as a build fills.
	var progress:=clampf(float(held-10)/(CAPACITY-10),0.0,1.0)
	var mythic:=legendary*0.5+0.75*progress
	legendary+=1.5*progress
	rare+=10.0*progress
	if extra>0:extra+=2.0*progress
	if pools[Tier.LEGENDARY].is_empty():legendary=0.0
	if pools[Tier.MYTHIC].is_empty():mythic=0.0
	var rates: Array=[100.0,rare,legendary,mythic,extra]
	for tier in range(Tier.RARE,rates.size()):
		rates[Tier.COMMON]-=rates[tier]
	# Never roll an empty tier. Exhausted common pools promote the
	# remaining weight to the lowest available tier.
	var unused:=0.0
	var first:=-1
	for tier in rates.size():
		if pools[tier].is_empty():
			unused+=rates[tier]
			rates[tier]=0.0
		elif first<0:first=tier
	if first>=0:rates[first]+=unused
	return rates

static func roll(luck: float, chest: bool, priest:bool, pools:Array, chest_tier:=-1,held:=0) -> int:
	var draw := minf(randf()*100,99.999999)
	var rates := odds(luck,chest,priest,pools,chest_tier,held)
	for i in rates.size():
		draw -= rates[i]
		if draw<0:
			return i
	return -1

static var icons:={}
static func icon(id:int) -> Texture2D:
	if not icons.has(id):
		var tile:=preload("res://icon_engraving.gd").paint(id,Sets.tint(Sets.group(id)))
		icons[id]=ImageTexture.create_from_image(tile)
	return icons[id]

static var inventory_orders:={}
static func inventory_order(mode:int) -> Array:
	if mode==1:return ordered_ids()
	if not inventory_orders.has(mode):
		var ids:=ordered_ids().duplicate()
		ids.sort_custom(func(a,b):
			if mode==0 and Sets.group(a)!=Sets.group(b):return Sets.group(a)<Sets.group(b)
			return NAMES[a].naturalnocasecmp_to(NAMES[b])<0)
		inventory_orders[mode]=ids
	return inventory_orders[mode]
