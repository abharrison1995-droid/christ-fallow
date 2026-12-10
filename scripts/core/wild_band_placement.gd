extends RefCounted
## Sites for the six equal-area sectors of each authored region.

const Placement = preload("res://scripts/core/world_placement.gd")
const World = preload("res://scripts/core/overhaul_world_layout.gd")
const SECTORS := 6
const SPARE_SITES := 4
const SEPARATION := 150.0
const SITE_CLEARANCE := 40.0
const CAMP_CLEARANCE := 90.0
# The Waking Hollow can be up to 24 m from camp 0. Keep its clearance even in valley-start saves.
const START_CLEARANCE := SEPARATION + 24.0


static func choose(state: Node, rng: RandomNumberGenerator) -> Dictionary:
	var layout: RefCounted = state.valley_layout
	var camps: Array[Vector2] = []
	for faction: Dictionary in state.factions.values():
		camps.append(flat(faction["camp_position"]))
	var landmarks: Array[Vector2] = []
	for sites: Array in [layout.source.landmarks, layout.source.outposts, layout.source.shrine_candidates,
			layout.source.points_of_interest]:
		for site: Dictionary in sites:
			landmarks.append(site["at"])
	var blocked := {"camps": camps, "landmarks": landmarks, "start": flat(layout.camp_position(0))}
	var chosen: Array[Vector2] = []
	var by_region := {}
	for region: Dictionary in layout.source.regions:
		var sites := _choose_region(state, rng, region, blocked, chosen)
		by_region[region["id"]] = sites
		for site: Vector3 in sites["homes"]:
			chosen.append(flat(site))
	# Give all occupied homes priority over reserves so changing a reserve cannot displace a band.
	for region: Dictionary in layout.source.regions:
		var result: Dictionary = by_region[region["id"]]
		var outline: PackedVector2Array = region["outline"]
		var bounds := _bounds(outline)
		var reserves: Array[Vector3] = []
		var spacing := chosen.duplicate()
		for attempt in 384:
			var site := _sample(state, rng, region["id"], bounds)
			if site != Vector3.INF and _clear(state, site, blocked, spacing):
				reserves.append(site)
				spacing.append(flat(site))
				if reserves.size() == SPARE_SITES:
					break
		result["reserves"] = reserves
	return by_region


static func _choose_region(state: Node, rng: RandomNumberGenerator, region: Dictionary,
		blocked: Dictionary, previous: Array[Vector2]) -> Dictionary:
	var outline: PackedVector2Array = region["outline"]
	var bounds := _bounds(outline)
	var center := _centroid(outline)
	var rotation := rng.randf() * TAU
	var best: Array[Vector3] = []
	var best_edges := PackedFloat64Array()
	for sweep in 8:
		var edges := sector_edges(outline, center, rotation + float(sweep) * TAU / 8.0)
		var spacing := previous.duplicate()
		var homes: Array[Vector3] = []
		homes.resize(SECTORS)
		homes.fill(Vector3.INF)
		var found := 0
		for attempt in 768:
			var point := _sample(state, rng, region["id"], bounds)
			if point == Vector3.INF:
				continue
			var sector := sector_at(flat(point), center, edges)
			if homes[sector] != Vector3.INF or not _clear(state, point, blocked, spacing):
				continue
			homes[sector] = point
			spacing.append(flat(point))
			found += 1
			if found == SECTORS:
				return {"homes": homes, "edges": edges, "center": center}
		if homes.count(Vector3.INF) < SECTORS - best.size():
			best.assign(homes.filter(func(site: Vector3) -> bool: return site != Vector3.INF))
			best_edges = edges
	push_warning("Wild Bands could place only %d of %d homes in %s." % [best.size(), SECTORS, region["id"]])
	return {"homes": best, "edges": best_edges, "center": center}


static func sector_at(point: Vector2, center: Vector2, edges: PackedFloat64Array) -> int:
	var angle := edges[0] + fposmod((point - center).angle() - edges[0], TAU)
	for i in range(1, edges.size() - 1):
		if angle < edges[i]:
			return i - 1
	return SECTORS - 1


static func sector_edges(outline: PackedVector2Array, center: Vector2, start: float) -> PackedFloat64Array:
	var edges := PackedFloat64Array([start])
	var area := absf(_signed_twice_area(outline)) / SECTORS
	var reach := _bounds(outline).size.length() * 3.0
	for sector in range(1, SECTORS):
		var from := edges[sector - 1]
		var low := from
		var high := minf(from + PI, start + TAU)
		for iteration in 22:
			var to := (low + high) * 0.5
			var wedge := PackedVector2Array([center, center + Vector2.from_angle(from) * reach,
				center + Vector2.from_angle((from + to) * 0.5) * reach, center + Vector2.from_angle(to) * reach])
			var covered := 0.0
			for piece in Geometry2D.intersect_polygons(outline, wedge):
				covered += absf(_signed_twice_area(piece))
			if covered < area:
				low = to
			else:
				high = to
		edges.append((low + high) * 0.5)
	edges.append(start + TAU)
	return edges


static func _centroid(outline: PackedVector2Array) -> Vector2:
	var weighted := Vector2.ZERO
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		weighted += (a + b) * a.cross(b)
	return weighted / (3.0 * _signed_twice_area(outline))


static func _signed_twice_area(outline: PackedVector2Array) -> float:
	var area := 0.0
	for i in outline.size():
		area += outline[i].cross(outline[(i + 1) % outline.size()])
	return area


static func _bounds(outline: PackedVector2Array) -> Rect2:
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for point in outline:
		bounds = bounds.expand(point)
	return bounds


static func _sample(state: Node, rng: RandomNumberGenerator, region: String, bounds: Rect2) -> Vector3:
	var center := bounds.get_center()
	return Placement.dry_point(state.valley_nav, state.valley_layout, Vector3(center.x, 0.0, center.y),
		0.0, bounds.size.length() * 0.5, rng, region, bounds)


static func _clear(state: Node, position: Vector3, blocked: Dictionary, spacing: Array[Vector2]) -> bool:
	var point := flat(position)
	if point.distance_squared_to(blocked["start"]) < START_CLEARANCE ** 2:
		return false
	for camp: Vector2 in blocked["camps"]:
		if point.distance_squared_to(camp) < CAMP_CLEARANCE ** 2:
			return false
	for home in spacing:
		if point.distance_squared_to(home) < SEPARATION ** 2:
			return false
	for site: Vector2 in blocked["landmarks"]:
		if point.distance_squared_to(site) < SITE_CLEARANCE ** 2:
			return false
	for road: Dictionary in state.valley_layout.source.routes:
		if World.distance_to_line(point, road["line"]) < SITE_CLEARANCE:
			return false
	for i in 6:
		var step := Vector2.from_angle(TAU * i / 6.0) * 12.0
		var edge: Vector3 = state.valley_layout.at(point + step)
		if not Placement.is_dry(state.valley_nav, edge) or not state.valley_nav.can_traverse(position, edge):
			return false
	return true


static func flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)
