extends RefCounted

const Art:=preload("res://magpie_art.gd")
const Ground:=preload("res://floor_metric.gd")
enum { HEADS, TAILS, FAKE, DOUBLE, TRIPLE, EDGE, LOADED, LUCKY, INTEREST, FRENZY }
const LABELS:=["Heads","Tails","Counterfeit","Double Down","Triple Down","On Edge","Loaded Coin","Lucky Break","Compound Interest","Bankruptcy flurry"]
const SILVER:=Color("c7e3ee")
var mode:=HEADS
var rng:=RandomNumberGenerator.new()
var bank:=0
var count:=1
var index:=0
var face:=true
var landing:=Vector2.ZERO
var last_flip:=0.0

func begin(m,forced:int) -> void:
	var pool:=[HEADS,HEADS,TAILS,TAILS,LUCKY]
	if m.stakes>=1:pool.append_array([FAKE,FAKE,DOUBLE,DOUBLE])
	if m.stakes>=2:pool.append_array([EDGE,EDGE,LOADED,TRIPLE,TRIPLE])
	mode=forced if forced>=0 else pool[rng.randi_range(0,pool.size()-1)]
	if forced<0 and m.broke:mode=HEADS
	face=mode in [HEADS,LOADED] or (mode!=TAILS and rng.randi_range(0,1)==1)
	count=2 if mode==DOUBLE else 3 if mode==TRIPLE else 5 if mode in [INTEREST,FRENZY] else 1
	if forced<0 and bank>0:
		mode=INTEREST
		count=mini(5,count+bank)
	bank=0
	index=0
	last_flip=0
	m.remaining=count
	m.next=0.94
	m.shield_until=1.28 if mode==FAKE else m.next

func puzzled(m) -> bool:
	return m.state==m.TOSS and mode==EDGE and index>0 and m.time<1.82

func stunned(m) -> bool:
	return m.state==m.TOSS and mode==LUCKY and index>0

func red_eye(m) -> bool:
	return m.state==m.TOSS and mode==FAKE and m.time>=0.75 and m.time<1.28

func strike(m,c) -> void:
	var court=c.get_parent().court
	if mode==FAKE and index==0 and m.time<1.28:
		m.next=1.28
		return
	if index>0 or mode==FAKE:face=not face
	last_flip=m.time
	index+=1
	m.remaining-=1
	var direction:=Vector2.RIGHT if face else Vector2.LEFT
	landing=court.constrain(c.position+Vector2(-m.side*52,12))
	if mode==LUCKY:
		m.next=m.time+1.65
		if not court.gauntlet:
			court.house.show()
			court.house.drops.append(court.house.outside(landing,12))
			court.house.queue_redraw()
		return
	if mode==EDGE:
		var aim:Vector2=((c.player.position-landing)/Ground.SCALE).normalized()
		if aim.is_zero_approx():aim=direction
		m.warning(m.ROLLER,landing,aim,0.92,32*c.scale.x,11)
		var h:Dictionary=m.hazards.back()
		h.bounces=0
		h.finish=INF
		h.center=(court.FLOOR.affine_inverse()*landing).clampf(-court.arena_limit+4,court.arena_limit-4)
		return
	var delay:=maxf(0.47,0.94-0.15*(index-1))
	if mode==FAKE:delay=0.53
	if mode==FRENZY:delay=0.74
	m.warning(m.ALL if mode==LOADED else m.HALF,Vector2.ZERO,direction,delay,0,12)
	m.hazards[-1].flip=index
	m.next+=0.39 if mode==FRENZY else delay+0.07

# A local diamond keeps all three rebounds near the fight, even in the huge arena.
func roll(h:Dictionary,court,dt:float) -> void:
	var inverse:Transform2D=court.FLOOR.affine_inverse()
	var point:Vector2=inverse*h.at-h.center
	var velocity:Vector2=inverse*(h.axis*Ground.SCALE)
	point+=velocity*dt*735
	for i in 2:
		if absf(point[i])>4 and point[i]*velocity[i]>0:
			velocity[i]*=-1
			point[i]=signf(point[i])*8-point[i]
			if h.bounces<3:
				h.bounces+=1
				h.spent=false
				if h.bounces==3:h.finish=h.age+0.33
	h.at=court.FLOOR*(h.center+point)
	h.axis=(court.FLOOR*velocity)/Ground.SCALE

static func emblem(layer,at:Vector2,crown:bool,scale:float) -> void:
	layer.draw_set_transform(at,0,Vector2.ONE*scale)
	if crown:
		layer.draw_colored_polygon(PackedVector2Array([Vector2(-12,-7),Vector2(-5,-2),Vector2(0,-11),Vector2(5,-2),Vector2(12,-7),Vector2(9,6),Vector2(-9,6)]),Art.Gold)
		layer.draw_line(Vector2(-9,9),Vector2(9,9),Art.Ivory,2)
		layer.draw_circle(Vector2.ZERO,2,Art.Red)
	else:
		layer.draw_colored_polygon(PackedVector2Array([Vector2(-7,6),Vector2(-6,-3),Vector2(1,-10),Vector2(10,-12),Vector2(8,-4),Vector2(3,-2),Vector2(7,-2),Vector2(2,4)]),SILVER)
		layer.draw_line(Vector2(-11,11),Vector2(6,-7),Art.Ink,2)
	layer.draw_set_transform(Vector2.ZERO)

static func disc(layer,at:Vector2,heads:bool,spin:float,r:float) -> void:
	var k:=maxf(0.15,absf(cos(spin)))
	layer.draw_set_transform(at,0,Vector2(k,1))
	layer.draw_circle(Vector2.ZERO,r+2,Art.Ink)
	layer.draw_circle(Vector2.ZERO,r,Art.Gold if heads else SILVER)
	layer.draw_circle(Vector2.ZERO,r-3,Art.Plum)
	layer.draw_circle(Vector2.ZERO,r-5,Art.Ivory,false,1)
	layer.draw_set_transform(Vector2.ZERO)
	if k>0.68:emblem(layer,at,heads,r/20*k)

func actor(m,c) -> void:
	var t:float=m.time
	if puzzled(m):
		var at:=Vector2(14,-116+roundf(sin(t*10)*3))
		c.draw_polyline([at+Vector2(-7,-4),at+Vector2(-7,-9),at+Vector2(6,-9),at+Vector2(6,0),at+Vector2(0,4),at+Vector2(0,8)],Art.Ivory,4)
		c.draw_rect(Rect2(at+Vector2(-2,12),Vector2(5,5)),Art.Gold)
		return
	if stunned(m):
		for i in 3:
			var angle:=t*5+i*TAU/3
			Art.coin(c,Vector2(29*cos(angle),-94+8*sin(angle)),angle,6)
		for i in 12:
			var v:=Vector2.from_angle(i*TAU/12)
			var u:=clampf((t-last_flip)*1.6,0,1)
			c.draw_rect(Rect2(Vector2(0,-117)+v*80*u+Vector2.DOWN*94*u*u,Vector2(6,6)),Color(Art.Gold,1-u))
		return
	if mode==EDGE and index>0:return
	var u:=minf(1,t/0.94)
	var spin:=PI*5*(1-u)*(1-u)
	var at:=Vector2(0,-115-64*4*u*(1-u))
	if mode==EDGE:at=at.lerp((landing-c.position)/c.scale+Vector2.UP*30,smoothstep(0.68,0.94,t))
	if red_eye(m):spin=PI*smoothstep(1.02,1.28,t)
	if index>0 and count>1:spin=PI*(1-smoothstep(0,0.25,t-last_flip))
	if mode==EDGE:spin+=PI*0.5*smoothstep(0.68,0.94,t)
	disc(c,at,face if mode==LOADED or cos(spin)>=0 else not face,spin,26)

# The next impact takes priority over a newer coin still in the air.
func banner(m,h) -> void:
	var alarm:=Color("ff8378")
	var good:=Color("86ffbc")
	if m.state==m.TOSS and index==0:
		if red_eye(m):
			h._wave_title("Counterfeit",m.time-0.75,0.53,"Watch the reversal!",alarm)
		else:
			h._wave_title("Coin Toss",m.time,0.94,"Crown left    ·    Feather right",Art.Ivory)
		return
	if stunned(m):
		h._wave_title("Lucky Break",m.time-last_flip,1.95,"Magpie stunned   ·   Attack!",good)
		return
	for hazard in m.hazards:
		if hazard.kind==m.ROLLER:
			var detail:="It landed on edge!" if puzzled(m) else "Ricochets   %d / 3"%hazard.bounces
			h._wave_title("On Edge",minf(m.time-last_flip,1.0),1.5,detail,Art.Ivory)
			return
		if hazard.kind not in [m.HALF,m.ALL] or hazard.age>=0:continue
		var age:float=hazard.delay+hazard.age
		var crown:bool=hazard.axis.x>0
		var loaded:bool=hazard.kind==m.ALL
		var flips:=3 if m.state==m.PANIC else count
		var detail:="Crown   ·   LEFT" if crown else "Feather   ·   RIGHT"
		if flips>1:detail+="    %d / %d"%[hazard.flip,flips]
		if loaded:detail="Both sides   ·   DASH!"
		var title:="Loaded Coin" if loaded else "Heads" if crown else "Tails"
		# Hold the call through impact, even during rapid overlapping flips.
		h._wave_title(title,age+0.07,hazard.delay+0.21,detail,alarm if loaded else good)
		for side in [-1,1]:
			var at:=Vector2(h.size.x/2+side*149,h.size.y*0.25)
			var wins:bool=not loaded and (side<0)==crown
			var radius:=21.0 if wins or loaded else 15.0
			h.draw_circle(at,radius+5,good if wins else alarm,false,2)
			disc(h,at,side<0 or loaded,0,radius)
		return
