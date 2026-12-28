extends SceneTree

const Stroke = preload("res://scripts/tools/verify_harness.gd")
## Forward+ verification probe & optional screenshot capture for First-Person POV Mode.
## Run with isolated APPDATA and CHRIST_FALLOW_QA_APPDATA.

const Farming = preload("res://scripts/core/farming_rules.gd")

var _game: Node
var _data: Node
var _shell: Node
var _failed := false
var _screens := false
var _out := ""


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, caption: String) -> void:
	if condition:
		print("PASS ", caption)
	else:
		push_error("FAIL " + caption)
		_failed = true


func frames(count: int = 2) -> void:
	for _i in range(count):
		await process_frame


func physics_frames(count: int = 2) -> void:
	for _i in range(count):
		await physics_frame


func screenshot(img_name: String) -> void:
	if not _screens:
		return
	await frames()
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	check(img.save_png(_out.path_join(img_name + ".png")) == OK, "screenshot " + img_name + " " + str(img.get_size()))


func key_event(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	root.push_input(event, true)


func key(code: Key) -> void:
	key_event(code, true)
	key_event(code, false)


func move_pointer(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	root.push_input(motion, true)


func mouse_button(pos: Vector2, button_index: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = pos
	event.global_position = pos
	event.button_index = button_index
	event.pressed = pressed
	root.push_input(event, true)


func wheel(button_index: MouseButton, pos: Vector2) -> void:
	move_pointer(pos)
	mouse_button(pos, button_index, true)


func click_at(pos: Vector2, button_index: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	move_pointer(pos)
	mouse_button(pos, button_index, true)
	mouse_button(pos, button_index, false)


func drag_look(relative: Vector2, pos: Vector2) -> void:
	mouse_button(pos, MOUSE_BUTTON_RIGHT, true)
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.relative = relative
	motion.button_mask = MOUSE_BUTTON_MASK_RIGHT
	root.push_input(motion, true)
	mouse_button(pos, MOUSE_BUTTON_RIGHT, false)


func look(relative: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_visible_rect().get_center()
	motion.relative = relative
	motion.screen_relative = relative
	root.push_input(motion, true)


func button_in(scope: Node, label: String) -> Button:
	for node in scope.find_children("*", "Button", true, false):
		var btn := node as Button
		if btn != null and btn.text.to_lower() == label.to_lower() and btn.is_visible_in_tree() and not btn.disabled:
			return btn
	return null


func press(scope: Node, label: String) -> void:
	var button := button_in(scope, label)
	check(button != null and button.is_visible_in_tree() and not button.disabled, "button " + label)
	if button != null:
		button.grab_focus()
		key(KEY_ENTER)


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Set APPDATA and CHRIST_FALLOW_QA_APPDATA to the same isolated directory.")
		quit(1)
		return
	seed(17394)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out = arg.trim_prefix("--out-dir=")
			_screens = true
	if _screens and (not _out.is_absolute_path() or DirAccess.make_dir_recursive_absolute(_out) != OK):
		push_error("Pass a writable absolute --out-dir.")
		quit(1)
		return

	_game = root.get_node("GameState")
	_data = root.get_node("GameData")
	var title_scene := load("res://scenes/ui/title_screen.tscn") as PackedScene
	_shell = title_scene.instantiate()
	root.add_child(_shell)
	await frames(3)

	press(_shell._title, "Start")
	await frames(14)
	press(_shell._title, "New Game")
	await frames(3)
	press(_shell._page, "Awaken in the Valley")
	var deadline := Time.get_ticks_msec() + 120000
	while _shell._launching and Time.get_ticks_msec() < deadline:
		await process_frame
	await frames(12)

	var hud: Control = _game.hud_controller
	var pc: Node = _game.player_controller
	var leader: CharacterBody3D = pc.leader_unit
	check(_game.game_active and is_instance_valid(pc) and is_instance_valid(leader) and is_instance_valid(hud), "Campaign started for First-Person POV checks")

	# 1. Default Third-Person baseline
	check(pc.is_first_person == false, "Starts in Third-Person POV")
	check(hud._pov_btn != null and hud._pov_btn.text == "POV: 3rd  Z", "HUD shows POV: 3rd  Z by default")
	check(hud._fp_reticle != null and not hud._fp_reticle.visible, "Reticle is hidden in Third-Person POV")
	check(pc._fp_viewmodel.get_child_count() == 0 and leader._cached_fp_meshes.is_empty(), "Third-person startup leaves the POV meshes and viewmodel unbuilt")

	# 2. Lineage eye-height scaling check
	var orig_lin: int = int(leader.lineage)
	leader.lineage = _data.Lineage.SWIFT_KIN
	var eye_swift: float = leader.get_eye_height()
	leader.lineage = _data.Lineage.CRAG_BORN
	var eye_crag: float = leader.get_eye_height()
	leader.lineage = _data.Lineage.GOLIATH
	var eye_goliath: float = leader.get_eye_height()
	leader.lineage = orig_lin
	check(eye_swift < eye_crag and eye_crag < eye_goliath, "Eye height scales cleanly by lineage (%.2f < %.2f < %.2f)" % [eye_swift, eye_crag, eye_goliath])

	await _verify_mouse_capture(pc, hud)

	# 3. Enter First-Person via Z hotkey
	key(KEY_Z)
	await physics_frames(2)
	await frames(2)
	check(pc.is_first_person == true, "Z enters First-Person POV")
	check(is_equal_approx(pc.camera.fov, 84.0) and is_equal_approx(pc.camera.near, 0.08), "First-Person POV uses 84 degree FOV and 0.08 m near clip")
	check(hud._pov_btn.text == "POV: 1st  Z" and hud._pov_btn.button_pressed, "HUD POV button updates to POV: 1st  Z")
	check(hud._fp_reticle.visible, "First-Person center reticle appears in HUD")
	check(leader.is_first_person_hidden(), "Leader third-person meshes switch to shadow-only occlusion mode")
	check(leader._cached_fp_meshes.size() > 0, "Leader caches MeshInstance3D nodes for zero-traversal POV switching (%d)" % leader._cached_fp_meshes.size())
	check(_body_hidden(leader), "Leader body keeps its shadow while accessories leave the camera and shadow pass")
	check(not leader._hp_bg.visible and not leader._hp_fill.visible and not leader._leader_nameplate.visible, "Leader overhead HP and nameplate hide in First-Person POV")
	check(pc._fp_viewmodel != null and pc._fp_viewmodel.visible, "First-Person hand viewmodel is visible")
	var fists: Node3D = pc._fp_viewmodel
	check(not fists._spear_mount.visible and not fists._javelin_mount.visible
		and fists._right_pivot.has_node("Fist") and fists._left_pivot.has_node("Fist"),
		"The unarmed viewmodel shows skin fists and hides both weapon mounts")
	var fist_mesh: MeshInstance3D = fists._right_pivot.get_node("Fist") as MeshInstance3D
	check(fist_mesh != null and fist_mesh.mesh is ArrayMesh and fist_mesh.mesh.get_faces().size() >= 36 * 9
		and fist_mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"Bare hands are sculpted clenched fists, not spheres, with shadows off")
	check(_arms_attached(fists), "Each bare forearm meets an upper arm at the elbow that runs back past the camera")
	await screenshot("fp_00a_fists_rest_pov")
	Stroke.arm(self, true)
	Stroke.arm(self, true, MOUSE_BUTTON_LEFT)
	await physics_frames(3)
	check(pc._chieftain_combat.guarding and fists._right_pivot.position.z < fists._REST_RIGHT_POS.z and fists._left_pivot.position.z < fists._REST_LEFT_POS.z, "Holding both buttons extends both hands")
	check(_arms_attached(fists), "The guard keeps both upper arms joined at the elbow")
	Stroke.arm(self, false)
	Stroke.arm(self, false, MOUSE_BUTTON_LEFT)
	var center := root.get_visible_rect().size * 0.5
	mouse_button(center, MOUSE_BUTTON_LEFT, true)
	var flick := InputEventMouseMotion.new()
	flick.relative = Vector2(-45.0, 0.0)
	flick.position = center
	flick.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(flick, true)
	await physics_frames(10)
	check(fists._left_pivot.position.z < fists._REST_LEFT_POS.z - 0.07
		and not pc._chieftain_combat.solid.is_arm_active(1) and fists._returning(),
		"A left directional punch stays live as the released right fist recovers")
	await physics_frames(9)
	check(fists._left_pivot.position.z < fists._REST_LEFT_POS.z - 0.07
		and is_equal_approx(float(fists._right_pivot.position.z), float(fists._REST_RIGHT_POS.z)),
		"The right fist returns to rest independently of the left punch")
	check(_arms_attached(fists), "The extended punch keeps the upper arm joined at the elbow")
	await screenshot("fp_00b_fist_punch_pov")
	Stroke.arm(self, false, MOUSE_BUTTON_LEFT)
	pc.reset_cooldowns()
	leader.equip_loadout("GREAT_SPEAR")
	await physics_frames(2)
	var preferences := root.get_node("Preferences")
	for scale in [0.9, 1.1]:
		preferences.set_value("ui_scale", scale)
		await frames(2)
		var squad_rect: Rect2 = hud._squad_bar.get_global_rect()
		check(root.get_visible_rect().encloses(squad_rect) and squad_rect.encloses(hud._pov_btn.get_global_rect()), "POV button and squad bar fit at %d%% interface scale" % roundi(scale * 100.0))
	preferences.set_value("ui_scale", 1.0)

	# 4. Look rotation, viewmodel look sway, & camera-aligned strafe check
	var initial_yaw: float = pc.cam_yaw
	look(Vector2(-125.0, -40.0))
	check(pc.is_mouse_look_active() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		and is_equal_approx(pc.cam_yaw, initial_yaw + 30.0) and not pc._rmb_dragging,
		"First-person look responds to mouse motion with no button held")
	check(pc._fp_viewmodel._look_sway_rot.length() > 0.2, "First-Person look delta induces angular viewmodel sway")
	await physics_frames(2)
	var yaw_rad_before: float = deg_to_rad(pc.cam_yaw)
	# Stage the same open lane used for the weapons below. The random
	# awakening spot can put a solid prop immediately on the left.
	var camp_origin: Vector3 = _game.factions[0]["camp_position"]
	leader.global_position = _game.ground_for_overhaul(camp_origin + Vector3.BACK * 4.5)
	_game.spatial_index.update_unit(leader)
	await physics_frames(12)
	var strafe_from: Vector3 = leader.global_position
	var ev_a := InputEventKey.new()
	ev_a.keycode = KEY_A
	ev_a.pressed = true
	Input.parse_input_event(ev_a)
	Input.flush_buffered_events()
	await physics_frames(28)
	var moved_vel: Vector3 = (leader.global_position - strafe_from) * (60.0 / 28.0)
	var yaw_rad_after: float = leader.rotation.y
	var ev_a_rel := InputEventKey.new()
	ev_a_rel.keycode = KEY_A
	ev_a_rel.pressed = false
	Input.parse_input_event(ev_a_rel)
	await physics_frames(2)
	check(Vector2(moved_vel.x, moved_vel.z).length() > 1.0 and absf(angle_difference(yaw_rad_before, yaw_rad_after)) < 0.05,
		"First-Person A strafe moves laterally while keeping facing aligned to camera yaw (%s, %.3f rad)" % [moved_vel, angle_difference(yaw_rad_before, yaw_rad_after)])
	for _decay in range(28):
		await physics_frames(1)
	check(pc._fp_viewmodel._look_sway_rot.length() < 0.2, "First-Person viewmodel look sway decays smoothly back to rest")

	await _verify_hud_blocking(pc, hud)

	# Stage crisp Stone Age camp scene for visual captures
	_game.skip_awakening_guide()
	if is_instance_valid(hud._tutorial_panel):
		hud._tutorial_panel.hide()
	_game.time_of_day = 11.0 # Bright crisp midday lighting
	var fc0: Node = _game.faction_controllers[0]
	var fc5: Node = _game.faction_controllers[5]
	for w_unit in _game.get_faction_units(-1, true):
		w_unit.convert_to_faction(0, false)
	_game.factions[0]["is_founded"] = true
	fc0.spawn_building("CAMPFIRE", camp_origin + Vector3(0.0, 0.0, -4.5), 0.0, true)
	fc0.spawn_building("SLEEPING_HUT", camp_origin + Vector3(-5.8, 0.0, -8.0), 0.45, true)
	fc0.spawn_building("SACRED_TOTEM", camp_origin + Vector3(5.2, 0.0, -7.2), -0.35, true)
	fc0.spawn_colonist(camp_origin + Vector3(-4.2, 0.0, -6.2), _data.Lineage.CRAG_BORN, _data.Gender.FEMALE, _data.Role.FORAGER)
	var background_guard: Node = fc0.spawn_colonist(camp_origin + Vector3(3.6, 0.0, -5.8),
		_data.Lineage.GOLIATH, _data.Gender.MALE, _data.Role.WARRIOR)
	background_guard.set_physics_process(false)

	leader.global_position = camp_origin + Vector3(0.0, 0.0, 4.5)
	_game.spatial_index.update_unit(leader)
	pc.cam_yaw = 0.0 # Facing -Z toward the camp
	pc.fp_pitch = -7.0
	await physics_frames(4)
	await frames(4)
	await screenshot("fp_01_village_spear_pov")

	# 6. First-person directional weapon contact and viewmodel tracking
	if is_instance_valid(hud._inspector_panel):
		hud._inspector_panel.close()
	var foe1: Node = fc5.spawn_colonist(leader.global_position + Vector3(0.0, 0.0, -1.65), _data.Lineage.CAVEMAN, _data.Gender.MALE, _data.Role.WARRIOR, false, false, true)
	foe1.set_role_and_class(_data.Role.WARRIOR, _data.WarriorClass.BRUTE)
	# A counterattack can stagger the chieftain and cancel the swing mid-capture.
	foe1.set_physics_process(false)
	foe1.max_hp = 1000.0
	foe1.hp = 1000.0
	foe1.armor = 0.0
	foe1.global_position = leader.global_position + Vector3.FORWARD * 1.46
	_game.spatial_index.update_unit(foe1)
	foe1.look_at(leader.global_position, Vector3.UP)
	var foe1_hp_before: float = float(foe1.hp)
	pc.cam_yaw = 0.0
	pc.fp_pitch = -8.0
	pc.reset_cooldowns()
	await physics_frames(4)
	Stroke.arm(self, true)
	Stroke.arm(self, true, MOUSE_BUTTON_LEFT)
	await physics_frames(3)
	for frame in 12:
		Stroke.drag_arm(self, Vector2(14.0, 0.0))
		await physics_frame
	check(absf(pc._fp_viewmodel._right_pivot.rotation_degrees.y) > 10.0, "First-person side swing tracks the weapon across the viewport")
	for frame in 40:
		Stroke.drag_arm(self, Vector2(-20.0, 0.0))
		await physics_frame
		if foe1.hp < foe1_hp_before:
			break
	await screenshot("fp_02_melee_cleave_pov")
	Stroke.arm(self, false, MOUSE_BUTTON_LEFT)
	Stroke.arm(self, false)
	await physics_frames(18)
	check(float(foe1.hp) < foe1_hp_before, "First-person side swing damages an enemy straight ahead (%s)" % pc._chieftain_combat.solid.last_stop_kind)

	for pitch: float in [-28.0, 24.0]:
		pc.fp_pitch = pitch
		pc._attack_cd = 0.0
		var before: float = foe1.hp
		await physics_frames(1)
		var swing_origin: Vector3 = leader.global_position + Vector3.UP * leader.get_eye_height() * 0.76
		_teleport_unit(foe1, pc.camera.global_position + pc.camera.global_basis * Vector3(0.17, -0.19, -1.8) - Vector3.UP * 1.1)
		await Stroke.thrust(self)
		await physics_frames(14)
		check(foe1.hp < before, "First-person thrust connects with a target along the %+.0f degree swing" % pitch)

	if is_instance_valid(foe1):
		foe1.is_dead = true
		foe1._unregister_from_index()
		foe1.hide()
		foe1.queue_free()
	await physics_frames(2)

	# Check the work pose, live dodge-roll input and blessing pose.
	var rest_r: Vector3 = pc._fp_viewmodel._right_pivot.position
	var rest_l: Vector3 = pc._fp_viewmodel._left_pivot.position
	pc._fp_viewmodel.trigger_action("WORK", 0.30)
	await physics_frames(4)
	check(pc._fp_viewmodel._tool_mount.visible and not pc._fp_viewmodel._spear_mount.visible and pc._fp_viewmodel._right_pivot.position != rest_r,
		"First-Person WORK action swaps spear for mallet and animates strike")
	var roll_origin: Vector3 = leader.global_position
	if is_instance_valid(hud._inspector_panel):
		hud._inspector_panel.close()
	pc.recover_festival_stamina(26.0)
	key(root.get_node("Preferences").get_keybind("roll"))
	await physics_frames(10)
	check(pc.is_dodge_evading() and pc._fp_viewmodel._right_pivot.position.y < rest_r.y - 0.05
		and pc._fp_viewmodel._left_pivot.position.y < rest_l.y - 0.04 and absf(pc.camera.global_rotation.z) > 0.04, "C tucks the first-person arms and dips the camera during a dodge roll")
	await physics_frames(17)
	_teleport_unit(leader, roll_origin)
	leader.velocity = Vector3.ZERO
	pc._fp_viewmodel.trigger_action("BLESSING", 0.40)
	await physics_frames(6)
	check(pc._fp_viewmodel._right_pivot.position.y > rest_r.y + 0.04 and pc._fp_viewmodel._left_pivot.position.y > pc._fp_viewmodel._REST_LEFT_POS.y + 0.04,
		"First-Person BLESSING raises both arms skyward")
	for _settle in range(30):
		await physics_frames(1)

	# 7. First-Person 3D Javelin Throw (F)
	if is_instance_valid(hud._inspector_panel):
		hud._inspector_panel.close()
	var foe2: Node = fc5.spawn_colonist(leader.global_position + Vector3(0.0, 0.0, -12.5), _data.Lineage.CAVEMAN, _data.Gender.MALE, _data.Role.WARRIOR, false, false, true)
	foe2.set_role_and_class(_data.Role.WARRIOR, _data.WarriorClass.SPEARMAN)
	_game.spatial_index.update_unit(foe2)
	foe2.look_at(leader.global_position, Vector3.UP)
	pc.cam_yaw = 0.0
	pc.fp_pitch = -1.5
	pc._javelin_cd = 0.0
	await physics_frames(1)
	var proj_before: int = _game.projectiles_container.get_child_count()
	key(KEY_F)
	await physics_frames(4)
	var vm: Node3D = pc._fp_viewmodel
	check(_game.projectiles_container.get_child_count() == proj_before and vm._javelin_mount.visible
		and vm._javelin_mount.get_parent() == vm._right_pivot and not vm._spear_mount.visible,
		"The held javelin replaces the right-hand spear before release")
	await screenshot("fp_03_javelin_throw_pov")
	await physics_frames(15)
	check(_game.projectiles_container.get_child_count() > proj_before or float(foe2.hp) < float(foe2.max_hp),
		"First-Person Javelin throw launches projectile toward crosshair")
	for p in _game.projectiles_container.get_children():
		p.queue_free()
	if is_instance_valid(foe2):
		foe2.is_dead = true
		foe2._unregister_from_index()
		foe2.hide()
		foe2.queue_free()
	await physics_frames(2)

	# 8. First-Person Blueprint Building placement mode
	if is_instance_valid(hud._inspector_panel):
		hud._inspector_panel.close()
	pc.cam_yaw = 22.0
	pc.fp_pitch = -16.0
	pc.enter_build_mode("SLEEPING_HUT")
	await physics_frames(3)
	var bp_dist: float = leader.global_position.distance_to(pc._blueprint_ghost.global_position)
	check(pc.is_build_mode and is_instance_valid(pc._blueprint_ghost) and bp_dist >= 2.3 and bp_dist <= 14.5,
		"First-Person blueprint ghost projects in front of leader within 2.4..14m (%.2fm)" % bp_dist)
	await screenshot("fp_04_blueprint_build_pov")
	pc.exit_build_mode()
	await frames(2)

	# 9. Mounted Mammoth First-Person POV
	_game.factions[0]["level"] = 11
	if is_instance_valid(hud._inspector_panel):
		hud._inspector_panel.close()
	var mammoth: Node3D = _game.world_node._spawn_animal("MAMMOTH", camp_origin + Vector3(1.5, 0.0, 5.5))
	mammoth.owner_faction = 0
	mammoth.training_feeds = Farming.MOUNT_TRAINING
	mammoth.maturity_remaining = 0.0
	mammoth.is_aggro = false
	_game.spatial_index.update_wildlife(mammoth)
	leader.global_position = mammoth.global_position + Vector3(0.0, 0.0, 1.4)
	_game.spatial_index.update_unit(leader)
	pc.cam_yaw = 6.0
	pc.fp_pitch = -22.0
	key(KEY_E)
	await physics_frames(4)
	check(pc.is_mounted() and leader.get_eye_height() > eye_crag + 1.5, "First-Person Mounted Mammoth raises leader eye height above %.2fm (%.2fm)" % [eye_crag + 1.5, leader.get_eye_height()])
	await screenshot("fp_05_mounted_mammoth_pov")
	key(KEY_E)
	await physics_frames(3)

	# 10. Scroll-Wheel exit/re-entry & HUD button toggle check
	wheel(MOUSE_BUTTON_WHEEL_DOWN, root.get_visible_rect().size * 0.5)
	await physics_frames(2)
	await frames(2)
	check(not pc.is_first_person and is_equal_approx(pc.camera.fov, 58.0) and not leader.is_first_person_hidden(),
		"Scroll Down exits First-Person POV back to Third-Person and restores leader meshes")
	wheel(MOUSE_BUTTON_WHEEL_UP, root.get_visible_rect().size * 0.5)
	await physics_frames(2)
	await frames(2)
	check(pc.is_first_person and is_equal_approx(pc.camera.fov, 84.0), "Scroll Up at 5.5m close zoom re-enters First-Person POV")
	var first_pivot: Node3D = pc._fp_viewmodel._right_pivot
	key(KEY_J)
	click_at(hud._pov_btn.get_global_rect().get_center())
	await physics_frames(2)
	await frames(2)
	check(not pc.is_first_person and hud._pov_btn.text == "POV: 3rd  Z", "Clicking HUD POV button exits First-Person POV")
	click_at(hud._pov_btn.get_global_rect().get_center())
	await physics_frames(2)
	await frames(2)
	check(pc.is_first_person and hud._pov_btn.text == "POV: 1st  Z", "Clicking HUD POV button re-enters First-Person POV")
	check(first_pivot == pc._fp_viewmodel._right_pivot, "POV toggles reuse the viewmodel for the same leader gear")

	var test_origin: Vector3 = _game.ground_for_overhaul(camp_origin + Vector3(45.0, 0.0, 25.0))
	# Isolate the three steep throws from the earlier shot. Keep a shaft in
	# reserve so cooldown can actually return to a two-handed spear.
	_game.ammo.gather(leader, "LOOSE_STICKS")
	await _verify_steep_aim(pc, hud, fc0, fc5, test_origin)
	await _verify_idle_and_succession(pc, hud, fc0, test_origin)
	await _verify_mount_loads(pc, hud, test_origin)

	if _failed:
		quit(1)
		return
	print("FIRST PERSON POV VERIFICATION PASSED")
	quit(0)


## Job 5: the upper arm runs from the forearm's elbow back past the camera, so no forearm floats free in any pose.
func _arms_attached(vm: Node3D) -> bool:
	for right: bool in [true, false]:
		var arm: MeshInstance3D = vm._right_upper if right else vm._left_upper
		var elbow: Vector3 = vm.elbow_position(right)
		if "--thumb-pilot" in OS.get_cmdline_user_args() and vm.thumb_pilot != null:
			var rig: Skeleton3D = vm.thumb_pilot.skeleton
			var suffix := ".R" if right else ".L"
			var top := rig.get_bone_global_pose(rig.find_bone("UpperArm" + suffix))
			var joint := rig.get_bone_global_pose(rig.find_bone("LowerArm" + suffix))
			var hand := rig.get_bone_global_pose(rig.find_bone("Hand" + suffix))
			var pivot: Node3D = vm._right_pivot if right else vm._left_pivot
			if not vm.thumb_pilot.visible or arm.visible or pivot.get_node("Fist").visible:
				return false
			if top.origin.z < 0.08 or not top.is_finite() or not joint.is_finite() or not hand.is_finite():
				return false
			if (top * (Vector3.UP * 0.31)).distance_to(elbow) > 0.01 or joint.origin.distance_to(elbow) > 0.01:
				return false
			if hand.origin.distance_to(pivot.position) > 0.001 or (joint * (Vector3.UP * 0.255)).distance_to(hand.origin) > 0.01:
				return false
			continue
		if arm == null or not arm.visible or not elbow.is_finite():
			return false
		var lower: Vector3 = arm.transform * Vector3(0.0, 0.5, 0.0)
		var upper: Vector3 = arm.transform * Vector3(0.0, -0.5, 0.0)
		if lower.distance_to(elbow) > 0.01 or upper.z < 0.08:
			print("  arm right=%s elbow=%s lower=%s upper=%s" % [right, elbow, lower, upper])
			return false
	return true


func _body_hidden(leader: Node) -> bool:
	if leader._cached_fp_meshes.is_empty() or leader._cached_fp_small_meshes.is_empty():
		return false
	for mesh in leader._cached_fp_meshes:
		if not is_instance_valid(mesh) or not mesh.is_inside_tree():
			return false
		if mesh in leader._cached_fp_small_meshes:
			if mesh.layers != 0 or mesh.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				return false
		elif mesh.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			return false
	return true


func _body_restored(leader: Node) -> bool:
	if leader.is_first_person_hidden() or leader._cached_fp_meshes.is_empty():
		return false
	for i in range(leader._cached_fp_meshes.size()):
		if leader._cached_fp_meshes[i].cast_shadow != leader._cached_fp_shadow_modes[i]:
			return false
	for i in range(leader._cached_fp_small_meshes.size()):
		if leader._cached_fp_small_meshes[i].layers != leader._cached_fp_small_layers[i]:
			return false
	return true


func _verify_mouse_capture(pc: Node, hud: Control) -> void:
	var center := root.get_visible_rect().get_center()
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Default third-person leaves the settlement cursor available")
	var start_yaw: float = pc.cam_yaw
	look(Vector2(50.0, 0.0))
	check(pc.cam_yaw == start_yaw, "Settlement pointing does not turn the camera")
	key(KEY_J)
	look(Vector2(50.0, 0.0))
	check(not pc.is_first_person and pc.is_mouse_look_active() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		and hud._fp_reticle.visible and is_equal_approx(pc.cam_yaw, start_yaw - 14.0),
		"J enables third-person combat look, reticle and direct relative motion")
	var camera: Camera3D = pc.camera
	var boom: Vector3 = camera.global_position - pc.camera_pivot.global_position
	check(boom.dot(camera.global_basis.x) > 0.7, "Third-person combat look shifts the camera clear of the chieftain's silhouette")
	var reticle_aim: Vector3 = pc._get_ground_mouse_pos(center)
	var offset_aim: Vector3 = pc._get_ground_mouse_pos(center + Vector2(220.0, 70.0))
	check(reticle_aim.is_equal_approx(offset_aim), "Third-person combat aiming follows the reticle")
	mouse_button(center, MOUSE_BUTTON_LEFT, true)
	key(KEY_M)
	var map_visible: bool = hud._world_map.visible and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
	key(KEY_M)
	mouse_button(center, MOUSE_BUTTON_LEFT, false)
	check(map_visible and pc.is_mouse_look_active() and not pc._chieftain_combat.windup and not pc._chieftain_combat.active(),
		"Opening the map during a third-person windup cancels the attack and restores look after closing")
	pc.enter_build_mode("CAMPFIRE")
	var left_aim: Vector3 = pc._get_ground_mouse_pos(center + Vector2(-220.0, 120.0))
	var right_aim: Vector3 = pc._get_ground_mouse_pos(center + Vector2(220.0, 120.0))
	check(pc.is_build_mode and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and left_aim.distance_to(right_aim) > 0.5,
		"Placing a blueprint uses the visible ground cursor instead of the combat reticle")
	key(KEY_ESCAPE)
	check(not pc.is_build_mode and pc.is_mouse_look_active(), "Cancelling a blueprint restores third-person mouse look")
	# Verifier runs ignore desktop focus changes; follow them only for this deliberate focus loss.
	pc.follow_window_focus = true
	root.focus_exited.emit()
	root.focus_entered.emit()
	pc.follow_window_focus = false
	var before: float = pc.cam_yaw
	look(Vector2(50.0, 0.0))
	click_at(center)
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not pc.is_mouse_look_active() and pc.cam_yaw == before
		and not pc._chieftain_combat.active(), "Refocusing leaves the cursor visible and rejects the focus click")
	key(KEY_J)
	check(pc.is_mouse_look_active(), "J explicitly resumes combat look after focus loss")
	key(KEY_Z)
	check(pc.is_first_person and pc.is_mouse_look_active(), "Switching to first person keeps direct look")
	key(KEY_Z)
	check(not pc.is_first_person and pc.is_mouse_look_active(), "Returning to third person restores the selected combat look")
	key(KEY_J)
	check(not pc.third_person_combat_look and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not hud._fp_reticle.visible,
		"J returns to the third-person settlement cursor")
	pc.cam_yaw = start_yaw
	pc._update_camera(0.0)
	await physics_frames(2)


func _verify_hud_blocking(pc: Node, hud: Control) -> void:
	for binding: Array in [[KEY_B, "Build"], [KEY_TAB, "Tribe"], [KEY_M, "World Map"], [KEY_P, "Pause"]]:
		key(binding[0])
		_check_blocked_actions(pc, hud, binding[1])
		if binding[0] == KEY_M:
			press(hud._world_map, "Close  [Esc]")
		else:
			key(KEY_ESCAPE)
		check(not hud.blocks_world_input() and hud._fp_reticle.visible and not hud._pov_btn.disabled and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED,
			"Closing %s restores the reticle and POV button immediately" % binding[1])
		await frames(1)
	var center := root.get_visible_rect().size * 0.5
	for binding: Array in [[KEY_B, "Build"], [KEY_M, "World Map"], [KEY_P, "Pause"]]:
		pc._javelin_cd = 0.0
		move_pointer(center)
		mouse_button(center, MOUSE_BUTTON_RIGHT, true)
		var began_in_world: bool = pc._chieftain_combat.guarding
		key_event(binding[0], true)
		var cancelled: bool = hud.blocks_world_input() and not pc._chieftain_combat.active()
		key_event(KEY_ESCAPE, true)
		move_pointer(center)
		mouse_button(center, MOUSE_BUTTON_RIGHT, false)
		check(began_in_world and cancelled and not hud.blocks_world_input() and pc._javelin_cd == 0.0,
			"%s cancels an in-progress RMB gesture before the next physics frame" % binding[1])
		key_event(KEY_ESCAPE, false)
		key_event(binding[0], false)


func _check_blocked_actions(pc: Node, hud: Control, panel: String) -> void:
	var point := Vector2(4.0, 285.0)
	var yaw: float = pc.cam_yaw
	var zoom: float = pc.target_cam_distance
	pc._attack_cd = 0.0
	pc._javelin_cd = 0.0
	check(hud.blocks_world_input() and not hud._fp_reticle.visible and hud._pov_btn.disabled and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE,
		"%s hides the reticle and disables the POV button" % panel)
	key(KEY_Z)
	wheel(MOUSE_BUTTON_WHEEL_DOWN, point)
	click_at(point)
	click_at(point, MOUSE_BUTTON_RIGHT)
	key(KEY_F)
	key(KEY_I)
	key(KEY_X)
	drag_look(Vector2(45.0, 55.0), point)
	click_at(hud._pov_btn.get_global_rect().get_center())
	check(pc.is_first_person and pc.cam_yaw == yaw and pc.target_cam_distance == zoom and pc._attack_cd == 0.0 and pc._javelin_cd == 0.0,
		"%s blocks POV, zoom, attack, javelin and look input" % panel)


func _teleport_unit(unit: Node3D, point: Vector3) -> void:
	unit.global_position = point
	_game.spatial_index.update_unit(unit)


func _verify_steep_aim(pc: Node, hud: Control, fc0: Node, fc5: Node, origin: Vector3) -> void:
	var leader: CharacterBody3D = pc.leader_unit
	var center := root.get_visible_rect().size * 0.5
	_teleport_unit(leader, origin)
	pc.cam_yaw = 0.0
	await physics_frames(2)
	var foe: Node3D = fc5.spawn_colonist(origin + Vector3.FORWARD * 2.0, _data.Lineage.CAVEMAN,
		_data.Gender.MALE, _data.Role.WARRIOR, false, false, true)
	foe.set_physics_process(false)
	var friend: Node3D = fc0.spawn_colonist(origin + Vector3.BACK * 2.5, _data.Lineage.CRAG_BORN, _data.Gender.FEMALE, _data.Role.FORAGER)
	friend.set_physics_process(false)

	look(Vector2(0.0, 400.0))
	check(pc.fp_pitch == -65.0 and is_equal_approx(-pc.camera.global_basis.z.y, sin(deg_to_rad(-65.0))), "Direct mouse look clamps the camera at -65 degrees")
	var hp: float = foe.hp
	pc._attack_cd = 0.0
	await Stroke.thrust(self)
	await physics_frames(14)
	check(foe.hp == hp and not hud._inspector_panel.visible, "A steep downward thrust misses a ground foe ahead and leaves the friendly behind alone")

	look(Vector2(0.0, -800.0))
	check(pc.fp_pitch == 70.0 and is_equal_approx(-pc.camera.global_basis.z.y, sin(deg_to_rad(70.0))), "Direct mouse look clamps the camera at +70 degrees")
	_teleport_unit(friend, origin + Vector3.FORWARD * 4.5)
	hp = foe.hp
	pc._attack_cd = 0.0
	await Stroke.thrust(self)
	await physics_frames(14)
	check(foe.hp == hp and not hud._inspector_panel.visible, "Aiming high misses the ground foe and the off-reticle villager")
	var look: Vector3 = -pc.camera.global_basis.z
	var swing_origin: Vector3 = leader.global_position + Vector3.UP * leader.get_eye_height() * 0.76
	_teleport_unit(foe, pc.camera.global_position + pc.camera.global_basis * Vector3(0.17, -0.19, -1.8) - Vector3.UP * 1.1)
	pc._attack_cd = 0.0
	await Stroke.thrust(self)
	await physics_frames(14)
	check(foe.hp < hp, "Thrust connects with an elevated target at +70 degrees")
	# The hit-stop can hold a slow thrust a few frames past 34. F is ignored until the swing ends.
	for frame in 12:
		if not pc._chieftain_combat.active():
			break
		await physics_frames(1)

	_teleport_unit(foe, pc.camera.global_position + look * 7.0 - Vector3.UP)
	foe.hp = foe.max_hp
	hp = foe.hp
	pc._javelin_cd = 0.0
	key(KEY_F)
	await physics_frames(32)
	check(foe.hp < hp, "F javelin hits an elevated target at +70 degrees")
	foe.queue_free()
	await frames(2)

	look(Vector2(0.0, 800.0))
	var ground_aim: Vector3 = pc._get_first_person_aim_point()
	check(ground_aim.distance_to(_game.ground_for_overhaul(ground_aim)) < 0.04,
		"At -65 degrees the unaided aim ray reaches the terrain")
	pc._javelin_cd = 0.0
	await physics_frames(3)
	key(KEY_F)
	for frame in range(25):
		if not pc.is_javelin_held():
			break
		await physics_frame
	var projectile := _game.projectiles_container.get_child(-1) as Node3D if _game.projectiles_container.get_child_count() > 0 else null
	check(projectile != null, "F spawns one projectile on the release frame")
	if projectile == null:
		_teleport_unit(friend, origin)
		return
	var launch_velocity: Vector3 = projectile.velocity
	check(launch_velocity.normalized().dot(-pc.camera.global_basis.z) > 0.995, "The steep close-range javelin leaves along the ground aim ray")
	await physics_frames(20)

	var prey: Node3D = _game.world_node._spawn_animal("REEDJAW", ground_aim)
	prey.set_physics_process(false)
	hp = prey.hp
	pc._javelin_cd = 0.0
	key(KEY_F)
	await physics_frames(24)
	check(prey.hp < hp and not pc._fp_viewmodel._javelin_mount.visible, "F at -65 degrees hits low wildlife and clears the thrown javelin from the hand")
	await physics_frames(58)
	check(not pc._fp_viewmodel._javelin_mount.visible and pc._fp_viewmodel._spear_mount.visible,
		"Completing cooldown restores the spear and does not put a spare javelin in either hand")

	pc.fp_pitch = -7.0
	_teleport_unit(friend, origin + Vector3.FORWARD * 3.0)
	# A chest-high swing passes over the V2 Reedjaw, whose hit zones stay below 0.64 m. Use a deer, whose body
	# zone spans the arc's height, for the side reach.
	prey.queue_free()
	prey = _game.world_node._spawn_animal("DEER", origin + Vector3(0.85, 0.0, -1.35))
	prey.set_physics_process(false)
	prey.global_position = origin + Vector3(0.85, 0.0, -1.35)
	_game.spatial_index.update_wildlife(prey)
	await physics_frames(2)
	hp = prey.hp
	pc._attack_cd = 0.0
	Stroke.arm(self, true)
	await physics_frames(3)
	for frame in 18:
		Stroke.drag_arm(self, Vector2(14.0, 0.0))
		await physics_frame
	Stroke.arm(self, false)
	await physics_frames(24)
	check(prey.hp < hp and not hud._inspector_panel.visible, "Side swing hits wildlife beside the aimed villager")
	prey.queue_free()
	await physics_frames(2)
	pc.cam_yaw = 0.0
	pc._update_camera(0.0)
	key(KEY_I)
	check(hud._inspector_panel._inspected_unit == friend and not hud._fp_reticle.visible, "I selects the friendly unit under the reticle")
	press(hud._inspector_panel, "Close")
	check(hud._fp_reticle.visible, "Inspector close restores the reticle immediately")
	friend.queue_free()


func _verify_idle_and_succession(pc: Node, hud: Control, fc0: Node, origin: Vector3) -> void:
	var leader: CharacterBody3D = pc.leader_unit
	var prefs := root.get_node("Preferences")
	var vm: Node3D = pc._fp_viewmodel
	await physics_frames(30)
	prefs.set_value("reduced_motion", true)
	await physics_frames(4)
	var idle_time: float = vm._idle_time
	await physics_frames(4)
	check(vm._idle_settled and vm._idle_time == idle_time, "Reduced Motion skips settled viewmodel pose updates")
	prefs.set_value("reduced_motion", false)
	await physics_frames(10)
	prefs.set_value("reduced_motion", true)
	await physics_frames(2)
	check(vm._paired_spear and vm._right_pivot.position.is_equal_approx(vm.SPEAR_READY)
		and vm._look_sway_pos.is_zero_approx() and vm._look_sway_rot.is_zero_approx(),
		"Re-enabling Reduced Motion restores the two-handed spear pose and clears the previous idle sway")
	prefs.set_value("reduced_motion", false)

	var slope := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 0.25, 2.0)
	shape.shape = box
	slope.add_child(shape)
	_game.world_node.add_child(slope)
	slope.global_position = origin + Vector3.UP * 0.75
	slope.rotation_degrees.z = 17.0
	_teleport_unit(leader, origin + Vector3.UP * 1.2)
	await physics_frames(25)
	var raised_y: float = leader.global_position.y
	check(leader.is_on_floor() and raised_y > origin.y + 0.5, "Idle leader settles on raised sloped ground")
	slope.queue_free()
	await physics_frames(30)
	check(leader.is_on_floor() and leader.global_position.y < raised_y - 0.4
		and leader.global_position.distance_to(_game.ground_for_overhaul(leader.global_position)) < 0.1,
		"Idle leader falls to the terrain when the sloped support disappears")

	var foe: Node3D = _game.faction_controllers[5].spawn_colonist(origin + Vector3.RIGHT * 2.5, _data.Lineage.CAVEMAN,
		_data.Gender.MALE, _data.Role.WARRIOR, false, false, true)
	foe.set_physics_process(false)
	await physics_frames(20)
	var chest: Node3D = leader._visual_root.find_child("ChestPivot", true, false) if leader._visual_root != null else null
	var idle_chest: Vector3 = chest.rotation if chest != null else Vector3.ZERO
	var before_hit := leader.global_position
	leader.take_damage(2.0, foe, 5, {"physical_momentum": 14.0, "strength_band": 2,
		"physical_knockback_speed": 3.0}, Vector3.LEFT, _data.HitZone.TORSO, {"point": leader.global_position + Vector3.UP, "bone_name": "Chest"})
	await physics_frames(10)
	var hit_pose: bool = leader._skinned_trial._current_clip == &"Hit" if leader._skinned_trial != null else (chest != null and not chest.rotation.is_equal_approx(idle_chest))
	check((hit_pose or is_instance_valid(leader._physical_body)) and leader.global_position.x < before_hit.x - 0.05, "A stationary first-person leader plays the hit pose and takes knockback")
	foe.queue_free()
	await physics_frames(45)
	check(leader._fp_anim_idle_time >= 0.24 and (leader._skinned_trial == null or leader._skinned_trial._current_clip == leader._skinned_trial._idle_clip),
		"The standing shadow settles after the hit and knockback")

	var initial_mesh: int = leader._cached_fp_meshes[0].get_instance_id()
	leader.lineage = _data.Lineage.SWIFT_KIN
	leader._rebuild_visual()
	await physics_frames(2)
	check(initial_mesh != leader._cached_fp_meshes[0].get_instance_id() and _body_hidden(leader) and vm._built_lineage == _data.Lineage.SWIFT_KIN,
		"A live lineage rebuild refreshes the cast-only body and first-person arms")
	key(KEY_H)
	check(_game.warhorn_active and _body_hidden(leader), "Warhorn gear refresh keeps the leader out of the camera")
	key(KEY_H)
	fc0.spawn_building("CRAFTING_PIT", origin + Vector3.BACK * 20.0, 0.0, true)
	for resource in _data.TIER_UPGRADE_COSTS[2]:
		_game.factions[0]["resources"][resource] = 100.0
	_game.factions[0]["level"] = 4
	check(fc0.upgrade_stone_age_tier(), "Faction upgrades to Tier II")
	await physics_frames(2)
	check(vm.get_built_tier() == 2 and _body_hidden(leader), "Tech tier change refreshes first-person weapons and preserves body occlusion")

	vm.trigger_action("WORK", 0.30)
	leader.take_damage(1000.0, null, 5)
	var successor: CharacterBody3D = pc.leader_unit
	check(is_instance_valid(successor) and successor != leader and successor.is_leader and _body_restored(leader),
		"Tribal Succession releases the fallen leader's original mesh state")
	check(pc.is_first_person and hud._fp_reticle.visible and _body_hidden(successor) and vm._built_lineage == successor.lineage
		and vm.get_built_tier() == successor.weapon_tier and vm._action_timer == 0.0,
		"Successor inherits POV with fresh arms, the right gear tier and no stale action")

	if _game.colony_simulation.is_simplified(1):
		_game.colony_simulation.release(_game, 1)
	var rival_leader: Node = _game.get_faction_leader(1)
	check(is_instance_valid(rival_leader), "Conquest fixture has a live rival leader")
	if not is_instance_valid(rival_leader):
		return
	rival_leader.take_damage(1000.0, successor, 0)
	check(hud._overlays._conquest_panel.visible and _game.is_paused, "Victory over a rival opens the conquest modal in first person")
	_check_blocked_actions(pc, hud, "Conquest")
	press(hud._overlays._conquest_panel, "Make a Tributary")
	check(not _game.is_paused and hud._fp_reticle.visible, "Resolving conquest resumes first-person input and reticle")


func _verify_mount_loads(pc: Node, hud: Control, origin: Vector3) -> void:
	_game.factions[0]["level"] = 11
	var leader: CharacterBody3D = pc.leader_unit
	# Leave no spent spear at the saddle interaction point. Each mount
	# needs one melee weapon and one live throw from the new leader.
	_game.ammo.clear()
	_game.ammo.restore(_game, {})
	leader.equip_loadout("GREAT_SPEAR")
	var eye_on_foot: float = leader.get_eye_height()
	var species_list := ["DEER", "BOAR", "MAMMOTH"]
	for i in range(species_list.size()):
		var species: String = species_list[i]
		var site := origin + Vector3.RIGHT * (16.0 * float(i))
		var animal: Node3D = _game.world_node._spawn_animal(species, site)
		animal.owner_faction = 0
		animal.training_feeds = Farming.MOUNT_TRAINING
		animal.maturity_remaining = 0.0
		_teleport_unit(leader, site + Vector3.BACK * 1.4)
		pc.cam_yaw = 14.0
		pc.fp_pitch = -12.0
		key(KEY_E)
		var mount_hint := "%s  ·  [Shift] Gallop  ·  [E] Dismount" % animal.animal_name
		check(hud._blessing_label.text == mount_hint, "E immediately shows gallop and dismount for the first-person %s" % species)
		await physics_frames(3)
		check(pc._mounted_animal == animal and leader.get_eye_height() > eye_on_foot + 0.10
			and is_equal_approx(pc.camera.global_position.y, leader.global_position.y + leader.get_eye_height()),
			"E mounts the %s and moves the first-person camera to the rider's eyes" % species)
		var before := leader.global_position
		var forward := Vector3(-sin(deg_to_rad(14.0)), 0.0, -cos(deg_to_rad(14.0)))
		var walk := InputEventKey.new()
		walk.keycode = KEY_W
		walk.pressed = true
		Input.parse_input_event(walk)
		await physics_frames(30)
		walk = InputEventKey.new()
		walk.keycode = KEY_W
		Input.parse_input_event(walk)
		await physics_frames(2)
		check((leader.global_position - before).dot(forward) > 0.30 and animal.global_position.distance_to(leader.global_position) < 0.05,
			"Mounted first-person W movement follows camera yaw on the %s" % species)
		await _verify_saddle_strikes(pc, leader, animal)
		await screenshot("fp_mounted_%s" % species.to_lower())
		animal.take_damage(animal.hp * 0.15, null, 5)
		check(not animal._hp_bg.visible and not animal._hp_fill.visible, "The mounted %s health bar stays out of the first-person camera after damage" % species)
		key(KEY_Z)
		check(not pc.is_first_person and animal._hp_bg.visible and animal._hp_fill.visible, "Third-person POV restores the mounted %s health bar" % species)
		key(KEY_Z)

		var saved_id: int = leader.unit_id
		var old_leader_instance := leader.get_instance_id()
		key(KEY_F9)
		if species == "BOAR":
			key(KEY_P)
			press(hud._overlays._pause_screen, "Load Campaign")
			press(hud._overlays._confirmation, "Load Campaign")
		else:
			key(KEY_F10)
		check(hud._blessing_label.text == mount_hint, "Loading the mounted %s restores its HUD prompt" % species)
		await physics_frames(3)
		leader = pc.leader_unit
		var loaded_animal: Node3D = pc._mounted_animal
		check(leader.get_instance_id() != old_leader_instance and leader.unit_id == saved_id and pc.is_first_person
			and _body_hidden(leader) and hud._fp_reticle.visible and pc.is_mounted() and loaded_animal.animal_type == species
			and loaded_animal.rider_unit_id == saved_id and leader.get_eye_height() > eye_on_foot + 0.10 and not loaded_animal._hp_bg.visible,
			"%s restores the mounted %s and keeps the active POV" % ["Pause Load Campaign" if species == "BOAR" else "F10", species])
		key(KEY_E)
		check(hud._blessing_label.text.contains("Kick"), "E dismount on the %s immediately restores the kick hint" % species)
		await physics_frames(3)
		check(not pc.is_mounted() and is_equal_approx(leader.get_eye_height(), eye_on_foot) and pc.is_first_person
			and absf(pc.camera.global_position.y - leader.global_position.y - eye_on_foot) < 0.15 and loaded_animal._hp_bg.visible,
			"E dismounts the %s and restores the standing first-person camera" % species)

	var retired_camera: Camera3D = pc.camera
	var retired_viewmodel: Node3D = pc._fp_viewmodel
	await _return_to_title(hud)
	check(not _game.game_active and not is_instance_valid(pc) and not is_instance_valid(retired_camera) and not is_instance_valid(retired_viewmodel),
		"Return to Title frees the first-person controller, camera and viewmodel")
	press(_shell._title, "Continue")
	await frames(12)
	pc = _game.player_controller
	hud = _game.hud_controller
	check(pc.is_mounted() and pc._mounted_animal.animal_type == "MAMMOTH" and not pc.is_first_person
		and not pc.leader_unit.is_first_person_hidden() and not hud._fp_reticle.visible,
		"Continue restores the saved mammoth and starts a fresh third-person camera session")
	key(KEY_Z)
	check(pc.is_first_person and pc._fp_viewmodel._last_pose_mounted and _body_hidden(pc.leader_unit), "Z enters first person on the mount restored by Continue")
	await _return_to_title(hud)
	press(_shell._title, "New Game")
	await frames(3)
	press(_shell._page, "Awaken in the Valley")
	await frames(12)
	pc = _game.player_controller
	check(_game.game_active and not pc.is_first_person and not pc.is_mounted() and not _game.hud_controller._fp_reticle.visible,
		"New Game starts cleanly in third person after leaving a mounted first-person campaign")
	leader = pc.leader_unit
	key(KEY_Z)
	leader.take_damage(1000.0, null, 5)
	check(pc.leader_unit == null and not pc._fp_viewmodel.visible and not _game.hud_controller._fp_reticle.visible and _body_restored(leader),
		"Losing the leader without a successor clears the viewmodel and reticle and restores the corpse meshes")


func _verify_saddle_strikes(pc: Node, leader: CharacterBody3D, animal: Node3D) -> void:
	await physics_frames(40)
	var forward: Vector3 = -leader.global_basis.z
	var foe: Node3D = _game.faction_controllers[5].spawn_colonist(leader.global_position, _data.Lineage.CAVEMAN,
		_data.Gender.MALE, _data.Role.WARRIOR, false, false, true)
	foe.set_physics_process(false)
	foe.max_hp = 2000.0
	foe.hp = 2000.0
	for melee: bool in [true, false]:
		var away: float = animal.get_mount_shape().radius + 1.1 if melee else 7.0
		_teleport_unit(foe, _game.ground_for_overhaul(leader.global_position + forward * away))
		var look: Vector3 = (foe.global_position + Vector3.UP - pc.camera.global_position).normalized()
		pc.cam_yaw = rad_to_deg(atan2(-look.x, -look.z))
		pc.fp_pitch = rad_to_deg(asin(look.y))
		await physics_frames(3)
		var hp: float = foe.hp
		if melee:
			pc._attack_cd = 0.0
			click_at(root.get_visible_rect().size * 0.5)
			await physics_frames(5)
			await screenshot("fp_saddle_thrust_%s" % animal.animal_type.to_lower())
			await physics_frames(45)
		else:
			# Re-aim from the settled eye after the saddle's yaw-dependent offset updates.
			var aim: Vector3 = foe.projectile_aim_point()
			for adjustment in 2:
				var eye_ray: Vector3 = (aim - pc.camera.global_position).normalized()
				pc.cam_yaw = rad_to_deg(atan2(-eye_ray.x, -eye_ray.z))
				pc.fp_pitch = rad_to_deg(asin(eye_ray.y))
				pc._update_camera(0.0)
			pc._javelin_cd = 0.0
			var sight: Vector3 = pc._get_first_person_aim_point(true)
			key(KEY_F)
			var held: bool = pc.is_javelin_held()
			await physics_frames(40)
			if foe.hp >= hp:
				print("SADDLE THROW %s target=%s sight=%s held=%s" % [animal.animal_type, aim, sight, held])
		check(foe.hp < hp, "First-person %s from the %s" % ["click strikes" if melee else "F throws a javelin", animal.animal_type])
	foe.queue_free()
	await physics_frames(2)
	pc.cam_yaw = 14.0
	pc.fp_pitch = -12.0
	pc._chieftain_combat.cancel()


func _return_to_title(hud: Control) -> void:
	key(KEY_P)
	press(hud._overlays._pause_screen, "Return to Title")
	press(hud._overlays._confirmation, "Return to Title")
	await frames(12)
