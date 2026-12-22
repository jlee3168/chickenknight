extends "res://falcon_roundhouse.gd"

enum Kind { PIN, HIP_THROW, TAKEDOWN }
const REQUIRED:=6
const HOLD_TIME:=1.35
var kind:=Kind.PIN
var release:=-1.0
var taps:=0
var hold_time:=0.0
var held:=false
var prompt:CanvasLayer
var label:Label
var slam:=1.33
var pinning:=false
var player_local:=Vector2.ZERO
var grip:=0.0

func begin(b) -> void:
	super.begin(b)
	var court=b.get_parent().court
	var limit:float=court.ARENA_LIMIT-1.8
	var grid:Vector2=court.FLOOR.affine_inverse()*origin
	plant=court.FLOOR*grid.clampf(-limit,limit)
	contact=plant+Vector2.RIGHT*side*45*b.scale.x
	landing=plant+Vector2.RIGHT*side*(126 if kind==Kind.PIN else -112 if kind==Kind.HIP_THROW else 107)*b.scale.x
	if kind!=Kind.PIN:
		slam=0.64 if kind==Kind.HIP_THROW else 0.49
		b.falcon.next_turn()
	else:
		prompt=CanvasLayer.new()
		prompt.layer=12
		court.add_child(prompt)
		label=Label.new()
		prompt.add_child(label)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",17)
		label.add_theme_color_override("font_color",Color("ffe1a1"))
		var panel:=StyleBoxFlat.new()
		panel.bg_color=Color("130f1ef5")
		panel.border_color=Color("bd8955")
		panel.set_border_width_all(2)
		label.add_theme_stylebox_override("normal",panel)
		label.size=Vector2(324,64)
		label.position=(court.get_viewport_rect().size*Vector2(0.5,0.85)-label.size*0.5).round()
		label.hide()

func _meter() -> void:
	var progress:=REQUIRED if hold_time>=HOLD_TIME else maxi(taps,floori(REQUIRED*hold_time/HOLD_TIME))
	if progress>=REQUIRED:
		pinning=false
		release=time
		label.text="BREAK FREE!"
		return
	label.text="TAP OR HOLD  "+KeyboardOnly.hint("[ E ]","[ Y ]")+"   •   ESCAPE THE PIN\n"+"◆".repeat(progress)+"·".repeat(REQUIRED-progress)

func key(event:InputEventKey) -> void:
	if not pinning or event.echo:return
	if not event.pressed:
		held=false
	elif not held:
		held=true
		taps+=1
		_meter()

func escape_input() -> bool:
	if held or Input.is_physical_key_pressed(KEY_E):return true
	# The controller translates each Y press into a complete key tap.
	for pad in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(pad,JOY_BUTTON_Y):return true
	return false

func advance(b,delta:float) -> void:
	var f=b.falcon
	var p=b.player
	var sprite=p.get_node("Standing")
	var old:=time
	time+=delta
	var t:=Clock.sample(time)
	var scale:float=b.scale.x
	var wind:=smoothstep(0,slam*0.33,time)
	b.position=start.lerp(plant,wind)
	var lift:=smoothstep(slam*0.3,slam*0.71,time)
	var fall:=smoothstep(slam*0.74,slam,time)
	var angle:=0.0
	var height:=0.0
	var point:=contact
	grip=wind
	if kind==Kind.HIP_THROW:
		point=contact.lerp(landing,smoothstep(0.19,slam,time))
		height=78*sin(PI*smoothstep(0.19,slam,time))
		angle=-side*PI*1.5*lift
	else:
		height=(118 if kind==Kind.PIN else 35)*lift*(1-fall)
		point.x-=side*36*scale*lift*(1-fall)
		point+=Vector2(side*53,22)*scale*fall
		angle=side*PI*(lift+0.5*fall)
	var tilt:=smoothstep(slam*0.69,slam,t) if kind!=Kind.HIP_THROW else 0.0
	if kind!=Kind.PIN and time>=slam and release<0:release=slam
	if kind==Kind.PIN and time>=slam+0.28 and release<0:
		pinning=true
		label.show()
		if escape_input():hold_time=minf(HOLD_TIME,hold_time+delta)
		else:hold_time=0.0
		_meter()
		point.x+=sin(t*29)*minf(5,taps*0.6)
	var escape:=0.0
	if release>=0:
		escape=smoothstep(0,0.46,time-release)
		point=point.lerp(landing,escape)
		height+=32*sin(PI*escape)
		angle*=1-escape
		tilt*=1-escape
		grip*=1-escape
	f.rotation=side*tilt*1.45
	f.position=Vector2(-side*27*tilt,(-8*tilt+12*sin(PI*lift)))*scale
	p.position=origin.lerp(point,wind)
	sprite.position.y=-18-roundf(height*scale)
	sprite.rotation=snappedf(angle,PI/8)
	p.get_node("Shadow").scale=Vector2.ONE*(1-0.55*height/118)
	p.z_index=0 if tilt>0.75 else 3
	f.z_index=2 if tilt>0.75 else 0
	player_local=f.to_local(sprite.global_position)
	if tilt>0.5:player_local.y+=17*tilt
	if Clock.frame(old)!=Clock.frame(time):f.queue_redraw()
	if release>=0 and time-release>=0.55:
		finish(b)
		if kind!=Kind.PIN:p.take_boss_damage(b,9 if kind==Kind.HIP_THROW else 12)

func draw_impact(f) -> void:
	var age:=Clock.sample(time)-slam
	if age<0 or age>0.5:return
	var center:Vector2=f.to_local(plant)
	f.draw_set_transform(center,-f.rotation*f.facing)
	for j in 16:
		var ray:=Vector2.from_angle(j*2.4)
		var at:=ray*Vector2(1,0.38)*(32+age*(105+j%4*27))
		at.y-=95*age*(0.5-age)*(1+j%3)
		f.draw_rect(Rect2(at.round(),Vector2(6,5)*(1-age*1.6)),f.BUFF if j%3==0 else f.RIM)

func camera(cam:Camera2D) -> void:
	var focus:=smoothstep(0,0.5,time)*(1-smoothstep(0,0.55,time-release) if release>=0 else 1.0)
	cam.zoom*=1+0.58*focus
	if time>=slam and time<slam+0.22:
		cam.position.y+=(-1 if int((time-slam)*38)%2 else 1)*6*(1-(time-slam)/0.22)

func finish(b) -> void:
	if prompt:
		prompt.hide()
		prompt.queue_free()
	b.falcon.z_index=0
	b.falcon.rotation=0
	b.falcon.position=Vector2.ZERO
	super.finish(b)
