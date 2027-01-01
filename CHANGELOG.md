# Changelog

## v0.1.2 Alpha (Jan 1 2027)
- Follower chase speed back to 1.8x walking speed (as in v0.1 Alpha); boars still flee at 8.5 m/s.
  The chase and flee speed sliders stay in the dev menu. In the hunt sim, 1.8x finishes about 90% of hunts
  and 1.36x about 40%.

## v0.1.1 Alpha (Jan 1 2027)
- Followers now finish about 40% of the boar hunts they start (was about 90%). Their chase speed dropped from
  1.8x to 1.36x walking speed (about 8.2 m/s, just under a fleeing boar's 8.5). Boar speed is unchanged.
- Dev menu: sliders for follower chase speed and boar flee speed.
- Hunt simulation added (tests/boar_sim2.gd).

## v0.1 Alpha (Jan 1 2027)
First versioned build. Includes the first playable prototype plus:
- Version shown in game (bottom-right, menus, window title)
- Third-person camera by default (V for isometric)
- Shift to sprint (1.5x, builds up)
- Any hill can be climbed, slowly on steep ones
- Spears can be thrown
- Weapon odds from average Int x tribe size (rare until about 12 members)
- Newborns start at age 10-15; non-player tribesmen age 5-10 per day, leaning low
- Apples (+1 Int) under trees
- Followers hunt boars and eat the meat; sleepy followers get out of the water
- Mountain lions (aggressive) that drop lion meat (+2 all stats)
- Sleep recharges 4 per second; time fast-forwards (easing to 2x) only when the whole party sleeps
- Respawning boar group near camp for testing
