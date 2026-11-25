extends RefCounted
## Deterministically gives the approved layout its physical relief before quantizing it.

const Layout = preload("res://scripts/core/overhaul_world_layout.gd")
const Heightfield = preload("res://scripts/core/overhaul_heightfield.gd")
const CACHE_REVISION := 1
const BANK_BLEND_M := 216.0
const BLOCK_SAMPLES := 64
const PAD_RADIUS_M := 28.0
const PAD_BLEND_M := 124.0
const ROAD_STEP_M := 12.0
const ROAD_GRADE := 0.48
const ROAD_HALF_WIDTH := 7.0
const ROAD_SHOULDER := 46.0
const BUCKET_M := BLOCK_SAMPLES * Heightfield.TILE_SPACING

var _layout: Layout
var _features: Array[Dictionary] = []
var _sites: Array[Dictionary] = []
var _cuts: Array[Dictionary] = []
var _cut_buckets: Dictionary = {}
var _tiles: Array[PackedByteArray] = []
var _results_lock := Mutex.new()


func _init(layout: Layout) -> void:
	_layout = layout
	# Apply landforms, then water. A river keeps its channel where it meets an escarpment.
	for kind in ["ridge", "canyon", "lava", "river", "lake"]:
		for barrier in layout.barriers:
			if barrier["kind"] == kind:
				_features.append(_prepare_feature(barrier))
	for colony in layout.colonies:
		var at: Vector2 = colony["at"]
		_sites.append({"at": at, "height": _pad_height(at),
			"bounds": Rect2(at - Vector2.ONE * PAD_BLEND_M, Vector2.ONE * PAD_BLEND_M * 2.0)})
	_prepare_road_cuts()


func _pad_height(at: Vector2) -> float:
	var height := _layout.elevation_at(at)
	for feature in _features:
		if feature["kind"] == "river":
			var bank_distance := Layout.distance_to_line(at, feature["line"]) - float(feature["half_width_m"])
			# Leave enough climb from the nearest river bank to the edge of the pad.
			height = minf(height, feature["surface_y_m"] + maxf(bank_distance - PAD_RADIUS_M, 0.0) * ROAD_GRADE)
	return height


func _prepare_road_cuts() -> void:
	for route in _layout.routes:
		var line: PackedVector2Array = route["line"]
		var points := PackedVector2Array([line[0]])
		for i in range(1, line.size()):
			var steps := maxi(1, ceili(line[i - 1].distance_to(line[i]) / ROAD_STEP_M))
			for j in range(1, steps + 1):
				points.append(line[i - 1].lerp(line[i], float(j) / steps))
		var ungraded := PackedFloat32Array()
		for point in points:
			ungraded.append(_height_at(point, _features, _sites))
		# A forward and reverse grade limit lower the road where the original relief is too steep.
		var graded := ungraded.duplicate()
		for i in range(1, points.size()):
			graded[i] = minf(graded[i], graded[i - 1] + points[i - 1].distance_to(points[i]) * ROAD_GRADE)
		for i in range(points.size() - 2, -1, -1):
			graded[i] = minf(graded[i], graded[i + 1] + points[i + 1].distance_to(points[i]) * ROAD_GRADE)
		for i in range(1, points.size()):
			if minf(ungraded[i - 1] - graded[i - 1], ungraded[i] - graded[i]) < 0.06 \
					and maxf(ungraded[i - 1] - graded[i - 1], ungraded[i] - graded[i]) < 0.16:
				continue
			var a := points[i - 1]
			var b := points[i]
			var bounds := Rect2(a, Vector2.ZERO).expand(b).grow(ROAD_SHOULDER)
			var id := _cuts.size()
			_cuts.append({"a": a, "b": b, "start_y": graded[i - 1], "end_y": graded[i], "bounds": bounds})
			var first := _bucket(bounds.position)
			var last := _bucket(bounds.end)
			for z in range(first.y, last.y + 1):
				for x in range(first.x, last.x + 1):
					var key := Vector2i(x, z)
					if not _cut_buckets.has(key):
						_cut_buckets[key] = []
					_cut_buckets[key].append(id)


static func _bucket(point: Vector2) -> Vector2i:
	return Vector2i(((point - Heightfield.ORIGIN) / float(BUCKET_M)).floor())


func _cuts_in(area: Rect2) -> Array[Dictionary]:
	var ids := {}
	var first := _bucket(area.position)
	var last := _bucket(area.end)
	for z in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			for id in _cut_buckets.get(Vector2i(x, z), []):
				ids[id] = true
	var cuts: Array[Dictionary] = []
	var ordered := ids.keys()
	ordered.sort()
	for id in ordered:
		var bounds: Rect2 = _cuts[id]["bounds"]
		if bounds.intersects(area, true):
			cuts.append(_cuts[id])
	return cuts


func bake(directory: String) -> Error:
	var manifest_path := directory.path_join(Heightfield.MANIFEST)
	if FileAccess.file_exists(manifest_path):
		return ERR_ALREADY_EXISTS
	var error := DirAccess.make_dir_recursive_absolute(directory)
	if error != OK:
		return error
	_tiles.clear()
	_tiles.resize(Heightfield.TILES_ACROSS ** 2)
	var task := WorkerThreadPool.add_group_task(_build_tile, _tiles.size(), 6, false, "Crown Ridges height tiles")
	WorkerThreadPool.wait_for_group_task_completion(task)
	for bytes in _tiles:
		if bytes.size() != Heightfield.TILE_BYTES:
			return ERR_CANT_CREATE
	for index in range(_tiles.size()):
		var path := directory.path_join(Heightfield.tile_name(Vector2i(index % Heightfield.TILES_ACROSS,
			index / Heightfield.TILES_ACROSS)))
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			return FileAccess.get_open_error()
		file.store_buffer(_tiles[index])
		if file.get_error() != OK:
			return file.get_error()
	_tiles.clear()
	var manifest := FileAccess.open(manifest_path, FileAccess.WRITE)
	if manifest == null:
		return FileAccess.get_open_error()
	manifest.store_string(JSON.stringify({
		"version": Heightfield.FORMAT_VERSION, "layout": _layout.id, "encoding": "r16le",
		"tiles_across": Heightfield.TILES_ACROSS, "samples_per_side": Heightfield.TILE_SIDE,
		"spacing_m": Heightfield.TILE_SPACING, "max_height_m": Layout.HEIGHTMAP_MAX_M,
	}, "\t") + "\n")
	return manifest.get_error()


func _build_tile(index: int) -> void:
	var tile_x := index % Heightfield.TILES_ACROSS
	var tile_z := index / Heightfield.TILES_ACROSS
	var origin := Heightfield.ORIGIN + Vector2(tile_x, tile_z) * Layout.HEIGHTMAP_TILE_M
	var bytes := PackedByteArray()
	bytes.resize(Heightfield.TILE_BYTES)
	for z0 in range(0, Heightfield.TILE_SIDE, BLOCK_SAMPLES):
		var end_z := mini(z0 + BLOCK_SAMPLES, Heightfield.TILE_SIDE)
		for x0 in range(0, Heightfield.TILE_SIDE, BLOCK_SAMPLES):
			var end_x := mini(x0 + BLOCK_SAMPLES, Heightfield.TILE_SIDE)
			var area := Rect2(origin + Vector2(x0, z0) * Heightfield.TILE_SPACING,
				Vector2(end_x - x0, end_z - z0) * Heightfield.TILE_SPACING)
			var features := _features.filter(func(feature: Dictionary) -> bool: return feature["bounds"].intersects(area, true))
			var sites := _sites.filter(func(site: Dictionary) -> bool: return site["bounds"].intersects(area, true))
			var cuts := _cuts_in(area)
			for z in range(z0, end_z):
				for x in range(x0, end_x):
					var point := origin + Vector2(x, z) * Heightfield.TILE_SPACING
					var height := _height_at(point, features, sites)
					height = _grade_road(point, height, cuts)
					var quantized := roundi(clampf(height, 0.0, Layout.HEIGHTMAP_MAX_M) / Heightfield.HEIGHT_UNIT)
					bytes.encode_u16((z * Heightfield.TILE_SIDE + x) * 2, quantized)
	_results_lock.lock()
	_tiles[index] = bytes
	_results_lock.unlock()


func _prepare_feature(source: Dictionary) -> Dictionary:
	var feature := source.duplicate()
	var points: PackedVector2Array = feature.get("shore", feature.get("outline", feature.get("line")))
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	var kind: String = feature["kind"]
	var margin := float(feature.get("half_width_m", 0.0))
	margin += BANK_BLEND_M if kind in ["river", "lake"] else 48.0
	feature["bounds"] = bounds.grow(margin)
	feature["crossings"] = _layout.crossings.filter(
		func(crossing: Dictionary) -> bool: return crossing["barrier"] == feature["id"])
	if kind == "lava" and feature.has("landmark_anchor"):
		feature["floor_y"] = _layout.elevation_at(feature["landmark_anchor"]) - 54.0
	return feature


func _height_at(point: Vector2, features: Array, sites: Array) -> float:
	var height := _layout.elevation_at(point)
	for feature in features:
		if not feature["bounds"].has_point(point):
			continue
		match feature["kind"]:
			"ridge", "canyon":
				var d := Layout.distance_to_line(point, feature["line"])
				var width: float = feature["half_width_m"]
				var relief := 1.0 - smoothstep(width * 0.58, width + 14.0, d)
				var rise := 108.0 if feature["kind"] == "ridge" else -88.0
				height += rise * relief * (1.0 - _opening_at(point, feature["crossings"]))
			"river":
				height = _river_bed(point, height, feature)
			"lake":
				height = _lake_bed(point, height, feature)
			"lava":
				if feature.has("outline"):
					var edge := _signed_distance(point, feature["outline"])
					height = lerpf(feature["floor_y"], height, smoothstep(-4.0, 38.0, edge))
				else:
					var d := Layout.distance_to_line(point, feature["line"])
					height -= 9.0 * (1.0 - smoothstep(feature["half_width_m"] * 0.45, feature["half_width_m"] + 12.0, d))
	for site in sites:
		var distance := point.distance_to(site["at"])
		height = lerpf(site["height"], height, smoothstep(PAD_RADIUS_M, PAD_BLEND_M, distance))
	return height


static func _grade_road(point: Vector2, height: float, cuts: Array[Dictionary]) -> float:
	var nearest := ROAD_SHOULDER
	var road_y := height
	for cut in cuts:
		if not cut["bounds"].has_point(point):
			continue
		var a: Vector2 = cut["a"]
		var b: Vector2 = cut["b"]
		var projected := Geometry2D.get_closest_point_to_segment(point, a, b)
		var distance := point.distance_to(projected)
		if distance < nearest:
			nearest = distance
			road_y = lerpf(cut["start_y"], cut["end_y"], a.distance_to(projected) / a.distance_to(b))
	if road_y >= height:
		return height
	return lerpf(road_y, height, smoothstep(ROAD_HALF_WIDTH, ROAD_SHOULDER, nearest))


static func _opening_at(point: Vector2, crossings: Array) -> float:
	var opening := 0.0
	for crossing in crossings:
		var radius: float = crossing["radius_m"]
		var weight := 1.0 - smoothstep(radius * 0.85, radius + 40.0, point.distance_to(crossing["at"]))
		opening = maxf(opening, weight)
	return opening


static func _river_bed(point: Vector2, height: float, river: Dictionary) -> float:
	var width: float = river["half_width_m"]
	var water: float = river["surface_y_m"]
	var distance := Layout.distance_to_line(point, river["line"])
	if distance >= width:
		return lerpf(water, height, smoothstep(width, width + BANK_BLEND_M, distance))
	var bank := smoothstep(width - float(river["shallows_m"]), width, distance)
	var depth := lerpf(4.8, 0.0, bank)
	var ford_depth := lerpf(0.34, 0.0, bank)
	return water - lerpf(depth, ford_depth, _opening_at(point, river["crossings"]))


static func _lake_bed(point: Vector2, height: float, lake: Dictionary) -> float:
	var water: float = lake["surface_y_m"]
	var deep_edge := _signed_distance(point, lake["outline"])
	if deep_edge <= 0.0:
		return water - lerpf(0.8, 14.0, smoothstep(0.0, 90.0, -deep_edge))
	var shore_edge := _signed_distance(point, lake["shore"])
	if shore_edge <= 0.0:
		return water - 0.8 * (-shore_edge / maxf(deep_edge - shore_edge, 0.001))
	return lerpf(water, height, smoothstep(0.0, BANK_BLEND_M, shore_edge))


static func _signed_distance(point: Vector2, outline: PackedVector2Array) -> float:
	var on_closing_edge := Geometry2D.get_closest_point_to_segment(point, outline[-1], outline[0])
	var distance := minf(point.distance_to(on_closing_edge), Layout.distance_to_line(point, outline))
	return -distance if Geometry2D.is_point_in_polygon(point, outline) else distance
