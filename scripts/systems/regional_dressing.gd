extends Node3D
## Candidate B regional dressing for all eight Crown Ridges regions, plus shingle at the authored fords.
##
## Props have no bodies of their own: trees, boulders and logs report solid footprints that SolidProps streams in
## around the Chieftain. Placement runs as deterministic jobs (road verges, regional silhouettes, feature bands
## and hand-composed vignettes) that share one exclusion grid. The grid keeps every road surface, ford lane,
## camp, shrine, outpost site, landmark and roadside point of interest clear. Results are batched into
## MultiMesh cells with role-based view ranges.

const World = preload("res://scripts/core/overhaul_world_layout.gd")
const Walkability = preload("res://scripts/core/overhaul_walkability.gd")
const FordBed = preload("res://scripts/core/ford_bed.gd")
const FordShingle = preload("res://scripts/systems/ford_shingle.gd")
const Profiles = preload("res://scripts/systems/regional_dressing_profiles.gd")
const Ambience = preload("res://scripts/systems/regional_ambience.gd")
const Atmosphere = preload("res://scripts/systems/regional_atmosphere.gd")

const NEAR_CELL_M := 128.0
const FAR_CELL_M := 320.0
const GRID_M := 64.0
const MAIN_ROAD_CLEAR_M := 5.5
const SIDE_ROAD_CLEAR_M := 3.5
const COVER_VIEW_M := 200.0
const POI_CLEAR_M := 3.2
enum Layer { VERGE, FIELD, BAND, ACCENT }
enum Context { ROAD, FIELD, BAND, CAMP, LANDMARK, POI, SHRINE, FORD }
const LOW_COVER := ["flora_valley_flowering_tussock", "flora_valley_meadow_tuft", "flora_forest_fern_cluster",
	"flora_shore_reed_fans", "flora_highlands_wind_turf", "rock_badlands_cooled_lava", "rock_canyon_sandstone_chips",
	"flora_peaks_alpine_cushion", "flora_marsh_grass_hummocks", "flora_marsh_root_knees", "riverbank_reeds",
	"flora_valley_willow_sedge"]
const CONTEXT_NAMES := ["road", "field", "band", "camp", "landmark", "poi", "shrine", "ford"]
## Trees block the Chieftain with a trunk cylinder of this radius in model units.
const SOLID_TRUNKS := {"flora_forest_canopy_giant": 0.55, "flora_valley_forked_alder": 0.28, "flora_valley_oak": 0.38,
	"windbent_pine": 0.32, "flora_forest_understory_yew": 0.22}
## Boulders and logs block with a box fitted to the model below knee height. Scree, chips, shelves and low cover
## stay walkable.
const SOLID_BLOCKS := ["flora_forest_hollow_log", "rock_badlands_broken_basalt", "rock_canyon_layered_ochre",
	"rock_forest_split_boulder", "rock_outcrop_dense_forest", "rock_outcrop_temperate_valley", "rock_peaks_frost_chert",
	"moss_limestone"]
## 6R R1: broadleaf canopies and green ground cover follow the calendar by material colour alone. Each named
## material's season colour is its own luminance times a hue, so lit and shaded leaf sets keep their contrast.
## Summer (index 1) is the shipped colour. Pines, yews and every non-green material keep their art.
const SEASON_LEAVES := {
	"Mat_OakLeaf": "oak", "Mat_OakLeaf_Lit": "oak", "alder leaf": "alder", "alder light": "alder",
	"Mat_Canopy": "canopy", "Mat_Canopy_Lit": "canopy",
	"Mat_Meadow": "grass", "sedge": "grass", "willow leaf": "grass", "wind turf": "grass", "Mat_Fern": "grass",
	"marsh grass": "grass", "reed blade": "grass",
}
## Per role: spring multiplier on the shipped colour, then autumn and winter hues applied to its luminance.
## Winter broadleaves keep dull brown dead leaves (no frost or pale shapes on the boughs); grass goes to straw.
const SEASON_HUES := {
	"oak": [Color(1.06, 1.16, 0.92), Color(1.60, 0.80, 0.30), Color(1.05, 0.80, 0.55)],
	"alder": [Color(1.06, 1.16, 0.92), Color(1.45, 1.10, 0.30), Color(0.98, 0.84, 0.58)],
	"canopy": [Color(1.06, 1.16, 0.92), Color(1.62, 0.95, 0.26), Color(1.02, 0.80, 0.56)],
	"grass": [Color(1.04, 1.12, 0.94), Color(1.28, 1.06, 0.48), Color(1.22, 1.10, 0.80)],
}
const TRUNK_HEIGHT_M := 3.0
const BLOCK_BAND_M := 0.8
const BLOCK_FILL := 0.85
const MIN_SOLID_HEIGHT_M := 0.45
const LANDMARK_RADIUS := {
	"cave": 15.0, "volcano": 18.0, "mountain": 15.0, "falls": 9.0, "cliff": 10.0, "spring": 8.5,
	"tree": 7.0, "bones": 8.0, "stones": 8.0, "vista": 6.0, "lake": 7.0, "apex": 8.0, "cache": 5.0,
}

var imported_models := 0
var placed_instances := 0
var build_msec := 0
## region -> {context name -> instances}
var region_counts: Dictionary = {}
## asset -> instances
var asset_counts: Dictionary = {}
## Flat audit of every placement: x, z, footprint radius, context. Used by the O10 verifier.
var audit := PackedFloat32Array()
var audit_regions := PackedStringArray()
var audit_assets := PackedStringArray()
## Solid footprints for SolidProps, SolidProps.RECORD_STRIDE floats each: kind, x, y, z, yaw, a, b, height.
var solids := PackedFloat32Array()
var atmosphere: Node3D
var ambience: Node

var _layout: RefCounted
var _nav: RefCounted
var _variants: Dictionary = {}
var _roads: Dictionary = {}
var _blocks: Dictionary = {}
var _batches: Dictionary = {}
var _route_lines: Array[PackedVector2Array] = []
## Writable deep copies of the profile constants. Godot 4.3 serves keyed reads of a read-only (const) Dictionary or
## Array through one shared slot, so worker-thread jobs must never index the constants directly.
var _regions: Dictionary = {}
var _group_settings: Dictionary = {}
var _wind: Dictionary = {}
const WARM_FRAMES := 4
var _warm_node: Node3D = null
var _warm_frames := 0
## [StandardMaterial3D, shipped albedo, role] for every seasonal leaf and grass material in the dressing.
var _season_materials: Array[Array] = []
var season := 1


static func has_visuals() -> bool:
	return ResourceLoader.exists("res://assets/models/environment/flora_valley_oak.glb", "PackedScene") \
		and ResourceLoader.exists("res://assets/models/environment/flora_forest_canopy_giant.glb", "PackedScene")


func build(layout: RefCounted, nav: RefCounted, fords: Array[FordBed.Bed]) -> void:
	var started := Time.get_ticks_msec()
	_layout = layout
	_nav = nav
	_regions = Profiles.REGIONS.duplicate(true)
	_group_settings = Profiles.GROUPING.duplicate(true)
	_wind = Profiles.WIND_YAW.duplicate(true)
	var shingle := FordShingle.new()
	shingle.name = "FordShingle"
	add_child(shingle)
	shingle.build(layout, fords)
	_index_roads()
	_index_exclusions(fords)
	_load_variants()
	var jobs: Array[Callable] = []
	for route: Dictionary in layout.source.routes:
		jobs.append(_verge_job.bind(route))
	for region_id: String in _regions:
		jobs.append(_field_job.bind(region_id))
		jobs.append(_band_job.bind(region_id))
	jobs.append(_camp_job)
	jobs.append(_landmark_job)
	jobs.append(_poi_job)
	jobs.append(_shrine_job)
	jobs.append(_ford_job.bind(fords))
	# Each job fills its own array, so worker threads never write to a shared container.
	var results: Array[Array] = []
	for i in jobs.size():
		results.append([])
	var task := WorkerThreadPool.add_group_task(func(index: int) -> void: results[index].append_array(jobs[index].call()),
		jobs.size(), -1, true, "Regional dressing")
	WorkerThreadPool.wait_for_group_task_completion(task)
	var seen := {}
	for placements: Array in results:
		for record: Array in placements:
			_commit(record, seen)
	_emit_batches()
	ambience = Ambience.new()
	ambience.name = "RegionalAmbience"
	add_child(ambience)
	ambience.setup(layout)
	atmosphere = Atmosphere.new()
	atmosphere.name = "RegionalAtmosphere"
	add_child(atmosphere)
	build_msec = Time.get_ticks_msec() - started
	print("REGIONAL DRESSING models=%d instances=%d batches=%d build=%d ms" % [imported_models, placed_instances, get_child_count(), build_msec])
	_warm_pipelines()


## Draws every dressing mesh once, instanced and plain, with each regional atmosphere emitter, a few centimetres in
## front of the active camera for the first frames. Vulkan then builds those pipelines during loading rather than
## the first time a region's props or particles come into view on the road.
func _warm_pipelines() -> void:
	if RenderingServer.get_rendering_device() == null:
		return
	var warm := Node3D.new()
	warm.name = "PipelineWarmup"
	add_child(warm)
	var meshes := {}
	for key: String in _variants:
		for part: Dictionary in _variants[key]["parts"]:
			meshes[part["mesh"]] = true
	var index := 0
	for mesh: Mesh in meshes:
		var offset := Vector3(float(index % 8) - 3.5, float(index / 8) - 2.0, 0.0) * 0.6
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = mesh
		multimesh.instance_count = 1
		multimesh.set_instance_transform(0, Transform3D.IDENTITY)
		var batched := MultiMeshInstance3D.new()
		batched.multimesh = multimesh
		batched.position = offset
		warm.add_child(batched)
		var plain := MeshInstance3D.new()
		plain.mesh = mesh
		plain.position = offset + Vector3(0.3, 0.0, 0.0)
		warm.add_child(plain)
		index += 1
	if atmosphere != null:
		for emitter: GPUParticles3D in atmosphere.emitters.values():
			var copy := emitter.duplicate() as GPUParticles3D
			copy.visible = true
			copy.emitting = true
			copy.amount_ratio = 1.0
			copy.position = Vector3.ZERO
			warm.add_child(copy)
	# A frame counter rather than an await: a suspended coroutine would hold these meshes on its stack, and a reload
	# that frees the dressing mid-warm-up would leave them alive until engine shutdown.
	_warm_node = warm
	_warm_frames = WARM_FRAMES
	_place_warm_node()
	set_process(true)


func _process(_delta: float) -> void:
	if _warm_node == null:
		set_process(false)
		return
	_warm_frames -= 1
	if _warm_frames > 0:
		_place_warm_node()
		return
	remove_child(_warm_node)
	_warm_node.queue_free()
	_warm_node = null
	set_process(false)


func _place_warm_node() -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera != null:
		_warm_node.global_transform = Transform3D(camera.global_basis.scaled(Vector3.ONE * 0.02),
			camera.global_position - camera.global_basis.z * 0.6)


func update_ambience(layout: RefCounted, focus: Vector3, delta: float) -> void:
	if ambience != null:
		ambience.update(layout, focus, delta)
	if atmosphere != null:
		var camera := get_viewport().get_camera_3d()
		atmosphere.update(layout, focus, camera.global_position if camera != null else focus, delta)


## Recolours the broadleaf canopies and green ground cover for the season (0 spring .. 3 winter).
func apply_season(next: int) -> void:
	season = clampi(next, 0, 3)
	for entry: Array in _season_materials:
		(entry[0] as StandardMaterial3D).albedo_color = season_color(entry[1], str(entry[2]), season)


static func season_color(shipped: Color, role: String, for_season: int) -> Color:
	var hues: Array = SEASON_HUES.get(role, [])
	if hues.is_empty() or for_season == 1:
		return shipped
	var hue: Color = hues[0 if for_season == 0 else for_season - 1]
	if for_season == 0:
		return Color(shipped.r * hue.r, shipped.g * hue.g, shipped.b * hue.b, shipped.a)
	var luminance := shipped.r * 0.30 + shipped.g * 0.59 + shipped.b * 0.11
	return Color(luminance * hue.r, luminance * hue.g, luminance * hue.b, shipped.a)


func seasonal_material_count() -> int:
	return _season_materials.size()


## Exposes the mounted ambience players to verifiers that predate the regional ambience mixer.
var _ambience: Dictionary:
	get:
		return ambience.players if ambience != null else {}


# --- indexing ------------------------------------------------------------------------------------------------

func _cell(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x / GRID_M), floori(point.y / GRID_M))


func _insert(grid: Dictionary, a: Vector2, b: Vector2, reach: float, entry: Array) -> void:
	var area := Rect2(a, Vector2.ZERO).expand(b).grow(reach)
	var first := _cell(area.position)
	var last := _cell(area.end)
	for z in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var key := Vector2i(x, z)
			if not grid.has(key):
				grid[key] = []
			grid[key].append(entry)


func _index_roads() -> void:
	for route: Dictionary in _layout.source.routes:
		var line: PackedVector2Array = route["line"]
		_route_lines.append(line)
		var surface := SIDE_ROAD_CLEAR_M if route["kind"] == "alternate" else MAIN_ROAD_CLEAR_M
		for i in range(1, line.size()):
			_insert(_roads, line[i - 1], line[i], 60.0, [line[i - 1], line[i], surface])


## Exclusion shapes are capsules [a, b, radius for all props, radius for large props].
func _index_exclusions(fords: Array[FordBed.Bed]) -> void:
	var source: Resource = _layout.source
	for colony: Dictionary in source.colonies:
		_exclude(colony["at"], colony["at"], 26.0, 66.0)
	for site: Dictionary in source.outposts:
		_exclude(site["at"], site["at"], 12.0, 20.0)
	for site: Dictionary in source.landmarks:
		var radius: float = LANDMARK_RADIUS.get(site["kind"], 7.0) * (1.4 if site.get("signature") == true else 1.0)
		_exclude(site["at"], site["at"], radius, radius + 4.0)
	for site: Dictionary in source.shrine_candidates:
		_exclude(site["at"], site["at"], 6.5, 10.0)
	for site: Dictionary in source.points_of_interest:
		_exclude(site["at"], site["at"], 2.5, 4.0)
		var feature := feature_position(site)
		_exclude(feature, feature, POI_CLEAR_M, POI_CLEAR_M + 1.5)
	for bed in fords:
		var a := bed.frame * Vector3(-bed.half_length - 10.0, 0.0, 0.0)
		var b := bed.frame * Vector3(bed.half_length + 10.0, 0.0, 0.0)
		_exclude(Vector2(a.x, a.z), Vector2(b.x, b.z), 9.0, 16.0)
	for beacon: Vector3 in _layout.antler_beacon_positions:
		_exclude(Vector2(beacon.x, beacon.z), Vector2(beacon.x, beacon.z), 2.5, 4.0)
	if _layout.obsidian_cache_position != null:
		var cache: Vector3 = _layout.obsidian_cache_position
		_exclude(Vector2(cache.x, cache.z), Vector2(cache.x, cache.z), 5.0, 8.0)


func _exclude(a: Vector2, b: Vector2, all_radius: float, large_radius: float) -> void:
	_insert(_blocks, a, b, large_radius, [a, b, all_radius, large_radius])


## Distance from the nearest road centreline, capped at 60 m.
func road_distance(point: Vector2) -> float:
	var nearest := 60.0
	var entries: Array = _roads.get(_cell(point), [])
	for entry: Array in entries:
		var on_line := Geometry2D.get_closest_point_to_segment(point, entry[0], entry[1])
		nearest = minf(nearest, point.distance_to(on_line))
	return nearest


## True when a prop footprint would touch a road surface.
func touches_road(point: Vector2, footprint: float) -> bool:
	var entries: Array = _roads.get(_cell(point), [])
	for entry: Array in entries:
		var on_line := Geometry2D.get_closest_point_to_segment(point, entry[0], entry[1])
		if point.distance_to(on_line) < float(entry[2]) + footprint:
			return true
	return false


func _blocked(point: Vector2, footprint: float, large: bool) -> bool:
	var entries: Array = _blocks.get(_cell(point), [])
	for entry: Array in entries:
		var on_line := Geometry2D.get_closest_point_to_segment(point, entry[0], entry[1])
		var radius: float = entry[3] if large else entry[2]
		if point.distance_to(on_line) < radius + footprint * 0.5:
			return true
	return false


# --- model variants --------------------------------------------------------------------------------------------

func _variant_key(asset: String, species: Dictionary) -> String:
	var tint: Color = species.get("tint", Color.WHITE)
	return "%s|%s|%.2f" % [asset, tint.to_html(false), float(species.get("frost", 0.0))]


func _load_variants() -> void:
	var wanted := {}
	for region_id: String in _regions:
		var profile: Dictionary = _regions[region_id]
		for layer: String in ["verge", "field"]:
			for species: Dictionary in profile[layer]:
				wanted[_variant_key(species["asset"], species)] = [species["asset"], species]
				if species.has("ring"):
					wanted[_variant_key(species["ring"], {})] = [species["ring"], {}]
		var band: Dictionary = profile["band"]
		for species: Dictionary in band.get("species", []):
			wanted[_variant_key(species["asset"], species)] = [species["asset"], species]
		for species in _accent_species(region_id).values():
			wanted[_variant_key(species["asset"], species)] = [species["asset"], species]
	var loaded := {}
	for key: String in wanted:
		var asset: String = wanted[key][0]
		var species: Dictionary = wanted[key][1]
		var model := MeshFactory.build_environment_mesh(asset)
		if model == null:
			continue
		if not loaded.has(asset):
			loaded[asset] = true
			imported_models += 1
		var parts := _mesh_parts(model, species.get("tint", Color.WHITE), float(species.get("frost", 0.0)))
		model.free()
		if parts.is_empty():
			continue
		var box: AABB = parts[0]["aabb"]
		for part in parts:
			box = box.merge(part["aabb"])
		_variants[key] = {"parts": parts, "radius": maxf(box.size.x, box.size.z) * 0.5,
			"height": box.size.y, "base": box.position.y, "solid": _solid_profile(asset, parts, box)}


## [kind, centre x, centre z, a, b, height] in model units, or [] for walkable dressing.
func _solid_profile(asset: String, parts: Array[Dictionary], box: AABB) -> Array:
	if SOLID_TRUNKS.has(asset):
		return [0, 0.0, 0.0, float(SOLID_TRUNKS[asset]), 0.0, TRUNK_HEIGHT_M]
	if not asset in SOLID_BLOCKS:
		return []
	var band := AABB()
	var found := false
	for part in parts:
		var local: Transform3D = part["transform"]
		var mesh: Mesh = part["mesh"]
		for surface in range(mesh.get_surface_count()):
			var vertices: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for vertex in vertices:
				var point := local * vertex
				if point.y > box.position.y + BLOCK_BAND_M:
					continue
				if found:
					band = band.expand(point)
				else:
					band = AABB(point, Vector3.ZERO)
					found = true
	if not found:
		return []
	var center := band.get_center()
	return [1, center.x, center.z, band.size.x * 0.5 * BLOCK_FILL, band.size.z * 0.5 * BLOCK_FILL, box.end.y]


func _mesh_parts(model: Node3D, tint: Color, frost: float) -> Array[Dictionary]:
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
			var material := source.get_active_material(surface)
			if (tint != Color.WHITE or frost > 0.0) and material is StandardMaterial3D:
				var shaded := (material as StandardMaterial3D).duplicate() as StandardMaterial3D
				shaded.albedo_color = (shaded.albedo_color * tint).lerp(Color("e9eef2"), frost)
				material = shaded
			if material is StandardMaterial3D and SEASON_LEAVES.has(material.resource_name):
				# Own copy, so the season never edits the imported resource other scenes share.
				var seasonal := (material as StandardMaterial3D).duplicate() as StandardMaterial3D
				_season_materials.append([seasonal, seasonal.albedo_color, SEASON_LEAVES[material.resource_name]])
				material = seasonal
			mesh.surface_set_material(surface, material)
		parts.append({"mesh": mesh, "transform": local, "aabb": local * source.mesh.get_aabb()})
	return parts


func _accent_species(region_id: String) -> Dictionary:
	var accent: Dictionary = _regions[region_id]["accent"]
	var result := {}
	for role: String in ["tall", "mid", "rock", "cover", "stone", "log"]:
		if not accent.has(role):
			continue
		var species := {"asset": accent[role]}
		if accent.has("tint_" + role):
			species["tint"] = accent["tint_" + role]
		if accent.has("frost_" + role):
			species["frost"] = accent["frost_" + role]
		# Accents reuse the regional tints of matching verge species.
		for verge: Dictionary in _regions[region_id]["verge"]:
			if verge["asset"] == accent[role] and not species.has("tint") and not species.has("frost"):
				if verge.has("tint"):
					species["tint"] = verge["tint"]
				if verge.has("frost"):
					species["frost"] = verge["frost"]
		result[role] = species
	return result


# --- placement jobs (run on worker threads; read-only access to shared state) -------------------------------

func _rng(label: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_layout.source.height_seed) ^ label.hash()
	return rng


func _grouping(region_id: String, point: Vector2) -> float:
	var settings: Array = _group_settings[region_id]
	var f: float = settings[0]
	var value := sin(point.x * f + 1.3) * cos(point.y * f * 0.83 + 0.4) + 0.6 * sin((point.x + point.y) * f * 0.47 + 2.1)
	return clampf(value * 0.36 + 0.5, 0.0, 1.0)


func _verge_job(route: Dictionary) -> Array:
	var out: Array = []
	var line: PackedVector2Array = route["line"]
	var length := World.line_length(line)
	var side_road: bool = route["kind"] == "alternate"
	var source: Resource = _layout.source
	# Region per 8 m along the line, so species only dress their own region.
	var regions := PackedStringArray()
	var step := 8.0
	for i in range(ceili(length / step) + 1):
		regions.append(source.region_at(World.point_at_distance(line, i * step)))
	for region_id: String in _regions:
		if not regions.has(region_id):
			continue
		for species: Dictionary in _regions[region_id]["verge"]:
			var rng := _rng("%s|%s" % [route["id"], species["asset"]])
			var spacing: float = species["spacing"]
			var reach: float = float(species["reach"]) * (0.6 if side_road else 1.0)
			var chance: float = float(species["chance"]) * (0.65 if side_road else 1.0)
			var carve: float = _group_settings[region_id][1]
			var along := rng.randf() * spacing
			while along < length:
				if regions[mini(regions.size() - 1, int(along / step))] == region_id:
					var point := World.point_at_distance(line, along)
					var tangent := (World.point_at_distance(line, along + 2.0) - World.point_at_distance(line, along - 2.0)).normalized()
					var normal := tangent.orthogonal()
					for side: float in [-1.0, 1.0]:
						var lateral: float = species["clear"]
						while lateral <= reach:
							var at := point + normal * side * (lateral + rng.randf() * spacing * 0.8) + tangent * rng.randf_range(-0.5, 0.5) * spacing
							lateral += spacing
							var edge := 1.0 - smoothstep(reach * 0.55, reach, point.distance_to(at))
							if rng.randf() > chance * edge * lerpf(1.0 - carve, 1.0, _grouping(region_id, at)):
								continue
							_place(out, at, species, region_id, Context.ROAD, tangent, rng, true)
				along += spacing
	return out


func _field_job(region_id: String) -> Array:
	var out: Array = []
	var profile: Dictionary = _regions[region_id]
	var outline: PackedVector2Array = _layout.source.item_by_id(_layout.source.regions, region_id)["outline"]
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for vertex in outline:
		bounds = bounds.expand(vertex)
	for species: Dictionary in profile["field"]:
		var rng := _rng("field|%s|%s" % [region_id, species["asset"]])
		var spacing: float = species["spacing"]
		var carve: float = _group_settings[region_id][1]
		for z in range(floori(bounds.position.y / spacing), ceili(bounds.end.y / spacing)):
			for x in range(floori(bounds.position.x / spacing), ceili(bounds.end.x / spacing)):
				var at := (Vector2(x, z) + Vector2(rng.randf_range(0.1, 0.9), rng.randf_range(0.1, 0.9))) * spacing
				if rng.randf() > float(species["chance"]) * lerpf(1.0 - carve, 1.0, _grouping(region_id, at) ** 1.6):
					continue
				if not Geometry2D.is_point_in_polygon(at, outline) or road_distance(at) < float(species["clear"]):
					continue
				_place(out, at, species, region_id, Context.FIELD, Vector2.RIGHT, rng, true)
	return out


func _band_job(region_id: String) -> Array:
	var out: Array = []
	var band: Dictionary = _regions[region_id]["band"]
	if band.is_empty():
		return out
	var source: Resource = _layout.source
	var kind: String = band["kind"]
	var lines: Array[Array] = []
	match kind:
		"river":
			var river: Dictionary = source.item_by_id(source.barriers, "fallow_river")
			lines.append([river["line"], float(river["half_width_m"]) - 1.5, false])
		"lake":
			var lake: Dictionary = source.item_by_id(source.barriers, "lake")
			lines.append([lake["shore"], -1.5, true])
		"lava":
			for barrier: Dictionary in source.barriers:
				if barrier["kind"] == "lava":
					if barrier.has("outline"):
						lines.append([barrier["outline"], 2.0, true])
					else:
						lines.append([barrier["line"], float(barrier["half_width_m"]) + 2.0, false])
	for species: Dictionary in band["species"]:
		var rng := _rng("band|%s|%s" % [region_id, species["asset"]])
		if kind == "slope":
			_slope_band(out, region_id, species, rng)
			continue
		for entry in lines:
			var line: PackedVector2Array = entry[0]
			if entry[2]:
				line = line.duplicate()
				line.append(line[0])
			var offset: float = entry[1]
			var length := World.line_length(line)
			var spacing: float = species["spacing"]
			var along := rng.randf() * spacing
			var outward := _outward_sign(line) if entry[2] else 0.0
			while along < length:
				var point := World.point_at_distance(line, along)
				var tangent := (World.point_at_distance(line, minf(length, along + 2.0)) - World.point_at_distance(line, maxf(0.0, along - 2.0))).normalized()
				var sides := [outward] if entry[2] else [-1.0, 1.0]
				for side: float in sides:
					var at := point + tangent.orthogonal() * side * (offset + rng.randf() * float(species["reach"]))
					if rng.randf() <= float(species["chance"]) and source.region_at(at) == region_id:
						_place(out, at, species, region_id, Context.BAND, tangent, rng, true)
				along += spacing
	return out


## Closed outlines: which normal side of `orthogonal()` points away from the polygon.
func _outward_sign(line: PackedVector2Array) -> float:
	var a := line[0]
	var b := line[1]
	var mid := (a + b) * 0.5 + (b - a).normalized().orthogonal() * 3.0
	return -1.0 if Geometry2D.is_point_in_polygon(mid, line) else 1.0


func _slope_band(out: Array, region_id: String, species: Dictionary, rng: RandomNumberGenerator) -> void:
	var outline: PackedVector2Array = _layout.source.item_by_id(_layout.source.regions, region_id)["outline"]
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for vertex in outline:
		bounds = bounds.expand(vertex)
	var spacing: float = species["spacing"]
	var probes := [Vector2(8, 0), Vector2(-8, 0), Vector2(0, 8), Vector2(0, -8), Vector2(5.6, 5.6), Vector2(-5.6, -5.6)]
	for z in range(floori(bounds.position.y / spacing), ceili(bounds.end.y / spacing)):
		for x in range(floori(bounds.position.x / spacing), ceili(bounds.end.x / spacing)):
			var at := (Vector2(x, z) + Vector2(rng.randf_range(0.1, 0.9), rng.randf_range(0.1, 0.9))) * spacing
			if rng.randf() > float(species["chance"]):
				continue
			var near_cliff := false
			for probe: Vector2 in probes:
				var flags: int = _nav.terrain_flags(_nav.world_to_cell(Vector3(at.x + probe.x, 0.0, at.y + probe.y)))
				if (flags & (Walkability.SLOPE | Walkability.CLIFF)) != 0:
					near_cliff = true
					break
			if near_cliff and Geometry2D.is_point_in_polygon(at, outline):
				_place(out, at, species, region_id, Context.BAND, Vector2.RIGHT, rng, true)


## Paired gateway props flank every road 70–100 m from each camp, with a stacked waymark cairn.
func _camp_job() -> Array:
	var out: Array = []
	var source: Resource = _layout.source
	for colony: Dictionary in source.colonies:
		var region_id: String = colony["region"]
		var accents := _accent_species(region_id)
		var rng := _rng("camp|" + colony["id"])
		for route: Dictionary in source.routes:
			if route["from"] != colony["id"] and route["to"] != colony["id"]:
				continue
			var line: PackedVector2Array = route["line"]
			var length := World.line_length(line)
			var forward: bool = route["from"] == colony["id"]
			for station: float in [72.0, 99.0]:
				var along: float = station if forward else length - station
				var point := World.point_at_distance(line, along)
				var tangent := (World.point_at_distance(line, along + 2.0) - World.point_at_distance(line, along - 2.0)).normalized()
				for side: float in [-1.0, 1.0]:
					var base := point + tangent.orthogonal() * side * rng.randf_range(10.5, 12.5)
					_accent(out, base, accents["tall"], region_id, Context.CAMP, tangent, rng, rng.randf_range(1.5, 2.1))
					_accent(out, base + tangent * 2.4 + tangent.orthogonal() * side * 2.2, accents["rock"], region_id, Context.CAMP, tangent, rng, rng.randf_range(1.0, 1.5))
					for i in range(4):
						_accent(out, base + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(2.5, 5.0), accents["cover"], region_id, Context.CAMP, tangent, rng, rng.randf_range(1.0, 1.6))
			var cairn_along := 86.0 if forward else length - 86.0
			var cairn_point := World.point_at_distance(line, cairn_along)
			var cairn_tangent := (World.point_at_distance(line, cairn_along + 2.0) - World.point_at_distance(line, cairn_along - 2.0)).normalized()
			_cairn(out, cairn_point + cairn_tangent.orthogonal() * 9.0, accents["stone"], region_id, Context.CAMP, rng, 4)
	return out


## Landmarks get a framed vignette that leaves their road-facing side open.
func _landmark_job() -> Array:
	var out: Array = []
	for site: Dictionary in _layout.source.landmarks:
		var region_id: String = site["region"]
		if not _regions.has(region_id):
			continue
		var accents := _accent_species(region_id)
		var rng := _rng("landmark|" + site["id"])
		var center: Vector2 = site["at"]
		var radius: float = LANDMARK_RADIUS.get(site["kind"], 7.0) * (1.4 if site.get("signature") == true else 1.0)
		var open_toward := _road_heading(center, rng)
		var roles := ["tall", "rock", "mid", "rock", "tall", "mid"]
		var count := 6 if site["kind"] in ["vista", "spring", "stones", "bones"] else 5
		for i in range(count):
			var angle := open_toward + deg_to_rad(65.0) + i * deg_to_rad(230.0) / float(count - 1) + rng.randf_range(-0.15, 0.15)
			var at := center + Vector2.from_angle(angle) * (radius + rng.randf_range(3.0, 7.5))
			var role: String = roles[i % roles.size()]
			if accents.has(role):
				_accent(out, at, accents[role], region_id, Context.LANDMARK, Vector2.from_angle(angle + PI * 0.5), rng, rng.randf_range(1.2, 1.9))
			for j in range(3):
				_accent(out, at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(1.5, 3.5), accents["cover"], region_id, Context.LANDMARK, Vector2.RIGHT, rng, rng.randf_range(0.9, 1.5))
		if site["kind"] == "vista":
			_cairn(out, center + Vector2.from_angle(open_toward + PI) * (radius + 2.0), accents["stone"], region_id, Context.LANDMARK, rng, 5)
	return out


## Roadside points of interest get a small backdrop behind the feature so each one reads at the cadence.
func _poi_job() -> Array:
	var out: Array = []
	var source: Resource = _layout.source
	for site: Dictionary in source.points_of_interest:
		var region_id: String = site["region"]
		var accents := _accent_species(region_id)
		var rng := _rng("poi|" + site["id"])
		var feature := feature_position(site)
		var tangent := _poi_tangent(site)
		var away: Vector2 = (feature - (site["at"] as Vector2)).normalized()
		_accent(out, feature + away * 7.5 + tangent * rng.randf_range(-2.5, 2.5), accents["tall"], region_id, Context.POI, tangent, rng, rng.randf_range(1.2, 1.7))
		_accent(out, feature + away * 5.0 - tangent * 4.5, accents["rock"], region_id, Context.POI, tangent, rng, rng.randf_range(0.9, 1.4))
		for i in range(4):
			var side := -1.0 if i % 2 == 0 else 1.0
			_accent(out, feature + away * rng.randf_range(3.5, 6.5) + tangent * side * rng.randf_range(3.5, 6.0), accents["cover"], region_id, Context.POI, tangent, rng, rng.randf_range(0.9, 1.4))
		if site["kind"] == "vista":
			_cairn(out, feature + away * 4.5 + tangent * 5.0, accents["stone"], region_id, Context.POI, rng, 4)
	return out


func _poi_tangent(site: Dictionary) -> Vector2:
	var road: PackedVector2Array = _layout.source.item_by_id(_layout.source.routes, site["route"])["line"]
	var meters: float = site["meters"]
	return (World.point_at_distance(road, meters + 4.0) - World.point_at_distance(road, meters - 4.0)).normalized()


## Where WorldSites stands the roadside feature: 6 m off the road, away from any barrier.
func feature_position(site: Dictionary) -> Vector2:
	var offset := _poi_tangent(site).orthogonal() * 6.0
	var at: Vector2 = site["at"]
	return at + offset if _layout.source.barrier_at(at + offset).is_empty() else at - offset


## Shrines sit in a loose ring of regional stones with the approach left open.
func _shrine_job() -> Array:
	var out: Array = []
	for site: Dictionary in _layout.source.shrine_candidates:
		var region_id: String = site["region"]
		var accents := _accent_species(region_id)
		var rng := _rng("shrine|" + site["id"])
		var center: Vector2 = site["at"]
		var open_toward := _road_heading(center, rng)
		for i in range(5):
			var angle := open_toward + deg_to_rad(75.0) + i * deg_to_rad(52.0)
			var at := center + Vector2.from_angle(angle) * rng.randf_range(9.0, 12.5)
			_accent(out, at, accents["rock" if i % 2 == 0 else "mid"], region_id, Context.SHRINE, Vector2.from_angle(angle + PI * 0.5), rng, rng.randf_range(1.0, 1.6))
			_accent(out, at + Vector2.from_angle(rng.randf() * TAU) * 2.0, accents["cover"], region_id, Context.SHRINE, Vector2.RIGHT, rng, rng.randf_range(0.9, 1.4))
	return out


## Bank vegetation flanks each ford outside its wading lanes so the crossing reads as an opening.
func _ford_job(fords: Array[FordBed.Bed]) -> Array:
	var out: Array = []
	for bed in fords:
		var rng := _rng("ford|" + bed.id)
		for side: float in [-1.0, 1.0]:
			for flank: float in [-1.0, 1.0]:
				for i in range(5):
					var local := Vector3(side * (bed.half_length + rng.randf_range(-6.0, 4.0)), 0.0, flank * rng.randf_range(15.0, 24.0))
					var point := bed.frame * local
					var at := Vector2(point.x, point.z)
					var region_id: String = _layout.source.region_at(at)
					if not _regions.has(region_id):
						continue
					var accents := _accent_species(region_id)
					var role := "cover" if i > 1 else ("mid" if i == 1 else "tall")
					_accent(out, at, accents[role], region_id, Context.FORD, Vector2.RIGHT, rng, rng.randf_range(1.0, 1.6), true)
	return out


func _road_heading(center: Vector2, rng: RandomNumberGenerator) -> float:
	var best := INF
	var heading := rng.randf() * TAU
	for line in _route_lines:
		for i in range(1, line.size()):
			var on_line := Geometry2D.get_closest_point_to_segment(center, line[i - 1], line[i])
			var distance := center.distance_squared_to(on_line)
			if distance < best and distance > 0.01:
				best = distance
				heading = (on_line - center).angle()
	return heading


func _accent(out: Array, at: Vector2, species: Dictionary, region_id: String, context: int, tangent: Vector2,
		rng: RandomNumberGenerator, scale: float, wet: bool = false) -> void:
	var spec := species.duplicate()
	spec["scale"] = [scale, scale]
	spec["clear"] = 0.0
	# Accent roles read from different distances; low cover neither casts shadows nor draws far.
	var cover: bool = species["asset"] in LOW_COVER
	spec["shadow"] = not cover
	spec["view"] = 150.0 if cover else (380.0 if scale < 1.3 else 560.0)
	if wet:
		spec["wet"] = true
	_place(out, at, spec, region_id, context, tangent, rng, false)


func _cairn(out: Array, at: Vector2, species: Dictionary, region_id: String, context: int,
		rng: RandomNumberGenerator, layers: int) -> void:
	var spec := species.duplicate()
	spec["scale"] = [0.55, 0.7]
	spec["stack"] = layers
	spec["clear"] = 0.0
	spec["view"] = 620.0
	spec["shadow"] = true
	_place(out, at, spec, region_id, context, Vector2.RIGHT, rng, false)


## Validates a candidate and appends placement records. Records are [variant key, transform, context, region,
## footprint, view, shadow].
func _place(out: Array, at: Vector2, species: Dictionary, region_id: String, context: int, tangent: Vector2,
		rng: RandomNumberGenerator, check_region: bool) -> void:
	var key := _variant_key(species["asset"], species)
	if not _variants.has(key):
		return
	var info: Dictionary = _variants[key]
	var scale_range: Array = species["scale"]
	var count := 1
	if species.has("cluster"):
		var cluster: Array = species["cluster"]
		count = rng.randi_range(cluster[0], cluster[1])
	var view: float = species.get("view", 300.0)
	var large := float(info["height"]) * float(scale_range[1]) > 1.6
	for n in range(count):
		var point := at
		if n > 0:
			point += Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.6, 1.0) * float(species.get("radius", 2.0))
		var size := rng.randf_range(scale_range[0], scale_range[1]) * (rng.randf_range(0.7, 1.0) if n > 0 else 1.0)
		var footprint := float(info["radius"]) * size
		if check_region and _layout.source.region_at(point) != region_id:
			continue
		if touches_road(point, footprint) or _blocked(point, footprint, large and context != Context.LANDMARK):
			continue
		if float(species.get("clear", 0.0)) > 0.0 and road_distance(point) < float(species["clear"]):
			continue
		var world := Vector3(point.x, 0.0, point.y)
		var flags: int = _nav.terrain_flags(_nav.world_to_cell(world))
		if (flags & Walkability.BLOCKING) != 0 or ((flags & Walkability.SHALLOWS) != 0 and species.get("wet") != true):
			continue
		var ground: Vector3 = _layout.at(point)
		var gradient := _gradient(point)
		var yaw := _yaw(species.get("turn", "random"), region_id, tangent, gradient, rng)
		var sink := minf(footprint * gradient.length(), float(info["height"]) * size * 0.3) + 0.04 * size
		var layers := int(species.get("stack", 1))
		var lift := 0.0
		for layer in range(layers):
			var layer_size := size * (1.0 - 0.17 * layer)
			var basis := Basis(Vector3.UP, yaw + (rng.randf_range(-0.55, 0.55) if layer > 0 else 0.0)).scaled(Vector3.ONE * layer_size)
			var jitter := Vector3(rng.randf_range(-0.18, 0.18), 0.0, rng.randf_range(-0.18, 0.18)) * layer_size if layer > 0 else Vector3.ZERO
			out.append([key, Transform3D(basis, ground + Vector3(0.0, lift - sink, 0.0) + jitter), context, region_id,
				footprint, view, species.get("shadow", false) == true])
			lift += (float(info["height"]) + float(info["base"])) * layer_size * 0.74
		if species.has("ring"):
			var ring_key := _variant_key(species["ring"], {})
			if _variants.has(ring_key):
				for r in range(rng.randi_range(3, 5)):
					var offset := Vector2.from_angle(r * TAU / 4.0 + rng.randf_range(-0.4, 0.4)) * footprint * rng.randf_range(0.55, 0.9)
					var ring_point := point + offset
					if touches_road(ring_point, 1.0):
						continue
					var ring_ground: Vector3 = _layout.at(ring_point)
					out.append([ring_key, Transform3D(Basis(Vector3.UP, offset.angle()).scaled(Vector3.ONE * size * 0.8), ring_ground),
						context, region_id, 1.0, 190.0, false])


func _gradient(point: Vector2) -> Vector2:
	var dx: float = _layout.at(point + Vector2(1.5, 0.0)).y - _layout.at(point - Vector2(1.5, 0.0)).y
	var dz: float = _layout.at(point + Vector2(0.0, 1.5)).y - _layout.at(point - Vector2(0.0, 1.5)).y
	return Vector2(dx, dz) / 3.0


func _yaw(mode: String, region_id: String, tangent: Vector2, gradient: Vector2, rng: RandomNumberGenerator) -> float:
	match mode:
		"wind":
			return deg_to_rad(float(_wind[region_id])) + rng.randf_range(-0.22, 0.22)
		"road", "feature":
			return atan2(-tangent.y, tangent.x) + rng.randf_range(-0.18, 0.18)
		"slope":
			if gradient.length_squared() > 0.0004:
				# Long axis runs across the fall line, like scree spilled from the slope above.
				return atan2(gradient.x, gradient.y) + rng.randf_range(-0.25, 0.25)
	return rng.randf_range(0.0, TAU)


# --- batching ----------------------------------------------------------------------------------------------

func _commit(record: Array, seen: Dictionary) -> void:
	var transform: Transform3D = record[1]
	var key: String = record[0]
	var context: int = record[2]
	# Overlapping road corridors near camps sample the same ground twice.
	var spot := Vector3i(floori(transform.origin.x / 0.9), floori(transform.origin.z / 0.9), key.hash())
	if seen.has(spot) and context == Context.ROAD:
		return
	seen[spot] = true
	var region_id: String = record[3]
	var far := context == Context.FIELD
	var cell_m := FAR_CELL_M if far else NEAR_CELL_M
	var cell := Vector2i(floori(transform.origin.x / cell_m), floori(transform.origin.z / cell_m))
	var view: float = record[5]
	var batch_key := "%s|%d|%d|%d|%d" % [key, cell.x, cell.y, int(far), int(view)]
	if not _batches.has(batch_key):
		_batches[batch_key] = {"key": key, "origin": Vector3(cell.x * cell_m, 0.0, cell.y * cell_m),
			"view": view, "shadow": record[6], "transforms": []}
	var batch: Dictionary = _batches[batch_key]
	batch["transforms"].append(transform)
	placed_instances += 1
	var asset := key.get_slice("|", 0)
	asset_counts[asset] = int(asset_counts.get(asset, 0)) + 1
	if not region_counts.has(region_id):
		region_counts[region_id] = {}
	var counts: Dictionary = region_counts[region_id]
	var context_name: String = CONTEXT_NAMES[context]
	counts[context_name] = int(counts.get(context_name, 0)) + 1
	audit.append_array(PackedFloat32Array([transform.origin.x, transform.origin.z, float(record[4]), float(context)]))
	_add_solid(key, transform)
	audit_regions.append(region_id)
	audit_assets.append(asset)


func _add_solid(key: String, transform: Transform3D) -> void:
	var profile: Array = _variants[key].get("solid", [])
	if profile.is_empty():
		return
	var scale := transform.basis.x.length()
	var height: float = float(profile[5]) * scale
	if height < MIN_SOLID_HEIGHT_M:
		return
	var axis := transform.basis.x
	var yaw := atan2(-axis.z, axis.x)
	var center := transform * Vector3(float(profile[1]), 0.0, float(profile[2]))
	solids.append_array(PackedFloat32Array([float(profile[0]), center.x, transform.origin.y, center.z, yaw,
		float(profile[3]) * scale, float(profile[4]) * scale, height]))


func _emit_batches() -> void:
	for batch_key: String in _batches:
		var batch: Dictionary = _batches[batch_key]
		var info: Dictionary = _variants[batch["key"]]
		var origin: Vector3 = batch["origin"]
		var transforms: Array = batch["transforms"]
		for part: Dictionary in info["parts"]:
			var multimesh := MultiMesh.new()
			multimesh.transform_format = MultiMesh.TRANSFORM_3D
			multimesh.mesh = part["mesh"]
			multimesh.instance_count = transforms.size()
			var local: Transform3D = part["transform"]
			for i in transforms.size():
				var placed: Transform3D = transforms[i]
				multimesh.set_instance_transform(i, Transform3D(placed.basis, placed.origin - origin) * local)
			var node := MultiMeshInstance3D.new()
			node.multimesh = multimesh
			node.position = origin
			node.visibility_range_end = batch["view"]
			node.visibility_range_end_margin = 25.0
			if batch["shadow"] != true or float(batch["view"]) < COVER_VIEW_M:
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
	_batches.clear()
