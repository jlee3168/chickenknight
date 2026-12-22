extends RefCounted

const FX:=preload("res://lightning_fx.gd")
const Ground:=preload("res://floor_metric.gd")
const Barrage:=preload("res://veyra_barrage.gd")
var barrage:=Barrage.new()
const WARNING:=0.32
const FLASH:=0.15
const PAIR_GAP:=0.11
const PERIOD:=Barrage.PULSE
const PAIRS:=9
const SPACING:=3.6
const HALF_WIDTH:=11.0
const SLOT:=5.45
const CYCLE:=2*SLOT
const LAND:=3.6
const TOUCHDOWN:=4.0
const PLANT:=Barrage.PLANT
var time:=0.0
var cooldown:=0.0
var cycle:=0

func height() -> float:
	var beat:=fmod(time,SLOT)
	var weight:=smoothstep(0,Barrage.RISE,beat)*(1-smoothstep(LAND,TOUCHDOWN,beat))
	return roundf(weight*(58+6*sin(time*5)))

func bow() -> float:
	var beat:=fmod(time,SLOT)
	return smoothstep(TOUCHDOWN-0.06,TOUCHDOWN+0.16,beat)*(1-smoothstep(SLOT-0.26,SLOT,beat))

func strike_time(i:int) -> float:
	return SLOT+PLANT+floori(i/2.0)*PERIOD+(i%2)*PAIR_GAP+WARNING

# Each family of parallel lines holds one arena tile coordinate constant.
# Offset successive grids by half a cell to keep the openings moving.
func offset(i:int) -> float:
	return SPACING*fposmod((i/2)*0.5+cycle*0.25+(i%2)*0.25,1.0)

func step(bird,dt:float):
	var court=bird.get_parent().court
	var before:=time
	time+=dt
	cooldown=maxf(0,cooldown-dt)
	if barrage.step(bird,before,time,height(),cooldown<=0):
		cooldown=0.38
	var tile:Vector2=court.FLOOR.affine_inverse()*bird.player.position
	var unit:float=(court.FLOOR.x/Ground.SCALE).length()
	for i in PAIRS*2:
		var hit:=strike_time(i)
		if before>=hit or time<hit or cooldown>0:continue
		var shift:=wrapf(tile[i%2]-offset(i),-SPACING/2,SPACING/2)
		if absf(shift)*unit<=HALF_WIDTH:
			if not bird.player.evaded_boss_attack():
				cooldown=0.38
				bird.player.take_boss_damage(bird,5)
	if time>=CYCLE:
		time-=CYCLE
		cycle+=1

func floor_fx(canvas,bird):
	var court=bird.get_parent().court
	barrage.floor_fx(canvas,court.get_node("Owl").dev_mode)
	var floor_grid:Transform2D=court.FLOOR
	var limit:float=court.HALF_SIZE
	var inverse:Transform2D=canvas.get_canvas_transform().affine_inverse()
	var screen:Rect2=(inverse*canvas.get_viewport_rect()).grow(48)
	var bounds:Rect2=floor_grid.affine_inverse()*screen
	var tick:=int(time*36)
	for i in PAIRS*2:
		var age:=time-strike_time(i)
		if age < -WARNING or age>=FLASH:continue
		var axis:=i%2
		var along:=1-axis
		var first:=ceili((bounds.position[axis]-offset(i))/SPACING)
		var last:=floori((bounds.end[axis]-offset(i))/SPACING)
		for j in range(first,last+1):
			var lane:=j*SPACING+offset(i)
			if absf(lane)>=limit:continue
			var a:=Vector2.ZERO
			a[axis]=lane
			a[along]=maxf(-limit,bounds.position[along])
			var b:=a
			b[along]=minf(limit,bounds.end[along])
			if b[along]<=a[along]:continue
			var from:=floor_grid*a
			var to:=floor_grid*b
			var edge:Vector2=(floor_grid[axis]/Ground.SCALE).normalized()*Ground.SCALE*HALF_WIDTH
			var u:=clampf(1+age/WARNING,0,1)
			var fade:=1-maxf(0,age)/FLASH
			canvas.draw_colored_polygon([from-edge,to-edge,to+edge,from+edge],Color(1,0.02,0.06,(0.09+0.32*u)*fade))
			if age<0:
				canvas.draw_line(from,to,Color(1,0.12+0.45*u,0.16,0.4+0.5*u),1+u*2)
			else:
				FX.arc(canvas,from,to,tick+j*13,4.5,fade)
				canvas.draw_line(from,to,Color(1,0.94,0.78,fade),2)

func draw(canvas):
	barrage.draw(canvas,fmod(time,SLOT),height(),LAND,bow(),time>=SLOT)
