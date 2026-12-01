extends RefCounted
## Worker-owned S2 navigator: 4 m AStarGrid2D windows, with a graph of shared 256 m borders.

const Terrain = preload("res://scripts/core/overhaul_walkability.gd")
const SIDE := Terrain.CELL_COUNT
const CLUSTER := Terrain.CLUSTER_SIDE
const CLUSTERS := Terrain.CLUSTER_COUNT
const LABELS_PER_CLUSTER := CLUSTER * CLUSTER + 1
const START := SIDE * SIDE
const GOAL := START + 1
const MAX_SMOOTH_CELLS := 64
const APPROACH_MARGIN := 0.45

class Link:
	var cells: Array[Vector2i]
	var cost: float

	func _init(path: Array[Vector2i]) -> void:
		cells = path
		for i in range(1, cells.size()):
			var step := (cells[i] - cells[i - 1]).length_squared()
			cost += Terrain.CELL_SIZE if step == 1 else Terrain.CELL_SIZE * sqrt(2.0)

class Cluster:
	var rect: Rect2i
	var labels := PackedInt32Array()
	var exits: Dictionary = {} # Cell ID to across-border cell IDs.
	var links: Dictionary = {} # Sorted pair of cell IDs to the cached intra-cluster Link.

class Search extends AStar2D:
	var costs: Dictionary = {}

	func _compute_cost(from_id: int, to_id: int) -> float:
		var pair := Vector2i(mini(from_id, to_id), maxi(from_id, to_id))
		# Across a border the edge is one cardinal cell step.
		return float(costs.get(pair, Terrain.CELL_SIZE))

var terrain: Terrain
var last_query_separated := false
var last_rebuilt_clusters := 0
var _clusters: Array[Cluster] = []
var _obstacles: Dictionary = {}
var _components: Dictionary = {}
var _search: Search


func _init(walkability: Terrain) -> void:
	terrain = walkability
	_clusters.resize(CLUSTERS * CLUSTERS)
	for z in range(CLUSTERS):
		for x in range(CLUSTERS):
			_rebuild_cluster(Vector2i(x, z))
	last_rebuilt_clusters = _clusters.size()
	_refresh_graph()


static func _cluster_index(cluster: Vector2i) -> int:
	return cluster.y * CLUSTERS + cluster.x


static func _cell_id(cell: Vector2i) -> int:
	return cell.y * SIDE + cell.x


static func _cell_from_id(id: int) -> Vector2i:
	return Vector2i(id % SIDE, id / SIDE)


static func _cluster_rect(at: Vector2i) -> Rect2i:
	var first := at * CLUSTER
	return Rect2i(first, (Vector2i.ONE * SIDE - first).min(Vector2i.ONE * CLUSTER))


## An edit in the interior only rebuilds its own cluster. A border edit recuts both sides.
func apply_obstacles(changes: Dictionary) -> void:
	var affected := {}
	for cell: Vector2i in changes:
		if _obstacles.has(cell) == changes[cell]:
			continue
		if changes[cell]:
			_obstacles[cell] = true
		else:
			_obstacles.erase(cell)
		if (terrain.flags(cell) & Terrain.BLOCKING) != 0:
			continue
		var at := Terrain.cluster_for(cell)
		affected[at] = true
		var rect := _cluster_rect(at)
		for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var other: Vector2i = cell + direction
			if not rect.has_point(other) and Terrain.inside(other):
				affected[Terrain.cluster_for(other)] = true
	last_rebuilt_clusters = affected.size()
	if affected.is_empty():
		return
	for at: Vector2i in affected:
		_rebuild_cluster(at)
	_refresh_graph()


func _rebuild_cluster(at: Vector2i) -> void:
	var cluster := Cluster.new()
	cluster.rect = _cluster_rect(at)
	var open_cells := PackedByteArray()
	var grid := _local_grid(cluster.rect, open_cells)
	cluster.labels = _label_regions(cluster.rect.size, open_cells)
	for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		_collect_portals(cluster, direction)
	var ids := cluster.exits.keys()
	ids.sort()
	for i in range(ids.size()):
		var a := _cell_from_id(ids[i])
		for j in range(i + 1, ids.size()):
			var b := _cell_from_id(ids[j])
			if _label_at(cluster, a) != _label_at(cluster, b):
				continue
			var path := grid.get_id_path(a, b)
			if not path.is_empty():
				cluster.links[Vector2i(ids[i], ids[j])] = Link.new(path)
	_clusters[_cluster_index(at)] = cluster


func _local_grid(rect: Rect2i, open_cells: PackedByteArray = PackedByteArray()) -> AStarGrid2D:
	var grid := AStarGrid2D.new()
	grid.region = rect
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	open_cells.resize(rect.size.x * rect.size.y)
	for z in range(rect.position.y, rect.end.y):
		var run := -1
		for x in range(rect.position.x, rect.end.x + 1):
			var open := x < rect.end.x and terrain.is_open(Vector2i(x, z), _obstacles)
			if open:
				open_cells[(z - rect.position.y) * rect.size.x + x - rect.position.x] = 1
			if not open and x < rect.end.x and run < 0:
				run = x
			elif run >= 0 and (open or x == rect.end.x):
				grid.fill_solid_region(Rect2i(run, z, x - run, 1), true)
				run = -1
	return grid


## Four-connected regions match the diagonal rule, because a legal diagonal has a cardinal
## route around either adjacent cell. Fully open clusters use one label without a flood.
static func _label_regions(size: Vector2i, open_cells: PackedByteArray) -> PackedInt32Array:
	var count := size.x * size.y
	var labels := PackedInt32Array()
	labels.resize(count)
	if not 0 in open_cells:
		labels.fill(1)
		return labels
	if not 1 in open_cells:
		return labels
	var region := 0
	var queue := PackedInt32Array()
	queue.resize(count)
	for start in range(count):
		if open_cells[start] == 0 or labels[start] != 0:
			continue
		region += 1
		labels[start] = region
		queue[0] = start
		var read := 0
		var written := 1
		while read < written:
			var at := queue[read]
			read += 1
			var x := at % size.x
			var adjacent := [at - 1 if x > 0 else -1, at + 1 if x < size.x - 1 else -1,
				at - size.x, at + size.x]
			for next: int in adjacent:
				if next >= 0 and next < count and open_cells[next] != 0 and labels[next] == 0:
					labels[next] = region
					queue[written] = next
					written += 1
	return labels


static func _label_at(cluster: Cluster, cell: Vector2i) -> int:
	var local := cell - cluster.rect.position
	return cluster.labels[local.y * cluster.rect.size.x + local.x]


func _collect_portals(cluster: Cluster, direction: Vector2i) -> void:
	var rect := cluster.rect
	var vertical := direction.x != 0
	var first := rect.position
	if direction.x > 0:
		first.x = rect.end.x - 1
	if direction.y > 0:
		first.y = rect.end.y - 1
	if not Terrain.inside(first + direction):
		return
	var along := Vector2i.DOWN if vertical else Vector2i.RIGHT
	var count := rect.size.y if vertical else rect.size.x
	var run := -1
	for i in range(count + 1):
		var here := first + along * i
		var open := i < count and terrain.is_open(here, _obstacles) and terrain.is_open(here + direction, _obstacles)
		if open and run < 0:
			run = i
		elif not open and run >= 0:
			var length := i - run
			var picks := [run + length / 2] if length < 8 else [run + 1, i - 2]
			if length >= 16:
				picks.append(run + length / 2)
			for pick: int in picks:
				var cell := first + along * pick
				var id := _cell_id(cell)
				if not cluster.exits.has(id):
					cluster.exits[id] = []
				cluster.exits[id].append(_cell_id(cell + direction))
			run = -1


func _refresh_graph() -> void:
	_search = Search.new()
	_components.clear()
	for cluster in _clusters:
		for id: int in cluster.exits:
			_search.add_point(id, Vector2(_cell_from_id(id)) * Terrain.CELL_SIZE)
	for cluster in _clusters:
		for pair: Vector2i in cluster.links:
			var link: Link = cluster.links[pair]
			_search.costs[pair] = link.cost
			_search.connect_points(pair.x, pair.y)
		for id: int in cluster.exits:
			for neighbor: int in cluster.exits[id]:
				if id < neighbor:
					_search.connect_points(id, neighbor)
					_join(_region_key(_cell_from_id(id)), _region_key(_cell_from_id(neighbor)))


func _region_key(cell: Vector2i) -> int:
	var index := _cluster_index(Terrain.cluster_for(cell))
	return index * LABELS_PER_CLUSTER + _label_at(_clusters[index], cell)


func _representative(key: int) -> int:
	var root := key
	while _components.has(root):
		root = _components[root]
	while key != root:
		var parent: int = _components[key]
		_components[key] = root
		key = parent
	return root


func _join(a: int, b: int) -> void:
	var first := _representative(a)
	var second := _representative(b)
	if first != second:
		_components[maxi(first, second)] = mini(first, second)


static func _approach_point(cell: Vector2i, target: Vector2) -> Vector2:
	var center := Terrain.cell_center(cell)
	var half := Vector2.ONE * (Terrain.CELL_SIZE * 0.5 - APPROACH_MARGIN)
	return target.clamp(center - half, center + half)


func _closest_goal(goal: Vector2i, start: Vector2i, target: Vector2) -> Vector2i:
	if terrain.is_open(goal, _obstacles):
		return goal
	var connected_to := _representative(_region_key(start))
	for radius in range(1, 12):
		var best := Vector2i(-1, -1)
		var score := INF
		for z in range(-radius, radius + 1):
			for x in range(-radius, radius + 1):
				if maxi(absi(z), absi(x)) != radius:
					continue
				var other := goal + Vector2i(x, z)
				if not terrain.is_open(other, _obstacles) or _representative(_region_key(other)) != connected_to:
					continue
				var approach := _approach_point(other, target)
				var value := approach.distance_squared_to(target) + (start - other).length() / (SIDE * 2.0)
				if value < score:
					best = other
					score = value
		if Terrain.inside(best):
			return best
	return Vector2i(-1, -1)


func route(from: Vector2, to: Vector2) -> PackedVector3Array:
	last_query_separated = false
	var start := Terrain.cell_for(from)
	var exact_goal := Terrain.cell_for(to)
	var out := PackedVector3Array()
	if not terrain.is_open(start, _obstacles) or (not terrain.large and (terrain.flags(exact_goal) & Terrain.BLOCKING) != 0):
		return out
	var goal := _closest_goal(exact_goal, start, to)
	if not Terrain.inside(goal):
		return out
	if _representative(_region_key(start)) != _representative(_region_key(goal)):
		last_query_separated = true
		return out
	var target := to if goal == exact_goal else _approach_point(goal, to)
	if terrain.line_open(from, target, _obstacles):
		out.append(_ground(target))
		return out
	var path := _cell_path(start, goal)
	if path.is_empty():
		return out
	var points := _smooth(path, from, target)
	for point in points:
		out.append(_ground(point))
	return out


func _ground(point: Vector2) -> Vector3:
	return terrain.heightfield.ground(Vector3(point.x, 0.0, point.y))


func _cell_path(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var start_cluster := _clusters[_cluster_index(Terrain.cluster_for(start))]
	var goal_cluster := _clusters[_cluster_index(Terrain.cluster_for(goal))]
	var start_grid := _local_grid(start_cluster.rect)
	if start_cluster == goal_cluster and _label_at(start_cluster, start) == _label_at(goal_cluster, goal):
		return start_grid.get_id_path(start, goal)
	var goal_grid := _local_grid(goal_cluster.rect)
	var first_links := _link_endpoint(start, START, start_grid, start_cluster)
	var last_links := _link_endpoint(goal, GOAL, goal_grid, goal_cluster)
	var ids := _search.get_id_path(START, GOAL)
	var cells: Array[Vector2i] = []
	if not ids.is_empty():
		cells.assign(first_links[ids[1]].cells)
		for i in range(2, ids.size() - 1):
			var a: int = ids[i - 1]
			var b: int = ids[i]
			var ca := _cell_from_id(a)
			var cb := _cell_from_id(b)
			var cluster := _clusters[_cluster_index(Terrain.cluster_for(ca))]
			if cluster.rect.has_point(cb):
				var link: Link = cluster.links[Vector2i(mini(a, b), maxi(a, b))]
				_append_link(cells, link, a > b)
			else:
				cells.append(cb)
		_append_link(cells, last_links[ids[-2]], true)
	_clear_endpoint(START, first_links)
	_clear_endpoint(GOAL, last_links)
	return cells


func _link_endpoint(cell: Vector2i, id: int, grid: AStarGrid2D, cluster: Cluster) -> Dictionary:
	_search.add_point(id, Vector2(cell) * Terrain.CELL_SIZE)
	var links := {}
	var label := _label_at(cluster, cell)
	for portal: int in cluster.exits:
		var other := _cell_from_id(portal)
		if _label_at(cluster, other) != label:
			continue
		var path := grid.get_id_path(cell, other)
		if not path.is_empty():
			var link := Link.new(path)
			links[portal] = link
			_search.costs[Vector2i(portal, id)] = link.cost
			_search.connect_points(portal, id)
	return links


func _clear_endpoint(id: int, links: Dictionary) -> void:
	_search.remove_point(id)
	for portal: int in links:
		_search.costs.erase(Vector2i(portal, id))


static func _append_link(path: Array[Vector2i], link: Link, reversed: bool) -> void:
	var count := link.cells.size()
	for i in range(1, count):
		path.append(link.cells[count - i - 1] if reversed else link.cells[i])


func _smooth(path: Array[Vector2i], from: Vector2, end: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var previous := from
	var start := 0
	if path.size() > 1 and terrain.line_open(from, Terrain.cell_center(path[1]), _obstacles):
		start = 1
	while start < path.size():
		var closest := Terrain.cell_center(path[start])
		var chosen := start
		for i in range(mini(start + MAX_SMOOTH_CELLS, path.size() - 1), start, -1):
			var point := Terrain.cell_center(path[i])
			if terrain.line_open(previous, point, _obstacles):
				chosen = i
				closest = point
				break
		if not previous.is_equal_approx(closest):
			out.append(closest)
		previous = closest
		start = chosen + 1
	if not previous.is_equal_approx(end):
		out.append(end)
	return out


func metrics() -> Dictionary:
	return {"clusters": _clusters.size(), "portals": _search.get_point_count(),
		"rebuilt_clusters": last_rebuilt_clusters}
