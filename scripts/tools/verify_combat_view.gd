extends "res://scripts/tools/verify_q3c.gd"
var pc
var vm
var hero
var foe
var pilot := "--thumb-pilot" in OS.get_cmdline_user_args()


func _exercise() -> void:
	# Restore normal motion for realistic feel & idle animation testing (verify_q3c defaults it to true).
	_prefs.set_value("reduced_motion", "--reduced-motion" in OS.get_cmdline_user_args())
	press(_shell._title, "Start")
	await frames(12)
	press(_shell._title, "Custom Battle")
	await frames(3)
	press(_shell._page, "Combat Test Sandbox")
	await frames(3)
	var page: Control = _shell._page
	_choose(page, "Weapon", "UNARMED")
	_choose(page, "Weapon", "UNARMED", 1)
	print("CONFIG ", page.config)
	press(page, "+ Add")
	await frames(2)
	seed(48119)
	press(page, "Start practice")
	await wait_launch()
	if not check(_game.is_testing_combat(), "Practice live"):
		return
	pc = _game.player_controller
	hero = _game.get_faction_leader(0)
	foe = _game.arena_bout.opponent_nodes[0]
	if not pc._fp_viewmodel.visible:
		key(KEY_Z)
	await frames(12)
	vm = pc._fp_viewmodel
	print("VIEW ", vm.visible, " ", vm._built_weapon_id, " ", vm._built_armor_id, " ", vm._built_offhand_id, " reduced=", _prefs.get_value("reduced_motion"), " pilot=", vm.thumb_pilot != null)
	await screenshot("entry")
	if not check(vm.visible and (vm.thumb_pilot != null) == pilot, "First person mode"):
		return
	check(_prefs.get_value("reduced_motion") == ("--reduced-motion" in OS.get_cmdline_user_args()), "Normal motion active in sandbox")
	await _verify_view()


func _key_hold(kc: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = kc
	ev.physical_keycode = kc
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _mouse_btn(btn: MouseButton, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = btn
	ev.position = root.get_visible_rect().get_center()
	ev.pressed = pressed
	root.push_input(ev, true)


func _mouse_move(dx: float, dy: float = 0.0) -> void:
	var ev := InputEventMouseMotion.new()
	ev.relative = Vector2(dx, dy)
	ev.screen_relative = Vector2(dx, dy)
	ev.position = root.get_visible_rect().get_center()
	root.push_input(ev, true)


func _verify_view() -> void:
	var enemies: Array = _game.arena_bout.opponent_nodes
	if not check(enemies.size() == 2 and pc.k1j_enabled, "Two opponents and K1j"):
		return
	var base: Vector3 = hero.global_position
	for i in 2:
		var actor = enemies[i]
		actor.set_physics_process(false)
		actor.global_position = base + Vector3(-1.5 if i == 0 else 1.5, 0, -5)
		_game.spatial_index.update_unit(actor)
	pc.cam_yaw = 0
	pc.fp_pitch = 0
	await frames(8)
	check(pc.camera.fov == 84.0, "Wider default")
	var settings = load("res://scripts/ui/settings_screen.gd").new()
	root.add_child(settings)
	await frames(3)
	for slider in settings.find_children("*", "HSlider", true, false):
		if slider.tooltip_text == "First-person field of view":
			slider.value = 90
			await frames(4)
			check(pc.camera.fov == 90.0, "FOV slider applies live")
			slider.value = 84
	root.remove_child(settings)
	settings.queue_free()
	await frames(8)
	print("LOCK READY ", pc._can_use_melee(), " UI ", pc._is_pointer_over_ui(), " LOOK ", pc._mouse_look_active, " YAW ", pc.cam_yaw)
	for candidate in enemies:
		print("CANDIDATE ", candidate.global_position - hero.global_position, " eligible ", pc.target_lock._eligible(pc, candidate), " visible ", pc.target_lock._visible(pc, candidate), " framed ", pc.camera.is_position_in_frustum(pc.target_lock._point(candidate)))
	_mouse_btn(MOUSE_BUTTON_MIDDLE, true)
	print("ACQUIRED ", pc.target_lock.engaged())
	_mouse_btn(MOUSE_BUTTON_MIDDLE, false)
	await frames(24)
	if not check(pc.target_lock.engaged(), "MMB acquires"):
		return
	await screenshot("lock-first")
	var initial: Node = pc.target_lock.target
	var prior_yaw: float = pc.cam_yaw
	initial.global_position.x += 1.0
	_game.spatial_index.update_unit(initial)
	await frames(22)
	check(absf(pc.cam_yaw - prior_yaw) > 5.0 and pc.target_lock.target == initial, "Camera tracks lateral movement")
	_mouse_btn(MOUSE_BUTTON_WHEEL_DOWN, true)
	await frames(25)
	check(pc.target_lock.engaged() and pc.target_lock.target != initial and pc.is_first_person, "Wheel cycles without zoom")
	var yaw: float = pc.cam_yaw
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	await frames(18)
	for i in 5:
		_mouse_move(26, 8)
		await frames(1)
	await frames(8)
	var wrist: Vector3 = vm._right_pivot.global_position
	var at: Vector2 = pc.camera.unproject_position(wrist)
	print("HOOK SCREEN ", at, " WRIST ", vm._right_pivot.position)
	check(pc.camera.is_position_in_frustum(wrist), "Wide hook wrist on screen")
	await screenshot("hook-wide")
	check(pc._chieftain_combat.solid.is_arm_active(1) and absf(pc.cam_yaw - yaw) < 0.4, "Stroke independent of camera")
	_mouse_btn(MOUSE_BUTTON_RIGHT, false)
	await frames(15)
	_mouse_btn(MOUSE_BUTTON_LEFT, true)
	await frames(18)
	for i in 5:
		_mouse_move(-26, 8)
		await frames(1)
	await frames(8)
	var left: Vector3 = vm._left_pivot.global_position
	print("LEFT HOOK SCREEN ", pc.camera.unproject_position(left))
	check(pc._chieftain_combat.solid.is_arm_active(0) and pc.camera.is_position_in_frustum(left), "Left hook wrist on screen")
	await screenshot("hook-left")
	_mouse_btn(MOUSE_BUTTON_LEFT, false)
	await frames(15)
	key(KEY_Z)
	await frames(24)
	check(not pc.is_first_person and pc.camera.fov == 58 and pc.target_lock.engaged(), "Third person retains lock and FOV")
	await screenshot("lock-third")
	key(KEY_V)
	await frames(4)
	check(not pc.target_lock.engaged(), "Hotkey unlock")
	key(KEY_V)
	await frames(15)
	if not check(pc.target_lock.engaged(), "Third person hotkey lock"):
		return
	var actor = pc.target_lock.target
	actor.global_position = base + Vector3.FORWARD * 30
	_game.spatial_index.update_unit(actor)
	# Check range before the arena leash corrects this synthetic teleport.
	pc.target_lock.advance(pc, 0.016, true)
	check(not pc.target_lock.engaged(), "Range release")
	actor.global_position = base + Vector3.FORWARD * 4
	_game.spatial_index.update_unit(actor)
	key(KEY_V)
	await frames(12)
	if not check(pc.target_lock.engaged(), "Relock"):
		return
	pc.target_lock.target.take_damage(99999, hero, 0)
	await frames(8)
	check(not pc.target_lock.engaged() and enemies.size() == 1, "KO clears target")
	var last = enemies[0]
	last.set_physics_process(true)
	last.global_position = base + Vector3.FORWARD * 2
	_game.spatial_index.update_unit(last)
	await frames(12)
	key(KEY_Z)
	await frames(8)
	last.take_damage(99999, hero, 0)
	await frames(5)
	check(pc.is_first_person and _game.arena_bout.has("verdict"), "First person holds the finishing impact")
	await frames(20)
	check(not pc.is_first_person, "Camera pulls back to show the fall")
	await screenshot("fall")
	var hp: float = hero.hp
	hero.take_damage(99999, last, 5)
	check(hero.hp == hp and _shell._battle_session._banner == null, "Post-hit immunity and delay")
	await frames(136)
	var session = _shell._battle_session
	if not check(is_instance_valid(session._banner) and not _game.is_paused and is_instance_valid(last), "Live result"):
		return
	await screenshot("win")
	var body = last._physical_body
	print("FALL ", last.global_position, " vs ", hero.global_position, " orbit ", _game.arena_bout.get("orbit"), " visible ", last.visible)
	check(is_instance_valid(body) and body.built and body.recovery != null, "Knockout holds physical recovery")
	if is_instance_valid(body) and body.built:
		var chest: Vector3 = body.parts[body._i_chest].global_position
		print("FLOOR ", _game.arena_bout.arena_pos, " MASK ", body.parts[body._i_chest].collision_mask, " layer ", body.parts[body._i_chest].collision_layer, " recovery ", body.recovery)
		print("CHEST ", chest, " height ", chest.y - hero.global_position.y, " screen ", pc.camera.unproject_position(chest))
		check(chest.y > hero.global_position.y - 0.04 and chest.y < hero.global_position.y + 0.85 and pc.camera.is_position_in_frustum(chest), "Downed body resting on ring floor")
	var start: Vector3 = hero.global_position
	_key_hold(KEY_D, true)
	await frames(26)
	_key_hold(KEY_D, false)
	check(hero.global_position.distance_to(start) > 0.5, "Winner can walk")
	check(last.has_meta("arena_down") and not last.is_dead, "Double stays down alive")
	press(session._banner, "Rematch")
	await frames(5)
	await wait_launch()
	var rival = _game.arena_bout.opponent_nodes[0]
	_game.get_faction_leader(0).take_damage(99999, rival, 5)
	await frames(165)
	await screenshot("loss")
	check(session.results.get("winner") == 1 and not _game.is_paused, "Live defeat")
	press(session._banner, "Back to Title")
	await frames(10)
	check(not _game.game_active, "Title teardown")
	if not _failed:
		print("COMBAT VIEW PASSED")
