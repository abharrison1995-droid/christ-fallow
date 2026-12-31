extends "res://scripts/tools/verify_boss_mechanics.gd"

func _run() -> void:
	var save := "user://christ_fallow_save.json"
	if not Harness.isolated_user_data() or FileAccess.file_exists(save):
		quit(1)
		return
	var batch := "01"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--batch="):batch=arg.trim_prefix("--batch=")
	var specs: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://docs/reviews/wildlife_motion_rollout/batch_specs.json"))
	var pilot: bool = specs[batch].flag in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):out_dir=arg.trim_prefix("--out-dir=")
	var source := OS.get_cmdline_user_args()[-1]
	_check(DirAccess.copy_absolute(source,ProjectSettings.globalize_path(save))==OK,"Copy disposable QA save")
	game=root.get_node("GameState")
	prefs=root.get_node("Preferences")
	title=load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await process_frame
	if _button(title,"Continue")==null:_click(title,"Start")
	await _frames(4)
	if not _check(_click(title,"Continue"),"Continue") or not await _wait_for_campaign():
		quit(1)
		return
	var hero: CharacterBody3D=game.get_faction_leader(0)
	var ids: Array = specs[batch].species.duplicate()
	var held: Dictionary = specs[batch].get("held_species",{})
	# The rollback case may load the exact same qualified-only save as the pilot.
	if pilot or "--saved-active-subset" in OS.get_cmdline_user_args():
		for key in held:
			if not held[key] in OS.get_cmdline_user_args():ids.erase(key)
	var actors: Array=[]
	for a in game.wildlife_container.get_children():
		if a.regional_species in ids and a.global_position.distance_to(hero.global_position)<80:actors.append(a)
	if not _check(actors.size()>=ids.size(),"All batch animals in QA save"):
		quit(1)
		return
	var seen:={}
	var old:=hero.global_position
	var spot: Vector3=actors[0].global_position
	var pc: Node=game.player_controller
	# Viewport.push_input dispatches an event but does not update the Input singleton.
	var w := InputEventKey.new()
	w.keycode = KEY_W
	w.physical_keycode = KEY_W
	w.pressed = true
	Input.parse_input_event(w)
	Input.flush_buffered_events()
	_check(Input.is_key_pressed(KEY_W), "W held in player input")
	print("START ",old," target ",spot," paused ",game.is_paused," blocked ",pc._world_input_blocked())
	for frame in 470:
		var diff:=spot-hero.global_position
		pc.cam_yaw=rad_to_deg(atan2(-diff.x,-diff.z))
		await physics_frame
		for a in actors:
			if a._contact!=null and a._contact.active and a._contact.model.is_visible_in_tree() and a._contact.skins.all(func(m): return not m.visible):
				seen[a.regional_species]=a._contact.model.scene_file_path
			elif not pilot and a._contact==null and a._animal_pivot != null and a._animal_pivot.is_visible_in_tree():
				seen[a.regional_species]=a._animal_pivot.get_child(0).scene_file_path
		if frame % 60 == 0:
			print("APPROACH ",frame," ",hero.global_position," held ",Input.is_key_pressed(KEY_W)," seen ",seen)
		if diff.length()<9:break
	w.pressed = false
	Input.parse_input_event(w)
	Input.flush_buffered_events()
	_check(not Input.is_key_pressed(KEY_W), "W released")
	print("SEEN ",seen," distance ",hero.global_position.distance_to(old))
	_check(seen.size()==ids.size() and hero.global_position.distance_to(old)>15 and hero.global_position.distance_to(spot)<12,"Live player approach")
	for key in seen:
		var prefix: String="regional_review" if pilot else "wildlife/regional"
		_check(seen[key]=="res://assets/models/"+prefix+"/"+key+".glb",key+" correct asset")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join("approach.png"))
	print("CONTINUE checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
