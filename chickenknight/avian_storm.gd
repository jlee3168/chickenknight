extends RefCounted

const Lightning:=preload("res://lightning_fx.gd")

const Ground:=preload("res://floor_metric.gd")
const WARNING:=0.78
const FLASH:=0.22
const RADIUS:=47.0
var strikes:Array[Dictionary]=[]

var rng:=RandomNumberGenerator.new()
var delay:=0.5

func advance_storm(bird,dt:float) -> void:
	var p=bird.player
	for i in range(strikes.size()-1,-1,-1):
		var bolt:=strikes[i]
		var before:float=bolt.age
		bolt.age+=dt
		if before<0 and bolt.age>=0 and Ground.distance(p.position,bolt.at)<=bolt.radius:
			if not p.evaded_boss_attack():p.take_boss_damage(bird,6)
		if bolt.age>=FLASH:strikes.remove_at(i)

func draw_storm(layer) -> void:
	for bolt in strikes:
		var age:float=bolt.age
		var radius:float=bolt.radius
		layer.draw_set_transform(bolt.at,0,Ground.SCALE)
		if age<0:
			var u:=clampf(1+age/WARNING,0,1)
			var pulse:=0.5+0.5*cos(TAU*(u+2*u*u))
			layer.draw_circle(Vector2.ZERO,radius,Color(1,0.015,0.06,0.11+u*0.26+pulse*0.14))
			layer.draw_circle(Vector2.ZERO,radius,Color(1,0.15+u*0.36,0.16,0.85),false,3)
			layer.draw_circle(Vector2.ZERO,radius*(1.65-0.65*u),Color(1,0.88,0.67,0.32+0.68*u),false,2)
			layer.draw_circle(Vector2.ZERO,4,Color("ffe2b9"))
		else:
			var fade:=1-age/FLASH
			layer.draw_circle(Vector2.ZERO,radius,Color(1,0.4,0.24,0.75*fade))
			layer.draw_circle(Vector2.ZERO,radius,Color(1,0.9,0.7,fade),false,4)
		layer.draw_set_transform(Vector2.ZERO)
		if age>=0:Lightning.strike(layer,bolt.at,floori(age*18),1-age/FLASH)

func rain(bird,dt:float,tempo:float) -> void:
	advance_storm(bird,dt)
	delay-=dt*tempo
	if delay>0:return
	delay=rng.randf_range(1.35,2.35)
	var court=bird.get_parent().court
	var center:Vector2=bird.player.position
	var radius:float=RADIUS*bird.scale.x
	var count:=rng.randi_range(3,5)
	for i in 22:
		var distance:=rng.randf_range(0,70) if i==0 else rng.randf_range(110,310)
		var pos:=center+Vector2.from_angle(rng.randf_range(0,TAU))*distance*Ground.SCALE
		if court.constrain(pos).distance_to(pos)>0.1:continue
		var clear:=true
		for other in strikes:
			if Ground.distance(other.at,pos)<radius*2.6:
				clear=false
				break
		if clear:
			strikes.append({"at":pos,"radius":radius,"age":-WARNING-rng.randf_range(0,0.22)})
			count-=1
			if count==0:break
