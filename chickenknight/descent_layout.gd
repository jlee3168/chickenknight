extends RefCounted

# Integer tile centres in courtyard floor coordinates. One tile spans 96 x 48 px.
const AXES:=[Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]
const PAD:=Vector2(0.16,0.16)
var floor_transform:Transform2D
var inverse:Transform2D
var tiles:={}
var props:={}
var pillars:={}
var pillar_cells:={}
var ground:={}
var gates:Array[Vector2]=[]
var entry:Vector2
var extent:Vector2i
var route:={}
var goal:=Vector2i.MAX
var art_seed:int
var spawns:Array[Vector2]=[]
var shape:int

func world(cell:Vector2i) -> Vector2:return floor_transform*Vector2(cell)
func cell_at(at:Vector2) -> Vector2i:return Vector2i((inverse*at).round())

func generate(basis:Transform2D,run_seed:int,region:int,room:int,path:int,total:int,theme:=0) -> void:
	floor_transform=basis
	inverse=basis.affine_inverse()
	art_seed=hash([run_seed,region,room,path,theme,"masonry"])
	var rng:=RandomNumberGenerator.new()
	rng.seed=art_seed
	tiles.clear()
	props.clear()
	ground.clear()
	spawns.clear()
	gates.clear()
	route.clear()
	goal=Vector2i.MAX
	var w:=rng.randi_range(9,16)
	var h:=rng.randi_range(9,16)
	extent=Vector2i(w,h)
	# A branch changes the footprint as well as its decoration.
	shape=rng.randi_range(0,11)
	var cut:=rng.randi_range(2,4)
	var lean:=rng.randf_range(0.23,0.54)
	var a:=rng.randi_range(3,5)
	var b:=rng.randi_range(3,5)
	var s:=1 if rng.randi()%2 else -1
	var start:=Vector2i(a+1,b+1) if shape==1 else Vector2i(a-1,b-1)
	if shape!=1:start=Vector2i(rng.randi_range(1,a),rng.randi_range(1,b))
	var exits:=[Vector2i(-w,rng.randi_range(1-b,b-1)),Vector2i(rng.randi_range(1-a,a-1),-h)]
	if shape==2:exits[1].x=a+3
	if shape==4:exits[1].x=-s*(a+2)
	entry=world(start)
	for e in exits:gates.append(world(e))
	for x in range(-w,w+1):
		for y in range(-h,h+1):
			var u:=absi(x)
			var v:=absi(y)
			var q:=Vector2i(x,y)
			match shape:
				0: # Cruciform court
					if u>a and v>b:continue
				1: # Cloister with an open well
					if u+v>w+h-a or (u<a and v<b and u+v<a+b-2):continue
				2: # Two halls joined by a bridge
					if u<=a and v>b:continue
					if u+v>w+h-3:continue
				3: # Stepped terraces
					if u+v>maxi(w,h)+b or (x*s>a and y< -b):continue
				4: # Offset twin transepts
					if (x*s< -a and y>b) or (x*s>a and y< -b):continue
					if v>b and u<3:continue
				5: # Crescent keep with an open southern bay
					if u+v>w+h-cut or (u<a and y>1):continue
				6: # A chain of lozenge-shaped halls
					if absi(u-a-2)+v>a+b+1 and v>b and u>2:continue
				7: # Four wells around a central crossing
					if absi(u-w/2)+absi(v-h/2)<cut:continue
				8: # Clipped corners and alternating side chapels
					if u+v>maxi(w,h)+cut and mini(u,v)>2:continue
					if u>a and v>b and (x*y*s)>0:continue
				9: # Winding causeway crossing a nave
					if absf(y-s*sin(x*lean)*b)>b and u>a:continue
				10: # Twin diagonals
					if absf(float(u)/w-float(v)/h)>lean and u>a and v>b:continue
					if mini(u,v)>cut and maxi(u,v)<cut+3:continue
				11: # Vault with opposing arcades
					if u+v>w+h-cut:continue
					if u>=a and u<=a+2 and v>=2 and v<h-cut:continue
			tiles[q]=true
	# Cut a few irregular bays into the outer walls.
	for j in rng.randi_range(2,7):
		var edge:=Vector2i(rng.randi_range(-w,w),h*s) if j%2 else Vector2i(w*s,rng.randi_range(-h,h))
		var depth:=rng.randi_range(2,4)
		for x in range(-depth,depth+1):
			for y in range(-depth,depth+1):
				if absi(x)+absi(y)<=depth:tiles.erase(edge+Vector2i(x,y))
		s=-s
	# Reserve full landings even where the stair or balcony cuts a corner.
	for anchor:Vector2i in [start,exits[0],exits[1]]:
		for x in range(-2,3):
			for y in range(-2,3):
				var q:=anchor+Vector2i(x,y)
				if absi(q.x)<=w and absi(q.y)<=h:tiles[q]=true
	ground=tiles.duplicate()
	build_routes(start)
	for exit_cell:Vector2i in exits:
		if route.has(exit_cell):continue
		# Reconnect isolated landings with a broad stair to the nearest hall.
		var dest:=start
		for q:Vector2i in route:
			if q.distance_squared_to(exit_cell)<dest.distance_squared_to(exit_cell):dest=q
		var cursor:=exit_cell
		while cursor!=dest:
			for dx in range(-2,3):
				for dy in range(-2,3):
					var cell:=cursor+Vector2i(dx,dy)
					if absi(cell.x)<=w and absi(cell.y)<=h:tiles[cell]=true
			var gap:=dest-cursor
			cursor+=Vector2i(signi(gap.x),0) if absi(gap.x)>absi(gap.y) else Vector2i(0,signi(gap.y))
	ground=tiles.duplicate()
	goal=Vector2i.MAX
	var density:=rng.randi_range(17,30)
	# Thick gaps and colonnades stay passable even for the largest guards.
	for attempt in 180:
		if props.size()>=tiles.size()/density:break
		var q:=Vector2i(rng.randi_range(1-w,w-1),rng.randi_range(1-h,h-1))
		if q.distance_to(start)<2.7 or q.distance_to(exits[0])<3 or q.distance_to(exits[1])<3:continue
		var clear:=true
		for x in range(-1,2):
			for y in range(-1,2):
				if not ground.has(q+Vector2i(x,y)):clear=false
		if not clear:continue
		var kind:=rng.randi_range(0,3)
		props[q]=kind
		ground.erase(q)
		if kind==3:
			var next:Vector2i=q+AXES[rng.randi()%4]
			if next.distance_to(start)>2.5 and next.distance_to(exits[0])>2 and next.distance_to(exits[1])>2:
				ground.erase(next)
				props[next]=kind
	# A flood from the landing also rejects any disconnected edge tile.
	build_routes(start)
	if not route.has(exits[0]) or not route.has(exits[1]):
		props.clear()
		ground=tiles.duplicate()
		goal=Vector2i.MAX
		build_routes(start)
	for q in ground.keys():
		if not route.has(q):
			tiles.erase(q)
			ground.erase(q)
	# Reserve a reachable third arch before placing perimeter colliders.
	var third:=entry
	var separation:=-1.0
	for q:Vector2i in ground:
		if tiles.has(q+Vector2i.UP):continue
		var at:=world(q)
		var dist:=minf(at.distance_to(gates[0]),at.distance_to(gates[1]))+rng.randf_range(-110,110)-maxf(0,at.y)*0.45
		if q.distance_to(start)<4:continue
		if dist>separation:
			third=at
			separation=dist
	gates.append(third)
	exits.append(cell_at(third))
	pillars.clear()
	pillar_cells.clear()
	for cell:Vector2i in props:
		if props[cell]<2:_pillar(Vector2(cell),44.0/96.0)
	for cell:Vector2i in tiles:
		if (cell.x+cell.y)%3!=0 or world(cell) in gates:continue
		for dir:Vector2i in [Vector2i.LEFT,Vector2i.UP]:
			if not tiles.has(cell+dir):_pillar(Vector2(cell)+Vector2(dir)*0.5,0.22)
	var choices:=ground.keys()
	for j in total:
		var best:=-1
		var score:=-INF
		for k in 32:
			var idx:=rng.randi_range(0,choices.size()-1)
			var q:Vector2i=choices[idx]
			var gap:=q.distance_to(start)
			if gap<3.6 or q in exits:continue
			var rating:=rng.randf()*2-absf(gap-(5 if j<3 else 10))*0.55
			for loc in spawns:
				if q.distance_to(cell_at(loc))<2.1:rating-=10
			if rating>score:
				score=rating
				best=idx
		if best<0:
			for idx in choices.size():
				if choices[idx].distance_to(start)>=4 and choices[idx] not in exits:
					best=idx
					break
		spawns.append(world(choices.pop_at(best)))

func build_routes(target:Vector2i) -> void:
	if goal==target:return
	goal=target
	route={target:target}
	var queue:=[target]
	var head:=0
	while head<queue.size():
		var q:Vector2i=queue[head]
		head+=1
		for d:Vector2i in AXES:
			var next:=q+d
			if ground.has(next) and not route.has(next):
				route[next]=q
				queue.append(next)

# Index the padded bases once so movement only tests nearby stonework.
func _pillar(center:Vector2,half:float) -> void:
	var box:=Rect2(center-Vector2.ONE*half,Vector2.ONE*half*2)
	pillars[center]=box
	var padded:=box.grow(PAD.x)
	for x in range(roundi(padded.position.x),roundi(padded.end.x)+1):
		for y in range(roundi(padded.position.y),roundi(padded.end.y)+1):
			var cell:=Vector2i(x,y)
			if not pillar_cells.has(cell):pillar_cells[cell]=[]
			pillar_cells[cell].append(padded)

func draw_hitboxes(canvas:Node2D) -> void:
	for box:Rect2 in pillars.values():
		var points:=floor_transform*PackedVector2Array([box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)])
		canvas.draw_colored_polygon(points,Color("47dfff44"))
		points.append(points[0])
		canvas.draw_polyline(points,Color("7ceaff"),2)

func _floor(q:Vector2i) -> bool:
	return ground.has(q) or props.get(q,2)<2

func fits(q:Vector2) -> bool:
	var center:=Vector2i(q.round())
	if not ground.has(center):return false
	if pillar_cells.has(center):
		for box:Rect2 in pillar_cells[center]:
			if box.has_point(q):return false
	var lo:=Vector2i((q-PAD).round())
	var hi:=Vector2i((q+PAD).round())
	return lo==hi or (_floor(lo) and _floor(hi) and _floor(Vector2i(lo.x,hi.y)) and _floor(Vector2i(hi.x,lo.y)))

func bound(at:Vector2) -> Vector2:
	var local:=inverse*at
	if fits(local):return at
	var closest:=Vector2.ZERO
	var best:=INF
	for cell:Vector2i in ground:
		var centre:=Vector2(cell)
		var candidate:=centre+(local-centre).clampf(-0.33,0.33)
		if not fits(candidate):candidate=centre
		var dist:=candidate.distance_squared_to(local)
		if dist<best:
			best=dist
			closest=candidate
	return floor_transform*closest

# Sweep from the previous feet position, including dashes and knockback.
func slide(at:Vector2,to:Vector2) -> Vector2:
	var q:=inverse*at
	var diff:Vector2=inverse*to-q
	var steps:=maxi(1,ceili(diff.length()/0.1))
	var step:=diff/steps
	for j in steps:
		if fits(q+step):
			q+=step
		else:
			if fits(q+Vector2(step.x,0)):q.x+=step.x
			if fits(q+Vector2(0,step.y)):q.y+=step.y
	return floor_transform*q

func clear_line(at:Vector2,to:Vector2) -> bool:
	var q:=inverse*at
	var delta:Vector2=inverse*to-q
	var steps:=maxi(1,ceili(delta.length()*6))
	for j in range(1,steps+1):
		if not fits(q+delta*(float(j)/steps)):return false
	return true

func waypoint(at:Vector2,to:Vector2) -> Vector2:
	var start:=cell_at(at)
	var end:=cell_at(to)
	if start==end:return to
	build_routes(end)
	var next:Vector2i=route.get(start,start)
	if clear_line(at,world(next)):return world(next)
	return world(start)

func shatter(at:Vector2):
	var tile:=cell_at(at)
	if props.get(tile,2)>=2:return
	props.erase(tile)
	ground[tile]=true
	var box:Rect2=pillars[Vector2(tile)]
	pillars.erase(Vector2(tile))
	for boxes in pillar_cells.values():boxes.erase(box.grow(PAD.x))
	goal=Vector2i.MAX
