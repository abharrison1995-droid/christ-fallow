extends RefCounted
## Building and landmark obstacles shared by the campaign navigator.

const GroundCells = preload("res://scripts/core/overhaul_walkability.gd")
const CELL_SIZE := GroundCells.CELL_SIZE
const Gate = preload("res://scripts/core/standing_stone_gate.gd")
const PenReview=preload("res://scripts/core/modular_pen_review.gd")

var _block_count: Dictionary = {} # Vector2i -> references from constructed buildings
var _obstacles: Dictionary = {} # instance ID -> covered cells
var _gates: Dictionary = {} # instance ID -> gate with two precise piers
var _pen_obstacles:Dictionary={}
var revision := 0


## Scans world_node for BuildingEntity nodes and registers their obstacles.
func rebuild_from_world(world_node: Node) -> void:
	_clear_buildings()
	if world_node == null or not is_ready():
		return
	_scan_buildings(world_node)

func _scan_buildings(n: Node) -> void:
	for c in n.get_children():
		if c is Node3D and c.has_meta("navigation_radius"):
			register_building_obstacle(c, "LANDMARK", float(c.get_meta("navigation_radius")))
			continue
		if c is Node3D and "building_type" in c and "is_constructed" in c:
			if c.get("is_constructed") == true and c.get("is_destroyed") != true:
				var r: float = float(c.call("_nav_footprint_radius")) if c.has_method("_nav_footprint_radius") else _default_radius(String(c.get("building_type")))
				register_building_obstacle(c, String(c.get("building_type")), r)
			continue
		_scan_buildings(c)

static func _default_radius(building_type: String) -> float:
	if building_type == "PALISADE_WALL":
		return 2.0
	return 3.0

func clear() -> void:
	revision += 1
	_block_count.clear()
	_obstacles.clear()
	_gates.clear()
	_pen_obstacles.clear()


func is_ready() -> bool:
	return false


func world_to_cell(point: Vector3) -> Vector2i:
	return GroundCells.cell_for(Vector2(point.x, point.z))


func cell_to_world(cell: Vector2i) -> Vector3:
	var center := GroundCells.cell_center(cell)
	return Vector3(center.x, 0.0, center.y)


func is_cell_blocked(_cell: Vector2i) -> bool:
	return false


func has_line_of_sight(_a: Vector2i, _b: Vector2i) -> bool:
	return true


func find_path(_from_world: Vector3, to_world: Vector3) -> PackedVector3Array:
	return PackedVector3Array([to_world])


func register_building_obstacle(building: Node3D, building_type: String, footprint_radius: float) -> void:
	if not _accepts_obstacles() or not is_instance_valid(building) or (building_type in GameData.WALKABLE_BUILDINGS and not PenReview.applies(building)):
		return
	var id: int = building.get_instance_id()
	if PenReview.applies(building):
		if _obstacles.has(id):unregister_building_obstacle(building)
		_pen_obstacles[id]=building
		_block_cells(id,PenReview.nav_cells(self,building))
		return
	if building_type == Gate.TYPE and not _blocks_gates():
		_gates[id] = building
		revision += 1
		return
	if _obstacles.has(id):
		unregister_building_obstacle(building)
	if building_type == Gate.TYPE:
		var span: Array[Vector2i] = []
		for point in Gate.span_points(building):
			var span_cell := world_to_cell(point)
			if not span_cell in span:
				span.append(span_cell)
		_block_cells(id, span)
		return
	var r: float = maxf(footprint_radius, 0.0)
	var p: Vector3 = building.global_position
	var lo: Vector2i = world_to_cell(Vector3(p.x - r, 0, p.z - r))
	var hi: Vector2i = world_to_cell(Vector3(p.x + r, 0, p.z + r))
	var center_cell := world_to_cell(p)
	var cells: Array[Vector2i] = []
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.y, hi.y + 1):
			var c := Vector2i(x, z)
			var cp: Vector3 = cell_to_world(c)
			if building_type == "GRAND_ARENA":
				var local := building.to_local(cp)
				var distance := Vector2(local.x, local.z).length()
				if distance >= 15.7 and distance <= r and (_blocks_gates() or absf(local.x) > 1.65 or building.gates_locked):
					cells.append(c)
				continue
			# include cell if its centre is inside the footprint square (always include the centre cell)
			if (absf(cp.x - p.x) <= r and absf(cp.z - p.z) <= r) or c == center_cell:
				cells.append(c)
	_block_cells(id, cells)


func _block_cells(id: int, cells: Array[Vector2i]) -> void:
	for c in cells:
		var count := int(_block_count.get(c, 0))
		_block_count[c] = count + 1
		if count == 0:
			_obstacle_cell_changed(c, true)
	_obstacles[id] = cells
	revision += 1


func _accepts_obstacles() -> bool:
	return is_ready()


## Large mounts treat a whole gate as solid.
func _blocks_gates() -> bool:
	return false


func _obstacle_cell_changed(_cell: Vector2i, _occupied: bool) -> void:
	pass

func unregister_building_obstacle(building: Node3D) -> void:
	if building == null:
		return
	_release_id(building.get_instance_id() if is_instance_valid(building) else -1)

## Remove obstacles whose building node has been freed (safe to call periodically).
func prune_freed_obstacles() -> void:
	for id in _obstacles.keys():
		if not is_instance_id_valid(int(id)):
			_release_id(int(id))
	for id in _gates.keys():
		if not is_instance_id_valid(int(id)):
			_release_id(int(id))

func _release_id(id: int) -> void:
	_pen_obstacles.erase(id)
	if _gates.erase(id):
		revision += 1
		return
	if not _obstacles.has(id):
		return
	for c in (_obstacles[id] as Array):
		var cell: Vector2i = c
		var n: int = int(_block_count.get(cell, 0)) - 1
		if n <= 0:
			_block_count.erase(cell)
			_obstacle_cell_changed(cell, false)
		else:
			_block_count[cell] = n
	_obstacles.erase(id)
	revision += 1

func _clear_buildings() -> void:
	for id in _obstacles.keys():
		_release_id(int(id))
	_obstacles.clear()
	_block_count.clear()
	if not _gates.is_empty():
		_gates.clear()
		revision += 1

func has_pen_clearance(a:Vector3,b:Vector3)->bool:
	for pen in _pen_obstacles.values():
		if is_instance_valid(pen) and PenReview.crosses(pen,a,b):return false
	return true


func has_pen_mount_clearance(a:Vector3,b:Vector3,radius:float)->bool:
	for pen in _pen_obstacles.values():
		if is_instance_valid(pen) and PenReview.mounted_blocks(pen,a,b,radius):return false
	return true


func has_gate_clearance(a: Vector3, b: Vector3) -> bool:
	if not has_pen_clearance(a,b):return false
	if _gates.is_empty():
		return true
	for gate in _gates.values():
		if is_instance_valid(gate) and Gate.crosses_pier(gate, a, b):
			return false
	return true


func _gate_detour(from_world: Vector3, goal: Vector3) -> PackedVector3Array:
	var a := Vector2(from_world.x, from_world.z)
	var b := Vector2(goal.x, goal.z)
	var graph := AStar2D.new()
	graph.add_point(0, a)
	graph.add_point(1, b)
	for gate in _gates.values():
		if not is_instance_valid(gate):
			continue
		var center := Vector2(gate.global_position.x, gate.global_position.z)
		if Geometry2D.get_closest_point_to_segment(center, a, b).distance_squared_to(center) > 25.0:
			continue
		for corner in Gate.detour_corners(gate):
			if not is_cell_blocked(world_to_cell(corner)):
				graph.add_point(graph.get_available_point_id(), Vector2(corner.x, corner.z))
	var ids := graph.get_point_ids()
	for i in range(ids.size()):
		var p := graph.get_point_position(ids[i])
		var start := Vector3(p.x, 0.0, p.y)
		for j in range(i + 1, ids.size()):
			var q := graph.get_point_position(ids[j])
			var end := Vector3(q.x, 0.0, q.y)
			if has_gate_clearance(start, end) and has_line_of_sight(world_to_cell(start), world_to_cell(end)):
				graph.connect_points(ids[i], ids[j])
	var route := graph.get_point_path(0, 1)
	var points := PackedVector3Array()
	for i in range(1, route.size() - 1):
		points.append(Vector3(route[i].x, 0.0, route[i].y))
	return points
