extends "res://docs/reviews/reedwater_remaining_31/verify.gd"
## Real ground/shallow movement and separate, explicitly paused source-clip review.
func visual_trial(key: String, enabled: bool) -> void:
	var id := key.get_file()
	var water := id in Routes.FISH or id in ["champsosaurus", "north_american_river_otter", "painted_turtle"]
	var start := station
	var destination: Vector3 = nav.ground(station + Vector3.FORWARD * 8)
	if water:
		var lane := shallow_lane()
		if not _check(lane.size() == 2, key + " natural shallow lane"): return
		start = lane[0]
		destination = lane[1]
	_place(hero, nav.ground(start + Vector3.BACK * 45))
	var a = spawn(key, start)
	await _frames(20)
	_check(a._animal_pivot.get_child(0).scene_file_path == (Art.PILOT[key] if enabled else Catalog.glb_path_for(key)), key + " movement model")
	_check(a.flight == null and not a._nests_in_wild, key + " unchanged regional controller")
	_check(a._bite_player.current_animation == &"Idle", key + " idle")
	var origin: Vector3 = a.global_position
	a._roam_target = destination
	var moving := 0
	var shallows := 0
	var clips := {}
	# Stop before running past the sampled shallow segment.
	for tick in 45:
		await physics_frame
		if Vector2(a.velocity.x, a.velocity.z).length() > 0.3:
			var clip := str(a._bite_player.current_animation)
			clips[clip] = true
			if clip in ["Walk", "Run", "Swim"]:
				moving += 1
				if (nav.contact_flags(a.global_position) & Terrain.SHALLOWS) != 0: shallows += 1
	var distance := Vector2(a.global_position.x - origin.x, a.global_position.z - origin.z).length()
	a._roam_target = a.global_position
	await _frames(65)
	_check(moving > 0 and distance > 0.25, key + " live travel and locomotion")
	_check(a._bite_player.current_animation == &"Idle", key + " stopped idle")
	if water: _check(shallows > 0, key + " real shallow travel")
	if id in Routes.FISH: _check(clips.has("Swim"), key + " actual Swim clip during terrain motion")
	print("REEDWATER MOVEMENT ", key, " distance=", distance, " moving_ticks=", moving, " shallow_ticks=", shallows, " clips=", clips, " flight=", a.flight != null)
	# Preview source clips only. These are not live flight or deep-water motion.
	if enabled and "--source-poses" in OS.get_cmdline_user_args():
		a.set_physics_process(false)
		var player: AnimationPlayer = a._bite_player
		var rig := a._animal_pivot.find_child("Skeleton3D", true, false) as Skeleton3D
		for name in ["Swim", "Takeoff", "Dive", "Glide", "Filter", "Skim"]:
			if not player.has_animation(name): continue
			player.play(name)
			player.seek(0.0, true)
			var initial: Array[Transform3D] = []
			for i in rig.get_bone_count(): initial.append(rig.get_bone_pose(i))
			var seconds := player.get_animation(name).length
			player.seek(seconds * 0.5, true)
			var changes := 0
			for i in rig.get_bone_count():
				if not rig.get_bone_pose(i).is_equal_approx(initial[i]): changes += 1
			_check(seconds > 0 and changes > 0, key + " source pose " + name)
			print("REEDWATER SOURCE POSE ", key, " clip=", name, " seconds=", seconds, " changed_bones=", changes, " preview_only=true")
			if "--review-images" in OS.get_cmdline_user_args():
				eye(a, profiles[key].body_height_ref)
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg(out_dir.path_join(id + "-" + name + "-preview.jpg"), 0.86)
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
