extends RefCounted

const Lightning:=preload("res://lightning_fx.gd")

const Ground:=preload("res://floor_metric.gd")
const TAKEOFF:=0.48
const LAND:=1.18
const PULSES:=[LAND,LAND+1.05]
const CROSSING:=0.97
const HALF_BAND:=17.0
const CRACK:=LAND+2.10
const BREAK:=CRACK+0.87
const END:=BREAK+1.26
var clock:=0.0
var center:Vector2
var extent:=0.0
var previous_distance:=0.0
var passed:=[false,false]
var side:=1.0
var size:=1.0

func _init(bird) -> void:
	side=bird.mask_side
	size=bird.scale.x
	center=bird.position+Vector2(26*side,14)*size
	previous_distance=Ground.distance(center,bird.player.position)
	for corner in bird.get_parent().court.get_node("Warning").polygon:
		extent=maxf(extent,Ground.distance(center,corner))
	extent+=HALF_BAND*2

func height() -> float:
	var u:=clampf((clock-TAKEOFF)/(LAND-TAKEOFF),0,1)
	return roundf(4*u*(1-u)*92)

# Slow near the blade, then accelerate across the full arena.
func radius(age:float) -> float:
	var u:=clampf(age/CROSSING,0,1)
	return 420*u+(extent-420)*u*u*u*u

func advance(bird,delta:float) -> bool:
	var p=bird.player
	var old:=clock
	var rate:=1.3 if bird.lunge.boost>1 else 1.0
	if old>=BREAK:rate=bird.lunge.recovery_rate()
	clock+=delta*bird.get_parent().court.boss_rate*rate
	var distance:=Ground.distance(center,p.position)
	for i in PULSES.size():
		var age:float=clock-PULSES[i]
		if passed[i] or age<0:continue
		# Sweep both the wave and the moving player between physics ticks.
		if previous_distance>=radius(old-PULSES[i])-HALF_BAND and distance<=radius(age)+HALF_BAND:
			passed[i]=true
			if not p.evaded_boss_attack():p.take_boss_damage(bird,6*bird.lunge.boost)
	previous_distance=distance
	if old<BREAK and clock>=BREAK and not p.evaded_boss_attack():
		p.take_boss_damage(bird,18*bird.lunge.boost)
	return clock>=END

func shake() -> Vector2:
	var t:=clock-BREAK if clock>=BREAK else clock-LAND
	if t<0 or t>0.28:return Vector2.ZERO
	return (Vector2(sin(92*t),cos(117*t))*(1-t/0.28)*(7 if clock>=BREAK else 4)).round()

func floor_fx(layer,debug:bool,danger:Color) -> void:
	for pulse in PULSES:
		var age:float=clock-pulse
		if age<0 or age>CROSSING:continue
		var r:=radius(age)
		layer.draw_set_transform(center,0,Ground.SCALE)
		layer.draw_arc(Vector2.ZERO,maxf(1,r),0,TAU,192,danger if debug else Color("ff102654"),2*HALF_BAND)
		var arc:=PackedVector2Array()
		var tick:=floori(clock*24)
		for i in 193:
			var a:=TAU*(i%192)/192
			var noise:=sin(a*67+tick)*minf(10,r*0.08)
			arc.append(Vector2.from_angle(a)*(r+noise))
		Lightning.stroke(layer,arc,Lightning.RED,8,1)
		for j in 12:
			var k:=(j*16+tick)%192
			Lightning.arc(layer,arc[k],arc[k].normalized()*maxf(0,r-61),j+tick,3,0.85,6)
		layer.draw_set_transform(Vector2.ZERO)
	if clock<LAND:return
	if clock<LAND+0.56:chips(layer,center,clock-LAND,20)
	if clock<CRACK:return
	var heat:=smoothstep(CRACK,BREAK,clock)
	var fade:=1-smoothstep(BREAK+0.38,END,clock)
	var arena=layer.get_node("../Warning").polygon
	if debug and clock<=BREAK:layer.draw_colored_polygon(arena,danger)
	elif clock>=BREAK:layer.draw_colored_polygon(arena,Color(1,0.21,0.08,0.32*maxf(0,1-(clock-BREAK)*4)))
	# Keep the cracks fixed in world space and only draw visible tiles.
	var view:Rect2=layer.get_canvas_transform().affine_inverse()*layer.get_viewport_rect()
	for y in range(floori(view.position.y/64)-1,ceili(view.end.y/64)+1):
		for x in range(floori(view.position.x/128)-1,ceili(view.end.x/128)+1):
			var origin:=Vector2(x*128+32*(y&1),y*64)
			var offset:=sin(x*32.2+y*51.3)
			var line:=PackedVector2Array([origin,origin+Vector2(38,offset*23),origin+Vector2(56,offset*7),origin+Vector2(89,-offset*16),origin+Vector2(128,0)])
			layer.draw_polyline(line,Color(0.07,0.03,0.09,fade),3+heat*8)
			layer.draw_polyline(line,Color(1,heat*0.55,0.08,fade*heat),1+heat*4)
			layer.draw_polyline(PackedVector2Array([origin,line[1],origin+Vector2(26,39),origin+Vector2(32 if y%2==0 else -32,64)]),Color(1,heat*0.28,0.06,fade*heat),3)
			if clock>=BREAK and clock<BREAK+0.56:
				chips(layer,line[1],clock-BREAK,4)

static func chips(layer,at:Vector2,t:float,count:int) -> void:
	var u:=floorf(t*16)/9
	for j in count:
		var dir:=Vector2.from_angle(j*2.4+at.x)*Ground.SCALE
		var foot:=at+dir*(8+u*(42+j%5*12))
		var chip:Vector2=(foot+Vector2.UP*4*u*(1-u)*(22+j%6*6)).round()
		var block:=Vector2(6+j%5,5+j%4)
		layer.draw_rect(Rect2(foot,block*Ground.SCALE),Color("0a081a77"))
		layer.draw_rect(Rect2(chip,block),Color("251f32"))
		layer.draw_rect(Rect2(chip,block-Vector2.ONE*2),Color("68637b"))
		layer.draw_rect(Rect2(chip,Vector2(block.x,2)),Color("ff9a56"))

# The shield follows the airborne sprite, independently of the floor waves.
func aura(bird,origin:Vector2) -> void:
	var tick:=floori(clock*16)
	var pulse:=0.5+0.5*sin(clock*12)
	var span:=Vector2(43,58)*(1+0.05*pulse)
	for layer in 3:
		var ring:=PackedVector2Array()
		for i in 49:
			var a:=TAU*(i%48)/48
			var jitter:=sin(i%48*15.3+tick*3.7+layer)*5
			ring.append((origin+Vector2.from_angle(a)*(span+Vector2.ONE*(jitter+layer*3))).round())
		bird.draw_polyline(ring,Color(1,0.02,0.09,0.11+0.05*pulse),12)
		if layer==0:
			Lightning.stroke(bird,ring,Lightning.RED,4,1)
			for j in 5:
				var i:=(tick*2+j*9)%48
				Lightning.arc(bird,ring[i],ring[(i+7)%48],tick+j,2.5,0.9,10)
		else:
			for j in 4:
				var k:=(tick*3+j*11+layer*7)%42
				bird.draw_polyline(ring.slice(k,k+6),Color("ff3045"),2)
				bird.draw_rect(Rect2(ring[k],Vector2(3,3)),Color("ffe1b9"))

func draw(bird,move,impact:bool) -> void:
	var lift:=height()
	var charge:=smoothstep(0,TAKEOFF,clock)
	var plunge:=smoothstep(LAND-0.14,LAND,clock)
	var pull:=smoothstep(BREAK+0.52,BREAK+0.91,clock)
	var settle:=smoothstep(BREAK+0.91,END,clock)
	var drop:=roundi(2*charge*(1-smoothstep(TAKEOFF,TAKEOFF+0.14,clock))+3*plunge*(1-pull))
	if not impact:aura(bird,Vector2(3*drop*side,-51+3*drop-lift))
	bird.draw_set_transform(Vector2.UP*lift,0,Vector2(side,1))
	bird.draw_texture_rect(move.bodies[drop],Rect2(-55,-104,110,108),false)
	if not impact:
		if clock<LAND:move.draw_charge(bird,drop,clock/LAND)
		elif clock>=CRACK and clock<BREAK:move.draw_charge(bird,drop,(clock-CRACK)/(BREAK-CRACK))
	bird.draw_set_transform(Vector2.ZERO)
	var rest:=Vector2(134*side,52)
	var vertical:=Vector2.DOWN*144
	var ready:=smoothstep(0,TAKEOFF+0.1,clock)
	var vector:=rest.slerp(vertical,ready*(1-settle))
	var grip:=Vector2(6*side,-52).lerp(Vector2(26*side,-130),ready)
	grip.y+=62*plunge*(1-pull)-lift
	grip=grip.lerp(Vector2(6*side,-52),settle)
	# Clip the lower half of the blade at the exact point of entry.
	move.draw_grip(bird,grip,vector,false,minf(146,14-grip.y) if ready==1 and settle==0 else 146)
	if plunge==1 and pull<1:
		bird.draw_line(Vector2(26*side-18,14),Vector2(26*side+18,14),Color("170e1f"),6)
		bird.draw_line(Vector2(26*side-11,13),Vector2(26*side+11,13),Color("ff4630"),2)
