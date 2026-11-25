extends RefCounted
## Computes the distance and travel times for a returned portal route.
## The estimate uses horizontal metres and the chieftain's movement modifiers.

const FarmingRules = preload("res://scripts/core/farming_rules.gd")

## The design reference walk (6 m/s). A live leader's speed varies with lineage, perks and armour;
## use live_walk_speed() during a campaign.
const REFERENCE_WALK_SPEED := 6.0


## The caller can use this with a running campaign or with an isolated navigation fixture.
static func path_reply(tree: SceneTree, nav: RefCounted, from: Vector3, to: Vector3) -> Dictionary:
	var id: int = nav.request_path(from, to)
	var deadline := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < deadline:
		nav.poll()
		var result: Variant = nav.take_path(id)
		if result != null:
			return result
		await tree.process_frame
	nav.cancel_path(id)
	return {"path": PackedVector3Array(), "worker_ms": 0.0}


## The player leader's current walk speed, or the reference walk when there is no leader.
static func live_walk_speed(state: Node) -> float:
	var leader: Node = state.get_faction_leader(0) if state != null else null
	if leader == null or not is_instance_valid(leader):
		return REFERENCE_WALK_SPEED
	return float(leader.move_speed)


## Speeds in m/s keyed by travel mode: walk, sprint, mount_deer, mount_boar, mount_mammoth.
static func speeds(walk_speed: float) -> Dictionary:
	var out := {"walk": walk_speed, "sprint": walk_speed * GameData.LEADER_SPRINT_MULT}
	for species in FarmingRules.MOUNTS:
		out["mount_" + str(species).to_lower()] = walk_speed * float(FarmingRules.MOUNTS[species]["speed_mult"])
	return out


## Interpret the path returned by the portal worker.
static func route(nav: RefCounted, path: PackedVector3Array, from: Vector3, to: Vector3) -> Dictionary:
	var goal_blocked: bool = nav.is_cell_blocked(nav.world_to_cell(to))
	var prev := Vector3(from.x, 0.0, from.z)
	var length := 0.0
	var reachable := not path.is_empty()
	for i in range(path.size()):
		var waypoint := path[i]
		length += Vector2(waypoint.x - prev.x, waypoint.z - prev.z).length()
		if not nav.can_traverse(prev, waypoint):
			reachable = false
		prev = waypoint
	var straight := Vector2(to.x - from.x, to.z - from.z).length()
	return {
		"path": path,
		"length": length,
		"straight": straight,
		"detour": length / straight if straight > 0.001 else 1.0,
		"reachable": reachable,
		"goal_blocked": goal_blocked,
	}


## Route plus travel seconds for every mode. With day_length_seconds above zero, game_hours
## converts each time to hours on the in-game clock.
static func estimate(nav: RefCounted, path: PackedVector3Array, from: Vector3, to: Vector3, walk_speed: float = REFERENCE_WALK_SPEED,
		day_length_seconds: float = 0.0) -> Dictionary:
	var result := route(nav, path, from, to)
	var mode_speeds := speeds(walk_speed)
	var seconds := {}
	var hours := {}
	for mode in mode_speeds:
		var t: float = float(result["length"]) / maxf(float(mode_speeds[mode]), 0.01)
		seconds[mode] = t
		if day_length_seconds > 0.0:
			hours[mode] = t * 24.0 / day_length_seconds
	result["speeds"] = mode_speeds
	result["seconds"] = seconds
	if day_length_seconds > 0.0:
		result["game_hours"] = hours
	return result


## One log line, for example "212.4 m (x1.08) walk 35.4 s, sprint 25.6 s, mount_deer 22.4 s".
static func describe(estimate_result: Dictionary) -> String:
	var parts: Array[String] = []
	var seconds: Dictionary = estimate_result.get("seconds", {})
	for mode in seconds:
		parts.append("%s %.1f s" % [mode, float(seconds[mode])])
	var reach := "" if bool(estimate_result.get("reachable", false)) else " UNREACHABLE"
	if bool(estimate_result.get("goal_blocked", false)):
		reach += " (goal in a blocked cell)"
	return "%.1f m (x%.2f)%s %s" % [float(estimate_result["length"]), float(estimate_result["detour"]), reach, ", ".join(parts)]
