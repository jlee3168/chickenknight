extends Node2D
const Units:=preload("res://combat_units.gd")
const H:=preload("res://heirloom_catalog.gd")
const G:=preload("res://floor_metric.gd")
@onready var p:=get_parent()
@onready var c:Node=p.battlefield()
var id:=-1
var cooldown:=0.0
var active:=0.0
var boost:=1.0
var bolts:=0
var lightning:=false
var souls:=0
var mark:Node2D
var stored:=0.0
var anchor:=Vector2.ZERO
var history:Array[Vector3]=[]
var allies:={}
var shots:Array[Dictionary]=[]
var double_at:=Vector2.ZERO
var echo_time:=0.0
var blink:=0.0
var intent:=false
var counter:=false
var busy:=false
var notice:=""
var message_time:=0.0
var wish:=-1
var command_wait:=0.0
var clock:=0.0
var cast_age:=10.0
var events:Array[Dictionary]=[]
var rewind_path:=PackedVector2Array()
var roll:=RandomNumberGenerator.new()

func _ready() -> void:
	roll.randomize()
	if not p.opponent:load_equipped()
	process_physics_priority=-2

func load_equipped() -> void:
	reset()
	id=int(p.evolutions.profile.get_value("gear","heirloom",-1))
	if id<0 or id>=H.LIST.size() or not H.available(p.evolutions,id):id=-1

func equip(index:int,save:=false) -> void:
	if save and not H.available(p.evolutions,index):return
	reset()
	id=index
	if id>=0:effect("equip",p.position,0.5)
	if save:
		p.evolutions.profile.set_value("gear","heirloom",id)
		p.evolutions.save()
	say(H.LIST[id][0]+" equipped" if id>=0 else "Heirloom removed")

func reset() -> void:
	for mob in allies:
		if is_instance_valid(mob):mob.modulate=Color.WHITE
	allies.clear()
	active=0
	cooldown=0
	blink=0
	echo_time=0
	bolts=0
	lightning=false
	boost=1
	shots.clear()
	events.clear()
	rewind_path.clear()
	cast_age=10
	mark=null
	intent=false
	counter=false
	message_time=0
	history.clear()
	if is_node_ready() and not p.opponent:p.get_node("Runner").position.y=-16
	queue_redraw()

func say(text:String) -> void:
	notice=text
	message_time=1.5

func on(kind:int) -> bool:return id==kind and active>0
func slow() -> float:return 0.5 if on(H.EYE) else 1.0
func immune() -> bool:return on(H.EGG) or on(H.WING) or on(H.HALO) or blink>0 or (p.patrons and p.patrons.guard())
func grounded() -> bool:return on(H.EGG)
func valid(enemy) -> bool:
	if not is_instance_valid(enemy) or enemy.is_queued_for_deletion() or not enemy.is_visible_in_tree():return false
	return enemy.hp>0 if "hp" in enemy else "health" in enemy and enemy.health>0
func nearest(radius:=360.0):
	return p.axes.nearest(p.global_position,radius)
func can_use() -> bool:
	return p.is_physics_processing() and p.health>0 and not c.cleared and c.get_node("Dagger").taken and not c.get_node("Route").intro

func _physics_process(dt:float) -> void:
	if p.opponent:return
	var pressed:=intent
	intent=false
	if message_time>0:message_time-=dt
	if id<0:return
	if not can_use():return
	clock+=dt
	cast_age+=dt
	for i in range(events.size()-1,-1,-1):
		events[i].age+=dt
		if events[i].age>=events[i].duration:events.remove_at(i)
	if mark!=null and not valid(mark):
		mark=null
		active=0
	cooldown=maxf(0,cooldown-dt)
	blink=maxf(0,blink-dt)
	echo_time=maxf(0,echo_time-dt)
	if id==H.GLASS:
		history.append(Vector3(p.position.x,p.position.y,p.health))
		if history.size()>3*Engine.physics_ticks_per_second:history.pop_front()
	if counter:
		counter=false
		var foe=nearest(600)
		if foe!=null:strike(foe,p.damage*4)
		else:burst(126,4)
	if active>0:
		var before:=active
		active=maxf(0,active-dt)
		if active<0.000001:active=0
		match id:
			H.CANDLE:
				if G.distance(anchor,p.position)<=95:p._restore_hp(5*(before-active))
			H.WING:
				p.get_node("Runner").position.y=-16-64*sin(PI*active/1.5)
			H.MIRROR:double_at=p.position+Vector2(-30 if p.facing_right else 30,0)
			H.CROWN:command(dt)
		if active<=0:finish()
	
	if not can_use() or get_tree().paused:return
	if pressed and cooldown<=0.000001 and p.dash_left<=0 and p.moves.lunge_left<=0 and p.stun_left<=0:use()
	for i in range(shots.size()-1,-1,-1):
		var s:=shots[i]
		s.delay-=dt
		if s.delay>0:continue
		if not valid(s.foe):s.foe=nearest(900)
		if s.foe==null:
			shots.remove_at(i)
			continue
		var dest:Vector2=p.axes.aim_point(s.foe)
		s.tail.append(s.at)
		if s.tail.size()>7:s.tail.remove_at(0)
		s.at=s.at.move_toward(dest,410*dt)
		if s.at==dest:
			shots.remove_at(i)
			effect("soul",dest,0.28)
			strike(s.foe,p.damage)
			if not can_use() or get_tree().paused:return
	queue_redraw()

func use() -> void:
	var foe=nearest()
	if id in [H.FEATHER,H.SWORD,H.DAGGER,H.GLOVE] and foe==null:
		say("Move closer to an enemy")
		return
	if id==H.WRAPS and p.health<=p.max_health*0.15:
		say("Not enough health")
		return
	if id==H.LANTERN and (souls==0 or foe==null):
		say("Collect souls and approach an enemy")
		return
	if id==H.GLASS and history.size()<3*Engine.physics_ticks_per_second:
		say("Recording your last 3 seconds")
		return
	cast_age=0
	effect("cast",p.position,0.34)
	if id==H.QUILL and active==0:
		anchor=p.position
		active=INF
		say("P   Recall")
		return
	cooldown=H.LIST[id][2]
	say(H.LIST[id][1])
	anchor=p.position if id!=H.QUILL else anchor
	match id:
		H.FEATHER:
			var dir:Vector2=(foe.global_position-p.global_position).normalized()
			p.position=p._bounded(foe.global_position+dir*G.SCALE*40)
			effect("step",anchor,0.36,p.position)
			p._face(-dir)
			p.orbit.arc_flash(anchor,p.position)
			p.perfect_ready=true
			p._slash(-dir,0.0)
		H.WRAPS:
			p.sacrifice(p.max_health*0.15)
			boost=1.5
			active=6
		H.SWORD:
			anchor=foe.global_position
			active=0.4
			strike(foe,p.damage*(9 if Units.health_fraction(foe)<0.3 else 3))
		H.PLUME:bolts=3
		H.MIRROR:
			double_at=p.position+Vector2(-30,0)
			active=8
		H.BUCKLER:active=0.1
		H.EGG,H.WING:
			active=2 if id==H.EGG else 1.5
			p.moves.cancel()
			p.slash_left=0
			p.get_node("Slash").queue_redraw()
		H.GLASS:
			rewind_path.clear()
			for j in range(0,history.size(),maxi(1,history.size()/30)):
				rewind_path.append(Vector2(history[j].x,history[j].y))
			rewind_path.append(p.position)
			var past:Vector3=history.front()
			p.position=p._bounded(Vector2(past.x,past.y))
			p.health=clampf(past.z,1,p.max_health)
			p.orbit.arc_flash(anchor,p.position)
		H.CANDLE:active=5
		H.DICE:
			boost=[0.5,1.0,1.5,2.0,3.0,4.0][roll.randi_range(0,5)]
			active=8
			say("Rolled ×%s damage"%boost)
		H.BELL:
			active=5
			for mob in c.waves.mobs:
				if valid(mob) and G.distance(p.position,mob.position)<205:
					mob.position=G.advance(mob.position,p.position,maxf(0,G.distance(mob.position,p.position)-36))
					mob.hurt=0.65
					mob.recoil=Vector2.ZERO
			if foe and not ("hp" in foe) and G.distance(anchor,foe.global_position)<205:mark=foe
		H.QUILL:
			active=0
			p.orbit.arc_flash(p.position,anchor)
			var seen:={}
			var from:Vector2=p.position
			effect("step",from,0.38,anchor)
			p.position=p._bounded(anchor)
			var side:=from.direction_to(anchor).orthogonal()*19
			if side.length()>0:
				p.orbit._strike(Vector2.ZERO,0,2,-1,seen,PackedVector2Array([from-side,anchor-side,anchor+side,from+side]))
			else:burst(48,2)
		H.EYE:active=4
		H.CROWN:
			active=8
			command_wait=0
			for mob in c.waves.mobs:
				if valid(mob) and G.distance(p.position,mob.position)<210:
					allies[mob]=true
					mob.modulate=Color("77ffb0")
		H.HALO:
			p.sacrifice(p.health-1)
			active=5
		H.DAGGER,H.GLOVE:
			mark=foe
			stored=0
			active=5 if id==H.DAGGER else 10
		H.BONE:
			wish=roll.randi_range(0,3)
			say(["Cooldowns reset","Critical hits · 5s","Heal 300 HP","Dash sealed · 3s"][wish])
			if wish==0:
				p.cooldown=0
				p.moves.pierce_delay=0
				p.moves.charge_delay=0
				p.reset_dashes()
				cooldown=0
			elif wish==2:p._restore_hp(30)
			else:active=5 if wish==1 else 3
		H.LANTERN:
			for i in souls:
				shots.append({"at":p.position+Vector2.from_angle(i*2.4)*26,"tail":[],"delay":i*0.055,"foe":foe})
			souls=0
	queue_redraw()

func finish() -> void:
	boost=1
	if id in [H.EGG,H.WING]:
		effect("break",p.position,0.54)
		burst(145,4)
	if id==H.DAGGER and valid(mark):effect("cut",mark.global_position,0.4)
	if id==H.DAGGER and stored>0 and valid(mark):strike(mark,stored*0.75)
	if id==H.CROWN:
		for mob in allies:
			if is_instance_valid(mob):mob.modulate=Color.WHITE
		allies.clear()
	mark=null

func burst(radius:float,multiple:float) -> void:
	p.orbit.burst(p.position+Vector2.UP*10,radius,multiple,Color(H.LIST[id][4]))

func block() -> bool:
	if immune():return true
	if not on(H.BUCKLER):return false
	active=0
	cooldown=0
	blink=0.2
	counter=true
	effect("counter",p.position,0.38)
	say("Perfect Counter")
	return true

func perfect() -> void:
	if on(H.GLOVE):p.moves.pierce_delay=0

func begin_attack() -> void:
	lightning=bolts>0
	if lightning:bolts-=1

func on_attack(arc:PackedVector2Array,amount:float) -> void:
	if on(H.MIRROR):
		echo_time=0.16
		var offset:Vector2=double_at-p.position
		for i in arc.size():arc[i]+=offset
		p.orbit._strike(offset,0,amount*0.6/p.damage,-1,{},arc)

func on_hit(enemy,amount:float,passive:bool) -> void:
	if id==H.LANTERN and not valid(enemy):souls=mini(30,souls+1)
	if on(H.HALO):
		p._restore_hp(2)
		if is_instance_valid(enemy):effect("drain",enemy.global_position,0.32)
	if enemy==mark:
		if on(H.DAGGER):stored+=amount
		if on(H.GLOVE) and not valid(enemy):
			cooldown=0
			active=0
			mark=null
			effect("counter",p.position,0.42)
			say("Challenge won")
	if busy or passive:return
	if lightning and id==H.PLUME and valid(enemy):
		strike.call_deferred(enemy,p.damage,true)

func incoming(source) -> float:
	if not is_instance_valid(source):return 1.0
	var strength:float=p.patrons.outgoing(source) if p.patrons else 1.0
	return strength*(1.25 if source==mark and on(H.GLOVE) else 1.0)

func multiplier(enemy,direct:=false) -> float:
	if direct and p.repeat_contact(enemy):direct=false
	return (p.patrons.factor(enemy,direct) if p.patrons else 1.0)*(1.5 if (enemy==mark and on(H.GLOVE)) or (on(H.BELL) and not ("hp" in enemy) and G.distance(anchor,enemy.global_position)<205) else 1.0)

func strike(enemy,amount:float,lightning:=false,draw_link:=true) -> void:
	if not valid(enemy) or not can_use():return
	if not p.axes.can_track(enemy,INF):return
	var at:Vector2=p.axes.aim_point(enemy) if lightning or draw_link else Vector2.ZERO
	if lightning:
		effect("bolt",at,0.25)
	elif draw_link:p.orbit.arc_flash(p.position+Vector2.UP*12,at)
	busy=true
	p.passive_hit(enemy,amount,80)
	busy=false

func command(dt:float) -> void:
	command_wait-=dt
	if command_wait>0:return
	command_wait=0.7
	if not c.waves.active:
		for i in 2:
			var foe=nearest(1000)
			if foe: strike(foe,p.damage)
		return
	for ally in allies.keys():
		if not valid(ally):continue
		var target=null
		var dist:=INF
		for enemy in c.waves.mobs:
			if allies.has(enemy) or not valid(enemy):continue
			var d:float=G.distance(ally.position,enemy.position)
			if d<dist:
				target=enemy
				dist=d
		if target:
			ally.position=G.advance(ally.position,target.position,minf(dist,80))
			if dist<130:
				p.orbit.arc_flash(ally.position,target.position)
				strike(target,p.damage)

const Armor:=preload("res://crow_armor.gd")
func _draw() -> void:
	if id<0 or c.cleared:return
	var tone:=Color(H.LIST[id][4])
	var base:=Vector2.UP*14
	var at:=anchor-global_position
	var t:=floorf(clock*18)/18
	var age:=floorf(cast_age*30)/30
	for e in events:draw_event(e,tone)
	if id==H.GLASS and age<0.65:
		draw_rewind(age/0.65,tone)
	if id==H.PLUME:
		for j in bolts:
			var pt:=Vector2((j-1)*12,-38+roundf(2*sin(t*7+j)))
			draw_circle(pt,8,Color(tone,0.2))
			H.icon(self,id,pt,1)
	if id==H.BONE and age<1.1:
		var split:=minf(1,age*4)
		var result:Color=[Color.CYAN,Color.GOLD,Color.GREEN_YELLOW,Color.SALMON][wish]
		for side in [-1,1]:
			var end:=Vector2(side*(10+10*split),-32-12*split)
			draw_line(end,end+Vector2(-side*8,14),Color(tone,1-age/1.1),3)
		star(Vector2(0,-38),8+sin(t*8)*3,Color(result,1-age/1.1))
	if valid(mark):
		var point:Vector2=mark.global_position-global_position
		ring(point,32,tone,t*2,4)
		var center:=point+Vector2.UP*(48+roundf(sin(t*6)*2))
		H.icon(self,id,center,2)
		for side in [-1,1]:
			var x:float=side*(15+3*sin(t*7))
			draw_colored_polygon([center+Vector2(x,0),center+Vector2(x+side*6,-4),center+Vector2(x+side*6,4)],tone)
		if id==H.DAGGER:
			draw_arc(center,13,-PI/2,-PI/2+TAU*active/5,32,tone,2)
	for s in shots:
		if s.delay>0:continue
		var point:Vector2=s.at-global_position
		for j in s.tail.size():
			draw_circle(s.tail[j]-global_position,1+j*0.55,Color(tone,0.1+j*0.08))
		draw_circle(point,7,Color(tone,0.25))
		star(point,5,tone)
	if active<=0 and blink<=0:return
	match id:
		H.EGG,H.BUCKLER:
			var shell:=id==H.EGG
			var r:=22.0 if shell else 20+age*85
			draw_set_transform(base,0,Vector2(0.82,1.15) if shell else Vector2.ONE)
			draw_circle(Vector2.ZERO,r,Color(tone,0.24))
			draw_arc(Vector2.ZERO,r,0,TAU,16,tone,2)
			draw_arc(Vector2.ZERO,r-3,3.6,4.6,7,Color.WHITE,2)
			if shell:
				for j in 5:
					var v:=Vector2.from_angle(j*TAU/5)
					var crack:=clampf((age-j*0.26)*1.5,0,1)
					draw_polyline([v*r,v*(r-6*crack)+v.orthogonal()*4*crack,v*(r-11*crack)],tone,2)
			else:
				for k in 6:star(Vector2.from_angle(k*TAU/6+age*6)*r,4,tone)
			draw_set_transform(Vector2.ZERO)
		H.CANDLE,H.BELL:
			var candle:=id==H.CANDLE
			var r:=95 if candle else 205
			var fade:=minf(1,active*3) if candle else maxf(0,1-age)
			if fade<=0:return
			draw_set_transform(at,0,G.SCALE)
			draw_circle(Vector2.ZERO,r,Color(tone,fade*0.11))
			draw_arc(Vector2.ZERO,r,0,TAU,64,Color(tone,fade),2)
			draw_set_transform(Vector2.ZERO)
			ring(at,r-5,Color(tone,fade),t*0.7,12)
			for j in 3:
				var phase:=fmod(age*(0.65 if candle else 1.5)+j/3.0,1)
				ring(at,r*(phase if candle else 1-phase),Color(tone,fade*sin(phase*PI)*0.52),0,1)
			if candle:
				for j in 12:
					var pt:=at+Vector2.from_angle(j*TAU/12)*G.SCALE*88
					star(pt+Vector2.UP*roundf(6+5*sin(t*4+j)),3,Color(tone,fade))
				H.icon(self,id,at-Vector2(0,49),2)
				star(at+Vector2.UP*57,4+sin(t*12),tone)
		H.QUILL:
			draw_line(at,Vector2.ZERO,Color(tone,0.3),1)
			for j in 5:star(at*fmod(t*0.8+j*0.2,1),2,tone)
			ring(at,18,tone,t*2,3)
			H.icon(self,id,at+Vector2.UP*(40+roundf(3*sin(t*5))),2)
		H.MIRROR:
			var pos:=(double_at-global_position)*smoothstep(0,0.25,minf(age,active))
			ring(pos,13,tone,t*3,3)
			var sprite:Sprite2D=p.get_node("Runner") if p.get_node("Runner").visible else p.get_node("Standing")
			var src:=Rect2(64*sprite.frame,0,64,64) if sprite.hframes>1 else Rect2(Vector2.ZERO,sprite.texture.get_size())
			draw_set_transform(pos,0,Vector2(-1 if sprite.flip_h else 1,1))
			draw_texture_rect_region(sprite.texture,Rect2(sprite.position-src.size/2,src.size),src,Color(0.55,0.9,1,0.72))
			if echo_time>0:
				draw_set_transform(pos-Vector2(0,10),0,G.SCALE)
				draw_arc(Vector2.ZERO,p.SLASH_RADIUS*p.reach,0,TAU,40,Color(tone,echo_time/0.16),5)
		H.CROWN:
			for ally in allies:
				if valid(ally):
					var pt:Vector2=ally.global_position-global_position
					H.icon(self,id,pt+Vector2.UP*(42+roundf(sin(t*6)*2)),1)
			if not c.waves.active:
				for side in [-1,1]:
					var origin:=Vector2(44*side,-32+2*sin(t*6))
					Armor.torso(self,Transform2D(0,origin).scaled_local(Vector2.ONE*0.34),Color(1,0.88,0.6,0.85))
					draw_set_transform(Vector2.ZERO)
					draw_line(origin+Vector2(0,22),origin+Vector2(side*18,-12+14*pow(maxf(0,cos(age*TAU/0.7)),6)),tone,3)
		H.SWORD:
			var tip:=at-Vector2(0,170*smoothstep(0.21,0.40,active))
			for j in 5:
				draw_line(tip+Vector2.UP*(22*j),tip+Vector2.UP*(22*j+22),Color(tone,0.22-j*0.04),24-j*3)
			if age>=0.17:
				ring(at,12+200*(age-0.17),Color(tone,active*4),age,8)
				star(at,active*96,tone)
			draw_colored_polygon([tip,tip+Vector2(-8,-22),tip+Vector2(-6,-89),tip+Vector2(6,-89),tip+Vector2(8,-22)],tone)
			draw_line(tip,tip-Vector2(0,110),Color.WHITE,3)
			draw_line(tip-Vector2(19,87),tip+Vector2(19,-87),Color.GOLD,5)
		H.WING:
			var altitude:=sin(PI*active/1.5)
			ring(Vector2.ZERO,145,Color(tone,0.55),t,8)
			for side in [-1,1]:
				var root:=base+Vector2(9*side,-64*altitude)
				for j in 6:
					var dir:=Vector2.from_angle(-0.75+j*0.21+sin(t*13)*0.55)*Vector2(side,1)
					var mid:=root+dir*(21-j*2)
					var tip:=root+dir*(47-j*4)*minf(1,altitude*4+0.3)
					draw_colored_polygon([root,mid-dir.orthogonal()*6,tip,mid+dir.orthogonal()*6],tone.darkened(j*0.07))
					draw_line(root,tip,Color.WHITE,1)
		H.WRAPS:
			for i in 3:
				var band:=PackedVector2Array()
				for j in 15:
					var a:=i*TAU/3+t*7-j*0.13
					band.append(base+Vector2(19*cos(a),5*sin(a)+j-8).round())
				draw_polyline(band,tone,2)
				star(band[0],3,Color.WHITE)
		H.DICE:
			var pt:=Vector2(0,-42+roundf(sin(t*5)*2))
			draw_set_transform(pt,TAU*smoothstep(0,0.55,age),Vector2.ONE)
			draw_rect(Rect2(-9,-9,18,18),Color("401d35"))
			draw_rect(Rect2(-9,-9,18,18),tone,false,2)
			var face:=1+int(t*18)%6 if age<0.55 else 1+[0.5,1.0,1.5,2.0,3.0,4.0].find(boost)
			if face%2:draw_circle(Vector2.ZERO,1.5,Color.WHITE)
			for side in [-1,1]:
				if face>=2:draw_circle(Vector2(4,4)*side,1.5,Color.WHITE)
				if face>=4:draw_circle(Vector2(-4,4)*side,1.5,Color.WHITE)
				if face==6:draw_circle(Vector2(4,0)*side,1.5,Color.WHITE)
		H.EYE:
			var pt:=Vector2(0,-43)
			var opened:=minf(1,minf(age,active)*6)
			draw_set_transform(pt,0,Vector2(1,maxf(0.05,opened)))
			draw_colored_polygon([Vector2(-18,0),Vector2(0,-9),Vector2(18,0),Vector2(0,9)],tone)
			draw_circle(Vector2.ZERO,7,Color("201534"))
			star(Vector2(roundf(sin(t*3)*4),0),4,Color.WHITE)
			draw_set_transform(Vector2.ZERO)
			ring(Vector2.ZERO,22+fmod(age,1)*80,Color(tone,1-fmod(age,1)),-t,12)
		H.HALO:
			var pt:=Vector2(0,-38+roundf(sin(t*4)*2))
			draw_set_transform(pt,0,G.SCALE)
			draw_arc(Vector2.ZERO,15,0,TAU,24,Color("150f24"),7)
			draw_arc(Vector2.ZERO,18,0,TAU,24,tone,2)
			draw_set_transform(Vector2.ZERO)
			ring(pt,14,Color.WHITE,t*3,3)
			for j in 8:
				var h:=fmod(t*1.3+j/8.0,1)
				draw_circle(Vector2(sin(j*5+t)*17,-38*h),2,Color(tone,sin(h*PI)))
		H.BONE:
			ring(Vector2.ZERO,20,Color.GOLD if wish==1 else Color.SALMON,t*3,4)

func ring(at:Vector2,r:float,col:Color,angle:float,count:int) -> void:
	draw_set_transform(at,0,G.SCALE)
	for j in count:
		var start:=angle+j*TAU/count
		draw_arc(Vector2.ZERO,r,start,start+TAU*(1.0 if count==1 else 0.72)/count,maxi(5,60/count),col,3)
	draw_set_transform(Vector2.ZERO)

func star(at:Vector2,r:float,col:Color) -> void:
	draw_circle(at,r*1.4,Color(col,col.a*0.18))
	draw_line(at-Vector2.UP*r,at+Vector2.UP*r,col,2)
	draw_line(at-Vector2.RIGHT*r,at+Vector2.RIGHT*r,col,2)
	draw_rect(Rect2(at.round()-Vector2.ONE,Vector2.ONE*2),Color(Color.WHITE,col.a))

# Short-lived accents outlive instant casts and stay fixed at their world positions.
func effect(kind:String,at:Vector2,duration:float,end:=Vector2.ZERO) -> void:
	if events.size()>=48:events.pop_front()
	events.append({"kind":kind,"at":at,"end":end,"duration":duration,"age":0.0})

func draw_event(e:Dictionary,tone:Color) -> void:
	var at:Vector2=e.at-global_position
	var f:=clampf(e.age/e.duration,0,1)
	var ease:=1-(1-f)*(1-f)
	var col:=Color(tone,1-f)
	match e.kind:
		"bolt":
			var prev:=at
			for i in range(1,12):
				var next:=at+Vector2(roundf(sin(i*73+floorf(f*5))*13),-i*20)
				draw_line(prev,next,Color(tone,0.22*(1-f)),9)
				draw_line(prev,next,col,4)
				draw_line(prev,next,Color(Color.WHITE,1-f),1)
				if i%3==1:draw_line(next,next+Vector2(24*sin(i*7),-28),col,2)
				prev=next
			star(at,12*(1-f),col)
		"drain":
			star(at.lerp(Vector2.UP*14,f)+Vector2.UP*26*sin(PI*f),4,tone)
		"step":
			var end:Vector2=e.end-global_position
			var side:=at.direction_to(end).orthogonal()
			for i in 3:
				var off:=side*(i-1)*7*(1-f)+Vector2.UP*13
				draw_line(at.lerp(end,f)+off,end+off,col,2)
			for j in 8:
				var pt:=at.lerp(end,j/8.0)+side*sin(j*5)*ease*23
				draw_line(pt,pt+Vector2(6,-8)*(1-f),col,3)
		"cut","counter":
			var center:=at+Vector2.UP*16
			for side in [-1,1]:
				var v:=Vector2(side,1)*ease*38
				draw_line(center-v,center+v,col,5)
				draw_line(center-v,center+v,Color(Color.WHITE,1-f),1)
			star(center,22*(1-f),col)
		"break":
			for j in 18:
				var pt:=at+Vector2.from_angle(j*TAU/18)*G.SCALE*ease*(68+j%4*20)+Vector2.UP*(sin(PI*f)*(25+j%3*10))
				draw_set_transform(pt,j+f*7,Vector2.ONE*(1-f))
				draw_colored_polygon([Vector2(-4,2),Vector2(3,-8),Vector2(4,4)],col)
			draw_set_transform(Vector2.ZERO)
		"cast","equip","soul":
			var r:=18 if e.kind=="soul" else 35
			ring(at,6+r*ease,col,f,6)
			for j in 8:
				var pos:=at+Vector2.from_angle(j*TAU/8)*G.SCALE*r*ease
				star(pos+Vector2.UP*(j%3+1)*ease*9,3*(1-f),col)

func draw_rewind(f:float,tone:Color) -> void:
	var tint:=Color(tone,1-f)
	for j in range(1,rewind_path.size()):
		var at:=rewind_path[j]-global_position
		draw_line(at,rewind_path[j-1]-global_position,tint,2)
		if j%5==0:star(at,4,tint)
	var face:=Vector2.UP*15
	draw_arc(face,25,0,TAU,36,tint,2)
	for i in 12:
		var v:=Vector2.from_angle(i*TAU/12)
		draw_line(face+v*21,face+v*24,tint,2)
	for k in [1,3]:
		draw_line(face,face+Vector2.from_angle(-PI/2-TAU*f*k)*(10+3*k),tint,2)
