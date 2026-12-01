extends Control
## Shared hide-and-ochre cartography for the campaign World Map, the Valley Radar and the 6 km layout review.
## Static helpers draw terrain and pictograms on any CanvasItem. Terrain is drawn in world X/Z metres through one
## affine canvas transform derived from the caller's projection, so cached strokes need no per-point projection.

const WorldLayout = preload("res://scripts/core/overhaul_world_layout.gd")
const Look = preload("res://scripts/ui/fallow_theme.gd")
const PAPER := Color("ccad79")
const PAPER_LIGHT := Color("e2c18c")
const BONE := Color("eadfc4")
const INK := Color("352a20")
const SEPIA := Color("68523a")
const DEEP_WATER := Color("385a68")
const SHALLOWS := Color("759399")
const CLAY := Color("9a3425")
const OCHRE := Color("d9822b")
const LAVA := Color("ad432c")
const OBSIDIAN := Color("1d1b22")
const ALT_INK := Color("2a535a")
const RALLY_TEAL := Color("86e2cb")
const RING := Color(0.32, 0.23, 0.12, 0.35)
const BIOME_INK := {
	"valley": Color(0.70, 0.66, 0.30, 0.25), "forest": Color(0.31, 0.39, 0.20, 0.37),
	"shore": Color(0.35, 0.47, 0.38, 0.28), "highlands": Color(0.46, 0.38, 0.30, 0.29),
	"volcanic": Color(0.58, 0.25, 0.19, 0.34), "canyon": Color(0.65, 0.36, 0.20, 0.34),
	"mountain": Color(0.36, 0.36, 0.36, 0.30), "marsh": Color(0.28, 0.44, 0.40, 0.34),
}
const SITE_ICONS := {
	"stones": "megalith", "vista": "vista", "ford": "ford", "cliff": "ochre_cliff",
	"tar": "tar_pool", "spring": "hot_spring", "bones": "giant_bones", "tree": "petrified_tree", "cave": "bone_cave",
	"falls": "waterfall", "lake": "lake", "volcano": "volcano", "cache": "obsidian_cache_active",
	"apex": "apex_creature", "mountain": "pass", "pass": "pass", "canyon_mouth": "pass",
	"bone_shrine": "shrine_armed", "ritual_site": "shrine_armed",
}
## Every pictogram kind draw_pictogram() understands. Unknown kinds fall back to "landmark".
const PICTOGRAM_KINDS := [
	"home_camp", "rival_camp", "ford", "pass", "bone_cave", "antler_beacon", "obsidian_cache_active",
	"obsidian_cache_spent", "arena", "watchtower", "shaman_shack", "fish_weir", "sky_roost", "outpost", "shrine_armed",
	"shrine_dormant", "shrine_spent", "apex_creature", "landmark", "waypoint", "rally", "megalith", "vista",
	"volcano", "tar_pool", "hot_spring", "waterfall", "giant_bones", "petrified_tree", "ochre_cliff", "lake",
]
const PICTOGRAM_ALIASES := {
	"bone_shrine_armed": "shrine_armed", "ritual_site_armed": "shrine_armed",
	"bone_shrine_dormant": "shrine_dormant", "ritual_site_dormant": "shrine_dormant",
	"bone_shrine_spent": "shrine_spent", "ritual_site_spent": "shrine_spent",
}
const COARSE_STEP_M := 85.0
const FINE_TILE_M := 500.0
const FINE_STEP_M := 24.0
const FINE_TILES_PER_DRAW := 4
## Fine tiles one ring outside the view are traced on worker threads, so a moving radar finds the next tile ready
## instead of tracing it on the frame it comes into view.
const FINE_PREFETCH_TASKS := 4

static var _procedural_paper: Texture2D
static var _terrain_cache: Dictionary = {}
static var _stroke_cache: Dictionary = {}
static var _fine_lock := Mutex.new()
const STROKE_CACHE_LIMIT := 256
static var _atlas: Texture2D
static var _atlas_entries: Dictionary = {}

var _layout: Resource
var _view: Rect2
var _pair: Dictionary
var _overview_pairs: Array
var _region: String
var _paper: Texture2D
var _local_atlas: Texture2D
var _entries: Dictionary
var _scale := 1.0
var _offset := Vector2.ZERO
var _labels: Array[Rect2] = []


static func draw_ground(surface: CanvasItem, area: Rect2, paper: Texture2D = null) -> void:
	if paper == null:
		if _procedural_paper == null:
			_procedural_paper = _make_paper()
		paper = _procedural_paper
	surface.draw_texture_rect(paper, area, true)


static func draw_river(surface: CanvasItem, line: PackedVector2Array, width: float, shore_width: float) -> void:
	surface.draw_polyline(line, SHALLOWS, width + shore_width * 2.0, true)
	surface.draw_polyline(line, DEEP_WATER, width, true)


## Optional A4 art pack: {"atlas": Texture2D, "entries": {kind: {x, y, w, h}}}. Vector glyphs remain the fallback.
static func set_pictogram_art(art: Dictionary) -> void:
	var atlas: Variant = art.get("atlas")
	_atlas = atlas as Texture2D
	var entries: Variant = art.get("entries", {})
	_atlas_entries = entries if entries is Dictionary else {}


static func _make_paper() -> Texture2D:
	var grain := Image.create(192, 192, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5011
	for y in range(grain.get_height()):
		for x in range(grain.get_width()):
			var grain_strength := rng.randf_range(-0.027, 0.025) + 0.023 * sin(TAU * x / 64.0 + TAU * y / 96.0)
			grain.set_pixel(x, y, PAPER + Color(grain_strength, grain_strength, grain_strength, 0.0))
	return ImageTexture.create_from_image(grain)


# --- Terrain -------------------------------------------------------------------------------------------------------

## Draws slope hatching, biome washes, painted water, escarpments and lava for an overhaul layout.
## project_fn maps a world X/Z Vector2 (metres) to a surface position and must be affine (pan, zoom, rotation).
## scale_px_per_m is the on-screen size of one metre; view_world is the visible world X/Z rectangle for culling.
## The surface's draw transform is reset to identity afterwards.
static func draw_crown_ridges_terrain(surface: CanvasItem, layout: Resource, project_fn: Callable, scale_px_per_m: float,
		view_world: Rect2, high_contrast: bool = false) -> void:
	if surface == null or layout == null or not project_fn.is_valid() or scale_px_per_m <= 0.0:
		return
	var cache := _cache_for(layout)
	var px := 1.0 / scale_px_per_m
	var view := view_world.grow(maxf(view_world.size.x, view_world.size.y) * 0.05 + 40.0)
	surface.draw_set_transform_matrix(_affine_from(project_fn))
	# Biome washes.
	for wash: Dictionary in cache["regions"]:
		var bounds: Rect2 = wash["bounds"]
		if not bounds.intersects(view):
			continue
		var tint: Color = wash["color"]
		if high_contrast:
			tint.a = minf(0.62, tint.a * 1.75)
		surface.draw_colored_polygon(wash["outline"], tint)
	# Region borders (World Map only).
	if not high_contrast:
		var borders: PackedVector2Array = cache["borders"]
		for i in range(0, borders.size(), 2):
			var a := borders[i]
			var b := borders[i + 1]
			if Rect2(a, Vector2.ZERO).expand(b).intersects(view):
				surface.draw_dashed_line(a, b, Color(0.23, 0.17, 0.12, 0.26), px, 5.0 * px)
	# Slope hatching: one coarse layer for wide views, streamed fine tiles for close views.
	var hatch_color := Color(0.15, 0.10, 0.07, 0.62) if high_contrast else Color(0.19, 0.13, 0.10, 0.39)
	var hatch_width := (1.6 if high_contrast else 1.15) * px
	var layout_id := layout.get_instance_id()
	var coarse: PackedVector2Array = cache["hatch"]
	if scale_px_per_m < 0.9 and not coarse.is_empty():
		draw_strokes(surface, coarse, hatch_color, hatch_width, [layout_id, "hatch"])
	if scale_px_per_m >= 0.45:
		var tiles: Dictionary = cache["fine"]
		for tile: Vector2i in _fine_hatch_tiles(layout, cache, view):
			draw_strokes(surface, tiles[tile], hatch_color, hatch_width, [layout_id, "fine", tile])
	# Water and lava.
	for barrier: Dictionary in layout.barriers:
		var kind: String = str(barrier.get("kind", ""))
		var extent: Rect2 = cache["barrier_bounds"].get(str(barrier.get("id", "")), Rect2())
		if extent.size != Vector2.ZERO and not extent.intersects(view):
			continue
		match kind:
			"river":
				var river_line: PackedVector2Array = barrier["line"]
				var half_width: float = float(barrier.get("half_width_m", 20.0))
				var shallows: float = float(barrier.get("shallows_m", 10.0))
				var shore := maxf(shallows, 2.2 * px) if high_contrast else shallows
				draw_river(surface, river_line, maxf(half_width * 2.0, 2.0 * px), shore)
			"lake":
				surface.draw_colored_polygon(barrier["shore"], SHALLOWS)
				surface.draw_colored_polygon(barrier["outline"], DEEP_WATER)
				var glints: PackedVector2Array = cache["lake_glints"]
				if not high_contrast and not glints.is_empty():
					draw_strokes(surface, glints, Color(0.78, 0.86, 0.80, 0.20), 1.6 * px, [layout_id, "glints"])
			"lava":
				if barrier.has("outline"):
					var lava_outline: PackedVector2Array = barrier["outline"]
					surface.draw_colored_polygon(lava_outline, LAVA)
					var rim := lava_outline.duplicate()
					rim.append(lava_outline[0])
					surface.draw_polyline(rim, Color("5c1d12"), 1.4 * px, true)
				else:
					var lava_line: PackedVector2Array = barrier["line"]
					surface.draw_polyline(lava_line, Color("5c1d12"), float(barrier.get("half_width_m", 10.0)) * 2.0 + 2.4 * px, true)
					surface.draw_polyline(lava_line, LAVA, float(barrier.get("half_width_m", 10.0)) * 2.0, true)
	# Escarpments (ridges and canyon walls).
	var tick_color := Color(0.21, 0.14, 0.10, 0.70 if high_contrast else 0.52)
	var ticks: PackedVector2Array = cache["escarp_ticks"]
	var esc_lines: PackedVector2Array = cache["escarp_lines"]
	if not ticks.is_empty():
		draw_strokes(surface, ticks, tick_color, (1.6 if high_contrast else 1.3) * px, [layout_id, "ticks"])
	if not esc_lines.is_empty():
		draw_strokes(surface, esc_lines, INK, (2.0 if high_contrast else 1.55) * px, [layout_id, "escarp"])
	surface.draw_set_transform_matrix(Transform2D.IDENTITY)


## Draws the authored main roads (solid) and alternates (dashed) of an overhaul layout. Same projection rules as
## draw_crown_ridges_terrain().
static func draw_crown_ridges_roads(surface: CanvasItem, layout: Resource, project_fn: Callable, scale_px_per_m: float,
		view_world: Rect2, high_contrast: bool = false) -> void:
	if surface == null or layout == null or not project_fn.is_valid() or scale_px_per_m <= 0.0:
		return
	var px := 1.0 / scale_px_per_m
	var view := view_world.grow(maxf(view_world.size.x, view_world.size.y) * 0.05 + 40.0)
	surface.draw_set_transform_matrix(_affine_from(project_fn))
	for road_index in range(layout.routes.size()):
		var road: Dictionary = layout.routes[road_index]
		var line: PackedVector2Array = road["line"]
		if line.size() < 2 or not _line_bounds(line).intersects(view):
			continue
		if str(road.get("kind", "")) == "alternate":
			# The dash pattern depends on the scale, so the cached strokes key on it too.
			var dash_key := [layout.get_instance_id(), "dash", road_index, snappedf(px, 0.00001)]
			var dash_width := (1.6 if high_contrast else 1.2) * px
			var dashes := PackedVector2Array() if has_strokes(dash_key, dash_width) else _dash_segments(line, 9.0 * px, 1.7)
			draw_strokes(surface, dashes, Color(0.28, 0.20, 0.12, 0.62 if high_contrast else 0.46), dash_width, dash_key)
		else:
			surface.draw_polyline(line, Color(0.35, 0.23, 0.13, 0.70 if high_contrast else 0.50), (2.3 if high_contrast else 1.7) * px, true)
	surface.draw_set_transform_matrix(Transform2D.IDENTITY)


## Draws segment pairs as one triangle-array command with draw_multiline()'s pixels (unantialiased
## quads of the same width). Godot 4.3 records each segment of a wide multiline as its own primitive
## and draw call, which put about 4,000 draw calls on every Valley Radar frame.
## cache_key, when given, reuses the triangles for the same strokes and width.
static func draw_strokes(surface: CanvasItem, segments: PackedVector2Array, color: Color, width: float,
		cache_key: Variant = null) -> void:
	var mesh: Array
	var key: Variant = null
	if cache_key != null:
		key = [cache_key, snappedf(width, 0.00001)]
		if _stroke_cache.has(key):
			mesh = _stroke_cache[key]
	if mesh.is_empty():
		if segments.size() < 2:
			return
		mesh = _stroke_mesh(segments, width)
		if key != null:
			if _stroke_cache.size() >= STROKE_CACHE_LIMIT:
				_stroke_cache.clear()
			_stroke_cache[key] = mesh
	var points: PackedVector2Array = mesh[0]
	if points.is_empty():
		return
	var colors := PackedColorArray()
	colors.resize(points.size())
	colors.fill(color)
	RenderingServer.canvas_item_add_triangle_array(surface.get_canvas_item(), mesh[1], points, colors)


static func has_strokes(cache_key: Variant, width: float) -> bool:
	return _stroke_cache.has([cache_key, snappedf(width, 0.00001)])


static func _stroke_mesh(segments: PackedVector2Array, width: float) -> Array:
	var count := segments.size() >> 1
	var points := PackedVector2Array()
	points.resize(count * 4)
	var indices := PackedInt32Array()
	indices.resize(count * 6)
	var half := width * 0.5
	for i in range(count):
		var a := segments[i * 2]
		var b := segments[i * 2 + 1]
		# Same corners as RenderingServer.canvas_item_add_line() for a wide line.
		var t := (b - a).orthogonal().normalized() * half
		var v := i * 4
		points[v] = a + t
		points[v + 1] = b + t
		points[v + 2] = b - t
		points[v + 3] = a - t
		var k := i * 6
		indices[k] = v
		indices[k + 1] = v + 1
		indices[k + 2] = v + 2
		indices[k + 3] = v
		indices[k + 4] = v + 2
		indices[k + 5] = v + 3
	return [points, indices]


static func _affine_from(project_fn: Callable) -> Transform2D:
	var origin: Vector2 = project_fn.call(Vector2.ZERO)
	var x_axis: Vector2 = project_fn.call(Vector2(1000.0, 0.0))
	var y_axis: Vector2 = project_fn.call(Vector2(0.0, 1000.0))
	return Transform2D((x_axis - origin) / 1000.0, (y_axis - origin) / 1000.0, origin)


static func _cache_for(layout: Resource) -> Dictionary:
	var key := layout.get_instance_id()
	if _terrain_cache.has(key):
		return _terrain_cache[key]
	var cache := {
		"regions": [], "borders": PackedVector2Array(), "hatch": PackedVector2Array(), "fine": {},
		"fine_tasks": {}, "fine_results": {},
		"escarp_ticks": PackedVector2Array(), "escarp_lines": PackedVector2Array(), "lake_glints": PackedVector2Array(),
		"barrier_bounds": {},
	}
	for region: Dictionary in layout.regions:
		var outline: PackedVector2Array = region["outline"]
		cache["regions"].append({"outline": outline, "bounds": _line_bounds(outline),
			"color": BIOME_INK.get(str(region.get("biome", "")), Color(0.5, 0.45, 0.35, 0.25))})
		var borders: PackedVector2Array = cache["borders"]
		for i in range(outline.size()):
			borders.append(outline[i])
			borders.append(outline[(i + 1) % outline.size()])
		cache["borders"] = borders
	cache["hatch"] = _trace_hatches(layout, layout.bounds(), COARSE_STEP_M, 60.0, 38.0, 1.3)
	for barrier: Dictionary in layout.barriers:
		var shape: PackedVector2Array = barrier.get("shore", barrier.get("outline", barrier.get("line", PackedVector2Array())))
		if not shape.is_empty():
			cache["barrier_bounds"][str(barrier.get("id", ""))] = _line_bounds(shape).grow(float(barrier.get("half_width_m", 0.0)) + float(barrier.get("shallows_m", 0.0)))
		match str(barrier.get("kind", "")):
			"ridge", "canyon":
				_trace_escarpment(layout, barrier, cache)
			"lake":
				var glints: PackedVector2Array = cache["lake_glints"]
				var anchor: Vector2 = barrier.get("landmark_anchor", Vector2.ZERO)
				for y in range(-12, 13):
					var at: Vector2 = anchor + Vector2(460 + sin(y * 1.9) * 160, float(y) * 70.0)
					if WorldLayout.barrier_contains(barrier, at + Vector2(70, 0)) and WorldLayout.barrier_contains(barrier, at):
						glints.append(at)
						glints.append(at + Vector2(70, 0))
				cache["lake_glints"] = glints
	_terrain_cache[key] = cache
	return cache


static func _trace_hatches(layout: Resource, area: Rect2, step: float, probe: float, max_len: float, stretch: float) -> PackedVector2Array:
	var strokes := PackedVector2Array()
	var threshold := 13.0 * probe / 60.0
	var y := area.position.y + step * 0.5
	while y < area.end.y:
		var x := area.position.x + step * 0.5
		while x < area.end.x:
			var shift := sin(x * 0.205 + y * 0.031) * step * 0.235
			var at := Vector2(x + shift, y - shift)
			var here: float = layout.elevation_at(at)
			if here >= 66.0:
				var slope := Vector2(float(layout.elevation_at(at + Vector2(probe, 0))) - here,
					float(layout.elevation_at(at + Vector2(0, probe))) - here)
				if slope.length() >= threshold and str(layout.barrier_at(at)).is_empty():
					strokes.append(at)
					strokes.append(at - slope.normalized() * minf(slope.length() * 60.0 / probe, max_len) * stretch)
			x += step
		y += step
	return strokes


## Returns the keys of the traced fine hatch tiles in view, tracing at most FINE_TILES_PER_DRAW new tiles here.
## A tile already traced on a worker is used once it finishes, and the ring around the view is queued next.
static func _fine_hatch_tiles(layout: Resource, cache: Dictionary, view: Rect2) -> Array[Vector2i]:
	var tiles: Dictionary = cache["fine"]
	var tasks: Dictionary = cache["fine_tasks"]
	var first := Vector2i((view.position / FINE_TILE_M).floor())
	var last := Vector2i((view.end / FINE_TILE_M).floor())
	var world: Rect2 = layout.bounds()
	var built := 0
	var keys: Array[Vector2i] = []
	for key: Vector2i in tasks.keys():
		if WorkerThreadPool.is_task_completed(tasks[key]):
			_collect_fine_tile(cache, key)
	if (last.x - first.x + 1) * (last.y - first.y + 1) > 64:
		return keys
	for ty in range(first.y, last.y + 1):
		for tx in range(first.x, last.x + 1):
			var key := Vector2i(tx, ty)
			if not tiles.has(key):
				if tasks.has(key):
					_collect_fine_tile(cache, key)
				elif built >= FINE_TILES_PER_DRAW:
					continue
				else:
					tiles[key] = _trace_fine_tile(layout, key, world)
					built += 1
			if (tiles[key] as PackedVector2Array).size() >= 2:
				keys.append(key)
	for ty in range(first.y - 1, last.y + 2):
		for tx in range(first.x - 1, last.x + 2):
			var key := Vector2i(tx, ty)
			if tasks.size() >= FINE_PREFETCH_TASKS:
				return keys
			if tiles.has(key) or tasks.has(key):
				continue
			if not Rect2(Vector2(key) * FINE_TILE_M, Vector2.ONE * FINE_TILE_M).intersects(world):
				continue
			var results: Dictionary = cache["fine_results"]
			tasks[key] = WorkerThreadPool.add_task(func() -> void:
				var traced := _trace_fine_tile(layout, key, world)
				_fine_lock.lock()
				results[key] = traced
				_fine_lock.unlock(), false, "Map hatch tile")
	return keys


## Waits for every queued tile. Map widgets call this when they leave the tree, so no tile task outlives the
## scripts it calls into when the game quits or returns to the title.
static func finish_prefetch() -> void:
	for cache: Dictionary in _terrain_cache.values():
		var tasks: Dictionary = cache.get("fine_tasks", {})
		for key: Vector2i in tasks.keys():
			_collect_fine_tile(cache, key)


static func _trace_fine_tile(layout: Resource, key: Vector2i, world: Rect2) -> PackedVector2Array:
	var area := Rect2(Vector2(key) * FINE_TILE_M, Vector2.ONE * FINE_TILE_M).intersection(world)
	return _trace_hatches(layout, area, FINE_STEP_M, 20.0, 13.0, 1.0) if area.has_area() else PackedVector2Array()


## Waits for a queued tile, which is usually already done, and moves it into the drawn set.
static func _collect_fine_tile(cache: Dictionary, key: Vector2i) -> void:
	var tasks: Dictionary = cache["fine_tasks"]
	WorkerThreadPool.wait_for_task_completion(tasks[key])
	tasks.erase(key)
	_fine_lock.lock()
	var results: Dictionary = cache["fine_results"]
	(cache["fine"] as Dictionary)[key] = results.get(key, PackedVector2Array())
	results.erase(key)
	_fine_lock.unlock()


static func _trace_escarpment(layout: Resource, barrier: Dictionary, cache: Dictionary) -> void:
	var line: PackedVector2Array = barrier["line"]
	var span := WorldLayout.line_length(line)
	var width: float = float(barrier.get("half_width_m", 40.0))
	var count := maxi(1, ceili(span / 36.0))
	var ticks: PackedVector2Array = cache["escarp_ticks"]
	var lines: PackedVector2Array = cache["escarp_lines"]
	for i in range(count):
		var at := WorldLayout.point_at_distance(line, (i + 0.5) * span / count)
		if not layout.crossing_at(barrier["id"], at).is_empty():
			continue
		var next := WorldLayout.point_at_distance(line, (i + 1.0) * span / count)
		if next.is_equal_approx(at):
			continue
		var normal := at.direction_to(next).orthogonal()
		var back := at - normal * width * 0.66
		var front := at + normal * width * 0.66
		ticks.append(back)
		ticks.append(front)
		lines.append(back)
		lines.append(back + next - at)
		if str(barrier.get("kind", "")) == "canyon":
			lines.append(front)
			lines.append(front + next - at)
	cache["escarp_ticks"] = ticks
	cache["escarp_lines"] = lines


static func _line_bounds(points: PackedVector2Array) -> Rect2:
	if points.is_empty():
		return Rect2()
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	return bounds


static func _dash_segments(line: PackedVector2Array, dash: float, period: float) -> PackedVector2Array:
	var segments := PackedVector2Array()
	var total := WorldLayout.line_length(line)
	if dash <= 0.0 or total <= 0.0:
		return segments
	var meters := 0.0
	var guard := 0
	while meters < total and guard < 4000:
		segments.append(WorldLayout.point_at_distance(line, meters))
		segments.append(WorldLayout.point_at_distance(line, minf(total, meters + dash)))
		meters += dash * period
		guard += 1
	return segments


# --- Pictograms ----------------------------------------------------------------------------------------------------

## Draws one ochre-and-charcoal pictogram centred on point (waypoint pins and rally flags stand on point).
## tint replaces the glyph's accent colour unless it is white; rival camps take their tribe colour this way.
static func draw_pictogram(surface: CanvasItem, kind: String, point: Vector2, size_px: float, tint: Color = Color.WHITE) -> void:
	if surface == null or size_px <= 0.0:
		return
	var glyph: String = PICTOGRAM_ALIASES.get(kind, kind)
	if _atlas != null and _atlas_entries.has(glyph):
		var entry: Dictionary = _atlas_entries[glyph]
		var destination := Rect2(point - Vector2.ONE * size_px * 0.5, Vector2.ONE * size_px)
		var source := Rect2(float(entry["x"]), float(entry["y"]), float(entry["w"]), float(entry["h"]))
		surface.draw_texture_rect_region(_atlas, destination, source, tint)
		return
	var s := size_px * 0.5
	var p := point
	var custom := tint != Color.WHITE
	match glyph:
		"home_camp":
			var accent := tint if custom else CLAY
			_halo_arc(surface, p, s * 1.05, 2.0)
			_poly(surface, _pts(p, s, [Vector2(0, -0.85), Vector2(0.78, 0.62), Vector2(-0.78, 0.62)]), accent)
			surface.draw_colored_polygon(_pts(p, s, [Vector2(0, 0.0), Vector2(0.24, 0.62), Vector2(-0.24, 0.62)]), INK)
			_ink_line(surface, p + Vector2(0, -0.85) * s, p + Vector2(-0.3, -1.12) * s, 1.4)
			_ink_line(surface, p + Vector2(0, -0.85) * s, p + Vector2(0.3, -1.12) * s, 1.4)
		"rival_camp":
			var accent := tint if custom else Color("8a3b2a")
			_poly(surface, _pts(p, s, [Vector2(-0.35, -0.6), Vector2(0.25, 0.65), Vector2(-0.95, 0.65)]), accent.darkened(0.25))
			_poly(surface, _pts(p, s, [Vector2(0.25, -0.9), Vector2(0.95, 0.65), Vector2(-0.45, 0.65)]), accent)
			surface.draw_colored_polygon(_pts(p, s, [Vector2(0.25, 0.05), Vector2(0.45, 0.65), Vector2(0.05, 0.65)]), INK)
			_ink_line(surface, p + Vector2(0.25, -0.9) * s, p + Vector2(0.05, -1.15) * s, 1.4)
			_ink_line(surface, p + Vector2(0.25, -0.9) * s, p + Vector2(0.45, -1.15) * s, 1.4)
		"ford":
			var water := tint if custom else DEEP_WATER
			for row in [-0.35, 0.35]:
				var wave := PackedVector2Array()
				for i in range(9):
					var t := float(i) / 8.0
					wave.append(p + Vector2(-0.95 + 1.9 * t, row + sin(t * TAU * 1.5) * 0.12) * s)
				surface.draw_polyline(wave, PAPER_LIGHT, 4.2, true)
				surface.draw_polyline(wave, water, 2.2, true)
			for i in range(3):
				var stone := p + Vector2(-0.5 + 0.5 * i, -0.02 + 0.06 * (i % 2)) * s
				surface.draw_circle(stone, s * 0.2, PAPER_LIGHT)
				surface.draw_circle(stone, s * 0.14, INK)
		"pass":
			var rock := tint if custom else SEPIA
			_poly(surface, _pts(p, s, [Vector2(-1.0, 0.7), Vector2(-0.5, -0.8), Vector2(-0.12, 0.7)]), rock)
			_poly(surface, _pts(p, s, [Vector2(0.12, 0.7), Vector2(0.5, -0.8), Vector2(1.0, 0.7)]), rock)
			_ink_line(surface, p + Vector2(0, 0.95) * s, p + Vector2(0, -0.55) * s, 2.0, CLAY)
			surface.draw_colored_polygon(_pts(p, s, [Vector2(0, -0.85), Vector2(0.22, -0.45), Vector2(-0.22, -0.45)]), CLAY)
		"bone_cave":
			var arch := PackedVector2Array()
			for i in range(13):
				arch.append(p + Vector2(cos(PI + PI * i / 12.0) * 0.92, 0.55 + sin(PI + PI * i / 12.0) * 1.2) * s)
			_poly(surface, arch, tint if custom else INK)
			_ink_line(surface, p + Vector2(-0.32, 0.05) * s, p + Vector2(0.32, 0.5) * s, 1.8, BONE)
			_ink_line(surface, p + Vector2(0.32, 0.05) * s, p + Vector2(-0.32, 0.5) * s, 1.8, BONE)
		"antler_beacon":
			_ink_line(surface, p + Vector2(0, 0.95) * s, p + Vector2(0, -0.3) * s, 2.2)
			for side in [-1.0, 1.0]:
				var branch := _pts(p, s, [Vector2(0, -0.3), Vector2(0.45 * side, -0.62), Vector2(0.72 * side, -1.0)])
				surface.draw_polyline(branch, PAPER_LIGHT, 3.6, true)
				surface.draw_polyline(branch, INK, 1.7, true)
				_ink_line(surface, p + Vector2(0.45 * side, -0.62) * s, p + Vector2(0.38 * side, -0.98) * s, 1.4)
			surface.draw_circle(p + Vector2(0, 0.95) * s, s * 0.18, tint if custom else OCHRE)
		"obsidian_cache_active":
			var crystal := _pts(p, s, [Vector2(0, -0.98), Vector2(0.62, -0.12), Vector2(0, 0.98), Vector2(-0.62, -0.12)])
			_poly(surface, crystal, tint if custom else OBSIDIAN)
			_ink_line(surface, p + Vector2(0, -0.98) * s, p + Vector2(0.16, 0.1) * s, 1.4, BONE)
			_ink_line(surface, p + Vector2(-0.62, -0.12) * s, p + Vector2(0.62, -0.12) * s, 1.0, Color(0.7, 0.68, 0.8, 0.8))
		"obsidian_cache_spent":
			var hollow := _pts(p, s, [Vector2(0, -0.98), Vector2(0.62, -0.12), Vector2(0, 0.98), Vector2(-0.62, -0.12)])
			_poly(surface, hollow, Color(0.55, 0.50, 0.44, 0.55), SEPIA)
			_ink_line(surface, p + Vector2(-0.55, -0.6) * s, p + Vector2(0.55, 0.6) * s, 1.6, SEPIA)
		"arena":
			surface.draw_arc(p, s * 0.82, 0.0, TAU, 28, PAPER_LIGHT, 5.0, true)
			surface.draw_arc(p, s * 0.82, 0.0, TAU, 28, INK, 2.6, true)
			_ink_line(surface, p + Vector2(-0.62, 0.62) * s, p + Vector2(0.62, -0.62) * s, 1.8, tint if custom else CLAY)
			_ink_line(surface, p + Vector2(0.62, 0.62) * s, p + Vector2(-0.62, -0.62) * s, 1.8, tint if custom else CLAY)
		"watchtower":
			_ink_line(surface, p + Vector2(-0.5, 0.95) * s, p + Vector2(-0.26, -0.4) * s, 1.8)
			_ink_line(surface, p + Vector2(0.5, 0.95) * s, p + Vector2(0.26, -0.4) * s, 1.8)
			_ink_line(surface, p + Vector2(-0.42, 0.45) * s, p + Vector2(0.42, 0.45) * s, 1.3)
			_poly(surface, _pts(p, s, [Vector2(-0.55, -0.62), Vector2(0.55, -0.62), Vector2(0.55, -0.34), Vector2(-0.55, -0.34)]), tint if custom else SEPIA)
			_poly(surface, _pts(p, s, [Vector2(-0.66, -0.62), Vector2(0, -1.02), Vector2(0.66, -0.62)]), INK)
		"shaman_shack":
			var dome := PackedVector2Array()
			for i in range(13):
				var angle := PI + PI * i / 12.0
				dome.append(p + Vector2(cos(angle) * 0.88, 0.7 + sin(angle) * 1.25) * s)
			_poly(surface, dome, tint if custom else Color("7b5a3a"))
			surface.draw_arc(p + Vector2(0, 0.12) * s, s * 0.28, 0.0, TAU * 0.85, 16, BONE, 1.6, true)
			surface.draw_circle(p + Vector2(0, 0.12) * s, s * 0.09, BONE)
			var smoke := _pts(p, s, [Vector2(0, -0.55), Vector2(0.18, -0.75), Vector2(-0.1, -0.92), Vector2(0.12, -1.1)])
			surface.draw_polyline(smoke, SEPIA, 1.4, true)
		"fish_weir":
			for x in [-0.6, -0.2, 0.2, 0.6]:
				_ink_line(surface, p + Vector2(x, 0.15) * s, p + Vector2(x, 0.95) * s, 1.8)
			var body := PackedVector2Array()
			for i in range(14):
				var angle := TAU * i / 14.0
				body.append(p + Vector2(-0.1 + cos(angle) * 0.55, -0.32 + sin(angle) * 0.24) * s)
			_poly(surface, body, tint if custom else DEEP_WATER)
			_poly(surface, _pts(p, s, [Vector2(0.42, -0.32), Vector2(0.88, -0.6), Vector2(0.88, -0.04)]), tint if custom else DEEP_WATER)
		"sky_roost":
			_ink_line(surface, p + Vector2(0, -0.35) * s, p + Vector2(0, 0.95) * s, 2.2)
			_ink_line(surface, p + Vector2(-0.4, 0.95) * s, p + Vector2(0.4, 0.95) * s, 1.8)
			_poly(surface, _pts(p, s, [Vector2(0, -0.45), Vector2(-0.45, -0.8), Vector2(-1.0, -0.4), Vector2(-0.4, -0.35),
				Vector2(0, 0.05), Vector2(0.4, -0.35), Vector2(1.0, -0.4), Vector2(0.45, -0.8)]), tint if custom else CLAY)
		"outpost":
			var wall := _pts(p, s, [Vector2(-0.68, -0.2), Vector2(-0.45, -0.38), Vector2(-0.22, -0.2), Vector2(0.0, -0.38),
				Vector2(0.22, -0.2), Vector2(0.45, -0.38), Vector2(0.68, -0.2), Vector2(0.68, 0.85), Vector2(-0.68, 0.85)])
			_poly(surface, wall, Color("8c6a44"))
			_ink_line(surface, p + Vector2(0, -0.3) * s, p + Vector2(0, -1.05) * s, 1.6)
			surface.draw_colored_polygon(_pts(p, s, [Vector2(0, -1.05), Vector2(0.55, -0.85), Vector2(0, -0.65)]), tint if custom else CLAY)
		"shrine_armed", "shrine_dormant", "shrine_spent":
			var stone_fill := BONE if glyph == "shrine_armed" else Color("9a9284")
			if glyph == "shrine_armed":
				surface.draw_arc(p, s * 0.98, 0.0, TAU, 28, PAPER_LIGHT, 4.4, true)
				surface.draw_arc(p, s * 0.98, 0.0, TAU, 28, tint if custom else CLAY, 2.2, true)
			elif glyph == "shrine_dormant":
				for i in range(8):
					surface.draw_arc(p, s * 0.98, TAU * i / 8.0, TAU * (i + 0.55) / 8.0, 5, SEPIA, 1.6, true)
			var stone := _pts(p, s, [Vector2(-0.3, 0.75), Vector2(-0.34, -0.45), Vector2(-0.16, -0.78), Vector2(0.16, -0.78),
				Vector2(0.34, -0.45), Vector2(0.3, 0.75)])
			_poly(surface, stone, stone_fill)
			_ink_line(surface, p + Vector2(-0.18, -0.2) * s, p + Vector2(0.18, -0.2) * s, 1.3)
			if glyph == "shrine_spent":
				_ink_line(surface, p + Vector2(-0.6, -0.6) * s, p + Vector2(0.6, 0.6) * s, 1.8, SEPIA)
				_ink_line(surface, p + Vector2(0.6, -0.6) * s, p + Vector2(-0.6, 0.6) * s, 1.8, SEPIA)
		"apex_creature":
			surface.draw_circle(p, s * 0.98, PAPER_LIGHT)
			surface.draw_circle(p, s * 0.88, tint if custom else Color("6b1f17"))
			for i in range(3):
				var dx := -0.38 + 0.38 * i
				_ink_line(surface, p + Vector2(dx - 0.18, -0.5) * s, p + Vector2(dx + 0.18, 0.5) * s, 1.9, BONE)
		"waypoint":
			var pin_fill := tint if custom else OCHRE
			var head := p + Vector2(0, -1.3) * s
			var outline := PackedVector2Array([p])
			for i in range(15):
				var angle := deg_to_rad(150.0 - 300.0 * i / 14.0) + PI * 0.5
				outline.append(head + Vector2(cos(angle), -sin(angle)) * s * 0.64)
			outline = _reverse_if_needed(outline)
			_poly(surface, outline, pin_fill)
			surface.draw_circle(head, s * 0.24, BONE)
		"rally":
			var flag_fill := tint if custom else RALLY_TEAL
			_ink_line(surface, p, p + Vector2(0, -1.75) * s, 2.2)
			_poly(surface, _pts(p, s, [Vector2(0, -1.75), Vector2(1.05, -1.75), Vector2(0.72, -1.4), Vector2(1.05, -1.05), Vector2(0, -1.05)]), flag_fill)
			var chevron := _pts(p, s, [Vector2(-0.62, 0.42), Vector2(0, 0.0), Vector2(0.62, 0.42)])
			surface.draw_polyline(chevron, PAPER_LIGHT, 5.0, true)
			surface.draw_polyline(chevron, flag_fill.darkened(0.35), 2.6, true)
		"megalith":
			for i in range(3):
				var x := -0.55 + 0.55 * i
				var h := 0.75 if i == 1 else 0.55
				_poly(surface, _pts(p, s, [Vector2(x - 0.18, 0.75), Vector2(x - 0.2, 0.75 - h * 1.6), Vector2(x + 0.2, 0.75 - h * 1.6), Vector2(x + 0.18, 0.75)]), tint if custom else Color("8f8676"))
		"vista":
			var eye := PackedVector2Array()
			for i in range(16):
				var angle := TAU * i / 16.0
				eye.append(p + Vector2(cos(angle) * 0.9, sin(angle) * 0.45) * s)
			_poly(surface, eye, BONE)
			surface.draw_circle(p, s * 0.3, tint if custom else SEPIA)
			surface.draw_circle(p, s * 0.12, INK)
		"volcano":
			_poly(surface, _pts(p, s, [Vector2(-0.95, 0.8), Vector2(-0.25, -0.35), Vector2(0.25, -0.35), Vector2(0.95, 0.8)]), Color("5a4335"))
			surface.draw_colored_polygon(_pts(p, s, [Vector2(-0.25, -0.35), Vector2(0, 0.05), Vector2(0.25, -0.35)]), tint if custom else LAVA)
			var plume := _pts(p, s, [Vector2(0, -0.4), Vector2(-0.2, -0.7), Vector2(0.12, -0.9), Vector2(-0.05, -1.1)])
			surface.draw_polyline(plume, SEPIA, 1.8, true)
		"tar_pool":
			_poly(surface, _pts(p, s, [Vector2(-0.9, 0.45), Vector2(-0.63, -0.27),
				Vector2(-0.23, -0.12), Vector2(0.32, -0.37), Vector2(0.83, 0.39), Vector2(0.43, 0.57)]), INK)
			surface.draw_circle(p + Vector2(0.06, 0.24) * s, s * 0.13, PAPER_LIGHT)
		"hot_spring":
			var basin := PackedVector2Array()
			for i in range(14):
				var angle := TAU * i / 14.0
				basin.append(p + Vector2(cos(angle) * 0.85, 0.5 + sin(angle) * 0.32) * s)
			_poly(surface, basin, tint if custom else SHALLOWS)
			for x in [-0.4, 0.0, 0.4]:
				var steam := _pts(p, s, [Vector2(x, 0.25), Vector2(x + 0.15, -0.1), Vector2(x - 0.1, -0.45), Vector2(x + 0.1, -0.8)])
				surface.draw_polyline(steam, SEPIA, 1.5, true)
		"waterfall":
			_poly(surface, _pts(p, s, [Vector2(-0.9, -0.85), Vector2(0.9, -0.85), Vector2(0.9, -0.45), Vector2(-0.9, -0.45)]), SEPIA)
			for x in [-0.35, 0.0, 0.35]:
				_ink_line(surface, p + Vector2(x, -0.45) * s, p + Vector2(x, 0.75) * s, 2.0, tint if custom else DEEP_WATER)
			surface.draw_colored_polygon(_pts(p, s, [Vector2(-0.8, 0.95), Vector2(0.8, 0.95), Vector2(0.6, 0.7), Vector2(-0.6, 0.7)]), SHALLOWS)
		"giant_bones":
			for i in range(3):
				var x := -0.5 + 0.5 * i
				surface.draw_arc(p + Vector2(x, 0.65) * s, s * 0.55, PI * 1.1, PI * 1.9, 10, PAPER_LIGHT, 4.0, true)
				surface.draw_arc(p + Vector2(x, 0.65) * s, s * 0.55, PI * 1.1, PI * 1.9, 10, tint if custom else BONE.darkened(0.25), 2.2, true)
			_ink_line(surface, p + Vector2(-0.95, 0.65) * s, p + Vector2(0.95, 0.65) * s, 1.6)
		"petrified_tree":
			_poly(surface, _pts(p, s, [Vector2(-0.18, 0.95), Vector2(-0.12, -0.2), Vector2(0.12, -0.2), Vector2(0.18, 0.95)]), tint if custom else Color("6f665c"))
			_ink_line(surface, p + Vector2(0, -0.1) * s, p + Vector2(-0.6, -0.75) * s, 1.8)
			_ink_line(surface, p + Vector2(0, -0.2) * s, p + Vector2(0.55, -0.9) * s, 1.8)
			_ink_line(surface, p + Vector2(0, -0.2) * s, p + Vector2(0.05, -1.0) * s, 1.6)
		"ochre_cliff":
			_poly(surface, _pts(p, s, [Vector2(-0.95, 0.85), Vector2(-0.95, 0.2), Vector2(-0.35, 0.2), Vector2(-0.35, -0.35),
				Vector2(0.25, -0.35), Vector2(0.25, -0.85), Vector2(0.95, -0.85), Vector2(0.95, 0.85)]), tint if custom else Color("b5562e"))
		"lake":
			var shore := PackedVector2Array()
			for i in range(16):
				var angle := TAU * i / 16.0
				shore.append(p + Vector2(cos(angle) * 0.92, sin(angle) * 0.6) * s)
			_poly(surface, shore, tint if custom else DEEP_WATER)
			_ink_line(surface, p + Vector2(-0.4, -0.1) * s, p + Vector2(0.2, -0.1) * s, 1.2, Color(0.78, 0.86, 0.80, 0.6))
		_:
			var diamond := _pts(p, s, [Vector2(0, -0.82), Vector2(0.62, 0), Vector2(0, 0.82), Vector2(-0.62, 0)])
			_poly(surface, diamond, tint if custom else SEPIA)
			surface.draw_circle(p, s * 0.24, PAPER_LIGHT)


static func _pts(center: Vector2, half: float, offsets: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for offset: Vector2 in offsets:
		result.append(center + offset * half)
	return result


static func _poly(surface: CanvasItem, points: PackedVector2Array, fill: Color, outline: Color = INK) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	surface.draw_polyline(closed, PAPER_LIGHT, 3.6, true)
	surface.draw_colored_polygon(points, fill)
	surface.draw_polyline(closed, outline, 1.4, true)


static func _ink_line(surface: CanvasItem, from: Vector2, to: Vector2, width: float, color: Color = INK) -> void:
	surface.draw_line(from, to, PAPER_LIGHT, width + 2.0, true)
	surface.draw_line(from, to, color, width, true)


static func _halo_arc(surface: CanvasItem, center: Vector2, radius: float, width: float) -> void:
	surface.draw_arc(center, radius, 0.0, TAU, 32, PAPER_LIGHT, width + 2.2, true)
	surface.draw_arc(center, radius, 0.0, TAU, 32, INK, width, true)


static func _reverse_if_needed(points: PackedVector2Array) -> PackedVector2Array:
	if Geometry2D.is_polygon_clockwise(points):
		return points
	var reversed := points.duplicate()
	reversed.reverse()
	return reversed


# --- Gate G1 layout review (show_layout) ----------------------------------------------------------------------------

func show_layout(layout: Resource, view: Rect2, art: Dictionary, overview_pairs: Array, region: String = "", pair: Dictionary = {}) -> void:
	_layout = layout
	_view = view
	_paper = art.get("paper")
	_local_atlas = art.get("atlas")
	_entries = art.get("entries", {})
	_pair = pair
	_overview_pairs = overview_pairs
	_region = region
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()


func _draw() -> void:
	if _layout == null or _view.size.x <= 0.0:
		return
	_scale = minf(size.x / _view.size.x, size.y / _view.size.y)
	_offset = size * 0.5 - _view.get_center() * _scale
	_labels.clear()
	draw_ground(self, Rect2(Vector2.ZERO, size), _paper)
	var visible_world := Rect2(-_offset / _scale, size / _scale)
	draw_crown_ridges_terrain(self, _layout, _project, _scale, visible_world)
	var opening: Vector2 = _layout.awakening_area.get_center()
	for radius in [_layout.rings_m.x, _layout.rings_m.y]:
		draw_arc(_project(opening), radius * _scale, 0.0, TAU, 120, RING, 1.35, true)
	draw_arc(_project(opening), 300.0 * _scale, 0.0, TAU, 48, CLAY, 1.65, true)
	_draw_route_lines()
	_draw_symbols()
	_draw_scale()


func _draw_route_lines() -> void:
	for road in _layout.routes:
		var is_alt: bool = road["kind"] == "alternate"
		if is_alt:
			_draw_dashes(road["line"], Color(0.28, 0.20, 0.12, 0.46), 1.2)
		else:
			draw_polyline(_project_line(road["line"]), Color(0.35, 0.23, 0.13, 0.50), 1.7, true)
	for point in _layout.points_of_interest:
		if _view.has_point(point["at"]):
			draw_circle(_project(point["at"]), 1.9, SEPIA)
	if not _pair.is_empty():
		var primary: PackedVector2Array = _pair["primary"]["line"]
		var secondary: PackedVector2Array = _pair["secondary"]["line"]
		draw_polyline(_project_line(primary), Color("ead0a1"), 8.0, true)
		draw_polyline(_project_line(primary), CLAY, 4.5, true)
		_draw_dashes(secondary, ALT_INK, 3.4)
	elif _region.is_empty():
		for pair in _overview_pairs:
			if pair["from"] != "home":
				continue
			var line: PackedVector2Array = pair["primary"]["line"]
			draw_polyline(_project_line(line), CLAY, 3.4, true)


func _draw_dashes(line: PackedVector2Array, color: Color, width: float) -> void:
	var total := WorldLayout.line_length(line)
	var dash_m := 9.0 / _scale
	var meters := 0.0
	while meters < total:
		var a := WorldLayout.point_at_distance(line, meters)
		var b := WorldLayout.point_at_distance(line, minf(total, meters + dash_m))
		draw_line(_project(a), _project(b), color, width, true)
		meters += dash_m * 1.7


func _draw_symbols() -> void:
	if not _pair.is_empty():
		_label(Vector2(19, 31), "Primary  " + _time_label(_pair["primary"]["times"]), 16, CLAY, 6.0)
		_label(Vector2(19, 54), "Fallback  " + _time_label(_pair["secondary"]["times"]), 16, ALT_INK, 6.0)
	for site in _layout.colonies:
		var is_home: bool = site["id"] == "home"
		var at := _project(site["at"])
		if _inside(at, 16.0):
			_icon("home_camp" if is_home else "rival_camp", at, 34.0)
			_label(at, site["name"], 19, INK, 19.0)
	if _region.is_empty() and _pair.is_empty():
		for pair in _overview_pairs:
			if pair["from"] != "home":
				continue
			var road: Dictionary = pair["primary"]
			var at := _project(WorldLayout.point_at_distance(road["line"], road["length_m"] * 0.53))
			_label(at, _time_label(road["times"]), 15, CLAY, 6.0)
	for site in _layout.landmarks:
		var p := _project(site["at"])
		if not _inside(p, 12.0):
			continue
		var named: bool = (site["signature"] and _pair.is_empty()) or site["region"] == _region
		_icon(SITE_ICONS.get(site["kind"], "landmark"), p, 23.0 if named else 13.0)
		if named:
			_label(p, site["name"], 14, INK, 13.0)
	for site in _layout.crossings:
		var p := _project(site["at"])
		if not _inside(p, 12.0):
			continue
		_icon(SITE_ICONS.get(site["kind"], "landmark"), p, 18.0)
		if not _region.is_empty() and _region == _layout.region_at(site["at"]):
			_label(p, site["name"], 13, SEPIA, 11.0)
	if _pair.is_empty():
		for site in _layout.outposts:
			var p := _project(site["at"])
			if _inside(p, 10.0):
				_icon("outpost", p, 18.0)
		for shrine in _layout.shrine_candidates:
			var p := _project(shrine["at"])
			if _inside(p, 10.0):
				_icon(SITE_ICONS.get(shrine["kind"], "shrine_armed"), p, 13.0)
	if _region.is_empty() and _pair.is_empty():
		for region in _layout.regions:
			var center: Vector2 = region["at"]
			if region["id"] != "home":
				var centroid := Vector2.ZERO
				for vertex in region["outline"]:
					centroid += vertex
				center = center.lerp(centroid / region["outline"].size(), 0.55)
			_label(_project(center), str(region["name"]).to_upper(), 14, SEPIA, 31.0)


func _icon(kind: String, point: Vector2, side: float) -> void:
	var glyph: Dictionary = _entries.get(kind, {})
	if _local_atlas != null and not glyph.is_empty():
		var destination := Rect2(point - Vector2.ONE * side * 0.5, Vector2.ONE * side)
		var source := Rect2(glyph["x"], glyph["y"], glyph["w"], glyph["h"])
		draw_texture_rect_region(_local_atlas, destination, source)
		return
	draw_pictogram(self, kind, point, side * 0.72)


func _label(at: Vector2, value: String, font_size: int, color: Color, distance: float) -> void:
	var font := Look.body_font()
	var extent := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var offsets := [Vector2(distance, 0), Vector2(-extent.x - distance, 0), Vector2(-extent.x * 0.5, distance + extent.y),
		Vector2(-extent.x * 0.5, -distance), Vector2(distance, distance)]
	for delta in offsets:
		var pos: Vector2 = at + delta
		var rect := Rect2(pos - Vector2(2, extent.y), extent + Vector2(4, 4))
		if not Rect2(Vector2(11, 11), size - Vector2(22, 70)).encloses(rect) or _overlaps(rect):
			continue
		_labels.append(rect)
		draw_string_outline(font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, PAPER_LIGHT)
		draw_string(font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
		return


func _overlaps(rect: Rect2) -> bool:
	for label in _labels:
		if rect.intersects(label):
			return true
	return false


func _draw_scale() -> void:
	var font := Look.body_font()
	var anchor := Vector2(size.x - 31.0, 34.0)
	draw_string_outline(font, anchor - Vector2(7, 5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 4, PAPER)
	draw_string(font, anchor - Vector2(7, 5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK)
	draw_colored_polygon(PackedVector2Array([anchor + Vector2(0, 0), anchor + Vector2(7, 19),
		anchor + Vector2(0, 15), anchor + Vector2(-7, 19)]), INK)
	var meters := 1000 if _view.size.x > 4000.0 else 500
	var left := Vector2(24, size.y - 29)
	var right := left + Vector2(float(meters) * _scale, 0.0)
	draw_line(left, right, INK, 2.0, true)
	draw_line(left - Vector2(0, 5), left + Vector2(0, 5), INK, 2.0, true)
	draw_line(right - Vector2(0, 5), right + Vector2(0, 5), INK, 2.0, true)
	draw_string_outline(font, left - Vector2(0, 8), "%d m" % meters, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, PAPER)
	draw_string(font, left - Vector2(0, 8), "%d m" % meters, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)
	draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2.0), Color(0.30, 0.18, 0.10, 0.55), false, 2.0)


func _project(at: Vector2) -> Vector2:
	return at * _scale + _offset


func _project_line(points: PackedVector2Array) -> PackedVector2Array:
	var output := PackedVector2Array()
	for point in points:
		output.append(_project(point))
	return output


func _inside(point: Vector2, margin: float) -> bool:
	return Rect2(Vector2.ONE * margin, size - Vector2.ONE * margin * 2.0).has_point(point)


static func _time_label(times: Dictionary) -> String:
	return "%.1f / %.1f / %.1f min" % [float(times["walk"]) / 60.0, float(times["sprint"]) / 60.0, float(times["mount_deer"]) / 60.0]


## Spread wings over a map marker that is off the ground.
static func draw_wings(surface: CanvasItem, at: Vector2, span: float) -> void:
	var wings := PackedVector2Array([at + Vector2(-span, -span * 0.35), at + Vector2(-span * 0.45, -span * 0.8),
		at + Vector2(0.0, -span * 0.45), at + Vector2(span * 0.45, -span * 0.8), at + Vector2(span, -span * 0.35)])
	surface.draw_polyline(wings, PAPER_LIGHT, 4.4, true)
	surface.draw_polyline(wings, INK, 2.2, true)
