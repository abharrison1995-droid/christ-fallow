extends "res://scripts/tools/verify_b4_controls.gd"
## Extends the existing input/roster/save harness, not a mock camera or save system.

func _story() -> void:
	await super._story()
	var host: Node = state.opening_cavern()
	var leader: Node3D = state.get_faction_leader(0)
	if not is_instance_valid(host) or not is_instance_valid(leader):
		_check(false, "Qualification requires live OR9 host and leader")
		return
	var camera_before := root.get_camera_3d()
	var count_before := completions
	var film = load("res://scripts/systems/cinematic_player.gd").new()
	host.add_child(film)
	film.completed.connect(func(): completions += 1)
	var other = load("res://scripts/systems/cinematic_player.gd").new()
	host.add_child(other)
	var bad := [
		42,
		{"target": 42, "seconds": 1.0},
		{"target": leader, "seconds": 0.0},
		{"target": leader, "seconds": 2.0, "offset": Vector3.UP},
		{"target": leader, "seconds": 2.0, "offset": Vector3.BACK, "end_offset": Vector3.FORWARD},
		{"target": leader, "seconds": 2.0, "fov": 180.0},
		{"target": leader, "seconds": 2.0, "fade_out": -0.2},
	]
	for spec in bad:
		_check(not film.play(leader, [spec]) and not state.is_paused and root.get_camera_3d() == camera_before, "Invalid authoring rejected without ownership")
	var shots := [{"target": leader, "seconds": 2.0, "speaker": "Review", "line": "Same exact words.", "end_fov": 42.0, "shake": 0.018, "tint": Color.RED}]
	preferences.set_value("reduced_motion", false)
	preferences.set_value("ui_scale", 1.0)
	var old_pause_key: int = preferences.get_keybind("pause")
	var nonvisual := Node.new()
	host.add_child(nonvisual)
	if not _check(film.play(leader, shots, [nonvisual]), "Valid reusable shot and ignored nonvisual hide item"):
		return
	nonvisual.queue_free()
	shots[0]["line"] = "Caller changed its array"
	_check(not other.play(leader, shots), "Second camera owner rejected")
	_check(film.caption.text == "Same exact words." and film._shots[0].line == "Same exact words.", "Caller array edits cannot alter active captions")
	preferences.set_keybind("pause", KEY_J)
	await _steps(5)
	_check("J" in film._skip.text and root.get_visible_rect().encloses(film._skip.get_global_rect()), "Live rebound Skip hint fits viewport")
	preferences.set_value("reduced_motion", true)
	await _steps(5)
	_check(film.camera.h_offset == 0.0 and film.fade.color.a == 0.0 and film.camera.fov == 48.0 and film.caption._panel.modulate.a == 1.0, "Live motion preference removes camera and caption movement")
	_press(KEY_J)
	await _steps(4)
	_check(completions == count_before + 1 and not state.is_paused and root.get_camera_3d() == camera_before, "Rebound skip completes once and restores camera")
	preferences.set_keybind("pause", old_pause_key)
	preferences.set_value("reduced_motion", false)
	var missing: Control = state.hud_controller.open_dialogue({"lesson": "qualification", "clip": "b4_no_such_demo", "card": ["Text-only", "The lesson remains usable.", [["jump", "Jump", "Continue without media."]]]})
	await _steps(3)
	_check(missing.video == null and missing.still == null and missing.resume.has_focus() and state.is_paused, "Missing demo is a usable text-only lesson")
	_press(KEY_ENTER)
	await _steps(3)
	_check(state.hud_controller.dialogue() == null and not state.is_paused, "Text-only lesson dismisses normally")
	var card = state.hud_controller.open_dialogue({"lesson": "qualification", "clip": "travel", "card": ["Travel", "A matched demo.", [["jump", "Jump", "Move."]]]})
	await _steps(5)
	_check(card.video.is_playing() and card.video.loop, "Existing tutorial plays and loops")
	preferences.set_value("reduced_motion", true)
	await _steps(5)
	_check(not card.video.is_playing() and not card.video.visible and card.toggle.text == "Play" and state.is_paused, "Live reduced motion returns to still without releasing gameplay")
	_click_button(card.toggle)
	await _steps(5)
	_check(card.video.is_playing() and card.video.visible and state.is_paused, "Explicit Play allowed under reduced motion")
	state.hud_controller.close_dialogue()
	await _steps(3)
	_check(state.hud_controller.dialogue() == null and not state.is_paused, "Closing video modal releases its own pause")
	preferences.set_value("reduced_motion", false)
	state.set_manual_pause(true)
	card = state.hud_controller.open_dialogue({"lesson": "qualification", "clip": "travel", "card": ["Travel", "Pause ownership.", [["jump", "Jump", "Move."]]]})
	await _steps(3)
	state.hud_controller.close_dialogue()
	await _steps(3)
	_check(state.is_paused, "Closing tutorial preserves caller manual pause")
	state.set_manual_pause(false)
	var target := Node3D.new()
	host.add_child(target)
	target.global_position = leader.global_position + Vector3.RIGHT
	_check(film.play(leader, [{"target": target, "seconds": 10.0, "speaker": "Temporary", "line": "Cancelled test"}]), "Valid temporary target")
	target.queue_free()
	# The queued target is still valid until deferred deletion; Skip must not finish.
	film._request_skip()
	await _steps(3)
	_check(not film.filming and completions == count_before + 1 and not state.is_paused and root.get_camera_3d() == camera_before, "Same-frame target loss cancels without completion")
	_check(film.play(leader, shots), "Reusable player after cancellation")
	var external := Camera3D.new()
	host.add_child(external)
	external.make_current()
	await _steps(3)
	_check(not film.filming and completions == count_before + 1 and root.get_camera_3d() == external and not state.is_paused, "External camera takeover cancels without stealing it back")
	camera_before.make_current()
	external.queue_free()
	_check(film.play(leader, [{"target": leader, "seconds": 0.1, "speaker": "Review", "line": "Natural finish"}]), "Natural finish after repeated cancellation")
	await _steps(12)
	_check(completions == count_before + 2 and root.get_camera_3d() == camera_before and not state.is_paused, "Natural finish completes once")
	_check(not film.filming and not film.is_in_group("campaign_camera_owner"), "No ownership remains")
	host.remove_child(film)
	film.queue_free()
	other.queue_free()
