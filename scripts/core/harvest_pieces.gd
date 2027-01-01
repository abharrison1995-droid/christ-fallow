extends RefCounted
## Only the landing point persists. A short ballistic arc settles without sleeping Jolt bodies.

const World = preload("res://scripts/core/overhaul_world_layout.gd")
const LIMIT := 64
const REACH := 3.0
const COLORS := {"wood": "ad7140", "stone": "b0a9a0", "flint": "58749b"}
var pieces: Array[Dictionary] = []
var _meshes: Dictionary = {}


static func valid(raw: Variant) -> bool:
	if not raw is Array or raw.size() > LIMIT:
		return false
	for item in raw:
		if not item is Dictionary or not item.get("resource") is String or not COLORS.has(item.resource):
			return false
		var amount: Variant = item.get("amount")
		if typeof(amount) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(amount) or amount <= 0 or amount > (3 if item.resource == "flint" else 5):
			return false
		var pos: Variant = item.get("pos")
		if not pos is Array or pos.size() != 3:
			return false
		for coordinate in pos:
			if typeof(coordinate) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(coordinate):
				return false
		if absf(pos[0]) > World.WORLD_SIZE / 2 or absf(pos[2]) > World.WORLD_SIZE / 2 or pos[1] < 0 or pos[1] > World.HEIGHTMAP_MAX_M:
			return false
	return true


func snapshot() -> Array:
	var result := []
	for item in pieces:
		var point: Vector3 = item.point
		result.append({"resource": item.resource, "amount": item.amount, "pos": [point.x, point.y, point.z]})
	return result


func clear() -> void:
	for item in pieces:
		_remove(item.node)
	pieces.clear()


func _remove(node: MeshInstance3D) -> void:
	if is_instance_valid(node):
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.queue_free()


func restore(state, saved: Array) -> void:
	clear()
	for item in saved:
		var at := Vector3(item.pos[0], item.pos[1], item.pos[2])
		_spawn(state, item.resource, item.amount, state.ground_for_overhaul(at))


func drop(state, key: String, amount: float, origin: Vector3, actor: Vector3) -> void:
	var toward := (origin - actor).slide(Vector3.UP).normalized()
	# Fan pieces out beside the strike, clear of the trunk or rock and the actor's feet.
	if toward.is_zero_approx():
		toward = Vector3.FORWARD
	var side := toward.cross(Vector3.UP) * (1.0 if pieces.size() % 2 == 0 else -1.0)
	var lane := floori(pieces.size() / 2.0) % 3
	var point := actor + toward * (0.5 - lane * 0.32) + side * (1.12 + lane * 0.25)
	point = state.ground_for_overhaul(point)
	if absf(point.y - actor.y) > 1.2:
		point = state.ground_for_overhaul(actor)
	var node := _spawn(state, key, amount, point)
	var end := node.global_position
	var start := origin.lerp(actor, 0.32) + Vector3.UP * 0.85
	node.create_tween().tween_method(func(t: float):
		node.global_position = start.lerp(end, t) + Vector3.UP * (1.25 * t * (1.0 - t))
	, 0.0, 1.0, 0.48)


func _spawn(state, key: String, amount: float, point: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	if not _meshes.has(key):
		_meshes[key] = _piece_mesh(key)
	node.mesh = _meshes[key]
	if key == "wood":
		node.rotation.z = PI / 2
	elif key == "flint":
		node.scale.z = 0.55
	node.rotate_y(pieces.size() * 2.4)
	state.world_node.add_child(node)
	node.global_position = point + Vector3.UP * 0.12
	pieces.append({"resource": key, "amount": amount, "point": point, "node": node})
	return node


func _piece_mesh(key: String) -> PrimitiveMesh:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(COLORS[key])
	mat.roughness = 0.2 if key == "flint" else 0.9
	if key == "wood":
		var log_mesh := CylinderMesh.new()
		log_mesh.radial_segments = 7
		log_mesh.height = 0.62
		log_mesh.top_radius = 0.095
		log_mesh.bottom_radius = 0.13
		log_mesh.material = mat
		return log_mesh
	if key == "flint":
		var shard := PrismMesh.new()
		shard.size = Vector3(0.43, 0.34, 0.39)
		shard.left_to_right = 0.65
		shard.material = mat
		return shard
	var rock := CylinderMesh.new()
	rock.radial_segments = 6
	rock.bottom_radius = 0.26
	rock.top_radius = 0.13
	rock.height = 0.25
	rock.material = mat
	return rock


func nearest(actor: Node3D) -> Dictionary:
	var best := {}
	var distance := REACH
	for item in pieces:
		var d := actor.global_position.distance_to(item.point)
		if d < distance:
			best = item
			distance = d
	return best


func take(state, actor: Node3D, sweep: bool) -> Array:
	var taken := []
	if not state.action_allowed(actor) or state.is_world_held() or state.interior_at(actor.global_position) != null:
		return taken
	while true:
		var item := nearest(actor)
		if item.is_empty():
			break
		if not state.chieftain_inventory.receive_field(state, actor, item.resource, item.amount):
			break
		pieces.erase(item)
		_remove(item.node)
		taken.append(item)
		if not sweep:
			break
	return taken
