extends SceneTree
## Check the 6 km portal navigator using the baked Crown Ridges height tiles.

const Layout = preload("res://scripts/core/overhaul_world_layout.gd")
const HEIGHT_LAYOUT := "res://data/world/crown_ridges.tres"
const Heightfield = preload("res://scripts/core/overhaul_heightfield.gd")
const Terrain = preload("res://scripts/core/overhaul_walkability.gd")
const Navigation = preload("res://scripts/core/overhaul_navigation.gd")
const LayoutVerifier = preload("res://scripts/tools/verify_overhaul_layout.gd")
const TravelTime = preload("res://scripts/tools/travel_time.gd")
const Gate = preload("res://scripts/core/standing_stone_gate.gd")
const SpatialIndex = preload("res://scripts/core/spatial_index.gd")
const MapExploration = preload("res://scripts/core/map_exploration.gd")

class Scout extends Node3D:
	var faction_id := 0
	var hp := 100.0
	var is_dead := false
	var is_wounded := false
	var is_leader := true

var _layout: Layout
var _heightfield := Heightfield.new()
var _nav := Navigation.new()
var _failures := 0
var _query_times := PackedFloat32Array()


func _initialize() -> void:
	_run.call_deferred()


func _option(prefix: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix).replace("\\", "/")
	return ""


func _run() -> void:
	_layout = load(HEIGHT_LAYOUT) as Layout
	var error := _heightfield.load_tiles(_option("--height-dir="), _layout.id)
	if error != OK:
		push_error("Cannot load the Crown Ridges heightfield: " + error_string(error))
		quit(1)
		return
	_nav.configure_overhaul(_layout, _heightfield)
	if not await _wait_for_idle() or not _nav.is_ready():
		_check(false, "Crown Ridges portal graph becomes ready")
		_finish()
		return
	print("NAV BUILD ", JSON.stringify(_nav.metrics()))
	_check(_nav.metrics()["clusters"] == 576, "6 km of 4 m navigation cells spans 576 portal clusters")
	_check_terrain()
	await _check_colonies()
	await _check_ford_detour()
	await _check_obstacles()
	await _check_gate()
	await _check_separate_region()
	_check_full_world_index()
	_query_times.sort()
	if not _query_times.is_empty():
		print("NAV QUERY median %.3f ms, p95 %.3f ms, max %.3f ms (%d requests)" %
			[_query_times[_query_times.size() / 2], _query_times[floori(float(_query_times.size() - 1) * 0.95)],
			_query_times[-1], _query_times.size()])
	_finish()


func _finish() -> void:
	_nav.clear()
	if _failures == 0:
		print("CROWN RIDGES NAVIGATION PASSED")
	quit(0 if _failures == 0 else 1)


func _check(ok: bool, message: String) -> void:
	if ok:
		print("PASS ", message)
	else:
		_failures += 1
		push_error(message)


func _wait_for_idle() -> bool:
	var deadline := Time.get_ticks_msec() + 60000
	while not _nav.idle():
		_nav.poll()
		if Time.get_ticks_msec() >= deadline:
			return false
		await process_frame
	return true


func _receive(id: int) -> Dictionary:
	var deadline := Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < deadline:
		_nav.poll()
		var result: Variant = _nav.take_path(id)
		if result is Dictionary:
			_query_times.append(result["worker_ms"])
			return result
		await process_frame
	_check(false, "Navigation request %d completed" % id)
	_nav.cancel_path(id)
	return {"path": PackedVector3Array(), "worker_ms": 0.0, "separated": false}


func _point(at: Vector2) -> Vector3:
	return _heightfield.ground(Vector3(at.x, 0.0, at.y))


func _site(sites: Array[Dictionary], id: String) -> Dictionary:
	for site in sites:
		if site["id"] == id:
			return site
	return {}


func _check_terrain() -> void:
	var river: PackedVector2Array = _site(_layout.barriers, "fallow_river")["line"]
	var deep := _point(river[5].lerp(river[6], 0.5))
	var ford := _point(_site(_layout.crossings, "ford_01")["at"])
	var ridge := _point(Vector2(430, -1534))
	var ridge_pass := _point(_site(_layout.crossings, "pass_01")["at"])
	var lava := _point(_site(_layout.barriers, "lava_pool")["landmark_anchor"])
	var lake := _point(Vector2(2480, 80))
	var shore := _point(Vector2(2034, 80))
	_check((_nav.terrain_flags(_nav.world_to_cell(deep)) & Terrain.DEEP_WATER) != 0
		and _nav.is_cell_blocked(_nav.world_to_cell(deep)), "deep river is blocked")
	_check((_nav.contact_flags(ford) & Terrain.SHALLOWS) != 0 and not _nav.is_cell_blocked(_nav.world_to_cell(ford)),
		"Antler Ford is wadeable")
	_check((_nav.contact_flags(lake) & Terrain.DEEP_WATER) != 0
		and (_nav.contact_flags(shore) & Terrain.SHALLOWS) != 0 and not _nav.is_cell_blocked(_nav.world_to_cell(shore)),
		"Lake Reedwater has a blocked interior and a wadeable shore")
	_check((_nav.terrain_flags(_nav.world_to_cell(ridge)) & Terrain.CLIFF) != 0
		and not _nav.is_cell_blocked(_nav.world_to_cell(ridge_pass)), "the Crown escarpment blocks movement outside its passes")
	_check((_nav.contact_flags(lava) & Terrain.LAVA) != 0
		and _nav.is_cell_blocked(_nav.world_to_cell(lava)), "the Ashmouth lava footprint is blocked for routes and detected on contact")
	_check(not TravelTime.route(_nav, _nav.find_path(ford, deep), ford, deep)["reachable"],
		"the travel helper reports a missing direct path as unreachable")


func _check_colonies() -> void:
	var report := LayoutVerifier.inspect(_layout)
	var queued: Dictionary = {}
	for pair: Dictionary in report["pairs"]:
		var from := _point(_layout.colony(pair["from"])["at"])
		var target := _point(_layout.colony(pair["to"])["at"])
		queued[_nav.request_path(from, target)] = [pair, from, target]
	for id in queued:
		var pair: Dictionary = queued[id][0]
		var from: Vector3 = queued[id][1]
		var target: Vector3 = queued[id][2]
		var result := await _receive(id)
		var path: PackedVector3Array = result["path"]
		var name := "%s to %s" % [pair["from"], pair["to"]]
		_check(_valid_path(from, path) and path[-1].is_equal_approx(target), "%s has a clear, grounded route" % name)
		var seconds := _path_length(from, path) / TravelTime.REFERENCE_WALK_SPEED
		var expected: float = pair["primary"]["times"]["walk"]
		_check(absf(seconds - expected) <= expected * 0.10,
			"%s route estimates %.2f min at %.1f m/s (G1 %.2f min)" % [
				name, seconds / 60.0, TravelTime.REFERENCE_WALK_SPEED, expected / 60.0])


func _valid_path(from: Vector3, path: PackedVector3Array) -> bool:
	if path.is_empty():
		return false
	for point in path:
		if not _nav.can_traverse(from, point) or not is_equal_approx(point.y, _heightfield.height_at(Vector2(point.x, point.z))):
			return false
		from = point
	return true


func _path_length(from: Vector3, path: PackedVector3Array) -> float:
	var length := 0.0
	for point in path:
		var steps := maxi(1, ceili(Vector2(point.x - from.x, point.z - from.z).length() / 2.0))
		var last := from
		for i in range(1, steps + 1):
			var sample := _heightfield.ground(from.lerp(point, float(i) / steps))
			length += sample.distance_to(last)
			last = sample
		from = point
	return length


func _make_obstacle(at: Vector3, radius: float, kind: String = "PALISADE_WALL", yaw: float = 0.0) -> Node3D:
	var node := Node3D.new()
	root.add_child(node)
	node.global_position = at
	node.rotation.y = yaw
	_nav.register_building_obstacle(node, kind, radius)
	return node


func _route_ford(from: Vector3, path: PackedVector3Array) -> Dictionary:
	for point in path:
		var samples := maxi(1, ceili(Vector2(from.x - point.x, from.z - point.z).length() / 4.0))
		for i in range(1, samples + 1):
			var at := from.lerp(point, float(i) / samples)
			if (_nav.contact_flags(at) & Terrain.SHALLOWS) == 0:
				continue
			var crossing := _layout.crossing_at("fallow_river", Vector2(at.x, at.z))
			if not crossing.is_empty():
				return crossing
		from = point
	return {}


func _check_ford_detour() -> void:
	var from := _point(_layout.colony("home")["at"])
	var to := _point(_layout.colony("forest")["at"])
	var normal := await _receive(_nav.request_path(from, to))
	var ford := _route_ford(from, normal["path"])
	_check(not ford.is_empty(), "the home-to-forest route uses an authored ford")
	if ford.is_empty():
		return
	var closure := _make_obstacle(_point(ford["at"]), float(ford["radius_m"]) + 12.0)
	var rerouted := await _receive(_nav.request_path(from, to))
	var alternate := _route_ford(from, rerouted["path"])
	_check(_valid_path(from, rerouted["path"]) and not alternate.is_empty() and alternate.get("id") != ford["id"],
		"closing %s reroutes to %s" % [ford["id"], alternate.get("id", "no ford")])
	_nav.unregister_building_obstacle(closure)
	closure.free()
	_check(await _wait_for_idle(), "the ford can reopen after the obstruction is removed")


func _check_obstacles() -> void:
	# The start and goal sit on opposite sides of a 256 m cluster boundary.
	var start := _point(Vector2(46, -90))
	var end := _point(Vector2(93, -90))
	var center := _point(Vector2(72, -90))
	_check(_nav.can_traverse(start, end), "the cluster border is open before construction")
	var id := _nav.request_path(start, end)
	_nav.poll()
	var wall := _make_obstacle(center, 12.0)
	var overlap := _make_obstacle(center, 12.0)
	_check(_nav.is_cell_blocked(_nav.world_to_cell(center)) and not _nav.can_traverse(start, end),
		"new obstacles block the cell immediately while a route is in flight")
	var reply := await _receive(id)
	var detour: PackedVector3Array = reply["path"]
	_check(detour.size() > 1 and _valid_path(start, detour), "the in-flight route is retried with the new obstacle")
	var metrics := _nav.metrics()
	_check(int(metrics.get("rebuilt_clusters", 0)) in [2, 3, 4], "only affected clusters and their shared borders are rebuilt")
	print("NAV REBUILD ", JSON.stringify(metrics))
	_nav.unregister_building_obstacle(wall)
	wall.free()
	_check(_nav.is_cell_blocked(_nav.world_to_cell(center)), "overlapping obstacles retain occupancy until the final owner is removed")
	var blocked_goal := await _receive(_nav.request_path(start, center))
	var approach: PackedVector3Array = blocked_goal["path"]
	_check(_valid_path(start, approach) and not _nav.is_cell_blocked(_nav.world_to_cell(approach[-1])),
		"a building target ends at a clear approach")
	overlap.free()
	_nav.prune_freed_obstacles()
	var reopened := await _receive(_nav.request_path(start, end))
	_check((reopened["path"] as PackedVector3Array).size() == 1 and _nav.can_traverse(start, end),
		"pruning the freed obstacle reopens the direct path")


func _check_gate() -> void:
	var center := _point(Vector2(110, -90))
	var gate := _make_obstacle(center, 3.0, Gate.TYPE, 0.68)
	var forward := gate.global_transform.basis.z
	var across := gate.global_transform.basis.x
	var start := center - forward * 8.0
	var end := center + forward * 8.0
	var shifted := across * Gate.PIER_OFFSET
	var through := await _receive(_nav.request_path(start, end))
	_check((through["path"] as PackedVector3Array).size() == 1, "the rotated gate retains its direct opening")
	var skirt := await _receive(_nav.request_path(start + shifted, end + shifted))
	var path: PackedVector3Array = skirt["path"]
	_check(path.size() > 1 and _valid_path(start + shifted, path), "a route aimed at the rotated gate pier detours around it")
	_nav.unregister_building_obstacle(gate)
	gate.free()


func _check_separate_region() -> void:
	var origin := _nav.world_to_cell(_point(Vector2(110, -90)))
	var post: Array[Node3D] = []
	for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		post.append(_make_obstacle(_nav.cell_to_world(origin + offset), 0.0))
	var reply := await _receive(_nav.request_path(_nav.cell_to_world(origin), _point(Vector2(160, -90))))
	_check((reply["path"] as PackedVector3Array).is_empty() and reply["separated"],
		"region labels reject an isolated cell without a portal search")
	for node in post:
		_nav.unregister_building_obstacle(node)
		node.free()
	var id := _nav.request_path(_point(Vector2(100, -90)), _point(Vector2(160, -90)))
	_nav.cancel_path(id)
	_check(await _wait_for_idle() and _nav.take_path(id) == null, "cancelled work does not publish a route")


func _check_full_world_index() -> void:
	var index := SpatialIndex.new()
	var near := Scout.new()
	var far := Scout.new()
	far.is_leader = false
	root.add_child(near)
	root.add_child(far)
	near.position = Vector3(-2988, 60, -2988)
	far.position = Vector3(2988, 400, 2988)
	index.register_unit(near)
	index.register_unit(far)
	_check(index.query_units_in_radius(Vector3.ZERO, 4500.0) == [near, far],
		"the sparse index finds both edges of Crown Ridges in a world-wide radius")
	var fog := MapExploration.new()
	fog.reset(Vector2(6000, 6000), {"enabled": true})
	fog.update_sight([near], [far])
	_check(fog.is_visible(near.position) and fog.is_visible(far.position) and not fog.is_visible(Vector3.ZERO),
		"remote scout and Watchtower reveal their own sectors on the 6 km map")
	var snap := fog.serialize()
	var flags := MapExploration.unpack_flags(snap["explored"], snap["sector_count"])
	var restored := MapExploration.new()
	restored.reset(Vector2(6000, 6000), {"enabled": true, "explored_flags": flags})
	var mask := restored.shroud_texture()
	_check(flags.size() == 90000 and mask.get_size() == Vector2(300, 300)
		and restored.is_explored(near.position) and restored.is_explored(far.position) and not restored.is_visible(near.position),
		"90,000 exploration flags round-trip into a 300 by 300 mask")
	var old := near.position
	near.position = Vector3(22, 123, 74)
	index.update_unit(near)
	fog.update_sight([near], [far])
	_check(index.query_units_in_radius(old, 8.0).is_empty() and index.query_units_in_radius(near.position, 8.0) == [near]
		and fog.is_explored(old) and not fog.is_visible(old) and fog.is_visible(near.position),
		"moving a scout clears old sight, preserves exploration, and updates the spatial cell")
	near.free()
	far.free()
