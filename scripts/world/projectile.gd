class_name Projectile
extends Node3D
## A thrown stick or rock. Flies in an arc, loses 1 durability on impact,
## then lies on the ground as a pickup if it has durability left.

var world: Node = null
var kind: String = "rock"
var durability: int = 1
var damage: float = 10.0
var velocity: Vector3 = Vector3.ZERO
var thrower: Node = null
var _life: float = 0.0


func _ready() -> void:
	var mi := Pickup.build_mesh(kind)
	add_child(mi)


func launch(from: Vector3, facing: Vector3) -> void:
	## Aim so the arc lands about Config.throw_distance away on flat ground.
	position = from
	var angle: float = deg_to_rad(35.0)
	var g: float = Config.gravity
	var speed: float = sqrt(Config.throw_distance * g / sin(2.0 * angle))
	var flat := Vector3(facing.x, 0.0, facing.z).normalized()
	velocity = flat * speed * cos(angle) + Vector3.UP * speed * sin(angle)


func _physics_process(delta: float) -> void:
	if world == null:
		return
	_life += delta
	velocity.y -= Config.gravity * delta
	var next: Vector3 = position + velocity * delta
	rotation.x += delta * 12.0
	var terrain: Terrain = world.terrain

	# Boars
	for b in get_tree().get_nodes_in_group("boars"):
		var boar := b as Boar
		if boar == null:
			continue
		var d: Vector3 = boar.position + Vector3(0, 0.45, 0) - next
		if d.length() < 0.9:
			var th := thrower as Caveman
			boar.take_hit(damage, position, th != null and th.is_player)
			_impact(next)
			return
	# Trees
	for t in get_tree().get_nodes_in_group("trees"):
		var tree := t as TreeProp
		if tree == null:
			continue
		var flat := Vector2(tree.position.x - next.x, tree.position.z - next.z)
		if flat.length() < 0.45 and next.y < tree.position.y + tree.height:
			tree.take_hit(damage)
			_impact(next)
			return
	# Ground (water just slows it and it sinks to the bottom)
	var gy: float = terrain.height_at(next.x, next.z)
	if next.y <= gy:
		_impact(Vector3(next.x, gy, next.z))
		return
	if next.y < Config.water_level:
		velocity *= 0.9
	position = next
	if _life > 8.0:
		_impact(terrain.ground_point(position.x, position.z))


func _impact(at: Vector3) -> void:
	durability -= 1
	if durability > 0 and world:
		var terrain: Terrain = world.terrain
		world.spawn_pickup(kind, terrain.ground_point(at.x, at.z), durability)
	queue_free()
