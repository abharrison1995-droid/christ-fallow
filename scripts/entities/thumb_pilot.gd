extends Node3D

var skeleton: Skeleton3D
var tone: Color

func prepare(color: Color) -> void:
	tone = color
	var rig := (load("res://assets/pilot/fp_arms_25k_thumb_fix_q16.glb") as PackedScene).instantiate()
	add_child(rig)
	skeleton = rig.find_children("*", "Skeleton3D", true, false)[0]
	var player: AnimationPlayer = rig.find_children("*", "AnimationPlayer", true, false)[0]
	var clip := player.get_animation("Pose_Fist_Closed")
	for track in clip.get_track_count():
		var index := skeleton.find_bone(clip.track_get_path(track).get_concatenated_subnames())
		if index >= 0 and clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			skeleton.set_bone_pose_rotation(index, clip.rotation_track_interpolate(track, 0.0))
	# Give the upper arm the same variable span as the P8 shoulder bridge.
	# Keep this scale out of the forearm and fingers on this instance.
	for suffix in [".L", ".R"]:
		skeleton.set_bone_parent(skeleton.find_bone("LowerArm" + suffix), -1)
	for mesh in rig.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.visible = not mesh.name.begins_with("StoneAgeWrap")
		print("ARM ", mesh.name, " visible ", mesh.visible)
		for i in mesh.mesh.get_surface_count():
			var mat := StandardMaterial3D.new()
			mat.roughness = 0.88
			mat.disable_receive_shadows = true
			mat.vertex_color_use_as_albedo = true
			mat.albedo_color = color
			match mesh.mesh.surface_get_material(i).resource_name:
				"Mat_Nail": mat.albedo_color = color.lightened(0.2)
				"Mat_SkinShade": mat.albedo_color = color.darkened(0.24)
			mesh.set_surface_override_material(i, mat)

func place(bone: String, point: Vector3, axis: Vector3, dorsal: Vector3) -> void:
	var y := axis.normalized()
	var z := dorsal.slide(y).normalized()
	skeleton.set_bone_global_pose(skeleton.find_bone(bone), Transform3D(Basis(y.cross(z), y, z), point))

func sync(vm, enabled: bool) -> void:
	visible = enabled
	for right in [false, true]:
		var pivot: Node3D = vm._right_pivot if right else vm._left_pivot
		var upper: Node3D = vm._right_upper if right else vm._left_upper
		upper.visible = not enabled
		for part in ["Forearm", "Elbow", "Fist"]:
			pivot.get_node(part).visible = not enabled
		if not enabled:
			continue
		var suffix := ".R" if right else ".L"
		var elbow: Vector3 = vm.elbow_position(right)
		var wrist := pivot.position
		var shoulder: Vector3 = vm._SHOULDER_RIGHT if right else vm._SHOULDER_LEFT
		var dorsal := pivot.basis * Vector3(0.32 if right else -0.32, 0.94, 0)
		var fore_axis := (wrist - elbow).normalized()
		var twist: float = vm.forearm_twist_rad(right) if vm.has_method("forearm_twist_rad") else 0.0
		var fore_dorsal := dorsal.rotated(fore_axis, twist * 0.55) if absf(twist) > 0.001 else dorsal
		place("UpperArm" + suffix, shoulder, elbow - shoulder, dorsal)
		skeleton.set_bone_pose_scale(skeleton.find_bone("UpperArm" + suffix), Vector3(1, shoulder.distance_to(elbow) / 0.31, 1))
		place("LowerArm" + suffix, elbow, wrist - elbow, fore_dorsal)
		skeleton.set_bone_pose_rotation(skeleton.find_bone("ForearmTwist" + suffix), Quaternion.IDENTITY)
		place("Hand" + suffix, wrist, wrist - elbow, fore_dorsal)
