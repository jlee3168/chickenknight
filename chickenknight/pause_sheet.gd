extends Control
const Units:=preload("res://combat_units.gd")

const Items := preload("res://blessings.gd")
const GOLD := Color("ffdb89")
const MUTED := Color("ccc9b6")
const UI:=preload("res://votive_ui.gd")

const Birds:=preload("res://hatchlings.gd")
const Book:=preload("res://patron_book.gd")
const Build:=preload("res://build_view.gd")
const Preview:=preload("res://mutation_preview.gd")
var manual:=Preview.new()
var elapsed:=0.0
const RUN_TABS:=["Loadout","Stats","Items","Drop rates","Patrons","Buffs"]
const BOSS_TABS:=["Loadout","Stats","Gauntlet"]
func sections() -> Array:
	if get_parent().court.descent.enabled:return ["Loadout","Stats","Upgrades","Patrons","Descent guide"]
	return BOSS_TABS if get_parent().court.gauntlet else RUN_TABS

var tab:=0
var page:=0
var confirming:=false

func select_tab(index:int) -> void:
	tab=wrapi(index,0,sections().size())
	page=0
	queue_redraw()

func _ready() -> void:
	texture_filter=TEXTURE_FILTER_NEAREST
	add_to_group("cursor_menu")
	name="RunStats"
	visibility_changed.connect(func():
		if visible and get_parent().court.descent.enabled:get_parent().court.gallery.overlay.hide())
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func _confirm(enabled:bool) -> void:
	confirming=enabled
	queue_redraw()

func _back() -> void:
	if confirming:
		_confirm(false)
	else:
		hide()
		get_tree().paused=false

func _return_to_menu() -> void:
	if not confirming:
		_confirm(true)
		return
	# Recreate the title scene so no timers, rewards or checkpoints survive.
	var tree:=get_tree()
	var error:=tree.reload_current_scene()
	if error==OK:
		tree.paused=false
	else:
		push_error("Could not return to the title screen: "+error_string(error))
		_confirm(false)

func _input(event: InputEvent) -> void:
	if get_parent().court.gallery.selecting:return
	if visible and event is InputEventMouseButton and event.pressed:
		get_viewport().set_input_as_handled()
		var pt:Vector2=event.position-(size/2).round()+Vector2(384,216)
		if event.button_index==MOUSE_BUTTON_RIGHT:_back()
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if Rect2(422,395,132,26).has_point(pt):_back()
			elif Rect2(555,395,185,26).has_point(pt):_return_to_menu()
			elif not confirming and Rect2(24,55,720,27).has_point(pt):
				select_tab(int((pt.x-24)/(720/sections().size())))
			elif not confirming and sections()[tab]=="Descent guide":
				manual.click(pt)
				elapsed=0
				queue_redraw()
		elif not confirming and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if sections()[tab]=="Descent guide":manual.navigate(KEY_S if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else KEY_W)
			else:page+=1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
			queue_redraw()
		return
	if not event is InputEventKey or not event.pressed or event.echo:return
	if visible:
		get_viewport().set_input_as_handled()
		if event.keycode==KEY_ESCAPE:_back()
		elif confirming:
			if event.keycode in [KEY_ENTER,KEY_KP_ENTER]:_return_to_menu()
		elif event.keycode==KEY_F and sections()[tab]=="Items":
			Build.cycle(get_parent().player)
			select_tab(tab)
		elif event.keycode==KEY_M or (KeyboardOnly.pad and event.keycode==KEY_K):_return_to_menu()
		elif sections()[tab]=="Descent guide" and event.keycode!=KEY_TAB:
			manual.navigate(event.keycode)
			elapsed=0
			queue_redraw()
		elif event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_TAB,KEY_A,KEY_D]:
			select_tab(tab+(-1 if event.keycode in [KEY_LEFT,KEY_A] or event.shift_pressed else 1))
		elif event.keycode in [KEY_UP,KEY_DOWN,KEY_PAGEUP,KEY_PAGEDOWN,KEY_W,KEY_S]:
			page+=-1 if event.keycode in [KEY_UP,KEY_PAGEUP,KEY_W] else 1
			queue_redraw()
		return
	if event.keycode!=KEY_ESCAPE:return
	var hud:=get_parent()
	if hud.is_visible_in_tree() and hud.player.can_process() and hud.player.is_physics_processing() and not hud.get_node("Rewards").visible and not hud.court.get_node("Impact").pending:
		get_tree().paused=true
		select_tab(0)
		hud.player.clear_combat_input()
		show()
		_confirm(false)
	else:
		return
	get_viewport().set_input_as_handled()

func label(text: String,x: int,y: int,color:=Color.WHITE,px:=13) -> void:
	draw_string(ThemeDB.fallback_font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func footer(hint:String) -> void:
	UI.label(self,Vector2(30,413),hint,388,13,UI.PALE,true)
	for i in 2:
		var box:=Rect2(422,395,132,26) if i==0 else Rect2(555,395,185,26)
		draw_rect(box,Color("302f23"))
		draw_rect(box,UI.BRONZE,false,1)
		var titles:=["Esc   Cancel","Enter   End run"] if confirming else ["Esc   Resume","M   Return to menu"]
		if KeyboardOnly.pad:titles=["B   Cancel","A   End run"] if confirming else ["B   Resume","Y   Return to menu"]
		UI.label(self,box.position+Vector2(0,18),titles[i],int(box.size.x),13,UI.PALE,true)

var last_idle:=-1
func _process(_delta:float) -> void:
	if is_visible_in_tree() and not confirming and sections()[tab]=="Descent guide":
		var old:=int(elapsed*12)
		elapsed+=_delta
		if int(elapsed*12)!=old:queue_redraw()
		return
	if is_visible_in_tree() and not confirming and sections()[tab] in ["Items","Buffs","Patrons"] and last_idle!=Book.idle_frame():
		last_idle=Book.idle_frame()
		queue_redraw()

func _draw() -> void:
	var p=get_parent().player
	var nest=get_parent().court.get_node("Life/Nest")
	if confirming:
		UI.page(self,"E N D   R U N ?","","")
		footer("")
		UI.panel(self,Rect2(137,154,494,104),UI.BRONZE)
		UI.label(self,Vector2(138,198),"Return to the title screen?",492,22,GOLD,true,true)
		UI.label(self,Vector2(138,228),"Current run progress will be lost.",492,15,MUTED,true)
		return
	var court=get_parent().court
	var names:=sections()
	var extra:="W S  Pages" if (tab==3 if court.descent.enabled else tab in [2,4,5]) and not court.gauntlet else "" if court.gauntlet else "Seed  %08X"%court.waves.run_seed
	UI.page(self,"G A U N T L E T" if court.gauntlet else "R U N   P A U S E D","","")
	if KeyboardOnly.pad:footer("LB / RB   Tabs       D-pad   Browse")
	else:footer("Tab   Tabs      A D   Category      W S   Entry" if names[tab]=="Descent guide" else "A D   Tabs        "+extra)
	var w:=720/names.size()
	for j in names.size():
		var x:=24+j*w
		if j==tab:
			draw_rect(Rect2(x+3,55,w-6,26),Color("46422a"))
			UI.rule(self,x+5,81,w-10)
		UI.label(self,Vector2(x,74),names[j],w,16,GOLD if j==tab else MUTED,true,true)
	if names[tab]=="Descent guide":
		manual.draw(self,p,elapsed)
		return
	if tab==0:
		loadout(p,court)
		return
	UI.panel(self,Rect2(22,87,724,300),UI.BRONZE)
	if names[tab] in ["Items","Buffs"]:
		page=Build.paint(self,p,page,tab==5)
		return
	draw_set_transform((size/2).round()-Vector2(384,209),0,Vector2(1,0.92))
	if tab==1:
		label("COMBO  ×%d     Damage, speed and size  ×%.1f"%[p.combo,p.combo_scale],40,116,GOLD,15)
		draw_texture_rect(Items.icon(10),Rect2(609,100,20,20),false)
		label("Lives    %d"%(1+nest.bonus_lives),637,116,GOLD,15)
		_knight(p)
	elif court.gauntlet:
		if court.stage in court.PRACTICE:
			label(court.PRACTICE[court.stage].to_upper()+"   /   PRACTICE",64,118,GOLD)
			label(court.get_node("Route/Crow").falcon.style(),64,155)
			label("COMBO   ×%d"%p.combo,64,357,GOLD,17)
			return
		label("BOSS %d / %d"%[court.stage,court.fight_names.size()-1],64,118,GOLD)
		for i in range(1,court.fight_names.size()):
			var state:="Cleared" if i<court.stage else ("Fighting" if i==court.stage else "Next")
			var ink:=GOLD if i==court.stage else MUTED
			label(court.fight_names[i],64,118+i*25,ink,16)
			label(state,530,118+i*25,ink)
		label("Three lives for the entire gauntlet.",64,271)
		label("Full HP and 3 flasks each fight. "+KeyboardOnly.hint("Q","X")+" heals 400 HP.",64,293)
		label("HP carries over. Death resets you and the boss.",64,315)
		label("Every 5 combo points add 10% damage, speed and size.",64,337,GOLD)
		label("COMBO   ×%d"%p.combo,64,357,GOLD,17)
		label("Perfect dashes and critical hits build your combo.",64,381)
		label("Taking damage breaks the streak.",64,401,MUTED)
		return
	elif court.descent.enabled:
		if tab==3:
			_patron_build(court.patrons)
			return
		var d=court.descent
		draw_set_transform((size/2).round()-Vector2(384,216))
		for j in d.UPGRADES.size():
			var at:=Vector2(36+232*j,97)
			draw_rect(Rect2(at,Vector2(227,47)),UI.DARK)
			UI.label(self,at+Vector2(5,19),"%s    ×%d"%[d.UPGRADES[j],d.stacks[j]],217,15,GOLD,true)
			UI.label(self,at+Vector2(5,37),d.DETAILS[j],217,13,MUTED,true)
		for j in p.forge.slots.size():
			var id:int=p.forge.slots[j]
			var at:=Vector2(35,150+j*46)
			var ink:=Color(Preview.M.COLORS[j])
			draw_rect(Rect2(at,Vector2(698,43)),UI.DARK.lerp(ink,0.075))
			UI.label(self,at+Vector2(5,26),KeyboardOnly.combat_text(Preview.M.KEYS[j]),75,13,ink,true)
			if id<0:
				UI.label(self,at+Vector2(127,26),"Open slot",150,14,MUTED)
				continue
			Preview.icon(self,id,at+Vector2(101,21),4)
			UI.label(self,at+Vector2(127,26),d.MODS[id][0],148,15,ink)
			UI.paragraph(self,at+Vector2(285,18),KeyboardOnly.combat_text(d.MODS[id][1]),402,13,UI.IVORY)
	elif tab==4:
		_patron_build(court.patrons)
	else:
		_rates(p)

func _knight(p) -> void:
	var rows:=[
		["Shield / Max","%.1f / %d"%[p.shield*Units.SCALE,p.max_shield*Units.SCALE]],
		["Defense","%d   (%.0f%%)"%[p.defense,100*p.defense/(100+p.defense)]],
		["HP / Max HP","%d / %d"%[p.health*Units.SCALE,p.max_health*Units.SCALE]],
		["Attack damage","%.2f"%(p.damage*Units.SCALE)],["Attack speed","%.2f /s"%(1.0/p.attack_interval())],
		["Critical chance","%.1f%%"%p.crit],["Critical damage","%.0f%%"%(p.multiplier*100)],
		["Knockback","%.0f%%"%(p.knockback*100)],["Thorns",str(p.thorns*Units.SCALE)],
		["Move speed","%.1f px/s"%p.speed],
		["Charge refill","%.2f s"%p.DASH_DELAY],["Dash duration","%.2f s"%p.dash_duration],
		["Dash distance","%.1f px"%p.dash_distance],["Dash charges","%d / %d"%[p.max_dashes-p.dashes_spent,p.max_dashes]],
		["Regeneration","%.1f HP/s"%(p.regen*Units.SCALE)],["Luck",str(p.luck)],
		["Lifesteal","%d%%"%p.lifesteal],["Axe radius","%.1f px"%(p.axes.RADIUS*p.reach)] if p.bird==p.Birds.OWLET else ["Slash radius","%.1f px"%(p.SLASH_RADIUS*p.reach)],
		["Bonus XP","%d%%"%p.xp_bonus],
		["Speed below ½ HP","+%d%%"%p.resolve],["XP pickup range","%d px"%p.pickup_range],
		["Basic attack",KeyboardOnly.hint("U   Tap or hold","RB   Tap or hold")]]
	for i in rows.size():
		var x:=40+int(i/11)*355
		var y:=145+(i%11)*23
		if i%11%2==0:draw_rect(Rect2(x-6,y-16,336,21),Color("25261f"))
		label(rows[i][0],x,y,MUTED,15)
		label(rows[i][1],x+193,y,Color.WHITE,15)
	label("Techniques",40,401,GOLD,14)
	label(KeyboardOnly.hint("I","LT")+"   "+(p.patrons.gift(p.patrons.slots[1],1)[0] if p.patrons.slots[1]>=0 and not p.patrons.c.descent.enabled else "Pierce")+" · 5s",180,401,MUTED,14)
	label(KeyboardOnly.hint("O","RT")+"   "+(p.patrons.gift(p.patrons.slots[2],2)[0] if p.patrons.slots[2]>=0 and not p.patrons.c.descent.enabled else "Charge")+" · 10s",368,401,MUTED,14)
	label(KeyboardOnly.hint("P","LB")+"   "+(p.H.LIST[p.relic.id][1] if p.relic.id>=0 else "Empty"),556,401,MUTED,14)

func _rates(p) -> void:
	var pools:Array=p.evolutions.drop_pools(p)
	var reel=get_parent().get_node("Reel")
	var casino=reel.prize_weights(get_parent().court.house.combo_bonus(),reel.eligible_pools())
	var chest=get_parent().court.waves.chest_in_reach()
	var tier:int=chest.offer_tier(pools) if chest else -1
	var sources:=[Items.odds(p.luck,false,false,pools,-1,p.collected),Items.odds(p.luck,true,false,pools,tier,p.collected),Items.odds(p.luck,false,true,pools,-1,p.collected)]
	label("Luck   %d"%p.luck,48,125,GOLD,16)
	for i in 4:label(["Level up","Chest","Priest","Hub unlock" if reel.hub else "Casino"][i],217+128*i,125,GOLD,16)
	for t in 6:
		var y:=160+32*t
		label(Items.TIERS[t],48,y,Items.COLORS[t],16)
		for i in 3:
			label(("%.3f%%" if t==Items.Tier.MYTHIC else "%.2f%%")%sources[i][t] if t<sources[i].size() else "—",217+128*i,y,Color.WHITE,15)
		label("%.2f%%"%(casino[t+1]/10.0) if casino[t+1]>0 else "—",601,y,Color.WHITE,15)
	label("Empty",48,358,MUTED,16)
	label("%.2f%%"%(casino[0]/10.0),601,358,MUTED,15)
	if tier==Items.TRASH_CHEST:
		label("Trash chest   ·   Free   ·   Choose one Common blessing.",48,395,Items.TRASH_COLOR,14)
	elif tier>0:
		label("One %s guaranteed   ·   %d silver   ·   Rates above for random choices"%[Items.TIERS[tier],chest.cost(tier)],48,395,Items.COLORS[tier],14)
	elif get_parent().court.waves.active:
		label("Rates per random choice. Rare and higher chests guarantee one matching item.",48,395,MUTED,14)
	else:
		label("Hub wins unlock items. Collect Cursed items at the Dark Orb.",48,395,MUTED,14)

func _patron_build(s) -> void:
	const B:=preload("res://patron_book.gd")
	label("SWORN   %d / 4"%s.sworn.size(),42,118,GOLD,15)
	for j in s.sworn.size():
		var i:int=s.sworn[j]
		B.seal(self,Vector2(186+135*j,113),i,13)
		label(B.NAMES[i],204+135*j,118,B.tint(i))
	var list:=[]
	for id in s.powers:list.append([id/7,id%7,s.powers[id],s.gift(id/7,id%7)])
	for id in s.pairs:list.append([B.PAIRS[id][0],7,1.0,B.PAIRS[id]])
	if list.is_empty():
		UI.label(self,Vector2(45,255),"No patron boons yet",678,19,MUTED,true,true)
		return
	var pages:=ceili(list.size()/4.0)
	page=posmod(page,pages)
	label("%d / %d"%[page+1,pages],680,118,MUTED)
	for j in mini(4,list.size()-page*4):
		var entry:Array=list[page*4+j]
		var i:int=entry[0]
		var k:int=entry[1]
		var power:float=entry[2]
		var gift:Array=entry[3]
		var y:=134+j*68
		var ink:=B.tint(i)
		draw_rect(Rect2(35,y,696,64),UI.DARK.lerp(ink,0.07))
		UI.gem(self,Vector2(70,y+32),28,ink)
		B.seal(self,Vector2(70,y+32),i,22,k,gift[1] if k==7 else -1)
		UI.label(self,Vector2(109,y+22),gift[-2],216,16,ink)
		UI.label(self,Vector2(330,y+22),KeyboardOnly.combat_text(B.SLOTS[k])+"   ×%.2f"%power if k<6 else B.NAMES[i]+(" + "+B.NAMES[gift[1]] if k==7 else ""),200,14,UI.IVORY)
		UI.label(self,Vector2(546,y+22),B.tier(k,power),180,14,B.RANK_INK[B.grade(k,power)])
		UI.paragraph(self,Vector2(109,y+41),gift[-1],608,13,MUTED)

func loadout(p,court) -> void:
	var bird:int=p.bird
	var ink:=Color(Birds.COATS[bird])
	UI.shrine(self,ink)
	var tex:=Birds.sheet(bird,0,0,p.regalia)
	var extent:=tex.get_size()*2.6
	draw_texture_rect(tex,Rect2(Vector2(116,167)-extent/2,extent),false)
	UI.label(self,Vector2(30,261),Birds.NAMES[bird],173,20,UI.IVORY,true,true)
	UI.label(self,Vector2(31,301),Birds.PASSIVES[bird],171,15,ink,true)
	UI.paragraph(self,Vector2(35,320),Birds.DESCRIPTIONS[bird],163,12,UI.ASH,true,3)
	UI.label(self,Vector2(31,370),"%d / %d HP   ·   %d flasks"%[p.health*Units.SCALE,p.max_health*Units.SCALE,p.potions],170,13,UI.GOLD,true)
	var labels:=["RB","LT","RT","B","LB"] if KeyboardOnly.pad else ["U","I","O","Dash","P"]
	var names:=["Throwing axe" if bird==Birds.OWLET else "Basic slash","Pierce","Charged slash","Dash","Heirloom"]
	var times:=[p.cooldown,p.moves.pierce_delay,p.moves.charge_delay,p.dash_delay if p.dashes_spent>=p.max_dashes else 0.0,p.relic.cooldown]
	for k in 5:
		var y:=85+k*60
		var patron:int=court.patrons.slots[k] if k<4 else -1
		var tint:=UI.BRONZE
		var note:="No boon equipped" if not court.gauntlet else "Standard technique"
		var tag:=""
		if patron>=0:
			var power:float=court.patrons.slot(k)
			tint=Book.RANK_INK[Book.grade(k,power)]
			note=Book.NAMES[patron]+"   ·   "+court.patrons.gift(patron,k)[0]+"   ×%.2f"%power
			tag=Book.tier(k,power)
			if k in [1,2] and not court.descent.enabled:
				names[k]=court.patrons.gift(patron,k)[0]
				note=Book.NAMES[patron]+"   ·   Tap   ·   %ds cooldown"%[5 if k==1 else 10]
		if k==0 and not court.patrons.infusions.is_empty():
			note=court.patrons.infusion_names()
			if patron>=0:note=Book.GIFTS[patron][0][0]+" + "+note
		if k==4:
			note="Equip an heirloom in the hub"
			if p.relic.id>=0:
				var relic:Array=p.H.LIST[p.relic.id]
				names[k]=relic[1]
				note=relic[0]
				tint=Color(relic[4])
				tag="%ds cooldown"%relic[2]
		var center:=Vector2(250,y+27)
		draw_rect(Rect2(250,y,490,54),UI.DARK.lerp(tint,0.08))
		draw_rect(Rect2(250,y,490,54),UI.LINE,false,1)
		UI.gem(self,center,27,tint)
		UI.gem(self,center,24,UI.DARK)
		if patron>=0:Book.seal(self,center,patron,17,k)
		elif k==4 and p.relic.id>=0:p.H.icon(self,p.relic.id,center,3)
		else:UI.gem(self,center,7,tint)
		UI.label(self,Vector2(282,y+31),labels[k],40,14,UI.GOLD,true)
		UI.label(self,Vector2(333,y+21),names[k],241,16,UI.IVORY)
		UI.label(self,Vector2(333,y+42),note,263,13,UI.ASH)
		UI.label(self,Vector2(599,y+41),tag,133,13,tint,true)
		var state:="%.1fs"%times[k] if times[k]>0 else "Ready"
		if k==4 and p.relic.id<0:state="Empty"
		UI.label(self,Vector2(599,y+20),state,133,13,Color("99dfa8") if state=="Ready" else UI.GOLD,true)
