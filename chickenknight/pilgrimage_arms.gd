extends RefCounted

# Local +X points at the tip. The same hand-painted cells are used for the
# rack, equipment cards and the weapon in the knight's hand.
const INK:=Color("161325")
const PALETTE:={
	"w":"fffce7","l":"c2e8ff","m":"789aca","s":"455078","d":"2b2744",
	"g":"efba62","y":"fff1b9","b":"a46038",
	"o":"ff7946","v":"b09afd","p":"70559e","t":"37cba3","a":"afffe0"}
const TINT:=[Color("63ebc1"),Color("90cbff"),Color("ff8b58"),Color("e6bdff"),Color("ffcf63")]
const GRIP:=[4,5,7,14,7]
const ART:=[
	[
	"......................a",
	".......g...........aaa",
	".......g.......aaaattt",
	"..g....y.aaaaaattttts",
	"gtgddddgttttttttsss",
	"..b....b.sssssss",
	".......g",
	"........g",
	".........g"],
	[
	"........g",
	"........g",
	"........y",
	"........y.wwwwwwwwwwwwwwwwww",
	"..g.....glllllllllllllllllllllw",
	"gmgdddddgmssssssssssssssssmmmlllw",
	"..b.....bmmmmmmmmmmmmmmmmmmml",
	"........g",
	"........g",
	"........b",
	"........b"],
	[
	".............g",
	".............g..llllllllllllllllllllll",
	".............gdmmmmmmmmmmmmmmmmmmmmmmml",
	".............gdsssssssssssssssssssssssml",
	"..g..........gdddddddddddddddddddddddddsw",
	"gbgdddddddddbgyooooooooooooooooooooddddsw",
	"..b..........gddddddddddddddddddddddddsl",
	".............bdsssssssssssssssssssssml",
	".............bdmmmmmmmmmmmmmmmmmmmmml",
	".............g..wwwwwwwwwwwwwwwwwww",
	".............b"],
	[
	"......................................l",
	"....................................lllvv",
	"..................................llvvvvvvvv",
	".................................lvvppppvvvvvvvl",
	"ggmmmmmmmmmdsdsdsdsdmmmmmmmmmmggywwwwwwwwwwwwwwwww",
	"bbsssssssssdddddddddssssssssssbbgsvvppppppppvvvl",
	"............................vv...ssvvvvvvvvv",
	".........................vvvp......sssvvv",
	"......................vppp...........ss"],
	[
	"......................g",
	"......................g.....www",
	"......................gywwwwww",
	"......................gygggggy",
	"......................gggbbggy",
	"..g...................ggbbbgggw",
	"gggmmmmmmmmmddddddddgbggbbbgggw",
	"..bsssssssssddddddddbbbgbbbgggyw",
	"......................bgbbbggggyw",
	"......................ggbbgggggyyw",
	"......................ggggggyyyyww",
	".....................gggyyyyywwww",
	"....................ggyyyywwww",
	"...................gyyywww",
	".................yywww",
	"................www",
	"...............w"],
	[
	"....ggggg",
	"..gglllllgg",
	".glmmsssmmgb",
	".gmssdddssmb",
	"glmsddgddssmb",
	"glsddgygddsmb",
	"glsdgywygdsmb",
	"glsddbgbddsmb",
	"gmsdddbdddssb",
	".bmsdddddssb",
	".bmmsssssmmb",
	"..bbmmmmmbb",
	"....bbbbb"]
]
static var sprites:Array[Texture2D]=[]

static func sprite(id:int)->Texture2D:
	if sprites.is_empty():
		for rows in ART:
			sprites.append(ImageTexture.create_from_image(paint(rows)))
	return sprites[id]

static func paint(rows:Array)->Image:
	var width:=0
	for row in rows:width=maxi(width,row.length())
	var img:=Image.create(width+2,rows.size()+2,false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var mark:String=rows[y][x]
			if mark==".":continue
			for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				var q:Vector2i=Vector2i(x+1,y+1)+offset
				if img.get_pixelv(q).a==0:img.set_pixelv(q,INK)
			img.set_pixel(x+1,y+1,Color(PALETTE[mark]))
	return img

static func wield(c:CanvasItem,id:int,hand:Vector2,angle:float,length:float):
	var tex:=sprite(id)
	var grip:float=GRIP[id]+1
	var unit:=length/(tex.get_width()-grip)
	c.draw_set_transform(hand.round(),angle,Vector2(unit,clampf(unit,0.82,1.35)))
	c.draw_texture(tex,Vector2(-grip,-floorf(tex.get_height()/2.0)))
	c.draw_set_transform(Vector2.ZERO)

static func display(c:CanvasItem,id:int,center:Vector2,span:float):
	var tex:=sprite(id)
	var scale:=span/tex.get_width()
	c.draw_set_transform(center.round(),-0.69,Vector2.ONE*scale)
	c.draw_texture(tex,-tex.get_size()/2)
	if id==1:
		var shield:=sprite(5)
		c.draw_set_transform(center+Vector2(span*0.16,span*0.12),0,Vector2.ONE*scale*0.8)
		c.draw_texture(shield,-shield.get_size()/2)
	c.draw_set_transform(Vector2.ZERO)
