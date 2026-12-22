extends RefCounted
const M:=preload("res://descent_mutations.gd")
const UI:=preload("res://votive_ui.gd")
const S:=Vector2(1,0.52)
const R:=preload("res://descent_rooms.gd")
const Trades:=preload("res://descent_trades.gd")
const H:=preload("res://heirloom_catalog.gd")
const GLYPHS:=[
	"..+++../.+...+./+...##+/+..+#.+/+.##..+/..#..+./..+++..",
	"+.....+/#+...+#/.#+.+#./..#+#../...#.../.#+.+#./##...##",
	"....+++/...+#.+/...+##+/..+#+../+##+.../+.#+.../+++....",
	"..++++./.+...+#/+..+#.#/+.#+..#/+.####./.#...../..###..",
	"....+../..++++./....+../###+++#/....+../..++++./....+..",
	"..+++++/..+###+/..+#..+/..####./...#.../...#.../..###..",
	"..+++../.+...+./+..+..+/+.....+/+..#..+/.#...#./..###..",
	"......+/..+...+/...+..+/....+#+/...##.+/..#...+/.#....+",
	"....+#+/...+##+/..+#.+./.++#.../..#++../.#...+./#......",
	"..++++./.+....+/+..+..+/..+...+/+++++.#/..+..#./...+...",
	"....+++/..++##./.+###../..+##+./...###+/.###++./+++....",
	"....+++/...+.#+/.+..+#./.+##.../+##..#./#..##../.###...",
	"...+.../...#+../..+##../.+###+./..+##+./.#####+/+++.+++",
	"......+/.....+#/.#..+#./..+#+../.+#+#../+#+..#./#......",
	"..++++./.+.###./+..###./...###./.+..#../..+.#../...+...",
	".+..+../..+..+./.....++/++++++#/.....##/..#..#./.#..#..",
	"...+.../...+#../....+#./.....+#/+#...##/.+###../..+++..",
	".+..+../.####+./+#.+##./##+.+##/.##+.#+/.+####./..+..+.",
	"+.....+/#+...+#/.#+.+#./..#+#../.+###+./+#...#+/#.....#",
	".+++++./.+###+./..+#+../...+.../..#+#../.##+##./.+++++.",
	"+..#..+/#+.+.+#/.+...+./#+...+#/.+...+./#+.+.+#/+..#..+",
	"..+..+./.+....+/+++++++/......./#######/#....#./.#..#..",
	"..+++../.+...+./+.....+/+..#..+/..###../..###../..###..",
	"..+++../.+...+./+....++/+..#..+/##....#/.#...#./..###..",
	"..+++../..+.+../...#.../.++#++./#..#..#/##.#.##/.#####.",
	"....+.+/..+.+.+/...++.+/####+.+/...++.+/..+.+.+/....+.+",
	"....+../.....+./+++++++/......./#######/.#...../..#....",
	"...+.../..+#+../..+#+../..+##+./.+###+./..###../...#...",
	".....++/....+#./.+.+#../..+#.../.###+../##...+./#......",
	"..+.+../.+#.#+./.+#.#+./.+#.#+./+##.##+/.#...#./.#...#.",
	"..+++../.+...+./+...+.#/...+#.#/..+#..#/+##..#./+#..#..",
	".+...+./.+#.#+./..+#+../..###../.+###+./.+...+./.+...+.",
	".....++/....+#./.#.+#../..+#.../.+#+#../+#+..#./#..###.",
	"+...+++/#+..+.#/.#+.###/..+#+../.##.+#./#.+..+#/+++...#"]

static func icon(c:CanvasItem,id:int,pt:Vector2,px:int):
	var pattern:String="........./."+GLYPHS[id].replace("/", "./.")+"./........."
	H.enamel(c,pattern,M.tint(id),pt,px)

static func blade(c:Control,a:Vector2,b:Vector2,ink:Color):
	c.draw_line(a,b,ink,4)
	c.draw_line(a,b,UI.PALE,1)

static func ring(c:Control,pos:Vector2,r:float,ink:Color,angle:=0.0,span:=TAU):
	var points:=PackedVector2Array()
	for j in 33:points.append(pos+Vector2.from_angle(angle+span*(j/32.0-0.5))*S*r)
	c.draw_polyline(points,ink,3)
	c.draw_polyline(points,UI.PALE,1)

static func show_move(c:Control,p,id:int,center:Vector2,age:float):
	var t:=fmod(age,1.65)/1.65
	var ink:=M.tint(id)
	var u:=smoothstep(0.1,0.72,t)
	var mover:=Vector2.ZERO
	var dir:=Vector2.RIGHT
	var at:=center
	var angle:=0.0
	var wide:=sin(PI*t)
	var slot:=M.slot(id)
	var a:=center-Vector2(48,0)
	var b:=center+Vector2(48,0)
	var tip:=b
	var flip:=0.0
	if slot in [1,3] or id in [M.HALF,M.CANCEL]:
		mover=Vector2(96*u-48,0)
		match id:
			M.BOUNCE:
				mover=Vector2(42*sin(PI*3*u),48*u-24)
			M.ZIG:mover.y=16*sin(PI*3*u)
			M.RETURN,M.FEINT:mover.x=94*sin(PI*u)-48
			M.GRAPPLE:
				mover.x=96*smoothstep(0.4,0.72,t)-48
				c.draw_line(center+mover,b,ink,2)
			M.DRILL:mover.x=minf(mover.x,12+4*sin(70*t))
			M.SLIP:mover=Vector2.from_angle(PI+u*PI)*S*44
			M.VAULT:
				mover.y=-32*sin(PI*u)
				flip=u*TAU
			M.BRAKE:mover.x=minf(0,mover.x)
			M.ANCHOR,M.EXCHANGE,M.SKEWER:
				var x:=0.0
				if id==M.EXCHANGE and u>0.5:x=-46
				if id==M.SKEWER:x=maxf(0,mover.x+13)
				UI.gem(c,center+Vector2(x,1),7,Color("ff766a"))
		at=center+mover
		if u>0 and u<1:
			c.draw_line(a,at,Color(ink,0.46),3)
			if slot==1 and id!=M.PASSING:blade(c,at,at+Vector2(18,0),ink)
		if id==M.PASSING and u==1:blade(c,a,b,ink)
		if id in [M.HALF,M.CANCEL,M.BRAKE] and u>0.55:ring(c,at,23,ink)
	else:
		match id:
			M.COMPASS:ring(c,at,43,ink,(u-0.5)*1.6,PI)
			M.SCISSORS:
				for side in [-1,1]:blade(c,at,at+Vector2.from_angle(side*(1-u))*S*54,ink)
			M.CHAIN,M.RECALL:
				at.x-=28
				tip=at+Vector2(85*wide,0)
				c.draw_dashed_line(at,tip,ink,2,4)
				ring(c,tip,9,ink)
			M.WHIRL,M.SPLIT:
				var r:=49.0 if id==M.SPLIT else 20.0+t*33
				ring(c,at,r,ink,t*TAU*3,5.6)
				if id==M.SPLIT:ring(c,at,31,Color(ink,0.5))
			M.NEEDLE:
				angle=(int(t*6)%3-1)*0.4
				blade(c,at,at+Vector2.from_angle(angle)*S*(20+36*absf(sin(6*PI*t))),ink)
			M.CLEAVER:
				blade(c,at,at+Vector2.from_angle(2*u-1.6)*39,ink)
				if u>0.75:ring(c,at+Vector2(20,0),35,ink,0,2)
			M.LEAP:
				at=center+Vector2(u*68-34,-36*sin(PI*u))
				if u==1:ring(c,at,35,ink)
			M.DRAW:
				if t>0.42:blade(c,a+Vector2.DOWN*8,b+Vector2.DOWN*8,ink)
			M.PENDULUM:ring(c,at,50,ink,1.55*sin(t*15),0.91 if t<0.82 else PI)
			M.WHEEL:
				at.x-=32
				tip=at+Vector2(70*minf(1,wide*1.9),0)
				ring(c,tip,23,ink,24*t,5)
			M.CROSS:
				for side in [-1,1]:
					var edge:=Vector2(43,side*22)*wide
					blade(c,at-edge,at+edge,ink)
			M.OVER:
				for j in 3:ring(c,at,14+fmod(u*35+j*12,36),ink)
			M.MAIDEN:
				for j in 9:
					dir=Vector2.from_angle(TAU*j/9)*S
					blade(c,at+dir*(60-45*u),at+dir*(44-44*u),ink)
			M.UNSHEATHED,M.SWITCH:
				if t<0.5:blade(c,at,at+Vector2(50*wide,0),ink)
				else:ring(c,at,48,ink,(t-0.75)*6,PI)
			M.AMBI:
				ring(c,at,22+t*30,ink)
				ring(c,at,29,ink,t*TAU*3,2.5)
			M.DANCE:
				for j in 3:
					if t*4>j:UI.gem(c,at+Vector2(j*12-12,30),4,ink)
				if t>0.7:ring(c,at,50,ink)
				else:ring(c,at,32,ink,t*TAU*3,1.6)
	var sprite:Sprite2D=p.get_node("Runner")
	c.draw_set_transform(at+Vector2(0,7),flip)
	c.draw_texture_rect_region(sprite.texture,Rect2(-32,-48,64,64),Rect2((8+int(age*9)%8)*64,0,64,64))
	c.draw_set_transform((c.size/2).round()-Vector2(384,216))

const HEADINGS:=["Attack   U","Pierce   I","Charge   O","Dash   Space","Universal"]
var group:=0
var entry:=0
var pages:=[]
func _init():
	for i in 5:pages.append(range(M.START[i],M.START[i+1]))
	for category in R.TYPES.size():
		var entries:=[]
		for i in R.NAMES.size():
			if R.category(i)==category:entries.append(i)
		pages.append(entries)

func group_box(i:int)->Rect2:return Rect2(27,107+23*i+(17 if i>=5 else 0),145,21)
func entry_box(i:int)->Rect2:return Rect2(181,114+i*29,204,27)
func navigate(key:int):
	match key:
		KEY_A,KEY_LEFT,KEY_Q:group=posmod(group-1,pages.size());entry=0
		KEY_D,KEY_RIGHT,KEY_E:group=(group+1)%pages.size();entry=0
		KEY_W,KEY_UP:entry=posmod(entry-1,pages[group].size())
		KEY_S,KEY_DOWN:entry=(entry+1)%pages[group].size()

func click(point:Vector2):
	for i in pages.size():
		if group_box(i).has_point(point):
			group=i
			entry=0
			return
	for j in pages[group].size():
		if entry_box(j).has_point(point):entry=j

func draw(c:Control,p,age:float):
	var moves:=group<5
	var names:=pages[group] as Array
	var id:int=names[entry]
	var ink:=M.tint(id) if moves else R.hue(id)
	UI.label(c,Vector2(31,102),"MUTATIONS",130,12,UI.GOLD)
	UI.label(c,Vector2(31,235),"CHAMBERS",130,12,UI.GOLD)
	for i in pages.size():
		var box:=group_box(i)
		c.draw_rect(box,Color("49442c") if i==group else UI.DARK)
		UI.label(c,box.position+Vector2(6,15),KeyboardOnly.combat_text(HEADINGS[i]) if i<5 else R.TYPES[i-5],112,13,ink if i==group else UI.IVORY)
		UI.label(c,box.position+Vector2(120,15),str(pages[i].size()),20,12,UI.ASH,true)
	UI.label(c,Vector2(185,104),("Weapon mutations" if moves else "Room directory"),193,15,UI.GOLD,true,true)
	for j in names.size():
		var box:=entry_box(j)
		c.draw_rect(box,UI.DARK.lerp(ink,0.2 if j==entry else 0.035))
		if j==entry:c.draw_rect(box,ink,false,1)
		var n:int=names[j]
		if moves:icon(c,n,box.position+Vector2(16,13),2)
		else:Trades.icon(c,R.NAMES[n],n,box.position+Vector2(16,13),2)
		UI.label(c,box.position+Vector2(33,18),M.LIST[n][0] if moves else R.NAMES[n],166,14,UI.IVORY if j==entry else UI.ASH)
	UI.panel(c,Rect2(396,94,345,290),ink)
	UI.label(c,Vector2(405,125),M.LIST[id][0] if moves else R.NAMES[id],327,22,ink,true,true)
	UI.rule(c,425,138,285)
	if moves:show_move(c,p,id,Vector2(568,201),age)
	elif id in [R.SMITH,R.SHOP]:Trades.bird(c,id,Vector2(568,244),age)
	else:Trades.icon(c,R.NAMES[id],id,Vector2(568,197),8)
	UI.paragraph(c,Vector2(413,264),KeyboardOnly.combat_text(M.LIST[id][1]) if moves else R.NOTES[id],311,15,UI.IVORY,true,4)
	UI.rule(c,430,334,278)
	var hint:="One move per slot. Boons stay equipped." if moves else "Approach a gate and press E to enter."
	if id==M.RECALL and moves:hint="Replaces the charged move while equipped."
	if id in [M.UNSHEATHED,M.SWITCH] and moves:hint="Stance attacks override the U slot."
	UI.label(c,Vector2(404,360),hint,329,13,UI.ASH,true)
