extends RefCounted
const GOLD:=Color("ecac40")
const PALE:=Color("fff1b8")
const BLACK:=Color("160f24")
const WHITE:=Color("fffbeb")
var image:=Image.create(32,32,false,Image.FORMAT_RGBA8)

func poly(path:Array,c:Color) -> void:
	var pts:=PackedVector2Array()
	var bounds:=Rect2(Vector2(path[0],path[1]),Vector2.ZERO)
	for j in range(0,path.size(),2):
		var pt:=Vector2(path[j],path[j+1])
		pts.append(pt)
		bounds=bounds.expand(pt)
	for y in range(maxi(0,bounds.position.y),mini(32,bounds.end.y+1)):
		for x in range(maxi(0,bounds.position.x),mini(32,bounds.end.x+1)):
			if Geometry2D.is_point_in_polygon(Vector2(x,y),pts):image.set_pixel(x,y,c)

func line(path:Array,c:Color,w:=1) -> void:
	for j in range(2,path.size(),2):
		var a:=Vector2(path[j-2],path[j-1])
		var b:=Vector2(path[j],path[j+1])
		var n:=maxi(1,ceili(a.distance_to(b)))
		for step in n+1:
			var pt:=Vector2i(a.lerp(b,float(step)/n).round())
			var box:=Rect2i(pt-Vector2i.ONE*(w/2),Vector2i.ONE*w).intersection(Rect2i(0,0,32,32))
			if box.has_area():image.fill_rect(box,c)

func disc(x:int,y:int,r:int,col:Color) -> void:
	for a in range(-r,r+1):
		for b in range(-r,r+1):
			if a*a+b*b<=r*r and x+a>=0 and x+a<32 and y+b>=0 and y+b<32:image.set_pixel(x+a,y+b,col)

# Inked miniatures. Element colors use a four-value ramp to keep the
# silhouettes legible at the 24-pixel size in the guide.
const ENAMEL:=[["731437","f33644","ff9659"],["9b4a20","ffb325","ffed82"],
	["432876","9353e4","cfa7ff"],["185635","67ce35","cafa70"],
	["2052b5","38affb","91f7ff"],["a61b2c","ff641b","ffca31"],
	["137e92","50dfcd","c2fff4"],["740d38","e40d48","ff7699"],["704344","bc7952","f9cf92"]]
var shade:Color
var main:Color
var light:Color
func palette(i:int) -> void:
	shade=Color(ENAMEL[i][0])
	main=Color(ENAMEL[i][1])
	light=Color(ENAMEL[i][2])

func star(x:int,y:int,r:=3,c:=WHITE) -> void:
	line([x-r+1,y,x+r-1,y],c)
	line([x,y-r,x,y+r],c)
	if r>=4:disc(x,y,1,c)
	disc(x,y,0,WHITE)

func arc(x:int,y:int,rx:int,ry:int,c:Color,w:=1,start:=0.0,length:=TAU) -> void:
	var path:=[]
	for n in 49:
		var a:=start+length*n/48
		path.append_array([x+rx*cos(a),y+ry*sin(a)])
	line(path,c,w)

func burst(x:int,y:int,r:int,n:=8) -> void:
	for j in n:
		var v:=Vector2.from_angle(TAU*j/n)
		var tip:Vector2=Vector2(x,y)+v*(r if j%2==0 else r*0.74)
		var base:=Vector2(x,y)+v*r*0.24
		var offset:=v.orthogonal()*r*0.24
		poly([base.x-offset.x,base.y-offset.y,tip.x,tip.y,base.x+offset.x,base.y+offset.y],main if j%2==0 else light)
	disc(x,y,r/3,light)
	star(x,y,r/2)

func ring(x:int,y:int,r:int) -> void:
	arc(x,y,r,r,shade,4)
	arc(x,y,r,r,main,2)
	arc(x,y,r,r,light,2,PI,2.2)
	star(x-r+1,y-4,3)

func bolt(x:int,y:int,s:int) -> void:
	var tip:=x+s
	var mid:=y+s
	poly([tip,y,x,mid+1,x+s/2,mid,x+1,y+2*s,tip+2,mid-3,x+s/2+2,mid-3,tip+4,y],main)
	line([tip,y,x,mid+1,x+s/2+2,mid-1,x+1,y+2*s],light,2)
	line([tip,y,x+1,mid,x+s/2+2,mid-1,x+2,y+2*s-2],WHITE)

func slash(x:int,y:int,s:int,c:Color) -> void:
	poly([x,y,x+s/3,y-s*2/3,x+s,y-s,x+s/2,y-s/2],c)
	line([x,y,x+s/3,y-s*2/3,x+s,y-s],c.lightened(0.65))

func sword(x:=9,y:=22,s:=19) -> void:
	var u:=x+s
	var v:=y-s
	line([x-5,y+5,x,y],shade,4)
	line([x-5,y+5,x,y],GOLD,2)
	poly([x-2,y-3,u-6,v+1,u,v,u-1,v+6,x+3,y+2],main)
	poly([x-2,y-3,u-6,v+1,u,v,x,y],light)
	line([x-2,y-3,u-6,v+1,u,v,x,y],WHITE)
	line([x-5,y-6,x+6,y+5],BLACK,4)
	line([x-5,y-6,x-3,y-2,x+3,y+4,x+6,y+5],GOLD,2)
	star(x,y,3)
	disc(x-5,y+5,2,main)
	disc(x-6,y+4,1,light)

func lance() -> void:
	line([3,26,23,10],shade,4)
	line([3,25,23,9],light,2)
	line([3,24,23,8],WHITE)
	poly([12,11,30,3,21,20,19,13],main)
	poly([12,11,30,3,19,13],light)
	line([12,11,30,3,19,13],WHITE)
	line([13,13,18,18],GOLD,2)

func shield() -> void:
	poly([4,8,16,3,28,8,26,20,16,29,6,20],shade)
	line([4,8,16,3,28,8,26,20,16,29,6,20,4,8],light,2)
	poly([7,10,16,6,25,10,23,19,16,25,9,19],main)
	poly([16,6,25,10,23,19,16,25],shade)
	line([5,8,16,3,26,7],WHITE)
	line([8,10,15,7],light)

func wing(x:int,y:int,s:int) -> void:
	for k in 3:
		var u:=x+s*(13-k*2)
		var v:=y-10+k*6
		poly([x,y+k*3,u,v,u-s*3,v+5,x+s*3,y+k*3+4,x,y+k*3+3],main)
		line([x,y+k*3,u,v,u-s*4,v+4],light if k else WHITE)

func boot(feathered:=false) -> void:
	poly([12,6,24,4,20,16,24,20,28,21,29,25,22,27,13,24,8,24,9,19,14,15],shade)
	poly([14,6,23,5,18,16,26,22,16,21,12,18],main)
	line([9,23,14,23,21,26,28,25],light,2)
	line([13,6,23,4,21,8,13,10],light,2)
	line([15,12,20,11],WHITE)
	if feathered:wing(14,14,-1)

func drop(x:int,y:int,r:int) -> void:
	disc(x,y,r,main)
	poly([x-r,y,x,y-r*2-1,x+r,y],main)
	arc(x,y,r,r,light,1,0.25,2.45)
	line([x-r+1,y,x-1,y-r],light)
	if r>3:star(x-2,y-1,2)
	else:disc(x-1,y,0,WHITE)

func flame(x:int,y:int,r:int) -> void:
	disc(x,y,r,main)
	poly([x-r,y,x-r-1,y-r-3,x-r/2,y-r,x+1,y-r*2-3,x+r/2,y-r/2,x+r,y-r-2,x+r,y],main)
	poly([x-r/2,y+2,x-r/2,y-r/2,x-1,y-r/3,x+2,y-r-2,x+r/2,y+1],light)
	disc(x,y+1,r/2,light)
	poly([x-2,y+3,x+1,y-r/2,x+2,y+3],WHITE)

func moon(x:int,y:int,r:int) -> void:
	disc(x,y,r,main)
	arc(x,y,r,r,light,1,1.3,3.5)
	disc(x+3,y-3,r-2,BLACK)
	arc(x+3,y-3,r-2,r-2,WHITE,1,0.45,2.4)

func shard(x:int,y:int,dx:int,h:int,w:=4) -> void:
	poly([x-w,y-2,x+dx,y-h,x+w,y-2,x,y+1],main)
	poly([x-w,y-2,x+dx,y-h,x,y-4],light)
	line([x-w,y-2,x+dx,y-h,x,y-4,x+w,y-2],WHITE)

func snow(x:int,y:int,r:int) -> void:
	for j in 6:
		var v:=Vector2.from_angle(j*PI/3+PI/2)
		var tip:=Vector2(x,y)+v*r
		var joint:=Vector2(x,y)+v*r*0.53
		line([x,y,tip.x,tip.y],main,3)
		for side in [-1,1]:
			var branch:Vector2=joint+v*r*0.24+v.orthogonal()*side*r*0.24
			line([branch.x,branch.y,joint.x,joint.y],light,2)
		line([x,y,tip.x,tip.y],WHITE)
	disc(x,y,4,shade)
	star(x,y,4)

func skull(x:int,y:int) -> void:
	disc(x,y,8,main)
	disc(x-1,y-1,7,light)
	line([x-4,y+6,x+3,y+6],main,5)
	for a in [-3,3]:disc(x+a,y+1,2,BLACK)
	line([x-1,y+4,x+1,y+4],shade)
	for a in [-2,1]:line([x+a,y+7,x+a,y+9],BLACK)
	line([x-6,y-3,x-4,y-6,x,y-7],WHITE,2)

func ghost(x:int,y:int,r:int) -> void:
	disc(x,y,r,main)
	poly([x-r,y,x+r,y,x+r+2,y+r+5,x+2,y+r+1,x-1,y+r+5,x-3,y+r+1,x-r-3,y+r+4],main)
	disc(x,y+1,r-1,shade)
	line([x-r+1,y-2,x-2,y-r,x+2,y-r,x+r,y-1],light)
	line([x-r+2,y,x-1,y+1],WHITE)
	line([x+1,y+1,x+r-1,y],WHITE)

func waves(x:int,y:int) -> void:
	for j in 3:
		var r:=13-4*j
		arc(x,y-j*4,r,r/3,main,2)
		arc(x,y-j*4,r,r/3,light,1,0.15,2.9)

func heart(x:int,y:int) -> void:
	for a in [-5,5]:disc(x+a,y,6,main)
	poly([x-11,y+1,x+11,y+1,x,y+13],main)
	line([x-10,y+2,x,y+12,x+9,y+3],shade,2)
	line([x-9,y,x-6,y-3,x-4,y-3],light,2)
	star(x-7,y-2,2)

func stone(x:int,y:int,r:int) -> void:
	poly([x-r,y,x-r/2,y-r,x+r/2,y-r,x+r,y,x+r/2,y+r,x-r/2,y+r],main)
	poly([x-r,y,x-r/2,y-r,x+r/2,y-r,x,y-1],light)
	poly([x,y-1,x+r,y,x+r/2,y+r,x-r/2,y+r],shade)
	line([x-r,y,x-r/2,y-r,x+r/2,y-r],WHITE)

func storm(k:int) -> void:
	match k:
		0:
			bolt(3,4,7)
			bolt(19,15,6)
			sword()
		1:
			for j in 3:line([3+j*3,17-j*3,17,8],main)
			bolt(12,3,12)
			line([2,28,18,14,13,14,25,6],WHITE,2)
			star(25,6,5)
		2:
			for x in [3,21]:bolt(x,6,5)
			bolt(9,2,13)
			arc(15,26,12,2,main)
		3:
			bolt(4,5,10)
			bolt(15,11,8)
			line([2,23,11,23,6,27,14,27],light)
		4:
			line([6,8,16,5,13,12,24,11,26,20,18,17,14,26,5,22,11,17,6,8],light,2)
			for p in [Vector2i(6,8),Vector2i(24,11),Vector2i(14,26)]:
				disc(p.x,p.y,5,main)
				star(p.x,p.y,4)
		5:
			burst(16,17,15,12)
			disc(16,16,7,shade)
			bolt(11,6,10)
		6:
			wing(15,13,-1)
			wing(17,13,1)
			poly([9,7,13,12,16,6,20,12,24,7,21,17,10,17],GOLD)
			line([17,3,9,16,15,16,10,28],BLACK,5)
			bolt(10,3,13)

func sun(k:int) -> void:
	match k:
		0:
			arc(17,16,11,11,light,2,0.3,2.2)
			line([5,5,15,15,24,6],light,3)
			poly([12,18,26,16,29,18,24,23],main)
			line([19,6,25,5,25,11],WHITE,2)
			line([3,10,12,19,19,23,27,24],WHITE,2)
			star(15,15,5)
		1:
			wing(15,15,-1)
			lance()
			star(23,21,4)
		2:
			line([5,27,25,6],shade,5)
			line([5,27,25,6],GOLD,3)
			poly([3,5,14,8,21,5,25,10,23,17,28,27,15,23,7,15],main)
			poly([3,5,15,15,28,27,15,23,7,15],light)
			line([3,5,7,15,15,23,28,27],WHITE)
			star(19,11,4)
		3:
			arc(16,16,13,7,light,2)
			arc(16,16,9,12,main,2,2.7,2.8)
			star(16,16,7)
			star(6,12)
			star(26,20)
		4:
			waves(16,23)
			burst(16,12,11)
		5:
			shield()
			star(16,15,8)
		6:
			arc(16,6,7,2,light,2)
			wing(15,18,-1)
			wing(17,18,1)
			poly([9,11,16,9,23,11,22,21,16,28,10,21],shade)
			line([9,11,16,9,23,11,22,21,16,28,10,21,9,11],light)
			star(16,17,5)

func shadow(k:int) -> void:
	match k:
		0:
			slash(3,20,17,shade)
			slash(12,29,17,main)
			sword()
		1:
			ghost(10,10,6)
			lance()
			line([9,28,20,20],light)
		2:
			moon(15,15,12)
			for j in 3:slash(10+j*4,21+j*3,11,light)
		3:
			for j in 3:line([2,11+j*5,12,11+j*5],shade if j else main,2)
			ghost(19,13,8)
		4:
			ghost(21,17,7)
			line([5,4,19,23],BLACK,5)
			line([5,4,12,13],GOLD,3)
			poly([6,13,14,7,12,13,20,24,9,15],light)
			star(18,21)
		5:
			poly([3,5,28,5,27,14,4,23],main)
			line([4,22,27,13],WHITE,2)
			line([4,6,27,6],light,2)
			line([7,18,24,12],light)
			disc(15,11,3,shade)
			drop(21,25,3)
		6:
			for x in [8,24]:ghost(x,10,5)
			disc(16,18,9,BLACK)
			ghost(16,17,7)
			star(16,9)

func rot(k:int) -> void:
	match k:
		0:
			sword()
			drop(23,22,4)
			drop(10,9,3)
		1:
			# A hollow stinger and a trail of bubbles.
			for j in 3:
				disc(4+j*6,19-j*5,2+j,main)
				star(4+j*6,18-j*5,2)
			poly([3,28,17,11,29,4,23,16,13,22,11,19],shade)
			poly([5,26,17,11,29,4,18,17,12,17],light)
			line([6,24,17,11,29,4],WHITE)
			line([10,23,17,24,24,19],main,2)
		2:
			for p in [Vector2i(8,14),Vector2i(23,14),Vector2i(16,10)]:
				disc(p.x,p.y,6,main)
				arc(p.x,p.y,6,6,light,2,3.3,2.3)
			for x in [7,16,24]:drop(x,26 if x==16 else 23,2)
			line([13,16,14,17,18,17,19,16],shade,2)
		3:
			for j in 3:
				disc(5+j*4,9+j*6,j+2,main)
				disc(5+j*4,8+j*6,1,light)
			boot()
			disc(6,22,4,main)
			arc(6,22,4,4,light,1,2.1,3.4)
		4:
			for p in [Vector2i(5,7),Vector2i(25,5),Vector2i(26,25),Vector2i(6,26)]:
				line([16,16,p.x,p.y],main,2)
				disc(p.x,p.y,3,main)
				disc(p.x-1,p.y-1,1,light)
			skull(16,15)
		5:
			drop(16,19,10)
			for x in [11,17,22]:disc(x,17+x%6,2,shade)
			disc(18,12,2,light)
		6:
			for j in 8:
				var v:=Vector2.from_angle(j*TAU/8)
				var a:=Vector2(16,16)+v*13
				line([16,16,a.x,a.y],main,2)
				disc(a.x,a.y,2,light)
			disc(16,16,10,shade)
			skull(16,15)

func ice(k:int) -> void:
	match k:
		0:
			sword()
			snow(10,10,7)
		1:
			for j in 3:shard(7+j*8,26-j*2,5,11+j*4)
			line([2,28,18,26,29,21],light,2)
		2:
			poly([4,10,16,2,28,10,27,23,16,30,4,23],shade)
			line([4,10,16,2,28,10,27,23,16,30,4,23,4,10],main,2)
			snow(16,16,10)
		3:
			# Splayed bird tracks trailing a snow crystal.
			for p in [Vector2i(8,21),Vector2i(22,10)]:
				var x:int=p.x
				var y:int=p.y
				line([x-6,y-1,x,y+2,x+6,y-2],main,3)
				line([x-2,y+6,x+1,y-6],light,3)
				star(x,y+1,2)
			snow(23,23,6)
		4:
			for j in 7:
				var v:=Vector2.from_angle(TAU*j/7)
				var a:=Vector2(16,16)+v*6
				var b:=a+v*9
				var u:=v.orthogonal()*4
				poly([a.x-u.x,a.y-u.y,b.x,b.y,a.x+u.x,a.y+u.y],main)
				line([a.x-u.x,a.y-u.y,b.x,b.y,a.x,a.y],light)
			star(16,16,5)
		5:
			ring(16,16,11)
			line([16,7,16,16,22,20],WHITE,2)
			for x in [8,13,20,24]:shard(x,23,-1,-(x%3+4),2)
		6:
			waves(16,24)
			disc(16,13,9,shade)
			snow(16,13,11)

func fire(k:int) -> void:
	match k:
		0:
			flame(13,15,8)
			sword()
			star(23,16)
		1:
			poly([4,18,26,3,22,11,30,6,19,24],main)
			line([9,19,25,6,16,19,24,14],light,2)
			disc(11,21,8,shade)
			arc(11,21,8,8,light,2)
			line([9,15,6,21,11,25],WHITE,2)
		2:
			ring(16,16,10)
			for j in 5:
				var v:=Vector2.from_angle(j*TAU/5)
				var tip:=Vector2(16,16)+v*14
				var root:=Vector2(16,16)+v*9
				line([root.x,root.y,tip.x,tip.y,tip.x-v.y*4,tip.y+v.x*4],light,2)
			star(16,16,5)
		3:
			for j in 3:
				var x:=5+j*8
				var y:=21-j*2
				flame(x,y,j+3)
			line([4,27,18,26,29,21],light,2)
		4:
			burst(16,17,15,10)
			disc(16,17,8,shade)
			flame(16,20,6)
		5:
			line([5,28,25,21],shade,5)
			line([5,20,25,28],main,4)
			line([6,19,25,27],light)
			flame(16,14,7)
		6:
			wing(15,13,-1)
			wing(17,13,1)
			flame(16,18,7)
			poly([11,16,21,16,16,30],light)
			line([16,21,16,12,20,14],WHITE,2)

func wind(k:int) -> void:
	match k:
		0:
			for j in 3:slash(2+j*5,19+j*5,17,shade if j==0 else main if j==1 else light)
		1:
			arc(15,16,11,11,main,2,1.0,3.8)
			lance()
			star(6,12)
		2:
			poly([8,2,21,8,27,16,21,24,8,30,15,22,18,16,15,10],main)
			line([8,2,21,8,27,16,21,24,8,30],WHITE,2)
			line([6,10,13,12,16,16,12,20,6,22],light)
		3:
			for j in 3:line([2,9+j*6,17,9+j*6],main)
			boot(true)
		4:
			arc(15,15,12,12,main,3,2.0,4.0)
			arc(15,15,8,8,light,2,2.6,2.4)
			sword(11,20,13)
			star(25,10)
		5:
			for j in 3:
				var x:=j*4+3
				var y:=8+j*7
				arc(x+12,y,4,4,main,2,-2.8,4.4)
				line([x,y+4,x+12,y+4],light,2)
		6:
			wing(15,17,-1)
			wing(17,17,1)
			arc(16,8,6,2,WHITE,2)
			star(16,17,6)
			line([16,22,16,29],light)

func blood(k:int) -> void:
	match k:
		0:
			# Saw teeth along the outer edge of a long curved knife.
			poly([6,18,20,10,28,2,26,14,22,19,22,15,18,22,17,19,12,23],main)
			line([6,18,20,10,28,2],light,2)
			line([8,19,21,12,26,6],WHITE)
			line([4,14,13,24],GOLD,3)
			line([8,21,3,27],light,3)
			drop(24,25,3)
		1:
			heart(15,12)
			lance()
			drop(19,26,2)
		2:
			moon(15,15,12)
			drop(21,15,6)
		3:
			for j in 3:
				var y:=12+j*6
				poly([3,y,16,y-4,26,y-10,18,y-2],main)
				line([3,y,16,y-4,26,y-10],light)
			drop(25,24,4)
		4:
			drop(16,19,10)
			line([10,19,22,19],WHITE,4)
			line([16,13,16,25],WHITE,4)
		5:
			heart(16,14)
			line([3,15,10,15,13,10,16,21,19,13,21,16,29,16],WHITE,2)
		6:
			burst(16,16,15,12)
			disc(16,16,8,shade)
			drop(16,18,6)

func earth(k:int) -> void:
	match k:
		0:
			line([5,27,22,10],shade,5)
			line([5,27,22,10],light,2)
			poly([6,10,13,3,28,18,21,25],main)
			poly([6,10,13,3,23,13,16,20],shade)
			line([6,10,13,3,28,18],light,2)
			for j in [9,18]:line([j,j+4,j+7,j-3],WHITE,2)
			star(13,6)
		1:
			for side in [-1,1]:
				var x:int=16+side*8
				arc(x,13,6,7,main,4)
				arc(x,13,6,7,light,2,3.3,3.0)
			poly([8,10,24,10,22,23,16,29,10,23],light)
			poly([16,10,24,10,22,23,16,29],main)
			for x in [11,18]:line([x,15,x+3,17],BLACK,2)
			line([16,11,16,21],WHITE)
		2:
			waves(16,24)
			line([18,3,11,13,17,13,12,22,19,21,15,29],BLACK,5)
			line([18,3,11,13,17,13,12,22,19,21,15,29],light,2)
		3:
			arc(16,24,13,4,light,2)
			poly([8,4,21,4,18,15,26,17,27,22,7,22,7,17,11,15],main)
			line([7,21,27,21],shade,4)
			line([8,4,21,4,19,7,10,7],light,2)
			line([11,14,18,14,26,17],light,2)
			line([8,20,25,20],WHITE)
			for x in [5,27]:stone(x,10,2)
		4:
			stone(8,14,6)
			stone(24,18,6)
			burst(16,16,8)
			line([16,3,16,8],light,2)
			line([16,24,16,29],light,2)
		5:
			shield()
			line([19,2,12,14,19,14,12,29],BLACK,5)
			line([19,2,12,14,19,14,12,29],WHITE)
		6:
			for x in [12,18,24]:arc(x,16,5,11,main,2,-1.2,2.4)
			stone(10,16,7)
			line([3,12,11,12,8,19,3,19],light,2)

func duo(i:int,other:int) -> void:
	# Paired miracles share a single scene. Color changes follow the two patrons.
	match Vector2i(i,other):
		Vector2i(0,4):
			palette(other)
			shard(6,26,-3,14)
			shard(23,26,6,18)
			bolt(10,3,12) # White-blue arc beneath the live bolt
			palette(i)
			bolt(7,2,13)
		Vector2i(0,5):
			palette(other)
			flame(15,20,10)
			palette(i)
			line([21,3,10,15,18,14,10,26],shade,5)
			bolt(9,3,12)
		Vector2i(0,2):
			palette(other)
			moon(16,16,13)
			palette(i)
			bolt(12,4,11)
		Vector2i(3,5):
			palette(other)
			burst(16,16,15,12)
			flame(16,15,8)
			palette(i)
			skull(16,18)
		Vector2i(4,5):
			palette(other)
			flame(19,19,10)
			palette(i)
			snow(12,17,10)
		Vector2i(7,3):
			drop(15,19,10)
			palette(other)
			for p in [Vector2i(14,21),Vector2i(21,16),Vector2i(25,8)]:
				disc(p.x,p.y,4,shade)
				disc(p.x,p.y,3,main)
				star(p.x,p.y,2)
		Vector2i(7,1):
			palette(other)
			shield()
			palette(i)
			drop(16,17,5)
		Vector2i(7,2):
			palette(other)
			ghost(10,11,7)
			ghost(23,12,6)
			palette(i)
			drop(16,23,5)
		Vector2i(2,6):
			ghost(10,13,7)
			palette(other)
			slash(6,27,21,main)
			slash(16,28,13,light)
		Vector2i(6,0):
			for p in [Vector2i(8,12),Vector2i(22,12),Vector2i(15,9)]:
				disc(p.x,p.y,6,main)
				arc(p.x,p.y,6,6,WHITE,2,3.4,2.6)
			palette(other)
			bolt(10,12,9)
		Vector2i(1,2):
			wing(15,14,-1)
			palette(other)
			wing(17,14,1)
			ghost(16,18,6)
			arc(16,6,6,2,GOLD,2)
		Vector2i(1,5):
			wing(15,16,-1)
			wing(17,16,1)
			palette(other)
			flame(16,20,7)
			arc(16,5,6,2,PALE,2)
		Vector2i(4,8):
			shard(8,24,2,18)
			shard(15,21,6,18)
			palette(other)
			stone(21,20,8)
			stone(9,26,3)
		Vector2i(8,6):
			palette(other)
			for j in 3:line([3,4+j*5,18+j*3,13+j*5],light,2)
			wing(17,16,-1)
			palette(i)
			stone(21,20,9)
		Vector2i(8,0):
			line([6,26,21,11],shade,9)
			line([6,26,21,11],light,5)
			stone(20,12,7)
			palette(other)
			bolt(3,5,8)
			line([7,25,29,3],WHITE,2)
		Vector2i(3,4):
			palette(other)
			shard(10,27,-6,15)
			shard(16,26,0,24,7)
			shard(22,27,6,15)
			palette(i)
			drop(16,20,6)
		Vector2i(0,1):
			palette(other)
			shield()
			palette(i)
			bolt(10,6,10)
		Vector2i(1,3):
			palette(other)
			drop(16,19,10)
			palette(i)
			arc(16,6,9,3,light,2)
			star(16,19,7)
		Vector2i(2,3):
			ghost(16,14,11)
			palette(other)
			for x in [10,22]:drop(x,22,3)
			disc(7,6,2,main)

func boon(i:int,k:int,other:int) -> void:
	palette(i)
	if k==7:duo(i,other)
	else:
		match i:
			0:storm(k)
			1:sun(k)
			2:shadow(k)
			3:rot(k)
			4:ice(k)
			5:fire(k)
			6:wind(k)
			7:blood(k)
			8:earth(k)
	# One pixel of ink keeps highlights separate from the panel underneath.
	var inked:=image.duplicate() as Image
	for y in 32:
		for x in 32:
			if image.get_pixel(x,y).a==0:continue
			for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				var p:Vector2i=Vector2i(x,y)+d
				if Rect2i(0,0,32,32).has_point(p) and image.get_pixelv(p).a==0:inked.set_pixelv(p,BLACK)
	image=inked
