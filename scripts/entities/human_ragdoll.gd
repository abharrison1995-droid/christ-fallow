extends RefCounted
## Runtime human corpse rig from the world-only S4 spike.

const FULL_DETAIL_METRES := 25.0
const WORLD_MASK := 1
# Bone -> [tail bone or upward cap, rest radius, mass].
const BONES := {
	"Hips": ["Spine", 0.13, 9.0], "Spine": ["Chest", 0.13, 8.0], "Chest": ["Neck", 0.14, 9.0],
	"Head": ["", 0.11, 4.0],
	"UpperArm.L": ["LowerArm.L", 0.055, 2.5], "LowerArm.L": ["Hand.L", 0.05, 1.8],
	"UpperArm.R": ["LowerArm.R", 0.055, 2.5], "LowerArm.R": ["Hand.R", 0.05, 1.8],
	"UpperLeg.L": ["LowerLeg.L", 0.075, 6.0], "LowerLeg.L": ["Foot.L", 0.06, 3.5],
	"UpperLeg.R": ["LowerLeg.R", 0.075, 6.0], "LowerLeg.R": ["Foot.R", 0.06, 3.5],
}

static var _last_build_frame := -1
static var _cam_cache_frame := -1
static var _cached_camera: Camera3D


static func _current_camera(node: Node3D) -> Camera3D:
	var frame := Engine.get_physics_frames()
	if frame != _cam_cache_frame:
		_cam_cache_frame = frame
		var vp := node.get_viewport()
		_cached_camera = vp.get_camera_3d() if vp != null else null
	return _cached_camera if is_instance_valid(_cached_camera) else null


static func focus_distance_squared(node: Node3D, leader: Node3D) -> float:
	var pos := node.global_position
	var best := INF
	var camera := _current_camera(node)
	if camera != null:
		best = pos.distance_squared_to(camera.global_position)
	if leader != null and is_instance_valid(leader):
		best = minf(best, pos.distance_squared_to(leader.global_position))
	return best


static func is_near_detail_source(unit: Node3D, leader: Node3D) -> bool:
	var range_squared := FULL_DETAIL_METRES * FULL_DETAIL_METRES
	var pos := unit.global_position
	if leader != null and pos.distance_squared_to(leader.global_position) <= range_squared:
		return true
	var camera := _current_camera(unit)
	return camera != null and pos.distance_squared_to(camera.global_position) <= range_squared


static func request_build_slot() -> bool:
	var frame := Engine.get_physics_frames()
	if _last_build_frame == frame:
		return false
	_last_build_frame = frame
	return true


static func start(skeleton: Skeleton3D, direction: Vector3, struck_bone: String) -> PhysicalBoneSimulator3D:
	for bone_name in BONES:
		var tail_name: String = BONES[bone_name][0]
		if skeleton.find_bone(bone_name) < 0 or (not tail_name.is_empty() and skeleton.find_bone(tail_name) < 0):
			return null

	var simulator := PhysicalBoneSimulator3D.new()
	simulator.name = "Ragdoll"
	skeleton.add_child(simulator)
	var physics_bones := {}
	var transforms := {}
	var skeleton_basis := skeleton.global_basis
	var width_scale := maxf(skeleton_basis.x.length(), skeleton_basis.z.length())
	for bone_name: String in BONES:
		var spec: Array = BONES[bone_name]
		var bone := skeleton.find_bone(bone_name)
		var rest := skeleton.get_bone_global_rest(bone)
		var head := rest.origin
		var tail: Vector3 = head + Vector3.UP * 0.22 if spec[0] == "" else \
			skeleton.get_bone_global_rest(skeleton.find_bone(spec[0])).origin

		var body := PhysicalBone3D.new()
		body.name = "PB_" + bone_name
		body.bone_name = bone_name
		body.mass = spec[2]
		body.collision_layer = 0
		body.collision_mask = WORLD_MASK
		body.linear_damp = 0.1
		body.angular_damp = 0.8
		body.top_level = true

		var shape := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = float(spec[1]) * width_scale
		capsule.height = maxf((skeleton_basis * (tail - head)).length(), capsule.radius * 2.0 + 0.01)
		shape.shape = capsule
		body.add_child(shape)

		var offset := rest.affine_inverse() * ((head + tail) * 0.5)
		var axis := (rest.basis.inverse() * (tail - head)).normalized()
		var basis := Basis(Quaternion(Vector3.UP, axis))
		body.body_offset = Transform3D(basis, offset)
		body.joint_offset = Transform3D(Basis.IDENTITY, basis.inverse() * -offset)
		simulator.add_child(body)
		_set_joint(body, bone_name)
		physics_bones[bone_name] = body
		var pose := skeleton.global_transform * skeleton.get_bone_global_pose(bone) * body.body_offset
		transforms[bone_name] = pose.orthonormalized()

	simulator.physical_bones_start_simulation()
	for bone_name in physics_bones:
		var body: PhysicalBone3D = physics_bones[bone_name]
		body.global_transform = transforms[bone_name]
		PhysicsServer3D.body_set_state(body.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, transforms[bone_name])
	var impulse := direction + Vector3.UP * 0.25
	(physics_bones.get(struck_bone, physics_bones["Chest"]) as PhysicalBone3D).apply_central_impulse(impulse * 9.0)
	(physics_bones["Chest"] as PhysicalBone3D).apply_central_impulse(impulse * 14.0)
	return simulator


static func _set_joint(body: PhysicalBone3D, bone_name: String) -> void:
	if bone_name.begins_with("Lower"):
		body.joint_type = PhysicalBone3D.JOINT_TYPE_HINGE
		body.set("joint_constraints/angular_limit_enabled", true)
		body.set("joint_constraints/angular_limit_upper", 5.0)
		body.set("joint_constraints/angular_limit_lower", -120.0)
	elif bone_name != "Hips":
		body.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
		body.set("joint_constraints/swing_span", 55.0 if bone_name.begins_with("Upper") else 30.0)
		body.set("joint_constraints/twist_span", 25.0)
