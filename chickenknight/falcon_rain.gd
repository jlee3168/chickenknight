extends Node2D

const Ground:=preload("res://floor_metric.gd")
const Clock:=preload("res://pose_clock.gd")
const GRID:=30
const RISE:=0.46
const WARNING:=0.54
const FALL:=0.23
const BURST:=0.22
const STORM:=4.2
const LAND:=RISE+STORM+WARNING+BURST
const END:=LAND+0.42
const EMBER:=Color("ff651e")
const SUN:=Color("ffdc6b")
const WHITE:=Color("fff7cc")
const INK:=Color("471623")
var time:=0.0
var radius:=0.0
var next_target:=RISE
var protected_until:=0.0
var pending:Array[Vector2]=[]
var active:Array[Vector3]=[]
var cursor:=0
var view:=Rect2()

func begin(court) -> void:
	top_level=true
	global_transform=Transform2D.IDENTITY
	z_index=4
	# One circle circumscribes each diamond, right out to the playable corners.
	var step:float=2.0*court.ARENA_LIMIT/GRID
	radius=step*court.FLOOR.x.x+1
	for i in GRID*GRID:
		# A coprime stride scatters successive impacts across the whole arena.
		var tile:=(i*347)%(GRID*GRID)
		var cell:=Vector2(tile%GRID,floori(float(tile)/GRID))+Vector2.ONE*0.5
		pending.append(court.FLOOR*(cell*step-Vector2.ONE*court.ARENA_LIMIT))

func height() -> float:
	var t:=Clock.sample(time)
	if time>=LAND:
		var u:=clampf((time-LAND)/(END-LAND),0,1)
		return roundf((58+4*sin(LAND*7)+32*smoothstep(0,0.46,u))*(1-pow(u,5)))
	return roundf((58+4*sin(t*7))*smoothstep(0,RISE,t))

func advance(b,delta:float) -> void:
	time+=delta
	var p=b.player
	var cam=b.get_parent().court.get_node("Camera2D")
	var span:Vector2=b.get_viewport_rect().size/cam.zoom
	view=Rect2(cam.position-span/2,span).grow(radius+24)
	while cursor<pending.size():
		var at:=RISE+STORM*cursor/pending.size()
		if time<at:break
		var point:=pending[cursor]
		active.append(Vector3(point.x,point.y,at+WARNING))
		cursor+=1
	# Lock on to a position once, before the warning appears.
	if next_target<RISE+STORM and time>=next_target:
		active.append(Vector3(p.position.x,p.position.y,next_target+WARNING))
		next_target+=0.32
	for i in range(active.size()-1,-1,-1):
		var strike:=active[i]
		var age:=time-strike.z
		if age>BURST:
			active.remove_at(i)
		elif age>=0 and age<delta and time>=protected_until:
			if Ground.distance(p.position,Vector2(strike.x,strike.y))<=radius:
				protected_until=time+0.30
				if not p.evaded_boss_attack():p.take_boss_damage(b,7)
	queue_redraw()

func warnings(layer) -> void:
	for strike in active:
		var point:=Vector2(strike.x,strike.y)
		var left:=strike.z-time
		if left<0 or not view.has_point(point):continue
		var u:=clampf(1-left/WARNING,0,1)
		layer.draw_set_transform(point,0,Ground.SCALE)
		layer.draw_circle(Vector2.ZERO,radius,Color(1,0.04,0.02,0.09+0.29*u))
		layer.draw_arc(Vector2.ZERO,radius,0,TAU,40,Color(1,0.21,0.09,0.55+0.45*u),3)
		layer.draw_arc(Vector2.ZERO,maxf(2,radius*(1-u)),0,TAU,36,SUN,3)
	layer.draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	for strike in active:
		var point:=Vector2(strike.x,strike.y)
		var age:=time-strike.z
		if age < -FALL or not view.has_point(point):continue
		var fade:=1-smoothstep(0,BURST,age)
		if age>=0:
			draw_set_transform(point,0,Ground.SCALE)
			draw_circle(Vector2.ZERO,radius,Color(EMBER,0.32*fade))
			draw_arc(Vector2.ZERO,radius*(1.35-0.6*fade),0,TAU,36,Color(SUN,fade),5)
			for j in 10:
				var d:=Vector2.from_angle(j*TAU/10)
				draw_line(d*radius*0.55,d*radius*(1.5-fade*0.45),Color(WHITE,fade),4)
		if fade<0.4:continue
		var h:=roundf(540*pow(maxf(0,-age/FALL),2))
		draw_set_transform(point+Vector2.UP*h)
		for j in 4:
			draw_circle(Vector2(0,-49),65+j*12,Color(1,0.35,0.01,0.09*fade))
			var x:=j*26-39
			draw_line(Vector2(x,-65),Vector2(x,-165-j%2*64),Color(1,0.45,0.04,0.26*fade),14)
		draw_rect(Rect2(-42,-115,84,68),INK)
		draw_rect(Rect2(-37,-110,74,63),EMBER)
		for j in 3:
			draw_line(Vector2(-37,-107+j*13),Vector2(37,-98+j*13),SUN,5)
		for j in 4:
			var y:=absi(2-j)*5
			var box:=Rect2(-55+27*j,-69-y,30,68)
			draw_rect(box.grow(2),INK)
			draw_rect(box.grow(-2),EMBER)
			draw_rect(box.grow(-6),SUN)
			draw_rect(Rect2(box.position+Vector2(6,48),Vector2(18,14)),WHITE)
		draw_line(Vector2(44,-83),Vector2(11,-51),INK,35)
		draw_line(Vector2(44,-83),Vector2(11,-51),EMBER,28)
		draw_line(Vector2(44,-78),Vector2(11,-46),SUN,12)
