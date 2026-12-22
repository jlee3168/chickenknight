extends RefCounted

const Items:=preload("res://blessings.gd")
const Book:=preload("res://patron_book.gd")
var rng:=RandomNumberGenerator.new()

func _init():
	rng.randomize()

func take(pool:Array):
	return pool.pop_at(rng.randi_range(0,pool.size()-1))

# Each patron supplies one of the four active slots. Elemental attacks can
# coexist with the primary slot, and duos require both patrons in the roll.
func gifts(system,count:int) -> Array:
	var primaries:=[]
	for i in Book.NAMES.size():
		if not system.independent(i,0):primaries.append(i)
	for attempt in 64:
		var pool:=range(Book.NAMES.size())
		var group:=[primaries[rng.randi_range(0,primaries.size()-1)]]
		pool.erase(group[0])
		for j in 3:group.append(take(pool))
		var result:=[]
		var choices:=[]
		for k in group.size():
			var i:int=group[k]
			result.append([i,k])
			if system.independent(i,0):choices.append([i,0])
			for passive in [4,5]:choices.append([i,passive])
		for j in Book.PAIRS.size():
			var pair:Array=Book.PAIRS[j]
			if pair[0] in group and pair[1] in group:choices.append([Book.NAMES.size(),j])
		if result.size()+choices.size()+group.size()<count:continue
		while result.size()<count:
			var gift:Array=take(choices)
			result.append(gift)
			var i:int=gift[0]
			if gift[1] in [4,5] and [i,4] in result and [i,5] in result and i in group:
				choices.append([i,6])
		return result
	return []

func roll(court,count:int) -> void:
	var p=court.get_node("Player")
	if not court.get_node("Owl").dev_mode or court.gauntlet or court.descent.enabled:return
	if count not in [12,20] or p.health<=0 or not p.locked_blessings.is_empty():return
	var system=court.patrons
	var rows:=gifts(system,count)
	if rows.is_empty():return
	var pool:=Items.ordered_ids().duplicate()
	for id in Items.CURSE_IDS:pool.erase(id)
	# Replace equipment in one pass without resetting the encounter or recording pickups.
	for id in Items.ordered_ids():
		if p.owned_count(id)>0:p._change_item(id,0)
	p.phoenix_damage=0
	p.bleeds.clear()
	p.axes.reset()
	for j in p.capacity:p._change_item(take(pool),1)
	p._rebuild_stats()
	p.inventory_reset.emit()
	p.orbit.reset()
	p.health=p.max_health
	p.shield=p.renewable_shield
	system.sworn.clear()
	system.powers.clear()
	system.slots.fill(-1)
	system.pairs.clear()
	system.techniques.active.clear()
	system.timers.clear()
	system.effects.clear()
	system.hidden_zones.clear()
	system.due.clear()
	system.states.clear()
	system.shield=0
	system.cuts=0
	system.bolts=0
	system.blood=0
	system.revived=false
	for j in rows.size():
		var gift:Array=rows[j]
		if j<4:system.sworn.append(gift[0])
		system.dev_set(gift[0],gift[1],rng.randi_range(0,2),false)
	system.gift_time=0
	system.channel(system.sworn[0])
	court.get_node("HUD/Bars").queue_redraw()
