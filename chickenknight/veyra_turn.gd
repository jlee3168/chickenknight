extends RefCounted

# Hand-pixelled turn frames, registered at the talons in the 64x74 storm strip.
const COLORS:={
	"#":Color("210f19"),"s":Color("44131b"),"d":Color("6c1624"),
	"r":Color("93212a"),"h":Color("bb3430"),"g":Color("f6b449"),
	"w":Color("fff0ca"),"l":Color("dba476"),"b":Color("b46c42"),
	"t":Color("723b29"),"a":Color("cf8037"),"e":Color("ff0020"),
}
const NAPE:=[
"......####......",
"....##hhhh##....",
"...#hhrrrrhh#...",
"..#hrrrrrrrrh#..",
".#hrrrrrrrrrrh#.",
".#rrrrrrrrrrrr#.",
"#rrrddrrrrddrrr#",
"#rrddrrddrrddrr#",
"#rddrrddddrrddr#",
"#ddddrddddrdddd#",
".#dsddddddddsd#.",
".#ssdddsdddsss#.",
"..#ssdsdsdsds#..",
"...#ssssssss#...",
"....#ts##st#....",
]
const BACK:=[
"..........########..........",
".......###bbllllbb###.......",
"....###ghgggggggggghg###....",
"...#hr#taaaagwwgaaaat#rh#...",
"..#hrdr#tttaggggattt#rdrh#..",
".#hrdrdr###tgaagt###rdrdrh#.",
".#rrdrdrrdr######rdrrdrdrr#.",
"#hrddrdrrdrhrrrrhrdrrdrddrh#",
"#rddrdrrdrhrhrrhrhrdrrdrddr#",
"#ddrdrrdrdrhrddrhrdrdrrdrdd#",
"#dsdrddrdrdrdrrdrdrdrddrdsd#",
".#sdrddrddrdrrrrdrddrddrds#.",
".#sdddrddrdrraardrdrddrdds#.",
".#dsdrddrdrraggarrdrddrdsd#.",
"#dsddrdrdrragwwgarrdrdrddsd#",
"#ssdrdddrraawggwaarrdddrdss#",
".#sddrdddrraaggaarrdddrdds#.",
".#dsddrdddrraaaarrdddrddsd#.",
"#dsdddrsdddrraarrdddsrdddsd#",
"#ssddrdsddddrrrrddddsdrddss#",
"#sdsddssdssddrrddssdssddsds#",
".#sdsdssddsddddddsddssdsds#.",
".#ssdssddssddssddssddssdss#.",
"#ssdssdsdsssdssdsssdsdssdss#",
"#ss#sds#ssssdssdssss#sds#ss#",
".##ssds#ss#ssssss#ss#sdss##.",
"..#ss#s#s#s#ssss#s#s#s#ss#..",
"..#s#.###ss#ssss#ss###.#s#..",
"...#....#s#.#ss#.#s#....#...",
".........#...##...#.........",
]
const SIDE:=[
".......######.......",
".....##hhhhrr##.....",
"....#hhrrrrrrrh#....",
"...#hrrrrrrrrrrr#...",
"..#rrrdrrrrrrrrrr#..",
"..#rddrrrdrrrrrrr#..",
".#ddrrddrrddrrrre##.",
".#sdddrddrrdreeeee##",
"..#sdddrrdseeeeeee#.",
"..#dsddrdseeewwe##..",
".#dsdsdddsseeeegbb#.",
".#ssdsddsstww##llbb#",
"..#ssssdssbww#tttb#.",
"...#sssssblww#..#t#.",
"...#tsssblww#....#..",
"....#ttblww#........",
]
const WING:=[
".........########......",
".......##hhhhrrrg##....",
"......#hrrrhhrrragg#...",
".....#hrrrdrhrrrdagw#..",
"....#hrrrdrhrddrddagw#.",
"....#rrddrrrddrdddtlw#.",
"...#rrdrrrddrrdddsblww#",
"..#rrddrrddrddrdstbwwl#",
"..#rddrrddrddrds#blwwl#",
".#rddrrddrddrds#tbwww#.",
".#ddrrddrddrds#agblww#.",
"#ddrrddrddrds#aggtblw#.",
"#sdrddrddrds#aga#tbl#..",
"#sdddrddrds#aga#tblw#..",
".#dsrddrds#aga#ttbl#...",
"#dsrddrds#aaa#ttbbl#...",
"#sdddrdss#tt#tttttt#...",
"#sddrdssd###saagaas#...",
"#sdrdssds#ts#aggaa#....",
"#dddsddss#bt#ttttt#....",
"#sdsddss#lbt#bb#lb#....",
"#ssddss#lbt#lbt#lb#....",
"#sdsds#lbbt#lbt#bt#....",
"#ssdss#btt#lbbt#tt#....",
"#ss#s#ttt#lbbt#ta#.....",
"#s#s#aaa#bbttt#a#......",
".###ttt#taaaa###.......",
"...####.#####..........",
]
const FOOT:=[
"...#lbtt#......",
"....#lbt#......",
"....#lbt#......",
"...#lbt#.......",
"..#lbt#..###...",
".#lbbt###lbl##.",
".#bbblbbbbbbbl#",
"#bt#bbllltt##w#",
".##.##ww###..#.",
"......##.......",
]
var frames:Array[ImageTexture]=[]

func stamp(img:Image,rows:Array,x:int,y:int,flip:=false):
	for j in rows.size():
		var row:String=rows[j]
		for i in row.length():
			if row[i]!=".":img.set_pixel(x+(-i if flip else i),y+j,COLORS[row[i]])

func _init():
	for pose in 3:
		var img:=Image.create(64,74,false,Image.FORMAT_RGBA8)
		# Tuck the dark leather skirt and thighs under the moving feathers.
		var hip:=[25,23,28][pose] as int
		img.fill_rect(Rect2i(hip,57,12,5),COLORS["#"])
		img.fill_rect(Rect2i(hip+1,58,10,3),COLORS["t"])
		img.fill_rect(Rect2i(hip+4,59,4,1),COLORS["a"])
		if pose==0:
			stamp(img,FOOT,34,59)
			stamp(img,FOOT,29,59,true)
			stamp(img,BACK,18,31)
			stamp(img,NAPE,24,17)
		elif pose==1:
			stamp(img,FOOT,33,59)
			stamp(img,FOOT,23,61)
			stamp(img,WING,22,32)
			stamp(img,BACK,14,31)
			stamp(img,NAPE,26,17)
		else:
			stamp(img,FOOT,25,59)
			stamp(img,FOOT,29,61)
			stamp(img,WING,18,32)
			stamp(img,SIDE,26,17)
		frames.append(ImageTexture.create_from_image(img))

func draw(c,angle:float):
	var facing:=Vector2.from_angle(angle)
	var pose:=0 if absf(facing.x)<0.38 else 1 if absf(facing.x)<0.84 else 2
	var x:=signf(facing.x) if pose!=0 else 1.0
	c.draw_set_transform(Vector2.ZERO,0,Vector2(x,1))
	c.draw_texture(frames[pose],Vector2(-32,-73))
	var frame:=int(c.bolt_time/0.12)*64
	c.draw_texture_rect_region(c.Storm,Rect2(-16+pose,-73,36,17),Rect2(frame+16,0,36,17))
	if pose==2:
		c.draw_line(Vector2(9,-48),Vector2(17,-50),Color("ff0020"),1)
	c.draw_set_transform(Vector2.ZERO)
