extends "res://scripts/tools/verify_opening_cavern.gd"

var transition_review := "--opening-transition-review" in OS.get_cmdline_user_args()


func _skip_story_scene() -> void:
	var film: Node = state.opening_cavern().story
	if transition_review and is_instance_valid(film) and film.filming:
		_click_button(film.film_skip_button)
	else:
		_press(KEY_ESCAPE)


func _pause_story_sample(film: Node, context: String) -> void:
	_press(preferences.get_keybind("pause"))
	await _steps(2)
	var at: float = film._film_cursor()
	var pose: Transform3D = film.camera.global_transform
	var clock: float = state.time_of_day
	await _steps(24)
	_check(film.filming and film._film_cursor() == at and film.camera.global_transform == pose and state.time_of_day == clock and paused and state.is_paused, context + ": pause freezes scene and world")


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
		var selected := "--normal-roster" in OS.get_cmdline_user_args()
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
	var original: Camera3D = film.original
	var before: String = film.chief.unit_name
	if transition_review:
		_check(film.film_next_button.disabled, "No fictitious dialogue in prologue")
		await _pause_story_sample(film, "Prologue live P")
		_click_button(film.film_pause_button)
		await _steps(5)
		_check(not film.film_paused and film.filming, "Explicit Resume scene")
		_key(KEY_ESCAPE,true)
		await _steps(3)
		var escape_at: float = film.elapsed
		await _steps(24)
		_key(KEY_ESCAPE,false)
		_check(film.filming and film.film_paused and film.elapsed == escape_at and film.beat == "prologue", "Held Escape pauses, never skips or advances")
		_click_button(film.film_pause_button)
		await _steps(3)
	await _shot(film, 0.95, "run")
	if DisplayServer.get_name() != "headless":
		_check(not state.world_node._terrain._visible.is_empty(), "Cold prologue has rendered terrain")
	await _shot(film, 2.2, "tainted")
	await _shot(film, 3.6, "change")
	await _shot(film, 4.4, "fall")
	if transition_review:
		await _pause_story_sample(film, "Prologue before Skip")
		_skip_story_scene()
	else:
		film.elapsed = 5.39
	await _steps(3)
	_check(host.active and film.beat == "wake" and paused, "Awakening inside the real cave")
	_check(host._interact_target(Layout.ENTRY) != "entry" and host._interior.has_node("StoryRockfall"), "Blocked entrance matches cave-in")
	await _shot(film, 2.0, "buck")
	_check(state.save_game() and _saved_block().get("story_beat") == "wake", "Save while waking")
	if transition_review:
		await _pause_story_sample(film, "Wake")
		for line: String in [before + "\nwell that’s just my buck.", "Kou-ugh\n…", before + "\n…", "Kou-ugh\nanywho… the entrance caved in behind me so we better get a wriggle on."]:
			print("NEXT before: ", film.elapsed, " boundary=",film._next_film_boundary()," enabled=",not film.film_next_button.disabled," paused=",film.film_paused)
			_click_button(film.film_next_button)
			await _steps(3)
			print("NEXT after: ",film.elapsed," paused=",film.film_paused," actual=",JSON.stringify(film.caption.text)," expected=",JSON.stringify(line))
			_check(film.caption.text == line and film.film_paused, "Next line exactly once: " + line)
		_check(film.film_next_button.disabled, "Last line does not silently skip")
		if DisplayServer.get_name() != "headless":
			await _dialogue_shot("wake-paused-final-line")
			var old_size := root.size
			var old_scale: float = preferences.get_value("ui_scale")
			root.size = Vector2i(1280,720)
			preferences.set_value("ui_scale",1.1)
			await _steps(12)
			for control: Button in [film.film_pause_button, film.film_next_button, film.film_skip_button]:
				_check(root.get_visible_rect().encloses(control.get_global_rect()), "Small large-UI cinematic control fits: " + control.text)
			await _dialogue_shot("wake-paused-1280-large")
			root.size = old_size
			preferences.set_value("ui_scale",old_scale)
			await _steps(8)
		_click_button(film.film_pause_button)
		await _steps(3)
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
	if state.hud_controller.dialogue() != null:
		_press(KEY_ESCAPE)
	await _steps(4)
	_check(not state.is_paused and state.hud_controller.dialogue() == null, "Movement lesson releases input or contextual route already free")
	if not await _cold_continue("during awakening"):
		return
	film = state.opening_cavern().story
	_check(film.beat == "wake" and paused and state.is_paused, "Cold Continue resumes pending scene")
	_skip_story_scene()
	await _steps(3)
	var contextual: bool = "--opening-contextual-lessons-review" in OS.get_cmdline_user_args() and preferences.get_value("opening_full_help") != true
	_check(film.beat == "joined" and not paused and (state.hud_controller.dialogue() == null if contextual else state.hud_controller.dialogue() != null), "Scene Skip reaches contextual play or original lesson")
	if state.hud_controller.dialogue() != null:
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
	if "--named-party-companions-review" in OS.get_cmdline_user_args():
		var party := preload("res://scripts/core/personal_party_review.gd")
		var room = state.opening_cavern()
		_check(party.members(state).size()==2 and not room.guide_released and not room.healer_released,"Explicit skip retains both protected named party actors before founding")
		var gid: int = room.guide_unit_id
		var hid: int = room.captive_unit_id
		# Real constructed native fire in isolated QA fixture; no fabricated warning completion.
		var home: Vector3 = state.ground_for_overhaul(state.valley_layout.camp_position(0))
		var fc: Node = state.faction_controllers[0]
		fc.spawn_building("CAMPFIRE",home)
		state.factions[0].is_founded=true
		state.factions[0].camp_position=home
		await _steps(16)
		_check(room.guide_released and room.healer_released and not room.guide_warning_complete and party.members(state).size()==2 and state.shrines.camp.stage=="","Explicit opening skip releases existing companions at actual fire without fabricating a warning")
		_check(state.save_game(),"Save skipped opening with released named party")
		if not await _cold_continue("after explicit skip and founding"):
			return
		room=state.opening_cavern()
		_check(room.guide_released and room.healer_released and room.story.companion.unit_id==gid and room.follower_unit().unit_id==hid and party.members(state).size()==2,"Cold Continue preserves skipped named actors without duplicates")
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
