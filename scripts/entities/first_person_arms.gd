extends RefCounted
## Camera-scale sections from generate_crag_born.py::limbs. Each row gives
## distance along the limb, transverse radius and depth radius in metres.
const FOREARM := [
	Vector3(-0.125, 0.049, 0.049), Vector3(-0.080, 0.060, 0.057),
	Vector3(-0.035, 0.058, 0.054), Vector3(0.035, 0.051, 0.047),
	Vector3(0.095, 0.040, 0.036), Vector3(0.125, 0.035, 0.032)]
const UPPER := [
	Vector3(-0.50, 0.074, 0.079), Vector3(-0.27, 0.068, 0.074),
	Vector3(0.07, 0.065, 0.070), Vector3(0.34, 0.052, 0.054),
	Vector3(0.50, 0.049, 0.049)]
const SIDES := 14
static var _meshes := {}


static func limb(upper: bool, stalker: bool) -> ArrayMesh:
	var key := int(upper) * 2 + int(stalker)
	if _meshes.has(key):
		return _meshes[key]
	var rows := UPPER if upper else FOREARM
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for i in range(rows.size() - 1):
		for j in SIDES:
			for corner in [0, 1, 2, 2, 1, 3]:
				var row := i + (int(corner) >> 1)
				var section: Vector3 = rows[row]
				var u := float(j + (int(corner) & 1)) / SIDES
				var angle := TAU * fposmod(u, 1.0)
				# Stalker arms taper to the same grip as other lineages.
				var scale := 0.90 if stalker and (upper or row < 3) else 1.0
				tool.set_uv(Vector2(u, float(row) / (rows.size() - 1)))
				tool.add_vertex(Vector3(cos(angle) * section.y * scale, section.x, sin(angle) * section.z * scale))
	tool.generate_normals()
	tool.index()
	var mesh := tool.commit()
	_meshes[key] = mesh
	return mesh


## Hand sections in millimetres. Each ring follows the local bend so the
## dorsal surface runs continuously from the wrist around the knuckles.
static func _ring(centre: Vector3, width: float, height: float, bend: float = 0.0, roll: float = 0.0) -> PackedVector3Array:
	var ring := PackedVector3Array()
	var frame := Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, bend)
	for i in 12:
		var a := TAU * i / 12.0
		var x := cos(a)
		var y := sin(a)
		var offset := Vector3(x * (1.0 + 0.27 * y * y) * width, y * (1.0 + 0.18 * x * x) * height, 0)
		ring.append((centre + frame * offset) * 0.001)
	return ring


static func _loft(tool: SurfaceTool, rings: Array) -> void:
	for i in range(rings.size() - 1):
		for j in 12:
			for k in [0, 1, 2, 2, 1, 3]:
				var row := i + (int(k) >> 1)
				var col := j + (int(k) & 1)
				tool.set_uv(Vector2(col / 12.0, float(row) / rings.size()))
				tool.add_vertex(rings[row][col % 12])


static func hand(side: float, gripping: bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lift := 6.0 if gripping else 0.0
	_loft(tool, [
		_ring(Vector3(0, -7, 60), 27, 25),
		_ring(Vector3(0, -5, 38), 30, 26),
		_ring(Vector3(-2 * side, -2, 21), 34, 26, 0, -side * 0.06),
		_ring(Vector3(0, 5 + lift, 4), 38, 21, 0, -side * 0.10),
		_ring(Vector3(0, 10 + lift, -16), 39, 17, 0, -side * 0.12),
		_ring(Vector3(0, 10 + lift, -28), 36, 11, 0, -side * 0.14),
		_ring(Vector3(0, 9 + lift, -31), 29, 0)])
	if not gripping:
		# The folded fingertips press into the palm, closing the grip channel.
		_loft(tool, [
			_ring(Vector3(0, -7, 17), 33, 17),
			_ring(Vector3(-3 * side, -7, -4), 39, 21),
			_ring(Vector3(-2 * side, -7, -19), 38, 22),
			_ring(Vector3(0, -6, -28), 32, 12)])
	# A shorter little finger drops below the index and middle knuckles.
	for i in 4:
		var x := (i - 1.5) * 19.0 * side
		var r := 11.2 - 0.45 * i
		var h := 22.5 + lift - i * i * 0.90
		var z := -32.0 + (i - 1.0) * (i - 1.0) * 1.8
		var curl := 6.0 if gripping else -6.0
		_loft(tool, [
			_ring(Vector3(x * 0.79, h - 7, 9), r * 0.70, 7),
			_ring(Vector3(x, h, z + 9), r, r),
			_ring(Vector3(x, h - 4, z), r, r + 1, -0.78),
			_ring(Vector3(x, 3, z - 5), r * 0.92, r, -1.42),
			_ring(Vector3(x, -14, z - 4), r, r, -1.78),
			_ring(Vector3(x, -22, z + 3), r, r, -2.55),
			_ring(Vector3(x * 0.96, -23, curl), r * 0.92, r * 0.86, -3.25),
			_ring(Vector3(x * 0.95, -18, curl + 7), 0, 0, -3.65)])
	# Opposed thumb sweeps beneath the index and middle fingers.
	_loft(tool, [
		_ring(Vector3(-20 * side, -5, 31), 10, 12),
		_ring(Vector3(-30 * side, -7, 15), 16, 17, -0.38),
		_ring(Vector3(-36 * side, -16, 1), 13, 16, -0.92),
		_ring(Vector3(-35 * side, -26, -15), 12, 12, -0.85, side * 0.78),
		_ring(Vector3(-23 * side, -32, -26), 11, 11, -1.14, side * 1.48),
		_ring(Vector3(-8 * side, -31, -31), 9, 10, -1.38, side * 1.62),
		_ring(Vector3(-2 * side, -30, -32), 0, 0, -1.38, side * 1.62)])
	tool.generate_normals()
	tool.index()
	return tool.commit()


## Save just the skin and bindings, before equipment is parented. Grip posing
## must never rotate the weapon or feed back into the next physics step.
static func remember(pivot: Node3D) -> void:
	var rest := {}
	for part: Node3D in pivot.get_children():
		rest[part] = part.transform
	pivot.set_meta("arm_rest", rest)
	pivot.set_meta("elbow_rest", pivot.get_meta("elbow_local"))


static func restore(pivot: Node3D) -> void:
	if not pivot.has_meta("gripping"):
		return
	var rest: Dictionary = pivot.get_meta("arm_rest")
	for part: Node3D in rest:
		part.transform = rest[part]
	pivot.set_meta("elbow_local", pivot.get_meta("elbow_rest"))
	pivot.remove_meta("gripping")
	if pivot.has_node("Wrist"):
		pivot.get_node("Wrist").hide()


## Local hand X is the channel across the curled fingers. Local +Z exits
## through the heel of the hand. Place the wrist there, then bend toward
## the elbow without letting the butt run down the inside of the forearm.
static func grip(pivot: Node3D, centre: Vector3, axis: Vector3, side: float, girth: float) -> void:
	var x := axis * side
	var toward := Vector3(1.0, -0.47, 0.32) if side > 0.0 else Vector3(-0.87, -0.75, 0.60)
	var heel := toward.slide(x)
	if heel.length_squared() < 0.04:
		heel = Vector3.DOWN.slide(x)
	heel = heel.normalized()
	fit(pivot, centre, Basis(x, heel.cross(x), heel), (heel + Vector3.BACK * 0.70).normalized(), girth)


## Keep the forearm, cuffs and elbow together when a weapon sets the palm pose.
static func fit(pivot: Node3D, centre: Vector3, palm: Basis, forearm_axis: Vector3, girth: float, joined := false) -> void:
	var inv := pivot.transform.affine_inverse()
	var orientation := inv.basis * palm
	var origin := inv * centre
	var hand: Node3D = pivot.get_meta("hand")
	hand.transform = Transform3D(orientation * (1.15 * girth), origin)
	var rest: Dictionary = pivot.get_meta("arm_rest")
	var elbow: Vector3 = pivot.get_meta("elbow_rest")
	var forearm: Transform3D = rest[pivot.get_node("Forearm")]
	var wrist := forearm * Vector3(0, 0.125, 0)
	var direction := inv.basis * forearm_axis
	var turn := Basis(Quaternion((elbow - wrist).normalized(), direction))
	if joined:
		var bridge := pivot.get_node_or_null("Wrist") as MeshInstance3D
		if bridge == null:
			bridge = MeshInstance3D.new()
			bridge.name = "Wrist"
			var mesh := SphereMesh.new()
			mesh.radius = 0.033 * girth
			mesh.height = 0.085 * girth
			mesh.radial_segments = 16
			mesh.rings = 8
			bridge.mesh = mesh
			bridge.material_override = (hand as MeshInstance3D).material_override
			bridge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pivot.add_child(bridge)
		bridge.transform = Transform3D(Basis(Quaternion(Vector3.UP, orientation.z.normalized())), origin + orientation.z * 0.061 * girth)
		bridge.show()
	var shift := origin + orientation.z * ((0.063 if joined else 0.067) * girth) - turn * wrist
	var pose := Transform3D(turn, shift)
	for part: Node3D in rest:
		if part != hand:
			part.transform = pose * (rest[part] as Transform3D)
	pivot.set_meta("elbow_local", pose * elbow)
	pivot.set_meta("gripping", true)
