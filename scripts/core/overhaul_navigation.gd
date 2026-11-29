extends "res://scripts/core/valley_navigation.gd"
## Main-thread navigation facade. Grid occupancy changes immediately. A single worker owns the
## portal graph, incrementally rebuilds affected clusters, and answers a bounded batch of routes.

const OverhaulLayout = preload("res://scripts/core/overhaul_world_layout.gd")
const Heightfield = preload("res://scripts/core/overhaul_heightfield.gd")
const Terrain = preload("res://scripts/core/overhaul_walkability.gd")
const PortalGraph = preload("res://scripts/core/overhaul_portal_graph.gd")
const BATCH_SIZE := 4

class Work:
	var graph: PortalGraph
	var terrain: Terrain
	var requests: Dictionary = {}
	var changes: Dictionary = {}
	var replies: Dictionary = {}
	var revision: int
	var metrics: Dictionary = {}

	func run() -> void:
		if graph == null:
			var started := Time.get_ticks_usec()
			terrain.bake()
			metrics["grid_ms"] = (Time.get_ticks_usec() - started) / 1000.0
			started = Time.get_ticks_usec()
			graph = PortalGraph.new(terrain)
			metrics["graph_ms"] = (Time.get_ticks_usec() - started) / 1000.0
		if not changes.is_empty():
			var started := Time.get_ticks_usec()
			graph.apply_obstacles(changes)
			metrics["rebuild_ms"] = (Time.get_ticks_usec() - started) / 1000.0
		for id in requests:
			var started := Time.get_ticks_usec()
			var points: Array = requests[id]
			var path: PackedVector3Array = graph.route(points[0], points[1])
			replies[id] = {"path": path, "worker_ms": (Time.get_ticks_usec() - started) / 1000.0,
				"separated": graph.last_query_separated, "revision": revision}
		metrics.merge(graph.metrics())

var _terrain: Terrain
var _graph: PortalGraph
var _work: Work
var _task := -1
var _next_id := 1
var _changes: Dictionary = {}
var _requests: Dictionary = {}
var _queued: Array[int] = []
var _completed: Dictionary = {}
var _metrics: Dictionary = {}
## Test-only. When true, poll() answers every queued route before it returns, so route timing
## follows the frame count instead of the worker thread's wall-clock speed. Time-scaled
## verifiers set it because each frame then spans many physics steps.
var finish_routes_in_poll := false


func configure_overhaul(layout: OverhaulLayout, heightfield: Heightfield) -> void:
	clear()
	var work := Work.new()
	work.terrain = Terrain.new(layout, heightfield)
	_launch(work)


func clear() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_graph = null
	_terrain = null
	_work = null
	_changes.clear()
	_requests.clear()
	_queued.clear()
	_completed.clear()
	_metrics.clear()
	super.clear()


func is_ready() -> bool:
	return _terrain != null


func finish_initial_build() -> void:
	if not is_ready() and _task >= 0:
		_collect()


func clear_campaign_obstacles() -> void:
	_clear_buildings()
	_requests.clear()
	_queued.clear()
	_completed.clear()
	revision += 1


func idle() -> bool:
	return _task < 0 and _queued.is_empty() and _changes.is_empty()


func metrics() -> Dictionary:
	return _metrics.duplicate()


func ground(point: Vector3) -> Vector3:
	return _terrain.heightfield.ground(point) if is_ready() else point


func ground_ray(origin: Vector3, direction: Vector3, distance: float) -> Variant:
	return _terrain.heightfield.ray_hit(origin, direction, distance) if is_ready() else null


func cell_to_world(cell: Vector2i) -> Vector3:
	var point := Terrain.cell_center(cell)
	var flat := Vector3(point.x, 0.0, point.y)
	return _terrain.heightfield.ground(flat) if is_ready() else flat


func world_to_cell(point: Vector3) -> Vector2i:
	return Terrain.cell_for(_xz(point))


func terrain_flags(cell: Vector2i) -> int:
	return _terrain.flags(cell) if is_ready() else Terrain.OUTSIDE


func contact_flags(point: Vector3) -> int:
	return _terrain.contact_flags(_xz(point)) if is_ready() else Terrain.OUTSIDE


func is_cell_blocked(cell: Vector2i) -> bool:
	return not is_ready() or not _terrain.is_open(cell, _block_count)


func _obstacle_cell_changed(cell: Vector2i, occupied: bool) -> void:
	_changes[cell] = occupied


func has_line_of_sight(a: Vector2i, b: Vector2i) -> bool:
	return is_ready() and _terrain.line_open(Terrain.cell_center(a), Terrain.cell_center(b), _block_count)


func can_traverse(from: Vector3, to: Vector3) -> bool:
	return is_ready() and _terrain.line_open(_xz(from), _xz(to), _block_count) and has_gate_clearance(from, to)


## Immediate direct leg for callers already checking line of sight. Detours use request_path().
func find_path(from_world: Vector3, to_world: Vector3) -> PackedVector3Array:
	return PackedVector3Array([_terrain.heightfield.ground(to_world)]) if can_traverse(from_world, to_world) else PackedVector3Array()


func request_path(from: Vector3, to: Vector3) -> int:
	var id := _next_id
	_next_id += 1
	_requests[id] = [_xz(from), _xz(to)]
	_queued.append(id)
	return id


func cancel_path(id: int) -> void:
	_requests.erase(id)
	_completed.erase(id)


## null while the named request is queued. A completed empty path means unreachable.
func take_path(id: int) -> Variant:
	if not _completed.has(id):
		return null
	var result: Dictionary = _completed[id]
	_completed.erase(id)
	if result["revision"] != revision:
		_queued.append(id)
		return null
	_requests.erase(id)
	return result


## Call from the owning scene's main-thread process loop.
func poll() -> void:
	if _task >= 0:
		if not finish_routes_in_poll and not WorkerThreadPool.is_task_completed(_task):
			return
		_collect()
	while is_ready() and not (_queued.is_empty() and _changes.is_empty()):
		var work := Work.new()
		work.graph = _graph
		work.changes = _changes
		_changes = {}
		while not _queued.is_empty() and work.requests.size() < BATCH_SIZE:
			var id: int = _queued.pop_front()
			if _requests.has(id):
				work.requests[id] = _requests[id]
		if work.requests.is_empty() and work.changes.is_empty():
			return
		_launch(work)
		if not finish_routes_in_poll:
			return
		_collect()


func _launch(work: Work) -> void:
	work.revision = revision
	_work = work
	_task = WorkerThreadPool.add_task(work.run, false, "Crown Ridges navigation")


func _collect() -> void:
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_graph = _work.graph
	_terrain = _graph.terrain
	_metrics.merge(_work.metrics, true)
	for id in _work.replies:
		if not _requests.has(id):
			continue
		if _work.revision != revision:
			_queued.append(id)
			continue
		var result: Dictionary = _work.replies[id]
		var start: Vector2 = _requests[id][0]
		result["path"] = _with_gate_clearance(Vector3(start.x, 0.0, start.y), result["path"])
		_completed[id] = result
	_work = null


func _with_gate_clearance(from: Vector3, path: PackedVector3Array) -> PackedVector3Array:
	if _gates.is_empty():
		return path
	var previous := from
	var result := PackedVector3Array()
	for point in path:
		if not has_gate_clearance(previous, point):
			var detour := _gate_detour(previous, point)
			if detour.is_empty():
				return PackedVector3Array()
			for corner in detour:
				var grounded := _terrain.heightfield.ground(corner)
				if not can_traverse(previous, grounded):
					return PackedVector3Array()
				result.append(grounded)
				previous = grounded
		if not can_traverse(previous, point):
			return PackedVector3Array()
		result.append(point)
		previous = point
	return result


static func _xz(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)
