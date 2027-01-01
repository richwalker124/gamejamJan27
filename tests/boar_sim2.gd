extends Node
## More game-like hunt sim: the player keeps walking, one follower in formation, a group of 4 boars
## off to the side ahead. Counts each hunt the follower starts and whether its boar dies.
## Run: godot --headless --fixed-fps 60 --path . -- --boarsim2 --speeds=8.5,7.5 --trials=40

var main: Node
var speeds: Array = [8.5, 8.0, 7.5, 7.0, 6.5, 6.0]
var trials_per_speed: int = 40
var si: int = 0
var trial: int = 0
var hunts: int = 0
var kills: int = 0
var t: float = 0.0
var active: bool = false
var started: bool = false
var rng := RandomNumberGenerator.new()
var prey_ref: WeakRef = null
var was_hunting: bool = false
var _fresh: bool = false
var sim_trial_len: float = 15.0


func _ready() -> void:
	rng.seed = 777
	Config.lion_count = 0
	Config.dev_boars_enabled = false
	Config.dev_hide_enabled = false
	Config.boar_groups = 1
	Config.mushroom_count = 0
	Config.apple_tree_chance = 0.0
	Config.sleep_drain_per_sec = 0.0
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--speeds="):
			speeds = []
			for v in str(a).substr(9).split(","):
				speeds.append(float(v))
		if str(a).begins_with("--hunt="):
			Config.follower_hunt_speed = float(str(a).substr(7))
		if str(a).begins_with("--trials="):
			trials_per_speed = int(str(a).substr(9))


func _physics_process(delta: float) -> void:
	if not started:
		Game.leader = Game.alive_members()[0]
		Game.leader.intel = 125.0
		Game.leader.speed = 100.0
		main._start_stage()
		started = true
		for ff in main.world.followers:
			ff.data.speed = 100.0
			ff.data.strength = 10.0
		for n in get_tree().get_nodes_in_group("boars"):
			n.queue_free()
		Config.boar_flee_speed = float(speeds[0])
		return
	if not active and trial > 0 and trial % 5 == 0 and not _fresh:
		print("[sim2]   map done at trial ", trial, ": hunts ", hunts, " kills ", kills, " frames ", Engine.get_physics_frames())
		# New map every 10 trials so one odd map doesn't skew the result.
		main._end_world()
		Game.stage_number = 0
		main._start_stage()
		for ff in main.world.followers:
			ff.data.speed = 100.0
			ff.data.strength = 10.0
		for n in get_tree().get_nodes_in_group("boars"):
			n.queue_free()
		_fresh = true
		return
	var w: World = main.world
	if w == null or w.followers.is_empty():
		return
	var f: Caveman = w.followers[0]
	if not active:
		_fresh = false
		_setup(w, f)
		active = true
		return
	t += delta
	Input.action_press("move_forward")
	var hunting: bool = f.ai_state == Caveman.AI.HUNT
	if hunting and not was_hunting:
		hunts += 1
		prey_ref = weakref(f.ai_prey)
	if was_hunting and not hunting:
		var p: Object = prey_ref.get_ref() if prey_ref else null
		if p == null or (p as Node).is_queued_for_deletion():
			kills += 1
	was_hunting = hunting
	if t > sim_trial_len:
		Input.action_release("move_forward")
		for n in get_tree().get_nodes_in_group("boars"):
			n.queue_free()
		active = false
		trial += 1
		if trial >= trials_per_speed:
			var rate: float = float(kills) / maxf(float(hunts), 1.0)
			print("[sim2] chase x%.2f flee %.2f m/s: %d hunts, %d kills (%.0f%%)" % [Config.follower_hunt_speed, float(speeds[si]), hunts, kills, rate * 100.0])
			si += 1
			trial = 0
			hunts = 0
			kills = 0
			if si >= speeds.size():
				get_tree().quit()
				return
			Config.boar_flee_speed = float(speeds[si])


func _setup(w: World, f: Caveman) -> void:
	var p: Vector3 = w.terrain.random_dry_point(w.rng, 60.0)
	w.tp_yaw = rng.randf() * TAU
	w.player.global_position = p + Vector3(0, 0.5, 0)
	w.player.velocity = Vector3.ZERO
	w.player.hspeed = 0.0
	var yaw: float = w.tp_yaw
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	w.player.facing = fwd
	var fp: Vector3 = w.terrain.ground_point(p.x - fwd.x * 2.0 + side.x * 2.8, p.z - fwd.z * 2.0 + side.z * 2.8)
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
	var sgn: float = 1.0 if rng.randf() < 0.5 else -1.0
	var anchor: Vector3 = p + fwd * rng.randf_range(15.0, 30.0) + side * sgn * rng.randf_range(4.0, 10.0)
	w._boar_anchors[0] = w.terrain.ground_point(anchor.x, anchor.z)
	w._boar_targets[0] = w._boar_anchors[0]
	for k in 4:
		w._spawn_boar(0, w._boar_anchors[0])
	was_hunting = false
	t = 0.0
