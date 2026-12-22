extends Node2D

const Ground:=preload("res://floor_metric.gd")
const Birds:=preload("res://hatchlings.gd")
const SPEED:=600.0
const LIFETIME:=1.6
const RADIUS:=12.0
var shots:Array[Dictionary]=[]
@onready var player:=get_parent()
@onready var court:Node=player.battlefield()

func _ready() -> void:
	top_level=true
	global_position=Vector2.ZERO
	z_index=3

func reset() -> void:
	shots.clear()
	queue_redraw()

func can_track(enemy,lock_range:=Birds.AXE_RANGE) -> bool:
	if not is_instance_valid(enemy) or not enemy.is_visible_in_tree() or enemy.is_queued_for_deletion():return false
	if lock_range!=INF and Ground.distance(player.global_position,enemy.global_position)>lock_range:return false
	if player.opponent:return enemy==player.opponent and enemy.health>0
	if court.waves.active or (court.waves.mage_summons and "hp" in enemy):
		if enemy.has_method("summoned"):
			return enemy.summoned() and enemy.state!=enemy.State.RISE
		return "hp" in enemy and not player.relic.allies.has(enemy) and enemy.hp>0 and enemy.mode!=enemy.Mode.ARRIVE
	if court.guard_active():return enemy==court.get_node("Guard") and enemy.health>0
	if court.in_branch():
		var crow:=court.get_node("Route/Crow")
		if not crow.vulnerable():return false
		if enemy==crow or enemy==crow.partner():return enemy.health>0
		return crow.health>0 and crow.ring.active and not crow.ring.stage_three and enemy in crow.ring.copies
	return court.room==court.Room.ARENA and enemy==court.get_node("Owl") and enemy.health>0 and not enemy.in_transition() and not enemy.throwing()

func aim_point(enemy) -> Vector2:
	if "hp" in enemy:return enemy.global_position+Vector2.UP*10
	if player.opponent:return enemy.global_position+Vector2.UP*12
	if court.room==court.Room.ARENA and enemy==court.get_node("Owl"):return enemy.leg_box().get_center()
	if court.in_branch():
		var crow:=court.get_node("Route/Crow")
		return enemy.global_position+crow.hurtbox.get_center()*crow.scale
	return enemy.global_position+Vector2.UP*10

func nearest(at:Vector2,lock_range:=Birds.AXE_RANGE,include_images:=false):
	if player.opponent:return player.opponent if can_track(player.opponent,lock_range) else null
	var candidates:Array=[]
	if court.waves.mage_summons:candidates.append_array(court.waves.mobs)
	if court.waves.active:
		candidates.append_array(court.waves.mobs)
		candidates.append_array(court.waves.soldiers)
	elif court.guard_active():
		candidates.append(court.get_node("Guard"))
	elif court.in_branch():
		var crow:=court.get_node("Route/Crow")
		candidates.append(crow)
		if crow.partner():candidates.append(crow.partner())
		# Only axe collisions can disperse a mage image. It has no health.
		if include_images and crow.ring.active and not crow.ring.stage_three:candidates.append_array(crow.ring.copies)
	elif court.room==court.Room.ARENA:
		candidates.append(court.get_node("Owl"))
	var best=null
	var distance:=INF
	for enemy in candidates:
		if not can_track(enemy,lock_range):continue
		if court.descent.visible and not court.descent.layout.clear_line(player.global_position,enemy.global_position):continue
		var gap:=Ground.distance(at,enemy.global_position)
		if gap<=distance:
			best=enemy
			distance=gap
	return best

func launch(target,offset:=0.0) -> void:
	var at:Vector2=player.global_position+Vector2.UP*16
	var dir:=((aim_point(target)-at)/Ground.SCALE).normalized().rotated(offset)
	shots.append({"target":target,"point":at,"dir":dir,"age":0.0,"crit":player.critical,"lightning":player.relic.lightning,
		"swing":player.swing_hits,"damage":player.slash_damage(),"size":player.reach,"tail":[at]})
	queue_redraw()

func advance(delta:float) -> void:
	if shots.is_empty():return
	if court.cleared or court.get_node("Route").intro:
		reset()
		return
	for i in range(shots.size()-1,-1,-1):
		var shot:=shots[i]
		shot.age+=delta
		if shot.age>LIFETIME:
			shots.remove_at(i)
			continue
		var point:Vector2=shot.point
		var dir:Vector2=shot.dir
		var travel:=SPEED*delta
		# Once the axe itself exits the radius it coasts for the remaining flight.
		var inside:=Ground.distance(point,player.global_position+Vector2.UP*16)<=Birds.AXE_RANGE
		if not inside:
			shot.target=null
		elif not can_track(shot.target):
			shot.target=nearest(point,Birds.AXE_RANGE,true)
		if shot.target!=null:
			var gap:Vector2=(aim_point(shot.target)-point)/Ground.SCALE
			dir=gap.normalized() if gap.length()<62 else dir.slerp(gap.normalized(),minf(1,delta*12))
			travel=minf(gap.length(),travel)
			shot.dir=dir
		shot.tail.push_front(point)
		if shot.tail.size()>5:shot.tail.pop_back()
		var steps:=maxi(1,ceili(travel/10))
		for step in steps:
			var next:Vector2=shot.point+dir*Ground.SCALE*travel/steps
			if court.descent.visible and not court.descent.layout.clear_line(shot.point+Vector2.DOWN*16,next+Vector2.DOWN*16):
				shots.remove_at(i)
				break
			shot.point=next
			if player.axe_impact(footprint(shot),shot):
				shots.remove_at(i)
				break
		if not player.is_physics_processing() or get_tree().paused:break
	queue_redraw()

func footprint(shot:Dictionary) -> PackedVector2Array:
	var arc:=PackedVector2Array()
	for i in 16:
		arc.append(shot.point+Vector2.from_angle(TAU*i/16)*RADIUS*shot.size)
	return arc

func _draw() -> void:
	for shot in shots:
		var at:Vector2=shot.point.round()
		var tint:=Color("ffcc56") if shot.crit else Color("a3eaff")
		for i in range(1,shot.tail.size()):
			draw_line(shot.tail[i-1],shot.tail[i],Color(tint,0.65-i*0.12),6-i)
		draw_line(at,shot.tail[0],tint,5)
		var angle:=floorf(shot.age*30)*PI/4
		draw_set_transform(at,angle,Vector2.ONE*shot.size)
		draw_arc(Vector2.ZERO,13,-2.8,-0.65,10,Color(tint,0.72),3)
		draw_set_transform(at+Vector2.UP.rotated(angle)*6*shot.size,angle,Vector2.ONE*shot.size)
		Birds.weapon(self,Birds.OWLET,1.0)
		draw_set_transform(Vector2.ZERO)
		if court.get_node("Owl").dev_mode:
			draw_colored_polygon(footprint(shot),Color("ffa21b65"))
