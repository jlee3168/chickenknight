extends RefCounted

const Ground:=preload("res://floor_metric.gd")
const Mage:=preload("res://mage_orb.gd")
const Clock:=preload("res://pose_clock.gd")
const RECOVERY:=1.25
var center:Vector2
var size:float
var limit:=0.0
var age:=0.0
var radius:=0.0
var resolved:=false

func _init(b) -> void:
	center=b.position
	size=b.scale.x
	for corner in b.get_parent().court.get_node("Warning").polygon:
		limit=maxf(limit,Ground.distance(center,corner))

func advance(b,delta:float) -> bool:
	age+=delta
	var inner:=radius-Mage.WAVE_HALF*size
	radius=age*Mage.WAVE_SPEED*size
	var distance:=Ground.distance(center,b.player.position)
	if not resolved and distance>=inner and distance<=radius+Mage.WAVE_HALF*size:
		# A successful roll clears this wave even if the player runs along its edge.
		resolved=true
		if not b.player.evaded_boss_attack():b.player.take_boss_damage(b,18)
	return radius>limit+Mage.WAVE_HALF*size

func shake() -> Vector2:
	return (Vector2(2*sin(age*90),4*cos(age*108))*maxf(0,1-age/0.22)).round()

func draw(layer:Node2D,danger:Color,show_danger:bool) -> void:
	layer.draw_set_transform(center,0,Ground.SCALE)
	var half:=Mage.WAVE_HALF*size
	var r:=maxf(1,radius)
	layer.draw_arc(Vector2.ZERO,r,0,TAU,384,danger if show_danger else Color("ff641cbc"),2*half)
	layer.draw_arc(Vector2.ZERO,r+half-2,0,TAU,384,Color("fff5c0"),3)
	layer.draw_arc(Vector2.ZERO,r,0,TAU,384,Color("ffbe46"),5)
	layer.draw_set_transform(Vector2.ZERO)
	if age>=0.66:return
	var t:=Clock.sample(age)/0.66
	for i in 20:
		var ray:=Vector2.from_angle(i*2.4)*Ground.SCALE
		var floor_point:=center+ray*(21+t*(64+i%5*16))*size
		var chip:=floor_point.round()+Vector2.UP*roundf(4*t*(1-t)*(19+i%6*7)*size)
		var block:=Vector2(5+i%5,4+i%4)
		layer.draw_rect(Rect2(floor_point,block*Ground.SCALE),Color("10102285"))
		layer.draw_rect(Rect2(chip,block),Color("14172a"))
		layer.draw_rect(Rect2(chip,block-Vector2.ONE),Color("596375") if i%2 else Color("383e52"))
		layer.draw_rect(Rect2(chip,Vector2(block.x-1,2)),Color("ffb451") if i%3==0 else Color("94a5ad"))
