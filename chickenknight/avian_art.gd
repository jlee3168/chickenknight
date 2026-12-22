extends RefCounted

# Each row runs from the left silhouette to the center seam, at two pixels per cell.
const INKS := {
	"k":Color.BLACK, "x":Color("100f1d"), "d":Color("20202e"), "s":Color("343545"),
	"m":Color("515567"), "l":Color("797f90"), "w":Color("c4cad5"),
	"b":Color("631f35"), "r":Color("af3146"), "h":Color("ef6262"),
	"g":Color("d99137"), "y":Color("ffda71")
}
const HELM := [
	".............xxxxx",
	"...........xxllwwl",
	"..........xlmmllwl",
	".........xlmmmmswl",
	".........xlmsssmwl",
	".........xslwwllwl",
	".........xskkkslwl",
	".........xsmkkkklm",
	"..........xlmkkkkg",
	"..........xslmkkgy",
	"...........xdskkgy",
	"............xdxxdg",
	".............xdxxs",
	"..............xxxd",
]
const MAIL := [
	"x...........xxxxxx",
	"xlxx......xxmssddd",
	"xswlxxxxxxlmlmssdd",
	".xsmwlllmxxlmlmsss",
	"xxddsmmlxrrxxlmlmm",
	"xllxxxxxrhhrrxxxxx",
	".xsmlllxmmrrrhhhhh",
	"..xxssxlwlmmxbbbbb",
	"....xxxlmwwllmmsxx",
	"......xsmllwwllmxy",
	".......xsmlllmmxyw",
	".......xdsmmlllmxy",
	"........xdsmmlllmx",
	"........xdssmmlllm",
	"........xdsssmmlmm",
	".........xxxxxxxxx",
	".........xrrrhhxgy",
	".........xbbrrrxgg",
	"........xxxxxxxxxx",
	"........xlmxssmxlm",
	".......xlmmxlsmxll",
	".......xmsdxlmmxlm",
	"......xmsdxxsmxslm",
	"......xsdx.xsdxssm",
	"......xdx..xxdx.xs",
	"......xx....xx..xx",
]
const LEGS := [
	".........xxxxxxx..",
	".........xddssdx..",
	".........xdsmsdx..",
	".........xlwmlsx..",
	".........xsllmsx..",
	"..........xmsdx...",
	"..........xlmsx...",
	"..........xmsdx...",
	".........xxddxx...",
	"........xggyyggx..",
	".......xyygxgyyyx.",
	"......xwxxwxxwxxx.",
]
const PLUME := [
	"....xxxxxx.....",
	"..xxhhrhrrxx...",
	".xhhrrrbbrrrxx.",
	"xrrbbxx..xbrrrx",
	"xrbx......xxbrx",
	"xbx.........xxb",
]

static func _paint(img:Image, rows:Array, at:Vector2i, mirror:bool) -> void:
	for y in rows.size():
		var row:String=rows[y]
		for x in row.length():
			if row[x]==".":continue
			var ink:Color=INKS[row[x]]
			img.set_pixel(at.x+x,at.y+y,ink)
			if mirror:img.set_pixel(34-x,at.y+y,ink)

const FIST := [
	"..xxxxx..",
	".xwlmlmx.",
	"xllmlmlmx",
	"xmmsmsmsx",
	"xsxlmsmsx",
	".xmsdddx.",
	"..xxxxx..",
]
# Blade anchors in the walking sprite.
const TIP := Vector2i(88,52)
const SCRAPE := Vector2i(82,54)

static func _sword() -> Image:
	var blade:=Image.create(82,27,false,Image.FORMAT_RGBA8)
	# Short wrapped grip, iron collar and dark steel faces with silver bevels.
	var hilt:=[
		".................xxxx",
		"................xlmmx",
		"................xmsdx",
		"xxxx............xmsdx",
		"xlmxxxxxxxxxxxxxxlsdx",
		"xmmxlmlmlmlmlmlmxmsdx",
		"xssxmlmlmlmlmlmlxssdx",
	]
	for y in 14:
		if y>=7:
			_paint(blade,[hilt[y-7]],Vector2i(0,y),false)
			_paint(blade,[hilt[y-7]],Vector2i(0,26-y),false)
		for x in range(21,82):
			var edge:=mini(y-9,81-x-roundi((13-y)*1.4))
			if edge<0:continue
			var ink:String="xwmdd"[edge]
			if x==21:ink="x"
			elif x==22 and edge>2:ink="s"
			elif edge==3 and x in [25,29] and y==12:ink="l"
			elif edge in [1,2] and x in [34,35,56,63]:ink="m"
			blade.set_pixel(x,y,INKS[ink])
			blade.set_pixel(x,26-y,INKS["l" if ink=="w" else ink])
	return blade

# Chest, helm, grip and plume tip. The hands settle after the shoulders.
const IDLE := [
	Vector4i(0,0,0,0), Vector4i(-1,0,0,1), Vector4i(-1,-1,0,1),
	Vector4i(-1,-1,-1,0), Vector4i(-1,-1,-1,-1), Vector4i(0,-1,-1,0),
	Vector4i(0,0,0,-1), Vector4i(1,0,0,-1), Vector4i(1,1,0,-1),
	Vector4i(1,1,1,0), Vector4i(1,1,1,1), Vector4i(0,1,1,0),
]

static func idle_frames() -> Array[ImageTexture]:
	var blade:=_sword()
	var result:Array[ImageTexture]=[]
	for offsets in IDLE:
		result.append(pose(blade,offsets,0))
	return result

static func pose(blade:Image,offsets:Vector4i,step:int) -> ImageTexture:
	var img:=Image.create(96,62,false,Image.FORMAT_RGBA8)
	for side in [-1,1]:
		var lift:=maxi(0,step*side)
		for y in LEGS.size():
			for x in 17:
				var cell:String=LEGS[y][x]
				if cell!=".":
					img.set_pixel(17+side*(17-x),40+y-lift,INKS[cell])
	for y in PLUME.size():
		var shift:=roundi(offsets.w*y/5.0)
		_paint(img,[PLUME[y]],Vector2i(15+shift,1+offsets.y+y),false)
	_paint(img,MAIL,Vector2i(0,17+offsets.x),true)
	_paint(img,HELM,Vector2i(0,5+offsets.y),true)
	if not blade:return ImageTexture.create_from_image(img)
	# Pivot the entire sprite at the contact point so the blade never bobs off the floor.
	var angle:=asin(float(26-offsets.z)/72.0)
	var pivot:=Vector2(80,13)
	for y in range(13,img.get_height()):
		for x in img.get_width():
			var uv:=(Vector2(Vector2i(x,y)-TIP).rotated(-angle)+pivot).round()
			if Rect2i(Vector2i.ZERO,blade.get_size()).has_point(Vector2i(uv)):
				var pixel:=blade.get_pixelv(Vector2i(uv))
				if pixel.a>0:img.set_pixel(x,y,pixel)
	for grip in [5,13]:
		var hand:=Vector2(TIP)+(Vector2(grip,13)-pivot).rotated(angle)
		_paint(img,FIST,Vector2i(hand.round())-Vector2i(4,3),false)
	return ImageTexture.create_from_image(img)

static func frames() -> Array[ImageTexture]:
	var blade:=_sword()
	var result:Array[ImageTexture]=[]
	for step in [0,1,2,-1,-2]:
		for breath in [-1,0,1]:
			result.append(pose(blade,Vector4i(breath,breath,breath,0),step))
	return result

# Separate plates and bent legs let the head bow below the pauldrons.
static func visor_pixel(drop:int,side:int,x:int,y:int) -> Vector2i:
	var tilt:=roundi((x-9)*drop/9.0)
	return Vector2i(27+drop*4+side*(17-x),5+drop*6+y+tilt)

static func runner(drop:int) -> ImageTexture:
	var img:=Image.create(55,54,false,Image.FORMAT_RGBA8)
	for side in [-1,1]:
		for y in LEGS.size():
			var bend:=mini(y,9-y) if y<9 else 0
			var knee:=roundi(bend*drop*(0.8 if side==1 else 0.35))
			var foot:int=side*drop*2
			for x in 17:
				var cell:String=LEGS[y][x]
				if cell==".":continue
				var px:int=27+side*(17-x)+foot+knee
				var py:=40+y+roundi(maxi(0,9-y)*drop*0.24)
				img.set_pixel(px,py,INKS[cell])
	for y in MAIL.size():
		var lean:=roundi(drop*(24-y)/8.0)
		for x in MAIL[y].length():
			var cell:String=MAIL[y][x]
			if cell==".":continue
			for side in [-1,1]:
				img.set_pixel(27+side*(17-x)+lean,17+y+drop*3,INKS[cell])
	# The back knee touches down while the leading foot stays planted.
	if drop>0:
		var knee_at:=Vector2i(17-drop,41+drop*2)
		_paint(img,["..xxxxx.",".xlwlmsx","xlmlmsdx","xmsssdxx",".xxxxx.."],knee_at,false)
	var head:=Vector2i(27+drop*4,5+drop*6)
	_paint(img,PLUME,head+Vector2i(-2,-4),false)
	for y in HELM.size():
		for x in HELM[y].length():
			var cell:String=HELM[y][x]
			if cell==".":continue
			for side in [-1,1]:
				img.set_pixelv(visor_pixel(drop,side,x,y),INKS[cell])
	return ImageTexture.create_from_image(img)

static func inverted_fist() -> ImageTexture:
	var img:=Image.create(9,7,false,Image.FORMAT_RGBA8)
	_paint(img,FIST,Vector2i.ZERO,false)
	img.flip_y()
	return ImageTexture.create_from_image(img)

const PROFILE := [
	".....xxxxxxx",
	"...xxmllwwwlx",
	"..xlsmmlllmlmx",
	".xlmsmmlmmmslmx",
	".xmssmmssmlmmmlx",
	"xmsddssxlwwwwwwwx",
	"xmsdxlsxssxxxxxx",
	"xdsxlmlxkkkkkkx",
	"xdsxmlmsxxkkxggyxx",
	".xdxsmmllmxxggyyygx",
	"..xxdssmmmxxbbxxggx",
	"...xxddssxx.....xgx",
	".....xxxxx.......xx",
]
const REAR_HELM := [
	".............xxxxx",
	"...........xxmlwwm",
	"..........xlmmlmls",
	".........xlmmmsmls",
	".........xmmsssmsd",
	".........xmssssmsd",
	".........xsdddsmsd",
	".........xlmmmmlms",
	".........xsssssssd",
	"..........xmmmmmsd",
	"..........xdssssdd",
	"...........xdddddx",
	"............xxxxxx",
]
const PAULDRON := [
	"x.......xxxxxx",
	"xlxx..xxllwwllxx",
	"xswlxxlmmmlllmmx",
	".xsmllmmssssmmmsx",
	"..xxmsxxmssddsssx",
	"xxddxxllxxxxsssdx",
	".xlmmmmmllllxxxx",
	"..xxssssmmmmmxx",
	"....xxxxssxxx",
	"........xx",
]

# One half turn from front to back. The opposite half uses mirrored poses.
static func spin_view(view:int) -> ImageTexture:
	var img:=Image.create(51,54,false,Image.FORMAT_RGBA8)
	var side_on:=mini(view,4-view)
	var rear:=view>=3
	# Underplate stays visible between the rotating shoulders and breastplate.
	img.fill_rect(Rect2i(18,21,15,11),INKS["d"])
	for side in [-1,1]:
		for y in LEGS.size():
			for x in 17:
				var cell:String=LEGS[y][x]
				if cell==".":continue
				var foot:int=25+side*(17-x-side_on*2)
				if y>=9:foot+=side_on*(side+1)
				img.set_pixel(foot,40+y+side*side_on,INKS[cell])
	for y in MAIL.size():
		for side in [-1,1]:
			for x in 18:
				var cell:String=MAIL[y][x]
				if cell==".":continue
				var dx:int=side*(17-x)
				var px:int=25+dx
				if y<10:px+=side_on*(3 if side<0 else -3)
				elif y>=18:px-=side_on
				if rear and y>=8 and y<18:
					cell="x" if cell=="x" else "b" if y>=16 else "m" if y==10 else "s" if x<14 else "d"
				img.set_pixel(px,17+y,INKS[cell])
	if side_on>0:
		_paint(img,PAULDRON,Vector2i(5+side_on*4,17),false)
	var head:=25+side_on*2
	# The plume trails behind the turning visor.
	for y in PLUME.size():
		_paint(img,[PLUME[y].reverse()],Vector2i(head-12,1+y),false)
	if side_on==1:img.fill_rect(Rect2i(head-5,11,11,5),INKS["s"])
	if view==2:
		_paint(img,PROFILE,Vector2i(head-8,6),false)
	else:
		var helm:=REAR_HELM if rear else HELM
		for y in helm.size():
			for side in [-1,1]:
				for x in 18:
					var cell:String=helm[y][x]
					if cell==".":continue
					var dx:int=side*(17-x)
					if side_on==1 and y>=6 and not rear:
						if cell=="k" and side==1:cell="s"
						if x>=12:dx+=clampi(3-absi(dx)/2,0,2)
					img.set_pixel(head+dx,5+y,INKS[cell])
	return ImageTexture.create_from_image(img)
