extends RefCounted

# Positive angles follow the screen's clockwise direction. Distances are
# fractions of the wheel radius. Integrate independently of the display rate.
const ORDER:=[0,32,15,19,4,21,2,25,17,34,6,27,13,36,11,30,8,23,10,5,24,16,33,1,20,14,31,9,22,18,29,7,28,12,35,3,26]
const STEP:=1.0/240.0
const ARC:=TAU/37
const RAIL:=0.902
const BED:=0.55
var rotor:=0.0
var speed:=0.31
var angle:=-PI/2
var radius:=RAIL
var spin_rate:=0.0
var radial:=0.0
var height:=0.0
var lift:=0.0
var elapsed:=0.0
var bank:=0.0
var running:=false
var caught:=false
var result:=-1
var drag:=0.0
var last_pin:=-1

func launch(rng:RandomNumberGenerator) -> void:
	speed=rng.randf_range(1.85,2.85)
	spin_rate=-rng.randf_range(10.5,13.0)
	drag=rng.randf_range(0.185,0.235)
	radius=RAIL
	angle=-PI/2
	radial=0
	height=0
	lift=0
	elapsed=0
	bank=0
	last_pin=-1
	caught=false
	running=true
	result=-1

func advance(delta:float) -> void:
	bank+=delta
	while bank>=STEP:
		bank-=STEP
		_tick()

func _tick() -> void:
	var before:=angle-rotor
	speed=move_toward(speed,0.0,(0.13+speed*0.125)*STEP)
	rotor+=speed*STEP
	if not running:
		if result>=0:angle=rotor+before
		return
	elapsed+=STEP
	if not caught:
		# The banked rim holds the ball until centrifugal acceleration
		# falls below the downhill component of gravity.
		var inward:=24.0 if radius>0.76 else 37.0
		radial+=(radius*spin_rate*spin_rate-inward-2.4*radial)*STEP
		var old:=radius
		radius=minf(RAIL,radius+radial*STEP)
		if radius==RAIL:radial=minf(0,radial)
		spin_rate=move_toward(spin_rate,0.0,(drag*absf(spin_rate)+0.6)*STEP)
		spin_rate*=pow(old/radius,1.1)
		angle+=spin_rate*STEP
		# Eight fixed diamonds on the slope deflect the ball above the frets.
		var pin:=roundi(angle/(TAU/8))
		var offset:=angle-pin*TAU/8
		if radius<0.828 and radius>0.763 and absf(offset)<0.048 and pin!=last_pin:
			last_pin=pin
			spin_rate*=0.58+offset*3
			radial-=0.85
			lift=1.12
		if radius<0.69:
			caught=true
			spin_rate=(spin_rate-speed)*0.66
			lift=maxf(lift,0.72+absf(radial)*0.16)
	else:
		# In the rotating frame, raised dividers kick the ball into short
		# hops. Once it loses height, it can no longer clear a divider.
		var local:=before+spin_rate*STEP
		var slot:=roundi(before/ARC)
		if roundi(local/ARC)!=slot and height<0.038:
			if absf(spin_rate)>1.7:
				lift=0.72+absf(spin_rate)*0.12
				spin_rate*=0.68
				radial+=0.4
			else:
				local=slot*ARC+signf(spin_rate)*ARC*0.48
				spin_rate*=-0.34
		var error:=wrapf(local+ARC/2,0.0,ARC)-ARC/2
		spin_rate-=STEP*(spin_rate*2.65+error*52.0)
		angle=rotor+local
		radial+=((BED-radius)*68.0-radial*5.8)*STEP
		radius+=radial*STEP
		if radius<0.464 or radius>0.68:
			radius=clampf(radius,0.464,0.68)
			radial*=-0.4
		if absf(spin_rate)<0.04 and absf(error)<0.008 and absf(radius-BED)<0.01 and height<0.002 and absf(radial)<0.09:
			result=ORDER[posmod(roundi(local/ARC),37)]
			running=false
			height=0
			return
	lift-=11.0*STEP
	height+=lift*STEP
	if height<0:
		height=0
		lift=-lift*0.38 if lift< -0.25 else 0.0
