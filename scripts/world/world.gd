class_name World
extends Node3D
## One stage (one day out from camp): builds a fresh random map and runs it.

signal stage_succeeded(hides: int)
signal stage_failed(cause: String)
signal toast_requested(msg: String)

var terrain: Terrain
var player: Caveman
var followers: Array[Caveman] = []
var camp_position: Vector3 = Vector3(0, 3, 0)
var hides_this_run: int = 0
var finished: bool = false
var player_home: bool = false

var cycle_time: float = 0.0     # 0 .. day+night
var third_person: bool = true   # default; V switches to isometric
var time_speed: float = 1.0
var _cam_y: float = 0.0
var _cam_y_init: bool = false
var tp_yaw: float = 0.0
var tp_pitch: float = -0.5

var rng := RandomNumberGenerator.new()
var _pickups: Node3D
var _actors: Node3D
var _props: Node3D
var _camera: Camera3D
var _sun: DirectionalLight3D
var _env: Environment
var _boar_anchors: Array[Vector3] = []
var _boar_targets: Array[Vector3] = []
var _dev_boar_group: int = -1

const ISO_YAW: float = PI * 0.25
const ISO_PITCH: float = -0.6155   # true isometric, about -35.26 degrees


func start_stage(leader: CavemanData) -> void:
	rng.randomize()
	terrain = Terrain.new()
	add_child(terrain)
	terrain.generate(rng.randi())
	camp_position = terrain.ground_point(0, 0)

	_props = Node3D.new()
	add_child(_props)
	_pickups = Node3D.new()
	add_child(_pickups)
	_actors = Node3D.new()
	add_child(_actors)

	_setup_light_and_sky()
	_build_camp()
	_spawn_trees()
	_spawn_rocks()
	_spawn_mushrooms()
	_spawn_boars()
	_spawn_lions()
	_spawn_hides()
	_spawn_party(leader)
	_setup_camera()


# ------------------------------------------------------------------ setup

func _setup_light_and_sky() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.55, 0.75, 0.95)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.6, 0.65, 0.7)
	_env.ambient_light_energy = 0.4
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.7, 0.8, 0.9)
	_env.fog_density = 0.0015
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 90.0
	add_child(_sun)
	cycle_time = Config.day_length * 0.12   # start in the morning
	_update_day_night(0.0)


func _build_camp() -> void:
	var fire := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.6
	fm.height = 0.8
	fire.mesh = fm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.5, 0.1)
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.45, 0.1)
	fmat.emission_energy_multiplier = 3.0
	fire.material_override = fmat
	fire.position = camp_position + Vector3(0, 0.3, 0)
	_props.add_child(fire)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.3)
	light.omni_range = 16.0
	light.light_energy = 2.0
	light.position = camp_position + Vector3(0, 1.5, 0)
	_props.add_child(light)
	# The camp grows with the tribe's total Int.
	var huts: int = clampi(1 + int(Game.tribe_int() / 120.0), 1, 14)
	for i in huts:
		var a: float = TAU * float(i) / float(huts) + 0.3
		var r: float = 9.0 + float(i % 2) * 3.0
		var hut := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 2.0
		cm.height = 3.0
		hut.mesh = cm
		var hmat := StandardMaterial3D.new()
		hmat.albedo_color = Color(0.5, 0.38, 0.25).lerp(Color(0.62, 0.55, 0.42), float(i % 3) / 3.0)
		hut.material_override = hmat
		var hx: float = cos(a) * r
		var hz: float = sin(a) * r
		hut.position = terrain.ground_point(hx, hz) + Vector3(0, 1.5, 0)
		_props.add_child(hut)
	var sign_label := Label3D.new()
	sign_label.text = "CAMP"
	sign_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_label.font_size = 64
	sign_label.pixel_size = 0.02
	sign_label.outline_size = 12
	sign_label.position = camp_position + Vector3(0, 5, 0)
	_props.add_child(sign_label)


func _spawn_trees() -> void:
	for i in Config.tree_count:
		var p: Vector3 = terrain.random_dry_point(rng, 22.0)
		if p.y < Config.water_level + 0.6:
			continue
		var t := TreeProp.new()
		t.position = p
		t.broken.connect(_on_tree_broken)
		_props.add_child(t)
		# Apples lie under some trees.
		if rng.randf() < Config.apple_tree_chance:
			for k in rng.randi_range(1, Config.apples_per_tree_max):
				var a: float = rng.randf() * TAU
				var r: float = rng.randf_range(0.8, 2.0)
				var ap: Vector3 = terrain.ground_point(p.x + cos(a) * r, p.z + sin(a) * r)
				if ap.y > Config.water_level:
					spawn_pickup("apple", ap)


func _spawn_rocks() -> void:
	var centers: Array[Vector3] = []
	for i in Config.rock_cluster_count:
		var p: Vector3 = terrain.random_dry_point(rng, 8.0)
		# Usually keep clusters about 30 ft apart, but allow it sometimes.
		for attempt in 8:
			var ok: bool = true
			for c in centers:
				if Vector2(c.x - p.x, c.z - p.z).length() < Config.rock_min_spacing:
					ok = false
					break
			if ok:
				break
			p = terrain.random_dry_point(rng, 8.0)
		centers.append(p)
		var roll: float = rng.randf()
		var n: int = 1 if roll < 0.72 else (2 if roll < 0.93 else 3)
		for k in n:
			var off := Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2)) if k > 0 else Vector3.ZERO
			spawn_pickup("rock", terrain.ground_point(p.x + off.x, p.z + off.z))


func _spawn_mushrooms() -> void:
	# Same total as before, but grown in clumps.
	var left: int = Config.mushroom_count
	while left > 0:
		var c: Vector3 = terrain.random_dry_point(rng, 10.0)
		var n: int = mini(left, rng.randi_range(Config.mushroom_clump_min, Config.mushroom_clump_max))
		for k in n:
			var a: float = rng.randf() * TAU
			var r: float = sqrt(rng.randf()) * Config.mushroom_clump_radius
			var x: float = c.x + cos(a) * r
			var z: float = c.z + sin(a) * r
			if terrain.is_water(x, z):
				x = c.x
				z = c.z
			spawn_pickup("mushroom", terrain.ground_point(x, z))
		left -= n


func _spawn_boars() -> void:
	for g in Config.boar_groups:
		var anchor: Vector3 = terrain.random_dry_point(rng, 45.0)
		_boar_anchors.append(anchor)
		_boar_targets.append(anchor)
		var n: int = rng.randi_range(3, 5)
		for k in n:
			_spawn_boar(g, anchor)
	if Config.dev_boars_enabled:
		# Testing group: stays near camp and every boar comes back a few seconds after it dies.
		var anchor: Vector3 = _dev_boar_anchor()
		_dev_boar_group = _boar_anchors.size()
		_boar_anchors.append(anchor)
		_boar_targets.append(anchor)
		for k in Config.dev_boar_count:
			_spawn_boar(_dev_boar_group, anchor)


func _spawn_lions() -> void:
	for i in Config.lion_count:
		var p: Vector3 = terrain.random_dry_point(rng, Config.lion_min_from_camp)
		var lion := Boar.new()
		lion.species = "lion"
		lion.world = self
		lion.group_id = _boar_anchors.size()
		_boar_anchors.append(p)
		_boar_targets.append(p)
		lion.position = p
		lion.died.connect(_on_boar_died)
		_actors.add_child(lion)


func _dev_boar_anchor() -> Vector3:
	for i in 16:
		var a: float = TAU * float(i) / 16.0 + 0.8
		var p := Vector3(cos(a) * 28.0, 0, sin(a) * 28.0)
		if not terrain.is_water(p.x, p.z):
			return terrain.ground_point(p.x, p.z)
	return terrain.ground_point(28.0, 0.0)


func _spawn_boar(g: int, anchor: Vector3) -> void:
	var b := Boar.new()
	b.world = self
	b.group_id = g
	var bp := anchor + Vector3(rng.randf_range(-5, 5), 0, rng.randf_range(-5, 5))
	if terrain.is_water(bp.x, bp.z):
		bp = anchor
	b.position = terrain.ground_point(bp.x, bp.z)
	b.died.connect(_on_boar_died)
	_actors.add_child(b)


func _spawn_hides() -> void:
	for i in Config.random_hides_per_map:
		spawn_pickup("hide", terrain.random_dry_point(rng, 70.0))
	if Config.dev_hide_enabled:
		_spawn_dev_hide()


func _spawn_dev_hide() -> void:
	var p := spawn_pickup("hide", terrain.ground_point(camp_position.x + 6.0, camp_position.z + 5.0))
	p.is_dev_hide = true


func _spawn_party(leader: CavemanData) -> void:
	player = _make_caveman(leader, true, camp_position + Vector3(0, 1.0, 3.0))
	var w: String = Game.roll_weapon()
	if w != "":
		player.held_kind = w
		player.held_dur = Pickup.default_durability(w)
	player.died.connect(_on_player_died)
	player.arrived_home.connect(_on_arrived_home)

	var others: Array[CavemanData] = []
	for c in Game.alive_members():
		if c != leader:
			others.append(c)
	others.shuffle()
	var count: int = mini(leader.follower_count(), others.size())
	for i in count:
		var pos := camp_position + Vector3(-2.0 + float(i) * 1.2, 1.0, 5.0)
		var f := _make_caveman(others[i], false, pos)
		f.follower_slot = i
		var fw: String = Game.roll_weapon()
		if fw != "":
			f.held_kind = fw
			f.held_dur = Pickup.default_durability(fw)
		f.arrived_home.connect(_on_arrived_home)
		f.died.connect(_on_follower_died)
		followers.append(f)


func _make_caveman(d: CavemanData, is_player: bool, pos: Vector3) -> Caveman:
	var c := Caveman.new()
	c.setup(d, self, is_player)
	c.position = pos
	_actors.add_child(c)
	return c


func _setup_camera() -> void:
	_camera = Camera3D.new()
	# The camera moves every rendered frame itself, so it shouldn't be interpolated like physics bodies.
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	_camera.current = true
	_apply_camera_mode()


func _apply_camera_mode() -> void:
	if third_person:
		_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_camera.fov = 70.0
		_camera.far = 500.0
		tp_yaw = atan2(-player.facing.x, -player.facing.z)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_env.fog_enabled = true
	else:
		_env.fog_enabled = false   # the isometric camera is far away, so fog would wash it out
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.size = Config.iso_zoom
		_camera.far = 400.0
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func toggle_camera() -> void:
	third_person = not third_person
	_apply_camera_mode()


func camera_yaw() -> float:
	return tp_yaw if third_person else ISO_YAW


func set_mouse_free(free: bool) -> void:
	## Dev menu / stats open: release the mouse; closed: restore the camera mode.
	if free:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		_apply_camera_mode()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and third_person and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		tp_yaw -= mm.relative.x * 0.004
		tp_pitch = clampf(tp_pitch - mm.relative.y * 0.003, -1.2, 0.5)
	elif event is InputEventMouseButton and not third_person:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			Config.iso_zoom = maxf(10.0, Config.iso_zoom - 2.0)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			Config.iso_zoom = minf(80.0, Config.iso_zoom + 2.0)


# ------------------------------------------------------------------ loop

func _process(delta: float) -> void:
	if player == null:
		return
	# Fast-forward day/night while the whole party out today is asleep, easing in and out.
	# Right stick turns the third-person camera.
	if third_person:
		tp_yaw -= Input.get_axis("look_left", "look_right") * Config.pad_look_speed * delta
		tp_pitch = clampf(tp_pitch - Input.get_axis("look_up", "look_down") * Config.pad_look_speed * 0.7 * delta, -1.2, 0.5)
	var want_speed: float = Config.sleep_time_speedup if party_asleep() else 1.0
	time_speed = move_toward(time_speed, want_speed, Config.sleep_time_ease * delta)
	_update_day_night(delta * time_speed)
	_update_camera(delta)
	_update_boar_anchors(delta)
	if player_home and not finished:
		var busy: bool = false
		for f in followers:
			if is_instance_valid(f) and (f.ai_state == Caveman.AI.GRAB_HIDE or f.ai_state == Caveman.AI.RETURN):
				busy = true
		if not busy:
			finished = true
			stage_succeeded.emit(successful_hides())


func _update_camera(delta: float) -> void:
	if _camera == null or not is_instance_valid(player):
		return
	# Follow the player's smoothed (interpolated) position, not the raw 60 Hz physics position,
	# and ease the height so small bumps in the ground don't shake the view at sprint speed.
	var pp: Vector3 = player.get_global_transform_interpolated().origin
	if not _cam_y_init:
		_cam_y = pp.y
		_cam_y_init = true
	_cam_y = lerpf(_cam_y, pp.y, minf(1.0, delta * 8.0))
	var target: Vector3 = Vector3(pp.x, _cam_y + 1.0, pp.z)
	if third_person:
		var back := Vector3(sin(tp_yaw) * cos(tp_pitch), -sin(tp_pitch), cos(tp_yaw) * cos(tp_pitch))
		var want: Vector3 = target + Vector3(0, 0.8, 0) + back * 7.5
		var gy: float = terrain.height_at(want.x, want.z) + 0.5
		want.y = maxf(want.y, gy)
		_camera.global_position = want
		_camera.look_at(target + Vector3(0, 0.8, 0), Vector3.UP)
	else:
		_camera.size = lerpf(_camera.size, Config.iso_zoom, minf(1.0, delta * 8.0))
		var cam_basis := Basis.from_euler(Vector3(ISO_PITCH, ISO_YAW, 0))
		_camera.global_transform = Transform3D(cam_basis, target + cam_basis.z * 80.0)


func _update_day_night(step: float) -> void:
	var total: float = Config.day_length + Config.night_length
	cycle_time = fmod(cycle_time + step, total)
	var day_color := Color(0.55, 0.75, 0.95)
	var night_color := Color(0.04, 0.05, 0.12)
	if cycle_time < Config.day_length:
		var t: float = cycle_time / Config.day_length
		var elev: float = sin(t * PI)
		_sun.rotation = Vector3(-deg_to_rad(8.0 + elev * 62.0), lerpf(PI * 0.5, -PI * 0.5, t), 0)
		var dusk: float = clampf(elev * 2.5, 0.0, 1.0)
		_sun.light_energy = lerpf(0.45, 0.95, dusk)
		_sun.light_color = Color(1.0, 0.8, 0.62).lerp(Color(1.0, 0.97, 0.92), dusk)
		_env.background_color = Color(0.85, 0.68, 0.58).lerp(day_color, dusk)
		_env.ambient_light_energy = lerpf(0.3, 0.4, dusk)
		_env.fog_light_color = _env.background_color
	else:
		var tn: float = (cycle_time - Config.day_length) / Config.night_length
		_sun.rotation = Vector3(-deg_to_rad(50.0), lerpf(PI * 0.5, -PI * 0.5, tn), 0)
		var edge: float = clampf(minf(tn, 1.0 - tn) * 8.0, 0.0, 1.0)
		_sun.light_energy = lerpf(0.3, 0.18, edge)
		_sun.light_color = Color(0.55, 0.65, 1.0)
		_env.background_color = Color(0.2, 0.15, 0.25).lerp(night_color, edge)
		_env.ambient_light_energy = lerpf(0.3, 0.2, edge)
		_env.fog_light_color = _env.background_color


func party_asleep() -> bool:
	if not player.asleep:
		return false
	for f in followers:
		if is_instance_valid(f) and f.ai_state != Caveman.AI.DONE and not f.asleep:
			return false
	return true


func nearest_caveman(pos: Vector3, reach: float) -> Caveman:
	var best: Caveman = null
	var best_d: float = reach
	var all: Array[Caveman] = []
	if is_instance_valid(player):
		all.append(player)
	for f in followers:
		if is_instance_valid(f) and f.ai_state != Caveman.AI.DONE:
			all.append(f)
	for c in all:
		if c.hp <= 0.0:
			continue
		var d: float = c.global_position.distance_to(pos)
		if d < best_d:
			best = c
			best_d = d
	return best


func is_day() -> bool:
	return cycle_time < Config.day_length


func time_text() -> String:
	if is_day():
		return "Day  %ds left" % int(Config.day_length - cycle_time)
	return "Night  %ds left" % int(Config.day_length + Config.night_length - cycle_time)


func _update_boar_anchors(delta: float) -> void:
	for g in _boar_anchors.size():
		if g == _dev_boar_group:
			continue
		var a: Vector3 = _boar_anchors[g]
		var t: Vector3 = _boar_targets[g]
		if Vector2(a.x - t.x, a.z - t.z).length() < 2.0:
			var nt: Vector3 = a + Vector3(rng.randf_range(-30, 30), 0, rng.randf_range(-30, 30))
			nt = terrain.clamp_to_map(nt)
			if not terrain.is_water(nt.x, nt.z) and Vector2(nt.x, nt.z).length() > 30.0:
				_boar_targets[g] = nt
		else:
			_boar_anchors[g] = a + (t - a).normalized() * 1.2 * delta


func boar_group_anchor(g: int) -> Vector3:
	if g >= 0 and g < _boar_anchors.size():
		return _boar_anchors[g]
	return Vector3.ZERO


func alert_boar_group(g: int, from_pos: Vector3) -> void:
	# The whole group runs the same way: from the attacker through the middle of the group.
	var members: Array[Boar] = []
	var center := Vector3.ZERO
	for b in get_tree().get_nodes_in_group("boars"):
		var boar := b as Boar
		if boar and boar.group_id == g and not boar.is_queued_for_deletion():
			members.append(boar)
			center += boar.position
	if members.is_empty():
		return
	center /= float(members.size())
	var dir: Vector3 = center - from_pos
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	for boar in members:
		boar.start_flee(from_pos, dir)
	# The group moves its home away too (except the dev group, which stays by camp).
	if g >= 0 and g < _boar_anchors.size() and g != _dev_boar_group:
		var away: Vector3 = (_boar_anchors[g] - from_pos)
		away.y = 0.0
		_boar_targets[g] = terrain.clamp_to_map(_boar_anchors[g] + away.normalized() * 40.0)


# ------------------------------------------------------------------ pickups

func spawn_pickup(kind: String, pos: Vector3, dur: int = -1) -> Pickup:
	var p := Pickup.make(kind, dur)
	p.position = pos
	_pickups.add_child(p)
	return p


func remove_pickup(p: Pickup) -> void:
	if p == null or not is_instance_valid(p):
		return
	p.remove_from_group("pickups")
	p.queue_free()


func nearest_pickup(pos: Vector3, reach: float, _who: Node) -> Pickup:
	var best: Pickup = null
	var best_d: float = reach
	for n in get_tree().get_nodes_in_group("pickups"):
		var p := n as Pickup
		if p == null or p.is_queued_for_deletion():
			continue
		var d: float = Vector2(p.global_position.x - pos.x, p.global_position.z - pos.z).length()
		if d < best_d and absf(p.global_position.y - pos.y) < 2.5:
			best = p
			best_d = d
	return best


func find_follower_item(f: Caveman) -> Pickup:
	var best: Pickup = null
	var best_d: float = 10.0
	for n in get_tree().get_nodes_in_group("pickups"):
		var p := n as Pickup
		if p == null or p.is_queued_for_deletion() or p.kind == "hide":
			continue
		if p.claimed_by != null and is_instance_valid(p.claimed_by):
			continue
		if p.is_holdable() and f.held_kind != "":
			continue
		var d: float = f.global_position.distance_to(p.global_position)
		var leash: float = 30.0 if p.is_edible() else 20.0
		if d < best_d and player.global_position.distance_to(p.global_position) < leash:
			best = p
			best_d = d
	return best


func find_follower_prey(f: Caveman) -> Boar:
	## Nearest animal a follower may hunt: calm ones, or aggressive ones only after the player attacked them.
	var best: Boar = null
	var best_d: float = Config.follower_hunt_range
	for n in get_tree().get_nodes_in_group("boars"):
		var b := n as Boar
		if b == null or b.is_queued_for_deletion():
			continue
		if b.aggressive and not b.hit_by_player:
			continue
		var d: float = f.global_position.distance_to(b.global_position)
		if d < best_d and player.global_position.distance_to(b.global_position) < 30.0:
			best = b
			best_d = d
	return best


func dry_land_near(from: Vector3, toward: Vector3) -> Vector3:
	## Nearest dry shore (for sleepy or out-of-breath swimmers). On the closest ring that has any dry
	## ground, prefer the spot on the side they were heading to, so they don't just turn back.
	for r in [5.0, 10.0, 16.0, 24.0, 36.0, 52.0, 72.0, 96.0, 128.0, 170.0]:
		var best := Vector3.INF
		var best_score: float = 1e12
		for i in 24:
			var a: float = TAU * float(i) / 24.0
			var x: float = from.x + cos(a) * float(r)
			var z: float = from.z + sin(a) * float(r)
			if terrain.is_water(x, z):
				continue
			var score: float = Vector2(x - toward.x, z - toward.z).length()
			if score < best_score:
				best_score = score
				best = terrain.ground_point(x, z)
		if best != Vector3.INF:
			return best
	return camp_position


func add_projectile(p: Projectile) -> void:
	_props.add_child(p)


func player_took_hide(taker: Caveman, p: Pickup) -> void:
	var was_dev: bool = p.is_dev_hide
	remove_pickup(p)
	if was_dev:
		_spawn_dev_hide()
	taker.carrying_hide = true
	toast("Got a mammoth hide!")
	_assign_carrier(taker)


func toast(msg: String) -> void:
	toast_requested.emit(msg)


# ------------------------------------------------------------------ events

func _on_tree_broken(t: TreeProp) -> void:
	var n: int = rng.randi_range(2, 5)
	for i in n:
		var a: float = rng.randf() * TAU
		var r: float = rng.randf_range(0.8, 2.2)
		spawn_pickup("stick", terrain.ground_point(t.position.x + cos(a) * r, t.position.z + sin(a) * r))
	for i in rng.randi_range(0, 2):
		var a2: float = rng.randf() * TAU
		spawn_pickup("apple", terrain.ground_point(t.position.x + cos(a2) * 1.5, t.position.z + sin(a2) * 1.5))


func _on_boar_died(b: Boar) -> void:
	spawn_pickup("lion_meat" if b.is_lion() else "meat", terrain.ground_point(b.position.x, b.position.z))
	if b.is_lion():
		toast("A mountain lion is down!")
	if b.group_id == _dev_boar_group and _dev_boar_group >= 0:
		var g: int = _dev_boar_group
		get_tree().create_timer(Config.dev_boar_respawn).timeout.connect(func() -> void:
			if is_inside_tree():
				_spawn_boar(g, _boar_anchors[g]))


func _on_arrived_home(c: Caveman) -> void:
	if c == player:
		player_home = true
		toast("Home with the hide!")
	else:
		hides_this_run += 1
		c.carrying_hide = false
		c.ai_state = Caveman.AI.DONE
		c.data.hides_brought += 1
		toast("%s brought a hide home (%d this day)." % [c.data.caveman_name, hides_this_run])


func _on_player_died(c: Caveman) -> void:
	if finished:
		return
	finished = true
	stage_failed.emit(c.death_cause)


func _on_follower_died(c: Caveman) -> void:
	toast("%s %s!" % [c.data.caveman_name, c.death_cause])
	var was_grabbing: bool = c.ai_state == Caveman.AI.GRAB_HIDE
	if c.carrying_hide:
		# The hide they were carrying drops where they fell, so someone can pick it up again.
		spawn_pickup("hide", terrain.ground_point(c.global_position.x, c.global_position.z))
	Game.kill(c.data)
	followers.erase(c)
	c.queue_free()
	if was_grabbing and is_instance_valid(player) and player.carrying_hide:
		_assign_carrier(player)


func _assign_carrier(taker: Caveman) -> void:
	## Send the nearest free follower to take the hide, or run home yourself if nobody is free.
	var best: Caveman = null
	var best_d: float = 1e9
	for f in followers:
		if not is_instance_valid(f) or f.dead:
			continue
		if f.ai_state == Caveman.AI.FOLLOW or f.ai_state == Caveman.AI.FETCH_ITEM or f.ai_state == Caveman.AI.HUNT:
			var d: float = f.global_position.distance_to(taker.global_position)
			if d < best_d:
				best = f
				best_d = d
	if best:
		if best.ai_target and is_instance_valid(best.ai_target):
			best.ai_target.claimed_by = null
		best.ai_target = null
		best.ai_prey = null
		best.ai_state = Caveman.AI.GRAB_HIDE
		toast("%s is coming to carry the hide home." % best.data.caveman_name)
	else:
		taker.auto_return = true
		toast("No one left to carry it, heading home.")


func successful_hides() -> int:
	## Hides from followers, plus the one the player walked home with.
	return hides_this_run + (1 if player_home else 0)
