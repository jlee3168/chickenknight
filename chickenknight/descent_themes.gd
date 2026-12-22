extends RefCounted
const R:=preload("res://descent_rooms.gd")
enum { MARBLE, IRON, PLANK, MOSAIC, GRASS, VELVET, RIFT, CRYSTAL, SAND }
# Pavement, illuminated trim, material and the left half of each carved relief.
# Each line ends on the centre pixel. Reliefs are shared by the door, paving and props.
const DESIGNS:={
	R.SHRINE:["32344d","fed983",MARBLE,".......*/..*...*+/..+..+*+/+...*++*/++...**#/+++...+#/.+++..+#/..+++.*+/....++*+/......++/.....+**/....+###"],
	R.POWER:["443037","ff8854",IRON,"......++/..++.+**/.+**#+*+/.+*+#+*+/#+*+#+*+/+###+###/+**+***+/#+*++###/.#++++++/..######/..+*****/..#+++++"],
	R.HASTE:["243e49","76f9db",MOSAIC,"......+*/+....+**/+++..+*+/+**+..+#/.+**+.+#/.+++++*#/..+**+*#/...++**+/....+**+/..++**++/.++###++/......##"],
	R.REACH:["343353","abacff",MARBLE,".......*/......+*/......+*/..+...+*/.+*+..+*/..+*+.+*/...++#++/....++*+/.....+*+/....+#++/...+#..+/..+#...+"],
	R.LIFE:["2b4140","ef967f",GRASS,".......+/.+....+*/.++....+/..+.+**+/.+.++**+/+..+*+++/.+.+*+++/.++.+*++/...+.+*+/....+.+*/.....+++/......++"],
	R.GOLD:["433629","ffcf55",MOSAIC,".......+/.....+**/.....#++/..+**+##/..#++#**/..#++#++/+**++#**/#++##+++/#++#+***/#**#++++/#++#****/########"],
	R.OSSUARY:["383842","ded4ad",MARBLE,".....+++/....+***/...+**++/...++###/...+#..#/...+#..#/....+++#/....#+#./.....#+#/.++..###/+**++.../..++++++"],
	R.ARMORY:["273442","c8e5ff",IRON,".......*/..+...+*/..*...+*/.+*+..+*/.+*+..+*/.+*+.+**/.+++*+++/+##+++#*/..#+++#*/..#+++#*/...#+++#/.....#++"],
	R.TIME:["402736","f36452",PLANK,".+******/.+##+++*/.+#.++**/.+#...++/.+#...../.+#..+**/.+#..###/.+#....+/..#...+*/..#..+*+/.+*###+#/++######"],
	R.PIT:["4b3931","ffb552",SAND,".....++*/.+..+**+/..++*+++/..++++++/.+#####+/.#++++++/.+*####+/.+*#..#+/..*#..#+/..++..#+/..+#...+/...#...#"],
	R.GLASS:["293951","a2efff",CRYSTAL,".......*/......+*/.....+*#/....+*#+/...+*#++/..+*#++#/..+####*/..+*#++#/...+*#++/....+*#+/.....+*#/......+*"],
	R.HUNT:["2b3b34","d1c684",GRASS,"+..+..../+..+...+/.+++..+*/..+..++./..+++.../...+..++/....++**/....+#++/.....+##/.....+#./......++/.......#"],
	R.BELLS:["3c3244","f4b959",PLANK,"......++/......+#/.....+**/....+**+/...+**++/...+*+++/...+*+++/..+*++++/.+******/..######/......+*/......+#"],
	R.NEST:["384132","ffdeb0",GRASS,"......++/.....+**/....+***/....+**+/...+***+/+..+**++/+++.#++#/..++++##/+###++++/.++##+++/...++###/.....+++"],
	R.SMITH:["3e2d32","ff7931",IRON,".....+**/....+##+/......++/.......+/+*******/.+++++++/..####++/.....#+*/......+*/.....+*+/....+***/...+####"],
	R.REST:["3f383b","ffc98c",PLANK,"......++/.....+*./....+*../....+*.+/....+*../....+*+./.....+*+/++....++/.+++..../..+**+++/....+**+/......++"],
	R.SHOP:["343745","f6a953",VELVET,"......+*/....+**#/..+**##+/.+*##+++/+*##+++*/+#++**++/.+##++##/..+....+/..+..+**/..+..#++/.+*+++++/..######"],
	R.DEN:["253f37","f5ca71",VELVET,"......++/.....+**/....+***/...++***/..++***+/.++****+/+*****++/+**++##+/..##...+/.......+/......+*/.....+**"],
	R.LIBRARY:["362b41","d9a675",PLANK,"......../..+++.../.+***++./.+*++**+/#+*##++*/#+*++##+/#+*##++*/#+*++##+/#+***++*/#++++**+/..###++*/.....###"],
	R.CONFESS:["342e49","b899f9",MARBLE,".......+/......+*/.....+*#/....+*#+/...+*#.+/..+*#.+*/..+#.***/..+#..+*/..+#..+*/..+#...+/..+####+/..+*****"],
	R.BLOOD:["442434","fb415b",VELVET,".......*/......+*/......+*/.....+*+/....+**+/....+++#/.+.....+/.+******/..++++++/...####+/......+*/....++++"],
	R.ABYSS:["262139","9f70fe",RIFT,"..+..+../...+...+/+...+++./.++...../...++###/..+##+**/+*#.+*##/..+##+**/...++###/.++...../+...+++./...+...+"],
	R.MIRROR:["343354","c586ff",CRYSTAL,"......++/.....+**/....+#++/...+#++*/...#++**/...#+**+/...#**++/...#*+++/....+#++/.....+##/......+*/.....+++"],
	R.DEBT:["3e3042","db9a61",MOSAIC,".......*/......+*/.+****++/..+....+/..#....+/.+.+...+/.+.+...+/+...+..+/*****..+/.++#...+/......+*/....+***"],
	R.FORGOTTEN:["29253e","9e92bc",MARBLE,"..+....+/..++..+*/...+++++/....####/...+***+/..+*++#+/..+#..#+/...+##++/....+##+/.....#++/......#+/.......#"],
	R.SACRIFICE:["3a2335","fb6586",RIFT,".+....+*/.+....+*/..+...++/..+..+*#/.++.+*##/..+++#.+/..+.#++*/...++##+/....++#+/.....+*+/......++/.......+"],
	R.BLACK_SUN:["282036","fc8748",RIFT,".......+/..+....*/...+..++/....+*##/...+*#../...+#.../+*++#.../...+#.../...+*#../....+*##/...+..++/..+....*"],
	R.STORM:["262f50","88bdff",IRON,"......+*/.....+*./....+**+/...+**+./..+**++./.+****++/.####+**/....+**+/...+**+./...+*+../..+*..../..+....."],
	R.SUN:["443832","ffe785",MARBLE,".......*/..+...+*/...+...+/......++/....++**/...+****/++.+****/...+****/....++**/......++/...+...+/..+...+*"],
	R.SHADE:["252b43","8eacf6",MARBLE,".....+++/....+**+/...+*+++/...++##+/...+#..#/..++###+/..++#++#/..+#..+#/.++#..+#/.+#..++#/+#..+#.#/....#..#"],
	R.ROT:["2c4039","a5e564",GRASS,".....+++/....+***/...+*+++/..++*+*+/.+*+++++/+******+/.#######/......+*/..++..+*/...++.+*/....++++/..++++++"],
	R.ICE:["2d4357","9ef6ff",CRYSTAL,".......*/.....+.+/..+...+*/.+++...+/..+*+..+/....+*+*/.++++***/....+*+*/..+*+..+/.+++...+/..+...+*/.....+.+"],
	R.FIRE:["432832","ff652d",RIFT,".......*/..+...+*/..++.+**/.+*+.+*+/..+*++*+/+.+*+++#/+++**+#*/.++***#*/..++++**/...+**++/....+**+/......++"],
	R.WIND:["2b4052","86e8cc",MOSAIC,"......++/.....+*./..+..++./.+*...++/+*++++++/.####.../....++++/..++**++/.+*++.../.++....+/....+++*/......++"],
	R.CRIMSON:["482437","ff5368",VELVET,".......*/......+*/.....+**/....+***/...+**++/..+**+++/..+*+++#/..+*+++#/..+++++#/...+++++/....#+++/......##"],
	R.STONE:["393942","e8b780",SAND,".......+/......+*/.....+**/....+*#+/...+*#++/..+*#++#/..+#++#./.+*++#+./+**++#../++++#+++/##++##++/..##..##"],
	R.WAR:["3f3032","da7760",SAND,"+......./+*+...../.+*+..../..+*+.../...+*+../....+*+./.....+*+/......+*/...++.+*/.....+*+/....+*++/...+*..."],
	R.PRISON:["28303d","8eabbe",IRON,".+******/..+..+../..+..+../..+..+../..+..+++/..+..+#*/..+..#+#/..+..#+#/..+..+++/..+..+../..+..+../.+******"],
	R.MIMIC:["443039","ff9b52",PLANK,"....++++/..++****/.+**+**+/.+*+++++/+*******/#######*/.+.#.+.#/.#...#.#/+#+.+#+*/+#++++++/+#++#+++/+#######"],
	R.KNIGHT:["303641","c1bb9f",GRASS,".......*/.......*/.......*/.......*/....+..*/....++++/.......*/...+...*/..++...*/.++..++*/++..+***/++++####"],
	R.SILENCE:["2f3649","becbe4",MARBLE,".......+/......+*/.....+*+/....+*#./...+*#../...+#.../..+#..+*/...+#.../...+*#../....+*#./.....+*+/......+*"],
	R.DUEL:["41304a","ee9bc7",MOSAIC,".+.....*/.++....*/..+...+*/..++...*/..+*+..*/...+*+.*/....+*+*/...++..*/..+....*/.+...++*/....+**+/......++"],
	R.SECRET:["293b40","6cebc2",MOSAIC,"......++/.....+**/....+*##/....+#../....+*##/.....+**/......++/.......*/......+*/......+*/.......*/.....+**"],
	R.UNKNOWN:["312940","cca3fa",RIFT,".....+++/....+***/...+*###/..+*#.../.....+++/....+*+#/.++*+#.*/....+*+#/.....+++/...+..../..+....+/.......*"],
	R.EXIT:["363546","ffdd98",MARBLE,".......*/+.....+*/++.....*/+*+..++*/.+*++**+/..+**+#*/...+*+#*/....++#*/.......*/......+*/.....+**/....++++"]
}

static var reliefs:={}
static func accent(id:int)->Color:return Color(DESIGNS[id][1])
static func relief(id:int)->Texture2D:
	if reliefs.has(id):return reliefs[id]
	var img:=Image.create(17,14,false,Image.FORMAT_RGBA8)
	var col:=accent(id)
	var rows:String=DESIGNS[id][3]
	var y:int=1
	for row in rows.split("/"):
		for x in mini(row.length(),8):
			if row[x]==".":continue
			for xx in [x+1,15-x]:
				for dir in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
					var pt:=Vector2i(xx,y)+Vector2i(dir)
					if img.get_pixelv(pt).a==0:img.set_pixelv(pt,Color("100d1e"))
				var color:=col.lightened(0.58) if row[x]=="*" else col.darkened(0.65 if row[x]=="#" else 0.12)
				img.set_pixel(xx,y,color.darkened(0.14 if xx>8 else 0))
		y+=1
	reliefs[id]=ImageTexture.create_from_image(img)
	return reliefs[id]

# One tile in the existing 2:1 floor grid. No new collision footprints.
static func paving(c:Node2D,id:int,at:Vector2,q:Vector2i,origin:Vector2i,stone:Color):
	var mat:int=DESIGNS[id][2]
	var col:=accent(id)
	var a:=Vector2(23,11.5)
	var b:=Vector2(-23,11.5)
	var n:=posmod(hash([q,id]),100)
	var off:=q-origin
	var dark:=Color("090a1c66")
	var lit:=Color(col,0.17)
	match mat:
		PLANK:
			for k in 4:
				var mid:=at+a*(k*0.5-0.75)
				c.draw_colored_polygon([mid-b-a*0.24,mid+b-a*0.24,mid+b+a*0.24,mid-b+a*0.24],stone.lightened(0.013*((k+n)%5)))
				c.draw_line(mid-b-a*0.24,mid+b-a*0.24,dark,1)
				c.draw_rect(Rect2(mid+b*0.8,Vector2(2,2)),dark)
		IRON:
			c.slab(at,39,dark)
			c.slab(at,36,stone)
			for j in [Vector2(26,0),Vector2(0,13),Vector2(-26,0),Vector2(0,-13)]:
				c.draw_rect(Rect2(at+j,Vector2(3,2)),lit)
			if n%5==0:
				for j in range(-2,3):
					var mid:=at+a*j*0.18
					c.draw_line(mid-b*0.46,mid+b*0.46,dark,3)
		CRYSTAL:
			c.draw_colored_polygon([at-a-b,at+a-b,at-a+b],Color(col,0.054))
			c.draw_line(at+a-b,at-a+b,lit,1)
			if n<30:
				for k in [0.0,0.18]:c.draw_line(at+a*0.8+b*k,at-a*0.6+b*k,Color(col,0.11),2)
		VELVET:
			if abs(off.x)<=1 or abs(off.y)<=1:
				c.slab(at,48,stone.lerp(col,0.075))
				if abs(off.x)==1 and abs(off.y)>1 or abs(off.y)==1 and abs(off.x)>1:
					var along:=b if abs(off.x)==1 else a
					var across:=a*signi(off.x) if abs(off.x)==1 else b*signi(off.y)
					for k in [0.58,0.8]:c.draw_line(at+across*k-along,at+across*k+along,Color(col,0.32),2)
		RIFT:
			if n<29:
				var path:=PackedVector2Array([at-a-b,at+a*0.23-b*0.66,at-a*0.13+b*0.22,at+a+b])
				c.draw_polyline(path,dark,5)
				c.draw_polyline(path,Color(col,0.33),1)
				c.draw_line(path[2],at+b,lit,2)
		MOSAIC:
			if posmod(q.x+q.y,2)==0:c.slab(at,46,stone.darkened(0.13))
			if n<35:
				for pt in [a,b,-a,-b]:
					c.slab(at+pt,11,lit)
					c.slab(at+pt,8,stone)
		GRASS,SAND:
			c.slab(at,48,stone.lerp(col,0.02))
			for k in 6:
				var pt:=at+Vector2((n+k*19)%42-21,(n*3+k*23)%18-9)
				c.draw_rect(Rect2(pt,Vector2(4,2)),dark if k%2 else lit)
				if mat==GRASS and n<46:c.draw_rect(Rect2(pt-Vector2(0,4),Vector2(2,5)),Color(col,0.22))
		MARBLE:
			if posmod(off.x,5)==0 or posmod(off.y,5)==0:
				for j in [-1,1]:
					var v:=a if posmod(off.x,5)==0 else b
					var u:=b if posmod(off.x,5)==0 else a
					c.draw_line(at+v*0.7*j-u,at+v*0.7*j+u,lit,2)
	if posmod(off.x,5)==0 and posmod(off.y,5)==0:
		c.draw_texture_rect(relief(id),Rect2(at-Vector2(26,11),Vector2(52,22)),false,Color(1,1,1,0.32))

static func stamp(c:Node2D,id:int,at:Vector2,s:int):
	c.draw_texture_rect(relief(id),Rect2(at-Vector2(8*s,7*s),Vector2(17*s,14*s)),false)

# Furnish the solid plinths and parapets. Keep the tallest pieces out of the lanes.
static func fixture(c:Node2D,id:int,at:Vector2,variant:int):
	var col:=accent(id)
	var shade:=Color("12121f")
	var trim:=col.darkened(0.3)
	var stone:=Color(DESIGNS[id][0]).lightened(0.18)
	c.draw_set_transform(at)
	match id:
		R.LIBRARY,R.SHOP,R.OSSUARY,R.DEBT:
			c.draw_rect(Rect2(-27,-57,54,56),shade)
			for j in 3:
				var y:int=-4-17*j
				for k in 8:
					var h:=8+(k*5+j*3)%7
					var x:int=k*6-23
					var ink:=trim.lerp(Color("88585e"),0.24*((j+k)%4))
					if id==R.OSSUARY:
						c.draw_rect(Rect2(x,y-8,5,6),Color("b3a990"))
						c.draw_rect(Rect2(x+1,y-6,3,2),shade)
					elif id==R.DEBT:
						for z in range(0,h,3):c.draw_rect(Rect2(x,y-z-2,5,2),ink)
					else:
						c.draw_rect(Rect2(x,y-h,5,h),ink)
						c.draw_rect(Rect2(x,y-h+2,5,2),Color("ecd494"))
				c.draw_rect(Rect2(-28,y,56,3),stone)
			c.slab(Vector2(0,-56),29,stone)
		R.ICE,R.GLASS,R.MIRROR,R.STONE:
			for j in [-1,1,0]:
				var foot:=Vector2(13*j,0)
				var peak:=foot+Vector2(10*j,-62+absi(j)*23)
				var edge:=peak.lerp(foot,0.32)
				c.draw_colored_polygon([foot-Vector2(8,0),edge-Vector2(10,0),peak,edge+Vector2(10,0),foot+Vector2(8,0)],trim)
				c.draw_colored_polygon([foot,edge-Vector2(10,0),peak,edge],col.lightened(0.28))
				c.draw_colored_polygon([foot,edge+Vector2(10,0),foot+Vector2(8,0)],stone)
		R.HUNT,R.ROT,R.KNIGHT,R.LIFE,R.NEST,R.REST:
			for j in [-1,1,0]:
				var x:int=j*14
				var y:int=-42+absi(j)*17
				c.draw_rect(Rect2(x-3,y,6,-y),shade)
				for k in 5:
					var w:=18-3*k
					var leaf:=Color("335958").lerp(col,0.07*k)
					if id==R.ROT:leaf=Color("50416a").lerp(col,0.12*k)
					c.draw_rect(Rect2(x-w,y-6*k,w*2,7),leaf)
					c.draw_rect(Rect2(x-w,y-6*k,w,2),leaf.lightened(0.13))
					if k%2==0:c.draw_rect(Rect2(x-w+4,y-6*k+1,3,3),col)
		R.ARMORY,R.WAR,R.POWER,R.REACH,R.PIT:
			for j in range(-2,3):
				var x:int=j*10
				var y:int=-60+absi(j)*6
				c.draw_rect(Rect2(x-2,y,4,-y),stone)
				for k in 5:c.draw_rect(Rect2(x-k,y+3*k,1+2*k,3),Color("d8dbea").darkened(k*0.09))
			c.draw_rect(Rect2(-28,-26,56,6),shade)
			c.draw_rect(Rect2(-28,-26,56,2),trim)
			stamp(c,id,Vector2(0,-19),2)
		R.SMITH,R.FIRE,R.PRISON,R.TIME:
			c.draw_rect(Rect2(-23,-48,46,46),stone)
			c.draw_rect(Rect2(-20,-45,40,41),shade)
			if id in [R.SMITH,R.FIRE]:
				for j in 9:
					var h:=8+(j*7+variant*13)%23
					c.draw_rect(Rect2(-18+j*4,-6-h,4,h),col.darkened(j%3*0.15))
					c.draw_rect(Rect2(-18+j*4,-6-h/2,4,h/2),Color("ffe198"))
			for j in range(-2,3):c.draw_rect(Rect2(j*8-1,-46,3,42),stone)
			c.slab(Vector2(0,-48),27,trim)
			c.slab(Vector2(0,-51),23,shade)
		R.GOLD,R.MIMIC,R.DEN,R.SECRET:
			for j in 7:
				var x:int=j*7-22
				var h:=3+(j*5+variant)%7
				for k in h:
					c.draw_rect(Rect2(x,-k*3-6,9,3),Color("926134"))
					c.draw_rect(Rect2(x,-k*3-6,8,1),Color("ffda75"))
			stamp(c,id,Vector2(0,-35),2)
		_:
			for j in [-1,1]:
				for k in 5:
					var x:int=j*(8+k*4)
					var h:=35+6*k
					c.draw_rect(Rect2(x-2,-h,5,h-6*k),stone.darkened(k*0.09))
					c.draw_rect(Rect2(x-2,-h,4,5),trim)
			c.draw_rect(Rect2(-13,-64,26,60),shade)
			c.draw_rect(Rect2(-12,-64,24,4),trim)
			stamp(c,id,Vector2(0,-38),2)
			c.slab(Vector2(0,-10),12,trim)
	c.draw_set_transform(Vector2.ZERO)

static func air(c:Node2D,id:int,t:float,view:Rect2):
	var col:=accent(id)
	var pace:=floorf(t*10)*0.1
	var falling:=id in [R.ICE,R.GLASS,R.GOLD,R.DEBT,R.SHADE,R.STORM,R.HUNT,R.WAR]
	var origin:Vector2=(view.position/96).floor()
	for x in range(int(origin.x)-1,int(origin.x+view.size.x/96)+2):
		for y in range(int(origin.y)-1,int(origin.y+view.size.y/96)+2):
			var phase:=x*73+y*29+id*7
			var u:=fposmod(phase*0.314+pace*(0.32 if falling else 0.19),1)
			var at:=Vector2(x*96+posmod(phase,88)+sin(u*5+phase)*12,y*96+(u if falling else 1-u)*96).round()
			var ink:=Color(col,0.48*sin(u*PI))
			c.draw_rect(Rect2(at,Vector2(2,6 if id==R.STORM else 2)),ink)
			if id in [R.ICE,R.GLASS,R.GOLD,R.SECRET,R.SUN] and u>0.35 and u<0.65:
				c.draw_rect(Rect2(at-Vector2(2,0),Vector2(6,2)),ink)
				c.draw_rect(Rect2(at-Vector2(0,2),Vector2(2,6)),ink)

# The void below the terraces carries the room palette beyond its walls.
static func gulf(c:Node2D,id:int,seed_id:int):
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_id
	var hue:=accent(id)
	var base:=Color(DESIGNS[id][0])
	var hot:=id in [R.FIRE,R.SMITH,R.BLOOD,R.CRIMSON,R.BLACK_SUN,R.ABYSS]
	var deep:=base.darkened(0.8).lerp(hue,0.28 if hot else 0.06)
	c.draw_rect(Rect2(-3000,-1800,6000,3600),deep)
	for k in 320:
		var at:=Vector2(rng.randi_range(-540,540)*4,rng.randi_range(-310,310)*4)
		var span:=rng.randi_range(12,58)
		for j in 4:
			var w:=(span-3*j)*4
			c.draw_rect(Rect2(at+Vector2(-w/2,j*8),Vector2(w,8)),Color(hue,0.06 if hot else 0.026))
		if hot:
			c.draw_rect(Rect2(at,Vector2(span,3)),Color(hue,0.52))
		elif DESIGNS[id][2]==CRYSTAL:
			c.slab(at,span,Color(hue,0.12))
			c.draw_line(at-Vector2(span,0),at-Vector2(0,span*0.5),Color(hue,0.28),2)

# Large silhouettes on the far side of the parapet, beneath the playable floor.
static func skyline(c:Node2D,id:int,at:Vector2,variant:int):
	var hue:=accent(id)
	var shade:=Color(DESIGNS[id][0]).darkened(0.53)
	var rim:=shade.lerp(hue,0.42)
	c.draw_set_transform(at)
	match id:
		R.BLACK_SUN,R.SUN,R.SILENCE,R.STORM,R.ABYSS,R.FORGOTTEN,R.SHADE,R.UNKNOWN,R.DUEL:
			var center:=Vector2(0,-85)
			for j in 7:c.draw_circle(center,100-j*9,Color(hue,0.04))
			for j in 24:
				var dir:=Vector2.from_angle(j*TAU/24)
				c.draw_line(center+dir*48,center+dir*(84 if j%3==0 else 59),rim,4)
			for y in range(-44,45,4):
				var w:=4*roundi(sqrt(2025-y*y)/4)
				c.draw_rect(Rect2(-w,y-85,2*w,4),hue.darkened(0.26))
				if id!=R.SUN and w>6:c.draw_rect(Rect2(-w+5,y-85,2*w-10,4),shade)
			if id!=R.BLACK_SUN:stamp(c,id,center,4)
		R.LIBRARY,R.SHOP,R.DEBT,R.OSSUARY,R.PRISON,R.ARMORY,R.WAR,R.TIME:
			for x in range(-1,2):
				var h:=3 if x==0 else 2
				for j in h:
					fixture(c,id,at+Vector2(54*x,-54*j),variant+j)
				c.draw_rect(Rect2(at+Vector2(x*54-29,-h*54-8),Vector2(58,9)),rim)
		R.BELLS,R.SHRINE,R.CONFESS,R.CRIMSON,R.GLASS,R.EXIT,R.SECRET,R.KNIGHT:
			for sign_x in [-1,1]:
				var x:int=sign_x*51
				c.draw_rect(Rect2(x-11,-146,22,152),shade)
				c.draw_rect(Rect2(x-8,-146,4,146),rim)
				for k in 6:c.draw_rect(Rect2(x-12+2*k,-148-k*8,24-k*4,8),rim)
			for k in 10:
				var width:=51-k*4
				c.draw_rect(Rect2(-width,-100-k*6,2*width,7),shade)
				c.draw_rect(Rect2(-width,-100-k*6,5,7),rim)
				c.draw_rect(Rect2(width-5,-100-k*6,5,7),rim)
			for j in 10:c.draw_rect(Rect2(-4,-109+j*7,8,10),rim,false,2)
			stamp(c,id,Vector2(0,-45),6)
		_:
			for j in range(-1,2):
				var scale_factor:=2.6 if j==0 else 1.6
				# The fixture draws in local coordinates. Scale its backing monument here.
				c.draw_set_transform(at+Vector2(j*68,-18),0,Vector2.ONE*scale_factor)
				c.draw_rect(Rect2(-17,-38,34,52),shade)
				for y in 4:c.draw_rect(Rect2(-19,y*4-6,38,2),rim)
				stamp(c,id,Vector2(0,-41),3)
	c.draw_set_transform(Vector2.ZERO)

static func landmark(c:Node2D,id:int,at:Vector2,variant:int):
	var hue:=accent(id)
	var base:=Color(DESIGNS[id][0])
	var rim:=base.lerp(hue,0.48)
	var shade:=base.darkened(0.53)
	c.draw_set_transform(at)
	match id:
		R.FIRE,R.SMITH,R.BLOOD,R.CRIMSON,R.ABYSS:
			for j in 6:
				var y:=j*4
				c.slab(Vector2(0,-y),24+j*3,shade if j%2 else rim)
			for j in 5:c.draw_circle(Vector2(0,-38),68-j*10,Color(hue,0.065))
			c.slab(Vector2(0,-22),34,hue)
			for j in range(-4,5):
				var h:=3+(variant+j*7+18)%4+5-absi(j)
				for y in h:
					var x:=j*6+roundi(sin(y*0.9+j)*2)*2
					c.draw_rect(Rect2(x,-23-y*6,6,7),hue.lightened(0.55*(1-float(y)/h)))
			if id==R.SMITH:stamp(c,id,Vector2(0,-72),3)
		R.ICE,R.GLASS,R.MIRROR,R.STONE:
			for j in [-2,2,-1,1,0]:
				var foot:=Vector2(j*12,0)
				var peak:=foot+Vector2(j*7,-109+absi(j)*30+variant)
				var left:=peak.lerp(foot,0.28)-Vector2(13,0)
				var right:=left+Vector2(26,0)
				c.draw_colored_polygon([foot-Vector2(9,0),left,peak,right,foot+Vector2(9,0)],rim)
				c.draw_colored_polygon([foot,left,peak],hue.lightened(0.17))
				c.draw_colored_polygon([foot,right,foot+Vector2(9,0)],base)
				c.draw_line(peak,left,Color.WHITE,2)
		R.LIFE,R.NEST,R.REST,R.ROT,R.HUNT,R.KNIGHT:
			c.draw_rect(Rect2(-8,-74,16,74),shade)
			c.draw_rect(Rect2(-6,-74,5,74),rim)
			for j in 7:
				var x:=(j*31+variant)%63-31
				var y:=-60-(j*13)%31
				c.draw_line(Vector2(0,-29),Vector2(x,y),shade,7)
				for k in 6:
					var width:=24-absi(3-k)*4
					c.draw_rect(Rect2(x-width,y-k*6,width*2,7),Color("183639").lerp(hue,0.12*k))
				for k in 3:c.draw_rect(Rect2(x-12+k*10,y+(j+k)%4*4,4,6),hue)
		R.BELLS,R.TIME,R.PRISON,R.FORGOTTEN,R.SACRIFICE:
			for side in [-1,1]:
				c.draw_rect(Rect2(side*28-5,-92,10,92),shade)
				c.draw_rect(Rect2(side*28-5,-92,3,92),rim)
			c.draw_rect(Rect2(-38,-92,76,9),rim)
			for j in 5:c.draw_rect(Rect2(-3,-84+j*6,6,9),hue,false,2)
			stamp(c,id,Vector2(0,-35),4)
		_:
			c.draw_set_transform(Vector2.ZERO)
			fixture(c,id,at,variant)
			return
	c.draw_set_transform(Vector2.ZERO)

static func aisle(c:Node2D,id:int,pt:Vector2,q:Vector2i):
	var hue:=accent(id)
	var mat:int=DESIGNS[id][2]
	if mat in [PLANK,GRASS,SAND]:return
	var a:=Vector2(24,12)
	var b:=Vector2(-24,12)
	var side:=1 if q.x>0 else -1
	if absi(q.x)==2:
		for k in [0.63,0.91]:
			var mid:Vector2=pt+a*side*k
			c.draw_line(mid-b,mid+b,Color(hue,0.3),2)
		c.slab(pt+a*side*0.76,6,hue.darkened(0.46))
	elif absi(q.x)<2:
		c.slab(pt,48,Color(hue,0.07))
		if q.x==0 and q.y%3==0:
			for k in [36,30,15]:c.slab(pt,k,Color(hue if k!=30 else Color.BLACK,0.12))

static func flicker(c:Node2D,id:int,at:Vector2,t:float):
	var hue:=accent(id)
	var phase:=floorf(t*8)+at.x
	if id in [R.FIRE,R.SMITH,R.BLOOD,R.CRIMSON,R.ABYSS]:
		for j in range(-3,4):
			var height:=int(6+3*sin(j*2.9+phase*1.7))-absi(j)
			var p:=at+Vector2(j*6,-28)
			for k in height:
				var pt:=p-Vector2(roundf(sin(k+phase)*2)*2,6*k)
				c.draw_rect(Rect2(pt,Vector2(6,6)),hue.lightened(0.9-k*0.1))
		c.draw_circle(at+Vector2.UP*40,55,Color(hue,0.095+0.05*sin(phase)))
	elif id in [R.ICE,R.GLASS,R.MIRROR,R.STONE]:
		var f:=fposmod(phase,24)/24
		var p:=at+Vector2(-roundf(13*f),-104+roundf(f*32))
		var color:=Color.WHITE
		color.a=sin(PI*f)
		c.draw_rect(Rect2(p-Vector2(1,6),Vector2(2,12)),color)
		c.draw_rect(Rect2(p-Vector2(5,1),Vector2(10,2)),color)
