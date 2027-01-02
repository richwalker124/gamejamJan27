extends Node
## A follower carrying a hide on the far side of the lake from camp: does it get home?
## Run: godot --headless --fixed-fps 60 --path . -- --returntest
var main: Node
var t: float = 0.0
var phase: int = 0
var f: Caveman


func _physics_process(delta: float) -> void:
	t += delta
	if phase == 0 and t > 0.3:
		Config.lion_count = 0
		Game.leader = Game.alive_members()[0]
		Game.leader.intel = 125.0
		main._start_stage()
		phase = 1
		t = 0.0
		return
	if phase == 1:
		var w: World = main.world
		for n in get_tree().get_nodes_in_group("boars"):
			n.queue_free()
		f = w.followers[0]
		var lc: Vector2 = w.terrain.lake_center
		var dir: Vector2 = lc.normalized()
		var p: Vector2 = lc + dir * (w.terrain.lake_radius + 12.0)
		for k in 30:
			if not w.terrain.is_water(p.x, p.y):
				break
			p += dir * 6.0
		f.global_position = w.terrain.ground_point(p.x, p.y) + Vector3(0, 0.5, 0)
		f.carrying_hide = true
		f.ai_state = Caveman.AI.RETURN
		w.player.global_position = w.camp_position + Vector3(0, 0.5, 0)
		w.player.hp = 9999.0
		print("[ret] start ", int(f.global_position.distance_to(w.camp_position)), " m from camp, lake r ", int(w.terrain.lake_radius), " depth scale ?")
		phase = 2
		t = 0.0
		return
	if phase == 2:
		var w: World = main.world
		if not is_instance_valid(f) or f.dead:
			print("[ret] follower died at t=", int(t))
			get_tree().quit()
			return
		if fmod(t, 5.0) < delta:
			print("[ret] t=%d camp %dm water %s head_under %s air %.1f hp %d detour %.0f state %d" % [int(t), int(f.global_position.distance_to(w.camp_position)), f.in_water, f.head_under, f.air, int(f.hp), f.detour_timer, f.ai_state])
		if f.ai_state == Caveman.AI.DONE:
			print("[ret] HOME at t=", int(t))
			get_tree().quit()
		elif t > 240.0:
			print("[ret] NOT HOME after 240 s")
			get_tree().quit()
