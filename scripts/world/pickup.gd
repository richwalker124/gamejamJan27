class_name Pickup
extends Node3D
## Anything lying on the ground: stick, rock, mushroom, meat, mammoth hide, club, spear.

var kind: String = "stick"
var durability: int = 0
var is_dev_hide: bool = false
var claimed_by: Node = null   # a follower walking over to grab it

const HOLDABLE: Array = ["stick", "rock", "club", "spear"]
const EDIBLE: Array = ["mushroom", "meat", "apple", "lion_meat"]


static func make(k: String, dur: int = -1) -> Pickup:
	var p := Pickup.new()
	p.kind = k
	p.durability = dur if dur >= 0 else default_durability(k)
	return p


static func default_durability(k: String) -> int:
	match k:
		"stick":
			return Config.stick_durability
		"rock":
			return Config.rock_durability
		"club":
			return Config.club_durability
		"spear":
			return Config.spear_durability
	return 0


static func damage_bonus(k: String) -> float:
	match k:
		"stick":
			return Config.stick_bonus
		"rock":
			return Config.rock_bonus
		"club":
			return Config.club_bonus
		"spear":
			return Config.spear_bonus
	return 0.0


static func display_name(k: String) -> String:
	match k:
		"hide":
			return "mammoth hide"
		"lion_meat":
			return "lion meat"
	return k


static func build_mesh(k: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	match k:
		"stick":
			var m := CylinderMesh.new()
			m.top_radius = 0.05
			m.bottom_radius = 0.06
			m.height = 1.1
			mi.mesh = m
			mi.rotation_degrees = Vector3(0, 0, 90)
			mat.albedo_color = Color(0.45, 0.3, 0.15)
		"rock":
			var m := SphereMesh.new()
			m.radius = 0.18
			m.height = 0.28
			mi.mesh = m
			mat.albedo_color = Color(0.5, 0.5, 0.52)
		"mushroom":
			var m := SphereMesh.new()
			m.radius = 0.2
			m.height = 0.2
			m.is_hemisphere = true
			mi.mesh = m
			mi.position.y = 0.2
			mat.albedo_color = Color(0.85, 0.2, 0.15)
			var stem := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.06
			sm.bottom_radius = 0.07
			sm.height = 0.22
			stem.mesh = sm
			stem.position.y = -0.1
			var stem_mat := StandardMaterial3D.new()
			stem_mat.albedo_color = Color(0.95, 0.92, 0.85)
			stem.material_override = stem_mat
			mi.add_child(stem)
		"apple":
			var m := SphereMesh.new()
			m.radius = 0.14
			m.height = 0.26
			mi.mesh = m
			mi.position.y = 0.13
			mat.albedo_color = Color(0.8, 0.12, 0.1)
		"meat":
			var m := SphereMesh.new()
			m.radius = 0.22
			m.height = 0.3
			mi.mesh = m
			mi.position.y = 0.12
			mat.albedo_color = Color(0.7, 0.25, 0.25)
		"lion_meat":
			var m := SphereMesh.new()
			m.radius = 0.28
			m.height = 0.36
			mi.mesh = m
			mi.position.y = 0.15
			mat.albedo_color = Color(0.85, 0.45, 0.2)
			mat.emission_enabled = true
			mat.emission = Color(0.3, 0.12, 0.02)
		"hide":
			var m := BoxMesh.new()
			m.size = Vector3(1.4, 0.15, 1.0)
			mi.mesh = m
			mi.position.y = 0.08
			mat.albedo_color = Color(0.45, 0.32, 0.2)
			mat.emission_enabled = true
			mat.emission = Color(0.35, 0.22, 0.05)
		"club":
			var m := CylinderMesh.new()
			m.top_radius = 0.13
			m.bottom_radius = 0.05
			m.height = 0.9
			mi.mesh = m
			mi.rotation_degrees = Vector3(0, 0, 90)
			mat.albedo_color = Color(0.35, 0.22, 0.12)
		"spear":
			var m := CylinderMesh.new()
			m.top_radius = 0.0
			m.bottom_radius = 0.04
			m.height = 1.8
			mi.mesh = m
			mi.rotation_degrees = Vector3(0, 0, 90)
			mat.albedo_color = Color(0.55, 0.42, 0.25)
	mi.material_override = mat
	return mi


func _ready() -> void:
	add_to_group("pickups")
	var mi := build_mesh(kind)
	if kind == "stick" or kind == "club" or kind == "spear":
		mi.position.y = 0.1
	add_child(mi)
	if kind == "hide":
		var l := Label3D.new()
		l.text = "HIDE"
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position.y = 1.2
		l.modulate = Color(1.0, 0.85, 0.4)
		l.outline_size = 8
		l.font_size = 48
		l.pixel_size = 0.012
		l.no_depth_test = Config.hide_labels_through_walls
		add_child(l)


func is_holdable() -> bool:
	return kind in HOLDABLE


func is_edible() -> bool:
	return kind in EDIBLE
