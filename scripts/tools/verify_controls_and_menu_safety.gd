extends SceneTree
## Verifies the new movement controls (Space=Jump, C=Roll, Shift=Sprint, Ctrl=Crouch),
## unified Tribe Hub (Tab opens/closes, B=Build, K=Pack, zero retired C/V/R drawer shortcuts),
## v1->v2 Preferences migration, and menu open/close stuck-state prevention in 1P & 3P.

const Data = preload("res://scripts/core/game_data.gd")
const World = preload("res://scripts/core/world_layout.gd")
const Harness = preload("res://scripts/tools/verify_harness.gd")

var _checks := 0
var _failures := 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if cond:
		print("PASS " + msg)
	else:
		_failures += 1
		push_error("FAIL " + msg)


func _frames(n: int = 2) -> void:
	for _i in range(n):
		await physics_frame
		await process_frame


func _key(code: Key, pressed: bool, shift: bool = false) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	ev.shift_pressed = shift
	Input.parse_input_event(ev)


func _tap(code: Key, shift: bool = false) -> void:
	_key(code, true, shift)
	_key(code, false, shift)


func _mouse(pos: Vector2, button: MouseButton, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_index = button
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _run() -> void:
	if not Harness.isolated_user_data():
		push_error("Use isolated APPDATA and CHRIST_FALLOW_QA_APPDATA.")
		quit(1)
		return

	var prefs: Node = root.get_node("Preferences")
	var state: Node = root.get_node("GameState")

	# 1. Verify default bindings and retired key cleanup.
	_check(prefs.get_keybind("jump") == KEY_SPACE, "Default jump binding is Space")
	_check(prefs.get_keybind("roll") == KEY_C, "Default roll binding is C")
	_check(prefs.get_keybind("sprint_gallop") == KEY_SHIFT, "Default sprint/gallop binding is Shift")
	_check(prefs.get_keybind("crouch") == KEY_CTRL, "Default crouch binding is Ctrl")
	_check(prefs.get_keybind("build_drawer") == KEY_B, "Default build menu binding is B")
	_check(prefs.get_keybind("command_drawer") == KEY_TAB, "Default tribe menu binding is Tab")
	_check(prefs.get_keybind("colony_drawer") == 0 and prefs.get_keybind("perks_drawer") == 0
		and prefs.get_keybind("diplomacy_drawer") == 0 and prefs.get_keybind("faith_drawer") == 0,
		"Retired standalone drawer bindings return 0")
	var listed_actions: Array[String] = []
	for item: Array in prefs.keybind_order():
		listed_actions.append(str(item[0]))
	_check(not ("colony_drawer" in listed_actions) and not ("perks_drawer" in listed_actions)
		and not ("diplomacy_drawer" in listed_actions) and not ("faith_drawer" in listed_actions),
		"Settings Controls omits all retired standalone drawer actions")

	# 2. Verify v1 -> v2 Preferences config migration.
	var cfg := ConfigFile.new()
	cfg.set_value("keybinds", "jump", KEY_ALT)
	cfg.set_value("keybinds", "roll", KEY_SPACE)
	cfg.set_value("keybinds", "colony_drawer", KEY_C)
	cfg.set_value("keybinds", "warhorn", KEY_SEMICOLON)
	_check(cfg.save(prefs.PATH) == OK, "Wrote synthetic v1 preferences config")
	prefs._ready()
	await process_frame
	_check(prefs.get_keybind("jump") == KEY_SPACE and prefs.get_keybind("roll") == KEY_C,
		"v1->v2 migration upgrades default Alt/Space to Space/C")
	_check(prefs.get_keybind("warhorn") == KEY_SEMICOLON,
		"v1->v2 migration preserves custom user keybinds on untouched actions")
	prefs.reset_keybinds()
	prefs.save()

	# 3. Boot campaign and verify HUD consolidation & unified Tribe Hub.
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	if not state.start_new_campaign("Bram", "Controls QA", Data.Lineage.CRAG_BORN, World.DEFAULT_ID, true, 73121, false):
		push_error("FAIL Could not start campaign")
		quit(1)
		return
	state.skip_awakening_guide()
	await _frames(4)

	var pc: Node = state.player_controller
	var hud: Control = state.hud_controller
	var leader: CharacterBody3D = state.get_faction_leader(0)
	pc.follow_window_focus = false
	pc.k0_enabled = false

	_check(hud._drawer_links.size() == 2 and hud._drawer_links.has("BUILD") and hud._drawer_links.has("TRIBE"),
		"HUD drawer rail consolidated to Build [B] and Tribe [Tab]")
	_check("Build  B" in (hud._drawer_links["BUILD"] as Button).text and "Tribe  Tab" in (hud._drawer_links["TRIBE"] as Button).text,
		"HUD rail labels match live Build and Tribe keybinds")
	_check("[C] Roll" in hud._mobility_label.text and "[Space] Jump" in hud._mobility_label.text,
		"Vitals mobility hint shows [C] Roll and [Space] Jump")

	# Verify Shift+Tab does not open Tribe Hub, Tab opens & closes it, and V/R open no drawers and K opens the pack.
	_tap(KEY_TAB, true)
	await _frames(2)
	_check(not hud._drawer_panel.visible, "Shift+Tab does not toggle Tribe Hub")
	for retired_key: Key in [KEY_V, KEY_R]:
		_tap(retired_key)
		await _frames(2)
		_check(not hud._drawer_panel.visible, "Former drawer key %s does not open any drawer" % OS.get_keycode_string(retired_key))
		if pc.target_lock.engaged():
			_tap(KEY_V)
			await _frames(2)
			_check(not pc.target_lock.engaged(), "V releases nearby target before cursor-mode checks")

	_tap(KEY_TAB)
	await _frames(2)
	_check(hud._drawer_panel.visible and hud._active_tab == "COLONY" and hud._tribe_nav_bar.visible,
		"Tab opens unified Tribe Hub on Colony with top-level Tribe nav bar")
	_check(not hud._tribe_nav_links.has("RELIGION"), "Tribe Hub shows zero Faith tab while FAITH_ENABLED is false")
	for nav_tab in ["PACK", "PERKS", "DIPLOMACY", "MENU", "COLONY"]:
		(hud._tribe_nav_links[nav_tab] as Button).pressed.emit()
		await _frames(2)
		_check(hud._active_tab == nav_tab and hud._drawer_panel.visible, "Tribe Hub switches to " + nav_tab)
	_tap(KEY_TAB)
	await _frames(2)
	_check(not hud._drawer_panel.visible and hud._active_tab == "", "Pressing Tab while Tribe Hub is open closes it immediately")

	_tap(KEY_K)
	await _frames(2)
	_check(hud._active_tab == "PACK" and hud.blocks_world_input(), "K opens the pack and blocks world input")
	_tap(KEY_K)
	await _frames(2)
	_check(not hud._drawer_panel.visible and not hud.blocks_world_input(), "K closes the pack and releases world input")
	# 4. On-foot movement controls: Space=Jump, C=Roll, Ctrl=Crouch, Q=Grab Left without jumping.
	var site: Vector3 = state.ground_for_overhaul(leader.global_position + Vector3(0.0, 0.0, 6.0))
	leader.global_position = site
	leader.velocity = Vector3.ZERO
	pc.reset_cooldowns()
	await _frames(4)
	_tap(KEY_SPACE)
	await _frames(2)
	_check(pc._foot_jumps == 1 and not pc.is_dodge_evading(), "Space jumps on foot without triggering dodge roll")
	await _frames(40)
	_tap(KEY_C)
	await _frames(2)
	_check(pc.is_dodge_evading() and not hud._drawer_panel.visible, "C performs Dodge Roll and does not open Colony")
	await _frames(35)
	var crouch_before: bool = leader.is_crouching
	_tap(KEY_CTRL)
	await _frames(2)
	_check(leader.is_crouching != crouch_before, "Ctrl toggles stealth crouch")
	_tap(KEY_CTRL)
	await _frames(2)
	_key(KEY_Q, true)
	await _frames(3)
	_check(pc._foot_jumps == 0, "Q grabs left without triggering jump")
	_key(KEY_Q, false)
	await _frames(3)

	# 5. Stuck-state safety across 1P mouse-look, 3P combat-look, AND 3P settlement cursor mode.
	var center := root.get_visible_rect().size * 0.5
	for mode_spec: Array in [
		["1P mouse-look", true, true, true],
		["3P combat-look", false, true, true],
		["3P cursor", false, false, false],
	]:
		var mode_tag: String = str(mode_spec[0])
		var mode_1p: bool = bool(mode_spec[1])
		var want_capture: bool = bool(mode_spec[2])
		var test_melee: bool = bool(mode_spec[3])
		pc.set_first_person(mode_1p)
		if mode_1p:
			pc._first_person_cursor = not want_capture
		else:
			pc.third_person_combat_look = want_capture
		pc.sync_mouse_capture()
		await _frames(4)
		var expected_mode := Input.MOUSE_MODE_CAPTURED if want_capture else Input.MOUSE_MODE_VISIBLE
		_check(Input.mouse_mode == expected_mode, "%s starts in expected mouse mode" % mode_tag)

		for menu_spec: Array in [
			["Tribe [Tab]", func(): _tap(KEY_TAB), func(): _tap(KEY_TAB)],
			["Build [B]", func(): _tap(KEY_B), func(): _tap(KEY_B)],
			["World Map [M]", func(): _tap(KEY_M), func(): _tap(KEY_M)],
			["Pause [P]", func(): _tap(KEY_P), func(): _tap(KEY_P)],
			["Dialogue", func(): hud.open_dialogue({"speaker": "Veya", "subtitle": "Scout", "body": "Test", "choices": [{"label": "Leave", "action": func(): pass}]}), func(): hud.close_dialogue()],
		]:
			var mname: String = str(menu_spec[0])
			var opener: Callable = menu_spec[1]
			var closer: Callable = menu_spec[2]
			pc.reset_cooldowns()
			await _frames(2)
			if test_melee:
				_mouse(center, MOUSE_BUTTON_LEFT, true)
				_mouse(center, MOUSE_BUTTON_RIGHT, true)
			else:
				_key(KEY_Q, true)
			_key(KEY_T, true)
			leader.velocity = Vector3(0.0, 0.0, -4.0)
			await _frames(3)
			var solid = pc._chieftain_combat.solid
			if test_melee:
				var had_active: bool = solid != null and solid.any_active()
				_check(had_active and pc._thrust_key_held, "%s %s: armed held melee + thrust before opening menu" % [mode_tag, mname])
			else:
				_check(pc._thrust_key_held, "%s %s: armed thrust + grab before opening menu" % [mode_tag, mname])

			# Open menu while buttons/keys are still held!
			opener.call()
			await _frames(3)
			_check(hud.blocks_world_input() and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE,
				"%s %s: opening blocks world input and frees cursor" % [mode_tag, mname])
			_check((solid == null or not solid.any_active()) and not pc._thrust_key_held and not pc._physical_chief.holding(0),
				"%s %s: opening cancels held melee/grab and clears thrust latch" % [mode_tag, mname])
			_check(Vector2(leader.velocity.x, leader.velocity.z).length() < 0.01,
				"%s %s: opening zeroes horizontal ground velocity" % [mode_tag, mname])

			# Release keys/buttons while menu is still open, then close menu.
			if test_melee:
				_mouse(center, MOUSE_BUTTON_LEFT, false)
				_mouse(center, MOUSE_BUTTON_RIGHT, false)
			else:
				_key(KEY_Q, false)
			_key(KEY_T, false)
			await _frames(2)
			closer.call()
			await _frames(3)
			_check(not hud.blocks_world_input() and Input.mouse_mode == expected_mode,
				"%s %s: closing restores world input and mouse mode cleanly" % [mode_tag, mname])
			_check((solid == null or not solid.any_active()) and not pc._thrust_key_held and not pc._physical_chief.holding(0),
				"%s %s: zero phantom melee, grab or thrust latched after close" % [mode_tag, mname])

	# 6. Verify live rebind of Tribe Menu updates HUD button text and functions.
	prefs.set_keybind("command_drawer", KEY_N)
	await _frames(2)
	_check("Tribe  N" in (hud._drawer_links["TRIBE"] as Button).text, "Rebinding Tribe Menu updates HUD button label live")
	_tap(KEY_N)
	await _frames(2)
	_check(hud._drawer_panel.visible and hud.is_tribe_tab(hud._active_tab), "Rebound Tribe Menu key opens Tribe Hub")
	_tap(KEY_N)
	await _frames(2)
	_check(not hud._drawer_panel.visible, "Rebound Tribe Menu key closes Tribe Hub")
	prefs.reset_keybinds()
	await _frames(2)

	state.end_campaign()
	if _failures == 0:
		print("CONTROLS AND MENU SAFETY VERIFICATION PASSED (%d checks)" % _checks)
		quit(0)
	else:
		push_error("CONTROLS AND MENU SAFETY VERIFICATION FAILED (%d/%d)" % [_checks - _failures, _checks])
		quit(1)
