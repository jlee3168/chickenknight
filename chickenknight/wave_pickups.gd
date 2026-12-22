extends RefCounted

const Ground:=preload("res://floor_metric.gd")
const Items:=preload("res://blessings.gd")
enum { NUKE, MAGNET, SILVER }
const NAMES:=["Nuke","Magnet","Silver Shower"]
const DETAILS:=["Mobs cleared · Heavy statue damage","Gathering loose XP","Every mob drops silver"]
const TINT:=[Color("ff7331"),Color("64eaff"),Color("c0e2ff")]
const SILVER_TIME:=15.0
const NOTICE_TIME:=1.65
const BLAST_TIME:=0.65
var rng:=RandomNumberGenerator.new()
var drops:Array[Dictionary]=[]
var silver_left:=0.0
var silver_duration:=0.0
var notice:=-1
var age:=0.0
var blast:=0.0
var center:=Vector2.ZERO

func reset() -> void:
	drops.clear()
	silver_left=0
	silver_duration=0
	notice=-1
	blast=0

func drop(at:Vector2) -> void:
	# Mutually exclusive drops, rolled separately from flasks and currency.
	var roll:=rng.randi_range(1,10000)
	if roll>100:return
	var kind:=NUKE if roll<=10 else MAGNET if roll<=60 else SILVER
	drops.append({"at":at,"kind":kind,"pull":false})

func advance(w,delta:float) -> void:
	silver_left=maxf(0,silver_left-delta)
	blast=maxf(0,blast-delta)
	if notice>=0:
		age+=delta
		if age>=NOTICE_TIME:notice=-1
		w.court.get_node("HUD/Bars").queue_redraw()
	var target:Vector2=w.player.position
	for i in range(drops.size()-1,-1,-1):
		var item:=drops[i]
		if not item.pull and Ground.distance(item.at,target)>72:continue
		item.pull=true
		item.at=Ground.advance(item.at,target,delta*360)
		if Ground.distance(item.at,target)>4:continue
		drops.remove_at(i)
		notice=item.kind
		age=0
		match notice:
			NUKE:
				center=target
				blast=BLAST_TIME
				w.detonate()
			MAGNET:w.magnetize()
			SILVER:
				silver_left+=SILVER_TIME
				silver_duration=silver_left
		w.court.get_node("HUD/Bars").queue_redraw()
		if w.get_tree().paused:return

func draw(w) -> void:
	var phase:=floorf(w.clock*12)/12.0
	for item in drops:
		var pulse:=0.5+0.5*sin(phase*5)
		var at:Vector2=item.at.round()+Vector2(0,-16-roundf(4*pulse))
		var ink:Color=TINT[item.kind]
		w.draw_circle(at,18+pulse*5,Color(ink,0.18))
		w.draw_circle(at,14,Color("190e23"))
		w.draw_circle(at,14,ink,false,2)
		match item.kind:
			NUKE:
				w.draw_circle(at,9,Color("ff6c24"))
				w.draw_circle(at,7,Color("20121b"))
				for n in 3:
					var start:=TAU*n/3.0-PI/3
					w.draw_arc(at,5,start,start+PI/3,4,Color("fff381"),5)
				w.draw_circle(at,1.5,Color.WHITE)
			MAGNET:w.draw_texture_rect(Items.icon(Items.MAGNET),Rect2(at-Vector2(11,11),Vector2(22,22)),false)
			SILVER:
				w.court.house.silver_coin(w,at+Vector2(-4,-3))
				w.court.house.silver_coin(w,at+Vector2(4,3))
		w.draw_rect(Rect2(at+Vector2(9,-14),Vector2(2,8)),Color.WHITE)
		w.draw_rect(Rect2(at+Vector2(6,-11),Vector2(8,2)),Color.WHITE)
	if blast<=0:return
	var t:=1.0-blast/BLAST_TIME
	var radius:=24.0+710*(1-pow(1-t,2))
	w.draw_set_transform(center,0,Ground.SCALE)
	w.draw_circle(Vector2.ZERO,radius,Color(1,0.63,0.14,0.47*(1-t)))
	for i in 3:
		w.draw_circle(Vector2.ZERO,radius*(1-0.09*i),Color(1,0.45+0.25*i,0.16+0.27*i,1-t),false,9+3*i)
	for i in 48:
		var ray:=Vector2.from_angle(TAU*i/48)
		var point:=ray*radius*(0.36+0.09*(i*7%9))
		w.draw_line(point-ray*30,point,Color(1,0.88,0.36,1-t),5)
	w.draw_set_transform(Vector2.ZERO)
