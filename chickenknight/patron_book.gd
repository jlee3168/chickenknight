extends RefCounted
enum {STORM, SUN, SHADE, ROT, ICE, FIRE, WIND, BLOOD, STONE}
const NAMES:=["Veyra","Aurelius","Corvus","Viridia","Boreas","Ignis","Zephyr","Carnifex","Atlas"]
const TITLES:=["Red Falcon","Golden Owl","Forgotten Crow","Plague Vulture","Snowy Owl","Phoenix","Wandering Swift","Bearded Vulture","Iron Cassowary"]
const COLORS:=["ff535e","ffdc76","b895ff","8ce667","77d6ff","ff9047","e7fff9","f45391","d19868"]
const VOICES:=[
	"One spark, little knight. Let their ranks carry the rest.",
	"Stand beneath my wings. Turn their hatred back upon them.",
	"They struck my name from the rolls. My shadow still serves.",
	"Every battlefield feeds a hundred hungry mouths.",
	"Be still. Listen for the first crack in the ice.",
	"Gather my ashes. There is a dawn inside each ember.",
	"No crown commands the wind. Keep moving, little one.",
	"Give me a drop of blood. I shall make a river of it.",
	"Once I broke the gates of kings. Now you shall."
]
const SLOTS:=["U   Attack","I   5s","O   10s","Space   Dash","Passive","Passive","Legendary","Duo"]
const TECHNIQUES:=[
	[["Flashstep","Blink forward. Lightning jumps between foes at both ends."],["Storm Pet","A storm follows nearby enemies and zaps one every 0.38s for 3s."]],
	[["Sun Parry","Block the next hit within 0.65s to retaliate and gain a shield."],["Sanctuary","Plant a circle for 4s. Stand inside to heal while it burns foes with holy light."]],
	[["Snapback","Leave a decoy. After 1.6s, explode where you stand and return to it."],["Shadow Twin","Leave a twin for 4s. Each basic attack makes it slash in place."]],
	[["Spore Mine","Plant a mine that bursts into poison gas on approach or after 6s."],["Creeping Rot","Summon a growing plague that drifts from an enemy toward you."]],
	[["Frost Fan","Fire three diverging rows of chilling shards in your move direction."],["Deep Freeze","Freeze nearby mobs for 1.6s. Each chill stack adds 80% damage."]],
	[["Fireflies","Three burning sparks orbit you for 2.8s. Graze enemies with them."],["Falling Star","Mark the nearest foe’s location. A meteor lands after 0.76s for 500% damage."]],
	[["Switchblade","Throw a spinning blade. Move to steer its return path."],["Eye of the Gale","Form a vortex on a foe. Pull mobs inward for 2.4s."]],
	[["Reap","Consume wounds before rupture for extra damage and heal 0.25% max HP per wound."],["Red Bargain","Spend 8% current HP for 5s of +50% additive attack speed and double wounds."]],
	[["Shield Bash","Rush forward, knock mobs away and gain a shield."],["Fault Line","Raise six increasingly strong pillars. Fracture foes for 3s. Your next direct hit deals +60%."]]
]
static func gift(i:int,k:int) -> Array:
	return TECHNIQUES[i][k-1] if k in [1,2] else GIFTS[i][k]

const RANKS:=["Common","Rare","Epic","Legendary","Duo"]
const POWER:=[1.0,1.25,1.5,1.0,1.0]
const GOALS:=[["Critical hits",150],["Perfect dodges",25],["Best combo",25],["Enemies slain",2500],["Highest level",15],["HP restored",1500],["Dashes",500],["Damage dealt",25000],["Biggest hit",40]]
# Rows share the same four technique slots, two doctrines and one miracle.
const GIFTS:=[
[["Thunderedge","Chain lightning to 3 more foes for 35% damage."],["Thunderbolt","Blast the end of Pierce for 150% damage."],["Heaven’s Wrath","Call 5 bolts down around the impact."],["Static Step","Leave an electric trail for 1.5s."],["Conductivity","Lightning chains to 2 more targets."],["Overload","Every fifth lightning hit explodes."],["Stormcaller","Bolts have a 25% chance to repeat."]],
[["Sacred Edge","Reflect arrows and magic bubbles with your attack."],["Divine Charge","Ignore damage during Pierce and its recovery."],["Judgment","Drop a holy axe for 250% damage."],["Divine Step","Reflect arrows and bubbles around your dash."],["Retribution","Taking damage releases a holy shockwave."],["Divine Favor","Perfect dodges grant a 50 HP shield for 6s."],["Heaven’s Guard","Prevent one damaging hit every 20s."]],
[["Phantom Blade","Echo an attack after 0.25s at 40% power."],["Shadowstep","A shadow repeats your Pierce."],["Nightfall","Three shadows echo your charged slash."],["Vanishing Step","Leave a decoy that draws mobs for 1s."],["Backstab","Deal 40% extra damage from behind."],["Executioner","Deal 30% extra damage below 25% enemy HP."],["Army of One","Two shadows repeat your attacks at 30% power."]],
[["Infected Edge","Poison for 4s. Each stack deals 15% per second and weakens attacks by 4%. Max 5."],["Plague Carrier","Trail poison behind your lunge."],["Pestilence","Raise a toxic cloud for 5s."],["Rotting Step","Leave poison gas where your dash began."],["Contagion","Poison spreads from defeated foes."],["Necrosis","Full poison stacks amplify damage by 25%."],["Black Death","Poison spreads from living hosts every second."]],
[["Frostbite","Chill foes by 8% per hit, up to 5 stacks."],["Icebreaker","Raise ice spikes along your lunge."],["Absolute Zero","Freeze mobs for 2s. Bosses suffer a lesser slow."],["Frozen Footsteps","Leave a chilling trail."],["Shatter","Frozen foes explode when slain."],["Hypothermia","Chilled foes attack 15% slower."],["Eternal Winter","Release a freezing pulse every 8s."]],
[["Burning Blade","Explode after 1.2s or at 3 heat. Deal 75–135% damage and splash 3 nearby foes."],["Meteor","Explode at the end of Pierce."],["Solar Flare","Send a ring of fire out from the charge."],["Blazing Step","Leave a burning trail for 2s."],["Combustion","Burning kills explode. Secondary blasts deal half damage and stop spreading."],["Kindling","Each heat adds 10% to the burn explosion and its splash."],["Rebirth","Once per stage, survive death at 40% HP in a burst of flame."]],
[["Thousand Cuts","Every third attack adds two smaller cuts."],["Wind Piercer","Refund 1s per target pierced, up to 3s."],["Vacuum Blade","Launch a piercing crescent of wind."],["Gale Step","Dash 40% farther."],["Momentum","Gain 20% attack speed for 2s after dashing."],["Flow State","Gain 5% movement speed per 10 combo."],["Unbound","Perfect dodges reset both techniques."]],
[["Serrated Edge","Rupture for 60% per wound after 2s without a hit. At 8 wounds burst for 600%."],["Impalement","Consume wounds for instant damage."],["Blood Moon","Spend 5% current HP to double charge damage."],["Bloody Escape","Wound foes along your dash."],["Bloodthirst","Heal 10 HP per 10 bleeding kills."],["Desperation","Gain 35% damage below 40% HP."],["Hemorrhage","Every fifth wound detonates in a blood burst."]],
[["Crushing Edge","Add 150% knockback to attacks."],["Battering Ram","Carry pierced mobs to your landing and slam them."],["Earthquake","Release three staggered ground waves."],["Heavy Step","Release a shockwave when your dash ends."],["Collision","Knocked mobs damage nearby enemies."],["Armor Break","Basic and charged hits expose foes to 25% more damage for 4s."],["Unstoppable Force","Basic hits release a shockwave, even against bosses."]]]
const PAIRS:=[
[0,4,"Superconductivity","Lightning shatters chilled foes."],[0,5,"Plasma","Bolts burn. Each primary fire explosion calls one bolt."],[0,2,"Black Lightning","Shadow echoes call lightning."],[3,5,"Chemical Warfare","Fire detonates poison clouds."],[4,5,"Thermal Shock","Igniting chilled foes or chilling burning foes deals double base damage."],[7,3,"Septicemia","Bleeding doubles poison buildup."],[7,1,"Martyrdom","Health sacrifices grant temporary shields."],[7,2,"Blood Brothers","Recover 5% of shadow damage."],[2,6,"Afterimage","Dashing leaves an attacking shadow."],[6,0,"Thunderstorm","Every fifth combo point summons a bolt."],[1,2,"Fallen Angel","Reflections create an attacking shadow."],[1,5,"Seraphim","Reflections explode in sacred fire."],[4,8,"Avalanche","Knocking chilled foes back fires ice shards."],[8,6,"Terminal Velocity","Gain attack damage from movement speed."],[8,0,"Railgun","Knocked foes electrify nearby enemies."],[3,4,"Preservation","Chill pauses poison expiry."],
[0,1,"Storm Ward","Perfect dodges call a bolt."],[1,3,"Absolution","Poisoned kills restore 10 HP."],[2,3,"Pale Host","Shadow echoes poison enemies."]]

static func tint(i:int) -> Color:return Color(COLORS[i])
static func unlocked(tracker,i:int) -> bool:
	return tracker.profile.get_value("patron_seals",str(i),false) or tracker.profile.get_value("meta","records",{}).get(GOALS[i][0],0)>=GOALS[i][1]
static func locked(tracker) -> Array:
	var result:=[]
	for i in NAMES.size():
		if not unlocked(tracker,i):result.append(i)
	return result
const Portrait:=preload("res://saint_sprites.gd")
# Menu time continues even when choosing a boon pauses combat.
static func idle_frame() -> int:
	return (Time.get_ticks_msec()*Portrait.FPS/1000)%Portrait.FRAMES

static var art:={}
static func symbol(i:int,k:=-1,other:=-1) -> Texture2D:
	var key:=Vector3i(i,k,idle_frame() if k<0 else other)
	if not art.has(key):
		if k<0:
			var portrait:=Portrait.new().paint(i,tint(i),key.z)
			art[key]=ImageTexture.create_from_image(portrait)
		else:
			var design:=preload("res://divine_icons.gd").new()
			design.boon(i,k,other)
			art[key]=ImageTexture.create_from_image(design.image)
	return art[key]

static func seal(canvas:CanvasItem,at:Vector2,i:int,r:float,k:=-1,other:=-1) -> void:
	if r<1:return
	if k>=0:
		canvas.draw_circle(at,r,Color("130e19"))
		canvas.draw_arc(at,r,0,TAU,32,tint(i).darkened(0.35),1)
	var side:=roundf(r*(2.25 if k<0 else 2.0))
	canvas.draw_texture_rect(symbol(i,k,other),Rect2((at-Vector2.ONE*side/2).round(),Vector2.ONE*side),false)

const RANK_INK:=[Color("e6e7d8"),Color("72c7ff"),Color("db9cff"),Color("ffcf56"),Color("7ef4c5")]
static func grade(k:int,power:float) -> int:
	if k==7:return 4
	if k==6:return 3
	return clampi(roundi((power-1)*4),0,2)

static func tier(k:int,power:float) -> String:
	var rank:=grade(k,power)
	return "Tier %s  ·  %s"%[["I","II","III","IV","V"][rank],RANKS[rank]]

static func seal_progress(i:int,stats:Dictionary) -> Array:
	const Units:=preload("res://combat_units.gd")
	var goal:Array=GOALS[i]
	var factor:=Units.SCALE if goal[0] in Units.STATS else 1
	return [goal[0],minf(goal[1],stats.get(goal[0],0))*factor,goal[1]*factor]
