extends "res://scripts/tools/verify_opening_story.gd"
const Data = preload("res://scripts/core/game_data.gd")

## OR3. Use a new isolated run-case profile. Exercise the real creator and HUD.
var host: Node
var hud: Control
var player: CharacterBody3D
var pc: Node
var seen: Array[String] = []
var context_trial := false
var observed_cues: Dictionary = {}
var saw_safe_jump := false
var actual_jump_tested := false


func _record_context_cue() -> void:
	if not context_trial or not is_instance_valid(player) or state.is_paused:
		return
	var cue: String = host.current_hint()
	if observed_cues.has(cue):
		return
	observed_cues[cue] = true
	var local: Vector3 = player.global_position - Layout.ORIGIN
	var sector := Layout.walkable_sector_at(Vector2(local.x,local.z))
	print("O3 cue ", sector, ": ", cue)
	if cue.contains("to jump if you wish"):
		_check(sector == "Waking Hollow" and not player.is_crouching, "Optional jump only on safe open ground")
		saw_safe_jump = true


func _flint_total() -> float:
	var total: float = state.factions[0].resources.flint
	for item: Dictionary in state.chieftain_inventory.stacks:
		if item.key == "flint":
			total += float(item.amount)
	return total


func _exercise_clip_library() -> void:
	var recorded: Array = host.story.lessons.duplicate()
	var at: Vector3 = player.global_position
	var time: float = state.time_of_day
	_check(is_instance_valid(hud._tutorial_clips) and hud._tutorial_clips.is_visible_in_tree(), "Clips button is visible on existing guide")
	_click_button(hud._tutorial_clips)
	await _steps(6)
	var library: Control = hud.dialogue()
	if not _check(library != null and library.clip_buttons.size() == 7 and library.full_help_toggle != null and state.is_paused and hud.blocks_world_input(), "Actual clip library has seven choices and holds world"):
		return
	if DisplayServer.get_name() != "headless":
		await _dialogue_shot("o3-clip-library")
		var old_size := root.size
		var old_scale: float = preferences.get_value("ui_scale")
		root.size = Vector2i(1280,720)
		preferences.set_value("ui_scale",1.1)
		await _steps(12)
		_check(library.get_global_rect().encloses(library.frame.get_global_rect()), "Clip library fits at 1280 large UI")
		await _dialogue_shot("o3-clip-library-1280-large")
		root.size = old_size
		preferences.set_value("ui_scale",old_scale)
		await _steps(8)
	_click_button(library.full_help_toggle)
	await _steps(3)
	var config := ConfigFile.new()
	_check(library.full_help_toggle.text == "Full help: On" and preferences.get_value("opening_full_help") == true and config.load("user://ui_preferences.cfg") == OK and config.get_value("interface", "opening_full_help", false) == true, "Full-help opt-in persists as a preference")
	_click_button(library.full_help_toggle)
	await _steps(3)
	_check(library.full_help_toggle.text == "Full help: Off" and preferences.get_value("opening_full_help") == false, "Return to contextual mode")
	for lesson_id: String in ["party","travel","gather","gear","guard","crouch","throw"]:
		_click_button(library.clip_buttons[lesson_id])
		await _steps(6)
		var clip: Control = hud.dialogue()
		if not _check(clip != null and clip.video != null and clip.video.stream.resource_path.ends_with("/" + lesson_id + ".ogv") and clip.video.is_playing() and state.is_paused, "Voluntary original clip: " + lesson_id):
			return
		var back := _button_in(clip, "All clips")
		if not _check(is_instance_valid(back), "Back to library: " + lesson_id):
			return
		_click_button(back)
		await _steps(6)
		library = hud.dialogue()
		if not _check(library != null and library.clip_buttons.size() == 7 and state.is_paused and player.global_position == at and state.time_of_day == time, "Replay returns without gameplay movement: " + lesson_id):
			return
	_click_button(library.resume)
	await _steps(5)
	_check(hud.dialogue() == null and not state.is_paused and not hud.blocks_world_input() and host.story.lessons == recorded, "Replays release input without duplicate or fabricated cue credit")



func _bind_world() -> void:
	host = state.opening_cavern()
	hud = state.hud_controller
	player = state.get_faction_leader(0)
	pc = state.player_controller


func _card() -> void:
	var panel: Control = hud.dialogue()
	var id: String = host.story.lessons.back()
	var at := player.global_position
	var time: float = state.time_of_day
	var spot: Vector3 = host.story.companion.global_position
	_check(not seen.has(id) and panel.resume.has_focus() and state.is_paused and not paused and hud.blocks_world_input(), id + " has modal focus once")
	seen.append(id)
	await _steps(12)
	_check(panel.video.stream.resource_path.ends_with("/" + id + ".ogv") and panel.video.is_playing() and panel.video.volume_db <= -70, id + " plays muted")
	await _steps(98)
	_check(player.global_position == at and host.story.companion.global_position == spot and time == state.time_of_day, id + " holds world")
	if id == "gather":
		_click_button(panel.resume)
	else:
		_press(KEY_ENTER)
	await _steps(3)
	_check(hud.dialogue() == null and not state.is_paused, id + " releases input")


func _walk(x: float, z: float) -> bool:
	var goal := Vector2(x,z)
	for i in 320:
		if hud.dialogue() != null:
			_key(KEY_W,false)
			await _card()
		_record_context_cue()
		if context_trial and saw_safe_jump and not actual_jump_tested and "--o3-jump-check" in OS.get_cmdline_user_args():
			actual_jump_tested = true
			_key(KEY_W,false)
			var y: float = player.global_position.y
			_press(preferences.get_keybind("jump"))
			await _steps(8)
			_check(pc.is_foot_airborne() and player.global_position.y > y and not state.is_paused and hud.dialogue() == null, "Optional clear-ground jump responds to native bound input without a modal")
			if DisplayServer.get_name() != "headless":
				await _dialogue_shot("o3-optional-jump")
			for frame in 120:
				if not pc.is_foot_airborne():
					break
				await physics_frame
			_check(not pc.is_foot_airborne() and player.is_on_floor() and not state.is_paused, "Optional jump lands safely without forced action")
		var at := player.global_position - Layout.ORIGIN
		var delta := goal - Vector2(at.x,at.z)
		if delta.length() < 0.45:
			_key(KEY_W,false)
			await _steps(6)
			return true
		pc.cam_yaw = rad_to_deg(atan2(-delta.x,-delta.y))
		if not Input.is_key_pressed(KEY_W):
			_key(KEY_W,true)
		await physics_frame
	_key(KEY_W,false)
	return _check(false, "Stalled at %s en route to %s" % [player.global_position - Layout.ORIGIN, goal])


func _story() -> void:
	if "--opening-contextual-lessons-review" in OS.get_cmdline_user_args() and "--o3-full-help-check" in OS.get_cmdline_user_args():
		preferences.set_value("opening_full_help",true)
	context_trial = "--opening-contextual-lessons-review" in OS.get_cmdline_user_args() and preferences.get_value("opening_full_help") != true
	for i in 2:
		_skip_story_scene()
		await _steps(6)
	_bind_world()
	if context_trial:
		if not _check(host.story.beat == "joined" and hud.dialogue() == null and not state.is_paused and seen.is_empty(), "Kou-ugh joins without a modal before first movement"):
			return
		var at: Vector3 = player.global_position
		_check(not pc.is_first_person and (pc.camera.global_position - Layout.ORIGIN).z < 62.8 and pc.cam_distance <= host.opening_mouth_camera_limit(at) + 0.01, "First controllable third-person camera stays inside sealed mouth")
		if DisplayServer.get_name() != "headless":
			await _dialogue_shot("o3-first-control-camera")
		var frames := Engine.get_physics_frames()
		if not await _walk(0,58.6):
			return
		_check(player.global_position.distance_to(at) > 0.7 and seen.is_empty() and not state.is_paused, "Native first movement accepted with zero mandatory cards")
		_check((pc.camera.global_position - Layout.ORIGIN).z < 62.8 and pc.cam_distance <= host.opening_mouth_camera_limit(player.global_position) + 0.01, "Camera remains inside entry during first movement")
		print("O3 first input distance=",player.global_position.distance_to(at)," physics frames=",Engine.get_physics_frames()-frames)
		if DisplayServer.get_name() != "headless":
			await _dialogue_shot("o3-first-movement")
		await _exercise_clip_library()
		if hud.dialogue() != null:
			return
	else:
		if not _check(host.story.beat == "joined" and hud.dialogue() != null, "Kou-ugh joins before party lesson"):
			return
		await _card()
	var orders: int = preferences.get_keybind("orders")
	_press(orders)
	await _steps(3)
	_press(KEY_2)
	await _steps(3)
	var post: Vector3 = host.story.companion.global_position
	_check(host.story.holding, "Hold via order shortcut")
	if not await _walk(0,49):
		return
	_check(host.story.companion.global_position == post, "Guide holds through movement")
	var recorded_lessons: Array = host.story.lessons.duplicate()
	_press(KEY_F9)
	await _steps(4)
	_check(_saved_block().has("guide_post"), "Hold saved")
	_press(KEY_F10)
	await _steps(12)
	_bind_world()
	_check(host.story.holding and host.story.companion.global_position.distance_to(post) < 1 and host.story.lessons == recorded_lessons and (context_trial or recorded_lessons == seen), "F10 restores guide and lessons once")
	_press(orders)
	await _steps(3)
	_click_button(hud._order_btns[Data.SquadOrder.FOLLOW])
	await _steps(55)
	_check(not host.story.holding and _flat(player,host.story.companion) < 2.2, "Follow button regroups at stationary chief")
	# Distinct centimetre target at the remote cave origin used to trip look_at.
	var foot: Vector3 = host.story.companion.global_position
	host.story.trail.clear()
	for i in 6:
		host.story.trail.append(foot + Vector3.RIGHT * 0.03)
	await _steps(3)
	_check(host.story.companion.global_basis.is_finite(), "Small step retains finite pose")
	if not await _walk(3.1,49):
		return
	var before_flint := _flint_total()
	_press(preferences.get_keybind("interact"))
	await _steps(6)
	_check(host.gathered.has("flint_nodule"), "Loose pickup")
	if context_trial:
		_check(is_equal_approx(_flint_total(),before_flint+1.0), "Authored flint credits exactly once across storage and pack")
		_check(saw_safe_jump, "Route encountered optional safe jump cue")
		if "--o3-jump-check" in OS.get_cmdline_user_args():
			_check(actual_jump_tested, "Actual optional jump input was exercised")
	if not await _walk(2.3,39.1):
		return
	for i in 2:
		_press(preferences.get_keybind("interact"))
		await _steps(6)
	_check(host.cache_taken and player.get_equipped_offhand_id() == "WOOD_SHIELD" and state.ammo.spears == 4, "Rack and shield equipped")
	if hud.dialogue() != null:
		await _card()
	if not await _walk(5,37) or not await _walk(9.5,33.6):
		return
	if hud.dialogue() != null:
		await _card()
	if context_trial:
		_check(host.current_hint().contains("Crouch"), "Low passage shows crouch before the lip")
		if DisplayServer.get_name() != "headless":
			await _dialogue_shot("o3-crouch-context")
	_press(preferences.get_keybind("crouch"))
	await _steps(4)
	if not await _walk(11.5,30.5) or not await _walk(14,28.5) or not await _walk(17.5,24):
		return
	_press(preferences.get_keybind("crouch"))
	await _steps(45)
	if context_trial:
		_check(seen == ["guard"], "Only one mandatory shield and spear card")
		_check(host.story.lessons == ["party","travel","gather","gear","guard","crouch","throw"], "All seven cue triggers reached without modal loss")
	else:
		_check(seen == ["party","travel","gather","gear","guard","crouch","throw"], "Every immediate lesson in route order")
	var lion := _foe(host,"waking_whelp")
	_check(_flat(player,host.story.companion) <= 3.5 and not player.is_crouching, "Guide clears low lip")
	_check(lion.hp == lion.max_hp and lion.has_meta("guide_spotted"), "Guide warns without damaging lion")
	_check(_foe(host,"waking_gallery_a") != null and _foe(host,"waking_gallery_b") != null, "Both gallery foes present")
	if context_trial:
		_check(host.objective_rows().any(func(row): return row.text == "Pass the cave lion"), "Optional passage objective does not demand a kill")
		# Native input path through the actual open hunter passage, deliberately no strike.
		if not await _walk(19.5,18.4) or not await _walk(19.5,12.0) or not await _walk(20.0,8.0):
			return
		_check(host.checkpoint >= 2 and not host.defeated.has("waking_whelp") and host.current_hint().contains("red coals"), "Passing the live lion advances to the coals without a kill")
		if DisplayServer.get_name() != "headless":
			await _dialogue_shot("o3-past-lion")
	host.story.down_guide()
	await _steps(190)
	_check(host.story.recovery == 0 and is_instance_valid(host.story.companion), "Protected recovery")
	var skip := _button_in(hud._tutorial_panel,"Skip")
	if skip != null:
		_click_button(skip)
		await _steps(3)
		_press_button(hud._overlays._confirmation,"Skip the cave")
	await _steps(10)
	_check(host.state == "skipped" and not state.is_world_held() and not paused, "Skip through prompt exits safely")
