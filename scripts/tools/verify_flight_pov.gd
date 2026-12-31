extends SceneTree
## O11 first-person flight on both flyers: POV input, look and heading, roll, viewmodel, HUD and continuity.
## --screens saves captures of glide, bank, dive and the view down. --large-ui checks the 110% interface.

const Farming = preload("res://scripts/core/farming_rules.gd")
const PROBE := "user://flight-pov-v5.json"
const CRUISE := 2

var _flight: Script
var _state: Node
var _main: Node
var _hud: Control
var _player: Node
var _prefs: Node
var _field := Vector3.INF
var _failures := 0
var _checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if not _check(not scratch.is_empty() and OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/")
			and RenderingServer.get_rendering_device() != null, "Isolated campaign data and Forward+"):
		quit(1)
		return
	_state = root.get_node("GameState")
	_prefs = root.get_node("Preferences")
	_flight = load("res://scripts/entities/flight_controller.gd")
	_prefs.set_value("ui_scale", 1.1 if "--large-ui" in OS.get_cmdline_user_args() else 0.9)
	_prefs.set_value("reduced_motion", false)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame
	_state.start_new_campaign("Enoch", "Flyers", GameData.Lineage.CRAG_BORN)
	_bind()
	_leader().equip_loadout("GREAT_SPEAR")
	_state.factions[0]["level"] = 14
	for i in range(20):
		await physics_frame
	_field = _open_field(_leader().global_position)
	if _check(_field != Vector3.INF, "An open field for takeoff"):
		for species: String in ["TERATORN", "AZHDARCHID"]:
			await _verify_species(species)
		await _verify_continuity()
	_state.end_campaign()
	root.remove_child(_main)
	_main.queue_free()
	await process_frame
	DirAccess.remove_absolute(PROBE)
	if _failures == 0:
		print("FLIGHT POV VERIFICATION PASSED (%d checks)" % _checks)
	quit(0 if _failures == 0 else 1)


func _bind() -> void:
	_player = _state.player_controller
	_hud = _state.hud_controller


func _leader() -> CharacterBody3D:
	return _state.get_faction_leader(0)


func _verify_species(species: String) -> void:
	var leader := _leader()
	var animal := _chieftain_flyer(species)
	var vm: Node3D = _player._fp_viewmodel
	# Every way to switch, on the ground and in the air.
	for where: String in ["on the ground", "in the air"]:
		if where == "in the air":
			_key(KEY_SPACE)
			_check(leader.airborne, "%s takes off" % species)
			for i in range(40):
				await physics_frame
			_check(not _player.is_first_person, "Takeoff keeps the third-person view")
			_aloft(animal, 30.0)
		_key(_prefs.get_keybind("pov_toggle"))
		await _settle()
		_check(_player.is_first_person and is_equal_approx(_player.camera.fov, 72.0), "Bound POV key enters first person on a %s %s" % [species, where])
		_click(_hud._pov_btn.get_global_rect().get_center())
		await _settle()
		_check(not _player.is_first_person, "The POV button leaves it %s" % where)
		_click(_hud._pov_btn.get_global_rect().get_center())
		await _settle()
		_check(_player.is_first_person, "The POV button enters it %s" % where)
		_wheel(MOUSE_BUTTON_WHEEL_DOWN)
		await _settle()
		_check(not _player.is_first_person, "Scrolling out leaves it %s" % where)
		for i in range(20):
			_wheel(MOUSE_BUTTON_WHEEL_UP)
		await _settle()
		_check(_player.is_first_person, "Scrolling in enters it %s" % where)
		if where == "on the ground":
			_check(_hud._fp_reticle.visible and _weapon_shown(vm), "The reticle and weapon show on the ground")
			_key(_prefs.get_keybind("pov_toggle"))
			await _settle()
	_check(not _hud._fp_reticle.visible and not _weapon_shown(vm), "The reticle, weapon and javelin hide in the air")
	_check(vm.visible and vm._right_pivot.visible and vm._left_pivot.visible, "Both forearms hold the strap")
	# The look is instant and the body follows at its turn rate.
	_aloft(animal, 30.0)
	animal.flight.heading = 0.0
	_player.cam_yaw = 0.0
	await physics_frame
	_drag(Vector2(-200, 0))
	var yaw: float = _player.cam_yaw
	_check(absf(yaw - 48.0) < 0.5, "The look turns at once (%.1f°)" % yaw)
	for i in range(10):
		await physics_frame
	_check(absf(animal.flight.heading) < 0.01 and absf(leader.rotation.y) < 0.01, "Looking around does not turn the body")
	_player.cam_yaw = -120.0
	var rate := deg_to_rad(float(Farming.MOUNT_RULES[species]["turn_rate"]))
	_hold(KEY_W, true)
	var before: float = leader.rotation.y
	for i in range(30):
		await physics_frame
	var turned := absf(angle_difference(before, leader.rotation.y))
	_check(turned > rate * 0.4 and turned <= rate * 31.0 / 60.0 + 0.01, "The body turns at %.0f°/s (%.1f° in half a second)" % [rad_to_deg(rate), rad_to_deg(turned)])
	for i in range(15):
		await physics_frame
	var roll := rad_to_deg(_player.camera.global_basis.get_euler().z)
	_check(absf(roll) > 4.0 and absf(roll) <= 8.05, "The camera rolls in a turn (%.1f°)" % roll)
	_check(signf(roll) == -signf(animal.flight.bank) and signf(animal._animal_pivot.rotation.z) == signf(animal.flight.bank), "Camera and body bank with the turn")
	var eye: Vector3 = _player.camera.global_position
	_check(eye.distance_to(animal.global_position) < 4.0, "The eye stays at the saddle")
	await _capture("%s_bank" % species.to_lower())
	_player.set_first_person(false)
	_player.target_cam_distance = 12.0
	for i in range(20):
		_player.cam_yaw = rad_to_deg(animal.flight.heading) - 120.0
		await physics_frame
	await _capture("%s_bank_tp" % species.to_lower())
	_player.set_first_person(true)
	_prefs.set_value("reduced_motion", true)
	for i in range(5):
		await physics_frame
	var still: Vector3 = animal._animal_pivot.position
	for i in range(5):
		await physics_frame
	_check(absf(_player.camera.global_basis.get_euler().z) < 0.001 and animal._animal_pivot.position.is_equal_approx(still), "Reduced Motion has no roll and no wingbeat sway")
	_prefs.set_value("reduced_motion", false)
	_hold(KEY_W, false)
	for i in range(120):
		await physics_frame
	_check(absf(_player.camera.global_basis.get_euler().z) < 0.02, "The roll levels out in a glide")
	_player.cam_yaw = rad_to_deg(animal.flight.heading)
	_player.fp_pitch = -6.0
	await _settle()
	await _capture("%s_glide" % species.to_lower())
	# The dock and banner at this interface scale, in both points of view.
	for pov: bool in [true, false]:
		_player.set_first_person(pov)
		for share: float in [0.8, 0.2]:
			animal.flight_stamina = share
			for i in range(30):
				await process_frame
			var view := root.get_visible_rect()
			var label := "%s %s %d%%" % [species, "first person" if pov else "third person", roundi(share * 100.0)]
			_check(_hud._flight_row.is_visible_in_tree() and view.encloses(_hud._flight_row.get_global_rect()), "The stamina bar fits: %s" % label)
			_check(view.encloses(_hud._blessing_label.get_global_rect()) and view.encloses(_hud._javelin_label.get_global_rect())
				and "[Shift] Descend" in _hud._blessing_label.text, "The flight hints fit: %s" % label)
			_check(_fits(_hud._flight_label) and _fits(_hud._blessing_label) and _fits(_hud._javelin_label), "The flight text is not cut off: %s" % label)
			if share < 0.25:
				_check(_hud._flight_banner.visible and view.encloses(_hud._flight_banner.get_global_rect()) and _hud._flight_label.text.begins_with("▲"), "The low stamina warning shows: %s" % label)
				await _capture("%s_hud_%s" % [species.to_lower(), "fp" if pov else "tp"])
	animal.flight_stamina = 1.0
	_player.set_first_person(true)
	_aloft(animal, 45.0)
	animal.flight.heading = 0.0
	_player.cam_yaw = 0.0
	_player.fp_pitch = -6.0
	_hold(KEY_SHIFT, true)
	for i in range(30):
		await physics_frame
	var nose: float = (animal._animal_pivot.global_basis * Vector3.BACK).y
	_check(animal.flight.climb < -5.0 and nose < -0.05, "A dive points the nose down (%.2f)" % nose)
	await _capture("%s_dive" % species.to_lower())
	_hold(KEY_SHIFT, false)
	_hold(KEY_SPACE, true)
	for i in range(20):
		await physics_frame
	nose = (animal._animal_pivot.global_basis * Vector3.BACK).y
	_check(nose > 0.05, "A climb points the nose up (%.2f)" % nose)
	_hold(KEY_SPACE, false)
	_player.fp_pitch = -65.0
	for i in range(20):
		await physics_frame
	await _capture("%s_down" % species.to_lower())
	_player.fp_pitch = -6.0
	_player.set_first_person(false)
	for i in range(40):
		await physics_frame
	await _capture("%s_third" % species.to_lower())
	_player.set_first_person(true)
	# Landing keeps the view and brings the weapon back.
	_aloft(animal, 14.0)
	for i in range(1800):
		if animal.flight.phase == CRUISE and _flight.landing_refusal(animal, leader.global_position, leader).is_empty():
			_key(KEY_E)
		await physics_frame
		if not leader.airborne:
			break
	for i in range(5):
		await process_frame
	_check(not leader.airborne and _player.is_first_person and _hud._fp_reticle.visible and _weapon_shown(vm), "Landing keeps first person and brings back the reticle and weapon")
	_player.set_first_person(false)
	_clear_mount()
	await physics_frame


func _verify_continuity() -> void:
	var animal := _chieftain_flyer("AZHDARCHID")
	var id: int = animal.livestock_id
	_aloft(animal, 30.0)
	_player.set_first_person(true)
	for i in range(5):
		await physics_frame
	_check(_state.save_game(PROBE) and _state.load_game(PROBE), "Reload in first-person flight")
	for i in range(10):
		await physics_frame
	_bind()
	animal = _player._mounted_animal
	_check(animal != null and animal.livestock_id == id and not _leader().airborne and _player.is_first_person, "The reload lands the flyer and keeps first person")
	_check(_hud._fp_reticle.visible and _player._fp_viewmodel.visible and _weapon_shown(_player._fp_viewmodel), "The reticle and weapon are back after the reload")
	_check(animal.flight_state == "grounded" and not _flight.is_airborne(animal), "The reloaded flyer stands")
	_aloft(animal, 25.0)
	for i in range(5):
		await physics_frame
	var fallen := _leader()
	var heir: Node = _state.faction_controllers[0].spawn_colonist(_state.ground_for_overhaul(_field + Vector3(4, 0, 0)),
		GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.FORAGER)
	heir.equip_loadout("STONE_SPEAR", "NONE")
	fallen._die(null, -1)
	for i in range(5):
		await physics_frame
	_check(_leader() != fallen and not _player.is_airborne() and _player.is_first_person and _hud._fp_reticle.visible, "Succession leaves the sky and keeps first person")
	_check(_player._fp_viewmodel.visible and _weapon_shown(_player._fp_viewmodel), "The successor holds a weapon")
	_check(absf(_player.camera.global_basis.get_euler().z) < 0.001, "No roll is left over")


func _weapon_shown(vm: Node3D) -> bool:
	for mount: Node3D in [vm._spear_mount, vm._javelin_mount]:
		if mount != null and mount.is_visible_in_tree():
			return true
	return false


func _fits(label: Label) -> bool:
	return label.get_minimum_size().x <= label.size.x + 0.5 and label.get_visible_line_count() >= label.get_line_count()


func _chieftain_flyer(species: String) -> CharacterBody3D:
	_clear_mount()
	var leader := _leader()
	leader.hp = leader.max_hp
	leader.global_position = _state.ground_for_overhaul(_field)
	leader.velocity = Vector3.ZERO
	_state.spatial_index.update_unit(leader)
	var animal: CharacterBody3D = _state.world_node._spawn_animal(species, leader.global_position)
	animal.domesticate(0, leader.global_position)
	animal.training_feeds = Farming.MOUNT_TRAINING
	_player._mount_livestock(animal, true)
	return animal


func _clear_mount() -> void:
	var animal: Variant = _player._mounted_animal
	if not is_instance_valid(animal):
		return
	if _leader().airborne:
		animal.flight.settle(animal, _leader(), _state.ground_for_overhaul(_leader().global_position))
	_player.dismount_from(animal)
	animal.free()


func _aloft(animal: CharacterBody3D, high: float) -> void:
	animal.flight.take_off(animal, _leader())
	animal.flight.phase = CRUISE
	animal.flight.speed = Farming.FLIGHT_GLIDE_SPEED
	_leader().global_position = _state.ground_for_overhaul(_field) + Vector3.UP * high
	animal.global_position = _leader().global_position
	_state.spatial_index.update_unit(_leader())
	_player._sync_flight_change()


func _settle() -> void:
	for i in range(3):
		await physics_frame
	await process_frame


func _capture(title: String) -> void:
	if not "--screens" in OS.get_cmdline_user_args():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://%s.png" % title)


func _open_field(origin: Vector3) -> Vector3:
	var nav: RefCounted = _state.get_overhaul_navigation()
	for ring in range(2, 24):
		for turn in range(16):
			var center: Vector3 = _state.ground_for_overhaul(origin + Vector3.RIGHT.rotated(Vector3.UP, TAU * turn / 16.0) * 14.0 * ring)
			if not _flight.ground_problem(center, 4.0).is_empty():
				continue
			var clear := true
			for i in range(16):
				var rim: Vector3 = _state.ground_for_overhaul(center + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16.0) * 36.0)
				if absf(rim.y - center.y) > 6.0 or not nav.can_traverse(center, rim):
					clear = false
					break
			if clear and _state.spatial_index.query_buildings_in_radius(center, 40.0).is_empty():
				return center
	return Vector3.INF


func _drag(relative: Vector2) -> void:
	var at := root.get_visible_rect().size * 0.5
	_mouse(at, MOUSE_BUTTON_RIGHT, true)
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.relative = relative
	motion.button_mask = MOUSE_BUTTON_MASK_RIGHT
	root.push_input(motion, true)
	_mouse(at, MOUSE_BUTTON_RIGHT, false)


func _click(at: Vector2) -> void:
	_mouse(at, MOUSE_BUTTON_LEFT, true)
	_mouse(at, MOUSE_BUTTON_LEFT, false)


func _wheel(button: MouseButton) -> void:
	_mouse(root.get_visible_rect().size * 0.5, button, true)


func _mouse(at: Vector2, button: MouseButton, pressed: bool) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	root.push_input(motion, true)
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = button
	event.pressed = pressed
	root.push_input(event, true)


func _hold(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)


func _check(condition: bool, message: String) -> bool:
	_checks += 1
	if condition:
		print("PASS ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)
	return condition
