extends Node2D

# Render the terrace once, on the same two-screen-pixel grid as Veyra.
var img:Image
var scenery:Texture2D
var rng:=RandomNumberGenerator.new()
const LIGHT:=0xfff6d5
const GOLD:=0xfbbf5e
const BRONZE:=0x995043
const SHADE:=0x514467

const Court:=preload("res://courtyard.gd")
const N:=Court.HALF_SIZE
var throne:=preload("res://veyra_throne.gd").new()
var medallion:Texture2D
var marble:Texture2D
var backdrop:=Sprite2D.new()

func _ready():
	throne.position=Court.FLOOR*Vector2(-N+4,-N+4)
	throne.scale=Vector2.ONE*2
	add_child(throne)
	rng.seed=77
	img=Image.create(384,216,false,Image.FORMAT_RGB8)
	img.fill(Color("ce9cb0"))
	sky()
	for i in 5:clouds(131+i*22,0xffebcf,0xe7aec0,0xa784a3)
	scenery=ImageTexture.create_from_image(img)
	backdrop.texture=scenery
	backdrop.z_index=-5
	add_child(backdrop)
	img=Image.create(384,216,false,Image.FORMAT_RGBA8)
	terrace()
	medallion=ImageTexture.create_from_image(img.get_region(Rect2i(74,96,237,119)))
	img=Image.create(48,112,false,Image.FORMAT_RGBA8)
	column()
	marble=ImageTexture.create_from_image(img)
	img=null

func _process(_delta:float):
	var camera:=get_viewport().get_camera_2d()
	if camera:
		backdrop.position=camera.position
		var ratio:=get_viewport_rect().size/Vector2(384,216)/camera.zoom
		backdrop.scale=Vector2.ONE*maxf(ratio.x,ratio.y)

func slab(pt:Vector2,w:float,ink:Color):
	var x:=Vector2(w,0)
	var y:=Vector2(0,w/2)
	draw_colored_polygon([pt-x,pt-y,pt+x,pt+y],ink)

func _draw():
	var width:=N*96
	for drop in [72,63,45,33,25,11,0]:
		slab(Vector2(0,drop),width,Color("775674") if drop in [72,33] else Color("f4bd71") if drop in [45,11] else Color("bb8a88") if drop==63 else Color("d5b7b3"))
	var stone:=[Color("e2c6bf"),Color("e6cbc2"),Color("dec2bd"),Color("e3c7c0")]
	for x in range(-N,N):
		for y in range(-N,N):
			var pt:=Court.FLOOR*Vector2(x+0.5,y+0.5)
			var edge:=maxi(absi(2*x+1),absi(2*y+1))
			var ink:Color=stone[posmod(x*3+y+floori(x/3.0),4)]
			if edge==2*N-1:ink=Color("94778a")
			elif edge==2*N-3:ink=Color("a4434e")
			elif edge==2*N-5:ink=Color("dba45e")
			slab(pt,46,ink)
			if edge==2*N-3:slab(pt,9,Color("ffdc85"))
	for side in [-1,1]:
		for top in [-1,1]:
			var a:=Vector2(0,top*width/2)
			var b:=Vector2(side*width,0)
			for inset in [3,10,44]:
				var offset:=Vector2(-side*inset,-top*inset/2.0)
				draw_line(a+offset,b+offset,Color("ffe89c"),3)
			for j in range(2,N*2,4):
				# Center each plinth on an outer marble tile, half a step inward.
				var at:=a.lerp(b,j/(N*2.0))-Vector2(0,top*24)
				draw_texture_rect(marble,Rect2(at-Vector2(48,196),Vector2(96,224)),false)
				if top<0:
					var tip:=at+Vector2(-side*11,-120)
					var axis:=Vector2(side,-0.5)
					var hem:=Vector2(0,48)
					draw_colored_polygon([tip-axis*9,tip+axis*9,tip+axis*9+hem,tip+hem+Vector2.DOWN*10,tip-axis*9+hem],Color("922347"))
					draw_line(tip-axis*9,tip+axis*9,Color("ffd978"),3)
					draw_colored_polygon([tip+hem*0.5-axis*6,tip+hem*0.5+Vector2.UP*10,tip+hem*0.5+axis*6,tip+hem*0.5+Vector2.DOWN*10],Color("ffda7c"))
	for j in 32:
		var v:=Vector2.from_angle(j*TAU/32)
		var r:=315 if j%4==0 else 274 if j%2==0 else 250
		var s:=Vector2(1,0.5)
		draw_colored_polygon([v.rotated(-0.045)*220*s,v*r*s,v.rotated(0.045)*220*s],Color("d9a565"))
		if j%4==0:slab(v*(r+12)*s,8,Color("c58453"))
	# Keep the sun seal centered on the actor's foot pivot.
	draw_texture_rect(medallion,Rect2(-236,-118,474,238),false)

func bar(x:int,y:int,w:int,h:int,tint:int):
	var rect:=Rect2i(x,y,w,h).intersection(Rect2i(0,0,384,216))
	if rect.has_area():img.fill_rect(rect,Color.hex((tint<<8)|255))

func oval(x:int,y:int,rx:int,ry:int,tint:int):
	for k in range(-ry,ry+1):
		var r:=roundi(rx*sqrt(maxf(0,1-pow(float(k)/ry,2))))
		bar(x-r,y+k,r*2+1,1,tint)

func sky():
	var stripes:=[0x49517e,0x676297,0x8876a7,0xae87ac,0xd697a5,0xf3af96,0xffc782,0xffde97,0xffecae]
	for y in 120:
		bar(0,y,384,1,stripes[mini(8,y/10)])
	for j in 300:
		var x:=rng.randi_range(0,383)
		var y:=rng.randi_range(1,79)
		bar(x,y,rng.randi_range(2,18),1,stripes[y/10+1])
	for j in 28:
		var theta:=TAU*j/28
		for r in range(28,65):
			var x:=roundi(cos(theta)*r)
			var y:=roundi(sin(theta)*r)
			bar(192+x,45+y,1,1,0xffd586)
	oval(192,45,38,38,0xffcc79)
	oval(192,45,37,37,0xffd991)
	oval(192,45,34,34,0xffb26d)
	oval(192,45,32,32,0xffefb3)
	oval(192,45,29,29,0xffffe3)
	for j in 17:
		var x:=rng.randi_range(0,384)
		var top:=rng.randi_range(38,77)
		for h in range(105-top):
			var w:=h*2/3+rng.randi_range(0,3)
			bar(x-w,top+h,w*2+1,1,0xab8199)
			bar(x-w,top+h,w,1,0xd49a9b)
	for j in 2:
		var x:=89 if j==0 else 288
		temple(x,56,2)
	clouds(76,0xffdcab,0xf8b698,0xd38ba0)
	for h in 65:
		var w:=31+h/2+rng.randi_range(0,4)
		bar(192-w,59+h,w*2,1,0x986d89)
		bar(192-w,59+h,w-6,1,0xc0878e)
		for q in [-27,-21,17,23]:bar(192+q+signi(q)*(h/4),59+h,4,1,0x785b7a)
	temple(192,59,3)
	for j in 15:
		var w:=13+j
		bar(192-w,60+2*j,w*2,1,0xffdda6)
		bar(192-w,61+2*j,w*2,1,0xcf8879)
	clouds(97,0xfff2ce,0xffd4a8,0xde99a0)
	clouds(112,0xffebcf,0xe7aec0,0xa784a3)

func clouds(y:int,top:int,body:int,shadow:int):
	for j in 30:
		var x:=j*14-9
		var h:=rng.randi_range(6,20)
		var r:=rng.randi_range(15,34)
		oval(x,y,r,h,top)
		oval(x-2,y+3,r,h,body)
		oval(x+4,y+9,r,h,shadow)

func temple(x:int,y:int,s:int):
	var top:=y-6*s
	bar(x-9*s,top,18*s,6*s,0x88627e)
	for i in 6:
		var a:=x+(3*i-8)*s
		bar(a,top,s+1,6*s,0xf8be8a)
		bar(a,top,1,6*s,LIGHT)
		bar(a-1,top,2*s,2,GOLD)
		bar(a-1,y-2,2*s,2,GOLD)
	for j in 4:
		bar(x-10*s-j,y+j,20*s+j*2,1,LIGHT if j%2==0 else 0xb27271)
	bar(x-10*s,top-3,20*s,3,0xf5b96c)
	for j in range(4*s):
		var width:=10*s-int(2.5*j)
		bar(x-width,top-4-j,width*2,1,0xb46861)
		bar(x-width,top-4-j,4,1,LIGHT)
		bar(x+width-4,top-4-j,4,1,GOLD)
	oval(x,top-3-2*s,s,s,GOLD)
	bar(x,top-4-4*s-4,1,6,LIGHT)

func terrace():
	for i in 7:
		var r:=116-i*2
		var col:int=[SHADE,BRONZE,GOLD,LIGHT,BRONZE,0xa67c76,0xc9acac][i]
		oval(192,155,r,r/2,col)
	for j in 40:
		var v:=Vector2.from_angle(TAU*j/40)*Vector2(99,49)
		oval(192+roundi(v.x),155+roundi(v.y),2,1,0xffe3a4)
	for j in 3:oval(192,155,93-j*2,46-j,[BRONZE,GOLD,0xe6cbc2][j])
	for y in range(-43,44):
		var r:=int(88*sqrt(1-pow(y/44.0,2)))
		for x in range(-r,r):
			if posmod(x+2*y,42)==0 or posmod(x-2*y,42)==0:bar(x+192,y+155,1,1,0xd3b2af)
	for i in 16:
		var a:=TAU*i/16
		for j in (37 if i%2==0 else 23):
			var v:=Vector2.from_angle(a)*Vector2(1,0.5)*j
			var w:=maxi(1,4-j/8)
			bar(192+roundi(v.x)-w,155+roundi(v.y),2*w,1,0xd7a370)
	oval(192,155,13,7,BRONZE)
	oval(192,155,11,6,GOLD)
	oval(192,155,8,4,LIGHT)

# The two visible faces meet at the front corner, with a 2:1 diamond top.
func plinth(y:int,r:int,h:int,left:int,right:int,top:int):
	for x in range(-r,r+1):
		var depth:=(r-absi(x))/2
		bar(24+x,y-depth,1,depth*2+1,top)
		bar(24+x,y+depth+1,1,h,left if x<0 else right)

func column():
	plinth(94,22,4,0x9b7582,SHADE,0xe0c8b6)
	plinth(90,20,4,0xecd2ac,0x96748a,LIGHT)
	plinth(86,17,4,0xd8a06a,0x8c5660,0xffe6ac)
	plinth(82,15,4,0xf2dabb,0xb89797,LIGHT)
	for x in range(-11,12):
		var depth:=roundi(sqrt(121-x*x)*0.5)
		var color:int=0xf8e0bd if x<0 else 0xc7a7a0
		if x>6:color=0x948098
		if x in [-10,-6,-1,4,8,11]:color=0xbd9188 if x<0 else 0x82677d
		if x in [-9,-5,0,5]:color=LIGHT
		bar(24+x,19+depth,1,64,color)
		for y in [19,25,74,79]:
			bar(24+x,y+depth,1,4,GOLD if x<0 else 0xbf7047)
			bar(24+x,y+depth,1,1,LIGHT)
			bar(24+x,y+depth+3,1,1,BRONZE)
	plinth(16,14,5,0xefd4ac,0xa88995,LIGHT)
	plinth(12,17,4,GOLD,0xb77352,LIGHT)
	plinth(9,18,3,0xf5dfbb,0x9b8090,LIGHT)
	plinth(8,13,1,0xe7a350,0xbb794f,0xe8b36a)
	plinth(7,10,1,0xfce7af,0xc99570,LIGHT)
