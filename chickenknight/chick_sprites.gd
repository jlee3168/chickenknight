extends RefCounted

# Tilt selects a pair of compass directions. The two horizontal banks keep
# the original eight-frame order, including the dash and attack poses.
enum { NORTH = -2, NORTH_EAST, EAST, SOUTH_EAST, SOUTH }
const COLORS := {
	"#":Color("282134"), "d":Color("394057"), "s":Color("566179"),
	"m":Color("8997b0"), "h":Color("dbe7f5"), "g":Color("ffd36f"),
	"y":Color("ffed91"), "w":Color("fff8c7"), "a":Color("ffcb58"),
	"o":Color("cc872f"), "b":Color("a44d2b"), "f":Color("e67c27"),
	"r":Color("ac3232"), "v":Color("76253a"), "p":Color("f4614b"),
}
# Origins in the 24 x 36 registration box of the original animation.
# Index zero is standing. The next eight poses alternate planted feet.
const HEAD_X := [12,13,12,14,16,15,12,14,16]
const HEAD_Y := [5,9,0,3,7,10,1,4,8]
const BELLY := [30,33,28,29,32,33,27,30,32]
const STRIDE := [0,0,3,4,2,0,-3,-4,-2]

const PROFILE := [
	"....mhhhhm.....",
	"...mhmssssd....",
	"..mhmsmsmsmd...",
	"..mssmsmssmd...",
	".mgdssssssssd..",
	"msssmggggggggd.",
	"dggggmdddddddd.",
	".dddddaayyyya..",
	"..aasyywwyyyya.",
	"..yadyy##yyygfb",
	"..yyddy##yyffbb",
	"..yyyddyyyyybb.",
	"...yyyddyyyyy..",
	"....yyyddddra..",
	".......aaara...",
]
const NEAR := [
	".....mhhhhhmm....",
	"....mhmmssssd....",
	"...mhmsmssmsmd...",
	"..mhssmsmsmsmd...",
	"..mgdsssssssssd..",
	".mssssmmggggggmd.",
	".dggggggddddddds.",
	"..ddddaayyyyyyaa.",
	"..asmayywwyywy#y.",
	"..yddyy#yyyyyy#y.",
	"..yady##yyyggyyya",
	"..yyddyoyyfffbay.",
	"...yyddyyyybbya..",
	"....yyddyyyaaa...",
	".....yydddrra....",
]
const FRONT := [
	".....mhhhhhmm.....",
	"....mhmsmmsssd....",
	"...mhmsmsmsmsmd...",
	"..mhssmsmsmssssd..",
	"..mssssssssssssd..",
	".mgssmmggggmmssgd.",
	".dgggggddddgggggd.",
	"..dddyaayyyaaddd..",
	"..asayywwwwyyasa..",
	"..ydyy#yyyy#yyda..",
	"..ydy##yggy##yda..",
	"...dayoffffoyad...",
	"...yddyybbyydda...",
	"....yddyaaayda....",
	".....yydrrdya.....",
]
const FAR := [
	"....mhhhhhm......",
	"...mhmssssmd.....",
	"..mhmssssssmd....",
	".mmssdsssmsmsd...",
	".msssdsssmsmsd...",
	"mssssmssssssssd..",
	"dsssdgsssssgggd..",
	"dggggggggggdsda..",
	".dddddddddmsdyy#.",
	".dsssdsssdssd#ygb",
	"..aaddddddyyd#ffb",
	"..ayyyaayyyyddya.",
	"...yywwwwyyayda..",
	"....yyyyyyyada...",
]
const BACK := [
	".....mhhhhhmm.....",
	"....mhmmssssd.....",
	"...mhsssmssssd....",
	"..mhssssmsssssd...",
	"..msssssmssssssd..",
	".mssssssdsssssssd.",
	".dsssdssgssdssssd.",
	".dggggggggggggggd.",
	"..dddddddddddddd..",
	"..dsssdssssdsssd..",
	"...dddddssddddd...",
	"...aaayaaaayaaa...",
	"...ayywwyywwyya...",
	"....ayyyyyyyya....",
]
const WING := [
	"...wwy..",
	"..wyyya.",
	".wyyyyaa",
	".yyyyaao",
	"ayyaaao.",
	"aayaao..",
	".oaoo...",
]
const TUFT := ["wyy.yyw",".wyayw.",".ayyya.","..oao.."]
const CREST := ["..ppp..",".prrrr.","prrvrrv","rrv.rrv","rv..rv.","....v.."]
const REAR_CREST := ["..ppp..",".prrrr.","prrrrv.","rrprrv.",".rvrrv.",".vv.rv.","....v.."]
static var cache := {}

static func _stamp(im:Image, rows:Array, x:int, y:int, flip:=false) -> void:
	for j in rows.size():
		if y+j<0 or y+j>=36:continue
		var row:String=rows[j]
		for i in row.length():
			var col:=row.length()-1-i if flip else i
			if row[i]!="." and x+col>=0 and x+col<24:
				im.set_pixel(x+col,y+j,COLORS[row[i]])

static func _body(im:Image,tilt:int,i:int,hx:int,hy:int,base:int) -> void:
	var straight:=absi(tilt)==2
	var step:int=STRIDE[i]
	var cx:=12 if straight else 11
	# The planted foot reaches the same floor line in each facing.
	for leg:int in [-1,1]:
		var forward:=leg*step*signi(tilt)
		var lift:=clampi(2-forward,0,5) if i else 0
		var sole:=mini(35-lift,base+5)
		var ankle:=cx+(3 if leg>0 else -4)
		var travel:=0 if straight else roundi(0.65*step*leg)
		var flip:=leg<0 if straight else tilt<0
		var foot:=ankle+travel
		for y in range(base-3,sole):
			var x:=roundi(lerpf(ankle,foot,smoothstep(base-3,sole,y)))
			im.fill_rect(Rect2i(x,y,2,1),COLORS["b" if y<=base else "f"])
		_stamp(im,["bfff.","bf.ff"],foot-(3 if flip else 0),sole-1,flip)
	# Round shoulders slope from the helmet down to the hips.
	for y in range(hy+6,base+1):
		var neck:=1.0-smoothstep(hy+7,base-5,y)
		var middle:=roundi(lerpf(cx,hx,neck*0.8))
		var half:=mini(5+int((y-hy-6)/2),8)
		half=mini(half,[3,5,6,7,7,8][mini(5,base-y)])
		for x in range(middle-half,middle+half):
			var shade:="y"
			if x<middle-half+2 or y>=base-2 or (x==middle+half-1 and y>=base-6):shade="a"
			if y==base or (y==base-1 and x<middle-3):shade="o"
			im.set_pixel(x,y,COLORS[shade])
	if straight:
		for side:int in [-1,1]:
			var wx:=cx-10 if side<0 else cx+5
			_stamp(im,[".wwy.","wyyaa","yyaao","yaao.","aao..",".o..."],wx,base-10+side*roundi(step*0.3),side>0)
	else:
		_stamp(im,WING,2,base-10+roundi(step*0.3))
	if tilt<0:_stamp(im,TUFT,cx-(3 if straight else 6),base-6)
	else:_stamp(im,["w..w.","..w.."],cx+(0 if straight else 1)-2,base-7)

static func _profile(im:Image,src:Image,hx:int,hy:int,base:int) -> void:
	# The side view retains the authored stride, including the toe-off
	# and squash frames. Fill the breast under the new cheek guard.
	for y in range(hy+7,36):
		var left:=24
		var right:=-1
		for x in 24:
			var col:=src.get_pixel(x,y)
			if col==Color("1b2042"):im.set_pixel(x,y,COLORS["o"])
			elif col==Color("323b7b"):im.set_pixel(x,y,COLORS["f"])
			elif col==Color("7ea7f2") or col==Color("6c8fcf"):
				left=mini(left,x)
				right=maxi(right,x)
		for x in range(left,right+1):
			im.set_pixel(x,y,COLORS["a" if x==left or y>=base-1 else "y"])
	_stamp(im,WING,hx-9,base-10)

static func _pose(src:Image,tilt:int,i:int,mask:int) -> Image:
	var im:=Image.create(24,36,false,Image.FORMAT_RGBA8)
	var hy:int=HEAD_Y[i]
	var hx:int=HEAD_X[i]
	var base:int=BELLY[i]
	var straight:=absi(tilt)==2
	if tilt==EAST:
		_profile(im,src,hx,hy,base)
	else:
		hx=12+signi(STRIDE[i]) if straight else 13+int((hx-12)*0.55)
		hy=clampi(hy,4,8)
		base=clampi(base,29,32)
		_body(im,tilt,i,hx,hy,base)

	if straight:
		_stamp(im,CREST,hx-4,hy-5)
	else:
		# Follow the red plume's original arc, even as the tip sweeps
		# below the brim at the top of a stride.
		for y in range(HEAD_Y[i]+12):
			for x in 24:
				if src.get_pixel(x,y)!=Color("ac3232"):continue
				var px:int=x+hx-HEAD_X[i]
				var py:int=y+hy-HEAD_Y[i]
				if px<0 or px>=24 or py<0 or py>=36:continue
				var shade:="r"
				if y==0 or src.get_pixel(x,y-1).a==0:shade="p"
				elif src.get_pixel(x,y+1).a==0:shade="v"
				im.set_pixel(px,py,COLORS[shade])
	var head:Array=[BACK,FAR,PROFILE,NEAR,FRONT][tilt+2]
	_stamp(im,head,hx-int(head[0].length()/2),hy)
	if tilt==NORTH:_stamp(im,REAR_CREST,hx-4,hy-2)
	elif tilt==NORTH_EAST:_stamp(im,[".prr.",".rrv.","rrv..","rv...","v...."],hx-5,hy-1)
	if mask:decorate(im,mask,hx,hy,base)
	return im

static func sheet(source:Texture2D,part:int,tilt:int,mask:=0) -> Texture2D:
	var key:=Vector3i(part,tilt,mask)
	if cache.has(key):return cache[key]
	var src:=source.get_image()
	var im:Image
	if part==0:
		im=_pose(src,tilt,0,mask)
	else:
		im=Image.create(1024,64,false,Image.FORMAT_RGBA8)
		for f in 8:
			var origin:=Vector2i((8+f)*64+20,12)
			var pose:=_pose(src.get_region(Rect2i(origin,Vector2i(24,36))),tilt,f+1,mask)
			im.blit_rect(pose,Rect2i(0,0,24,36),origin)
			if absi(tilt)!=2:pose.flip_x()
			im.blit_rect(pose,Rect2i(0,0,24,36),Vector2i(f*64+20,12))
	if cache.size()>=60:cache.erase(cache.keys()[0])
	cache[key]=ImageTexture.create_from_image(im)
	return cache[key]

# Offsets follow the helm or the breast in each registered animation pose.
# Separate attachment points keep earlier set rewards visible.
const REGALIA:=[
	[-10,-2,["...ccw","..ccw.",".cc...","wwccc.","..wc..",".wc...","c....."]], # lightning pin
	[-4,-4,["....w....","c..cwc..c","wc.ccc.cw","cwccwccwc","dccwwwccd"]], # crown
	[-10,17,["..ddccc",".ddccww","ddccw..","dcc..c.","dc..c..","c......"]], # shadow mantle
	[2,16,["..cc..",".cwwc.","dcddcd","dcddcd",".dwwd.","..dd.."]], # jade skull
	[4,-3,["....w..","...wc.w","..wc.wc",".wccwcd","wccwcd.","ccddd.."]], # ice comb
	[-11,22,["...c..cw",".ccwccwc","cwccwccd","ddccdd..",".dc....."]], # phoenix tail
	[-9,7,["w......","wcw....",".ccwwc.","..ccwwc","...dddc"]], # winged cheek guard
	[-3,16,["..c..",".cwc.","cwwcc","dcccd",".dcd.","..d.."]], # ruby
	[-7,23,["wccwwccwwccw","dddccddccddd",".ccddwwddcc."]], # plated belt
	[-3,1,["..ccc..",".cc..c.","cw.....","cc.....",".cc..c.","..ccc.."]] # eclipse
]
static func decorate(im:Image,mask:int,hx:int,hy:int,base:int) -> void:
	for g in REGALIA.size():
		if not (mask & (1<<g)):continue
		var piece:Array=REGALIA[g]
		var tone:=preload("res://item_sets.gd").tint(g)
		var colors:={"d":tone.darkened(0.63),"c":tone,"w":tone.lightened(0.73)}
		var at:=Vector2i(hx+piece[0],hy+piece[1]) if piece[1]<16 else Vector2i(12+piece[0],base-27+piece[1])
		for y in piece[2].size():
			var line:String=piece[2][y]
			for x in line.length():
				var pos:=at+Vector2i(x,y)
				if line[x]!="." and Rect2i(0,0,24,36).has_point(pos):im.set_pixelv(pos,colors[line[x]])
