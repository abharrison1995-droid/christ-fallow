extends Node3D
## Small embedded stones across the gravel bed. Each ford shares three low-poly meshes.

const Layout = preload("res://scripts/core/world_layout.gd")
const FordBed = preload("res://scripts/core/ford_bed.gd")
const World = preload("res://scripts/core/overhaul_world_layout.gd")
const Walkability = preload("res://scripts/core/overhaul_walkability.gd")
const GRID_STEP := 0.74
const FRINGE := 1.55
const VIEW_RANGE := 175.0
const SHAPE_SEEDS := [19, 81, 235]
const MATERIAL_NAMES := ["chalk stone", "slate", "warm stone"]


func build(layout: Layout, fords: Array[FordBed.Bed]) -> void:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.98
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var meshes: Array[ArrayMesh] = []
	for shape_seed in SHAPE_SEEDS:
		meshes.append(_stone_mesh(shape_seed, material))
	var palette := _palette()
	var river := layout.source.item_by_id(layout.source.barriers, "fallow_river")
	for bed in fords:
		var ford := Node3D.new()
		ford.name = bed.id
		ford.transform = bed.frame
		add_child(ford)
		_emit_stones(ford, layout, bed, river, meshes, palette)


func _emit_stones(ford: Node3D, layout: Layout, bed: FordBed.Bed, river: Dictionary,
		meshes: Array[ArrayMesh], palette: Array[Color]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = layout.source.height_seed ^ bed.id.hash()
	var transforms := [[], [], []]
	var colors := [[], [], []]
	var water_y: float = river["surface_y_m"]
	var steps := floori(bed.half_length / GRID_STEP)
	var rows := ceili((FordBed.MAX_HALF_WIDTH + FRINGE) / GRID_STEP)
	for i in range(-steps, steps + 1):
		for j in range(-rows, rows + 1):
			var across := i * GRID_STEP + rng.randf_range(-0.35, 0.35)
			var along := bed.center(across) + j * GRID_STEP + rng.randf_range(-0.35, 0.35)
			var cover := bed.weight(across, along)
			var lateral := absf(along - bed.center(across))
			var width := bed.half_width(across)
			var bank_taper := 1.0 - smoothstep(bed.half_length - FordBed.BANK_RUNOUT, bed.half_length, absf(across))
			var loose_stones := (1.0 - smoothstep(width, width + FRINGE, lateral)) * bank_taper * 0.10
			if rng.randf() >= maxf(cover * 0.88, loose_stones):
				continue
			var global_point := bed.frame * Vector3(across, 0.0, along)
			var point := Vector2(global_point.x, global_point.z)
			var ground := layout.heightfield.height_at(point)
			if water_y - ground > Walkability.MAX_WADE_DEPTH and World.barrier_contains(river, point):
				continue
			var shape := rng.randi_range(0, meshes.size() - 1)
			var size := lerpf(0.14, 0.61, pow(rng.randf(), 2.0))
			if cover < 0.5 and rng.randf() < 0.14:
				size *= 1.4
			var height := size * rng.randf_range(0.32, 0.62)
			var local := Vector3(across, ground - bed.frame.origin.y - height * 0.09, along)
			var rotation := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
			var stone_basis := Basis(rotation.x * size, rotation.y * height, rotation.z * size * rng.randf_range(0.68, 1.3))
			transforms[shape].append(Transform3D(stone_basis, local))
			colors[shape].append(palette[rng.randi_range(0, palette.size() - 1)].darkened(rng.randf_range(0.0, 0.24)))
	for i in meshes.size():
		_add_batch(ford, meshes[i], transforms[i], colors[i])


func _add_batch(ford: Node3D, mesh: ArrayMesh, transforms: Array, colors: Array) -> void:
	if transforms.is_empty():
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = transforms.size()
	for i in transforms.size():
		batch.set_instance_transform(i, transforms[i])
		batch.set_instance_color(i, colors[i])
	var stones := MultiMeshInstance3D.new()
	stones.multimesh = batch
	stones.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stones.visibility_range_end = VIEW_RANGE
	stones.visibility_range_end_margin = 20.0
	ford.add_child(stones)


func _stone_mesh(shape_seed: int, material: StandardMaterial3D) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = shape_seed
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	surface.set_smooth_group(-1)
	var ring := PackedVector3Array()
	var top := PackedVector3Array()
	for i in range(6):
		var angle := (TAU * i / 6.0) + rng.randf_range(-0.13, 0.13)
		var radius := rng.randf_range(0.41, 0.57)
		var point := Vector2.from_angle(angle) * radius
		ring.append(Vector3(point.x, rng.randf_range(-0.13, 0.10), point.y))
		top.append(Vector3(point.x * 0.69, rng.randf_range(0.28, 0.51), point.y * 0.69))
	for i in ring.size():
		var next := (i + 1) % ring.size()
		surface.add_vertex(ring[i])
		surface.add_vertex(ring[next])
		surface.add_vertex(top[i])
		surface.add_vertex(top[i])
		surface.add_vertex(ring[next])
		surface.add_vertex(top[next])
		surface.add_vertex(top[i])
		surface.add_vertex(top[next])
		surface.add_vertex(Vector3(0.04, 0.57, -0.06))
	surface.generate_normals()
	return surface.commit()


func _palette() -> Array[Color]:
	var palette: Array[Color] = [Color("a89872"), Color("697779"), Color("85785e")]
	var path := "res://assets/models/environment/world_crossing_shingle_mat.glb"
	if not ResourceLoader.exists(path, "PackedScene"):
		return palette
	var packed := load(path) as PackedScene
	if packed == null:
		return palette
	var sample := packed.instantiate()
	var parts := sample.find_children("*", "MeshInstance3D", true, false)
	if sample is MeshInstance3D:
		parts.push_front(sample)
	for part: MeshInstance3D in parts:
		if part.mesh == null:
			continue
		for slot in part.mesh.get_surface_count():
			var source := part.mesh.surface_get_material(slot) as StandardMaterial3D
			if source != null:
				var index := MATERIAL_NAMES.find(source.resource_name)
				if index >= 0:
					palette[index] = source.albedo_color.lerp(palette[index], 0.46)
	sample.free()
	return palette
