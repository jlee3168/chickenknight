extends RefCounted

const Items:=preload("res://blessings.gd")
const Clock:=preload("res://pose_clock.gd")
const Ink:=Color("100b1b")
const Gold:=Color("f1af3d")
const Ivory:=Color("fff1ae")
const Plum:=Color("57132e")
const Red:=Color("dc354d")
const Jade:=Color("35d1ae")
const PALETTE:={"x":"100b1b","n":"1c2037","b":"314269","s":"607ba1","t":"37b5b4","w":"fff5da","l":"a7bccb","p":"460f2a","r":"8e1839","h":"d23a4a","g":"be662d","y":"ffbf46","a":"fff2a5"}
const HEAD:=[
".............xxxxxx....xx",
"..........xxxbssbbbxxxxbx",
"........xxbsbbnnnnbbbbnx.",
".......xbbnnnnnnnnnnnnbxx",
"......xbnnnnnbnnnnnnnnnbx",
"......xnnxyyyxnnnnnnbbbx.",
".....xxxyaaggyxnnnnnnntxx",
"....xssxyxwxxgxnnnnbttbx.",
"..xxsbbxyxxxxyxnnbbsbbx..",
"xxbbnnnngyyyggxllwwllxx..",
".xxxxxxnxnggnxlwwwllx....",
".......xxwwwwwwwwlxx.....",
"........xllwwwlllxx......",
".........xxllwlxx........",
"...........xxxx.........."]
const CROWN:=[
"x.....x.....x",
"ay...yay...ya",
"gyx.yyry.xyyg",
".gyyyrryyygg.",
".ggyyaayyyyg.",
".yaagrrgaayy.",
".ggggggggggg."]
const COAT:=[
".........xxxxxxxxxx........",
".....xxxxllwwwwwllxxxx.....",
"...xxhyylwwwllwwwlyyhrxx...",
"..xhrppgyylwwwwlyygpprrhx..",
".xhrppppgyylwwlyygpppprrhx.",
"xyrppprrpgyyllyygprrppprgyx",
"xgppprrpppgyayygppprrpppggx",
"xprrrrppppxgtagxpppprrrrppx",
".xggrppppyxxxxxxypprrrgggx.",
"..xyypppyxnnynnnxyppryygx..",
"...xgprryxnnynnnxyrrpgxx...",
"....xprryxnnannnxyrrpx.....",
"....xprryxnnynnnxyrrpx.....",
"....xprryxggggggxyrrpx.....",
"...xxrrrygggyaygggyrrxx....",
"...xrrrygxgggggggxgyrrx....",
"...xrrryxnnbbbnnnnxyrrx....",
"..xprrygxnbbnnnbbnxgyrrx...",
"..xprryxnbnnnxnnnbbxyrrrx..",
".xpprygxnnnnxxxnnnnxgyrrpx.",
".xprryxxxxxx...xxxxxxyrrpx.",
"xpppygx.............xgyrrpx",
"xpryyx...............xyyrpx",
"xyggx.................xggyx",
"xxxx...................xxxx"]
const HAND:=[
"...xxxx..",
"..xwwwwx.",
".xwlwlwwx",
"xwwwwwwwx",
"xlwwwwllx",
".xlllllx.",
"..xygyx..",
"..xxxxx.."]
static var head:ImageTexture
static var crown:ImageTexture
static var glove:ImageTexture
static var coats:Array[ImageTexture]=[]

static func texture(rows:Array,torn:=false) -> ImageTexture:
	var img:=Image.create(9 if rows==HAND else 13 if rows==CROWN else 30,rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var k:String=rows[y][x]
			if not PALETTE.has(k):continue
			if torn:
				if y>=16+(x*7)%6 or (y>4 and (x+y*3)%17<2 and x!=12):continue
				if k in ["y","g","r","p","h"]:k="b" if k in ["y","h"] else "n"
			img.set_pixel(x,y,Color(PALETTE[k]))
	return ImageTexture.create_from_image(img)

static func prepare() -> void:
	if head:return
	head=texture(HEAD)
	crown=texture(CROWN)
	glove=texture(HAND)
	coats=[texture(COAT),texture(COAT,true)]

static func coin(c,at:Vector2,spin:float=0.0,r:=7.0) -> void:
	var k:=maxf(0.19,absf(cos(spin)))
	for i in 3:
		var extent:=Vector2(maxf(1,roundf((r-i)*k)),r-i)
		c.draw_rect(Rect2(at-extent+Vector2(0,2),extent*2-Vector2(0,4)),[Ink,Gold,Ivory][i])
		c.draw_rect(Rect2(at-extent+Vector2(2,0),Vector2(maxf(1,extent.x*2-4),2*extent.y)),[Ink,Gold,Ivory][i])
	if k>0.6:c.draw_line(at+Vector2.UP*r*0.5,at+Vector2.DOWN*r*0.5,Color("bf6726"),2)

static func die(c,at:Vector2,value:int) -> void:
	c.draw_rect(Rect2(at-Vector2(12,11),Vector2(24,25)),Ink)
	c.draw_rect(Rect2(at-Vector2(10,10),Vector2(20,20)),Color("ffedbf"))
	for j in 7:
		if (j==6 and value%2==1) or (j<2 and value>=2) or (j in [2,3] and value>=4) or (j in [4,5] and value==6):
			var pt:Vector2=[Vector2(-5,-5),Vector2(5,5),Vector2(5,-5),Vector2(-5,5),Vector2(5,0),Vector2(-5,0),Vector2.ZERO][j]
			c.draw_rect(Rect2(at+pt-Vector2(2,2),Vector2(4,4)),Plum)

static func symbol(c,at:Vector2,id:int) -> void:
	if id==0:coin(c,at,0,9)
	elif id==1:
		for s in [-1,1]:
			c.draw_line(at+Vector2(8*s,-8),at+Vector2(-8*s,8),Red,5)
			c.draw_line(at+Vector2(8*s,-8),at+Vector2(-8*s,8),Ivory,2)
	else:
		c.draw_circle(at,8,Jade,false,3)
		c.draw_circle(at,2,Ivory)

static func table(c,t:float) -> void:
	var down:=smoothstep(4.38,5.08,t)
	if down>=1:return
	c.draw_set_transform(Vector2(0,4+down*10),0,Vector2(1-down*0.25,1-down))
	for s in [-1,1]:
		c.draw_rect(Rect2(64*s-5,-17,10,33),Plum)
		c.draw_rect(Rect2(64*s-6,11,12,4),Gold)
	for i in 4:
		var extent:=Vector2(94-i*4,21-i*2)
		var offset:=Vector2(0,-16-mini(i,2)*4)
		c.draw_set_transform(Vector2(0,4+down*10)+offset*Vector2(1,1-down),0,Vector2(1-down*0.25,1-down)*Vector2(1,extent.y/extent.x))
		c.draw_circle(Vector2.ZERO,extent.x,[Ink,Gold,Color("12504b"),Color("207567")][i])
	c.draw_set_transform(Vector2.ZERO)

# All props and the body share the same 12 Hz clock. Gauntlets float independently.
static func jackpot_aura(c,t:float) -> void:
	var center:=Vector2(0,-44)
	var pulse:=absf(cos(t*TAU))
	for i in 5:
		c.draw_circle(center,88-10*i+5*pulse,Color(1,0.62+0.07*i,0.08,0.06+0.025*i))
	for i in 16:
		var ray:=Vector2.from_angle(i*TAU/16+t*0.7)
		var edge:=ray.orthogonal()*7
		var tip:=center+ray*(77+13*pulse+9*sin(t*11+i))
		c.draw_colored_polygon([center+ray*39-edge,tip.round(),center+ray*39+edge],Color(1,0.84,0.24,0.33))
	for i in 22:
		var u:=fposmod(t*0.84+i*0.381,1.0)
		var pos:=Vector2((i*47)%142-71+6*sin(i+t*5),7-136*u).round()
		var r:=roundf(3*sin(u*PI))
		var light:=Color(Ivory,sin(u*PI))
		c.draw_rect(Rect2(pos-Vector2(r,1),Vector2(2*r+2,2)),light)
		c.draw_rect(Rect2(pos-Vector2(1,r),Vector2(2,2*r+2)),light)

static func actor(c,m,t:float,intro:=false) -> void:
	prepare()
	var tick:=Clock.frame(t)
	t=Clock.sample(t)
	if not intro and m.state==m.HOT and m.time<m.shield_until:
		jackpot_aura(c,Clock.sample(m.aura_clock))
	var dying:bool=m.state==m.DEATH
	var bust:bool=m.state==m.BUST
	var crawl:=smoothstep(0.3,1.94,t) if dying else 0.0
	var fall:=smoothstep(1.96,2.34,t) if dying else 0.0
	var kneel:=smoothstep(0,0.38,t) if dying else 0.0
	var stripped:bool=m.broke and (not bust or t>=0.62)
	var facing:float=m.side
	var sweep:=smoothstep(3.55,4.31,t) if intro else 0.0
	var sitting:=1-smoothstep(4.34,5.06,t) if intro else 0.0
	var cast:float=m.pose() if not intro else 0.0
	var beat:=roundf(sin(t*4.2)*(2 if stripped else 1.0))
	var gait:=roundf(sin(tick*1.05)*3)*(1-fall) if m.walking or dying else 0.0
	var offset:=Vector2(-32*crawl,10*sitting+17*kneel+beat-absf(gait)+6*cast-12*crawl-14*fall)
	var tilt:=(-0.12*kneel-0.72*crawl-0.72*fall)+0.1*cast
	var body:=Transform2D(tilt,offset).scaled(Vector2(facing,1))
	c.draw_set_transform(Vector2.ZERO,0,Vector2(1,0.32))
	c.draw_circle(Vector2(-51*crawl*facing,0),32+27*crawl,Color("07051099"))
	c.draw_set_transform_matrix(body)
	for i in 3:
		var root:=Vector2(9,-43+i*4)
		var tip:=Vector2(48+i*6,-4-9*i+beat*2-17*kneel).lerp(Vector2(4+i*6,32+i*6),fall)
		c.draw_line(root,tip,Ink,10)
		c.draw_line(root,tip,Color("254363") if i!=1 else Color("106866"),6)
		c.draw_line(tip-(tip-root)*0.24,tip,Color("d6e2dd"),4)
	for s in [-1,1]:
		var foot:=Vector2(11*s,-4-maxf(0,gait*s)-16*kneel)
		c.draw_line(Vector2(8*s,-29),foot,Ink,8)
		c.draw_line(foot,foot+Vector2(-10,2),Ink,6)
		c.draw_line(foot,foot+Vector2(-10,2),Gold,2)
	c.draw_texture_rect(coats[int(stripped)],Rect2(-27,-66,60,50),false)
	for i in 8:
		var u:=i/7.0
		c.draw_rect(Rect2(Vector2(-4+22*u,-52+9*sin(u*PI)+9*u),Vector2(2,2)),Gold)
	var puzzled:bool=not intro and m.coin.puzzled(m)
	var dazed:bool=not intro and (m.coin.stunned(m) or (m.state==m.HOT and m.time>=m.shield_until))
	var neck:=Vector2(-9-6*cast,-69+beat+7*sitting)
	var tilt_head:=0.0
	if puzzled:
		neck+=Vector2(-6,5)
		tilt_head=-0.52 if m.time<1.37 else 0.32
	if dazed:
		neck+=Vector2(-6,11)
		tilt_head=-0.58
	var face:=body*Transform2D(tilt_head+0.1*beat+0.2*sitting-0.17*cast,neck)
	c.draw_set_transform_matrix(face)
	c.draw_texture_rect(head,Rect2(-29,-16,60,30),false)
	c.draw_circle(Vector2(-5,0),7,Gold,false,2)
	c.draw_line(Vector2(-9,-3),Vector2(-5,-5),Ivory,2)
	if stripped:c.draw_circle(Vector2(-5,0),3,Red)
	if puzzled:
		c.draw_circle(Vector2(-5,0),6,Ivory)
		c.draw_circle(Vector2(-7,2),2,Ink)
		c.draw_line(Vector2(-12,-9),Vector2(-3,-11),Gold,2)
	if m.coin.red_eye(m):
		c.draw_circle(Vector2(-5,0),13,Color(1,0,0,0.42))
		c.draw_line(Vector2(-22,0),Vector2(10,0),Color.RED,3)
		c.draw_circle(Vector2(-5,0),4,Ivory)
	if not stripped or bust:
		var toss:=smoothstep(0.5,1.58,t) if bust else 0.0
		c.draw_set_transform_matrix(face*Transform2D(-0.19+6*toss,Vector2(4+60*toss,-18-144*toss*(1-toss)+75*toss)))
		c.draw_texture_rect(crown,Rect2(-13,-12,26,14),false,Color(1,1,1,1-smoothstep(0.85,1,toss)))
	c.draw_set_transform(Vector2.ZERO)
	if intro:
		table(c,t)
		for i in 12:
			var at:=Vector2(-62+(i%6)*25,-27+floori(i/6.0)*12)
			if i in [7,10] and sweep<1:
				var loot:=at.lerp(Vector2(0,-48),sweep)
				c.draw_circle(loot,11,Color("ffb12445"))
				c.draw_texture_rect(Items.icon(Items.EGG if i==7 else Items.MAGNET),Rect2(loot-Vector2(8,8),Vector2(16,16)),false)
				continue
			for j in 1+(i*7)%5:
				if sweep<1:
					var pt:Vector2=(at+Vector2.UP*j*3).lerp(Vector2(0,-48),sweep).round()
					c.draw_rect(Rect2(pt-Vector2(7,2),Vector2(14,5)),Ink)
					c.draw_rect(Rect2(pt-Vector2(6,2),Vector2(12,4)),Gold)
					c.draw_rect(Rect2(pt-Vector2(4,3),Vector2(8,2)),Ivory)
					c.draw_rect(Rect2(pt-Vector2(4,0),Vector2(2,2)),Color("b55426"))
	for s in [-1,1]:
		var hand:=Vector2(36*s,-42+beat*s).lerp(Vector2(44*s,-70),cast)
		if puzzled:hand=Vector2(48*s,-64+beat)
		if dazed:hand=Vector2(35*s,-18)
		if m.state==m.PANIC:
			var reach:=maxf(0,s*sin(tick*1.58))
			hand+=Vector2(-28*reach,-22*reach)
		if m.state==m.BUST:hand.x+=s*roundf(8*sin(tick*1.79))
		if intro:
			hand=Vector2(s*42,-28-absf(sin(t*5+s))*11).lerp(Vector2(s*6,-49),sweep)
			if t>=4.34:hand=hand.lerp(Vector2(s*32,-42-34*sin(PI*smoothstep(4.62,5.23,t))),1-sitting)
		if dying:
			hand=Vector2(24*s-14,-27).lerp(Vector2(-62 if s<0 else -24,-7),crawl)
			hand.x+=gait*2
		c.draw_set_transform_matrix(Transform2D(0,Vector2(-32*crawl,0)).scaled(Vector2(facing,1)) if dying else body)
		c.draw_texture_rect(glove,Rect2(hand-Vector2(9,8),Vector2(18,16)),false)
		if s<0 and (m.state==m.REST or m.state==m.PANIC) and (not intro or t<3.54 or t>4.9):
			var flip:=smoothstep(4.98,6.02,t) if intro else 0.0
			coin(c,hand+Vector2(0,-10-206*flip*(1-flip)),t*7,7)
	c.draw_set_transform(Vector2.ZERO)
	if bust:
		for i in 22:
			var u:=clampf((t-0.53-i%3*0.04)/1.07,0,1)
			if u<=0 or u>=1:continue
			var s:=i%2*2-1
			var spread:=46+((i*43)%120)
			var height:=38+((i*19)%91)
			var at:=Vector2(s*(15+spread*u),-43+u*(25+24*sin(i*2.8))-height*4*u*(1-u))
			var fade:=1-smoothstep(0.72,1,u)
			c.draw_set_transform(at.round(),s*u*(4+i%9),Vector2.ONE*maxf(0.02,fade))
			if i%3==0:coin(c,Vector2.ZERO,u*11,5)
			else:
				c.draw_colored_polygon(PackedVector2Array([Vector2(-4,-8),Vector2(4,-6),Vector2(3,5),Vector2(0,2),Vector2(-3,9)]),Plum if i%2==0 else Red)
				c.draw_line(Vector2(-4,-8),Vector2(-3,7),Gold,1)
		c.draw_set_transform(Vector2.ZERO)
	if dying:
		var spin:=minf(t,1.91)
		var roll:=smoothstep(0,0.69,t)
		var point:=Vector2(0,-44).lerp(m.prize,roll)+Vector2.UP*absf(sin(roll*TAU))*22*(1-roll)
		coin(c,point,spin*12-1.91*12,9)
		if t>1.9 and t<2.4:
			var glint:=sin(PI*(t-1.9)*2)*9
			point+=Vector2(4,-6)
			c.draw_line(point-Vector2.RIGHT*glint,point+Vector2.RIGHT*glint,Color.WHITE,2)
			c.draw_line(point-Vector2.UP*glint,point+Vector2.UP*glint,Color.WHITE,2)

static func room(c,center:Vector2) -> void:
	c.draw_set_transform(center,0,Vector2(1,0.5))
	c.draw_circle(Vector2.ZERO,180,Ink)
	c.draw_circle(Vector2.ZERO,121,Color("183739"))
	for r in [110,114,177]:c.draw_circle(Vector2.ZERO,r,Color("845530"),false,2)
	for i in 32:
		var a:=TAU*i/32
		c.draw_arc(Vector2.ZERO,148,a,a+TAU/32,6,Plum if i%2 else Ink,44)
		c.draw_line(Vector2.from_angle(a)*126,Vector2.from_angle(a)*170,Color("aa7942"),2)
		c.draw_circle(Vector2.from_angle(a+PI/32)*147,4,Gold if i%4==0 else Color("8d5c40"))
	for r in [124,130,169,175]:
		c.draw_circle(Vector2.ZERO,r,Color("bf8a4a"),false,2)
	for i in 8:
		var v:=Vector2.from_angle(i*PI/4)
		c.draw_line(v*24,v*112,Color("684144"),4)
	for i in 8:
		var v:=Vector2.from_angle((i+0.5)*PI/4)
		c.draw_set_transform(center+v*85*Vector2(1,0.5),v.angle()+PI/2,Vector2(0.92,0.7))
		symbol(c,Vector2.ZERO,i%3)
	c.draw_set_transform(center,0,Vector2(1,0.5))
	c.draw_circle(Vector2.ZERO,25,Plum)
	c.draw_circle(Vector2.ZERO,19,Gold,false,3)
	c.draw_set_transform(Vector2.ZERO)
