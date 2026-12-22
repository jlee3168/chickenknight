extends "res://avian_storm.gd"

const ZOOM:=0.69
const LIFE:=1.65
const HALF:=13.0
var focus:Vector2
var limit:Vector2
var heading:=0.0
var trails:Array[Dictionary]=[]
var elapsed:=0.0
# Distribute each salvo across the playable area inside the locked camera.
func storm(bird,pass_number:int) -> void:
	var court=bird.get_parent().court
	var span:=limit-Vector2(38,34)
	var radius:float=RADIUS*bird.scale.x
	var spots:Array[Vector2]=[]
	if pass_number%2==1:spots.append(bird.player.position)
	for i in 9:
		var cell:=Vector2(i%3-1,floori(i/3.0)-1)
		var phase:=pass_number*2.4+i*4.1
		var at:=focus+(cell+Vector2(sin(phase),cos(phase*1.7))*0.42)*span*0.67
		if court.constrain(at).distance_to(at)>0.1:continue
		var clear:=true
		for other in spots:
			if Ground.distance(at,other)<radius*2.5:
				clear=false
				break
		if clear:spots.append(at)
	for i in spots.size():
		strikes.append({"at":spots[i],"radius":radius,"age":-WARNING-0.075*(i%3)})

func _init(bird) -> void:
	focus=bird.player.position.round()+Vector2.UP*38
	limit=bird.get_viewport_rect().size/(2*ZOOM)-Vector2(56,82)
	heading=((bird.player.position-bird.position)/Ground.SCALE).angle()

func bound(p:Vector2) -> Vector2:
	return focus+(p-focus).clamp(-limit+Vector2(38,34),limit-Vector2(38,34))

# Intersect each ray with the locked view and the diamond-shaped arena.
func reach(court,at:Vector2,ray:Vector2) -> float:
	var distance:=375.0
	var grid:Transform2D=court.FLOOR.affine_inverse()
	for k in 2:
		var pos:Vector2=at-focus if k==0 else grid*at
		var v:Vector2=ray if k==0 else grid.basis_xform(ray)
		var edge:Vector2=limit if k==0 else Vector2.ONE*court.arena_limit
		for i in 2:
			if absf(v[i])>0.00001:
				distance=minf(distance,(signf(v[i])*edge[i]-pos[i])/v[i])
	return maxf(0,distance)

# Snapshot once per teleport. The lane stays fixed through windup and travel.
func teleport(bird,move) -> void:
	var angle:float=heading+(move.rush-1)*TAU*2/5
	var target:Vector2=bird.player.position
	var ray:=Vector2.from_angle(angle)*Ground.SCALE
	var court=bird.get_parent().court
	var a:=reach(court,target,-ray)
	var b:=reach(court,target,ray)
	# A tangent through a corner can clip both ends of the cut.
	if a+b<90:
		ray=((target-court.FLOOR.origin)/Ground.SCALE).normalized()*Ground.SCALE
		a=reach(court,target,-ray)
		b=reach(court,target,ray)
	if a<b and a<100:
		ray=-ray
		var swap:=a
		a=b
		b=swap
	move.start=target-ray*a
	move.axis=ray/Ground.SCALE
	move.length=a+b
	if absf(ray.x)>0.01:bird.mask_side=signf(ray.x)
	bird.position=move.start
	storm(bird,move.rush)

func leave(move) -> void:
	trails.append({"from":move.start,"to":move.point(move.length),"age":0.0,"hit":false})

func advance(bird,dt:float) -> void:
	elapsed+=dt
	advance_storm(bird,dt)
	if bird.player.health<=0:return
	var p=bird.player
	for line in trails:
		line.age+=dt
		if line.hit or line.age<0.19 or line.age>=LIFE:continue
		var foot:Vector2=p.position/Ground.SCALE
		var near:=Geometry2D.get_closest_point_to_segment(foot,line.from/Ground.SCALE,line.to/Ground.SCALE)
		if foot.distance_to(near)<=HALF*bird.scale.x:
			line.hit=true
			if not p.evaded_boss_attack():p.take_boss_damage(bird,4*bird.lunge.boost)
	if not trails.is_empty() and trails[0].age>=LIFE:trails.pop_front()

func draw(layer,move,debug:bool,danger:Color) -> void:
	for line in trails:
		var fade:=1-smoothstep(LIFE-0.18,LIFE,line.age)
		if line.hit:fade*=0.25
		var normal:Vector2=((line.to-line.from)/Ground.SCALE).normalized().orthogonal()*Ground.SCALE
		var rim:Vector2=normal*HALF*move.size
		var color:=Color(1,0.06,0.1,0.3*fade)
		if debug and not line.hit and line.age>=0.19:color=danger
		layer.draw_colored_polygon(PackedVector2Array([line.from-rim,line.to-rim,line.to+rim,line.from+rim]),color)
		Lightning.arc(layer,line.from,line.to,floori(line.age*16),4.0,fade)
	draw_storm(layer)
	if move.phase==move.Phase.BOW or move.phase==move.Phase.DASH:
		var tick:=floori(elapsed*18)
		var charging:bool=move.phase==move.Phase.BOW
		var heat:=smoothstep(0,move.bow_duration(),move.time) if charging else 1.0
		move.strip(layer,move.travel,move.length,move.LANE,danger if debug else Color(1,0.05,0.13,0.14+0.26*heat))
		layer.draw_line(move.point(move.travel),move.point(move.length),Color("ff4d56").lerp(Color("fff1ce"),heat),2)
		if charging and move.time<0.26:
			Lightning.strike(layer,move.start,tick,1-smoothstep(0.04,0.26,move.time))
		if not charging:
			Lightning.arc(layer,move.start,move.point(move.travel),tick,7)
		elif heat>0.45:
			Lightning.arc(layer,move.start,move.point(move.length),tick,3,heat)
