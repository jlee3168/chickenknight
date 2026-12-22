extends RefCounted

const Lightning:=preload("res://lightning_fx.gd")

const Ground:=preload("res://floor_metric.gd")
const SHOUT:=1.02
const END:=2.50
var time:=0.0
var radius:=0.0
var voice:AudioStreamPlayer
var old_z:int
static var cry:AudioStreamWAV

# A sharp rising whistle breaking into a raspy, descending raptor call.
static func make_cry() -> AudioStreamWAV:
	var sample:=AudioStreamWAV.new()
	sample.mix_rate=22050
	sample.format=AudioStreamWAV.FORMAT_16_BITS
	var rate:=sample.mix_rate
	var data:=PackedByteArray()
	var count:=roundi(rate*1.43)
	data.resize(count*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=731
	var phase:=0.0
	var rasp:=0.0
	var jitter:=0.0
	var echo:=roundi(rate*0.117)
	for i in count:
		var t:=float(i)/rate
		var fall:=smoothstep(0.09,1.17,t)
		var grit:=smoothstep(0.07,0.32,t)
		jitter=lerpf(jitter,rng.randf_range(-1,1),0.065)
		var hz:=1050+804*smoothstep(0,0.085,t)-1090*fall
		hz+=46*sin(41*t+sin(28*t))+23*sin(99*t)+jitter*(90+370*grit)
		phase+=TAU*hz/rate
		rasp+=TAU*(97+47*sin(16*t)+38*jitter)/rate
		var tone:=sin(phase)+0.46*sin(2*phase+0.48*sin(rasp))+0.22*sin(3*phase)
		tone+=grit*(0.44*sin(phase*0.5)+0.38*sin(phase*1.5+sin(rasp)))
		var envelope:=smoothstep(0,0.018,t)*(1-smoothstep(0.68,1.22,t))
		var signal_level:=envelope*tone*(0.78+0.18*sin(rasp)+0.1*jitter)
		var pcm:=roundi(7200*signal_level)
		if i>=echo:pcm+=roundi(0.17*data.decode_s16((i-echo)*2))
		data.encode_s16(i*2,clampi(pcm,-32768,32767))
	sample.data=data
	return sample

func begin(bird) -> void:
	var court=bird.get_parent().court
	var p=bird.player
	old_z=bird.z_index
	bird.z_index=6
	bird.dragging=false
	bird.flash=0
	bird.self_modulate=Color.WHITE
	p.set_physics_process(false)
	p.slash_left=0
	p.get_node("Slash").queue_redraw()
	p.get_node("Hitbox").hide()
	p.move(Vector2.ZERO,0)
	court.get_node("HUD").hide()
	for corner in court.get_node("Warning").polygon:
		radius=maxf(radius,Ground.distance(bird.position,corner))
	if not cry:cry=make_cry()
	voice=AudioStreamPlayer.new()
	voice.stream=cry
	bird.add_child(voice)

func advance(bird,delta:float) -> void:
	if time<SHOUT and time+delta>=SHOUT:voice.play()
	time+=delta
	bird.lunge.time=time
	bird.queue_redraw()
	if time>=END:finish(bird)

func finish(bird) -> void:
	voice.stop()
	voice.queue_free()
	var court=bird.get_parent().court
	bird.player.set_physics_process(true)
	bird.player.get_node("Hitbox").visible=court.get_node("Owl").dev_mode
	court.get_node("HUD").show()
	bird.z_index=old_z
	bird.lunge.cinematic=null
	bird.lunge.boost=1.2
	bird.lunge.enter(bird.lunge.Phase.WALK)
	bird.queue_redraw()

func camera(bird,cam:Camera2D) -> void:
	var weight:=smoothstep(0,0.32,time)*(1-smoothstep(END-0.56,END,time))
	var zoom:=lerpf(1.55,0.76,smoothstep(SHOUT-0.05,SHOUT+0.44,time))
	cam.zoom=cam.zoom.lerp(Vector2.ONE*zoom,weight)
	cam.position=cam.position.lerp(bird.position+Vector2.UP*48,weight).round()
	var t:=time-SHOUT
	if t>=0:cam.position+=(Vector2(sin(97*t),cos(122*t))*5*maxf(0,1-t/0.32)).round()

func draw(bird,_impact:bool) -> void:
	var move=bird.lunge
	var t:=time-SHOUT
	var drop:=roundi(3*smoothstep(0,0.32,time)*(1-smoothstep(-0.12,0,t)))
	var charge:=smoothstep(0.32,SHOUT,time)
	var side:float=bird.mask_side
	pulse(bird,t,radius/bird.scale.x)
	bird.draw_set_transform(Vector2.ZERO,0,Vector2(side,1))
	bird.draw_texture_rect(move.bodies[drop],Rect2(-55,-104,110,108),false)
	if charge>0 and t<0.60:move.draw_charge(bird,drop,charge)
	if t>=0 and t<0.46:
		var jaw:=roundf(sin(PI*t/0.46)*7)
		bird.draw_rect(Rect2(-4,-74,8,4+jaw),Color("170e1f"))
		bird.draw_rect(Rect2(-3,-72+jaw,6,3),Color("e5a036"))
		for s in [-1,1]:
			for j in 3:
				var ray:=Vector2.from_angle((j-1)*0.43)*Vector2(s,1)
				var base:=Vector2(0,-69)+ray*(17+t*58)
				bird.draw_line(base,base+ray*(16-j*3),Color("ffbe9c"),2)
	bird.draw_set_transform(Vector2.ZERO)
	move.draw_grip(bird,Vector2(6*side,-52+drop*7),Vector2(134*side,52-drop*7),true)

static func pulse(bird,t:float,radius:float) -> void:
	var frame:=floori(t*16)
	if t>=0 and t<=1.24:
		var u:=clampf(t/1.24,0,1)
		var r:float=(32+radius*u*u*u)
		var points:=PackedVector2Array()
		for i in 129:
			var a:=TAU*(i%128)/128
			var jitter:=sin(a*39+frame)*8+sin(a*65-frame*5)*6
			points.append(Vector2.from_angle(a)*Ground.SCALE*(r+jitter))
		var fade:=1-smoothstep(0.87,1,u)
		Lightning.stroke(bird,points,Lightning.RED,8,fade)
		for i in 15:
			var ray:=Vector2.from_angle(TAU*i/15)
			var tail:=minf(r*0.73,65+34*sin(i*11.7+frame*0.5))
			Lightning.arc(bird,points[roundi(128*i/15.0)],ray*Ground.SCALE*(r-tail),frame+i,3,fade,9*sin(i*3.4))
