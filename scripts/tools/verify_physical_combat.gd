extends SceneTree
## K1b physical combat verifier: solid weapon contact (fists & Stone Spear), real Waking Hollow walls,
## < 3 cm surface stop, shield stops, 3 momentum strength bands, LMB/RMB/2H/Thrust (and rebound key),
## Settings aim-reticle toggle (off by default), over-shoulder 3rd-person camera, level-scaled force,
## and harvest parity. Supports --play for live control and --movie for recording review clips.

const Armour = preload("res://scripts/entities/physical_armour.gd")
const Data = preload("res://scripts/core/game_data.gd")
const World = preload("res://scripts/core/world_layout.gd")
const Hollow = preload("res://scripts/systems/opening_cavern_layout.gd")
const Harness = preload("res://scripts/tools/verify_harness.gd")
const Gathering = preload("res://scripts/core/player_gathering.gd")
const WeaponGeometry = preload("res://scripts/entities/weapon_geometry.gd")
const NpcDuelAI = preload("res://scripts/entities/npc_duel_ai.gd")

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
var movie_bosses := "--movie-k1f-bosses" in OS.get_cmdline_user_args()
var movie_k1i := "--movie-k1i" in OS.get_cmdline_user_args()
var only_k1i := "--k1i-only" in OS.get_cmdline_user_args()
var _shot_scene: GDScript
var movie_k1h := "--movie-k1h" in OS.get_cmdline_user_args()
var bench_review := "--phase5" in OS.get_cmdline_user_args()
var only_k1h := bench_review or "--k1h-only" in OS.get_cmdline_user_args()
var movie_k1g := "--movie-k1g" in OS.get_cmdline_user_args()
var before_arms := "--before-31a" in OS.get_cmdline_user_args()
var p2_checks := "--p2-only" in OS.get_cmdline_user_args()
var movie_arms := "--movie-31a" in OS.get_cmdline_user_args()
var movie_k1f := "--movie-k1f" in OS.get_cmdline_user_args()
var movie_k1e := "--movie-k1e" in OS.get_cmdline_user_args()
var play_k1j := playing and ("--k1j" in OS.get_cmdline_user_args() or "--legacy-fists" in OS.get_cmdline_user_args())
var movie_k1j := "--movie-k1j" in OS.get_cmdline_user_args()
var review_weapons := "--phase4" in OS.get_cmdline_user_args()
var blade_tests := review_weapons or "--k1j-blades-only" in OS.get_cmdline_user_args()
var blade_movie := "--movie-k1j-blades" in OS.get_cmdline_user_args()
var haft_tests := "--k1j-weapons-only" in OS.get_cmdline_user_args()
var haft_movie := "--movie-k1j-weapons" in OS.get_cmdline_user_args()
var only_k1j := "--k1j-only" in OS.get_cmdline_user_args()
var only_k1e := "--k1e-only" in OS.get_cmdline_user_args()
var side_recovery := "--side-recovery" in OS.get_cmdline_user_args()
var movie_k1d := "--movie-k1d" in OS.get_cmdline_user_args()
var movie_k1c_mode := "--movie-k1c" in OS.get_cmdline_user_args()
var k1c_only := "--k1c-only" in OS.get_cmdline_user_args()
var clip_only := ""
var legend := Label.new()
var clip_frame := 0
var clip_marks: Array[Dictionary] = []
var _unit_combat_ai: GDScript
var _npc_melee_swing_cls: GDScript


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
	if bench_review:
		prefs.set_value("ui_scale", 1.1 if "--large-ui" in OS.get_cmdline_user_args() else 0.9)
	_unit_combat_ai = load("res://scripts/entities/unit_combat_ai.gd")
	_npc_melee_swing_cls = load("res://scripts/entities/npc_melee_swing.gd")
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
	pc.k0_enabled = false
	if only_k1j or movie_k1j:
		pc.k1j_enabled = true

	site = state.ground_for_overhaul(state.valley_layout.camp_position(0) + Vector3(4.5, 0.0, 5.0))
	target = state.faction_controllers[1].spawn_colonist(site + Vector3.FORWARD * 1.45, Data.Lineage.CRAG_BORN, Data.Gender.MALE, Data.Role.WARRIOR)
	target.set_physics_process(false)
	physics_frame.connect(_tick_target)
	target.equip_loadout("UNARMED" if play_k1j or movie_k1j or haft_movie or haft_tests or blade_tests or blade_movie else "STONE_SPEAR", "NONE", {"equipped_offhand_id": "NONE"})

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

	_reset_lane("UNARMED" if play_k1j or movie_k1j or haft_movie or haft_tests or blade_tests or blade_movie else "STONE_SPEAR", false, 1.48)
	await _steps(12)

	if play_k1j:
		var loadout := "UNARMED"
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--k1j-weapon="):
				loadout = arg.get_slice("=", 1)
		var gap := 0.78 if loadout == "UNARMED" else _haft_gap(loadout)
		if loadout != "UNARMED" and "--thrust-lane" in OS.get_cmdline_user_args():
			gap = _thrust_gap(WeaponGeometry.spec_for(loadout))
		_reset_lane(loadout, false, gap)
		var mode := "K1j" if "--k1j" in OS.get_cmdline_user_args() else "31A"
		if loadout != "UNARMED":
			var spec := WeaponGeometry.spec_for(loadout)
			var controls := "LMB / RMB separate knives" if spec.frame == "FLINT_DIRK" else "Hold RMB and fling"
			if spec.supports_two_hand:
				controls += "   ·   Both for two hands"
			legend.text = mode + "   ·   " + loadout + "   ·   " + controls + "   ·   Hold T and push to thrust   ·   Z view   ·   J look"
			return
		legend.text = mode + "   ·   LMB / RMB hold   ·   Push to punch, pull back to chamber   ·   Z view   ·   J look"
		return
	if playing:
		legend.text = "K1e · LMB Left · RMB Right · T Thrust · Q/E Grab · X Kick · Z POV · J Look"
		return

	if blade_tests or blade_movie:
		await _verify_blades()
	elif haft_tests or haft_movie:
		await _verify_hafts()
	elif only_k1j or movie_k1j:
		await _verify_k1j()
	elif p2_checks:
		await _verify_p2()
	elif movie_arms:
		await _review_arms()
	elif movie_bosses:
		await _k1f_bosses()
	elif movie_k1i or only_k1i:
		_shot_scene = load("res://scripts/entities/projectile_3d.gd")
		await _verify_k1i()
	elif movie_k1h or only_k1h:
		await _verify_k1h()
	elif movie_k1g:
		await _verify_k1g()
	elif movie_k1f or "--k1f-only" in OS.get_cmdline_user_args():
		await _verify_k1f()
	elif movie_k1e or only_k1e:
		await _verify_k1e(scene)
	elif movie_k1c_mode:
		await _record_k1c_clips(scene)
		if failures == 0:
			print("PHYSICAL COMBAT VERIFICATION PASSED (%d checks)" % checks)
		else:
			push_error("PHYSICAL COMBAT VERIFICATION FAILED (%d/%d)" % [failures, checks])
		quit(0 if failures == 0 else 1)
		return
	elif side_recovery:
		await _verify_side_recovery(scene)
	elif movie_k1d:
		await _verify_k1d(scene)
	elif movie_mode:
		await _record_review_clips()
	else:
		if not k1c_only:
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
		await _verify_k1c_tier_a_stability_and_impact()
		await _verify_k1c_tier_b_and_tier_c()
		await _verify_k1c_npc_solid_blade_stops_and_recoil()
		await _verify_k1c_enemy_duel_ai()
		if not k1c_only:
			await _verify_k1e(scene)
			await _verify_k1d(scene)

	state.end_campaign()
	root.remove_child(scene)
	scene.queue_free()
	await process_frame
	if not side_recovery and not blade_tests and not blade_movie and not haft_tests and not haft_movie and not only_k1j and not movie_k1j and not p2_checks and not movie_arms and not movie_k1i and not only_k1i and not movie_k1h and not only_k1h and not movie_k1g and not movie_bosses and not movie_k1f and "--k1f-only" not in OS.get_cmdline_user_args() and not movie_mode and not movie_k1c_mode and not movie_k1e and not only_k1e:
		await _verify_k1c_custom_battle_cap()
	if failures == 0:
		print("PHYSICAL COMBAT VERIFICATION PASSED (%d checks)" % checks)
	else:
		push_error("PHYSICAL COMBAT VERIFICATION FAILED (%d/%d)" % [failures, checks])
	quit(0 if failures == 0 else 1)


func _verify_blades() -> void:
	if review_weapons:
		await preload("res://scripts/tools/combat_weapon_review.gd").new().run(self)
		return
	if blade_tests:
		pc.k1j_enabled = true
		await _blade_controls()
		await _blade_free_swings()
	var observer := Camera3D.new()
	root.add_child(observer)
	if blade_movie:
		hud.hide()
		legend.hide()
	for move in ["FLINT_DIRK", "OBSIDIAN_CLEAVER", "DEEP_SHIV", "STONE_SPEAR", "GREAT_SPEAR"]:
		var thrust: bool = move in ["DEEP_SHIV", "STONE_SPEAR", "GREAT_SPEAR"]
		for fp in [false, true]:
			if blade_movie:
				await _blade_take(move, thrust, fp, false, observer)
			await _blade_take(move, thrust, fp, true, observer)
	pc.camera.current = true
	root.remove_child(observer)
	observer.queue_free()
	if blade_tests:
		await _weapon_walls(true)


func _blade_controls() -> void:
	# Two independent wrists. Grab the other knife during the cut, then
	# let the right go. Neither button may respawn the opposite mass.
	_reset_lane("FLINT_DIRK", true, 4.0)
	await _steps(20)
	prefs.set_value("combat_aim_reticle", true)
	_mouse_btn(MOUSE_BUTTON_LEFT, true)
	await _steps(10)
	var solid: RefCounted = combat.solid
	var left: RefCounted = solid.left_knife
	_check(left != null and solid.main_haft == null, "LMB raises only the left knife")
	_mouse_move(80, 0)
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	await _steps(4)
	var right: RefCounted = solid.main_haft
	_check(solid.left_knife == left and right.weapon != left.weapon and not solid.two_handed, "Pair has two independent weapons")
	_mouse_move(-85, 5)
	await _steps(7)
	_mouse_btn(MOUSE_BUTTON_RIGHT, false)
	await _steps(3)
	_check(solid.haft == left and solid.main_haft == null and solid.world_ready[0], "Right release leaves the left knife in motion")
	_mouse_btn(MOUSE_BUTTON_LEFT, false)
	# U is normally the left arm. Binding thrust to U swaps T onto that arm.
	var swapped: String = prefs.set_keybind("thrust", KEY_U)
	_key(KEY_T, true)
	await _steps(4)
	left = solid.left_knife
	_check(swapped == "arm_left" and left != null and not solid.thrust_held, "T raises left knife after binding swap")
	var velocity: Vector3 = left.weapon.linear_velocity
	_key(KEY_U, true)
	_check(solid.left_knife == left and left.thrust and left.weapon.linear_velocity == velocity, "U changes target without resetting momentum")
	await _steps(5)
	await process_frame
	_check(hud._melee_aim_reticle.visible and hud._melee_aim_reticle.modulate.b < 0.9, "HUD shows the physical thrust target")
	_key(KEY_U, false)
	await _steps(4)
	await process_frame
	_check(not left.thrust and hud._melee_aim_reticle.modulate == Color.WHITE, "Release U returns to swing and white aim")
	_key(KEY_T, false)
	_check(solid.haft == null, "Swapped arm hotkey releases the knife")
	_release_inputs()
	prefs.set_keybind("thrust", KEY_T)
	prefs.set_value("combat_aim_reticle", false)
	for pad in [false, true]:
		_reset_lane("GREAT_SPEAR", true, 4.0)
		await _steps(16)
		if pad:
			_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
			_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
			_pad_button(JOY_BUTTON_RIGHT_STICK, true)
			_axis(JOY_AXIS_RIGHT_Y, 1.0)
		else:
			_mouse_btn(MOUSE_BUTTON_RIGHT, true)
			_mouse_btn(MOUSE_BUTTON_LEFT, true)
			_key(KEY_T, true)
		solid = combat.solid
		for i in 26:
			if not pad:
				_mouse_move(0, 16)
			await physics_frame
		var held: RefCounted = solid.haft
		var label := "R3" if pad else "T"
		_check(held != null and held.thrust and held.slide > 0.28 and solid.two_handed, label + " full draw shortens the grip")
		if pad:
			_axis(JOY_AXIS_RIGHT_Y, -1.0)
		var before: Vector3 = solid.world_tip[1]
		var error := 0.0
		var travel := 0.0
		for i in 18:
			if not pad:
				_mouse_move(0, -24)
			await physics_frame
			error = maxf(error, _blade_error(solid, 1))
			travel = maxf(travel, before.z - solid.world_tip[1].z)
		print("PURCHASE ", label, " travel ", travel, " render ", error)
		_check(held.slide > 0.28 and travel > 0.12 and error < 0.01, label + " stab retains purchase and reaches forward")
		if pad:
			_axis(JOY_AXIS_RIGHT_Y, 0.0)
			_pad_button(JOY_BUTTON_RIGHT_STICK, false)
		else:
			_key(KEY_T, false)
		await _steps(14)
		_check(solid.haft == held and held.slide == 0 and not held.thrust, label + " release keeps the same physical spear")
		if pad:
			_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
			_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
		_release_inputs()


func _blade_error(solid, side: int) -> float:
	var vm: Node3D = pc._fp_viewmodel
	var gear: Node3D = vm._spear_mount if side == 1 else vm._offhand_mount
	var pivot: Node3D = vm._right_pivot if side == 1 else vm._left_pivot
	var error := pivot.global_position.distance_to(solid.world_grip[side])
	error = maxf(error, gear.to_global(vm._weapon_pose.model_point).distance_to(solid.world_tip[side]))
	if solid.two_handed:
		error = maxf(error, vm._left_pivot.global_position.distance_to(solid.world_grip[0]))
	return error


func _blade_free_swings() -> void:
	for id in WeaponGeometry.PARTS:
		var spec := WeaponGeometry.spec_for(id)
		if spec.frame == "BARBED_JAVELIN":
			continue
		_reset_lane(id, true, 4.0)
		await _steps(14)
		var pair: bool = spec.frame == "FLINT_DIRK"
		var blade: bool = spec.edge != Vector3.ZERO
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		if pair or spec.requires_two_hand:
			_mouse_btn(MOUSE_BUTTON_LEFT, true)
		var solid: RefCounted = combat.solid
		await _steps(12)
		var drive: RefCounted = solid.main_haft
		var error := 0.0
		var pin := 0.0
		var peak := 0.0
		var carry := 0.0
		if blade:
			_mouse_move(-145, 18)
			for i in 32:
				await physics_frame
				peak = maxf(peak, solid.stroke_speed[1])
				carry = maxf(carry, drive.yaw - solid.cur_yaw[1])
				error = maxf(error, _blade_error(solid, 1))
				pin = maxf(pin, drive.grip().distance_to(drive.hand.body.global_position))
				if pair:
					error = maxf(error, _blade_error(solid, 0))
			_check(carry > 0.01 and peak > 2.0, id + " swing carries past the mouse target")
		_key(KEY_T, true)
		await _steps(45)
		var start: Vector3 = solid.world_tip[1]
		var travel := 0.0
		var thrust_speed := 0.0
		_mouse_move(0, -150)
		for i in 22:
			await physics_frame
			travel = maxf(travel, start.z - solid.world_tip[1].z)
			thrust_speed = maxf(thrust_speed, -solid.tip_vel_local[1].z)
			pin = maxf(pin, drive.grip().distance_to(drive.hand.body.global_position))
			error = maxf(error, _blade_error(solid, 1))
			if pair:
				error = maxf(error, _blade_error(solid, 0))
		print("FREE ", id, " peak %.2f carry %.2f stab %.2f travel %.2f pin %.4f render %.4f" % [peak, carry, thrust_speed, travel, pin, error])
		_check(solid.main_haft == drive and drive.thrust and travel > 0.12 and thrust_speed > 1.2, id + " thrust from the same live grip")
		_check(error < 0.01 and pin < 0.03 and solid.hit_count == 0, id + " point and palm match the sweep with stable pin")
		_release_inputs()
		_check(solid.haft == null and drive.hand.body == null, id + " release drops both motors")


func _thrust_gap(spec: Dictionary) -> float:
	return float(spec.tip_ahead_m) + 0.54 - maxf(0.0, spec.second_grip_offset if spec.requires_two_hand else 0.0)


func _blade_take(id: String, thrust: bool, fp: bool, modern: bool, observer: Camera3D) -> void:
	var spec := WeaponGeometry.spec_for(id)
	var name := "k1jb-%s%s-%s" % [id.to_lower(), "-fp" if fp else "", "new" if modern else "old"]
	var gap := _thrust_gap(spec) if thrust else _haft_gap(id)
	pc.k1j_enabled = modern
	_reset_lane(id, fp, gap)
	if fp:
		pc.camera.current = true
	else:
		observer.current = true
		observer.fov = 48.0
		var centre := site + Vector3(0, 1.0, -gap * 0.5)
		observer.global_position = centre + Vector3(3.05, 0.50, -0.59)
		observer.look_at(centre)
	await _steps(20)
	if thrust:
		_key(KEY_T, true)
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	if spec.requires_two_hand:
		_mouse_btn(MOUSE_BUTTON_LEFT, true)
	var solid: RefCounted = combat.solid
	await _steps(6)
	await _clip_begin(name)
	if not thrust:
		_mouse_move(55, 0)
	await _steps(30)
	var early: int = solid.hit_count
	var peak := 0.0
	var travel := 0.0
	var first: Vector3 = solid.world_tip[1]
	for i in 36:
		if i < 2:
			_mouse_move(0 if thrust else -103, -78 if thrust else 12)
		await physics_frame
		peak = maxf(peak, solid.stroke_speed[1])
		travel = maxf(travel, first.z - solid.world_tip[1].z)
	print("BLADE ", name, " early %d hits %d peak %.2f contact %.2f %s %s travel %.2f" % [early, solid.hit_count, peak, solid.last_head_speed, solid.last_band_name, solid.last_landing, travel])
	if modern:
		_check(early == 0 and solid.hit_count == 1, name + " single hit after drag")
		_check(solid.last_landing == ("STAB" if thrust else "SLASH") and solid.last_head_speed > 0 and solid.last_head_speed <= peak + 0.001, name + " point or edge at measured speed")
	_release_inputs()
	await _steps(25)
	await _clip_end(name)


func _verify_hafts() -> void:
	if haft_movie:
		var observer := Camera3D.new()
		root.add_child(observer)
		hud.hide()
		legend.hide()
		for id in ["STONE_SPEAR", "DINO_TOOTH_SPEAR", "WOODEN_CLUB", "WAR_CLUB"]:
			for fp in [false, true]:
				for modern in [false, true]:
					await _haft_take(id, fp, modern, observer)
		pc.camera.current = true
		root.remove_child(observer)
		observer.queue_free()
		return
	pc.k1j_enabled = true
	var lag_by_id := {}
	for id in WeaponGeometry.PARTS:
		var spec := WeaponGeometry.spec_for(id)
		if spec.frame not in ["STONE_SPEAR", "GREAT_SPEAR", "WOODEN_CLUB", "WAR_CLUB", "GLOOM_CLUB"]:
			continue
		var paired := bool(spec.requires_two_hand)
		_reset_lane(id, true, 4.0)
		await _steps(20)
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		if paired:
			_mouse_btn(MOUSE_BUTTON_LEFT, true)
		var solid: RefCounted = combat.solid
		await _steps(18)
		_check(solid.haft != null and is_instance_valid(solid.haft.weapon), "Jolt " + id)
		if solid.haft == null:
			continue
		var h: RefCounted = solid.haft
		_check(not h.weapon.freeze and is_equal_approx(h.weapon.mass, spec.mass_kg) and h.joint.node_b == h.joint.get_path_to(h.weapon), id + " assembled mass pinned to the driven hand")
		var vm: Node3D = pc._fp_viewmodel
		var peak := 0.0
		var lag := 0.0
		var follow := 0.0
		var error := 0.0
		var pin := 0.0
		var yaw: float = pc.cam_yaw
		_mouse_move(-160, 25)
		for i in 48:
			await physics_frame
			peak = maxf(peak, solid.stroke_speed[1])
			pin = maxf(pin, h.weapon.global_position.distance_to(h.hand.body.global_position))
			if i == 6:
				lag = h.weapon.global_basis.y.angle_to(h.aim)
			follow = maxf(follow, -solid.cur_yaw[1] + h.yaw)
			error = maxf(error, vm._spear_mount.to_global(vm._weapon_pose.model_point).distance_to(solid.world_tip[1]))
			error = maxf(error, vm._right_pivot.global_position.distance_to(solid.world_grip[1]))
			if paired:
				error = maxf(error, vm._left_pivot.global_position.distance_to(solid.world_grip[0]))
		print("HAFT ", id, " peak %.2f lag %.3f follow %.3f pin %.4f render %.4f" % [peak, lag, follow, pin, error])
		lag_by_id[id] = lag
		_check(absf(pc.cam_yaw - yaw) < 0.001 and follow > 0.02 and peak > 2.0, id + " free swing follows through with fixed camera")
		_check(error < 0.01 and pin < 0.03, id + " visible point, palms and Jolt grip")
		if paired:
			_mouse_btn(MOUSE_BUTTON_RIGHT, false)
			await _steps(2)
			_check(solid.haft == h and solid.world_ready[0], id + " staggered release keeps one weapon")
			_mouse_move(70, -25)
			await _steps(8)
			# At physics_frame the body has already integrated again. Use
			# both endpoints from the sweep that supplied this rendered frame.
			var grip: Vector3 = solid.world_grip[0]
			var axis: Vector3 = grip.direction_to(solid.world_tip[0])
			var support: Vector3 = grip + axis * float(spec.second_grip_offset)
			var gap := support.distance_to(vm._left_pivot.global_position)
			print("SUPPORT ", id, " gap ", gap, " next tick delta ", support.distance_to(grip + h.weapon.global_basis.y * h.spacing))
			_check(gap < 0.01, id + " left purchase remains seated")
		_release_inputs()
		_check(solid.haft == null and not h.weapon.is_inside_tree() and h.hand.body == null, id + " release")
	_check(lag_by_id.DINO_TOOTH_SPEAR > lag_by_id.CRUDE_SPEAR and lag_by_id.WAR_CLUB > lag_by_id.CRUDE_CLUB, "Longer heavier assemblies lag more")
	for id in ["STONE_SPEAR", "GREAT_SPEAR", "DINO_TOOTH_SPEAR", "WOODEN_CLUB", "WAR_CLUB"]:
		await _haft_take(id, false, true, null)
	await _haft_stops()


func _haft_stops() -> void:
	_reset_lane("STONE_SPEAR", false, 1.44, "WOOD_SHIELD")
	await _steps(20)
	var hp: float = target.hp
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	await _steps(18)
	_mouse_move(-160, 28)
	await _steps(28)
	_check(combat.solid.shield_stop_count > 0 and target.hp == hp, "Physical swing stops on shield")
	_release_inputs()
	_reset_lane("STONE_SPEAR", true, 4.0)
	await _steps(20)
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	await _steps(8)
	for i in 60:
		_mouse_move(-0.2, 0.0)
		await physics_frame
	_check(combat.solid.stroke_speed[1] < 1.0, "Slow guard placement")
	_key(KEY_T, true)
	await _steps(2)
	_check(combat.solid.haft != null and combat.solid.haft.thrust and combat.solid.thrust_held, "T keeps the physical weapon")
	_key(KEY_T, false)
	await _steps(3)
	_check(combat.solid.haft != null and combat.solid.hit_count == 0, "T release restores swing")
	_release_inputs()
	await _weapon_walls(false)


func _weapon_walls(thrust: bool) -> void:
	state.opening_cavern()._enter(leader, pc)
	await _steps(8)
	var starts := {"DEEP_SHIV": -2.02, "OBSIDIAN_CLEAVER": -1.52, "STONE_SPEAR": -1.15} if thrust else {"GREAT_SPEAR": -1.6, "WAR_CLUB": -1.6}
	for id in starts:
		var x: float = starts[id]
		var stand := Hollow.ORIGIN + Vector3(x, Hollow.floor_y(Vector2(x, 58.0)), 58.0)
		_reset_lane(id, true, 4.0, "NONE", 1, 90.0, stand)
		target.global_position = Hollow.ORIGIN + Vector3(1.5, Hollow.floor_y(Vector2(1.5, 58.0)), 58.0)
		state.spatial_index.update_unit(target)
		await _steps(12)
		if thrust:
			_key(KEY_T, true)
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		if WeaponGeometry.heavy_haft(id):
			_mouse_btn(MOUSE_BUTTON_LEFT, true)
		await _steps(10)
		if thrust:
			_mouse_move(0, -150)
		else:
			_mouse_move(-125, 20)
		var depth := 0.0
		var reach := 0.0
		var arm_reach := 0.54
		var cave: Node = state.opening_cavern()
		for i in 36:
			await physics_frame
			var solid: RefCounted = combat.solid
			# Splitstone is uneven. Measure penetration against the actual
			# rock face at this height, including the visible point.
			var vm: Node3D = pc._fp_viewmodel
			for tip: Vector3 in [solid.world_tip[1], vm._spear_mount.to_global(vm._weapon_pose.model_point)]:
				var rock: Dictionary = cave.rock_hit(pc.camera.global_position, tip)
				if not rock.is_empty():
					depth = maxf(depth, tip.distance_to(rock.position))
			reach = maxf(reach, solid.world_grip[1].distance_to(solid.haft.hand.shoulder))
			arm_reach = maxf(arm_reach, float(solid.haft.hand.reach))
		print("HAFT wall ", id, " depth ", depth, " reach ", reach, " arm ", arm_reach, " stop ", combat.solid.last_stop_kind)
		_check(combat.solid.last_stop_kind == "ROCK" and depth < 0.03 and reach <= arm_reach + 0.02, id + " stops at Waking Hollow")
		_release_inputs()


func _haft_gap(id: String) -> float:
	var spec := WeaponGeometry.spec_for(id)
	# The front palm takes up part of the long spear's reach.
	# Floor at 0.74 m so short blades (FLINT_DIRK) start at sparring range rather than
	# relying on the old 0.72 m capsule collision wall to push fighters apart before guard.
	return maxf(0.74, float(spec.tip_ahead_m) + (0.25 if spec.frame != "GREAT_SPEAR" else -0.12))


func _haft_take(id: String, fp: bool, modern: bool, observer) -> void:
	pc.k1j_enabled = modern
	var gap := _haft_gap(id)
	_reset_lane(id, fp, gap)
	var name := "k1jw-%s%s-%s" % [id.to_lower(), "-fp" if fp else "", "new" if modern else "old"]
	if fp:
		pc.camera.current = true
	elif observer != null:
		observer.current = true
		observer.fov = 49.0
		var centre := site + Vector3(0, 1.0, -gap * 0.5)
		observer.global_position = centre + Vector3(3.05, 0.50, -0.59)
		observer.look_at(centre)
	await _steps(26)
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	if WeaponGeometry.heavy_haft(id):
		_mouse_btn(MOUSE_BUTTON_LEFT, true)
	var solid: RefCounted = combat.solid
	await _steps(6)
	await _clip_begin(name)
	_check(solid.hit_count == 0, name + " stationary guard")
	_mouse_move(55, 0)
	await _steps(32)
	print("HAFT wind-up ", name, " hits ", solid.hit_count)
	if modern:
		_check(solid.hit_count == 0, name + " wind-up clear")
	var peak := 0.0
	for i in 36:
		if i < 2:
			_mouse_move(-103, 12)
		await physics_frame
		peak = maxf(peak, solid.stroke_speed[1])
	print("HAFT ", name, " peak %.2f contact %.2f band %s hits %d" % [peak, solid.last_head_speed, solid.last_band_name, solid.hit_count])
	if modern:
		_check(solid.hit_count == 1 and solid.last_head_speed > 0.0 and solid.last_head_speed <= peak + 0.001, name + " single contact at swept speed")
	_release_inputs()
	await _steps(25)
	await _clip_end(name)


func _verify_k1j() -> void:
	await _verify_jolt_engine()
	if movie_k1j:
		await _fist_clips()
		return
	var fixed := await _fist_trial("fixed")
	var jab := await _fist_trial("jab")
	var cross := await _fist_trial("cross")
	var step := await _fist_trial("step")
	var hit := await _fist_trial("hit")
	var slow := await _fist_trial("slow")
	var left := await _fist_trial("left")
	var fp := await _fist_trial("fp")
	_check(cross.peak >= 7.0 and jab.peak >= 7.0 and left.peak >= 7.0,
		"K1j LMB jab %.2f, RMB jab %.2f, cross %.2f m/s" % [left.peak, jab.peak, cross.peak])
	_check(hit.damage > 0 and hit.count == 1 and hit.contact >= 7.0 and hit.band == WeaponGeometry.StrengthBand.HEAVY
		and is_equal_approx(hit.contact, hit.incident), "K1j one heavy contact at measured %.2f m/s, %.2f HP" % [hit.contact, hit.damage])
	_check(hit.rising and hit.samples >= 3, "K1j accelerates through contact %s" % str(hit.speeds))
	_check(jab.reached and jab.travel > 0.15 and jab.forward, "K1j keeps moving %.3f m after last mouse event until reach" % jab.travel)
	_check(jab.peak > fixed.peak + 0.05 and jab.turn > 0.03,
		"K1j chest twist %.1f degrees, same jab without/with twist %.2f / %.2f m/s" % [rad_to_deg(jab.turn), fixed.peak, jab.peak])
	_check(step.walk > 0.25 and step.peak > jab.peak, "K1j W step %.2f m adds speed to %.2f m/s" % [step.walk, step.peak])
	_check(slow.peak < float(WeaponGeometry.spec_for("UNARMED").min_speed) and slow.damage == 0.0 and slow.travelled > 0.05,
		"K1j slow placement %.3f m at %.2f m/s stays below damage" % [slow.travelled, slow.peak])
	_check(fp.error < 0.015 and fp.peak >= 7.0, "K1j first-person wrist error %.4f m, speed %.2f m/s" % [fp.error, fp.peak])
	var b: Node = leader._physical_body
	_check(b.blowups == 0 and b.max_stretch < 0.05, "K1j no blowups, max joint gap %.4f m" % b.max_stretch)


func _fist_trial(trial: String) -> Dictionary:
	var keys := {}
	var side := 0 if trial == "left" else 1
	var button := MOUSE_BUTTON_RIGHT if side == 1 else MOUSE_BUTTON_LEFT
	_reset_lane("UNARMED", trial == "fp", 0.74 if trial == "hit" else 4.0)
	await _steps(26)
	_mouse_btn(button, true)
	var solid: RefCounted = combat.solid
	solid.twist_enabled = trial != "fixed"
	await _steps(26)
	if trial == "step":
		Harness.hold_key(keys, KEY_W, true)
		await _steps(23)
	var fist: RefCounted = solid.fists[side]
	var b: Node = leader._physical_body
	var chest: RigidBody3D = b.parts[b._i_chest]
	var start := chest.global_basis
	var hp: float = target.hp
	var initial: Vector3 = solid.world_tip[side]
	var previous := initial
	var yaw: float = pc.cam_yaw
	var speeds: Array[float] = []
	var peak := 0.0
	var error := 0.0
	var travel := 0.0
	var forward := true
	var reached := false
	var rising := true
	var turn := 0.0
	var excess := 0.0
	var incident := 0.0
	for i in (60 if trial == "slow" else 24):
		if trial == "slow":
			_mouse_move(-0.25, -0.5)
		elif i < 2:
			_mouse_move(-48 if trial == "cross" else (12 if side == 0 else -12), -60)
		await physics_frame
		var speed: float = solid.stroke_speed[side]
		var tip: Vector3 = solid.world_tip[side]
		turn = maxf(turn, absf((chest.global_basis * start.inverse()).get_euler().y))
		excess = maxf(excess, tip.distance_to(fist.shoulder) - fist.reach)
		if pc.is_first_person:
			error = maxf(error, _hand_pos(side).distance_to(solid.fp_grip_local[side]))
		if not reached and incident == 0.0:
			peak = maxf(peak, speed)
			if not speeds.is_empty() and speed < speeds.back() - 0.01:
				rising = false
			speeds.append(speed)
			if i >= 2:
				travel += previous.distance_to(tip)
				forward = forward and tip.z < previous.z
			if solid.hit_count > 0:
				incident = fist.incident.length()
			reached = fist.at_limit
		previous = tip
	var result := {"peak": peak, "travel": travel, "forward": forward, "reached": reached,
		"damage": hp - target.hp, "contact": solid.last_head_speed, "incident": incident, "band": solid.last_band,
		"count": solid.hit_count, "travelled": initial.distance_to(previous), "turn": turn, "walk": site.z - leader.global_position.z,
		"rising": rising, "samples": speeds.size(), "speeds": speeds, "error": error}
	_check(excess < 0.001 and is_equal_approx(pc.cam_yaw, yaw) and not solid.arm_active[1-side]
		and fist.motor is Generic6DOFJoint3D and not fist.body.freeze,
		"K1j %s independent Jolt fist, camera locked, reach excess %.4f m" % [trial, excess])
	Harness.hold_key(keys, KEY_W, false)
	_release_inputs()
	await _steps(12)
	_check(fist.body == null and fist.motor == null and not solid.any_active(), "K1j %s releases hand and motor" % trial)
	return result


func _fist_clips() -> void:
	var observer := Camera3D.new()
	root.add_child(observer)
	hud.hide()
	legend.hide()
	for move in ["jab", "hook", "cross", "guard", "step", "fp"]:
		if not clip_only.is_empty() and clip_only != move:
			continue
		for modern in [false, true]:
			var name := "k1j-%s-%s" % [move, "new" if modern else "old"]
			var gap := 1.88 if move == "step" else (1.08 if move == "guard" else 0.69)
			pc.k1j_enabled = modern
			_reset_lane("UNARMED", move == "fp", gap)
			if move == "fp":
				pc.camera.current = true
			else:
				observer.current = true
				observer.fov = 49.0 if move != "step" else 57.0
				var centre := site + Vector3(0, 0.98, -gap * 0.5)
				observer.global_position = centre + Vector3(-2.55 if move == "jab" else 2.55, 0.37, -0.49)
				observer.look_at(centre)
			await _steps(26)
			var keys := {}
			var button := MOUSE_BUTTON_LEFT if move == "jab" else MOUSE_BUTTON_RIGHT
			_mouse_btn(button, true)
			var solid: RefCounted = combat.solid
			await _steps(6)
			await _clip_begin(name)
			if move == "step":
				Harness.hold_key(keys, KEY_W, true)
			await _steps(23)
			var peak := 0.0
			for i in (60 if move == "guard" else 24):
				if move == "guard":
					_mouse_move(-0.25, -0.5)
				elif i < 2:
					match move:
						"hook": _mouse_move(-78, -14)
						"cross": _mouse_move(-48, -60)
						"jab": _mouse_move(12, -60)
						_: _mouse_move(-12, -60)
				await physics_frame
				if i == 4:
					Harness.hold_key(keys, KEY_W, false)
				peak = maxf(peak, solid.stroke_speed[solid.primary_side()])
			print("K1J %s peak %.2f contact %.2f band %s" % [name, peak, solid.last_head_speed, solid.last_band_name])
			_release_inputs()
			await _steps(25)
			await _clip_end(name)
			_check(not solid.any_active(), "K1j release " + name)
	pc.camera.current = true
	root.remove_child(observer)
	observer.queue_free()


func _tick_target() -> void:
	if not is_instance_valid(target) or state.is_paused:
		return
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	# The paused warrior can receive fresh role gear from the settlement.
	# Keep both comparison lanes bare-handed, including the visual mount.
	if movie_k1j or play_k1j or haft_movie or blade_tests or blade_movie or (haft_tests and target.get_equipped_offhand_id() == "NONE"):
		if target.get_equipped_weapon_id() != "UNARMED":
			target.equip_loadout("UNARMED", "NONE", {"equipped_offhand_id": "NONE"})
		target.Visuals._set_hand_mounts_visible(target, false)
	target._update_hit_flash(dt)
	if (movie_k1g or movie_k1i or only_k1i) and is_instance_valid(target._physical_body):
		target.Visuals.update_procedural_animation(target, dt)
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
	target.equip_loadout("UNARMED" if play_k1j or movie_k1j or haft_movie or haft_tests or blade_tests or blade_movie else "STONE_SPEAR", "NONE", {"equipped_offhand_id": target_offhand})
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
		combat.solid.reset_aim()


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


func _run_spear_sweep(dx_per_tick: float, two_hand: bool, chieftain_lv: int = 1, first_person: bool = false, armour: String = "NONE") -> Dictionary:
	_reset_lane("STONE_SPEAR", first_person, 1.38 if first_person else 1.48, "NONE", chieftain_lv)
	if armour != "NONE":
		leader.equip_loadout("STONE_SPEAR", armour)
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
		var pieces_before: int = state.harvest_pieces.pieces.size()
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
		_check(Gathering.hits_left(state, "pn:0") == hits_before - 3 and state.tutorial_harvest_count == credits_before
			and state.harvest_pieces.pieces.size() == pieces_before + 1,
			"Solid spear harvests camp tree pn:0 through GameState authority (hits %d -> %d)" % [hits_before, Gathering.hits_left(state, "pn:0")])
		_release_inputs()
		await _steps(3)
		# Loose timber earns credit only when collected with Interact.
		_key(KEY_E, true)
		_key(KEY_E, false)
		await _steps(3)
		_check(state.harvest_pieces.pieces.size() == pieces_before and state.tutorial_harvest_count == credits_before + 1,
			"E collects the spear-cut timber and credits the harvest once")
		return
	_check(false, "Missing camp tree pn:0")


func _verify_waking_hollow_real_walls() -> void:
	# Enter the REAL Waking Hollow opening cavern and swing at the REAL Splitstone room walls (no test box!).
	var cavern: Node = state.opening_cavern()
	var outside: Node = leader._physical_body
	cavern._enter(leader, pc)
	await _steps(8)
	_check(not is_instance_valid(outside) and is_instance_valid(leader._physical_body) and leader._physical_body.parts[0].global_position.distance_to(leader.global_position) < 1.6, "K1e cave teleport replaces exterior body")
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
	_walk_key(true)
	await _steps(55)
	_walk_key(false)
	var hips: Vector3 = leader._physical_body.parts[0].global_position
	_check(hips.x - Hollow.ORIGIN.x < 2.50 and absf(hips.x - leader.global_position.x) < 0.24,
		"K1e capsule clips body-led walking at east wall (hip x %.2f, capsule %.2f)" % [hips.x - Hollow.ORIGIN.x, leader.global_position.x - Hollow.ORIGIN.x])
	await _steps(20)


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


# ---------------------------------------------------------------------------
# K1c Physical NPCs, Detail Tiers, Solid NPC Blades & Upgraded Melee AI Checks
# ---------------------------------------------------------------------------

func _spawn_k1c_warrior(offset: Vector3, faction_id: int, weapon_id: String, offhand_id: String = "NONE",
		rank: int = 2, active_ai: bool = false) -> CharacterBody3D:
	var pos: Vector3 = state.ground_for_overhaul(site + offset)
	var u: CharacterBody3D = state.faction_controllers[faction_id].spawn_colonist(pos, Data.Lineage.CRAG_BORN, Data.Gender.MALE, Data.Role.WARRIOR)
	u.equip_loadout(weapon_id, "NONE", {"equipped_offhand_id": offhand_id})
	u.melee_rank = rank
	u.max_hp = 240.0
	u.hp = 240.0
	u.set_physics_process(active_ai)
	u.global_position = pos
	state.spatial_index.update_unit(u)
	return u


func _free_k1c_units(units: Array[CharacterBody3D]) -> void:
	for u in units:
		if is_instance_valid(u):
			state.physical_tiers.demote_unit(u)
			state.spatial_index.unregister_unit(u)
			var p := u.get_parent()
			if p != null:
				p.remove_child(u)
			u.queue_free()


func _verify_k1c_tier_a_stability_and_impact() -> void:
	# Ensure we are back on camp 0 ground (after Waking Hollow check).
	if state.opening_cavern().is_active():
		state.opening_cavern()._exit_to_camp(leader, pc)
		await _steps(8)
	state.physical_tiers.clear()
	state.physical_tiers.reset_telemetry()
	# Park K1b dummy away AFTER _reset_lane so our live K1c warrior owns the lane.
	_reset_lane("STONE_SPEAR", false, 1.46, "NONE", 3, 0.0)
	Harness.place_unit(state, target, site + Vector3(24.0, 0.0, 24.0))
	var npc := _spawn_k1c_warrior(Vector3(0.0, 0.0, -1.46), 1, "STONE_SPEAR", "NONE", 2, true)
	var saved_spd: float = npc.move_speed
	npc.move_speed = 0.0
	npc.rotation.y = PI
	# Keep NPC standing on the spot during promotion and the idle-stability window.
	npc._attack_cd = 6.0
	npc._scan_enemy = leader
	await _steps(18)

	var is_tier_a: bool = state.physical_tiers.tier_of(npc) == "A" and is_instance_valid(npc._physical_body)
	_check(is_tier_a, "K1c hostile melee NPC within 25 m promotes automatically to Tier A (tier=%s)" % state.physical_tiers.tier_of(npc))
	if not is_tier_a:
		_free_k1c_units([npc])
		return

	var pb: Node3D = npc._physical_body
	npc.velocity = Vector3.ZERO
	npc._tactical_move_vel = Vector3.ZERO
	await _steps(24)
	pb.reset_idle_anchor()
	pb.max_stretch = 0.0
	pb.blowups = 0
	var max_idle_chest_tilt := 0.0
	var max_idle_trunk_tilt := 0.0
	for _idle_f in 45:
		await _steps(1)
		if is_instance_valid(pb) and pb.ready_targets:
			var chest_part: Node3D = pb.parts[pb._i_chest] as Node3D
			var hips_part: Node3D = pb.parts[pb._i_hips] as Node3D
			var chest_up_y: float = clampf(chest_part.global_basis.y.y, -1.0, 1.0)
			var c_tilt := rad_to_deg(acos(chest_up_y))
			var tr_vec: Vector3 = (chest_part.global_position - hips_part.global_position).normalized()
			var t_tilt := rad_to_deg(acos(clampf(tr_vec.y, -1.0, 1.0)))
			max_idle_chest_tilt = maxf(max_idle_chest_tilt, c_tilt)
			max_idle_trunk_tilt = maxf(max_idle_trunk_tilt, t_tilt)
	var drift: float = pb.idle_drift_m()
	var targ_err: float = Vector2(pb.parts[0].global_position.x - pb.targets[0].origin.x, pb.parts[0].global_position.z - pb.targets[0].origin.z).length()
	_check(drift < 0.06 and targ_err < 0.05 and pb.blowups == 0 and pb.max_stretch < 0.08,
		"K1c standing Tier A physical body does not drift or jitter while idle (drift=%.3f m, err=%.3f m, stretch=%.3f m, blowups=%d)" % [drift, targ_err, pb.max_stretch, pb.blowups])
	_check(max_idle_chest_tilt < 22.0 and max_idle_trunk_tilt < 18.0,
		"K1c standing Tier A physical NPC stays upright without forward hunching (chest_tilt=%.1f deg, trunk_tilt=%.1f deg)" % [max_idle_chest_tilt, max_idle_trunk_tilt])

	# Also verify guarding Tier A NPC with Wood Shield keeps trunk upright while raising shield cleanly.
	var guard_npc := _spawn_k1c_warrior(Vector3(1.6, 0.0, -1.8), 1, "STONE_SPEAR", "WOOD_SHIELD", 3, true)
	guard_npc.move_speed = 0.0
	guard_npc.rotation.y = PI
	guard_npc._attack_cd = 6.0
	guard_npc._tactical_think_cd = 6.0
	guard_npc._npc_guard_remaining = 4.0
	guard_npc._duel_guard_zone = "LEFT"
	state.physical_tiers.promote_now(state, guard_npc)
	await _steps(12)
	var pb_guard: Node3D = guard_npc._physical_body
	var max_guard_chest_tilt := 0.0
	var max_guard_trunk_tilt := 0.0
	var max_shield_y_rel := -1.0
	for gf in 48:
		guard_npc.rotation.y = PI
		guard_npc.velocity = Vector3.ZERO
		guard_npc._npc_guard_remaining = 4.0
		guard_npc._duel_guard_zone = "LEFT" if gf < 16 else ("CENTER" if gf < 32 else "HIGH")
		await _steps(1)
		if is_instance_valid(pb_guard) and pb_guard.ready_targets:
			var g_chest: Node3D = pb_guard.parts[pb_guard._i_chest] as Node3D
			var g_hips: Node3D = pb_guard.parts[pb_guard._i_hips] as Node3D
			var g_chest_tilt := rad_to_deg(acos(clampf(g_chest.global_basis.y.y, -1.0, 1.0)))
			var g_tr: Vector3 = (g_chest.global_position - g_hips.global_position).normalized()
			var g_trunk_tilt := rad_to_deg(acos(clampf(g_tr.y, -1.0, 1.0)))
			max_guard_chest_tilt = maxf(max_guard_chest_tilt, g_chest_tilt)
			max_guard_trunk_tilt = maxf(max_guard_trunk_tilt, g_trunk_tilt)
			var hl_xf: Transform3D = pb_guard.hand_l_world_transform()
			max_shield_y_rel = maxf(max_shield_y_rel, hl_xf.origin.y - guard_npc.global_position.y)
	_check(is_instance_valid(pb_guard) and max_guard_chest_tilt < 22.0 and max_guard_trunk_tilt < 18.0 and max_shield_y_rel > 0.95,
		"K1c guarding Tier A NPC raises shield cleanly without chest hunching (chest_tilt=%.1f deg, trunk_tilt=%.1f deg, shield_y=%.2f m)" % [max_guard_chest_tilt, max_guard_trunk_tilt, max_shield_y_rel])
	_free_k1c_units([guard_npc])
	await _steps(4)

	# Strike the live Tier A physical warrior with a heavy 2H Stone Spear sweep!
	# Wind up to the right from clear range, step into strike distance, then drive a full 2H Band 3 sweep across the chest.
	Harness.place_unit(state, npc, site + Vector3(0.0, 0.0, -1.95))
	npc.rotation.y = PI
	npc.velocity = Vector3.ZERO
	npc._tactical_move_vel = Vector3.ZERO
	npc._knockback_vel = Vector3.ZERO
	npc._stagger_remaining = 0.0
	npc._attack_cd = 6.0
	npc._tactical_think_cd = 6.0
	npc._npc_guard_remaining = 0.0
	npc._tier_a_idle_sec = 0.0
	if is_instance_valid(pb):
		pb.reset_to_targets()
	await _steps(6)
	var hp_before: float = npc.hp
	var steps_before: int = pb.catchup_steps
	var hits_before: int = pb.hits_received
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	_mouse_btn(MOUSE_BUTTON_LEFT, true)
	await _steps(2)
	for i in 12:
		_mouse_move(14.0, 0.0)
		await _steps(1)
	Harness.place_unit(state, npc, site + Vector3(0.0, 0.0, -1.48))
	npc.rotation.y = PI
	npc.velocity = Vector3.ZERO
	npc._tactical_move_vel = Vector3.ZERO
	if is_instance_valid(pb):
		pb.reset_to_targets()
	if combat.solid != null:
		combat.solid.reset_metrics()
	await _steps(6)
	var sweep_hit_i := -1
	for i in 24:
		_mouse_move(-46.0, 0.0)
		await _steps(1)
		if pb.hits_received > hits_before:
			sweep_hit_i = i
			break
	await _steps(52)
	_release_inputs()
	npc.move_speed = saved_spd

	print("K1C_TIER_A_IMPACT hit_i=%d hits=%d bone=%s spd=%.2f band=%d imp=%.2f peak_v=%.2f steps=%d depth=%.3f hp=%.1f->%.1f blowups=%d" % [
		sweep_hit_i, pb.hits_received, pb.last_hit_bone, combat.solid.last_head_speed, combat.solid.last_band,
		pb.last_hit_impulse, pb.peak_hit_vel, pb.catchup_steps - steps_before, combat.solid.max_penetration_m, hp_before, npc.hp, pb.blowups])
	_check(pb.hits_received > hits_before and pb.last_hit_impulse > 10.0 and npc.hp < hp_before,
		"K1c solid weapon hit drives Tier A physical impulse & joint slack (bone=%s, imp=%.2f, peak_v=%.2f)" % [pb.last_hit_bone, pb.last_hit_impulse, pb.peak_hit_vel])
	_check(combat.solid.max_penetration_m < 0.03,
		"K1c weapon penetration on live Tier A body stays under 3 cm (max=%.3f m)" % combat.solid.max_penetration_m)
	_check((npc.knocked_down or pb.catchup_steps > steps_before) and pb.peak_hit_vel > 1.8,
		"K1c heavy hit triggers knockdown or catch-up step (steps=%d, peak_v=%.2f)" % [pb.catchup_steps - steps_before, pb.peak_hit_vel])
	_check(pb.blowups == 0, "K1c Tier A physical body stays intact under heavy strike (blowups=%d)" % pb.blowups)

	_free_k1c_units([npc])
	await _steps(4)


func _verify_k1c_tier_b_and_tier_c() -> void:
	state.physical_tiers.clear()
	# Spawn 1 peaceful villager at 8 m (Tier B, within 25 m, not in melee) and 1 far villager at 34 m (Tier C).
	var tier_b := _spawn_k1c_warrior(Vector3(4.0, 0.0, -6.0), 1, "WOODEN_CLUB", "NONE", 1, false)
	var tier_c := _spawn_k1c_warrior(Vector3(0.0, 0.0, -34.0), 1, "WOODEN_CLUB", "NONE", 1, false)
	await _steps(14)

	_check(state.physical_tiers.tier_of(tier_b) == "B" and tier_b._physical_body == null,
		"K1c non-Tier-A human within 25 m is classified Tier B (tier=%s)" % state.physical_tiers.tier_of(tier_b))
	_check(state.physical_tiers.tier_of(tier_c) == "C" and tier_c._physical_body == null,
		"K1c human beyond 25 m stays Tier C (tier=%s)" % state.physical_tiers.tier_of(tier_c))

	# Trigger a melee hit on Tier B and verify procedural bone spring activates and settles in 0.3-0.6 s.
	var wdef: Dictionary = Data.WEAPON_DEFS["STONE_SPEAR"].duplicate()
	wdef["strength_band"] = 2
	wdef["physical_momentum"] = 14.0
	wdef["physical_knockback_speed"] = 3.5
	tier_b.take_damage(18.0, leader, 0, wdef, Vector3.FORWARD, Data.HitZone.TORSO, {"bone_name": "Chest", "point": tier_b.global_position + Vector3.UP * 1.2})
	var started: bool = tier_b._procedural_hit != null and tier_b._procedural_hit.active
	var peak_ang := 0.0
	var settle_frames := 0
	for f in 45:
		if tier_b._skinned_trial != null and tier_b._skinned_trial._skeleton != null:
			tier_b._skinned_trial.update_action("IDLE", 0.0, 1.0 / 60.0, false)
			if tier_b._procedural_hit != null and tier_b._procedural_hit.active:
				tier_b._procedural_hit.apply_to_skeleton(tier_b._skinned_trial._skeleton, 1.0 / 60.0)
				peak_ang = maxf(peak_ang, tier_b._procedural_hit.peak_angle)
				settle_frames = f + 1
		await _steps(1)
	var settled: bool = tier_b._procedural_hit != null and not tier_b._procedural_hit.active
	var settle_sec := float(settle_frames) / 60.0
	_check(started and peak_ang >= 0.08 and settled and settle_sec >= 0.25 and settle_sec <= 0.62,
		"K1c Tier B procedural bone spring deflects and settles cleanly in 0.3-0.6 s (peak=%.3f rad, settle=%.2f s)" % [peak_ang, settle_sec])
	_check(tier_c._procedural_hit == null,
		"K1c Tier C far unit allocates zero procedural hit reaction state")

	_free_k1c_units([tier_b, tier_c])
	await _steps(4)


func _verify_k1c_npc_solid_blade_stops_and_recoil() -> void:
	state.physical_tiers.clear()
	_reset_lane("STONE_SPEAR", false, 6.0, "NONE", 1, 0.0)

	# 1. Intervening body stop: Attacker swings at FarEnemy directly behind Blocker -> blade MUST stop on Blocker!
	var attacker := _spawn_k1c_warrior(Vector3(0.0, 0.0, -3.0), 1, "STONE_SPEAR", "NONE", 3, true)
	var blocker := _spawn_k1c_warrior(Vector3(0.0, 0.0, -4.05), 1, "WOODEN_CLUB", "NONE", 1, false)
	var behind := _spawn_k1c_warrior(Vector3(0.0, 0.0, -4.95), 0, "STONE_SPEAR", "NONE", 1, false)
	attacker.rotation.y = 0.0
	blocker.rotation.y = PI
	behind.rotation.y = PI
	attacker._attack_cd = 6.0
	state.physical_tiers.promote_now(state, attacker)
	await _steps(8)
	# Keep controlled lane geometry exact so attacker swings directly through blocker toward behind.
	attacker.set_physics_process(false)
	Harness.place_unit(state, attacker, site + Vector3(0.0, 0.0, -3.0))
	attacker.rotation.y = 0.0
	await _steps(2)

	var behind_hp0: float = behind.hp
	var blocker_hp0: float = blocker.hp
	var swing_stop: RefCounted = _npc_melee_swing_cls.new()
	var w_spear: Dictionary = Data.WEAPON_DEFS["STONE_SPEAR"]
	var prof_thrust := NpcDuelAI.pick_attack_profile(attacker, behind, w_spear, "THRUST")
	var ok_prep: bool = swing_stop.prepare(attacker, behind, "SPEAR_THRUST", w_spear, 22.0, false, prof_thrust)
	attacker._npc_melee_swing = swing_stop
	attacker.play_attack_animation("SPEAR_THRUST", swing_stop.duration)
	for i in 48:
		if attacker._npc_melee_swing == null:
			break
		var dt := 1.0 / 60.0
		if attacker._skinned_trial != null:
			attacker._skinned_trial.update_action("SPEAR_THRUST", 0.0, dt, false)
		_unit_combat_ai.advance_melee(attacker, dt)
		await _steps(1)
	_check(ok_prep and behind.hp == behind_hp0 and blocker.hp == blocker_hp0 and swing_stop.stopped_unit == blocker,
		"K1c NPC blade stops on intervening fighter without piercing through to target behind (stopped_kind=%s, behind_hp=%.1f/%.1f)" % [
			swing_stop.stopped_kind, behind.hp, behind_hp0])
	_free_k1c_units([attacker, blocker, behind])
	await _steps(4)

	# 2. Shield stop + Tier A physical arm recoil (keep both units physics-processing so Tier A stays live!).
	var club_atk := _spawn_k1c_warrior(Vector3(0.0, 0.0, -3.0), 1, "WAR_CLUB", "NONE", 3, true)
	var sh_def := _spawn_k1c_warrior(Vector3(0.0, 0.0, -4.35), 0, "STONE_SPEAR", "WOOD_SHIELD", 3, true)
	club_atk.move_speed = 0.0
	sh_def.move_speed = 0.0
	club_atk.rotation.y = 0.0
	sh_def.rotation.y = PI
	club_atk._attack_cd = 6.0
	club_atk._tactical_think_cd = 4.0
	sh_def._attack_cd = 6.0
	sh_def._tactical_think_cd = 4.0
	sh_def._npc_guard_remaining = 4.0
	sh_def._duel_guard_zone = "LEFT"
	state.physical_tiers.promote_now(state, club_atk)
	state.physical_tiers.promote_now(state, sh_def)
	for i in 10:
		club_atk.rotation.y = 0.0
		sh_def.rotation.y = PI
		sh_def._npc_guard_remaining = 4.0
		sh_def._duel_guard_zone = "LEFT"
		await _steps(1)
	Harness.place_unit(state, club_atk, site + Vector3(0.0, 0.0, -3.0))
	Harness.place_unit(state, sh_def, site + Vector3(0.0, 0.0, -4.35))
	club_atk.rotation.y = 0.0
	sh_def.rotation.y = PI
	club_atk.velocity = Vector3.ZERO
	sh_def.velocity = Vector3.ZERO
	club_atk._tactical_move_vel = Vector3.ZERO
	sh_def._tactical_move_vel = Vector3.ZERO
	sh_def._npc_guard_remaining = 4.0
	sh_def._duel_guard_zone = "LEFT"
	if is_instance_valid(sh_def._physical_body):
		sh_def._physical_body.body_yaw = PI
	await _steps(4)
	var pb_atk: Node3D = club_atk._physical_body
	var pb_def: Node3D = sh_def._physical_body
	var sh_hp0: float = sh_def.hp
	var recoil0: int = pb_atk.arm_recoil_count if is_instance_valid(pb_atk) else 0
	var sh_blk0: int = pb_def.shield_blocks if is_instance_valid(pb_def) else 0
	var sw_sh: RefCounted = _npc_melee_swing_cls.new()
	var w_club: Dictionary = Data.WEAPON_DEFS["WAR_CLUB"]
	var prof_side := NpcDuelAI.pick_attack_profile(club_atk, sh_def, w_club, "SIDE_R")
	sw_sh.prepare(club_atk, sh_def, str(prof_side["action"]), w_club, 24.0, false, prof_side)
	club_atk._npc_melee_swing = sw_sh
	club_atk.play_attack_animation(str(prof_side["action"]), sw_sh.duration)
	for i in 52:
		if club_atk._npc_melee_swing == null:
			break
		club_atk.velocity = Vector3.ZERO
		sh_def.velocity = Vector3.ZERO
		club_atk.rotation.y = 0.0
		sh_def.rotation.y = PI
		await _steps(1)
	var got_recoil: bool = is_instance_valid(pb_atk) and pb_atk.arm_recoil_count > recoil0
	var got_shield_stop: bool = sw_sh.stopped_kind == "SHIELD" or (is_instance_valid(pb_def) and pb_def.shield_blocks > sh_blk0)
	_check(got_shield_stop and got_recoil and sh_def.hp >= sh_hp0 - 0.01,
		"K1c NPC club stops on raised Wood Shield and recoils Tier A attacker arm (kind=%s, recoils=%d, def_hp=%.1f/%.1f)" % [
			sw_sh.stopped_kind, pb_atk.arm_recoil_count if is_instance_valid(pb_atk) else 0, sh_def.hp, sh_hp0])
	_free_k1c_units([club_atk, sh_def])
	await _steps(4)

	# 3. Chieftain physical solid spear clash/parry stops incoming NPC blade with arm recoil.
	_reset_lane("STONE_SPEAR", false, 1.38, "NONE", 1, 0.0)
	Harness.place_unit(state, target, site + Vector3(24.0, 0.0, 24.0))
	var duelist := _spawn_k1c_warrior(Vector3(0.0, 0.0, -1.42), 1, "STONE_SPEAR", "NONE", 3, true)
	duelist.move_speed = 0.0
	duelist.rotation.y = PI
	duelist._attack_cd = 6.0
	duelist._tactical_think_cd = 6.0
	# The fixture needs a committed thrust, with no evasive roll or random
	# stun while the Chieftain brings the shaft across the lane.
	duelist._npc_roll_cd = 6.0
	duelist._npc_jump_cd = 6.0
	duelist._stun_immunity_remaining = 6.0
	state.physical_tiers.promote_now(state, duelist)
	await _steps(14)
	Harness.place_unit(state, duelist, site + Vector3(0.0, 0.0, -1.42))
	duelist.rotation.y = PI
	duelist.velocity = Vector3.ZERO
	# Angle the shaft down across the incoming chest thrust.
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	_mouse_btn(MOUSE_BUTTON_LEFT, true)
	for i in 8:
		_mouse_move(-20.0, 14.0)
		await _steps(1)
	await _steps(4)
	var chief_hp0: float = leader.hp
	var pb_d: Node3D = duelist._physical_body
	var d_rec0: int = pb_d.arm_recoil_count if is_instance_valid(pb_d) else 0
	var sw_p: RefCounted = _npc_melee_swing_cls.new()
	var prof_p := NpcDuelAI.pick_attack_profile(duelist, leader, w_spear, "THRUST")
	# Aim at the lane guarded by the diagonal shaft instead of rolling for a head strike.
	prof_p["gap"] = "Chest"
	sw_p.prepare(duelist, leader, "SPEAR_THRUST", w_spear, 18.0, false, prof_p)
	duelist._npc_melee_swing = sw_p
	duelist.play_attack_animation("SPEAR_THRUST", sw_p.duration)
	for i in 52:
		if duelist._npc_melee_swing == null:
			break
		duelist.rotation.y = PI
		duelist.velocity = Vector3.ZERO
		await _steps(1)
		if sw_p._previous.size() == 2 and combat.solid != null:
			var crossed: Dictionary = _npc_melee_swing_cls._closest_segments(sw_p._previous[0], sw_p._previous[1],
				combat.solid.world_grip[1], combat.solid.world_tip[1])
			print("PARRY distance=", crossed.dist, " incoming=", sw_p._previous[0]-site, " to ", sw_p._previous[1]-site,
				" guard=", combat.solid.world_grip[1]-site, " to ", combat.solid.world_tip[1]-site)
			if sw_p._connected:
				break
	_release_inputs()
	_check(sw_p.stopped_kind == "PARRY" and leader.hp == chief_hp0 and is_instance_valid(pb_d) and pb_d.arm_recoil_count > d_rec0,
		"K1c Chieftain solid weapon physically parries incoming NPC spear with attacker arm recoil (kind=%s, chief_hp=%.1f/%.1f, recoils=%d)" % [
			sw_p.stopped_kind, leader.hp, chief_hp0, pb_d.arm_recoil_count if is_instance_valid(pb_d) else 0])
	_free_k1c_units([duelist])
	await _steps(4)


func _verify_k1c_enemy_duel_ai() -> void:
	state.physical_tiers.clear()
	_reset_lane("STONE_SPEAR", false, 1.48, "NONE", 1, 0.0)
	Harness.place_unit(state, target, site + Vector3(24.0, 0.0, 24.0))
	var spearman := _spawn_k1c_warrior(Vector3(0.0, 0.0, -1.48), 1, "STONE_SPEAR", "WOOD_SHIELD", 4, false)
	var clubman := _spawn_k1c_warrior(Vector3(2.2, 0.0, -1.48), 1, "WAR_CLUB", "NONE", 4, false)
	var knifer := _spawn_k1c_warrior(Vector3(-2.2, 0.0, -1.48), 1, "FLINT_DIRK", "NONE", 3, false)
	spearman.rotation.y = PI
	clubman.rotation.y = PI
	await _steps(4)

	# 1. Weapon-appropriate multi-angle variety.
	var spear_angles := {}
	var spear_thrusts := 0
	var club_angles := {}
	var knife_angles := {}
	for i in 24:
		var ps := NpcDuelAI.pick_attack_profile(spearman, leader, Data.WEAPON_DEFS["STONE_SPEAR"])
		var sa := str(ps["angle"])
		spear_angles[sa] = int(spear_angles.get(sa, 0)) + 1
		if sa == "THRUST" or sa == "LOW_THRUST":
			spear_thrusts += 1
		var pc_p := NpcDuelAI.pick_attack_profile(clubman, leader, Data.WEAPON_DEFS["WAR_CLUB"])
		var ca := str(pc_p["angle"])
		club_angles[ca] = int(club_angles.get(ca, 0)) + 1
		var pk := NpcDuelAI.pick_attack_profile(knifer, leader, Data.WEAPON_DEFS["FLINT_DIRK"])
		knife_angles[str(pk["angle"])] = int(knife_angles.get(str(pk["angle"]), 0)) + 1

	_check(spear_thrusts >= 14 and not spear_angles.has("OVERHEAD") and spear_angles.size() >= 2,
		"K1c Spearman favors weapon-appropriate thrusts & low thrusts over club smashes (%s)" % [spear_angles])
	_check(club_angles.has("OVERHEAD") and (club_angles.has("SIDE_R") or club_angles.has("SIDE_L")) and club_angles.size() >= 2,
		"K1c Club Brute mixes overhead smashes and multi-angle side strikes (%s)" % [club_angles])
	_check(knife_angles.size() >= 2,
		"K1c Knife Raider mixes multi-angle diagonal and low cuts (%s)" % [knife_angles])

	# 2. Active directional guard tracks the Chieftain's held physical weapon angle (at dueling guard spacing).
	Harness.place_unit(state, spearman, site + Vector3(0.0, 0.0, -2.35))
	spearman.rotation.y = PI
	await _steps(2)
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	for i in 14:
		_mouse_move(16.0, 0.0)
		await _steps(1)
	var g_left := NpcDuelAI.compute_directional_guard(spearman, leader)
	for i in 28:
		_mouse_move(-16.0, 0.0)
		await _steps(1)
	var g_right := NpcDuelAI.compute_directional_guard(spearman, leader)
	_key(KEY_T, true)
	await _steps(4)
	var g_center := NpcDuelAI.compute_directional_guard(spearman, leader)
	_release_inputs()
	_check(g_left != g_right and g_center == "CENTER",
		"K1c NPC directional guard tracks Chieftain physical weapon side & thrust (sides=%s/%s, thrust=%s)" % [g_left, g_right, g_center])

	# 3. Directional guard blocks matched-side strikes and yields when flanked around to the open side.
	_check(NpcDuelAI.guard_covers_zone("LEFT", "LEFT") and not NpcDuelAI.guard_covers_zone("LEFT", "RIGHT")
			and not NpcDuelAI.guard_covers_zone("HIGH", "LOW"),
		"K1c directional guard blocks matched quadrant while leaving opposite/low angles open to flank")

	# 4. Feint trigger on rank 3+ warrior facing a guarding/aiming opponent.
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	await _steps(4)
	clubman._duel_feint_cd = 0.0
	clubman._npc_stamina = 80.0
	var feint := NpcDuelAI.try_start_feint(clubman, leader, Data.WEAPON_DEFS["WAR_CLUB"], 0.05)
	_release_inputs()
	_check(not feint.is_empty() and str(feint.get("bait_angle")) != str(feint.get("follow_angle")),
		"K1c rank 3+ warrior triggers readable feint into opposite follow-up angle (%s -> %s)" % [feint.get("bait_angle", ""), feint.get("follow_angle", "")])

	_free_k1c_units([spearman, clubman, knifer])
	await _steps(4)


func _k1d_hit(unit: CharacterBody3D, direction: Vector3, fatal := false) -> void:
	var chest: RigidBody3D = unit._physical_body.parts[2]
	unit.take_damage(1200.0 if fatal else 8.0, leader, 0,
		{"physical_momentum": 24.0, "strength_band": 3, "physical_knockback_speed": 3.0},
		direction, Data.HitZone.TORSO, {"point": chest.global_position, "bone_name": "Chest"})


# Sample after the physical skeleton modifier. A physics-frame read sees the
# animation target instead of the simulated pose displayed during the blend.
func _trace_k1d_blend(sk: Skeleton3D, start: int, previous: Dictionary) -> void:
	var frame := Engine.get_frames_drawn() - start
	if frame < 48 or frame > 82 or previous.get("frame", -1) == frame:
		return
	previous["frame"] = frame
	for bone in ["Hips", "Chest", "Head", "Foot.L", "Foot.R"]:
		var point: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone)).origin
		var step := point.distance_to(previous.get(bone, point))
		print("K1D_BLEND ", frame, " ", bone, " ", step, " ", point - site)
		previous[bone] = point


# Fixed steps allow direct comparison of the same contact and recovery frames.
func _verify_side_recovery(scene: Node) -> void:
	state.physical_tiers.clear()
	_reset_lane("STONE_SPEAR", false, 1.48)
	Harness.place_unit(state, target, site + Vector3(28, 0, 28))
	var camera := Camera3D.new()
	scene.add_child(camera)
	camera.current = true
	camera.fov = 38
	for side in [-1, 1]:
		var npc := _spawn_k1c_warrior(Vector3(0, 0, -2), 1, "WAR_CLUB", "NONE", 2, true)
		npc.move_speed = 0.0
		npc.rotation.y = PI
		npc._attack_cd = 10.0
		npc._tactical_think_cd = 10.0
		npc._scan_enemy = leader
		if not state.physical_tiers.promote_now(state, npc):
			_check(false, "Promote sideways target")
			return
		await _steps(30)
		var body: Node = npc._physical_body
		_k1d_hit(npc, Vector3.RIGHT * side)
		var peak := 0.0
		var peak_frame := 0
		var peak_angle := 0.0
		var cushioned := false
		var released := false
		var frames := 0
		while npc.knocked_down and frames < 180:
			await _steps(1)
			frames += 1
			if frames == 50:
				camera.global_position = body.parts[0].global_position + Vector3(0.6, 2.15, -3.1)
				camera.look_at(body.parts[0].global_position + Vector3.UP * 0.25)
			if frames in [54, 58, 66, 90]:
				await RenderingServer.frame_post_draw
				for arg in OS.get_cmdline_user_args():
					if arg.begins_with("--out-dir="):
						var file := "side%d-%03d.png" % [side, frames]
						var path := arg.trim_prefix("--out-dir=").path_join(file)
						_check(root.get_texture().get_image().save_png(path) == OK, "Capture " + file)
			if body.recovery == null or body.recovery.resting.is_empty() or frames > 74:
				continue
			if frames == 58:
				cushioned = body.parts[body._i_ul_l].linear_damp > 1.4 and body.parts[body._i_ul_r].linear_damp > 1.4
			if frames == 74:
				released = is_equal_approx(body.parts[body._i_ll_l].linear_damp, 1.4) and is_equal_approx(body.parts[body._i_ll_r].linear_damp, 1.4)
			for i in [body._i_ul_l, body._i_ul_r, body._i_ll_l, body._i_ll_r]:
				var rest: Transform3D = body.recovery.resting[i]
				var goal: Transform3D = body.targets[i]
				var angle := rest.basis.get_rotation_quaternion().angle_to(goal.basis.get_rotation_quaternion())
				peak_angle = maxf(peak_angle, rad_to_deg(angle))
				var parent: int = body.parent_of[i]
				var a: Vector3 = body._xf[parent] * body.anchor_parent[i]
				var gap := a.distance_to(body._xf[i] * body.anchor_child[i])
				if gap > peak:
					peak = gap
					peak_frame = frames
		print("SIDE side=%d gap_mm=%.3f frame=%d angle=%.2f total=%d clip=%s" %
			[side, peak * 1000, peak_frame, peak_angle, frames, body.last_get_up])
		_check(peak_angle > 60 and cushioned and released, "Folded leg damping limited to blend on side %d" % side)
		_check(frames > 74 and not npc.knocked_down and body.parts[3].position.y > site.y + 1.35, "Recovered from side %d" % side)
		_check(body.blowups == 0 and peak > 0 and peak < 0.05, "Side %d leg gap below 5 cm" % side)
		_free_k1c_units([npc])
		await _steps(3)


func _verify_k1d(scene: Node) -> void:
	state.physical_tiers.clear()
	_reset_lane("STONE_SPEAR", false, 1.48)
	Harness.place_unit(state, target, site + Vector3(28, 0, 28))
	if movie_k1d:
		var camera := Camera3D.new()
		scene.add_child(camera)
		camera.global_position = site + Vector3(4.4, 1.7, -0.6)
		camera.look_at(site + Vector3(0, 0.85, -1.95))
		camera.fov = 40.0
		camera.current = true
	for label in ["face-up", "face-down", "second-hit", "death", "save"]:
		if label == "save" and movie_k1d:
			break
		var npc := _spawn_k1c_warrior(Vector3(0, 0, -2.0), 1, "WAR_CLUB", "NONE", 2, true)
		npc.move_speed = 0.0
		npc.rotation.y = PI
		npc._attack_cd = 10.0
		npc._tactical_think_cd = 10.0
		npc._scan_enemy = leader
		if not state.physical_tiers.promote_now(state, npc):
			_check(false, "K1d promote " + label)
			return
		await _steps(30)
		var body: Node = npc._physical_body
		var id: int = npc.unit_id
		var clip := "k1d-" + str(label)
		if movie_k1d:
			legend.text = "K1d   /   " + str(label).capitalize() + ("   /   A10" if label != "death" else "")
			await _clip_begin(clip)
			await _steps(18)
		if label == "face-up":
			_check(not body.should_fall(19.7, 3, "Chest", 1.0, 100.0, false)
				and body.should_fall(19.8, 1, "UpperArm.L", 1.0, 100.0, false)
				and body.should_fall(14.0, 3, "Head", 0.5, 0.0, true)
				and not body.should_fall(14.0, 2, "Head", 0.5, 0.0, true), "K1d threshold respects reserve, band and 19.8 ceiling")
		var start: Transform3D = body.parts[2].transform
		var trace := Callable()
		if movie_k1d and label == "face-up":
			trace = _trace_k1d_blend.bind(body.skeleton, Engine.get_frames_drawn(), {})
			body.skeleton.skeleton_updated.connect(trace)
		_k1d_hit(npc, Vector3.BACK if label == "face-down" else Vector3.FORWARD, label == "death")
		if label == "death":
			_check(npc.is_dead and npc._physical_body == body and body.parts[2].transform == start and not npc._ragdoll_requested, "K1d lethal impact retains live pose")
			await _steps(100)
			_check(body.parts[2].position.y < site.y + 0.45 and body.blowups == 0 and npc._ragdoll == null, "K1d corpse settles on original joints")
			await _steps(42)
			_check(not is_instance_valid(body) and npc._physical_body == null, "K1d settled corpse releases slot and body")
		elif label == "save":
			await _steps(38)
			var path := "user://k1d-test.json"
			var loaded: bool = npc.knocked_down and state.save_game(path) and state.load_game(path)
			var standing := false
			for restored in state.get_faction_units(1):
				if restored.unit_id == id:
					standing = not restored.knocked_down and not restored.is_dead and not restored.is_wounded
			_check(loaded and standing, "K1d warm save/load restores same fighter standing")
			return
		else:
			npc._attack_cd = 0.0
			_unit_combat_ai.execute_attack_on(npc, leader)
			await _steps(50)
			_check(npc.knocked_down and body.parts[2].position.y < site.y + 0.5 and npc._npc_melee_swing == null and npc._npc_guard_remaining <= 0.0, "K1d grounded and unable to attack or guard " + label)
			if label == "face-up" and not movie_k1d:
				var enemy := _spawn_k1c_warrior(Vector3(1, 0, -2), 0, "WAR_CLUB")
				_unit_combat_ai.execute_attack_on(enemy, npc)
				_check(enemy._npc_melee_swing == null, "K1d enemy holds its attack on a fallen target")
				_free_k1c_units([enemy])
			var frames := 50
			if label in ["face-up", "face-down"]:
				# last_get_up also names the requested clip when the fallback is used.
				# Check the actual target during the quarter-second blend.
				var requested := "GetUpFaceUp" if label == "face-up" else "GetUpFaceDown"
				await _steps(10)
				frames += 10
				var rise: RefCounted = body.recovery
				_check(rise != null and not rise.provisional and rise.clip == "village/" + requested,
					"K1d drives the authored " + requested)
			if label == "second-hit":
				await _steps(60)
				var rising: bool = body.muscle > 0.9 and npc.knocked_down
				_k1d_hit(npc, Vector3.FORWARD)
				await _steps(48)
				_check(rising and body.knockdowns == 2 and body.parts[2].position.y < site.y + 0.5, "K1d hit mid-rise returns to ground")
				frames = 48
			while npc.knocked_down and frames < 180:
				await _steps(1)
				frames += 1
			if trace.is_valid():
				body.skeleton.skeleton_updated.disconnect(trace)
			var expected := "GetUpFaceDown" if label == "face-down" else "GetUpFaceUp"
			_check((label == "second-hit" or body.last_get_up == expected) and not npc.knocked_down and body.parts[3].position.y > site.y + 1.35,
				"K1d %s stands in %d frames via %s" % [label, frames, body.last_get_up])
			_check(body.blowups == 0 and body.max_stretch < 0.05, "K1d %s intact max gap %.4f m" % [label, body.max_stretch])
			if label == "face-down" and not movie_k1d:
				var before: int = body.catchup_steps
				npc._attack_cd = 3.0
				# Allow the rise to settle before testing a fresh standing shove.
				await _steps(45)
				npc.take_damage(8.0, leader, 0,
					{"physical_momentum": 17.0, "strength_band": 3, "physical_knockback_speed": 5.6, "physical_stagger": 0.35},
					Vector3.FORWARD, Data.HitZone.TORSO, {"point": body.parts[2].position, "bone_name": "Chest"})
				await _steps(50)
				_check(not npc.knocked_down and body.catchup_steps > before, "K1d subthreshold strike preserves K1c catch-up step (steps=%d, falls=%d)" % [body.catchup_steps - before, body.knockdowns])
			if label == "face-up" and not movie_k1d:
				npc._attack_cd = 0.0
				_unit_combat_ai.execute_attack_on(npc, leader)
				_check(npc._npc_melee_swing != null, "K1d recovered fighter can commit a new swing")
			await _steps(15)
		if movie_k1d:
			await _clip_end(clip)
		_free_k1c_units([npc])
		await _steps(3)


func _verify_k1c_custom_battle_cap() -> void:
	var session: Node = load("res://scripts/systems/custom_battle_session.gd").new()
	root.add_child(session)
	await process_frame
	state.physical_tiers.reset_telemetry()
	var launched: bool = await session.launch({"cap": 1500, "seed": 17394, "spectate": true})
	_check(launched, "K1c 1,500-point Custom Battle launches cleanly")
	if not launched:
		root.remove_child(session)
		session.queue_free()
		return
	var fighter_count: int = state.get_faction_units(0).size() + state.get_faction_units(1).size()
	var max_seen := 0
	var total_blowups := 0
	var seen_blowups := {}
	var falls := 0
	if movie_k1d:
		await _steps(80)
		var camera := Camera3D.new()
		session.add_child(camera)
		var focus := Vector3.ZERO
		for fighter in state.physical_tiers.active_units:
			focus += fighter.global_position
		focus /= maxf(1, state.physical_tiers.active_units.size())
		camera.global_position = focus + Vector3(7, 6, 3)
		camera.look_at(focus + Vector3.UP * 0.7)
		camera.current = true
		await _clip_begin("k1d-custom")
	for i in 240:
		await _steps(1)
		var cur_a: int = state.physical_tiers.active_tier_a_count()
		max_seen = maxi(max_seen, cur_a)
		for u in state.physical_tiers.active_units:
			if is_instance_valid(u) and is_instance_valid(u._physical_body):
				var body: Node = u._physical_body
				if body.blowups > 0:
					var previous: int = seen_blowups.get(body.get_instance_id(), 0)
					if body.blowups > previous:
						print("K1D_INSTABILITY frame=%d id=%d knocked=%s dead=%s gap=%.4f" % [i, u.unit_id, u.knocked_down, u.is_dead, body.max_stretch])
						total_blowups += body.blowups - previous
						seen_blowups[body.get_instance_id()] = body.blowups
				if not k1c_only and i == 40 and not u.is_dead:
					body.apply_physical_hit("Chest", Data.HitZone.TORSO, body.parts[2].position, u.global_basis.z, 24.0, 3.0, 3)
					if u.knocked_down:
						falls += 1
	if movie_k1d:
		await _clip_end("k1d-custom")
	if not k1c_only:
		_check(falls > 0, "K1d 1500-point battle knockdowns=%d" % falls)
	var peak: int = maxi(max_seen, state.physical_tiers.peak_tier_a_count)
	var builds: int = state.physical_tiers.total_builds
	print("K1C_CUSTOM_1500 fighters=%d peak_tier_a=%d builds=%d blowups=%d" % [fighter_count, peak, builds, total_blowups])
	_check(fighter_count >= 40 and peak <= 6 and builds >= 1,
		"K1c Tier A cap strictly <= 6 in 1,500-point Custom Battle (fighters=%d, peak=%d/6, builds=%d)" % [fighter_count, peak, builds])
	_check(total_blowups == 0,
		"K1c zero physical body blowups during 1,500-point Custom Battle clash (blowups=%d)" % total_blowups)

	session.return_to_title()
	await _steps(4)
	_check(state.physical_tiers.active_tier_a_count() == 0,
		"K1c Custom Battle teardown cleanly frees all Tier A physical bodies")
	root.remove_child(session)
	session.queue_free()
	await process_frame


# ---------------------------------------------------------------------------
# K1c Owner Review Clips (--movie-k1c)
# ---------------------------------------------------------------------------

func _record_k1c_clips(scene: Node) -> void:
	prefs.set_value("combat_aim_reticle", false)
	Harness.place_unit(state, target, site + Vector3(28.0, 0.0, 28.0))

	# Clip 1: Tier A Physical Impact Response (localized joint stagger, stance push & catch-up step).
	if clip_only.is_empty() or clip_only == "k1c-tier-a-impact":
		state.physical_tiers.clear()
		_reset_lane("STONE_SPEAR", false, 1.48, "NONE", 4, 0.0)
		Harness.place_unit(state, target, site + Vector3(28.0, 0.0, 28.0))
		pc.cam_distance = 3.8
		pc.target_cam_distance = 3.8
		pc.cam_pitch = 16.0
		var foe := _spawn_k1c_warrior(Vector3(0.0, 0.0, -1.48), 1, "STONE_SPEAR", "NONE", 2, true)
		foe.move_speed = 0.0
		foe.rotation.y = PI
		foe._attack_cd = 12.0
		foe._tactical_think_cd = 12.0
		foe._scan_enemy = leader
		state.physical_tiers.promote_now(state, foe)
		await _steps(16)
		Harness.place_unit(state, foe, site + Vector3(0.0, 0.0, -1.48))
		foe.rotation.y = PI
		foe.velocity = Vector3.ZERO
		await _clip_begin("k1c-tier-a-impact")
		legend.text = "K1c · Tier A Physical NPC · Brisk 1H and Heavy 2H Impact"
		await _steps(14)
		# Beat 1: brisk 1H sweep -> crisp localized stagger & stance shift.
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		for i in 12:
			_mouse_move(16.0, 0.0)
			await _steps(1)
		await _steps(4)
		for i in 18:
			_mouse_move(-30.0, 0.0)
			await _steps(1)
			if foe._physical_body != null and foe._physical_body.hits_received >= 1:
				break
		await _steps(4)
		_release_inputs()
		await _steps(34)
		# K1d: even the first beat can floor a fighter. Wait for the live rise before aiming high.
		for frame in 180:
			if not foe.knocked_down:
				break
			await _steps(1)
		var clip1_b1_hits: int = foe._physical_body.hits_received if is_instance_valid(foe._physical_body) else 0
		var clip1_b1_steps: int = foe._physical_body.catchup_steps if is_instance_valid(foe._physical_body) else 0
		# Beat 2: full 2H heavy sweep against the standing fighter.
		if combat.solid != null:
			combat.solid.reset_aim()
			combat.solid.reset_metrics()
		Harness.place_unit(state, foe, site + Vector3(0.0, 0.0, -1.50))
		foe.rotation.y = PI
		foe.velocity = Vector3.ZERO
		foe._tactical_move_vel = Vector3.ZERO
		foe._knockback_vel = Vector3.ZERO
		foe._stagger_remaining = 0.0
		foe._pinned_remaining = 0.0
		foe._attack_cd = 12.0
		foe._tactical_think_cd = 12.0
		if is_instance_valid(foe._physical_body):
			foe._physical_body.reset_to_targets()
		await _steps(12)
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		_mouse_btn(MOUSE_BUTTON_LEFT, true)
		for i in 12:
			_mouse_move(14.0, 0.0)
			await _steps(1)
		await _steps(4)
		for i in 24:
			_mouse_move(-46.0, 0.0)
			await _steps(1)
			if foe._physical_body != null and foe._physical_body.hits_received >= clip1_b1_hits + 1:
				break
		await _steps(54)
		_release_inputs()
		var clip1_hits: int = foe._physical_body.hits_received if is_instance_valid(foe._physical_body) else 0
		var clip1_steps: int = foe._physical_body.catchup_steps if is_instance_valid(foe._physical_body) else 0
		print("K1C_CLIP1_IMPACT b1_hits=%d b1_steps=%d hits=%d steps=%d aim=%.2f cur=%.2f dist=%.2f" % [
			clip1_b1_hits, clip1_b1_steps, clip1_hits, clip1_steps,
			combat.solid.aim_yaw[1], combat.solid.cur_yaw[1], leader.global_position.distance_to(foe.global_position)])
		_check(clip1_hits >= 2 and (clip1_steps >= 1 or foe.knocked_down),
			"K1c Clip 1 heavy 2H strike lands with catch-up step or knockdown (hits=%d, steps=%d)" % [clip1_hits, clip1_steps])
		await _clip_end("k1c-tier-a-impact")
		_free_k1c_units([foe])
		await _steps(6)

	# Clip 2: Upgraded Enemy Melee AI (Spear thrusts vs Club overhead/side + directional shield guard).
	if clip_only.is_empty() or clip_only == "k1c-duel-ai-guard":
		state.physical_tiers.clear()
		_reset_lane("STONE_SPEAR", false, 1.50, "NONE", 2, 0.0)
		Harness.place_unit(state, target, site + Vector3(28.0, 0.0, 28.0))
		pc.cam_distance = 4.0
		pc.target_cam_distance = 4.0
		pc.cam_pitch = 16.0
		var brute := _spawn_k1c_warrior(Vector3(0.18, 0.0, -1.56), 1, "WAR_CLUB", "NONE", 4, true)
		var spear_f := _spawn_k1c_warrior(Vector3(1.32, 0.0, -1.92), 1, "STONE_SPEAR", "WOOD_SHIELD", 4, true)
		brute.move_speed = 0.0
		spear_f.move_speed = 0.0
		brute.rotation.y = PI
		spear_f.rotation.y = PI
		brute._attack_cd = 12.0
		brute._tactical_think_cd = 12.0
		spear_f._attack_cd = 12.0
		spear_f._tactical_think_cd = 12.0
		state.physical_tiers.promote_now(state, brute)
		state.physical_tiers.promote_now(state, spear_f)
		await _steps(14)
		Harness.place_unit(state, brute, site + Vector3(0.18, 0.0, -1.56))
		Harness.place_unit(state, spear_f, site + Vector3(1.32, 0.0, -1.92))
		brute.rotation.y = PI
		spear_f.rotation.y = PI
		await _clip_begin("k1c-duel-ai-guard")
		legend.text = "K1c · Upgraded Melee AI · Club Overhead Smash & Side Cleave"
		await _steps(12)
		# Brute overhead smash followed by side cleave (ticked naturally at 1x speed).
		var w_club: Dictionary = Data.WEAPON_DEFS["WAR_CLUB"]
		for ang in ["OVERHEAD", "SIDE_L"]:
			var pr := NpcDuelAI.pick_attack_profile(brute, leader, w_club, ang)
			var sw: RefCounted = _npc_melee_swing_cls.new()
			sw.prepare(brute, leader, str(pr["action"]), w_club, 12.0, bool(pr["heavy"]), pr)
			brute._npc_melee_swing = sw
			brute.play_attack_animation(str(pr["action"]), sw.duration)
			for i in 54:
				if brute._npc_melee_swing == null:
					break
				brute.rotation.y = PI
				brute.velocity = Vector3.ZERO
				await _steps(1)
			await _steps(10)
		# Spearman directional shield guard shifts to meet Chieftain's aim, stops strike, then gets flanked!
		Harness.place_unit(state, brute, site + Vector3(-1.55, 0.0, -2.55))
		Harness.place_unit(state, spear_f, site + Vector3(0.0, 0.0, -1.44))
		spear_f.rotation.y = PI
		spear_f.velocity = Vector3.ZERO
		spear_f._npc_guard_remaining = 6.0
		spear_f._duel_guard_zone = "LEFT"
		if combat.solid != null:
			combat.solid.reset_metrics()
		legend.text = "K1c · Directional Shield Guard Tracks Spear · Flank Open Side"
		await _steps(10)
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		for i in 12:
			_mouse_move(16.0, 0.0)
			spear_f._duel_guard_zone = NpcDuelAI.compute_directional_guard(spear_f, leader)
			spear_f.rotation.y = PI
			await _steps(1)
		await _steps(8)
		for i in 22:
			_mouse_move(-24.0, 0.0)
			spear_f.rotation.y = PI
			await _steps(1)
			if combat.solid != null and combat.solid.shield_stop_count > 0:
				break
		await _steps(24)
		_release_inputs()
		await _steps(6)
		# Now shift around his left shield guard and thrust cleanly into the open flank!
		spear_f._npc_guard_remaining = 0.0
		spear_f._duel_guard_zone = "LEFT"
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		_mouse_btn(MOUSE_BUTTON_LEFT, true)
		_key(KEY_T, true)
		for i in 6:
			_mouse_move(4.0, 12.0)
			spear_f.rotation.y = PI
			await _steps(1)
		for i in 16:
			_mouse_move(0.0, -34.0)
			spear_f.rotation.y = PI
			await _steps(1)
			if combat.solid != null and combat.solid.hit_count > 0:
				break
		await _steps(32)
		_release_inputs()
		print("K1C_CLIP2_DUEL shield_stops=%d hits=%d" % [
			combat.solid.shield_stop_count if combat.solid != null else 0,
			combat.solid.hit_count if combat.solid != null else 0])
		await _clip_end("k1c-duel-ai-guard")
		_free_k1c_units([brute, spear_f])
		await _steps(6)

	# Clip 3: Solid NPC Blade Stops + Tier A Arm Recoil (Chieftain Solid Parry + Raised Wood Shield Stop).
	if clip_only.is_empty() or clip_only == "k1c-blade-stop-recoil":
		state.physical_tiers.clear()
		_reset_lane("STONE_SPEAR", false, 1.42, "NONE", 2, 0.0)
		Harness.place_unit(state, target, site + Vector3(28.0, 0.0, 28.0))
		pc.cam_distance = 3.9
		pc.target_cam_distance = 3.9
		pc.cam_pitch = 16.0
		var atk := _spawn_k1c_warrior(Vector3(0.0, 0.0, -1.42), 1, "STONE_SPEAR", "NONE", 3, true)
		atk.move_speed = 0.0
		atk.rotation.y = PI
		atk._attack_cd = 12.0
		atk._tactical_think_cd = 12.0
		state.physical_tiers.promote_now(state, atk)
		await _steps(14)
		Harness.place_unit(state, atk, site + Vector3(0.0, 0.0, -1.42))
		atk.rotation.y = PI
		atk.velocity = Vector3.ZERO
		await _clip_begin("k1c-blade-stop-recoil")
		legend.text = "K1c · Solid NPC Blade Stop · Chieftain Weapon Parry + Tier A Arm Recoil"
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		_mouse_btn(MOUSE_BUTTON_LEFT, true)
		for i in 8:
			_mouse_move(-20.0, 5.0)
			await _steps(1)
		await _steps(4)
		var w_sp: Dictionary = Data.WEAPON_DEFS["STONE_SPEAR"]
		var pr_t := NpcDuelAI.pick_attack_profile(atk, leader, w_sp, "THRUST")
		var sw_t: RefCounted = _npc_melee_swing_cls.new()
		sw_t.prepare(atk, leader, "SPEAR_THRUST", w_sp, 18.0, false, pr_t)
		atk._npc_melee_swing = sw_t
		atk.play_attack_animation("SPEAR_THRUST", sw_t.duration)
		for i in 52:
			if atk._npc_melee_swing == null:
				break
			atk.rotation.y = PI
			atk.velocity = Vector3.ZERO
			await _steps(1)
			if sw_t._connected:
				break
		var parry_recoils: int = atk._physical_body.arm_recoil_count if is_instance_valid(atk._physical_body) else 0
		var parry_clash: Dictionary = _npc_melee_swing_cls._closest_segments(
			sw_t._previous[0] if sw_t._previous.size() == 2 else Vector3.ZERO,
			sw_t._previous[1] if sw_t._previous.size() == 2 else Vector3.ZERO,
			combat.solid.world_grip[1], combat.solid.world_tip[1])
		print("K1C_CLIP3_PARRY kind=%s recoils=%d aim=(%.2f,%.2f) grip=%s tip=%s prev=%s d=%.3f" % [
			sw_t.stopped_kind, parry_recoils, combat.solid.aim_yaw[1], combat.solid.aim_pitch[1],
			str(combat.solid.world_grip[1]), str(combat.solid.world_tip[1]), str(sw_t._previous), float(parry_clash.get("dist", -1.0))])
		_check(sw_t.stopped_kind == "PARRY" and parry_recoils >= 1,
			"K1c Clip 3 Beat 1 Chieftain spear parries NPC thrust with Tier A arm recoil (kind=%s, recoils=%d)" % [sw_t.stopped_kind, parry_recoils])
		await _steps(32)
		_release_inputs()
		# Beat 2: Side-by-side profile — Ally raised Wood Shield stops enemy War Club with Tier A attacker recoil!
		Harness.place_unit(state, atk, site + Vector3(16.0, 0.0, -16.0))
		var ally_sh := _spawn_k1c_warrior(Vector3(0.15, 0.0, -2.15), 0, "STONE_SPEAR", "WOOD_SHIELD", 3, true)
		var enemy_cl := _spawn_k1c_warrior(Vector3(1.50, 0.0, -2.15), 1, "WAR_CLUB", "NONE", 3, true)
		ally_sh.move_speed = 0.0
		enemy_cl.move_speed = 0.0
		ally_sh.rotation.y = -PI * 0.5
		enemy_cl.rotation.y = PI * 0.5
		ally_sh._scan_enemy = enemy_cl
		enemy_cl._scan_enemy = ally_sh
		ally_sh._attack_cd = 12.0
		ally_sh._tactical_think_cd = 12.0
		enemy_cl._attack_cd = 12.0
		enemy_cl._tactical_think_cd = 12.0
		ally_sh._npc_guard_remaining = 6.0
		ally_sh._duel_guard_zone = "LEFT"
		state.physical_tiers.promote_now(state, ally_sh)
		state.physical_tiers.promote_now(state, enemy_cl)
		pc.cam_yaw = 0.0
		pc.cam_pitch = 16.0
		pc.cam_distance = 4.6
		pc.target_cam_distance = 4.6
		pc._update_camera(0.0)
		legend.text = "K1c · Raised Wood Shield Stops War Club + Tier A Attacker Arm Recoil"
		for i in 12:
			ally_sh.rotation.y = -PI * 0.5
			enemy_cl.rotation.y = PI * 0.5
			ally_sh._npc_guard_remaining = 6.0
			ally_sh._duel_guard_zone = "LEFT"
			await _steps(1)
		Harness.place_unit(state, ally_sh, site + Vector3(0.15, 0.0, -2.15))
		Harness.place_unit(state, enemy_cl, site + Vector3(1.50, 0.0, -2.15))
		if is_instance_valid(ally_sh._physical_body):
			ally_sh._physical_body.body_yaw = -PI * 0.5
		if is_instance_valid(enemy_cl._physical_body):
			enemy_cl._physical_body.body_yaw = PI * 0.5
		var pr_c := NpcDuelAI.pick_attack_profile(enemy_cl, ally_sh, Data.WEAPON_DEFS["WAR_CLUB"], "SIDE_R")
		var sw_c: RefCounted = _npc_melee_swing_cls.new()
		sw_c.prepare(enemy_cl, ally_sh, str(pr_c["action"]), Data.WEAPON_DEFS["WAR_CLUB"], 24.0, false, pr_c)
		enemy_cl._npc_melee_swing = sw_c
		enemy_cl.play_attack_animation(str(pr_c["action"]), sw_c.duration)
		for i in 54:
			if enemy_cl._npc_melee_swing == null:
				break
			ally_sh.rotation.y = -PI * 0.5
			enemy_cl.rotation.y = PI * 0.5
			ally_sh.velocity = Vector3.ZERO
			enemy_cl.velocity = Vector3.ZERO
			await _steps(1)
		print("K1C_CLIP3_SHIELD kind=%s recoils=%d" % [
			sw_c.stopped_kind, enemy_cl._physical_body.arm_recoil_count if is_instance_valid(enemy_cl._physical_body) else 0])
		await _steps(34)
		await _clip_end("k1c-blade-stop-recoil")
		_free_k1c_units([atk, ally_sh, enemy_cl])
		await _steps(4)

	# Tear down camp scene before Clip 4 (1,500-point Custom Battle live Tier A cap showcase!).
	state.end_campaign()
	root.remove_child(scene)
	scene.queue_free()
	await process_frame

	if clip_only.is_empty() or clip_only == "k1c-custom-battle-tiers":
		var session: Node = load("res://scripts/systems/custom_battle_session.gd").new()
		root.add_child(session)
		await process_frame
		state.physical_tiers.reset_telemetry()
		if await session.launch({"cap": 1500, "seed": 17394, "spectate": true}):
			var hud_layer := CanvasLayer.new()
			hud_layer.layer = 5
			session.add_child(hud_layer)
			var cb_label := Label.new()
			cb_label.add_theme_font_size_override("font_size", 18)
			cb_label.add_theme_constant_override("outline_size", 6)
			cb_label.add_theme_color_override("font_outline_color", Color("1d140c"))
			cb_label.position = Vector2(22, 54)
			hud_layer.add_child(cb_label)
			await _steps(90)
			await _clip_begin("k1c-custom-battle-tiers")
			for i in 180:
				var cur_a: int = state.physical_tiers.active_tier_a_count()
				var peak_a: int = state.physical_tiers.peak_tier_a_count
				var total_u: int = state.get_faction_units(0).size() + state.get_faction_units(1).size()
				cb_label.text = "K1c · 1,500-pt Custom Battle (%d Fighters) · Tier A Physical: %d / 6 (Peak %d / 6)" % [total_u, cur_a, peak_a]
				await _steps(1)
			await _clip_end("k1c-custom-battle-tiers")
			session.return_to_title()
			await _steps(4)
		root.remove_child(session)
		session.queue_free()
		await process_frame


func _walk_key(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_W
	event.pressed = pressed
	Input.parse_input_event(event)


func _chief_hit(momentum: float) -> void:
	leader.take_damage(5.0, target, 1, {"physical_momentum": momentum, "strength_band": 3,
		"physical_knockback_speed": 3.0}, Vector3.BACK, Data.HitZone.TORSO,
		{"point": leader._physical_body.parts[2].global_position, "bone_name": "Chest"})


func _verify_k1e(scene: Node) -> void:
	_reset_lane("UNARMED", false, 5.5)
	await _steps(45)
	var d: RefCounted = pc._physical_chief
	var b: Node = leader._physical_body
	_check(is_instance_valid(b) and b.parts.size() == 12 and b.ready_targets and not state.physical_tiers.active_units.has(leader), "K1e reserved 12-part body")
	if not is_instance_valid(b):
		return
	var camera := Camera3D.new()
	scene.add_child(camera)
	camera.global_position = site + Vector3(5.3, 1.65, -1.75)
	camera.look_at(site + Vector3(0, 1.26, -1.75))
	camera.fov = 43.0
	if movie_k1e:
		camera.current = true
	var base_strength: float = d.arm_strength
	var base_speed: float = d.arm_speed
	leader.unit_level = 6
	await _steps(3)
	_check(d.arm_strength > base_strength and d.arm_speed > base_speed, "K1e level boosts motor torque and speed")
	leader.unit_level = 1
	b.reset_idle_anchor()
	var drift := 0.0
	for i in 60:
		await _steps(1)
		drift = maxf(drift, b.idle_drift_m())
	_check(drift < 0.04, "K1e idle hip drift %.4f m" % drift)
	legend.text = "K1e   /   W   Walk   /   Alt   Jump"
	await _clip_begin("k1e-walk")
	var start := leader.global_position
	_walk_key(true)
	await _steps(36)
	_walk_key(false)
	await _steps(25)
	var distance := start.distance_to(leader.global_position)
	_check(distance > 0.6 and not d.carried, "K1e W body lead %.2f m" % distance)
	_key(prefs.get_keybind("jump"), true)
	_key(prefs.get_keybind("jump"), false)
	await _steps(8)
	_check(d.carried, "K1e jump hands off to capsule")
	if not movie_k1e:
		_mouse_btn(MOUSE_BUTTON_LEFT, true)
		await _steps(4)
		_mouse_btn(MOUSE_BUTTON_LEFT, false)
		_check(combat.aerial and d.carried, "K1e airborne attack retains plunge control")
	await _steps(85)
	_check(not d.carried and leader._physical_body == b, "K1e grounded drive resumes")
	await _clip_end("k1e-walk")
	_reset_lane("UNARMED", false, 0.98)
	target.equip_loadout("UNARMED", "NONE")
	await _steps(36)
	camera.global_position = site + Vector3(3.5, 1.35, 0.35)
	camera.look_at(site + Vector3(0, 0.93, -0.55))
	legend.text = "K1e   /   X   Front kick"
	await _clip_begin("k1e-kick")
	await _steps(18)
	var hp: float = target.hp
	_key(KEY_X, true)
	_key(KEY_X, false)
	await _steps(32)
	_check(target.hp < hp and d.kick_speed > 0.0 and pc.get_stamina() < 100.0, "K1e X kick %.2f m/s, HP loss %.2f" % [d.kick_speed, hp - target.hp])
	await _steps(40)
	await _clip_end("k1e-kick")
	# Keep the clinch outside the camp flax prompt. E belongs to Interact when a prompt is present.
	var clinch_offset := Vector3.FORWARD * 3.5
	var lane: Vector3 = state.ground_for_overhaul(site + clinch_offset)
	_reset_lane("UNARMED", false, 5.0, "NONE", 1, 0.0, lane)
	var foe := _spawn_k1c_warrior(clinch_offset + Vector3.FORWARD * 0.87, 1, "WAR_CLUB", "NONE", 2, true)
	foe.move_speed = 0.0
	foe.rotation.y = PI
	foe._attack_cd = 20.0
	foe._tactical_think_cd = 20.0
	foe._scan_enemy = leader
	state.physical_tiers.promote_now(state, foe)
	await _steps(36)
	camera.global_position = lane + Vector3(-2.95, 1.90, 0.15)
	camera.look_at(lane + Vector3(0, 0.99, -0.45))
	legend.text = "K1e   /   Q   Left grip   /   E   Clinch   /   Release"
	await _clip_begin("k1e-clinch")
	await _steps(12)
	_key(KEY_Q, true)
	await _steps(28)
	_check(d.holding(0) and not d.holding(1), "K1e Q left grip " + str(d.grips[0].get("kind", "none")))
	_key(KEY_E, true)
	await _steps(38)
	hud._sync_leader_action_hint()
	_check("Clinch" in hud._blessing_label.text, "K1e HUD shows clinch")
	_check(d.clinching() and d.grips[0].kind != d.grips[1].kind, "K1e E right grip and clinch " + str(d.grips[1].get("kind", "none")))
	_key(KEY_Q, false)
	_key(KEY_E, false)
	await _steps(30)
	_check(not d.holding(0) and not d.holding(1), "K1e release both grips")
	await _clip_end("k1e-clinch")
	if not movie_k1e:
		prefs.set_keybind("blessing", KEY_U)
		prefs.set_keybind("interact", KEY_O)
		_key(KEY_U, true)
		_key(KEY_O, true)
		await _steps(8)
		_check(d.clinching(), "K1e both rebound grab keys clinch")
		_key(KEY_U, false)
		_key(KEY_O, false)
		prefs.reset_keybinds()
	_free_k1c_units([foe])
	for item in state.world_node.player_nodes():
		if item.get_meta("player_node_id") != "pn:2":
			continue
		var home: Transform3D = item.global_transform
		_reset_lane("UNARMED", false, 5.0, "NONE", 1, 0.0, state.ground_for_overhaul(home.origin + Vector3(0.23, 0, 0.62)))
		await _steps(30)
		legend.text = "K1e   /   Q   Hold loose pickup   /   Release"
		if movie_k1e:
			camera.current = true
			camera.global_position = home.origin + Vector3(2.6, 1.55, -1.2)
			camera.look_at(home.origin + Vector3(0, 0.9, 0.35))
		await _clip_begin("k1e-item")
		await _steps(14)
		_key(KEY_Q, true)
		await _steps(40)
		var visual := item.get_node("Pivot/Visual") as Node3D
		_check(d.holding(0) and visual.global_position.y > home.origin.y + 0.35 and item.global_transform.is_equal_approx(home), "K1e Q holds real hand pickup")
		if not movie_k1e:
			pc.set_first_person(true)
			await _steps(4)
			_key(KEY_Q, true)
			await _steps(8)
			var wrist: Vector3 = leader._physical_body.hand_l_world_transform().origin
			_check(d.holding(0) and pc._fp_viewmodel._left_pivot.global_position.distance_to(wrist) < 0.08, "K1e first-person held hand follows wrist")
		_key(KEY_Q, false)
		await _steps(20)
		_check(visual.position.is_zero_approx() and item.global_transform.is_equal_approx(home), "K1e release restores unclaimed item")
		await _clip_end("k1e-item")
		if not movie_k1e:
			_key(KEY_E, true)
			_key(KEY_E, false)
			await _steps(4)
			_check(not d.holding(1) and Gathering.is_felled(state, "pn:2"), "K1e E gathers prompted item before grabbing")
		break
	_reset_lane("UNARMED", true, 1.42)
	pc.camera.current = true
	await _steps(30)
	legend.text = "K1e   /   First person   /   Hit with stamina"
	await _clip_begin("k1e-chest")
	await _steps(18)
	var steps: int = b.catchup_steps
	_chief_hit(24.0)
	var offset := 0.0
	for i in 85:
		await _steps(1)
		offset = maxf(offset, d._eye_offset.length())
	_check(not leader.knocked_down and b.catchup_steps > steps and offset > 0.01, "K1e stamina saves fall, catch steps %d, eye motion %.3f" % [b.catchup_steps - steps, offset])
	await _clip_end("k1e-chest")
	_reset_lane("UNARMED", false, 1.6)
	target.equip_loadout("UNARMED", "NONE")
	await _steps(32)
	if movie_k1e:
		camera.current = true
		camera.global_position = site + Vector3(4.3, 1.5, 0.45)
		camera.look_at(site + Vector3(0, 0.85, 0.35))
	legend.text = "K1e   /   Exhausted   /   Big hit   /   Provisional rise"
	await _clip_begin("k1e-fall")
	await _steps(18)
	combat.spend(combat.stamina)
	if not movie_k1e:
		_chief_hit(6.0)
		_check(not leader.knocked_down, "K1e light hit at zero reserve stays upright")
	_chief_hit(24.0)
	_check(leader.knocked_down, "K1e heavy hit at zero reserve falls")
	await _steps(179)
	_check(not leader.knocked_down and b.recovery == null and b.blowups == 0, "K1e stands under 3s, blowups %d, max gap %.3f" % [b.blowups, b.max_stretch])
	await _clip_end("k1e-fall")
	if movie_k1e:
		_reset_lane("STONE_SPEAR", false, 1.48, "NONE", 6)
		camera.current = true
		camera.global_position = site + Vector3(3.5, 1.95, 1.1)
		camera.look_at(site + Vector3(0, 1.0, -0.88))
		legend.text = "K1e   /   Level 6   /   Two-hand spear"
		await _steps(36)
		await _clip_begin("k1e-spear")
		await _steps(16)
		var strike := await _run_spear_sweep(-46.0, true, 6)
		_check(strike.hit and strike.band == 3 and strike.depth < 0.03, "K1e filmed level 6 spear lands")
		await _steps(44)
		await _clip_end("k1e-spear")
	else:
		# Stand far enough back to meet the shield face at extension. At the
		# shorter body-kick distance a rising toe can pass under its bottom edge.
		_reset_lane("UNARMED", false, 1.13, "WOOD_SHIELD")
		target.global_position.x -= 0.30
		state.spatial_index.update_unit(target)
		await _steps(38)
		var settings: Control = load("res://scripts/ui/settings_screen.gd").new()
		root.add_child(settings)
		await process_frame
		var control: Button = settings._keybind_buttons["guard"]
		control.pressed.emit()
		_key(KEY_U, true)
		_key(KEY_U, false)
		await process_frame
		hud._sync_leader_action_hint()
		_check(control.text == "U" and "[U] Kick" in hud._blessing_label.text, "K1e Settings button updates kick binding and HUD")
		root.remove_child(settings)
		settings.queue_free()
		await process_frame
		var shield_pos := target.global_position
		var shield_hp: float = target.hp
		_key(KEY_U, true)
		_key(KEY_U, false)
		_check(d.kicking(), "K1e rebound key starts kick")
		await _steps(33)
		_check(d.kick_speed > 0.0 and target.hp == shield_hp and target.global_position.distance_to(shield_pos) > 0.01,
			"K1e rebound kick pushes shield (speed %.2f, push %.3f, HP loss %.1f)" % [d.kick_speed, target.global_position.distance_to(shield_pos), shield_hp - target.hp])
		prefs.reset_keybinds()
		await _steps(18)
		_key(prefs.get_keybind("roll"), true)
		_key(prefs.get_keybind("roll"), false)
		await _steps(6)
		_check(d.carried, "K1e roll yields to capsule")
		await _steps(46)
		_check(not d.carried, "K1e roll returns to body drive")
		_reset_lane("UNARMED", false, 5.0)
		await _steps(20)
		var bird: CharacterBody3D = state.world_node._spawn_animal("AZHDARCHID", leader.global_position)
		bird.domesticate(0, leader.global_position)
		bird.training_feeds = preload("res://scripts/core/farming_rules.gd").MOUNT_TRAINING
		pc._mount_livestock(bird, true)
		await _steps(8)
		_check(pc.is_mounted() and d.carried, "K1e grounded rider hands off")
		bird.flight.take_off(bird, leader)
		await _steps(35)
		_check(pc.is_airborne() and d.carried and leader._physical_body.parts[0].global_position.distance_to(leader._physical_body.targets[0].origin) < 0.25, "K1e flight follows saddle pose")
		pc.dismount_from(bird)
		bird.queue_free()
		_reset_lane("UNARMED", false, 5.0)
		await _steps(8)
		_check(not d.carried and is_instance_valid(leader._physical_body), "K1e dismount restores drive")
	pc.camera.current = true
	scene.remove_child(camera)
	camera.queue_free()
	legend.text = ""
	_reset_lane("STONE_SPEAR", false, 1.48)

func _axis(axis: JoyAxis, value: float) -> void:
	var motion := InputEventJoypadMotion.new()
	motion.axis = axis
	motion.axis_value = value
	root.push_input(motion, true)


func _pad_button(button: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = down
	root.push_input(event, true)


func _review_camera(observer: Camera3D, anchor: Vector3, gap: float) -> void:
	observer.current = true
	observer.global_position = anchor + Vector3(2.9, 1.52, 0.72 - gap * 0.5)
	observer.look_at(anchor + Vector3(0.0, 1.00, -gap * 0.5))


func _verify_k1f() -> void:
	var observer := Camera3D.new()
	root.add_child(observer)
	_check(pc.physical_melee_enabled, "Physical Chieftain is enabled on a normal launch")
	_reset_lane("GREAT_SPEAR", false, 2.5)
	await _steps(8)
	for side in 2:
		var action := "arm_left" if side == 0 else "arm_right"
		var prior: int = prefs.get_keybind(action)
		prefs.set_keybind(action, KEY_F4)
		_key(KEY_F4, true)
		await _steps(3)
		_check(combat.guarding and combat.solid.is_arm_active(side) and not combat.solid.is_arm_active(1-side), action + " rebound alone")
		_key(KEY_F4, false)
		prefs.set_keybind(action, prior)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.9)
	await _steps(3)
	_check(combat.guarding and combat.solid.is_arm_active(1) and not combat.solid.is_arm_active(0), "RT selects the weapon arm")
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	_pad_button(JOY_BUTTON_RIGHT_STICK, true)
	await _steps(3)
	_check(combat.solid.two_handed and combat.solid.thrust_held, "LT joins RT and R3 selects thrust")
	_axis(JOY_AXIS_RIGHT_Y, -1.0)
	await _steps(10)
	_check(combat.solid.thrust_depth[1] > 0.1, "Stick extends thrust")
	_axis(JOY_AXIS_RIGHT_Y, 0.0)
	_pad_button(JOY_BUTTON_RIGHT_STICK, false)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	_check(not combat.solid.two_handed and combat.solid.is_arm_active(1), "Letting go of LT leaves the weak grip")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_check(not combat.active(), "Releasing both triggers clears both arms")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _steps(3)
	_check(not combat.solid.two_handed and combat.solid.active_weapon_for_side(0) == "GREAT_SPEAR", "LT alone retains the heavy haft")
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	_reset_lane("UNARMED", false, 5.0)
	var foe := _spawn_k1c_warrior(Vector3.FORWARD * 0.87, 1, "WAR_CLUB", "NONE", 2, true)
	foe.move_speed = 0.0
	foe.rotation.y = PI
	foe._attack_cd = 20.0
	foe._tactical_think_cd = 20.0
	foe._scan_enemy = leader
	state.physical_tiers.promote_now(state, foe)
	await _steps(36)
	legend.text = "Gamepad  /  LB + RB clinch  /  Release"
	if movie_k1f:
		_review_camera(observer, site, 0.87)
		await _clip_begin("k1f-pad")
	_pad_button(JOY_BUTTON_LEFT_SHOULDER, true)
	await _steps(16)
	_pad_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	await _steps(18)
	_check(pc._physical_chief.clinching(), "LB and RB clinch")
	_pad_button(JOY_BUTTON_LEFT_SHOULDER, false)
	_pad_button(JOY_BUTTON_RIGHT_SHOULDER, false)
	await _steps(10)
	_check(not pc._physical_chief.holding(0) and not pc._physical_chief.holding(1), "Bumpers release both grips")
	_pad_button(JOY_BUTTON_Y, true)
	_pad_button(JOY_BUTTON_Y, false)
	_check(pc._physical_chief.kicking(), "Y starts a kick")
	await _steps(46)
	if movie_k1f:
		await _clip_end("k1f-pad")
	_free_k1c_units([foe])
	for id: String in WeaponGeometry.FRAMES:
		var spec := WeaponGeometry.spec_for(id)
		var heavy := WeaponGeometry.heavy_haft(id)
		var distance := float(spec.tip_ahead_m) + (0.43 if heavy else 0.50)
		if id == "UNARMED":
			distance = 0.70
		if id in ["DEEP_SHIV", "GLOOM_CLUB"]:
			distance += 0.12
		var pad := id == "GREAT_SPEAR"
		var fp := id in ["DEEP_SHIV", "BARBED_JAVELIN", "GLOOM_CLUB"]
		_reset_lane(id, fp, distance)
		await _steps(12)
		legend.text = "%s  /  %s  /  %s" % [Data.WEAPON_DEFS[id].name, "Two hands" if heavy else "Right hand", "RT + LT + right stick" if pad else "Mouse"]
		if movie_k1f:
			if fp:
				pc.camera.current = true
			else:
				_review_camera(observer, site, distance)
			await _clip_begin("k1f-" + id.to_lower())
			await _steps(16)
		var hp: float = target.hp
		if pad:
			_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
			_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
		else:
			_mouse_btn(MOUSE_BUTTON_RIGHT, true)
			if heavy:
				_mouse_btn(MOUSE_BUTTON_LEFT, true)
		await _steps(4)
		_check(combat.guarding and combat.solid.weapon_id == id and target.hp == hp, id + " equips without free damage")
		if pad:
			_axis(JOY_AXIS_RIGHT_X, 1.0)
		for i in 15:
			if not pad:
				_mouse_move(14.0)
			await _steps(1)
		if pad:
			_axis(JOY_AXIS_RIGHT_X, 0.0)
		await _steps(10)
		if pad:
			_axis(JOY_AXIS_RIGHT_X, -1.0)
		for i in 34:
			if not pad:
				_mouse_move(-18.0)
			await _steps(1)
			if target.hp < hp:
				break
		var blade: RefCounted = combat.solid
		_check(target.hp < hp and blade.max_penetration_m < 0.03, "%s hit %.2f damage, %.2f m/s, %.2f N s, %.3f m depth" % [id, hp-target.hp, blade.last_head_speed, blade.last_momentum, blade.max_penetration_m])
		var low := WeaponGeometry.evaluate_impact(id, 5.0, heavy, false, 1.0, 1)
		var high := WeaponGeometry.evaluate_impact(id, 5.0, heavy, false, 1.0, 11)
		_check(high.force > low.force and high.knockback > low.knockback, id + " gains force and push with level")
		if heavy:
			var weak := WeaponGeometry.evaluate_impact(id, 5.0, false, false, 1.0, 1)
			_check(weak.force < low.force, id + " needs both hands for full force")
		if pad:
			_axis(JOY_AXIS_RIGHT_X, 0.0)
			_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
			_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
		await _steps(12)
		_release_inputs()
		if movie_k1f:
			await _steps(30)
			await _clip_end("k1f-" + id.to_lower())
	pc.camera.current = true
	root.remove_child(observer)
	observer.queue_free()

## Isolate the recovery opening so the same hand motion can be compared at two levels.
func _k1f_bosses() -> void:
	var jaw := load("res://scripts/systems/hollow_jaw_layout.gd")
	var boss_script := load("res://scripts/systems/opening_cavern_boss.gd")
	var cave: Node = state.world_node.cave_expedition
	leader.equip_loadout("STONE_SPEAR", "NONE")
	cave._enter(leader, pc, cave._pilot_cave())
	await _steps(8)
	var bear: CharacterBody3D = cave._find_cave_actor(cave.SHRINE_BOSS_ID)
	bear.set_physics_process(false)
	var den: Vector3 = jaw.ORIGIN + Vector3(41.0, jaw.floor_y(Vector2(41, -59)) + 0.05, -59.0)
	var stand: Vector3 = jaw.ORIGIN + Vector3(41.0, jaw.floor_y(Vector2(41, -57.15)) + 0.05, -57.15)
	cave._teleport(leader, stand, pc)
	for level in [1, 11]:
		bear.global_position = den
		bear.rotation.y = PI
		bear.velocity = Vector3.ZERO
		bear._knockback_vel = Vector3.ZERO
		bear.set_meta("cave_attack_cd", 20.0)
		state.spatial_index.update_wildlife(bear)
		await _boss_stroke("guardian", bear, stand, level)
	cave.exit(leader, pc)
	await _steps(8)
	var cavern: Node = state.opening_cavern()
	cavern._enter(leader, pc)
	await _steps(8)
	cavern._teleport(leader, Hollow.ORIGIN + cavern.CACHE_POINT, pc)
	cavern.interact(leader, pc)
	cavern.interact(leader, pc)
	cavern._teleport(leader, Hollow.ORIGIN + Hollow.DEN_THRESHOLD, pc)
	cavern.interact(leader, pc)
	var bone: CharacterBody3D = cavern._boss
	bone.set_physics_process(false)
	leader.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id": "WOOD_SHIELD"})
	stand = Hollow.ORIGIN + Vector3(52.0, Hollow.floor_y(Vector2(52, -31)) + 0.04, -31.0)
	cavern._teleport(leader, stand, pc)
	boss_script.engage(cavern, bone)
	for level in [1, 11]:
		bone.global_position = stand + Vector3.FORWARD * 1.48 + Vector3.RIGHT * 0.14
		bone.rotation.y = PI
		bone.velocity = Vector3.ZERO
		bone._knockback_vel = Vector3.ZERO
		bone._npc_guard_remaining = 0.0
		bone._npc_stamina = 0.0
		state.spatial_index.update_unit(bone)
		boss_script._recover(boss_script.state_of(bone), 5.0)
		await _boss_stroke("bone-tooth", bone, stand, level)


func _boss_stroke(label: String, opponent: CharacterBody3D, stand: Vector3, level: int) -> void:
	pc.reset_cooldowns()
	leader.unit_level = level
	state.factions[0]["level"] = level
	leader.recalculate_stats(true)
	leader.global_position = stand
	leader.rotation.y = 0.0
	leader.velocity = Vector3.ZERO
	state.spatial_index.update_unit(leader)
	pc.set_first_person(false)
	pc.third_person_combat_look = true
	pc.cam_yaw = 0.0
	pc.cam_pitch = 12.0
	pc.cam_distance = 4.2
	pc.target_cam_distance = 4.2
	pc.camera_pivot.global_position = stand + Vector3.UP * 1.4
	pc._update_camera(0.0)
	pc._refresh_look_hud()
	await _steps(22)
	var clip := "k1f-%s-%d" % [label, level]
	var hp: float = opponent.hp
	legend.text = "%s   /   Level %d   /   Stone Spear thrust" % [label.capitalize(), level]
	var observer := Camera3D.new()
	root.add_child(observer)
	_review_camera(observer, stand, stand.distance_to(opponent.global_position))
	await _clip_begin(clip)
	await _steps(16)
	await Harness.thrust(self)
	await _steps(6)
	var loss: float = hp - opponent.hp
	print("BOSS CONTACT ", clip, " ", combat.solid.last_stop_kind, " tip ", combat.solid.world_tip[1] - opponent.global_position, " actor ", leader.global_position - opponent.global_position)
	_check(loss > 0.0, "%s damage %.2f of %.0f HP, %.2f m/s, force %.3f, push %.2f" % [clip, loss, opponent.max_hp, combat.solid.last_head_speed, combat.solid.last_force, combat.solid.last_knockback])
	legend.text += "   /   %.1f damage" % loss
	# Frozen AI also suspends flash decay. Clear the hit colour before the next comparison.
	if opponent.has_method("_update_hit_flash"):
		opponent._update_hit_flash(0.3)
	else:
		opponent._hit_flash_timer = 0.0
		load("res://scripts/core/combat_vfx.gd").apply_overlay_recursive(opponent._visual_root, null)
	await _steps(45)
	await _clip_end(clip)
	pc.camera.current = true
	root.remove_child(observer)
	observer.queue_free()


func _verify_k1g() -> void:
	await _armour_rules()
	var observer := Camera3D.new()
	root.add_child(observer)
	for row in [
		# Phase 4 reduced the Stone Spear contact padding from 28.6 to
		# 25 mm. Use the same marks for both helmets in each comparison.
		["hide", "HIDE_HOOD", 1.746, false, false],
		["bone", "BONE_HELM", 1.746, false, true],
		["obsidian", "OBSIDIAN_HELM", 1.753, true, true],
		["heavy", "BONE_HELM", 1.753, true, false],
		# A steeper blunt haft strike exceeds the 13% glance threshold.
		["haft", "OBSIDIAN_HELM", 1.744, true, false],
		["bone-haft", "BONE_HELM", 1.744, true, false],
		["direct", "OBSIDIAN_HELM", 1.56, true, false],
	]:
		await _helm_sweep(observer, row[0], row[1], row[2], row[3], row[4])
	pc.camera.current = true
	root.remove_child(observer)
	observer.queue_free()


func _helm_sweep(observer: Camera3D, label: String, helm: String, distance: float, heavy: bool, glance: bool) -> void:
	_reset_lane("STONE_SPEAR", false, distance, "NONE", 1)
	target.equip_loadout("STONE_SPEAR", "NONE", {"equipped_head_id": helm})
	target.set_physics_process(true)
	_check(state.physical_tiers.promote_now(state, target), "K1g sparring partner promoted")
	# Keep the same adult at the mark. Suspend AI and the tier audit only.
	state.physical_tiers.enabled = false
	target.set_physics_process(false)
	_review_camera(observer, site, 1.65)
	observer.fov = 55.0
	observer.look_at(site + Vector3(0.0, 1.26, -0.825))
	await _steps(48)
	var title := "%s   /   %s spear sweep" % [Data.HEAD_DEFS[helm].name, "Heavy" if heavy else "Light"]
	legend.text = title
	await _clip_begin("k1g-" + label)
	await _steps(15)
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	for i in 14:
		_mouse_move(13.0, -4.0)
		await _steps(1)
	await _steps(10)
	var blade: RefCounted = combat.solid
	var hp: float = target.hp
	for i in 48:
		_mouse_move(-38.0 if heavy else -9.0)
		await _steps(1)
		if blade.hit_count + blade.glance_count > 0:
			break
	var loss := hp - float(target.hp)
	legend.text = title + ("   /   Glance, no HP lost" if blade.glance_count > 0 else "   /   %.1f HP lost" % loss)
	print("HELM ", label, " ", blade.last_landing, " ", blade.last_stop_normal, " ", blade.last_part, " ", blade.last_band_name, " ", blade.glance_count, " ", loss)
	_check(blade.last_part == "Head" and (blade.last_band == 3) == heavy, "K1g %s %s head contact at %.2f m/s" % [label, blade.last_band_name, blade.last_head_speed])
	if heavy:
		_check(blade.last_landing == "HAFT", "K1g heavy sweep uses the blunt haft angle")
	_check((blade.glance_count == 1 and loss == 0.0) if glance else (blade.glance_count == 0 and loss > 0.0), "K1g " + legend.text)
	await _steps(40)
	_check(is_equal_approx(hp - target.hp, loss), "K1g no second contact while held")
	_release_inputs()
	await _steps(18)
	await _clip_end("k1g-" + label)
	state.physical_tiers.enabled = true
	state.physical_tiers.demote_unit(target)
	await _steps(4)


func _armour_rules() -> void:
	var velocity := Vector3(5, -1.5, 0)
	var slide := Armour.slide(2, false, false, velocity, Vector3.UP)
	_check(slide.is_equal_approx(Vector3(2.75, 0, 0)), "K1g tangential speed retained at 55 percent")
	_check(Armour.slide(2, false, true, velocity, Vector3.UP) == Vector3.ZERO, "K1g blunt contact needs a shallower angle")
	var shallow_haft := Vector3(1.0, -0.12, 0.0)
	_check(Armour.slide(2, true, true, shallow_haft, Vector3.UP) == Vector3.ZERO, "K1g heavy haft penetrates bone")
	_check(Armour.slide(3, true, true, shallow_haft, Vector3.UP) != Vector3.ZERO, "K1g shallow heavy haft glances on obsidian")
	_check(Armour.slide(3, true, true, Vector3(1.0, -0.14, 0.0), Vector3.UP) == Vector3.ZERO, "K1g steeper heavy haft penetrates obsidian")
	_check(Armour.slide(3, true, false, Vector3.DOWN, Vector3.UP) == Vector3.ZERO, "K1g direct heavy penetrates obsidian")
	_check(Armour.slide(2, true, false, Vector3.RIGHT, Vector3.UP) == Vector3.ZERO, "K1g heavy penetrates bone")
	_check(Armour.slide(3, true, false, Vector3.RIGHT, Vector3.UP) != Vector3.ZERO, "K1g shallow heavy glances on obsidian")
	_check(Armour.swing_cost(target) == 0.0 and Armour.glance(target, {}, {}, false, velocity) == Vector3.ZERO, "K1g ordinary rig keeps HP only")
	_reset_lane("STONE_SPEAR", false, 4.0)
	await _steps(8)
	var foe := _spawn_k1c_warrior(Vector3.FORWARD * 1.6, 1, "STONE_SPEAR", "NONE", 3, true)
	foe._stun_immunity_remaining = 30.0 # Isolate the deterministic impulse from a separate random stun.
	foe.rotation.y = PI
	foe._attack_cd = 30.0
	foe._tactical_think_cd = 30.0
	foe.move_speed = 0.0
	state.physical_tiers.promote_now(state, foe)
	await _steps(10)
	var body: Node = foe._physical_body
	_check(Armour.active(foe) and Armour.active(leader), "K1g live Tier A and Chieftain")
	var spear: Dictionary = Data.WEAPON_DEFS["STONE_SPEAR"]
	var stages := [
		["BONE_GUARD", "NONE", "NONE", "Head", "THRUST"],
		["BONE_GUARD", "BONE_HELM", "NONE", "UpperLeg.L", "LOW_THRUST"],
		["OBSIDIAN_PLATE", "BONE_HELM", "BONE_GREAVES", "LowerArm.R", "THRUST"],
	]
	for stage in stages:
		leader.equip_loadout("STONE_SPEAR", stage[0], {"equipped_head_id": stage[1], "equipped_legs_id": stage[2]})
		var profile := NpcDuelAI.pick_attack_profile(foe, leader, spear)
		_check(profile.get("gap") == stage[3] and profile.angle == stage[4], "K1g rank 3 spear aims for " + stage[3])
	var covered := 0
	for bone: String in body.names:
		if Armour.piece(leader, bone) != "NONE":
			covered += 1
	_check(covered == 10 and Armour.piece(leader, "LowerArm.L") == "NONE", "K1g both forearms stay open")
	var source: Dictionary = spear.duplicate()
	source.merge({"physical_stagger": 0.4, "physical_knockback_speed": 3.0, "strength_band": 2, "physical_momentum": 12.0}, true)
	var index: int = body._name_to_idx["Chest"]
	var hit := {"bone_name": "Chest", "part_index": index, "point": body.parts[index].global_position}
	var previous := INF
	for id: String in ["NONE", "HIDE_TUNIC", "BONE_GUARD", "OBSIDIAN_PLATE"]:
		foe.equip_loadout("STONE_SPEAR", id)
		foe.hp = foe.max_hp
		foe._stagger_remaining = 0.0
		var entry: Dictionary = foe.zone_armor.get(Data.HitZone.TORSO, {})
		var rating := maxf(0.0, foe.armor + foe._buff_armor_bonus - foe._armor_item_bonus) + float(entry.get("armor", 0.0))
		var resistance: float = Data.ARMOR_DEFS[id].resistance[Data.DamageType.STAB]
		var expected := maxf(2.0, 24.0 * (1.0 - resistance) - rating * 0.45)
		var hp: float = foe.hp
		foe.take_damage(24.0, leader, 0, source, Vector3.FORWARD, Data.HitZone.TORSO, hit)
		_check(absf(hp - foe.hp - expected) < 0.001, "K1g %s HP %.2f expected %.2f" % [id, hp - foe.hp, expected])
		_check(foe._stagger_remaining < previous and is_equal_approx(foe._stagger_remaining, 0.4 * Armour.TRANSFER[Armour.tier(id)]),
			"K1g %s stagger %.3f s, impulse %.2f" % [id, foe._stagger_remaining, body.last_hit_impulse])
		previous = foe._stagger_remaining
	_check(body.should_fall(20.0, 3, "Chest", 1.0, 100.0, false) and not body.should_fall(20.0 * Armour.TRANSFER[3], 3, "Chest", 1.0, 100.0, false), "K1g plate saves a 20 N s fall")
	_free_k1c_units([foe])
	leader.equip_loadout("STONE_SPEAR", "NONE", {"equipped_head_id": "NONE", "equipped_legs_id": "NONE"})
	await _steps(6)
	var base := await _run_spear_sweep(-16.0, false)
	var bare: float = combat.stamina
	var plate := await _run_spear_sweep(-16.0, false, 1, false, "OBSIDIAN_PLATE")
	_check(is_equal_approx(base.speed, plate.speed) and absf(bare - combat.stamina - 1.0) < 0.01,
		"K1g bare and plate speed %.3f / %.3f m/s, stamina %.2f / %.2f" % [base.speed, plate.speed, bare, combat.stamina])

func _verify_k1h() -> void:
	if bench_review:
		await _k1h_bench()
		return
	var sets := {
		"SPEAR": ["THRUST", "LOW_THRUST", "SIDE_R"],
		"CLUB": ["OVERHEAD", "SIDE_R", "SIDE_L"],
		"KNIFE": ["THRUST", "SIDE_R", "SIDE_L", "LOW_CUT"],
		"CLEAVER": ["OVERHEAD", "SIDE_R", "LOW_CUT"],
	}
	var counts := {}
	for key: String in Data.CRAFT_RECIPES:
		var recipe: Dictionary = Data.CRAFT_RECIPES[key]
		if recipe.get("weapon_bench") != true or not recipe.has("weapon_id"):
			continue
		var id: String = recipe.weapon_id
		var weapon: Dictionary = Data.WEAPON_DEFS[id]
		if weapon.get("is_ranged") == true:
			continue
		var family := NpcDuelAI.weapon_family(id)
		counts[family] = counts.get(family, 0) + 1
		var valid: bool = weapon.stock_key == key and weapon.min_tier == recipe.min_tier
		var seen := {}
		for i in 96:
			var profile := NpcDuelAI.pick_attack_profile(target, leader, weapon)
			valid = valid and profile.angle in sets[family]
			seen[profile.angle] = true
		_check(valid and seen.size() == sets[family].size(), "%s %s NPC attacks %s" % [id, family, seen.keys()])
		var heavy := WeaponGeometry.heavy_haft(id)
		var low := WeaponGeometry.evaluate_impact(id, 5.0, heavy, false, 1.0, 1)
		var high := WeaponGeometry.evaluate_impact(id, 5.0, heavy, false, 1.0, 11)
		_check(high.force > low.force and high.knockback > low.knockback, id + " scales with level")
		if family in ["CLEAVER", "KNIFE"]:
			var strike := weapon.duplicate()
			var edge := WeaponGeometry.resolve_landing(strike, Vector3.ZERO, Vector3.FORWARD, Vector3.FORWARD, Vector3.RIGHT, Basis.IDENTITY)
			var slash: bool = strike.damage_type == Data.DamageType.SLASH
			var flat := WeaponGeometry.resolve_landing(strike, Vector3.ZERO, Vector3.FORWARD, Vector3.FORWARD, Vector3.RIGHT, Basis(Vector3.FORWARD, PI * 0.5))
			_check(slash and strike.damage_type == Data.DamageType.BLUNT and flat > 0 and flat < edge, id + " identical motion, rotated blade gives weaker blunt hit")
	for family: String in sets:
		_check(counts.get(family) == 5, family + " five grades")
	var a := WeaponGeometry.assemble("a", "WAR_CLUB", "bone", 0.75, 1.04, "rawhide", 1.08)
	var b := WeaponGeometry.spec_for("WAR_CLUB")
	var c := WeaponGeometry.assemble("c", "WAR_CLUB", "bone", 1.46, 1.24, "rawhide", 1.08)
	_check(a.accel_rate > b.accel_rate and a.arm_speed_cap > b.arm_speed_cap and a.knockback_base < b.knockback_base and c.tip_ahead_m > b.tip_ahead_m and c.accel_rate < b.accel_rate,
		"Head alone changes speed cap %.2f to %.2f, shaft alone changes reach %.2f to %.2f" % [a.arm_speed_cap, b.arm_speed_cap, b.tip_ahead_m, c.tip_ahead_m])
	var observer := Camera3D.new()
	root.add_child(observer)
	observer.fov = 50.0
	legend.add_theme_font_size_override("font_size", 26)
	legend.position = Vector2(28, 85)
	for row in [["STONE_SPEAR", "STAB"], ["STONE_SPEAR", "HAFT"], ["CRUDE_CLUB", "BLUNT"], ["BARBED_BONE_CLUB", "BLUNT"],
			["BONE_KNIFE", "SLASH"], ["OBSIDIAN_KNIFE", "STAB"], ["CRAFTED_FLINT_CLEAVER", "SLASH"], ["CRAFTED_FLINT_CLEAVER", "FLAT"]]:
		await _k1h_strike(observer, row[0], row[1])
	_reset_lane("DINO_TOOTH_SPEAR", false, 2.6)
	target.equip_loadout("UNARMED", "NONE")
	_review_camera(observer, site, 2.2)
	legend.text = "Dino-Tooth Spear   /   Hold both arms and thrust, pull back to shorten reach"
	await _steps(12)
	await _clip_begin("k1h-grip")
	for pad in [false, true]:
		if pad:
			_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
			_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
			_pad_button(JOY_BUTTON_RIGHT_STICK, true)
			_axis(JOY_AXIS_RIGHT_Y, 1.0)
		else:
			_mouse_btn(MOUSE_BUTTON_RIGHT, true)
			_mouse_btn(MOUSE_BUTTON_LEFT, true)
			_key(KEY_T, true)
		for i in 25:
			if not pad:
				_mouse_move(0, 16)
			await _steps(1)
		_check(combat.solid.grip_slide > 0.28, "Full draw shortens reach with " + ("R3" if pad else "T"))
		if pad:
			_axis(JOY_AXIS_RIGHT_Y, -1.0)
		for i in 15:
			if not pad:
				_mouse_move(0, -24)
			await _steps(1)
		_check(combat.solid.grip_slide > 0.28, "Short grip held through drive")
		if pad:
			_axis(JOY_AXIS_RIGHT_Y, 0.0)
			_pad_button(JOY_BUTTON_RIGHT_STICK, false)
		else:
			_key(KEY_T, false)
		await _steps(20)
		_check(combat.solid.grip_slide == 0, "Full reach restored on thrust release")
		_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
		_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
		_release_inputs()
		await _steps(9)
	await _clip_end("k1h-grip")
	pc.camera.current = true
	root.remove_child(observer)
	observer.queue_free()
	await _k1h_bench()


func _k1h_strike(observer: Camera3D, id: String, expected: String) -> void:
	var spec := WeaponGeometry.spec_for(id)
	var heavy := WeaponGeometry.heavy_haft(id)
	var distance := float(spec.tip_ahead_m) + (0.43 if heavy else 0.50)
	var stab := expected == "STAB"
	var flat := expected == "FLAT"
	var left := id == "BONE_KNIFE"
	if stab:
		distance = float(spec.tip_ahead_m) + 0.49
	_reset_lane(id, false, distance)
	target.equip_loadout("UNARMED", "NONE")
	_review_camera(observer, site, distance)
	var focus := site + Vector3(0, 1.15, -distance * 0.5)
	if spec.frame == "FLINT_DIRK":
		observer.global_position = focus + Vector3(-2.05 if left else 2.05, 0.52, 0.34)
	observer.look_at(focus)
	var title: String = Data.WEAPON_DEFS[id].name
	legend.text = title + ("   /   Left hand" if left else "")
	var clip := "k1h-" + id.to_lower() + "-" + expected.to_lower()
	await _steps(12)
	await _clip_begin(clip)
	await _steps(14)
	var hp: float = target.hp
	_mouse_btn(MOUSE_BUTTON_LEFT if left else MOUSE_BUTTON_RIGHT, true)
	if heavy or (stab and spec.frame == "STONE_SPEAR"):
		_mouse_btn(MOUSE_BUTTON_LEFT, true)
	if stab:
		_key(KEY_T, true)
	await _steps(4)
	var sign_x := -1.0 if left else 1.0
	for i in (4 if stab else 15):
		if stab:
			_mouse_move(0, 14)
		elif flat:
			_mouse_move(-4, -14)
		else:
			_mouse_move(sign_x * 14)
		await _steps(1)
	await _steps(10)
	_check(target.hp == hp, title + " no placement or windup hit")
	for i in 34:
		if stab or flat:
			_mouse_move(0, -34 if stab else 18)
		else:
			_mouse_move(-sign_x * 18)
		await _steps(1)
		if target.hp < hp:
			break
	var blade: RefCounted = combat.solid
	legend.text = "%s   /   %s   /   %.1f HP lost" % [title, blade.last_landing, hp - target.hp]
	_check(target.hp < hp and blade.last_landing == expected and blade.max_penetration_m < 0.03,
		"%s expected %s, %.2f m/s, %.2f N s, %.3f m depth" % [legend.text, expected, blade.last_head_speed, blade.last_momentum, blade.max_penetration_m])
	await _steps(27)
	_release_inputs()
	await _steps(12)
	await _clip_end(clip)


func _bench_control(key: String) -> BaseButton:
	if not hud._drawer_views.has("COLONY"):
		return null
	for btn in hud._drawer_views["COLONY"].find_children("*", "BaseButton", true, false):
		if btn.is_visible_in_tree() and btn.get_meta("drawer_focus", "") == key:
			return btn
	return null


func _bench_click(button: BaseButton) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var pos := button.get_global_transform_with_canvas() * (button.size * 0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	root.push_input(motion, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = pos
		event.pressed = pressed
		root.push_input(event, true)


func _choose_recipe(key: String) -> void:
	var group: String = load("res://scripts/ui/drawers/weapon_bench.gd").family(key)
	var tab := _bench_control("family:" + group)
	if tab != null and not tab.button_pressed:
		if bench_review:
			await _bench_click(tab)
		else:
			tab.pressed.emit()
	var row := _bench_control("recipe:" + key)
	_check(row != null, "Bench lists " + key)
	if row != null:
		if bench_review:
			await _bench_click(row)
		else:
			row.pressed.emit()
	await process_frame


func _bench_photo(label: String) -> void:
	if not bench_review:
		return
	await _steps(5)
	await RenderingServer.frame_post_draw
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			var path := arg.trim_prefix("--out-dir=").path_join(label + ".png")
			_check(root.get_texture().get_image().save_png(path) == OK, "Capture " + label)


func _k1h_bench() -> void:
	_reset_lane("UNARMED", false, 4.5)
	legend.text = ""
	var fc: Node = state.faction_controllers[0]
	var bench: Node3D = fc.spawn_building("WEAPON_BENCH", site + Vector3(-2, 0, 0), 0.0, true)
	var f: Dictionary = state.factions[0]
	for k in ["wood", "stone", "hide", "flint", "bone", "obsidian"]:
		f.resources[k] = 500.0
	f.tech_tier = 1
	_check(not fc.queue_craft("bone_knives", bench) and not fc.queue_craft("obsidian_cleavers", bench), "Bench enforces gear tier")
	if bench_review:
		_key(prefs.get_keybind("interact"), true)
		_key(prefs.get_keybind("interact"), false)
		await _steps(4)
		_check(_bench_control("family:Spears") != null, "Interact key opens nearby bench")
		if _bench_control("family:Spears") == null:
			hud.open_weapon_bench_drawer(bench)
		await _choose_recipe("dino_tooth_spears")
		var locked := _bench_control("craft:dino_tooth_spears")
		_check(locked != null and locked.disabled, "Tier lock disables craft")
		await _bench_photo("locked")
		f.tech_tier = 3
		f.resources.wood = 1
		f.resources.bone = 0
		await _steps(45)
		var short := _bench_control("craft:dino_tooth_spears")
		_check(short != null and short.disabled, "Shortage disables craft")
		await _bench_photo("short")
		f.resources.wood = 500
		f.resources.bone = 500
		hud.close_drawer()
	f.tech_tier = 3
	hud.open_weapon_bench_drawer(bench)
	await process_frame
	await process_frame
	await _clip_begin("k1h-bench")
	await _steps(24)
	for key: String in Data.CRAFT_RECIPES:
		var rec: Dictionary = Data.CRAFT_RECIPES[key]
		if rec.get("weapon_bench") != true or not rec.has("weapon_id"):
			continue
		await _choose_recipe(key)
		if key in ["dino_tooth_spears", "barbed_bone_clubs", "obsidian_knives", "obsidian_cleavers", "javelins", "slings"]:
			await _bench_photo(key)
		var btn := _bench_control("craft:" + key)
		if movie_k1h and btn != null and key in ["stone_clubs", "knives", "crude_cleavers", "bone_cleavers"]:
			hud._drawer_scroll.ensure_control_visible(btn)
			await _steps(25)
		var before := int(f.stockpile.get(key, 0))
		var materials: Dictionary = f.resources.duplicate()
		if btn != null and not btn.disabled:
			if bench_review:
				await _bench_click(btn)
			else:
				btn.pressed.emit()
		await process_frame
		var spent := true
		for resource: String in rec.costs:
			spent = spent and materials[resource] - f.resources[resource] == rec.costs[resource]
		_check(int(f.stockpile.get(key, 0)) == before + 1 and spent, key + " bench button spends materials and adds stock")
		if bench_review:
			var equip := _bench_control("equip:" + key)
			if key == "dino_tooth_spears":
				await _bench_photo("crafted")
			if equip != null and not equip.disabled:
				await _bench_click(equip)
			await process_frame
			_check(leader.get_equipped_weapon_id() == rec.weapon_id and int(f.stockpile.get(key, 0)) == before, key + " directly equipped")
			if key == "dino_tooth_spears":
				await _bench_photo("equipped")
			continue
		var opt := _bench_control("leader-weapon") as OptionButton
		if opt != null:
			for i in opt.item_count:
				if opt.get_item_metadata(i) == rec.weapon_id:
					opt.select(i)
					opt.item_selected.emit(i)
					break
		await process_frame
		_check(leader.get_equipped_weapon_id() == rec.weapon_id and int(f.stockpile.get(key, 0)) == before, key + " equipped from drawer")
	if bench_review:
		for key in ["wood_shields", "hide_wraps"]:
			await _choose_recipe(key)
			var craft := _bench_control("craft:" + key)
			if craft != null:
				await _bench_click(craft)
			await _bench_photo(key)
			var equip := _bench_control("equip:" + key)
			if equip != null and not equip.disabled:
				await _bench_click(equip)
			var recipe: Dictionary = Data.CRAFT_RECIPES[key]
			_check(leader.get_equipment_id(recipe.gear_field) == recipe.gear_id, "Direct equip " + key)
	var equipped := _bench_control("leader-weapon")
	if equipped != null:
		hud._drawer_scroll.ensure_control_visible(equipped)
	await _steps(44)
	await _clip_end("k1h-bench")
	hud.close_drawer()

func _ranged_lane(id: String, offhand := "NONE", fp := true, distance := 5.0, helm := "NONE", on_crosshair := false) -> void:
	state.physical_tiers.enabled = true
	if is_instance_valid(target._physical_body):
		_free_k1c_units([target])
		target = _spawn_k1c_warrior(Vector3.FORWARD * distance, 1, "UNARMED")
	_reset_lane(id, fp, distance)
	if on_crosshair:
		# The shoulder camera's centre ray is offset from the player's feet.
		target.global_position = pc._get_ground_mouse_pos(root.get_visible_rect().get_center())
		state.spatial_index.update_unit(target)
	target.equip_loadout("UNARMED", "NONE", {"equipped_offhand_id": offhand, "equipped_head_id": helm})
	target.set_physics_process(true)
	_check(state.physical_tiers.promote_now(state, target), "Tier A receiver for " + id)
	state.physical_tiers.enabled = false
	target.set_physics_process(false)
	pc.fp_pitch = -6.0
	pc.camera.current = true
	pc._update_camera(0.0)
	await _steps(32)


func _verify_k1i() -> void:
	legend.add_theme_font_size_override("font_size", 24)
	legend.position = Vector2(22, 88)
	var observer := Camera3D.new()
	root.add_child(observer)
	for row in [
		["bow", "HUNTING_BOW", "LMB"], ["bow-key", "HUNTING_BOW", "Key"],
		["quick", "DINO_TOOTH_JAVELIN", "F"], ["held", "DINO_TOOTH_JAVELIN", "MMB"],
		["slow", "DINO_TOOTH_JAVELIN", "MMB"], ["held-key", "FLINT_JAVELIN", "Key"], ["sling", "REINFORCED_SLING", "LMB"],
		["sling-key", "RAWHIDE_SLING", "Key"]]:
		await _ranged_player(observer, row[0], row[1], row[2])
	_check(state.ammo.spears == 0, "Four live throws exhaust the bundle")
	# Independent guard and deflection fixtures require an actual shaft in hand.
	state.reset_ammo()
	await _ranged_guard(observer)
	await _ranged_deflect(observer)
	await _ranged_npc(observer)
	await _ranged_glance(observer)
	await _ranged_controls()
	pc.camera.current = true
	root.remove_child(observer)
	observer.queue_free()
	state.physical_tiers.enabled = true


func _shot_button(button: String, down: bool) -> void:
	match button:
		"F": _key(prefs.get_keybind("javelin"), down)
		"Key": _key(prefs.get_keybind("held_shot"), down)
		"MMB": _mouse_btn(MOUSE_BUTTON_MIDDLE, down)
		_: _mouse_btn(MOUSE_BUTTON_LEFT, down)


func _ranged_player(observer: Camera3D, label: String, id: String, button: String) -> void:
	var before: int = state.ammo.stones if id.contains("SLING") else state.ammo.spears
	var clip := "k1i-" + label
	var bow := id == "HUNTING_BOW"
	var sling: bool = Data.WEAPON_DEFS[id].projectile_type == "SLING_STONE"
	var third := button == "Key"
	await _ranged_lane(id, "NONE", not third, 5.0, "NONE", third)
	if third:
		observer.current = true
		observer.fov = 52.0
		observer.global_position = site + Vector3(2.50, 1.83, 0.85)
		observer.look_at(site + Vector3(0, 1.21, -0.25))
	var body: Node3D = target._physical_body
	var hp: float = target.hp
	legend.text = "%s   /   %s" % [Data.WEAPON_DEFS[id].name, prefs.keybind_text("held_shot") if button == "Key" else button]
	await _clip_begin(clip)
	await _steps(12)
	_shot_button(button, true)
	await _steps(3)
	if bow:
		await _steps(30)
		_check(pc._bow_drawing and leader.bow_draw_ratio > 0.99 and hud._bow_tick.share >= 0.99 and hud._javelin_label.text.ends_with(prefs.keybind_text("held_shot") if third else "LMB"), label + " draw reaches HUD")
	elif button != "F":
		_check(pc.held_shot.active(), label + " begins")
		if sling:
			for i in 90:
				var v := Vector2.RIGHT.rotated(i * TAU / (19.0 if id == "REINFORCED_SLING" else 25.0)) * 16.0
				_mouse_move(v.x, v.y)
				await _steps(1)
				if i >= 30 and pc.held_shot.ready():
					break
		else:
			for i in 10:
				_mouse_move(0, 14)
				await _steps(1)
			await _steps(10)
			for i in (10 if label == "slow" else 5):
				_mouse_move(0, -12 if label == "slow" else -36)
				await _steps(1)
		_check(pc.held_shot.ready() and hud._bow_tick.share > 0.2, "%s release cue speed %.2f angle %.2f" % [label, pc.held_shot.speed, pc.held_shot.release_angle()])
	_check(target.hp == hp, label + " no premature impact")
	_shot_button(button, false)
	var launch := 0.0
	var origin := Vector3.ZERO
	var vector := Vector3.ZERO
	for i in 50:
		await _steps(1)
		if launch == 0.0 and state.projectiles_container.get_child_count() > 0:
			var shot: Node3D = state.projectiles_container.get_child(0)
			launch = shot.velocity.length()
			origin = shot.global_position - site
			vector = shot.velocity
		if target.hp < hp:
			break
	var remaining: int = state.ammo.stones if sling else state.ammo.spears
	_check(remaining == before - (0 if bow else 1), label + " ammunition charged once")
	print("RANGE ", label, " origin ", origin, " v ", vector, " receiver ", target.global_position-site)
	_check(target.hp < hp and body.hits_received == 1 and launch > 0.0, "%s %.1f m/s %s %.2f N s %.1f HP" % [label, launch, body.last_hit_bone, body.last_hit_impulse, hp - target.hp])
	if bow and target.hp < hp:
		var stuck: Node3D = target._embedded_projectiles._visuals.back()
		var local := stuck.transform
		var start := stuck.global_position
		await _steps(9)
		_check(stuck.get_parent() == body.parts[body._name_to_idx[body.last_hit_bone]] and stuck.transform.is_equal_approx(local) and start.distance_to(stuck.global_position) > 0.0001, label + " arrow follows the struck part")
	if label == "held":
		_check(launch > 30.0, "Brisk sweep launches above 30 m/s")
	if label == "slow":
		_check(launch > 8.0 and launch < 18.0, "A slower forward sweep launches a slower javelin")
	elif id in ["DINO_TOOTH_JAVELIN", "REINFORCED_SLING"]:
		_check(target.knocked_down, label + " crosses fall threshold")
	legend.text += "   /   %.1f m/s   /   %.1f HP lost" % [launch, hp - target.hp]
	await _steps(36)
	await _clip_end(clip)


func _ranged_guard(observer: Camera3D) -> void:
	await _ranged_lane("HUNTING_BOW", "WOOD_SHIELD", false)
	target._npc_guard_remaining = 3.0
	target._duel_guard_zone = "CENTER"
	observer.current = true
	observer.fov = 42.0
	observer.global_position = target.global_position + Vector3(1.9, 1.55, 1.65)
	observer.look_at(target.global_position + Vector3(0, 1.13, 0.26))
	await _steps(30)
	legend.text = "Raised wood shield   /   Arrow and javelin"
	await _clip_begin("k1i-shield")
	var hp: float = target.hp
	var shield: Node3D = target._projectile_shield()
	var sound := root.get_node("SoundManager")
	for kind in ["ARROW", "JAVELIN"]:
		if "--shield-audio" in OS.get_cmdline_user_args():
			sound.reset_telemetry()
		var mesh := shield.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var center := mesh.to_global(mesh.get_aabb().get_center())
		_shot_scene.spawn(leader, 0, center + Vector3.BACK * 2, center, 12.0, 30.0, kind)
		await _steps(18)
		if "--shield-audio" in OS.get_cmdline_user_args():
			var expected := "shield_impact_light" if kind == "ARROW" else "shield_impact_medium"
			_check(sound.get_cue_play_count(expected) == 1 and sound.get_cue_play_count("melee_hit") == 0, "Single shield cue " + expected)
		var stuck: Variant = target._embedded_projectiles
		_check(target.hp == hp and stuck != null and not stuck._visuals.is_empty() and stuck._visuals.back().get_parent() == shield, kind + " sticks to raised shield for zero damage")
	_check(target._physical_body.shield_blocks == 2, "Two physical shield impulses")
	await _steps(24)
	await _clip_end("k1i-shield")


func _ranged_deflect(observer: Camera3D) -> void:
	await _ranged_lane("GREAT_SPEAR", "NONE", false)
	_review_camera(observer, site, 1.8)
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	_mouse_btn(MOUSE_BUTTON_LEFT, true)
	await _steps(16)
	var hp: float = leader.hp
	legend.text = "Held spear   /   Arrow interception"
	await _clip_begin("k1i-parry")
	var blade: RefCounted = combat.solid
	var center: Vector3 = blade.world_grip[1].lerp(blade.world_tip[1], 0.62)
	await _steps(16)
	var arrow: Node3D = _shot_scene.spawn(target, 1, center + Vector3.RIGHT * 2, center, 12.0, 30.0, "ARROW")
	await _steps(6)
	_check(is_instance_valid(arrow) and arrow._bounced and leader.hp == hp, "Arrow crosses a live held shaft and deflects")
	await _steps(28)
	var miss: Node3D = _shot_scene.spawn(target, 1, center + Vector3.RIGHT * 2 + Vector3.UP, center + Vector3.UP, 12.0, 30.0, "ARROW")
	await _steps(6)
	_check(is_instance_valid(miss) and not miss._bounced, "Arrow one metre above the held shaft passes")
	_release_inputs()
	await _clip_end("k1i-parry")


func _ranged_npc(observer: Camera3D) -> void:
	await _ranged_lane("UNARMED", "NONE", false)
	target.equip_loadout("HUNTING_BOW", "NONE")
	_review_camera(observer, target.global_position + Vector3.BACK * 1.1, 1.2)
	var body: Node3D = target._physical_body
	var hp: float = target.hp
	legend.text = "Archer   /   Hit interrupts the draw"
	await _clip_begin("k1i-interrupt")
	target._ranged_aim_target = leader
	for i in 22:
		target._ranged_aim_remaining = 0.28 - i * 0.011
		await _steps(1)
	var chest: Vector3 = body.parts[body._i_chest].global_position
	_shot_scene.spawn(leader, 0, chest + Vector3.BACK * 2, chest, 8.0, 30.0, "ARROW")
	await _steps(22)
	_check(target.hp < hp and target._ranged_aim_remaining <= 0.0 and target._ranged_aim_target == null, "Tier A hit spoils NPC aim")
	await _clip_end("k1i-interrupt")

	# Hold aim error at zero to isolate ray travel and physical receiver coverage.
	for distance in [4.0, 7.0, 10.0, 12.0]:
		await _ranged_lane("UNARMED", "NONE", false, distance)
		target.equip_loadout("HUNTING_BOW", "NONE")
		var before: float = leader.hp
		target.attack_damage = 3.0
		_unit_combat_ai.execute_attack_on(target, leader)
		await _steps(36)
		_check(leader.hp < before, "Stationary archer shot lands at %.0f m" % distance)


func _ranged_glance(observer: Camera3D) -> void:
	await _ranged_lane("HUNTING_BOW", "NONE", false, 5.0, "BONE_HELM")
	observer.current = true
	observer.fov = 36.0
	observer.global_position = target.global_position + Vector3(1.60, 1.85, 1.30)
	observer.look_at(target.global_position + Vector3(0, 1.52, 0))
	legend.text = "Bone helm   /   Glancing arrow"
	await _clip_begin("k1i-helm")
	await _steps(18)
	var b: Node3D = target._physical_body
	var i: int = b._i_head
	var middle: Vector3 = b.parts[i].transform * b.anchor_child[i].lerp(b.tail_local[i], 0.5)
	var graze := middle + Vector3.RIGHT * (float(b.part_radius[i]) + 0.012) * 0.96
	var hp: float = target.hp
	var arrow: Node3D = _shot_scene.spawn(leader, 0, graze + Vector3.BACK * 0.32, graze, 12.0, 26.0, "ARROW")
	arrow.velocity = Vector3.FORWARD * 26.0 + Vector3.UP * arrow.gravity / 60.0
	arrow._physics_process(1.0 / 60.0)
	_check(arrow._bounced and target.hp == hp and b.hits_received == 0, "A shallow arrow glances off bone")
	await _steps(30)
	await _clip_end("k1i-helm")


func _ranged_controls() -> void:
	await _ranged_lane("BARBED_JAVELIN")
	var original: int = prefs.get_keybind("held_shot")
	prefs.set_keybind("held_shot", KEY_F4)
	_key(KEY_F4, true)
	await _steps(4)
	_check(pc.held_shot.active(), "Rebound held-shot key starts a draw")
	_key(KEY_F4, false)
	await _steps(3)
	_check(not pc.held_shot.active() and pc._javelin_cd == 0.0, "Empty release costs no throw")
	prefs.set_keybind("held_shot", original)
	_mouse_btn(MOUSE_BUTTON_MIDDLE, true)
	_mouse_move(0.0, 60.0)
	await _steps(6)
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	_mouse_btn(MOUSE_BUTTON_RIGHT, false)
	_mouse_btn(MOUSE_BUTTON_MIDDLE, false)
	await _steps(3)
	_check(not pc.held_shot.active() and state.projectiles_container.get_child_count() == 0 and state.ammo.spears == 4, "Cancel does not fire or charge")
	await _ranged_lane("LEAF_SLING")
	var hp: float = target.hp
	_mouse_btn(MOUSE_BUTTON_LEFT, true)
	for i in 15:
		var v := Vector2.RIGHT.rotated(i * TAU / 25.0) * 16.0
		_mouse_move(v.x, v.y)
		await _steps(1)
	_mouse_btn(MOUSE_BUTTON_LEFT, false)
	await _steps(2)
	var shot := state.projectiles_container.get_child(0) as Node3D if state.projectiles_container.get_child_count() else null
	_check(is_instance_valid(shot) and shot.velocity.normalized().dot(Vector3.FORWARD) < 0.6 and target.hp == hp, "Early sling release leaves the aiming line")


func _p2_photo(label: String) -> void:
	legend.text = label
	await RenderingServer.frame_post_draw
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			var path := arg.trim_prefix("--out-dir=").path_join(label + ".jpg")
			_check(root.get_texture().get_image().save_jpg(path, 0.94) == OK, "Capture " + label)


func _p2_angles(label: String) -> void:
	var observer := Camera3D.new()
	root.add_child(observer)
	observer.current = true
	observer.fov = 54
	var hand: Node3D = leader._skinned_trial._skeleton.get_node("Offhand")
	for angle in ["front", "side"]:
		var offset := Vector3(-0.24, 0.10, -1.15) if angle == "front" else Vector3(-1.05, 0.10, 0.38)
		observer.global_position = hand.global_position + offset
		observer.look_at(hand.global_position)
		await _steps(2)
		await _p2_photo(label + "-" + angle)
	pc.camera.current = true
	root.remove_child(observer)
	observer.queue_free()


func _verify_p2() -> void:
	for fp in [true, false]:
		var view := "fp" if fp else "tp"
		for side in 2:
			var label := view + ("-right" if side else "-left")
			var button := MOUSE_BUTTON_RIGHT if side else MOUSE_BUTTON_LEFT
			var sign_x := 1 if side else -1
			_reset_lane("UNARMED", fp, 2.6)
			await _steps(16)
			_mouse_btn(button, true)
			await _steps(18)
			var s: RefCounted = combat.solid
			var guard: Vector3 = s.tip_local[side]
			_check(guard.y > (-0.06 if fp else 0.12) and s.stroke_speed[side] < 0.01, label + " high, stationary guard")
			await _p2_photo(label + "-guard")
			for i in 5:
				_mouse_move(0, -18)
				await _steps(1)
			await _steps(12)
			var jab: Vector3 = s.tip_local[side]
			_check(guard.z - jab.z > 0.22 and absf(jab.y - guard.y) < 0.04, label + " direct 90 px jab")
			await _p2_photo(label + "-jab")
			for i in 5:
				_mouse_move(sign_x * 22, 18)
				await _steps(1)
			await _steps(12)
			var wind: Vector3 = s.tip_local[side]
			for i in 9:
				_mouse_move(-sign_x * 26, 0)
				await _steps(1)
			await _steps(12)
			var hook: Vector3 = s.tip_local[side]
			_check((wind.x - hook.x) * sign_x > 0.36 and wind.z - hook.z > 0.10, label + " hook arcs across and forward")
			await _p2_photo(label + "-hook")
			print("BOX ", label, " ", guard, " ", jab, " ", wind, " ", hook)
			_release_inputs()
		_reset_lane("STONE_SPEAR", fp, 3.2)
		leader.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id": "WOOD_SHIELD"})
		await _steps(18)
		await _p2_photo(view + "-rest")
		if not fp:
			await _p2_angles("rest")
		_mouse_btn(MOUSE_BUTTON_LEFT, true)
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		await _steps(18)
		await _p2_photo(view + "-shield")
		if not fp:
			await _p2_angles("shield")
		var guard_tip: Vector3 = combat.solid.tip_local[0]
		for i in 5:
			_mouse_move(0, 13)
			await _steps(1)
		await _steps(14)
		var start: Vector3 = combat.solid.tip_local[1]
		await _p2_photo(view + "-draw")
		for i in 7:
			_mouse_move(0, -21)
			await _steps(1)
		await _steps(14)
		var end: Vector3 = combat.solid.tip_local[1]
		print("POINT ", view, " ", start, " ", end)
		var travel := start - end
		_check(combat.solid.point_drive and not combat.solid.thrust_held and travel.z > 0.29
			and Vector2(travel.x, travel.y).length() < 0.11, view + " no-key thrust follows the shaft")
		_check(guard_tip.distance_to(combat.solid.tip_local[0]) < 0.01, view + " steady shield during thrust")
		if fp:
			_p2_grip(view)
		await _p2_photo(view + "-stab")
		if not fp:
			await _p2_angles("stab")
		_release_inputs()

		await _steps(3)
		_check(not combat.solid.point_drive, view + " release clears point guidance")
		await _p2_strike(fp, "STONE_SPEAR", 1.78, false)
		await _p2_strike(fp, "STONE_SPEAR", 2.65, false)
		await _p2_correction(fp, false)
		await _p2_correction(fp, true)
		await _p2_strike(fp, "UNARMED", 1.03 if fp else 0.71, false)
		await _p2_strike(fp, "UNARMED", 1.03 if fp else 0.71, true)


# Repeat the same off-axis approach using both arm bindings. The first
# drive must miss a reachable target. Only steering back should land it.
func _p2_correction(fp: bool, correct: bool) -> void:
	_reset_lane("STONE_SPEAR", fp, 1.78)
	await _steps(15)
	var hp: float = target.hp
	_key(KEY_O, true)
	_key(KEY_U, true)
	await _steps(12)
	for i in 6:
		_mouse_move(0, 12)
		await _steps(1)
	for i in 6:
		_mouse_move(36, 0)
		await _steps(1)
	await _steps(10)
	var label := "Steer %s correct=%s" % ["FP" if fp else "TP", correct]
	_check(combat.solid.two_handed and combat.solid.point_drive and target.hp == hp, label + " U/O draw clear")
	if correct:
		for i in 4:
			_mouse_move(-54, 0)
			await _steps(1)
	for i in 8:
		_mouse_move(0, -24)
		await _steps(1)
	await _steps(10)
	_check((target.hp < hp) == correct and combat.solid.point_drive, label + " free aim decides contact")
	_key(KEY_U, false)
	_key(KEY_O, false)
	await _steps(4)
	_check(not combat.solid.any_active() and not combat.solid.point_drive, label + " drop both grips")


func _p2_grip(label: String) -> void:
	var vm: Node = pc._fp_viewmodel
	var hand: Node3D = vm._left_pivot.get_meta("hand")
	var bar: Node3D = vm._offhand_mount.find_child("Grip", true, false)
	_check(hand.global_position.distance_to(bar.global_position) < 0.002
		and absf(hand.global_basis.x.normalized().dot(bar.global_basis.y.normalized())) > 0.99,
		label + " curled fingers align with wood shield handle")


func _p2_strike(fp: bool, id: String, distance: float, hook: bool) -> void:
	_reset_lane(id, fp, distance)
	await _steps(15)
	var hp: float = target.hp
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	await _steps(12)
	if id == "STONE_SPEAR" or hook:
		for i in 6:
			_mouse_move(18 if hook else 0, 0 if hook else 12)
			await _steps(1)
		await _steps(12)
	var label := "%s %s hook=%s at %.2f" % ["fp" if fp else "tp", id, hook, distance]
	_check(target.hp == hp, label + " no damage on draw")
	for i in 8:
		_mouse_move(-30 if hook else 0, 0 if hook else -24)
		await _steps(1)
	await _steps(10)
	_check((target.hp < hp) == (distance < 2.0) and combat.solid.max_penetration_m < 0.03,
		label + " physical reach and surface stop, damage %.2f" % (hp - target.hp))
	_release_inputs()


func _review_arms() -> void:
	legend.position = Vector2(22, 88)
	legend.add_theme_font_size_override("font_size", 24)
	if clip_only == "interrupts":
		await _recovery_inputs()
		return
	if clip_only == "walls":
		state.opening_cavern()._enter(leader, pc)
		await _steps(8)
		for id in ["STONE_SPEAR", "DINO_TOOTH_SPEAR", "WOODEN_CLUB", "GREAT_SPEAR", "WAR_CLUB", "OBSIDIAN_CLEAVER", "GLOOM_CLUB", "FLINT_DIRK", "DEEP_SHIV"]:
			await _arms_take(null, "wall-" + id.to_lower(), id)
		var side_view := Camera3D.new()
		root.add_child(side_view)
		await _arms_take(side_view, "wall-side")
		pc.camera.current = true
		root.remove_child(side_view)
		side_view.queue_free()
		return
	if clip_only in ["spears", "spear-pilot"]:
		for id in ["GREAT_SPEAR", "DINO_TOOTH_SPEAR", "CRUDE_SPEAR", "STONE_SPEAR", "ANIMAL_TOOTH_SPEAR"]:
			if clip_only == "spear-pilot" and id not in ["GREAT_SPEAR", "STONE_SPEAR"]:
				continue
			await _spear_take(id, false)
			await _spear_take(id, true)
		return
	if clip_only in ["swings", "swing-pilot", "swing-close"]:
		for id: String in WeaponGeometry.PARTS:
			if WeaponGeometry.spec_for(id).frame not in ["WAR_CLUB","WOODEN_CLUB","OBSIDIAN_CLEAVER","FLINT_DIRK","GLOOM_CLUB","DEEP_SHIV"]:
				continue
			if clip_only != "swings" and id not in ["WOODEN_CLUB", "WAR_CLUB", "FLINT_DIRK", "OBSIDIAN_CLEAVER"]:
				continue
			await _swing_take(id)
			if id == "FLINT_DIRK":
				await _swing_take(id, true)
		return
	if clip_only == "grips":
		for id in ["GREAT_SPEAR", "DINO_TOOTH_SPEAR", "STONE_SPEAR", "WOODEN_CLUB", "FLINT_DIRK", "OBSIDIAN_CLEAVER"]:
			await _grip_take(id)
		return
	var observer := Camera3D.new()
	root.add_child(observer)
	var alternate: bool = leader.body_variant == "braided"
	print("PROFILE ", leader.body_variant, " ", leader.skin_tone, " ", state.tribal_attire_for(leader))
	for action in (["fists", "shield", "spar"] if alternate else ["fists", "shield", "sweep", "thrust", "spar"]):
		await _arms_take(observer, action)
	await _mouse_boxing()
	if not before_arms:
		await _arms_interrupt()
	if not alternate:
		state.opening_cavern()._enter(leader, pc)
		await _steps(8)
		await _arms_take(observer, "wall")
		await _arms_take(observer, "wall-side")
	_release_inputs()
	pc.camera.current = true
	root.remove_child(observer)
	observer.queue_free()


func _spear_take(id: String, thrust: bool) -> void:
	var spec := WeaponGeometry.spec_for(id)
	var paired: bool = spec.frame == "GREAT_SPEAR"
	var action := id.to_lower() + ("-thrust" if thrust else "-swing")
	var distance := float(spec.tip_ahead_m) * 0.78 + (0.90 if thrust else 0.82)
	_reset_lane(id, true, distance)
	target.equip_loadout("UNARMED", "NONE")
	await _steps(10)
	legend.text = Data.WEAPON_DEFS[id].name + ("   /   Thrust" if thrust else "   /   Sweep")
	var vm: Node3D = pc._fp_viewmodel
	var hp: float = target.hp
	var end_hp := hp
	var hit := false
	var release := 66
	var gap := 0.0
	var jump := 0.0
	var near := INF
	var error := 0.0
	var down := 1.0
	var visible := true
	var last := {}
	var depth := 0.0
	var trace := "--trace-spears" in OS.get_cmdline_user_args()
	var last_hp := hp
	await _clip_begin("j31a-" + action)
	for tick in 104:
		if tick == 12:
			_mouse_btn(MOUSE_BUTTON_RIGHT, true)
			if paired:
				_mouse_btn(MOUSE_BUTTON_LEFT, true)
			if thrust:
				_key(KEY_T, true)
		if tick >= 22 and tick < 34:
			_mouse_move(0 if thrust else 6, 10 if thrust else -2)
		if tick == 38:
			_check(combat.solid.two_handed == paired and combat.solid.thrust_held == thrust, action + " correct inputs")
			_check(target.hp == hp, action + " no damage on draw")
		if tick >= 38 and tick < 62 and not hit:
			_mouse_move(0 if thrust else -20, -32 if thrust else 1)
		if tick == release:
			print("RELEASE ", action, " ", Engine.get_frames_drawn())
			end_hp = target.hp
			_release_inputs()
		await _steps(1)
		if trace and combat.solid == null:
			print("SPEAR ", action, " ", tick, " uninitialized hp=", target.hp, " camera=", Vector2(pc.cam_yaw, pc.fp_pitch), " wall=", vm._weapon_pose.wall_stop)
		elif trace:
			var arm = combat.solid
			print("SPEAR ", action, " ", tick, " held=", [arm.is_arm_active(0), arm.is_arm_active(1)],
				" paired=", arm.two_handed, " thrust=", arm.thrust_held, " ready=", arm.world_ready,
				" stroke=", arm.stroke_committed, " clear=", arm.stroke_clear, " hits=", arm.stroke_hit_ids,
				" speed=", arm.stroke_speed, " slide=", arm.grip_slide, " rock=", arm.stroke_closed_rock,
				" wall=", vm._weapon_pose.wall_stop, " tip=", arm.world_tip, " hp=", target.hp,
				" loss=", last_hp - target.hp, " part=", arm.last_part, " landing=", arm.last_landing,
				" target=", target.global_position, " attacker=", leader.global_position,
				" camera=", Vector2(pc.cam_yaw, pc.fp_pitch), " aim=", arm.aim_yaw, arm.aim_pitch, arm.thrust_depth)
			last_hp = target.hp
		if not hit and target.hp < hp:
			hit = true
			release = maxi(tick + 5, 44)
			print("CONTACT ", action, " ", Engine.get_frames_drawn(), " ", combat.solid.last_landing)
		var gear: Node3D = vm._spear_mount
		var axis := gear.global_basis.y.normalized()
		var rear: Node3D = vm._right_pivot.get_node("HandGrip")
		for side in (2 if paired else 1):
			var hand: Node3D = rear if side == 0 else vm._left_pivot.get_node("HandGrip")
			var pos := vm.to_local(hand.global_position)
			gap = maxf(gap, (hand.global_position - gear.global_position).slide(axis).length())
			gap = maxf(gap, hand.global_position.distance_to(rear.global_position + axis * (0.29 * side)))
			down = minf(down, hand.global_basis.y.normalized().dot(vm.global_basis.y))
			visible = visible and root.get_visible_rect().has_point(pc.camera.unproject_position(hand.global_position))
			near = minf(near, -pos.z)
			jump = maxf(jump, pos.distance_to(last.get(side, pos)))
			last[side] = pos
		if tick >= 22 and tick < release:
			var tip := gear.to_global(vm._weapon_pose.model_point)
			error = maxf(error, tip.distance_to(combat.solid.world_tip[1]))
			depth = maxf(depth, combat.solid.grip_slide)
	print("RETURN ", action, " peak ", jump, " gap ", gap, " near ", near, " down ", down, " tip ", error, " slide ", depth)
	_check(hit, action + " lands")
	_check(gap < 0.001 and down > 0.45, action + " palms down on shaft throughout")
	_check(visible and near > 0.12 and jump < 0.14, action + " wrists visible, clear and continuous")
	_check(error < 0.03, action + " physical tip alignment")
	if paired and thrust:
		_check(depth > 0.28, action + " full draw changes grip")
	_check(not combat.solid.any_active() and not vm._returning() and target.hp == end_hp, action + " settled and disarmed")
	await _clip_end("j31a-" + action)


func _swing_take(id: String, left := false) -> void:
	var spec := WeaponGeometry.spec_for(id)
	var heavy := WeaponGeometry.heavy_haft(id)
	var knife: bool = spec.frame in ["FLINT_DIRK", "DEEP_SHIV"]
	var cleaver: bool = spec.frame == "OBSIDIAN_CLEAVER"
	var action := id.to_lower() + ("-left" if left else "")
	var close := clip_only == "swing-close"
	var distance := (0.55 if close else 0.82) + float(spec.tip_ahead_m) * 0.78
	_reset_lane(id, true, distance)
	target.equip_loadout("UNARMED", "NONE")
	await _steps(10)
	legend.text = Data.WEAPON_DEFS[id].name + ("   /   Left" if left else "")
	var vm: Node = pc._fp_viewmodel
	var pose: RefCounted = vm._weapon_pose
	if pose == null:
		_check(false, id + " has no grip")
		return
	var hands: Array = [1, 0] if heavy or pose.pair else [1]
	var sockets := {}
	var last := {}
	var wrist_peak := 0.0
	var slip := 0.0
	var twist := 0.0
	var near := INF
	var hp: float = target.hp
	var end_hp := hp
	var hit := false
	var tip_err := 0.0
	var sign_x := -1.0 if left else 1.0
	var button := MOUSE_BUTTON_LEFT if left else MOUSE_BUTTON_RIGHT
	var release := 61
	await _clip_begin("j31a-" + action)
	for tick in 96:
		if tick == 12:
			_mouse_btn(button, true)
			if heavy:
				_mouse_btn(MOUSE_BUTTON_LEFT, true)
		if tick >= 21 and tick < 33 and not hit:
			_mouse_move(sign_x * (5.0 if heavy else 6.0), -5.0 if cleaver else -2.0)
		if tick == 37 and not close:
			_check(target.hp == hp, action + " no damage while raising and drawing")
		if tick >= 37 and tick < 57 and not hit:
			_mouse_move(-sign_x * (23.0 if knife else 20.0), 5.0 if cleaver else 1.0)
		if tick == release:
			print("RELEASE ", action, " ", Engine.get_frames_drawn())
			end_hp = target.hp
			_release_inputs()
		await _steps(1)
		if not hit and target.hp < hp:
			hit = true
			release = maxi(tick + 5, 42)
			print("CONTACT ", action, " ", Engine.get_frames_drawn(), " ", combat.solid.last_landing)
		for side: int in hands:
			var pivot: Node3D = vm._right_pivot if side == 1 else vm._left_pivot
			var hand: Node3D = pivot.get_node("HandGrip")
			var mount: Node3D = vm._offhand_mount if side == 0 and pose.pair else vm._spear_mount
			var socket := mount.global_transform.affine_inverse() * hand.global_transform
			var centre: Vector3 = vm.to_local(hand.global_position)
			near = minf(near, -centre.z)
			if tick == 0:
				sockets[side] = socket
				last[side] = centre
				var thumb := -hand.global_basis.x.normalized() if side == 1 else hand.global_basis.x.normalized()
				_check(thumb.dot(mount.global_basis.y.normalized()) > 0.999, "%s thumb toward head %d" % [action, side])
			var rest: Transform3D = sockets[side]
			slip = maxf(slip, socket.origin.distance_to(rest.origin))
			twist = maxf(twist, socket.basis.orthonormalized().get_rotation_quaternion().angle_to(rest.basis.orthonormalized().get_rotation_quaternion()))
			wrist_peak = maxf(wrist_peak, centre.distance_to(last[side]))
			last[side] = centre
			if tick >= 34 and tick < release and side == (0 if left else 1):
				var point: Vector3 = pivot.to_global(pose.point)
				if close and point.distance_to(combat.solid.world_tip[side]) > 0.025:
					print("LAG ", action, " ", tick, " ", vm.to_local(point), " physical ", vm.to_local(combat.solid.world_tip[side]))
				tip_err = maxf(tip_err, point.distance_to(combat.solid.world_tip[side]))
	print("RETURN ", action, " peak ", wrist_peak, " slip ", slip, " radians ", twist, " near ", near, " tip ", tip_err)
	_check(hit, action + " swing lands")
	_check(slip < 0.001 and twist < 0.003, action + " both position and rotation stay seated")
	_check(near > 0.12 and wrist_peak < 0.14, action + " hand stays clear and continuous")
	_check(tip_err < 0.03, action + " head follows physical contact")
	_check(not combat.solid.any_active() and not vm._returning() and target.hp == end_hp, action + " release disarms contact and settles")
	await _clip_end("j31a-" + action)


func _grip_take(id: String) -> void:
	var spec := WeaponGeometry.spec_for(id)
	var long_spear: bool = spec.frame == "GREAT_SPEAR"
	var paired := long_spear or id == "OBSIDIAN_CLEAVER" or id == "FLINT_DIRK"
	var action := id.to_lower()
	_reset_lane(id, true, 2.6)
	if id == "STONE_SPEAR":
		leader.equip_loadout(id, "NONE", {"equipped_offhand_id": "WOOD_SHIELD"})
	await _steps(12)
	legend.text = Data.WEAPON_DEFS[id].name
	var vm: Node = pc._fp_viewmodel
	_check(vm._built_weapon_id == id, "Equipped " + id)
	await _clip_begin("j31a-" + action)
	var gap := 0.0
	var clearance := INF
	var tip_error := 0.0
	var last := _hand_pos(1)
	var jump := 0.0
	for tick in 104:
		if tick == 20:
			if paired:
				_mouse_btn(MOUSE_BUTTON_LEFT, true)
			_mouse_btn(MOUSE_BUTTON_RIGHT, true)
			if long_spear:
				_key(KEY_T, true)
		if tick >= 24 and tick < 36:
			_mouse_move(0 if long_spear else 7, 16 if long_spear else 0)
		if tick >= 40 and tick < 54:
			_mouse_move(0 if long_spear else -16, -24 if long_spear else 0)
		if tick == 60:
			print("RELEASE ", action, " ", Engine.get_frames_drawn())
			_release_inputs()
		await _steps(1)
		var now := _hand_pos(1)
		if tick >= 60:
			jump = maxf(jump, last.distance_to(now))
		last = now
		if not before_arms:
			for side in (2 if paired else 1):
				var pivot: Node3D = vm._right_pivot if side == 0 else vm._left_pivot
				var gear: Node3D = vm._offhand_mount if side == 1 and id == "FLINT_DIRK" else vm._spear_mount
				var axis := gear.global_basis.y.normalized()
				var palm: Node3D = pivot.get_node("HandGrip")
				gap = maxf(gap, (palm.global_position - gear.global_position).slide(axis).length())
				var arm: Node3D = pivot.get_node("Forearm")
				for y in [0.125, 0.075, 0.0, -0.125]:
					var radial := (arm.to_global(Vector3(0, y, 0)) - gear.global_position).slide(axis).length()
					clearance = minf(clearance, radial - (0.035 if y > 0.10 else 0.06) - 0.025)
			if long_spear:
				if tick >= 20 + ceili(vm._weapon_pose.TAKE_UP * 60.0) and tick < 60:
					var point: Vector3 = vm._spear_mount.to_global(vm._weapon_pose.model_point)
					tip_error = maxf(tip_error, point.distance_to(combat.solid.world_tip[1]))
				var rear: Node3D = vm._right_pivot.get_node("HandGrip")
				var front: Node3D = vm._left_pivot.get_node("HandGrip")
				gap = maxf(gap, absf(rear.global_position.distance_to(front.global_position) - 0.29))
	print("RETURN ", action, " peak ", jump)
	if not before_arms:
		if long_spear:
			_check(tip_error < 0.03, "%s thrust tip tracks contact (%.4f m)" % [id, tip_error])
		_check(gap < 0.002, "%s centred grip throughout (%.4f m)" % [id, gap])
		_check(clearance > 0.0, "%s forearm clearance (%.4f m)" % [id, clearance])
		_check(not combat.solid.any_active(), id + " grip at rest has no contact")
	await _clip_end("j31a-" + action)


func _recovery_inputs() -> void:
	var rig = leader._skinned_trial
	var drive = pc._physical_chief
	for key in [KEY_Q, KEY_E, KEY_X, KEY_N]:
		_reset_lane("UNARMED", false, 5.0)
		var foe: CharacterBody3D
		if key in [KEY_Q, KEY_E]:
			foe = _spawn_k1c_warrior(Vector3.FORWARD * 0.87, 1, "WAR_CLUB", "NONE", 2, true)
			foe.move_speed = 0.0
			foe.rotation.y = PI
			foe._attack_cd = 20.0
			foe._tactical_think_cd = 20.0
			foe._scan_enemy = leader
			state.physical_tiers.promote_now(state, foe)
		await _steps(36)
		var side := int(key != KEY_Q)
		var button := MOUSE_BUTTON_LEFT if side == 0 else MOUSE_BUTTON_RIGHT
		_mouse_btn(button, true)
		await _steps(6)
		_mouse_btn(button, false)
		await _steps(3)
		var label := OS.get_keycode_string(key)
		_check(not rig._release_rotations[side].is_empty() and rig._return_age[side] < 0.28, label + " inside arm return")
		_key(key, true)
		await _steps(3)
		hud._sync_leader_action_hint()
		print(label, " HUD ", hud._blessing_label.text)
		if key in [KEY_Q, KEY_E]:
			_check(drive.holding(side) and rig._release_rotations[side].is_empty(), label + " grab owns arm")
		else:
			var started: bool = drive.kicking() if key == KEY_X else pc._blessing_cd > 0.0 and Data.FAITH_ENABLED
			_check(started and not rig._release_rotations[side].is_empty(), label + " leaves third-person arm return intact")
		_key(key, false)
		await _steps(40)
		if foe != null:
			_free_k1c_units([foe])
	for node in state.world_node.player_nodes():
		if node.get_meta("player_node_id") != "pn:0":
			continue
		_reset_lane("STONE_SPEAR", false, 8.0, "NONE", 1, 0.0, node.global_position + Vector3.BACK * 1.18)
		await _steps(8)
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		await _steps(3)
		_release_inputs()
		await _steps(3)
		_check(not rig._release_rotations[1].is_empty(), "Tree swing inside arm return")
		var hits := Gathering.hits_left(state, "pn:0")
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		for i in 36:
			_mouse_move(14.0 if i < 12 else -28.0)
			await _steps(1)
			if i == 1:
				_check(combat.solid.is_arm_active(1) and rig._return_age[1] == 0.0, "Gathering swing takes over")
			if Gathering.hits_left(state, "pn:0") < hits:
				break
		_check(Gathering.hits_left(state, "pn:0") == hits - 3, "Gathering re-grip harvests once")
		_release_inputs()
		break


func _wall_clipped(vm) -> bool:
	var cave: Node = state.opening_cavern()
	for mount: Node3D in [vm._spear_mount, vm._offhand_mount] if vm._weapon_pose.pair else [vm._spear_mount]:
		var tip := mount.to_global(vm._weapon_pose.model_point)
		if not cave.rock_hit(pc.camera.global_position, tip).is_empty():
			return true
	return false


func _arms_take(observer: Camera3D, action: String, weapon := "STONE_SPEAR") -> void:
	var wall := action.begins_with("wall")
	var fp := action not in ["spar", "wall-side"]
	var fists := action == "fists"
	var shield := action == "shield"
	var thrust := wall or action == "thrust"
	var paired := action in ["thrust", "spar"] or weapon in ["GREAT_SPEAR", "DINO_TOOTH_SPEAR", "WAR_CLUB", "OBSIDIAN_CLEAVER"]
	var clip := "j31a-" + action
	pc.camera.current = true
	if wall:
		var x := 1.60 if fp else -1.60
		if weapon == "DINO_TOOTH_SPEAR":
			x = 1.20
		var anchor := Hollow.ORIGIN + Vector3(x, Hollow.floor_y(Vector2(x, 58.0)), 58.0)
		_reset_lane(weapon, fp, 4.0, "NONE", 1, -90.0 if fp else 90.0, anchor)
		target.global_position = anchor + Vector3.LEFT * (3.0 if fp else -3.0)
		state.spatial_index.update_unit(target)
		if not fp:
			observer.current = true
			observer.global_position = anchor + Vector3(0.4, 1.6, 2.6)
			observer.look_at(anchor + Vector3(-0.25, 1.1, 0))
	else:
		_reset_lane("UNARMED" if fists else "STONE_SPEAR", fp, 1.0 if fists else (1.38 if fp else 1.48))
		if shield:
			leader.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id": "WOOD_SHIELD"})
		if not fp:
			_review_camera(observer, site, 1.48)
	await _steps(18)
	legend.text = "%s   /   %s" % [leader.body_variant.capitalize(), action.capitalize()]
	await _clip_begin(clip)
	await _steps(16)
	var vm: Node = pc._fp_viewmodel
	var check_wall := wall and fp and not before_arms
	var clipped := check_wall and _wall_clipped(vm)
	var hp: float = target.hp
	var gap := 0.0
	if paired or shield:
		_mouse_btn(MOUSE_BUTTON_LEFT, true)
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	await _steps(2 if wall else 6)
	if thrust:
		_key(KEY_T, true)
	for i in (0 if wall else 12):
		_mouse_move(0 if thrust else 14, 12 if thrust else 0)
		await _steps(1)
		if action == "thrust" and not before_arms:
			gap = maxf(gap, _shaft_gap())
	if not wall:
		await _steps(5)
	for i in 26:
		_mouse_move(0 if thrust else -24, -34 if thrust else 0)
		await _steps(1)
		if action == "thrust" and not before_arms:
			gap = maxf(gap, _shaft_gap())
		clipped = clipped or (check_wall and _wall_clipped(vm))
		if target.hp < hp or combat.solid.wall_stop_count > 0:
			break
	# The heavy heads can hit rock during take-up. Sample tracking once
	# both hands have reached the stopped handle.
	for i in (14 if wall and weapon in ["WAR_CLUB", "OBSIDIAN_CLEAVER"] else 4):
		await _steps(1)
		clipped = clipped or (check_wall and _wall_clipped(vm))
	var last := _hand_pos(1)
	var at_release: float = target.hp
	var previous_tip := Vector3.ZERO
	var tip_step := 0.0
	if fp and not fists and not before_arms:
		previous_tip = vm._spear_mount.to_global(vm._weapon_pose.model_point)
		var error := previous_tip.distance_to(combat.solid.world_tip[1])
		if wall:
			print("SPLITSTONE world ", combat.solid.world_tip[1] - Hollow.ORIGIN, " visible ", previous_tip - Hollow.ORIGIN,
				" camera ", pc.camera.global_position - Hollow.ORIGIN, " stop ", combat.solid.last_stop_point - Hollow.ORIGIN)
		_check(error < 0.03, "%s tip tracks physical stop within 3 cm (%.3f m)" % [action, error])
	if not wall:
		_check(at_release < hp, action + " sparring strike lands")
	print("RELEASE ", action, " ", Engine.get_frames_drawn(), " dmg ", hp - at_release, " stops ", combat.solid.wall_stop_count)
	_mouse_btn(MOUSE_BUTTON_RIGHT, false)
	if not shield:
		_release_inputs()
	_check(not combat.solid.is_arm_active(1), action + " right contact ends on release")
	var jump := 0.0
	for i in 36:
		await _steps(1)
		var now := _hand_pos(1)
		if action == "thrust" and not before_arms:
			gap = maxf(gap, _shaft_gap())
		if last.distance_to(now) > 0.075 and fp:
			print("RETURN STEP ", action, " tick ", i, " from ", last, " to ", now)
		jump = maxf(jump, last.distance_to(now))
		last = now
		if fp and not fists and not before_arms:
			var tip: Vector3 = vm._spear_mount.to_global(vm._weapon_pose.model_point)
			tip_step = maxf(tip_step, tip.distance_to(previous_tip))
			previous_tip = tip
			clipped = clipped or (check_wall and _wall_clipped(vm))
		if not before_arms and fp and i == 4:
			_check(vm._returning(), action + " visible recovery continues after contact ends")
		if i == 14 and shield:
			_check(combat.solid.is_arm_active(0), "Shield remains live during recovery")
			_release_inputs()
	print("RETURN ", action, " peak ", jump, " tip step ", tip_step)
	if not before_arms:
		_check(jump < (0.075 if fp else 0.16), action + " smooth release")
		if fp:
			_check(not vm._returning(), action + " returns fully to rest")
			_check(not clipped and tip_step < 0.18, action + " no tip snap or cave penetration")
	if action == "thrust" and not before_arms:
		_check(gap < 0.002 and _shaft_gap() < 0.002, "Both palms remain on the shaft through thrust, return and rest (peak %.4f m)" % gap)
	_check(target.hp == at_release, action + " recovery deals no damage")
	if wall:
		_check(combat.solid.wall_stop_count > 0, action + " stopped on Splitstone")
	await _steps(15)
	await _clip_end(clip)


func _shaft_gap(spacing := 0.176) -> float:
	var vm: Node = pc._fp_viewmodel
	var shaft: Node3D = vm._spear_mount
	var axis := shaft.global_basis.y.normalized()
	var rear: Node3D = vm._right_pivot.get_node("HandGrip")
	var front: Node3D = vm._left_pivot.get_node("HandGrip")
	var gap := (rear.global_position - shaft.global_position).slide(axis).length()
	return maxf(gap, front.global_position.distance_to(rear.global_position + axis * spacing))


func _mouse_boxing() -> void:
	pc.camera.current = true
	_reset_lane("UNARMED", true, 2.4)
	await _steps(18)
	var yaw: float = pc.cam_yaw
	var pitch: float = pc.fp_pitch
	legend.text = "RMB   /   Guard"
	await _clip_begin("j31a-boxing")
	await _steps(16)
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	await _steps(20)
	var guard := _hand_pos(1)
	if not before_arms:
		_check(combat.solid.stroke_speed[1] < 0.01 and not combat.solid.stroke_committed[1], "Holding a fist still does not punch")
	legend.text = "RMB   /   Push"
	for i in 12:
		_mouse_move(-3, -14)
		await _steps(1)
	await _steps(10)
	var jab := _hand_pos(1)
	legend.text = "RMB   /   Pull back"
	for i in 12:
		_mouse_move(3, 14)
		await _steps(1)
	await _steps(10)
	var back := _hand_pos(1)
	if not before_arms:
		_check(guard.z - jab.z > 0.20 and back.distance_to(guard) < 0.045, "Mouse drives and retracts the right jab %.3f m" % (guard.z - jab.z))
	_mouse_btn(MOUSE_BUTTON_RIGHT, false)
	legend.text = "LMB   /   Draw left"
	_mouse_btn(MOUSE_BUTTON_LEFT, true)
	await _steps(10)
	for i in 8:
		_mouse_move(-14, 0)
		await _steps(1)
	await _steps(8)
	var wind := _hand_pos(0)
	legend.text = "LMB   /   Hook across"
	for i in 15:
		_mouse_move(20, -2)
		await _steps(1)
	await _steps(5)
	var last := _hand_pos(0)
	if not before_arms:
		_check(last.x - wind.x > 0.32 and last.z < wind.z - 0.1, "Left hook reaches across from chamber")
		_check(is_equal_approx(pc.cam_yaw, yaw) and is_equal_approx(pc.fp_pitch, pitch), "Punch drag holds both camera axes")
	print("RELEASE boxing ", Engine.get_frames_drawn())
	_release_inputs()
	legend.text = "Release"
	var peak := 0.0
	for i in 52:
		await _steps(1)
		var now := _hand_pos(0)
		peak = maxf(peak, now.distance_to(last))
		last = now
	print("RETURN boxing peak ", peak)
	_check(combat.solid != null and not combat.solid.any_active(), "Both fists released")
	await _clip_end("j31a-boxing")


func _arms_interrupt() -> void:
	_reset_lane("UNARMED", true, 2.6)
	var vm: Node = pc._fp_viewmodel
	await _steps(10)
	var skin: Color = vm._right_pivot.get_node("Forearm").material_override.albedo_color
	_check(leader._skinned_trial.arm_skin.is_equal_approx(skin), "Visible skin matches the world rig")
	_check(is_equal_approx(vm._girth, 0.92 if leader.body_variant == "braided" else 1.0), "Creator body sets arm girth")
	var saved: int = prefs.get_keybind("arm_right")
	prefs.set_keybind("arm_right", KEY_F4)
	_key(KEY_F4, true)
	await _steps(4)
	_key(KEY_F4, false)
	await _steps(5)
	_check(vm._returning() and not combat.solid.is_arm_active(1), "Rebound arm release ends contact while hand returns")
	_key(KEY_F4, true)
	await _steps(2)
	_check(combat.solid.is_arm_active(1) and vm._return_age[1] == 0.0, "Fresh input takes control before recovery ends")
	_key(KEY_F4, false)
	prefs.set_keybind("arm_right", saved)
	_reset_lane("UNARMED", true, 1.0)
	await _steps(12)
	var hp: float = target.hp
	_mouse_btn(MOUSE_BUTTON_LEFT, true)
	await _steps(12)
	_check(target.hp == hp, "Guard alone does no damage within jab range")
	for i in 10:
		_mouse_move(0, -18)
		await _steps(1)
	await _steps(5)
	_check(target.hp < hp, "Straight LMB mouse push lands a jab without T")
	_release_inputs()
	_reset_lane("STONE_SPEAR", true, 2.6, "NONE")
	await _steps(5)
	var trim: Color = vm._right_pivot.get_node("WristCuff").material_override.albedo_color
	_check(trim.is_equal_approx(Data.TRIBAL_ATTIRES[state.tribal_attire_for(leader)].tunic), "Binding uses creator attire")
	# Human releases rarely arrive on the same tick. Check both orders.
	for first in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_mouse_btn(MOUSE_BUTTON_LEFT, true)
		_mouse_btn(MOUSE_BUTTON_RIGHT, true)
		_key(KEY_T, true)
		await _steps(6)
		_mouse_btn(first, false)
		await _steps(3)
		var gap := _shaft_gap()
		_release_inputs()
		await _steps(20)
		_check(gap < 0.002 and _shaft_gap() < 0.002 and not combat.solid.any_active(), "Spear stays seated on staggered release, first button %s" % first)
	_mouse_btn(MOUSE_BUTTON_RIGHT, true)
	_mouse_move(15, 0)
	await _steps(3)
	_check(not vm._paired_spear and not combat.solid.is_arm_active(0), "New solo drag frees the offhand")
	_release_inputs()
	for id in ["GREAT_SPEAR", "DINO_TOOTH_SPEAR"]:
		_reset_lane(id, true, 3.0)
		await _steps(10)
		for first in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			var peak := 0.0
			var gap := 0.0
			var last := _hand_pos(1)
			_mouse_btn(MOUSE_BUTTON_RIGHT, true)
			_mouse_btn(MOUSE_BUTTON_LEFT, true)
			_key(KEY_T, true)
			for tick in 50:
				if tick < 14:
					_mouse_move(0, 10)
				if tick == 20:
					_mouse_btn(first, false)
				if tick == 26:
					_release_inputs()
				await _steps(1)
				var now := _hand_pos(1)
				peak = maxf(peak, now.distance_to(last))
				gap = maxf(gap, _shaft_gap(0.29))
				last = now
			_check(peak < 0.14 and gap < 0.001 and not vm._returning(), "%s staggered release %d seated throughout, peak %.4f" % [id, first, peak])
