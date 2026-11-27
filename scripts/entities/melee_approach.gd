extends RefCounted
## Steer around nearby allies before contact. Each live approach shares its destination.

const MIN_RANGE := 1.55
const MAX_RANGE := 8.0
const LOOK_AHEAD := 2.4
const ALLY_CLEARANCE := 0.75
const ALLY_CLEARANCE_SQUARED := ALLY_CLEARANCE * ALLY_CLEARANCE
const LANE_SPACING := 1.2

var _last_frame := -1
var _target_id := 0
var _target_at := Vector3.INF
var _goal := Vector3.INF
var _retry_at := -1
var _revision := -1


func steer(unit: CharacterBody3D, target: Node3D, speed: float) -> bool:
	var nav := GameState.get_overhaul_navigation()
	if nav == null or not nav.is_ready():
		return false
	var frame := Engine.get_physics_frames()
	var at := unit.global_position
	var target_position := target.global_position
	var target_id := target.get_instance_id()
	if _last_frame != frame - 1 or _target_id != target_id or _revision != nav.revision \
			or _target_at.distance_squared_to(target_position) > LANE_SPACING * LANE_SPACING:
		_target_id = target_id
		_target_at = target_position
		_goal = Vector3.INF
		_retry_at = frame
		_revision = nav.revision
	_last_frame = frame
	if frame >= _retry_at:
		_goal = _choose_lane(unit, at, target_position, nav)
		# Stagger local searches across the rank.
		_retry_at = frame + (17 if _goal != Vector3.INF else 10) + int(unit.unit_id) % 6
	if _goal == Vector3.INF:
		return false
	var offset := _goal - at
	offset.y = 0.0
	if offset.length_squared() < 0.01:
		_goal = Vector3.INF
		return false
	var direction := offset.normalized()
	var modified_speed: float = speed * unit.hit_movement_multiplier()
	unit.velocity.x = direction.x * modified_speed
	unit.velocity.z = direction.z * modified_speed
	return true


func _choose_lane(unit: CharacterBody3D, at: Vector3, target_position: Vector3, nav: RefCounted) -> Vector3:
	var to_enemy := target_position - at
	to_enemy.y = 0.0
	var distance := to_enemy.length()
	if distance < MIN_RANGE:
		return Vector3.INF
	var forward := to_enemy / distance
	var side := Vector3(-forward.z, 0.0, forward.x)
	var horizon := minf(distance - 0.50, LOOK_AHEAD)
	var faction: int = unit.faction_id
	var allies: Array[Vector2] = []
	var reserved: Array[Vector2] = []
	var blocker := INF
	for other in GameState.spatial_index.query_units_in_radius(at, 3.0):
		if other == unit or other.faction_id != faction or (other.collision_layer & unit.collision_mask) == 0:
			continue
		var diff: Vector3 = other.global_position - at
		if absf(diff.y) > 0.65:
			continue
		var local := Vector2(diff.dot(side), diff.dot(forward))
		if local.y > 0.20 and local.y < horizon and absf(local.x) < ALLY_CLEARANCE:
			blocker = minf(blocker, local.y)
		allies.append(local)
		var plan: RefCounted = other._melee_approach
		if plan != null and plan._goal != Vector3.INF and plan._last_frame >= _last_frame - 1:
			var destination: Vector3 = plan._goal - at
			reserved.append(Vector2(destination.dot(side), destination.dot(forward)))
	if blocker == INF:
		return Vector3.INF
	# Aim beside the first ally and prefer the lane with fewer occupied spaces.
	var lead := clampf(blocker - 0.15, 0.25, 1.35)
	var best_goal := Vector3.INF
	var best_score := INF
	var preferred := 1.0 if int(unit.unit_id) % 2 == 0 else -1.0
	for side_sign in [preferred, -preferred]:
		var local := Vector2(side_sign * LANE_SPACING, lead)
		var score := 0.0
		for ally in allies:
			var nearest := Geometry2D.get_closest_point_to_segment(ally, Vector2.ZERO, local)
			var gap_squared := ally.distance_squared_to(nearest)
			if gap_squared < ALLY_CLEARANCE_SQUARED:
				score += ALLY_CLEARANCE_SQUARED - gap_squared
		for slot in reserved:
			if local.distance_squared_to(slot) < ALLY_CLEARANCE_SQUARED:
				score += 1.0
		var goal := at + forward * local.y + side * local.x
		if score < best_score and nav.can_traverse(at, goal):
			best_score = score
			best_goal = goal
	return best_goal
