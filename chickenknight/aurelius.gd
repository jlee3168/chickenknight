extends RefCounted

const Source:=preload("res://aurelius.png")
const Attack:=preload("res://aurelius_attack.gd")
const Ground:=preload("res://floor_metric.gd")
var attack:=Attack.new()
static var sheet:ImageTexture

func _init():
	if sheet:return
	var image:=Source.get_image()
	var colors:={Color("ffe681"):Color("ffce57"),Color("ffca42"):Color("ffce57"),Color("eaa82a"):Color("d99530"),Color("c17a16"):Color("d99530"),Color("92551b"):Color("854924"),Color("68401c"):Color("854924")}
	for y in image.get_height():
		for x in image.get_width():
			var col:=image.get_pixel(x,y)
			if colors.has(col):image.set_pixel(x,y,colors[col])
	sheet=ImageTexture.create_from_image(image)
const Clock:=preload("res://pose_clock.gd")
const SUN:=Color("ffbd34")
const LIGHT:=Color("fff6c2")
const CROSS:=3.25
const BURST:=4.42
const END:=6.55
const HOLDS:=[0,0,1,2,2,3,4,5]
var idle:=0.0
const Reveal:=preload("res://aurelius_reveal.gd")
var reveal:Reveal
var awake:=false
var departing:=false

func airborne() -> bool:
	return awake and attack.move==attack.Move.SUNFALL and attack.solar.height(Clock.sample(attack.time))>0

func depart(bird):
	awake=false
	departing=true
	attack=Attack.new()
	reveal=preload("res://aurelius_departure.gd").new()
	reveal.begin(bird)



func transitioning() -> bool:
	return reveal!=null and not awake

func begin_reveal(bird):
	attack=preload("res://aurelius_twins.gd").new()
	reveal=Reveal.new()
	reveal.begin(bird)


func advance(dt:float) -> bool:
	var last:=Clock.frame(idle)
	idle=fmod(idle+dt,1.44)
	return Clock.frame(idle)!=last

func camera(route,cam,t:float):
	var target:Vector2=route.court._fight_camera(route.origin)
	var zoom:Vector2=cam.zoom
	var focus:=smoothstep(1.55,2.9,t)
	var back:=smoothstep(5.22,END,t)
	var snap:=smoothstep(BURST-0.05,BURST+0.23,t)
	var shot:Vector2=(route.player.position+Vector2.UP*18).lerp(route.origin+Vector2.UP*71,focus)
	cam.position=shot.lerp(target,back)
	cam.zoom=Vector2.ONE*lerpf(lerpf(2.35,2.65,focus)-snap*0.91,zoom.x,back)
	for hit in [CROSS,BURST]:
		var age:float=t-hit
		if age>=0 and age<0.32:
			cam.position+=Vector2(sin(age*110),cos(age*87))*(6 if hit==BURST else 2)*pow(1-age/0.32,2)
	cam.position=cam.position.round()

func piece(c,r:Rect2,pivot:=Vector2.ZERO):
	c.draw_texture_rect_region(sheet,Rect2(r.position-pivot,r.size),r)

func visor(c,strength:float):
	for side in [-1,1]:
		var at:=Vector2(side*6,-43)
		for j in 4:
			c.draw_circle(at,6-j,Color(SUN,strength*0.095))
		c.draw_line(at+Vector2(side*3,-1),at-Vector2(side*2,0),Color(SUN,strength),1)
		c.draw_rect(Rect2(at,Vector2(2,1)),Color(LIGHT,strength))

func draw(c,intro):
	if not intro and transitioning():
		reveal.draw(c,self)
		return
	if awake:
		reveal.relics(c,self,Reveal.END)
	var t:float=Clock.sample(intro.time) if intro else END
	var age:=t-BURST
	var cross:=smoothstep(2.32,CROSS,t)
	var charge:=smoothstep(CROSS,BURST,t)
	var open:=smoothstep(BURST-0.04,BURST+0.18,t)
	var settle:=smoothstep(BURST+0.5,END-0.18,t)
	var guard:=cross*(1-open)
	var spread:=open*(1-settle)
	var flare:=open*(1-smoothstep(BURST+0.22,END,t))
	var dip:=roundf(3*guard-2*spread)
	c.draw_set_transform(Vector2.ZERO,0,Vector2(1,0.34))
	c.draw_circle(Vector2.ZERO,46,Color("3a27455c"))
	c.draw_circle(Vector2.ZERO,34,Color("30203f63"))
	c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*2)
	if intro:
		c.draw_rect(Rect2(-900,-600,1800,1200),Color(0.08,0.035,0.06,0.43*cross*(1-open)))
		for i in 8:
			c.draw_circle(Vector2(0,-34),52-i*6,Color(SUN,0.036*guard+0.12*flare))
		if age>0 and age<1.6:
			for i in 24:
				var ray:=Vector2.from_angle(i*TAU/24)
				var tip:=ray*(62+38*sin(i*9.2)+age*28)
				c.draw_colored_polygon([Vector2(0,-33),Vector2(0,-33)+tip.rotated(0.047),Vector2(0,-33)+tip.rotated(-0.047)],Color(LIGHT,flare*0.52))
	if awake:
		attack.draw_twins(c,self)
	elif not intro and attack.mode!=Attack.Mode.IDLE:
		combat(c)
	elif t<2.32 or t>=END-0.18:
		var frame:int=HOLDS[int(idle/0.18)%8]
		c.draw_texture_rect_region(sheet,Rect2(-32,-73,64,74),Rect2(frame*64,0,64,74))
		visor(c,0.43+0.12*sin(idle*TAU/1.44))
	else:
		body(c,dip,0,0.43+0.55*charge*(1-settle))
		shield_at(c,Vector2(20-27*guard+12*spread,-26-9*guard-5*spread),-0.63*guard+0.27*spread)
		var fist:=Vector2(-21+19*guard-10*spread,-31-3*guard-5*spread)
		c.draw_set_transform(fist.round()*2,1.01*guard-0.68*spread,Vector2.ONE*2)
		piece(c,Rect2(0,0,17,65),Vector2(11,42))
		piece(c,Rect2(13,65,4,6),Vector2(11,42))
	c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*2)
	if age>=0 and age<0.16:
		c.draw_rect(Rect2(-900,-600,1800,1200),Color(LIGHT,0.74*(1-age/0.16)))
	for hit in [CROSS,BURST]:
		var dt:float=t-hit
		if dt<0 or dt>1.3:continue
		var burst:bool=hit==BURST
		var u:=dt/(1.3 if burst else 0.42)
		if u>=1:continue
		if burst:
			c.draw_set_transform(Vector2.ZERO,0,Vector2(2,1))
			for j in 3:
				var radius:=12+195*(1-pow(1-u,2))-j*5
				c.draw_arc(Vector2.ZERO,radius,0,TAU,96,Color(LIGHT if j==0 else SUN,1-u),3-j)
		c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*2)
		for i in (36 if burst else 14):
			var ray:=Vector2.from_angle(i*2.4)*Vector2(1,0.5)
			var at:=ray*(12+u*(55+i%7*13)) if burst else Vector2(-4,-35)+ray*u*34
			at.y-=absf(sin(PI*minf(1,u*1.35)))*(12+i%6*6)
			var stone:=burst and i%3!=0
			var size:=Vector2(3+i%4,2+i%3) if stone else Vector2(1,3)
			c.draw_rect(Rect2(at.round(),size),Color(Color("87584b") if stone else LIGHT,1-u*u))
			if stone:c.draw_rect(Rect2(at.round(),Vector2(size.x-1,1)),Color(SUN,1-u*u))
	c.draw_set_transform(Vector2.ZERO)
	if not intro:projectiles(c)

func body(c,dip:float,look:float,shine:float,gaze:=Vector2.DOWN,twist:=0.0,headless:=false):
	# Reconstruct the hidden cloak behind the shield from the left hem.
	c.draw_set_transform(Vector2.ZERO,0,Vector2(-2,2))
	piece(c,Rect2(18,40,7,26),Vector2(32,73))
	c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*2)
	piece(c,Rect2(18,58,28,15),Vector2(32,73))
	piece(c,Rect2(17,65,33,8),Vector2(32,73))
	c.draw_set_transform(Vector2(6*twist,dip*2),0,Vector2.ONE*2)
	piece(c,Rect2(17,37,26,22),Vector2(32,73))
	# Eight compass poses, with the helmet leading the shoulders.
	var view:=roundi(angle_difference(PI/2,gaze.angle())/(PI/4))
	var side:=-1 if view>0 else 1
	var depth:=absi(view)
	var neck:=Vector2(look,dip+roundf(2*gaze.y)-2)
	c.draw_set_transform(neck*2,look*0.018,Vector2(side*2,2))
	if headless:return
	piece(c,Rect2(17,0,30,37),Vector2(32,73))
	if depth==0:
		visor(c,shine)
		return
	# Fluted rear plate closes over the visor as the helmet turns away.
	var edge:=[0,-3,3,9,12][depth] as int
	for y in 14:
		var half:=11-maxi(0,y-8)-maxi(0,2-y)
		var right:=mini(edge,half)
		c.draw_rect(Rect2(-half,y-50,right+half,1),Color("854924"))
		c.draw_rect(Rect2(1-half,y-50,maxi(0,right+half-2),1),Color("d99530"))
		if y<10:c.draw_rect(Rect2(-half+2,y-50,2,1),SUN)
	if depth<4:
		var eye:=Vector2(6+depth,-43)
		c.draw_circle(eye,3,Color(SUN,0.32))
		c.draw_rect(Rect2(eye,Vector2(4,1)),LIGHT)
		c.draw_colored_polygon([Vector2(10,-46),Vector2(16,-42),Vector2(11,-40)],SUN)
	else:
		c.draw_rect(Rect2(-1,-51,2,14),LIGHT)
		c.draw_rect(Rect2(-8,-41,16,2),SUN)

func shield_at(c,at:Vector2,angle:float):
	c.draw_set_transform(at.round()*2,angle,Vector2.ONE*2)
	# Follow the curved rim so no shoulder or cloak pixels travel with it.
	for band in [Rect2(48,33,16,3),Rect2(46,36,18,1),Rect2(45,37,19,2),Rect2(43,39,21,4),Rect2(42,43,22,9),Rect2(43,52,21,3),Rect2(44,55,20,2),Rect2(45,57,19,2),Rect2(47,59,17,3)]:
		piece(c,band,Vector2(52,47))

# The spear is drawn tip-first. Use the original gilded point without the baked-in hand.
func spear(c,tip:Vector2,shaft:Vector2):
	c.draw_set_transform(tip,shaft.angle()+PI/2)
	var end:=shaft.length()
	c.draw_line(Vector2.ZERO,Vector2(0,end),Color("271520"),6)
	c.draw_line(Vector2.ZERO,Vector2(0,end),SUN,3)
	c.draw_line(Vector2(1,8),Vector2(1,end),LIGHT,1)
	c.draw_texture_rect_region(sheet,Rect2(-8,0,16,28),Rect2(1,5,11,18))
	c.draw_set_transform(Vector2.ZERO)

func halo(c,at:Vector2,r:float,phase:float,power:float):
	if power<=0:return
	c.draw_circle(at,r*1.2,Color(SUN,0.13*power))
	c.draw_arc(at,r,0,TAU,32,Color(SUN,power),1.5)
	for i in 4:
		var ray:=Vector2.from_angle(phase+i*PI/2)
		var mid:=at+ray*r
		var side:=ray.orthogonal()*r*0.1
		c.draw_colored_polygon([mid-ray*r*0.36,mid+side,mid+ray*r*0.47,mid-side],Color(LIGHT,power))

func thrown_shield(c):
	var a:=attack
	var height:=lerpf(52,22,smoothstep(0,0.2,a.time-Attack.RELEASE))
	if a.time>=Attack.RETURN_AT:
		height=lerpf(52,22,smoothstep(0,160,Ground.distance(a.disc,c.position+Vector2(40,0))))
	var at:Vector2=a.disc-c.position+Vector2.UP*height
	var last:=at
	for i in a.trail.size():
		var next:Vector2=a.trail[i]-c.position+Vector2.UP*height
		var strength:=1-i/9.0
		c.draw_line(last,next,Color(SUN,0.35*strength),strength*36)
		c.draw_line(last,next,Color(LIGHT,strength),strength*5)
		last=next
	var turn:=Clock.sample(a.time)*15
	halo(c,at,31,turn*0.35,1)
	shield_at(c,at/2,turn)
	c.draw_set_transform(Vector2.ZERO)
	if a.bounce_age<0.23:
		var u:=a.bounce_age/0.23
		halo(c,a.spark-c.position+Vector2.UP*22,20+34*u,-u,1-u)

func projectiles(c):
	if attack.flying:thrown_shield(c)
	for s in attack.spears:
		var at:Vector2=s.point-c.position
		if s.sky:
			if s.age<Attack.TRACK:continue
			var fall:=clampf((s.age-Attack.TRACK)/Attack.FALL,0,1)
			var fade:=smoothstep(Attack.TRACK+Attack.FALL,Attack.TRACK+Attack.FALL+0.32,s.age)
			halo(c,at+Vector2.UP*64,18+fade*20,s.age*5,1-fade)
			at.y-=380*(1-fall*fall)
			if fall<1:c.draw_line(at,at+Vector2.UP*250,Color("ffdc5966"),10)
			else:
				for i in 7:
					var ray:=Vector2.from_angle(i*TAU/7)*Ground.SCALE
					c.draw_line(at+ray*fade*30,at+ray*fade*46-Vector2.DOWN*sin(fade*PI)*14,Color(LIGHT,1-fade),3)
			spear(c,at,Vector2.DOWN*(95-65*fade))
		else:
			at.y-=lerpf(62,14,smoothstep(0,0.2,s.age))
			var dir:=s.dir*Ground.SCALE
			c.draw_line(at,at-dir*140,Color("ffce4566"),9)
			halo(c,at-dir*23,13,s.age*9,0.9)
			spear(c,at,dir*94)

func combat(c):
	var a:=attack
	var t:=Clock.sample(a.time)
	var aim:=a.facing
	var look:=aim.x*3
	var dip:=0.0
	var shield:=Vector2(20,-26)
	var tilt:=0.0
	var hand:=Vector2(-21,-31)
	var tip:=hand+Vector2(-7,-36)
	var holding:=true
	var block:=0.0
	var gaze:=Vector2.DOWN
	var twist:=0.0
	if a.mode==Attack.Mode.IDLE:
		dip=roundf(sin(idle*TAU/1.44))
	elif a.mode in [Attack.Mode.CHARGE,Attack.Mode.THRUST]:
		var charging:=a.mode==Attack.Mode.CHARGE
		var ray:=aim*Ground.SCALE
		var brace:=smoothstep(0,0.24,t) if charging else 1.0
		var recovery:=0.0 if charging else smoothstep(0.54,1.15,t)
		var jab:=0.0 if charging else a.stab_length()/Attack.LONG_REACH
		var weight:=brace*(1-recovery)
		var side:=1 if aim.x>=0 else -1
		gaze=Vector2.from_angle(lerp_angle(PI/2,aim.angle(),weight))
		twist=side*weight
		dip=roundf(weight*(4+3*jab))
		look=aim.x*weight*5
		var drive:=smoothstep(Attack.BRACE-0.09,Attack.BRACE,t) if charging else 1-smoothstep(0,Attack.DRAW_BACK,t)
		shield=shield.lerp(Vector2(0,-23)+ray*(17+12*drive)-Vector2(side*16*jab,0),weight)
		tilt=aim.x*0.38*drive
		hand=hand.lerp(Vector2(-side*7,-21)+ray*(-15+45*jab),weight)
		tip=tip.lerp(hand+Vector2(-side*14,-40),weight)
		tip=tip.lerp(ray*Attack.LONG_REACH*0.5+Vector2.UP*8,jab*(1-recovery))
		if charging and a.time>=Attack.BRACE:
			for i in 5:
				var at:=shield+Vector2(0,i*6-12)
				c.draw_line(at,at-ray*(44+i%3*13),Color(1,0.75,0.2,0.38),4)
		if not charging and a.time<0.16:
			c.draw_arc(shield,15+a.time*145,0,TAU,36,Color(LIGHT,1-a.time/0.16),2)
		if jab>0 and a.time<Attack.DRAW_BACK+Attack.STAB+0.12:
			var fade:=1-smoothstep(Attack.DRAW_BACK+Attack.STAB,Attack.DRAW_BACK+Attack.STAB+0.12,a.time)
			for i in 5:
				var trail:=ray.orthogonal().normalized()*(i-2)*2.4
				c.draw_line(hand+trail,tip+trail*0.15,Color(SUN,0.58*fade),4)
			c.draw_line(hand,tip,Color(LIGHT,fade),4)
	elif a.mode in [Attack.Mode.VOLLEY,Attack.Mode.BOOMERANG]:
		var toss:=a.mode==Attack.Mode.BOOMERANG
		var elapsed:=maxf(0,a.time-(Attack.RELEASE if toss else 0.0))
		var duration:float=(7 if toss else 5)*Attack.PERIOD
		var beat:=fmod(Clock.sample(elapsed),Attack.PERIOD) if elapsed<duration else 0.0
		var wind:=smoothstep(0,0.35,beat)
		var cast:=smoothstep(0.35,0.46,beat)
		var pull:=1-smoothstep(0.48,Attack.PERIOD,beat)
		hand+=Vector2(-5*wind,-14*wind)*pull+aim*Ground.SCALE*18*cast*pull
		var raised:=Vector2(-7,-36)
		var release:=aim*Ground.SCALE
		tip=hand+Vector2.from_angle(lerp_angle(raised.angle(),release.angle(),wind))*lerpf(37,31,wind)
		dip=roundf((5*cast-2*wind)*pull)
		holding=fmod(elapsed,Attack.PERIOD)<0.43 or elapsed>=duration
		shield.x-=5*wind*pull
		if toss and not a.flying:
			var draw:=sin(PI*t/Attack.RELEASE)
			shield+=Vector2(-20,-9)*draw
			twist=-draw
			tilt=-draw*0.65
			dip=3*draw
			halo(c,shield,17,t*4,1)
	elif a.mode==Attack.Mode.COUNTER:
		# The gaze snaps to the attacker before the shield and stance follow.
		var turn:=smoothstep(Attack.TURN,Attack.LOAD,t)
		var recovery:=smoothstep(0.65,1.18,t)
		var extension:=smoothstep(Attack.LOAD,Attack.LOAD+Attack.TRAVEL,t)
		block=turn*(1-recovery)
		var turn_side:=1.0 if a.prior.angle_to(aim)>=0 else -1.0
		gaze=Vector2.from_angle(lerp_angle(aim.angle(),PI/2,recovery))
		twist=turn_side*sin(PI*turn)*(1-recovery)
		look=roundf(4*gaze.x+twist*3)
		dip=roundf((5*extension-2*turn)*(1-recovery))
		shield=shield.lerp(aim*Ground.SCALE*18+Vector2.UP*26,block)
		tilt=aim.x*block*0.46
		hand=hand.lerp(Vector2(0,-22)+aim*Ground.SCALE*(9+23*extension),block)
		var point:=aim*Ground.SCALE*(62+50*extension)+Vector2.UP*9
		tip=tip.lerp(point,block)
		if extension>0 and recovery==0:
			c.draw_line(hand,tip,Color(1,0.81,0.18,0.48),12)
			c.draw_line(hand,tip,Color(1,0.95,0.6,0.44),7)
		if a.time<Attack.TURN:shield=Vector2(6,-32)
	else:
		var resting:=a.mode==Attack.Mode.RECOIL
		var recover:=smoothstep(0.6,Attack.REST,t) if resting else 0.0
		var u:=1.0 if resting else smoothstep(0,Attack.WIND,t)
		var angle:=aim.angle()+(Attack.ARC if resting else a.arc_at(t))
		var ray:=Vector2.from_angle(angle)*Ground.SCALE
		hand=hand.lerp(Vector2(0,-23)+ray*19,u*(1-recover))
		tip=tip.lerp(ray*Attack.REACH/2+Vector2.UP*10,u*(1-recover))
		dip=roundf(5*u*(1-recover))
		shield+=Vector2(-12*ray.x,-7)*u*(1-recover)
		look=ray.x*4*(1-recover)
		gaze=Vector2.from_angle(lerp_angle(aim.angle(),PI/2,recover))
		if not resting and a.time>=Attack.WIND:
			angle=aim.angle()+a.arc_at(a.time)
			tip=Vector2.from_angle(angle)*Ground.SCALE*Attack.REACH/2+Vector2.UP*10
			for i in 10:
				var trail:=Vector2.from_angle(aim.angle()+a.arc_at(a.time-i*0.008))*Ground.SCALE
				c.draw_line(Vector2(0,-20),trail*Attack.REACH/2+Vector2.UP*10,Color(SUN,0.62-i*0.06),6)
	var radiance:=0.0
	match a.mode:
		Attack.Mode.CHARGE:radiance=smoothstep(0,Attack.BRACE,t)
		Attack.Mode.THRUST:radiance=1-smoothstep(Attack.DRAW_BACK,0.62,t)
		Attack.Mode.SWEEP:radiance=smoothstep(0,Attack.WIND,t)
		Attack.Mode.COUNTER:radiance=1-smoothstep(Attack.LOAD,0.6,t)
	halo(c,Vector2(look,-45+dip),24,t*2,radiance)
	body(c,dip,roundf(look),0.85,gaze,twist)
	if not a.flying:shield_at(c,shield,tilt)
	if a.mode==Attack.Mode.CHARGE:halo(c,Vector2.ZERO,17,t*4,radiance)
	if block>0 and a.time<Attack.LOAD+0.1:
		c.draw_arc(Vector2.ZERO,16,0,TAU,24,LIGHT,2)
	c.draw_set_transform(Vector2.ZERO)
	if holding:
		halo(c,tip*2,16,t*5,radiance)
		spear(c,tip*2,(tip-hand)*2.65)
	c.draw_set_transform(hand.round()*2,0,Vector2.ONE*2)
	piece(c,Rect2(7,39,9,7),Vector2(11,42))
	c.draw_set_transform(Vector2.ZERO)
