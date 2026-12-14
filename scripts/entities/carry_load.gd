extends RefCounted
## Job 34: a villager's cargo shows in their arms between the work site and the drop-off. The load is a small
## procedural bundle held in front of the chest, where the CARRY_HEAVY pose brings both forearms. Meshes and
## materials are shared by every carrier; one node per carrier is added or swapped only when the cargo changes.

const NODE := "CarryLoad"
## In the unit's own space: the body faces -Z. Height and reach match the CARRY_HEAVY forearms of an adult.
const HOLD := Vector3(0.0, 0.98, -0.34)
const CHILD_SCALE := 0.7

static var _meshes: Dictionary = {}


## The bundle kind for a resource key, or "" when nothing is carried.
static func kind_for(carry_type: String, amount: float) -> String:
	if amount <= 0.0 or carry_type.is_empty():
		return ""
	match carry_type:
		"wood":
			return "wood"
		"stone", "flint", "obsidian", "clay", "ochre":
			return "stone"
		"food":
			return "food"
	return "bundle"


## Adds, swaps or removes the carried bundle to match the unit's cargo. Mounted, dead and hidden units carry none.
static func sync(unit: Node3D, carry_type: String, amount: float, shown: bool, is_child: bool) -> void:
	var want := kind_for(carry_type, amount) if shown else ""
	var current := unit.get_node_or_null(NODE) as Node3D
	if current != null and str(current.get_meta("carry_kind", "")) == want:
		return
	if current != null:
		unit.remove_child(current)
		current.queue_free()
	if want.is_empty():
		return
	var load_root := build(want)
	load_root.position = HOLD * (CHILD_SCALE if is_child else 1.0)
	if is_child:
		load_root.scale = Vector3.ONE * CHILD_SCALE
	unit.add_child(load_root)


## A fresh bundle node of one kind, sharing the cached meshes.
static func build(kind: String) -> Node3D:
	var root := Node3D.new()
	root.name = NODE
	root.set_meta("carry_kind", kind)
	for part: Array in _parts(kind):
		var piece := MeshInstance3D.new()
		piece.mesh = part[0]
		piece.position = part[1]
		piece.rotation_degrees = part[2]
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(piece)
	return root


## [mesh, position, rotation in degrees] for each piece of a bundle.
static func _parts(kind: String) -> Array:
	match kind:
		"wood":
			var log := _mesh("log")
			return [
				[log, Vector3(0.0, -0.04, 0.0), Vector3(0, 0, 90)], [log, Vector3(0.0, -0.04, -0.1), Vector3(0, 6, 90)],
				[log, Vector3(0.0, 0.05, -0.05), Vector3(0, -5, 90)], [log, Vector3(0.0, -0.04, 0.1), Vector3(0, -4, 90)],
			]
		"stone":
			var lump := _mesh("stone")
			return [
				[lump, Vector3(-0.09, -0.02, 0.0), Vector3(0, 20, 0)], [lump, Vector3(0.1, -0.03, 0.04), Vector3(0, 70, 10)],
				[lump, Vector3(0.0, 0.07, -0.02), Vector3(10, 140, 0)],
			]
		"food":
			var berry := _mesh("berry")
			return [
				[_mesh("basket"), Vector3(0.0, -0.06, 0.0), Vector3.ZERO],
				[berry, Vector3(-0.06, 0.05, 0.02), Vector3.ZERO], [berry, Vector3(0.05, 0.05, -0.03), Vector3.ZERO],
				[berry, Vector3(0.0, 0.07, 0.05), Vector3.ZERO],
			]
	return [[_mesh("bundle"), Vector3.ZERO, Vector3(0, 0, 4)], [_mesh("cord"), Vector3(0.0, 0.0, 0.0), Vector3.ZERO]]


static func _mesh(id: String) -> Mesh:
	if _meshes.has(id):
		return _meshes[id]
	var mesh: PrimitiveMesh
	match id:
		"log":
			var rod := CylinderMesh.new()
			rod.top_radius = 0.045
			rod.bottom_radius = 0.055
			rod.height = 0.68
			rod.radial_segments = 6
			rod.rings = 1
			mesh = rod
			mesh.material = _material(Color(0.42, 0.29, 0.17))
		"stone":
			var lump := SphereMesh.new()
			lump.radius = 0.1
			lump.height = 0.15
			lump.radial_segments = 6
			lump.rings = 3
			mesh = lump
			mesh.material = _material(Color(0.58, 0.57, 0.53))
		"basket":
			var basket := CylinderMesh.new()
			basket.top_radius = 0.17
			basket.bottom_radius = 0.13
			basket.height = 0.16
			basket.radial_segments = 8
			basket.rings = 1
			mesh = basket
			mesh.material = _material(Color(0.62, 0.48, 0.28))
		"berry":
			var berry := SphereMesh.new()
			berry.radius = 0.05
			berry.height = 0.1
			berry.radial_segments = 6
			berry.rings = 3
			mesh = berry
			mesh.material = _material(Color(0.55, 0.12, 0.14))
		"bundle":
			var box := BoxMesh.new()
			box.size = Vector3(0.36, 0.16, 0.22)
			mesh = box
			mesh.material = _material(Color(0.66, 0.56, 0.42))
		_:
			var cord := BoxMesh.new()
			cord.size = Vector3(0.04, 0.17, 0.23)
			mesh = cord
			mesh.material = _material(Color(0.30, 0.21, 0.13))
	_meshes[id] = mesh
	return mesh


static func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	return mat
