class_name Boar
extends Node3D
## Boars roam in groups of 3-5. They never fight back: when hit, the group runs from the attacker.

signal died(boar: Boar)

var world: Node = null        # World
var group_id: int = 0
var hp: float = 30.0
var flee_timer: float = 0.0
var flee_from: Vector3 = Vector3.ZERO
var wander_target: Vector3 = Vector3.ZERO
var wander_wait: float = 0.0
var heading: float = 0.0
var _body: MeshInstance3D
var _flash: float = 0.0
var _mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("boars")
	hp = Config.boar_hp
	_body = MeshInstance3D.new()
	var m := CapsuleMesh.new()
	m.radius = 0.35
	m.height = 1.3
	_body.mesh = m
	_body.rotation_degrees = Vector3(90, 0, 0)
	_body.position.y = 0.45
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.32, 0.22, 0.18)
	_body.material_override = _mat
	add_child(_body)
	var snout := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.3
	snout.mesh = sm
	snout.position = Vector3(0, 0.5, -0.7)
	var snout_mat := StandardMaterial3D.new()
	snout_mat.albedo_color = Color(0.55, 0.38, 0.33)
	snout.material_override = snout_mat
	add_child(snout)
	wander_target = position


func take_hit(dmg: float, from_pos: Vector3) -> void:
	hp -= dmg
	_flash = 0.15
	if hp <= 0.0:
		died.emit(self)
		queue_free()
		return
	if world:
		world.alert_boar_group(group_id, from_pos)


func start_flee(from_pos: Vector3) -> void:
	flee_timer = Config.boar_flee_time
	flee_from = from_pos


func _process(delta: float) -> void:
	if world == null:
		return
	var terrain: Terrain = world.terrain
	if _flash > 0.0:
		_flash -= delta
		_mat.albedo_color = Color(0.9, 0.3, 0.3) if _flash > 0.0 else Color(0.32, 0.22, 0.18)

	var move := Vector3.ZERO
	var spd: float = Config.boar_speed
	if flee_timer > 0.0:
		flee_timer -= delta
		move = position - flee_from
		move.y = 0.0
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
