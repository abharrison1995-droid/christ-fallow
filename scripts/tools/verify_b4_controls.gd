extends "res://scripts/tools/verify_opening_story.gd"
## Instantiate the public player independently of the story's own scene logic.
var completions := 0


func _back() -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = JOY_BUTTON_B
		event.pressed = down
		root.push_input(event, true)


func _story() -> void:
	for key in [KEY_ESCAPE, KEY_ESCAPE, KEY_ENTER]:
		_press(key)
		await _steps(5)
	var host = state.opening_cavern()
	var leader = state.get_faction_leader(0)
	var before := root.get_camera_3d()
	var old_music: String = sound.get_active_music_state()
	var mode: int = sound.process_mode
	var start: Vector3
	var line := "FUARK... shady horned man offers you dinolager you say no.. thank you kind sir.\nWe'll rebuild this place in your name, you need any help at all, give me a UGH, ok?"
	var shots := [
		{"target": leader, "seconds": 0.35, "speaker": "First", "line": line,
			"music": "COMBAT", "sfx": "stun_daze", "fade_in": 0.3,
			"end_fov": 35.0, "shake": 0.02, "tint": Color.RED},
		{"target": leader, "seconds": 3.0, "speaker": "Second", "line": line},
	]
	var player = load("res://scripts/systems/cinematic_player.gd").new()
	host.add_child(player)
	player.completed.connect(func(): completions += 1)
	for i in 3:
		preferences.set_value("ui_scale", [0.9, 1.0, 1.1][i])
		preferences.set_value("reduced_motion", i == 2)
		await _steps(3)
		start = leader.global_position
		if not _check(player.play(leader, shots), "Standalone play at scale %d" % i):
			return
		_check(not player.play(leader, shots) and player._sfx.playing and paused and state.is_paused, "Exclusive camera and approved one-shot")
		_key(KEY_W, true)
		await _steps(8)
		_key(KEY_W, false)
		_check(start.distance_to(leader.global_position) < 0.05 and not state.hud_controller.visible, "Movement blocked")
		_check((player.camera.fov == 48.0 and player.camera.h_offset == 0 and player.fade.color.a == 0) == (i == 2), "Reduced motion controls zoom, shake and tint")
		await _steps(23)
		_check(player.caption._name.text == "Second" and player.caption._line.text == line, "Identical words update the speaker")
		_check(root.get_visible_rect().encloses(player.caption._panel.get_global_rect()) and player.caption._line.get_visible_line_count() == player.caption._line.get_line_count(), "Wrapped caption and plate fit")
		_check(sound.get_active_music_state() == "COMBAT" and _settled(), "Music fade completes through tree pause")
		match i:
			0: _click_button(player._skip)
			1: _press(preferences.get_keybind("pause"))
			2: _back()
		await _steps(34)
		_check(completions == i + 1 and not paused and not state.is_paused and root.get_camera_3d() == before and state.hud_controller.visible, "Click, bound pause or pad skip restores play once")
		_check(sound.process_mode == mode and sound.get_active_music_state() == old_music and player._sfx == null and _settled(), "Music state and SFX restored")
		var card = state.hud_controller.open_dialogue({"lesson": "example", "clip": "travel",
			"card": ["Travel", "Test a jump.", [["jump", "Jump", "Clear a small obstacle."]]]})
		await _steps(5)
		_check(card.resume.has_focus() and card.video.loop and card.video.visible == (i != 2), "Card focus and motion preference")
		_press(KEY_TAB)
		await _steps(3)
		_check(card.toggle.has_focus(), "Tab reaches play or pause")
		_press(KEY_ENTER)
		await _steps(4)
		_check(card.video.is_playing() and card.video.paused == (i != 2) and state.is_paused, "Enter toggles demo without dismissal")
		_back()
		await _steps(4)
		_check(state.hud_controller.dialogue() == null and not state.is_paused, "Controller Back releases card")
	state.set_manual_pause(true)
	player.play(leader, shots)
	await _steps(4)
	host.remove_child(player)
	player.queue_free()
	await _steps(4)
	_check(not paused and state.is_paused and root.get_camera_3d() == before and completions == 3, "Unload preserves caller pause without completion")
	_check(sound.process_mode == mode and sound.get_active_music_state() == old_music, "Unload releases audio")
	state.set_manual_pause(false)


func _settled() -> bool:
	var active: AudioStreamPlayer = sound._music_a if sound._active_music_track == 0 else sound._music_b
	var previous: AudioStreamPlayer = sound._music_b if sound._active_music_track == 0 else sound._music_a
	return active.playing and is_zero_approx(active.volume_db) and not previous.playing
