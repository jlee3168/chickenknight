extends RefCounted

const Lightning:=preload("res://lightning_fx.gd")

const Art:=preload("res://avian_art.gd")
const Clock:=preload("res://pose_clock.gd")
static var palm:ImageTexture
static var feet:Array[ImageTexture]=[]

static func prepare() -> void:
	if palm:return
	var img:=Image.create(11,11,false,Image.FORMAT_RGBA8)
	Art._paint(img,[
		"....xx.x...",
		".xx.xwxwx.x",
		".xwxmxlmxxl",
		"..xmlmlmmlx",
		"x.xlsmsmsx.",
		"xlxmlmlmsx.",
		".xlsmmmsdx.",
		"..xmsssdx..",
		"...xrrrbx..",
		"...xllmmx..",
		"....xxxx...",
	],Vector2i.ZERO,false)
	palm=ImageTexture.create_from_image(img)
	for step in [0,1,2,-1,-2]:
		feet.append(Art.pose(null,Vector4i.ZERO,step))

static func stance(bird,move,impact:bool,glow:float) -> void:
	prepare()
	var step:int=bird.STRIDE[Clock.frame(bird.drag_tick)%bird.STRIDE.size()] if bird.dragging else 0
	bird.draw_texture_rect(feet[step],Rect2(-35,-104,192,124),false)
	if not impact and glow>0:move.draw_charge(bird,0,glow)

static func orbit(side:float,t:float) -> Vector2:
	return Vector2(side*(79+9*sin(t)), -94+10*cos(t))

static func tilt(side:float,t:float) -> float:
	return PI/2-side*(1.12+0.16*sin(t))

static func arc(bird,start:Vector2,end:Vector2,bend:float,tick:int) -> void:
	Lightning.arc(bird,start,end,tick,3.5,1.0,bend)

# A short wrist flick followed by a quiet return to the hip.
static func gesture(bird,move,hilt:Vector2,blade:Vector2) -> void:
	var u:=0.0
	var stroke:=Vector2(-24,-4)
	var side:float=bird.mask_side
	var lift:=0.0
	var t:float=move.time*bird.get_parent().court.boss_rate
	if move.rupture:
		lift=move.rupture.height()
		u=(move.rupture.clock-move.FloorBreak.LAND+0.22)/0.34
		stroke=Vector2(-5,25)
	elif move.combo:
		u=move.combo.progress()
		if move.combo.index==1:side=-side
		if move.combo.index==2:stroke=Vector2(-5,24)
	elif move.phase==move.Phase.SPIN:
		u=(t-move.WIND)/move.SWEEP
	elif move.phase==move.Phase.SLICE:
		u=t/move.RISE
		stroke=Vector2(4,-24)
	guide(bird,hilt,blade,side,u,stroke,lift)

static func guide(bird,hilt:Vector2,blade:Vector2,side:float,u:float,stroke:Vector2,lift:=0.0) -> void:
	prepare()
	var impact:bool=bird.get_parent().court.impact_frame
	var step:=roundf(clampf(u,0,1)*10)/10
	var flick:=smoothstep(0.1,0.55,step)
	var weight:=smoothstep(0,0.25,step)*(1-smoothstep(0.6,1,step))
	for s in [-1,1]:
		var pos:=Vector2(37*s,-39-lift)
		if s!=side or weight==0:
			bird.draw_texture_rect(bird.lunge.resting_fist,Rect2(pos-Vector2(9,7),Vector2(18,14)),false)
			continue
		var motion:=stroke*Vector2(side,1)
		pos+=((Vector2(4*side,-14)+motion*(flick-0.35))*weight).round()
		if not impact:
			arc(bird,pos,hilt+blade.normalized()*16,side*9,Clock.frame(bird.age))
			if step>=0.2 and step<=0.6:
				bird.draw_line(pos-motion*flick,pos,Color(1,0.16,0.12,0.52),4)
		bird.draw_set_transform(pos,side*(0.45-flick)*weight,Vector2(s,1))
		bird.draw_texture_rect(palm,Rect2(-11,-11,22,22),false)
		bird.draw_set_transform(Vector2.ZERO)

static func idle(bird,move,impact:bool) -> void:
	stance(bird,move,impact,1)
	var t:=Clock.sample(move.time)*3.2
	var side:float=bird.mask_side
	move.draw_grip(bird,orbit(side,t),Vector2.from_angle(tilt(side,t))*144)
