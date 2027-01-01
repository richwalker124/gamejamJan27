class_name Boar
extends Node3D
## Animals. Boars roam in groups of 3-5 and never fight back: when hit, the group runs.
## Mountain lions (species "lion") roam alone, are aggressive and go after any caveman who gets close.

signal died(boar: Boar)

var world: Node = null        # World
var species: String = "boar"
var group_id: int = 0
var target: Node3D = null      # lion's current prey (a Caveman)
var attack_timer: float = 0.0
var stun_timer: float = 0.0
var knock_vel: Vector3 = Vector3.ZERO
var is_small: bool = true      # every creature so far is small; big ones won't get knocked back
var scan_timer: float = 0.0
var aggressive: bool = false   # boars are calm; later animals may not be
var hit_by_player: bool = false
var hp: float = 30.0
var flee_timer: float = 0.0
var flee_from: Vector3 = Vector3.ZERO
var flee_dir: Vector3 = Vector3.ZERO   # shared by the whole group so they run off together
var wander_target: Vector3 = Vector3.ZERO
var wander_wait: float = 0.0
var heading: float = 0.0
var _body: MeshInstance3D
var _flash: float = 0.0
var _mat: StandardMaterial3D
var _base_color: Color = Color(0.32, 0.22, 0.18)


func is_lion() -> bool:
	return species == "lion"


func _ready() -> void:
	add_to_group("boars")
	var lion: bool = is_lion()
	if lion:
		aggressive = true
		hp = CavemanData.spread(Config.lion_hp)
		_base_color = Color(0.72, 0.55, 0.32)
	else:
		hp = Config.boar_hp
	_body = MeshInstance3D.new()
	var m := CapsuleMesh.new()
	m.radius = 0.45 if lion else 0.35
	m.height = 1.9 if lion else 1.3
	_body.mesh = m
	_body.rotation_degrees = Vector3(90, 0, 0)
	_body.position.y = 0.6 if lion else 0.45
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = _base_color
	_body.material_override = _mat
	add_child(_body)
	var snout := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.3
	snout.mesh = sm
	snout.position = Vector3(0, 0.85, -1.0) if lion else Vector3(0, 0.5, -0.7)
	if lion:
		sm.radius = 0.3
		sm.height = 0.5
	var snout_mat := StandardMaterial3D.new()
	snout_mat.albedo_color = Color(0.6, 0.45, 0.28) if lion else Color(0.55, 0.38, 0.33)
	snout.material_override = snout_mat
	add_child(snout)
	wander_target = position


func take_hit(dmg: float, from_pos: Vector3, by_player: bool = false) -> void:
	hp -= dmg
	if by_player:
		hit_by_player = true
	_flash = 0.15
	stun_timer = Config.lion_hitstun if is_lion() else Config.boar_hitstun
	if is_small:
		var away: Vector3 = position - from_pos
		away.y = 0.0
		if away.length() > 0.01:
			knock_vel = away.normalized() * Config.small_knockback
	if hp <= 0.0:
		died.emit(self)
		queue_free()
		return
	if is_lion():
		# Turn on whoever hit it.
		if world:
			var who: Node3D = world.nearest_caveman(from_pos, 40.0)
			if who:
				target = who
		return
	if world:
		world.alert_boar_group(group_id, from_pos)


func start_flee(from_pos: Vector3, group_dir: Vector3 = Vector3.ZERO) -> void:
	flee_timer = Config.boar_flee_time
	flee_from = from_pos
	flee_dir = group_dir


func _physics_process(delta: float) -> void:
	if world == null:
		return
	var terrain: Terrain = world.terrain
	if _flash > 0.0:
		_flash -= delta
		_mat.albedo_color = Color(0.9, 0.3, 0.3) if _flash > 0.0 else _base_color

	# Knockback slides the animal; hitstun freezes its own movement and attacks.
	if knock_vel.length() > 0.05:
		var kn: Vector3 = position + knock_vel * delta
		if not terrain.is_water(kn.x, kn.z):
			position = terrain.clamp_to_map(kn)
		knock_vel *= exp(-Config.knockback_damping * delta)
	if stun_timer > 0.0:
		stun_timer -= delta
		if is_lion():
			attack_timer -= delta   # its attack keeps recharging while stunned
		position.y = terrain.height_at(position.x, position.z)
		return

	var move := Vector3.ZERO
	var spd: float = Config.boar_speed
	if is_lion():
		spd = Config.lion_speed
		attack_timer -= delta
		scan_timer -= delta
		if target != null and (not is_instance_valid(target) or (target as Caveman).hp <= 0.0 \
				or position.distance_to(target.global_position) > Config.lion_give_up_range):
			target = null
		if target == null and scan_timer <= 0.0:
			scan_timer = 0.5
			target = world.nearest_caveman(position, Config.lion_aggro_range)
	if is_lion() and target != null:
		var to_t: Vector3 = target.global_position - position
		to_t.y = 0.0
		if to_t.length() < 1.8:
			if attack_timer <= 0.0:
				attack_timer = Config.lion_attack_interval
				var dmg: float = randf_range(minf(Config.lion_damage_min, Config.lion_damage_max), maxf(Config.lion_damage_min, Config.lion_damage_max))
				(target as Caveman).take_damage(dmg, "was killed by a mountain lion", position)
			heading = lerp_angle(heading, atan2(-to_t.x, -to_t.z), minf(1.0, delta * 8.0))
			rotation.y = heading
		else:
			move = to_t
			spd = Config.lion_chase_speed
	elif flee_timer > 0.0:
		flee_timer -= delta
		if flee_dir.length() > 0.1:
			move = flee_dir
		else:
			move = position - flee_from
		move.y = 0.0
		# Don't run right past a caveman: if one is close and ahead, veer straight away from them.
		var near: Node3D = world.nearest_caveman(position, Config.boar_flee_avoid)
		if near:
			var to_c: Vector3 = near.global_position - position
			to_c.y = 0.0
			if to_c.length() > 0.01 and to_c.normalized().dot(move.normalized()) > -0.2:
				move = -to_c
		spd = Config.boar_flee_speed
	else:
		wander_wait -= delta
		var to_t: Vector3 = wander_target - position
		to_t.y = 0.0
		if to_t.length() < 1.0:
			if wander_wait <= 0.0:
				var anchor: Vector3 = world.boar_group_anchor(group_id)
				wander_target = anchor + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))
				wander_wait = randf_range(1.0, 4.0)
		else:
			move = to_t
			spd *= 0.5

	if move.length() > 0.01:
		move = move.normalized()
		var step: Vector3 = move * spd * delta
		var next: Vector3 = position + step
		if terrain.is_water(next.x, next.z):
			# Turn along the shore instead of walking in.
			var side := Vector3(-move.z, 0, move.x)
			next = position + side * spd * delta
			if terrain.is_water(next.x, next.z):
				next = position
				wander_target = position
		next = terrain.clamp_to_map(next)
		var target_heading: float = atan2(-move.x, -move.z)
		heading = lerp_angle(heading, target_heading, minf(1.0, delta * 8.0))
		rotation.y = heading
		position = next
	position.y = terrain.height_at(position.x, position.z)
