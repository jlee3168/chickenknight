# Chicken Knight boss balance

All nine bosses went down in the scripted Godot fights. Across the same 111 starting scenarios, wins went from **86/111 to 101/111**. Both series include two fights that reached the 120-second test limit. The game has no boss timer.

The strongest four builds won all 60 final-stage attempts when the script used practiced dodges and a longer test limit. The broader test had **59/80 wins** with 16 builds. Late gear can still carry a fight. These numbers measure scripted performance.

## Five randomized bosses

Each cell shows wins over attempts. The first four result columns use the same input rules and seeds before and after tuning. The last two give the player a better approach against the Mage and extra practice dodging Owlknight’s follow-ups and beams. They allow 240 seconds for slower builds.

| Boss | First before | First after | Last before | Last after | Learned opening, first | Learned opening, last |
| --- | --- | --- | --- | --- | --- | --- |
| Crow Mage | 6/6 | 6/6 | 12/12 | 12/12 | 6/6 | 12/12 |
| Gilded Magpie | 3/6 | 3/6 | 11/12 | 11/12 | 4/6 | 12/12 |
| Crow Assassin | 2/6 | 6/6 | 11/12 | 12/12 | 6/6 | 12/12 |
| Avian Knight | 6/6 | 6/6 | 12/12 | 12/12 | 6/6 | 12/12 |
| Sir Owlknight | 0/6 | 2/6 | 8/12 | 12/12 | 6/6 | 12/12 |

Edge and Ice each used eight items and four gifts for stage one. Crit axes, Eclipse caster, Eclipse tank and Red Chalice each used 20 different items and 12 gifts for stage five. The two Magpie fights that reached 120 seconds cleared in 129.2 seconds with Ice and 157.7 seconds with Eclipse tank on longer runs.

## Practice and gods

| Boss | Before | After | Additional test |
| --- | --- | --- | --- |
| Peregrine | 12/12 | 12/12 | 16/16 |
| Red Falcon Veyra | 0/3 | 2/3 | 3/4 |
| Aurelius | 3/3 | 3/3 | 4/4 |
| Corvus | 0/3 | 2/3 | 2/4 |

Peregrine used the four late builds. The god fights and Boss Gauntlet used the Chick with Cracked Mirror and no roguelike items or gifts. The additional series used four seeds. It tested both a hold and slower taps to escape Peregrine’s pin.

## How much did timing matter?

| Boss | Periodic rolls | Timed rolls | Boss Gauntlet with timed rolls |
| --- | --- | --- | --- |
| Crow Mage | 14/16 | 13/16 | 3/4 |
| Gilded Magpie | 9/16 | 11/16 | 3/4 |
| Crow Assassin | 8/16 | 9/16 | 3/4 |
| Avian Knight | 5/16 | 15/16 | 4/4 |
| Sir Owlknight | 4/16 | 11/16 | 4/4 |

The first two columns use all 16 builds on the same seed in the final stage. Periodic rolls are attempted every 1.5 seconds. Timed rolls follow attack phases with slight timing variation. Both scripts still chase, attack, heal and use techniques. The last column is a separate four-seed test in Boss Gauntlet.

With the smaller early inventories and three seeds, periodic rolls earned 11/30 wins. The practiced script earned 28/30. With four very strong final builds the same comparison was 57/60 versus 60/60.

### Final stage clear times with timed rolls

| Build | Mage | Magpie | Assassin | Avian | Owlknight |
| --- | --- | --- | --- | --- | --- |
| Storm Choir | 24.1 s | Lost | Lost | 48.2 s | Lost |
| Ash Covenant | 26.4 s | 51.9 s | 44.2 s | 58.3 s | 48.1 s |
| Carrion Court | 30.3 s | 69.3 s | Lost | 61.7 s | 53.0 s |
| Rimebound | 28.6 s | 44.2 s | 54.2 s | 54.7 s | 49.0 s |
| Gale Riders | 36.8 s | 67.7 s | Lost | 78.9 s | Lost |
| Iron Roost | 103.6 s | 190.3 s | 215.4 s | 149.1 s | 117.5 s |
| Red Chalice | 15.1 s | 18.2 s | 23.7 s | 25.0 s | 31.8 s |
| Night Watch | 19.0 s | Lost | Lost | 47.8 s | Lost |
| Sun Guard | 100.4 s | 180.9 s | 125.1 s | 162.7 s | 114.4 s |
| Eclipse caster | 14.0 s | 17.4 s | 27.4 s | 26.8 s | 31.6 s |
| Eclipse tank | 60.5 s | 98.2 s | 83.3 s | 102.2 s | 73.9 s |
| Crit axes | 12.5 s | 13.1 s | 20.0 s | 14.8 s | 29.3 s |
| Frost venom | Lost | 119.3 s | 97.9 s | 91.6 s | 83.9 s |
| XP skirmish | Lost | Lost | Lost | Lost | Lost |
| Orbit swarm | 30.5 s | Lost | Lost | 66.1 s | 53.6 s |
| Mixed basics | Lost | Lost | Lost | 173.4 s | Lost |

The 210-second test ended with Iron Roost still alive and the Assassin at roughly 3% HP. The identical matchup cleared in 215.4 seconds in a longer rerun, counted once above. Very defensive builds can still take several minutes.

## Changes

- A damaging boss hit gives 0.32 seconds of protection against other boss hits, including hits that land on a shield. A voluntary HP cost or the Magpie’s reel deduction still applies. Boss HP and the roguelike stage multipliers stayed the same.
- Sir Owlknight gives more time to respond to his rear sweep, jab and dual blades. Base melee damage changed from 500 to 400 displayed HP. A Holy Axe beam deals 260 and cannot catch the same roll a second time. The King’s tracking slam locks halfway through the jump and can be rolled. A grab resolves the four returning blades as one hit.
- Magpie can disable up to three items at once. Each new theft returns the old items. Hot Streak can extend once and heal at most 10% of max HP across the fight.
- Crow Assassin gives more time between lunges and spends a thrust on a successful dodge. Avian Knight cannot start a throw during hit recovery. The Mage and Aurelius retain their attack patterns and benefit from the shared protection against overlapping hits.
- Veyra leaves wider gaps between projectiles and stays grounded longer. Corvus winds up his staff more slowly and the final pair’s speed multiplier dropped from 1.2× to 1.08×.
- Escape Peregrine’s pin with six taps or a 1.35-second hold of E or Xbox Y. The standard Boss Gauntlet uses 85% of reference damage. God fights keep their previous damage scale.

## Method and limits

The [combat script](boss_balance.gd) advances the game’s boss, player, techniques, patron effects and heirloom at 60 Hz, using the [build lists](late_game.gd). Each encounter starts fresh with full HP and flasks. Movement, collisions, boss AI, damage, phase transitions, dashes and healing run in Godot. The script skips entry scenes, pauses for visual hit effects and the post-fight sequence. It declines the Magpie wager. These are independent encounters, with no wave attrition or extra lives. The player can read attack clocks and hold attacks consistently. Controller comfort, attack readability and human reaction time still need human playtesting.

[Raw results](boss-fights.csv) contain 644 attempts including reruns. The timings are simulated seconds. HP and damage are rounded to the nearest ten displayed units. Damage observations measure net player HP plus shield changes during the boss step, so changes in a temporary item's stats can affect those columns. The [rules checks](boss_rules.gd) separately exercise overlap protection, the slam, repeated theft, and forced jackpots.

Run from the project folder with an isolated Godot user data directory. Use `godot --headless --fixed-fps 60 --script ../checks/boss_balance.gd -- --seeds=3` for the matched 111 fights. Add `--trained --seconds=240 --rooms=1,2,3,4,5` for the practiced wave series. Use `--trained --wide --seconds=360 --rooms=1,2,3,4,5` without the seed count for the 16-build comparison. Substitute `--basic` for `--trained` to try periodic rolls.
