extends RefCounted

const Lightning:=preload("res://lightning_fx.gd")

const Ground:=preload("res://floor_metric.gd")
const RANGE:=780.0
const SPEED:=515.0
const HALF:=11.0
var waves:Array[Dictionary]=[]

func emit(bird,axis:Vector2,arc:float,reach:float) -> void:
	waves.append({"at":bird.position,"axis":axis,"arc":arc,"radius":reach*bird.scale.x,"age":0.0,"hit":false})

func advance(bird,delta:float) -> void:
	var p=bird.player
	var dt:float=delta*bird.get_parent().court.boss_rate
	for wave in waves:
		var old:float=wave.radius
		wave.radius+=SPEED*dt
		wave.age+=dt
		if wave.hit:continue
		var delta_pos:Vector2=(p.position-wave.at)/Ground.SCALE
		var distance:=delta_pos.length()
		if distance<old-HALF or distance>wave.radius+HALF:continue
		if absf(wave.axis.angle_to(delta_pos))>wave.arc:continue
		wave.hit=true
		if not p.evaded_boss_attack():p.take_boss_damage(bird,5*bird.lunge.boost)
	while not waves.is_empty() and waves[0].age*SPEED>=RANGE:waves.pop_front()

func draw(layer,debug:bool,danger:Color) -> void:
	for wave in waves:
		var a:float=wave.axis.angle()
		var r:float=wave.radius
		var alpha:=1.0-0.7*smoothstep(RANGE-110,RANGE,wave.age*SPEED)
		layer.draw_set_transform(wave.at,0,Ground.SCALE)
		var start:float=a-wave.arc
		var end:float=a+wave.arc
		layer.draw_arc(Vector2.ZERO,r,start,end,128,danger if debug and not wave.hit else Color(1,0.04,0.12,0.34*alpha),HALF*2)
		layer.draw_arc(Vector2.ZERO,r,start,end,128,Color(1,0.06,0.13,alpha),9)
		layer.draw_arc(Vector2.ZERO,r+3,start,end,128,Color(1,0.86,0.78,alpha),3)
		for j in 13:
			var theta:=lerpf(start,end,j/13.0)
			var depth:=14+sin(j*43+wave.age*25)*8
			Lightning.arc(layer,Vector2.from_angle(theta)*(r-depth),Vector2.from_angle(theta+minf(0.06,39/r))*r,j+floori(wave.age*16),3,alpha,4)
		layer.draw_set_transform(Vector2.ZERO)
