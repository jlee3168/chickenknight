extends RefCounted
const B:=preload("res://patron_book.gd")
const FLAT:=Vector2(1,0.5)
const GOLD:=Color("ffda84")
const IVORY:=Color("fff9cf")

static func star(c:CanvasItem,p:Vector2,r:float,ink:Color) -> void:
	if r<0.25 or ink.a<=0:return
	# At subpixel sizes the two tips can snap onto the same vertex.
	if r<2.0:
		c.draw_line(p-Vector2.DOWN*r*1.5,p+Vector2.DOWN*r*1.5,ink,1.5)
		return
	var x:=Vector2.RIGHT*r
	var y:=Vector2.DOWN*r*1.5
	c.draw_colored_polygon([p-x,p-y*0.22,p+y*0.22],ink)
	c.draw_colored_polygon([p+x,p-y*0.22,p+y*0.22],ink)
	c.draw_line(p-y,p+y,ink,1.5)

static func shrine(c:Node2D,pt:Vector2,i:int,rare:bool,t:float,near:bool) -> void:
	var ink:=B.tint(i)
	var rim:=GOLD if rare or near else ink
	var at:=pt+Vector2.UP*(39+roundf(4*sin(t*2.8)))
	c.draw_set_transform(pt,0,FLAT)
	for j in 6:c.draw_circle(Vector2.ZERO,52-j*6,Color(ink,0.05))
	for r in [29,34,44]:c.draw_arc(Vector2.ZERO,r,0,TAU,48,Color(rim,0.63),1.6)
	for j in 12:
		var a:=TAU*j/12+t*0.4
		c.draw_arc(Vector2.ZERO,39,a,a+0.22,6,rim,3)
	c.draw_set_transform(Vector2.ZERO)
	c.draw_colored_polygon([pt-Vector2(14,0),pt+Vector2(14,0),at+Vector2(27,-48),at+Vector2(-27,-48)],Color(ink,0.086))
	for j in 16:
		var h:=fmod(t*22+j*17,83)
		var offset:=Vector2(sin(j*7+h*0.025)*31,-h)
		c.draw_rect(Rect2((pt+offset).round(),Vector2(2,3)),Color(ink,sin(h*PI/83)))
	for j in 6:c.draw_circle(at,37-j*4,Color(ink,0.06))
	for side in [-1,1]:
		for j in 4:
			var root:=at+Vector2(side*14,j*4-4)
			var tip:=at+Vector2(side*(43-j*5),j*8-22+sin(t*2.8)*3)
			c.draw_colored_polygon([root,tip,tip+Vector2(-side*6,8),root+Vector2.DOWN*5],ink.darkened(0.16*j))
			c.draw_line(root,tip,IVORY,1)
	for j in 4:
		var d:=Vector2.from_angle(j*PI/2)
		c.draw_line(at+d*27,at+d.orthogonal()*27,rim,2)
	B.seal(c,at,i,20)
	star(c,at+Vector2.UP*27,4+sin(t*4),IVORY)
	if near:
		var msg:String=KeyboardOnly.hint("[E]","[Y]")+"  "+B.NAMES[i]+("   ✦" if rare else "")
		var pos:=pt+Vector2(-100,-83)
		c.draw_string_outline(ThemeDB.fallback_font,pos,msg,HORIZONTAL_ALIGNMENT_CENTER,200,14,4,Color.BLACK)
		c.draw_string(ThemeDB.fallback_font,pos,msg,HORIZONTAL_ALIGNMENT_CENTER,200,14,IVORY)

static func receive(c:Node2D,at:Vector2,ids:Array,u:float) -> void:
	var pull:=smoothstep(0.06,0.68,u)
	var burst:=smoothstep(0.61,1.0,u)
	var col:=B.tint(ids[0])
	var center:=at+Vector2.UP*15
	var radius:=80*(1-pull)
	var glow:=1-burst
	for j in 7:c.draw_circle(center,12+j*7,Color(col,0.06*glow))
	for j in ids.size():
		var off:=Vector2(0,-65) if ids.size()==1 else Vector2(49*(j*2-1),-54)
		if pull<0.97:B.seal(c,center+off*(1-pull),ids[j],20*(1-pull))
	for j in 16:
		var ink:=B.tint(ids[j%ids.size()])
		var a:=j*TAU/16+pull*4
		var r:=radius*(1.0-(j%3)*0.12)
		var point:=center+Vector2.from_angle(a)*FLAT*r-Vector2(0,25*(1-pull))
		if pull<1:
			c.draw_line(point,point-Vector2.from_angle(a).orthogonal()*FLAT*r*0.21,Color(ink,0.72),2)
			star(c,point,2,IVORY)
		if u>0.61:
			var d:=Vector2.from_angle(a)
			c.draw_line(center+d*(5+burst*48),center+d*(7+burst*(81 if j%2 else 59)),Color(ink,glow),2)
	c.draw_set_transform(at,0,FLAT)
	c.draw_arc(Vector2.ZERO,12+radius+burst*84,0,TAU,64,Color(col,glow),2)
	c.draw_set_transform(Vector2.ZERO)
	if u>0.61:star(c,center,24*glow,Color(IVORY,glow))

# Decorative strokes share the damage zone's lifetime and projected radius.
static func zone(c:Node2D,f:Dictionary,t:float) -> void:
	var at:Vector2=f.at
	var i:int=f.i
	var u:float=f.age/f.life
	var r:float=f.r*(1 if f.life>0.5 else 1-pow(1-u,3))
	var ink:=Color(B.tint(i),1-u)
	var glint:=Color(IVORY,1-u)
	var count:=8 if f.r>60 else 4
	for j in count:
		var a:=TAU*j/count+float(i)
		var d:=Vector2.from_angle(a)
		var side:=d.orthogonal()*FLAT
		var q:=at+d*FLAT*r*0.85
		match i:
			B.STORM:
				var mid:=q.lerp(at,0.5)+side*sin(floorf(t*24)+j)*11
				c.draw_polyline([at,mid-side*4,mid+side*4-d*FLAT*6,q],ink,2)
				star(c,q,2,glint)
			B.SUN:
				c.draw_line(q,q-d*FLAT*r*0.32,ink,2)
				star(c,q,4,glint)
			B.SHADE,B.WIND:
				var path:=PackedVector2Array()
				for k in 7:path.append(at+Vector2.from_angle(a+u*2+k*0.08)*FLAT*r*(0.69+k*0.05))
				c.draw_polyline(path,ink,2 if i==B.WIND else 4)
				c.draw_line(path[4],path[6],glint,1)
			B.ROT:
				var rise:=fmod(f.age*1.8+j*0.37,1)
				q.y-=rise*24
				c.draw_circle(q,2+rise*3,Color(ink,ink.a*(1-rise)),false,1.5)
				c.draw_rect(Rect2(q-Vector2.ONE,Vector2.ONE*2),glint)
			B.ICE:
				var tip:=q+d*FLAT*6+Vector2.UP*(8+14*sin(PI*u))
				c.draw_colored_polygon([q-Vector2(5,0),tip,q+Vector2(4,0)],ink)
				c.draw_line(q,tip,glint,1)
			B.FIRE:
				var h:=9+sin(t*22+j)*5+u*10
				c.draw_colored_polygon([q-Vector2(5,0),q+Vector2(sin(j+t*10)*6,-h),q+Vector2(4,0)],ink)
				c.draw_line(q,q-Vector2(0,h*0.4),glint,2)
			B.BLOOD:
				c.draw_line(q-side*8,q+side*8-Vector2(0,11),ink,3)
				c.draw_circle(q+Vector2.DOWN*u*11,2,ink)
			B.STONE:
				c.draw_polyline([at+d*FLAT*r*0.2,q.lerp(at,0.4)+side*6,q],ink,2)
				q.y-=sin(PI*u)*(12+j%3*6)
				c.draw_rect(Rect2(q,Vector2(6,5)),ink)
				c.draw_line(q,q+Vector2.RIGHT*6,glint,1)

# Small, direction-aware fragments shared by casts, trails and impact bursts.
static func fragment(c:Node2D,i:int,pos:Vector2,dir:Vector2,length:float,alpha:float) -> void:
	if alpha<0.03 or length<1:return
	var q:=pos.round()
	var v:=dir*length
	var n:=v.orthogonal()
	var color:=Color(B.tint(i),alpha)
	var core:=Color(IVORY,alpha)
	match i:
		B.STORM:
			var kink:=q-v*0.54
			var path:=PackedVector2Array([q-v,kink+n*0.24,kink-n*0.22,q])
			c.draw_polyline(path,Color(color,alpha*0.32),5)
			c.draw_polyline(path,color,3)
			c.draw_polyline(path,core,1)
		B.SUN:
			c.draw_line(q-v,q,color,2)
			star(c,q,length*0.28,core)
		B.SHADE:
			c.draw_colored_polygon([q,q-v*0.42+n*0.24,q-v,q-v*0.58-n*0.21],color)
			c.draw_line(q-v*0.85,q-v*0.32,core,1)
		B.ROT:
			c.draw_circle(q,length*0.32,Color(color,alpha*0.22))
			c.draw_circle(q,length*0.32,color,false,1.4)
			c.draw_rect(Rect2(q-Vector2.ONE*length*0.16,Vector2(2,2)),core)
		B.ICE:
			c.draw_colored_polygon([q,q-v+n*0.28,q-v*0.79-n*0.3],color)
			c.draw_line(q,q-v+n*0.16,core,1.5)
		B.FIRE:
			c.draw_line(q-v,q,Color(color,alpha*0.3),6)
			c.draw_line(q-v*0.72,q,color,4)
			c.draw_rect(Rect2(q-Vector2.ONE,Vector2(3,3)),core)
		B.WIND:
			c.draw_polyline([q-v*1.6+n*0.38,q-v*0.8,q],color,2)
			c.draw_line(q-v*0.5+n*0.26,q+n*0.19,core,1)
		B.BLOOD:
			c.draw_line(q-v,q,color,2)
			c.draw_circle(q,length*0.24,color)
			c.draw_line(q-n*0.13,q,core,1)
		B.STONE:
			var size:=clampf(length*0.45,2,7)
			c.draw_rect(Rect2(q,Vector2(size,size)),color.darkened(0.3))
			c.draw_line(q,q+Vector2.RIGHT*size,color,2)

static func sweep(c:Node2D,f:Dictionary) -> void:
	var u:float=f.age/f.life
	var fade:=1-smoothstep(0.12,1,u)
	var r:float=f.r*(0.86+0.14*smoothstep(0,0.25,u))
	var ink:=B.tint(f.i)
	var spin:=1-pow(1-u,3)
	for j in (4 if f.heavy else 2):
		var a:float=f.angle+spin*4.8+j*PI*(0.5 if f.heavy else 1.0)
		var path:=PackedVector2Array()
		for k in 15:
			path.append(f.at+Vector2.from_angle(a-(14-k)*0.088)*FLAT*r*(0.8+k/70.0))
		c.draw_polyline(path,Color(ink,fade*0.21),10 if f.heavy else 6)
		c.draw_polyline(path,Color(ink,fade),3)
		c.draw_polyline(path.slice(9),Color(IVORY,fade),1.5)
		for k in 3:
			var d:=Vector2.from_angle(a-k*0.51)
			fragment(c,f.i,path[14-k*5]+d*FLAT*(u*19+4), (d.orthogonal()*FLAT).normalized(),13-k*2,fade)

static func wake(c:Node2D,i:int,start:Vector2,end:Vector2,u:float) -> void:
	var v:=end-start
	if v.length_squared()<4:return
	var d:=v.normalized()
	var fade:=1-smoothstep(0,1,u)
	for side in [-1,1]:
		var n:Vector2=d.orthogonal()*side
		var path:=PackedVector2Array()
		for j in 11:
			var t:=j/10.0
			var q:=start+v*t+n*(3+sin(PI*t)*(7+u*9))
			path.append(q)
			if j%3==2:fragment(c,i,q+n*(4+u*15),d,10,fade)
		c.draw_polyline(path,Color(B.tint(i),0.33*fade),4)
		c.draw_polyline(path,Color(B.tint(i),0.84*fade),1.5)

static func gather(c:Node2D,i:int,at:Vector2,r:float,power:float,time:float) -> void:
	for j in 12:
		var u:=fmod(j*0.417+time*1.65,1)
		var d:=Vector2.from_angle(j*TAU/12+time+u*u)
		var q:=at+d*FLAT*lerpf(r,14,u)-Vector2(0,10+sin(u*PI)*12)
		fragment(c,i,q,((d.orthogonal()-d)*FLAT).normalized(),8+power*6,sin(PI*u))
	if power>0.95:star(c,at+Vector2.UP*39,4+sin(time*14),B.tint(i))

static func burst(c:Node2D,f:Dictionary) -> void:
	var u:float=f.age/f.life
	var ink:=B.tint(f.i)
	var at:Vector2=f.at
	var alpha:=1-u
	if u<0.38:
		c.draw_circle(at,10+u*24,Color(ink,0.22*alpha))
		star(c,at,9*(1-u/0.38),Color(IVORY,alpha))
	for j in 6:
		var d:=Vector2.from_angle(j*TAU/6+f.i)
		var travel:=d*(1-(1-u)*(1-u))*(19+j%3*6)
		travel.y+=u*u*17-9*u
		fragment(c,f.i,at+travel,d,11-u*6,alpha)

static func finish(c:Node2D,f:Dictionary) -> void:
	var u:float=f.age/f.life
	var fade:=1-smoothstep(0.1,1,u)
	var expand:=1-pow(1-u,4)
	var at:Vector2=f.at
	var col:=B.tint(f.i)
	if u<0.5:
		var light:=1-u*2
		c.draw_circle(at,9+expand*15,Color(col,0.24*light))
		c.draw_arc(at,4+expand*25,0,TAU,24,Color(col,light),2)
		star(c,at,14*light,Color(IVORY,light))
	for j in 9:
		var d:=Vector2.from_angle((j+f.i*0.34)*TAU/9)
		var q:=at+d*expand*(20+j%4*5)+Vector2.DOWN*(u*u*28-u*19)
		if j%2==0:fragment(c,f.i,q,d,14*fade,fade)
		else:star(c,q,3*fade,Color(col.lerp(IVORY,0.45),fade))

# Small pixel badges stay legible above the health strip, even on frozen mobs.
const FROZEN:=9
const FRACTURE:=10
const MARKS:={
	B.STORM:["...###.","..###..",".###...","######.","...##..","..##...",".#....."],
	B.ROT:["..###..",".#####.","##.#.##","##.#.##",".#####.","..#.#..","..###.."],
	B.ICE:["#..#..#",".#.#.#.","..###..","#######","..###..",".#.#.#.","#..#..#"],
	FROZEN:["...#...","..###..",".##.##.","##...##",".##.##.","..###..","...#..."],
	B.FIRE:["....#..","...##..",".#.###.",".#####.","###.###",".##.##.","..###.."],
	B.BLOOD:["...#...","...#...","..###..",".#####.","##.####",".#####.","..###.."],
	FRACTURE:["..#.#..","##.#.##","..###..",".#...#.","..#.#..",".##.##.","#..#..#"],
	B.STONE:["###.###","##.####","##..###",".###.#.",".##.##.","..#.#..","...#..."]
}
static var badges:={}
static func badge_texture(id:int) -> Texture2D:
	if not badges.has(id):
		var image:=Image.create(9,9,false,Image.FORMAT_RGBA8)
		image.fill(Color("130f20"))
		for y in 7:
			for x in 7:
				if MARKS[id][y][x]=="#":image.set_pixel(x+1,y+1,Color.WHITE)
		badges[id]=ImageTexture.create_from_image(image)
	return badges[id]

static func ailments(c:Node2D,s:Dictionary,now:float,at:Vector2,height:float,compact:=false) -> void:
	var marks:=[]
	if s.poison>0:marks.append(B.ROT)
	if s.freeze>now:marks.append(FROZEN)
	elif s.chill>now:marks.append(B.ICE)
	if s.fire>0:marks.append(B.FIRE)
	if s.bleed>0:marks.append(B.BLOOD)
	if s.armor>now:marks.append(B.STONE)
	if s.fracture>now:marks.append(FRACTURE)
	if marks.is_empty():return
	if compact:
		var pos:=at-Vector2(marks.size()*6,height+9)
		for id in marks:
			var tone:=Color("bbfaff") if id==FROZEN else Color("ffda84") if id==FRACTURE else B.tint(id)
			c.draw_texture_rect(badge_texture(id),Rect2(pos,Vector2(12,12)),false,tone)
			pos.x+=12
		return
	var frame:=floori(now*12)
	var width:=clampf(height*0.3,12,30)
	var top:=at-Vector2((marks.size()-1)*10,height+7)
	for j in marks.size():
		var id:int=marks[j]
		var ink:=Color("bbfaff") if id==FROZEN else Color("ffda84") if id==FRACTURE else B.tint(id)
		var center:Vector2=(top+Vector2(j*20,0)).round()
		var pulse:=0.5+0.5*sin(frame*0.42+j)
		c.draw_circle(center,12,Color(ink,0.13+0.12*pulse))
		var box:=Rect2(center-Vector2(9,9),Vector2(18,18))
		c.draw_texture_rect(badge_texture(id),box,false,ink)
		c.draw_rect(box,ink,false,1)
		var stacks:int=s.poison if id==B.ROT else s.ice if id==B.ICE else s.bleed if id==B.BLOOD else s.fire if id==B.FIRE else 0
		for k in stacks:
			c.draw_rect(Rect2(center+Vector2(2*k-stacks,7),Vector2(1,2)),IVORY)
		if id in [B.FIRE,B.BLOOD]:
			var left:float=(s.ignite-now)/1.2 if id==B.FIRE else (s.rupture-now)/2.0
			c.draw_rect(Rect2(center+Vector2(-8,-12),Vector2(16,2)),Color("1a1421"))
			c.draw_rect(Rect2(center+Vector2(-8,-12),Vector2(ceilf(16*clampf(left,0,1)),2)),ink)
		# Distinct motions on the body leave the attack pose visible.
		for side in [-1,1]:
			var t:=fposmod(frame/12.0+side*0.27+j*0.21,1)
			var base:=at+Vector2(side*width,-5)
			var point:Vector2=(base+Vector2(side*sin(t*6)*3,-height*0.52*t)).round()
			match id:
				B.ROT:
					c.draw_circle(point,3,Color(ink,1-t))
					c.draw_rect(Rect2(point-Vector2.ONE,Vector2(2,2)),Color(IVORY,1-t))
				B.ICE,FROZEN:
					var h:=roundf((19 if id==FROZEN else 7)+pulse*4)
					c.draw_colored_polygon([base-Vector2(5,0),base+Vector2(side*4,-h),base+Vector2(5,0)],Color(ink,0.8))
					if id==FROZEN:c.draw_line(base,base+Vector2(-side*width,-6),ink,3)
					star(c,point,2,ink)
				B.FIRE:
					for k in 3:
						var h:=roundf(6+5*sin(frame*1.7+k+side))
						c.draw_rect(Rect2(base+Vector2(-side*k*4,-h),Vector2(4,h)),ink if k!=1 else GOLD)
					c.draw_rect(Rect2(point,Vector2(3,4)),Color(ink,1-t))
				B.BLOOD:
					var drop:=base+Vector2(-side*5,-roundf(height*0.43*(1-t*t)))
					c.draw_rect(Rect2(drop,Vector2(3,6)),Color("ef1947"))
					c.draw_rect(Rect2(drop+Vector2.DOWN*4,Vector2(2,2)),ink)
				FRACTURE:
					var tip:=base+Vector2(-side*3,-height*0.32)
					c.draw_line(tip+Vector2(side*6,-5),tip,ink,2)
					c.draw_line(tip,tip+Vector2(side*6,5),ink,2)
				B.STONE:
					var mid:=base+Vector2.UP*roundf(height*0.34)
					c.draw_polyline([mid+Vector2(0,-7),mid+Vector2(side*4,-2),mid,mid+Vector2(side*4,6)],ink,2)
