extends RefCounted

enum { BLOOD, ECLIPSE, ARROWS, AWAKEN, GOLD, PLAGUE, MIST, HUNT, DIVINE, STAMPEDE, TREASURE, WIND, DOUBLE, JUDGMENT, SACRIFICE }
const NAMES:=["Blood Moon","The Eclipse","Rain of Arrows","The Awakening","Golden Hour","The Plague","Grave Mist","The Hunt","Divine Intervention","Stampede","Treasure Rain","Featherstorm","The Doppelgänger","Judgment Day","The Sacrifice"]
const HOSTILE:=[BLOOD,ECLIPSE,ARROWS,AWAKEN,PLAGUE,MIST,HUNT,STAMPEDE,WIND,DOUBLE,JUDGMENT]
const LENGTH:=[30,30,20,0,25,30,25,40,20,20,25,20,0,25,30]
const GROUPS:=[[BLOOD,STAMPEDE,ARROWS,WIND],[ECLIPSE,PLAGUE,MIST,HUNT],[AWAKEN,JUDGMENT,DIVINE,SACRIFICE],[GOLD,TREASURE,DOUBLE]]
const RARITY:=["Common","Uncommon","Rare","Legendary"]
const DETAILS:=[
	"Enemies attack 50% faster. Kills drop twice the usual XP.",
	"The arena goes dark. Only a small circle around you stays lit.",
	"Arrows fall in bursts. Leave the red circles before the shafts land.",
	"Every dormant Crow Soldier wakes at once. Defeat them or survive until the boss.",
	"Golden enemies have a 6% chance to drop a blessing. Walk over it to collect.",
	"Infected pools grow and spread. Stay clear of the purple ground.",
	"Fallen troops return as spirits with half health. They can rise only once.",
	"A relentless executioner follows you. Defeat it or outlast the hunt.",
	"The priest calls down golden lightning on nearby enemies.",
	"Ranks of soldiers rush across the arena. Find the gap in each formation.",
	"Open the falling chests with E before they disappear.",
	"Shifting gusts push you, enemies and flying arrows.",
	"A shadow copies your character, abilities and items. Defeat it or survive until the boss arrives.",
	"Holy axes lock onto you before firing beams. Step out of their paths.",
	"Press E at the altar to trade 40% of your current HP for a Legendary blessing, or a Rare if no Legendary is enabled."
]
const INKS:=["ef4859","988ed9","dec8ae","a8bece","ffde63","c576ff","7cd9d3","f05e3d","ffe89a","dd9166","ffbf55","8ad5ff","cd88fb","ffe36b","ec4665"]
# Nine-row pixel emblems. The same marks identify a live event and its journal entry.
const SIGNS:=[
 [56,124,238,479,511,254,124,56,16],[56,198,130,257,257,257,130,198,56],
 [273,273,273,273,273,273,443,273,0],[56,124,238,254,170,56,124,56,254],
 [16,146,56,124,495,124,56,146,16],[16,56,124,238,455,238,124,56,16],
 [56,124,254,146,254,254,254,214,130],[257,387,455,238,124,56,124,214,387],
 [24,56,112,254,60,24,48,96,64],[292,438,219,109,54,109,219,438,292],
 [0,124,254,511,16,495,511,254,0],[7,13,25,51,102,124,56,96,128],
 [198,495,495,198,0,198,495,495,495],[16,56,124,511,124,56,16,16,16],
 [16,56,56,16,0,511,254,56,124]]
static func emblem(layer:CanvasItem,at:Vector2,id:int,unit:float,ink:Color) -> void:
	for row in 9:
		for col in 9:
			if SIGNS[id][row] & (1<<col):
				layer.draw_rect(Rect2(at+Vector2(col-4.5,row-4.5)*unit,Vector2.ONE*unit),ink.lightened(0.25) if row<3 else ink)

static func tier(id:int) -> int:
	for i in GROUPS.size():
		if id in GROUPS[i]:return i
	return -1

static func schedule(run_seed:int,stage:int) -> Vector2i:
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([run_seed,stage,"stage event"])
	if rng.randf()>=0.4:return Vector2i(-1,-1)
	var roll:=rng.randi_range(1,100)
	var group:Array=GROUPS[0 if roll<=45 else 1 if roll<=75 else 2 if roll<=95 else 3]
	var id:int=group[rng.randi_range(0,group.size()-1)]
	var options:Array[int]=[]
	for second in range(30,mini(270,300-LENGTH[id])+1):
		# Reserve the swarm minute and keep the two announcements clear.
		if second%60 in [0,1,2,58,59]:continue
		if second<240 and (LENGTH[id]==0 or second+LENGTH[id]>178):continue
		options.append(second)
	return Vector2i(id,options[rng.randi_range(0,options.size()-1)])
