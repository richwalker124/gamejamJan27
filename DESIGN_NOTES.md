# Design notes (v0.1.10 Alpha, Jan 1 2027)

All numbers are in `scripts/autoload/config.gd`; most are on the F1 dev menu.

## From the spec
- Stats: Int 100, Lung 100 (= 10 s air), Str 10 (melee damage), Speed/Jump 100, Procreation 100, HP 100, Sleep 200.
  Every stat gets a bell-curve spread of up to +/-20% in the starting tribe and +/-10% for newborns around their parents' average (extremes rare). Age starts 10-40 and dies at 100. Your chosen caveman ages 10-15 per day; everyone else ages 5-10,
  weighted toward 5 (about 41% roll 5, 9% roll 10, average about 7). All of these are dev sliders.
- Weapons: stick +10 (10 hits), rock +5 (20 hits), club +15 (30), spear +30 (30). Sticks and rocks can be thrown
  about 30 ft; a throw costs 1 durability on impact.
- Mushroom: +1 Speed, +1 Procreation, +1 HP, +2 Lung. Meat: +1 Str, +2 HP, +1 Speed, +3 Int, +5 Procreation.
- Boars in groups of 3-5; they never fight back and the group runs when one is hit. Trees drop 2-5 sticks.
- Rocks in bunches of 1-3 (3 is rare), usually 30 ft apart.
- 3 random hides per map plus a dev hide next to camp that respawns instantly.
- Day 180 s, night 120 s. Sleep drains 1/s; at 0 you sleep (see below for regen and fast-forward).
  Force-wake with Space unless sleep is at or below -40 (slider).
- Drowning: 2 HP/s once air runs out. No fall damage. Cavemen can't swim: they sink, move at half speed,
  and jumping underwater pushes them forward.
- Hills: up to 20% slower uphill and 20% faster downhill, building and fading gradually (momentum carries through jumps).
- Map: about 1 minute from center to edge at normal speed (720 m square), flat water level, one lake,
  a river (usually continuing out both sides of the lake), hills and prairie. New map every day.
- Birth chance per man/woman pair (diminishing returns, chosen Jan 2 from 420 simulated games): 50% x S / (S + 100),
  where S is the pair's average procreation. 25% at 100, 30% at 150, 33% at 200, 37.5% at 300; never reaches 50%.
- Soft tribe limit at 25: births are untouched up to 15 members, then the chance eases smoothly down to 3% per pair
  at 25 members and stays at 3% past it. Sliders: curve (0 straight line, 1 soft cap, 2 diminishing), ceiling,
  limit, the chance at the limit, and where the easing starts.
- In testing, the tribe's average procreation stays near 100 over a game (only the leader and followers eat,
  the leader ages out fastest, and newborns take their parents' average), so the curve matters less than the limit for now.
- Weapon chance uses a **weapon score = average tribe Int x tribe size / 6**. So a 12-member tribe at 100 average Int
  scores 200: club 20%, spear 5%. 18 members score 300: club 50%, spear 20%. Below 200 the odds drop steeply, so a
  starting tribe of 4-6 sits around 0.3-1.3% for a club (real luck), 8 members about 4%, 10 members about 10%.
  Smarter tribes get there sooner (10 members at 120 Int also score 200). Divisor and steepness are dev sliders.
- Newborns start at age 10-15 (young end of the 10-40 starting range).
- Sprint (Shift): 1.5x speed, builds up at 4 m/s per second. Followers speed up to keep pace.
- Followers carrying a hide home run at plain sprint speed (1.5x walking).
- Running home with a hide (no free carrier): 1.25x sprint speed (about 11 m/s on flat ground), so lions (7.5) can't keep up. Slider: "Run home with hide (x sprint)".
- Any hill can be climbed. Past a slope of 0.6 rise per meter you slow further, down to 30% speed on a near-cliff.
- Apples: +1 Int. They lie under about 45% of trees (1-3 each), and a broken tree drops 0-2 more.
- Followers hunt calm animals (boars) within 14 m, throw what they hold, and eat the meat. They only go after
  aggressive animals (lions) once the player has hit that animal. They stay within about 40 m of you while hunting.
  They chase at 1.8x walking speed, faster than a fleeing boar (8.5 m/s), so about 90% of hunts end in a kill.
  In the hunt sim (player walking past a group of 4, 48 random maps), 1.36x gives about 40%, 1.4x about 63%,
  1.5x about 79%. Both speeds are dev sliders.
- Sleepy followers (sleep under 25) head for the nearest dry land if they're in water, hop along the bottom, and
  hold off falling asleep until they're out (unless they hit the -40 limit).
- Mountain lions: 3 per map, at least 90 m from camp, roaming alone. 120 HP (+/-20%), 10-15 damage every 2 s.
  They notice cavemen within 12 m and chase at 7.5 m/s (faster than walking, slower than sprinting), give up past 35 m,
  and turn on whoever hits them. Lion meat gives +2 to Int, Lung, Str, Speed, Procreation and HP.
- Sleep regen is 5 per second (night 130 s, so a full sleep of about 40 s covers about 60% of the night at 2x). Day/night fast-forwards to 2x only while the whole party out that day is asleep
  (followers already home don't count), easing up and back down at 0.5x per second. It replaces the old
  "player asleep = 2x" rule. Only the day/night clock speeds up; everything else runs at normal speed.
- A boar group of 4 lives about 28 m from camp and each boar comes back 5 s after dying (testing; toggle in dev menu).

## Calls made where the spec left room (easy to change)
- Pairs: men and women are paired at random each night, one roll per pair (so 2+2 gives two rolls).
  A baby averages its two parents' stats, then gets the spread. Babies join at age 10-15.
- Weapon rolls happen for the leader and each follower at the start of each day. Spear is rolled first, then club.
- Followers keep stats they gained even when the day fails; only the hides are lost.
- Hitting: nearest boar or tree in front within about 2.2 m, 0.5 s cooldown. Held weapons lose 1 durability per hit that lands.
- Camp size: one hut per 120 tribe Int (max 14).
- Walking around water: followers and the auto-run home steer around lakes and rivers when they can.

## Known rough edges
- Big tribes (7+) squeeze onto one row of the select screen.
- The map edge is a wall of hills plus an invisible fence.

## v0.1.3 additions
- Hitstun: boars 0.6 s, lions 0.2 s; cavemen hit by a creature 0.1 s with a ~1.5 m push; small creatures pushed ~0.4 m.
- Water: cavemen walk through it. Followers detour around deep water longer than 60% of one breath, and for 30 s after
  nearly drowning. In water they leave only at 8% sleep or 40% air. Lakes/rivers roll 1x-2x size and depth.
- Mushrooms in clumps of 3-8 within 4 m. Boar groups flee together. Followers wait 0.5 s before grabbing items and
  ignore items within 3 m of the player.
