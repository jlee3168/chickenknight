# Chicken Knight · Late-game balance tests

Storm Choir still cleared the full wave in all three runs after the changes. Crit axes dealt the most damage during uninterrupted attacks. Sun Guard and Eclipse tank lasted the full 30 seconds in every moving boss trial.

## What changed

- Melee hits and the axes launched by the same swing still deal separate damage. Each enemy grants the swing one application of attack boons and at most one critical combo point. A projectile can still infuse a different target.
- Red Bargain’s speed adds to gear haste. In roguelike combat a new attack can start after the 0.16-second swing finishes.
- A burning kill can still spread fire. Secondary kill explosions have a 75-pixel radius, deal half power and cannot spread again. Plasma calls one bolt per primary explosion.
- Sun Guard reflections can fill temporary shielding up to 25% of max HP. Existing shields from other sources can exceed that threshold.
- Iron Roost’s Fracture and Atlas’s Unstoppable Force work against bosses that resist knockback.

## Before and after

Each cell shows the mean across seeds 617, 9001 and 31817. The wave column counts enemies killed out of 208 within 12 seconds or before the player died. The boss column measures the percentage of Sir Owlknight’s full stage-five health bar removed per second over 15 seconds or until the kill. This test fixes melee range and skips transitions and throw immunity.

| Build | Wave kills before | Wave kills after | Boss %/s before | Boss %/s after |
|---|---:|---:|---:|---:|
| Storm Choir | 208.0 | 208.0 | 5.43 | 3.63 |
| Ash Covenant | 208.0 | 202.0 | 3.97 | 2.73 |
| Carrion Court | 205.7 | 208.0 | 4.00 | 2.65 |
| Rimebound | 198.3 | 198.3 | 4.98 | 3.03 |
| Gale Riders | 190.3 | 191.0 | 2.59 | 2.47 |
| Iron Roost | 166.0 | 166.0 | 0.39 | 0.65 |
| Red Chalice | 174.7 | 177.0 | 16.39 | 7.82 |
| Night Watch | 172.3 | 170.7 | 6.32 | 4.29 |
| Sun Guard | 171.7 | 171.7 | 0.64 | 0.64 |
| Eclipse caster | 208.0 | 201.7 | 12.52 | 8.31 |
| Eclipse tank | 196.0 | 196.0 | 0.82 | 0.82 |
| Crit axes | 206.7 | 206.0 | 28.98 | 19.53 |
| Frost venom | 208.0 | 208.0 | 1.32 | 1.31 |
| XP skirmish | 180.0 | 183.0 | 2.50 | 1.84 |
| Orbit swarm | 192.7 | 191.3 | 2.52 | 2.58 |
| Mixed basics | 187.7 | 187.7 | 0.74 | 0.74 |

Storm Choir’s mean clear time went from 0.59 to 3.57 seconds. Its largest backlog fell from 493 to 21 queued or delayed damage effects. Sun Guard’s average remaining combined shield fell from 4543 to 1200 displayed HP.

## Survival with the final settings

The moving boss test restores Owlknight’s AI, attacks and transitions. The scripted player follows the boss, dodges swings, attempts periodic dodges during the crow phase and uses flasks below 55% HP. Trials end at 30 seconds, victory or death. The damage column is the average fraction of the boss bar removed by that point. A survival includes a victory or surviving to the time limit. The wave test uses periodic dashes and no flasks.

| Build | Wave survivals / 3 | Boss survivals / 3 | Boss wins / 3 | Boss health removed |
|---|---:|---:|---:|---:|
| Storm Choir | 3 | 0 | 0 | 24.9% |
| Ash Covenant | 3 | 0 | 0 | 54.8% |
| Carrion Court | 3 | 0 | 0 | 19.5% |
| Rimebound | 0 | 0 | 0 | 27.7% |
| Gale Riders | 0 | 0 | 0 | 24.9% |
| Iron Roost | 3 | 3 | 0 | 36.4% |
| Red Chalice | 1 | 0 | 0 | 90.9% |
| Night Watch | 0 | 0 | 0 | 27.2% |
| Sun Guard | 3 | 3 | 0 | 25.3% |
| Eclipse caster | 3 | 0 | 0 | 60.6% |
| Eclipse tank | 3 | 3 | 0 | 38.7% |
| Crit axes | 3 | 1 | 1 | 90.0% |
| Frost venom | 3 | 0 | 0 | 11.4% |
| XP skirmish | 0 | 0 | 0 | 21.2% |
| Orbit swarm | 0 | 0 | 0 | 27.8% |
| Mixed basics | 0 | 0 | 0 | 24.3% |

## Crit axes comparisons

These are seconds of uninterrupted attacks against a stationary boss. All variants use 20 items and 12 boon picks. Replacements can change set tiers, so these figures describe the complete loadout.

| Variation | Mean seconds |
|---|---:|
| Standard build | 5.13 |
| Pencil Sharpener replaces Blood Edge | 8.23 |
| Chadlite Aura replaces the throwing axe | 5.74 |
| Chadlite Aura replaces Sunpiercer | 5.92 |
| Chadlite Aura replaces Eclipse Seal | 7.77 |
| Chadlite Aura replaces Sky Talon | 5.35 |
| Deep Freeze and Hypothermia replace Red Bargain and Blood Brothers | 8.73 |
| Boreas and Carnifex gifts replace the Veyra package and its two duos | 6.94 |

## Loadouts

All runs use the Chick with no heirloom, 20 distinct items and 12 picks, with Rare ordinary boons and standard miracles and duos. The tests use the live game combat routines at 60 physics steps per second. The wave uses the final minute’s enemy stats and a reproducible ring of approaching enemies, with random events and temporary pickups disabled. Scripted inputs cannot predict every player’s results. These are selected builds, and the survival comparisons depend on the chosen movement and dodge rules.

### Storm Choir

**Active sets**  Storm Choir ×8 · Night Watch ×5 · Gale Riders ×3

**Items**  Sniper Lens, FMJ, Deadeye, Copper Conductor, Static Quill, Stormglass, Bell of Thunder, Tempest Crown, Pencil Sharpener, Sunpiercer, Owlet’s Throwing Axe, Quiet Talon, Smuggler’s Hood, Razer Blade, Vlad’s Left Nut, Quick Cog, Sky Talon, Cinder Wick, Ember Fang, Wind Boots

**Boons**  Thunderedge, Conductivity, Overload, Stormcaller, Flashstep, Storm Pet, Static Step, Burning Blade, Combustion, Frostbite, Superconductivity, Plasma

### Ash Covenant

**Active sets**  Carrion Court ×5 · Ash Covenant ×9

**Items**  Ember Fang, Overdrive, Phoenix, Coalheart, Cinder Wick, First Light, Firebird Pinion, Ember Reliquary, Lucky Egg, Adder’s Flask, Plague Mask, Tarnished Tithe, Forbidden Fruit, Magnet, Razer Blade, Vlad’s Left Nut, Sniper Lens, FMJ, Quick Cog, Owlet’s Throwing Axe

**Boons**  Burning Blade, Combustion, Kindling, Rebirth, Fireflies, Falling Star, Blazing Step, Infected Edge, Contagion, Necrosis, Black Death, Chemical Warfare

### Carrion Court

**Active sets**  Carrion Court ×9 · Rimebound ×3 · Red Chalice ×5

**Items**  16-Leaf Clover, Fortune Ore, Magnet, Forbidden Fruit, Tarnished Tithe, Bog Lantern, Adder’s Flask, Mire Bell, Plague Mask, Razer Blade, Vlad’s Left Nut, Last Resolve, Barbed Talon, Leech Flask, Firebird Pinion, Golden Apple, Icebound Coat, Crutches, Owlet’s Throwing Axe, Quick Cog

**Boons**  Infected Edge, Contagion, Necrosis, Black Death, Spore Mine, Creeping Rot, Rotting Step, Serrated Edge, Desperation, Frostbite, Septicemia, Preservation

### Rimebound

**Active sets**  Storm Choir ×3 · Night Watch ×7 · Rimebound ×7

**Items**  Golden Apple, Crutches, Chadlite Aura, Icebound Coat, Glacier Shard, Hoarfrost Ring, Winterglass, Pencil Sharpener, Sunpiercer, Owlet’s Throwing Axe, Quiet Talon, Smuggler’s Hood, Midnight Needle, Mirror Shard, Sniper Lens, FMJ, Deadeye, Quick Cog, Ember Fang, Cinder Wick

**Boons**  Frostbite, Frost Fan, Deep Freeze, Frozen Footsteps, Shatter, Hypothermia, Eternal Winter, Burning Blade, Kindling, Thunderedge, Superconductivity, Thermal Shock

### Gale Riders

**Active sets**  Night Watch ×5 · Gale Riders ×8 · Red Chalice ×5

**Items**  Celsius, Dash Feather, Armadillo Plush, Quick Cog, Wind Boots, Blender, Tailwind Quill, Sky Talon, Pencil Sharpener, Sunpiercer, Owlet’s Throwing Axe, Quiet Talon, Smuggler’s Hood, Razer Blade, Vlad’s Left Nut, Last Resolve, Barbed Talon, Leech Flask, Meteor, Ember Fang

**Boons**  Thousand Cuts, Switchblade, Eye of the Gale, Gale Step, Momentum, Flow State, Unbound, Thunderedge, Overload, Armor Break, Thunderstorm, Terminal Velocity

### Iron Roost

**Active sets**  Sun Guard ×9 · Rimebound ×3 · Iron Roost ×7

**Items**  Knockback Book, Regirock’s Blessing, Event Horizon, Meteor, Siege Plate, Stone Signet, Gatebreaker, Thorns Book, Vital Heart, Iron Shell, Crystal Ward, Divine Retribution, Chapel Key, Gilt Cuirass, Votive Wick, Cathedral Bell, Chadlite Aura, Golden Apple, Crutches, Quick Cog

**Boons**  Crushing Edge, Shield Bash, Fault Line, Heavy Step, Collision, Armor Break, Unstoppable Force, Frostbite, Thunderedge, Retribution, Avalanche, Railgun

### Red Chalice

**Active sets**  Storm Choir ×3 · Gale Riders ×4 · Red Chalice ×8

**Items**  Blood Edge, Razer Blade, Vlad’s Left Nut, Last Resolve, Barbed Talon, Leech Flask, Oath Band, Martyr’s Candle, Quick Cog, Wind Boots, Blender, Sky Talon, Adder’s Flask, Firebird Pinion, Plague Mask, Owlet’s Throwing Axe, Sniper Lens, FMJ, Deadeye, Ember Fang

**Boons**  Serrated Edge, Reap, Red Bargain, Bloody Escape, Bloodthirst, Desperation, Hemorrhage, Infected Edge, Necrosis, Divine Favor, Septicemia, Martyrdom

### Night Watch

**Active sets**  Storm Choir ×8 · Night Watch ×8 · Gale Riders ×3

**Items**  Pencil Sharpener, Sunpiercer, Owlet’s Throwing Axe, Quiet Talon, Smuggler’s Hood, Midnight Needle, Mirror Shard, Raven’s Pact, Sniper Lens, FMJ, Deadeye, Copper Conductor, Static Quill, Stormglass, Bell of Thunder, Tempest Crown, Quick Cog, Blender, Sky Talon, Razer Blade

**Boons**  Phantom Blade, Snapback, Shadow Twin, Vanishing Step, Backstab, Executioner, Army of One, Thunderedge, Overload, Serrated Edge, Black Lightning, Blood Brothers

### Sun Guard

**Active sets**  Sun Guard ×9 · Carrion Court ×3 · Rimebound ×7

**Items**  Thorns Book, Vital Heart, Iron Shell, Crystal Ward, Divine Retribution, Chapel Key, Gilt Cuirass, Votive Wick, Cathedral Bell, Golden Apple, Crutches, Chadlite Aura, Icebound Coat, Glacier Shard, Hoarfrost Ring, Winterglass, Forbidden Fruit, Plague Mask, Adder’s Flask, Leech Flask

**Boons**  Sacred Edge, Sun Parry, Sanctuary, Divine Step, Retribution, Divine Favor, Heaven’s Guard, Infected Edge, Necrosis, Burning Blade, Absolution, Seraphim

### Eclipse caster

**Active sets**  Night Watch ×8 · Ash Covenant ×7 · Eclipse ×5

**Items**  Eclipse Diadem, Eclipse Mantle, Eclipse Feather, Eclipse Key, Eclipse Seal, Pencil Sharpener, Sunpiercer, Owlet’s Throwing Axe, Quiet Talon, Smuggler’s Hood, Midnight Needle, Mirror Shard, Raven’s Pact, Ember Fang, Overdrive, Coalheart, Cinder Wick, First Light, Firebird Pinion, Ember Reliquary

**Boons**  Thunderedge, Overload, Burning Blade, Kindling, Frostbite, Frost Fan, Falling Star, Static Step, Phantom Blade, Superconductivity, Thermal Shock, Black Lightning

### Eclipse tank

**Active sets**  Sun Guard ×9 · Rimebound ×5 · Eclipse ×5

**Items**  Eclipse Diadem, Eclipse Mantle, Eclipse Feather, Eclipse Key, Eclipse Seal, Thorns Book, Vital Heart, Iron Shell, Crystal Ward, Divine Retribution, Chapel Key, Gilt Cuirass, Votive Wick, Cathedral Bell, Forbidden Fruit, Golden Apple, Chadlite Aura, Icebound Coat, Glacier Shard, Winterglass

**Boons**  Sacred Edge, Sun Parry, Sanctuary, Divine Step, Retribution, Divine Favor, Heaven’s Guard, Infected Edge, Contagion, Necrosis, Black Death, Absolution

### Crit axes

**Active sets**  Storm Choir ×8 · Night Watch ×5 · Eclipse ×5

**Items**  Eclipse Diadem, Eclipse Mantle, Eclipse Feather, Eclipse Key, Eclipse Seal, Sniper Lens, FMJ, Deadeye, Copper Conductor, Static Quill, Stormglass, Bell of Thunder, Tempest Crown, Sunpiercer, Owlet’s Throwing Axe, Quiet Talon, Smuggler’s Hood, Raven’s Pact, Blood Edge, Sky Talon

**Boons**  Phantom Blade, Backstab, Executioner, Army of One, Thunderedge, Flashstep, Overload, Gale Step, Red Bargain, Black Lightning, Blood Brothers, Thunderstorm

### Frost venom

**Active sets**  Carrion Court ×6 · Rimebound ×7 · Ash Covenant ×5

**Items**  Forbidden Fruit, Tarnished Tithe, Bog Lantern, Adder’s Flask, Mire Bell, Plague Mask, Golden Apple, Crutches, Chadlite Aura, Icebound Coat, Glacier Shard, Hoarfrost Ring, Winterglass, Ember Fang, Coalheart, Cinder Wick, Firebird Pinion, Ember Reliquary, Razer Blade, Owlet’s Throwing Axe

**Boons**  Infected Edge, Contagion, Necrosis, Black Death, Frostbite, Shatter, Hypothermia, Eternal Winter, Spore Mine, Deep Freeze, Frozen Footsteps, Preservation

### XP skirmish

**Active sets**  Carrion Court ×5 · Gale Riders ×8 · Red Chalice ×3

**Items**  Celsius, Dash Feather, Armadillo Plush, Quick Cog, Wind Boots, Blender, Tailwind Quill, Sky Talon, Magnet, Ember Fang, Iron Shell, Tarnished Tithe, Bog Lantern, Mire Bell, Fortune Ore, Razer Blade, Last Resolve, Leech Flask, Golden Apple, Owlet’s Throwing Axe

**Boons**  Thousand Cuts, Momentum, Flow State, Unbound, Gale Step, Infected Edge, Spore Mine, Burning Blade, Falling Star, Kindling, Necrosis, Chemical Warfare

### Orbit swarm

**Active sets**  Rimebound ×5 · Ash Covenant ×3 · Gale Riders ×5 · Iron Roost ×5

**Items**  Regirock’s Blessing, Event Horizon, Meteor, Siege Plate, Gatebreaker, Chadlite Aura, Golden Apple, Crutches, Icebound Coat, Hoarfrost Ring, Quick Cog, Wind Boots, Blender, Tailwind Quill, Sky Talon, Overdrive, Ember Fang, Cinder Wick, Owlet’s Throwing Axe, Pencil Sharpener

**Boons**  Crushing Edge, Collision, Armor Break, Unstoppable Force, Thunderedge, Conductivity, Static Step, Fireflies, Falling Star, Burning Blade, Plasma, Railgun

### Mixed basics

**Active sets**  Sun Guard ×3 · Rimebound ×3 · Gale Riders ×4 · Red Chalice ×3

**Items**  Pencil Sharpener, Knockback Book, Thorns Book, Celsius, Sniper Lens, Dash Feather, Armadillo Plush, Razer Blade, Golden Apple, FMJ, Vlad’s Left Nut, Crutches, Fortune Ore, Last Resolve, Vital Heart, Regirock’s Blessing, Chadlite Aura, Quick Cog, Magnet, Crystal Ward

**Boons**  Thunderedge, Flashstep, Conductivity, Overload, Stormcaller, Infected Edge, Creeping Rot, Rotting Step, Contagion, Necrosis, Frostbite, Preservation
