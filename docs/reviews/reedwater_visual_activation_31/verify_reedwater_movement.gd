extends "res://docs/reviews/reedwater_visual_activation_31/verify_reedwater.gd"
## Observe production locomotion and shallow-water rules on the actual base rig.
## The existing controller prioritizes Walk over Swim and refuses deep water.

func visual_trial(key: String, enabled: bool) -> void:
	var water_route := key.get_file() in ["giant_beaver", "scelidosaurus", "stupendemys"]
	var start := station
	var destination: Vector3 = nav.ground(station + Vector3.FORWARD * 8)
	if water_route:
		var lane := shallow_lane()
		if not _check(lane.size() == 2, key + " natural traversable shallow-water lane"):
			return
		start = lane[0]
		destination = lane[1]
	_place(hero, nav.ground(start + Vector3.BACK * 45))
	var a = spawn(key, start)
	await _frames(20)
	_check(a._animal_pivot.get_child(0).scene_file_path == (Art.PILOT[key] if enabled else Catalog.glb_path_for(key)), key + " movement visual")
	_check(a._bite_player.current_animation == &"Idle", key + " idle animation")
	var origin: Vector3 = a.global_position
	a._roam_target = destination
	print("REEDWATER LANE ", key, " start=", start, " actual=", origin, " destination=", destination, " flags=", nav.contact_flags(origin))
	var moving := 0
	var shallow := 0
	var clips: Dictionary = {}
	for i in 100:
		await physics_frame
		if Vector2(a.velocity.x, a.velocity.z).length() > 0.3:
			var clip: String = str(a._bite_player.current_animation)
			clips[clip] = true
			if clip in ["Walk", "Run"]:
				moving += 1
			if (nav.contact_flags(a.global_position) & Terrain.SHALLOWS) != 0:
				shallow += 1
		if i == 35:
			eye(a, profiles[key].body_height_ref)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(out_dir.path_join(key.get_file() + "-movement.jpg"), 0.94)
	var distance: float = Vector2(a.global_position.x - origin.x, a.global_position.z - origin.z).length()
	a._roam_target = a.global_position
	await _frames(65)
	_check(moving > 0 and distance > 0.25, key + " real travel and locomotion clip")
	_check(a._bite_player.current_animation == &"Idle", key + " returns to idle after stop")
	if water_route:
		_check(shallow > 0, key + " moves in actual shallows")
		_check(a._bite_player.has_animation(&"Swim"), key + " original swim clip retained")
	print("REEDWATER MOVEMENT ", key, " distance=", distance, " moving_ticks=", moving, " shallow_ticks=", shallow, " clips=", clips)
	if water_route and "--review-swim" in OS.get_cmdline_user_args():
		await review_swim(a, key)
	a.queue_free()
	await _frames(3)

func shallow_lane() -> Array:
	var best: Array = []
	var best_score := -1
	for barrier: Dictionary in game.valley_layout.source.barriers:
		if str(barrier.kind) not in ["river", "lake"]: continue
		var line: PackedVector2Array = barrier.get("shore", barrier.get("line", PackedVector2Array()))
		if barrier.has("outline"):
			var shore: PackedVector2Array = barrier.get("shore", barrier.outline)
			line = shore.duplicate()
			if not line.is_empty(): line.append(line[0])
		for j in range(1, line.size()):
			var tangent := (line[j] - line[j - 1]).normalized()
			var normal := tangent.orthogonal()
			for t in range(1, 20):
				var center := line[j - 1].lerp(line[j], t * 0.05)
				for side in [-1.0, 1.0]:
					for offset in [0.0, 1.0, 2.0, 3.0, 4.0, 6.0, 8.0, 12.0, 16.0]:
						var xy: Vector2 = center + normal * side * (float(barrier.get("half_width_m", 0.0)) + offset)
						var end := xy + tangent * 4.0
						var a: Vector3 = nav.ground(Vector3(xy.x, 0, xy.y))
						var b: Vector3 = nav.ground(Vector3(end.x, 0, end.y))
						if (nav.contact_flags(a) & Terrain.SHALLOWS) == 0 or (nav.contact_flags(b) & Terrain.SHALLOWS) == 0:
							continue
						var score := 0
						var valid := true
						for along in 5:
							for across in [-1.5, -0.75, 0.0, 0.75, 1.5]:
								var sample_xy: Vector2 = xy + tangent * along + normal * across
								var flags: int = nav.contact_flags(nav.ground(Vector3(sample_xy.x, 0, sample_xy.y)))
								if (flags & Terrain.SHALLOWS) != 0: score += 1
								if across == 0.0 and (flags & Terrain.SHALLOWS) == 0: valid = false
						if valid and score > best_score and nav.can_traverse(a, b) and game.world_node.footprint_obstruction(a, 1.5).is_empty():
							best = [a, b]
							best_score = score
							if score == 25: return best
	return best

# The production controller chooses Walk when present and blocks deep water.
# Review the retained Swim source clip on the same mounted rig separately.
func review_swim(a, key: String) -> void:
	a.set_physics_process(false)
	var player: AnimationPlayer = a._bite_player
	if not _check(player.has_animation(&"Swim"), key + " swim source clip"):
		return
	var rig := a._animal_pivot.find_child("Skeleton3D", true, false) as Skeleton3D
	if not _check(rig != null, key + " swim skeleton"):
		return
	player.play(&"Swim")
	player.seek(0.0, true)
	var initial: Array[Transform3D] = []
	for i in rig.get_bone_count(): initial.append(rig.get_bone_pose(i))
	var seconds := player.get_animation(&"Swim").length
	player.seek(seconds * 0.5, true)
	var changes := 0
	for i in rig.get_bone_count():
		if not rig.get_bone_pose(i).is_equal_approx(initial[i]): changes += 1
	_check(seconds > 0.0 and changes > 0, key + " swim clip changes the visible pose")
	eye(a, profiles[key].body_height_ref)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out_dir.path_join(key.get_file() + "-swim-clip.jpg"), 0.94)
	print("REEDWATER SWIM CLIP ", key, " seconds=", seconds, " changed_bones=", changes, " preview_only=true")
