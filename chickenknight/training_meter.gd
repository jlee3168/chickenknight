extends Control
const Units:=preload("res://combat_units.gd")
const UI:=preload("res://votive_ui.gd")
var dummy
var gallery

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE

func _process(_dt:float) -> void:
	queue_redraw()

func _draw() -> void:
	if gallery.selecting or gallery.near>=0:return
	draw_set_transform(Vector2(0,size.y-162))
	var x:=int(size.x)-168
	UI.panel(self,Rect2(x,9,158,114),UI.BRONZE)
	UI.label(self,Vector2(x+6,30),"Training dummy",146,15,UI.GOLD,true,true)
	UI.rule(self,x+12,36,134)
	var values:=["%.2f"%(dummy.window_damage*Units.SCALE/dummy.WINDOW),"%.2f"%(dummy.latest*Units.SCALE),"%.2f"%(dummy.total*Units.SCALE),str(dummy.hits)]
	for j in 4:
		UI.label(self,Vector2(x+11,54+j*19),["DPS (3s)","Last hit","Total","Hits"][j],62,12,UI.ASH)
		draw_string(ThemeDB.fallback_font,Vector2(x+74,54+j*19),values[j],HORIZONTAL_ALIGNMENT_RIGHT,72,13,UI.PALE if j else UI.GOLD)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(0,size.y-24,size.x,24),Color("090b10e5"))
	UI.label(self,Vector2(0,size.y-7),"9   Dev mode     B   Equip boons      H   Heirlooms      T   Clear damage      R   Restart      Esc   Menu",int(size.x),13,UI.PALE,true)
