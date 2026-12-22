extends RefCounted

# Wave zero and stage one use base stats. Recompute from base values on
# each spawn so skipping minutes gives the same result as playing through.
static func multiplier(stage: int, minute: int, wave_gain: float, stage_factor: float) -> float:
	return (1.0+minute*wave_gain)*pow(stage_factor,stage-1)

static func health(stage: int, minute: int) -> float:
	return multiplier(stage,minute,0.25,1.5)

static func damage(stage: int, minute: int) -> float:
	return multiplier(stage,minute,0.10,1.2)

static func attack_speed(stage: int, minute: int) -> float:
	return multiplier(stage,minute,0.05,1.1)

static func movement(stage: int, minute: int) -> float:
	return multiplier(stage,minute,0.04,1.08)
