extends RefCounted
const B:=preload("res://patron_book.gd")
enum { SHRINE,POWER,HASTE,REACH,LIFE,GOLD,OSSUARY,ARMORY,
	TIME,PIT,GLASS,HUNT,BELLS,NEST,
	SMITH,REST,SHOP,DEN,LIBRARY,CONFESS,
	BLOOD,ABYSS,MIRROR,DEBT,FORGOTTEN,SACRIFICE,BLACK_SUN,
	STORM,SUN,SHADE,ROT,ICE,FIRE,WIND,CRIMSON,STONE,
	WAR,PRISON,MIMIC,KNIGHT,SILENCE,DUEL,SECRET,UNKNOWN,EXIT }
const NAMES:=["Patron Shrine","Hall of Strength","Hall of Haste","Hall of Reach","Hall of Vitality","Treasury","The Ossuary","The Armory",
	"Execution Chamber","Colosseum","Glass Cathedral","Hunting Grounds","Bell Tower","The Nest",
	"Blacksmith","Resting Nest","Merchant","Gambling Den","Library","Confessional",
	"Blood Altar","The Abyss","Hall of Mirrors","Debt Collector","The Forgotten God","Sacrificial Nest","Black Sun",
	"Temple of Thunder","Golden Sanctuary","Forgotten Crypt","Plagued Gardens","Frozen Sepulcher","Phoenix Furnace","Howling Spire","Crimson Chapel","Shattered Mountain",
	"The Battlefield","The Prison","Mimic Treasury","The Fallen Knight","The Silent Room","Patron’s Dispute","Hidden Reliquary","Unknown Chamber","Boss Sanctuary"]
const NOTES:=[
	"Clear the shrine and choose a patron boon.",
	"Defeat the guard for +25% damage.",
	"Hunt swift foes for +20% attack speed.",
	"Break the encirclement for +15% attack radius.",
	"Defeat armored foes for +10% max HP and healing.",
	"Kill gilded runners before they escape. Each carries 3 gold.",
	"Survive two waves to empower a boon.",
	"Defeat the wardens to forge a weapon mutation.",
	"Clear in 45s for an Epic boon. Kills add half a second.",
	"Fight up to five rounds. Cash out between rounds or risk the purse.",
	"Take no damage for two premium boons. Perfect dashes improve the prize.",
	"Evade the immortal hunter. Clear its prey for +15% dash range.",
	"Strike three bells to end the reinforcements and empower two boons.",
	"Defend three eggs for 40s. Save all three for an extra life.",
	"Choose a weapon mutation or pay to reforge one.",
	"Recover HP, restore flasks, raise vitality or take a ward.",
	"Spend gold on supplies, mutations and patron gifts.",
	"Visit the tabby for roulette, slots and risky wagers.",
	"Change a boon, study your route or uncover a secret.",
	"Remove a curse, surrender a boon or change your allegiance.",
	"Trade 20% of maximum HP for an Epic boon.",
	"Clear the dark to choose a cursed power.",
	"Defeat your reflection to double a boon.",
	"Surrender all your gold for permanent damage this run.",
	"Renounce a patron to claim forbidden power.",
	"Trade a flask slot for one extra dash until the run ends.",
	"Health drains during battle. Kill to heal and claim a Legendary boon.",
	"Dodge lightning that chains through enemies. Enhanced Veyra boon.",
	"Moving sunlight shields the guards. Enhanced Aurelius boon.",
	"Slain guards return as shades. Enhanced Corvus boon.",
	"Poison blooms spread across the floor. Enhanced Viridia boon.",
	"Shatter frozen shells on slippery ice. Enhanced Boreas boon.",
	"Strike ashes before foes revive. Enhanced Ignis boon.",
	"Wind changes direction mid-fight. Enhanced Zephyr boon.",
	"The wounded deal more damage. Enhanced Carnifex boon.",
	"Falling rocks, breakable pillars and tremors. Enhanced Atlas boon.",
	"Help the owls, help the crows, fight both or slip away.",
	"Release a captive and slay the jailer to gain a three-room ally.",
	"Open up to ten chests. Each raises the odds of waking a mimic.",
	"Take a mutation and face the knight’s spirit in the next boss fight.",
	"The stone remembers those who stand perfectly still.",
	"Choose one patron. Survive the other’s wrath for a second boon.",
	"Descend the hidden stair for gold and an Epic boon.",
	"A veiled path. The encounter is revealed on entry.",
	"The priest will restore your flasks and lead you to the boss."]
const WEIGHTS:=[35,20,15,15,8,5,2]
const TYPES:=["Combat","Patron trial","Challenge","Sanctuary","Curse","Encounter","Secret"]
const HUES:=["a9c6e8","ffc963","ff5952","fff2d4","cd7bfa","6fedc7","ffc988"]
const ICONS:=[40,0,20,13,17,14,1,36,22,68,25,47,43,10,1,10,51,14,2,46,8,35,50,51,71,10,74,0,0,0,0,0,0,0,0,0,68,44,51,47,46,42,21,48,44]
const PAIRS:=[[0,4],[5,4],[1,2],[7,3]]
static func category(id:int)->int:
	if id< TIME:return 0
	if id< SMITH:return 2
	if id< BLOOD:return 3
	if id< STORM:return 4
	if id< WAR:return 1
	if id< SECRET:return 5
	return 6
static func hue(id:int)->Color:
	if id>=STORM and id<=STONE:return B.tint(id-STORM)
	return Color(HUES[category(id)])
static func cost(id:int)->bool:return id in [BLOOD,DEBT,FORGOTTEN,SACRIFICE]
static func routes(seed_id:int,region:int,step:int,path:int,seen:Dictionary,pool:Array)->Array:
	if step>=6:return [EXIT]
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([seed_id,region,step,path,"archways"])
	var choices:=[]
	var count:=3 if rng.randf()<0.33 else 2
	if step==0:choices.append(SMITH)
	if step==2:choices.append(ARMORY)
	if step==5:choices.append(REST)
	var categories:=[[],[],[],[],[],[],[]]
	for i in UNKNOWN+1:
		if i in choices or seen.has(i):continue
		if i>=STORM and i<=STONE and not pool.has(i-STORM):continue
		if step==4 and i==REST:continue
		if region==1 and i in [BLACK_SUN,FORGOTTEN,KNIGHT]:continue
		if step==5 and i not in [SHOP,SMITH,LIBRARY,CONFESS,SECRET]:continue
		categories[5 if i==UNKNOWN else category(i)].append(i)
	while choices.size()<count:
		var weights:=PackedFloat32Array(WEIGHTS)
		for k in categories.size():
			if categories[k].is_empty():weights[k]=0
		var list:Array=categories[rng.rand_weighted(weights)]
		var room:int=list.pop_at(rng.randi_range(0,list.size()-1))
		if choices.is_empty() and cost(room):continue
		choices.insert(rng.randi_range(0,choices.size()),room)
	return choices
