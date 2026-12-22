extends Control
const UI:=preload("res://votive_ui.gd")
const H:=preload("res://heirloom_catalog.gd")
const Arms:=preload("res://pilgrimage_arms.gd")
const House:=preload("res://gold_house.gd")
var trial
const KEYS:=["WASD","Shift","Space","Tab","U","I","O","F","P","Q","E","Esc"]
const PAD:=["Left stick","L3","B","R3","RB","RT","LT","LB","A","X","Y","Menu"]
const ACTIONS:=["Move","Sprint","Dodge","Lock on","Light combo","Heavy · hold","Technique","Parry","Heirloom","Flask","Interact","Pause"]

func _ready():
	texture_filter=TEXTURE_FILTER_NEAREST

func _draw():
	var t=trial
	var p=t.p
	var keys:=PAD if t.pad else KEYS
	if t.screen!="":
		var equip:bool=t.screen=="equip"
		var title:String={"equip":"Pilgrimage","pause":"Paused","dead":"Fallen"}[t.screen]
		var foot:String="A   Enter court      ·      B   Main menu" if t.pad else "Enter   Enter court      ·      Esc   Main menu"
		if not equip:
			foot=("A   Resume      ·      Y   Refit & reset      ·      Menu   Quit" if t.pad else "Enter   Resume      ·      R   Refit & reset      ·      Esc   Quit") if t.screen=="pause" else ("A   Retry      ·      Menu   Quit" if t.pad else "Enter   Retry      ·      Esc   Quit")
		UI.page(self,title,"Combat trial     /     The training court",foot)
		UI.panel(self,Rect2(28,85,347,186),UI.GOLD)
		UI.panel(self,Rect2(387,85,353,186),UI.BRONZE)
		var g:Dictionary=t.gear
		var id:int=t.heirlooms[t.choice]
		var nav:="◀   WEAPON   ▶" if t.pad else "A   /   D     WEAPON"
		UI.label(self,Vector2(40,106),nav if equip else "WEAPON",323,12,UI.BRONZE,true)
		var base:=(size/2).round()-Vector2(384,216)
		for i in t.Gear.size():
			var box:=Rect2(44+i*64,114,59,55)
			var active:bool=i==t.gear_id
			var color:Color=Arms.TINT[i]
			draw_rect(box,Color(color,0.16 if active else 0.04))
			draw_rect(box,UI.GOLD if active else UI.LINE,false,2 if active else 1)
			Arms.display(self,i,base+box.get_center(),58 if active else 49)
			draw_set_transform(base)
			if active:UI.gem(self,box.get_center()+Vector2(0,27),4,UI.GOLD)
		UI.label(self,Vector2(40,193),g.weapon,323,20,UI.IVORY,true,true)
		UI.label(self,Vector2(40,214),keys[6]+"   "+g.skill+"    ·    "+(keys[7]+"   Parry" if g.parry>0 else "No parry"),323,14,UI.GOLD,true)
		UI.label(self,Vector2(40,235),"Power ×%.2f    ·    Reach %d    ·    Roll %d"%[g.power,g.reach,g.distance],323,13,UI.PALE,true)
		UI.label(self,Vector2(40,254),"Load %d%%    ·    Poise %d    ·    Shield %d"%[g.load,g.poise,g.shield],323,13,UI.ASH,true)
		UI.label(self,Vector2(402,115),("▲   HEIRLOOM   ▼" if t.pad else "W   /   S     HEIRLOOM") if equip else "HEIRLOOM",323,13,UI.BRONZE,true)
		H.icon(self,id,Vector2(431,152),4)
		UI.label(self,Vector2(461,148),H.LIST[id][0],252,19,UI.IVORY,false,true)
		UI.label(self,Vector2(461,170),keys[8]+"   "+H.LIST[id][1],250,15,Color(H.LIST[id][4]))
		UI.paragraph(self,Vector2(405,196),H.LIST[id][3],317,13,UI.PALE,false,3)
		UI.label(self,Vector2(400,251),"%d / %d unlocked"%[t.heirlooms.size(),H.LIST.size()],322,12,UI.ASH,true)
		for i in 12:
			var at:=Vector2(37+i%4*178,293+24*floori(i/4.0))
			UI.label(self,at,keys[i],65,13,UI.GOLD)
			UI.label(self,at+Vector2(66,0),ACTIONS[i],106,13,UI.IVORY)
		UI.label(self,Vector2(31,378),"Walk up to a weapon below the shrine and press "+keys[10]+" to switch without resetting the court.",706,14,UI.PALE,true)
		return
	var base:=(size-Vector2(768,432))*0.5
	draw_set_transform(base)
	UI.meter(self,16,14,212,9,p.health*100/p.max_health,Color("bd3041"),Color("ff7561"))
	UI.meter(self,16,30,160,6,p.shield*100/p.max_shield,Color("3694d9"),Color("8cfbff"))
	UI.meter(self,16,44,186,6,t.stamina,Color("399253"),Color("a2f888"))
	for i in 3:House.flask(self,Vector2(14+i*18,60),i<p.potions)
	UI.label(self,Vector2(74,73),keys[9]+"  Heal",58,12,UI.PALE)
	if t.strain>0:
		UI.meter(self,16,85,92,4,100*(1-t.strain/t.gear.poise),Color("b68235"),UI.GOLD)
		UI.label(self,Vector2(119,92),"Poise",60,12,UI.PALE)
	draw_rect(Rect2(536,12,220,48),Color("0b0a12db"))
	H.icon(self,p.relic.id,Vector2(559,35),3)
	UI.label(self,Vector2(582,32),keys[8]+"   "+H.LIST[p.relic.id][1],161,14,UI.GOLD)
	UI.label(self,Vector2(582,50),("%.1f s"%p.relic.cooldown if p.relic.cooldown>0 else "Ready")+"     ·     "+keys[11]+"   Controls",161,12,UI.ASH)
	var text:String=t.notice if t.notice_left>0 else ""
	if t.locked and text.is_empty():text="Locked on   ·   Flick right stick to switch" if t.pad else "Locked on"
	if t.state==t.State.LIGHT:text=["Light   I","Light   II","Light   III"][t.chain]
	if t.state==t.State.CHARGE:text="Heavy   ·   %d%%"%roundi(t.charge*100)
	if t.state==t.State.SKILL:text=t.gear.skill
	if t.state==t.State.FREE and t.critical_target():text=keys[4]+("   Riposte" if t.critical_target().opening>0 else "   Backstab")
	if t.state==t.State.FREE and (t.near_shrine() or t.cleared) and t.notice_left<=0:text=keys[10]+"   Rest, refit & reset"
	var rack:int=t.near_weapon()
	if t.state==t.State.FREE and rack>=0:
		text=("Equipped   ·   " if t.gear_id==rack else keys[10]+"   Equip   ·   ")+t.Gear[rack].weapon
	elif t.cleared:text="Court cleared     ·     "+text
	if not text.is_empty():
		draw_rect(Rect2(218,376,332,32),Color("0b0a12de"))
		UI.label(self,Vector2(224,398),text,320,15,UI.PALE,true)
