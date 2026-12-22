extends RefCounted

# Keep simulation, thresholds and saved records in their original units.
const SCALE:=10
const STATS:=["Hardest hit taken","Damage dealt","Damage taken","Biggest hit","HP restored","Slash damage","Thorns","Max shield","Max HP","Regeneration"]

# Health fields vary independently. For example, the Owl uses health/max_hp.
# Non-damageable images must never qualify for low-health bonuses.
static func health_fraction(target) -> float:
	if not is_instance_valid(target):return 1.0
	var maximum:=0.0
	if "max_hp" in target:maximum=target.max_hp
	elif "max_health" in target:maximum=target.max_health
	if maximum<=0:return 1.0
	if "hp" in target:return target.hp/maximum
	return target.health/maximum if "health" in target else 1.0
