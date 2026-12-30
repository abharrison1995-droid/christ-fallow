extends "res://scripts/tools/verify_opening_cavern.gd"

func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/") or FileAccess.file_exists(SAVE_PATH):
		push_error("Use run-case.ps1 with an isolated empty save slot.")
		quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out-dir="):
			out_dir = argument.trim_prefix("--out-dir=")
	use_buttons = "--capture-review" in OS.get_cmdline_user_args()
	state = root.get_node("GameState")
	sound = root.get_node("SoundManager")
	Boss = load("res://scripts/systems/opening_cavern_boss.gd")
	preferences = root.get_node("Preferences")
	state.notification_pushed.connect(func(msg: String, _severity: String) -> void: log_lines.append(msg))
	title = (load("res://scenes/ui/title_screen.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await process_frame
	_check_save_rules()
	for value in [null, 3, "invalid", false]:
		var legacy: Dictionary = CampaignSave._unpack_opening_cavern({"state": "pending", "story_beat": value})
		_check(legacy.get("story_beat") == "", "Invalid beat keeps legacy path")
	if await _new_game("Awaken at the Waking Hollow"):
		var chief: Node = state.get_faction_leader(0)
		var selected := "--legacy-roster" not in OS.get_cmdline_user_args()
		_check(chief._skinned_trial.normal_pilot == selected, "chief roster matches launch")
		await _story()
	else:
		_check(false, "title flow")
	print("OR1–OR2 checks ", checks, " failures ", failures)
	_finish()


func _legacy_entry() -> bool:
	return false


func _story() -> void:
	var host: Node = state.opening_cavern()
	var film: Node = host.story
	if not _check(is_instance_valid(film) and film.beat == "prologue" and paused and state.is_paused, "New Game holds the world for the film"):
		return
	_check(state.save_game() and _saved_block().get("story_beat") == "prologue", "Save interrupted prologue")
	if not await _cold_continue("during prologue"):
		return
	host = state.opening_cavern()
	film = host.story
	_check(film.beat == "prologue" and paused and state.is_paused, "Cold Continue restores prologue")
	if "--legacy-roster" not in OS.get_cmdline_user_args():
		var rig = film.chief._skinned_trial
		_check(rig.roster_set == "normal" and rig.get_child(0).scene_file_path.contains("/normal/"), "Continue restores the selected normal chief scene")
		print("CONTINUE ", rig.get_child(0).scene_file_path, " ", rig.look_key, " ", rig._attire)
	var original: Camera3D = film.original
	var before: String = film.chief.unit_name
	await _shot(film, 0.95, "run")
	if DisplayServer.get_name() != "headless":
		_check(not state.world_node._terrain._visible.is_empty(), "Cold prologue has rendered terrain")
	await _shot(film, 2.2, "tainted")
	await _shot(film, 3.6, "change")
	var expected_demon := "res://assets/models/cave/ash_horn/AshHorn_Ascendant.glb" if "--legacy-ash-art" in OS.get_cmdline_user_args() else "res://assets/models/demons/review30/AshHorn_Ascendant.scn"
	_check(is_instance_valid(film.demon) and film.demon.scene_file_path == expected_demon, "Prologue selects exact approved demon route")
	await _shot(film, 4.4, "fall")
	film.elapsed = 5.39
	await _steps(3)
	_check(host.active and film.beat == "wake" and paused, "Awakening inside the real cave")
	_check(host._interact_target(Layout.ENTRY) != "entry" and host._interior.has_node("StoryRockfall"), "Blocked entrance matches cave-in")
	await _shot(film, 2.0, "buck")
	_check(state.save_game() and _saved_block().get("story_beat") == "wake", "Save while waking")
	await _shot(film, 5.0, "chief")
	_check(film.caption.text == before + "\nwell that’s just my buck.", "Selected name and exact joke")
	await _shot(film, 7.1, "silence")
	_check(film.caption.text == "Kou-ugh\n…", "First silence")
	await _shot(film, 8.55, "reply")
	_check(film.caption.text == before + "\n…", "Second silence")
	await _shot(film, 10.5, "exit")
	_check(film.caption.text.ends_with("anywho… the entrance caved in behind me so we better get a wriggle on."), "Exact exit line")
	film.elapsed = 13.39
	await _steps(4)
	_check(not paused and film.beat == "joined" and root.get_camera_3d() == original and state.hud_controller.visible, "Camera and HUD restored")
	_press(KEY_ESCAPE)
	await _steps(4)
	_check(not state.is_paused and state.hud_controller.dialogue() == null, "Movement lesson releases input")
	if not await _cold_continue("during awakening"):
		return
	film = state.opening_cavern().story
	_check(film.beat == "wake" and paused and state.is_paused, "Cold Continue resumes pending scene")
	_press(KEY_ESCAPE)
	await _steps(3)
	_check(film.beat == "joined" and not paused and state.hud_controller.dialogue() != null, "Scene Skip reaches lesson")
	_press(KEY_ESCAPE)
	await _steps(4)
	_check(film.companion.get_meta("party_id") == "kou_ugh" and film.chief.unit_name == before, "Stable companion and selected player")
	film.down_guide()
	film.recovery = 0.02
	await _steps(5)
	_check(film.recovery == 0 and film.companion.global_position.distance_to(film.chief.global_position) < 2, "Protected recovery")
	_press(KEY_F9)
	await _steps(4)
	_check(_saved_block().get("story_beat") == "joined", "F9 records party")
	_press(KEY_F10)
	await _steps(12)
	film = state.opening_cavern().story
	_check(film.beat == "joined" and film.get_child_count() == 1 and state.get_faction_units(0).size() == 1, "F10 restores one guide outside workforce")
	var hud: Control = state.hud_controller
	if _press_button(hud._tutorial_panel, "Skip"):
		await _steps(3)
		_press_button(hud._overlays._confirmation, "Skip the cave")
	await _steps(6)
	_check(state.opening_cavern().state == "skipped" and not state.is_world_held(), "Skip opening releases world")
	_press(KEY_F9)
	await _steps(4)
	_press(KEY_F10)
	await _steps(10)
	_check(state.opening_cavern().state == "skipped" and state.opening_cavern().story.beat == "joined", "Skip survives F9/F10 without a replay")
	if await _return_and_new_game("Awaken in the Valley"):
		_check(not paused and not state.is_world_held() and state.opening_cavern().story == null, "Valley start stays independent")


func _shot(film: Node, t: float, label: String) -> void:
	film.elapsed = t
	for frame in 5:
		await process_frame
	if not out_dir.is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png(out_dir.path_join(label + ".png")) == OK, label)


func _wait_for_campaign() -> bool:
	var deadline := Time.get_ticks_msec() + 150000
	while title._launching and Time.get_ticks_msec() < deadline:
		OS.delay_msec(4)
		await process_frame
	return await super._wait_for_campaign()
