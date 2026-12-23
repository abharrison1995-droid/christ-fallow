extends Node3D
## Solid footprints for the world's trees, rocks and logs, so the Chieftain no longer walks through them.
##
## Regional dressing is batched into MultiMesh cells and has no bodies of its own. Its solid footprints are kept
## here as flat records and streamed into StaticBody3D cells around the Chieftain. Seeded resource nodes and the
## player nodes carry their own small bodies made by `make_body`. Every solid body sits on LAYER, which only the
## Chieftain's mask includes. Weapon strikes (layers 1 and 2) and the camera boom ignore it.
##
## Villagers and animals move analytically, mostly without physics, so they read the same footprints through a
## static 4 m query grid instead: `steer` turns a walker around a trunk or boulder ahead, and `clearance` pushes a
## body back out of one. The grid covers the dressing, the seeded resource nodes and the standing player nodes,
## wherever the Chieftain is.
##
## A record is RECORD_STRIDE floats: kind, x, y, z, yaw, a, b, height. A cylinder uses a as its radius. A box uses
## a and b as its half extents along its local x and z.

const LAYER := 1 << 4
## The child name of every body made by `make_body`.
const BODY_NAME := "SolidBody"
const RECORD_STRIDE := 8
const CYLINDER := 0
const BOX := 1
const CELL_M := 16.0
const STREAM_CELLS := 2
const KEEP_CELLS := 3

## Bodies for resource node models: kind, a, b, height, offset. Fitted to windbent_pine's trunk, moss_limestone
## below knee height, and the procedural flint shards. Berry bushes stay walkable.
const NODE_BODIES := {
	"TREE": [CYLINDER, 0.32, 0.0, 3.0, Vector3.ZERO],
	"STONE": [BOX, 1.18, 0.86, 1.58, Vector3(-0.09, 0.0, 0.02)],
	"FLINT": [CYLINDER, 0.65, 0.0, 1.2, Vector3.ZERO],
}
## Ground radius a building footprint must keep from each kind of resource node.
const NODE_PLACEMENT_RADIUS := {
	"TREE": 0.7, "STONE": 1.4, "FLINT": 0.9, "BERRY_BUSH": 1.0, "PLAYER_TREE": 0.7, "PLAYER_STONE": 1.4, "PLAYER_FLINT": 0.9,
	"SIGNATURE_DEPOSIT": 1.6, "SEASONAL_DEPOSIT": 1.6,
}

## Cell size of the walker query grid, and how far ahead a walker looks beyond its own radius.
const QUERY_CELL_M := 4.0
const STEER_REACH_M := 1.1
const STEER_LEAD_S := 0.3
## A footprint this close behind a walker's goal no longer turns it: the goal sits on the footprint's edge.
const GOAL_SLACK_M := 0.12
## Headings a blocked walker tries on each side, STEER_STEP_DEG apart, up to 165 degrees off its own.
const STEER_SAMPLES := 11
const STEER_STEP_DEG := 15.0

static var _dressing_flat := PackedFloat32Array()
static var _dressing_cells: Dictionary = {} # Vector2i -> Array of record starts
static var _node_flat := PackedFloat32Array()
static var _node_cells: Dictionary = {}
static var _live_nodes: Array = [] # [StaticBody3D, PackedFloat32Array record] for felled-and-regrown player nodes

var _records: Dictionary = {} # Vector2i -> PackedFloat32Array
var _bodies: Dictionary = {} # Vector2i -> StaticBody3D
var _shapes: Dictionary = {} # quantized size key -> Shape3D
var _guest_cell := Vector2i(2147483647, 2147483647)
var _focus_cell := Vector2i(2147483647, 2147483647)
var record_count := 0


## A StaticBody3D on LAYER holding one shape. Used by seeded resource nodes and the player nodes.
static func make_body(kind: int, a: float, b: float, height: float, offset: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = BODY_NAME
	body.collision_layer = LAYER
	body.collision_mask = 0
	var collider := CollisionShape3D.new()
	collider.shape = _new_shape(kind, a, b, height)
	collider.position = offset + Vector3(0.0, height * 0.5, 0.0)
	body.add_child(collider)
	return body


## The solid body for a resource node model, or null when that kind stays walkable.
static func node_body(model_type: String) -> StaticBody3D:
	if not NODE_BODIES.has(model_type):
		return null
	var spec: Array = NODE_BODIES[model_type]
	return make_body(int(spec[0]), float(spec[1]), float(spec[2]), float(spec[3]), spec[4] as Vector3)


static func _new_shape(kind: int, a: float, b: float, height: float) -> Shape3D:
	if kind == CYLINDER:
		var cylinder := CylinderShape3D.new()
		cylinder.radius = a
		cylinder.height = height
		return cylinder
	var box := BoxShape3D.new()
	box.size = Vector3(a * 2.0, height, b * 2.0)
	return box


## The solid body a resource or player node carries, or null when it stays walkable.
static func body_of(node: Node) -> StaticBody3D:
	return node.get_node_or_null(BODY_NAME) as StaticBody3D if node != null else null


## True while a node body blocks movement. A felled player node drops off LAYER and becomes walkable.
static func body_blocks(body: StaticBody3D) -> bool:
	return body != null and body.collision_layer == LAYER


## Puts a node body on LAYER while it stands and takes it off when felled. The walker grid reads the same layer.
static func set_body_standing(body: StaticBody3D, standing: bool) -> void:
	if body != null:
		body.collision_layer = LAYER if standing else 0


static func cell_of(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / CELL_M), floori(z / CELL_M))


## Replaces the streamed records and the walkers' dressing grid. Live cells rebuild on the next focus.
func set_records(records: PackedFloat32Array) -> void:
	clear_bodies()
	_records.clear()
	_dressing_flat = records.duplicate()
	_dressing_cells = {}
	for i in range(0, records.size(), RECORD_STRIDE):
		_index_record(_dressing_flat, _dressing_cells, i)
	record_count = records.size() / RECORD_STRIDE
	for i in range(0, records.size(), RECORD_STRIDE):
		var cell := cell_of(records[i + 1], records[i + 3])
		if not _records.has(cell):
			_records[cell] = PackedFloat32Array()
		var list: PackedFloat32Array = _records[cell]
		list.append_array(records.slice(i, i + RECORD_STRIDE))
		_records[cell] = list


## Keeps bodies built in the cells around `point`. Pass Vector3.INF to drop them all, as in a cave interior.
func focus(point: Vector3, guest: Vector3 = Vector3.INF) -> void:
	if not point.is_finite():
		point = guest
	if not point.is_finite():
		clear_bodies()
		return
	var center := cell_of(point.x, point.z)
	var secondary := cell_of(guest.x, guest.z) if guest.is_finite() else center
	if center == _focus_cell and secondary == _guest_cell and not _bodies.is_empty():
		return
	_focus_cell = center
	_guest_cell = secondary
	for cell: Vector2i in _bodies.keys():
		if absi(cell.x - secondary.x) <= KEEP_CELLS and absi(cell.y - secondary.y) <= KEEP_CELLS:
			continue
		if absi(cell.x - center.x) > KEEP_CELLS or absi(cell.y - center.y) > KEEP_CELLS:
			var body: StaticBody3D = _bodies[cell]
			_bodies.erase(cell)
			remove_child(body)
			body.queue_free()
	_stream_cells(center)
	if secondary != center:
		_stream_cells(secondary)


func _stream_cells(center: Vector2i) -> void:
	for z in range(center.y - STREAM_CELLS, center.y + STREAM_CELLS + 1):
		for x in range(center.x - STREAM_CELLS, center.x + STREAM_CELLS + 1):
			var cell := Vector2i(x, z)
			if not _bodies.has(cell) and _records.has(cell):
				_bodies[cell] = _build_cell(cell)


func clear_bodies() -> void:
	for body: StaticBody3D in _bodies.values():
		if is_instance_valid(body):
			remove_child(body)
			body.queue_free()
	_bodies.clear()
	_focus_cell = Vector2i(2147483647, 2147483647)


func live_cells() -> int:
	return _bodies.size()


func _build_cell(cell: Vector2i) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "SolidCell_%d_%d" % [cell.x, cell.y]
	body.collision_layer = LAYER
	body.collision_mask = 0
	var list: PackedFloat32Array = _records[cell]
	for i in range(0, list.size(), RECORD_STRIDE):
		var collider := CollisionShape3D.new()
		collider.shape = _shared_shape(int(list[i]), list[i + 5], list[i + 6], list[i + 7])
		collider.transform = Transform3D(Basis(Vector3.UP, list[i + 4]),
			Vector3(list[i + 1], list[i + 2] + list[i + 7] * 0.5, list[i + 3]))
		body.add_child(collider)
	add_child(body)
	return body


func _shared_shape(kind: int, a: float, b: float, height: float) -> Shape3D:
	var key := Vector4i(kind, roundi(a * 20.0), roundi(b * 20.0), roundi(height * 10.0))
	if not _shapes.has(key):
		_shapes[key] = _new_shape(kind, key.y / 20.0, key.z / 20.0, key.w / 10.0)
	return _shapes[key]


## True when a circle on the ground touches any streamed solid footprint. Used by building placement.
func overlaps(point: Vector3, radius: float) -> bool:
	var first := cell_of(point.x - radius - 4.0, point.z - radius - 4.0)
	var last := cell_of(point.x + radius + 4.0, point.z + radius + 4.0)
	var center := Vector2(point.x, point.z)
	for z in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var list: PackedFloat32Array = _records.get(Vector2i(x, z), PackedFloat32Array())
			for i in range(0, list.size(), RECORD_STRIDE):
				if footprint_distance(list, i, center) < radius:
					return true
	return false


## Ground distance from `center` to the edge of the record at `i`; negative inside it.
static func footprint_distance(list: PackedFloat32Array, i: int, center: Vector2) -> float:
	var at := Vector2(list[i + 1], list[i + 3])
	if int(list[i]) == CYLINDER:
		return center.distance_to(at) - list[i + 5]
	var local := (center - at).rotated(list[i + 4])
	var outside := Vector2(maxf(absf(local.x) - list[i + 5], 0.0), maxf(absf(local.y) - list[i + 6], 0.0))
	return outside.length() if outside != Vector2.ZERO else -minf(list[i + 5] - absf(local.x), list[i + 6] - absf(local.y))


func _exit_tree() -> void:
	_dressing_flat = PackedFloat32Array()
	_dressing_cells = {}
	clear_node_obstacles()


## Adds a seeded resource node's own body to the walker grid. Seeded nodes never run out, so they stay until the
## resources are cleared for a new or reloaded world.
static func add_node_obstacle(body: StaticBody3D) -> void:
	var record := record_from_body(body)
	if record.is_empty():
		return
	var start := _node_flat.size()
	_node_flat.append_array(record)
	_index_record(_node_flat, _node_cells, start)


## Adds a seeded resource node's body, if it has one, to the walker grid.
static func register_seeded_node(node: Node) -> void:
	var body := body_of(node)
	if body != null:
		add_node_obstacle(body)


static func clear_node_obstacles() -> void:
	_node_flat = PackedFloat32Array()
	_node_cells = {}
	_live_nodes = []


## The player nodes block walkers only while they stand, which their body's layer shows.
static func set_live_nodes(bodies: Array) -> void:
	_live_nodes = []
	for body: Variant in bodies:
		if body is StaticBody3D and is_instance_valid(body):
			var record := record_from_body(body)
			if not record.is_empty():
				_live_nodes.append([body, record])


## Registers the player nodes' bodies as the walker grid's live entries, replacing any earlier set.
static func set_live_player_nodes(nodes: Array) -> void:
	var bodies: Array = []
	for node: Variant in nodes:
		bodies.append(body_of(node as Node))
	set_live_nodes(bodies)


## The reason a building footprint of `radius` at `point` cannot stand, or "". `props` is the world's streamed
## SolidProps node or null; `resources` holds the seeded and player resource nodes.
static func footprint_obstruction(props, resources: Node, point: Vector3, radius: float) -> String:
	if is_instance_valid(props) and props.overlaps(point, radius):
		return "Trees or rocks are in the way. Choose open ground."
	if resources != null:
		for child: Node in resources.get_children():
			var node := child as Node3D
			if node == null or node.is_queued_for_deletion():
				continue
			var kind := str(node.get_meta("node_type", ""))
			if not NODE_PLACEMENT_RADIUS.has(kind):
				continue
			var reach: float = radius + float(NODE_PLACEMENT_RADIUS[kind])
			var flat := Vector2(node.global_position.x - point.x, node.global_position.z - point.z)
			if flat.length_squared() < reach * reach:
				return "A tree, rock or deposit is in the way. Choose open ground."
	return ""


## A footprint record read back from a body made by `make_body`, in world space.
static func record_from_body(body: StaticBody3D) -> PackedFloat32Array:
	if body == null or not body.is_inside_tree() or body.get_child_count() == 0:
		return PackedFloat32Array()
	var collider := body.get_child(0) as CollisionShape3D
	if collider == null:
		return PackedFloat32Array()
	var basis := collider.global_basis
	var scale := Vector2(basis.x.x, basis.x.z).length()
	var yaw := atan2(-basis.x.z, basis.x.x)
	var at := collider.global_position
	if collider.shape is CylinderShape3D:
		var cylinder := collider.shape as CylinderShape3D
		return PackedFloat32Array([CYLINDER, at.x, at.y, at.z, yaw, cylinder.radius * scale, 0.0, cylinder.height])
	if collider.shape is BoxShape3D:
		var size := (collider.shape as BoxShape3D).size
		return PackedFloat32Array([BOX, at.x, at.y, at.z, yaw, size.x * 0.5 * scale, size.z * 0.5 * scale, size.y])
	return PackedFloat32Array()


static func _index_record(flat: PackedFloat32Array, cells: Dictionary, start: int) -> void:
	var reach := flat[start + 5] if int(flat[start]) == CYLINDER else Vector2(flat[start + 5], flat[start + 6]).length()
	var x := flat[start + 1]
	var z := flat[start + 3]
	for cz in range(floori((z - reach) / QUERY_CELL_M), floori((z + reach) / QUERY_CELL_M) + 1):
		for cx in range(floori((x - reach) / QUERY_CELL_M), floori((x + reach) / QUERY_CELL_M) + 1):
			var key := Vector2i(cx, cz)
			var list: Variant = cells.get(key)
			if list == null:
				list = []
				cells[key] = list
			(list as Array).append(start)


## True when no walker footprints are loaded at all.
static func walker_grid_empty() -> bool:
	return _dressing_cells.is_empty() and _node_cells.is_empty() and _live_nodes.is_empty()


## Pushes a body of `radius` at `point` back out of every footprint it overlaps. Height is kept.
static func clearance(point: Vector3, radius: float) -> Vector3:
	if walker_grid_empty():
		return point
	var p := Vector2(point.x, point.z)
	for _pass in range(2):
		var before := p
		var lo := Vector2i(floori((p.x - radius) / QUERY_CELL_M), floori((p.y - radius) / QUERY_CELL_M))
		var hi := Vector2i(floori((p.x + radius) / QUERY_CELL_M), floori((p.y + radius) / QUERY_CELL_M))
		p = _clear_grid(_dressing_flat, _dressing_cells, lo, hi, p, radius)
		p = _clear_grid(_node_flat, _node_cells, lo, hi, p, radius)
		for entry: Array in _live_nodes:
			var record: PackedFloat32Array = entry[1]
			var bound := radius + maxf(record[5], record[6]) * 1.5
			if Vector2(record[1] - p.x, record[3] - p.y).length_squared() < bound * bound and _live_entry_blocks(entry):
				p = _push_out(record, 0, p, radius)
		if p == before:
			break
	return Vector3(p.x, point.y, p.y)


static func _clear_grid(flat: PackedFloat32Array, cells: Dictionary, lo: Vector2i, hi: Vector2i, p: Vector2,
		radius: float) -> Vector2:
	for cz in range(lo.y, hi.y + 1):
		for cx in range(lo.x, hi.x + 1):
			var list: Variant = cells.get(Vector2i(cx, cz))
			if list != null:
				for start: int in list:
					p = _push_out(flat, start, p, radius)
	return p


static func _live_entry_blocks(entry: Array) -> bool:
	var body: Variant = entry[0]
	return is_instance_valid(body) and body_blocks(body as StaticBody3D)


static func _push_out(flat: PackedFloat32Array, i: int, p: Vector2, radius: float) -> Vector2:
	var at := Vector2(flat[i + 1], flat[i + 3])
	var d := p - at
	if int(flat[i]) == CYLINDER:
		var reach := flat[i + 5] + radius
		var d2 := d.length_squared()
		if d2 >= reach * reach:
			return p
		return at + (d / sqrt(d2) if d2 > 0.000001 else Vector2.RIGHT) * reach
	var a := flat[i + 5]
	var b := flat[i + 6]
	if absf(d.x) >= a + b + radius or absf(d.y) >= a + b + radius:
		return p
	var yaw := flat[i + 4]
	var local := d.rotated(yaw)
	var closest := Vector2(clampf(local.x, -a, a), clampf(local.y, -b, b))
	var edge := local - closest
	var e2 := edge.length_squared()
	if e2 >= radius * radius:
		return p
	if e2 < 0.000001:
		if a - absf(local.x) <= b - absf(local.y):
			local.x = (a + radius) * (1.0 if local.x >= 0.0 else -1.0)
		else:
			local.y = (b + radius) * (1.0 if local.y >= 0.0 else -1.0)
	else:
		local = closest + edge / sqrt(e2) * radius
	return at + local.rotated(-yaw)


## Turns a walker's horizontal velocity onto the heading nearest its own whose way ahead is clear of trees and
## rocks, keeping its speed. Headings fan out in STEER_STEP_DEG steps, first to the side away from what blocks the
## way, so a walker rounds a trunk, slides along a boulder and backs out of a pocket between them. Footprints
## beyond `goal_distance` are ignored, so a walker can still reach a spot beside a trunk.
static func steer(from: Vector3, velocity: Vector3, radius: float, goal_distance: float = INF) -> Vector3:
	if walker_grid_empty():
		return velocity
	var flat_v := Vector2(velocity.x, velocity.z)
	var speed := flat_v.length()
	if speed < 0.0001:
		return velocity
	var limit := minf(STEER_REACH_M + speed * STEER_LEAD_S, goal_distance - GOAL_SLACK_M)
	if limit <= 0.0:
		return velocity
	var origin := Vector2(from.x, from.z)
	if not _any_near(origin, limit + radius):
		return velocity
	var nearby := _nearby(origin, limit + radius)
	var dir := flat_v / speed
	var hit := _free_along(nearby, origin, dir, radius, limit)
	if float(hit[0]) >= limit:
		return velocity
	var blocker: Vector2 = hit[1]
	var away := -1.0 if dir.cross(blocker - origin) > 0.0 else 1.0
	var best_dir := dir
	var best_free := float(hit[0])
	for step in range(1, STEER_SAMPLES + 1):
		for side: float in [away, -away]:
			var heading := dir.rotated(deg_to_rad(STEER_STEP_DEG * step) * side)
			var free := float(_free_along(nearby, origin, heading, radius, limit)[0])
			if free >= limit:
				return Vector3(heading.x * speed, velocity.y, heading.y * speed)
			if free > best_free + 0.05:
				best_free = free
				best_dir = heading
	return Vector3(best_dir.x * speed, velocity.y, best_dir.y * speed)


## True when any query cell around `origin` holds a footprint, without building a list. Most steps end here.
static func _any_near(origin: Vector2, reach: float) -> bool:
	for entry: Array in _live_nodes:
		var record: PackedFloat32Array = entry[1]
		var bound := reach + maxf(record[5], record[6]) * 1.5
		if Vector2(record[1] - origin.x, record[3] - origin.y).length_squared() < bound * bound and _live_entry_blocks(entry):
			return true
	var lo := Vector2i(floori((origin.x - reach) / QUERY_CELL_M), floori((origin.y - reach) / QUERY_CELL_M))
	var hi := Vector2i(floori((origin.x + reach) / QUERY_CELL_M), floori((origin.y + reach) / QUERY_CELL_M))
	var nodes := not _node_cells.is_empty()
	for cz in range(lo.y, hi.y + 1):
		for cx in range(lo.x, hi.x + 1):
			var key := Vector2i(cx, cz)
			if _dressing_cells.has(key) or (nodes and _node_cells.has(key)):
				return true
	return false


## Footprints whose query cells touch the circle around `origin`, as [flat, start] pairs. A footprint spanning
## two cells appears twice, which costs one extra test. Standing player nodes are included; felled ones are not.
static func _nearby(origin: Vector2, reach: float) -> Array:
	var found: Array = []
	var lo := Vector2i(floori((origin.x - reach) / QUERY_CELL_M), floori((origin.y - reach) / QUERY_CELL_M))
	var hi := Vector2i(floori((origin.x + reach) / QUERY_CELL_M), floori((origin.y + reach) / QUERY_CELL_M))
	for grid: Array in [[_dressing_flat, _dressing_cells], [_node_flat, _node_cells]]:
		var cells: Dictionary = grid[1]
		for cz in range(lo.y, hi.y + 1):
			for cx in range(lo.x, hi.x + 1):
				var list: Variant = cells.get(Vector2i(cx, cz))
				if list == null:
					continue
				for start: int in list:
					found.append([grid[0], start])
	for entry: Array in _live_nodes:
		var record: PackedFloat32Array = entry[1]
		var bound := reach + maxf(record[5], record[6]) * 1.5
		if Vector2(record[1] - origin.x, record[3] - origin.y).length_squared() < bound * bound and _live_entry_blocks(entry):
			found.append([record, 0])
	return found


## How far a body of `radius` can travel along `dir` before touching a footprint in `nearby`, up to `limit`, and
## the centre of the footprint it touches first.
static func _free_along(nearby: Array, origin: Vector2, dir: Vector2, radius: float, limit: float) -> Array:
	var free := limit
	var center := Vector2.INF
	for entry: Array in nearby:
		var flat: PackedFloat32Array = entry[0]
		var start: int = entry[1]
		var t := _ray_hit(flat, start, origin, dir, free, radius)
		if t < free:
			free = t
			center = Vector2(flat[start + 1], flat[start + 3])
	return [free, center]


## Distance along `dir` at which a body of `radius` would touch the footprint, or `limit` when it would not
## within that distance. A body already touching it hits at 0 only while moving inward.
static func _ray_hit(flat: PackedFloat32Array, i: int, origin: Vector2, dir: Vector2, limit: float, radius: float) -> float:
	var at := Vector2(flat[i + 1], flat[i + 3])
	var rel := origin - at
	if int(flat[i]) == CYLINDER:
		var reach := flat[i + 5] + radius
		var along := rel.dot(dir)
		var c := rel.length_squared() - reach * reach
		if c <= 0.0:
			return 0.0 if along < 0.0 else limit
		if along >= 0.0:
			return limit
		var disc := along * along - c
		if disc < 0.0:
			return limit
		return minf(limit, -along - sqrt(disc))
	var a := flat[i + 5] + radius
	var b := flat[i + 6] + radius
	var local := rel.rotated(flat[i + 4])
	var ldir := dir.rotated(flat[i + 4])
	if absf(local.x) <= a and absf(local.y) <= b:
		# Touching a face: only heading into it is blocked, so a walker can slide along it.
		var normal := Vector2(signf(local.x), 0.0) if a - absf(local.x) <= b - absf(local.y) else Vector2(0.0, signf(local.y))
		return 0.0 if ldir.dot(normal) < -0.0001 else limit
	var t_near := -INF
	var t_far := INF
	for axis in range(2):
		var o := local[axis]
		var d := ldir[axis]
		var half := a if axis == 0 else b
		if absf(d) < 0.000001:
			if absf(o) > half:
				return limit
			continue
		var t1 := (-half - o) / d
		var t2 := (half - o) / d
		if t1 > t2:
			var swap := t1
			t1 = t2
			t2 = swap
		t_near = maxf(t_near, t1)
		t_far = minf(t_far, t2)
		if t_near > t_far or t_far < 0.0:
			return limit
	return limit if t_near < 0.0 else minf(limit, t_near)
