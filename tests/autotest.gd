extends Node
## Headless smoke test. Run: godot --headless --path . -- --autotest
## Plays a scripted few days and prints what happened, then quits. Not used in normal play.

var main: Node
var t: float = 0.0
var phase: int = 0
var days_done: int = 0


func _process(delta: float) -> void:
	t += delta
	var world: World = main.world
	match phase:
		0:
			if t > 0.5:
				print("[test] tribe: ", Game.alive_members().size(), " int ", Game.tribe_int())
				Game.leader = Game.alive_members()[0]
				Game.leader.intel = 160.0   # 3 followers
				main._start_stage()
				phase = 1
				t = 0.0
		1:
			# Walk around, jump, attack, throw
			Input.action_press("move_forward")
			if fmod(t, 1.0) < 0.05:
				Input.action_press("jump")
			else:
				Input.action_release("jump")
			if t > 3.0:
				Input.action_release("move_forward")
				var p: Caveman = world.player
				print("[test] after walk pos=", p.global_position, " floor=", p.is_on_floor(), " hp=", p.hp, " followers=", world.followers.size())
				# Go grab the dev hide.
				p.global_position = world.terrain.ground_point(world.camp_position.x + 6.0, world.camp_position.z + 5.0) + Vector3(0, 0.5, 0)
				phase = 2
				t = 0.0
		2:
			if t > 0.3:
				world.player.interact()
				print("[test] picked hide, carrying=", world.player.carrying_hide)
				phase = 3
				t = 0.0
		3:
			# Keep grabbing the dev hide whenever hands are free, until nobody is left to carry.
			var p: Caveman = world.player
			if not p.carrying_hide and not p.auto_return and fmod(t, 0.5) < 0.02:
				p.global_position = world.terrain.ground_point(world.camp_position.x + 6.0, world.camp_position.z + 5.0) + Vector3(0, 0.5, 0)
				var h: Pickup = world.nearest_pickup(p.global_position, 3.0, p)
				if h and h.kind == "hide":
					p.take_pickup(h)
			if p.auto_return:
				var states: Array = []
				for f in world.followers:
					states.append(f.ai_state)
				print("[test] auto-return started after ", snappedf(t, 0.1), "s, follower states ", states, " delivered ", world.hides_this_run)
				phase = 4
				t = 0.0
			elif t > 40.0:
				print("[test] FAIL: auto-return never started")
				phase = 4
				t = 0.0
		4:
			if world == null or t > 30.0:
				print("[test] day1 over? world=", main.world, " total hides=", Game.total_hides)
				if main.world:
					var p: Caveman = main.world.player
					print("[test] player home=", main.world.player_home, " auto=", p.auto_return, " pos=", p.global_position)
				phase = 5
				t = 0.0
		5:
			# Start day 2 and drown the leader in the lake.
			if main.world == null:
				if Game.leader == null:
					Game.leader = Game.alive_members()[0]
				main._start_stage()
			phase = 6
			t = 0.0
		6:
			if t > 1.0:
				var w: World = main.world
				var lc: Vector2 = w.terrain.lake_center
				w.player.global_position = Vector3(lc.x, w.terrain.height_at(lc.x, lc.y) + 0.5, lc.y)
				Config.drown_damage_per_sec = 60.0
				phase = 7
				t = 0.0
		7:
			if main.world == null or t > 20.0:
				print("[test] after drowning: world=", main.world, " tribe=", Game.alive_members().size(), " leader=", Game.leader)
				# Throw test on a new day.
				Game.leader = Game.alive_members()[0]
				main._start_stage()
				phase = 8
				t = 0.0
		8:
			if t > 0.5:
				var p: Caveman = main.world.player
				p.held_kind = "rock"
				p.held_dur = 20
				p.throw_held()
				p.held_kind = "stick"
				p.held_dur = 3
				p.attack()
				main.world.player.sleep = 0.0
				phase = 9
				t = 0.0
		9:
			if t > 3.0:
				print("[test] asleep=", main.world.player.asleep, " pickups=", get_tree().get_nodes_in_group("pickups").size(), " boars=", get_tree().get_nodes_in_group("boars").size())
				main._on_dev_action("end_stage")
				print("[test] done. total hides=", Game.total_hides, " day=", Game.stage_number)
				get_tree().quit()
