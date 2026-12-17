extends SceneTree
## K1b physical combat verifier: solid weapon contact (fists & Stone Spear), real Waking Hollow walls,
## < 3 cm surface stop, shield stops, 3 momentum strength bands, LMB/RMB/2H/Thrust (and rebound key),
## Settings aim-reticle toggle (off by default), over-shoulder 3rd-person camera, level-scaled force,
## and harvest parity. Supports --play for live control and --movie for recording review clips.

const Data = preload("res://scripts/core/game_data.gd")
const World = preload("res://scripts/core/world_layout.gd")
const Hollow = preload("res://scripts/systems/opening_cavern_layout.gd")
const Harness = preload("res://scripts/tools/verify_harness.gd")
const Gathering = preload("res://scripts/core/player_gathering.gd")
const WeaponGeometry = preload("res://scripts/entities/weapon_geometry.gd")

var state: Node
var pc: Node
var hud: Control
var prefs: Node
var leader: CharacterBody3D
var target: CharacterBody3D
var combat: RefCounted
var site: Vector3
var checks := 0
var failures := 0
var playing := "--play" in OS.get_cmdline_user_args()
var movie_mode := "--movie" in OS.get_cmdline_user_args()
var clip_only := ""
var legend := Label.new()
var clip_frame := 0
var clip_marks: Array[Dictionary] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok:
		print("PASS ", label)
	else:
		failures += 1
		push_error("FAIL " + label)


func _steps(count: int) -> void:
	for i in count:
		await physics_frame
		clip_frame += 1


func _mark(name: String, start_f: int, end_f: int) -> void:
	clip_marks.append({"name": name, "start": start_f, "end": end_f})
	print("CLIP_MARK %s %d %d" % [name, start_f, end_f])


func _run() -> void:
	if not Harness.isolated_user_data():
		push_error("Use isolated APPDATA and CHRIST_FALLOW_QA_APPDATA.")
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			clip_only = arg.trim_prefix("--only=")
	seed(48119)
	state = root.get_node("GameState")
	prefs = root.get_node("Preferences")
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	if not state.start_new_campaign("Bram", "K1b Range", Data.Lineage.CRAG_BORN, World.DEFAULT_ID, true, 48119, false):
		push_error("FAIL Could not start K1b range")
		quit(1)
		return
	state.skip_awakening_guide()
	state.time_of_day = 11.5
	state.colony_simulation.auto_hysteresis = false
	state.set_diplomatic_state(0, 1, Data.DiplomaticState.AT_WAR)
	pc = state.player_controller
	hud = state.hud_controller
	combat = pc._chieftain_combat
	leader = state.get_faction_leader(0)
	pc.follow_window_focus = playing
	pc.physical_melee_enabled = true
	pc.k0_enabled = false

	site = state.ground_for_overhaul(state.valley_layout.camp_position(0) + Vector3(4.5, 0.0, 5.0))
	target = state.faction_controllers[1].spawn_colonist(site + Vector3.FORWARD * 1.45, Data.Lineage.CRAG_BORN, Data.Gender.MALE, Data.Role.WARRIOR)
	target.set_physics_process(false)
	physics_frame.connect(_tick_target)
	target.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id": "NONE"})

	for other in state.spatial_index.query_units_in_radius(site, 50.0):
		if other != leader and other != target:
			other.set_physics_process(false)
			if other.global_position.distance_to(site) < 12.0:
				Harness.place_unit(state, other, site + Vector3(16, 0, 0))
	for animal in state.spatial_index.query_wildlife_in_radius(site, 50.0):
		animal.set_physics_process(false)

	var layer := CanvasLayer.new()
	layer.layer = 5
	scene.add_child(layer)
	layer.add_child(legend)
	legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	legend.add_theme_font_size_override("font_size", 18)
	legend.add_theme_constant_override("outline_size", 6)
	legend.add_theme_color_override("font_outline_color", Color("1d140c"))
	legend.position = Vector2(22, 54)

	_reset_lane("STONE_SPEAR", false, 1.48)
	await _steps(12)

	if playing:
		legend.text = "K1b Solid Weapon · LMB Left · RMB Right · Both 2H · T Thrust · Z POV · J Look"
		return

	if movie_mode:
		await _record_review_clips()
	else:
		await _verify_jolt_engine()
		await _verify_settings_and_reticle()
		await _verify_third_person_camera_and_aim()
		await _verify_arm_isolation_and_two_hand()
		await _verify_thrust_and_rebind()
		await _verify_three_strength_bands()
		await _verify_level_scaling()
		await _verify_fp_no_early_contact()
		await _verify_shield_stop()
		await _verify_harvest_and_single_credit()
		await _verify_waking_hollow_real_walls()

	state.end_campaign()
	root.remove_child(scene)
	scene.queue_free()
	await process_frame
	if failures == 0:
		print("PHYSICAL COMBAT VERIFICATION PASSED (%d checks)" % checks)
	else:
		push_error("PHYSICAL COMBAT VERIFICATION FAILED (%d/%d)" % [failures, checks])
	quit(0 if failures == 0 else 1)


func _tick_target() -> void:
	if not is_instance_valid(target) or state.is_paused:
		return
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	target._update_hit_flash(dt)
	# Apply knockback velocity visibly on the standing sparring partner so impact response is measurable & visible.
	if target._knockback_vel.length_squared() > 0.001:
		var prev_pos := target.global_position
		target.global_position += Vector3(target._knockback_vel.x, 0.0, target._knockback_vel.z) * dt
		if not state.opening_cavern().is_active():
			var grounded: Vector3 = state.ground_for_overhaul(target.global_position)
			target.global_position.y = grounded.y
		target._knockback_vel = target._knockback_vel.move_toward(Vector3.ZERO, 16.0 * dt)
		if target.global_position.distance_squared_to(prev_pos) > 0.00001:
			state.spatial_index.update_unit(target)
	if playing and target.hp < target.max_hp * 0.4:
		target.heal(target.max_hp)


func _reset_lane(weapon_id: String, first_person: bool, target_dist: float,
		target_offhand: String = "NONE", chieftain_lv: int = 1, yaw_deg: float = 0.0,
		base_pos: Vector3 = Vector3.INF) -> void:
	_release_inputs()
	pc.reset_cooldowns()
	pc.physical_melee_enabled = true
	pc.k0_enabled = false
	pc.set_first_person(first_person)
	pc._fp_viewmodel.reset_pose()
	state._knockback_rng.seed = 48119
	pc.third_person_combat_look = not first_person
	pc._first_person_cursor = false
	pc._look_needs_resume = false
	pc.cam_distance = 4.2
	pc.target_cam_distance = 4.2
	pc.cam_pitch = 14.0
	pc.cam_yaw = yaw_deg
	pc.fp_pitch = 0.0
	leader.unit_level = chieftain_lv
	if state.factions.has(0):
		state.factions[0]["level"] = chieftain_lv
	leader.equip_loadout(weapon_id, "NONE", {"equipped_offhand_id": "NONE"})
	leader.recalculate_stats(true)
	var anchor := site if not base_pos.is_finite() else base_pos
	leader.global_position = anchor
	leader.velocity = Vector3.ZERO
	leader.rotation.y = deg_to_rad(yaw_deg)
	state.spatial_index.update_unit(leader)
	Harness.steady_reaction_target(target, 3000.0)
	target.armor = 0.0
	target.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id": target_offhand})
	target._knockback_vel = Vector3.ZERO
	target._stagger_remaining = 0.0
	var fwd := Vector3(-sin(deg_to_rad(yaw_deg)), 0.0, -cos(deg_to_rad(yaw_deg)))
	var tpos := anchor + fwd * target_dist
	if not state.opening_cavern().is_active():
		tpos = state.ground_for_overhaul(tpos)
	target.global_position = tpos
	target.rotation.y = deg_to_rad(yaw_deg) + PI
	state.spatial_index.update_unit(target)
	pc.camera_pivot.global_position = anchor + Vector3.UP * 1.4
	pc._update_camera(0.0)
	pc._refresh_look_hud()
	if combat.solid != null:
		combat.solid.reset_metrics()


func _release_inputs() -> void:
	_mouse_btn(MOUSE_BUTTON_LEFT, false)
	_mouse_btn(MOUSE_BUTTON_RIGHT, false)
	_key(prefs.get_keybind("thrust"), false)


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


func _key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = pressed
	root.push_input(ev, true)


func _hand_pos(side: int) -> Vector3:
	if pc.is_first_person:
		return pc._fp_viewmodel._right_pivot.position if side == 1 else pc._fp_viewmodel._left_pivot.position
	var sk: Skeleton3D = leader._skinned_trial._skeleton
	var bname := "Hand.R" if side == 1 else "Hand.L"
	return sk.to_global(sk.get_bone_global_pose(sk.find_bone(bname)).origin)


func _verify_jolt_engine() -> void:
	var engine := str(ProjectSettings.get_setting("physics/3d/physics_engine", ""))
	var vsteps := int(ProjectSettings.get_setting("physics/jolt_physics_3d/simulation/velocity_steps", 0))
	_check(engine == "Jolt Physics" and vsteps == 30,
		"Project runs Jolt Physics with velocity_steps=30 (engine=%s, velocity_steps=%d)" % [engine, vsteps])


func _verify_settings_and_reticle() -> void:
	_check(prefs.get_value("combat_aim_reticle") == false, "Melee aim reticle is off by default in Preferences")
	_reset_lane("STONE_SPEAR", false, 1.55)
	await _steps(6)
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	await _steps(6)
	await process_frame
	_check(hud._melee_aim_reticle != null and not hud._melee_aim_reticle.visible,
		"Aim reticle stays hidden while aiming when Preference is off")
	_mouse_btn(MOUSE_BUTTON_RIGHT, false)
	await _steps(2)

	# Toggle through the real SettingsScreen UI!
	var settings_scr: Control = load("res://scripts/ui/settings_screen.gd").new()
	root.add_child(settings_scr)
	await process_frame
	await process_frame
	var reticle_btn: Button = null
	for node in settings_scr.find_children("*", "Button", true, false):
		var b := node as Button
		if b != null and b.tooltip_text == "Show melee aim reticle":
			reticle_btn = b
			break
	_check(reticle_btn != null and not reticle_btn.button_pressed, "Settings Display tab exposes Show melee aim reticle toggle (default Off)")
	if reticle_btn != null:
		reticle_btn.button_pressed = true
	await process_frame
	_check(prefs.get_value("combat_aim_reticle") == true, "Toggling Settings button enables combat_aim_reticle")
	root.remove_child(settings_scr)
	settings_scr.queue_free()
	await process_frame

	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	await _steps(6)
	await process_frame
	_check(hud._melee_aim_reticle.visible, "Aim reticle appears on HUD once enabled in Settings")
	_mouse_btn(MOUSE_BUTTON_RIGHT, false)
	prefs.set_value("combat_aim_reticle", false)
	await _steps(2)
	await process_frame
	_check(not hud._melee_aim_reticle.visible, "Disabling combat_aim_reticle hides reticle again")


func _verify_third_person_camera_and_aim() -> void:
	_reset_lane("STONE_SPEAR", false, 1.55)
	pc.third_person_combat_look = false
	pc.cam_yaw = 25.0
	pc._update_camera(0.0)
	await _steps(4)
	var yaw_r := deg_to_rad(pc.cam_yaw)
	var right_vec := Vector3(cos(yaw_r), 0.0, -sin(yaw_r))
	var lateral: float = (pc.camera.global_position - pc.camera_pivot.global_position).dot(right_vec)
	_check(lateral > 0.55, "Third-person camera sits over right shoulder while melee weapon is out (lateral=%.2f m)" % lateral)
	var facing: Basis = pc._combat_facing(Vector2(20.0, 20.0))
	var cam_fwd := Vector3(-sin(yaw_r), 0.0, -cos(yaw_r))
	_check((-facing.z).dot(cam_fwd) > 0.99, "Third-person combat aim follows camera heading, not cursor ground point")


func _verify_arm_isolation_and_two_hand() -> void:
	for fp in [false, true]:
		var tag := "fp" if fp else "tp"
		# 1. Fists: LMB moves ONLY left arm, RMB moves ONLY right arm, both move both, camera stays still.
		_reset_lane("UNARMED", fp, 2.4)
		await _steps(6)
		var l_rest := _hand_pos(0)
		var r_rest := _hand_pos(1)
		var yaw_before: float = pc.cam_yaw
		_mouse_btn(MOUSE_BUTTON_LEFT, true)
		await _steps(2)
		for i in 8:
			_mouse_move(16.0, -10.0)
			await _steps(1)
		var l_after := _hand_pos(0)
		var r_after := _hand_pos(1)
		var idle_tol := 0.025 if fp else 0.06
		_check(combat.solid != null and combat.solid.is_arm_active(0) and not combat.solid.is_arm_active(1)
			and l_after.distance_to(l_rest) > 0.08 and r_after.distance_to(r_rest) < idle_tol
			and is_equal_approx(pc.cam_yaw, yaw_before),
			"%s fists: LMB moves only left hand and holds camera still (L=%.3f R=%.3f)" % [tag, l_after.distance_to(l_rest), r_after.distance_to(r_rest)])
		_mouse_btn(MOUSE_BUTTON_LEFT, false)
		await _steps(4)

		_reset_lane("UNARMED", fp, 2.4)
		await _steps(6)
		l_rest = _hand_pos(0)
		r_rest = _hand_pos(1)
		yaw_before = pc.cam_yaw
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		await _steps(2)
		for i in 8:
			_mouse_move(-16.0, -10.0)
			await _steps(1)
		l_after = _hand_pos(0)
		r_after = _hand_pos(1)
		_check(combat.solid != null and combat.solid.is_arm_active(1) and not combat.solid.is_arm_active(0)
			and r_after.distance_to(r_rest) > 0.08 and l_after.distance_to(l_rest) < 0.025
			and is_equal_approx(pc.cam_yaw, yaw_before),
			"%s fists: RMB moves only right hand and holds camera still (L=%.3f R=%.3f)" % [tag, l_after.distance_to(l_rest), r_after.distance_to(r_rest)])
		_mouse_btn(MOUSE_BUTTON_RIGHT, false)
		await _steps(4)

		# 2. Both buttons together move both hands on fists.
		_reset_lane("UNARMED", fp, 2.4)
		await _steps(6)
		l_rest = _hand_pos(0)
		r_rest = _hand_pos(1)
		_mouse_btn(MOUSE_BUTTON_LEFT, true)
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		await _steps(2)
		for i in 8:
			_mouse_move(12.0, -12.0)
			await _steps(1)
		_check(combat.solid.is_arm_active(0) and combat.solid.is_arm_active(1)
			and _hand_pos(0).distance_to(l_rest) > 0.08 and _hand_pos(1).distance_to(r_rest) > 0.08,
			"%s fists: holding both LMB + RMB drives both hands together" % tag)
		_mouse_btn(MOUSE_BUTTON_LEFT, false)
		_mouse_btn(MOUSE_BUTTON_RIGHT, false)
		await _steps(4)

		# 3. Stone Spear: RMB = 1H right hand, LMB+RMB = 2H haft grip.
		_reset_lane("STONE_SPEAR", fp, 2.5)
		await _steps(6)
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		await _steps(3)
		_check(combat.solid != null and not combat.solid.two_handed and combat.solid.is_arm_active(1),
			"%s Stone Spear: RMB alone holds one-handed grip" % tag)
		_mouse_btn(MOUSE_BUTTON_LEFT, true)
		await _steps(5)
		await process_frame
		var grip_ok := true
		var grip_err := 0.0
		if not fp:
			grip_err = _hand_pos(0).distance_to(combat.solid.world_grip[0])
			grip_ok = grip_err < 0.10
		_check(combat.solid.two_handed and grip_ok,
			"%s Stone Spear: LMB + RMB engages two-hand haft grip (err=%.3f m)" % [tag, grip_err])
		_mouse_btn(MOUSE_BUTTON_LEFT, false)
		await _steps(3)
		_check(not combat.solid.two_handed and combat.solid.is_arm_active(1),
			"%s Stone Spear: releasing LMB drops back to 1H right-hand hold" % tag)
		_mouse_btn(MOUSE_BUTTON_RIGHT, false)
		await _steps(3)
		# Verify normal mouse look resumes once both buttons release.
		var yaw_rel: float = pc.cam_yaw
		_mouse_move(20.0, 0.0)
		_check(not is_equal_approx(pc.cam_yaw, yaw_rel), "%s view look resumes cleanly on button release" % tag)


func _verify_thrust_and_rebind() -> void:
	# Default T thrust with Stone Spear (two-handed).
	_check(prefs.get_keybind("thrust") == KEY_T, "Thrust key defaults to T")
	_reset_lane("STONE_SPEAR", false, 1.50)
	await _steps(6)
	var hp0: float = target.hp
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	_mouse_btn(MOUSE_BUTTON_LEFT, true)
	_key(KEY_T, true)
	await _steps(4)
	_check(combat.solid != null and combat.solid.thrust_held, "Holding T engages thrust line")
	# Pull back slightly to chamber, then drive forward along the shaft (relative.y < 0).
	for i in 4:
		_mouse_move(0.0, 14.0)
		await _steps(1)
	for i in 12:
		_mouse_move(0.0, -34.0)
		await _steps(1)
		if target.hp < hp0:
			break
	_check(target.hp < hp0 and combat.solid.max_penetration_m < 0.03,
		"T thrust lands a straight stab on the tribesman without sinking (dmg=%.1f, depth=%.3f m)" % [hp0 - target.hp, combat.solid.max_penetration_m])
	_release_inputs()
	await _steps(4)

	# Rebind thrust to KEY_U: KEY_T must no longer activate thrust, KEY_U must land a thrust.
	prefs.set_keybind("thrust", KEY_U)
	_reset_lane("STONE_SPEAR", false, 1.50)
	await _steps(6)
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	_key(KEY_T, true)
	await _steps(3)
	_check(combat.solid != null and not combat.solid.thrust_held, "Old key T does not activate thrust after rebinding to U")
	_key(KEY_T, false)
	hp0 = target.hp
	_key(KEY_U, true)
	await _steps(4)
	_check(combat.solid.thrust_held, "Rebound key U activates thrust line")
	for i in 4:
		_mouse_move(0.0, 14.0)
		await _steps(1)
	for i in 12:
		_mouse_move(0.0, -36.0)
		await _steps(1)
		if target.hp < hp0:
			break
	_check(target.hp < hp0, "Rebound thrust key U lands a spear stab (dmg=%.1f)" % (hp0 - target.hp))
	_release_inputs()
	prefs.reset_keybinds()
	await _steps(4)


func _run_spear_sweep(dx_per_tick: float, two_hand: bool, chieftain_lv: int = 1, first_person: bool = false) -> Dictionary:
	_reset_lane("STONE_SPEAR", first_person, 1.38 if first_person else 1.48, "NONE", chieftain_lv)
	await _steps(6)
	var hp0: float = target.hp
	var tpos0: Vector3 = target.global_position
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	if two_hand:
		_mouse_btn(MOUSE_BUTTON_LEFT, true)
	await _steps(2)
	# Wind up to the right side cleanly outside the opponent.
	for i in 12:
		_mouse_move(14.0, 0.0)
		await _steps(1)
	await _steps(6)
	# Sweep left across the opponent at the requested rate.
	var hit_tick := -1
	for i in 56:
		_mouse_move(dx_per_tick, 0.0)
		await _steps(1)
		if target.hp < hp0 and hit_tick < 0:
			hit_tick = i
			break
	var dmg: float = hp0 - float(target.hp)
	var band: int = combat.solid.last_band if combat.solid != null else 0
	var force: float = combat.solid.last_force if combat.solid != null else 0.0
	var speed: float = combat.solid.last_head_speed if combat.solid != null else 0.0
	var momentum: float = combat.solid.last_momentum if combat.solid != null else 0.0
	var kb: float = target._knockback_vel.length()
	var stag: float = target._stagger_remaining
	var depth: float = combat.solid.max_penetration_m if combat.solid != null else 9.0
	# Keep pushing briefly after contact to prove the solid weapon still never sinks past 3 cm.
	for i in 6:
		_mouse_move(dx_per_tick * 0.5, 0.0)
		await _steps(1)
	var sustained_depth: float = combat.solid.max_penetration_m if combat.solid != null else 9.0
	var pushed_dist := target.global_position.distance_to(tpos0)
	_release_inputs()
	await _steps(3)
	return {
		"hit": dmg > 0.0,
		"dmg": dmg,
		"band": band,
		"force": force,
		"speed": speed,
		"momentum": momentum,
		"kb": kb,
		"stagger": stag,
		"depth": maxf(depth, sustained_depth),
		"pushed_m": pushed_dist,
	}


func _verify_three_strength_bands() -> void:
	var slow := await _run_spear_sweep(-5.5, false, 1, false)
	var brisk := await _run_spear_sweep(-16.0, false, 1, false)
	var full := await _run_spear_sweep(-46.0, true, 1, false)
	print("BANDS slow(b=%d spd=%.2f mom=%.2f f=%.2f dmg=%.1f kb=%.2f depth=%.3f) brisk(b=%d spd=%.2f mom=%.2f f=%.2f dmg=%.1f kb=%.2f depth=%.3f) full(b=%d spd=%.2f mom=%.2f f=%.2f dmg=%.1f kb=%.2f stag=%.2f depth=%.3f)" % [
		slow["band"], slow["speed"], slow["momentum"], slow["force"], slow["dmg"], slow["kb"], slow["depth"],
		brisk["band"], brisk["speed"], brisk["momentum"], brisk["force"], brisk["dmg"], brisk["kb"], brisk["depth"],
		full["band"], full["speed"], full["momentum"], full["force"], full["dmg"], full["kb"], full["stagger"], full["depth"],
	])
	_check(slow["hit"] and brisk["hit"] and full["hit"], "All three sweep speeds connect cleanly with Stone Spear")
	_check(slow["band"] == WeaponGeometry.StrengthBand.LIGHT
		and brisk["band"] == WeaponGeometry.StrengthBand.BRISK
		and full["band"] == WeaponGeometry.StrengthBand.HEAVY,
		"Three sweep speeds land in three distinct strength bands (1=%d, 2=%d, 3=%d)" % [slow["band"], brisk["band"], full["band"]])
	_check(brisk["force"] > slow["force"] + 0.20 and brisk["force"] < 1.25 and full["force"] > brisk["force"] + 0.18,
		"Brisk sweep does not saturate at 1.40; force rises cleanly across bands (%.2f < %.2f < %.2f)" % [slow["force"], brisk["force"], full["force"]])
	_check(full["kb"] > brisk["kb"] and brisk["kb"] > slow["kb"] and full["stagger"] > 0.25,
		"Recipient knockback and stagger scale crisply across bands (kb %.2f < %.2f < %.2f, stag=%.2f s)" % [slow["kb"], brisk["kb"], full["kb"], full["stagger"]])
	_check(slow["depth"] < 0.03 and brisk["depth"] < 0.03 and full["depth"] < 0.03,
		"Weapon penetration inside struck body stays strictly under 3 cm (max=%.3f m)" % maxf(slow["depth"], maxf(brisk["depth"], full["depth"])))


func _verify_level_scaling() -> void:
	var lv1 := await _run_spear_sweep(-36.0, true, 1, false)
	var lv6 := await _run_spear_sweep(-36.0, true, 6, false)
	print("LEVEL_SCALE lv1(mom=%.2f f=%.2f dmg=%.1f kb=%.2f) lv6(mom=%.2f f=%.2f dmg=%.1f kb=%.2f)" % [
		lv1["momentum"], lv1["force"], lv1["dmg"], lv1["kb"],
		lv6["momentum"], lv6["force"], lv6["dmg"], lv6["kb"],
	])
	_check(lv1["hit"] and lv6["hit"] and lv6["momentum"] > lv1["momentum"] * 1.18
		and lv6["force"] > lv1["force"] * 1.12 and lv6["kb"] > lv1["kb"] * 1.06,
		"Higher Chieftain level (Lv.6 vs Lv.1) measurably increases hit momentum, force and knockback")


func _verify_fp_no_early_contact() -> void:
	# Place opponent at 2.10 m in First Person (clearly beyond visible FP spear reach ~1.40 m).
	_reset_lane("STONE_SPEAR", true, 2.10)
	await _steps(6)
	var hp0: float = target.hp
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	await _steps(4)
	for i in 16:
		_mouse_move(-5.0, 0.0)
		await _steps(1)
	_check(target.hp == hp0, "First-person slow push does not trigger early phantom contact beyond visible tip")
	_release_inputs()
	await _steps(3)

	# Now place opponent within visible FP spear reach (1.18 m) and sweep cleanly -> contacts right on surface (< 3 cm).
	_reset_lane("STONE_SPEAR", true, 1.18)
	await _steps(6)
	hp0 = target.hp
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	await _steps(2)
	for i in 10:
		_mouse_move(14.0, 0.0)
		await _steps(1)
	await _steps(4)
	for i in 22:
		_mouse_move(-22.0, 0.0)
		await _steps(1)
		if target.hp < hp0:
			break
	_check(target.hp < hp0 and combat.solid.max_penetration_m < 0.03,
		"First-person visible spear contacts at true range with < 3 cm depth (dmg=%.1f, depth=%.3f m)" % [hp0 - target.hp, combat.solid.max_penetration_m])
	_release_inputs()
	await _steps(3)


func _verify_shield_stop() -> void:
	_reset_lane("STONE_SPEAR", false, 1.44, "WOOD_SHIELD")
	await _steps(6)
	var hp0: float = target.hp
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	await _steps(2)
	# Wind up to the right (facing the opponent's left-hand shield side) and sweep into the shield.
	for i in 14:
		_mouse_move(15.0, 0.0)
		await _steps(1)
	await _steps(4)
	for i in 24:
		_mouse_move(-22.0, 0.0)
		await _steps(1)
		if combat.solid.shield_stop_count > 0 or target.hp < hp0:
			break
	_check(combat.solid.shield_stop_count >= 1 and combat.solid.last_stop_kind == "SHIELD" and target.hp == hp0,
		"Opponent's offhand Wood Shield physically stops the solid spear without passing through (stops=%d, hp_lost=%.1f)" % [combat.solid.shield_stop_count, hp0 - target.hp])
	_release_inputs()
	await _steps(3)


func _verify_harvest_and_single_credit() -> void:
	# 1. One credit per stroke on target (no repeat credit on small overlap wiggle).
	_reset_lane("STONE_SPEAR", false, 1.48)
	await _steps(6)
	var hp0: float = target.hp
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	for i in 12:
		_mouse_move(14.0, 0.0)
		await _steps(1)
	await _steps(4)
	for i in 24:
		_mouse_move(-24.0, 0.0)
		await _steps(1)
		if target.hp < hp0:
			break
	var after_first: float = target.hp
	for i in 6:
		_mouse_move(4.0, 0.0)
		await _steps(1)
	for i in 6:
		_mouse_move(-4.0, 0.0)
		await _steps(1)
	_check(after_first < hp0 and is_equal_approx(target.hp, after_first),
		"Solid weapon gives one credit per stroke with no repeat credit on overlap (hp %.1f -> %.1f -> %.1f)" % [hp0, after_first, target.hp])
	_release_inputs()
	await _steps(3)

	# 2. Camp tree pn:0 harvest works through GameState.harvest_player_node().
	for node in state.world_node.player_nodes():
		if node.get_meta("player_node_id") != "pn:0":
			continue
		var tree_pos: Vector3 = node.global_position
		_reset_lane("STONE_SPEAR", false, 8.0, "NONE", 1, 0.0, tree_pos + Vector3(0.0, 0.0, 1.18))
		await _steps(6)
		var hits_before := Gathering.hits_left(state, "pn:0")
		var credits_before: int = state.tutorial_harvest_count
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		for i in 12:
			_mouse_move(14.0, 0.0)
			await _steps(1)
		await _steps(4)
		for i in 24:
			_mouse_move(-28.0, 0.0)
			await _steps(1)
			if Gathering.hits_left(state, "pn:0") < hits_before:
				break
		_check(Gathering.hits_left(state, "pn:0") == hits_before - 3 and state.tutorial_harvest_count == credits_before + 1,
			"Solid spear harvests camp tree pn:0 through GameState authority (hits %d -> %d)" % [hits_before, Gathering.hits_left(state, "pn:0")])
		_release_inputs()
		await _steps(3)
		return
	_check(false, "Missing camp tree pn:0")


func _verify_waking_hollow_real_walls() -> void:
	# Enter the REAL Waking Hollow opening cavern and swing at the REAL Splitstone room walls (no test box!).
	var cavern: Node = state.opening_cavern()
	cavern._enter(leader, pc)
	await _steps(8)
	# Stand near the Mouth Tunnel west wall (local x = -2.5, z = 58.0 -> stand at x = -1.65 facing west, yaw = +90 deg).
	var wall_stand := Hollow.ORIGIN + Vector3(-1.60, Hollow.floor_y(Vector2(-1.60, 58.0)), 58.0)
	_reset_lane("STONE_SPEAR", false, 4.0, "NONE", 1, 90.0, wall_stand)
	# Place target cleanly on the far side of the room (inside tunnel, east) so we hit ONLY the real wall.
	target.global_position = Hollow.ORIGIN + Vector3(1.5, Hollow.floor_y(Vector2(1.5, 58.0)), 58.0)
	state.spatial_index.update_unit(target)
	await _steps(6)
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	await _steps(2)
	# Thrust / sweep straight into the real Waking Hollow west Splitstone wall.
	_key(KEY_T, true)
	for i in 16:
		_mouse_move(0.0, -32.0)
		await _steps(1)
		if combat.solid.wall_stop_count > 0:
			break
	var tip_x_local: float = combat.solid.world_tip[1].x - Hollow.ORIGIN.x
	_check(combat.solid.wall_stop_count >= 1 and combat.solid.last_stop_kind == "ROCK" and tip_x_local > -2.65,
		"Real Waking Hollow west room wall stops solid Stone Spear (stops=%d, tip_x=%.2f vs wall=-2.50)" % [combat.solid.wall_stop_count, tip_x_local])
	_release_inputs()
	await _steps(4)

	# Also test the opposite (east) real wall in First Person (yaw = -90 deg, facing +X wall at x = +2.5)!
	var east_stand := Hollow.ORIGIN + Vector3(1.60, Hollow.floor_y(Vector2(1.60, 58.0)), 58.0)
	_reset_lane("STONE_SPEAR", true, 4.0, "NONE", 1, -90.0, east_stand)
	target.global_position = Hollow.ORIGIN + Vector3(-1.5, Hollow.floor_y(Vector2(-1.5, 58.0)), 58.0)
	state.spatial_index.update_unit(target)
	await _steps(6)
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	await _steps(2)
	_key(KEY_T, true)
	for i in 16:
		_mouse_move(0.0, -32.0)
		await _steps(1)
		if combat.solid.wall_stop_count > 0:
			break
	var east_tip_x: float = combat.solid.world_tip[1].x - Hollow.ORIGIN.x
	_check(combat.solid.wall_stop_count >= 1 and combat.solid.last_stop_kind == "ROCK" and east_tip_x < 2.65,
		"Real Waking Hollow east room wall stops solid spear in First Person (stops=%d, tip_x=%.2f vs wall=+2.50)" % [combat.solid.wall_stop_count, east_tip_x])
	_release_inputs()
	await _steps(3)


func _clip_begin(clip_name: String) -> void:
	await process_frame
	print("CLIP %s START %d" % [clip_name, Engine.get_frames_drawn()])


func _clip_end(clip_name: String) -> void:
	await process_frame
	print("CLIP %s END %d" % [clip_name, Engine.get_frames_drawn()])


## Scripted review-clip showcase (--movie) with an adult tribesman at gameplay scale in every shot.
func _record_review_clips() -> void:
	prefs.set_value("combat_aim_reticle", false)
	# Clip 1: Third-person Stone Spear — 3 strength bands (slow / brisk / full 2H) + [T] thrust + body surface stop.
	if clip_only.is_empty() or clip_only == "k1b-tp-spear":
		_reset_lane("STONE_SPEAR", false, 1.48, "NONE", 1, 0.0)
		await _steps(12)
		await _clip_begin("k1b-tp-spear")
		# Slow sweep (Band 1 LIGHT)
		legend.text = "K1b · 3rd Person Stone Spear · Band 1 Slow Sweep"
		await _steps(12)
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		for i in 12:
			_mouse_move(14.0, 0.0)
			await _steps(1)
		await _steps(8)
		for i in 56:
			_mouse_move(-5.5, 0.0)
			await _steps(1)
			if combat.solid != null and combat.solid.hit_count > 0:
				break
		# Pause briefly after each sweep with button held so the stopped pose reads clearly, then release.
		await _steps(16)
		_release_inputs()
		await _steps(12)
		# Brisk sweep (Band 2 BRISK)
		_reset_lane("STONE_SPEAR", false, 1.48, "NONE", 1, 0.0)
		legend.text = "K1b · 3rd Person Stone Spear · Band 2 Brisk Sweep"
		await _steps(12)
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		for i in 14:
			_mouse_move(14.0, 0.0)
			await _steps(1)
		await _steps(14)
		for i in 30:
			_mouse_move(-16.0, 0.0)
			await _steps(1)
			if combat.solid != null and combat.solid.hit_count > 0:
				break
		await _steps(20)
		_release_inputs()
		await _steps(10)
		# Full 2H sweep (Band 3 HEAVY)
		_reset_lane("STONE_SPEAR", false, 1.48, "NONE", 1, 0.0)
		legend.text = "K1b · 3rd Person Stone Spear · Band 3 Full 2H (LMB+RMB)"
		await _steps(12)
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		_mouse_btn(MOUSE_BUTTON_LEFT, true)
		for i in 14:
			_mouse_move(14.0, 0.0)
			await _steps(1)
		await _steps(16)
		for i in 20:
			_mouse_move(-46.0, 0.0)
			await _steps(1)
			if combat.solid != null and combat.solid.hit_count > 0:
				break
		await _steps(24)
		_release_inputs()
		await _steps(12)
		# [T] Straight 2H Thrust
		_reset_lane("STONE_SPEAR", false, 1.50, "NONE", 1, 0.0)
		legend.text = "K1b · 3rd Person Stone Spear · 2H [T] Straight Thrust"
		await _steps(12)
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		_mouse_btn(MOUSE_BUTTON_LEFT, true)
		_key(KEY_T, true)
		for i in 8:
			_mouse_move(0.0, 12.0)
			await _steps(1)
		await _steps(12)
		for i in 14:
			_mouse_move(0.0, -34.0)
			await _steps(1)
		await _steps(24)
		_release_inputs()
		await _steps(10)
		await _clip_end("k1b-tp-spear")

	# Clip 2: Third-person Fists (LMB left, RMB right) + Solid Shield Stop (with Settings Aim Reticle ON).
	if clip_only.is_empty() or clip_only == "k1b-tp-fists-shield":
		_reset_lane("UNARMED", false, 0.74, "NONE", 1, 0.0)
		await _steps(12)
		await _clip_begin("k1b-tp-fists-shield")
		legend.text = "K1b · 3rd Person Fists · LMB Left Arm Only"
		await _steps(10)
		_mouse_btn(MOUSE_BUTTON_LEFT, true)
		for i in 8:
			_mouse_move(-14.0, 0.0)
			await _steps(1)
		for i in 16:
			_mouse_move(24.0, -4.0)
			await _steps(1)
			if combat.solid != null and combat.solid.hit_count > 0:
				break
		await _steps(24)
		_mouse_btn(MOUSE_BUTTON_LEFT, false)
		_reset_lane("UNARMED", false, 0.74, "NONE", 1, 0.0)
		legend.text = "K1b · 3rd Person Fists · RMB Right Arm Only"
		await _steps(12)
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		for i in 8:
			_mouse_move(14.0, 0.0)
			await _steps(1)
		for i in 16:
			_mouse_move(-24.0, -4.0)
			await _steps(1)
			if combat.solid != null and combat.solid.hit_count > 0:
				break
		await _steps(26)
		_mouse_btn(MOUSE_BUTTON_RIGHT, false)
		prefs.set_value("combat_aim_reticle", true)
		legend.text = "K1b · Solid Wood Shield Stop (Settings Aim Reticle ON)"
		_reset_lane("STONE_SPEAR", false, 1.44, "WOOD_SHIELD", 1, 0.0)
		target._npc_guard_remaining = 4.0
		if target._skinned_trial != null:
			target._skinned_trial.update_action("NPC_GUARD", 0.0, 0.05, false)
		await _steps(16)
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		for i in 14:
			_mouse_move(15.0, 0.0)
			await _steps(1)
		await _steps(8)
		for i in 22:
			_mouse_move(-22.0, 0.0)
			await _steps(1)
			if combat.solid != null and combat.solid.shield_stop_count > 0:
				break
		await _steps(36)
		target._npc_guard_remaining = 0.0
		_release_inputs()
		prefs.set_value("combat_aim_reticle", false)
		await _clip_end("k1b-tp-fists-shield")

	# Clip 3: First-person Stone Spear & Fists (1H sweep, 2H Lv.6 thrust, LMB/RMB fists, zero sinking).
	if clip_only.is_empty() or clip_only == "k1b-fp-combat":
		_reset_lane("STONE_SPEAR", true, 1.18, "NONE", 1, 0.0)
		await _steps(12)
		await _clip_begin("k1b-fp-combat")
		legend.text = "K1b · 1st Person Stone Spear · 1H Sweep (Surface Stop)"
		await _steps(12)
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		for i in 10:
			_mouse_move(14.0, 0.0)
			await _steps(1)
		await _steps(8)
		for i in 22:
			_mouse_move(-22.0, 0.0)
			await _steps(1)
			if combat.solid != null and combat.solid.hit_count > 0:
				break
		await _steps(28)
		_release_inputs()
		_reset_lane("STONE_SPEAR", true, 1.24, "NONE", 6, 0.0)
		legend.text = "K1b · 1st Person 2H [T] Thrust (Lv.6 Scaled Knockback)"
		await _steps(14)
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		_mouse_btn(MOUSE_BUTTON_LEFT, true)
		_key(KEY_T, true)
		for i in 6:
			_mouse_move(0.0, 12.0)
			await _steps(1)
		for i in 14:
			_mouse_move(0.0, -34.0)
			await _steps(1)
		await _steps(34)
		_release_inputs()
		_reset_lane("UNARMED", true, 0.88, "NONE", 1, 0.0)
		legend.text = "K1b · 1st Person Fists · LMB Left, RMB Right"
		await _steps(12)
		_mouse_btn(MOUSE_BUTTON_LEFT, true)
		for i in 12:
			_mouse_move(18.0, -8.0)
			await _steps(1)
		await _steps(20)
		_mouse_btn(MOUSE_BUTTON_LEFT, false)
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		for i in 12:
			_mouse_move(-18.0, -8.0)
			await _steps(1)
		await _steps(24)
		_release_inputs()
		await _clip_end("k1b-fp-combat")

	# Clip 4: Real Waking Hollow Room Wall Stop (3rd person + 1st person, adult tribesman in view for scale).
	if clip_only.is_empty() or clip_only == "k1b-cave-wall":
		var cavern: Node = state.opening_cavern()
		cavern._enter(leader, pc)
		await _steps(12)
		# Room 1 (Waking Hollow) west ribbed Splitstone wall at x ~ -9.6, z = 45.0 (near embers lighting).
		# Angle 55 deg northwest so the camera shows the full Stone Spear shaft stopping against the rock wall!
		var wall_stand := Hollow.ORIGIN + Vector3(-8.40, Hollow.floor_y(Vector2(-8.40, 45.0)), 45.0)
		_reset_lane("STONE_SPEAR", false, 3.0, "NONE", 1, 55.0, wall_stand)
		pc.cam_distance = 3.8
		pc.target_cam_distance = 3.8
		# Place an adult tribesman cleanly inside the chamber beside the Chieftain as scale reference.
		target.global_position = Hollow.ORIGIN + Vector3(-7.40, Hollow.floor_y(Vector2(-7.40, 43.2)), 43.2)
		target.rotation.y = 0.55
		state.spatial_index.update_unit(target)
		pc._update_camera(0.0)
		await _steps(12)
		await _clip_begin("k1b-cave-wall")
		legend.text = "K1b · Real Waking Hollow Wall Stops Solid Spear (3rd Person)"
		await _steps(12)
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		# Wind up right into open room, then sweep left solidly into the real west Splitstone wall.
		for i in 10:
			_mouse_move(12.0, 0.0)
			await _steps(1)
		await _steps(8)
		for i in 22:
			_mouse_move(-26.0, 0.0)
			await _steps(1)
			if combat.solid != null and combat.solid.wall_stop_count > 0:
				break
		await _steps(28)
		_release_inputs()
		# Repeat into the real wall in 1st person with the adult tribesman still visible in frame!
		_reset_lane("STONE_SPEAR", true, 3.0, "NONE", 1, 90.0, wall_stand)
		target.global_position = Hollow.ORIGIN + Vector3(-8.95, Hollow.floor_y(Vector2(-8.95, 43.4)), 43.4)
		target.rotation.y = 0.35
		state.spatial_index.update_unit(target)
		pc._update_camera(0.0)
		legend.text = "K1b · Real Waking Hollow Wall Stops Solid Spear (1st Person)"
		await _steps(16)
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		_key(KEY_T, true)
		for i in 18:
			_mouse_move(0.0, -32.0)
			await _steps(1)
		await _steps(32)
		_release_inputs()
		await _clip_end("k1b-cave-wall")
