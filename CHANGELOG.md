# Chicken Knight release notes

## Version 1

Build a bird across five escalating stages, bring home a keepsake from each boss, then return with up to **12 Heat**. Roguelike is now the main menu’s default. Open **Gamemode** for Boss Gauntlet, God Gauntlet, Pilgrimage, Descent and Sandbox.

These cumulative notes cover the game in [commit a7c3a37](https://github.com/jlee3168/chickenknight/commit/a7c3a3791893d825cac675d52afa18fc0206c189). The first Git snapshot includes several rounds of development. The sections below describe the resulting rules and call out earlier versions where the rules changed substantially.

[Roguelike](#roguelike) · [Bosses](#bosses) · [Heat](#heat) · [Combat](#combat) · [Items](#items-and-economy) · [Progression](#the-star-vault-and-permanent-progress) · [Modes](#other-modes) · [Controls](#controls-and-presentation) · [Fixes](#performance-and-fixes) · [Practice](#practice-and-reference)

### Roguelike

- Choose a bird, enter a seed or roll a random one, then equip an heirloom in the Star Vault. Talk to the dove priest to choose your first patron and blessing.
- Each stage has five minutes of waves followed by an untimed boss fight. The boss name stays on screen. Reinforcements arrive every minute, with a large swarm at the three-minute mark.
- Gain levels from XP drops. Explore 60 chest sites per stage, visit winged shrines, and use the map to find discovered locations and pickups.
- Reworked arena boundaries and corrected places where movement could cross a barrier or snag on the edge.
- Removed miniboss statues. Ordinary Crow Soldier statues, Swarm shrines and Magnet shrines remain. Reworked the Crow Soldier’s swing so the weapon follows the strike.
- Reduced Nukes to a 0.1% chance per eligible roll. They clear ordinary wave enemies and arrows. Against awakened Crow Soldiers, they remove up to half of maximum HP and leave at least 10 HP if the soldier started above 10.
- Magnet collects loose XP. Silver Shower guarantees silver drops for 15 seconds.
- A normal stage has a 40% chance of an event. The 15 events are Blood Moon, The Eclipse, Rain of Arrows, The Awakening, Golden Hour, The Plague, Grave Mist, The Hunt, Divine Intervention, Stampede, Treasure Rain, Featherstorm, The Doppelgänger, Judgment Day and The Sacrifice.

### Bosses

Replaced randomized Roguelike boss order with a fixed progression. Health uses the numbers shown in-game. Damage percentages are relative to each boss’s standard attacks, before player defenses.

| Stage | Boss | Starting HP | Damage | Keepsake |
| --- | --- | ---: | ---: | --- |
| 1 | Crow Mage | 14,000 | 70% | Cloak Shred |
| 2 | Gilded Magpie | 13,000 | 85% | Magpie’s Coin |
| 3 | Avian Knight | 16,000 | 100% | Plume Feather |
| 4 | Crow Assassin | 19,000 | 115% | Spear Hilt |
| 5 | Sir Owlknight | 22,000 | 130% | Owlknight’s Helmet |

Taking boss damage to health or shields now gives **0.32 seconds of protection** against overlapping boss hits. Voluntary health payments and Magpie’s reel deductions still apply.

#### Crow Mage

- Restored the third phase and doubled the Mage’s Roguelike health in the final tuning pass. Reduced damage from the rapid triple volley.
- **100–60% HP.** The Mage raises three purple soldiers immediately and every five seconds thereafter. Each roll can produce a Guard, Archer or Halberd Warden, including repeats. They have four times normal health, join surviving summons and drop no wave loot. Bait the falling orb away from the Mage and dash through the staff pulse to punish the recovery.
- **60–30% HP.** Remaining soldiers disappear. Six figures form a circle. Break the bubbles and watch for the rising staff after two volleys.
- **Below 30% HP.** Four casters split apart. The real Mage takes a random position, and status visuals give fewer clues to its identity. Confirm the target with a direct hit. Projectiles travel 30% slower and attacks deal 30% less damage in this phase.

#### Gilded Magpie

- Shortened protection during gambling and extended the opening after Hot Streak.
- Hot Streak can extend once. Total healing from the streak is capped at 10% of maximum HP across the fight.
- Theft disables up to three items. The next theft restores the previous group first. Disabled gear keeps its inventory slots and regains its set bonuses when returned.

#### Avian Knight, Crow Assassin and Sir Owlknight

- **Avian Knight.** Prevented throws during hit recovery.
- **Crow Assassin.** Increased the gap between lunges. A successful dodge now spends one of the Assassin’s thrusts.
- **Sir Owlknight.** Adjusted the distance for aerial approaches and gave the rear sweep, jab and dual blades more windup. Reduced base melee damage from 500 to 400. Holy Axe beams deal 260 and cannot catch the same roll twice.
- **King attacks.** Slowed the scimitar throw. The tracking slam locks its aim halfway through the jump and can be rolled. The four returning blades during a grab resolve as one hit.

#### Other encounters

- Veyra leaves wider projectile gaps and stays grounded longer. Corvus has a longer staff windup, and the final pair’s speed multiplier fell from 1.2× to 1.08×.
- Escape Peregrine’s pin with six taps or a 1.35-second hold of E or Xbox Y.
- Shortened hit pauses in God Gauntlet so repeated impacts interrupt movement for less time.

### Heat

Complete a five-boss Roguelike run to unlock **Trial of Heat** before future runs. Check individual vows, leave all six off for a standard run, or choose **Max Heat** with M or Xbox Y. Reset with R or Xbox X.

| Vow | Heat | Effect |
| --- | ---: | --- |
| Fleet of foot | +1 | Enemies move 20% faster. |
| Bitter medicine | +1 | Healing falls by 25%. |
| Royal guard | +2 | One in five wave troops becomes an elite. |
| Light pack | +2 | Inventory capacity falls from 20 to 15. |
| Convergence | +3 | Two different stage events begin together each stage. |
| Short temper | +3 | Boss final phases begin 10 HP percentage points earlier. |

- A full clear pays **10 bonus gold per Heat**. All six vows together award **120 bonus gold**. Repeat clears still pay gold.
- Each completed vow lights one permanent menu star. Stars accumulate across runs. Best Heat records the highest total cleared in a single run.
- Partial runs, developer practice and other modes earn no Heat rewards. Older saves with a recorded victory and all five gold keepsakes qualify for the unlock.
- Removed the experimental extra boss attacks, additional boss phases and permanent First Beast pursuit. The final maximum is 12 Heat.

### Combat

#### Birds, attacks and dodging

- **Chick** gains damage as health crosses 75%, 50% and 25%. **Gosling** builds swing radius by chaining attacks. **Owlet** sends axes after nearby targets. **Sparrow** earns a free slash echo with a perfect boss dodge.
- Hold U or RB to repeat the basic attack. Attack, technique and dash gifts from Veyra, Viridia, Boreas, Ignis and Carnifex automatically infuse basic attacks. Different elements combine. For duplicate elements, the strongest source applies. Replacing the last source removes that infusion.
- Increased dash recharge slightly. A standard dash travels 116 floor pixels over 0.22 seconds. Each spent charge takes 0.23 seconds to return between dashes. Charges recover in sequence.
- A successful boss dodge in the opening 0.1 seconds primes a critical hit. Perfect dodges and direct critical hits build combo. Every five points add 10% to damage, reach and attack speed. Unblocked damage resets the combo.

#### Techniques and patrons

Commit to up to four of nine patrons. The blessing screen shows existing commitments. A new technique replaces only the ability on its trigger. Passive blessings remain equipped. Added distinct animations for each technique and improved the readability of rapid casts.

| Patron | I / Xbox LT | O / Xbox RT |
| --- | --- | --- |
| Starter | Pierce | Charge |
| Veyra | Flashstep | Storm Pet |
| Aurelius | Sun Parry | Sanctuary |
| Corvus | Snapback | Shadow Twin |
| Viridia | Spore Mine | Creeping Rot |
| Boreas | Frost Fan | Deep Freeze |
| Ignis | Fireflies | Falling Star |
| Zephyr | Switchblade | Eye of the Gale |
| Carnifex | Reap | Red Bargain |
| Atlas | Shield Bash | Fault Line |

- Pierce deals 150% damage and applies elemental effects. Its replacement abilities use a five-second cooldown.
- Hold Charge for up to one second to reach triple damage and 75% extra radius. Its direct hit gains 15% per distinct qualifying status category. Replacement abilities use a ten-second cooldown.
- Added patron seals, Legendary gifts and 19 Duo combinations. Duo offers require both patrons. A Legendary requires the seal, a qualifying active gift and both passives from its patron.

#### Status effects

| Effect | What makes it different |
| --- | --- |
| Lightning | Jumps immediately to up to three extra targets for 35% damage each at base power. |
| Poison | Stacks five times and ticks four times. Each stack weakens attacks by 4%, or 2% on soldiers and bosses. Refreshing preserves the next tick. |
| Bleed | Wounds rupture after two seconds without a new wound. Eight wounds rupture immediately for 600%. Reap and Impalement can spend wounds early. |
| Burn | Explodes after 1.2 seconds or at three heat. The blast splashes up to three nearby targets. |
| Chill | Slows by 8% per stack, up to five stacks. Affected bosses cap at 20% slow. |
| Freeze | Stops ordinary mobs. Susceptible bosses slow by 20% instead. |
| Armor Break | Increases damage taken by 25% for four seconds at base power. |
| Fracture | Amplifies the next direct hit within three seconds by 60%. Passive damage preserves the mark. |

Razer Blade’s bleed ticks independently of Carnifex wounds. Only Carnifex wounds fuel Reap and Impalement. Both bleeds together count as one category for Charge. Septicemia doubles poison buildup against bleeding enemies.

### Items and economy

- Expanded the catalog to **80 items**, **10 sets** and **six tiers** spanning Common, Rare, Legendary, Mythic, Evolved and Cursed gear.
- Carry 20 distinct items by default. Owned ordinary items leave the offer pool. At capacity, choose a piece to exchange. Boons use separate slots.
- Set bonuses start at three active pieces and extend through the available pieces in each set. Higher tiers appear as enough compatible items unlock. The offline wiki shows every tier for planning.
- The ten sets are Storm Choir, Sun Guard, Night Watch, Carrion Court, Rimebound, Ash Covenant, Gale Riders, Red Chalice, Iron Roost and Eclipse.
- Changed eligible Roguelike rerolls to **10 silver**. Descent rerolls still cost 10 gold. The hub machine costs one gold per spin and can unlock new item pools and patron seals.
- Each wave stage includes six free Trash chests. Common, Rare, Legendary, Mythic and Evolved chests cost 4, 7, 13, 18 and 10 silver respectively. Skipping an offer does not refund the chest.
- Added Dark Orb exchanges that trade a specific source item and 50 HP for its cursed replacement. Added roulette and controls for enabling or disabling unlocked prizes.
- Buffed Golden Apple to regenerate **1% of maximum HP per second**. Reworked higher-tier healing to scale with maximum health. Redrew the FMJ icon.

#### Shield regeneration

Renewable shields now take **5.5 seconds** to refill from empty, up from about 3.5 seconds. After damage, wait 1.5 seconds before recovering 25% of renewable capacity per second. Another damaging hit restarts the delay.

Forbidden Fruit still stores excess healing separately. Passive recharge cannot fill that extra capacity. Sun Parry prevents blocked damage from interrupting recharge. Pilgrimage keeps its own shield timing.

#### Extra lives and recovery

- Roguelike starts with one life. Lucky Egg adds a checkpoint life and immediately heals 40% of maximum HP. A wave retry advances the clock by one minute. A boss retry keeps the encounter.
- At zero HP, Ignis’s Rebirth checks first. It restores 40% health once per stage. Phoenix checks next and revives you in place at full health with 1.5 seconds of protection and 20 extra damage for the rest of the run.

### The Star Vault and permanent progress

- Added five wall mantels. Each starts empty until you collect the corresponding boss drop. Walk over the drop or press E or Xbox Y.
- Boss Gauntlet awards a silver aura. Roguelike upgrades it to gold. A later silver drop cannot downgrade a gold collectible. Keepsakes use no inventory slots.
- Choose from 20 heirlooms as they unlock. Character progress, discoveries, gold, casino unlocks, keepsakes, Heat records and lifetime stats persist locally. Silver, temporary gear, levels and patron commitments reset between runs.
- Added end-of-run combat, build and progression records, plus All-Time Stats and a discovery-based Field Guide.

### Other modes

#### Pilgrimage

Choose an heirloom and switch weapons at the racks before fighting two guards and a warden. Each weapon has its own reach, speed, load, poise, shield, roll distance and recovery.

| Weapon | Technique | Play style |
| --- | --- | --- |
| Thorn dagger | Quickstep cut | Fast attacks and long evasive rolls |
| Sword & buckler | Piercing thrust | Strong shielding and balanced reach |
| Ember greatsword | Cleaving advance | Heavy blows and longer recoveries |
| Vesper spear | Vaulting lance | Long reach and mobile thrusts |
| Crescent axe | Reaping whirl | Sweeping attacks and high impact |

- Redrew all five weapons with simpler silhouettes. Reworked attack windups, contact frames and follow-through to distinguish light weapons from heavy ones.
- Improved directional movement, sprinting and lock-on. Rolls now work in every direction and use a simpler sprite that matches the standing character.
- Aligned the health, stamina and shield display with Roguelike. Removed enemy warning signs so attack timing comes from the enemy’s movement.
- Added posture breaks, charged heavy attacks, parries and weapon techniques. Roll protection ends before the recovery animation finishes.

#### Gauntlets, Descent and Sandbox

- **Boss Gauntlet** gives three lives and skips waves. Fight Mage, Magpie, Assassin, Avian Knight and Owlknight in that order. Standard damage is 85% of reference damage. Advancement restores health and three flasks.
- **God Gauntlet** takes three lives through Mount Olympus against Red Falcon Veyra, Aurelius and the Hanging Garden.
- **Descent** offers branching routes through five regions, 34 Armory mutations, Abyss contracts and Confession. Trigger gifts modify Pierce and Charge in this mode.
- **Sandbox** provides a training dummy and boon tester for comparing items, patrons and rarities without starting a wave run.

### Controls and presentation

- Simplified the title screen around Play Roguelike, character selection, Gamemode, guides, unlocks, records and seed controls. Added custom pixel lettering, a six-star Heat display and consistent bundled fonts for headings and body text.
- Fixed Xbox A on the main menu, B to return, Y at the priest, D-pad and left-stick navigation in patron and blessing choices, and focus problems when opening Active Buffs.
- Added contextual keyboard and Xbox prompts. The same buttons change roles between menus, Roguelike combat and Pilgrimage.

| Action | Keyboard | Xbox |
| --- | --- | --- |
| Navigate menus | Arrow keys | D-pad or left stick |
| Confirm / back | Enter / Esc | A / B |
| Move and aim | WASD | Left stick |
| Basic attack | U | RB |
| Roguelike techniques | I / O | LT / RT |
| Dodge or roll | Space | B |
| Interact | E | Y |
| Flask | Q | X |
| Roguelike heirloom | P | LB |
| Map or inspect | Tab | View |
| Reroll eligible offers | R | X |
| Pause | Esc | Menu |

In Pilgrimage, RT charges a heavy attack, LT uses the weapon technique, LB parries and A activates the heirloom. Click the left stick to toggle sprint or the right stick to toggle lock-on.

### Performance and fixes

- Optimized nearby-enemy searches, swarm attacks and the processing of simultaneous deaths. Reduced visual clutter during lightning chains, explosions and poison spread. Removed stray lines connecting status effects to the player.
- Limited secondary fire explosions to half power and a 75-pixel radius. Secondary explosions cannot spread again. Plasma calls one bolt per primary explosion.
- Fixed duplicate boon applications when a swing and its axes hit the same enemy. Both hits still deal damage. That swing can apply attack boons and grant a critical combo point only once per target.
- Fixed boss health lookups that could crash on Sir Owlknight. Reviewed status application, phase transitions and resistance handling across bosses.
- Fixed Fracture and Unstoppable Force against knockback-resistant bosses. Limited Sun Guard reflection shielding to 25% of maximum HP while preserving shields from other sources.
- Corrected interactions between gear haste and Red Bargain, temporary item theft and set bonuses, and renewable shields and overhealing.

### Practice and reference

- Press F1 or click the Xbox left stick at the title screen or in the Star Vault to jump to a boss. Developer fights use the appropriate stage scaling. Reopen the menu to change opponents or restart.
- Random Build equips 20 items at standard capacity and either 12 or 20 boons from four patrons. It restores health and renewable shields. Wait for Magpie to return stolen items before rolling again.
- Added an [offline wiki](Wiki/Chicken%20Knight%20Wiki.html) with a build planner, item interactions, stack rules, set tiers, boss attacks, controls and progression. Download the HTML and open it in a browser.
- Added scripted checks for boss encounters, status effects, late-game builds, swarm combat, keepsakes, menu input, Heat rewards and shield recharge. The [boss balance report](checks/boss-results.md) and [late-game report](checks/late-game-results.md) document earlier tuning trials. The boss report predates the fixed Roguelike order.
