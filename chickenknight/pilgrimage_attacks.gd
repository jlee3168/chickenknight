extends RefCounted

const Arms:=preload("res://pilgrimage_arms.gd")
const G:=preload("res://floor_metric.gd")
enum {CUT,THRUST,CHOP,VAULT,WHIRL}
enum {STYLE,CONTACT,END,STEP,ANGLE}
# Three light strikes, charged release and technique. Time is measured on the
# weapon's own clock. The sign of the half-angle selects the swing direction.
const MOVES:=[
	[[CUT,0.09,0.29,11,-0.84],[CUT,0.10,0.30,9,0.95],[THRUST,0.16,0.46,22,0.52],
	 [THRUST,0.14,0.60,33,0.64],[CUT,0.17,0.53,76,-1.04]],
	[[CUT,0.13,0.36,12,1.04],[CUT,0.15,0.40,10,-1.16],[THRUST,0.20,0.53,20,0.60],
	 [CUT,0.21,0.76,22,1.48],[THRUST,0.21,0.64,48,0.28]],
	[[CUT,0.19,0.45,14,1.30],[CUT,0.21,0.48,13,-1.37],[CHOP,0.30,0.64,19,0.87],
	 [CHOP,0.27,0.90,23,0.96],[CUT,0.29,0.78,29,1.78]],
	[[THRUST,0.12,0.35,13,0.34],[THRUST,0.14,0.37,15,0.40],[CUT,0.21,0.56,8,-1.20],
	 [THRUST,0.19,0.73,28,0.42],[VAULT,0.34,0.77,68,0.36]],
	[[CUT,0.17,0.41,10,-1.16],[CHOP,0.21,0.47,14,0.81],[CUT,0.25,0.62,18,1.63],
	 [CUT,0.25,0.84,19,-1.77],[WHIRL,0.35,0.83,12,PI]]
]
const HEAVY:=3
const SKILL:=4
const FINISHERS:=[2,SKILL,2,HEAVY,1]
const WEIGHT:=[0.55,1.0,1.65,0.85,1.35]
const REST:=[0.44,0.74,-0.96,0.19,0.86]

var move:Array
var id:=0
var weapon:=0
var weight:=1.0
var pull:=0.0
var drive:=0.0
var settle:=0.0
var lift:=0.0
var turn:=0.0
var lean:=0.0
var bob:=0.0
var body:=Vector2.ZERO
var hand:=Vector2.ZERO
var buckler:=Vector2.ZERO
var sparks:Array[Vector2]=[]

func select(index:int,attack:int):
	weapon=index
	id=attack
	move=MOVES[index][attack]
	weight=WEIGHT[index]*(1.32 if id==HEAVY else 1.1 if id==SKILL or id==2 else 1.0)
	sparks.clear()

func active(t)->bool:
	return t.state in [t.State.LIGHT,t.State.CHARGE,t.State.HEAVY,t.State.SKILL,t.State.CRITICAL]

func step_at(time:float)->float:
	var wind:float=move[CONTACT]
	var launch:=0.12 if move[STYLE]==VAULT else 0.28 if move[STYLE]==WHIRL else 0.48
	return move[STEP]*smoothstep(wind*launch,wind,time)

func sample(t):
	var charging:bool=t.state==t.State.CHARGE
	var wind:float=move[CONTACT] if charging else t.wind
	var age:float=t.time-wind
	var sign_side:=1.0 if t.aim.x>=0 else -1.0
	var release:=minf(wind*0.62,0.065+weight*0.027)
	var follow:=0.058+weight*0.039
	if move[STYLE]==WHIRL:
		release=0.17
		follow=0.17
	settle=0 if charging else smoothstep(follow+0.025,t.duration-wind,age)
	drive=0 if charging else smoothstep(-release,0,age)
	pull=smoothstep(0,0.21,t.time) if charging else smoothstep(0,wind-release,t.time)
	if t.state==t.State.HEAVY:pull=maxf(pull,smoothstep(0,0.21,t.charge*1.1))
	var windup:=pull*(1-drive)
	var strike:=drive*(1-settle)
	var sweep:=0.5*smoothstep(-release,0,age) if age<0 else 0.5+0.5*smoothstep(0,follow,age)
	if charging:sweep=0
	turn=lerpf(REST[weapon],move[ANGLE]*(2*sweep-1),pull*(1-settle))
	lean=(-0.12*windup+0.23*strike)*weight
	lift=0
	bob=0
	match move[STYLE]:
		THRUST,VAULT:
			turn=lerpf(REST[weapon],-0.09*windup,pull*(1-settle))
			lean=-0.14*windup+0.32*strike
			bob=3*windup+2*strike
			if move[STYLE]==VAULT:
				lift=21*sin(PI*smoothstep(0.04,wind,t.time))
				turn+=0.44*lift/21
		CHOP:
			turn=lerpf(REST[weapon],-1.88*windup+0.34*smoothstep(0,follow,age),pull*(1-settle))
			if charging:turn=lerpf(REST[weapon],-1.88,pull)
			bob=-3*windup+4*strike
		WHIRL:
			turn=lerpf(REST[weapon],PI*(2*sweep-1),pull)
			turn=lerp_angle(turn,REST[weapon],settle)
			bob=3*sin(sweep*PI)
		CUT:
			bob=2*windup+strike
			if weapon==0 and id==SKILL:
				lean=0.45*strike+0.20*windup
				bob=4*(strike+windup)
	turn*=sign_side
	lean*=t.aim.x
	body=t.aim*G.SCALE*(4*strike-3*windup)+Vector2.DOWN*(bob-lift)
	var forward:Vector2=t.aim*G.SCALE
	hand=body+t.aim.rotated(turn)*G.SCALE*10
	if move[STYLE] in [THRUST,VAULT]:
		hand+=forward*((8 if weapon==3 else 4)*strike-6*windup)
	if move[STYLE]==CHOP:
		hand+=(Vector2.UP*4+forward*7)*windup
	buckler=body+Vector2(-sign_side*6,2)+forward*(6*windup-2*strike)

func pose(t,run:Sprite2D):
	sample(t)
	var frame:=0
	if drive>0.75:frame=3 if settle<0.55 else 0
	elif pull>0.36:frame=4 if move[STYLE]!=CHOP else 1
	if id==1:frame=(frame+4)%8
	run.frame=(t.p.FRAMES_PER_DIRECTION if t.p.facing_right else 0)+frame
	run.rotation=lean
	run.position=(Vector2(0,-16)+body).round()
	if lift>0:t.p.get_node("Shadow").scale=Vector2.ONE*(1-lift/46)

func contact(at:Vector2)->float:
	sparks.append(at)
	return 0.018+0.026*weight

func effects(c:Node2D,t):
	var age:float=t.time-t.wind
	var fade:=1-smoothstep(0,0.16+0.035*weight,age)
	if fade<=0:return
	var ink:Color=Arms.TINT[weapon]
	for at in sparks:
		c.draw_set_transform(at)
		for i in 6:
			var v:=Vector2.from_angle(t.aim.angle()+i*TAU/6+0.33)
			var end:=v*(4+(1-fade)*(14+i*2)*weight)
			c.draw_line(end,end+v*(2+6*fade),Color(ink if i%2 else Color.WHITE,fade),2)
		if age<0.055:c.draw_line(Vector2(-7,7),Vector2(7,-7),Color.WHITE,2)
	if move[STYLE] in [CHOP,VAULT]:
		c.draw_set_transform(t.p.position+t.aim*G.SCALE*t.gear.length,0,G.SCALE)
		c.draw_arc(Vector2.ZERO,7+27*(1-fade),0,TAU,22,Color(ink,fade*0.52),2)
		for j in 6:
			var dust:=Vector2.from_angle(j*TAU/6)*(8+22*(1-fade))
			dust.y-=sin(PI*fade)*12
			c.draw_rect(Rect2(dust,Vector2(3,5)),Color(0.9,0.76,0.53,fade))

func trail(c:Node2D,t,root:Vector2,ray:Vector2):
	var age:float=t.time-t.wind
	if age< -0.06 or age>0.20:return
	var fade:float=smoothstep(-0.06,0,age)*(1-smoothstep(0.035,0.20,age))
	var ink:Color=Arms.TINT[weapon]
	var radius:float=t.reach()
	var forward:Vector2=t.aim*G.SCALE
	c.draw_set_transform(root)
	if move[STYLE] in [THRUST,VAULT,CHOP]:
		var tip:=forward*radius
		var normal:=forward.normalized().orthogonal()*4*weight
		var back:=forward*18
		if move[STYLE]==CHOP:
			back=tip*0.42+Vector2.UP*47
			normal=(tip-back).normalized().orthogonal()*10
		c.draw_colored_polygon([back-normal,tip,back+normal],Color(ink,fade*0.43))
		c.draw_line(back,tip,Color("fff9df",fade),2)
		return
	# Taper the wake along the actual sweep. Never draw a full attack sector.
	var span:float=move[ANGLE]*(1 if t.aim.x>=0 else -1)
	var sweep:=clampf(1+turn/span,0,2)
	for j in 16:
		var u:=j/16.0
		var a:=turn-span*minf(sweep,1.25)*u
		var b:=turn-span*minf(sweep,1.25)*(u+1.0/16)
		var edge:=ray.rotated(a-turn)*G.SCALE*radius
		var next:=ray.rotated(b-turn)*G.SCALE*radius
		c.draw_line(edge,next,Color(ink,fade*0.44*(1-u)),(1-u)*8*weight)
		c.draw_line(edge,next,Color("fff9e6",fade*(1-u)),2)

func draw(c:Node2D,t,root:Vector2):
	var ray:Vector2=t.aim.rotated(turn)
	var v:=ray*G.SCALE
	if t.state==t.State.CHARGE:
		c.draw_set_transform(root,0,G.SCALE)
		c.draw_arc(Vector2.ZERO,28,-PI/2,-PI/2+TAU*t.charge,32,Arms.TINT[weapon],2)
	elif t.state!=t.State.CRITICAL:
		trail(c,t,root,ray)
		if t.landed:effects(c,t)
	c.draw_set_transform(Vector2.ZERO)
	var grip:=(root+hand).round()
	var shoulder:=(root+body+Vector2.DOWN*2).round()
	c.draw_line(shoulder,grip,Color("b57232"),5)
	c.draw_line(shoulder,grip,Color("ffdd72"),3)
	Arms.wield(c,weapon,grip,v.angle(),t.gear.length*lerpf(0.72,1.0,v.length()))
	c.draw_rect(Rect2(grip-Vector2(2,2),Vector2(4,5)),Color("cb8033"))
	c.draw_rect(Rect2(grip-Vector2(2,2),Vector2(4,3)),Color("fff2ac"))
	if weapon==1:
		c.draw_texture(Arms.sprite(5),(root+buckler).round()-Vector2(7,7))
