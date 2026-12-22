extends RefCounted
const Units:=preload("res://combat_units.gd")

enum { FEATHER, WRAPS, SWORD, PLUME, MIRROR, BUCKLER, EGG, GLASS, CANDLE, WING,
	DICE, BELL, QUILL, EYE, CROWN, HALO, DAGGER, BONE, LANTERN, GLOVE }
# Name, technique, cooldown, description, enamel, nine-pixel silhouette.
const LIST:=[
["Crow King's Feather","Shadowstep",12,"Blink behind the nearest enemy within 360 px and land a critical slash.","bf97ff","......+##/....+####/...+###.#/..+###.#./..##.##../.###.+.../.##+...../.+......./+........"],
["Bloodied Bandages","Bloodlust",25,"Spend 15% max HP for 50% more damage and attack speed for 6s.","fa6667","..++++.../.++##++../.+####+../..++++++./.+++#+++./.++##++../.+++++.#./..+++..++/.......++"],
["Broken Greatsword","Execution",18,"Call down a spectral sword. Enemies below 30% HP take triple damage.","95daff","....+..../...##+.../...##+.../...#.+.../....#+.../..+##++../.+++++++./....#..../...+++..."],
["Avian Knight's Plume","Thunderclap",20,"The next three attacks call red lightning down on the enemies they hit.","ff4c51","....##.../...##..#./..##.##../.######../....+#.../...+#..../..+#...../.+#....../.#......."],
["Cracked Mirror","Doppelgänger",30,"A reflection follows you for 8s and repeats your attacks at 60% damage.","93baff","..++++.../.+##+#+../+##+###+./+###+##+./+##+###+./.+#+##+../..++++.../...++..../...++...."],
["Owlknight's Buckler","Perfect Counter",5,"Block within 0.1s before impact to counter for 4× damage and reset the cooldown.","ffc967","...+++.../.++###++./.+#+.+#+./.+##+##+./.+#+++#+./.+##+##+./..+###+../...+#+.../....+...."],
["Hollow Eggshell","Harden",20,"Root yourself and block damage for 2s, then shatter in a shockwave.","ffdea4","...+++.../..+++++../.+++++++./.++++#++./++#++#+++/+#+##+##+/+#######+/.+#####+./..+++++.."],
["Shattered Hourglass","Rewind",35,"Return to your position and HP from 3s ago. Can also undo recent healing.","6df1f1",".+++++++./..+###+../..+###+../...+#+.../....+..../...+.+.../..+.#.+../..+###+../.+++++++."],
["Priest's Candle","Sanctuary",40,"Stand inside a golden circle to recover 50 HP per second for 5s.","ffad3d","....#..../...##..../...#+#.../....+..../..+++++../..+++#.../..+++#.../..+++#.../.#######."],
["Severed Wing","Ascension",15,"Fly safely for 1.5s. Steer with movement keys and slam down for 4× damage.","dbebff",".......++/.....+++#/...++++#./.++++##++/+++#+++#./++##++#../+#++##.../.++##..../..##....."],
["Magpie's Loaded Dice","Double or Nothing",15,"Roll a damage multiplier of 0.5×, 1×, 1.5×, 2×, 3× or 4× for 8s.","ff6655","........./.#######./.#+###+#./.#######./.###+###./.#######./.#+###+#./.#######./........."],
["Bell of the Fallen","Toll",18,"Pull and stagger nearby mobs. Nearby bosses take 50% extra damage for 5s.","ffc242","....+..../...###.../..+####../..+####../..+####../.++#####./+#######+/........./...++...."],
["Phantom Quill","Recall",12,"Plant a feather. Press P again to return, cutting through enemies along the path.","77f8e1",".......++/.....+##+/....+##+./...+##+../...+#+.../..++..#../..+...##./.+.....+./.++++++.."],
["Oracle's Eye","Foresight",30,"Slow enemies by 50% and reveal their attack warnings for 4s.","bf8aff","....+..../.+.....+./...###.../.++##+++./+++#.##++/.++###++./...###.../.+.....+./....+...."],
["Tarnished Crown","Royal Decree",40,"Turn nearby mobs against their allies for 8s. Summon two crow soldiers in boss rooms.","ebae49","....+..../+...#...+/##.###.##/#+#####+#/.###+###./.#+###+#./.#######./.+++++++./........."],
["Black Halo","Death's Door",60,"Drop to 10 HP. Become invulnerable for 5s and recover 20 HP per hit.","cb77ff","........./..#####../.#+...+#./#+.....+#/##.....##/.##...##./..#####../....+..../....#...."],
["Traitor's Dagger","Betrayal",30,"Mark the nearest foe for 5s. Repeat 75% of all damage dealt to it during the mark.","fa485b",".......++/......+#+/.....+#+./....+#+../.+.+#+.../..+++..#./..++...#./.+..+..../+........"],
["Wishbone","Make a Wish",12,"Reset cooldowns, guarantee crits for 5s, heal 300 HP or lose your dash for 3s.","ffe2ae","...###.../...+++.../..++.+.../..+..++../..+...+../.++...++./.+.....+./++.....++/##.....##"],
["Gravedigger's Lantern","Soul Harvest",25,"Fire up to 30 stored souls as homing projectiles. Each kill stores one soul.","61ffd3","...+++.../..+...+../.+++++++./..+.#.+../..+###+../..+#+#+../..+###+../.+++++++./..#####.."],
["Duelist's Glove","Challenge",25,"Mark a foe for 10s. Deal +50% and take +25%. Perfect dodges reset Pierce. Full charges crit. Kill the target to reset P.","ea8659","..+.+.+../..+.+.+.+/..#####+#/#.#######/##+#####+/.+######./..#####../..+++++../..#####.."]
]
static func icon(canvas:CanvasItem,id:int,at:Vector2,px:int=2) -> void:
	enamel(canvas,LIST[id][5],Color(LIST[id][4]),at,px)

static func enamel(canvas:CanvasItem,pattern:String,tint:Color,at:Vector2,px:int) -> void:
	var rows:=pattern.replace("/","")
	for border in [true,false]:
		for n in rows.length():
			if rows[n]==".":continue
			var point:=at+Vector2(n%9-4.5,n/9-4.5)*px
			var rect:=Rect2(point.round(),Vector2.ONE*px)
			canvas.draw_rect(rect.grow(1) if border else rect,Color("171221") if border else (Color("fff6ce") if rows[n]=="+" else tint))

# Each milestone has one lifetime stat and a target. Boss clears are recorded
# separately from bestiary sightings and from summoned statue kills.
const CLEARS:={"mage":MIRROR,"magpie":DICE,"assassin":DAGGER,"avian":PLUME,"owl":BUCKLER}
const DUELS:={MIRROR:"Crow Mage",DICE:"The Gilded Magpie",DAGGER:"Crow Assassin",PLUME:"Avian Knight",BUCKLER:"Sir Owlknight"}
const GOALS:={
	FEATHER:["Victories",1,"Win a run or Gauntlet"],
	WRAPS:["Damage dealt",5000,"Deal 50,000 damage"],
	SWORD:["Biggest hit",25,"Deal 250 damage in one hit"],
	EGG:["Dashes",100,"Dash 100 times"],
	GLASS:["Play time",1800,"Play for 30 minutes"],
	WING:["Best combo",10,"Reach a 10 combo"],
	BELL:["Best run kills",500,"Defeat 500 enemies in one run"],
	QUILL:["Chests opened",20,"Open 20 chests"],
	EYE:["Perfect dodges",15,"Perfect dodge 15 times"],
	CROWN:["Bosses slain",10,"Defeat 10 bosses"],
	HALO:["HP restored",1000,"Restore 10,000 HP"],
	BONE:["Blessings taken",50,"Take 50 blessings"],
	LANTERN:["Enemies slain",1500,"Defeat 1,500 enemies"],
	GLOVE:["Critical hits",100,"Land 100 critical hits"]
}

static func available(tracker,id:int) -> bool:
	return id==CANDLE or tracker.profile.get_value("heirlooms",str(id),false)

static func requirement(id:int,stats:Dictionary) -> String:
	if id==CANDLE:return "Available from the start"
	if DUELS.has(id):return "Defeat "+DUELS[id]
	var goal:Array=GOALS[id]
	var value:=minf(stats.get(goal[0],0),goal[1])
	if value>=goal[1]:return goal[2]
	if id==GLASS:return "%s   ·   %d / 30 min"%[goal[2],value/60]
	var scale:=Units.SCALE if goal[0] in Units.STATS else 1
	return "%s   ·   %d / %d"%[goal[2],value*scale,goal[1]*scale]

static func award(tracker,id:int,notify:=true) -> void:
	if available(tracker,id) or tracker.transient:return
	tracker.profile.set_value("heirlooms",str(id),true)
	tracker.dirty=true
	if notify:
		if tracker.notices.is_empty():tracker.notice_time=3.5
		tracker.notices.append(LIST[id][0])
		tracker.flush()
