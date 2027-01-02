# Changelog

## v0.1.10 Alpha (Jan 2 2027)
- Newborns now vary +/-10% around their parents' average stats (was +/-20%). The starting tribe keeps +/-20%.
  Both spreads are dev sliders.

## v0.1.9 Alpha (Jan 2 2027)
- Procreation reworked. The stat starts at 100 again, and the birth chance per pair follows diminishing returns:
  50% x S / (S + 100), where S is the pair's average procreation (25% at 100, 33% at 200, 37.5% at 300).
- Soft tribe limit at 25: from 15 members the birth chance eases down to 3% per pair at 25, and stays there past it.
- Followers carrying a hide home now run at sprint speed.
- New dev sliders: birth curve, curve ceiling, tribe soft limit, chance at the limit, where the limit eases in.
- Tested in 420 simulated games against 5.5x: similar growth (about 12 members by day 12 in long games) and no game past 24.

## v0.1.8 Alpha (Jan 1 2027)
- The automatic run home after picking up a hide is now 25% faster than sprinting (1.5 x 1.25 = about 1.9x walking speed,
  about 11 m/s on flat ground), so predators are less of a threat on the way back. It builds up like a sprint.
  New dev slider: run home with hide (x sprint).

## v0.1.7 Alpha (Jan 1 2027)
- Starting procreation raised to 550 (5.5x the original 100), about a 25.5% birth chance per pair per night,
  so the tribe grows on its own over a long game. Chosen from 360 simulated games at 1x-6x
  (5x levelled off around 9 members, 6x kept climbing). New dev slider: starting procreation (applies to a new tribe).

## v0.1.6 Alpha (Jan 1 2027)
- Fixed: followers sometimes waded into lakes too deep to cross and drowned, or got stuck on the way home.
  Their "is this too deep to cross" check was skipped whenever their head dipped under while hopping in the
  shallows. It now goes by the depth of the ground under them.
- Followers (and the auto-run home) that stop getting closer to their goal for 20 s try the other way around the
  water, then walk straight.

## v0.1.5 Alpha (Jan 1 2027)
- Fixed: a caveman killed by a mountain lion never counted as dead. A dead follower could stay "carrying" a hide
  (or be sent to take one from you), so the day never ended; a leader killed by a lion would freeze the day too.
  Found by the full-game simulations.
- If a follower dies while coming for your hide, another free follower is sent (or you head home yourself).
  If one dies carrying a hide, the hide drops where they fell.

## v0.1.4 Alpha (Jan 1 2027)
- Follower pickup delay 0.5 s (was 1.5 s). They still leave items within 3 m of you alone.
- Full-game simulation script (tests/run_sim.gd).

## v0.1.3 Alpha (Jan 1 2027)
- Hitstun: boars 0.6 s (you can swing again before they run), lions 0.2 s (they can hit back between swings).
  Creatures hitting a caveman: 0.1 s stun and a push of about 1.5 m. Cavemen hitting small creatures push them about 0.4 m.
- Camera shake fixed: the camera now follows the smoothed (interpolated) position every rendered frame, and the
  physics bodies are interpolated between the 60 physics ticks. Before, the camera redrew every frame but the caveman only
  moved 60 times a second, so on a fast monitor the view and the name labels jittered, worst at sprint speed.
- HIDE labels no longer show through hills and trees (dev toggle to see them through walls).
- Followers walk straight through water. They were steering around it (and along rivers, sometimes forever).
  They walk around only when the deep part is too long for one breath, or for 30 s after nearly drowning.
  In the water they head for shore only at 8% sleep or 40% air.
- Fixed: repeated underwater hops stacked into a speed boost (up to 17 m/s); now capped.
- Lakes and rivers roll between 1x and 2x size and depth each map (slider).
- Sleep recovers 5 per second; night is 130 s so a full sleep covers about 60% of it with the 2x fast-forward.
- Mushrooms grow in clumps of 3-8 (same total).
- Boar groups flee together in one direction, veering away from any caveman within 6 m.
- Followers wait 1.5 s before going for an item and leave items within 3 m of you alone.
- Basic controller support (DS4 layout).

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
