extends RefCounted

const Lightning:=preload("res://lightning_fx.gd")

const DURATION := 5.4
const STRIKE := 1.75
const GOLD := Color("ffbc32")
const LIGHT := Color("fff7ca")


static func draw(b: Node2D,time: float) -> void:
	var t := floorf(time*12)/12
	var lift := smoothstep(0.25,1.4,t)*(1-smoothstep(3.6,4.87,t))
	var split := smoothstep(STRIKE+0.12,2.95,t)
	var settle := smoothstep(4.45,DURATION,t)
	var grip := Vector2(0,-14).lerp(Vector2(42,-122),lift)
	var tilt := lerp_angle(b.start_angle,-PI/2,smoothstep(0,1.4,t))
	tilt = lerp_angle(tilt,b.aim-b.side*0.48,smoothstep(3.6,4.87,t))
	var shaft := Vector2.from_angle(tilt)
	var scale: Vector2 = Vector2(lerpf((shaft*Vector2(1,0.5)).length(),1,lift),1)*b.AXE_SCALE
	var rotation := lerp_angle((shaft*Vector2(1,0.5)).angle(),tilt,lift)
	var head := grip+Vector2.from_angle(rotation)*84*scale.x
	var shock := t-STRIKE
	var glow := smoothstep(0.68,STRIKE,t)
	b.draw_set_transform(Vector2.ZERO,0,Vector2(1,0.28))
	b.draw_circle(Vector2.ZERO,42,Color("08070eb0"))
	if shock>=0 and shock<0.75:
		b.draw_circle(Vector2.ZERO,30+shock*220,Color(GOLD,1-shock/0.75),false,5)
	b.draw_set_transform(Vector2.ZERO)
	for layer in 2:
		if layer==1:
			var frame := roundi(3*lift)*2
			b.draw_texture_rect_region(b.BODY,Rect2(-63,-144,128,148),Rect2(frame*128,0,128,148))
			for side in [-1,1]:
				var eye := Vector2(side*9,-101-[0,2,4,2][frame/2])
				b.draw_circle(eye,11,Color(GOLD,0.26*glow))
				b.draw_circle(eye,5,Color(GOLD,glow))
				b.draw_rect(Rect2(eye-Vector2(3,1),Vector2(6,3)),Color(LIGHT,glow))
			b.draw_set_transform(grip.round(),rotation,scale)
			b.draw_texture(b.HALBERD,Vector2(-42,-34),Color.WHITE.lerp(Color(2,1.6,0.6),glow*(1-split)))
			for hand in [-1,1]:
				b.draw_set_transform((grip+Vector2.from_angle(rotation)*hand*16).round(),rotation,Vector2(hand,1))
				b.draw_texture(b.WING_GRIP,Vector2(-12,-16))
			b.draw_set_transform(Vector2.ZERO)
		if split<=0:
			continue
		for i in 3:
			var angle := -PI/2+i*TAU/3+(t-STRIKE)*1.82
			var orbit := Vector2(0,-107)+Vector2.from_angle(angle)*Vector2(164,73)
			var point := head.lerp(orbit,split)
			var destination: Vector2 = (b.holy_axes.origins[i]-b.position)/b.scale
			point = point.lerp(destination,settle)
			if int(point.y>-107)!=layer:
				continue
			var spin := lerp_angle(-PI/2,angle+PI/2,split)
			spin = lerp_angle(spin,(b.holy_axes.rays[i]*Vector2(1,0.5)).angle(),settle)
			b.draw_circle(point,31,Color(GOLD,0.16))
			b.draw_arc(point,24,0,TAU,24,LIGHT,2)
			b.draw_set_transform(point.round(),spin,Vector2.ONE*lerpf(b.AXE_SCALE,1,split))
			b.draw_texture(b.HALBERD,Vector2(-126,-34),Color(2,1.5,0.5))
			b.draw_set_transform(Vector2.ZERO)
			b.draw_circle(point,7,LIGHT)
	if t<STRIKE:
		b.draw_circle(head,8+glow*23,Color(GOLD,0.35*glow))
		b.draw_circle(head,3+glow*8,Color(LIGHT,glow))
	elif shock<0.58:
		_lightning(b,head,shock)


static func _lightning(b: Node2D,head: Vector2,age: float) -> void:
	var power := 1-smoothstep(0.17,0.58,age)
	var rng := RandomNumberGenerator.new()
	rng.seed = 713+floori(age*12)
	Lightning.strike(b,head,floori(age*12),power,GOLD)
	b.draw_circle(head,36*power,Color(LIGHT,0.42*power))
	b.draw_circle(head,14*power,Color(Color.WHITE,power))
	for i in 16:
		var ray := Vector2.from_angle(i*TAU/16)
		b.draw_line(head+ray*age*135,head+ray*(age*135+rng.randi_range(15,52)),Color(LIGHT,power),3)
	if age<0.08:
		b.draw_rect(Rect2(-2000,-2000,4000,4000),Color(1,0.96,0.74,0.4))
