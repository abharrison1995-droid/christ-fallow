extends "res://scripts/tools/verify_first_liberation.gd"
## Optional silent 30 fps plates from the same cold-Continue route on OR9 and B4.
var take := ""
var frame_index := 0


func _cold_continue(where: String) -> bool:
	if "--b4-movie" in OS.get_cmdline_user_args() and where in ["during challenge", "after liberation"]:
		take = "challenge" if where == "during challenge" else "survivor"
		frame_index = 0
		RenderingServer.frame_post_draw.connect(_capture_b4)
	var ok := await super._cold_continue(where)
	if not ok:
		return false
	if where in ["during challenge", "after liberation"]:
		var film = state.opening_cavern().story
		_check(film.camera.current and film._skip.has_focus() and not state.hud_controller.visible, "Cinematic camera, focus and HUD")
		var nameplate: Label = film.caption._name
		_check(nameplate.text == ("Survivor" if where == "after liberation" else "Possessed chieftain"), "Explicit attribution after Continue")
		_check(root.get_visible_rect().encloses(film.caption._panel.get_global_rect()), "Caption fits viewport")
		if where == "during challenge":
			_check(sound.get_active_music_state() == "COMBAT", "Existing combat music cue during challenge")
		if film.calm:
			var start: Transform3D = film.camera.global_transform
			await _steps(5)
			_check(film.fade.color.a == 0 and film.camera.global_transform.is_equal_approx(start), "Static cut for reduced motion")
	elif where == "during lesson":
		var card = state.hud_controller.dialogue()
		var old: int = preferences.get_keybind("roll")
		preferences.set_keybind("roll", KEY_J)
		_check(card._bindings.keys().any(func(cap): return cap.text == "J"), "Live lesson rebind")
		preferences.set_keybind("roll", old)
		_click_button(card.replay)
		await _steps(6)
		_check(card.video.is_playing() and not card.video.paused, "Replay button starts the muted loop")
		_click_button(card.toggle)
		await _steps(3)
		_check(card.video.paused and state.is_paused, "Pause demonstration without releasing the world")
		card.resume.grab_focus()
	return true


func _capture_b4() -> void:
	if title._launching or not state.game_active:
		return
	var room = state.opening_cavern()
	if not is_instance_valid(room) or not is_instance_valid(room.story):
		return
	var film = room.story
	if film.contact_camp == null and film.survivors == null:
		if frame_index > 0:
			RenderingServer.frame_post_draw.disconnect(_capture_b4)
		return
	if frame_index % 2 == 0:
		var path := out_dir.path_join("%s%04d.jpg" % [take, frame_index >> 1])
		assert(root.get_texture().get_image().save_jpg(path, 0.96) == OK)
	frame_index += 1
