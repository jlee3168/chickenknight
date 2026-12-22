extends "res://crow_soldier.gd"

const Items:=preload("res://blessings.gd")
const Mob:=preload("res://wave_mob.gd")
const TINT:=[Color.WHITE,Color("ff815d"),Color("60e5ed")]

func prompt() -> String:
	if kind==1:return "Call a swarm"
	return "Gather all XP and silver"

func activate() -> void:
	waves.defeated[Vector2i(waves.court.stage,slot)]=true
	if kind==1:waves.summon_swarm()
	else:
		waves.magnetize()
		waves.court.house.magnetize_silver()
	health=0
	state=State.DOWN
	hide()

func footprint() -> Vector2:
	return Vector2(34,17)

# Utility shrines never enter combat or scale with the wave.
func scale_for(_stage:int,_minute:int) -> void:
	pass

func advance(_delta:float) -> void:
	pass

func _draw() -> void:
	var glow: Color=TINT[kind]
	draw_set_transform(Vector2.ZERO,0,Ground.SCALE)
	draw_circle(Vector2.ZERO,41,Color(glow,0.18))
	draw_circle(Vector2.ZERO,41,glow,false,2)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-31,-11,62,20),Color("141321"))
	draw_rect(Rect2(-29,-9,58,15),BASE)
	draw_rect(Rect2(-30,-10,60,3),STONE)
	draw_rect(Rect2(-25,1,50,2),glow)
	if kind==1 and not Mob.sheets.is_empty():
		draw_texture_rect(Mob.sheets[2],Rect2(-22,-69,44,60),false,STONE)
		draw_line(Vector2(19,-9),Vector2(28,-72),STONE,4)
		draw_colored_polygon([Vector2(27,-77),Vector2(40,-72),Vector2(37,-54),Vector2(24,-62)],STONE)
	elif kind==2:
		draw_texture_rect(Items.icon(Items.MAGNET),Rect2(-25,-61,50,50),false)

