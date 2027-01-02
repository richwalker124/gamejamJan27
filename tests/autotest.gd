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
			if t > 1.0 and t < 2.5:
				Input.action_press("sprint")
				if fmod(t, 0.25) < 0.02:
					var hv: Vector3 = world.player.velocity
					hv.y = 0.0
					print("[test] sprint t=", snappedf(t, 0.01), " speed ", snappedf(hv.length(), 0.01))
			else:
				Input.action_release("sprint")
			if fmod(t, 1.0) < 0.05 and t < 1.0:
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
				Game.leader.intel = 160.0
				main._start_stage()
				phase = 8
				t = 0.0
		8:
			if t > 0.5:
				var p: Caveman = main.world.player
				p.held_kind = "rock"
				p.held_dur = 20
				p.throw_held()
				p.held_kind = "spear"
				p.held_dur = 30
				p.throw_held()
				print("[test] spear thrown, held now '", p.held_kind, "'")
				Config.dev_boar_respawn = 1.0
				# Kill one dev boar to check it respawns.
				var before: int = get_tree().get_nodes_in_group("boars").size()
				for b in get_tree().get_nodes_in_group("boars"):
					var boar := b as Boar
					if boar.group_id == main.world._dev_boar_group:
						boar.take_hit(999.0, Vector3.ZERO)
						break
				print("[test] boars before kill ", before)
				p.held_kind = "stick"
				p.held_dur = 3
				p.attack()
				main.world.player.sleep = 0.0
				phase = 9
				t = 0.0
		9:
			if t > 3.0 and t < 3.1:
				# Hunting: put a boar right next to a follower.
				var w: World = main.world
				if w.followers.size() > 0:
					var f: Caveman = w.followers[0]
					var b: Boar = null
					for n in get_tree().get_nodes_in_group("boars"):
						b = n as Boar
						break
					b.position = f.global_position + Vector3(2.5, 0, 0)
					b.set_meta("tracked", true)
					print("[test] boar placed near follower, boar hp ", b.hp)
					phase = 10
					t = 0.0
				else:
					print("[test] (no followers this run, skipping hunt test)")
					phase = 11
					t = 0.0
		10:
			if fmod(t, 1.0) < 0.02:
				var ff: Caveman = main.world.followers[0]
				var bb: Boar = null
				for n in get_tree().get_nodes_in_group("boars"):
					if (n as Boar).has_meta("tracked"):
						bb = n
				print("[test]   hunt t=", snappedf(t, 0.1), " state ", ff.ai_state, " held ", ff.held_kind, " boar ", (snappedf(bb.hp, 1) if bb else -1), " dist ", (snappedf(bb.global_position.distance_to(ff.global_position), 0.1) if bb else -1.0))
			if t > 8.0:
				var f: Caveman = main.world.followers[0]
				print("[test] follower state after hunt ", f.ai_state, " int ", f.data.intel)
				# Sleepy follower in the lake.
				var lc: Vector2 = main.world.terrain.lake_center
				f.global_position = Vector3(lc.x, main.world.terrain.height_at(lc.x, lc.y) + 0.5, lc.y)
				f.sleep = 10.0
				f.set_meta("start_pos", f.global_position)
				phase = 11
				t = 0.0
		11:
			if main.world.followers.size() > 0 and fmod(t, 2.0) < 0.02:
				var ff: Caveman = main.world.followers[0]
				print("[test]   sleepy t=", snappedf(t, 0.1), " pos ", ff.global_position, " in_water ", ff.in_water, " sleep ", snappedf(ff.sleep, 0.1), " state ", ff.ai_state)
			if t > 12.0:
				if main.world.followers.size() > 0:
					var f: Caveman = main.world.followers[0]
					print("[test] sleepy follower in_water=", f.in_water, " moved ", snappedf(f.global_position.distance_to(f.get_meta("start_pos", f.global_position)), 0.1), " hp ", snappedf(f.hp, 0.1), " asleep ", f.asleep)
				var apples: int = 0
				for n in get_tree().get_nodes_in_group("pickups"):
					if (n as Pickup).kind == "apple":
						apples += 1
				print("[test] apples on map ", apples, " time speed ", snappedf(main.world.time_speed, 0.01), " party asleep ", main.world.party_asleep())
				# Mountain lion next to the player.
				var w: World = main.world
				w.player.sleep = 150.0
				w.player.asleep = false
				w.player.hp = w.player.data.hp_max
				for n in get_tree().get_nodes_in_group("boars"):
					var b := n as Boar
					if b.is_lion():
						b.position = w.player.global_position + Vector3(3, 0, 0)
						b.set_meta("lion_test", true)
						print("[test] lion placed, lion hp ", snappedf(b.hp, 1))
						break
				phase = 12
				t = 0.0
		12:
			if t > 5.0:
				var w: World = main.world
				print("[test] after 5 s with lion: player hp ", snappedf(w.player.hp, 0.1), " / ", snappedf(w.player.data.hp_max, 0.1))
				# Hitstun check: hit a lion and a boar, see their stun timers.
				for n in get_tree().get_nodes_in_group("boars"):
					var b2 := n as Boar
					var before_pos: Vector3 = b2.position
					b2.take_hit(1.0, w.player.global_position, true)
					print("[test] hit ", b2.species, ": stun ", snappedf(b2.stun_timer, 0.01), " knock ", snappedf(b2.knock_vel.length(), 0.1))
					if b2.is_lion():
						break
				for n in get_tree().get_nodes_in_group("boars"):
					var b := n as Boar
					if b.has_meta("lion_test"):
						print("[test] lion target is player: ", b.target == w.player)
						b.take_hit(999.0, w.player.global_position, true)
				phase = 13
				t = 0.0
		13:
			if t > 0.5:
				var lm: int = 0
				for n in get_tree().get_nodes_in_group("pickups"):
					if (n as Pickup).kind == "lion_meat":
						lm += 1
				var before: float = main.world.player.data.strength
				main.world.player.eat("lion_meat")
				print("[test] lion meat on map ", lm, ", str ", snappedf(before, 0.1), " -> ", snappedf(main.world.player.data.strength, 0.1))
				# Water crossing: leader on one side of the lake, a follower on the other.
				var w: World = main.world
				for n in get_tree().get_nodes_in_group("boars"):
					n.queue_free()
				var lc: Vector2 = w.terrain.lake_center
				var dir: Vector2 = lc.normalized()
				var far: Vector2 = lc + dir * (w.terrain.lake_radius + 12.0)
				var near: Vector2 = lc - dir * (w.terrain.lake_radius + 12.0)
				for k in 20:
					if not w.terrain.is_water(far.x, far.y):
						break
					far += dir * 6.0
				for k in 20:
					if not w.terrain.is_water(near.x, near.y):
						break
					near -= dir * 6.0
				w.player.global_position = w.terrain.ground_point(far.x, far.y) + Vector3(0, 0.5, 0)
				w.player.hp = 9999.0   # keep the leader alive for this check
				w.player.sleep = 200.0
				w.player.asleep = false
				if w.followers.size() > 0:
					var f: Caveman = w.followers[0]
					f.global_position = w.terrain.ground_point(near.x, near.y) + Vector3(0, 0.5, 0)
					f.sleep = 200.0
					f.asleep = false
					f.hp = f.data.hp_max
					f.ai_state = Caveman.AI.FOLLOW
					print("[test] water crossing start: follower ", snappedf(f.global_position.distance_to(w.player.global_position), 0.1), " m from leader, lake radius ", snappedf(w.terrain.lake_radius, 1))
				phase = 14
				t = 0.0
		14:
			if main.world == null:
				print("[test]   cross: the day ended (leader died?)")
				phase = 15
				return
			if main.world.followers.size() > 0 and fmod(t, 1.0) < 0.017:
				var ff: Caveman = main.world.followers[0]
				print("[test]   cross t=%.0f dist=%.0f y=%.1f water=%s hp=%.0f air=%.1f state=%d straight=%.1f deepcache=%s under=%s" % [t, ff.global_position.distance_to(main.world.player.global_position), ff.global_position.y, ff.in_water, ff.hp, ff.air, ff.ai_state, ff._straight_timer, ff._deep_check_result, ff.head_under])
			elif main.world.followers.is_empty() and fmod(t, 3.0) < 0.017:
				print("[test]   cross t=%.0f no followers left (drowned?)" % t)
			if t > 90.0 and main.world.followers.size() > 0:
				var f: Caveman = main.world.followers[0]
				print("[test] after 90 s: follower ", snappedf(f.global_position.distance_to(main.world.player.global_position), 0.1), " m from leader, hp ", snappedf(f.hp, 0.1), " in_water ", f.in_water)
				phase = 15
				t = 0.0
			elif t > 90.0:
				phase = 15
		15:
			if t > 0.1 and main.world == null:
				get_tree().quit()
				return
			if t > 0.1:
				print("[test] weapon score ", Game.weapon_score(), " club ", Game.club_chance(), " spear ", Game.spear_chance())
				print("[test] asleep=", main.world.player.asleep, " pickups=", get_tree().get_nodes_in_group("pickups").size(), " boars=", get_tree().get_nodes_in_group("boars").size())
				main._on_dev_action("end_stage")
				print("[test] done. total hides=", Game.total_hides, " day=", Game.stage_number)
				get_tree().quit()
