# gamejamJan27: Tribe Survival

Caveman tribe survival game for the Asmongold AI Game Jam (Jan 2027). Built in **Godot 4.8** (GDScript).
Placeholder art: capsules ("pills") in caveman colors, names over heads. No sound yet.

**Current version: v0.1.10 Alpha** (shown bottom-right in game, on every menu and in the window title). See CHANGELOG.md.

## Run it
1. Open Godot 4.8, **Import**, pick this folder's `project.godot`.
2. Press **F5** (Run Project).

## Export (Windows and Linux)
Both presets are in `export_presets.cfg`. In Godot: **Editor > Manage Export Templates > Download and Install** (once),
then **Project > Export**, pick *Windows Desktop* or *Linux*, **Export Project**. Builds go in `build/` (ignored by git).

## Controls
| Key | Action |
|---|---|
| WASD / arrows | Move (you face where you walk) |
| Shift | Sprint (1.5x, builds up over about a second) |
| Space | Jump. While asleep: force awake (not if sleep is at or below the limit) |
| Left mouse | Hit (boars, trees) |
| Right mouse | Throw held stick, rock or spear in an arc (about 30 ft) |
| E | Pick up / eat / grab hide |
| Tab | Chosen caveman's stats |
| Mouse | Look around (third person, the default camera) |
| V | Switch to isometric and back |
| Mouse wheel | Zoom (isometric) |
| F1 | Dev menu (sliders, toggles, test buttons) |
| Esc | Free / recapture the mouse in third person |

## Controller (DS4)
| Button | Action |
|---|---|
| Left stick / d-pad | Move |
| Right stick | Look (third person) |
| Cross | Jump / wake; press buttons in menus |
| Square or R2 | Hit |
| Circle or R1 | Throw |
| Triangle | Pick up / eat |
| L2 or L3 (hold) | Sprint |
| R3 | Switch camera |
| Touchpad or Share | Stats |
| Options | Dev menu (sliders need a mouse) |

## How a day works
- Pick a caveman. You keep them until they die.
- Followers: one per 20 of your caveman's Int over 100 (max 5). They follow, eat mushrooms, and pick up sticks/rocks.
- Grab a mammoth hide: a free follower runs over, takes it and carries it home. With no free follower,
  your caveman runs home automatically. The day ends when you're home and every follower's hide is delivered.
- Drown and the day fails: that caveman is gone for good and no hides from that day count.
- Between days your caveman ages 10-15 and everyone else 5-10, leaning low (death at 100). Each man/woman pair gets one birth roll.
- 20 hides in camp wins (dev slider).

## Smoke test (no window)
`godot --headless --path . -- --autotest` plays a scripted few days and prints results.
`godot --path . -- --shots` saves screenshots to `user://shots`.

See `DESIGN_NOTES.md` for the numbers and the calls made where the spec left room.
