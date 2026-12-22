extends RefCounted
const ThemeArt:=preload("res://descent_themes.gd")
const Book:=preload("res://patron_book.gd")
const ACCENTS:=["","65f4eb","ffc85e","ef709e","ff693d","bb9cff"]
const BASE:=["","253443","413236","30293f","392632","292944"]
const INK:=Color("0b0918")
const GOLD:=Color("efcb86")

static func tint(i:int) -> Color:return Color(ACCENTS[i])

const ROCK:=Color("293551")
const EDGE:=Color("647999")
const SHADOW:=Color("101425")
const LIGHT:=Color("92a4bd")
const FLAME:=Color("ffcb65")

# Recessed galleries on the far side of the gulf. Their palette falls off
# towards black to keep them separate from the walkable ledge.
static func gallery(c:Node2D,at:Vector2,side:int,hue:Color,style:int) -> void:
	var across:=Vector2(1,side*0.5)
	var outward:=Vector2(side,-0.5)
	var face:=Transform2D(across,Vector2.DOWN,at)
	var shadow:=Color("080d1c")
	var stone:=Color("1c263d")
	var cap:=Color("34445e")
	c.draw_set_transform_matrix(face)
	c.draw_rect(Rect2(-108,0,216,106),shadow)
	for j in 5:
		var x:=j*44-102
		c.draw_rect(Rect2(x,1,22,96),stone)
		c.draw_rect(Rect2(x+4,2,9,88),Color("111b31"))
		for k in 5:c.draw_rect(Rect2(x+2,12+k*16,18,3),shadow)
	for y in [2,9,18,56]:
		c.draw_rect(Rect2(-112,y,224,5),stone)
		c.draw_rect(Rect2(-112,y,224,2),cap)
	c.draw_set_transform(Vector2.ZERO)
	var left:=at-across*112
	var right:=at+across*112
	c.draw_colored_polygon([left,right,right+outward*60,left+outward*60],stone)
	for j in 8:
		var p:=left+across*28*j
		c.draw_line(p,p+outward*60,shadow,2)
	c.draw_line(left,right,cap,3)
	face.origin+=outward*29
	c.draw_set_transform_matrix(face)
	for j in 5:
		var x:=j*46-92
		var h:=95 if j!=4 else 43
		c.draw_rect(Rect2(x-10,-h,20,h),shadow)
		for k in 3:
			c.draw_rect(Rect2(x-8+5*k,-h,4,h),cap.darkened(0.13*k))
		for y in [-h,-h+6,-14,-8]:
			c.draw_rect(Rect2(x-13,y,26,6),stone)
			c.draw_rect(Rect2(x-13,y,26,2),cap)
		if j<3:
			for k in 4:
				var width:=11+k*4
				c.draw_rect(Rect2(x+5,-74-5*k,width,6),stone)
				c.draw_rect(Rect2(x+41-width,-74-5*k,width,6),stone)
			if j==1:
				c.draw_rect(Rect2(x+22,-85,2,45),cap)
				c.draw_rect(Rect2(x+19,-41,8,14),hue.darkened(0.32))
				c.draw_circle(Vector2(x+23,-34),20,Color(hue,0.05))
	for k in 5:
		c.draw_rect(Rect2(-111,-116+k*5,177,5),cap if k%2==1 else stone)
	for j in 12:
		c.draw_rect(Rect2(-105+j*14,-104,6,6),shadow)
	if style%2==0:
		for k in 10:
			c.draw_rect(Rect2(-96+k*7,-118-k*4,144-k*14,4),cap if k%3==0 else stone)
	for j in 3:
		var x:=52+j*14
		for k in 10:
			c.draw_rect(Rect2(x,-101+k*8,5,10),shadow,false,2)
		c.draw_rect(Rect2(x-3,-20,10,11),stone)
	c.draw_set_transform(Vector2.ZERO)

static func pennant(c:Node2D,at:Vector2,side:int,ink:Color) -> void:
	c.draw_set_transform_matrix(Transform2D(Vector2(1,side*0.5),Vector2.DOWN,at))
	for j in 9:
		var length:=36+mini(j,8-j)*4
		c.draw_rect(Rect2(-18+j*4,0,4,length),ink.darkened(0.47+0.04*(j%3)))
	c.draw_rect(Rect2(-22,-3,44,5),SHADOW)
	c.draw_rect(Rect2(-22,-3,44,2),GOLD)
	for j in 5:
		c.draw_rect(Rect2(-10+j*2,10+3*j,3,8),GOLD)
		c.draw_rect(Rect2(8-j*2,10+3*j,3,8),GOLD)
	c.draw_rect(Rect2(-1,23,2,15),GOLD)
	c.draw_set_transform(Vector2.ZERO)

# Floor, walls and prop bases are cached by Dungeon. Flames are drawn separately.
static func floor_art(c:Node2D,i:int,layout,id:int) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=layout.art_seed
	var hue:=ThemeArt.accent(id).lerp(tint(i),0.11)
	var base:=Color(ThemeArt.DESIGNS[id][0]).lerp(Color(BASE[i]),0.08)
	base=Color.from_hsv(base.h,minf(0.78,base.s*1.4),base.v)
	var origin:Vector2i=layout.cell_at(layout.entry)
	ThemeArt.gulf(c,id,layout.art_seed)
	for j in 1200:
		var pt:=Vector2(rng.randi_range(-860,860)*2,rng.randi_range(-470,470)*2)
		c.draw_rect(Rect2(pt,Vector2(rng.randi_range(5,34)*2,2)),Color(hue,0.045))
	for j in 2:
		var side:=2*j-1
		var across:=Vector2(1,side*0.5)
		var outward:=Vector2(side,-0.5)
		for k in range(-3,4):
			var loc:Vector2=layout.gates[j]+outward*(156+rng.randi_range(0,40))+across*k*290
			gallery(c,loc,side,hue,i+k)
	var ordered:Array=layout.tiles.keys()
	ordered.sort_custom(func(a,b):return a.x+a.y<b.x+b.y)
	var monuments:=[]
	for cell:Vector2i in ordered:
		if layout.tiles.has(cell+Vector2i.LEFT) and layout.tiles.has(cell+Vector2i.UP):continue
		var pos:Vector2=layout.world(cell)-Vector2(0,52)
		var gap:=INF
		for pt:Vector2 in monuments+layout.gates:gap=minf(gap,pos.distance_to(pt))
		if gap<214:continue
		monuments.append(pos)
		ThemeArt.skyline(c,id,pos,monuments.size())
	var lanterns:=[]
	var cloth:=[]
	for cell:Vector2i in ordered:
		var pt:Vector2=layout.world(cell)
		for dir:Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
			if layout.tiles.has(cell+dir):continue
			var side:=1 if dir.x else -1
			var end:=pt+Vector2(side*48,0)
			var start:=pt+Vector2(0,24)
			# Staggered retaining blocks above the abyss.
			for row in 6:
				var off:=Vector2(0,12*row)
				var stone:=base.darkened(0.25+row*0.12)
				c.draw_colored_polygon([start+off,end+off,end+off+Vector2.DOWN*11,start+off+Vector2.DOWN*11],stone)
				var seam:=start.lerp(end,0.25 if row%2 else 0.75)+off
				c.draw_line(seam,seam+Vector2.DOWN*11,INK,2)
			for y in [4,13,44]:
				var off:Vector2=Vector2.DOWN*y
				c.draw_line(start+off,end+off,EDGE.darkened(y*0.017),3)
			c.draw_line(start,end,LIGHT,4)
			if posmod(cell.x*3+cell.y,5)==0:cloth.append([start.lerp(end,0.5)+Vector2.DOWN*8,-side])
			if (cell.x+cell.y*3)%4==0:
				var mid:=start.lerp(end,0.5)
				c.draw_rect(Rect2(mid-Vector2(7,0),Vector2(14,57)),SHADOW)
				c.draw_rect(Rect2(mid-Vector2(5,0),Vector2(7,46)),ROCK)
				c.slab(mid,11,EDGE)
	for flag in cloth:pennant(c,flag[0],flag[1],hue)
	for cell:Vector2i in ordered:
		var pt:Vector2=layout.world(cell)
		c.slab(pt,48,base.darkened(0.34))
		var tile:=base.lightened(rng.randf_range(0,0.045))
		c.slab(pt,46,tile)
		var side:=1 if rng.randi()%2 else -1
		c.draw_line(pt+Vector2(-44*side,0),pt+Vector2(0,-22),Color(LIGHT,0.17),2)
		ThemeArt.paving(c,id,pt,cell,origin,tile)
		ThemeArt.aisle(c,id,pt,cell-origin)
		for k in 3:
			var chip:=pt+Vector2(rng.randi_range(-10,10)*2,rng.randi_range(-5,5)*2)
			c.draw_rect(Rect2(chip,Vector2(6,2)),Color(INK,0.18))
		for dir:Vector2i in layout.AXES:
			if layout.tiles.has(cell+dir):continue
			var n:Vector2=layout.world(dir)/2
			var tangent:=Vector2(n.y*2,-n.x*0.5)
			for k in [0.98,0.76]:
				var centre:Vector2=pt+n*k
				c.draw_line(centre-tangent,centre+tangent,EDGE if k>0.9 else SHADOW,3)
			for k in 4:c.slab(pt+n*0.87+tangent*(k*0.5-0.75),3,LIGHT)
			if n.y<0:
				var edge:=pt+n
				var top:=edge-Vector2(0,32)
				c.draw_colored_polygon([edge-tangent,edge+tangent,top+tangent,top-tangent],SHADOW)
				for y in [3,16,30]:
					var v:=edge-Vector2(0,y)
					c.draw_line(v-tangent,v+tangent,base.darkened(0.1),9)
					c.draw_line(v-tangent-Vector2(0,4),v+tangent-Vector2(0,4),base.lerp(hue,0.32),2)
				if (cell.x+cell.y)%3==1 or (cell.x+cell.y)%3==-1:
					for j in 5:
						var q:=edge+tangent*(j*0.36-0.72)-Vector2(0,28)
						c.draw_rect(Rect2(q,Vector2(5,18)),SHADOW)
						c.draw_rect(Rect2(q,Vector2(2,18)),EDGE)
				if layout.pillars.has(Vector2(cell)+Vector2(dir)*0.5):
					column(c,edge,56,hue)
					ThemeArt.stamp(c,id,edge-Vector2(0,31),1)
					lanterns.append(edge-Vector2(0,58))
	for cell:Vector2i in ordered:
		if not layout.props.has(cell):continue
		var at:Vector2=layout.world(cell)
		c.draw_colored_polygon([at+Vector2(-36,0),at+Vector2(26,-8),at+Vector2(80,20),at+Vector2(33,32)],Color("090a1e58"))
		for y in [0,5,9]:
			c.slab(at-Vector2(0,y),44-y,SHADOW if y==0 else ROCK if y==5 else EDGE)
		if layout.props[cell]==0 and posmod(cell.x+cell.y,3)==0:
			column(c,at-Vector2(0,10),80,hue)
			ThemeArt.stamp(c,id,at-Vector2(0,49),2)
			lanterns.append(at-Vector2(0,93))
		elif posmod(cell.x-cell.y,3)!=1:ThemeArt.landmark(c,id,at-Vector2(0,12),posmod(cell.x+cell.y,7))
		else:ThemeArt.fixture(c,id,at-Vector2(0,12),posmod(cell.x+cell.y,7))
	for pt:Vector2 in lanterns:
		c.lights.append(pt)
		for r in 7:c.draw_circle(pt,60-r*7,Color(hue,0.044))
		c.slab(pt,15,INK)
		c.slab(pt-Vector2(0,3),12,GOLD)
	var pad:Vector2=layout.entry
	for r in [91,87,78,74,54,49]:c.slab(pad,r,base if r in [87,74,49] else base.lerp(hue,0.5))
	c.draw_set_transform(pad,0,Vector2(1,0.5))
	for r in [27,34,58]:
		c.draw_arc(Vector2.ZERO,r,0,TAU,40,Color(hue,0.32),2)
	c.draw_texture_rect(ThemeArt.relief(id),Rect2(-34,-28,68,56),false,Color(1,1,1,0.68))
	for j in 16:
		var d:=Vector2.from_angle(TAU*j/16)
		c.draw_line(d*43,d*(54 if j%2 else 48),Color(GOLD,0.62),3)
	c.draw_set_transform(Vector2.ZERO)

static func column(c:Node2D,at:Vector2,height:int,hue:Color) -> void:
	c.draw_rect(Rect2(at-Vector2(15,height),Vector2(30,height)),SHADOW)
	for x in 4:
		c.draw_rect(Rect2(at+Vector2(x*7-13,-height),Vector2(5,height)),EDGE.darkened(x*0.16))
		c.draw_rect(Rect2(at+Vector2(x*7-13,-height),Vector2(2,height)),LIGHT.darkened(x*0.18))
	for y in [0,9,height-12,height-4]:
		var q:=at-Vector2(0,y)
		c.draw_rect(Rect2(q-Vector2(18,5),Vector2(36,8)),SHADOW)
		c.draw_rect(Rect2(q-Vector2(17,5),Vector2(33,4)),EDGE)
		c.draw_rect(Rect2(q-Vector2(16,5),Vector2(18,2)),LIGHT)
	var cap:=at-Vector2(0,height)
	c.slab(cap,25,LIGHT)
	c.slab(cap,20,ROCK)
	c.slab(cap,13,hue.darkened(0.4))

static func ambient(c:Node2D,i:int,t:float,layout,id:int) -> void:
	var view:Rect2=c.get_canvas_transform().affine_inverse()*c.get_viewport_rect()
	var ink:=ThemeArt.accent(id).lerp(tint(i),0.12)
	ThemeArt.air(c,id,t,view)
	var bounds:=view.grow(100)
	for q:Vector2i in layout.props:
		var pt:Vector2=layout.world(q)
		if not bounds.has_point(pt):continue
		if layout.props[q]!=0 or posmod(q.x+q.y,3)!=0:
			if posmod(q.x-q.y,3)!=1:ThemeArt.flicker(c,id,pt-Vector2(0,12),t)
		for j in 4:
			var u:=fmod(t*0.36+j*0.627+absf(pt.x),1)
			var pos:=pt+Vector2(sin(j*16+t)*29,-u*86)
			c.draw_rect(Rect2(pos.round(),Vector2(2,3)),Color(ink,sin(u*PI)*0.84))

# The arch's horizontal axis follows the masonry. Its upright stays vertical.
static func door(c:Node2D,at:Vector2,t:float,ink:Color,title:String,unlocked:bool,near:bool,id:int,side:int) -> void:
	var across:=Vector2(1,side*0.5)
	var inward:=Vector2(-side,0.5)
	var origin:=at-inward*18
	var rim:=ink if unlocked else ink.darkened(0.35)
	var face:=Transform2D(across,Vector2.DOWN,origin)
	var light:=0.65+0.22*sin(t*3)
	# Project the treads in both floor directions, rising toward the lintel.
	for j in range(4,-1,-1):
		var p:=origin+inward*(j*12+2)-Vector2.UP*j*2
		var width:=44+j*3
		var a:=p-across*width
		var b:=p+across*width
		c.draw_colored_polygon([a,b,b+inward*12,a+inward*12],EDGE.darkened(0.11*j))
		c.draw_line(a,b,SHADOW,3)
		c.draw_line(a+Vector2.DOWN*2,b+Vector2.DOWN*2,LIGHT,1)
		for k in [-1,1]:
			var notch:Vector2=p+across*k*31
			c.draw_line(notch,notch+inward*12,Color(rim,0.85),3)
	c.draw_set_transform_matrix(face)
	for side_x in [-1,1]:
		var x:int=side_x*66
		for j in 5:
			var w:=22 if j<3 else 14
			c.draw_rect(Rect2(x-w,-18-j*17,w*2,18),SHADOW)
			c.draw_rect(Rect2(x-w+2,-17-j*17,w*2-4,13),ROCK)
			c.draw_rect(Rect2(x-w+2,-18-j*17,w*2-4,3),EDGE)
	# Stepped arch with inset ribs and an iron portcullis.
	for j in 10:
		var width:=38-maxi(0,j-3)*4
		var y:=-62-5*j
		c.draw_rect(Rect2(-width,y,width*2,6),INK)
		for k in [-1,1]:
			var x:int=k*(width+6)
			c.draw_rect(Rect2(x-7,y-6,14,10),SHADOW)
			c.draw_rect(Rect2(x-6,y-5,12,7),LIGHT if j%3==0 else EDGE)
			c.draw_rect(Rect2(x-4,y-4,9,5),ROCK)
			c.draw_rect(Rect2(x-k*7-1,y,2,6),rim)
	c.draw_rect(Rect2(-38,-60,76,63),INK)
	if not unlocked:
		for j in 9:
			var h:=76+4*(4-absi(j-4))
			var x:=j*8-32
			c.draw_rect(Rect2(x-2,-h,5,h),Color("292c43"))
			c.draw_rect(Rect2(x-2,-h,1,h),EDGE)
		for y in [-64,-28,-11]:
			c.draw_rect(Rect2(-36,y,72,6),ROCK)
			for j in 5:c.draw_rect(Rect2(-33+j*16,y+1,3,3),LIGHT)
	else:
		for j in 8:
			c.draw_rect(Rect2(-36+j*4,-70,72-j*8,72),Color(ink,0.04+0.022*light))
		for j in 19:
			var u:=fmod(t*0.62+j*0.37,1)
			c.draw_rect(Rect2(Vector2(roundf(sin(j*16)*32),-u*75).round(),Vector2(2,7)),Color(ink,sin(u*PI)))
		c.draw_line(Vector2(-38,0),Vector2(38,0),ink,4)
	for k in [-1,1]:
		var x:int=k*49
		c.draw_rect(Rect2(x-11,-82,22,83),SHADOW)
		for j in 3:
			c.draw_rect(Rect2(x-9+j*6,-81,5,79),EDGE.darkened(j*0.15))
			c.draw_rect(Rect2(x-9+j*6,-81,1,79),LIGHT)
		for y in [-85,-77,-19,-10,-4]:
			c.draw_rect(Rect2(x-14,y,28,7),ROCK)
			c.draw_rect(Rect2(x-14,y,28,2),LIGHT)
		c.draw_rect(Rect2(x-6,-65,12,37),INK)
		c.draw_rect(Rect2(x-2,-59,4,25),rim)
		# Feather-shaped corbels below the roof.
		for j in 5:
			var v:=Vector2(x+k*(3+j*6),-93-j*5)
			c.draw_rect(Rect2(v,Vector2(6,17-j*2)),EDGE)
			c.draw_rect(Rect2(v,Vector2(5,3)),LIGHT)
	c.draw_rect(Rect2(-11,-119,22,19),ROCK)
	c.draw_rect(Rect2(-15,-120,30,5),LIGHT)
	c.draw_rect(Rect2(-4,-114,8,12),GOLD)
	var pt:=Vector2(0,-58+roundf(sin(t*3)*2))
	for j in 5:c.draw_circle(pt,39-j*4,Color(ink,0.06*light))
	c.draw_circle(pt,29,SHADOW)
	c.draw_circle(pt,27,GOLD,false,2)
	c.draw_circle(pt,24,rim,false,2)
	for j in 12:
		var a:=Vector2.from_angle(j*TAU/12)
		c.draw_rect(Rect2((pt+a*26).round()-Vector2.ONE,Vector2(3,3)),LIGHT)
	const R=preload("res://descent_rooms.gd")
	if id>=R.STORM and id<=R.STONE:Book.seal(c,pt,id-R.STORM,20)
	else:ThemeArt.stamp(c,id,pt,2)
	if R.cost(id):
		for j in range(-5,6):c.draw_rect(Rect2(j*8-5,-22-j*j*0.42,11,6),GOLD,false,2)
	c.draw_set_transform(origin)
	var text:=(KeyboardOnly.hint("[E]","[Y]")+" " if near else "")+title
	c.draw_string_outline(ThemeDB.fallback_font,Vector2(-94,-139),text,HORIZONTAL_ALIGNMENT_CENTER,188,16,5,INK)
	c.draw_string(ThemeDB.fallback_font,Vector2(-94,-139),text,HORIZONTAL_ALIGNMENT_CENTER,188,16,Color.WHITE if near else ink)
	c.draw_set_transform(Vector2.ZERO)

static func sanctum(c:Node2D,i:int) -> void:
	var hue:=tint(i)
	var color:=Color(hue,0.27)
	c.draw_set_transform(Vector2.ZERO,0,Vector2(1,0.5))
	for r in [248,260,470,482]:
		c.draw_arc(Vector2.ZERO,r,0,TAU,96,color,2)
	for j in 32:
		var d:=Vector2.from_angle(j*TAU/32)
		var n:=d.orthogonal()
		c.draw_line(d*249,d*260,color,3)
		c.draw_line(d*470,d*482,color,3)
		if j%4==0:
			for side in [-1,1]:
				for k in 6:
					var root:=d*(277+k*24)
					var wing:Vector2=n*side*(24+5*k)
					c.draw_colored_polygon([root,root+d*31+wing,root+d*47+wing,root+d*11],Color(hue,0.14))
			c.draw_line(d*270,d*462,color,2)
	c.draw_set_transform(Vector2.ZERO)
