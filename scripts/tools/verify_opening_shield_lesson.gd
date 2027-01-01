extends "res://scripts/tools/verify_hollow_route.gd"
## Opt-in lesson presentation and modal regression through the real title/guide/cache route.
## Explicit reopen is a diagnostic of the same native HUD dialog, not a second story trigger.

var candidate := "--opening-shield-lesson-review" in OS.get_cmdline_user_args()


func _words(node: Node) -> String:
	var result := ""
	if node is Label or node is Button:
		result = str(node.text) + "\n"
	for child: Node in node.get_children():
		result += _words(child)
	return result


func _arm_active(side: int) -> bool:
	var solid = pc._chieftain_combat.solid
	return solid != null and solid.is_arm_active(side)


func _mouse_hand(side: int, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT if side == 0 else MOUSE_BUTTON_RIGHT
	event.pressed = down
	event.position = root.get_visible_rect().get_center()
	event.global_position = event.position
	root.push_input(event, true)


func _expect_card(panel: Control, hint_required: bool, context: String) -> void:
	var words := _words(panel)
	_check(state.is_paused and hud.blocks_world_input() and panel.resume.has_focus(), context + ": modal focus")
	_check(words.contains(preferences.keybind_text("arm_left")) and words.contains(preferences.keybind_text("arm_right")), context + ": live hand bindings")
	if candidate:
		_check(words.contains("Demonstration: first person") and words.contains("LMB") and words.contains("RMB"), context + ": clip POV and mouse alternatives")
		_check(words.contains("Press [%s] to enable mouse look." % preferences.keybind_text("combat_look")) == hint_required, context + ": conditional live Look")
	else:
		_check(not words.contains("Demonstration: first person") and not words.contains("to enable mouse look"), context + ": unchanged old card")
	_check(panel.video.stream.resource_path.ends_with("/guard.ogv") and panel.video.volume_db <= -70, context + ": original muted clip")


func _snapshot(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await _dialogue_shot(name)


func _size_sweep(panel: Control) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var old_size := root.size
	var old_scale: float = preferences.get_value("ui_scale")
	for scale: float in [1.0, 1.1]:
		preferences.set_value("ui_scale", scale)
		for width: int in [1280, 1600]:
			var pixels := Vector2i(width, width * 9 / 16)
			root.size = pixels
			await _steps(12)
			var label := "guard-layout-%d-%d" % [width, roundi(scale * 100)]
			_check(panel.get_global_rect().encloses(panel.frame.get_global_rect()), label + ": frame fits")
			_check(panel.content.get_parent().get_global_rect().encloses(panel.toggle.get_global_rect()), label + ": clip transport fully visible")
			await _snapshot(label)
	root.size = old_size
	preferences.set_value("ui_scale", old_scale)
	await _steps(6)


func _card() -> void:
	var id: String = host.story.lessons.back()
	if id != "guard":
		await super._card()
		return
	var initial_pov: bool = pc.is_first_person
	var initial_third: bool = pc.third_person_combat_look
	var initial_cursor: bool = pc._first_person_cursor
	var initial_resume: bool = pc._look_needs_resume
	var initial_look_key: int = preferences.get_keybind("combat_look")
	var initial_left_key: int = preferences.get_keybind("arm_left")
	var initial_right_key: int = preferences.get_keybind("arm_right")
	var panel: Control = hud.dialogue()
	await _steps(15)
	_expect_card(panel, pc.lesson_requires_mouse_look(), "Native first guard")
	await _snapshot("guard-native-first")
	await _size_sweep(panel)
	await super._card()
	_check(pc.is_first_person == initial_pov and not _arm_active(0) and not _arm_active(1), "Original guard dismissal preserves view and no held arms")
	preferences.set_keybind("combat_look", KEY_F6)
	preferences.set_keybind("arm_left", KEY_F7)
	preferences.set_keybind("arm_right", KEY_F8)
	for first: bool in [false, true]:
		pc.set_first_person(first)
		await _steps(4)
		for need: bool in [false, true]:
			if pc.lesson_requires_mouse_look() != need:
				_press(KEY_F6)
				await _steps(3)
			var context := ("first" if first else "third") + ("-cursor" if need else "-look")
			_check(pc.is_first_person == first and pc.lesson_requires_mouse_look() == need, context + ": native look intent")
			panel = hud.open_dialogue({"lesson": "guard"})
			await _steps(12)
			_expect_card(panel, need, context)
			await _snapshot("guard-" + context)
			var time: float = state.time_of_day
			_key(KEY_F7, true)
			_key(KEY_F8, true)
			await _steps(2)
			_check(not _arm_active(0) and not _arm_active(1) and state.time_of_day == time, context + ": held keys cannot activate world")
			_key(KEY_F7, false)
			_key(KEY_F8, false)
			# The real native transport, then Enter on Continue.
			_click_button(panel.toggle)
			await _steps(2)
			_check(panel.video.paused and state.is_paused, context + ": pause clip holds world")
			_click_button(panel.toggle)
			await _steps(2)
			_check(not panel.video.paused and state.is_paused, context + ": resume clip holds world")
			var replay := _button_in(panel, "Replay clip" if candidate else "Replay")
			_check(is_instance_valid(replay), context + ": replay exists")
			if is_instance_valid(replay):
				_click_button(replay)
				await _steps(2)
				_check(panel.video.is_playing() and state.is_paused, context + ": replay holds world")
			panel.resume.grab_focus()
			if need:
				_click_button(panel.resume)
			else:
				_press(KEY_ENTER)
			await _steps(4)
			_check(hud.dialogue() == null and not state.is_paused and pc.is_first_person == first, context + ": safe return to same POV")
			_check(not _arm_active(0) and not _arm_active(1), context + ": no leaked held arms")
			_check(pc.lesson_requires_mouse_look() == need, context + ": dismissal retains intent")
			if need:
				_press(KEY_F6)
				await _steps(3)
			_check(pc.is_mouse_look_active() and not pc.lesson_requires_mouse_look(), context + ": captured with correct live key")
			print("O1 readiness ",context," mouse_mode=",Input.mouse_mode," ready=",pc._solid_melee_ready()," can=",pc._can_use_melee()," weapon=",player.get_equipped_weapon_id()," airborne=",pc.is_foot_airborne()," focus=",pc._window_focused," hudblocks=",hud.blocks_world_input())
			_key(KEY_F7,true)
			await _steps(3)
			_check(_arm_active(0), context + ": keyboard guard enabled")
			_key(KEY_F7,false)
			await _steps(2)
			_key(KEY_F8,true)
			await _steps(3)
			_check(_arm_active(1), context + ": keyboard right-hand enabled")
			_key(KEY_F8,false)
			await _steps(2)
			for side: int in [0, 1]:
				_mouse_hand(side,true)
				await _steps(2)
				_check(_arm_active(side), context + ": mouse hand " + str(side))
				_mouse_hand(side,false)
				await _steps(2)
			_check(not _arm_active(0) and not _arm_active(1), context + ": hands released")
	# Exercise the real native focus-loss callbacks, in a controlled fixture.
	var old_follow: bool = pc.follow_window_focus
	var old_motion: bool = preferences.get_value("reduced_motion") == true
	pc.follow_window_focus = true
	pc._on_window_focus_exited()
	pc._on_window_focus_entered()
	_check(pc.lesson_requires_mouse_look(), "Native focus interruption requires explicit Look resume")
	preferences.set_value("reduced_motion", true)
	panel = hud.open_dialogue({"lesson": "guard"})
	await _steps(5)
	_expect_card(panel, true, "focus-recovery")
	_check(not panel.video.is_playing() and panel.still.visible and state.is_paused, "Reduced motion keeps original still and paused world")
	await _snapshot("guard-focus-recovery-reduced-motion")
	_click_button(panel.toggle)
	await _steps(4)
	_check(panel.video.is_playing() and state.is_paused, "Reduced motion permits voluntary clip playback")
	panel.resume.grab_focus()
	_press(KEY_ENTER)
	await _steps(3)
	_check(not state.is_paused and not pc.is_mouse_look_active(), "Focus interruption never silently captures after dismissal")
	_press(KEY_F6)
	await _steps(3)
	_check(pc.is_mouse_look_active() and not _arm_active(0) and not _arm_active(1), "Live Look resumes safely after focus interruption")
	pc.follow_window_focus = old_follow
	preferences.set_value("reduced_motion", old_motion)
	# Restore fixture to the exact incoming settings and viewport.
	preferences.set_keybind("combat_look", initial_look_key)
	preferences.set_keybind("arm_left", initial_left_key)
	preferences.set_keybind("arm_right", initial_right_key)
	pc.set_first_person(initial_pov)
	pc.third_person_combat_look = initial_third
	pc._first_person_cursor = initial_cursor
	pc._look_needs_resume = initial_resume
	pc._refresh_look_hud()
	await _steps(3)
	_check(host.story.lessons.count("guard") == 1 and seen.count("guard") == 1, "Diagnostic replays never duplicate story credit")
