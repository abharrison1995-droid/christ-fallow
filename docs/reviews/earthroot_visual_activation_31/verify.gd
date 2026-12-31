extends "res://docs/reviews/reedwater_visual_activation_31/verify_reedwater_chase.gd"
const Routes = preload("res://docs/reviews/earthroot_visual_activation_31/routes.gd")

func _run() -> void:
	if not Harness.isolated_user_data() or FileAccess.file_exists("user://christ_fallow_save.json"):
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="): out_dir = arg.trim_prefix("--out-dir=")
	Spawns = load("res://scripts/systems/world_spawners.gd")
	Shot = load("res://scripts/entities/projectile_3d.gd")
	Sweep = load("res://scripts/entities/player_combat_sweep.gd")
	game = root.get_node("GameState")
	prefs = root.get_node("Preferences")
	game._placement_seed_rng.seed = 3719
	seed(3719)
	title = load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await process_frame
	if not await _new_game("Awaken in the Valley"):
		quit(1)
		return
	nav = game.get_overhaul_navigation()
	hero = game.get_faction_leader(0)
	station = _open_ground(hero.global_position)
	cam = Camera3D.new()
	game.world_node.add_child(cam)
	cam.make_current()
	game.hud_controller.hide()
	var selected: Array = Routes.ids()
	for id: String in selected:
		var only := "--er-only=" + id
		if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--er-only=")) and only not in OS.get_cmdline_user_args(): continue
		var key := Routes.key(id)
		var spec := Routes.spec(id)
		profiles[key] = {"body_height_ref": Routes.HEIGHTS[id]}
		_check(not spec.is_empty(), key + " manifest")
		if spec.is_empty(): continue
		_check(Catalog.glb_path_for(key) == spec.original, key + " original path")
		_check(Art.PILOT.get(key, "") == ("" if id in Routes.HELD else spec.scene), key + " candidate path or held fallback")
		_check(FileAccess.get_sha256(spec.original) == spec.original_sha256, key + " original SHA256")
		_check(FileAccess.get_sha256(spec.scene) == spec.sha256, key + " candidate SHA256")
		await visual_trial(key, Routes.enabled(id))
	print("EARTHROOT REMAINING checks=", checks, " failures=", failures)
	quit(0 if failures == 0 else 1)

func visual_trial(key: String, enabled: bool) -> void:
	var id := key.get_file()
	var a = spawn(key, station)
	_place(hero, nav.ground(station + Vector3.BACK * 45))
	await _frames(18)
	var model: Node3D = a._animal_pivot.get_child(0)
	_check(model.scene_file_path == (Art.PILOT[key] if enabled else Catalog.glb_path_for(key)), key + " actual base visual")
	_check(a._contact == null, key + " no overlay")
	_check(not a._nests_in_wild and a.flight == null, key + " original regional ground controller")
	var expected: Node3D = load(Catalog.glb_path_for(key)).instantiate()
	var ep := expected.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_check(a._bite_player.get_animation_list() == ep.get_animation_list(), key + " exact source clip names")
	for name in ep.get_animation_list():
		if a._bite_player.has_animation(name):
			_check(is_equal_approx(a._bite_player.get_animation(name).length, ep.get_animation(name).length), key + " clip " + str(name))
	var tris := 0
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.skin == null or not mesh.is_visible_in_tree(): continue
		for surface in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(surface)
			var indices: Variant = arrays[Mesh.ARRAY_INDEX]
			var vertices: Variant = arrays[Mesh.ARRAY_VERTEX]
			tris += (indices.size() if indices != null and indices.size() > 0 else vertices.size()) / 3
	var clip: StringName = a._attack_clip
	var seconds: float = a._bite_player.get_animation(clip).length if a._bite_player.has_animation(clip) else 0.0
	print("EARTHROOT MODEL ", key, " path=", model.scene_file_path, " visible_skinned_triangles=", tris, " attack=", clip, " seconds=", seconds, " clips=", a._bite_player.get_animation_list(), " overlay=", a._contact != null)
	expected.free()
	eye(a, profiles[key].body_height_ref)
	if enabled and "--review-images" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out_dir.path_join(id + "-actual.jpg"), 0.88)
	a.queue_free()
	await _frames(3)
	# Fish have no limb markers. Other species retain the inherited limb checks.
	var parts := ["Head", "Body", "Miss"] if id in Routes.FISH else ["Head", "Body", "Legs_FL", "Legs_FR", "Legs_HL", "Legs_HR", "Miss"]
	for pose in ["idle", "walk", "stop"]:
		for part: String in parts:
			await fire(key, pose, part)
	var melee_parts := ["Head", "Body", "Miss"] if id in Routes.FISH else ["Head", "Body", "Legs_FL", "Legs_HR", "Miss"]
	for part: String in melee_parts:
		await melee(key, part)
	await attacks(key)

func sample(a, key: String, _stage: String, _tick: int) -> bool:
	var moving: bool = a._bite_player != null and a._bite_player.current_animation in [&"Walk", &"Run", &"Swim"]
	if moving and a._animal_pivot.get_child(0).is_visible_in_tree():
		chase_samples += 1
		return true
	return false
