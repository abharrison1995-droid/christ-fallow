extends RefCounted
## Shared geometry for the Hunting Bow on the world rig and the camera viewmodel.
## The arrow is the shipped Hand.R shaft. Its feathered end is the nock.
const LIMB_TIP := Vector3(0.079, 0.66, 0.0)
const REST_NOCK := Vector3(0.079, 0.0, 0.0)
const ARROW_REST := Vector3(0.0, 0.072, -0.065)
const ARROW_NOCK := Vector3(0.0, -0.345, 0.0)
const ARROW_TIP := Vector3(0.0, 0.58, 0.0)
const FULL_DRAW_SECONDS := 0.46
const MINIMUM_DRAW_SECONDS := 0.20
const RECOIL_SECONDS := 0.22

static var _fiber: CylinderMesh


static func bow_basis(forward: Vector3, up: Vector3) -> Basis:
	var back := -forward.normalized()
	var limb := up.slide(back).normalized()
	if limb.length_squared() < 0.01:
		limb = Vector3.BACK.slide(back).normalized()
	return Basis(back, limb, back.cross(limb).normalized())


static func arrow_basis(forward: Vector3, up: Vector3) -> Basis:
	var bow := bow_basis(forward, up)
	return Basis(bow.z, -bow.x, -bow.y)


static func set_string(bow: Node3D, nock: Vector3) -> void:
	if _fiber == null:
		_fiber = CylinderMesh.new()
		_fiber.top_radius = 0.005
		_fiber.bottom_radius = 0.005
		_fiber.height = 1.0
		_fiber.radial_segments = 5
		_fiber.rings = 0
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("aa936c")
		material.roughness = 1.0
		_fiber.material = material
	bow.set_meta("nock", nock)
	for side: int in [-1, 1]:
		var label := "StringLower" if side < 0 else "StringUpper"
		var strand := bow.get_node_or_null(label) as MeshInstance3D
		if strand == null:
			strand = MeshInstance3D.new()
			strand.name = label
			strand.mesh = _fiber
			strand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bow.add_child(strand)
		var tip := Vector3(LIMB_TIP.x, LIMB_TIP.y * side, LIMB_TIP.z)
		var segment := tip - nock
		strand.transform = Transform3D(Basis(Quaternion(Vector3.UP, segment.normalized())) * Basis.from_scale(
			Vector3(1.0, segment.length(), 1.0)), nock.lerp(tip, 0.5))
