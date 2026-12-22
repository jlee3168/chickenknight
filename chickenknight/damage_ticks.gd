extends Node2D
const Units:=preload("res://combat_units.gd")

const LIFE:=0.64
const LABEL_LIMIT:=80
const STACK_WINDOW:=0.17
var sums:={}
var ticks: Array[Dictionary]=[]
var lanes:Dictionary={}

func _ready() -> void:
	z_index=100
	set_process(false)

func clear() -> void:
	ticks.clear()
	lanes.clear()
	sums.clear()
	set_process(false)
	queue_redraw()

func emit(at: Vector2, amount: float, critical: bool, bleed:=false,passive:=false) -> void:
	if amount<=0:
		return
	amount*=Units.SCALE
	# Group floating text only. Hit processing and records remain per target.
	var group_hits:bool=passive or ticks.size()>=32
	# Keep separate grids as the label density changes.
	var dense:=ticks.size()>=18
	var tile:=Vector2i((at/(Vector2(116,68) if dense else Vector2(52,32))).floor())
	var bucket:=Vector3i(tile.x,tile.y,int(dense))
	if group_hits and sums.has(bucket):
		var last:Dictionary=sums[bucket]
		if last.age<STACK_WINDOW:
			last.amount+=amount
			last.dirty=true
			last.critical=last.critical or critical
			last.bleed=last.bleed and bleed
			return
	if passive and ticks.size()>=48:return
	if ticks.size()>=LABEL_LIMIT:_drop_oldest()
	var label:=("%.2f"%amount).trim_suffix("0").trim_suffix("0").trim_suffix(".")
	if label=="0":
		label="<0.01"
	# Alternate sides when rapid hits would put two numbers on top of each other.
	var lane:=0
	# A screen-wide detonation should only compare nearby numbers.
	var cell:=Vector2i((at/20).floor())
	for x in range(cell.x-1,cell.x+2):
		for y in range(cell.y-1,cell.y+2):
			var group=lanes.get(Vector2i(x,y))
			if group==null:continue
			for other in group:
				if other.age<=0.3 and at.distance_squared_to(other.at)<400:lane+=1
	var drift:=float([0,-1,1][lane%3])
	var tick:={"at":at,"age":0.0,"label":label,"critical":critical,"drift":drift,"bleed":bleed,"cell":cell}
	tick.dirty=false
	if group_hits:
		tick.bucket=bucket
		tick.amount=amount
		sums[bucket]=tick
	ticks.append(tick)
	if not lanes.has(cell):lanes[cell]=[]
	lanes[cell].append(tick)
	set_process(true)
	queue_redraw()

func _drop_oldest() -> void:
	var tick:Dictionary=ticks.pop_front()
	var key:Vector2i=tick.cell
	lanes[key].pop_front()
	if lanes[key].is_empty():lanes.erase(key)
	if tick.has("bucket") and is_same(sums.get(tick.bucket),tick):sums.erase(tick.bucket)

func _process(delta: float) -> void:
	for tick in ticks:
		tick.age+=delta
		if tick.dirty:
			tick.label=("%.2f"%tick.amount).trim_suffix("0").trim_suffix("0").trim_suffix(".")
			if tick.label=="0":tick.label="<0.01"
			tick.dirty=false
	while not ticks.is_empty() and ticks.front().age>=LIFE:
		_drop_oldest()
	set_process(not ticks.is_empty())
	queue_redraw()

func _draw() -> void:
	var zoom:=get_viewport().get_camera_2d().zoom
	var font:=ThemeDB.fallback_font
	var view:=get_canvas_transform().affine_inverse()*get_viewport_rect().grow(90)
	for tick in ticks:
		if not view.has_point(tick.at):continue
		var age: float=tick.age
		var flash:=1.0-smoothstep(0.05,0.19,age)
		var alpha:=1.0-smoothstep(0.24,LIFE,age)
		var lift:=30*(1-pow(1-age/LIFE,2))
		var offset:=Vector2(tick.drift*(15+lift*0.35),-lift)
		draw_set_transform(tick.at+offset/zoom,0,Vector2.ONE/zoom)
		var color:=Color("ffbd22") if tick.critical else Color("dce2ed")
		var bright:=Color("fff282") if tick.critical else Color.WHITE
		if tick.bleed:
			color=Color("ff3955")
			bright=Color("ff9a86")
		var px: int=(13 if tick.critical else 11)+roundi(2*flash)
		var pos:=Vector2(-32,0)
		if flash>0 and ticks.size()<=32:
			draw_string_outline(font,pos,tick.label,HORIZONTAL_ALIGNMENT_CENTER,64,px,6,Color(color,flash*0.38))
		draw_string_outline(font,pos,tick.label,HORIZONTAL_ALIGNMENT_CENTER,64,px,3,Color("130f22",alpha))
		draw_string(font,pos,tick.label,HORIZONTAL_ALIGNMENT_CENTER,64,px,Color(color.lerp(bright,flash),alpha))
