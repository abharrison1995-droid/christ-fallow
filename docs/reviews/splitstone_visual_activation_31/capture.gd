extends "res://docs/reviews/splitstone_visual_activation_31/verify.gd"
## Capture the mounted, posed base mesh in the actual campaign.

func visual_trial(key: String, enabled: bool) -> void:
	var a = spawn(key, station)
	await _frames(18)
	var model: Node3D = a._animal_pivot.get_child(0)
	_check(model.scene_file_path == (Art.PILOT[key] if enabled else Catalog.glb_path_for(key)), key + " capture route")
	_check(a._contact == null, key + " capture base without contact overlay")
	var bounds := AABB()
	var found := false
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.skin == null or not mesh.is_visible_in_tree(): continue
		var posed := mesh.bake_mesh_from_current_skeleton_pose()
		var box: AABB = mesh.global_transform * posed.get_aabb()
		bounds = bounds.merge(box) if found else box
		found = true
	if _check(found, key + " visible posed mesh"):
		var extent := maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z)) * 0.72
		cam.global_position = bounds.get_center() + Vector3(1.65, 0.65, -0.75) * extent
		cam.look_at(bounds.get_center())
		cam.make_current()
		await RenderingServer.frame_post_draw
		var suffix := "-actual.jpg" if enabled else "-legacy.jpg"
		var result := root.get_texture().get_image().save_jpg(out_dir.path_join(key.get_file() + suffix), 0.88)
		_check(result == OK, key + " capture saved")
		print("SPLITSTONE CAPTURE ", key, " path=", model.scene_file_path, " bounds=", bounds)
	a.queue_free()
	await _frames(3)
