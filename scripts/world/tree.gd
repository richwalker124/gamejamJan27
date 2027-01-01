class_name TreeProp
extends Node3D
## A breakable tree. Hit it enough and it drops 2-5 sticks.

signal broken(tree: TreeProp)

var hp: float = 40.0
var height: float = 5.0
var _canopy: MeshInstance3D


func _ready() -> void:
	add_to_group("trees")
	hp = Config.tree_hp
	height = randf_range(4.0, 7.0)
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.22
	tm.bottom_radius = 0.32
	tm.height = height
	trunk.mesh = tm
	trunk.position.y = height * 0.5
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.38, 0.26, 0.15)
	trunk.material_override = trunk_mat
	add_child(trunk)

	_canopy = MeshInstance3D.new()
	var cm := SphereMesh.new()
	var r: float = randf_range(1.6, 2.4)
	cm.radius = r
	cm.height = r * 1.7
	_canopy.mesh = cm
	_canopy.position.y = height
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color.from_hsv(randf_range(0.22, 0.32), 0.6, randf_range(0.3, 0.5))
	_canopy.material_override = leaf_mat
	add_child(_canopy)

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.35
	shape.height = height
	cs.shape = shape
	cs.position.y = height * 0.5
	body.add_child(cs)
	add_child(body)


func take_hit(dmg: float) -> void:
	hp -= dmg
	var tw := create_tween()
	tw.tween_property(_canopy, "scale", Vector3(1.12, 0.92, 1.12), 0.06)
	tw.tween_property(_canopy, "scale", Vector3.ONE, 0.1)
	if hp <= 0.0:
		broken.emit(self)
		queue_free()
