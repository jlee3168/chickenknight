extends "res://crow_art.gd"

const Moves := preload("res://assassin_moves.gd")
var moves: Moves
var mask_side := 1.0
var face_override:=0.0
var side_step:=0.0
var look_up:=0.0
var beak_tip:=Vector2.ZERO
const Reveal:=preload("res://assassin_reveal.gd")
var player: Node2D

# Hip travel, knee compression and torso angle share the wing's pose clock.
func _body_pose(t: float, bob: int) -> Transform2D:
	if t < 0:
		return Transform2D(0,Vector2(0,bob))
	var brace := smoothstep(4.42,5.0,t)-smoothstep(5.0,5.36,t)
	var sweep := smoothstep(5.0,5.49,t)-smoothstep(5.49,5.91,t)
	var check := smoothstep(5.51,5.92,t)-smoothstep(6.02,6.46,t)
	var gather := smoothstep(6.02,6.39,t)-smoothstep(6.39,6.77,t)
	var pull := smoothstep(6.36,6.77,t)-smoothstep(6.77,7.14,t)
	var thrust := smoothstep(6.78,7.24,t)-smoothstep(7.24,7.76,t)
	var shift := 3*brace-5*sweep+2*check-3*gather+2*pull-5*thrust
	var drop := 3*brace+2*sweep-check+4*gather-2*pull+3*thrust
	var lean := 0.06*brace-0.12*sweep+0.05*check-0.07*gather+0.05*pull-0.09*thrust
	var hip := Vector2(roundf(shift),-50+bob+roundf(drop))
	return Transform2D(lean,hip).translated_local(Vector2(0,50))


func _assassin(bob: int,tick: float, stance: float, crane := 1.0, intro_time := -1.0) -> void:
	var altitude:float=moves.kit.lift if moves and moves.kit else 0.0
	var body := _body_pose(intro_time,bob-roundi(altitude))
	if intro_time<0 and moves and (moves.kit or moves.state!=Moves.State.READY):
		# Pivot the shoulders over the planted hips as the hand changes sides.
		var lean:=0.10*cos(moves.blade)
		body=body.translated_local(Vector2(0,-50)).rotated_local(lean).translated_local(Vector2(0,50))
	var angle := body.get_rotation()
	var hip := body*Vector2(0,-50)
	var compression := hip.y+50
	# The mantle follows the shoulders while the lower lining trails the hips.
	var left := body*Vector2(-24,-82)
	var right := body*Vector2(22,-85)
	var drag := roundf(-angle*32)
	draw_set_transform(Vector2.ZERO)
	poly([left.x,left.y,right.x,right.y,45+drag,-4-altitude,22+drag,-19-altitude,13,-12-altitude,hip.x,hip.y+14,-25+drag,-15-altitude,-40+drag,-9-altitude],INK)
	poly([left.x,-66+compression,right.x,-67+compression,36+drag,-16-altitude,12,-30-altitude,7,-24-altitude,hip.x-5,hip.y+7,-28+drag,-25-altitude],Color("733742"))
	# Layer the long flight feathers behind the fitted cuirass.
	for s in [-1,1]:
		draw_set_transform_matrix(body.scaled_local(Vector2(s,1)))
		for j in 6:
			var x := 17+j*4
			var tip: int = x+9+drag*s+roundi(sin(tick*0.25+j)*2+stance*(5+3*s))
			var y := -26+j*4 if j<5 else -22
			if intro_time>=0:
				y -= roundi(maxf(0,compression+angle*s*tip-3))
			poly([x-9,-84,x+3,-77,tip+6,y-14,tip+7,y,tip-5,y-10,x-10,-50],INK)
			poly([x-6,-82,x,-76,tip+3,y-7,tip-4,y-15],NAVY)
			line(x,-72,tip+2,y-12,BLUE,2)
	for s in [-1,1]:
		draw_set_transform(Vector2.ZERO,0,Vector2(s,1))
		var knee := roundi(19+10*stance) if s<0 else roundi(13+4*stance)
		var heel := roundi(12+13*stance) if s<0 else roundi(20+6*stance)
		var joint := body*Vector2(s*7,-54)
		var bend := -29-roundi(altitude*1.18)
		var lift:=0.0
		if side_step*s>0:
			lift=absf(side_step)
			bend-=roundi(13*lift)
			heel+=roundi(16*lift)
		elif intro_time<0 and s==signf(cos(moves.aim)):
			lift=maxf(moves.leg_lift(),altitude/100.0)
			knee+=roundi(24*lift)
			bend-=roundi(23*lift)
			heel+=roundi(8*lift)
		if intro_time>=0:
			knee += roundi(0.64*hip.x*s+0.38*compression)
			bend += roundi(compression*0.44+s*angle*10)
		line(joint.x*s,joint.y,knee,bend,INK,16)
		line(joint.x*s,joint.y,knee,bend,NAVY,10)
		line(joint.x*s+4,joint.y+5,knee+4,bend-2,BLUE,3)
		var rise:=roundi(22*lift+altitude*1.13)
		line(knee,bend,heel,-15-rise,INK,8)
		line(knee,bend,heel,-15-rise,EDGE,3)
		line(heel,-16-rise,heel+3,-5-rise,INK,6)
		line(heel,-16-rise,heel+3,-5-rise,BLUE,3)
		poly([knee-7,bend-5,knee,bend-10,knee+7,bend-5,knee,bend+4],BLUE)
		line(knee-6,bend-5,knee,bend-8,SILVER,2)
		if lift>0:
			line(knee,bend-8,knee+6,bend-4,SILVER,2)
			line(heel,-15-rise,heel+3,-6-rise,EDGE,2)
		for j in 3:
			var toe: int = heel-7+j*9
			line(heel+3,-6-rise,toe,-4-rise,INK,5)
			line(toe,-4-rise,toe+4,1-rise,INK,3)
			line(heel+3,-7-rise,toe,-5-rise,EDGE,2)
			line(toe,-5-rise,toe+4,-rise,SILVER)
	draw_set_transform_matrix(body)
	poly([-22,-85,22,-84,11,-57,17,-49,0,-39,-15,-49,-11,-59],INK)
	for j in 4:
		var y := -77+j*8
		poly([-14,y,0,y+5,14,y,11,y+6,0,y+12,-11,y+6],BLUE if j==3 else NAVY)
		line(-12,y,0,y+5,EDGE,2)
		line(0,y+5,12,y,BLUE if j<3 else SILVER,2)
	# The crest and mask rise behind the high collar and wrapped wing.
	if intro_time>=0 and crane > 0:
		_head(body,stance,crane,intro_time)
	# Swept feather collar.
	for s in [-1,1]:
		draw_set_transform_matrix(body.scaled_local(Vector2(s,1)))
		for row in 3:
			for j in range(6,-1,-1):
				var x := j*5
				var y := -81-row*6+absf(3-j)*2
				var end := x+3+j*2
				poly([x-5,y,x+5,y-3,end+3,y+18-j,end-5,y+13,x-5,y+10],INK)
				poly([x-4,y,x+4,y-2,end,y+15-j],NAVY if row!=1 else BLUE)
				line(x-2,y,end,y+12-j,EDGE if row==2 else BLUE)
	if intro_time<0:
		_head(body,stance,crane,intro_time)


func _head(body: Transform2D, stance: float, crane: float, intro_time: float) -> void:
	var target := to_local(player.global_position)-Vector2(0,16)
	var peek := 0.0
	if intro_time>=0:
		peek = 1-smoothstep(6.1,6.82,intro_time)
	elif face_override!=0:
		mask_side=face_override
	elif absf(target.x)>14:
		mask_side = -signf(target.x)
	var neck := Vector2(-8*stance-8*peek*crane,42*(1-crane)-7*peek)
	draw_set_transform_matrix(body)
	line(0,-79,neck.x,neck.y-95,INK,19)
	var head := body*Transform2D((-0.20*peek+0.08*stance+look_up)*mask_side-body.get_rotation()*0.55,neck+Vector2(0,-92))
	head = head.scaled_local(Vector2(mask_side,1)).translated_local(Vector2(0,92))
	beak_tip=head*Vector2(-29,-101)
	draw_set_transform_matrix(head)
	poly([-9,-101,3,-116,19,-123,8,-112,25,-117,4,-102],INK)
	line(-4,-103,12,-118,BLUE,2)
	poly([-19,-103,-5,-111,11,-108,18,-94,6,-83,-9,-87],INK)
	poly([-16,-102,-3,-109,10,-106,14,-94,4,-87,1,-99],BLUE)
	poly([-30,-101,-5,-108,1,-101,-7,-91,-17,-83,-14,-94],EDGE)
	poly([-30,-101,-9,-103,-14,-94],SILVER)
	poly([-12,-99,0,-103,-4,-95,-15,-90],INK)
	var eye := Vector2(-8,-97)
	var gaze := (head.affine_inverse()*target-eye).normalized()
	draw_circle(eye,3.6,INK)
	draw_circle(eye,2.7,Color("91ffd2"))
	draw_circle(eye+gaze*1.15,1.45,INK)
	draw_circle(eye+Vector2(-1,-1),0.85,Color.WHITE)
	moves.eyes(self,eye)
	for j in 3:
		draw_circle(Vector2(-19+j*4,-101-j),1,INK)


func _blade(length := 145.0, held := true, aura:=0.0) -> void:
	if moves and moves.enchanted:aura=1.0
	var tip:=Vector2(-length,0)
	var root:=tip.lerp(Vector2(-13,0),aura)
	if aura>0:
		for width in [21,13,8]:
			draw_line(tip,root,Color(0.05,1,0.5,0.10 if width>13 else 0.22),width)
	line(21,0,-length+8,0,INK,5)
	poly([-length,0,-15,-2,-13,2],EDGE)
	line(-length+4,0,-16,-1,SILVER)
	poly([-31,0,-18,-5,-7,-12,-4,0,-7,12,-18,5],INK)
	poly([-26,0,-9,-8,-8,8],BLUE)
	line(-23,0,-9,-6,SILVER,2)
	line(-9,-10,-9,10,EDGE,2)
	if held:
		# Keep the knuckles distinct from the dark feathers behind the guard.
		draw_circle(Vector2.ZERO,8,INK)
		for j in 3:
			var x:=j*4-5
			line(x,-4,x+1,4,BLUE,3)
			line(x,-4,x+1,-1,SILVER,2)
		line(-4,4,3,5,EDGE,2)
	else:
		for j in 5:
			line(-3+j*4,-2,-1+j*4,2,EDGE,1)
	draw_circle(Vector2(20,0),3,EDGE)
	if aura>0:
		draw_line(tip,root,Reveal.GREEN,5)
		draw_line(tip,root,Reveal.WHITE,1.5)
		draw_circle(root,3,Reveal.WHITE)
		var shine:=smoothstep(0.83,1,aura)
		draw_polyline([Vector2(-25,0),Vector2(-8,-9),Vector2(-8,9),Vector2(-25,0)],Color(Reveal.GREEN,shine),2)
		draw_circle(Vector2(20,0),3,Color(Reveal.GREEN,shine))


func _feather(base:Vector2,tip:Vector2,w:float,color:Color,shine:Color,curve:float):
	var d:=tip-base
	if d.length()<4:return
	w=minf(w,d.length()*0.3)
	curve=minf(curve,d.length()*0.09)
	var n:=d.orthogonal().normalized()
	var mid:=base+d*0.53+n*curve
	var h:=base+d*0.17+n*curve*0.5
	draw_colored_polygon([base-n*w*0.6,h-n*w,mid-n*w*0.77,tip,mid+n*w,h+n*w,base+n*w*0.6],INK)
	draw_colored_polygon([base,h-n*w*0.81,mid-n*w*0.56,tip-d*0.09,mid+n*w*0.67,h+n*w*0.7],color)
	draw_colored_polygon([h+n*w*0.63,mid+n*w*0.6,tip-d*0.12,mid+n*w*0.31],shine)
	draw_line(h,mid,INK,1)
	draw_line(mid,tip-d*0.14,INK,1)

func _wing(t: float, bob: int) -> void:
	var rise := smoothstep(3.42,4.08,t)
	var reach := smoothstep(5.0,5.82,t)
	var fold := smoothstep(6.08,6.96,t)
	if rise<0.05 or fold>=1:return
	# Shoulder is fixed to the outside of the pauldron throughout the sweep.
	var body := _body_pose(t,bob)
	var root := body*Vector2(-31,-78)
	var follow := root-Vector2(-31,-78+bob)
	var elbow := root+Vector2(19,19).lerp(Vector2(-43,-7),reach)
	var wrist := elbow+Vector2(50,-27).lerp(Vector2(-32,-22),reach)
	var snap := sin(PI*smoothstep(5.5,6.21,t))
	elbow = elbow.lerp(root+Vector2(-6,18),fold)
	wrist = wrist.lerp(root+Vector2(-10,35),fold)
	wrist.y += 10*sin(PI*reach)-4*snap
	draw_set_transform(Vector2.ZERO,0,Vector2(1,rise))
	# The underside closes the gaps between the primaries over the blade.
	var wrap := 1-smoothstep(5.0,5.65,t)
	if wrap>0:
		var far := lerpf(-24,39,wrap)+follow.x
		poly([root.x,root.y,far,-87+follow.y,far-2,-12,root.x,0],INK)
		for i in 5:
			var base := Vector2(root.x+4+i*3,root.y+3+i*4)
			var end := Vector2(far,-102+8*i+follow.y)
			_feather(base,end,10,NAVY,BLUE,4)
	for j in range(17,-1,-1):
		var u := j/17.0
		var base := wrist.lerp(elbow,clampf((u-0.25)*2,0,1)).lerp(root,clampf((u-0.75)*3,0,1))
		var wrapped := Vector2(53-105*pow(u,1.7),-99+96*minf(1,2.3*u)+6*sin(PI*u))
		var extended := Vector2(-145-65*sin(u*PI)+62*u,-145+127*u)
		var stretch := smoothstep(5.06+0.26*u,5.87+0.19*u,t)
		var tip := wrapped.lerp(extended,stretch)+follow*0.45
		tip.y+= 40*sin(PI*stretch)-snap*4
		tip.x-= 16*sin(PI*stretch)
		tip=tip.lerp(Vector2(-52+u*29,-10-13*u),fold)
		tip+=Vector2(5*(j%2),3*sin(j*1.6))
		_feather(base,tip,12,NAVY if j%3==0 else BLACK,BLUE,6)
	for row in 3:
		for j in range(11,-1,-1):
			var u:=j/11.0
			var base:=wrist.lerp(elbow,minf(1,2*u)).lerp(root,maxf(0,2*u-1))
			var cover:=Vector2(12-48*u,39-10*row)
			var fan:=Vector2(-53+row*14,-17+u*54-7*row)
			var end:=cover.lerp(fan,reach).lerp(Vector2(-9,33-6*row),fold)
			end.y+=3*(j%2)
			_feather(base,base+end,9,NAVY,BLUE if row<2 else EDGE,2)
	draw_set_transform(Vector2.ZERO)
