extends Node2D

const SPEED:=1
const FAMINE:=2
const ELITES:=4
const PACK:=8
const EVENTS:=16
const EARLY:=32
const COST:=[1,1,2,2,3,3]
const ALL:=SPEED|FAMINE|ELITES|PACK|EVENTS|EARLY
const NAMES:=["Fleet of foot","Bitter medicine","Royal guard","Light pack","Convergence","Short temper"]
const NOTES:=["Enemies move 20% faster","Healing is reduced by 25%","One in five wave troops becomes an elite","Carry at most 15 items","Two events strike together in every stage","Final phases begin 10 HP percentage points sooner"]
const GOLD:=10
var selected:=0
var mask:=0
var cleared:=0
var eligible:=false
var payout:=0
var unlocked:=false
var stars:=0
var best:=0
@onready var c=get_parent()
@onready var p=c.get_node("Player")
@onready var owl=c.get_node("Owl")

func _ready():
	read_profile()

func read_profile():
	var profile:ConfigFile=p.evolutions.profile
	stars=profile.get_value("heat","stars",0)
	best=profile.get_value("heat","best",0)
	unlocked=profile.get_value("heat","unlocked",false)
	# Older records pooled victories across modes. Check all five gold trophies too.
	if not profile.has_section_key("heat","unlocked"):
		unlocked=profile.get_value("meta","records",{}).get("Victories",0)>0
		for id in range(1,6):
			if profile.get_value("boss_keepsakes",c.FOE_KEYS[id],0)!=2:unlocked=false

static func score(flags:int)->int:
	var total:=0
	for i in COST.size():
		if flags & (1<<i):total+=COST[i]
	return total

func has(flag:int)->bool:
	return (mask & flag)!=0

func begin(rogue:bool,dev:bool):
	read_profile()
	mask=selected if rogue and unlocked else 0
	payout=0
	cleared=0
	eligible=rogue and not dev
	if not p.evolutions.profile.has_section_key("heat","unlocked"):
		p.evolutions.profile.set_value("heat","unlocked",unlocked)

func defeated():
	if not eligible or not c.wave_stage or owl.dev_mode or c.room!=c.boss_room():return
	if c.stage==cleared+1:cleared+=1

func finish():
	if not eligible or cleared!=5 or c.stage!=5 or not c.wave_stage or owl.dev_mode:return
	eligible=false
	unlocked=true
	stars|=mask
	var total:=score(mask)
	best=maxi(best,total)
	payout=total*GOLD
	var profile:ConfigFile=p.evolutions.profile
	profile.set_value("heat","unlocked",true)
	profile.set_value("heat","stars",stars)
	profile.set_value("heat","best",best)
	# The gold setter saves the entire profile, including the new stars.
	c.house.gold+=payout

func threshold(normal:float)->float:
	return normal+0.10 if has(EARLY) else normal

func movement()->float:
	return 1.2 if has(SPEED) else 1.0
