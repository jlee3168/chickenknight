extends Node2D

const GUEST:=preload("res://garden_guest.png")
const JADE:=Color("304e51")
const GOLD:=Color("dda95e")
const INK:=Color("212939")
const PINK:=Color("ffb4aa")
static var armored_guest:ImageTexture

static func armor_sheet() -> ImageTexture:
	if armored_guest:return armored_guest
	var image:=GUEST.get_image()
	var armor:={
		Color("8a4329"):Color("161322"),
		Color("d98b31"):Color("422768"),
		Color("ffc950"):Color("9453dd"),
		Color("fff1a1"):Color("e1baff"),
		Color("78172c"):Color("281344"),
		Color("bf2933"):Color("6722a7"),
		Color("ff6643"):Color("bd69ff"),
	}
	# Keep the staff shaft darker than the scarf, with matching violet fittings.
	var shaft:={
		Color("78172c"):Color("100e1c"),
		Color("bf2933"):Color("221635"),
		Color("ff6643"):Color("8251bd"),
	}
	for x in image.get_width():
		for y in image.get_height():
			var local_x:=x%64
			var color:=image.get_pixel(x,y)
			if local_x>=42 and shaft.has(color):image.set_pixel(x,y,shaft[color])
			elif armor.has(color):image.set_pixel(x,y,armor[color])
	# Sink the feathered neck two pixels into the scarf in every pose.
	for frame in 8:
		var head:=Rect2i(frame*64+12,8,29,22)
		var pixels:=image.get_region(head)
		image.fill_rect(head,Color.TRANSPARENT)
		image.blend_rect(pixels,Rect2i(Vector2i.ZERO,head.size),head.position+Vector2i(0,2))
	armored_guest=ImageTexture.create_from_image(image)
	return armored_guest

var rng:=RandomNumberGenerator.new()
var idle:=Node2D.new()
var elapsed:=0.0
const Clock:=preload("res://pose_clock.gd")
const SPIN:=4.25
const SLAM:=6.25
const END:=8.0
const VIOLET:=Color("9c48ff")
const LIGHT:=Color("edd2ff")
var shot:=0.0
var broken:=false

func pose(time:float):
	shot=time
	idle.visible=time<END
	if broken!=(time>=SLAM):
		broken=time>=SLAM
		queue_redraw()
	idle.queue_redraw()

func camera(route,cam,time:float):
	var focus:=smoothstep(1.45,2.75,time)
	var back:=smoothstep(SLAM+0.45,END,time)
	var target:Vector2=route.court._fight_camera(Vector2.ZERO)
	var close:=Vector2.UP*lerpf(77,62,smoothstep(2.7,4.2,time))
	cam.position=(route.player.position+Vector2.UP*14).lerp(close,focus).lerp(target,back)
	var age:=time-SLAM
	var impact:=smoothstep(-0.04,0.21,age)
	cam.zoom=Vector2.ONE*lerpf(2.35-0.18*focus-0.48*impact,1,back)
	if age>=0 and age<0.36:
		cam.position+=Vector2(sin(age*126),cos(age*98))*7*(1-age/0.36)
	cam.position=cam.position.round()


func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(idle)
	idle.draw.connect(waiting)

func _process(dt:float):
	if not visible:return
	var prev:=floori(elapsed/0.18)
	elapsed+=dt
	if floori(elapsed/0.18)!=prev:idle.queue_redraw()

func oval(p:Vector2,x:float,y:float,col:Color):
	for j in range(-int(y),int(y)+1):
		var dx:=roundf(x*sqrt(maxf(0,1-j*j/(y*y))))
		draw_rect(Rect2(p+Vector2(-dx,j),Vector2(dx*2+1,1)),col)

func diamond(p:Vector2,r:float,col:Color):
	var a:=Vector2(r,0)
	var b:=Vector2(0,r/2)
	draw_colored_polygon([p-a,p-b,p+a,p+b],col)

func trim(p:Vector2,w:float,h:float,col:Color):
	draw_rect(Rect2(p.round(),Vector2(w,h)),col)

func _draw():
	var court=get_parent()
	var n:int=court.HALF_SIZE
	var span:=n*48
	rng.seed=483
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*2)
	# A quiet celadon terrace above mist, on the court's exact tile grid.
	trim(Vector2(-4000,-2400),8000,4800,Color("97bcbc"))
	for j in 270:
		var p:=Vector2(rng.randi_range(-2400,2400),rng.randi_range(-1300,1300))
		trim(p,rng.randi_range(28,165),rng.randi_range(2,7),Color("dbdfcc"))
	for j in [44,31,26,15,9,0]:
		diamond(Vector2(0,j),span,INK if j==44 or j==15 else GOLD if j==31 or j==9 else Color("466966"))
	var stone:=[Color("94afa2"),Color("9ab3a6"),Color("90ab9f"),Color("99afa1")]
	for x in range(-n,n):
		for y in range(-n,n):
			var at:Vector2=court.FLOOR*Vector2(x+0.5,y+0.5)/2
			var edge:=maxi(absi(x*2+1),absi(y*2+1))
			var tint:Color=stone[rng.randi_range(0,3)]
			if edge>=2*n-5:tint=JADE if edge!=2*n-3 else Color("9c4a39")
			diamond(at,23.5,tint)
			if edge==2*n-3:diamond(at,5,GOLD)
			if rng.randf()<0.26:
				trim(at+Vector2(-6,-2),9,1,Color("e6e2ae42"))
				trim(at+Vector2(1,0),4,1,Color("e6e2ae42"))
	if not broken:rock()

func rock():
	oval(Vector2(0,1),46,13,Color("385650"))
	for y in 34:
		var w:=mini(42,23+y*2)-maxi(0,y-27)
		var v:=Vector2(-w,y-31)
		trim(v,2*w,1,INK)
		trim(v+Vector2(2,0),2*w-4,1,Color("414153"))
		trim(v+Vector2(3,0),w+12-y,1,Color("586375"))
		trim(v+Vector2(6,0),maxi(1,19-y/2),1,Color("808b8a"))
		if y<10:trim(v+Vector2(3,0),2*w-6,1,Color("98a387"))
	for k in 16:
		var x:=rng.randi_range(-34,30)
		var y:=rng.randi_range(-18,-4)
		trim(Vector2(x,y),rng.randi_range(2,6),2,Color("33394b"))
	for k in 12:
		trim(Vector2(-37+6*k,-20),4+rng.randi_range(1,5),rng.randi_range(1,6),Color("648354"))
	oval(Vector2(0,-24),23,5,Color("393946"))
	for j in 46:
		var p:=Vector2(rng.randi_range(-38,37),rng.randi_range(-1,6))
		oval(p,5,2,Color("395b44"))
		trim(p+Vector2(-2,-2),5,2,Color("93b352"))
		if j%6==0:trim(p+Vector2(1,-3),3,2,PINK)

func waiting():
	var frame:=floori(elapsed/0.18)%8
	idle.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*1.7)
	if shot<2.5:
		idle.draw_texture_rect_region(armor_sheet(),Rect2(-32,-83,64,74),Rect2(frame*64,0,64,74))
		return
	var t:=Clock.sample(shot)
	var age:=shot-SLAM
	var rise:=smoothstep(2.83,4.12,t)
	var lean:=smoothstep(2.5,2.92,t)*(1-smoothstep(2.92,3.98,t))
	var brace:=smoothstep(5.65,6.08,t)
	var drive:=smoothstep(6.08,SLAM,t)
	var recoil:=drive*(1-smoothstep(SLAM+0.25,SLAM+1.04,t))
	var spin:=smoothstep(SPIN,5.75,shot)
	var shine:=smoothstep(SPIN,6.12,shot)*(1-smoothstep(SLAM,END,shot))

	# Transfer weight off the ledge before straightening the compact stance.
	var step_down:=smoothstep(2.74,3.57,t)
	var body:=Vector2(roundf(3*lean-2*brace+2*drive),roundf(10*step_down+4*lean-3*rise-2*brace+2*drive+5*recoil))
	var center:=Vector2(19,-48).lerp(Vector2(8,-40),smoothstep(3.75,4.6,t))
	center=center.lerp(Vector2(24,-57),brace).lerp(Vector2(24,-33),drive)
	var angle:=-0.23*(1-rise)+spin*TAU*3
	if broken:
		idle.draw_set_transform(Vector2.ZERO,0,Vector2(1,0.5))
		idle.draw_circle(Vector2.ZERO,50,Color("18233177"))
	if shot<END:
		burst(age,shine)
	if broken and age<1.25:shards(age,false)
	idle.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*1.7)
	figure(idle,frame,t,step_down,body)
	if shot>=SPIN and shot<5.75:
		for i in 7:
			var prev:=smoothstep(SPIN,5.75,shot-i*0.015)*TAU*3
			for side in [-1,1]:
				var end:Vector2=center+Vector2.DOWN.rotated(prev)*side*34
				idle.draw_line(center,end,Color(VIOLET,0.44-i*0.06),5)
				idle.draw_circle(end,2,Color(LIGHT,0.83-i*0.11))
	staff(idle,center,angle,shine)
	if broken and age<1.25:shards(age,true)

func figure(canvas,frame:int,t:float,step_down:float,body:Vector2,lead:=0,lift:=0.0,free_hand:=false,draw_head:=true):
	# Use the sheet's armored shins and talons. Only expose a few pixels
	# of dark plumage between the skirt and the greaves as he stands.
	for side in [-1,1]:
		var plant:=smoothstep(2.62,3.36,t) if side<0 else smoothstep(2.98,3.69,t)
		var foot:=Vector2(roundf(-side*2*plant),roundf(11*plant-2*sin(plant*PI)))
		if side==lead:foot.y-=lift
		var x:=0 if side<0 else 32
		var gap:=foot.y-body.y
		if gap>0:
			var leg:=Vector2(side*13-5,-28)+Vector2(foot.x,body.y)
			canvas.draw_rect(Rect2(leg,Vector2(10,gap+5)),INK)
			canvas.draw_rect(Rect2(leg+Vector2.RIGHT*2,Vector2(6,gap+4)),Color("2b2752"))
		piece(canvas,frame,Rect2(12 if side<0 else x,57,20,17),foot)
	# Keep the cloak and pointed belt attached to the torso during the step.
	for y in range(10,0,-1):
		if y<=roundf(11*step_down)-body.y:
			piece(canvas,frame,Rect2(7,53,39,4),body+Vector2.DOWN*y)
	piece(canvas,frame,Rect2(3,57,10,8),body)
	piece(canvas,frame,Rect2(22,57,14,4),body)
	# Separate the original hand and shaft from the animated cloak.
	for crop in [Rect2(0,0,36,19),Rect2(0,19,41,11),Rect2(0,30,45,3),Rect2(0,33,46,5),Rect2(0,38,48,19)]:
		if draw_head or crop.position.y>=30:piece(canvas,frame,crop,body)
	if free_hand:
		# Cover the resting fist with the shoulder's shadow while the hand moves.
		canvas.draw_rect(Rect2(body+Vector2(-18,-44),Vector2(7,6)),INK)
		canvas.draw_rect(Rect2(body+Vector2(-17,-44),Vector2(5,4)),Color("211931"))

func piece(canvas,frame:int,area:Rect2,offset:Vector2):
	var src:=area
	src.position.x+=frame*64
	canvas.draw_texture_rect_region(armor_sheet(),Rect2(area.position+Vector2(-32,-83)+offset,area.size),src)

func staff(canvas,center:Vector2,angle:float,shine:float,stretch:=1.0,grip:=0.0,width:=1.0,held:=true):
	canvas.draw_set_transform(center*1.7,angle,Vector2(width,stretch)*1.7)
	canvas.draw_rect(Rect2(-4,-34,8,68),Color(VIOLET,shine*0.42))
	canvas.draw_rect(Rect2(-2,-34,5,68),INK)
	canvas.draw_rect(Rect2(0,-33,2,66),Color("7040a3"))
	for end in [-1,1]:
		for j in 3:
			var y:int=end*(23+4*j)-1
			canvas.draw_rect(Rect2(-3,y,7,3),Color("422768"))
			canvas.draw_rect(Rect2(-2,y,5,2),VIOLET)
			canvas.draw_rect(Rect2(0,y,2,2),LIGHT)
	if not held:
		canvas.draw_set_transform(Vector2.ZERO)
		return
	var axis:=Vector2.DOWN.rotated(angle)
	for i in (2 if grip>0 else 1):
		var hand:=center+axis*(34*stretch-9-i*15)*grip
		canvas.draw_set_transform(hand*1.7,0,Vector2.ONE*1.7)
		canvas.draw_texture_rect_region(armor_sheet(),Rect2(-4,-3,9,7),Rect2(41,22,9,7))
	canvas.draw_set_transform(Vector2.ZERO)

func burst(age:float,shine:float):
	idle.draw_set_transform(Vector2.ZERO)
	idle.draw_rect(Rect2(-1200,-700,2400,1400),Color("26093c",0.34*shine))
	for i in 8:
		idle.draw_circle(Vector2(0,-58),110-i*10,Color(VIOLET,shine*0.075))
	if age<0:return
	var u:=minf(1,age/1.1)
	var origin:=Vector2(41,0)
	idle.draw_set_transform(origin,0,Vector2(1,0.5))
	for j in 4:
		var r:=maxf(1,12+440*(1-pow(1-u,2))-j*14)
		idle.draw_arc(Vector2.ZERO,r,0,TAU,96,Color(LIGHT if j==0 else VIOLET,1-u),5+j*2)
	idle.draw_set_transform(Vector2.ZERO)
	for j in 28:
		var f:=fmod(u+j*0.37,1.0)
		var p:=Vector2(cos(j*2.4)*68,12-f*(95+j%6*18)).round()
		idle.draw_rect(Rect2(p,Vector2(4,7+j%4)),Color(LIGHT if j%3==0 else VIOLET,shine*(1-f)))
	if age<0.14:idle.draw_rect(Rect2(-1200,-700,2400,1400),Color(LIGHT,0.84*(1-age/0.14)))

func shards(age:float,front:bool):
	for j in 38:
		var u:=minf(1,Clock.sample(age)/(0.7+j%6*0.1))
		if u>=1:continue
		var v:=Vector2.from_angle(j*2.4)*Vector2(1,0.5)
		if (v.y>0.22)!=front:continue
		var p:=Vector2(0,-20*(1-u))+v*(32+u*(80+j%7*26))
		p.y-=4*u*(1-u)*(32+j%5*22)
		idle.draw_set_transform(p.round(),j+u*8,Vector2.ONE*(1-u*u))
		var w:=5+j%6*2
		idle.draw_colored_polygon([Vector2(-w,-3),Vector2(2,-w),Vector2(w,1),Vector2(3,w),Vector2(-w,4)],Color("414153"))
		idle.draw_colored_polygon([Vector2(-w,-3),Vector2(2,-w),Vector2(w,1),Vector2(-2,1)],Color("9a87bb") if j%4 else Color("88a050"))
	idle.draw_set_transform(Vector2.ZERO)
