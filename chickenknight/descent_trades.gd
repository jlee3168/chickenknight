extends RefCounted
const R:=preload("res://descent_rooms.gd")
const SMITH:=preload("res://concepts/trades/puffin-smith-idle.png")
const TRADER:=preload("res://concepts/trades/pelican-pipe-idle.png")
const H:=preload("res://heirloom_catalog.gd")

static func bird(canvas:CanvasItem,room:int,feet:Vector2,time:float):
	var smith:=room==R.SMITH
	# Seven 220 ms poses plus a half-length blink. Anchor at the feet, not the pack.
	var tick:=floori(time/0.11)%15
	var frame:=tick/2 if tick<13 else 7
	var origin:=(feet-Vector2(65 if smith else 71,106)).round()
	canvas.draw_texture_rect_region(SMITH if smith else TRADER,Rect2(origin,Vector2(152,112)),Rect2(frame*76,0,76,56))

# Same nine-pixel enamel and ivory technique used by the heirloom catalogue.
const M:=preload("res://descent_mutations.gd")
const ART:={
	"Iron Beak":["ffa75d","...++++../..+####+./.+##++##+/+###..##+/++...###+/....###+./...###+../..###+.../.++......","Attack damage"],
	"Quick Quills":["8ae9e3","....++..+/...+#..+#/..+#..+#./.+#..+#../+#..+#.+./...+#.+#./..+#.+#../.+#.+#.../+..+#....","Attack speed"],
	"Wide Wings":["e2acff","+.......+/++.....++/+#.....#+/.+#...#+./.##+.+##./..##+##../...###.../....+..../.........","Attack radius"],
	"Sacrificial Nest":["e9939d","....+..../...+++.../..+###+../..+###+../+..###..+/.++###++./#..+++..#/.#######./...###...","Extra dash"],
	"Hunting Grounds":["a4d394","..+...+../+.#...#.+/+#....##+/..++#++../...#+#.../...#+#.../....#..../....#..../....+....","Dash range"],
	"Temper":["ffac56","....++.../...+##.../..+####../...+####./....+##../...+.+.../..+#...../.+#....../+#.......","Choose one of the available mutations"],
	"Reforge":["efc76f","..++++..+/.+#..##++/+#....+++/+#......./....+..../.......#+/+++....#+/++##..#+./+..++++..","Replace the most recent mutation"],
	"Tonic":["ff7474","...+++.../...##..../...++..../..+##+.../.+####+../.+#+##+../.+####+../..####.../...++....","Restore health"],
	"Flask":["79d4ec","..++++.../...##..../...+#+.../..+###+../.+#####+./.+#+###+./.+##++#+./..#####../...+++...","Restore flasks"],
	"Patron gift":["c898ff","....+..../.+..#..+./..+###++./..##+##../+##+++##+/..##+##../..+###++./.+..#..+./....+....","Choose a patron"],
	"Mutation":["ffb961","....+..../...+#+.../........./+++++++#./.#######./...+##.../....##.../...+###../..++++++.","Weapon forge"],
	"Leave":["bec1b2","....+..../....#+.../.....#+../++++++#+./########+/++++++#+./.....#+../....#+.../....+....",""],
	"Strengthen":["ff8883",".++...++./+##+.+##+/+#######+/+###+###+/.##+++##./..##+##../...###.../....#..../.........","For this run"],
	"Frantic Heart":["ff678e",".++...++./+##+.+##+/+#######+/###++###+/+++##++++/.#######./..#####../...###.../....#....","Curse   •   Attack speed"],
	"Hidden stair":["89dfbf",".......++/.......##/.....++##/.....####/...++####/...######/.++######/.########/+++++++++","Library"],
}
const RELICS:={
	"Debt Collector":H.CROWN,"Roost":H.EGG,"Refill":H.LANTERN,"Sanctuary":H.BUCKLER,"Hollow Bone":H.BONE,
	"Broken Wings":H.WING,"Rewrite":H.QUILL,"Atlas":H.EYE,"Absolve":H.HALO,
	"Tithe":H.CANDLE,"Renounce":H.DAGGER,"Take the blade":H.SWORD,"Pay respects":H.CANDLE,
	"Fight again":H.SWORD,"Fight both":H.WRAPS,"Slip away":H.FEATHER,"Roulette":H.DICE,
	"Double or nothing":H.DICE,"Three reels":H.GLASS,"Cash out":H.CROWN,"Decline":H.MIRROR,
	"Side with owls":H.BUCKLER,"Side with crows":H.FEATHER
}

static func accent(title:String,room:int)->Color:
	var id:=M.index(title)
	if id>=0:return M.tint(id)
	if ART.has(title):return Color(ART[title][0])
	if RELICS.has(title):return Color(H.LIST[RELICS[title]][4])
	return R.hue(room)

static func icon(canvas:CanvasItem,title:String,room:int,pt:Vector2,px:int):
	if ART.has(title):
		H.enamel(canvas,ART[title][1],accent(title,room),pt,px)
	elif RELICS.has(title):H.icon(canvas,RELICS[title],pt,px)
	else:
		var r:=px*6
		canvas.draw_texture_rect(preload("res://descent_themes.gd").relief(room),Rect2(pt-Vector2.ONE*r,Vector2.ONE*r*2),false)
