extends RefCounted

const RED:=Color("ff1234")

# Use a stepped visual clock independent of the run's random stream.
static func stroke(layer,path:PackedVector2Array,tint:Color,width:float,alpha:float,dark:=false) -> void:
	if alpha<=0 or path.size()<2:return
	layer.draw_polyline(path,Color(tint,alpha*0.14),width*3.6)
	layer.draw_polyline(path,Color(tint,alpha*0.32),width*1.85)
	layer.draw_polyline(path,Color(tint,alpha),width)
	layer.draw_polyline(path,Color(tint.lightened(0.82),alpha),maxf(1,width*(0.76 if dark else 0.37)))
	if dark:layer.draw_polyline(path,Color("0c0915",alpha),maxf(1,width*0.54))

static func arc(layer,a:Vector2,b:Vector2,tick:int,width:=4.0,alpha:=1.0,bend:=0.0,tint:=RED,dark:=false) -> void:
	var length:=a.distance_to(b)
	if length<2 or alpha<=0:return
	var axis:=(b-a)/length
	var n:=axis.orthogonal()
	var count:=clampi(ceili(length/8),6,100)
	var spread:=minf(length*0.12,minf(width*2.2,24.0))
	var seed_angle:=tick*17.33+a.x*0.07+a.y*0.09
	var path:=PackedVector2Array([a])
	for i in range(1,count):
		var u:=float(i)/count
		var fine:=sin(seed_angle+i*31.79)*0.38+cos(i*2.51-seed_angle)*0.48
		var coarse:=sin(i*0.54+floorf(tick*0.5)*1.71)
		var d:=bend*sin(u*PI)+spread*(fine+coarse)*minf(1.0,minf(u,1-u)*8)
		var pt:Vector2=(a.lerp(b,u)+n*d).round()
		path.append(pt)
		if i%12==5 and i<count-2:
			var side:=signf(sin(seed_angle+i))
			var limb:=n*side*spread
			var root:=pt+axis*spread*0.6+limb*1.4
			var fork:=PackedVector2Array([pt,root,root+axis*spread*0.9+limb*1.1,root+axis*spread*0.78+limb*1.6,root+axis*spread*1.5+limb*2.2])
			stroke(layer,fork,tint,maxf(1.5,width*0.38),alpha*0.77,dark)
			layer.draw_rect(Rect2(fork[-1]+limb*0.44,Vector2.ONE*2),Color(tint.lightened(0.55),alpha))
	path.append(b)
	stroke(layer,path,tint,width,alpha,dark)

static func strike(layer,at:Vector2,tick:int,alpha:=1.0,tint:=RED) -> void:
	arc(layer,at,at+Vector2(52,-920),tick,9,alpha,36,tint)
	layer.draw_circle(at,32,Color(tint,alpha*0.25))
	layer.draw_circle(at,8,Color(Color.WHITE,alpha))
	for i in 7:
		var ray:=Vector2.from_angle(i*TAU/7+0.34)*Vector2(1,0.5)
		arc(layer,at,at+ray*(48+18*sin(i*14+tick)),tick+i,3,alpha,0,tint)
