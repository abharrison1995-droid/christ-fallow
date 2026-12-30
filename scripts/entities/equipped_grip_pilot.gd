extends "res://scripts/entities/thumb_pilot.gd"
## Opt-in visual fit of the approved articulated hand rig to the final
## rendered grip markers. Physics, the visible weapon and the original
## procedural pivot are never driven by this skin.
const HAFT_CENTRE := Vector3(0.0, 0.077, -0.028)
const SHIELD_CENTRE := Vector3(0.0, 0.074, -0.027)
var animation: AnimationPlayer
var arms := {}
var hidden := {}
var moved_cuffs := {}
var active_sides := {}
var channel_offsets := {}


func prepare_equipped(color: Color, skin_material: StandardMaterial3D) -> void:
	prepare(color)
	animation = find_children("*", "AnimationPlayer", true, false)[0]
	for side in [".L", ".R"]:
		# The source pilot already separates upper and lower spans. The hand
		# likewise owns a separate transform so arm stretch cannot skew fingers.
		skeleton.set_bone_parent(skeleton.find_bone("Hand" + side), -1)
		var mesh_name: String = "FirstPersonArm_" + side.right(1)
		arms[side] = find_child(mesh_name, true, false)
		if is_instance_valid(arms[side]):
			arms[side].hide()
			# Keep the same skin grain and lighting as the rest of the
			# viewmodel. Preserve authored nail/shade and vertex colours.
			var mesh: MeshInstance3D = arms[side]
			for i in mesh.mesh.get_surface_count():
				var mat: StandardMaterial3D = mesh.get_surface_override_material(i)
				if mat != null and str(mesh.mesh.surface_get_material(i).resource_name) != "Mat_Nail":
					mat.albedo_texture = skin_material.albedo_texture
					mat.texture_filter = skin_material.texture_filter
					mat.specular_mode = skin_material.specular_mode


func restore_original() -> void:
	for node: Node3D in moved_cuffs:
		if is_instance_valid(node):
			node.transform = moved_cuffs[node]
	moved_cuffs.clear()
	for node: Node3D in hidden:
		if is_instance_valid(node):
			node.visible = hidden[node]
	hidden.clear()
	active_sides.clear()
	for mesh in arms.values():
		if is_instance_valid(mesh):
			mesh.hide()
	visible = false


func _conceal(node: Node3D) -> void:
	if is_instance_valid(node):
		hidden[node] = node.visible
		node.hide()


func _fingers(side: String, clip_name: String) -> void:
	var clip := animation.get_animation(clip_name)
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var name := str(clip.track_get_path(track).get_concatenated_subnames())
		if not name.ends_with(side) or not name.begins_with("Index") and not name.begins_with("Middle") and not name.begins_with("Ring") and not name.begins_with("Pinky") and not name.begins_with("Thumb"):
			continue
		var index := skeleton.find_bone(name)
		if index >= 0:
			skeleton.set_bone_pose_rotation(index, clip.rotation_track_interpolate(track, 0.0))


func _span(name: String, start: Vector3, finish: Vector3, dorsal: Vector3, length: float, girth: float) -> void:
	var y := start.direction_to(finish)
	var z := dorsal.slide(y).normalized()
	if z.length_squared() < 0.001:
		z = Vector3.UP.slide(y).normalized()
	if z.length_squared() < 0.001:
		z = Vector3.RIGHT.slide(y).normalized()
	skeleton.set_bone_global_pose(skeleton.find_bone(name), Transform3D(Basis(y.cross(z) * girth, y * (start.distance_to(finish) / length), z * girth), start))


func _follow_cuffs(pivot: Node3D, elbow: Vector3, wrist: Vector3, dorsal: Vector3) -> void:
	var forearm := pivot.get_node("Forearm") as Node3D
	var old_wrist: Vector3 = pivot.transform * (forearm.transform * Vector3(0, 0.125, 0))
	var old_axis := old_wrist - elbow
	var axis := elbow.direction_to(wrist)
	var z := dorsal.slide(axis).normalized()
	if z.length_squared() < 0.001:
		z = Vector3.UP.slide(axis).normalized()
	if z.length_squared() < 0.001:
		return
	var inv := pivot.transform.affine_inverse()
	for name in ["WristCuff", "Binding1", "Binding2"]:
		var cuff := pivot.get_node_or_null(name) as Node3D
		if cuff == null:
			continue
		moved_cuffs[cuff] = cuff.transform
		var old := pivot.transform * cuff.transform
		var fraction := clampf((old.origin - elbow).dot(old_axis) / maxf(old_axis.length_squared(), 0.001), 0.0, 1.0)
		# The approved arm is slimmer at the wrist than the procedural
		# proxy. Keep the same leather width/material but seat its radius.
		var size := old.basis.get_scale()
		var fitted := Basis(axis.cross(z) * size.x * 0.84, axis * size.y, z * size.z * 0.84)
		cuff.transform = inv * Transform3D(fitted, elbow.lerp(wrist, fraction))


func sync_equipped(vm, enabled: bool) -> void:
	restore_original()
	if not enabled:
		return
	for right in [false, true]:
		var side := ".R" if right else ".L"
		var pivot: Node3D = vm._right_pivot if right else vm._left_pivot
		var upper: Node3D = vm._right_upper if right else vm._left_upper
		var hand := pivot.get_node_or_null("HandGrip") as Node3D
		if not is_instance_valid(hand) or not pivot.has_meta("gripping") or not is_instance_valid(arms.get(side)):
			continue
		var palm := pivot.transform * hand.transform
		var basis := palm.basis.orthonormalized()
		var shield: bool = not right and vm._shield_handle != Vector3.ZERO and is_instance_valid(vm._offhand_mount) and vm._offhand_mount.visible
		var centre := SHIELD_CENTRE if shield else HAFT_CENTRE
		var girth: float = vm._girth
		var hand_basis := Basis(basis.x, -basis.z, basis.y) * (girth * 1.06)
		var wrist := palm.origin - hand_basis * centre
		var elbow: Vector3 = vm.elbow_position(right)
		var shoulder: Vector3 = vm._SHOULDER_RIGHT if right else vm._SHOULDER_LEFT
		if not wrist.is_finite() or not elbow.is_finite() or elbow.distance_to(wrist) < 0.05:
			continue
		_fingers(side, "Pose_Shield_Grip" if shield else "Pose_Weapon_Haft_Grip")
		_span("UpperArm" + side, shoulder, elbow, basis.y, 0.310838, girth)
		_span("LowerArm" + side, elbow, wrist, basis.y, 0.255063, girth)
		skeleton.set_bone_pose_rotation(skeleton.find_bone("ForearmTwist" + side), Quaternion.IDENTITY)
		skeleton.set_bone_global_pose(skeleton.find_bone("Hand" + side), Transform3D(hand_basis, wrist))
		channel_offsets[side] = centre
		active_sides[side] = palm.origin
		_follow_cuffs(pivot, elbow, wrist, basis.y)
		for name in ["Forearm", "Elbow", "HandGrip", "Wrist"]:
			_conceal(pivot.get_node_or_null(name))
		_conceal(upper)
		arms[side].show()
	visible = not active_sides.is_empty()
	skeleton.force_update_all_bone_transforms()
