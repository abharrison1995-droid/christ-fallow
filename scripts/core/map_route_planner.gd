extends RefCounted
## Plans World Map and auto-travel routes from navigation data without revealing unseen passes or fords.

const Farming = preload("res://scripts/core/farming_rules.gd")

const SAMPLE_STEP_M := 10.0
const REFERENCE_WALK_SPEED := 6.0
const MIN_ENDPOINT_DIST_SQ := 0.01

static var _cached_key: Array = []
static var _cached_path: PackedVector3Array = PackedVector3Array()


static func plan_route(state: Node, from_world: Vector3, to_world: Vector3) -> Dictionary:
	var nav: Variant = state.get("valley_nav") if state != null else null
	if nav != null and nav.has_method("agent"):
		nav = nav.agent(_rides_large_mount(state))
	var exploration: Variant = state.get("map_exploration") if state != null else null
	var fog_enabled: bool = exploration != null and exploration.get("enabled") == true

	var grounded_from: Vector3 = _ground(nav, from_world)
	var grounded_to: Vector3 = _ground(nav, to_world)
	var raw_waypoints := PackedVector3Array([grounded_to])
	if not _chieftain_flies(state):
		raw_waypoints = _compute_waypoints(nav, grounded_from, grounded_to)
	var world_path: PackedVector3Array = _build_world_path(grounded_from, raw_waypoints, grounded_to)

	var seg_result: Dictionary = _build_segments(world_path, exploration if fog_enabled else null)
	var segments: Array = seg_result["segments"]
	var has_unknown: bool = bool(seg_result["has_unknown"])
	var distance_m: float = _segments_distance(segments)

	var speed_info: Dictionary = _chieftain_speed_info(state)
	var travel_mode: String = str(speed_info["mode"])
	var speed: float = maxf(float(speed_info["speed"]), 0.1)
	var eta_seconds: float = distance_m / speed

	return {
		"segments": segments,
		"world_path": world_path,
		"distance_m": distance_m,
		"eta_seconds": eta_seconds,
		"travel_mode": travel_mode,
		"has_unknown": has_unknown,
	}


static func _ground(nav: Variant, point: Vector3) -> Vector3:
	if nav != null and nav.has_method("ground"):
		return nav.ground(point) as Vector3
	return point


static func _compute_waypoints(nav: Variant, from_world: Vector3, to_world: Vector3) -> PackedVector3Array:
	if Vector2(to_world.x - from_world.x, to_world.z - from_world.z).length_squared() <= MIN_ENDPOINT_DIST_SQ:
		return PackedVector3Array()
	if nav == null:
		return PackedVector3Array([to_world])
	var direct: PackedVector3Array = nav.find_path(from_world, to_world)
	if not direct.is_empty():
		return direct
	if nav.has_method("poll"):
		nav.poll()
	var task_val: Variant = nav.get("_task")
	var graph: Variant = nav.get("_graph")
	var rev: int = int(nav.get("revision")) if nav.get("revision") != null else 0
	if graph != null and nav.has_method("world_to_cell"):
		var key: Array = [nav.get_instance_id(), rev, nav.world_to_cell(from_world), nav.world_to_cell(to_world)]
		if task_val != null and int(task_val) < 0:
			var start: Vector3 = nav.route_start(from_world) if nav.has_method("route_start") else from_world
			var from_xz := Vector2(start.x, start.z)
			var to_xz := Vector2(to_world.x, to_world.z)
			var routed: PackedVector3Array = graph.route(from_xz, to_xz)
			if not routed.is_empty() and not start.is_equal_approx(from_world):
				routed = PackedVector3Array([start]) + routed
			if not routed.is_empty() and nav.has_method("_with_gate_clearance"):
				routed = nav._with_gate_clearance(from_world, routed)
			if not routed.is_empty():
				_cached_key = key
				_cached_path = routed
				return routed
		elif _cached_key == key and not _cached_path.is_empty():
			return _cached_path.duplicate()
	return PackedVector3Array([to_world])


static func _build_world_path(from_world: Vector3, waypoints: PackedVector3Array, to_world: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.append(from_world)
	for wp in waypoints:
		var prev: Vector3 = out[out.size() - 1]
		if Vector2(wp.x - prev.x, wp.z - prev.z).length_squared() > MIN_ENDPOINT_DIST_SQ:
			out.append(wp)
	var last: Vector3 = out[out.size() - 1]
	if Vector2(to_world.x - last.x, to_world.z - last.z).length_squared() > MIN_ENDPOINT_DIST_SQ and out.size() == 1:
		out.append(to_world)
	return out


static func _build_segments(world_path: PackedVector3Array, exploration: Variant) -> Dictionary:
	if world_path.size() < 2:
		return {"segments": [], "has_unknown": false}
	if exploration == null:
		var pts := PackedVector2Array()
		for p in world_path:
			pts.append(Vector2(p.x, p.z))
		return {"segments": [{"points": pts, "unknown": false}], "has_unknown": false}

	var samples: Array[Dictionary] = []
	samples.append({
		"pt": Vector2(world_path[0].x, world_path[0].z),
		"known": bool(exploration.is_explored(world_path[0])),
		"vertex": true,
	})
	for i in range(world_path.size() - 1):
		var a: Vector3 = world_path[i]
		var b: Vector3 = world_path[i + 1]
		var dist_xz: float = Vector2(b.x - a.x, b.z - a.z).length()
		var steps: int = int(ceilf(dist_xz / SAMPLE_STEP_M))
		for s in range(1, steps):
			var t: float = float(s) / float(steps)
			var p: Vector3 = a.lerp(b, t)
			samples.append({
				"pt": Vector2(p.x, p.z),
				"known": bool(exploration.is_explored(p)),
				"vertex": false,
			})
		samples.append({
			"pt": Vector2(b.x, b.z),
			"known": bool(exploration.is_explored(b)),
			"vertex": true,
		})

	var segments: Array = []
	var has_unknown: bool = false
	var n: int = samples.size()
	var idx: int = 0
	while idx < n - 1:
		if bool(samples[idx]["known"]) and bool(samples[idx + 1]["known"]):
			var pts := PackedVector2Array()
			pts.append(samples[idx]["pt"] as Vector2)
			var j: int = idx + 1
			while j < n and bool(samples[j]["known"]):
				var is_last_known: bool = (j == n - 1) or (not bool(samples[j + 1]["known"]))
				if bool(samples[j]["vertex"]) or is_last_known:
					var pt: Vector2 = samples[j]["pt"] as Vector2
					if pts[pts.size() - 1].distance_squared_to(pt) > 0.0001:
						pts.append(pt)
				j += 1
			if pts.size() >= 2:
				segments.append({"points": pts, "unknown": false})
			idx = j - 1
		else:
			var start_pt: Vector2 = samples[idx]["pt"] as Vector2
			var j: int = idx + 1
			while j < n - 1 and not bool(samples[j]["known"]):
				j += 1
			var end_pt: Vector2 = samples[j]["pt"] as Vector2
			if start_pt.distance_squared_to(end_pt) > 0.0001:
				segments.append({"points": PackedVector2Array([start_pt, end_pt]), "unknown": true})
				has_unknown = true
			idx = j
	return {"segments": segments, "has_unknown": has_unknown}


static func _segments_distance(segments: Array) -> float:
	var total: float = 0.0
	for seg in segments:
		var sd: Dictionary = seg
		var pts: PackedVector2Array = sd["points"]
		for i in range(pts.size() - 1):
			total += pts[i].distance_to(pts[i + 1])
	return total


static func _rides_large_mount(state: Node) -> bool:
	var leader: Variant = state.get_faction_leader(0) if state.has_method("get_faction_leader") else null
	return is_instance_valid(leader) and leader.get("is_on_large_mount") == true


static func _chieftain_flies(state: Node) -> bool:
	var leader: Variant = state.get_faction_leader(0) if state != null and state.has_method("get_faction_leader") else null
	return is_instance_valid(leader) and leader.get("airborne") == true


static func _chieftain_speed_info(state: Node) -> Dictionary:
	var speed: float = REFERENCE_WALK_SPEED
	var mode: String = "foot"
	if state == null:
		return {"speed": speed, "mode": mode}
	if _chieftain_flies(state):
		return {"speed": Farming.FLIGHT_SPEED, "mode": "flying"}
	if state.has_method("get_faction_leader"):
		var leader: Node = state.get_faction_leader(0)
		if is_instance_valid(leader) and leader.get("move_speed") != null:
			speed = maxf(0.1, float(leader.get("move_speed")))
	var pc: Variant = state.get("player_controller")
	if pc != null and is_instance_valid(pc) and pc.has_method("is_mounted") and pc.is_mounted():
		mode = "mounted"
		var mount_animal: Variant = pc.get("_mounted_animal")
		if mount_animal != null and is_instance_valid(mount_animal):
			var profile: Variant = mount_animal.get("mount_profile")
			if profile is Dictionary and (profile as Dictionary).has("speed_mult"):
				speed *= float((profile as Dictionary)["speed_mult"])
	return {"speed": speed, "mode": mode}
