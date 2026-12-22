extends RefCounted

const Ground:=preload("res://floor_metric.gd")
const LIFT:=0.48
const RELEASE:=0.96
const LAND:=1.48
const END:=1.96
var time:=0.0
var side:=1.0
var contact:Vector2
var landing:Vector2
var grip:Vector2
var sword:Vector2
var old_z:int
var debug:bool

func begin(bird) -> void:
	var p=bird.player
	var court=bird.get_parent().court
	side=bird.mask_side
	contact=p.position
	var ray:Vector2=bird.lunge.axis
	landing=p._bounded(bird.position+ray*315*Ground.SCALE)
	# Near a wall, fling back into the room instead of pinning against the edge.
	if Ground.distance(landing,bird.position)<205:
		ray=(-bird.position/Ground.SCALE).normalized()
		landing=p._bounded(bird.position+ray*315*Ground.SCALE)
	if absf(ray.x)>0.1:side=signf(ray.x)
	old_z=p.z_index
	debug=p.get_node("Hitbox").visible
	p.set_physics_process(false)
	p.slash_left=0
	p.get_node("Slash").queue_redraw()
	p.move(Vector2.ZERO,0)
	p.z_index=4
	p.get_node("Hitbox").hide()
	court.get_node("HUD").hide()
	advance(bird,0)

func advance(bird,delta:float) -> void:
	time+=delta
	var p=bird.player
	var sprite=p.get_node("Standing")
	var t:=minf(END,floorf(time*24)/24.0)
	var lift:=smoothstep(0.07,LIFT,t)
	var fling:=smoothstep(RELEASE-0.16,RELEASE,t)
	var settle:=smoothstep(RELEASE,LAND,t)
	var angle:=lerpf(-0.08,-1.18,lift)+0.97*fling+0.58*settle
	sword=Vector2(side*cos(angle),sin(angle))*144
	grip=Vector2(side*(8+15*lift-17*settle),-24-32*lift+16*fling-12*settle)
	var anchor:Vector2=bird.position+(grip+sword*0.72)*bird.scale
	var center:Vector2
	var rotation:float
	if time<RELEASE:
		p.position=contact.lerp(Vector2(anchor.x,bird.position.y),lift)
		center=(contact+Vector2.UP*18).lerp(anchor,smoothstep(0,0.10,t))
		rotation=side*(0.45+0.78*lift)
	else:
		var u:=clampf((time-RELEASE)/(LAND-RELEASE),0,1)
		var release:Vector2=bird.position+Vector2(side*(23+cos(0.21)*104),-40-sin(0.21)*104)*bird.scale
		p.position=Vector2(release.x,bird.position.y).lerp(landing,u)
		center=release.lerp(landing+Vector2.UP*9,u)+Vector2.UP*4*u*(1-u)*76
		rotation=side*(1.23+(TAU+PI/2-1.23)*floorf(u*12)/12)
		if time>=LAND:
			var rise:=smoothstep(LAND+0.26,END,time)
			center.y-=9*rise
			rotation=side*PI/2*(1-rise)
	sprite.position=(center-p.position).round()
	sprite.rotation=rotation
	p.get_node("Shadow").scale=Vector2.ONE*clampf(1+sprite.position.y/240,0.34,1)
	bird.queue_redraw()
	if time>=END:finish(bird)

func finish(bird) -> void:
	var p=bird.player
	p.get_node("Standing").position=Vector2(0,-18)
	p.get_node("Standing").rotation=0
	p.get_node("Shadow").scale=Vector2.ONE
	p.get_node("Hitbox").visible=debug
	p.z_index=old_z
	p.set_physics_process(true)
	bird.get_parent().court.get_node("HUD").show()
	bird.mask_side=side
	bird.lunge.cinematic=null
	bird.lunge.enter(bird.lunge.Phase.WALK)
	bird.queue_redraw()

func camera(bird,cam:Camera2D) -> void:
	var focus:=smoothstep(0,0.28,time)*(1-smoothstep(RELEASE,LAND+0.38,time))
	var center:Vector2=bird.player.get_node("Standing").global_position
	cam.position=cam.position.lerp(center.lerp(bird.position+Vector2.UP*60,0.35),focus).round()
	cam.zoom*=1+0.38*focus
	var beat:=floori((time-LAND)*40)
	if beat>=0 and beat<6:cam.position+=Vector2(side*2,5)*(1 if beat%2==0 else -1)*(1-beat/6.0)

func draw(bird,impact:bool) -> void:
	var move=bird.lunge
	bird.draw_set_transform(Vector2.ZERO,0,Vector2(side,1))
	var drop:=roundi(2*(1-smoothstep(0.06,LIFT,time)))
	bird.draw_texture_rect(move.bodies[drop],Rect2(-55,-104,110,108),false)
	bird.draw_set_transform(Vector2.ZERO)
	move.draw_grip(bird,grip,sword,time>=LAND)
	if impact or time<LAND:return
	var u:=floorf((time-LAND)*18)/8
	var foot:Vector2=(landing-bird.position)/bird.scale
	for i in 14:
		var ray:=Vector2.from_angle(i*2.4)*Ground.SCALE
		var at:=foot+ray*(9+u*(27+i%5*7))+Vector2.UP*4*u*(1-u)*(7+i%4*5)
		bird.draw_rect(Rect2(at.round(),Vector2(5,3)),Color(0.81,0.73,0.65,1-u))
