extends Node3D
## Optional Valley and Forest dressing and shingle at the authored Crown Ridges fords.

const World = preload("res://scripts/core/overhaul_world_layout.gd")
const Walkability = preload("res://scripts/core/overhaul_walkability.gd")
const CELL_M := 104.0
const SHINGLE_MODEL := "world_crossing_shingle_mat"
const SHINGLE_SPACING := 7.5
const SHINGLE_RANGE := 330.0
const SPECIES := {
	"home": [
		["flora_valley_oak", 19.0, 12.0, 540.0, 1.0, 1.95],
		["flora_valley_meadow_tuft", 6.25, 5.5, 135.0, 1.0, 2.25],
		["rock_outcrop_temperate_valley", 29.0, 14.0, 260.0, 0.6, 1.2],
	],
	"forest": [
		["flora_forest_canopy_giant", 9.0, 14.0, 660.0, 1.15, 2.55],
		["flora_forest_fern_cluster", 6.5, 5.5, 145.0, 1.0, 2.1],
		["rock_outcrop_dense_forest", 23.0, 15.0, 300.0, 0.7, 1.4],
	],
}
const REGIONAL_AUDIO := {
	"home": "ambience_awakening_valley",
	"forest": "ambience_sunbough_forest",
}

var imported_models := 0
var placed_instances := 0
var ford_patches: Dictionary = {}
var _ambience: Dictionary = {}
var _ambient_gain: Dictionary = {}
var _cached_region := ""
var _last_probe := Vector2.INF


static func has_visuals() -> bool:
	return ResourceLoader.exists("res://assets/models/environment/flora_valley_oak.glb", "PackedScene") \
		and ResourceLoader.exists("res://assets/models/environment/flora_forest_canopy_giant.glb", "PackedScene")


func build(layout: RefCounted, nav: RefCounted) -> void:
	_build_ford_shingle(layout)
	var road: Dictionary = layout.source.item_by_id(layout.source.routes, "home_forest_main")
	var line: PackedVector2Array = road["line"]
	var bounds := Rect2(line[0], Vector2.ZERO)
	for point in line:
		bounds = bounds.expand(point)
	bounds = bounds.grow(255.0)
	var rng := RandomNumberGenerator.new()
	for region_id: String in SPECIES:
		for profile: Array in SPECIES[region_id]:
			var model := MeshFactory.build_environment_mesh(profile[0])
			if model == null:
				continue
			imported_models += 1
			rng.seed = layout.source.height_seed ^ str(profile[0]).hash()
			var parts := _mesh_parts(model)
			var cells := _scatter(layout, nav, line, bounds, region_id, profile, rng)
			for cell: Vector2i in cells:
				_batch(parts, cells[cell], Vector3(cell.x * CELL_M, 0.0, cell.y * CELL_M), profile[3])
			model.free()
		var path: String = "res://assets/audio/ambience/%s.ogg" % REGIONAL_AUDIO[region_id]
		if ResourceLoader.exists(path, "AudioStream"):
			var player := AudioStreamPlayer.new()
			var loop := (load(path) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
			loop.loop = true
			player.stream = loop
			player.volume_db = -80.0
			add_child(player)
			_ambience[region_id] = player
			_ambient_gain[region_id] = 0.0


func _build_ford_shingle(layout: RefCounted) -> void:
	var model := MeshFactory.build_environment_mesh(SHINGLE_MODEL)
	if model == null:
		return
	var parts := _mesh_parts(model)
	model.free()
	if parts.is_empty():
		return
	var river: Dictionary = layout.source.item_by_id(layout.source.barriers, "fallow_river")
	var surface_y: float = river["surface_y_m"]
	var group := Node3D.new()
	group.name = "FordShingle"
	add_child(group)
	var half_width: float = river["half_width_m"]
	var count := floori(half_width / SHINGLE_SPACING)
	var rng := RandomNumberGenerator.new()
	for ford: Dictionary in layout.river_crossings():
		var center: Vector3 = ford["pos"]
		var frame: Transform3D = layout.river_frame(center)
		rng.seed = layout.source.height_seed ^ String(ford["id"]).hash()
		var patches: Array[Transform3D] = []
		for i in range(-count, count + 1):
			var at_world := frame * Vector3(i * SHINGLE_SPACING + rng.randf_range(-0.5, 0.5), 0.0, rng.randf_range(-0.36, 0.36))
			var at := Vector2(at_world.x, at_world.z)
			if not World.barrier_contains(river, at):
				continue
			var bed: Vector3 = layout.at(at)
			var depth := surface_y - bed.y
			if depth <= 0.02 or depth > Walkability.MAX_WADE_DEPTH:
				continue
			var size := Vector3(rng.randf_range(1.27, 1.48), rng.randf_range(0.62, 0.84), rng.randf_range(1.11, 1.49))
			var orientation := frame.basis * Basis(Vector3.UP, rng.randf_range(-0.16, 0.16))
			var patch_basis := Basis(orientation.x * size.x, orientation.y * size.y, orientation.z * size.z)
			patches.append(Transform3D(patch_basis, bed - center + Vector3.UP * 0.05))
		if patches.is_empty():
			continue
		ford_patches[ford["id"]] = patches.size()
		_batch(parts, patches, center, SHINGLE_RANGE, group)


func _scatter(layout: RefCounted, nav: RefCounted, line: PackedVector2Array, bounds: Rect2, region_id: String,
		profile: Array, rng: RandomNumberGenerator) -> Dictionary:
	var spacing: float = profile[1]
	var cells := {}
	var forest := region_id == "forest"
	var camp: Vector2 = layout.source.colony(region_id)["at"]
	var is_ground_cover: bool = profile[3] < 200.0
	for z in range(floori(bounds.position.y / spacing), ceili(bounds.end.y / spacing)):
		for x in range(floori(bounds.position.x / spacing), ceili(bounds.end.x / spacing)):
			var offset := Vector2(rng.randf_range(0.13, 0.87), rng.randf_range(0.13, 0.87))
			var point := (Vector2(x, z) + offset) * spacing
			var distance := World.distance_to_line(point, line)
			var max_distance := 260.0 if forest else 205.0
			var grouping := (sin(point.x * 0.037) * cos(point.y * 0.026) + 1.0) * 0.5
			var clearance := float(profile[2]) + grouping * 4.0
			if distance < clearance or distance > max_distance:
				continue
			var edge := 1.0 - smoothstep(max_distance * 0.65, max_distance, distance)
			if rng.randf() > edge * lerpf(0.55, 1.0, grouping):
				continue
			var camp_distance := point.distance_to(camp)
			if camp_distance < (22.0 if is_ground_cover else (75.0 if forest else 53.0)):
				continue
			if layout.source.region_at(point) != region_id:
				continue
			if layout.source.landmarks.any(func(site: Dictionary) -> bool: return point.distance_squared_to(site["at"]) < 11.0 ** 2):
				continue
			var world: Vector3 = layout.at(point)
			if (nav.terrain_flags(nav.world_to_cell(world)) & (Walkability.BLOCKING | Walkability.SHALLOWS)) != 0:
				continue
			var cell := Vector2i(floori(point.x / CELL_M), floori(point.y / CELL_M))
			if not cells.has(cell):
				cells[cell] = []
			var size := rng.randf_range(profile[4], profile[5])
			var rotation := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * size)
			cells[cell].append(Transform3D(rotation, world - Vector3(cell.x * CELL_M, 0.0, cell.y * CELL_M)))
			placed_instances += 1
	return cells


func _mesh_parts(model: Node3D) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		meshes.push_front(model)
	for child in meshes:
		var source := child as MeshInstance3D
		if source.mesh == null:
			continue
		var local := source.transform
		var parent := source.get_parent() as Node3D
		while parent != null:
			local = parent.transform * local
			parent = parent.get_parent() as Node3D
		var mesh := source.mesh.duplicate() as Mesh
		for surface in range(mesh.get_surface_count()):
			mesh.surface_set_material(surface, source.get_active_material(surface))
		parts.append({"mesh": mesh, "transform": local})
	return parts


func _batch(parts: Array[Dictionary], placements: Array, origin: Vector3, view_range: float,
		parent: Node3D = null) -> void:
	for part in parts:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = part["mesh"]
		batch.instance_count = placements.size()
		for i in placements.size():
			batch.set_instance_transform(i, (placements[i] as Transform3D) * (part["transform"] as Transform3D))
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.position = origin
		node.visibility_range_end = view_range
		node.visibility_range_end_margin = 25.0
		if view_range < 350.0:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(self if parent == null else parent).add_child(node)


func update_ambience(layout: RefCounted, focus: Vector3, delta: float) -> void:
	if _ambience.is_empty():
		return
	var point := Vector2(focus.x, focus.z)
	if point.distance_squared_to(_last_probe) >= 4.0:
		_last_probe = point
		_cached_region = layout.source.region_at(point)
	var volume := float(Preferences.get_value("ambience")) * 0.36
	for region_id: String in _ambience:
		var player: AudioStreamPlayer = _ambience[region_id]
		var target := volume if region_id == _cached_region else 0.0
		var gain := move_toward(float(_ambient_gain[region_id]), target, delta * 0.21)
		_ambient_gain[region_id] = gain
		player.volume_db = linear_to_db(maxf(gain, 0.0001))
		if gain > 0.0 and not player.playing:
			player.play()
		elif gain <= 0.0 and player.playing:
			player.stop()
