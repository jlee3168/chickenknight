extends Node2D

const Scaling:=preload("res://enemy_scaling.gd")

const Ground := preload("res://floor_metric.gd")
const HP := [3.4,5.1,10.2]
const XP := [10,25,50]
const SPEED := [104*0.88,82*0.88,72*0.88]
const REACH := [43,410,104]
const WIND := [0.46,0.86,0.93]
const ARC := [0.92,0.0,1.81]
const RADII := [11,12,18]
const INK := Color("10111e")
const COLORS := {
 "#":INK,"d":Color("242435"),"s":Color("44465a"),"a":Color("80899a"),
 "l":Color("c2ccd3"),"w":Color("fff6df"),"g":Color("427045"),"G":Color("9cb858"),
 "o":Color("d38a42"),"y":Color("ffda75"),"b":Color("754437"),"r":Color("bd4840")
}
# Each cell is two screen pixels. Separate boots and weapons keep the silhouette
# readable through the small set of walk, windup and strike poses.
const GUARD := [
 "...........#llw#",".........#la##..",".....###las#....","....#awllaas#...",
 "...#alassalla#..","...#s###yy###...","..#sad##d#alll#.","..#dsad##...###.",
 ".#GGggGggg#.....","##ssadggG#la#...","#ala#####alla#..","#ss#salllaass#..",
 "#dg#dsayassdd#..","#ggg#ddsds#d#...","#gg#daoooad#....","###ds#ddd#sd#..."]
const ARCHER := [
 ".#.....#.........","..#a...#w#.......","...#w#..#l#......","....#l###lo##....",
 "..##o#alllwla#...","....#alaaaoyla#..","...#la#llwwllaa#.","...#aa#wr#y###...",
 "..#dsa#lwrbbyyo#.","..#dll#wwll#..#o#","...#la#llw#......","..#ssay#ds##.....",
 "..#al#lla#ala#...","..#ls#salloas#...","..#as#dsaasdd#...","..#dd#daad##.....",
 ".#dsd#ooyoo#.....",".#dd#llasals#....","#ds#sldd#dad#....","#d#sd#dd##dd#...."]
const WARDEN := [
 ".........###..........","......###aaa##........",".....#awlllaas#.......","....#laaalllbbo#......",
 "....#asbbboobbb#......","...#ssbbo#yy###.......","...#dbbboob#aalas#....","....#dbbbbd#..##sa#...",
 "....#sdddbd#....##....","...##aaasss###........","..#allaasssall##......",".#asddsaalllaasa#.....",
 ".#ladsa#aaa#dsas#.....","#as#asa#sds#asa#a#....","#sdsaad#ddd#saads#....","#ssdd##saas##dds##....",
 "#adss#dlwwlas#sd#.....","#sdsd#dsallas#dd#.....","#ddsd#ddsaasd#dd#.....","#dsdd#ddsdsdd#ds#.....",
 "#ddsd#oosoyoo#ss#.....","#dsd#daasssaad#sd#....","#ddd#alsdddsla#dd#....","#sd#asd#ddd#dsa#d#....",
 "#dd#sd#dd#dd#ds#d#....","#d#dd#dsd#dsd#dd##....","##dd#ddd#.#ddd#dd#....","..##sdd#...#dds##.....",
 "...#dd#.....#dd#......","...###.......###......"]
static var sheets: Array[Texture2D] = []
const Motion:=preload("res://mob_motion.gd")
const RUSH:=62.0
const FAN:=0.26
var veteran:=false
var elite:=false
var pattern:=0
var rush:=false
var rush_length:=0.0
var sight_left:=0.0
var clear_path:=false
var fan:=false
var returning:=false
var seen:=false
var raised:=false
var kind := 0
static var violet:Array[Texture2D]=[]

static func raised_sprite(type:int) -> Texture2D:
	if violet.is_empty():
		var palette:={"#":"140c24","d":"321950","s":"602589","a":"a14de0","l":"d992ff","w":"fff0ff","g":"7125ae","G":"d573ff","o":"b456ef","y":"fff7bc","b":"46205b","r":"fc74df"}
		for rows in [GUARD,ARCHER,WARDEN]:
			var image:=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
			for y in rows.size():
				for x in rows[y].length():
					var mark:String=rows[y][x]
					if mark!=".":image.set_pixel(x,y,Color(palette[mark]))
			violet.append(ImageTexture.create_from_image(image))
	return violet[type]

var hp := 0.0
var max_hp := 0.0
var attack_damage := 0.0
var attack_rate := 1.0
var walk_speed := 0.0
var thorn_delay:=0.0
var recoil := Vector2.ZERO
const FALL := 0.45
const FADE_START := FALL + 1.35
const FADE_END := FADE_START + 0.45
var facing := 1
var age := 0.0
var step := 0.0
var walk_phase:=0.0
var swing_area:=PackedVector2Array()
var hurt := 0.0
var aim := 0.0
var struck := false
enum Mode { ARRIVE, WALK, LOAD, SWING, REST }
var mode := Mode.ARRIVE

static func prepare_sprites() -> void:
	if sheets.is_empty():
		Motion.prepare([GUARD,ARCHER,WARDEN],COLORS,sheets)

func setup(type: int,point: Vector2) -> void:
	prepare_sprites()
	kind=type
	hp=HP[kind]
	max_hp=hp
	position=point
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	step=randf()*TAU
	walk_phase=step/TAU

func scale_for(stage: int,minute: int) -> void:
	var next_hp:=float(HP[kind])*Scaling.health(stage,minute)*(1.5 if elite else 1.0)
	hp=hp*next_hp/max_hp
	max_hp=next_hp
	attack_damage=[7,9,16][kind]*Scaling.damage(stage,minute)
	attack_rate=Scaling.attack_speed(stage,minute)
	walk_speed=SPEED[kind]*Scaling.movement(stage,minute)


func prepare_descent(region:int,slot:int) -> void:
	veteran=true
	pattern=slot%2
	# Late regions already compound HP by 1.5 per region.
	max_hp*=1.4-0.05*(region-1)
	hp=max_hp

func wind_time() -> float:
	if returning:return 0.52
	if rush:return 0.65
	return WIND[kind]

func begin_attack(distance:float) -> void:
	pattern+=1
	returning=false
	rush=veteran and kind==0 and distance>REACH[0]
	rush_length=clampf(distance-20,0,RUSH) if rush else 0.0
	fan=veteran and kind==1 and pattern%2==0
	enter(Mode.LOAD)

func take_hit(amount: float,source: Vector2,push_scale:=1.0,bleed:=false,lethal:=false) -> void:
	var old_bar:=roundi(24.0*hp/max_hp)
	if lethal:amount=hp
	hp=maxf(0,hp-amount)
	if hp<0.00001:
		hp=0
	if bleed and hp>0:
		if old_bar!=roundi(24.0*hp/max_hp):queue_redraw()
		return
	if push_scale==0 and hp<=0:
		facing=-1 if position.x>source.x else 1
		recoil=Vector2.ZERO
		hurt=0
		age=0
		z_index=0
		queue_redraw()
		return
	if push_scale==0 and hp>0:
		if hurt<=0 or old_bar!=roundi(24.0*hp/max_hp):queue_redraw()
		# A status tick can't cancel an ongoing knockback or restart its travel.
		if recoil.is_zero_approx():hurt=0.12
		return
	var changed:=hp==0 or hurt<=0 or old_bar!=roundi(24.0*hp/max_hp)
	var away:=((position-source)/Ground.SCALE).normalized()
	if away.is_zero_approx():
		away=Vector2.LEFT*facing
	recoil=away*Ground.SCALE*(6 if kind==2 else 9)*get_parent().player.knockback*push_scale
	hurt=0.12
	if hp==0:
		facing=-1 if away.x>0 else 1
		age=0
		z_index=0
	if changed:queue_redraw()


func _flinch(delta: float) -> void:
	var fraction:=minf(1,delta/hurt)
	if recoil.is_zero_approx():
		hurt=maxf(0,hurt-delta)
		if hurt<=0:queue_redraw()
		return
	var court=get_parent().court
	var dest:=position+recoil*fraction
	position=court.descent.layout.slide(position,dest) if court.descent.visible else court.constrain(dest)
	recoil*=1-fraction
	hurt=maxf(0,hurt-delta)
	# The pose clock is frozen while flinching. Moving the node already
	# translates the cached drawing, so only redraw when the tint changes.
	if hurt<=0:queue_redraw()


func fall(delta: float) -> bool:
	if hurt>0:
		_flinch(delta)
	# Interleave pose changes for bodies that fell in the same combat tick.
	var old:=floori(age*12+walk_phase)
	age+=delta
	if floori(age*12+walk_phase)!=old and (age<FALL+0.5 or age>=FADE_START):
		queue_redraw()
	return age>=FADE_END


func _draw_fall() -> void:
	var t:=floorf(age*12+walk_phase)/12
	var pitch:=smoothstep(0.06,FALL,t)
	var body:=raised_sprite(kind) if raised else sheets[kind]
	var h:=body.get_height()*2
	var bounce:=sin(PI*clampf((t-FALL)/0.22,0,1))*4
	modulate.a=1-smoothstep(FADE_START,FADE_END,t)
	draw_set_transform(Vector2(-facing*h*0.35*pitch,0),0,Vector2(1,0.32))
	Motion.disc(self,Vector2.ZERO,12+pitch*h*0.34,Color("0a091490"))
	var root:=Vector2(facing*6*pitch,-4-bounce)
	draw_set_transform(root,-facing*PI*0.5*pitch,Vector2(facing,1))
	var tint:=Color("ff8073") if t<0.12 else Color.WHITE.lerp(Color("9291a6"),pitch)
	draw_texture_rect(body,Rect2(-body.get_width(),-h,body.get_width()*2,h),false,tint)
	if get_parent().fallen.size()>48:return
	for leg in [-1,1]:
		Motion.fill(self,Rect2(leg*5-3,-3,7,7),INK)
		Motion.fill(self,Rect2(leg*5-2,0,5,2),COLORS.a)
	draw_set_transform(Vector2.ZERO)
	var dust:=clampf((t-FALL)/0.36,0,1)
	if dust>0 and dust<1:
		for i in 7:
			var point:=Vector2((i-3)*10*dust-facing*h*0.35,-sin(PI*dust)*(4+i%3*3))
			Motion.fill(self,Rect2(point.round(),Vector2(4,3)),Color(0.84,0.78,0.69,1-dust))


func box() -> Rect2:
	var w: float=RADII[kind]
	return Rect2(-w,-w*2,2*w,2*w+3)

func overlaps(arc: PackedVector2Array) -> bool:
	if mode==Mode.ARRIVE or hp<=0:
		return false
	# A point strictly inside guarantees overlap. Only clip the box
	# polygon for edge hits where the feet are outside the sector.
	if Geometry2D.is_point_in_polygon(global_position,arc):return true
	var r:=box()
	var corners:=PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
	return not Geometry2D.intersect_polygons(arc,global_transform*corners).is_empty()

func sector() -> PackedVector2Array:
	var points:=PackedVector2Array([Vector2.ZERO])
	for j in 29:
		var a: float=aim+ARC[kind]*(j/14.0-1)
		points.append(Vector2.from_angle(a)*Ground.SCALE*REACH[kind])
	return points

func enter(next: Mode) -> void:
	mode=next
	if next==Mode.SWING:swing_area=PackedVector2Array()
	age=0
	queue_redraw()

func _check_melee(waves) -> void:
	if kind==1 or struck:return
	var local:=to_local(waves.player.global_position)
	if local.length_squared()>REACH[kind]*REACH[kind]:return
	if swing_area.is_empty():swing_area=sector()
	if Geometry2D.is_point_in_polygon(local,swing_area):
		if waves.court.descent.visible and not waves.court.descent.layout.clear_line(position,waves.player.position):return
		struck=true
		waves.damage(attack_damage,self)

func advance(waves,delta: float,on_screen: bool) -> void:
	if delta<=0:return
	if hurt>0:
		_flinch(delta)
		return
	var walking:=mode==Mode.WALK or mode==Mode.ARRIVE
	var prev:=age
	age+=delta if walking else delta*attack_rate*waves.attack_speed
	var target:Vector2=waves.chase_target
	var ruins=waves.court.descent
	if ruins.visible:
		if ruins.room==ruins.R.NEST:target=ruins.target
		if ruins.room==ruins.R.GOLD and Ground.distance(target,position)<200:target=ruins.bound(position+(position-target).normalized()*160)
	var gap:Vector2=(target-position)/Ground.SCALE
	var layer:=0 if position.y<waves.player.position.y else 2
	if z_index!=layer:z_index=layer
	if on_screen:
		# Spread synchronized packs across frames while preserving strike timing.
		if mode==Mode.WALK:
			if floori(prev*10+walk_phase)!=floori(age*10+walk_phase):queue_redraw()
		elif mode==Mode.LOAD:
			var frames:=6.0/wind_time()
			if floori(prev*frames)!=floori(age*frames):
				queue_redraw()
		elif mode==Mode.SWING:
			if prev<0.13 and floori(prev*24)!=floori(age*24):queue_redraw()
		elif mode==Mode.REST:
			if prev<0.47 and floori(prev*15)!=floori(age*15):queue_redraw()
		elif floori(prev*10)!=floori(age*10) or (prev<0.36 and age>=0.36):
			queue_redraw()
	match mode:
		Mode.ARRIVE:
			if age>=0.72:
				enter(Mode.WALK)
		Mode.WALK:
			facing=-1 if gap.x<0 else 1
			step+=delta*10*walk_speed/SPEED[kind]
			var dist:=gap.length()
			var reach:float=REACH[kind]*scale.x*0.8
			if veteran and kind==0:reach+=RUSH
			# Stagger distant sight checks. Always retest at attack range.
			if ruins.visible:
				sight_left-=delta
				if sight_left<=0 or dist<reach:
					clear_path=ruins.layout.clear_line(position,target)
					sight_left=0.06+0.01*(get_index()%4)
			var clear:bool=not ruins.visible or clear_path
			if clear and dist<reach:
				aim=gap.angle()
				begin_attack(dist)
			else:
				if not clear:gap=(ruins.layout.waypoint(position,target)-position)/Ground.SCALE
				var dest:Vector2=position+(gap.limit_length(walk_speed*delta) if ruins.visible else gap.normalized()*walk_speed*delta*waves.move_rate)*Ground.SCALE
				if ruins.visible:
					position=ruins.layout.slide(position,dest)
					if position.distance_squared_to(dest)>0.01:sight_left=0
				else:position=waves.court.constrain(dest)
		Mode.LOAD:
			if kind==1 and age<0.58:
				var next_aim:=gap.angle()
				if on_screen and next_aim!=aim:queue_redraw()
				aim=next_aim
				facing=-1 if gap.x<0 else 1
			if age>=wind_time():
				struck=false
				if kind==1:
					waves.fire(position,aim,attack_damage,self)
					if fan:
						for side in [-1,1]:waves.fire(position,aim+FAN*side,attack_damage,self)
				enter(Mode.SWING)
		Mode.SWING:
			if rush:
				var before:=clampf((age-delta*attack_rate)/0.15,0,1)
				var advance_by:=rush_length*(clampf(age/0.15,0,1)-before)
				var to:=position+Vector2.from_angle(aim)*Ground.SCALE*advance_by
				position=waves.court.descent.layout.slide(position,to) if ruins.visible else waves.court.constrain(to)
			_check_melee(waves)
			if age>=0.18:
				if veteran and kind==2 and not returning and pattern%2==0:
					returning=true
					aim=gap.angle()
					facing=-1 if gap.x<0 else 1
					enter(Mode.LOAD)
				else:enter(Mode.REST)
		Mode.REST:
			if age>=(1.55 if kind==1 else 0.95):
				enter(Mode.WALK)
	

var attack_warnings:=true

func _draw() -> void:
	var waves=get_parent()
	if not waves.active and not raised:
		return
	if hp<=0:
		_draw_fall()
		return
	var dev: bool=waves.court.get_node("Owl").dev_mode
	var body:=raised_sprite(kind) if raised else sheets[kind]
	var height:=body.get_height()*2+6
	var tick:=floori(age*10)
	if elite:
		var crest:=Vector2(0,-height-11)
		for j in [-1,0,1]:Motion.fill(self,Rect2(crest+Vector2(j*4,-2*abs(j)),Vector2(3,5+2*abs(j))),Color("ffbd50"))
	var loading:=mode==Mode.LOAD
	var swing:=mode==Mode.SWING
	var charge:=clampf(age/wind_time(),0,1) if loading else 0.0
	draw_set_transform(Vector2.ZERO,0,Ground.SCALE)
	Motion.disc(self,Vector2.ZERO,RADII[kind]+4,Color("0c091b99"))
	if mode==Mode.ARRIVE:
		draw_texture_rect_region(Motion.atlas,Rect2(-19,-19,38,38),Rect2(214,0,38,38),Color("c781fa"))
		for j in 6:
			var pos:=Vector2.from_angle(j*TAU/6+tick*0.18)*18
			Motion.fill(self,Rect2(pos-Vector2(2,2),Vector2(4,4)),Color("ffedbd"))
		if raised:
			# Reveal the sprite from the head down, clipping at the summoning circle.
			var rows:=roundi(body.get_height()*smoothstep(0.1,0.66,age))
			draw_set_transform(Vector2.ZERO,0,Vector2(facing,1))
			if rows>0:
				draw_texture_rect_region(body,Rect2(-body.get_width(),-rows*2,body.get_width()*2,rows*2),Rect2(0,0,body.get_width(),rows))
			for j in 7:
				var phase:=fposmod(age*1.7+j/7.0,1.0)
				var mist:=Vector2(roundf(sin(2.4*j)*15),-roundf(phase*32))
				draw_rect(Rect2(mist,Vector2(2,4)),Color("d285ff",1-phase))
			return
		if age<0.36:
			return
	draw_set_transform(Vector2.ZERO)
	if attack_warnings and waves.debug_visible and (loading or swing):
		if kind!=1:
			var area:=sector()
			if rush and loading:
				var offset:=Vector2.from_angle(aim)*Ground.SCALE*rush_length
				area=Geometry2D.convex_hull(area+(Transform2D(0,offset)*area))
			draw_colored_polygon(area,Color(1,0.04,0.09,0.65 if swing else 0.32))
		elif loading:
			for j in ([-1,0,1] if fan else [0]):
				draw_line(Vector2.ZERO,Vector2.from_angle(aim+j*FAN)*Ground.SCALE*720,Color("ff5844aa"),2)
	if mode in [Mode.LOAD,Mode.SWING,Mode.REST]:
		Motion.pose(self,body,height,charge)
		_draw_bar(dev,height)
		return
	var stride:=roundi(sin(step)*2) if mode==Mode.WALK else 0
	var bob:=absi(stride)+roundi(charge*3)
	
	draw_set_transform(Vector2.ZERO,0,Vector2(facing,1))
	for side in [-1,1]:
		var foot:=Vector2(side*(5 if kind!=2 else 8)+stride*side,-4-maxi(0,stride*side))
		Motion.fill(self,Rect2(foot-Vector2(3,6),Vector2(9,10)),INK)
		Motion.fill(self,Rect2(foot-Vector2(1,4),Vector2(5,6)),COLORS.s)
		Motion.fill(self,Rect2(foot+Vector2(1,1),Vector2(4,2)),COLORS.o)
	var tint:=Color("ff8178") if hurt>0 else Color.WHITE
	draw_texture_rect(body,Rect2(-body.get_width(),-height+bob,body.get_width()*2,height-6),false,tint)
	Motion.idle(self,Vector2(0,-height*0.42+bob))
	_draw_bar(dev,height)

func status_height() -> float:
	return sheets[kind].get_height()*2+18

func _draw_bar(dev:bool,height:int) -> void:
	draw_set_transform(Vector2.ZERO)
	if dev:
		draw_rect(box(),Color("ff58dc"),false,1)
		draw_set_transform(Vector2.ZERO,0,Ground.SCALE)
		draw_circle(Vector2.ZERO,RADII[kind],Color("51faff"),false,1)
		draw_set_transform(Vector2.ZERO)
	var bar:=Rect2(-13,-height-7,26,4)
	Motion.fill(self,bar,INK)
	Motion.fill(self,Rect2(bar.position+Vector2.ONE,Vector2(roundf(24.0*hp/max_hp),2)),Color("f85c55"))
