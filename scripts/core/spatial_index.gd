extends RefCounted
## 2D (XZ) spatial hash for units, wildlife and buildings, plus per-faction caches.
## Loaded via preload (no class_name). Entities are handled untyped (duck-typed on
## `faction_id`, `is_leader`, `is_dead`, `is_constructed`, `is_destroyed`, `building_type`).

const CELL_SIZE := 20.0
const INV_CELL := 1.0 / CELL_SIZE
const UNIT_CELL_SIZE := 4.0
const INV_UNIT_CELL := 1.0 / UNIT_CELL_SIZE

# kind -> {cell: Vector2i -> Array[Node3D]}
var _unit_cells: Dictionary = {}
var _wild_cells: Dictionary = {}
var _bld_cells: Dictionary = {}
# instance_id -> Vector2i (current cell)
var _unit_at: Dictionary = {}
var _wild_at: Dictionary = {}
var _bld_at: Dictionary = {}
# faction_id -> Array of nodes
var _faction_units: Dictionary = {}
var _faction_buildings: Dictionary = {}
# faction_id -> building_type -> Array of nodes, so typed queries skip the faction's other buildings
var _faction_type_buildings: Dictionary = {}
# faction_id -> leader node
var _leaders: Dictionary = {}
# building instance_id -> Vector3(kind, param_a, param_b): 0=cylinder(reach), 1=OBB(half_x, half_z), 2=fallback(reach)
var _bld_shape_info: Dictionary = {}
# building instance_id -> true for analytical shapes (0, 1)
var _bld_analytical: Dictionary = {}

static func cell_of(pos: Vector3) -> Vector2i:
	return Vector2i(int(floorf(pos.x * INV_CELL)), int(floorf(pos.z * INV_CELL)))


static func unit_cell_of(pos: Vector3) -> Vector2i:
	return Vector2i(int(floorf(pos.x * INV_UNIT_CELL)), int(floorf(pos.z * INV_UNIT_CELL)))


static func _cell_for_scale(pos: Vector3, inv_cell: float) -> Vector2i:
	return Vector2i(int(floorf(pos.x * inv_cell)), int(floorf(pos.z * inv_cell)))

static func _valid(n: Variant) -> bool:
	return n != null and is_instance_valid(n) and (n is Node) and not (n as Node).is_queued_for_deletion()

func is_populated() -> bool:
	return not _unit_at.is_empty() or not _bld_at.is_empty()

func clear() -> void:
	_unit_cells.clear()
	_wild_cells.clear()
	_bld_cells.clear()
	_unit_at.clear()
	_wild_at.clear()
	_bld_at.clear()
	_faction_units.clear()
	_faction_buildings.clear()
	_faction_type_buildings.clear()
	_leaders.clear()
	_bld_shape_info.clear()
	_bld_analytical.clear()

## Drops everything, then registers every unit/wildlife/building found under world_node.
func rebuild_from_world(world_node: Node) -> void:
	clear()
	if world_node == null:
		return
	_scan(world_node)

func _scan(n: Node) -> void:
	for c in n.get_children():
		if not _valid(c):
			continue
		if c is Node3D:
			var path: String = ""
			var s: Variant = c.get_script()
			if s != null:
				path = (s as Script).resource_path
			if path.ends_with("human_unit.gd"):
				# Warm load scans the old Hollow before it is retired. The captive
				# and personal healer never participate in the live unit index.
				if c.has_meta("opening_captive") or c.has_meta("story_party_locked") or c.get_meta("party_id", "") == "barrius_of_ugh":
					continue
				register_unit(c)
				continue
			elif path.ends_with("wildlife_entity.gd"):
				register_wildlife(c)
				continue
			elif path.ends_with("building_entity.gd"):
				register_building(c)
				continue
		_scan(c)

# ---------- generic cell helpers ----------
func _cell_add(cells: Dictionary, at: Dictionary, n: Node3D, inv_cell: float = INV_CELL) -> void:
	var id: int = n.get_instance_id()
	var p := n.global_position
	var cell := Vector2i(floori(p.x * inv_cell), floori(p.z * inv_cell))
	var arr: Array = cells.get(cell, [])
	if arr.is_empty():
		cells[cell] = arr
	arr.append(n)
	at[id] = cell

func _cell_remove(cells: Dictionary, at: Dictionary, id: int, n: Node3D) -> void:
	if not at.has(id):
		return
	var cell: Vector2i = at[id]
	at.erase(id)
	var arr: Array = cells.get(cell, [])
	arr.erase(n)
	if arr.is_empty():
		cells.erase(cell)

func _cell_move(cells: Dictionary, at: Dictionary, n: Node3D, inv_cell: float = INV_CELL) -> void:
	var id: int = n.get_instance_id()
	var p := n.global_position
	var new_cell := Vector2i(floori(p.x * inv_cell), floori(p.z * inv_cell))
	if not at.has(id):
		var arr: Array = cells.get(new_cell, [])
		if arr.is_empty():
			cells[new_cell] = arr
		arr.append(n)
		at[id] = new_cell
		return
	if new_cell == (at[id] as Vector2i):
		return
	_cell_remove(cells, at, id, n)
	var arr2: Array = cells.get(new_cell, [])
	if arr2.is_empty():
		cells[new_cell] = arr2
	arr2.append(n)
	at[id] = new_cell

func _cell_query(cells: Dictionary, pos: Vector3, radius: float, dead_flag: String, inv_cell: float = INV_CELL) -> Array:
	if cells.is_empty():
		return []
	var out: Array = []
	var lo_x := floori((pos.x - radius) * inv_cell)
	var lo_z := floori((pos.z - radius) * inv_cell)
	var hi_x := floori((pos.x + radius) * inv_cell)
	var hi_z := floori((pos.z + radius) * inv_cell)
	var r2: float = radius * radius
	var span_x := hi_x - lo_x + 1
	var span_z := hi_z - lo_z + 1
	if span_x * span_z > maxi(64, cells.size() * 4):
		# Wide searches iterate occupied cells. Keep the local traversal order for ties.
		var keys := cells.keys()
		keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return a.x < b.x or (a.x == b.x and a.y < b.y))
		var bounds := Rect2i(lo_x, lo_z, span_x, span_z)
		for key: Vector2i in keys:
			if bounds.has_point(key):
				_collect_cell(out, cells, key, pos, r2, dead_flag)
		return out
	for cx in range(lo_x, hi_x + 1):
		for cz in range(lo_z, hi_z + 1):
			var key := Vector2i(cx, cz)
			if cells.has(key):
				_collect_cell(out, cells, key, pos, r2, dead_flag)
	return out

static func _collect_cell(out: Array, cells: Dictionary, key: Vector2i, pos: Vector3, r2: float, dead_flag: String) -> void:
	var members: Array = cells[key]
	var check_dead := dead_flag == "is_dead"
	var check_destroyed := dead_flag == "is_destroyed"
	var px := pos.x
	var pz := pos.z
	for i in range(members.size() - 1, -1, -1):
		var raw_member: Variant = members[i]
		if not is_instance_valid(raw_member):
			members.remove_at(i)
			continue
		var member := raw_member as Node3D
		if member == null or member.is_queued_for_deletion():
			members.remove_at(i)
			continue
		if check_dead:
			if member.is_dead:
				continue
		elif check_destroyed:
			if member.is_destroyed:
				continue
		elif dead_flag != "" and member.get(dead_flag) == true:
			continue
		var mp := member.global_position
		var dx := mp.x - px
		var dz := mp.z - pz
		if dx * dx + dz * dz <= r2:
			out.append(member)
	if members.is_empty():
		cells.erase(key)

# ---------- units ----------
func register_unit(unit: Node3D) -> void:
	if not _valid(unit):
		return
	var id: int = unit.get_instance_id()
	if _unit_at.has(id):
		_cell_move(_unit_cells, _unit_at, unit, INV_UNIT_CELL)
		return
	_cell_add(_unit_cells, _unit_at, unit, INV_UNIT_CELL)
	var fid: int = int(unit.get("faction_id"))
	var arr: Array = _faction_units.get(fid, [])
	if arr.is_empty():
		_faction_units[fid] = arr
	arr.append(unit)
	if unit.get("is_leader") == true:
		_leaders[fid] = unit

func update_unit(unit: Node3D) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	_cell_move(_unit_cells, _unit_at, unit, INV_UNIT_CELL)

func unregister_unit(unit: Node3D) -> void:
	if unit == null or not is_instance_valid(unit):
		_prune_all()
		return
	var id: int = unit.get_instance_id()
	if not _unit_at.has(id):
		return
	_cell_remove(_unit_cells, _unit_at, id, unit)
	var fid: int = int(unit.get("faction_id"))
	if not _remove_from_faction(_faction_units, fid, unit):
		for k in _faction_units.keys():
			if _remove_from_faction(_faction_units, int(k), unit):
				break
	for k in _leaders.keys():
		if _leaders[k] == unit:
			_leaders.erase(k)

func query_units_in_radius(pos: Vector3, radius: float) -> Array:
	return _cell_query(_unit_cells, pos, radius, "is_dead", INV_UNIT_CELL)


func query_hostile_candidates_in_radius(pos: Vector3, radius: float, skip_faction: int) -> Array:
	if _unit_cells.is_empty():
		return []
	var out: Array = []
	var px := pos.x
	var pz := pos.z
	var lo_x := floori((px - radius) * INV_UNIT_CELL)
	var lo_z := floori((pz - radius) * INV_UNIT_CELL)
	var hi_x := floori((px + radius) * INV_UNIT_CELL)
	var hi_z := floori((pz + radius) * INV_UNIT_CELL)
	var r2 := radius * radius
	var span_x := hi_x - lo_x + 1
	var span_z := hi_z - lo_z + 1
	if span_x * span_z > maxi(64, _unit_cells.size() * 4):
		var keys := _unit_cells.keys()
		keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return a.x < b.x or (a.x == b.x and a.y < b.y))
		var bounds := Rect2i(lo_x, lo_z, span_x, span_z)
		for key: Vector2i in keys:
			if bounds.has_point(key):
				for raw: Variant in _unit_cells[key]:
					if not is_instance_valid(raw):
						continue
					var m := raw as Node3D
					if m == null or m.faction_id == skip_faction or m.is_dead or m.is_wounded or m.is_queued_for_deletion():
						continue
					var mp := m.global_position
					var dx := mp.x - px
					var dz := mp.z - pz
					if dx * dx + dz * dz <= r2:
						out.append(m)
		return out
	for cx in range(lo_x, hi_x + 1):
		for cz in range(lo_z, hi_z + 1):
			var key := Vector2i(cx, cz)
			if not _unit_cells.has(key):
				continue
			var members: Array = _unit_cells[key]
			for i in range(members.size()):
				var raw: Variant = members[i]
				if not is_instance_valid(raw):
					continue
				var m := raw as Node3D
				if m == null or m.faction_id == skip_faction or m.is_dead or m.is_wounded or m.is_queued_for_deletion():
					continue
				var mp := m.global_position
				var dx := mp.x - px
				var dz := mp.z - pz
				if dx * dx + dz * dz <= r2:
					out.append(m)
	return out


func resolve_unit_separation(body: CharacterBody3D, next: Vector3, dest_y: float, min_sep: float) -> Vector3:
	if _unit_cells.is_empty():
		return next
	var search_r := min_sep + 0.3
	var nx := next.x
	var nz := next.z
	var lo_x := floori((nx - search_r) * INV_UNIT_CELL)
	var lo_z := floori((nz - search_r) * INV_UNIT_CELL)
	var hi_x := floori((nx + search_r) * INV_UNIT_CELL)
	var hi_z := floori((nz + search_r) * INV_UNIT_CELL)
	var min_sep_sq := min_sep * min_sep
	var uid_angle := float(posmod(int(body.get("unit_id")), 12)) * (TAU / 12.0)
	var mask := body.collision_mask
	for cx in range(lo_x, hi_x + 1):
		for cz in range(lo_z, hi_z + 1):
			var key := Vector2i(cx, cz)
			if not _unit_cells.has(key):
				continue
			var members: Array = _unit_cells[key]
			for i in range(members.size()):
				var raw: Variant = members[i]
				if not is_instance_valid(raw):
					continue
				var other := raw as Node3D
				if other == body or other.is_queued_for_deletion():
					continue
				if other.is_dead or (other.collision_layer & mask) == 0:
					continue
				var op := other.global_position
				if absf(op.y - dest_y) >= 1.5:
					continue
				var dx := nx - op.x
				var dz := nz - op.z
				var d2 := dx * dx + dz * dz
				if d2 < min_sep_sq:
					if d2 < 0.0001:
						nx = op.x + cos(uid_angle) * min_sep
						nz = op.z + sin(uid_angle) * min_sep
					else:
						var inv_d := min_sep / sqrt(d2)
						nx = op.x + dx * inv_d
						nz = op.z + dz * inv_d
	return Vector3(nx, next.y, nz)

## Call BEFORE/AFTER changing faction_id; old_fid is the previous faction.
func on_unit_faction_changed(unit: Node3D, old_fid: int, new_fid: int) -> void:
	if old_fid == new_fid or not _valid(unit):
		return
	if not _unit_at.has(unit.get_instance_id()):
		return
	_remove_from_faction(_faction_units, old_fid, unit)
	if _leaders.get(old_fid) == unit:
		_leaders.erase(old_fid)
	var arr: Array = _faction_units.get(new_fid, [])
	if arr.is_empty():
		_faction_units[new_fid] = arr
	if not arr.has(unit):
		arr.append(unit)
	if unit.get("is_leader") == true:
		_leaders[new_fid] = unit

func on_unit_leader_changed(unit: Node3D) -> void:
	if not _valid(unit):
		return
	var fid: int = int(unit.get("faction_id"))
	if unit.get("is_leader") == true:
		_leaders[fid] = unit
	elif _leaders.get(fid) == unit:
		_leaders.erase(fid)

## Living units of a faction (fresh array; pruned of freed/dead nodes).
func get_faction_units(faction_id: int) -> Array:
	var out: Array = []
	var arr: Array = _faction_units.get(faction_id, [])
	var needs_prune := false
	for raw_u in arr:
		if not is_instance_valid(raw_u):
			needs_prune = true
			continue
		var n := raw_u as Node3D
		if n == null or n.is_queued_for_deletion():
			needs_prune = true
			continue
		if not n.is_dead and n.hp > 0.0:
			out.append(n)
	if needs_prune:
		for i in range(arr.size() - 1, -1, -1):
			if not _valid(arr[i]):
				arr.remove_at(i)
	return out

func get_faction_leader(faction_id: int) -> Node3D:
	var raw_l: Variant = _leaders.get(faction_id)
	if is_instance_valid(raw_l):
		var l := raw_l as Node3D
		if l != null and not l.is_queued_for_deletion() and not l.is_dead and l.is_leader:
			return l
	_leaders.erase(faction_id)
	for n in get_faction_units(faction_id):
		if n.is_leader:
			_leaders[faction_id] = n
			return n as Node3D
	return null

# ---------- wildlife ----------
func register_wildlife(animal: Node3D) -> void:
	if _valid(animal):
		_cell_move(_wild_cells, _wild_at, animal)

func update_wildlife(animal: Node3D) -> void:
	if animal == null or not is_instance_valid(animal):
		return
	_cell_move(_wild_cells, _wild_at, animal)

func unregister_wildlife(animal: Node3D) -> void:
	if animal == null or not is_instance_valid(animal):
		_prune_all()
		return
	_cell_remove(_wild_cells, _wild_at, animal.get_instance_id(), animal)

func query_wildlife_in_radius(pos: Vector3, radius: float) -> Array:
	return _cell_query(_wild_cells, pos, radius, "is_dead")

# ---------- buildings ----------
func register_building(building: Node3D) -> void:
	if not _valid(building):
		return
	var id: int = building.get_instance_id()
	if _bld_at.has(id):
		return
	_cell_add(_bld_cells, _bld_at, building)
	var fid: int = int(building.get("faction_id"))
	var arr: Array = _faction_buildings.get(fid, [])
	if arr.is_empty():
		_faction_buildings[fid] = arr
	arr.append(building)
	_typed_buildings(fid, building).append(building)
	var raw_reach: Variant = building.get("physics_reach")
	var reach: float = float(raw_reach) if raw_reach != null else -1.0
	if reach >= 0.0:
		var other_pier: Variant = building.get("_other_pier")
		var col_shape: Variant = building.get("_col_shape")
		if other_pier == null and col_shape is CollisionShape3D and col_shape.shape is CylinderShape3D:
			_bld_shape_info[id] = Vector3(0.0, reach, 0.0)
			_bld_analytical[id] = true
		elif other_pier == null and col_shape is CollisionShape3D and col_shape.shape is BoxShape3D:
			var half: Vector3 = (col_shape.shape as BoxShape3D).size * 0.5
			if minf(half.x, half.z) >= 0.7:
				_bld_shape_info[id] = Vector3(1.0, half.x, half.z)
				_bld_analytical[id] = true
			else:
				_bld_shape_info[id] = Vector3(2.0, reach, 0.0)
		else:
			_bld_shape_info[id] = Vector3(2.0, reach, 0.0)

## Call when a building faction_id changes (old_fid is the previous faction).
func on_building_faction_changed(building: Node3D, old_fid: int, new_fid: int) -> void:
	if old_fid == new_fid or not _valid(building):
		return
	if not _bld_at.has(building.get_instance_id()):
		return
	_remove_from_faction(_faction_buildings, old_fid, building)
	_typed_buildings(old_fid, building).erase(building)
	var arr: Array = _faction_buildings.get(new_fid, [])
	if arr.is_empty():
		_faction_buildings[new_fid] = arr
	if not arr.has(building):
		arr.append(building)
	var typed := _typed_buildings(new_fid, building)
	if not typed.has(building):
		typed.append(building)

func unregister_building(building: Node3D) -> void:
	if building == null or not is_instance_valid(building):
		_prune_all()
		return
	var id: int = building.get_instance_id()
	_bld_shape_info.erase(id)
	_bld_analytical.erase(id)
	if not _bld_at.has(id):
		return
	_cell_remove(_bld_cells, _bld_at, id, building)
	var fid: int = int(building.get("faction_id"))
	if not _remove_from_faction(_faction_buildings, fid, building):
		for k in _faction_buildings.keys():
			if _remove_from_faction(_faction_buildings, int(k), building):
				break
	var b_type := String(building.get("building_type"))
	for k in _faction_type_buildings.keys():
		var by_type: Dictionary = _faction_type_buildings[k]
		if by_type.has(b_type):
			(by_type[b_type] as Array).erase(building)

func query_buildings_in_radius(pos: Vector3, radius: float) -> Array:
	return _cell_query(_bld_cells, pos, radius, "is_destroyed")


func is_analytical_building(node: Variant) -> bool:
	return node != null and is_instance_valid(node) and _bld_analytical.has((node as Object).get_instance_id())


func resolve_building_clearance(next: Vector3, capsule_r: float, fallback_margin: float) -> Vector3:
	if _bld_cells.is_empty():
		return next
	var nx := next.x
	var nz := next.z
	var lo_x := floori((nx - 5.0) * INV_CELL)
	var lo_z := floori((nz - 5.0) * INV_CELL)
	var hi_x := floori((nx + 5.0) * INV_CELL)
	var hi_z := floori((nz + 5.0) * INV_CELL)
	var cap_r2 := capsule_r * capsule_r
	for cx in range(lo_x, hi_x + 1):
		for cz in range(lo_z, hi_z + 1):
			var key := Vector2i(cx, cz)
			if not _bld_cells.has(key):
				continue
			var members: Array = _bld_cells[key]
			for i in range(members.size()):
				var raw: Variant = members[i]
				if not is_instance_valid(raw):
					continue
				var b := raw as Node3D
				if b == null or b.is_queued_for_deletion() or b.is_destroyed:
					continue
				var info: Variant = _bld_shape_info.get(b.get_instance_id())
				if info == null:
					continue
				var v: Vector3 = info
				var bp := b.global_position
				var dx := nx - bp.x
				var dz := nz - bp.z
				if v.x == 0.0:
					var min_r := v.y + capsule_r
					var d2 := dx * dx + dz * dz
					if d2 < min_r * min_r:
						if d2 < 0.0001:
							nx = bp.x + min_r
						else:
							var inv_d := min_r / sqrt(d2)
							nx = bp.x + dx * inv_d
							nz = bp.z + dz * inv_d
				elif v.x == 1.0:
					var bound := v.y + v.z + capsule_r
					if absf(dx) >= bound or absf(dz) >= bound:
						continue
					var ry: float = b.rotation.y
					var c := cos(ry)
					var s := sin(ry)
					var lx := dx * c - dz * s
					var lz := dx * s + dz * c
					var box_x := clampf(lx, -v.y, v.y)
					var box_z := clampf(lz, -v.z, v.z)
					var ex := lx - box_x
					var ez := lz - box_z
					var e2 := ex * ex + ez * ez
					if e2 < cap_r2:
						if e2 < 0.0001:
							var pen_x := v.y - absf(lx)
							var pen_z := v.z - absf(lz)
							if pen_x <= pen_z:
								lx = (v.y + capsule_r) * (1.0 if lx >= 0.0 else -1.0)
							else:
								lz = (v.z + capsule_r) * (1.0 if lz >= 0.0 else -1.0)
						else:
							var inv_e := capsule_r / sqrt(e2)
							lx = box_x + ex * inv_e
							lz = box_z + ez * inv_e
						nx = bp.x + lx * c + lz * s
						nz = bp.z - lx * s + lz * c
				else:
					var reach_m := v.y + fallback_margin
					if dx * dx + dz * dz < reach_m * reach_m:
						return Vector3.INF
	return Vector3(nx, next.y, nz)

## Mirrors GameState.get_faction_buildings semantics: destroyed buildings are excluded.
func get_faction_buildings(faction_id: int, building_type: String = "", constructed_only: bool = false) -> Array:
	var out: Array = []
	var arr: Array
	if building_type != "":
		var by_type: Dictionary = _faction_type_buildings.get(faction_id, {})
		arr = by_type.get(building_type, [])
	else:
		arr = _faction_buildings.get(faction_id, [])
	var needs_prune := false
	for raw_b in arr:
		if not is_instance_valid(raw_b):
			needs_prune = true
			continue
		var b := raw_b as Node3D
		if b == null or b.is_queued_for_deletion():
			needs_prune = true
			continue
		if b.is_destroyed or b.hp <= 0.0:
			continue
		if constructed_only and not b.is_constructed:
			continue
		out.append(b)
	if needs_prune:
		for i in range(arr.size() - 1, -1, -1):
			if not _valid(arr[i]):
				arr.remove_at(i)
	return out

func find_nearest_blueprint(faction_id: int, origin: Vector3, max_dist: float, weir_max_dist: float) -> Node:
	var arr: Array = _faction_buildings.get(faction_id, [])
	if arr.is_empty():
		return null
	var best: Node = null
	var max_d2 := max_dist * max_dist
	var weir_d2 := weir_max_dist * weir_max_dist
	var best_d2 := weir_d2
	for raw_b in arr:
		if not is_instance_valid(raw_b):
			continue
		var b := raw_b as Node3D
		if b == null or b.is_queued_for_deletion() or b.is_destroyed or b.hp <= 0.0 or b.is_constructed:
			continue
		var d2 := origin.distance_squared_to(b.global_position)
		var limit2 := weir_d2 if b.building_type == "RIVER_FISH_WEIR" else max_d2
		if d2 < minf(best_d2, limit2):
			best_d2 = d2
			best = b
	return best


func find_nearest_dropoff_pos(faction_id: int, types: Array[String], origin: Vector3, fallback_pos: Vector3) -> Vector3:
	var best_pos := fallback_pos
	var best_d2 := origin.distance_squared_to(fallback_pos)
	var by_type: Dictionary = _faction_type_buildings.get(faction_id, {})
	if by_type.is_empty():
		return best_pos
	for bt: String in types:
		var arr: Array = by_type.get(bt, [])
		for raw_b in arr:
			if not is_instance_valid(raw_b):
				continue
			var b := raw_b as Node3D
			if b == null or b.is_queued_for_deletion() or b.is_destroyed or b.hp <= 0.0 or not b.is_constructed:
				continue
			var bp := b.global_position
			var d2 := origin.distance_squared_to(bp)
			if d2 < best_d2:
				best_d2 = d2
				best_pos = bp
	return best_pos


func find_nearest_constructed_building(faction_id: int, building_type: String, origin: Vector3) -> Node3D:
	var by_type: Dictionary = _faction_type_buildings.get(faction_id, {})
	if by_type.is_empty():
		return null
	var arr: Array = by_type.get(building_type, [])
	var best: Node3D = null
	var best_d2 := INF
	for raw_b in arr:
		if not is_instance_valid(raw_b):
			continue
		var b := raw_b as Node3D
		if b == null or b.is_queued_for_deletion() or b.is_destroyed or b.hp <= 0.0 or not b.is_constructed:
			continue
		var d2 := origin.distance_squared_to(b.global_position)
		if d2 < best_d2:
			best_d2 = d2
			best = b
	return best


# ---------- internals ----------
func _typed_buildings(fid: int, building: Node) -> Array:
	var by_type: Dictionary = _faction_type_buildings.get(fid, {})
	if by_type.is_empty():
		_faction_type_buildings[fid] = by_type
	var b_type := String(building.get("building_type"))
	var arr: Array = by_type.get(b_type, [])
	if arr.is_empty():
		by_type[b_type] = arr
	return arr

func _remove_from_faction(reg: Dictionary, fid: int, n: Node3D) -> bool:
	if not reg.has(fid):
		return false
	var arr: Array = reg[fid]
	var idx: int = arr.find(n)
	if idx < 0:
		return false
	arr.remove_at(idx)
	return true

## Removes freed instances everywhere (used when an invalid ref was passed to unregister).
func _prune_all() -> void:
	for pair in [[_unit_cells, _unit_at], [_wild_cells, _wild_at], [_bld_cells, _bld_at]]:
		var cells: Dictionary = pair[0]
		var at: Dictionary = pair[1]
		for key in cells.keys():
			var arr: Array = cells[key]
			var i: int = arr.size() - 1
			while i >= 0:
				var raw_item: Variant = arr[i]
				if not _valid(raw_item):
					arr.remove_at(i)
				i -= 1
			if arr.is_empty():
				cells.erase(key)
		for id in at.keys():
			if not is_instance_id_valid(int(id)):
				at.erase(id)
	for reg in [_faction_units, _faction_buildings]:
		var d: Dictionary = reg
		for fid in d.keys():
			var arr2: Array = d[fid]
			var j: int = arr2.size() - 1
			while j >= 0:
				var raw_item2: Variant = arr2[j]
				if not _valid(raw_item2):
					arr2.remove_at(j)
				j -= 1
