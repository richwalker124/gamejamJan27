class_name Terrain
extends Node3D
## Random height-map terrain: prairie, hilly land, one lake and a river.
## Everything below Config.water_level is water (old-style flat water level).

var half: float = 360.0
var cell: float = 4.0
var res: int = 181               # vertices per side
var heights: PackedFloat32Array = PackedFloat32Array()
var hilliness: PackedFloat32Array = PackedFloat32Array()  # 0 prairie .. 1 hills, for colors

var lake_center: Vector2 = Vector2.ZERO
var lake_radius: float = 50.0
var river_points: Array[Vector2] = []
var river_depth: float = 2.6

const CAMP_RADIUS: float = 18.0
const CAMP_HEIGHT: float = 3.0
const LAND_BASE: float = 3.0


func generate(seed_value: int) -> void:
	half = Config.map_half_size
	cell = Config.map_cell
	res = int(round(half * 2.0 / cell)) + 1
	heights.resize(res * res)
	hilliness.resize(res * res)

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var hills := FastNoiseLite.new()
	hills.seed = rng.randi()
	hills.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	hills.frequency = 0.012
	hills.fractal_octaves = 4

	var biome := FastNoiseLite.new()
	biome.seed = rng.randi()
	biome.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	biome.frequency = 0.004
	biome.fractal_octaves = 2

	var small := FastNoiseLite.new()
	small.seed = rng.randi()
	small.frequency = 0.05

	# Base land: prairie (gentle) blends into hills (tall) by a slow biome noise.
	for j in res:
		for i in res:
			var x: float = _coord(i)
			var z: float = _coord(j)
			var b: float = clampf((biome.get_noise_2d(x, z) + 0.15) * 2.2, 0.0, 1.0)
			b = b * b * (3.0 - 2.0 * b)
			var hill_h: float = (hills.get_noise_2d(x, z) + 0.35) * 26.0
			var prairie_h: float = small.get_noise_2d(x, z) * 1.2
			var h: float = LAND_BASE + lerpf(prairie_h, maxf(hill_h, prairie_h), b)
			heights[j * res + i] = h
			hilliness[j * res + i] = b

	# One lake, not too close to camp.
	var ang: float = rng.randf() * TAU
	# Size and depth roll between 1x and Config.water_size_max (2x by default).
	var lake_scale: float = rng.randf_range(1.0, maxf(Config.water_size_max, 1.0))
	lake_radius = rng.randf_range(40.0, 70.0) * lake_scale
	var dist: float = rng.randf_range(half * 0.3, half * 0.65)
	dist = clampf(maxf(dist, lake_radius + 55.0), 0.0, half - lake_radius * 0.5)   # keep camp dry
	lake_center = Vector2(cos(ang), sin(ang)) * dist
	_carve_bowl(lake_center, lake_radius, -7.0 * rng.randf_range(1.0, maxf(Config.water_size_max, 1.0)))

	# A river that wanders out of the lake toward the map edge, and most of the time
	# continues out the other side too (rivers like to keep going).
	river_points.clear()
	var dir0: float = ang + rng.randf_range(-0.7, 0.7)   # away from camp
	_make_river(rng, lake_center, dir0)
	if rng.randf() < 0.7:
		_make_river(rng, lake_center, dir0 + PI + rng.randf_range(-0.6, 0.6))

	# Flatten the camp in the middle so you always start on dry ground.
	for j in res:
		for i in res:
			var p := Vector2(_coord(i), _coord(j))
			var d: float = p.length()
			if d < CAMP_RADIUS * 2.5:
				var t: float = clampf((d - CAMP_RADIUS) / (CAMP_RADIUS * 1.5), 0.0, 1.0)
				t = t * t * (3.0 - 2.0 * t)
				var idx: int = j * res + i
				heights[idx] = lerpf(CAMP_HEIGHT, heights[idx], t)
			# Raise the border so the edge of the map reads as a wall of hills.
			var edge: float = maxf(absf(p.x), absf(p.y))
			if edge > half - 40.0:
				var e: float = (edge - (half - 40.0)) / 40.0
				heights[j * res + i] += e * e * 30.0

	_build_mesh()
	_build_collision()
	_build_water()


func _coord(i: int) -> float:
	return -half + float(i) * cell


func _carve_bowl(center: Vector2, radius: float, depth: float) -> void:
	var r_cells: int = int(ceil(radius * 1.4 / cell))
	var ci: int = int(round((center.x + half) / cell))
	var cj: int = int(round((center.y + half) / cell))
	for j in range(cj - r_cells, cj + r_cells + 1):
		for i in range(ci - r_cells, ci + r_cells + 1):
			if i < 0 or j < 0 or i >= res or j >= res:
				continue
			var p := Vector2(_coord(i), _coord(j))
			var d: float = p.distance_to(center) / radius
			if d > 1.4:
				continue
			var idx: int = j * res + i
			if d < 1.0:
				var bowl: float = depth * (1.0 - d * d)
				heights[idx] = minf(heights[idx], bowl - 0.5)
			else:
				# Shore blends down toward water level.
				var t: float = (d - 1.0) / 0.4
				heights[idx] = lerpf(minf(heights[idx], 0.8), heights[idx], t)


func _make_river(rng: RandomNumberGenerator, start: Vector2, heading: float) -> void:
	var p: Vector2 = start
	var h: float = heading
	var step: float = 4.0
	var river_scale: float = rng.randf_range(1.0, maxf(Config.water_size_max, 1.0))
	var width: float = rng.randf_range(5.0, 8.0) * river_scale
	river_depth = 2.6 * river_scale
	for n in 400:
		h += rng.randf_range(-0.18, 0.18)
		# Keep rivers away from camp.
		if p.length() < CAMP_RADIUS * 3.0:
			h = lerp_angle(h, p.angle(), 0.5)
		p += Vector2(cos(h), sin(h)) * step
		if absf(p.x) > half - 10.0 or absf(p.y) > half - 10.0:
			break
		river_points.append(p)
		_stamp_river(p, width)


func _stamp_river(center: Vector2, width: float) -> void:
	var r_cells: int = int(ceil(width * 2.0 / cell))
	var ci: int = int(round((center.x + half) / cell))
	var cj: int = int(round((center.y + half) / cell))
	for j in range(cj - r_cells, cj + r_cells + 1):
		for i in range(ci - r_cells, ci + r_cells + 1):
			if i < 0 or j < 0 or i >= res or j >= res:
				continue
			var p := Vector2(_coord(i), _coord(j))
			var d: float = p.distance_to(center)
			if d > width * 2.0:
				continue
			var idx: int = j * res + i
			var target: float
			if d < width:
				target = -river_depth * (1.0 - (d / width) * 0.5)
			else:
				# Valley walls: blend from bank height back to the land.
				var t: float = (d - width) / width
				target = lerpf(0.6, heights[idx], t * t)
			heights[idx] = minf(heights[idx], target)


func _build_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sand := Color(0.78, 0.7, 0.5)
	var grass := Color(0.42, 0.6, 0.27)
	var dry := Color(0.6, 0.62, 0.32)
	var hill := Color(0.36, 0.45, 0.24)
	var rock := Color(0.48, 0.44, 0.4)
	var mud := Color(0.35, 0.3, 0.22)
	for j in res:
		for i in res:
			var idx: int = j * res + i
			var h: float = heights[idx]
			var c: Color
			if h < Config.water_level - 0.2:
				c = mud
			elif h < Config.water_level + 1.0:
				c = sand
			else:
				c = dry.lerp(grass, clampf(h * 0.2, 0.0, 1.0)).lerp(hill, hilliness[idx])
				if h > 18.0:
					c = c.lerp(rock, clampf((h - 18.0) / 10.0, 0.0, 1.0))
			st.set_color(c)
			st.add_vertex(Vector3(_coord(i), h, _coord(j)))
	for j in res - 1:
		for i in res - 1:
			var a: int = j * res + i
			var b: int = a + 1
			var c2: int = a + res
			var d: int = c2 + 1
			st.add_index(a)
			st.add_index(b)
			st.add_index(c2)
			st.add_index(b)
			st.add_index(d)
			st.add_index(c2)
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	add_child(mi)


func _build_collision() -> void:
	# HeightMapShape3D is centered and spaced 1 unit apart, so heights are divided by the
	# cell size and the whole shape is scaled up evenly (uniform scale keeps physics happy).
	var shape := HeightMapShape3D.new()
	shape.map_width = res
	shape.map_depth = res
	var data := PackedFloat32Array()
	data.resize(res * res)
	for k in res * res:
		data[k] = heights[k] / cell
	shape.map_data = data
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.scale = Vector3(cell, cell, cell)
	body.add_child(cs)
	add_child(body)


func _build_water() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(half * 2.0, half * 2.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.15, 0.4, 0.65, 0.65)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.2
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.position = Vector3(0.0, Config.water_level, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# ---------------------------------------------------------------- queries

func height_at(x: float, z: float) -> float:
	var fx: float = clampf((x + half) / cell, 0.0, float(res - 1) - 0.001)
	var fz: float = clampf((z + half) / cell, 0.0, float(res - 1) - 0.001)
	var i: int = int(fx)
	var j: int = int(fz)
	var tx: float = fx - float(i)
	var tz: float = fz - float(j)
	var h00: float = heights[j * res + i]
	var h10: float = heights[j * res + i + 1]
	var h01: float = heights[(j + 1) * res + i]
	var h11: float = heights[(j + 1) * res + i + 1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


func gradient_at(x: float, z: float) -> Vector2:
	## Rise per meter in x and z.
	var e: float = 1.0
	var dx: float = (height_at(x + e, z) - height_at(x - e, z)) / (2.0 * e)
	var dz: float = (height_at(x, z + e) - height_at(x, z - e)) / (2.0 * e)
	return Vector2(dx, dz)


func is_water(x: float, z: float) -> bool:
	return height_at(x, z) < Config.water_level + 0.15


func ground_point(x: float, z: float) -> Vector3:
	return Vector3(x, height_at(x, z), z)


func clamp_to_map(p: Vector3) -> Vector3:
	var lim: float = half - 6.0
	p.x = clampf(p.x, -lim, lim)
	p.z = clampf(p.z, -lim, lim)
	return p


func random_dry_point(rng: RandomNumberGenerator, min_from_camp: float = 25.0) -> Vector3:
	for attempt in 60:
		var x: float = rng.randf_range(-half + 45.0, half - 45.0)
		var z: float = rng.randf_range(-half + 45.0, half - 45.0)
		if Vector2(x, z).length() < min_from_camp:
			continue
		if is_water(x, z):
			continue
		return ground_point(x, z)
	return ground_point(30.0, 30.0)
