extends Node
## Player auto-run home with a hide: how fast does it go? Compares against plain sprint speed.
## Run: godot --headless --fixed-fps 60 --path . -- --returnspeed
var main: Node
var t: float = 0.0
var phase: int = 0
var peak: float = 0.0
var samples: Array = []


func _physics_process(delta: float) -> void:
	t += delta
	if phase == 0 and t > 0.3:
		Config.lion_count = 0
		Game.leader = Game.alive_members()[0]
		Game.leader.intel = 100.0   # no followers, so the run home is the player's own
		main._start_stage()
		phase = 1
		t = 0.0
		return
	if phase == 1:
		var w: World = main.world
		for n in get_tree().get_nodes_in_group("boars"):
			n.queue_free()
		# Find a dry spot 80-140 m from camp.
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for k in 400:
			var a: float = rng.randf() * TAU
			var r: float = rng.randf_range(80.0, 140.0)
			var p := Vector2(w.camp_position.x, w.camp_position.z) + Vector2(cos(a), sin(a)) * r
			if not w.terrain.is_water(p.x, p.y):
				w.player.global_position = w.terrain.ground_point(p.x, p.y) + Vector3(0, 0.5, 0)
				break
		w.player.hp = 9999.0
		w.player.carrying_hide = true
		w.player.auto_return = true
		print("[spd] start ", int(w.player.global_position.distance_to(w.camp_position)), " m from camp; walk ",
			snappedf((Config.walk_speed * w.player.data.speed / 100.0), 0.01), " sprint ", snappedf((Config.walk_speed * w.player.data.speed / 100.0) * Config.sprint_mult, 0.01),
			" target ", snappedf((Config.walk_speed * w.player.data.speed / 100.0) * Config.sprint_mult * Config.return_speed_mult, 0.01))
		phase = 2
		t = 0.0
		return
	if phase == 2:
		if main.world == null or main.world.player_home:
			print("[spd] home after ", snappedf(t, 0.1), " s, peak ", snappedf(peak, 0.01), " m/s")
			phase = 3
			get_tree().quit()
			return
		var v: Vector3 = main.world.player.velocity
		var hs: float = Vector2(v.x, v.z).length()
		peak = maxf(peak, hs)
		if fmod(t, 1.0) < delta:
			print("[spd] t=", int(t), " speed ", snappedf(hs, 0.01))
		if t > 60.0:
			print("[spd] FAIL: not home after 60 s, peak ", snappedf(peak, 0.01))
			get_tree().quit()
