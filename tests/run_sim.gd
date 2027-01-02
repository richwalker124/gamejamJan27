extends Node
## Plays whole games to victory with a simple scripted player, and logs each day.
## Run: godot --headless --fixed-fps 60 --path . -- --runsim --seed=1
## Bot: leads with the highest-Int caveman, walks to the nearest hide, eats food and grabs a stick or rock
## it passes (within 6 m), swings at any animal in reach, never force-wakes. No dev hide, no dev boars, 6 hides per map.

var main: Node
var t_day: float = 0.0
var t_total: float = 0.0
var think: float = 0.0
var day_log: Array = []
var stuck_days: int = 0
var events: Array = []
var last_tribe: int = 0
var done: bool = false
var max_days: int = 200
var known: Dictionary = {}     # tribe members seen so far, to count births exactly
var births_total: int = 0
var forage_time: float = 0.0   # seconds each day spent eating and hunting before going for hides
var strategy: String = "rush"


func _ready() -> void:
	Config.dev_hide_enabled = false
	Config.dev_boars_enabled = false
	Config.random_hides_per_map = 6
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--seed="):
			seed(int(str(a).substr(7)))
		if str(a).begins_with("--proc="):
			# Test only: multiply everyone's starting procreation stat (100 -> 200 or 300).
			Config.base_procreation = 100.0 * float(str(a).substr(7))
		if str(a).begins_with("--base="):
			# Test only: birth chance per pair with both parents at 100 procreation; doubles at 200 each.
			var b: float = float(str(a).substr(7))
			Config.base_procreation = 100.0
			Config.procreation_chance_at_100 = b
			Config.procreation_chance_at_200 = b * 2.0
		if str(a).begins_with("--at200="):
			# Test only: birth chance per pair with both parents at 200 (sets the slope). Must come after --base.
			Config.procreation_chance_at_200 = float(str(a).substr(8))
		if str(a).begins_with("--curve="):
			# Test only: procreation curve (soft = soft cap, dim = diminishing returns), stat back to 100.
			Config.base_procreation = 100.0
			Config.procreation_chance_at_100 = 0.25
			Config.procreation_curve = 1 if str(a).substr(8) == "soft" else 2
		if str(a).begins_with("--softlimit="):
			Config.tribe_soft_limit = float(str(a).substr(12))
		if str(a).begins_with("--forage="):
			forage_time = float(str(a).substr(9))
			strategy = "forage %ds" % int(forage_time)
	Game.new_game()
	# The HUD isn't needed headless and scans every pickup each frame; switch it off to run faster.
	if main:
		main.hud.process_mode = Node.PROCESS_MODE_DISABLED


func _pick_leader() -> void:
	var best: CavemanData = null
	for c in Game.alive_members():
		if best == null or c.intel > best.intel:
			best = c
	Game.leader = best


func _physics_process(delta: float) -> void:
	if done:
		return
	var w: World = main.world
	if w == null:
		if Game.total_hides >= Config.hides_to_win:
			_finish(true)
			return
		if Game.alive_members().is_empty():
			_finish(false)
			return
		if Game.stage_number >= max_days:
			_finish(false)
			return
		if Game.leader == null or not Game.leader.alive:
			_pick_leader()
		last_tribe = Game.alive_members().size()
		if known.is_empty():
			for c in Game.alive_members():
				known[c] = true
		main._start_stage()
		main.world.stage_succeeded.connect(_on_day_end.bind(true))
		main.world.stage_failed.connect(_on_fail)
		t_day = 0.0
		return
	t_day += delta
	t_total += delta
	if t_day > 1200.0 and not w.finished:
		var pl: Caveman = w.player
		var fs: Array = []
		for f in w.followers:
			if is_instance_valid(f):
				fs.append("%s state %d asleep %s water %s hp %d dist %dm" % [f.data.caveman_name, f.ai_state, f.asleep, f.in_water, int(f.hp), int(f.global_position.distance_to(pl.global_position))])
		var hides_left: int = 0
		for n in get_tree().get_nodes_in_group("pickups"):
			if (n as Pickup).kind == "hide":
				hides_left += 1
		events.append("day %d: no way home after 20 min, ended it by hand. player carrying %s auto %s asleep %s home %s water %s pos %s camp dist %dm; hides left %d; followers %s" % [
			Game.stage_number, pl.carrying_hide, pl.auto_return, pl.asleep, w.player_home, pl.in_water, pl.global_position.round(), int(pl.global_position.distance_to(w.camp_position)), hides_left, fs])
		stuck_days += 1
		main._on_dev_action("end_stage")
		return
	var p: Caveman = w.player
	if p == null or not is_instance_valid(p) or p.hp <= 0.0:
		return
	think -= delta
	# swing at anything in reach
	for n in get_tree().get_nodes_in_group("boars"):
		var b := n as Boar
		if b and p.global_position.distance_to(b.global_position) < Config.attack_range:
			var to: Vector3 = b.global_position - p.global_position
			to.y = 0.0
			if to.length() > 0.01:
				p.facing = to.normalized()
			p.attack()
			break
	if think > 0.0:
		return
	think = 0.3
	if p.auto_return or p.asleep:
		p.bot_target = null
		return
	if p.carrying_hide:
		p.bot_target = null   # wait for a follower to come and take it
		return
	# Forage phase: go after food within 40 m and boars within 30 m first.
	if t_day < forage_time:
		var fb: Node3D = null
		var fd: float = 1e9
		for n in get_tree().get_nodes_in_group("pickups"):
			var pk := n as Pickup
			if pk and not pk.is_queued_for_deletion() and pk.is_edible():
				var d: float = pk.global_position.distance_to(p.global_position)
				if d < 40.0 and d < fd:
					fb = pk
					fd = d
		for n in get_tree().get_nodes_in_group("boars"):
			var b := n as Boar
			if b and not b.is_lion():
				var d: float = b.global_position.distance_to(p.global_position) + 8.0
				if d < 38.0 and d < fd:
					fb = b
					fd = d
		if fb != null:
			if fb is Pickup and fd < Config.pickup_range:
				p.take_pickup(fb as Pickup)
				p.bot_target = null
			else:
				p.bot_target = fb
			return
	# something to grab close by?
	var best: Pickup = null
	var best_d: float = 1e9
	for n in get_tree().get_nodes_in_group("pickups"):
		var pk := n as Pickup
		if pk == null or pk.is_queued_for_deletion():
			continue
		var d: float = pk.global_position.distance_to(p.global_position)
		var want: bool = pk.kind == "hide" or (d < 6.0 and (pk.is_edible() or (pk.is_holdable() and p.held_kind == "")))
		if not want:
			continue
		var score: float = d if pk.kind != "hide" else d + 6.0
		if score < best_d:
			best = pk
			best_d = score
	if best == null:
		p.bot_target = null
		return
	if best.global_position.distance_to(p.global_position) < Config.pickup_range:
		p.take_pickup(best)
		p.bot_target = null
	else:
		p.bot_target = best


func _on_day_end(hides: int, ok: bool) -> void:
	call_deferred("_log_day", hides, "")


func _on_fail(cause: String) -> void:
	call_deferred("_log_day", 0, cause)


func _log_day(hides: int, cause: String) -> void:
	var members: Array[CavemanData] = Game.alive_members()
	var born_today: int = 0
	for c in members:
		if not known.has(c):
			if Game.stage_number > 0 and known.size() > 0:
				born_today += 1
			known[c] = true
	births_total += born_today
	var n: int = members.size()
	var avg := {"int": 0.0, "str": 0.0, "spd": 0.0, "lung": 0.0, "proc": 0.0, "hp": 0.0}
	for c in members:
		avg["int"] += c.intel
		avg["str"] += c.strength
		avg["spd"] += c.speed
		avg["lung"] += c.lung
		avg["proc"] += c.procreation
		avg["hp"] += c.hp_max
	if n > 0:
		for k in avg.keys():
			avg[k] = float(avg[k]) / float(n)
	var line: String = "day %d  %ds  hides %d (total %d)  born %d  tribe %d  avg int %.0f str %.1f spd %.0f lung %.0f proc %.0f hp %.0f  club %.1f%% spear %.1f%%  leader %s" % [
		Game.stage_number, int(t_day), hides, Game.total_hides, born_today, n, avg["int"], avg["str"], avg["spd"], avg["lung"], avg["proc"], avg["hp"],
		Game.club_chance() * 100.0, Game.spear_chance() * 100.0, (Game.leader.caveman_name if Game.leader else "-")]
	if cause != "":
		line += "  LEADER " + cause.to_upper()
	print("[run] " + line)
	day_log.append(line)


func _finish(won: bool) -> void:
	done = true
	var n: int = Game.alive_members().size()
	print("[run] strategy ", strategy)
	print("[run] RESULT %s after %d days, %.1f game minutes, tribe %d, hides %d, stuck days %d, births %d" % [
		"WIN" if won else "LOSS", Game.stage_number, t_total / 60.0, n, Game.total_hides, stuck_days, births_total])
	for e in events:
		print("[run] note: ", e)
	get_tree().quit()
