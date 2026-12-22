extends RefCounted

const FLAT:=Vector2(1,0.5)
const HOT:=Color("ffba56")
const WHITE:=Color("fff6cc")
const IRON:=Color("141322")
# Two-pixel hand sprites. Local +X always points along the attack.
const SHIELD:=[
 "..#####..",".#lllll#.","#lasgsal#","#lsgGgsl#","#lsgygsl#","#lsgGgsl#",".#asgsa#.",".#lasal#.","..#lal#..","...#s#...","....#...."]
const EDGE:=[
 "....#..........","....l#....###..","....la####llw#.","####yaallllwww#","boobyaaaaaall#.","####la#######..","....l#.........","....#.........."]
const AXE:=[
 ".....#..........","....#l#.........","...#sla##.......","..#lsaall##.....",".#la#sa#######..","####oyalllllll##","aaaayaasssaaaall","####oyaa######..","...#saa##.......","..#laasal#......",".#llsssall#.....",".#l#####all#....","##......##l#....","..........##...."]
const HAND:=[".###.","#all#","#saa#","#sss#",".###."]
const ARROW:=["ll...........#..",".aa.........#l#.","aaaaaaaaaaaayww#",".aa.........#l#.","ll...........#.."]
# All common mob commands use the same atlas, including flat colors and
# shadows, so consecutive enemies can share a canvas batch in painter order.
static var cache:Array[Texture2D]=[]
static var atlas:Texture2D

static func prepare(bodies:Array,palette:Dictionary,sheets:Array) -> void:
	var image:=Image.create(256,156,false,Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(0,0,3,3),Color.WHITE)
	for y in 48:
		for x in 48:
			if Vector2(x-23.5,y-23.5).length_squared()<576:
				image.set_pixel(x+4,y,Color.WHITE)
	for y in 38:
		for x in 38:
			var radius:=Vector2(x-18.5,y-18.5).length_squared()
			if radius>=289 and radius<361:image.set_pixel(214+x,y,Color.WHITE)
	var regions:Array[Rect2]=[]
	var left:=54
	for rows in [SHIELD,EDGE,AXE,HAND,ARROW]+bodies:
		regions.append(Rect2(left,0,rows[0].length(),rows.size()))
		for y in rows.size():
			for x in rows[y].length():
				var mark:String=rows[y][x]
				if mark!=".":image.set_pixel(left+x,y,palette[mark])
		left+=rows[0].length()+2
	assert(left<=214)
	# A bead's soft glow and core share a sprite so a mass drop needs
	# one tinted quad, plus its glint and shadow. Use a separate atlas row.
	for frame in 7:
		var pulse:=frame/6.0
		for y in 24:
			for x in 24:
				var offset:=Vector2(x-11.5,y-11.5)
				var alpha:=0.0
				if maxf(absf(offset.x),absf(offset.y))<3 and absf(offset.x)+absf(offset.y)<5:
					alpha=1
				else:
					for ring in 3:
						if offset.length()<5+ring*2+pulse*3:alpha+=(1-alpha)*(0.06+0.07*pulse)
				image.set_pixel(26*frame+x,130+y,Color(1,1,1,alpha))
	# Seven bow bends match the discrete windup frames. Rasterize once,
	# avoiding three new polyline meshes per archer per redraw.
	for frame in 7:
		var pull:=frame/6.0
		var spacing:=4-roundi(pull)
		for y in range(-5*spacing,5*spacing+1):
			var j:=float(y)/spacing
			var x:=roundi(3-j*j*(0.32+pull*0.18))
			for dx in range(-2,3):
				image.set_pixel(frame*24+14+x+dx,y+88,[WHITE,HOT,IRON][absi(dx)])
	for x in 8:
		var h:=roundi(3.0*(7-x)/7)
		image.fill_rect(Rect2i(180+x,88-h,1,2*h+1),Color.WHITE)
	atlas=ImageTexture.create_from_image(image)
	for region in regions:
		var part:=AtlasTexture.new()
		part.atlas=atlas
		part.region=region
		if cache.size()<5:cache.append(part)
		else:sheets.append(part)

static func fill(m:CanvasItem,r:Rect2,color:Color) -> void:
	m.draw_texture_rect_region(atlas,r,Rect2(1,1,1,1),color)

static func disc(m:CanvasItem,pos:Vector2,r:float,color:Color) -> void:
	m.draw_texture_rect_region(atlas,Rect2(pos-Vector2.ONE*r,Vector2.ONE*2*r),Rect2(4,0,48,48),color)

static func segment(m:CanvasItem,a:Vector2,b:Vector2,color:Color,width:float) -> void:
	var line:=b-a
	m.draw_set_transform(a,line.angle())
	fill(m,Rect2(0,-width*0.5,line.length(),width),color)

static func stamp(m,idx:int,pos:Vector2,angle:=0.0,scale:=2.0) -> void:
	var tex:=cache[idx]
	m.draw_set_transform(pos.round(),angle,Vector2.ONE*scale)
	m.draw_texture(tex,-(tex.get_size()/2).floor())
	m.draw_set_transform(Vector2.ZERO)

static func spark(m,q:Vector2,r:float,tint:Color) -> void:
	fill(m,Rect2(q.round()-Vector2(r,1),Vector2(r*2,2)),tint)
	fill(m,Rect2(q.round()-Vector2(1,r),Vector2(2,r*2)),WHITE)

static func bow(m,hub:Vector2,a:float,pull:float,snap:float,loaded:bool) -> void:
	var dir:=Vector2.from_angle(a)
	var axis:=dir.orthogonal()
	var wrist:=hub+dir*(12+pull*5+snap*3)
	var back:=wrist-dir*(6+pull*19-snap*4)
	m.draw_set_transform(wrist.round(),a)
	var frame:=clampi(roundi(pull*6),0,6)
	m.draw_texture_rect_region(atlas,Rect2(-14,-21,24,43),Rect2(frame*24,67,24,43))
	for side in [-1,1]:
		var end:=Vector2(roundf(3-25*(0.32+pull*0.18)),side*5*(4-roundf(pull)))
		segment(m,wrist.round()+end.rotated(a),back,Color("bacad6"),1)
	m.draw_set_transform(Vector2.ZERO)
	if loaded:
		var n:=1 if m.fan else 0
		for j in range(-n,n+1):
			var da:float=(Vector2.from_angle(m.aim+j*m.FAN)*FLAT).angle()
			stamp(m,4,back+Vector2.from_angle(da)*16,da)
			if pull>0.8:spark(m,back+Vector2.from_angle(da)*32,4,HOT)
	stamp(m,3,wrist)
	stamp(m,3,back-axis*2 if loaded else back-dir*snap*14)

static func weapon(m,hub:Vector2,a:float,length:float) -> void:
	var v:=Vector2.from_angle(a)*FLAT
	var tip:=hub+v*length
	var d:=v.normalized()
	var grip:=hub+d*7
	var heavy:bool=m.kind==2
	if m.has_method("draw_trial_weapon"):
		m.draw_trial_weapon(grip,d.angle(),grip.distance_to(tip))
		stamp(m,3,grip)
		if heavy:stamp(m,3,grip+d*14)
		return
	var head:=tip-d*(19 if heavy else 12)
	var shaft:=head-grip+d*13
	m.draw_set_transform(grip-d*13,shaft.angle())
	fill(m,Rect2(0,-3,shaft.length(),6),IRON)
	fill(m,Rect2(0,-1.5,shaft.length(),3),Color("8996ab") if heavy else Color("99634a"))
	stamp(m,2 if heavy else 1,head,d.angle(),2.5 if heavy else 1.75)
	stamp(m,3,grip)
	if heavy:stamp(m,3,grip+d*14)

static func idle(m,hub:Vector2) -> void:
	m.draw_set_transform(Vector2.ZERO)
	if m.kind==1:
		bow(m,hub,0 if m.facing>0 else PI,0,0,false)
		return
	if m.kind==0:stamp(m,0,hub-Vector2(m.facing*9,0))
	weapon(m,hub,0.65 if m.facing>0 else PI-0.65,m.REACH[m.kind]*0.68)

static func smear(m,hub:Vector2,a:float,turn:float,reach:float,t:float) -> void:
	var points:=PackedVector2Array()
	for j in 14:
		var u:=j/13.0
		var q:=hub+Vector2.from_angle(a-turn*(1-u))*FLAT*reach
		points.append(q.round())
	for j in range(3,14):
		var band:=0 if j<6 else 1 if j<9 else 2
		segment(m,points[j-1],points[j],[Color("e66d363b"),Color("ffae5377"),WHITE][band],12-band*4)
	m.draw_set_transform(Vector2.ZERO)
	for j in 4:
		var q:=points[j*3]+Vector2(j*3-5,-roundf(t*14))
		fill(m,Rect2(q,Vector2(2,3)),HOT)

static func pose(m,body:Texture2D,height:int,charge:float) -> void:
	var loading:bool=m.mode==m.Mode.LOAD
	var swing:bool=m.mode==m.Mode.SWING
	var rest:bool=m.mode==m.Mode.REST
	var wind:=floorf(charge*6)/6
	var t:=minf(1,(floorf(m.age*24)+1)/4.0) if swing else 0.0
	var recoil:=1-smoothstep(0,0.42,floorf(m.age*15)/15) if rest else 0.0
	var strike:=sin(PI*0.75*t) if swing else recoil*0.65
	var aim:float=m.aim
	var forward:=Vector2.from_angle(aim)*FLAT
	var heavy:bool=m.kind==2
	var archer:bool=m.kind==1
	var reach:float=m.REACH[m.kind]
	var shift:=(forward*((-4 if archer else 10)*strike-wind*5)+Vector2.DOWN*(wind*4+strike*2)).round()
	var hub:=Vector2(0,-height*0.42)+shift
	var facing:float=m.facing
	var turn:float=m.ARC[m.kind]*facing*(-1 if m.returning else 1)
	var hold:=0.65 if facing>0 else PI-0.65
	var angle:=lerp_angle(hold,aim-turn,wind) if loading else aim+turn*(2*t-1)
	if rest:angle=lerp_angle(hold,aim if m.rush else aim+turn,recoil)
	if m.attack_warnings and loading and (m.rush or m.fan or m.returning):
		var warn:=Color(HOT,0.22+0.58*wind)
		if m.returning:
			m.draw_set_transform(Vector2.ZERO,0,FLAT)
			m.draw_arc(Vector2.ZERO,reach,aim-absf(turn),aim+absf(turn),24,warn,2)
			m.draw_set_transform(Vector2.ZERO)
		elif m.rush:
			for j in 3:
				var q:Vector2=forward*(24+j*m.rush_length*0.45)
				var n:=Vector2.from_angle(aim).orthogonal()*FLAT*7
				m.draw_polyline([q-n,q+forward*7,q+n],warn,2)
	for side in [-1,1]:
		var foot:Vector2=Vector2(side*(9 if heavy else 6),-4)+forward*(side*facing*(wind*4+strike*9))
		fill(m,Rect2(foot.round()-Vector2(4,6),Vector2(10,10)),IRON)
		fill(m,Rect2(foot.round()-Vector2(3,5),Vector2(7,6)),m.COLORS.s)
		fill(m,Rect2(foot.round()+Vector2(facing*3,1),Vector2(4,2)),HOT)
	m.draw_set_transform(shift,0,Vector2(facing,1))
	m.draw_texture_rect(body,Rect2(-body.get_width(),-height,body.get_width()*2,height-6),false,Color("ff8178") if m.hurt>0 else Color.WHITE)
	m.draw_set_transform(Vector2.ZERO)
	if loading and m.attack_warnings:
		var eye:=shift+Vector2(facing*5,-height+[10,14,11][m.kind])
		disc(m,eye,3+wind*4,Color(HOT,wind*0.45))
		spark(m,eye,2+wind*4,HOT)
	if archer:
		bow(m,hub,forward.angle(),wind,1-t if swing else 0.0,loading)
		if swing:spark(m,hub+forward*24,7*(1-t),WHITE)
		return
	if not heavy:stamp(m,0,hub+Vector2(facing*(-9+wind*13),-wind*3),facing*wind*0.28)
	if m.rush and not rest:
		angle=aim
		reach*=1-wind*0.38
		if swing:
			for j in [-1,1]:
				var q:=hub+forward*reach+Vector2(0,j*4)
				m.draw_line(q-forward*56,q,Color("ffc077af"),3)
			spark(m,hub+forward*reach,5,WHITE)
	elif swing:
		smear(m,hub,angle,turn*minf(1.2,2*t),reach,t)
	var extension:=1.0 if swing else lerpf(0.68,1.0,wind+recoil)
	weapon(m,hub,angle,reach*extension)
