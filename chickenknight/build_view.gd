extends Control
const Trades:=preload("res://descent_trades.gd")
const UI:=preload("res://votive_ui.gd")
const I:=preload("res://blessings.gd")
const S:=I.Sets
const B:=preload("res://patron_book.gd")
const SORT:=["Set","Rarity","Name"]
var buffs:=false
var page:=0
var player
var target:=-1

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter=TEXTURE_FILTER_NEAREST
	hide()
	get_parent().hidden.connect(hide)

func handle(e:InputEvent,p,group:int) -> bool:
	var key:int=e.keycode if e is InputEventKey and e.pressed and not e.echo else 0
	var click:bool=e is InputEventMouseButton and e.pressed
	var pos:Vector2=e.position-(size/2).round()+Vector2(384,216) if e is InputEventMouseButton else Vector2.ZERO
	if not visible:
		if key!=KEY_TAB:return false
		player=p
		target=group
		buffs=false
		page=0
		show()
	elif key in [KEY_TAB,KEY_ESCAPE] or (click and e.button_index==MOUSE_BUTTON_RIGHT):
		hide()
	elif key in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:buffs=not buffs;page=0
	elif key==KEY_F and not buffs:cycle(p);page=0
	elif key in [KEY_W,KEY_UP,KEY_PAGEUP]:page-=1
	elif key in [KEY_S,KEY_DOWN,KEY_PAGEDOWN]:page+=1
	elif click:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:page-=1
		elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN:page+=1
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if pos.y>=391:hide()
			elif pos.y>=51 and pos.y<83:
				if pos.x>=535:cycle(p);buffs=false
				else:buffs=pos.x>=272
				page=0
	queue_redraw()
	get_viewport().set_input_as_handled()
	return true

static func cycle(p) -> void:
	p.item_sort=(p.item_sort+1)%SORT.size()

var last_idle:=-1
func _process(_delta:float) -> void:
	if is_visible_in_tree() and last_idle!=B.idle_frame():
		last_idle=B.idle_frame()
		queue_redraw()

func _draw() -> void:
	UI.page(self,"R U N   I N V E N T O R Y","",KeyboardOnly.hint("A D   Tabs       W S   Pages       F   Sort       Tab / Esc   Back to choices","D-pad   Tabs / pages       RS   Sort       B   Back to choices"))
	for j in 3:
		var x:=26+246*j
		if int(buffs)==j:draw_rect(Rect2(x,54,240,26),Color("45402c"))
		UI.label(self,Vector2(x,73),["Items & sets","Active buffs",KeyboardOnly.hint("F","RS")+"   Sort by "+SORT[player.item_sort]][j],235,15,UI.GOLD if int(buffs)==j else UI.PALE,true)
	UI.panel(self,Rect2(22,87,724,300),UI.BRONZE)
	page=paint(self,player,page,buffs,target)

static func paint(c:Control,p,index:int,active:bool,target_set:=-1) -> int:
	var entries:=[]
	var grouped:bool=not active and p.item_sort==0
	var per:=2 if grouped else (8 if active else 18)
	if active:
		for g in S.NAMES.size():
			for n in range(3,mini(S.maximum(g),p.sets.counts[g])+1):
				entries.append([S.NAMES[g]+"  ·  "+str(n)+" pc",S.effect(g,n),S.tint(g),B.symbol(g) if g<9 else I.icon(81)])
		if p.underdog_bonus()>0:entries.append(["Underdog","+%d attack damage"%(p.underdog_bonus()*I.Units.SCALE),UI.GOLD])
		if p.chain_time>0:entries.append(["Territorial","+%d%% slash radius   %.1fs"%[p.chain_steps*10,p.chain_time],UI.GOLD])
		if p.echo_ready:entries.append(["Afterimage","Next slash creates a second attack",UI.GOLD])
		if p.resolve>0 and p.health<p.max_health*0.5:entries.append(["Resolve","+%d%% attack speed"%p.resolve,UI.GOLD])
		if p.health<p.max_health*0.4 and p.sets.bonus("wounded")>0:entries.append(["Wounded","+%d%% damage"%p.sets.bonus("wounded"),UI.GOLD])
		if p.relic.boost>1:entries.append(["Heirloom","×%.2f attack damage"%p.relic.boost,UI.GOLD])
		var d=p.get_parent().descent
		if d.enabled:
			for i in 3:
				if d.stacks[i]:entries.append([d.UPGRADES[i],d.DETAILS[i]+"   ×%d"%d.stacks[i],UI.GOLD])
			for id in p.forge.slots:
				if id>=0:entries.append([d.MODS[id][0],KeyboardOnly.combat_text(d.M.KEYS[d.M.slot(id)])+"   •   "+KeyboardOnly.combat_text(d.MODS[id][1]),d.M.tint(id)])
			for id in d.curses:entries.append(["Abyssal curse","+%d%% incoming damage"%[25,30,20][id],Color("e782ff")])
			if d.might>0:entries.append(["Debt Collector","+%.1f%% damage"%(d.might*100),UI.GOLD])
			if d.ward>0:entries.append(["Sanctuary","Block %d hits"%d.ward,UI.GOLD])
			if p.extra_dashes>0:entries.append(["Sacrificial Nest","+%d dashes, −%d flasks"%[p.extra_dashes,p.extra_dashes],UI.GOLD])
			if p.dash_bonus>0:entries.append(["Hunting Grounds","+%d%% dash range"%roundi(p.dash_bonus*100),UI.GOLD])
		var waves=p.get_parent().waves
		if waves.active and waves.pickups.silver_left>0:entries.append(["Silver Shower","Guaranteed silver   %.1fs"%waves.pickups.silver_left,UI.GOLD])
		if waves.active and waves.immunity>0:entries.append(["Damage immunity","%.1fs remaining"%waves.immunity,UI.GOLD])
		if p.combo_scale>1:entries.append(["Combo","×%.1f damage, speed and radius"%p.combo_scale,UI.GOLD])
		if p.perfect_ready:entries.append(["Perfect dash","Next attack is a guaranteed critical",UI.GOLD])
		if p.xp_time>0:
			for id in [I.BOOTS,I.FANG,I.SHELL]:
				if p.stack_count(id)>0:entries.append([I.NAMES[id],"%.1fs   "%p.xp_time+I.description(id),UI.GOLD,I.icon(id)])
		var b=p.patrons
		if b:
			var momentum:float=b.momentum_strength()
			if momentum>0:
				var duration:="for 2s after dashing" if b.ready("haste") else "%.1fs remaining"%(b.timers.haste-b.now)
				var detail:="+%d%% attack speed   %s"%[roundi(momentum*100),duration]
				entries.append(["Momentum",detail,B.tint(B.WIND),B.symbol(B.WIND,4)])
			if b.shield>0:entries.append(["Divine shield","%d HP   %.1fs"%[b.shield*I.Units.SCALE,b.timers.shield-b.now],B.tint(1),B.symbol(1,5)])
			for id in b.powers:
				if id==B.WIND*7+4:continue # Momentum already includes its live timer.
				var gift:Array=b.gift(id/7,id%7)
				entries.append([gift[0],KeyboardOnly.combat_text(B.SLOTS[id%7])+"   ×%.2f   "%b.powers[id]+gift[1],B.tint(id/7),B.symbol(id/7,id%7)])
			for id in b.pairs:entries.append([B.PAIRS[id][2],B.PAIRS[id][3],B.RANK_INK[4],B.symbol(B.PAIRS[id][0],7,B.PAIRS[id][1])])
	elif grouped:
		for g in S.NAMES.size():
			if g==target_set or p.sets.counts[g]>0:entries.append(g)
		for id in p.locked_blessings:
			if S.group(id) not in entries:entries.append(S.group(id))
		entries.sort_custom(func(a,b):
			if a==target_set or b==target_set:return a==target_set and b!=target_set
			return p.sets.counts[a]>p.sets.counts[b] if p.sets.counts[a]!=p.sets.counts[b] else S.NAMES[a]<S.NAMES[b])
	else:
		for id in I.inventory_order(p.item_sort):
			if p.owned_count(id)>0:entries.append(id)
	var pages:=maxi(1,ceili(float(entries.size())/per))
	index=posmod(index,pages)
	var title:String="Active bonuses & boons" if active else KeyboardOnly.hint("F","RS")+"   Sort by "+SORT[p.item_sort]+"     ·     "+("Bright bonuses are active" if grouped else "Item   /   Set")
	if not active:title="Items   %d / %d    ·    "%[p.collected,p.capacity]+title
	UI.label(c,Vector2(41,111),title,590,14,UI.GOLD)
	UI.label(c,Vector2(633,111),"%d / %d"%[index+1,pages],90,14,UI.PALE,true)
	if entries.is_empty():UI.label(c,Vector2(40,254),"No active bonuses yet" if active else "No items collected yet",686,18,UI.ASH,true,true)
	for j in mini(per,entries.size()-index*per):
		var entry=entries[index*per+j]
		if grouped:
			var g:int=entry
			var count:int=p.sets.counts[g]
			var y:=122+j*129
			var tint:=S.tint(g)
			c.draw_rect(Rect2(35,y,698,125),UI.DARK.lerp(tint,0.09))
			if g==target_set:c.draw_rect(Rect2(35,y,698,125),UI.GOLD,false,1)
			if g<9:B.seal(c,Vector2(53,y+16),g,11)
			else:UI.gem(c,Vector2(53,y+16),9,tint)
			UI.label(c,Vector2(71,y+21),S.NAMES[g],145,16,tint)
			var limit:=I.visible_limit(g,p.evolutions,count)
			UI.label(c,Vector2(218,y+21),"%d / %d"%[count,limit],65,13,UI.PALE,true)
			var slot:=0
			for id in I.ordered_ids():
				if S.group(id)!=g or p.owned_count(id)<=0:continue
				var rect:=Rect2(44+27*slot,y+39,24,24)
				c.draw_texture_rect(I.icon(id),rect,false)
				c.draw_rect(rect,I.COLORS[I.RARITY[id]],false,1)
				if p.locked_blessings.has(id):c.draw_line(rect.position,rect.end,Color.RED,2)
				slot+=1
			var next:=maxi(3,count+1)
			var hint:="%d more for next bonus"%(next-count)
			if count==S.maximum(g):hint="Full set"
			elif next>limit:hint="Unlock more pieces at the casino"
			UI.label(c,Vector2(44,y+88),hint,240,13,UI.GOLD if count==S.maximum(g) else UI.PALE)
			if count>=5:UI.label(c,Vector2(44,y+108),"Crest active",240,13,tint)
			var step:=mini(29,117/maxi(1,limit-2))
			for n in range(3,limit+1):
				var yy:=y+65+(n-3)*step-(limit-3)*step/2
				var ink:=tint if count>=n else Color("a39f95")
				UI.gem(c,Vector2(303,yy-4),8,ink)
				if count<n:UI.gem(c,Vector2(303,yy-4),7,UI.DARK)
				UI.label(c,Vector2(292,yy),str(n),22,11,UI.DARK if count>=n else ink,true)
				UI.label(c,Vector2(320,yy),S.effect(g,n),405,13,UI.IVORY if count>=n else ink)
		elif active:
			var y:=121+j*32
			c.draw_rect(Rect2(35,y,698,29),UI.DARK.lerp(entry[2],0.09))
			if entry.size()>3:c.draw_texture_rect(entry[3],Rect2(39,y+1,27,27),false)
			elif Trades.M.index(entry[0])>=0:preload("res://mutation_preview.gd").icon(c,Trades.M.index(entry[0]),Vector2(52,y+14),2)
			elif Trades.ART.has(entry[0]) or Trades.RELICS.has(entry[0]):
				Trades.icon(c,entry[0],0,Vector2(52,y+14),2)
			elif entry[0]=="Heirloom" and p.relic.id>=0:p.H.icon(c,p.relic.id,Vector2(52,y+14),2)
			else:
				const GLYPHS:={"Underdog":"heart","Territorial":"reach","Afterimage":"ghost","Resolve":"push","Wounded":"heart","Silver Shower":"silver","Damage immunity":"guard","Combo":"blade","Perfect dash":"crit"}
				preload("res://status_icons.gd").glyph(c,Vector2(52,y+14),GLYPHS.get(entry[0],"crit"))
			UI.label(c,Vector2(72,y+19),entry[0],145,14,entry[2])
			UI.label(c,Vector2(222,y+19),entry[1],502,13,UI.IVORY)
		else:
			var x:=41+346*(j/9)
			var y:=137+28*(j%9)
			var g:=S.group(entry)
			c.draw_texture_rect(I.icon(entry),Rect2(x,y-17,22,22),false)
			if p.locked_blessings.has(entry):c.draw_line(Vector2(x,y-17),Vector2(x+22,y+5),Color.RED,2)
			UI.label(c,Vector2(x+28,y),I.NAMES[entry],177,14,I.COLORS[I.RARITY[entry]])
			UI.label(c,Vector2(x+209,y),S.NAMES[g]+" · "+str(p.sets.counts[g]),125,13,S.tint(g))
	return index
