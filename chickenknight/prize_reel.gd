extends Control

const Items:=preload("res://blessings.gd")
const House:=preload("res://gold_house.gd")
const GOLD:=Color("ffd277")
const INK:=Color("100c19")
const STOP:=32
const DURATION:=3.6
const STEP:=92
var bonus:=0
var tiles:Array[int]=[]
var pools:Array=[]
var hub:bool:
	get:return house.court.room==house.court.Room.LOBBY
var unlock_rng:=RandomNumberGenerator.new()
const Patrons:=preload("res://patron_book.gd")
var seals:=[]
const HUB_WEIGHTS:=[0,0,20,10,15,10]
var strip:=Control.new()
const BATCHES:=[1,10,100]
var buttons:Array[Button]=[]
var outcomes:Array[int]=[]
var wins:=0
# Keep the spin indices so the batch review can show declined prizes.
var pending:Array[int]=[]
var skipped:={}

var leave:=Button.new()
var rolling:=false
var elapsed:=0.0
var offset:=0.0
var result:=-2
var art_rng:=RandomNumberGenerator.new()
@onready var hud:=get_parent()
@onready var house:House=hud.court.house

func _ready() -> void:
	add_to_group("cursor_menu")
	name="Reel"
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	hide()
	set_process(false)
	unlock_rng.randomize()
	add_child(strip)
	strip.clip_contents=true
	strip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	strip.set_anchors_preset(Control.PRESET_CENTER)
	strip.size=Vector2(646,104)
	strip.position=size/2-Vector2(323,88)
	strip.draw.connect(_draw_strip)
	for i in 4:
		var b:=leave if i==3 else Button.new()
		add_child(b)
		b.focus_mode=Control.FOCUS_NONE
		b.size=Vector2(154,40)
		b.set_anchors_preset(Control.PRESET_CENTER)
		b.position=size/2+Vector2(-320+i*162,120)
		b.add_theme_font_size_override("font_size",14)
		if b!=leave:
			buttons.append(b)
			b.tooltip_text="Roll %d independent spins"%BATCHES[i]
			b.pressed.connect(start_spin.bind(BATCHES[i]))
	leave.text="Leave    [Esc]"
	leave.pressed.connect(close)

func open() -> void:
	if visible or get_tree().paused:return
	get_tree().paused=true
	hud.court.gallery.overlay.hide()
	hud.court.get_node("Life/PriestPrompt").hide()
	batch=0
	bonus=house.combo_bonus()
	seals.clear()
	pools=eligible_pools()
	result=-2
	offset=0
	tiles.clear()
	for i in 7:tiles.append(draw_prize(art_rng))
	outcomes.clear()
	strip.show()
	refresh_buttons()
	show()
	strip.queue_redraw()
	queue_redraw()

func close() -> void:
	if not visible or rolling or not pending.is_empty():return
	hide()
	get_tree().paused=false
	hud.queue_redraw()

func eligible_pools() -> Array:
	var tracker=hud.player.evolutions
	if not hub:return tracker.drop_pools(hud.player)
	var locked:=[[],[],[],[],[],[]]
	for id in Items.ordered_ids():
		if not tracker.unlocked(id):locked[Items.RARITY[id]].append(id)
	return locked

# Tenths of a percent. Empty tiers pay nothing instead of rerolling.
func prize_weights(streak:=bonus,eligible:=pools) -> PackedFloat32Array:
	var weights:=PackedFloat32Array([1000,0,0,0,0,0,0])
	var rates:Array=HUB_WEIGHTS if hub else [685+streak,50,10,5,0,0]
	for tier in rates.size():
		if not eligible[tier].is_empty():
			weights[tier+1]=rates[tier]
			weights[0]-=rates[tier]
	return weights

func draw_prize(rng:RandomNumberGenerator,claim:=false) -> int:
	var tier:=rng.rand_weighted(prize_weights())-1
	if tier<0:return -1
	var pool:Array=pools[tier]
	var index:=rng.randi_range(0,pool.size()-1)
	if claim:
		var id:int=pool.pop_at(index)
		if hub:hud.player.evolutions.unlock_prize(id)
		return id
	return pool[index]

func complete() -> bool:
	return prize_weights()[0]==1000 and (not hub or Patrons.locked(hud.player.evolutions).is_empty())

func refresh_buttons() -> void:
	for i in buttons.size():
		var price:int=BATCHES[i]*house.spin_price()
		buttons[i].text="×%d  ·  %d gold"%[BATCHES[i],price]
		buttons[i].disabled=rolling or not pending.is_empty() or complete() or house.spendable<price
	leave.disabled=rolling or not pending.is_empty()

var batch:=0
var review:=-1
func start_spin(count:=1) -> void:
	review=-1
	if not visible or rolling or not pending.is_empty() or count not in BATCHES or house.spendable<count*house.spin_price() or complete():return
	rolling=true
	skipped.clear()
	hud.player.records.add("Spins",count)
	refresh_buttons()
	outcomes.clear()
	wins=0
	seals.clear()
	var pool:=Patrons.locked(hud.player.evolutions) if hub else []
	for i in count:
		if not pool.is_empty() and unlock_rng.randf()<0.02:
			var seal:int=pool.pop_at(unlock_rng.randi_range(0,pool.size()-1))
			hud.player.evolutions.profile.set_value("patron_seals",str(seal),true)
			seals.append(Patrons.NAMES[seal])
		outcomes.append(draw_prize(unlock_rng if hub else house.prize_rng,true))
	# The gold setter saves the collection and cost together, before animation.
	house.gold-=count*house.spin_price()
	result=-2
	elapsed=0
	offset=0
	strip.visible=count==1
	if strip.visible:
		tiles=tiles.slice(tiles.size()-7)
		for i in STOP:
			tiles.append(outcomes[0] if tiles.size()==STOP+3 else draw_prize(art_rng))
	set_process(true)
	strip.queue_redraw()
	queue_redraw()

func _process(delta:float) -> void:
	if not rolling:return
	elapsed=minf(elapsed+delta,DURATION)
	offset=STOP*(1-pow(1-elapsed/DURATION,3))
	if elapsed>=DURATION:
		rolling=false
		result=outcomes[0]
		for i in outcomes.size():
			var id:=outcomes[i]
			if id<0:continue
			wins+=1
			if hub:continue
			if hud.player.inventory_full():pending.append(i)
			else:hud.player.grant(id)
		hud.player.records.add("Spin wins",wins)
		set_process(false)
		_next_prize()
	strip.queue_redraw()
	queue_redraw()

func _next_prize() -> void:
	if not pending.is_empty():
		hud.exchange.open(outcomes[pending.front()],_reviewed,false,pending.size())
	elif not hub:
		pools=eligible_pools()
	refresh_buttons()
	queue_redraw()

func _reviewed(decision:int) -> void:
	var index:int=pending.pop_front()
	if decision!=hud.exchange.SWAP:skipped[index]=true
	if decision==hud.exchange.SKIP_REST:
		for i in pending:skipped[i]=true
		pending.clear()
	_next_prize()

func _input(event:InputEvent) -> void:
	if not visible or not pending.is_empty() or not event is InputEventKey:return
	if event.pressed and not event.echo:
		if event.keycode==KEY_TAB and not rolling:
			batch=posmod(batch+(-1 if event.shift_pressed else 1),4)
			queue_redraw()
		elif event.keycode in [KEY_A,KEY_D,KEY_W,KEY_S] and not rolling:
			batch=posmod(batch+(1 if event.keycode in [KEY_D,KEY_S] else -1),4)
			queue_redraw()
		elif event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN] and outcomes.size()>1 and not rolling:
			var step:int={KEY_LEFT:-1,KEY_RIGHT:1,KEY_UP:-20,KEY_DOWN:20}[event.keycode]
			review=posmod(review+step,outcomes.size()) if review>=0 else 0
			queue_redraw()
		elif event.keycode==KEY_ESCAPE:close()
		elif event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
			if batch==3:close()
			else:start_spin(BATCHES[batch])
		elif event.keycode in [KEY_SPACE,KEY_1]:start_spin()
		elif event.keycode==KEY_2:start_spin(10)
		elif event.keycode==KEY_3:start_spin(100)
	get_viewport().set_input_as_handled()

func line(msg:String,y:int,px:int,color:Color) -> void:
	draw_string(ThemeDB.fallback_font,Vector2(-340,y),msg,HORIZONTAL_ALIGNMENT_CENTER,680,px,color)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("0b0615ed"))
	draw_set_transform((size/2).round())
	draw_rect(Rect2(-337,-180,674,360),Color("271426"))
	draw_rect(Rect2(-337,-180,674,360),GOLD,false,2)
	draw_rect(Rect2(-331,-174,662,348),Color("975339"),false,1)
	draw_rect(Rect2(-322+batch*162,118,158,44),GOLD,false,2)
	if hub:
		line("THE GILDED ROOST",-149,20,GOLD)
		var note:="Bonus roll   ·   2% per spin to unlock a patron’s Legendary" if not Patrons.locked(hud.player.evolutions).is_empty() else "All nine patron seals unlocked"
		if not rolling and not seals.is_empty():note="Seals unlocked   ·   "+", ".join(seals)
		line(note,-129,12,GOLD)
	else:line("THE GILDED ROOST",-136,25,GOLD)
	House.coin(self,Vector2(-163 if house.court.in_branch() or house.court.room==house.court.Room.ARENA else -41,-112))
	if house.court.in_branch() or house.court.room==house.court.Room.ARENA:
		line("    %d gold     ·     ×%d combo     ·     +%.1f%% win chance"%[house.spendable,hud.player.combo,bonus/10.0],-107,14,Color.WHITE)
	else:
		line("    %d gold"%house.spendable,-107,15,Color.WHITE)
	draw_rect(Rect2(-323,-88,646,104),INK)
	if outcomes.size()>1:
		draw_batch()
	elif result>=0:
		line(("Unlocked   ·   "+Items.NAMES[result] if hub else ("Skipped   ·   " if skipped.has(0) else "")+Items.NAMES[result]+"   ·   "+Items.Sets.NAMES[Items.Sets.group(result)]),46,19,Items.COLORS[Items.RARITY[result]])
		line(Items.description(result),69,14,Color.WHITE)
	else:
		line("Spinning…" if rolling else "Collection complete" if complete() else "Empty" if result==-1 else "%d gold per spin"%house.spin_price(),51,19,GOLD)
		if not rolling:line("Wins unlock unique items for future drops." if hub else "Collect gold from fallen enemies." if house.spendable<house.spin_price() else "Space spins once. Press 2 for ten spins or 3 for a hundred.",72,13,Color.WHITE)
	var odds:=[]
	for weight in prize_weights():odds.append(weight/10.0)
	if hub:
		line("Empty %.1f%%    Legendary %.1f%%    Mythic %.1f%%    Evolved %.1f%%    Cursed %.1f%%"%[odds[0],odds[3],odds[4],odds[5],odds[6]],101,14,GOLD)
	else:
		line("Empty %.1f%%    Common %.2f%%    Rare %.2f%%    Legendary %.2f%%    Mythic %.2f%%"%odds.slice(0,5),101,14,GOLD)

func _draw_strip() -> void:
	strip.draw_set_transform(Vector2(323,88))
	for i in tiles.size():
		var x:=roundi((i-3-offset)*STEP)
		if abs(x)>368:continue
		var id:=tiles[i]
		var color:Color=Items.COLORS[Items.RARITY[id]] if id>=0 else Color("71576a")
		var rect:=Rect2(x-44,-83,88,94)
		strip.draw_rect(rect,INK.lerp(color,0.2))
		strip.draw_rect(rect,color,false,2)
		if id>=0:
			strip.draw_texture_rect(Items.icon(id),Rect2(x-24,-76,48,48),false)
		else:
			strip.draw_line(Vector2(x-10,-62),Vector2(x+10,-42),color,4)
			strip.draw_line(Vector2(x+10,-62),Vector2(x-10,-42),color,4)
		strip.draw_string(ThemeDB.fallback_font,Vector2(x-44,-6),"Empty" if id<0 else Items.TIERS[Items.RARITY[id]],HORIZONTAL_ALIGNMENT_CENTER,88,12,color.lightened(0.28))
	for y in [-88,16]:
		var dy:=1 if y<0 else -1
		strip.draw_colored_polygon([Vector2(-10,y),Vector2(10,y),Vector2(0,y+13*dy)],GOLD)

# One cell per spin, including blanks. Reveal the batch in a single animation.
func draw_batch() -> void:
	var large:=outcomes.size()==100
	var pitch:=29 if large else 60
	var side:=pitch-3
	var start:=Vector2(-290,-92) if large else Vector2(-300,-67)
	var shown:=floori(outcomes.size()*elapsed/DURATION)
	var summary:="Rolling  %d / %d"%[shown,outcomes.size()] if rolling else "%d spins   ·   %d %s   ·   %d empty"%[outcomes.size(),wins,"unlocks" if hub else "wins",outcomes.size()-wins]
	if not skipped.is_empty():summary+="   ·   %d skipped"%skipped.size()
	if not rolling and review<0:summary+="   ·   ← → Inspect"
	for i in outcomes.size():
		var cell:=Rect2(start+Vector2(i%20,i/20)*pitch,Vector2.ONE*side)
		var id:=outcomes[i]
		var color:Color=Items.COLORS[Items.RARITY[id]] if id>=0 else Color("71576a")
		draw_rect(cell,INK)
		if i>=shown:continue
		draw_rect(cell,INK.lerp(color,0.25))
		draw_rect(cell,color,false,2)
		if id>=0:
			draw_texture_rect(Items.icon(id),cell.grow(-3),false)
		else:
			var center:=cell.get_center()
			draw_line(center-Vector2(5,5),center+Vector2(5,5),color,2)
			draw_line(center-Vector2(5,-5),center+Vector2(5,-5),color,2)
		if skipped.has(i):
			draw_rect(cell,Color("170f1b99"))
			draw_line(cell.position,cell.end,Color("ca9a96"),2)
		if not rolling and i==review:
			draw_rect(cell,Color.WHITE,false,2)
			summary="Spin %d   ·   "%(i+1)+("Empty" if id<0 else Items.NAMES[id]+("   unlocked" if hub else "   skipped" if skipped.has(i) else "   acquired"))
	line(summary,75,16,GOLD)
