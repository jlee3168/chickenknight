extends RefCounted
enum { COMPASS, SCISSORS, CHAIN, WHIRL, NEEDLE, CLEAVER, SPLIT,
	BOUNCE, SKEWER, RETURN, ZIG, GRAPPLE, DRILL, PASSING,
	LEAP, DRAW, PENDULUM, WHEEL, CROSS, OVER, MAIDEN,
	FEINT, VAULT, SLIP, ANCHOR, BRAKE, EXCHANGE,
	HALF, UNSHEATHED, AMBI, RECALL, DANCE, CANCEL, SWITCH }
const START:=[0,7,14,21,27,34]
const KEYS:=["U","I","O","Space","Universal"]
const GROUPS:=["Attack","Pierce","Charge","Dash","Universal"]
const COLORS:=["ffac73","68dfff","d598ff","87ecbd","ffd66a"]
const LIST:=[
	["Broken Compass","Cleave the forward half-circle. Move to aim the blade."],
	["Scissor Blades","Two blades close from opposite sides. Catch a foe in both cuts."],
	["Chainblade","Launch the blade straight ahead. It hits again on the way back."],
	["Whirling Dervish","Hold U to widen a spinning blade. Walking slows until you let go."],
	["Needlepoint","Thrust rapidly, alternating between left, center and right."],
	["Great Cleaver","Slam down a heavy blade, then break the ground in a broad cone."],
	["Split Edge","Cut a wide hollow ring. Enemies close to your feet are safe."],
	["Ricochet","Bounce off walls toward nearby foes up to three times."],
	["Skewer","Carry pierced mobs on the tip, then fling them ahead on landing."],
	["Return to Sender","Tap I again within one second of landing to pierce back to the start."],
	["Zigzag","Weave through three diagonal thrusts. Each leg can hit again."],
	["Grappling Talon","Hook the first enemy or wall ahead and pull yourself to it."],
	["Drillbit","Stop at the first enemy and drive four more hits into it."],
	["Passing Blade","Mark enemies as you pass. Sheathe to cut them all at once."],
	["Guillotine","Leap forward and slam on landing. Hold O to jump farther."],
	["Draw Stance","Sheathe while charging. Release to cut a wide line across your front."],
	["Pendulum","Swing back and forth while charging, then release a sweeping finisher."],
	["Execution Wheel","Throw a saw that spins in place for two seconds before returning."],
	["Crosscut","Cut two diagonal lines through yourself. Both hit at the center."],
	["Overwound","Release inside the shrinking gold window after full charge for a three-part finish."],
	["Iron Maiden","Root yourself as you charge. Release to drive blades inward from the rim."],
	["Feint","Tap Space again during a dash to reverse direction once."],
	["Vault","Somersault over enemies and pillars to the nearest clear landing."],
	["Slipstream","Curve around the nearest enemy while keeping your face toward it."],
	["Anchor","Stop just behind the first enemy in your dash path."],
	["Brake Check","Release Space early to stop short and slash around you."],
	["Phase Exchange","Swap places with the first mob in your path. Dash behind bosses instead."],
	["Half-Swording","Press I while holding O to carry your charge and release it on landing."],
	["Unsheathed","I changes U to a thrust, O to a cleave and Space to a spinning cut."],
	["Ambidextrous","Use U while holding O. Your charged strike still fires on release."],
	["Weapon Recall","O throws your weapon. U punches and I flies to the weapon until O recalls it."],
	["Blade Dance","Use U, I and O in any order without repeats. Your fourth strike adds a finisher."],
	["Cancel Culture","U cuts short Pierce recovery. I and O cancel basic recovery, and U cancels charge recovery."],
	["Stance Switch","Each charged release switches U between quick dagger thrusts and slow greatsword arcs."]]
static func slot(id:int)->int:
	for i in KEYS.size():
		if id<START[i+1]:return i
	return -1

static func tint(id:int)->Color:return Color(COLORS[slot(id)])
static func index(title:String)->int:
	for i in LIST.size():
		if LIST[i][0]==title:return i
	return -1
