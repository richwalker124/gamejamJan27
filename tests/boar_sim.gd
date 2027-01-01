extends Node
## Measures how often one follower finishes a boar it starts hunting, at several flee speeds.
## Run: godot --headless --fixed-fps 60 --path . -- --boarsim
## Setup per trial: player stands still at a random dry spot, one empty-handed follower beside him,
## one calm boar 8 m from the follower. Success = the boar dies before the follower gives up.

var main: Node
var speeds: Array = [8.5, 8.0, 7.5, 7.0, 6.5, 6.0]
var trials_per_speed: int = 40
var si: int = 0
var trial: int = 0
var wins: int = 0
var t: float = 0.0
var boar: Boar = null
var active: bool = false
var started: bool = false
var rng := RandomNumberGenerator.new()
var results: Array = []


func _ready() -> void:
	rng.seed = 12345
	Config.lion_count = 0
	Config.dev_boars_enabled = false
	Config.dev_hide_enabled = false
	Config.boar_groups = 1
	Config.mushroom_count = 0
	Config.apple_tree_chance = 0.0
	Config.sleep_drain_per_sec = 0.0
	var extra: Array = OS.get_cmdline_user_args()
	for a in extra:
		if str(a).begins_with("--speeds="):
			speeds = []
			for v in str(a).substr(9).split(","):
				speeds.append(float(v))
		if str(a).begins_with("--trials="):
			trials_per_speed = int(str(a).substr(9))


func _physics_process(delta: float) -> void:
	if not started:
		Game.leader = Game.alive_members()[0]
		Game.leader.intel = 125.0
		main._start_stage()
		started = true
		# remove the map's own boars
		for n in get_tree().get_nodes_in_group("boars"):
			n.queue_free()
		Config.boar_flee_speed = float(speeds[0])
		return
	var w: World = main.world
	if w == null or w.followers.is_empty():
		print("[sim] no follower, abort")
		get_tree().quit()
		return
	var f: Caveman = w.followers[0]
	if not active:
		_setup_trial(w, f)
		active = true
		return
	t += delta
	if OS.get_cmdline_user_args().has("--trace") and fmod(t, 0.5) < delta and is_instance_valid(boar):
		print("[trace] t=%.1f state=%d hp=%.0f dist=%.1f fspeed=%.1f boar_flee=%.1f" % [t, f.ai_state, boar.hp, f.global_position.distance_to(boar.global_position), Vector2(f.velocity.x, f.velocity.z).length(), boar.flee_timer])
	var dead: bool = not is_instance_valid(boar) or boar.is_queued_for_deletion()
	var gave_up: bool = t > 1.0 and f.ai_state == Caveman.AI.FOLLOW and f.ai_prey == null
	if dead or gave_up or t > 25.0:
		if dead:
			wins += 1
		elif is_instance_valid(boar):
			boar.queue_free()
		boar = null
		active = false
		trial += 1
		if trial >= trials_per_speed:
			var rate: float = float(wins) / float(trials_per_speed)
			results.append([speeds[si], rate])
			print("[sim] flee speed %.2f m/s: followers finished %d of %d (%.0f%%)" % [float(speeds[si]), wins, trials_per_speed, rate * 100.0])
			si += 1
			trial = 0
			wins = 0
			if si >= speeds.size():
				get_tree().quit()
				return
			Config.boar_flee_speed = float(speeds[si])


func _setup_trial(w: World, f: Caveman) -> void:
	var p: Vector3 = w.terrain.random_dry_point(w.rng, 40.0)
	w.player.global_position = p + Vector3(0, 0.5, 0)
	w.player.velocity = Vector3.ZERO
	var fp: Vector3 = w.terrain.ground_point(p.x + 3.0, p.z)
	f.global_position = fp + Vector3(0, 0.5, 0)
	f.velocity = Vector3.ZERO
	f.hspeed = 0.0
	f.ai_state = Caveman.AI.FOLLOW
	f.ai_prey = null
	f.ai_target = null
	f.ai_scan = 0.0
	f.held_kind = ""
	f.held_dur = 0
	f.hp = f.data.hp_max
	f.sleep = f.data.sleep_max
	f.asleep = false
	var a: float = rng.randf() * TAU
	var bp: Vector3 = fp + Vector3(cos(a) * 8.0, 0, sin(a) * 8.0)
	if w.terrain.is_water(bp.x, bp.z):
		bp = fp + Vector3(-cos(a) * 8.0, 0, -sin(a) * 8.0)
	w._boar_anchors[0] = bp
	w._boar_targets[0] = bp
	boar = Boar.new()
	boar.world = w
	boar.group_id = 0
	boar.position = w.terrain.ground_point(bp.x, bp.z)
	w._actors.add_child(boar)
	t = 0.0
