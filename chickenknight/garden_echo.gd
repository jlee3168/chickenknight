extends RefCounted

const Staff:=preload("res://garden_staff.gd")
const Clock:=preload("res://pose_clock.gd")
const Ground:=preload("res://floor_metric.gd")
const BLOW:=1.55
const PUFF:=2.48
const END:=3.82
const SWITCH:=4.0
const TWIN_HP:=45.0
const SPEED:=1.08
const Exit:=preload("res://aurelius_departure.gd")
var departure:Exit
var burst:Node2D
var burst_age:=0.0
var final_pair:=false
var turn:=0
var vanished:Array[Vector2]=[]
var elapsed:=0.0
var casting:=true
var copies:Array[Echo]=[]
var start:Vector2
var zoom:Vector2
var look:=1

class Echo extends Node2D:
	var player
	var fight:=Staff.new()
	var health:=0.0
	var max_health:float:
		get:return TWIN_HP
	var flash:=0.0

	func set_hp(value:float):
		if health<=0:return
		health=clampf(value,0,max_health)
		if health<0.00001:
			health=0
			var bird=get_parent().get_node("Crow")
			bird.echoes.fallen(bird,position)
		visible=health>0
		flash=0.12
		get_parent().court.get_node("HUD/Bars").queue_redraw()

	func _draw():
		fight.draw(self,get_parent().court.garden)
		if not fight.decoy and get_parent().court.get_node("Owl").dev_mode:
			draw_rect(get_parent().get_node("Crow").hurtbox,Color("ff53d2"),false,2)

func partner():
	return copies[0] if final_pair and not casting and not copies.is_empty() and copies[0].health>0 else null

func begin(bird,split:=false):
	final_pair=split
	for copy in copies:vanished.append(copy.position)
	clear()
	elapsed=0
	casting=true
	var route=bird.get_parent()
	var cam=route.court.get_node("Camera2D")
	start=cam.position
	zoom=cam.zoom
	var p=bird.player
	look=1 if p.position.x>=bird.position.x else -1
	p.set_physics_process(false)
	p.clear_combat_input()
	p.slash_left=0
	p.get_node("Slash").queue_redraw()
	p.get_node("Hitbox").hide()
	p.move(Vector2.ZERO,0)
	route.court.get_node("HUD").hide()
	bird.flash=0
	for i in (1 if split else 2):
		var copy:=Echo.new()
		copy.player=p
		copy.fight.decoy=not split
		if split:copy.health=TWIN_HP
		copy.fight.side=look
		copy.fight.time=-0.94-i*0.35
		copy.hide()
		route.add_child(copy)
		# Search inward for a free perch if a wall cuts off the flanking position.
		var best:=-INF
		for j in 16:
			var v:=Vector2.from_angle(j*TAU/16)
			var point:Vector2=bird.position+v*Ground.SCALE*224
			if Ground.distance(route.court.constrain(point),point)>1:continue
			var score:=v.x*(look if split else (-1 if i==0 else 1))*100+minf(145,Ground.distance(point,p.position))
			if i==1:score+=minf(280,Ground.distance(point,copies[0].position))
			if score>best:
				copy.position=point
				best=score
		copies.append(copy)

func fallen(bird,at:Vector2):
	if bird.health>0 or partner():
		burst=Node2D.new()
		bird.get_parent().add_child(burst)
		burst.position=at
		burst.z_index=4
		burst.draw.connect(draw_burst)
		return
	# The survivor can be either node. Stage the farewell at its last position.
	bird.position=at
	bird.show()
	bird.self_modulate=Color.WHITE
	look=1 if bird.player.position.x>=at.x else -1
	casting=true
	departure=Exit.new()
	departure.begin(bird)

func draw_burst():
	var t:=Clock.sample(burst_age)
	feather_burst(burst,Vector2.ZERO,t)
	feather_burst(burst,Vector2(12,-26),t-0.08)

func clear_burst():
	if burst:
		burst.hide()
		burst.queue_free()
		burst=null

func clear():
	clear_burst()
	for copy in copies:
		copy.hide()
		copy.queue_free()
	copies.clear()

func step(bird,dt:float):
	if burst:
		burst_age+=dt
		if burst_age>1.35:clear_burst()
		else:burst.queue_redraw()
	if departure:
		departure.time+=dt
		if departure.time>=Exit.FINISH:
			bird.hide()
			casting=false
			departure=null
		return
	if casting:
		elapsed+=dt
		for copy in copies:
			copy.visible=elapsed>=PUFF
			copy.queue_redraw()
		if elapsed>=END:
			casting=false
			elapsed=0
			bird.staff_fight.slot=0 if final_pair else 1
			for i in copies.size():copies[i].fight.slot=i+1 if final_pair else i*2
			if final_pair:bird.health=TWIN_HP
			vanished.clear()
			var court=bird.get_parent().court
			bird.player.set_physics_process(true)
			bird.player.get_node("Hitbox").visible=court.get_node("Owl").dev_mode
			court.get_node("HUD").show()
			court.get_node("HUD/Bars").queue_redraw()
		return
	for copy in copies:
		if not copy.visible:continue
		copy.flash=maxf(0,copy.flash-dt)
		copy.self_modulate=Color(1.6,0.55,0.55) if copy.flash>0 else Color.WHITE
		copy.fight.step(copy,dt*bird.status_speed(copy))
		copy.z_index=1 if copy.position.y>bird.player.position.y else 0
		copy.queue_redraw()

	if final_pair:return
	elapsed+=dt
	if elapsed>=SWITCH:
		elapsed-=SWITCH
		# Exchange ownership while keeping each body's pose, attack and marker in place.
		var next:=copies[turn%2]
		turn+=1
		var pos:Vector2=bird.position
		var fight:Staff=bird.staff_fight
		bird.position=next.position
		bird.staff_fight=next.fight
		bird.staff_fight.decoy=false
		bird.flash=0
		next.position=pos
		next.fight=fight
		next.fight.decoy=true
		bird.get_parent().court.get_node("HUD/Bars").queue_redraw()

func camera(bird,cam):
	if departure:
		departure.camera(bird,cam)
		return
	var close:=smoothstep(0,0.54,elapsed)
	var wide:=smoothstep(BLOW-0.18,PUFF,elapsed)
	var back:=smoothstep(3.1,END,elapsed)
	var target:Vector2=bird.get_parent().court._fight_camera(bird.position)
	var center:Vector2=bird.position+Vector2.UP*65
	cam.position=start.lerp(center,close).lerp(target,back).round()
	cam.zoom=zoom.lerp(Vector2.ONE*lerpf(2.42,1.12,wide),close).lerp(cam.zoom,back)

func feather(c,at:Vector2,angle:float,scale:float,alpha:=1.0):
	c.draw_set_transform(at,angle,Vector2.ONE*scale)
	var ink:=Color(Color("080811"),alpha)
	var vane:=Color(Color("252433"),alpha)
	for i in 10:
		var w:=mini(4,mini(i+1,10-i))
		var bend:=floorf(i*i*0.04)
		c.draw_rect(Rect2(bend-w,-i*2,w*2,2),ink)
		c.draw_rect(Rect2(bend,-i*2,w,2),vane)
		if i%3==1:c.draw_rect(Rect2(bend,-i*2,w,1),ink)
	c.draw_line(Vector2(0,5),Vector2(1,-14),Color(Color("555267"),alpha),1.5)
	c.draw_set_transform(Vector2.ZERO)

func feather_burst(c,at:Vector2,t:float):
	if t<0 or t>=1.25:return
	for j in 32:
		var u:=t/(0.88+0.06*(j%7))
		if u>=1:continue
		var phase:=j*2.4+at.x*0.03
		var dir:=Vector2.from_angle(phase)
		var pos:=at+dir*Ground.SCALE*(12+(1-pow(1-u,3))*(54+j%5*10))
		pos.x+=sin(phase+u*10)*14*u
		pos.y-=46+4*u*(1-u)*(28+j%6*10)-48*u*u
		var spin:=phase+u*(5+j%4)*(1 if j%2 else -1)
		feather(c,pos.round(),spin,0.55+0.18*(j%5),1-smoothstep(0.62,1,u))

func draw(c,art):
	if departure:
		draw_departure(c,art)
		return
	var t:=Clock.sample(elapsed)
	if final_pair:
		draw_split(c,art,t)
		return
	var reach:=smoothstep(0.12,0.62,t)
	var pluck:=smoothstep(0.62,0.87,t)
	var mouth:=smoothstep(0.9,1.36,t)
	var breath:=smoothstep(1.38,BLOW,t)*(1-smoothstep(BLOW,1.91,t))
	var drop:=smoothstep(BLOW,2.12,t)
	var frame:=floori(art.elapsed/0.18)%8
	c.draw_set_transform(Vector2.ZERO,0,Ground.SCALE)
	c.draw_circle(Vector2.ZERO,45,Color("18233177"))
	c.draw_set_transform(Vector2.ZERO,0,Vector2(look,1)*1.7)
	art.figure(c,frame,art.END,1.0,Vector2(roundf(4*breath),roundf(7+3*mouth*(1-drop))),1,0,true)
	art.staff(c,Vector2(look*26,-33),0,0.35*mouth)
	var hand:=Vector2(-22,-58).lerp(Vector2(-23,-108),reach)
	hand=hand.lerp(Vector2(-38,-121),pluck).lerp(Vector2(23,-77),mouth).lerp(Vector2(-22,-58),drop)
	hand.x*=look
	if t>=0.62 and t<BLOW:feather(c,hand,-0.42*look+mouth*look,1.45)
	c.draw_set_transform(hand.round(),0,Vector2.ONE*1.7)
	c.draw_texture_rect_region(art.armor_sheet(),Rect2(-4,-3,9,7),Rect2(41,22,9,7))
	c.draw_set_transform(Vector2.ZERO)
	if t>=BLOW and t<BLOW+0.34:
		var u:=(t-BLOW)/0.34
		for j in 3:
			var p:=Vector2(look*(17+u*52),-84+j*5)
			c.draw_line(p,p+Vector2(look*20,(j-1)*5),Color(Staff.LIGHT,1-u),2)
	for i in copies.size():
		var to:Vector2=copies[i].position-c.position
		if t>=BLOW and t<PUFF:
			var u:=smoothstep(BLOW,PUFF,t)
			var pos:=Vector2(look*23,-77).lerp(to+Vector2.UP*44,u)
			pos.y-=sin(PI*u)*(50+i*34)
			feather(c,pos,u*TAU*(1 if i else -1),1.5)
		feather_burst(c,to,t-PUFF+0.12)
	c.draw_set_transform(Vector2.ZERO)

func draw_split(c,art,t:float):
	for pos in vanished:feather_burst(c,pos-c.position,t)
	var target:Vector2=copies[0].position-c.position
	var toss:=smoothstep(0.62,1.88,t)
	var flare:=smoothstep(1.8,PUFF,t)
	var frame:=floori(art.elapsed/0.18)%8
	c.draw_set_transform(Vector2.ZERO,0,Vector2(look,1)*1.7)
	art.figure(c,frame,art.END,1.0,Vector2(0,7+roundf(5*sin(PI*toss))),1,0)
	c.draw_set_transform(Vector2.ZERO)
	if t<PUFF:
		var at:=Vector2(look*41,-56).lerp(target+Vector2.UP*56,toss)
		at.y-=sin(PI*toss)*76
		for i in 4:c.draw_circle(at,flare*(28+11*i),Color(Staff.PURPLE,0.22))
		art.staff(c,at/1.7,TAU*2*toss,0.5+flare,1,0,1+flare*3,t<0.62)
	else:
		var grow:=smoothstep(PUFF,PUFF+0.58,t)
		art.staff(c,Vector2(look*24,-33),0,1-grow,grow)
		feather_burst(c,target,t-PUFF)
		feather_burst(c,Vector2(look*41,0),t-PUFF)

func bars(canvas,bird,title:String):
	var count:=2 if final_pair else 3
	var x:=roundf(canvas.size.x*0.1)
	var y:=roundf(canvas.size.y*0.89)
	var width:float=canvas.size.x-2*x
	y-=12*(count-1)
	canvas._text(title,Vector2(x,y-8),15)
	for i in count:
		var hp:float=bird.health
		if final_pair:
			if i==1:hp=copies[0].health
		elif i!=bird.staff_fight.slot:hp*=0.25
		var track:=Rect2(x,y+12*i,width,5)
		preload("res://boss_bar.gd").meter(canvas,track,hp,TWIN_HP if final_pair else bird.max_health)

func draw_departure(c,art):
	var t:=Clock.sample(departure.time)
	var bow:=smoothstep(0.58,1.08,t)*(1-smoothstep(1.62,2.23,t))
	var spread:=smoothstep(Exit.SPREAD,Exit.LAUNCH,t)
	var fly:=smoothstep(Exit.LAUNCH,Exit.LAUNCH+0.88,t)
	var lift:=roundf(770*fly*fly)
	var at:=Vector2.UP*lift
	c.draw_set_transform(Vector2.ZERO,0,Ground.SCALE)
	c.draw_circle(Vector2.ZERO,42,Color("182331",0.36*(1-fly)))
	if spread>0:
		Exit.Sun.wings(c,at+Vector2.DOWN*12,spread,t>=Exit.LAUNCH,t-Exit.LAUNCH,Color(0.66,0.5,1.1))
	var frame:=floori(art.elapsed/0.18)%8
	c.draw_set_transform(at,0,Vector2(look,1)*1.7)
	var body:=Vector2(roundf(3*bow),roundf(7+7*bow))
	art.figure(c,frame,art.END,1.0,body,1,0,false,false)
	# Rotate around the scarf so the beak tips down while the talons stay planted.
	var neck:=body+Vector2(-4,-59)
	c.draw_set_transform(at+neck*Vector2(look,1)*1.7+Vector2.DOWN*10*bow,look*bow*0.55,Vector2(look,1)*1.7)
	for crop in [Rect2(0,0,36,19),Rect2(0,19,41,11)]:
		art.piece(c,frame,crop,body-neck)
	var grip:=Vector2(look*(24-10*bow),-33+7*bow)+at/1.7
	art.staff(c,grip,look*(0.95*bow-0.48*spread),0.5*spread)
	feather_burst(c,Vector2.ZERO,t-Exit.LAUNCH)
	c.draw_set_transform(Vector2.ZERO)
