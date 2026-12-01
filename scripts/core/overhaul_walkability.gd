extends RefCounted
## The immutable terrain beneath the navigation grid. Rasterized from the same R16 triangles as
## physics, with exact water, cliff and lava footprints for contact tests.

const Layout = preload("res://scripts/core/overhaul_world_layout.gd")
const Heightfield = preload("res://scripts/core/overhaul_heightfield.gd")
const CELL_SIZE := 4.0
const CELL_COUNT := Heightfield.WORLD_QUADS / 2
const CLUSTER_SIDE := 64
const CLUSTER_COUNT := (CELL_COUNT + CLUSTER_SIDE - 1) / CLUSTER_SIDE
const ORIGIN := Heightfield.ORIGIN
const MAX_SLOPE_DEGREES := 40.0
const MAX_WADE_DEPTH := 0.8
const Farming = preload("res://scripts/core/farming_rules.gd")
const CELL_HALF_DIAGONAL := 2.828427125

enum { SLOPE = 1, CLIFF = 2, DEEP_WATER = 4, LAVA = 8, SHALLOWS = 16, OUTSIDE = 32 }
const BLOCKING := SLOPE | CLIFF | DEEP_WATER | LAVA | OUTSIDE

class Footprint:
	var bounds: Rect2
	var outline := PackedVector2Array()
	var a: Vector2
	var b: Vector2
	var radius_squared: float
	var flag: int
	var water_y: float
	var openings: Array[Dictionary] = []

	func covers(point: Vector2) -> bool:
		if not bounds.has_point(point):
			return false
		if not outline.is_empty():
			return Geometry2D.is_point_in_polygon(point, outline)
		return point.distance_squared_to(Geometry2D.get_closest_point_to_segment(point, a, b)) < radius_squared

	func flags_at(point: Vector2, surface_y: float, wade: float) -> int:
		if not covers(point):
			return 0
		if flag == DEEP_WATER:
			var depth := water_y - surface_y
			return DEEP_WATER if depth > wade else (SHALLOWS if depth > 0.0 else 0)
		for opening in openings:
			var radius: float = opening["radius_m"]
			if point.distance_squared_to(opening["at"]) <= radius * radius:
				return 0
		return flag

	func reaches_cell(center: Vector2) -> bool:
		if outline.is_empty():
			var radius := sqrt(radius_squared) + CELL_HALF_DIAGONAL
			return center.distance_squared_to(Geometry2D.get_closest_point_to_segment(center, a, b)) <= radius * radius
		if Geometry2D.is_point_in_polygon(center, outline):
			return true
		var previous := outline[-1]
		for endpoint in outline:
			var on_edge := Geometry2D.get_closest_point_to_segment(center, previous, endpoint)
			if center.distance_squared_to(on_edge) <= CELL_HALF_DIAGONAL * CELL_HALF_DIAGONAL:
				return true
			previous = endpoint
		return false

	func opening_covers_cell(center: Vector2) -> bool:
		for opening in openings:
			var radius: float = opening["radius_m"]
			var opening_center: Vector2 = opening["at"]
			var farthest := (center - opening_center).abs() + Vector2.ONE * CELL_SIZE * 0.5
			if farthest.length_squared() <= radius * radius:
				return true
		return false

var heightfield: Heightfield
var cells := PackedByteArray()
var max_slope_degrees := MAX_SLOPE_DEGREES
var max_wade := MAX_WADE_DEPTH
## True for the large-mount layer, whose routes end near a goal the mount cannot stand on.
var large := false
var _features: Dictionary = {}


func _init(layout: Layout, source: Heightfield) -> void:
	heightfield = source
	if layout == null:
		return
	for barrier in layout.barriers:
		var type: String = barrier["kind"]
		var flag := LAVA if type == "lava" else (DEEP_WATER if type in ["river", "lake"] else CLIFF)
		var crossings := layout.crossings.filter(func(site: Dictionary) -> bool: return site["barrier"] == barrier["id"])
		if barrier.has("outline"):
			var footprint := Footprint.new()
			footprint.outline = barrier.get("shore", barrier["outline"]) if flag == DEEP_WATER else barrier["outline"]
			footprint.bounds = Rect2(footprint.outline[0], Vector2.ZERO)
			for point in footprint.outline:
				footprint.bounds = footprint.bounds.expand(point)
			footprint.flag = flag
			footprint.water_y = float(barrier.get("surface_y_m", 0.0))
			footprint.openings.assign(crossings)
			_register_feature(footprint)
			continue
		var line: PackedVector2Array = barrier["line"]
		for i in range(1, line.size()):
			var footprint := Footprint.new()
			footprint.a = line[i - 1]
			footprint.b = line[i]
			var radius: float = barrier["half_width_m"]
			footprint.radius_squared = radius * radius
			footprint.bounds = Rect2(footprint.a, Vector2.ZERO).expand(footprint.b).grow(radius)
			footprint.flag = flag
			footprint.water_y = float(barrier.get("surface_y_m", 0.0))
			footprint.openings.assign(crossings)
			_register_feature(footprint)


static func cell_for(point: Vector2) -> Vector2i:
	return Vector2i(((point - ORIGIN) / CELL_SIZE).floor())


static func cluster_for(cell: Vector2i) -> Vector2i:
	return cell / CLUSTER_SIDE


static func inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < CELL_COUNT and cell.y < CELL_COUNT


static func cell_center(cell: Vector2i) -> Vector2:
	return ORIGIN + (Vector2(cell) + Vector2.ONE * 0.5) * CELL_SIZE


## An unbaked copy with the large-mount slope and wade limits, over the same heights and footprints.
func large_layer() -> RefCounted:
	var layer: RefCounted = get_script().new(null, heightfield)
	layer.large = true
	layer.max_slope_degrees = Farming.LARGE_MOUNT_SLOPE_DEGREES
	layer.max_wade = Farming.LARGE_MOUNT_WADE_DEPTH
	layer._features = _features
	return layer


func _register_feature(footprint: Footprint) -> void:
	# A corner probe can land exactly on the next cluster's first sample.
	var start := cluster_for(cell_for(footprint.bounds.position - Vector2.ONE * CELL_SIZE)).max(Vector2i.ZERO)
	var end := cluster_for(cell_for(footprint.bounds.end)).min(Vector2i.ONE * (CLUSTER_COUNT - 1))
	for z in range(start.y, end.y + 1):
		for x in range(start.x, end.x + 1):
			var key := Vector2i(x, z)
			if not _features.has(key):
				_features[key] = []
			_features[key].append(footprint)


func bake() -> void:
	cells.resize(CELL_COUNT * CELL_COUNT)
	var gradient := tan(deg_to_rad(max_slope_degrees)) * Heightfield.TILE_SPACING / Heightfield.HEIGHT_UNIT
	var slope_limit := floori(gradient * gradient)
	var north := heightfield.sample_row(0)
	var empty: Array = []
	for z in range(CELL_COUNT):
		var middle := heightfield.sample_row(z * 2 + 1)
		var south := heightfield.sample_row(z * 2 + 2)
		var row := z * CELL_COUNT
		var cluster_z := z / CLUSTER_SIDE
		for cluster_x in range(CLUSTER_COUNT):
			var features: Array = _features.get(Vector2i(cluster_x, cluster_z), empty)
			var end_x := mini((cluster_x + 1) * CLUSTER_SIDE, CELL_COUNT)
			for x in range(cluster_x * CLUSTER_SIDE, end_x):
				var sample := x * 2
				var a := north[sample]
				var b := north[sample + 1]
				var c := north[sample + 2]
				var d := middle[sample]
				var e := middle[sample + 1]
				var f := middle[sample + 2]
				var g := south[sample]
				var h := south[sample + 1]
				var i := south[sample + 2]
				var flags := 0
				if _steep(a, b, d, e, slope_limit) or _steep(b, c, e, f, slope_limit) \
						or _steep(d, e, g, h, slope_limit) or _steep(e, f, h, i, slope_limit):
					flags = SLOPE
				if not features.is_empty():
					var lowest := mini(mini(mini(a, b), mini(c, d)), mini(mini(e, f), mini(g, mini(h, i))))
					flags |= _feature_flags(Vector2i(x, z), e, lowest, features)
				cells[row + x] = flags
		north = south


static func _steep(a: int, b: int, c: int, d: int, limit: int) -> bool:
	var east := b - a
	var south := c - a
	var west := c - d
	var north := b - d
	return east * east + south * south > limit or west * west + north * north > limit


func _feature_flags(cell: Vector2i, mid: int, lowest: int, features: Array) -> int:
	var result := 0
	var corner := ORIGIN + Vector2(cell) * CELL_SIZE
	var box := Rect2(corner, Vector2.ONE * CELL_SIZE)
	var center := box.get_center()
	for feature: Footprint in features:
		if not feature.bounds.intersects(box, true) or not feature.reaches_cell(center):
			continue
		if feature.flag == DEEP_WATER:
			if feature.water_y - lowest * Heightfield.HEIGHT_UNIT > max_wade:
				result |= DEEP_WATER
			else:
				result |= feature.flags_at(center, mid * Heightfield.HEIGHT_UNIT, max_wade)
		elif not feature.opening_covers_cell(center):
			# A small part of the wall can cut a cell even when its center and corners are
			# clear. Pad the shape and only remove cells fully inside the authored opening.
			result |= feature.flag
	return result


func flags(cell: Vector2i) -> int:
	return cells[cell.y * CELL_COUNT + cell.x] if inside(cell) else OUTSIDE


## Exact water, lava and authored cliff flags at a point. Tile slope and dynamic buildings are
## handled by the cell grid and physics, respectively.
func contact_flags(point: Vector2, wade: float = max_wade) -> int:
	var cell := cell_for(point)
	if not inside(cell):
		return OUTSIDE
	if (cells[cell.y * CELL_COUNT + cell.x] & (CLIFF | DEEP_WATER | LAVA | SHALLOWS)) == 0:
		return 0
	var features = _features.get(cluster_for(cell))
	if features == null:
		return 0
	var result := 0
	for feature: Footprint in features:
		if feature.bounds.has_point(point):
			var height := heightfield.height_at(point) if feature.flag == DEEP_WATER else 0.0
			result |= feature.flags_at(point, height, wade)
	return result


func is_open(cell: Vector2i, obstacles: Dictionary) -> bool:
	return (flags(cell) & BLOCKING) == 0 and not obstacles.has(cell)


## Traverses every grid cell the world-space segment enters. At a grid corner require both
## orthogonal neighbors, matching AStarGrid2D's no-corner-cutting rule.
func line_open(a: Vector2, b: Vector2, obstacles: Dictionary) -> bool:
	var first := (a - ORIGIN) / CELL_SIZE
	var last := (b - ORIGIN) / CELL_SIZE
	var cell := Vector2i(first.floor())
	var goal := Vector2i(last.floor())
	if not is_open(cell, obstacles) or not is_open(goal, obstacles):
		return false
	var delta := last - first
	var sx := signi(goal.x - cell.x)
	var sz := signi(goal.y - cell.y)
	var tx := 1.0 / absf(delta.x) if sx != 0 else INF
	var tz := 1.0 / absf(delta.y) if sz != 0 else INF
	var next_x := (float(cell.x + (1 if sx > 0 else 0)) - first.x) / delta.x if sx != 0 else INF
	var next_z := (float(cell.y + (1 if sz > 0 else 0)) - first.y) / delta.y if sz != 0 else INF
	# The per-cell test below is is_open() written inline: this loop runs for every steering check.
	var grid := cells
	while cell != goal:
		if is_equal_approx(next_x, next_z):
			if not is_open(cell + Vector2i(sx, 0), obstacles) or not is_open(cell + Vector2i(0, sz), obstacles):
				return false
			cell += Vector2i(sx, sz)
			next_x += tx
			next_z += tz
		elif next_x < next_z:
			cell.x += sx
			next_x += tx
		else:
			cell.y += sz
			next_z += tz
		if cell.x < 0 or cell.y < 0 or cell.x >= CELL_COUNT or cell.y >= CELL_COUNT \
				or (grid[cell.y * CELL_COUNT + cell.x] & BLOCKING) != 0 or obstacles.has(cell):
			return false
		if cell.x == goal.x:
			next_x = INF
		if cell.y == goal.y:
			next_z = INF
	return true
