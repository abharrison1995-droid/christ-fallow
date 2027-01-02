extends "res://scripts/core/valley_navigation.gd"
## Main-thread navigation facade. Grid occupancy changes immediately. A single worker owns the
## portal graph, incrementally rebuilds affected clusters, and answers a bounded batch of routes.

const OverhaulLayout = preload("res://scripts/core/overhaul_world_layout.gd")
const Heightfield = preload("res://scripts/core/overhaul_heightfield.gd")
const Terrain = preload("res://scripts/core/overhaul_walkability.gd")
const PortalGraph = preload("res://scripts/core/overhaul_portal_graph.gd")
const BATCH_SIZE := 4
## Extra clearance for large mounts around registered footprints.
const LARGE_CLEARANCE := 1.0
## A large mount can leave or enter a tight spot on the foot layer within this distance.
const LARGE_SQUEEZE := 8.0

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

## Large-mount layer, built off the scene thread when it is first requested and then kept.
var _large: RefCounted
var _rings := {}
var _footprints: Dictionary = {} # instance ID -> [building type, radius]
# Set only on the large layer. It shares the foot layer's live obstacles.
var _is_large := false
var _foot_terrain: Terrain
var _foot_blocks: Dictionary = {}
var _foot_gates: Dictionary = {}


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
	if _large != null:
		_large.clear()
	_large = null
	_rings.clear()
	_footprints.clear()
	_foot_terrain = null
	super.clear()


## The navigator for a mount class. A large mount uses the foot layer until its own layer is ready.
func agent(large: bool) -> RefCounted:
	if not large or _is_large or not is_ready():
		return self
	if _large == null:
		_large = get_script().new()
		_large._build_large_layer(_terrain, _block_count, _gates)
		for id: int in _footprints:
			if is_instance_id_valid(id):
				_large.register_building_obstacle(instance_from_id(id), _footprints[id][0], _footprints[id][1])
	return _large if _large.is_ready() else self


func is_large_layer() -> bool:
	return _is_large


func _build_large_layer(foot: Terrain, blocks: Dictionary, gates: Dictionary) -> void:
	_is_large = true
	_foot_terrain = foot
	_foot_blocks = blocks
	_foot_gates = gates
	var work := Work.new()
	work.terrain = foot.large_layer()
	_launch(work)


func register_building_obstacle(building: Node3D, building_type: String, footprint_radius: float) -> void:
	if _is_large:
		super(building, building_type, footprint_radius + LARGE_CLEARANCE)
		return
	super(building, building_type, footprint_radius)
	if not is_ready() or not is_instance_valid(building) or (building_type in GameData.WALKABLE_BUILDINGS and not PenReview.applies(building)):
		return
	if building_type == "GRAND_ARENA":
		_rings[building.get_instance_id()] = building
	_footprints[building.get_instance_id()] = [building_type, footprint_radius]
	if _large != null:
		_large.register_building_obstacle(building, building_type, footprint_radius)


func _release_id(id: int) -> void:
	super(id)
	_rings.erase(id)
	_footprints.erase(id)
	if _large != null:
		_large._release_id(id)


func _clear_buildings() -> void:
	super()
	_rings.clear()
	_footprints.clear()
	if _large != null:
		_large._clear_buildings()


func _accepts_obstacles() -> bool:
	return is_ready() or _is_large


func _blocks_gates() -> bool:
	return _is_large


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
	if _large != null:
		_large.clear_campaign_obstacles()


func idle() -> bool:
	return _task < 0 and _queued.is_empty() and _changes.is_empty()


func metrics() -> Dictionary:
	return _metrics.duplicate()


func ground(point: Vector3) -> Vector3:
	var result: Vector3 = _terrain.heightfield.ground(point) if is_ready() else point
	if not _rings.is_empty():
		for id in _rings:
			var ring: Node3D = _rings[id]
			if not is_instance_valid(ring):
				continue
			var offset := point - ring.global_position
			if absf(offset.x) > 22 or absf(offset.z) > 22:
				continue
			var local := ring.to_local(point)
			if Vector2(local.x, local.z).length_squared() <= 16.25 * 16.25:
				result.y = ring.global_position.y + 0.32
				break
			if absf(local.x) < 2.0 and absf(local.z) < 21.5:
				result.y = lerpf(ring.global_position.y + 0.32, result.y, clampf((absf(local.z)-16.25)/5.25, 0, 1))
				break
	return result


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


func contact_flags(point: Vector3, wade: float = Terrain.MAX_WADE_DEPTH) -> int:
	return _terrain.contact_flags(_xz(point), wade) if is_ready() else Terrain.OUTSIDE


func is_cell_blocked(cell: Vector2i) -> bool:
	return not is_ready() or not _terrain.is_open(cell, _block_count)


func _obstacle_cell_changed(cell: Vector2i, occupied: bool) -> void:
	_changes[cell] = occupied


func has_line_of_sight(a: Vector2i, b: Vector2i) -> bool:
	return is_ready() and _terrain.line_open(Terrain.cell_center(a), Terrain.cell_center(b), _block_count)


func can_traverse(from: Vector3, to: Vector3) -> bool:
	if _is_large:
		return is_ready() and _large_leg_open(from, to)
	return is_ready() and _terrain.line_open(_xz(from), _xz(to), _block_count) and has_gate_clearance(from, to)


## Both ends may reach into the clearance around a building, where a person could walk.
func _large_leg_open(from: Vector3, to: Vector3) -> bool:
	if not has_pen_clearance(from,to):return false
	var a := _xz(from)
	var b := _xz(to)
	var length := a.distance_to(b)
	var start := a
	var travelled := 0.0
	while not _terrain.is_open(Terrain.cell_for(start), _block_count):
		if travelled >= length:
			return length <= LARGE_SQUEEZE and _foot_leg_open(from, to)
		travelled = minf(travelled + 0.5, length)
		if travelled > LARGE_SQUEEZE:
			return false
		start = a.move_toward(b, travelled)
	var end := b
	travelled = 0.0
	while not _terrain.is_open(Terrain.cell_for(end), _block_count):
		travelled = minf(travelled + 0.5, length)
		if travelled > LARGE_SQUEEZE:
			return false
		end = b.move_toward(a, travelled)
	return _foot_leg_open(from, Vector3(start.x, 0.0, start.y)) and _foot_leg_open(Vector3(end.x, 0.0, end.y), to) \
		and _terrain.line_open(start, end, _block_count)


func _foot_leg_open(from: Vector3, to: Vector3) -> bool:
	if _xz(from).is_equal_approx(_xz(to)):
		return true
	if not _foot_terrain.line_open(_xz(from), _xz(to), _foot_blocks):
		return false
	for gate in _foot_gates.values():
		if is_instance_valid(gate) and Gate.crosses_span(gate, from, to):
			return false
	return true


## True when a mover can walk directly from `from` to `to`, including stepping out of a
## contiguous building obstacle footprint onto open ground without crossing terrain hazards or gates.
func can_start_leg(from: Vector3, to: Vector3) -> bool:
	if can_traverse(from, to):
		return true
	if _is_large or not is_ready():
		return false
	var a := _xz(from)
	var b := _xz(to)
	var start_cell := Terrain.cell_for(a)
	if not _block_count.has(start_cell) or (_terrain.flags(start_cell) & Terrain.BLOCKING) != 0:
		return false
	if not _terrain.is_open(Terrain.cell_for(b), _block_count):
		return false
	var length := a.distance_to(b)
	if length > 18.0:
		return false
	var exit := a
	var travelled := 0.0
	while not _terrain.is_open(Terrain.cell_for(exit), _block_count):
		var c := Terrain.cell_for(exit)
		if not _block_count.has(c) or (_terrain.flags(c) & Terrain.BLOCKING) != 0:
			return false
		if travelled >= length:
			return false
		travelled = minf(travelled + 0.5, length)
		exit = a.move_toward(b, travelled)
	return _terrain.line_open(exit, b, _block_count) and has_gate_clearance(from, to)


## The nearest point a route can start from when a large mount is in a tight spot or a foot
## mover or building-centered origin sits inside a building obstacle footprint.
func route_start(from: Vector3) -> Vector3:
	if not is_ready():
		return from
	var cell := world_to_cell(from)
	if _terrain.is_open(cell, _block_count):
		return from
	if not _is_large and (not _block_count.has(cell) or (_terrain.flags(cell) & Terrain.BLOCKING) != 0):
		return from
	var best := from
	var nearest := INF
	for z in range(-3, 4):
		for x in range(-3, 4):
			var other := cell + Vector2i(x, z)
			if not _terrain.is_open(other, _block_count):
				continue
			var point := cell_to_world(other)
			var distance := _xz(from).distance_squared_to(_xz(point))
			if distance < nearest and can_start_leg(from, point):
				nearest = distance
				best = point
	return best


## Immediate direct leg for callers already checking line of sight. Detours use request_path().
func find_path(from_world: Vector3, to_world: Vector3) -> PackedVector3Array:
	return PackedVector3Array([_terrain.heightfield.ground(to_world)]) if can_traverse(from_world, to_world) else PackedVector3Array()


func request_path(from: Vector3, to: Vector3) -> int:
	var id := _next_id
	_next_id += 1
	_requests[id] = [_xz(route_start(from)), _xz(to), _xz(from)]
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
	if _large != null:
		_large.finish_routes_in_poll = finish_routes_in_poll
		_large.poll()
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
		if not start.is_equal_approx(_requests[id][2]) and not (result["path"] as PackedVector3Array).is_empty():
			result["path"] = PackedVector3Array([_terrain.heightfield.ground(Vector3(start.x, 0.0, start.y))]) + result["path"]
		_completed[id] = result
	_work = null


func _with_gate_clearance(from: Vector3, path: PackedVector3Array) -> PackedVector3Array:
	if _gates.is_empty() and _pen_obstacles.is_empty():
		return path
	var previous := from
	var result := PackedVector3Array()
	for point in path:
		if not has_pen_clearance(previous,point):
			return PackedVector3Array()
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
