extends RefCounted
## Checks the authored route graph and its geometry. O2 verifies travel on the built terrain.

const WorldLayout = preload("res://scripts/core/overhaul_world_layout.gd")
const TravelTime = preload("res://scripts/tools/travel_time.gd")
const WALK_MPS := TravelTime.REFERENCE_WALK_SPEED
const REGION_FACTIONS := {"home": 0, "forest": 2, "shore": 3, "ridge": 4, "badlands": 1}
const NEAR := ["forest", "shore"]
const FAR := ["ridge", "badlands"]


static func inspect(layout) -> Dictionary:
	var issues: Array[String] = []
	var result := {"id": layout.id, "title": layout.title, "issues": issues}
	_check_geography(layout, issues)
	var named_sites := _check_sites(layout, issues)
	var edges := _check_roads(layout, issues)
	var routes := _check_connections(layout, edges, issues)
	var tile_side: int = WorldLayout.HEIGHTMAP_TILE_M / WorldLayout.HEIGHTMAP_SAMPLE_M + 1
	result.merge({"named_sites": named_sites, "pairs": routes, "tile_bytes": tile_side * tile_side * 2,
		"region_count": layout.regions.size(), "shrine_count": layout.shrine_candidates.size()})
	result["passed"] = issues.is_empty()
	return result


static func _check_geography(layout, issues: Array[String]) -> void:
	var tile: Dictionary = layout.heightmap_source
	var sample_m: int = tile.get("sample_spacing_m", 0)
	var size_m: int = tile.get("tile_size_m", 0)
	var max_height: float = tile.get("max_height_m", 0.0)
	if sample_m != WorldLayout.HEIGHTMAP_SAMPLE_M or size_m != WorldLayout.HEIGHTMAP_TILE_M \
			or max_height != WorldLayout.HEIGHTMAP_MAX_M or tile.get("tiles_across") != 4 \
			or tile.get("encoding") != "r16le" or tile.get("shared_edge_samples") != true:
		issues.append("Height input does not match the S1 sampling and four-by-four tile contract.")
	else:
		var samples := size_m / sample_m + 1
		if samples * samples * 2 > WorldLayout.HEIGHTMAP_TILE_BYTE_LIMIT:
			issues.append("A height tile exceeds the 1.5 MB budget.")

	if layout.regions.size() not in [7, 8] or layout.colonies.size() != REGION_FACTIONS.size():
		issues.append("The world must have five colony regions and two or three wild regions.")
	if not (0.0 < layout.rings_m.x and layout.rings_m.x < layout.rings_m.y and layout.rings_m.y < layout.rings_m.z):
		issues.append("The home, middle and outer ring radii must increase.")
	var home: Dictionary = layout.colony("home")
	if home.is_empty() or not layout.awakening_area.size.is_equal_approx(Vector2(600, 600)) \
			or not layout.awakening_area.get_center().is_equal_approx(home["at"]):
		issues.append("The Awakening area must extend 300 m from the home colony.")
	else:
		for i in range(16):
			if layout.region_at(layout.awakening_area.get_center() + Vector2.from_angle(TAU * i / 16.0) * 300.0) != "home":
				issues.append("The Awakening radius crosses the valley region boundary.")
				break
	var area := 0.0
	var region_ids := {}
	for region in layout.regions:
		var id: String = region["id"]
		if region_ids.has(id):
			issues.append("Duplicate region ID %s." % id)
		region_ids[id] = true
		var outline: PackedVector2Array = region["outline"]
		if outline.size() < 3 or Geometry2D.triangulate_polygon(outline).is_empty() or str(region["resource"]).is_empty():
			issues.append("Region %s needs a valid boundary and signature resource." % id)
		area += _polygon_area(outline)
	if not is_equal_approx(area, WorldLayout.WORLD_SIZE * WorldLayout.WORLD_SIZE):
		issues.append("The region boundaries must cover the 6 × 6 km extent.")
	for id in REGION_FACTIONS:
		var colony: Dictionary = layout.colony(id)
		if colony.is_empty() or colony["faction"] != REGION_FACTIONS[id] or colony["region"] != id:
			issues.append("Missing colony or incorrect lineage region for %s." % id)
			continue
		if layout.region_at(colony["at"]) != id or not layout.barrier_at(colony["at"]).is_empty():
			issues.append("Colony %s must be on open ground in its region." % id)
		var ring: String = "home" if id == "home" else ("middle" if id in NEAR else "outer")
		if colony["ring"] != ring or layout.ring_at(colony["at"]) != ring:
			issues.append("Colony %s must be assigned to the %s ring." % [id, ring])
	var rival_ids: Array = Array(layout.rival_order)
	rival_ids.sort()
	if rival_ids != ["badlands", "forest", "ridge", "shore"]:
		issues.append("Rival neighbours must be ordered around the four settled rival regions.")
	for point in [Vector2(-3000, -3000), Vector2(3000, -3000), Vector2(3000, 3000), Vector2(-3000, 3000)]:
		var extent: float = layout.awakening_area.get_center().distance_to(point)
		if extent > layout.rings_m.z:
			issues.append("The outer ring fails to cover a corner of the world.")
			break


static func _polygon_area(outline: PackedVector2Array) -> float:
	var area := 0.0
	for i in range(outline.size()):
		area += outline[i].cross(outline[(i + 1) % outline.size()])
	return absf(area * 0.5)


static func _check_sites(layout, issues: Array[String]) -> Dictionary:
	var counts := {}
	var signature_counts := {}
	var named_ids := {}
	for landmark in layout.landmarks:
		var region: String = landmark["region"]
		var id: String = landmark["id"]
		if named_ids.has(id) or str(landmark["name"]).is_empty():
			issues.append("Missing or duplicate landmark %s." % id)
		named_ids[id] = true
		if layout.region_at(landmark["at"]) != region:
			issues.append("%s is outside its assigned region." % landmark["name"])
		counts[region] = counts.get(region, 0) + 1
		if landmark["signature"]:
			signature_counts[region] = signature_counts.get(region, 0) + 1
	for region in layout.regions:
		var id: String = region["id"]
		if counts.get(id, 0) not in [5, 6, 7] or signature_counts.get(id, 0) != 1:
			issues.append("Region %s needs a signature landmark and four to six other named landmarks." % id)

	if layout.shrine_candidates.size() <= 16:
		issues.append("The authored shrine pool must offer more than the maximum 16 active sites.")
	var shrine_ids := {}
	var nearest_shrine_m := INF
	for shrine in layout.shrine_candidates:
		var at: Vector2 = shrine["at"]
		if shrine_ids.has(shrine["id"]) or layout.region_at(at) != shrine["region"] \
				or layout.ring_at(at) != shrine["ring"] or not layout.barrier_at(at).is_empty():
			issues.append("Invalid shrine site %s." % shrine["id"])
		shrine_ids[shrine["id"]] = true
		for site in layout.colonies:
			var gap: float = at.distance_to(site["at"])
			nearest_shrine_m = minf(nearest_shrine_m, gap)
			if gap < 300.0:
				issues.append("Shrine %s is %.0f m from %s." % [shrine["id"], gap, site["name"]])
	var outpost_regions := {}
	for outpost in layout.outposts:
		var at: Vector2 = outpost["at"]
		if layout.region_at(at) != outpost["region"] or not layout.barrier_at(at).is_empty():
			issues.append("Outpost %s must be on open ground in its resource region." % outpost["id"])
		outpost_regions[outpost["region"]] = true
	for region in layout.regions:
		if region["id"] != "home" and not outpost_regions.has(region["id"]):
			issues.append("Region %s has no remote outpost site." % region["id"])
	var interior_sites := 0
	for landmark in layout.landmarks:
		if _nearest_main_road(layout, landmark["at"]) > 300.0:
			interior_sites += 1
	return {"landmarks": layout.landmarks.size(), "outposts": layout.outposts.size(),
		"nearest_shrine_m": nearest_shrine_m if is_finite(nearest_shrine_m) else 0.0,
		"interior_landmarks": interior_sites, "road_pois": layout.points_of_interest.size()}


static func _nearest_main_road(layout, at: Vector2) -> float:
	var distance := INF
	for road in layout.routes:
		if road["kind"] != "alternate":
			distance = minf(distance, WorldLayout.distance_to_line(at, road["line"]))
	return distance


static func _check_roads(layout, issues: Array[String]) -> Array[Dictionary]:
	var road_ids := {}
	var usable: Array[Dictionary] = []
	var pois := {}
	var bounds: Rect2 = layout.bounds()
	for point in layout.points_of_interest:
		if not pois.has(point["route"]):
			pois[point["route"]] = []
		pois[point["route"]].append(point)
	for road in layout.routes:
		var id: String = road["id"]
		var line: PackedVector2Array = road["line"]
		var from: Dictionary = layout.colony(road["from"])
		var to: Dictionary = layout.colony(road["to"])
		if road_ids.has(id) or from.is_empty() or to.is_empty() or from == to or line.size() < 2 \
				or not line[0].is_equal_approx(from["at"]) or not line[-1].is_equal_approx(to["at"]):
			issues.append("Road %s must join two known colonies and have a unique ID." % id)
			continue
		road_ids[id] = true
		var blocked := _blocked_road_position(layout, line, bounds)
		if blocked:
			issues.append("Road %s hits %s at %s." % [id, blocked["barrier"], blocked["at"]])
			continue
		var edge: Dictionary = road.duplicate()
		edge["length_m"] = WorldLayout.line_length(line)
		edge["passages"] = _road_passages(layout, line)
		usable.append(edge)
		if road["kind"] != "alternate":
			_check_poi_gaps(edge, pois.get(id, []), issues)
	for id in pois:
		if not road_ids.has(id):
			issues.append("A point of interest refers to unknown road %s." % id)
	return usable


static func _blocked_road_position(layout, line: PackedVector2Array, bounds: Rect2) -> Dictionary:
	for i in range(1, line.size()):
		var steps := maxi(1, ceili(line[i - 1].distance_to(line[i]) / 8.0))
		for step in range(steps + 1):
			var at := line[i - 1].lerp(line[i], float(step) / steps)
			var solid: String = layout.barrier_at(at)
			if not bounds.has_point(at) or not solid.is_empty():
				return {"barrier": solid if not solid.is_empty() else "world boundary", "at": at.round()}
	return {}


static func _road_passages(layout, line: PackedVector2Array) -> PackedStringArray:
	var passages := PackedStringArray()
	for crossing in layout.crossings:
		if WorldLayout.distance_to_line(crossing["at"], line) < float(crossing["radius_m"]):
			passages.append(crossing["id"])
	return passages


static func _check_poi_gaps(road: Dictionary, points: Array, issues: Array[String]) -> void:
	var line: PackedVector2Array = road["line"]
	var distance_m: float = road["length_m"]
	var stops := PackedFloat32Array([0.0, distance_m])
	for point in points:
		var meters: float = point["meters"]
		if meters <= 0.0 or meters >= distance_m or WorldLayout.point_at_distance(line, meters).distance_to(point["at"]) > 1.0:
			issues.append("Point of interest %s is off its assigned road." % point["id"])
		else:
			stops.append(meters)
	stops.sort()
	for i in range(1, stops.size()):
		var seconds := (stops[i] - stops[i - 1]) / WALK_MPS
		if seconds < 45.0 or seconds > 60.0:
			issues.append("%s has a %.1f s point-of-interest gap outside 45–60 s." % [road["id"], seconds])


static func _check_connections(layout, edges: Array[Dictionary], issues: Array[String]) -> Array[Dictionary]:
	var pairs: Array[Dictionary] = []
	for i in range(layout.colonies.size()):
		for j in range(i + 1, layout.colonies.size()):
			var from: String = layout.colonies[i]["id"]
			var to: String = layout.colonies[j]["id"]
			var primary := _shortest(edges, from, to, {})
			if primary.is_empty():
				issues.append("No route from %s to %s." % [from, to])
				continue
			var secondary := _shortest(edges, from, to, primary)
			if secondary.is_empty():
				issues.append("%s → %s lacks a fallback road with independent passages." % [from, to])
			var limits := _target(from, to, layout.rival_order)
			var walk_min: float = primary["times"]["walk"] / 60.0
			if limits != Vector2.ZERO and (walk_min < limits.x or walk_min > limits.y):
				issues.append("%s → %s is %.2f min, outside %.1f–%.1f min." % [from, to, walk_min, limits.x, limits.y])
			var separation := 0.0
			if not secondary.is_empty():
				separation = _separation(primary["line"], secondary["line"], secondary["length_m"])
				if separation < 0.55:
					issues.append("The fallback from %s to %s follows too much of the same corridor." % [from, to])
			pairs.append({"from": from, "to": to, "primary": primary, "secondary": secondary,
				"target_min": limits, "separation": separation})
	return pairs


static func _target(from: String, to: String, rival_order: PackedStringArray) -> Vector2:
	if from == "home" or to == "home":
		var rival := to if from == "home" else from
		if rival in NEAR:
			return Vector2(4.5, 5.5)
		if rival in FAR:
			return Vector2(7.2, 8.8)
	var from_index := rival_order.find(from)
	var to_index := rival_order.find(to)
	if from_index >= 0 and to_index >= 0 and abs(from_index - to_index) in [1, rival_order.size() - 1]:
		return Vector2(8.0, 10.0)
	return Vector2.ZERO


static func _shortest(edges: Array[Dictionary], from: String, to: String, blocked: Dictionary) -> Dictionary:
	var distances := {from: 0.0}
	var previous := {}
	var visited := {}
	var forbidden_roads: PackedStringArray = blocked.get("roads", PackedStringArray())
	var forbidden_passages: PackedStringArray = blocked.get("passages", PackedStringArray())
	var forbidden_stops: PackedStringArray = blocked.get("stops", PackedStringArray())
	while true:
		var current := ""
		var distance := INF
		for id in distances:
			if not visited.has(id) and distances[id] < distance:
				current = id
				distance = distances[id]
		if current.is_empty():
			return {}
		if current == to:
			return _describe_path(previous, from, to, distance)
		visited[current] = true
		for edge in edges:
			if edge["id"] in forbidden_roads or (edge["from"] != current and edge["to"] != current):
				continue
			var next: String = edge["to"] if edge["from"] == current else edge["from"]
			if visited.has(next) or (next != to and next in forbidden_stops) or _shares_passage(edge["passages"], forbidden_passages):
				continue
			var length: float = distance + edge["length_m"]
			if length < distances.get(next, INF):
				distances[next] = length
				previous[next] = {"from": current, "edge": edge}
	return {}


static func _shares_passage(passages: PackedStringArray, forbidden: PackedStringArray) -> bool:
	for id in passages:
		if id in forbidden:
			return true
	return false


static func _describe_path(previous: Dictionary, from: String, to: String, length_m: float) -> Dictionary:
	var steps: Array[Dictionary] = []
	var cursor := to
	while cursor != from:
		steps.push_front(previous[cursor])
		cursor = previous[cursor]["from"]
	var polyline := PackedVector2Array()
	var roads := PackedStringArray()
	var stops := PackedStringArray([from])
	var passages := PackedStringArray()
	for step in steps:
		var edge: Dictionary = step["edge"]
		var line: PackedVector2Array = edge["line"].duplicate()
		var reverse: bool = step["from"] != edge["from"]
		if reverse:
			line.reverse()
		if not polyline.is_empty():
			line.remove_at(0)
		polyline.append_array(line)
		stops.append(edge["from"] if reverse else edge["to"])
		roads.append(edge["id"])
		for id in edge["passages"]:
			if id not in passages:
				passages.append(id)
	var times := {}
	var speeds := TravelTime.speeds(WALK_MPS)
	for mode in speeds:
		times[mode] = length_m / speeds[mode]
	return {"line": polyline, "length_m": length_m, "roads": roads, "stops": stops, "passages": passages, "times": times}


static func _separation(primary: PackedVector2Array, secondary: PackedVector2Array, length_m: float) -> float:
	var tests := maxi(1, ceili(length_m / 80.0))
	var clear := 0
	for i in range(tests):
		var at := WorldLayout.point_at_distance(secondary, length_m * (i + 0.5) / tests)
		if WorldLayout.distance_to_line(at, primary) > 120.0:
			clear += 1
	return float(clear) / tests
