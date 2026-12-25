extends RefCounted
## Per-mover asynchronous route cache for chieftains, tribesmen and penned wildlife.

const Navigation = preload("res://scripts/core/overhaul_navigation.gd")
const LOCAL_DIRECT_M := 64.0
# A rally across an open ford can exceed the usual local range. Bound the
# synchronous line test and still send obstructed or distant legs to the worker.
const RALLY_DIRECT_M := 128.0
const REPATH_SECONDS := 0.55
const REACH_M := 0.18

## Mounts that turn slowly accept a waypoint from further away.
var reach := REACH_M

var _nav: Navigation
var _request := 0
var _target := Vector3.INF
var _progress := Vector3.INF
var _path := PackedVector3Array()
var _index := 0
var _revision := -1
var _retry_remaining := 0.0


func advance(delta: float) -> void:
	_retry_remaining = maxf(0.0, _retry_remaining - delta)


func cancel() -> void:
	if _request != 0 and _nav != null:
		_nav.cancel_path(_request)
	_request = 0
	_path.clear()
	_index = 0
	_revision = -1
	_nav = null


func waypoint(nav: Navigation, from: Vector3, to: Vector3, rally: bool = false) -> Vector3:
	if nav != _nav:
		cancel()
	if not nav.is_ready():
		return from
	var flat_from := Vector3(from.x, 0.0, from.z)
	var flat_goal := Vector3(to.x, 0.0, to.z)
	var reached_end := not _path.is_empty() and _index == _path.size() - 1 and _near(from, _path[-1])
	var stalled := _request == 0 and _retry_remaining <= 0.0 and not reached_end \
		and (flat_from.distance_squared_to(_progress) < 0.25 or _path.is_empty())
	if _revision != nav.revision or _target.distance_squared_to(flat_goal) > 16.0 or stalled:
		cancel()
		_nav = nav
		_target = flat_goal
		_revision = nav.revision
		_progress = flat_from
		_retry_remaining = REPATH_SECONDS
		var direct_limit := RALLY_DIRECT_M if rally else LOCAL_DIRECT_M
		if flat_from.distance_squared_to(flat_goal) <= direct_limit * direct_limit:
			_path = nav.find_path(from, to)
		if _path.is_empty():
			_request = nav.request_path(from, to)
	elif _retry_remaining <= 0.0:
		_progress = flat_from
		_retry_remaining = REPATH_SECONDS
	if _request != 0:
		var reply: Variant = nav.take_path(_request)
		if reply == null:
			return from
		_request = 0
		_path = reply["path"]
		_index = 0
		if not _path.is_empty() and not nav.can_start_leg(from, _path[0]):
			# The mover may have been pushed away from its request origin.
			_path.clear()
			_retry_remaining = 0.0
	if _path.is_empty():
		return from
	while _index < _path.size() - 1 and _near(from, _path[_index]) and nav.can_traverse(from, _path[_index + 1]):
		_index += 1
	if _index == _path.size() - 1 and _near(from, _path[_index]) and nav.can_traverse(from, to):
		# The destination can move within the four-metre reuse threshold.
		# Once the last leg is clear, retire its old endpoint. Otherwise one
		# step towards the live goal can take us outside the arrival radius
		# and send us straight back to the old point on the next tick.
		_path[_index] = nav.ground(to)
		return _path[_index]
	return _path[_index]


func _near(a: Vector3, b: Vector3) -> bool:
	return Vector2(a.x - b.x, a.z - b.z).length_squared() <= reach * reach
