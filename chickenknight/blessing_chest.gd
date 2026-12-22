extends Node2D

const INK:=Color("141225")
const Items:=preload("res://blessings.gd")
# Treasure Rain chests have no tier and remain free.
var tier:=-1
func offer_tier(pools:Array) -> int:
	return Items.Tier.COMMON if tier>0 and pools[tier].is_empty() else tier

func cost(offered:int) -> int:
	return Items.CHEST_COSTS[offered] if offered>=0 else 0
var tint:Color:
	get:
		if tier==Items.TRASH_CHEST:return Items.TRASH_COLOR
		return Items.COLORS[tier] if tier>=0 else Color("fff1cc")

func prompt(balance:int) -> String:
	if tier==Items.TRASH_CHEST:return "[ E ]   Trash chest   ·   Free"
	if tier<0:return "[ E ]   Treasure Rain   ·   Free"
	var p=get_parent().player
	var offered:=offer_tier(p.evolutions.drop_pools(p))
	var price:=cost(offered)
	var cost_text:="%d silver"%price
	if balance<price:cost_text+="   ·   Need %d more"%(price-balance)
	if offered!=tier:return "[ E ]   Tier exhausted   ·   Common price   ·   "+cost_text
	return "[ E ]   %s chest   ·   "%Items.TIERS[tier]+cost_text

var opened:=false
var tick:=-1

func _process(_delta: float) -> void:
	if opened:return
	var now:=floori(get_parent().clock*6+fposmod(position.x,10)/10.0)
	if now!=tick and get_viewport_rect().grow(96).has_point(get_global_transform_with_canvas().origin):
		tick=now
		queue_redraw()

func _draw() -> void:
	var bright:=tint.lightened(0.24)
	var trim:=tint.darkened(0.27)
	draw_set_transform(Vector2.ZERO,0,Vector2(1,0.5))
	draw_circle(Vector2.ZERO,18,Color("0c0c1a9a"))
	if not opened:
		draw_circle(Vector2.ZERO,22+sin(tick*0.6)*2,Color(tint,0.18))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-15,-14,30,16),INK)
	draw_rect(Rect2(-13,-12,26,12),Color("743d32"))
	draw_rect(Rect2(-13,-5,26,2),Color("4c2732"))
	for x in [-11,8]:
		draw_rect(Rect2(x,-12,3,12),trim)
		draw_rect(Rect2(x,-4,2,2),bright)
	var y:=-23 if opened else -19
	draw_rect(Rect2(-13,y,26,10),INK)
	draw_rect(Rect2(-15,y+3,30,8),INK)
	draw_rect(Rect2(-12,y+2,24,7),Color("a85835") if not opened else Color("392434"))
	draw_rect(Rect2(-12,y+2,24,2),trim)
	for x in [-11,8]:
		draw_rect(Rect2(x,y+2,3,7),bright if not opened else trim)
	if opened:
		draw_rect(Rect2(-13,-13,26,4),INK)
		return
	draw_rect(Rect2(-14,-10,28,2),trim)
	draw_rect(Rect2(-4,-13,8,9),INK)
	draw_rect(Rect2(-3,-12,6,7),bright)
	draw_rect(Rect2(-1,-10,2,3),INK)
	for i in 3:
		var t:=posmod(tick+i*6,18)
		var p:=Vector2(-10+i*10,-18-t)
		draw_rect(Rect2(p,Vector2(2,2)),bright)
		if t in [6,7,8]:
			draw_line(p+Vector2(-2,1),p+Vector2(4,1),Color.WHITE,1)
			draw_line(p+Vector2(1,-2),p+Vector2(1,4),Color.WHITE,1)
