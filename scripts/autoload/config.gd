extends Node
## All tunable numbers live here. The dev menu (F1) edits these live.
## Distances are in meters (1 m is about 3.3 ft). Times are in seconds.

# --- Win / stage ---
var hides_to_win: int = 20
var dev_hide_enabled: bool = true
var random_hides_per_map: int = 3

# --- Day / night ---
var day_length: float = 180.0
var night_length: float = 120.0
var sleep_time_speedup: float = 2.0   # day/night runs this many times faster while the player sleeps

# --- Sleep ---
var sleep_base: float = 200.0
var sleep_drain_per_sec: float = 1.0
var sleep_regen_per_sec: float = 3.0
var force_wake_limit: float = -40.0   # at or below this you can't force-wake
var force_wake_grace: float = 15.0     # seconds you stay up after a force-wake before dozing again

# --- Stats (base values, before the +/-20% bell-curve spread) ---
var stat_spread: float = 0.20
var base_int: float = 100.0
var base_lung: float = 100.0          # 100 = 10 seconds of air
var base_str: float = 10.0            # melee damage
var base_speed: float = 100.0         # percent of walk speed / jump
var base_procreation: float = 100.0
var base_hp: float = 100.0
var age_min_start: int = 10
var age_max_start: int = 40
var age_gain_min: int = 10           # your chosen caveman, per day
var age_gain_max: int = 15
var npc_age_gain_min: int = 5        # everyone else in the tribe, per day
var npc_age_gain_max: int = 10
var npc_age_low_bias: float = 2.0    # 1 = even odds across the range; higher leans toward the low end
var age_death: int = 100
var newborn_age: int = 10

# --- Tribe growth ---
var tribe_size_min: int = 4
var tribe_size_max: int = 6
var procreation_chance_at_100: float = 0.03  # per pair, both parents at 100
var procreation_chance_at_200: float = 0.08  # per pair, both parents at 200

# --- Followers ---
var follower_int_step: float = 20.0   # one follower per this much leader Int over 100
var max_followers: int = 5

# --- Starting weapons from tribe Int (chance at 200 and at 300, smooth curve, never 0) ---
var club_chance_200: float = 0.20
var club_chance_300: float = 0.50
var spear_chance_200: float = 0.05
var spear_chance_300: float = 0.20
var weapon_chance_cap: float = 0.95

# --- Movement ---
var walk_speed: float = 6.0           # m/s at Speed 100
var jump_velocity: float = 7.0        # at Speed 100
var gravity: float = 20.0
var ground_accel: float = 30.0        # getting up to normal speed / stopping
var momentum_accel: float = 3.0       # how fast hill speed-ups / slow-downs build and fade
var air_steer: float = 2.0
var hill_effect: float = 0.20         # 20% slower uphill, 20% faster downhill
var hill_full_grade: float = 0.30     # slope (rise/run) at which the full effect applies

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

# --- Map ---
var map_half_size: float = 360.0      # 1 minute from center to edge at walk speed
var map_cell: float = 4.0
var tree_count: int = 260
var rock_cluster_count: int = 140
var rock_min_spacing: float = 9.1     # about 30 feet, usually respected
var mushroom_count: int = 160
var boar_groups: int = 14
var boar_hp: float = 30.0
var boar_speed: float = 4.0
var boar_flee_speed: float = 8.5
var boar_flee_time: float = 6.0
var tree_hp: float = 40.0

# --- Display ---
var show_names: bool = true
var iso_zoom: float = 28.0

## Sliders shown in the dev menu: [property, label, min, max, step]
const DEV_SLIDERS: Array = [
	["day_length", "Day length (s)", 20.0, 600.0, 5.0],
	["night_length", "Night length (s)", 10.0, 600.0, 5.0],
	["sleep_time_speedup", "Day/night speed while asleep", 1.0, 10.0, 0.5],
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
	["procreation_chance_at_100", "Birth chance per pair at 100", 0.0, 0.5, 0.005],
	["procreation_chance_at_200", "Birth chance per pair at 200", 0.0, 0.5, 0.005],
	["boar_groups", "Boar groups (next map)", 0.0, 40.0, 1.0],
	["iso_zoom", "Isometric zoom", 10.0, 80.0, 1.0],
]

const DEV_TOGGLES: Array = [
	["show_names", "Show names over heads"],
	["dev_hide_enabled", "Dev hide next to camp (next map)"],
]


func weapon_chance(tribe_int: float, at_200: float, at_300: float) -> float:
	## Power curve through (200, at_200) and (300, at_300). Never 0 for any Int above 0.
	if tribe_int <= 0.0 or at_200 <= 0.0:
		return 0.001
	var ratio: float = maxf(at_300, 0.0001) / at_200
	var k: float = log(ratio) / log(1.5)
	var c: float = at_200 * pow(tribe_int / 200.0, k)
	return clampf(c, 0.001, weapon_chance_cap)


func npc_age_gain() -> int:
	## Random whole number in the non-player range, weighted toward the low end.
	var lo: int = mini(npc_age_gain_min, npc_age_gain_max)
	var hi: int = maxi(npc_age_gain_min, npc_age_gain_max)
	var r: float = pow(randf(), npc_age_low_bias)
	return mini(lo + int(floor(r * float(hi - lo + 1))), hi)


func birth_chance(proc_a: float, proc_b: float) -> float:
	## Straight line through (both at 100 -> at_100) and (both at 200 -> at_200). No cap for now.
	var per_point: float = (procreation_chance_at_200 - procreation_chance_at_100) / 200.0
	var c: float = procreation_chance_at_100 + (proc_a + proc_b - 200.0) * per_point
	return maxf(c, 0.0)
