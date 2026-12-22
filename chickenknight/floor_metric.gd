extends RefCounted

# Measure ranges and angles on the ground, then project movement back to the arena.
const MAGE_RADII := Vector2(17,10)
const ASSASSIN_RADII := Vector2(29,15)
const MAGE_BOX := Rect2(-14,-29,28,33)
const ASSASSIN_BOX := Rect2(-23,-45,46,49)
const BOSS_REACH := 1.5
const OWL_RANGE := 1.2
const OWL_REACH := BOSS_REACH*OWL_RANGE
const OWL_SPEED := 1.2
const SCALE := Vector2(1,0.5)


static func distance(a: Vector2,b: Vector2) -> float:
	return ((a-b)/SCALE).length()


static func advance(a: Vector2,b: Vector2,step: float) -> Vector2:
	return (a/SCALE).move_toward(b/SCALE,step)*SCALE
