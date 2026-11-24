extends Control
## Shared cartography for the campaign World Map and the 6 km layout review.

const WorldLayout = preload("res://scripts/core/overhaul_world_layout.gd")
const Look = preload("res://scripts/ui/fallow_theme.gd")
const PAPER := Color("ccad79")
const INK := Color("352a20")
const SEPIA := Color("68523a")
const DEEP_WATER := Color("385a68")
const SHALLOWS := Color("759399")
const CLAY := Color("9a3425")
const ALT_INK := Color("2a535a")
const RING := Color(0.32, 0.23, 0.12, 0.35)
const BIOME_INK := {
	"valley": Color(0.70, 0.66, 0.30, 0.25), "forest": Color(0.31, 0.39, 0.20, 0.37),
	"shore": Color(0.35, 0.47, 0.38, 0.28), "highlands": Color(0.46, 0.38, 0.30, 0.29),
	"volcanic": Color(0.58, 0.25, 0.19, 0.34), "canyon": Color(0.65, 0.36, 0.20, 0.34),
	"mountain": Color(0.36, 0.36, 0.36, 0.30), "marsh": Color(0.28, 0.44, 0.40, 0.34),
}
const SITE_ICONS := {
	"stones": "megalith", "vista": "vista", "ford": "antler_beacon", "cliff": "ochre_cliff",
	"spring": "hot_spring", "bones": "giant_bones", "tree": "petrified_tree", "cave": "bone_cave",
	"falls": "waterfall", "lake": "lake", "volcano": "volcano", "cache": "obsidian_cache_active",
	"apex": "apex_creature", "mountain": "pass", "pass": "pass", "canyon_mouth": "pass",
	"bone_shrine": "bone_shrine_armed", "ritual_site": "ritual_site_armed",
}

static var _procedural_paper: Texture2D

var _layout: Resource
var _view: Rect2
var _pair: Dictionary
var _overview_pairs: Array
var _region: String
var _paper: Texture2D
var _atlas: Texture2D
var _entries: Dictionary
var _terrain_strokes := PackedVector2Array()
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


static func _make_paper() -> Texture2D:
	var grain := Image.create(192, 192, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5011
	for y in range(grain.get_height()):
		for x in range(grain.get_width()):
			var grain_strength := rng.randf_range(-0.027, 0.025) + 0.023 * sin(TAU * x / 64.0 + TAU * y / 96.0)
			grain.set_pixel(x, y, PAPER + Color(grain_strength, grain_strength, grain_strength, 0.0))
	return ImageTexture.create_from_image(grain)


func show_layout(layout: Resource, view: Rect2, art: Dictionary, overview_pairs: Array, region: String = "", pair: Dictionary = {}) -> void:
	if _layout != layout:
		_layout = layout
		_trace_slopes()
	_view = view
	_paper = art.get("paper")
	_atlas = art.get("atlas")
	_entries = art.get("entries", {})
	_pair = pair
	_overview_pairs = overview_pairs
	_region = region
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()


func _trace_slopes() -> void:
	_terrain_strokes.clear()
	for y in range(-2900, 2900, 85):
		for x in range(-2900, 2900, 85):
			var shift := sin(x * 0.205 + y * 0.031) * 20.0
			var at := Vector2(x + shift, y - shift)
			var here: float = _layout.elevation_at(at)
			var slope := Vector2(_layout.elevation_at(at + Vector2(60, 0)) - here,
				_layout.elevation_at(at + Vector2(0, 60)) - here)
			if slope.length() < 13.0 or here < 66.0 or not _layout.barrier_at(at).is_empty():
				continue
			_terrain_strokes.append(at)
			_terrain_strokes.append(at - slope.limit_length(38.0) * 1.3)


func _draw() -> void:
	if _layout == null or _view.size.x <= 0.0:
		return
	_scale = minf(size.x / _view.size.x, size.y / _view.size.y)
	_offset = size * 0.5 - _view.get_center() * _scale
	_labels.clear()
	draw_ground(self, Rect2(Vector2.ZERO, size), _paper)
	for region in _layout.regions:
		draw_colored_polygon(_project_line(region["outline"]), BIOME_INK[region["biome"]])
		for i in range(region["outline"].size()):
			var a: Vector2 = region["outline"][i]
			var b: Vector2 = region["outline"][(i + 1) % region["outline"].size()]
			draw_dashed_line(_project(a), _project(b), Color(0.23, 0.17, 0.12, 0.26), 1.0, 5.0)
	for i in range(0, _terrain_strokes.size(), 2):
		var at := _terrain_strokes[i]
		if _view.has_point(at):
			draw_line(_project(at), _project(_terrain_strokes[i + 1]), Color(0.19, 0.13, 0.10, 0.39), 1.15, true)
	_draw_geography()
	_draw_route_lines()
	_draw_symbols()
	_draw_scale()


func _draw_geography() -> void:
	for barrier in _layout.barriers:
		match barrier["kind"]:
			"river":
				draw_river(self, _project_line(barrier["line"]), float(barrier["half_width_m"]) * _scale * 2.0,
					float(barrier["shallows_m"]) * _scale)
			"lake":
				draw_colored_polygon(_project_line(barrier["shore"]), SHALLOWS)
				draw_colored_polygon(_project_line(barrier["outline"]), DEEP_WATER)
				for y in range(-12, 13):
					var at: Vector2 = barrier["landmark_anchor"] + Vector2(460 + sin(y * 1.9) * 160, float(y) * 70.0)
					if WorldLayout.barrier_contains(barrier, at + Vector2(70, 0)) and WorldLayout.barrier_contains(barrier, at):
						draw_line(_project(at), _project(at + Vector2(70, 0)), Color(0.78, 0.86, 0.80, 0.20), 1.6, true)
			"ridge", "canyon":
				_draw_escarpment(barrier)
			"lava":
				if barrier.has("outline"):
					draw_colored_polygon(_project_line(barrier["outline"]), Color("ad432c"))
				else:
					draw_polyline(_project_line(barrier["line"]), Color("ad432c"), float(barrier["half_width_m"]) * _scale * 2.0, true)
	var opening: Vector2 = _layout.awakening_area.get_center()
	for radius in [_layout.rings_m.x, _layout.rings_m.y]:
		draw_arc(_project(opening), radius * _scale, 0.0, TAU, 120, RING, 1.35, true)
	draw_arc(_project(opening), 300.0 * _scale, 0.0, TAU, 48, CLAY, 1.65, true)


func _draw_escarpment(barrier: Dictionary) -> void:
	var line: PackedVector2Array = barrier["line"]
	var span := WorldLayout.line_length(line)
	var width: float = barrier["half_width_m"]
	var count := ceili(span / 36.0)
	for i in range(count):
		var at := WorldLayout.point_at_distance(line, (i + 0.5) * span / count)
		if not _layout.crossing_at(barrier["id"], at).is_empty():
			continue
		var next := WorldLayout.point_at_distance(line, (i + 1.0) * span / count)
		var normal := at.direction_to(next).orthogonal()
		var back := at - normal * width * 0.66
		var front := at + normal * width * 0.66
		draw_line(_project(back), _project(front), Color(0.21, 0.14, 0.10, 0.52), 1.3, true)
		draw_line(_project(back), _project(back + next - at), INK, 1.55, true)
		if barrier["kind"] == "canyon":
			draw_line(_project(front), _project(front + next - at), INK, 1.55, true)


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
		_icon(SITE_ICONS[site["kind"]], p, 23.0 if named else 13.0)
		if named:
			_label(p, site["name"], 14, INK, 13.0)
	for site in _layout.crossings:
		var p := _project(site["at"])
		if not _inside(p, 12.0):
			continue
		_icon(SITE_ICONS[site["kind"]], p, 18.0)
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
				_icon(SITE_ICONS[shrine["kind"]], p, 13.0)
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
	if _atlas != null and not glyph.is_empty():
		var destination := Rect2(point - Vector2.ONE * side * 0.5, Vector2.ONE * side)
		var source := Rect2(glyph["x"], glyph["y"], glyph["w"], glyph["h"])
		draw_texture_rect_region(_atlas, destination, source)
		return
	var size_px := side * 0.28
	var diamond := PackedVector2Array([point + Vector2(0, -size_px), point + Vector2(size_px, 0),
		point + Vector2(0, size_px), point + Vector2(-size_px, 0)])
	draw_colored_polygon(diamond, INK)
	draw_circle(point, size_px * 0.42, PAPER)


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
		draw_string_outline(font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color("e2c18c"))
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
