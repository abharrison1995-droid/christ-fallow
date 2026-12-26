extends SceneTree
## Job 15b. Run through run-case.ps1 with isolated application data. Saves rendered poses to --out-dir.

const Harness = preload("res://scripts/tools/verify_harness.gd")
const Data = preload("res://scripts/core/game_data.gd")
const Layout = preload("res://scripts/systems/opening_cavern_layout.gd")
var Interior: Script
var Tactical: Script
var Projectile: Script

var game: Node
var pc: Node
var leader: CharacterBody3D
var scene: Node
var out_dir := ""
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not Harness.isolated_user_data():
		push_error("Use run-case.ps1 with isolated application data.")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			out_dir = arg.trim_prefix("--out-dir=")
	seed(17394)
	game = root.get_node("GameState")
	Interior = load("res://scripts/systems/cave_interior_common.gd")
	Tactical = load("res://scripts/entities/tactical_combat.gd")
	Projectile = load("res://scripts/entities/projectile_3d.gd")
	if await _mount(false):
		var site := _open_ground()
		if _check(site.is_finite(), "The dev fixture has open ground for both views"):
			await _player(site, false, "valley")
			await _player(site, true, "valley")
			await _check_rebind(site)
			await _npc(site, "valley")
			_valley_bounds(site)
		await _unmount()
	if await _mount(true):
		var site := _cave_point(Vector2(-4.0, 47.0))
		await _player(site, false, "waking-hollow")
		await _player(site, true, "waking-hollow")
		await _npc(_cave_point(Vector2(-4.0, 42.5)), "waking-hollow")
		_cave_bounds()
		await _unmount()
	if failures == 0:
		print("COMBAT MOBILITY VERIFICATION PASSED (%d checks)" % checks)
	else:
		push_error("COMBAT MOBILITY VERIFICATION FAILED (%d of %d failed)" % [failures, checks])
	quit(0 if failures == 0 else 1)


func _mount(cave: bool) -> bool:
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var started: bool = game.start_new_campaign("Ada", "Mobility QA", Data.Lineage.CRAG_BORN,
		"crown_ridges", false, 17394, cave)
	if not _check(started, "The campaign starts with the requested awakening"):
		return false
	pc = game.player_controller
	leader = game.get_faction_leader(0)
	game.set_diplomatic_state(0, 1, Data.DiplomaticState.AT_WAR)
	game.colony_simulation.auto_hysteresis = false
	if cave:
		await _frames(2)
		_press(root.get_node("Preferences").get_keybind("interact"))
		await _frames(4)
		_press(KEY_ENTER)
		await _frames(2)
	return _check(is_instance_valid(leader) and (game.opening_cavern().is_active() == cave),
		"The Chieftain is ready in the requested environment")


func _unmount() -> void:
	game.end_campaign()
	root.remove_child(scene)
	scene.queue_free()
	await process_frame


func _player(site: Vector3, first_person: bool, location: String) -> void:
	var view := "fp" if first_person else "tp"
	var label := location + "-" + view
	_place(leader, site)
	pc.reset_cooldowns()
	leader.equip_loadout("GREAT_SPEAR", "NONE")
	if pc.is_first_person != first_person:
		_press(KEY_Z)
	_check(pc.is_first_person == first_person, label + " uses the requested Z view")
	pc.cam_yaw = 0.0
	pc.fp_pitch = 0.0
	pc.cam_pitch = 14.0
	pc.target_cam_distance = 4.8
	leader.rotation.y = 0.0
	await _frames(5)

	var foe := _spawn(1, site + Vector3(2.8, 0.0, -5.0), "HUNTING_BOW", false)
	var hp: float = leader.hp
	var roll_key: Key = root.get_node("Preferences").get_keybind("roll")
	var origin := leader.global_position
	_press(roll_key)
	_check(pc.is_dodge_evading() and is_equal_approx(pc._dash_cd, 2.0) and pc.get_stamina() <= 74.0,
		label + " C starts the dodge and charges stamina and cooldown")
	leader.take_damage(7.0, foe, 1)
	_check(leader.hp == hp, label + " the evasion window avoids damage")
	var aim: Vector3 = leader.projectile_aim_point()
	var shot: Node3D = Projectile.spawn(foe, 1, aim + Vector3.FORWARD * 4.0, aim, 17.0, 41.0)
	await _frames(12)
	_check(is_instance_valid(shot) and shot.global_position.z > aim.z and leader.hp == hp,
		label + " an arrow passes through the evasion window")
	if is_instance_valid(shot):
		shot.queue_free()
	if first_person:
		_check(pc.camera.global_position.y - leader.global_position.y < leader.get_eye_height() - 0.3
			and absf(pc.camera.global_rotation.z) > 0.04, label + " rolls the eye line and tucks the viewmodel")
	else:
		_check(leader._skinned_trial._current_clip == &"village/Roll", label + " plays the authored Roll clip")
	if first_person:
		var prefs: Node = root.get_node("Preferences")
		prefs.set_value("reduced_motion", true)
		pc._update_camera(0.0)
		_check(absf(pc.camera.global_rotation.z) < 0.02, label + " Reduced Motion keeps the horizon level")
		prefs.set_value("reduced_motion", false)
	var stamina: float = pc.get_stamina()
	_press(roll_key)
	_check(is_equal_approx(stamina, pc.get_stamina()), label + " cooldown blocks roll spam")
	await _frames(14)
	game.hud_controller._sync_leader_action_hint()
	_check(leader.global_position.distance_to(origin) > 2.0 and not pc.is_dodge_evading()
		and "Roll 1." in game.hud_controller._mobility_label.text, label + " moves and displays the cooldown after recovery")
	leader.take_damage(4.0, foe, 1)
	_check(leader.hp < hp, label + " takes damage again during cooldown")
	leader._knockback_vel = Vector3.ZERO
	leader._stagger_remaining = 0.0
	leader._stun_remaining = 0.0
	await _frames(102)
	_press(roll_key)
	_check(pc.is_dodge_evading(), label + " can roll again after cooldown")
	await _frames(12)
	if not first_person:
		pc.cam_yaw = 28.0
		pc._update_camera(0.0)
	await _capture(label + "-roll")
	await _frames(16)
	_place(leader, site)
	_place(foe, site + Vector3(0.0, 0.0, -1.95))
	pc.cam_yaw = 0.0
	leader.rotation.y = 0.0
	await _frames(4)

	var jump_key: Key = root.get_node("Preferences").get_keybind("jump")
	_press(jump_key)
	_check(pc._foot_jumps == 1 and not pc.is_airborne(), label + " jumps on foot while mounted flight stays off")
	await _frames(13)
	var first_height := leader.global_position.y
	_check(first_height > site.y + 0.55 and leader._skinned_trial._current_clip == &"village/Jump",
		label + " gains height and plays Jump")
	_press(jump_key)
	var second_impulse := leader.velocity.y
	_press(jump_key)
	_check(pc._foot_jumps == 2 and is_equal_approx(leader.velocity.y, second_impulse), label + " grants one air jump")
	await _frames(13)
	_check(leader.global_position.y > first_height + 0.45 and leader._skinned_trial._current_clip == &"village/DoubleJump",
		label + " gains a second rise and plays DoubleJump")
	await _capture(label + "-double-jump")
	hp = foe.hp
	_mouse_attack()
	_check(pc._chieftain_combat.aerial, label + " mouse release commits the airborne sweep")
	await _frames(11)
	_check(leader._skinned_trial._current_clip == &"village/AirAttack", label + " plays AirAttack")
	await _capture(label + "-plunge")
	await _frames(32)
	_check(foe.hp < hp, label + " the downward sweep hits the lower target")
	_check(pc._foot_jumps == 0 and leader.is_on_floor() and not pc._chieftain_combat.active(),
		label + " landing resets air jumps and melee recovers")
	foe.queue_free()
	await process_frame


func _check_rebind(site: Vector3) -> void:
	var prefs: Node = root.get_node("Preferences")
	_place(leader, site)
	pc.reset_cooldowns()
	prefs.set_keybind("jump", KEY_C)
	await _frames(3)
	game.hud_controller._sync_leader_action_hint()
	_check("[Space] Roll" in game.hud_controller._mobility_label.text and "[C] Jump" in game.hud_controller._mobility_label.text,
		"The HUD shows the swapped on-foot bindings")
	_press(KEY_C)
	_check(pc._foot_jumps == 1 and pc._dash_timer == 0.0, "C jumps on foot after swapping the keys")
	await _frames(40)
	_press(KEY_SPACE)
	_check(pc.is_dodge_evading(), "Space starts the roll after swapping the keys")
	prefs.set_keybind("jump", KEY_SPACE)
	await _frames(28)


func _npc(site: Vector3, location: String) -> void:
	var cave: bool = game.opening_cavern().is_active()
	_place(leader, site + Vector3(4.4, 0, 2.3))
	pc.set_first_person(false)
	pc.cam_yaw = 46.0
	pc.target_cam_distance = 7.6
	var fighter := _spawn(0, site, "STONE_SPEAR", true)
	var foe := _spawn(1, site + Vector3(0.0, 0.0, -3.7), "HUNTING_BOW", false)
	if cave:
		fighter.set_meta("opening_follower", true)
	fighter.squad_order = Data.SquadOrder.FOLLOW if cave else Data.SquadOrder.CHARGE
	fighter._npc_jump_cd = 2.0
	var hp: float = foe.hp
	# Let the real archer tell last across several decision ticks, without a shot moving the test target.
	foe._ranged_aim_target = fighter
	foe._ranged_aim_remaining = 0.18
	var origin := fighter.global_position
	await _frames(12)
	_check(fighter._npc_roll_remaining > 0.0 and fighter._npc_roll_cd > 1.5
		and fighter._skinned_trial._current_clip == &"village/Roll", location + " NPC reacts to a ranged tell with a visible roll")
	await _capture(location + "-npc-roll")
	await _frames(22)
	_check(fighter.global_position.distance_to(origin) > 1.0
		and fighter._npc_roll_remaining == 0.0 and fighter._npc_roll_cd > 0.0,
		location + " NPC roll moves while an ongoing tell cannot bypass cooldown")

	foe._ranged_aim_target = null
	foe._ranged_aim_remaining = 0.0
	_place(fighter, site)
	fighter._npc_jump_cd = 0.0
	fighter._attack_cd = 0.0
	_place(foe, site + Vector3(0.0, 0.0, -3.9))
	var highest := fighter.global_position.y
	var saw_first := false
	var saw_second := false
	var saw_attack := false
	var stayed_in_bounds := true
	for i in 83:
		await physics_frame
		highest = maxf(highest, fighter.global_position.y)
		saw_first = saw_first or fighter._npc_jumps == 1
		if fighter._npc_jumps == 2 and not saw_second:
			saw_second = true
			await _capture(location + "-npc-double-jump")
		if fighter._npc_air_attack_age > 0.10 and not saw_attack:
			saw_attack = true
			await _capture(location + "-npc-plunge")
		stayed_in_bounds = stayed_in_bounds and (game.opening_cavern().is_valid_saved_actor_position(fighter.global_position)
			if cave else Interior.world_position_is_safe(fighter.global_position))
	_check(saw_first and saw_second and highest > site.y + 1.0, location + " NPC takes off and air jumps to close on an archer")
	_check(saw_attack and foe.hp < hp, location + " NPC uses the airborne strike and deals damage")
	_check(stayed_in_bounds and fighter._npc_jumps == 0 and fighter._npc_jump_cd > 0.0,
		location + " NPC stays in bounds, lands, and retains its jump cooldown")
	fighter.queue_free()
	foe.queue_free()
	await process_frame


func _valley_bounds(site: Vector3) -> void:
	var fighter := _spawn(0, site, "STONE_SPEAR", false)
	var nav: RefCounted = game.get_overhaul_navigation()
	var edge: float = game.valley_layout.unit_half_extent
	_check(not Tactical.mobility_destination_is_clear(fighter, Vector3(edge + 10.0, site.y, edge)),
		"The valley mobility path rejects points beyond walkable navigation")
	var water := Vector3.INF
	var steep := Vector3.INF
	for x in range(-320, 321, 4):
		for z in range(-320, 321, 4):
			var at := Vector3(x, 0, z)
			var flags: int = nav.terrain_flags(nav.world_to_cell(at))
			if (flags & Interior.Walkability.DEEP_WATER) != 0:
				water = at
			if (flags & (Interior.Walkability.SLOPE | Interior.Walkability.CLIFF)) != 0:
				steep = at
			if water.is_finite() and steep.is_finite():
				break
		if water.is_finite() and steep.is_finite():
			break
	_check(water.is_finite() and not Tactical.mobility_destination_is_clear(fighter, water),
		"NPC mobility refuses deep water")
	_check(steep.is_finite() and not Tactical.mobility_destination_is_clear(fighter, steep),
		"NPC mobility refuses cliffs and steep slopes")
	fighter.queue_free()


func _cave_bounds() -> void:
	var cave: Node = game.opening_cavern()
	_check(not Interior.mobility_leg_is_clear(cave, _cave_point(Vector2(24, -30)), _cave_point(Vector2(24, -41))),
		"A gap in the walkable sectors blocks a move even with valid floor on both ends")
	_check(not Interior.mobility_leg_is_clear(cave, _cave_point(Vector2(0, 62)), _cave_point(Vector2(0, 65))),
		"The rock and sector gate rejects a leg out the back of the cave")


func _open_ground() -> Vector3:
	var nav: RefCounted = game.get_overhaul_navigation()
	var around := leader.global_position
	for radius in [40.0, 55.0, 70.0]:
		for i in 24:
			var angle := TAU * float(i) / 24.0
			var site: Vector3 = nav.ground(around + Vector3(sin(angle), 0.0, cos(angle)) * radius)
			if not nav.can_traverse(site + Vector3(-4, 0, -6), site + Vector3(4, 0, 4)):
				continue
			if game.world_node.footprint_obstruction(site, 7.0).is_empty() \
					and absf(nav.ground(site + Vector3.FORWARD * 5.0).y - site.y) < 0.3:
				return site
	return Vector3.INF


func _spawn(faction: int, at: Vector3, weapon: String, active: bool) -> CharacterBody3D:
	var unit: CharacterBody3D = game.faction_controllers[faction].spawn_colonist(at,
		Data.Lineage.CRAG_BORN, Data.Gender.MALE, Data.Role.WARRIOR, false, false, false,
		"Spear warrior" if faction == 0 else "Rival archer", "", {"_preserve_cave_position": game.opening_cavern().is_active()})
	unit.equip_loadout(weapon, "NONE")
	unit.set_physics_process(active)
	Harness.steady_reaction_target(unit)
	_place(unit, at)
	return unit


func _place(unit: CharacterBody3D, at: Vector3) -> void:
	if game.opening_cavern().is_active():
		var local := at - Layout.ORIGIN
		at = _cave_point(Vector2(local.x, local.z))
	else:
		at = game.ground_for_overhaul(at) + Vector3.UP * 0.025
	unit.global_position = at
	unit.velocity = Vector3.ZERO
	game.spatial_index.update_unit(unit)


func _cave_point(local: Vector2) -> Vector3:
	return Layout.ORIGIN + Vector3(local.x, Layout.floor_y(local) + 0.025, local.y)


func _press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)


func _mouse_attack() -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = root.get_visible_rect().get_center()
		event.pressed = pressed
		root.push_input(event, true)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _capture(label: String) -> void:
	if out_dir.is_empty():
		return
	game.hud_controller._update_squad_bar()
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(out_dir.path_join(label + ".png")) == OK, "Captured " + label)


func _check(value: bool, message: String) -> bool:
	checks += 1
	if value:
		print("PASS ", message)
	else:
		failures += 1
		push_error("FAIL " + message)
	return value
