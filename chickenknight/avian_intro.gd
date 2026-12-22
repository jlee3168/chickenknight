extends RefCounted

const Lightning:=preload("res://lightning_fx.gd")
const Clock:=preload("res://pose_clock.gd")
const CUT:=2.75
const OPEN:=3.12
const STEP:=4.25
const SEAL:=5.4
const END:=6.85
const CENTER:=Vector2(0,-99)
static var sky:ImageTexture

static func camera(route,cam:Camera2D,time:float) -> void:
	var focus:=smoothstep(1.83,CUT,time)
	var back:=smoothstep(5.83,END,time)
	var target:Vector2=route.court._fight_camera(route.origin)
	var shot:Vector2=(route.player.position+Vector2.UP*14).lerp(route.origin+CENTER*0.88,focus)
	var kick:=1-smoothstep(0,0.25,absf(time-CUT-0.16))
	var shake:=Vector2(sin(time*113),cos(time*89))*kick*4
	cam.position=(shot.lerp(target,back)+shake).round()
	cam.zoom=Vector2.ONE*lerpf(lerpf(2.35,1.72,focus),cam.zoom.x,back)

# The tear reveals a fixed landscape a row at a time as its edges separate.
static func landscape() -> ImageTexture:
	if sky:return sky
	var image:=Image.create(128,84,false,Image.FORMAT_RGBA8)
	for x in 128:
		var far:=54-absf(13*sin(x*0.22)+6*cos(x*0.51))-3*sin(x*3)
		var near:=65-absf(10*cos(x*0.15)+4*sin(x*0.65))-2*cos(x*3)
		for y in 84:
			var band:=floorf((y+2*sin(x*0.19)+3*cos(x*0.09+y*0.32))/5)/10
			var color:=Color("14061f").lerp(Color("ff283a"),clampf(band,0,1))
			if Vector2(x-70,y-33).length()<15:color=Color("ff9780")
			if y>far:color=Color("630e29")
			if y>near:color=Color("210d21")
			if y>73:color=Color("0a0715")
			image.set_pixel(x,y,color)
	sky=ImageTexture.create_from_image(image)
	return sky

static func rift(c,t:float,tick:int) -> void:
	var cut:=smoothstep(CUT,CUT+0.17,t)
	var fade:=1-smoothstep(5.85,6.14,t)
	if cut<=0 or fade<=0:return
	var spread:=smoothstep(OPEN,3.97,t)*(1-smoothstep(SEAL,5.86,t))
	var skew:=0.91-0.68*spread
	var from:=CENTER+Vector2(skew,-1)*84
	var to:=CENTER-Vector2(skew,-1)*84
	var tip:=from.lerp(to,cut)
	for i in 6:
		c.draw_circle(CENTER,126-i*13,Color(1,0,0.07,0.045*spread))
	if spread>0:
		var left:=PackedVector2Array([from])
		var right:=PackedVector2Array([from])
		var texture:=landscape()
		for row in 84:
			var y:=row*2-84
			var axis:=roundf(-y*skew)
			var width:=ceilf(spread*(94+sin(row*3.7+tick)*3)*sin(PI*(row+0.5)/84))
			var pt:=CENTER+Vector2(axis-width,y)
			c.draw_texture_rect_region(texture,Rect2(pt,Vector2(width*2,2)),Rect2(64+(axis-width)/2,row,width,1))
			left.append(pt)
			right.append(pt+Vector2(width*2,0))
		left.append(to)
		right.append(to)
		if spread>0.8:
			for s in [-1,1]:
				var start:=CENTER+Vector2(27*s+10,-54)
				var end:=CENTER+Vector2(53*s,22)
				Lightning.arc(c,start,end,tick+s,3,0.7*spread,s*8)
		for edge in [left,right]:
			Lightning.stroke(c,edge,Lightning.RED,5,fade)
			for i in 4:
				var k:=(tick*3+17*i)%72+1
				Lightning.arc(c,edge[k],edge[k+11],tick+i,2.5,fade,9)
		for i in 26:
			var u:=fposmod(i*0.431+t*0.93,1)
			var p:=left[(i*13)%82+1] if i%2==0 else right[(i*13)%82+1]
			p+=Vector2(signf(p.x)*32*u,-48*u*u)
			c.draw_rect(Rect2(p.round(),Vector2(2,4)),Color(1,0.42,0.26,(1-u)*spread))
	else:
		Lightning.arc(c,from,tip,tick,6,fade)
		c.draw_line(from,tip,Color(1,0.92,0.87,fade),2)
		if t<OPEN:
			for i in 8:
				var ray:=Vector2.from_angle(i*TAU/8)
				c.draw_line(tip,tip+ray*(30 if i%2==0 else 10),Color("fff4d6"),2)

static func draw(c,time:float) -> void:
	var t:=Clock.sample(time)
	var tick:=Clock.frame(time)
	rift(c,t,tick)
	if t<3.85:return
	var stride:=smoothstep(STEP,5.72,t)
	var reveal:=smoothstep(3.85,4.25,t)
	var shade:=Color("100718").lerp(Color.WHITE,smoothstep(4.55,5.67,t))
	shade.a=reveal
	var feet:=Vector2(0,roundf(-40*(1-stride)))
	c.draw_set_transform(feet,0,Vector2(1,0.27))
	c.draw_circle(Vector2.ZERO,24,Color(0.04,0.02,0.08,0.76*reveal))
	c.draw_set_transform(feet)
	var step:int=c.STRIDE[tick%c.STRIDE.size()] if stride>0 and stride<1 else 0
	var sprite=c.knight_frames[step*3+1] if stride<1 else c.knight_idle[(tick>>1)%c.knight_idle.size()]
	# Keep the trailing steel inside the tear until it clears the threshold.
	var width:=roundf(49+47*smoothstep(STEP,5.18,t))
	c.draw_texture_rect_region(sprite,Rect2(-35,-104,width*2,124),Rect2(0,0,width,62),shade)
	if t<5.72:
		var power:=smoothstep(3.9,4.25,t)*(1-smoothstep(5.2,5.72,t))
		for s in [-1,1]:
			var eye:=Vector2(8*s,-80)
			c.draw_circle(eye,9,Color(1,0,0.04,0.34*power))
			c.draw_line(eye,eye+Vector2(7*s,0),Color(1,0.1,0.12,power),3)
			Lightning.arc(c,eye,eye+Vector2(s*23,-7),tick+s,2,power)
	if t>=5.08 and stride<1:
		var tip:=Vector2(c.AvianArt.SCRAPE)*2+Vector2(-34,-104)
		for i in 5:
			var u:=fposmod(t*2+i*0.37,1)
			c.draw_rect(Rect2((tip+Vector2(17*u,-52*u*(1-u))).round(),Vector2(3,2)),Color(1,0.64,0.21,1-u))
	c.draw_set_transform(Vector2.ZERO)
