extends "res://docs/reviews/reedwater_remaining_31/verify.gd"
## Capture the actual mounted visual under the ordinary selector or rollback.
func visual_trial(key: String, enabled: bool) -> void:
	_place(hero, nav.ground(station + Vector3.BACK * 45))
	var a = spawn(key, station)
	await _frames(18)
	_check(a._animal_pivot.get_child(0).scene_file_path == (Art.PILOT[key] if enabled else Catalog.glb_path_for(key)), key + " capture route")
	eye(a, profiles[key].body_height_ref)
	await RenderingServer.frame_post_draw
	var suffix := "-actual.jpg" if enabled else "-legacy.jpg"
	var result := root.get_texture().get_image().save_jpg(out_dir.path_join(key.get_file() + suffix), 0.9)
	_check(result == OK, key + " capture saved")
	print("REEDWATER CAPTURE ", key, " path=", a._animal_pivot.get_child(0).scene_file_path)
	a.queue_free()
	await _frames(3)
