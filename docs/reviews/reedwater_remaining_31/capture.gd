extends "res://docs/reviews/reedwater_remaining_31/movement.gd"
## Capture the actual mounted visual under the ordinary selector or rollback.
func visual_trial(key: String, enabled: bool) -> void:
	var id := key.get_file()
	var at := station
	if id in Routes.FISH or id in ["champsosaurus", "north_american_river_otter", "painted_turtle"]:
		var lane := shallow_lane()
		if not _check(lane.size() == 2, key + " capture shallow lane"): return
		at = lane[0]
	_place(hero, nav.ground(at + Vector3.BACK * 45))
	var a = spawn(key, at)
	await _frames(18)
	_check(a._animal_pivot.get_child(0).scene_file_path == (Art.PILOT[key] if enabled else Catalog.glb_path_for(key)), key + " capture route")
	profiles[key].review_camera_extent = float(profiles[key].body_height_ref) * 1.05
	eye(a, profiles[key].body_height_ref)
	await RenderingServer.frame_post_draw
	var suffix := "-actual.jpg" if enabled else "-legacy.jpg"
	var result := root.get_texture().get_image().save_jpg(out_dir.path_join(id + suffix), 0.9)
	_check(result == OK, key + " capture saved")
	print("REEDWATER CAPTURE ", key, " path=", a._animal_pivot.get_child(0).scene_file_path)
	a.queue_free()
	await _frames(3)
