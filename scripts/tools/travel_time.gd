extends RefCounted
## Headless travel-time calculator for verifiers, layout sketches and the O0 navigation spike.
##   const TravelTime = preload("res://scripts/tools/travel_time.gd")
##
## Times are navigation path length divided by speed. They cover the chieftain at a walk, at
## a Shift sprint (GameData.LEADER_SPRINT_MULT), and riding each mount species
## (FarmingRules.MOUNTS speed_mult). The calculator does not model acceleration, dashing,
## collisions with scenery or units, or slope. The live valley is flat and sprinting has no
## stamina cost yet, so later phases must extend it when terrain and stamina arrive.
##
## Without a campaign, navigation_for_layout() builds the terrain-only grid (river, fords and
## beacons, no buildings). During a campaign, pass GameState.valley_nav to include buildings.

const Layout = preload("res://scripts/core/world_layout.gd")
const ValleyNavigation = preload("res://scripts/core/valley_navigation.gd")
const FarmingRules = preload("res://scripts/core/farming_rules.gd")

## The design reference walk (6 m/s). A live leader's speed varies with lineage, perks and armour;
## use live_walk_speed() during a campaign.
const REFERENCE_WALK_SPEED := 6.0


static func navigation_for_layout(layout_id: String) -> RefCounted:
	var nav = ValleyNavigation.new()
	nav.configure_from_layout(Layout.new(layout_id))
	return nav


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


## The navigation route between two points. reachable is false when a leg crosses a blocked
## cell, which happens when the grid has no path and falls back to a straight line.
## goal_blocked is true when the destination itself lies in a solid cell (deep water, a beacon
## or a building). The route then ends at the nearest open cell, and the final short leg onto
## the blocked point counts towards length but not against reachable.
static func route(nav: RefCounted, from: Vector3, to: Vector3) -> Dictionary:
	var path: PackedVector3Array = nav.find_path(from, to)
	var goal_blocked: bool = nav.is_cell_blocked(nav.world_to_cell(to))
	var prev := Vector3(from.x, 0.0, from.z)
	var length := 0.0
	var reachable := true
	for i in range(path.size()):
		var waypoint := path[i]
		length += Vector2(waypoint.x - prev.x, waypoint.z - prev.z).length()
		var onto_blocked_goal := goal_blocked and i == path.size() - 1
		if not onto_blocked_goal and not nav.has_line_of_sight(nav.world_to_cell(prev), nav.world_to_cell(waypoint)):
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
static func estimate(nav: RefCounted, from: Vector3, to: Vector3, walk_speed: float = REFERENCE_WALK_SPEED,
		day_length_seconds: float = 0.0) -> Dictionary:
	var result := route(nav, from, to)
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
