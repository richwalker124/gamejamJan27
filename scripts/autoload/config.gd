extends Node
## Game version shown on screen. Bump with every push.
const VERSION: String = "v0.1.10 Alpha"

## All tunable numbers live here. The dev menu (F1) edits these live.
## Distances are in meters (1 m is about 3.3 ft). Times are in seconds.

# --- Win / stage ---
var hides_to_win: int = 20
var dev_hide_enabled: bool = true
var random_hides_per_map: int = 3

# --- Day / night ---
var day_length: float = 180.0
var night_length: float = 130.0      # a full sleep (about 40 s at 5/s, with the 2x fast-forward) covers about 60% of it
var sleep_time_speedup: float = 2.0   # day/night runs this many times faster while the whole party sleeps
var sleep_time_ease: float = 0.5      # how fast that speed-up builds (x per second), so it eases in and out

# --- Sleep ---
var sleep_base: float = 200.0
var sleep_drain_per_sec: float = 1.0
var sleep_regen_per_sec: float = 5.0
var force_wake_limit: float = -40.0   # at or below this you can't force-wake
var force_wake_grace: float = 15.0     # seconds you stay up after a force-wake before dozing again

# --- Stats (base values, before the +/-20% bell-curve spread) ---
var stat_spread: float = 0.20
var child_stat_spread: float = 0.10   # newborns: parents' average, +/-10% bell curve
var base_int: float = 100.0
var base_lung: float = 100.0          # 100 = 10 seconds of air
var base_str: float = 10.0            # melee damage
var base_speed: float = 100.0         # percent of walk speed / jump
var base_procreation: float = 100.0  # starting stat; with the chances below a new pair has about a 25% birth chance per night
var base_hp: float = 100.0
var age_min_start: int = 10
var age_max_start: int = 40
var age_gain_min: int = 10           # your chosen caveman, per day
var age_gain_max: int = 15
var npc_age_gain_min: int = 5        # everyone else in the tribe, per day
var npc_age_gain_max: int = 10
var npc_age_low_bias: float = 2.0    # 1 = even odds across the range; higher leans toward the low end
var age_death: int = 100
var newborn_age_min: int = 10        # newborns join on the young side of the 10-40 starting range
var newborn_age_max: int = 15

# --- Tribe growth ---
var tribe_size_min: int = 4
var tribe_size_max: int = 6
var procreation_chance_at_100: float = 0.25  # per pair, both parents at 100
var procreation_curve: int = 2  # 0 = straight line (at_100/at_200), 1 = soft cap, 2 = diminishing returns (default, Rich's pick Jan 2)
var procreation_ceiling: float = 0.50   # curves 1 and 2 level off toward this
var procreation_soft_cap_rate: float = 0.007   # curve 1: how fast it climbs toward the ceiling
var tribe_soft_limit: float = 25.0  # 0 = off. Otherwise the birth chance eases down to tribe_limit_floor as the tribe nears this size
var tribe_limit_floor: float = 0.03   # birth chance per pair at (and past) the soft limit
var tribe_limit_start: float = 0.6    # easing starts at this share of the limit (15 of 25)
var procreation_chance_at_200: float = 0.50  # per pair, both parents at 200 (so each point on either parent adds 0.125%)

# --- Followers ---
var follower_int_step: float = 20.0   # one follower per this much leader Int over 100
var max_followers: int = 5

# --- Starting weapons ---
# Weapon score = average tribe Int x tribe size / weapon_size_divisor.
# A 12-member tribe at 100 average Int scores 200 (club 20%, spear 5%); 18 members score 300 (50% / 20%).
# Below 200 the odds fall off steeply (weapon_low_steepness) so small tribes only get lucky now and then.
var weapon_size_divisor: float = 6.0
var weapon_low_steepness: float = 4.0
var club_chance_200: float = 0.20
var club_chance_300: float = 0.50
var spear_chance_200: float = 0.05
var spear_chance_300: float = 0.20
var weapon_chance_cap: float = 0.95

# --- Movement ---
var walk_speed: float = 6.0           # m/s at Speed 100
var sprint_mult: float = 1.5
var sprint_accel: float = 4.0         # m/s per second while building up to sprint speed
var return_speed_mult: float = 1.25   # auto-run home with a hide: this times sprint speed
var jump_velocity: float = 7.0        # at Speed 100
var gravity: float = 20.0
var ground_accel: float = 30.0        # getting up to normal speed / stopping
var momentum_accel: float = 3.0       # how fast hill speed-ups / slow-downs build and fade
var air_steer: float = 2.0
var hill_effect: float = 0.20         # 20% slower uphill, 20% faster downhill
var hill_full_grade: float = 0.30     # slope (rise/run) at which the full effect applies
var steep_grade: float = 0.6          # past this slope, climbing gets slower still
var steep_min_mult: float = 0.3       # speed left on the steepest climbs (any hill can be climbed)

# --- Water ---
var water_level: float = 0.0
var water_move_mult: float = 0.5
var water_gravity: float = 4.0
var water_sink_speed: float = 2.0
var water_jump_mult: float = 0.9
var water_jump_push: float = 1.6      # forward push when jumping underwater
var air_per_lung: float = 0.1         # seconds of air per lung point (100 -> 10 s)
var air_refill_per_sec: float = 5.0
var drown_damage_per_sec: float = 2.0

# --- Combat / items ---
var attack_range: float = 2.2
var attack_cooldown: float = 0.5
var throw_distance: float = 9.1       # about 30 feet
var stick_bonus: float = 10.0
var stick_durability: int = 10
var rock_bonus: float = 5.0
var rock_durability: int = 20
var club_bonus: float = 15.0
var club_durability: int = 30
var spear_bonus: float = 30.0
var spear_durability: int = 30
var pickup_range: float = 2.2

# --- Food ---
var mushroom_speed: float = 1.0
var mushroom_procreation: float = 1.0
var mushroom_hp: float = 1.0
var mushroom_lung: float = 2.0
var meat_str: float = 1.0
var meat_hp: float = 2.0
var meat_speed: float = 1.0
var meat_int: float = 3.0
var meat_procreation: float = 5.0
var apple_int: float = 1.0
var apple_tree_chance: float = 0.45   # share of trees with apples lying under them
var apples_per_tree_max: int = 3

# --- Followers ---
var follower_pickup_delay: float = 0.5  # followers eye an item this long before going for it
var player_grab_zone: float = 3.0       # ...and leave alone items this close to the player
var follower_hunt_range: float = 14.0  # followers go after calm animals this close to them
var follower_hunt_give_up: float = 10.0
var follower_hunt_speed: float = 1.8  # chase speed multiplier (boars flee at 8.5 m/s). 1.36 gave about 40% kills in the sim
var sleepy_fraction: float = 0.08     # followers with 8% or less of their sleep meter left head out of the water
var follower_air_fraction: float = 0.4  # ...or when their air drops to 40% (4 s of a 10 s breath)
var follower_detour_time: float = 30.0  # after running low on air, followers walk around water this long
var safe_breath_share: float = 0.6      # followers only swim deep water they can cross on 60% of one breath

# --- Map ---
var map_half_size: float = 360.0      # 1 minute from center to edge at walk speed
var map_cell: float = 4.0
var water_size_max: float = 2.0       # each map rolls lake and river size/depth between 1x and this
var tree_count: int = 260
var rock_cluster_count: int = 140
var rock_min_spacing: float = 9.1     # about 30 feet, usually respected
var mushroom_count: int = 160
var mushroom_clump_min: int = 3
var mushroom_clump_max: int = 8
var mushroom_clump_radius: float = 4.0
var boar_groups: int = 14
var boar_hp: float = 30.0
var boar_speed: float = 4.0
var boar_flee_speed: float = 8.5
var boar_flee_time: float = 6.0
var boar_flee_avoid: float = 6.0      # fleeing boars veer away from cavemen closer than this
var tree_hp: float = 40.0
# Mountain lions: aggressive. They go after any caveman who gets close.
var lion_count: int = 3
var lion_min_from_camp: float = 90.0
var lion_hp: float = 120.0
var lion_damage_min: float = 10.0
var lion_damage_max: float = 15.0
var lion_attack_interval: float = 2.0
var lion_speed: float = 3.5
var lion_chase_speed: float = 7.5    # faster than walking (6), slower than sprinting (9)
var lion_aggro_range: float = 12.0
var lion_give_up_range: float = 35.0
var lion_meat_all_stats: float = 2.0

# Hitstun and knockback
var boar_hitstun: float = 0.6         # longer than the 0.5 s swing cooldown, so you can hit again before it runs
var lion_hitstun: float = 0.2         # shorter than the swing cooldown, so a lion can hit back between your swings
var small_knockback: float = 4.0      # push speed (m/s) when a caveman hits a small creature (all current ones); about 0.4 m
var player_hitstun: float = 0.1       # caveman frozen this long when a creature hits them
var player_knockback: float = 15.0    # push speed (m/s) when a creature hits a caveman; about 1.5 m
var knockback_damping: float = 10.0   # how fast the push dies out (distance = push speed / this)

var dev_boars_enabled: bool = true    # testing: a boar group near camp that always respawns
var dev_boar_respawn: float = 5.0
var dev_boar_count: int = 4

# --- Display ---
var show_names: bool = true
var hide_labels_through_walls: bool = false   # testing: see HIDE labels through hills and trees (next map)
var iso_zoom: float = 28.0
var pad_look_speed: float = 2.5       # controller right-stick camera turn speed (radians per second)

## Sliders shown in the dev menu: [property, label, min, max, step]
const DEV_SLIDERS: Array = [
	["day_length", "Day length (s)", 20.0, 600.0, 5.0],
	["night_length", "Night length (s)", 10.0, 600.0, 5.0],
	["sleep_time_speedup", "Day/night speed while asleep", 1.0, 10.0, 0.5],
	["sleep_time_ease", "Time speed-up ease (x per s)", 0.1, 5.0, 0.1],
	["sleep_regen_per_sec", "Sleep regen per second", 0.5, 30.0, 0.5],
	["sleep_drain_per_sec", "Sleep drain per second", 0.0, 10.0, 0.1],
	["force_wake_limit", "Can't wake at or below", -200.0, 0.0, 5.0],
	["force_wake_grace", "Stay up after force-wake (s)", 0.0, 60.0, 1.0],
	["hides_to_win", "Hides to win", 1.0, 100.0, 1.0],
	["walk_speed", "Walk speed (m/s at 100)", 2.0, 20.0, 0.5],
	["jump_velocity", "Jump strength", 2.0, 20.0, 0.5],
	["momentum_accel", "Momentum build/fade", 0.5, 20.0, 0.5],
	["hill_effect", "Hill speed effect", 0.0, 0.6, 0.05],
	["throw_distance", "Throw distance (m)", 3.0, 30.0, 0.5],
	["drown_damage_per_sec", "Drowning damage / s", 0.0, 20.0, 0.5],
	["club_chance_200", "Club chance at 200 tribe Int", 0.0, 1.0, 0.01],
	["club_chance_300", "Club chance at 300 tribe Int", 0.0, 1.0, 0.01],
	["spear_chance_200", "Spear chance at 200 tribe Int", 0.0, 1.0, 0.01],
	["spear_chance_300", "Spear chance at 300 tribe Int", 0.0, 1.0, 0.01],
	["age_gain_min", "Leader ages per day (min)", 0.0, 30.0, 1.0],
	["age_gain_max", "Leader ages per day (max)", 0.0, 30.0, 1.0],
	["npc_age_gain_min", "Others age per day (min)", 0.0, 30.0, 1.0],
	["npc_age_gain_max", "Others age per day (max)", 0.0, 30.0, 1.0],
	["npc_age_low_bias", "Others: lean toward low end", 1.0, 5.0, 0.5],
	["weapon_size_divisor", "Weapon score: size divisor", 1.0, 20.0, 0.5],
	["weapon_low_steepness", "Weapon odds below 200: steepness", 1.0, 8.0, 0.5],
	["newborn_age_min", "Newborn age (min)", 0.0, 40.0, 1.0],
	["newborn_age_max", "Newborn age (max)", 0.0, 40.0, 1.0],
	["sprint_mult", "Sprint speed multiplier", 1.0, 3.0, 0.05],
	["sprint_accel", "Sprint build-up (m/s per s)", 0.5, 20.0, 0.5],
	["return_speed_mult", "Run home with hide (x sprint)", 1.0, 2.0, 0.05],
	["steep_min_mult", "Speed on steepest climbs", 0.05, 1.0, 0.05],
	["dev_boar_respawn", "Dev boar respawn (s)", 0.0, 60.0, 1.0],
	["lion_count", "Mountain lions (next map)", 0.0, 20.0, 1.0],
	["lion_min_from_camp", "Lions at least this far from camp", 20.0, 300.0, 5.0],
	["lion_hp", "Lion HP (before +/-20%)", 10.0, 500.0, 5.0],
	["lion_damage_min", "Lion damage (min)", 0.0, 50.0, 1.0],
	["lion_damage_max", "Lion damage (max)", 0.0, 50.0, 1.0],
	["lion_attack_interval", "Lion seconds between hits", 0.3, 6.0, 0.1],
	["lion_chase_speed", "Lion chase speed (m/s)", 2.0, 15.0, 0.5],
	["lion_aggro_range", "Lion notices you within (m)", 2.0, 40.0, 1.0],
	["boar_hitstun", "Boar hitstun (s)", 0.0, 2.0, 0.05],
	["lion_hitstun", "Lion hitstun (s)", 0.0, 2.0, 0.05],
	["small_knockback", "Knockback on small creatures", 0.0, 20.0, 0.5],
	["player_hitstun", "Caveman hitstun when hit (s)", 0.0, 1.0, 0.05],
	["player_knockback", "Caveman knockback when hit", 0.0, 30.0, 0.5],
	["follower_pickup_delay", "Follower pickup delay (s)", 0.0, 10.0, 0.5],
	["player_grab_zone", "Followers leave items this close to you (m)", 0.0, 10.0, 0.5],
	["follower_hunt_range", "Followers hunt within (m)", 0.0, 40.0, 1.0],
	["follower_hunt_speed", "Follower chase speed (x walk)", 0.5, 3.0, 0.01],
	["boar_flee_speed", "Boar flee speed (m/s)", 2.0, 15.0, 0.1],
	["sleepy_fraction", "Followers leave water at this sleep share", 0.0, 0.5, 0.01],
	["follower_air_fraction", "Followers leave water at this air share", 0.0, 1.0, 0.05],
	["water_size_max", "Lakes/rivers up to this x bigger and deeper (next map)", 1.0, 3.0, 0.1],
	["apple_tree_chance", "Trees with apples (next map)", 0.0, 1.0, 0.05],
	["mushroom_clump_max", "Mushrooms per clump (max, next map)", 1.0, 20.0, 1.0],
	["follower_detour_time", "Followers walk around water after low air (s)", 0.0, 120.0, 5.0],
	["base_procreation", "Starting procreation (new tribe)", 50.0, 1000.0, 10.0],
	["procreation_chance_at_100", "Birth chance per pair at 100", 0.0, 0.5, 0.005],
	["procreation_chance_at_200", "Birth chance per pair at 200", 0.0, 1.0, 0.005],
	["procreation_curve", "Birth curve (0 line, 1 soft cap, 2 dimin.)", 0.0, 2.0, 1.0],
	["procreation_ceiling", "Birth curve ceiling", 0.1, 1.0, 0.01],
	["stat_spread", "Stat spread, starting tribe (+/-)", 0.0, 0.5, 0.01],
	["child_stat_spread", "Stat spread, newborns (+/-)", 0.0, 0.5, 0.01],
	["tribe_soft_limit", "Tribe soft limit (0 = off)", 0.0, 60.0, 1.0],
	["tribe_limit_floor", "Birth chance at the limit", 0.0, 0.25, 0.005],
	["tribe_limit_start", "Limit eases in from (share of limit)", 0.1, 1.0, 0.05],
	["boar_groups", "Boar groups (next map)", 0.0, 40.0, 1.0],
	["iso_zoom", "Isometric zoom", 10.0, 80.0, 1.0],
	["pad_look_speed", "Controller look speed", 0.5, 8.0, 0.1],
]

const DEV_TOGGLES: Array = [
	["show_names", "Show names over heads"],
	["dev_hide_enabled", "Dev hide next to camp (next map)"],
	["dev_boars_enabled", "Respawning boars near camp (next map)"],
	["hide_labels_through_walls", "See HIDE labels through walls (next map)"],
]


func weapon_score(avg_int: float, members: int) -> float:
	return avg_int * float(members) / maxf(weapon_size_divisor, 0.01)


func weapon_chance(score: float, at_200: float, at_300: float) -> float:
	## Curve through (200, at_200) and (300, at_300). Below 200 it drops steeply. Never 0.
	if score <= 0.0 or at_200 <= 0.0:
		return 0.001
	var c: float
	if score < 200.0:
		c = at_200 * pow(score / 200.0, weapon_low_steepness)
	else:
		var ratio: float = maxf(at_300, 0.0001) / at_200
		var k: float = log(ratio) / log(1.5)
		c = at_200 * pow(score / 200.0, k)
	return clampf(c, 0.001, weapon_chance_cap)


func npc_age_gain() -> int:
	## Random whole number in the non-player range, weighted toward the low end.
	var lo: int = mini(npc_age_gain_min, npc_age_gain_max)
	var hi: int = maxi(npc_age_gain_min, npc_age_gain_max)
	var r: float = pow(randf(), npc_age_low_bias)
	return mini(lo + int(floor(r * float(hi - lo + 1))), hi)


func birth_chance(proc_a: float, proc_b: float, tribe_size: int = 0) -> float:
	var c: float
	var s: float = (proc_a + proc_b) * 0.5   # the pair's average procreation
	match procreation_curve:
		1:
			# Soft cap: 25% at 100 (with the default ceiling), climbs steadily, then settles under the ceiling.
			c = procreation_ceiling - (procreation_ceiling - procreation_chance_at_100) * exp(-procreation_soft_cap_rate * (s - 100.0))
		2:
			# Diminishing returns: ceiling x S / (S + 100); 25% at 100 with a 50% ceiling, never reaches the ceiling.
			c = procreation_ceiling * s / (s + 100.0)
		_:
			# Straight line through (both at 100 -> at_100) and (both at 200 -> at_200). No cap.
			var per_point: float = (procreation_chance_at_200 - procreation_chance_at_100) / 200.0
			c = procreation_chance_at_100 + (proc_a + proc_b - 200.0) * per_point
	if tribe_soft_limit > 0.0 and tribe_size > 0:
		# Soft tribe limit: from tribe_limit_start of the limit (15 of 25) the chance eases smoothly down to
		# tribe_limit_floor (the original 3%) at the limit, and stays there past it. Never a hard stop.
		var w: float = smoothstep(tribe_soft_limit * tribe_limit_start, tribe_soft_limit, float(tribe_size))
		c = lerpf(c, minf(c, tribe_limit_floor), w)
	return maxf(c, 0.0)
