# Design notes (v0.1, Jan 1 2027)

All numbers are in `scripts/autoload/config.gd`; most are on the F1 dev menu.

## From the spec
- Stats: Int 100, Lung 100 (= 10 s air), Str 10 (melee damage), Speed/Jump 100, Procreation 100, HP 100, Sleep 200.
  Every stat gets a bell-curve spread of up to +/-20% (extremes rare). Age starts 10-40 and dies at 100. Your chosen caveman ages 10-15 per day; everyone else ages 5-10,
  weighted toward 5 (about 41% roll 5, 9% roll 10, average about 7). All of these are dev sliders.
- Weapons: stick +10 (10 hits), rock +5 (20 hits), club +15 (30), spear +30 (30). Sticks and rocks can be thrown
  about 30 ft; a throw costs 1 durability on impact.
- Mushroom: +1 Speed, +1 Procreation, +1 HP, +2 Lung. Meat: +1 Str, +2 HP, +1 Speed, +3 Int, +5 Procreation.
- Boars in groups of 3-5; they never fight back and the group runs when one is hit. Trees drop 2-5 sticks.
- Rocks in bunches of 1-3 (3 is rare), usually 30 ft apart.
- 3 random hides per map plus a dev hide next to camp that respawns instantly.
- Day 180 s, night 120 s. Sleep drains 1/s; at 0 you sleep, regain 3/s, and day/night runs 2x while the player sleeps.
  Force-wake with Space unless sleep is at or below -40 (slider).
- Drowning: 2 HP/s once air runs out. No fall damage. Cavemen can't swim: they sink, move at half speed,
  and jumping underwater pushes them forward.
- Hills: up to 20% slower uphill and 20% faster downhill, building and fading gradually (momentum carries through jumps).
- Map: about 1 minute from center to edge at normal speed (720 m square), flat water level, one lake,
  a river (usually continuing out both sides of the lake), hills and prairie. New map every day.
- Birth chance per man/woman pair: 3% with both at 100 procreation, 8% with both at 200 (straight line, no cap).
- Weapon chance from tribe Int: club 20% at 200 and 50% at 300, spear 5% at 200 and 20% at 300, smooth curve, never 0.

## Calls made where the spec left room (easy to change)
- Pairs: men and women are paired at random each night, one roll per pair (so 2+2 gives two rolls).
  A baby averages its two parents' stats, then gets the spread. Babies join at age 10.
- Weapon rolls happen for the leader and each follower at the start of each day. Spear is rolled first, then club.
- Followers keep stats they gained even when the day fails; only the hides are lost.
- Hitting: nearest boar or tree in front within about 2.2 m, 0.5 s cooldown. Held weapons lose 1 durability per hit that lands.
- Camp size: one hut per 120 tribe Int (max 14).
- Walking around water: followers and the auto-run home steer around lakes and rivers when they can.

## Known rough edges
- Tribe Int is the sum of everyone, so a starting tribe of 4-6 already has 400-600, which puts club and spear chances
  near the 95% cap from day 1.
- Big tribes (7+) squeeze onto one row of the select screen.
- The map edge is a wall of hills plus an invisible fence.
