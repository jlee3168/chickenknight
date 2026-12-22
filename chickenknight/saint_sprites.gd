extends RefCounted
# Species-specific plumage and sacred motifs.
const FACES:=[
# Peregrine hood, dark cheek stripe and short hooked upper bill.
[".....hhhhhhh....","...hhccccccch...","..hccccccccccd..",".hccddddcccccdd.",".ccddhhhddddddd.","dcdhwwwwd###ggg.","ddhwwwwwd#w#gogg","ddwwwwwcd###ygww","ddwwwcccd#wwgggo","dwwwccwcd#ww..bo",".wwwwwcwddww..b.",".hwwwwwwddw.....","..hcwwwwww......","...chwwww......."],
# Golden eagle owl, horned ear tufts and two large amber disks.
["h...............h","ch....hhhhh....hc","cchhhccccccchhhcc","dccccccgccccccccd",".dchhccgccchhhcd.",".hgggwhghhwggggh.","hg###gwhwwg###ggh","cg#w#gwcwwg#w#ggc","cg###gwcwwg###ggc","dcgggwhghhwgggccd",".dhhwwgogwwwhhcd.",".cdhwwwowwwwhdc..","..cdhhwwwwhhdc...","....ccchhhcc....."],
# Long, slightly curved crow bill.
["...h..hhhhh........","..chhhccccchh......",".hccccccccccch.....","ccchhcccccdddd.....",".cccccchhdddddh....","dcccccddd#w#dhhhh..",".dccdcddd###dddhhhh","dcccdddccdddddddddd","..dcdccchhhhdd.....",".dcdcccdddddd......","ddcdccchhddd.......",".ddcdcdcdd.........","..ddcdcd...........","...dddd............"],
# Bald plum skin, heavy ivory bill and pale ruff.
["......hhhhhh....","....hhccccccch..","...hhccccccddd..","...hcccccd#w#dg.","..hccccccd###ggg","..cccdcccdwwwggg","..ccd.ccd..wwwwb","..ccd..d....wwwb","..ccd........wb.","..hccd.......b..",".whcccdww.......","whwhccwwwwh.....","wwwwwwwwwwww....",".hwwhwwwhwh.....","..hhwwwhh......."],
# Snowy owl with a white facial disk, glacier brows and black bill.
[".......wwwww.......",
 "....wwwwhwwwwww....",
 "..wwhhwwwwwchwww...",
 ".wwwwwwwtwwwwwwwh..",
 "wwhcwwwhthwwwchwww.",
 "wwwwhhwwhwwhhhwwwwh",
 "hwwwwwwhwhwwwwwwwhh",
 "hddccwwwwwwwwwccddh",
 "whhgggndhwhdnggghhw",
 "wwwg#lgdwhwdgl#gwww",
 "hwhw###whnhw###whwh",
 ".hwwwwwwn#nwwwwwwh.",
 ".chhwwwwc#cwwwwhhc.",
 "..cwhwwwh#hwwwhwc..",
 "...cchwwwwwwwhcc...",
 ".....chhwwwhcc.....",
 "........hhh........"],
# Phoenix with a swept flame crest, bright eye stripe and long hooked bill.
[".........o............",
 "....o....go...o.......",
 ".....og..ygo.go.......",
 "..o..oggogygggo.......",
 "...rogwyggywygo.......",
 "....rcoogwwggggo......",
 "..rooggogggooccdo.....",
 "...rcooooooddddygg....",
 "....drrcccd#y#dywwgg..",
 "..rcoggcccd###ogggyog.",
 ".cooywwyygggoggoo..yg.",
 "rrogwggyooggoyyo....o.",
 ".ocoogrcooggygg.......",
 "..rccrrogoyooo........",
 ".rrr.rogggor..........",
 "....cooyoc............",
 "...rroocr.............",
 "....oor..............."],
# Swift, white throat and very short wedge bill.
[".......hhhhhh...",".....hhccccccc..","...hhcccccdddd..",".hhccccddddd#dd.","hcccccddd#w#ddnn",".dcccccdd###nnnn","..ddcccwwwwww...","...dddwwwwww....","...ccdhwwwh.....","..ccdddhhh......",".dddddcc........","dd..ddd........."],
# Lammergeier eye stripe, red orbital ring, pointed black beard.
["......hhhhhh.....","....hhwwwwwwhh...","..hhwwwwwwwwwch..",".hwwwwwwwdddddd..","hhwwwdddrrrdhhhh.","hdddddddrg#rhhhhg","dddhwwwwrrrdghhhb",".hwwwwwwwhdd..hhb","hhwwwhhhwwdd...b.","..hhccccchddd....",".hhcccccch.dd....","hhccccccd..dd....",".hcccccdd...d....","..ccdd.d....d...."],
# Cassowary casque, cobalt cheeks and paired wattles.
[".......bbgg......","......bgghgb.....",".....bggcggb.....","....bggccggb.....","....bgcccbgb.....","...bbcccbbbb.....","..hhhhhhhhhh.....","..hccccccdddh....",".hcchcccd#w#dhh..","hcchccchd###hnnhh","hcccccchhcddnnnnn","dcccccchchh......","dcdcccrcr........","ddcdccrcr........",".dddccr.r........","..ddcc..r........"]]
const FEATHERS:=[
	["bf3732","ff9462","4e2332","ffe8be"],["b76a24","ffce60","633424","fff1ad"],
	["46517c","929cd1","2b2752","bcc6ee"],["bc5554","f7af82","632241","f7e0bb"],
	["538ecb","bce9ff","18386e","ffffff"],["aa1633","ffae35","570f35","fff7c4"],
	["3e5466","8ba5b5","21243a","fff6db"],["bf6028","f5bb63","292134","ffeab1"],
	["1568b1","5ae7df","152342","f8efd1"]]
const HALO:=Color("ffce5a")
const SUN:=Color("fff3b6")
const INK:=Color("171120")
var im:=Image.create(40,40,false,Image.FORMAT_RGBA8)
var colors:Dictionary
func stamp(rows:Array,x:int,y:int,flip:=false) -> void:
	for j in rows.size():
		var line:String=rows[j]
		for k in line.length():
			var at:=Vector2i(x+(line.length()-1-k if flip else k),y+j)
			if line[k]!="." and Rect2i(0,0,40,40).has_point(at):im.set_pixelv(at,colors[line[k]])

func arc(cx:int,cy:int,r:int,col:Color) -> void:
	for t in 160:
		var pos:=Vector2i((Vector2(cx,cy)+Vector2.from_angle(t*TAU/160)*r).round())
		if Rect2i(0,0,40,40).has_point(pos):im.set_pixelv(pos,col)

const FRAMES:=24
const FPS:=8

func glint(x:int,y:int,age:int) -> void:
	if age in [0,4]:stamp(["t"],x,y)
	elif age in [1,3]:stamp([".t.","tlt",".t."],x-1,y-1)
	elif age==2:stamp(["..t..","..l..","tlylt","..l..","..t.."],x-2,y-2)

func paint(i:int,tint:Color,frame:=0) -> Image:
	var f:Array=FEATHERS[i]
	colors={"#":INK,"g":HALO,"y":SUN,"o":Color("e28522"),"b":Color("693126"),"n":Color("303345"),"r":Color("e13e39"),"h":Color(f[1]),"c":Color(f[0]),"d":Color(f[2]),"w":Color(f[3]),"t":tint,"l":tint.lightened(0.55),"a":Color("a8bdd3")}
	var face:Array=FACES[i]
	var y:int=27-face.size()
	var phase:=frame*TAU/FRAMES
	var sway:=roundi(sin(phase))
	match i:
		0: # Veyra, a storm crown between twin thunderbolts
			arc(19,20,14,tint)
			arc(19,20,12,HALO)
			for x in [6,12,19,26,32]:stamp([".y.","ygy",".g."],x-1,5+int(abs(x-19)*0.35))
			for side in 2:stamp(["....y","...yg","..yg.",".yg..","ygggg","..yg.","..g..",".g..."],5 if side==0 else 29,20,side==1)
		1: # Aurelius, solar disk and long rays
			for j in 16:
				var v:=Vector2.from_angle(j*TAU/16+phase/8)
				for r in range(11,16 if j%2==0 else 13):
					im.set_pixelv(Vector2i((Vector2(20,20)+v*r).round()),SUN if j%2==0 else HALO)
			for r in range(8,12):arc(20,20,r,HALO if r==11 else Color("ce7520"))
			glint(20+roundi(cos(phase)*11),20+roundi(sin(phase)*11),2)
		2: # Corvus, a crescent swallowed by an eclipse
			for r in range(8,14):arc(18,19,r,tint if r==13 else Color("ac81ee"))
			for r in range(1,13):arc(22+sway,17,r,INK)
			glint(9,10,frame%12)
			glint(28,8,(frame+7)%12)
			glint(30,27,(frame+3)%12)
		3: # Viridia, thorns, fungi and venom
			for side in 2:
				stamp(["......tt","..h..tt.","..thtt..","..dtt...","..td....","..t..tt.","..t.tt..","...t....","...t....","...td...","..ttd...","lt.t....",".ttt....","...t....","....t...","....dt..",".....ttt"],5 if side==0 else 27,11,side==1)
			stamp([".tt..","tllt.","ttttt","..y..","..g.."],7,10)
			var drip:=frame%12
			if drip<10:
				stamp([".t.","ttt","ltt",".t."] if drip>3 else [".t.","lt."],29,23+maxi(0,drip-5)*2)
			for j in 3:
				var rise:=(frame+4*j)%12
				stamp(["lt","t."] if rise<7 else ["t"],8+6*j+roundi(sin(rise*0.7)),16-rise)
		4: # Boreas, faceted ice with a drifting veil of snow
			var shard:=["....l","...lt","..ltt",".lttc","lttcc","ltcc.","ltc..","lc..."]
			for side in 2:
				stamp(shard,6 if side==0 else 29,10+sway,side==0)
				stamp(["lt....","ltt...","lcttt.",".lcttt","..lcct","...lcc","....lc",".....l"],6 if side==0 else 28,21-sway,side==1)
			stamp([".l.....l.","ltl...ltl","tltt.ttlt",".ltcltcl.",".tccccc..","..tccc...","...tc....","....l...."],16,26)
			for j in 7:
				var fall:=(frame+7*j)%24
				var x:=6+(j*11)%27+roundi(sin((fall+j)*0.5))
				stamp([".l.","ltl",".l."] if fall in [7,8,9] else ["l"],x,6+fall)
			glint(19,7,frame%12)
		5: # Ignis, tongues of fire lift behind the swept feathers
			var blaze:=["o......","ro.....","rgo....","rogo...","crooo..","crogo..",".coygo.",".rcoygo","..rcogg","...rcoo","....rcc"]
			for j in 3:
				var lift:=roundi(1.5*sin(phase*2+j*1.8))
				stamp(blaze,5+j*2,11+5*j+lift)
			for j in 6:
				var rise:=(frame+j*5)%12
				var x:=7+(j*9)%26+roundi(sin((j+rise)*0.9))
				stamp(["o","y"] if rise<6 else ["g"],x,(32 if j%2 else 18)-rise)
			y+=1
		6: # Zephyr, curling wind currents
			stamp([".........ttttt...","........tlllllt..","...tt....t...tl..","..tllt......tl...","...ttttttttlt....","ttttlllllltt....."],6+sway,7)
			for j in 3:
				var gust:=(frame+j*5)%12
				stamp(["...tttttttt","ttltt......"],12-2*gust+j,20+j*4)
			stamp(["....tl.",".....tl","..tt.tl",".tl..tl","..tttl.","ttttl.."],23-sway,25)
		7: # Carnifex, blood moon and falling drops
			for r in range(8,13):arc(19,19,r,tint if r==12 else Color("ae2043").lerp(tint,0.42*pow(maxf(0,cos(phase*2)),6)))
			for j in 3:
				var t:=(frame+8*j)%24
				if t<19:stamp([".r.","trr","ltr",".t."] if t>4 else [".r.","trr"],8+j*10,(27 if j==1 else 22)+maxi(0,t-14))
		8: # Atlas, a broken basalt arch around the casque
			for side in 2:
				stamp(["......gttt","....gttbbb","..gttbb...","..tbb.....","gt........","tb........","tb........","..........","gt........","tb........","tb........","..........","gt........","tb........","gt........",".gt.......","..gt......","...gtt...."],6 if side==0 else 24,10+(sway if side==0 else -sway),side==1)
			for j in 4:
				var t:=(frame+6*j)%24
				if t<16:stamp(["gt","tb"] if t<10 else ["g"],8+7*j,33-t/2)
	stamp(face,20-int(face[0].length()/2),y)
	if i==0:
		stamp(["..g....y....g..","..gg..yg...gg..","...gygyyygyg...","....gggtggg...."],12,y-3)
		# A charge crawls across the crown, then forks out to the rim.
		glint(14,10,frame)
		glint(19,10,frame-3)
		glint(24,10,frame-6)
		if frame in [7,8,10,11,19,20]:
			var forks:=[
				["....t.y....","...tyy.....","..tyy......","..tyyyyy...","...tyyt...y","..tyyt..yy.","..y...yy...","...yyy.....","yyy........"],
				["..........y",".......tyy.","....tyyy...",".....tyyt..","......tyy..","...tyyyy...","....tyt....","..tyyt.....","yyy........"]]
			var left:=frame in [10,11,19]
			stamp(forks[frame%2],5 if left else 24,4,left)
			if frame==8 or frame==20:stamp([".y.","yly",".y."],18,9)
	if i==5:
		glint(27,16,(frame+2)%24)
		stamp([".y.","ygy",".o."],14+sway,12+roundi(sin(phase*3)))
	if i==4 and frame==18:
		for x in [13,21]:stamp(["wwwwwww","hdddddh","wwhhwww"],x,18)
	im=im.get_region(Rect2i(4,4,32,32))
	var silhouette:=im.duplicate() as Image
	for row in im.get_height():
		for col in im.get_width():
			if im.get_pixel(col,row).a==0:continue
			for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				var pt:Vector2i=Vector2i(col,row)+d
				if Rect2i(Vector2i.ZERO,im.get_size()).has_point(pt) and im.get_pixelv(pt).a==0:silhouette.set_pixelv(pt,INK)
	return silhouette
