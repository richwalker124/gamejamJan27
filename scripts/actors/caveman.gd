class_name Caveman
extends CharacterBody3D
## The player's caveman and the tribesmen who follow him. Same body, different brain.

signal died(who: Caveman)
signal arrived_home(who: Caveman)

enum AI { FOLLOW, FETCH_ITEM, GRAB_HIDE, RETURN, DONE, HUNT }

var data: CavemanData
var world: Node = null
var is_player: bool = false
var follower_slot: int = 0

var hp: float = 100.0
var air: float = 10.0
var sleep: float = 200.0
var asleep: bool = false
var exhausted: bool = false     # fell asleep at or below the force-wake limit
var wake_grace: float = 0.0

var held_kind: String = ""
var held_dur: int = 0
var carrying_hide: bool = false
var auto_return: bool = false    # player with a hide and no free carrier runs home by himself
var home: bool = false
var death_cause: String = "drowned"
var dead: bool = false

var ai_state: int = AI.FOLLOW
var ai_target: Pickup = null
var ai_scan: float = 0.0
var ai_prey: Boar = null
var ai_hunt_time: float = 0.0

var facing: Vector3 = Vector3.FORWARD
var move_dir: Vector3 = Vector3.FORWARD
var hspeed: float = 0.0
var attack_timer: float = 0.0
var in_water: bool = false
var sprinting: bool = false
var bot_target: Node3D = null   # testing only: a scripted player walks here instead of reading input
var stun_timer: float = 0.0
var detour_timer: float = 0.0   # set after nearly drowning: walk around water for a while
var _detour_sign: float = 1.0
var _eyed_item: Pickup = null
var _eyed_time: float = 0.0
var _deep_check_timer: float = 0.0
var _prog_best: float = 1e9      # closest we've been to the current goal (for the "am I getting anywhere" check)
var _prog_timer: float = 0.0
var _straight_timer: float = 0.0 # forced straight-line walking after a detour stopped making progress
var _deep_check_result: bool = false
var knock_vel: Vector3 = Vector3.ZERO
var head_under: bool = false

# AI helpers
var _stuck_timer: float = 0.0
var _stuck_check_pos: Vector3 = Vector3.ZERO
var _sidestep: float = 0.0
var _sidestep_sign: float = 1.0

# Visuals
var _visual: Node3D
var _label: Label3D
var _zzz: Label3D
var _held_mesh: Node3D = null
var _held_mesh_kind: String = ""
var _hide_mesh: MeshInstance3D
var _swing: float = 0.0

const BODY_HEIGHT: float = 1.8
const HEAD_HEIGHT: float = 1.55
const CAMP_REACH: float = 7.0


func setup(d: CavemanData, w: Node, player: bool) -> void:
	data = d
	world = w
	is_player = player
	hp = d.hp_max
	air = d.air_seconds()
	sleep = d.sleep_max


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	# Any hill can be climbed (just slowly); only near-vertical things like tree trunks block.
	floor_max_angle = deg_to_rad(85.0)
	floor_snap_length = 0.7
	floor_constant_speed = true
	var cs := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = BODY_HEIGHT
	cs.shape = shape
	cs.position.y = BODY_HEIGHT * 0.5
	add_child(cs)

	_visual = Node3D.new()
	add_child(_visual)
	var body := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.4
	var h: float = BODY_HEIGHT if data.gender == CavemanData.Gender.MALE else BODY_HEIGHT * 0.92
	cm.height = h
	body.mesh = cm
	body.position.y = h * 0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = data.color
	body.material_override = mat
	_visual.add_child(body)
	# A little nose so you can see which way he faces.
	var nose := MeshInstance3D.new()
	var nm := BoxMesh.new()
	nm.size = Vector3(0.14, 0.12, 0.2)
	nose.mesh = nm
	nose.position = Vector3(0, h - 0.35, -0.42)
	var nose_mat := StandardMaterial3D.new()
	nose_mat.albedo_color = data.color.darkened(0.3)
	nose.material_override = nose_mat
	_visual.add_child(nose)
	# Hair: women get a bun on top, men a beard-ish band.
	var hair := MeshInstance3D.new()
	var hair_mat := StandardMaterial3D.new()
	hair_mat.albedo_color = Color(0.15, 0.1, 0.06)
	if data.gender == CavemanData.Gender.FEMALE:
		var hm := SphereMesh.new()
		hm.radius = 0.2
		hm.height = 0.35
		hair.mesh = hm
		hair.position = Vector3(0, h + 0.05, 0.12)
	else:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.5, 0.18, 0.2)
		hair.mesh = bm
		hair.position = Vector3(0, h - 0.6, -0.3)
	hair.material_override = hair_mat
	_visual.add_child(hair)

	_hide_mesh = Pickup.build_mesh("hide")
	_hide_mesh.position = Vector3(0, 1.1, 0.5)
	_hide_mesh.rotation_degrees = Vector3(80, 0, 0)
	_hide_mesh.visible = false
	_visual.add_child(_hide_mesh)

	_label = Label3D.new()
	_label.text = data.caveman_name
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position.y = BODY_HEIGHT + 0.55
	_label.font_size = 40 if is_player else 30
	_label.pixel_size = 0.01
	_label.outline_size = 10
	_label.no_depth_test = true
	_label.modulate = Color(1, 1, 0.7) if is_player else Color(1, 1, 1)
	add_child(_label)

	_zzz = Label3D.new()
	_zzz.text = "Zzz"
	_zzz.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_zzz.position = Vector3(0.5, BODY_HEIGHT + 0.1, 0)
	_zzz.font_size = 36
	_zzz.outline_size = 8
	_zzz.modulate = Color(0.7, 0.8, 1.0)
	_zzz.visible = false
	add_child(_zzz)


# ------------------------------------------------------------------ main loop

func _physics_process(delta: float) -> void:
	if world == null or dead:
		return
	var terrain: Terrain = world.terrain
	in_water = global_position.y < Config.water_level - 0.2
	head_under = global_position.y + HEAD_HEIGHT < Config.water_level

	_update_sleep(delta)
	_update_air(delta)
	if hp <= 0.0:
		_die()
		return
	attack_timer -= delta
	detour_timer -= delta

	var want_dir := Vector3.ZERO
	var want_jump: bool = false
	var speed_mult: float = 1.0
	sprinting = false
	var stunned: bool = stun_timer > 0.0
	if stunned:
		stun_timer -= delta
	if not asleep and not stunned:
		if is_player:
			if auto_return:
				want_dir = _steer_toward(world.camp_position)
				want_jump = _check_stuck(delta, want_dir)
			elif bot_target != null and is_instance_valid(bot_target):
				want_dir = _steer_toward(bot_target.global_position)
				want_jump = _check_stuck(delta, want_dir)
			else:
				want_dir = _player_input_dir()
				want_jump = Input.is_action_just_pressed("jump")
			sprinting = Input.is_action_pressed("sprint")
			if sprinting:
				speed_mult = Config.sprint_mult
			if auto_return:
				# Running home with a hide: faster than a sprint, to stay ahead of predators.
				sprinting = true
				speed_mult = Config.sprint_mult * Config.return_speed_mult
		else:
			var r: Array = _ai_think(delta)
			want_dir = r[0]
			speed_mult = r[1]
			want_jump = _check_stuck(delta, want_dir)
			# Underwater, hopping along the bottom is faster than walking (and gets a breath sooner).
			if in_water and want_dir.length() > 0.3:
				want_jump = true
	elif is_player and Input.is_action_just_pressed("jump"):
		try_force_wake()

	_move(delta, terrain, want_dir, want_jump, speed_mult)

	if is_player and not asleep and not auto_return and not stunned:
		if Input.is_action_just_pressed("attack"):
			attack()
		if Input.is_action_just_pressed("throw"):
			throw_held()
		if Input.is_action_just_pressed("interact"):
			interact()

	if (is_player and auto_return) or (not is_player and ai_state == AI.RETURN):
		if _flat_dist(world.camp_position) < CAMP_REACH and not home:
			home = true
			arrived_home.emit(self)

	_update_visuals(delta)


func _player_input_dir() -> Vector3:
	var x: float = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var y: float = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	var v := Vector2(x, y)
	if v.length() > 1.0:
		v = v.normalized()
	var yaw: float = world.camera_yaw()
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	return right * v.x - fwd * v.y


func _move(delta: float, terrain: Terrain, want_dir: Vector3, want_jump: bool, speed_mult: float) -> void:
	var base: float = Config.walk_speed * data.speed / 100.0
	var nominal: float = base * (Config.water_move_mult if in_water else 1.0)
	var on_floor: bool = is_on_floor()
	var has_input: bool = want_dir.length() > 0.05

	var target: float = 0.0
	if has_input:
		var dir := want_dir.normalized()
		var mult: float = speed_mult
		if on_floor and not in_water:
			var grad: Vector2 = terrain.gradient_at(global_position.x, global_position.z)
			var grade: float = grad.dot(Vector2(dir.x, dir.z))
			mult *= 1.0 - Config.hill_effect * clampf(grade / Config.hill_full_grade, -1.0, 1.0)
			if grade > Config.steep_grade:
				# Very steep: slow scramble, down to steep_min_mult on a near-cliff.
				var t: float = clampf((grade - Config.steep_grade) / 1.4, 0.0, 1.0)
				mult *= lerpf(1.0, Config.steep_min_mult / (1.0 - Config.hill_effect), t)
		target = nominal * mult * minf(want_dir.length(), 1.0)

	if on_floor:
		if has_input:
			move_dir = want_dir.normalized()
			var momentum: bool = hspeed >= nominal * 0.7 and target >= nominal * 0.7
			var rate: float = Config.momentum_accel if momentum else Config.ground_accel
			if momentum and target > hspeed and target > nominal * 1.25:
				rate = Config.sprint_accel   # sprinting builds up rather than snapping to full speed
			hspeed = move_toward(hspeed, target, rate * delta)
		else:
			hspeed = move_toward(hspeed, 0.0, Config.ground_accel * delta)
	else:
		# In the air you keep your speed (momentum carries through jumps) and can steer a little.
		if has_input:
			move_dir = move_dir.lerp(want_dir.normalized(), clampf(Config.air_steer * delta, 0.0, 1.0)).normalized()
		if in_water:
			hspeed = move_toward(hspeed, maxf(target, nominal * 0.3), 2.0 * delta)

	if asleep:
		hspeed = move_toward(hspeed, 0.0, Config.ground_accel * delta)

	var vy: float = velocity.y
	if on_floor:
		vy = minf(vy, 0.0)
		if want_jump and not asleep:
			var jv: float = Config.jump_velocity * data.speed / 100.0
			if in_water:
				jv *= Config.water_jump_mult
				# One push per hop, capped so repeated hops can't stack into a speed boost.
				hspeed = maxf(hspeed, nominal * Config.water_jump_push)
				hspeed = minf(hspeed, maxf(target, nominal) * Config.water_jump_push)
			vy = jv
	else:
		if in_water:
			vy -= Config.water_gravity * delta
			vy = maxf(vy, -Config.water_sink_speed)
		else:
			vy -= Config.gravity * delta

	velocity = move_dir * hspeed + Vector3.UP * vy + knock_vel
	knock_vel *= exp(-Config.knockback_damping * delta)
	if hspeed > 0.3:
		facing = move_dir
	move_and_slide()

	# Keep inside the map and never under the ground.
	var p: Vector3 = terrain.clamp_to_map(global_position)
	var gy: float = terrain.height_at(p.x, p.z)
	if p.y < gy - 1.5:
		p.y = gy + 0.2
		velocity.y = 0.0
	if p != global_position:
		global_position = p


func take_damage(amount: float, cause: String, from_pos: Vector3 = Vector3.INF) -> void:
	if hp <= 0.0:
		return
	hp -= amount
	stun_timer = Config.player_hitstun
	if from_pos != Vector3.INF:
		var away: Vector3 = global_position - from_pos
		away.y = 0.0
		if away.length() > 0.01:
			knock_vel = away.normalized() * Config.player_knockback
	if asleep and not exhausted:
		_wake()   # getting mauled wakes you up
	if is_player and world:
		world.toast("Ouch! -%d HP" % roundi(amount))
	if hp <= 0.0:
		death_cause = cause
		_die()


func _die() -> void:
	## Dying from any cause. (Before v0.1.5, a death from a lion's hit never reported itself, so the
	## day could hang with a dead caveman still counted as carrying a hide.)
	if dead:
		return
	dead = true
	died.emit(self)


func _update_air(delta: float) -> void:
	var max_air: float = data.air_seconds()
	if head_under:
		air -= delta
		if air <= 0.0:
			air = 0.0
			hp -= Config.drown_damage_per_sec * delta
			if hp <= 0.0:
				death_cause = "drowned"
	else:
		air = minf(max_air, air + Config.air_refill_per_sec * delta)


func _update_sleep(delta: float) -> void:
	if asleep:
		sleep += Config.sleep_regen_per_sec * delta
		if sleep >= data.sleep_max:
			sleep = data.sleep_max
			_wake()
	else:
		sleep -= Config.sleep_drain_per_sec * delta
		wake_grace -= delta
		# A follower still in the water holds off sleeping (down to the force-wake limit) while it swims out.
		var holding_off: bool = not is_player and in_water and sleep > Config.force_wake_limit
		if sleep <= 0.0 and wake_grace <= 0.0 and not holding_off:
			asleep = true
			exhausted = sleep <= Config.force_wake_limit


func try_force_wake() -> void:
	if asleep and not exhausted and sleep > Config.force_wake_limit:
		_wake()
		wake_grace = Config.force_wake_grace


func _wake() -> void:
	asleep = false
	exhausted = false


# ------------------------------------------------------------------ actions

func damage() -> float:
	return data.strength + Pickup.damage_bonus(held_kind)


func attack() -> void:
	if attack_timer > 0.0:
		return
	attack_timer = Config.attack_cooldown
	_swing = 0.2
	var best: Node3D = null
	var best_d: float = 1e9
	for b in get_tree().get_nodes_in_group("boars"):
		var boar := b as Boar
		if boar == null:
			continue
		var to: Vector3 = boar.global_position - global_position
		to.y = 0.0
		var d: float = to.length()
		if d < Config.attack_range + 0.4 and d < best_d and (d < 0.8 or facing.dot(to.normalized()) > 0.35):
			best = boar
			best_d = d
	if best == null:
		for t in get_tree().get_nodes_in_group("trees"):
			var tree := t as TreeProp
			if tree == null:
				continue
			var to: Vector3 = tree.global_position - global_position
			to.y = 0.0
			var d: float = to.length()
			if d < Config.attack_range + 0.3 and d < best_d and facing.dot(to.normalized()) > 0.35:
				best = tree
				best_d = d
	if best == null:
		return
	if best is Boar:
		(best as Boar).take_hit(damage(), global_position, is_player)
	elif best is TreeProp:
		(best as TreeProp).take_hit(damage())
	_use_held()


func _use_held() -> void:
	if held_kind == "":
		return
	held_dur -= 1
	if held_dur <= 0:
		if is_player and world:
			world.toast("Your %s broke!" % held_kind)
		held_kind = ""
		held_dur = 0


func can_throw() -> bool:
	return held_kind == "stick" or held_kind == "rock" or held_kind == "spear"


func throw_held() -> void:
	if not can_throw():
		return
	var p := Projectile.new()
	p.world = world
	p.kind = held_kind
	p.durability = held_dur
	p.damage = damage()
	p.thrower = self
	world.add_projectile(p)
	p.launch(global_position + Vector3(0, 1.4, 0) + facing * 0.5, facing)
	held_kind = ""
	held_dur = 0


func interact() -> void:
	var p: Pickup = world.nearest_pickup(global_position, Config.pickup_range, self)
	if p == null:
		return
	take_pickup(p)


func take_pickup(p: Pickup) -> void:
	if p.is_edible():
		eat(p.kind)
		world.remove_pickup(p)
	elif p.is_holdable():
		if held_kind != "":
			world.spawn_pickup(held_kind, world.terrain.ground_point(global_position.x, global_position.z), held_dur)
		held_kind = p.kind
		held_dur = p.durability
		world.remove_pickup(p)
	elif p.kind == "hide":
		if carrying_hide:
			if is_player:
				world.toast("You're already carrying a hide.")
			return
		world.player_took_hide(self, p)


func eat(kind: String) -> void:
	if kind == "mushroom":
		data.speed += Config.mushroom_speed
		data.procreation += Config.mushroom_procreation
		data.hp_max += Config.mushroom_hp
		hp += Config.mushroom_hp
		data.lung += Config.mushroom_lung
	elif kind == "lion_meat":
		var g: float = Config.lion_meat_all_stats
		data.intel += g
		data.lung += g
		data.strength += g
		data.speed += g
		data.procreation += g
		data.hp_max += g
		hp += g
	elif kind == "apple":
		data.intel += Config.apple_int
	elif kind == "meat":
		data.strength += Config.meat_str
		data.hp_max += Config.meat_hp
		hp += Config.meat_hp
		data.speed += Config.meat_speed
		data.intel += Config.meat_int
		data.procreation += Config.meat_procreation
	hp = minf(hp, data.hp_max)
	if is_player and world:
		world.toast("Ate %s." % kind)


# ------------------------------------------------------------------ follower brain

func _ai_think(delta: float) -> Array:
	var player: Caveman = world.player
	# In the water, only head for shore when nearly asleep (8% sleep) or running out of air.
	if in_water and ai_state != AI.DONE:
		var sleepy: bool = sleep <= data.sleep_max * Config.sleepy_fraction
		var air_low: bool = air <= data.air_seconds() * Config.follower_air_fraction
		if air_low:
			if detour_timer <= 0.0:
				_detour_sign = 1.0 if randf() < 0.5 else -1.0   # pick a side of the lake and stick to it
			detour_timer = Config.follower_detour_time
		if sleepy or air_low:
			var goal: Vector3 = world.camp_position
			if ai_state != AI.RETURN and player and is_instance_valid(player):
				goal = player.global_position
			var dry: Vector3 = world.dry_land_near(global_position, goal)
			return [_steer_toward(dry), 1.2]
	match ai_state:
		AI.DONE:
			return [Vector3.ZERO, 1.0]
		AI.RETURN:
			# Carrying a hide home: run at plain sprint speed (the player's own run home is faster).
			return [_steer_toward(world.camp_position), Config.sprint_mult]
		AI.GRAB_HIDE:
			if player == null or not is_instance_valid(player) or not player.carrying_hide:
				ai_state = AI.FOLLOW
				return [Vector3.ZERO, 1.0]
			if _flat_dist(player.global_position) < 1.8:
				player.carrying_hide = false
				carrying_hide = true
				ai_state = AI.RETURN
				world.toast("%s takes the hide back to camp." % data.caveman_name)
				return [Vector3.ZERO, 1.0]
			return [_steer_toward(player.global_position), 1.35]
		AI.HUNT:
			ai_hunt_time += delta
			if ai_prey == null or not is_instance_valid(ai_prey) or ai_prey.is_queued_for_deletion() \
					or ai_hunt_time > Config.follower_hunt_give_up \
					or (player and player.global_position.distance_to(ai_prey.global_position) > 40.0):
				ai_prey = null
				ai_state = AI.FOLLOW
				ai_scan = 1.0   # short breather before looking again (the meat gets picked up by the item scan)
				return [Vector3.ZERO, 1.0]
			var to: Vector3 = ai_prey.global_position - global_position
			to.y = 0.0
			var d: float = to.length()
			if d > 0.1:
				facing = to / d
			if d < Config.attack_range:
				attack()
			elif can_throw() and d < Config.throw_distance and d > 4.0 and attack_timer <= 0.0:
				attack_timer = Config.attack_cooldown
				throw_held()
			return [_steer_toward(ai_prey.global_position), Config.follower_hunt_speed]
		AI.FETCH_ITEM:
			if ai_target == null or not is_instance_valid(ai_target) or ai_target.is_queued_for_deletion():
				ai_target = null
				ai_state = AI.FOLLOW
				return [Vector3.ZERO, 1.0]
			if player and _flat_dist(player.global_position) > 28.0:
				ai_target.claimed_by = null
				ai_target = null
				ai_state = AI.FOLLOW
				return [Vector3.ZERO, 1.0]
			if _flat_dist(ai_target.global_position) < 1.5:
				var t: Pickup = ai_target
				ai_target = null
				ai_state = AI.FOLLOW
				if t.is_holdable() and held_kind != "":
					t.claimed_by = null
				else:
					take_pickup(t)
				return [Vector3.ZERO, 1.0]
			return [_steer_toward(ai_target.global_position), 1.1]
		_:
			# FOLLOW: stay in a loose fan behind the leader, grab snacks and sticks nearby.
			if player == null or not is_instance_valid(player):
				return [Vector3.ZERO, 1.0]
			ai_scan -= delta
			if ai_scan <= 0.0:
				ai_scan = 0.5
				var p: Pickup = world.find_follower_item(self)
				# Give the player first pick: a follower only goes for an item after eyeing it for a moment,
				# and leaves alone anything right next to the player.
				if p != _eyed_item:
					_eyed_item = p
					_eyed_time = 0.0
				elif p:
					_eyed_time += 0.5
				if p and _eyed_time >= Config.follower_pickup_delay \
						and p.global_position.distance_to(player.global_position) > Config.player_grab_zone:
					p.claimed_by = self
					ai_target = p
					ai_state = AI.FETCH_ITEM
					_eyed_item = null
					return [Vector3.ZERO, 1.0]
				var prey: Boar = world.find_follower_prey(self)
				if prey and sleep > data.sleep_max * Config.sleepy_fraction:
					ai_prey = prey
					ai_hunt_time = 0.0
					ai_state = AI.HUNT
					return [Vector3.ZERO, 1.0]
			var back: Vector3 = -player.facing
			var side := Vector3(-back.z, 0, back.x)
			var row: int = follower_slot / 2 + 1
			var col: float = -1.0 if follower_slot % 2 == 0 else 1.0
			# Fan out to the sides so they don't stand between the camera and the leader.
			var slot: Vector3 = player.global_position + back * (1.2 * float(row)) + side * col * (2.8 + float(row - 1) * 1.4)
			var d: float = _flat_dist(slot)
			if d < 1.2:
				return [Vector3.ZERO, 1.0]
			var boost: float = 1.0
			if d > 10.0:
				boost = maxf(1.4, Config.sprint_mult * 1.05)
			elif d > 4.0:
				boost = 1.15
			if player.sprinting and d > 3.0:
				boost = maxf(boost, Config.sprint_mult * 1.05)
			return [_steer_toward(slot) * clampf(d / 3.0, 0.3, 1.0), boost]


func _flat_dist(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()


func _steer_toward(target: Vector3) -> Vector3:
	var to := Vector3(target.x - global_position.x, 0, target.z - global_position.z)
	if to.length() < 0.1:
		return Vector3.ZERO
	var dir: Vector3 = to.normalized()
	if _sidestep > 0.0:
		dir = dir.rotated(Vector3.UP, _sidestep_sign * PI * 0.5)
	# Watchdog: if a detour hasn't brought us closer in 20 s, try the other side; after that, walk straight.
	var dist_now: float = to.length()
	var dt: float = get_physics_process_delta_time()
	_straight_timer -= dt
	if dist_now < _prog_best - 3.0 or dist_now > _prog_best + 60.0:
		_prog_best = dist_now
		_prog_timer = 0.0
	else:
		_prog_timer += dt
		if _prog_timer > 20.0:
			_prog_timer = 0.0
			_prog_best = dist_now
			if _straight_timer < -30.0:
				_detour_sign = -_detour_sign
				_straight_timer = 0.0
			else:
				_straight_timer = 20.0
	# Normally straight through water. Walk around it instead when the deep part ahead is longer than
	# one breath can cover, or for a while after nearly drowning.
	# (Judged by the ground under us, not by whether the head is under: hopping in the shallows dips it.)
	if _straight_timer <= 0.0 and not _is_deep(global_position) and (not is_player or auto_return or bot_target != null):
		var look: float = 5.0
		var ahead: Vector3 = global_position + dir * look
		if _is_deep(ahead) and (detour_timer > 0.0 or _deep_water_too_long(dir, target)):
			for a in [0.5, 1.0, 1.5, 2.0, 2.5, -0.5, -1.0, -1.5, -2.0, -2.5]:
				var d2: Vector3 = dir.rotated(Vector3.UP, float(a) * _detour_sign)
				var p2: Vector3 = global_position + d2 * look
				if not _is_deep(p2):
					return d2
	# Cavemen walk straight through water (slowly, hopping along the bottom) rather than around it.
	return dir


func _is_deep(p: Vector3) -> bool:
	## Water deep enough to be over a caveman's head.
	return world.terrain.height_at(p.x, p.z) < Config.water_level - HEAD_HEIGHT


func _deep_water_too_long(dir: Vector3, target: Vector3) -> bool:
	## Looks along the way ahead for water too deep to breathe in, and compares its length with how far
	## one breath gets you (hopping along the bottom). Cached for a second.
	_deep_check_timer -= get_physics_process_delta_time()
	if _deep_check_timer > 0.0:
		return _deep_check_result
	_deep_check_timer = 1.0
	var total: float = Vector2(target.x - global_position.x, target.z - global_position.z).length()
	var step: float = 4.0
	var run: float = 0.0
	var longest: float = 0.0
	var d: float = step
	while d < minf(total, 300.0):
		var p: Vector3 = global_position + dir * d
		if _is_deep(p):
			run += step
			longest = maxf(longest, run)
		else:
			run = 0.0
		d += step
	var swim_speed: float = Config.walk_speed * data.speed / 100.0 * Config.water_move_mult * Config.water_jump_push
	var one_breath: float = data.air_seconds() * swim_speed * Config.safe_breath_share
	_deep_check_result = longest > one_breath
	return _deep_check_result


func _check_stuck(delta: float, want_dir: Vector3) -> bool:
	## If we want to move but aren't, hop and sidestep for a moment.
	if _sidestep > 0.0:
		_sidestep -= delta
	if want_dir.length() < 0.3:
		_stuck_timer = 0.0
		_stuck_check_pos = global_position
		return false
	_stuck_timer += delta
	if _stuck_timer >= 0.6:
		var moved: float = _flat_dist(_stuck_check_pos)
		_stuck_timer = 0.0
		_stuck_check_pos = global_position
		if moved < 0.5:
			_sidestep = 0.7
			_sidestep_sign = 1.0 if randf() < 0.5 else -1.0
			return true
	return false


# ------------------------------------------------------------------ visuals

func _update_visuals(delta: float) -> void:
	if facing.length() > 0.1:
		var target_yaw: float = atan2(-facing.x, -facing.z)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, target_yaw, minf(1.0, delta * 12.0))
	_visual.rotation.z = lerpf(_visual.rotation.z, (PI * 0.5) if asleep else 0.0, minf(1.0, delta * 6.0))
	_zzz.visible = asleep
	_label.visible = Config.show_names
	_hide_mesh.visible = carrying_hide
	if held_kind != _held_mesh_kind:
		if _held_mesh:
			_held_mesh.queue_free()
			_held_mesh = null
		_held_mesh_kind = held_kind
		if held_kind != "":
			var holder := Node3D.new()
			holder.position = Vector3(0.5, 1.0, -0.2)
			var m := Pickup.build_mesh(held_kind)
			m.rotation_degrees = Vector3(-60, 0, 0)
			holder.add_child(m)
			_visual.add_child(holder)
			_held_mesh = holder
	if _held_mesh:
		_swing = maxf(_swing - delta, 0.0)
		_held_mesh.rotation.x = -_swing * 8.0
