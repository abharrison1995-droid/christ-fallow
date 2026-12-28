extends SceneTree
## Job 15a. Run through run-case.ps1. Writes the live warning shapes to --out-dir.

const Harness = preload("res://scripts/tools/verify_harness.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const Waking = preload("res://scripts/systems/opening_cavern_layout.gd")
const Hollow = preload("res://scripts/systems/hollow_jaw_layout.gd")
const Arena = preload("res://scripts/core/arena_rules.gd")
const Save = preload("res://scripts/core/campaign_save.gd")

var Boss: Script
var game: Node
var title: Node
var prefs: Node
var out_dir := ""
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not Harness.isolated_user_data() or FileAccess.file_exists("user://christ_fallow_save.json"):
		push_error("Use run-case.ps1 with an isolated save slot.")
		quit(1)
		return
	Boss = load("res://scripts/core/boss_mechanics.gd")
	game = root.get_node("GameState")
	prefs = root.get_node("Preferences")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			out_dir = arg.trim_prefix("--out-dir=")
	var malformed := Save._unpack_opening_cavern({"state": "pending", "boss_hp": "43"})
	_check(malformed.get("state") == "pending" and not malformed.has("boss_hp"), "Malformed optional boss HP falls back to the legacy default")
	title = load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await process_frame
	if await _new_game("Awaken in the Valley"):
		await _valley()
		await _hollow_jaw()
		await _arena()
		await _return_to_title()
	if await _new_game("Awaken at the Waking Hollow"):
		# Exercise the original exterior Interact route before the boss checks.
		game.opening_cavern().clear_story()
		await _bone_tooth()
	if failures == 0:
		print("BOSS MECHANICS VERIFICATION PASSED (%d checks)" % checks)
	else:
		push_error("BOSS MECHANICS VERIFICATION FAILED (%d of %d failed)" % [failures, checks])
	quit(0 if failures == 0 else 1)


func _valley() -> void:
	var leader: CharacterBody3D = game.get_faction_leader(0)
	var center := _open_ground(leader.global_position)
	if not _check(center.is_finite(), "Flat trial ground is available in the valley"):
		return
	var stag: CharacterBody3D
	var leviathan: CharacterBody3D
	var roster := {}
	for animal: CharacterBody3D in game.wildlife_container.get_children():
		if animal.regional_apex:
			roster[animal.animal_type] = not Boss.profile(animal).is_empty()
			if animal.animal_type == "CROWNED_STAG":
				stag = animal
			elif animal.animal_type == "MIRE_LEVIATHAN":
				leviathan = animal
	_check(roster.size() == Placement.APEXES.size() and not roster.values().has(false), "All eight live regional apexes resolve boss profiles")
	if not _check(is_instance_valid(stag) and is_instance_valid(leviathan), "Stag and leviathan spawned through the regional population"):
		return
	stag.home_pos = center
	_place_wild(stag, center)
	_place(leader, _ground(center + Vector3(0.0, 0.0, 4.1)))
	await _frames(2)
	stag._set_aggro_target(leader)
	Boss.state(stag)["cooldown"] = 0.0
	await _frames(8)
	_check(Boss.active_tell(stag) == "Charge" and _has_warning(stag, "lane"), "Live apex AI enters a phase-one charge tell")
	await _capture("01-valley-charge")
	stag.set_physics_process(false)
	Boss.stop(stag)
	_check(not Boss.begin(stag, leader, "slam") and Boss.hp_phase(stag) == 1, "The slam stays locked at full HP")
	stag.hp = stag.max_hp * Boss.HIGH
	Boss.tick(stag, leader, 0.016, false)
	await _step_move(stag, leader, 46)
	await _frames(22)
	var bar: Control = game.hud_controller._boss_bar
	_check(Boss.hp_phase(stag) == 2 and Boss.state(stag)["transitions"] == 1 and bar.visible
		and bar._phase.text == "Phase 2" and is_equal_approx(bar._meter.value, Boss.HIGH)
		and is_equal_approx(bar._meter.get_node("Threshold65").anchor_left, Boss.HIGH)
		and is_equal_approx(bar._meter.get_node("Threshold30").anchor_left, Boss.LOW),
		"The 65%% crossing updates the visible HUD and both threshold notches (%s, %.2f)" % [bar._phase.text, bar._meter.value])
	_place(leader, _ground(center + Vector3(0.0, 0.0, 2.35)))
	var hp: float = leader.hp
	if _check(Boss.begin(stag, leader, "slam") and _has_warning(stag, "ring"), "Phase two unlocks the ground slam and its ring"):
		await _capture("02-valley-slam")
		await _step_move(stag, leader, 66)
		_check(leader.hp < hp and Boss.state(stag)["last_hits"] == 1, "The slam damages a stationary target inside its ring once")
	Boss.stop(stag)
	_place(leader, _ground(center + Vector3(0.0, 0.0, 2.35)))
	hp = leader.hp
	if _check(Boss.begin(stag, leader, "slam"), "A second slam locks its center before the player dodges"):
		var pc: Node = game.player_controller
		pc.cam_yaw = 180.0
		pc._dash_cd = 0.0
		leader.rotation.y = PI
		_press(prefs.get_keybind("roll"))
		await _step_move(stag, leader, 65)
		_check(leader.hp == hp and leader.global_position.distance_to(center) > 3.2, "The configured roll takes the player outside the committed ring")
	Boss.stop(stag)
	_place(leader, _ground(center + Vector3(0.0, 0.0, 4.3)))
	stag.hp = stag.max_hp * Boss.LOW
	Boss.tick(stag, leader, 0.016, false)
	await _step_move(stag, leader, 52)
	_check(Boss.hp_phase(stag) == 3 and Boss.state(stag)["transitions"] == 2, "30% crosses into phase three exactly once")
	var initial_y := stag.global_position.y
	hp = leader.hp
	if _check(Boss.begin(stag, leader, "leap") and _has_warning(stag, "ring"), "Phase three unlocks a leap with a fixed landing ring"):
		await _capture("03-valley-leap")
		await _step_move(stag, leader, 79)
		_check(stag.global_position.y > initial_y + 0.35, "The leap has an airborne arc")
		await _step_move(stag, leader, 33)
		_check(leader.hp < hp and Boss.state(stag)["last_hits"] == 1, "The leap damages a target at the committed landing")
	Boss.stop(stag)
	_place_wild(stag, center)
	_place(leader, _ground(center + Vector3(0.0, 0.0, 4.3)))
	leader._stun_remaining = 0.0
	leader._stagger_remaining = 0.0
	hp = leader.hp
	if _check(Boss.begin(stag, leader, "leap"), "The next leap still commits to a fixed landing"):
		var pc: Node = game.player_controller
		pc.cam_yaw = 90.0
		pc._dash_cd = 0.0
		leader.rotation.y = PI / 2.0
		_press(prefs.get_keybind("roll"))
		await _step_move(stag, leader, 103)
		_check(leader.hp == hp and Boss.state(stag)["last_hits"] == 0, "A sideways roll clears the leap landing ring")
	Boss.stop(stag)
	_place_wild(stag, stag.home_pos + Vector3(25, 0, 0))
	leviathan.set_physics_process(false)
	center = _open_ground(leviathan.home_pos)
	if not _check(center.is_finite(), "Open ground is available inside the leviathan's shore range"):
		return
	leviathan.home_pos = center
	_place_wild(leviathan, center)
	_place(leader, _ground(center + Vector3(0.0, 0.0, 5.5)))
	leviathan.hp = leviathan.max_hp * 0.5
	Boss.restore_phase(leviathan)
	hp = leader.hp
	if _check(Boss.begin(leviathan, leader, "rock") and _has_warning(leviathan, "lane"), "The leviathan warns along its committed throwing lane"):
		await _capture("04-valley-rock")
		await _step_move(leviathan, leader, 86)
		_check(leader.hp < hp, "A real boss projectile reaches an exposed stationary Chieftain")
	Boss.stop(leviathan)
	_place(leader, _ground(center + Vector3(0.0, 0.0, 5.5)))
	leader._stun_remaining = 0.0
	leader._stagger_remaining = 0.0
	leader.equip_loadout("STONE_SPEAR", "__KEEP__", {"equipped_offhand_id": "WOOD_SHIELD"})
	_press(prefs.get_keybind("pov_toggle"))
	game.player_controller.cam_yaw = 0.0
	await _frames(3)
	if _check(Boss.begin(leviathan, leader, "rock"), "The ranged test can repeat from the shield position"):
		var guard: Key = prefs.get_keybind("arm_left")
		_key(guard, true)
		await _step_move(leviathan, leader, 94)
		var combat: RefCounted = game.player_controller._chieftain_combat
		_check(combat.guard_impact_kind in ["GUARD", "PARRY"], "Holding the shield arm blocks the incoming projectile")
		_key(guard, false)
	_press(prefs.get_keybind("pov_toggle"))
	Boss.stop(leviathan)
	_place(leader, _ground(center + Vector3(0.0, 0.0, 5.5)))
	hp = leader.hp
	if _check(Boss.begin(leviathan, leader, "rock"), "The cover check begins with an open throwing lane"):
		var wall := StaticBody3D.new()
		wall.collision_layer = 2
		var shape := CollisionShape3D.new()
		var block := BoxShape3D.new()
		block.size = Vector3(4.0, 4.0, 0.5)
		shape.shape = block
		wall.add_child(shape)
		game.world_node.add_child(wall)
		wall.global_position = _ground(center + Vector3(0.0, 0.0, 2.7)) + Vector3.UP * 1.75
		await _step_move(leviathan, leader, 94)
		_check(leader.hp == hp, "Solid cover stops the projectile after release")
		wall.get_parent().remove_child(wall)
		wall.queue_free()
	Boss.stop(leviathan)
	_place_wild(leviathan, center + Vector3(28, 0, 0))
	var winter: CharacterBody3D = game.world_node._spawn_animal("WINTER_MAMMOTH_ALPHA", center)
	if _check(is_instance_valid(winter), "The winter alpha uses the regular wildlife spawn"):
		winter.set_physics_process(false)
		game.weather_system.promote_rare_alpha(winter)
		_check(winter.is_rare_alpha and not Boss.profile(winter).is_empty(), "Winter promotion enables a phase profile")
		winter.get_parent().remove_child(winter)
		winter.queue_free()
	var saved_hp: float = leviathan.hp
	_press(KEY_F9)
	await _frames(4)
	_press(KEY_F10)
	await _frames(10)
	var restored := false
	for animal: CharacterBody3D in game.wildlife_container.get_children():
		if animal.animal_type == "MIRE_LEVIATHAN" and animal.regional_apex:
			restored = is_equal_approx(animal.hp, saved_hp) and Boss.hp_phase(animal) == 2 and not Boss.busy(animal)
	_check(restored, "Warm F10 preserves a regional apex's HP and resumes from phase two")


func _hollow_jaw() -> void:
	var leader: CharacterBody3D = game.get_faction_leader(0)
	var cave: Node = game.world_node.cave_expedition
	var mouth: Node3D = cave._pilot_cave()
	if not _check(is_instance_valid(mouth), "Hollow Jaw has its seeded entrance"):
		return
	_place(leader, _ground(mouth.global_position + Vector3(0.0, 0.0, 2.6)))
	await _frames(8)
	_press(prefs.get_keybind("interact"))
	await _frames(4)
	if not _check(cave.is_active(), "Interact enters Hollow Jaw through the live cave system"):
		return
	var bear: CharacterBody3D = cave._find_cave_actor(cave.SHRINE_BOSS_ID)
	if not _check(is_instance_valid(bear), "The shrine guardian spawns inside the cave"):
		return
	bear.set_physics_process(false)
	var from := _cave_point(Hollow.ORIGIN, Vector2(41.0, -59.0))
	var to := _cave_point(Hollow.ORIGIN, Vector2(45.0, -61.0))
	_place_wild(bear, from)
	cave._teleport(leader, to, game.player_controller)
	bear.hp = bear.max_hp * 0.50
	Boss.restore_phase(bear)
	await _frames(3)
	if _check(Boss.begin(bear, leader, "leap") and _has_warning(bear, "ring"), "Phase-two shrine bear projects a grounded landing ring"):
		await _capture("05-hollow-jaw-leap")
		var in_room := true
		for frame in 101:
			await physics_frame
			Boss.tick(bear, leader, 1.0 / 60.0, false)
			var local := bear.global_position - Hollow.ORIGIN
			in_room = in_room and Hollow.sector_at(Vector2(local.x, local.z)) == "Shrine Cavern"
		_check(in_room and Boss.state(bear)["last_move"] == "leap", "The bear completes its leap inside the Shrine Cavern")
	Boss.stop(bear)
	cave.exit(leader, game.player_controller)


func _arena() -> void:
	var leader: CharacterBody3D = game.get_faction_leader(0)
	var center := _open_ground(game.valley_layout.camp_position(0))
	if not center.is_finite():
		_check(false, "Arena trial ground is available")
		return
	game.faction_controllers[0].spawn_building("GRAND_ARENA", center, 0.0, true)
	if not _check(game.start_arena_bout(Arena.MODE_CHIEFTAIN, 4, []), "The actual Tier IV arena action starts a champion bout"):
		return
	var champion: CharacterBody3D
	for actor: CharacterBody3D in game.arena_bout["opponent_nodes"]:
		if actor.get("is_arena_champion") == true:
			champion = actor
		else:
			actor.set_physics_process(false)
	if not _check(is_instance_valid(champion) and not Boss.profile(champion).is_empty(), "The grand champion participates in shared boss phases"):
		return
	champion.set_physics_process(false)
	_place(champion, _ground(center + Vector3(-2.0, 0.0, 0.0)))
	_place(leader, _ground(center + Vector3(0.8, 0.0, 0.0)))
	if _check(Boss.begin(champion, leader, "charge"), "The champion locks a charge through the open pit"):
		var hp: float = leader.hp
		await _capture("06-arena-charge")
		await _step_move(champion, leader, 91)
		_check(leader.hp < hp and Boss.state(champion)["last_hits"] == 1, "The charge strikes a fighter in its committed lane")
	Boss.stop(champion)
	_place(champion, _ground(center + Vector3(2.7, 0.0, 0.0)))
	_place(leader, _ground(center + Vector3(4.4, 0.0, 0.0)))
	if _check(Boss.begin(champion, leader, "charge"), "The champion starts a charge toward the edge of the pit"):
		await _step_move(champion, leader, 91)
		var offset := champion.global_position - center
		_check(Vector2(offset.x, offset.z).length() <= Arena.RING_LEASH_RADIUS, "The special never carries the champion out of the pit")
	game.forfeit_arena_bout()


func _bone_tooth() -> void:
	var leader: CharacterBody3D = game.get_faction_leader(0)
	var cavern: Node = game.opening_cavern()
	_press(prefs.get_keybind("interact"))
	await _frames(4)
	_press(KEY_ENTER)
	await _frames(2)
	var controller: Node = game.player_controller
	cavern._teleport(leader, Waking.ORIGIN + cavern.CACHE_POINT, controller)
	for item in 2:
		_press(prefs.get_keybind("interact"))
		await _frames(3)
	cavern._teleport(leader, Waking.ORIGIN + Waking.DEN_THRESHOLD, controller)
	await _frames(4)
	_check(cavern.is_active() and cavern.cache_taken and not is_instance_valid(cavern._boss), "Guardian waits for shrine activation")
	_press(prefs.get_keybind("interact"))
	await _frames(3)
	var bone: CharacterBody3D = cavern._boss
	if not _check(cavern.boss_engaged(), "The live shrine prompt engages Ash Horn"):
		return
	# The shrine is on the safe side of the den boundary. Let the guardian
	# see the player cross it before freezing the AI to stage each move.
	cavern._teleport(leader, _cave_point(Waking.ORIGIN, Vector2(56.0, -24.4)), controller)
	await _frames(4)
	_check(Boss.engaged(bone), "Crossing into the den engages the awakened guardian")
	bone.set_physics_process(false)
	_place(bone, _cave_point(Waking.ORIGIN, Vector2(56.0, -30.0)))
	_check(not Boss.begin(bone, leader, "spear"), "Ash Horn keeps the opening spear throw locked in phase one")
	bone.hp = 91.0
	Boss.restore_phase(bone)
	if _check(Boss.begin(bone, leader, "spear") and _has_warning(bone, "lane"), "Ash Horn gains a phase-two spear warning"):
		# The new guardian can spawn just after the HUD's 350 ms refresh.
		# Give the frozen tell one refresh even on runs without captures.
		var bar: Control = game.hud_controller._boss_bar
		for frame in 24:
			if bar.visible and bar._phase.text.contains("Spear throw"):
				break
			await physics_frame
		await _capture("07-waking-hollow-spear")
		_check(bar.visible and bar._title.text == "Ash Horn" and bar._phase.text.contains("Spear throw"),
			"Ash Horn's encounter shows his phase and active tell on the boss HUD")
		var hp: float = leader.hp
		await _step_move(bone, leader, 92)
		_check(leader.hp < hp, "Ash Horn launches a real spear that reaches an exposed Chieftain")
	Boss.stop(bone)
	bone.hp = 43.0
	Boss.restore_phase(bone)
	_place(bone, _cave_point(Waking.ORIGIN, Vector2(56.0, -30.0)))
	cavern._teleport(leader, _cave_point(Waking.ORIGIN, Vector2(56.0, -24.4)), controller)
	if _check(Boss.begin(bone, leader, "leap") and _has_warning(bone, "ring"), "Ash Horn unlocks a phase-three leap"):
		var in_den := true
		for frame in 101:
			await physics_frame
			Boss.tick(bone, leader, 1.0 / 60.0, false)
			var local := bone.global_position - Waking.ORIGIN
			in_den = in_den and Waking.walkable_sector_at(Vector2(local.x, local.z)) == "Ash Horn's Den"
		_check(in_den and Boss.state(bone)["last_move"] == "leap", "Ash Horn finishes the leap inside his den")
	Boss.stop(bone)
	cavern._teleport(leader, Waking.ORIGIN + Waking.DEN_THRESHOLD, controller)
	await _frames(5)
	_press(KEY_F9)
	await _frames(3)
	bone.hp = bone.max_hp
	_press(KEY_F10)
	await _frames(12)
	_check(_saved_bone_phase(), "Warm F10 restores Ash Horn at 43 HP in phase three")
	await _return_to_title()
	if not _check(_click(title, "Continue"), "The title exposes Continue for the boss snapshot"):
		return
	if await _wait_for_campaign():
		_check(_saved_bone_phase(), "Cold Continue restores the same phase and neutral attack state")


func _saved_bone_phase() -> bool:
	var cavern: Node = game.opening_cavern()
	var bone: Node = cavern._boss if is_instance_valid(cavern) else null
	return is_instance_valid(bone) and is_equal_approx(bone.hp, 43.0) and Boss.hp_phase(bone) == 3 and not Boss.busy(bone)


func _has_warning(actor: Node, shape: String) -> bool:
	var warning: Node = Boss.state(actor).get("warning")
	return is_instance_valid(warning) and warning.get_meta("shape", "") == shape


func _step_move(actor: CharacterBody3D, target: CharacterBody3D, count: int) -> void:
	for frame in count:
		await physics_frame
		if not is_instance_valid(actor) or actor.is_queued_for_deletion():
			return
		Boss.tick(actor, target, 1.0 / 60.0, false)


func _capture(name: String) -> void:
	if out_dir.is_empty():
		return
	var leader: Node3D = game.get_faction_leader(0)
	var pc: Node = game.player_controller
	pc.cam_yaw = 0.0 if name.begins_with("07") or name.begins_with("01") else 20.0
	pc.cam_pitch = 19.0
	pc.target_cam_distance = 6.5
	var actors: Array = game.spatial_index.query_wildlife_in_radius(leader.global_position, 12.0)
	actors.append_array(game.arena_bout.get("opponent_nodes", []))
	var cavern: Node = game.opening_cavern()
	if is_instance_valid(cavern) and cavern.is_active() and is_instance_valid(cavern._boss):
		actors.append(cavern._boss)
	for actor: Node3D in actors:
		if Boss.active_tell(actor).is_empty():
			continue
		var direction := actor.global_position - leader.global_position
		pc.cam_yaw = rad_to_deg(atan2(-direction.x, -direction.z))
		break
	await _frames(18)
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image.save_png(out_dir.path_join(name + ".png")) == OK, "Captured " + name)


func _open_ground(around: Vector3) -> Vector3:
	var nav: RefCounted = game.get_overhaul_navigation()
	for radius in [45.0, 30.0, 65.0]:
		for i in 16:
			var angle := TAU * float(i) / 16.0
			var center := _ground(around + Vector3(sin(angle), 0, cos(angle)) * radius)
			if nav.can_traverse(center + Vector3(-3, 0, -3), center + Vector3(4, 0, 9)) \
					and game.world_node.footprint_obstruction(center + Vector3(0, 0, 2.5), 5.0).is_empty():
				return center
	return Vector3.INF


func _ground(at: Vector3) -> Vector3:
	return game.ground_for_overhaul(at) + Vector3.UP * 0.05


func _cave_point(origin: Vector3, local: Vector2) -> Vector3:
	var floor_y := Hollow.floor_y(local) if origin == Hollow.ORIGIN else Waking.floor_y(local)
	return origin + Vector3(local.x, floor_y + 0.05, local.y)


func _place(unit: CharacterBody3D, point: Vector3) -> void:
	unit.global_position = point
	unit.velocity = Vector3.ZERO
	unit._knockback_vel = Vector3.ZERO
	unit._stun_remaining = 0.0
	unit._stagger_remaining = 0.0
	unit._pinned_remaining = 0.0
	game.spatial_index.update_unit(unit)


func _place_wild(animal: CharacterBody3D, point: Vector3) -> void:
	animal.global_position = point
	animal.velocity = Vector3.ZERO
	animal._knockback_vel = Vector3.ZERO
	game.spatial_index.update_wildlife(animal)


func _new_game(choice: String) -> bool:
	if _button(title, "New Game") == null:
		_click(title, "Start")
	if not _check(_click(title, "New Game"), "The title opens the creator"):
		return false
	await process_frame
	if not _check(_click(title._page, choice), choice + " is selectable"):
		return false
	return await _wait_for_campaign()


func _return_to_title() -> void:
	game.title_requested.emit()
	for i in 240:
		await process_frame
		if not game.game_active and not title._launching:
			return


func _wait_for_campaign() -> bool:
	var deadline := Time.get_ticks_msec() + 150000
	while title._launching and Time.get_ticks_msec() < deadline:
		await process_frame
	await _frames(4)
	return _check(game.game_active and is_instance_valid(game.get_faction_leader(0)) and not title._launching,
		"The title mounts a playable campaign")


func _button(scope: Node, text: String) -> Button:
	if scope == null:
		return null
	for button: Button in scope.find_children("*", "Button", true, false):
		if button.text.to_lower() == text.to_lower() and button.is_visible_in_tree() and not button.disabled:
			return button
	return null


func _click(scope: Node, text: String) -> bool:
	var button := _button(scope, text)
	if button == null:
		return false
	button.pressed.emit()
	return true


func _press(key: Key) -> void:
	for down: bool in [true, false]:
		_key(key, down)


func _key(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = down
	root.push_input(event, true)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(ok: bool, caption: String) -> bool:
	checks += 1
	if ok:
		print("PASS ", caption)
	else:
		failures += 1
		push_error("FAIL " + caption)
	return ok
