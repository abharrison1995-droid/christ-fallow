extends RefCounted
## Job 34: a villager's cargo shows in their arms between the work site and the drop-off. The load is a small
## procedural bundle held in front of the chest, where the CARRY_HEAVY pose brings both forearms. Meshes and
## materials are shared by every carrier; one node per carrier is added or swapped only when the cargo changes.

const NODE := "CarryLoad"
## In the unit's own space: the body faces -Z. Height and reach match the CARRY_HEAVY forearms of an adult.
const HOLD := Vector3(0.0, 0.98, -0.34)
const CHILD_SCALE := 0.7
## The A3 one-shots, played as village emotes while the unit stands still: [emote, seconds, frame the load changes
## hands]. SetBundleDown lets go at 0.6 s and PickUpBundle takes hold at 0.4 s, both about 0.18 m off the ground.
const SET_DOWN := "SET_BUNDLE_DOWN"
const PICK_UP := "PICK_UP_BUNDLE"
const HANDLING := {SET_DOWN: [1.2, 0.6], PICK_UP: [1.0, 0.4]}
## From the midpoint of the Hand bones to the bundle's centre; in CarryBundleIdle that midpoint is 5.6 cm behind HOLD.
const HAND_TO_LOAD := Vector3(0.0, 0.0, -0.056)
## On the ground at the right knee of a villager sitting at the hearth with cargo still to deliver.
const REST_SPOT := Vector3(0.48, 0.1, -0.12)

static var _meshes: Dictionary = {}


## Starts setting the cargo down or picking it up. The unit's routine holds it still until handling() ends.
static func begin(unit: Node, emote: String, carry_type: String) -> void:
	if float(unit.village_emote_seconds) > 0.0 and not HANDLING.has(str(unit.village_emote)):
		return # a mourn, war cry or child carry keeps its own emote
	unit.village_emote = emote
	unit.village_emote_seconds = float(HANDLING[emote][0])
	unit._handled_load = carry_type


## The handling emote in progress, or "".
static func handling(unit: Node) -> String:
	var emote := str(unit.village_emote)
	return emote if HANDLING.has(emote) and float(unit.village_emote_seconds) > 0.0 else ""


## [carry type, amount] to show this frame: while handling, the load is in the hands only on its side of the
## hand-over frame.
static func shown_cargo(unit: Node) -> Array:
	var emote := handling(unit)
	if emote.is_empty():
		return [str(unit._carry_type), float(unit._carry_amount)]
	var elapsed := float(HANDLING[emote][0]) - float(unit.village_emote_seconds)
	var in_hands := elapsed < float(HANDLING[emote][1]) if emote == SET_DOWN else elapsed >= float(HANDLING[emote][1])
	return [str(unit._handled_load), 1.0 if in_hands else 0.0]


## Moves the bundle with the hands during a handling clip, to the ground beside a villager resting at the hearth,
## or back to HOLD.
static func follow_hands(unit: Node3D, skeleton: Skeleton3D, is_child: bool, resting: bool = false) -> void:
	var load_root := unit.get_node_or_null(NODE) as Node3D
	if load_root == null:
		return
	var scale := CHILD_SCALE if is_child else 1.0
	if handling(unit).is_empty() or skeleton == null:
		load_root.position = (REST_SPOT if resting else HOLD) * scale
		return
	var left := skeleton.find_bone("Hand.L")
	var right := skeleton.find_bone("Hand.R")
	if left < 0 or right < 0:
		return
	var hands := (skeleton.get_bone_global_pose(left).origin + skeleton.get_bone_global_pose(right).origin) * 0.5
	load_root.position = unit.to_local(skeleton.global_transform * hands) + HAND_TO_LOAD * scale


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
