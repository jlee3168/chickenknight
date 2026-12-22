extends RefCounted

enum { CHICK, GOSLING, OWLET, SPARROW }
const KILL_GOALS := [0, 10000, 50000, 100000]
const NAMES := ["Chick", "Gosling", "Owlet", "Sparrow"]
const AXE_RANGE:=240.0
const PASSIVES := ["Underdog","Territorial","Homing Axe","Afterimage"]
const DESCRIPTIONS := [
	"+10 damage at each threshold of 75%, 50% and 25% HP.",
	"Chain swings within 0.9s for +10% radius each, up to +50%.",
	"Axes only track enemies inside your homing radius.",
	"Perfect boss dodges also echo your next slash for free.",
]
const WEAPONS := ["Dagger", "Rapier", "Throwing Axe", "Thin dagger"]
const DAMAGE := [2,2,3,2]
const REACH := [1.2,1.5,1.0,1.0]
const HASTE := [0,0,0,30]
const COATS := ["ffed91","fff9df","c6b2a7","dc8854"]
const SHADES := ["ffcb58","c1d9df","857080","9e5240"]
const PLUMES := ["ac3232","26a79d","ac85e4","f3b747"]
const SHEETS := [preload("res://standing.png"),preload("res://walkinganim-Sheet.png")]
const PARTS := ["Standing","Runner"]
const ChickArt := preload("res://chick_sprites.gd")
static var sprites := {}

# Use the original motion and frame bounds. Align faces to the eye in each running pose.
static func sheet(id: int, part: int, tilt := 0,mask:=0) -> Texture2D:
	var key := Vector2i(id,part)
	if id==CHICK:
		return ChickArt.sheet(SHEETS[part],part,tilt,mask)
	if sprites.has(key):
		return sprites[key]
	# Recolor a private copy so the chick can still read the original palette.
	var im: Image = SHEETS[part].get_image().duplicate()
	var palette := {
		Color("7ea7f2"):Color(COATS[id]), Color("6c8fcf"):Color(SHADES[id]),
		Color("ac3232"):Color(PLUMES[id]), Color("1b2042"):Color(["cc872f","7996ac","584863","6f3634"][id]),
		Color("323b7b"):Color(["e27425","ed8734","d6a04a","55343a"][id])
	}
	for x in im.get_width():
		for y in im.get_height():
			var pixel := im.get_pixel(x,y)
			if palette.has(pixel):
				im.set_pixel(x,y,palette[pixel])
	var frames := 16 if part==1 else 1
	var width := im.get_width()/frames
	for frame in frames:
		var side := -1 if frames>1 and frame<8 else 1
		var origin := Vector2i(frame*width,0)
		var eye := Vector2i.ZERO
		for y in im.get_height():
			for x in width:
				if im.get_pixelv(origin+Vector2i(x,y))==Color.BLACK:
					eye=origin+Vector2i(x-5*side,y+1)
					break
			if eye!=Vector2i.ZERO:break
		if eye!=Vector2i.ZERO:
			_markings(im,id,eye,side)
	sprites[key]=ImageTexture.create_from_image(im)
	return sprites[key]

static func _markings(im: Image,id: int,eye: Vector2i,side: int) -> void:
	var colors := {"#":Color("271e31"),"w":Color("fff4ce"),"g":Color("ffbd47"),
		"b":Color("af5228"),"s":Color(SHADES[id]),"c":Color(COATS[id])}
	var face: Array = [[],["..cccccc.","..#cccbb.","..#ccgggb","..cccgggb","...ccbbb."],
		[".swwwwss.","swwggwws.","swg##gwb.","swg##ggb.",".wwggwb..","..swwwb.."],
		[".wwwwwww.","ss##ssbb.","ss##sggb.","..sswbb..","...www..."]][id]
	var wing: Array = [[],["..www..",".wwwws.","wwwwss.","wscss..",".sss..."],
		[".ssss..","sswsss.","swssws.","sswss..",".sss..."],
		["..sss..",".sssss.","swwwss.","ssss#..",".##...."]][id]
	for patch in [face,wing]:
		var offset := Vector2i(-2,-1) if patch==face else Vector2i(-8,7)
		for row in patch.size():
			for col in patch[row].length():
				var symbol: String=patch[row][col]
				var pos := eye+(offset+Vector2i(col,row))*Vector2i(side,1)
				if symbol!="." and im.get_pixelv(pos).a>0:
					im.set_pixelv(pos,colors[symbol])

# Local origin is the beak grip. Only the buried portion is hidden before release.
static func weapon(canvas: CanvasItem, id: int, draw_out: float, buried_length := 0.0) -> void:
	var ink := Color("211a23")
	var gold := Color("ffd477")
	var edge := Color("fff3d0")
	var steel := Color("8794af")
	var length := lerpf(buried_length,FULL_LENGTH[id],draw_out)
	if id==OWLET:
		canvas.draw_rect(Rect2(-2,-8,4,length+6),ink)
		canvas.draw_rect(Rect2(-1,-7,2,length+3),Color("aa7450"))
		canvas.draw_rect(Rect2(-3,-6,6,3),steel)
		var y := length-12
		canvas.draw_colored_polygon([Vector2(-2,y+5),Vector2(2,y+5),Vector2(0,length)],edge)
		canvas.draw_colored_polygon([Vector2(-5,y-1),Vector2(5,y-1),Vector2(10,y-4),Vector2(9,y+6),Vector2(6,y+9),Vector2(4,y+4),Vector2(-6,y+2)],steel)
		canvas.draw_line(Vector2(10,y-4),Vector2(9,y+5),edge,2)
		canvas.draw_rect(Rect2(-2,y,4,4),gold)
		return
	var half: int = [3,2,0,1][id]
	canvas.draw_colored_polygon([Vector2(-half,4),Vector2(half,4),Vector2(half,length-4),Vector2(0,length),Vector2(-half,length-4)],ink)
	canvas.draw_rect(Rect2(1-half,5,half,length-8),steel)
	canvas.draw_rect(Rect2(0,5,1 if id!=CHICK else 2,length-7),edge)
	canvas.draw_rect(Rect2(-2,-6,4,11),ink)
	canvas.draw_rect(Rect2(-1,-4,2,8),Color("93472e"))
	var guard := 5 if id==SPARROW else 7
	canvas.draw_rect(Rect2(-guard,2,guard*2,4),ink)
	canvas.draw_rect(Rect2(1-guard,3,guard*2-2,2),gold)
	canvas.draw_rect(Rect2(-2,-7,4,3),gold)
	if id==GOSLING:
		canvas.draw_arc(Vector2(-1,-1),6,-PI/2,PI/2,10,gold,2)
		canvas.draw_rect(Rect2(-3,5,6,2),steel)
		canvas.draw_rect(Rect2(-1,3,2,2),Color("28cbb3"))

const GRIP_HEIGHT := [12.0,16.5,18.0,12.0]
const FULL_LENGTH := [20.0,34.0,18.0,20.0]
