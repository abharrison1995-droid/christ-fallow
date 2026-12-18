extends SceneTree

const Stroke = preload("res://scripts/tools/verify_harness.gd")
## Hollow Jaw expedition through live input, collision, encounters, and v5 campaign restore.

const Layout = preload("res://scripts/systems/hollow_jaw_layout.gd")
const ShrineBear = preload("res://scripts/systems/hollow_jaw_bear.gd")
const FeralRecruitment = preload("res://scripts/core/feral_recruitment.gd")
const Portraits = preload("res://scripts/ui/villager_portraits.gd")
const SAVE_PATH := "user://christ_fallow_save.json"

var state: Node
var preferences: Node
var title: Node
var failures := 0
var checks := 0
var wildlife_vitals: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch_dir := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch_dir.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch_dir + "/") or FileAccess.file_exists(SAVE_PATH):
		push_error("Use run-case.ps1 with an isolated empty save slot.")
		quit(1)
		return
	state = root.get_node("GameState")
	preferences = root.get_node("Preferences")
	title = (load("res://scenes/ui/title_screen.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await process_frame
	title._begin_campaign(false, "Ira", "Low Stone", GameData.Lineage.CRAG_BORN)
	if not _check(await _wait_for_campaign(), "Title starts the campaign and finishes loading"):
		_finish()
		return

	var leader: CharacterBody3D = state.get_faction_leader(0)
	var controller: Node = state.player_controller
	var cave: Node = state.world_node.cave_expedition
	leader.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id": "WOOD_SHIELD"})
	var exterior: Vector3 = cave.safe_exterior_arrival()
	_place(leader, exterior + Vector3.UP * 0.06)
	for frame in 250:
		await physics_frame
		if cave.can_enter(leader, controller) and state.world_node.landing_ready(exterior):
			break
	var review_dir := _review_capture_directory()
	if not review_dir.is_empty():
		state.skip_awakening_guide()
		_check(state.save_game(review_dir.path_join("hollow-jaw-start.json")), "Wrote an isolated playtest save outside Hollow Jaw")
	_press(preferences.get_keybind("interact"))
	if not _check(cave.is_active() and cave.torch_lit and leader.global_position.distance_to(Layout.ORIGIN + Layout.SPAWN) < 0.3,
		"A grounded Interact enters the cave at the entrance descent with the torch lit"):
		_finish()
		return

	await _verify_look_at_entrance_wall(leader, controller, cave)
	await _verify_cave_play(leader, controller, cave)
	var expect_empty := "--torch-empty" in OS.get_cmdline_user_args()
	if expect_empty:
		cave.torch_fuel = 0.01
		for frame in 4:
			await process_frame
	_check(cave.torch_lit != expect_empty and (not expect_empty or cave.torch_fuel == 0.0),
		"The torch reaches the expected saved flame and fuel state")
	var save_spot := Layout.SHELF_CREST if expect_empty else Vector3(1.0, 0.04, 16.0)
	if cave.room_state != "FLOODED":
		print("The flood cycle moved on to %s after the review; the save checks expect the flood table's FLOODED state" % cave.room_state)
	_place(leader, cave.INTERIOR_ORIGIN + save_spot)
	for frame in 3:
		await physics_frame
	var saved_position := leader.global_position
	var saved_fuel: float = cave.torch_fuel
	for animal: Node in state.wildlife_container.get_children():
		var actor_id: String = str(animal.get("cave_actor_id"))
		if actor_id.is_empty():
			continue
		if actor_id == "cave_bear_alpha":
			animal.take_damage(31.0, leader, 0)
		wildlife_vitals[actor_id] = [animal.hp, animal.max_hp, animal.animal_name, animal.is_aggro]
	_press(KEY_F9)
	if not _check(FileAccess.file_exists(SAVE_PATH), "F9 writes the campaign through the live HUD"):
		_finish()
		return
	var json: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	var cave_save: Dictionary = (json as Dictionary).get("cave_expedition", {}) if json is Dictionary else {}
	_check(cave_save.get("room_state") == "FLOODED" and cave_save.get("flint_claimed") == true
		and cave_save.get("discovery_claimed") == true, "F9 preserves flood state, harvest and Chronicle flags")
	_check(cave_save.get("active", false) and cave_save.get("site_id", "") == "hollow_jaw_bone_cave"
		and cave_save.get("torch_lit", expect_empty) != expect_empty and cave_save.get("prior_offhand_id", "") == "WOOD_SHIELD",
		"The v5 file includes the site, flame and parked offhand")

	_place(leader, cave.INTERIOR_ORIGIN + Layout.EXIT)
	_press(preferences.get_keybind("interact"))
	_check(not cave.is_active() and leader.global_position.distance_to(exterior) < 8.0, "The live run leaves the saved expedition before F10")
	_press(KEY_F10)
	for frame in 5:
		await process_frame
	_check_restored(saved_position, saved_fuel, expect_empty, "F10")

	state.title_requested.emit()
	for frame in 240:
		await process_frame
		if not state.game_active and not title._continue.disabled and not title._launching:
			break
	_check(not state.game_active and not title._continue.disabled, "The title shows Continue after tearing down the campaign")
	title._continue.pressed.emit()
	if not _check(await _wait_for_campaign(), "The production Continue button mounts a new campaign"):
		_finish()
		return
	_check_restored(saved_position, saved_fuel, expect_empty, "Cold Continue")

	if json is Dictionary and not cave_save.is_empty():
		await _verify_pilot_migration(json)
	if json is Dictionary and not cave_save.is_empty():
		cave_save["site_id"] = "retired_review_cave"
		var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(json))
			file.close()
		_press(KEY_F10)
		for frame in 3:
			await process_frame
		leader = state.get_faction_leader(0)
		cave = state.world_node.cave_expedition
		_check(not cave.is_active() and leader.global_position.distance_to(exterior) < 8.0
			and leader.get_equipped_offhand_id() == "WOOD_SHIELD", "F10 returns a retired cave save safely to the surface with its shield")
		await _verify_recruitment_and_hunt(leader, state.player_controller, cave, exterior)
	_finish()


func _verify_pilot_migration(current_save: Dictionary) -> void:
	var pilot := current_save.duplicate(true)
	pilot["cave_expedition"].erase("shrine_claimed")
	for unit: Dictionary in pilot["units"]:
		if unit.get("is_leader") == true and int(unit.get("faction_id", -1)) == 0:
			unit["pos"] = [12000.0, 0.05, 12005.0]
	for animal: Dictionary in pilot["wildlife"]:
		if animal.get("cave_actor_id") == "cave_bear_alpha":
			animal["pos"] = [12009.7, 0.08, 11989.0]
			animal["home_pos"] = animal["pos"].duplicate()
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not _check(file != null, "Can write the legacy pilot v5 fixture"):
		return
	file.store_string(JSON.stringify(pilot))
	file.close()
	_press(KEY_F10)
	for frame in 4:
		await process_frame
	var leader: Node3D = state.get_faction_leader(0)
	var cave: Node = state.world_node.cave_expedition
	var bear: Node3D = cave._find_cave_actor(cave.SHRINE_BOSS_ID)
	_check(cave.is_active() and leader.global_position.distance_to(Layout.ORIGIN + Layout.SPAWN) < 0.3,
		"The old pilot's saved player arrives safely at the new descent")
	_check(is_instance_valid(bear) and bear.hp < bear.max_hp and bear.global_position.z < Layout.ORIGIN.z - 42.0,
		"The old pilot bear migrates to the shrine with its saved damage")


func _verify_look_at_entrance_wall(leader: CharacterBody3D, controller: Node, cave: Node) -> void:
	var previous: Vector3 = leader.global_position
	var yaw: float = controller.cam_yaw
	var pitch: float = controller.cam_pitch
	var zoom: float = controller.target_cam_distance
	_place(leader, Layout.ORIGIN + Vector3(3.15, Layout.floor_y(Vector2(3.15, 51.0)) + 0.04, 51.0))
	controller.cam_yaw = 90.0
	controller.cam_pitch = 18.0
	controller.cam_distance = 6.5
	controller.target_cam_distance = 6.5
	_press(preferences.get_keybind("combat_look"))
	var move := InputEventMouseMotion.new()
	move.position = root.get_visible_rect().get_center()
	move.screen_relative = Vector2(-10.0, 0.0)
	root.push_input(move, true)
	await physics_frame
	var pivot: Node3D = controller.camera_pivot
	var camera: Camera3D = controller.camera
	_check(controller.is_mouse_look_active() and controller.cam_yaw > 90.0
		and pivot.global_position.distance_to(camera.global_position) < 2.0
		and (camera.global_position - pivot.global_position).dot(camera.global_basis.x) > 0.7
		and cave.rock_hit(pivot.global_position, camera.global_position).is_empty(),
		"Third-person combat look keeps the shoulder view while the entrance wall shortens the boom")
	await _capture("entrance-wall-combat-look")
	var facing: float = leader.rotation.y
	var step := InputEventKey.new()
	step.keycode = KEY_D
	step.pressed = true
	Input.parse_input_event(step)
	Input.flush_buffered_events()
	for frame in 18:
		await physics_frame
	step.pressed = false
	Input.parse_input_event(step)
	Input.flush_buffered_events()
	_check(Vector2(leader.velocity.x, leader.velocity.z).length() > 1.0
		and absf(angle_difference(facing, leader.rotation.y)) < 0.05,
		"Third-person combat look strafes along the rock while keeping the chieftain aimed")
	_press(preferences.get_keybind("pov_toggle"))
	await physics_frame
	_check(controller.is_first_person and controller.is_mouse_look_active()
		and cave.rock_hit(leader.global_position + Vector3.UP * 0.2, camera.global_position).is_empty(),
		"First-person mouse look starts at a clear eye position beside the rock face")
	await _capture("entrance-wall-first-person")
	_press(preferences.get_keybind("pov_toggle"))
	await physics_frame
	_check(not controller.is_first_person and controller.is_mouse_look_active()
		and cave.rock_hit(pivot.global_position, camera.global_position).is_empty(),
		"Returning to third person beside the wall restores combat look within the cave")
	_press(preferences.get_keybind("combat_look"))
	_place(leader, previous)
	controller.cam_yaw = yaw
	controller.cam_pitch = pitch
	controller.cam_distance = zoom
	controller.target_cam_distance = zoom
	controller._update_camera(0.0)


func _verify_cave_play(leader: CharacterBody3D, controller: Node, cave: Node) -> void:
	var origin := Layout.ORIGIN
	var roster: Dictionary = {}
	for actor: Node in state.wildlife_container.get_children():
		var actor_id := str(actor.get("cave_actor_id"))
		if not actor_id.is_empty():
			roster[actor_id] = actor
	_check(roster.size() == 9, "Nine wildlife populate the entrance, Bone Hall, banks, den and shrine")
	var sound: Node = root.get_node("SoundManager")
	for cue: String in ["cave_bat_flutter_c", "cave_distant_growl_a", "cave_footstep_stone_echo_b",
			"cave_footstep_stone_echo_c", "cave_rockfall_a", "cave_rockfall_c", "cave_skitter_b",
			"cave_torch_die_b", "cave_torch_gutter_a", "cave_torch_ignite_a"]:
		_check(sound.SFX_CUES.has(cue) and ResourceLoader.exists(sound.SFX_CUES[cue], "AudioStream"), "Registered cave cue " + cue)
	_check(sound._ui_pool.size() == 6 and sound._sfx_3d_pool.size() == 16 and sound._voice_pool.size() == 4,
		"The expedition keeps the shipped SoundManager pool sizes")
	for actor: Node in roster.values():
		actor.process_mode = Node.PROCESS_MODE_DISABLED
		actor.collision_layer = 0
	var regional: Node = state.world_node.find_child("RegionalAmbience", true, false)
	_check(is_instance_valid(regional) and regional.cave_active, "Cave entry fades the surface ambience")
	for loop: AudioStreamPlayer in cave._ambient_players.values():
		_check(loop.stream is AudioStreamOggVorbis and loop.stream.loop, "Cave ambience loops " + str(loop.name))

	for frame in 4:
		await physics_frame
	var rig: Node = leader.get("_skinned_trial")
	_check(_uses_clip(rig, "Torch_Idle-loop") or _uses_clip(rig, "Torch_Light"), "The chieftain enters using a selected Torch clip")
	for frame in 85:
		await physics_frame
	_check(await _clip_advances(rig, "Torch_Idle-loop"), "Torch idle advances on the live rig")
	_press(preferences.get_keybind("torch"))
	_check(await _clip_advances(rig, "Torch_Out"), "Torch Out advances on the live rig")
	_press(preferences.get_keybind("torch"))
	_check(await _clip_advances(rig, "Torch_Light"), "Torch Light advances on the live rig")

	var salamander: Node = roster.get("salamander")
	_check(is_instance_valid(salamander) and not salamander.is_aggro and not salamander._bite_player.has_animation(&"Lunge"),
		"The salamander stays non-hostile and its rejected Lunge is absent")
	var bat: CharacterBody3D = roster.get("giant_bat")
	if is_instance_valid(bat):
		var before := bat.global_position
		bat.process_mode = Node.PROCESS_MODE_INHERIT
		for frame in 20:
			await physics_frame
		_check(bat.global_position.y > 2.0 and bat.global_position.distance_to(before) > 0.2
			and bat._bite_player.current_animation == &"FlightLoop" and bat._bite_player.current_animation_position > 0.0,
			"The Giant Bat moves in the air while its authored wing loop advances")
		bat.process_mode = Node.PROCESS_MODE_DISABLED

	var deeproot: Node = cave._find_cave_kin("deeproot_listener")
	var gloomcap: Node = cave._find_cave_kin("gloomcap_tender")
	var child: Node = cave._find_cave_kin("gloomcap_child")
	_check(_held_weapon(deeproot, "DEEP_SHIV") and _held_weapon(gloomcap, "GLOOM_CLUB"),
		"The adult Deep Dwellers hold their own shiv and club at Hand.R")
	if is_instance_valid(child):
		var child_hp: float = child.hp
		child.take_damage(999.0, leader, 0)
		_check(child.is_child and not child.has_equipped_weapon and is_equal_approx(child.hp, child_hp)
			and Portraits.get_portrait(child).resource_path.ends_with("gloomcap_child.png"),
			"The child retains its portrait, stays unarmed, and takes no combat damage")
	for variant: Array in [["deeproot", GameData.Gender.FEMALE], ["gloomcap", GameData.Gender.MALE]]:
		var elder := Portraits.load_age_portrait("round2_cave", variant[0], variant[1], 2)
		_check(elder != null and elder.resource_path.contains("_elder_"), "Shared elder portrait lookup covers " + str(variant[0]))


	await _verify_first_person(leader, controller, cave)
	_check(await _walk_to(leader, controller, [Vector2(0, 48), Vector2(4, 40), Vector2(0, 30), Vector2(0, 24), Vector2(1, 14.0)]),
		"Walk through both entrance bends and descend into Bone Hall")
	await _verify_bat_in_hall(bat, leader, controller, cave)
	await _verify_rebuilt_fauna(leader, controller, cave, roster)
	await _capture_views("bone-hall", leader, controller, Vector3(-5.0, 5.0, 4.0))
	await _verify_cave_combat(leader, controller, cave, roster.get("hall_hyena"))
	_check(await _walk_to(leader, controller, [Vector2(12, 11), Vector2(22, 11.2), Vector2(28, 7.5),
		Vector2(33, 8), Vector2(35, 9)]), "The optional passage is walkable from Bone Hall to the Deep Dwellers")
	_check(await _walk_to(leader, controller, [Vector2(33, 8), Vector2(28, 7.5), Vector2(22, 11.2),
		Vector2(16, 11.4), Vector2(1, 14)]), "The alcove path stays open for withdrawal")
	_check(await _walk_to(leader, controller, [Vector2(-12, 0), Vector2(-12, -7), Vector2(-13.8, -12)]),
		"Walk from Bone Hall into the shared south bank")
	_check(await _walk_to(leader, controller, [Vector2(-14, -33)]), "Dry ford crosses on foot without crouching")
	_check(await _walk_to(leader, controller, [Vector2(-14, -12)]), "Dry ford returns to the same south bank")

	_place(leader, origin + Layout.SQUEEZE_NEAR)
	controller.cam_yaw = 0.0
	await _hold(KEY_W, 42)
	_check(leader.global_position.z - origin.z > -14.0, "Standing body cannot walk under the squeeze roof")
	controller.toggle_crouch(true)
	_press(preferences.get_keybind("interact"))
	_check(cave.traversal_state == "SQUEEZE", "South-bank crouch and Interact arm the optional squeeze")
	await _hold(KEY_W, 21)
	_press(preferences.get_keybind("interact"))
	_check(cave.traversal_state.is_empty() and leader.global_position.distance_to(origin + Layout.SQUEEZE_NEAR) < 0.5,
		"Cancel returns to the south bank and restores standing clearance")
	controller.toggle_crouch(true)
	_press(preferences.get_keybind("interact"))
	_check(await _walk_to(leader, controller, [Vector2(-20, -16)]), "Crouched movement enters the low slot")
	controller.toggle_crouch(false)
	_check(leader.is_crouching, "Standing up mid-slot is physically blocked")
	_check(await _walk_to(leader, controller, [Vector2(-20, -22.8), Vector2(-14, -23)]),
		"The optional squeeze rejoins the ford")
	_check(cave.traversal_state.is_empty() and not leader.is_crouching, "Leaving the squeeze restores standing movement")

	# The flood table drives each stage here, so restart the 52-second flood clock before each one.
	if cave.room_state != "DRY" and cave.room_state in cave.FLOOD_STATE_ORDER:
		print("The flood cycle reached %s before the manual table review" % cave.room_state)
		for advance in cave.FLOOD_STATE_ORDER.size():
			if cave.room_state == "DRY":
				break
			cave._advance_room_state(true)
	for stage: String in ["DRY", "DAMP", "PUDDLED", "FLOODED"]:
		cave.room_cycle_elapsed = 0.0
		_place(leader, origin + Layout.SHELF_SOUTH)
		_check(cave.room_state == stage, "Flood table reaches " + stage)
		_check(await _walk_to(leader, controller, [Vector2(Layout.SHELF_X, -22)]), "Raised shelf crest is reachable during " + stage)
		_check(leader.global_position.y > 1.65 and leader.is_on_floor(), "Shelf has stable height during " + stage)
		_check(await _walk_to(leader, controller, [Vector2(Layout.SHELF_X, -32.4)]), "Raised shelf reaches the north bank during " + stage)
		if stage != "FLOODED":
			if stage != "DRY":
				_place(leader, origin + Layout.FORD_NORTH)
				_check(await _walk_to(leader, controller, [Vector2(Layout.FORD_X, Layout.FORD_SOUTH.z)]),
					"Low ford reaches the south bank through " + stage.to_lower() + " water")
				_check(await _walk_to(leader, controller, [Vector2(Layout.FORD_X, Layout.FORD_NORTH.z)]),
					"Low ford reaches the north bank through " + stage.to_lower() + " water")
			_place(leader, origin + Layout.FLOOD_TABLE + Vector3.UP * 0.04)
			_press(preferences.get_keybind("interact"))
			await physics_frame
	cave.room_cycle_elapsed = 0.0
	_place(leader, origin + Vector3(Layout.SHELF_X, 0.35, -30.0))
	await _capture_views("raised-shelf", leader, controller, Vector3(Layout.SHELF_X, 2.5, -17.0))
	_place(leader, origin + Vector3(Layout.FORD_X, 0.04, -30.1))
	await _capture_views("flood-crossing", leader, controller, Vector3(Layout.FORD_X, 0.25, -26.5))
	_place(leader, origin + Layout.FORD_SOUTH)
	controller.cam_yaw = 0.0
	await _hold(KEY_W, 230)
	_check(leader.global_position.z - origin.z > Layout.FORD_BARRIER_Z,
		"Flooded collision stops movement through the low ford")
	_place(leader, origin + Layout.FORD_NORTH)
	controller.cam_yaw = 180.0
	await _hold(KEY_W, 175)
	_check(leader.global_position.z - origin.z < Layout.FORD_BARRIER_Z,
		"Flooded collision blocks the ford from the north bank too")
	_place(leader, origin + Layout.SHELF_NORTH)
	_check(await _walk_to(leader, controller, [Vector2(Layout.SHELF_X, -22), Vector2(Layout.SHELF_X, -12)]),
		"The raised shelf stays walkable in reverse while the ford is closed")

	_place(leader, origin + Layout.SHELF_NORTH)
	_check(await _walk_to(leader, controller, [Vector2(-10, -38), Vector2(-12, -46), Vector2(-4, -50), Vector2(3, -50),
		Vector2(9, -55), Vector2(14, -55), Vector2(23, -54), Vector2(27, -53)]),
		"North bank connects to the Alpha Den and Shrine Cavern through the bend")
	await _capture_views("shrine", leader, controller, Vector3(39.0, 1.8, -57.0))
	await _verify_bear_swipe(leader, cave, roster.get(cave.SHRINE_BOSS_ID))
	_place(leader, origin + Layout.SHORTCUT_GATE + Vector3(-1.1, 0.04, -0.8))
	_press(preferences.get_keybind("interact"))
	var sealed_hit: Dictionary = cave.rock_hit(origin + Layout.SHORTCUT_GATE + Vector3(-1.1, 1.0, -0.8),
		origin + Layout.SHORTCUT + Vector3.UP)
	_check(cave.is_active() and not sealed_hit.is_empty() and not cave.defeated_encounters.has(cave.SHRINE_BOSS_ID),
		"The sealed shortcut physically blocks the passage until victory")
	_place(leader, origin + Layout.SHRINE + Vector3.UP * 0.04)
	_press(preferences.get_keybind("interact"))
	_check(not cave.shrine_claimed, "The painted shrine guards its offering until victory")

	_place(leader, origin + Layout.FLINT + Vector3.UP * 0.03)
	var flint_before: float = state.factions[0]["resources"]["flint"]
	_press(preferences.get_keybind("interact"))
	_press(preferences.get_keybind("interact"))
	_check(cave.flint_claimed and is_equal_approx(float(state.factions[0]["resources"]["flint"]), flint_before + 8.0),
		"The entrance flint seam awards its bounded yield once")
	_place(leader, origin + Vector3(4.4, 1.08, 43.4))
	_press(preferences.get_keybind("interact"))
	_check(cave.discovery_claimed, "Entrance handprints record the cave Chronicle discovery")


## Torch-and-spear combat inside Bone Hall: the outdoor contact timing in both views, the torch guard, rock that stops
## the spear and protects what stands behind it, and knockback that never carries an animal through the cave shell.
func _verify_cave_combat(leader: CharacterBody3D, controller: Node, cave: Node, hyena: Node3D) -> void:
	if not _check(is_instance_valid(hyena), "The Bone Hall hyena is present for the torch combat review"):
		return
	var combat: RefCounted = controller._chieftain_combat
	var view: Node = controller._fp_viewmodel
	var origin := Layout.ORIGIN
	var vitals := [hyena.max_hp, hyena.hp, hyena.global_position]
	hyena.max_hp = 2000.0
	hyena.hp = 2000.0
	_check(leader.get_equipped_weapon_id() == "STONE_SPEAR" and leader.get_equipped_offhand_id() == "TORCH" and cave.torch_lit,
		"Bone Hall combat holds the spear in the right hand and the lit torch in the left")

	# Open floor clear of the Den Hyena: one thrust in each view meets the hyena on the same frame inside the shared
	# contact window.
	var stand := origin + Vector3(8.0, 0.04, 8.0)
	var frames := {}
	var axes := {}
	for first_person: bool in [false, true]:
		var label := "first person" if first_person else "third person"
		controller.set_first_person(first_person)
		await _combat_reset(leader, controller, stand, Vector3.FORWARD)
		_place_animal(hyena, stand + Vector3.FORWARD * 1.76)
		# Start level. The stroke aims down from each view toward the same animal.
		if first_person:
			controller.fp_pitch = 0.0
			controller._update_camera(0.0)
		var trace := await _cave_thrust(leader, controller, hyena, first_person)
		frames[label] = trace["hit_frame"]
		axes[label] = trace["axis"]
		_check(trace["impact"] == "HIT" and trace["hit_frame"] > 0 and trace["depth"] < 0.03,
			"The %s torch-and-spear thrust connects in Bone Hall on frame %d" % [label, trace["hit_frame"]])
		_check(cave.is_active() and absf(leader.global_position.y - stand.y) < 0.12,
			"The %s thrust keeps the chieftain on the cave floor" % label)
	_check(int(frames["first person"]) >= 0 and absi(int(frames["first person"]) - int(frames["third person"])) <= 6,
		"Cave contact lands within one tenth of a second in both views (%d and %d)" % [frames["third person"], frames["first person"]])
	_check((axes["first person"] as Vector3).dot(axes["third person"]) > 0.98,
		"Both thrusts point down the same lane toward the hyena")
	await _capture_cave_thrust(leader, controller, hyena, stand)

	# The torch guard lifts the flame clear of the shaft in first person.
	controller.set_first_person(true)
	await _combat_reset(leader, controller, stand, Vector3.FORWARD)
	_place_animal(hyena, stand + Vector3.FORWARD * 6.0)
	await _steps(12)
	var torch_rest: Vector3 = view._left_pivot.position
	_key(preferences.get_keybind("arm_left"), true)
	await _steps(14)
	var torch_guard: Vector3 = view._left_pivot.position
	_check(combat.guarding and torch_guard.distance_to(torch_rest) > 0.08 and view._torch_flame.visible,
		"Holding the left arm moves the lit torch %.2f m" % torch_guard.distance_to(torch_rest))
	_key(preferences.get_keybind("arm_left"), false)
	await _steps(4)

	# Rock: the east wall of Bone Hall stands inside reach and the hyena waits behind it.
	var wall_stand := origin + Vector3(16.65, 0.04, 4.0)
	var wall: Dictionary = cave.rock_hit(wall_stand + Vector3.UP * 1.2, wall_stand + Vector3.UP * 1.2 + Vector3.RIGHT * 3.0)
	if _check(not wall.is_empty() and (wall["position"] as Vector3).x - wall_stand.x < 1.6,
			"The Bone Hall east wall stands inside spear reach for the rock review"):
		for first_person: bool in [true, false]:
			var label := "first person" if first_person else "third person"
			controller.set_first_person(first_person)
			await _combat_reset(leader, controller, wall_stand, Vector3.RIGHT)
			_place_animal(hyena, wall_stand + Vector3.RIGHT * 2.05)
			var hp: float = hyena.hp
			var blocked := await _cave_thrust(leader, controller, hyena, first_person)
			_check(blocked["impact"] == "ROCK" and is_equal_approx(hyena.hp, hp) and blocked["closed"] and blocked["recoil"] > 0.03,
				"A %s thrust into the cave wall glances off and jars the spear while the animal behind the rock is untouched" % label)

	# Knockback in open floor carries the hyena back, and against the wall it stops at the stone.
	controller.set_first_person(false)
	await _combat_reset(leader, controller, stand, Vector3.FORWARD)
	_place_animal(hyena, stand + Vector3.FORWARD * 1.9)
	var start := hyena.global_position
	await _cave_thrust(leader, controller, hyena, false)
	var pushed: float = await _run_knockback(cave, hyena)
	var local := hyena.global_position - origin
	_check(pushed > 0.25 and not Layout.sector_at(Vector2(local.x, local.z)).is_empty()
		and absf(local.y - Layout.floor_y(Vector2(local.x, local.z)) - (start.y - origin.y)) < 0.05,
		"Spear knockback carries the hyena %.2f m along the Bone Hall floor" % pushed)
	# Start with less clearance to the wall than the open-floor push.
	var near_wall := origin + Vector3(15.68, 0.04, 4.0)
	await _combat_reset(leader, controller, near_wall, Vector3.RIGHT)
	_place_animal(hyena, near_wall + Vector3.RIGHT * 1.9)
	var wall_shove := await _cave_thrust(leader, controller, hyena, false)
	var wall_push: Vector3 = hyena.get("_knockback_vel")
	var into_wall: float = await _run_knockback(cave, hyena)
	local = hyena.global_position - origin
	var low_wall: Dictionary = cave.rock_hit(hyena.global_position + Vector3.UP * 0.45, hyena.global_position + Vector3.UP * 0.45 + Vector3.RIGHT * 3.0)
	var gap: float = (low_wall["position"] as Vector3).x - hyena.global_position.x if not low_wall.is_empty() else -1.0
	_check(int(wall_shove["hit_frame"]) >= 0 and wall_push.x > 1.0 and into_wall < pushed - 0.15 and gap > 0.3
		and not Layout.sector_at(Vector2(local.x, local.z)).is_empty(),
		"Knockback toward the cave wall moves the hyena %.2f m and stops it %.2f m from the stone, inside Bone Hall" % [into_wall, gap])

	hyena.max_hp = vitals[0]
	hyena.hp = vitals[1]
	_place_animal(hyena, vitals[2])
	controller.set_first_person(false)
	await _combat_reset(leader, controller, origin + Vector3(1.0, 0.04, 14.0), Vector3.FORWARD)


func _combat_reset(leader: CharacterBody3D, controller: Node, at: Vector3, facing: Vector3) -> void:
	controller.reset_cooldowns()
	controller.third_person_combat_look = true
	controller._refresh_look_hud()
	if controller._chieftain_combat.solid != null:
		controller._chieftain_combat.solid.reset_aim()
	leader._stagger_remaining = 0.0
	leader.heal(leader.max_hp)
	_place(leader, at)
	controller.camera_pivot.global_position = leader.global_position + Vector3.UP * 1.4
	controller.cam_yaw = rad_to_deg(atan2(-facing.x, -facing.z))
	controller.cam_pitch = 18.0
	controller.fp_pitch = -4.0
	controller.cam_distance = 6.5
	controller.target_cam_distance = 6.5
	controller._update_camera(0.0)
	await _steps(16)


func _place_animal(animal: Node3D, at: Vector3) -> void:
	var local := at - Layout.ORIGIN
	animal.global_position = Vector3(at.x, Layout.ORIGIN.y + Layout.floor_y(Vector2(local.x, local.z)) + 0.08, at.z)
	# Face the chieftain the way a closing animal does.
	var leader: Node3D = state.get_faction_leader(0)
	if is_instance_valid(leader):
		animal.rotation.y = atan2(leader.global_position.x - at.x, leader.global_position.z - at.z)
	animal.set("_knockback_vel", Vector3.ZERO)
	state.spatial_index.update_wildlife(animal)


## Drive the live knockback step the cave runs for each animal, and return how far it carried the animal.
func _run_knockback(cave: Node, animal: Node3D) -> float:
	var start := animal.global_position
	# A disabled node leaves the physics space, so keep the body in it while its own AI tick stays paused.
	var mode := animal.process_mode
	animal.process_mode = Node.PROCESS_MODE_INHERIT
	animal.set_physics_process(false)
	await physics_frame
	for frame in 40:
		await physics_frame
		cave._apply_cave_knockback(animal, str(animal.get("cave_actor_id")), 1.0 / 60.0)
		if (animal.get("_knockback_vel") as Vector3) == Vector3.ZERO:
			break
	animal.set_physics_process(true)
	animal.process_mode = mode
	return Vector2(animal.global_position.x - start.x, animal.global_position.z - start.z).length()


func _cave_thrust(leader: CharacterBody3D, controller: Node, target: Node3D, first_person: bool) -> Dictionary:
	var combat: RefCounted = controller._chieftain_combat
	var result := {"hit_frame": -1, "impact": "", "closed": false, "recoil": 0.0, "axis": Vector3.ZERO}
	var hp: float = target.hp
	# Aim down at the hyena rather than above its back. The wall sample
	# keeps the line level and starts inside the extension of a full thrust.
	var wall := leader.global_position.x - Layout.ORIGIN.x > 16.0
	if first_person and not wall:
		controller.fp_pitch = -20.0
		controller._update_camera(0.0)
	Stroke.arm(self, true)
	if not first_person and not wall:
		Stroke.drag_arm(self, Vector2(-55, 195))
	Stroke.thrust_key(self, true)
	for frame in 22:
		Stroke.drag_arm(self, Vector2(0.0, 14.0 if frame < 6 else -34.0))
		await physics_frame
		result["axis"] = (combat.solid.world_tip[1] - combat.solid.world_grip[1]).normalized()
		if target.hp < hp and int(result["hit_frame"]) < 0:
			result["hit_frame"] = frame
		result["closed"] = result["closed"] or combat.solid.stroke_closed_rock[1]
		result["recoil"] = maxf(result["recoil"], combat.impact_recoil() * 0.075)
	result["depth"] = combat.solid.max_penetration_m
	Stroke.arm(self, false)
	Stroke.thrust_key(self, false)
	result["impact"] = combat.impact_kind
	await _steps(2)
	return result


func _capture_cave_thrust(leader: CharacterBody3D, controller: Node, hyena: Node3D, stand: Vector3) -> void:
	if _review_capture_directory().is_empty():
		return
	var combat: RefCounted = controller._chieftain_combat
	for first_person: bool in [false, true]:
		controller.set_first_person(first_person)
		await _combat_reset(leader, controller, stand, Vector3.FORWARD)
		_place_animal(hyena, stand + Vector3.FORWARD * 1.76)
		await _steps(4)
		Stroke.arm(self, true)
		Stroke.thrust_key(self, true)
		for frame in 13:
			Stroke.drag_arm(self, Vector2(0.0, 14.0 if frame < 6 else -34.0))
			await physics_frame
		await _capture("cave-torch-thrust-" + ("first-person" if first_person else "third-person"))
		Stroke.arm(self, false)
		Stroke.thrust_key(self, false)
		await _steps(30)


func _steps(count: int) -> void:
	for i in count:
		await physics_frame

func _verify_bear_swipe(leader: CharacterBody3D, cave: Node, bear: CharacterBody3D) -> void:
	if not is_instance_valid(bear):
		return
	var animation: AnimationPlayer = bear.get("_bite_player")
	if not _check(is_instance_valid(animation) and animation.has_animation(ShrineBear.SWIPE),
			"The live shrine guardian has the authored swipe"):
		return
	var home: Vector3 = bear.get("home_pos")
	bear.global_position = home
	bear.process_mode = Node.PROCESS_MODE_INHERIT
	bear.collision_layer = 1
	bear.set_meta("cave_attack_cd", 0.0)
	_place(leader, home + Vector3(0.0, 0.0, -1.92))
	var hp: float = leader.hp
	var hits := 0
	var hit_time := -1.0
	for frame in 100:
		await physics_frame
		if leader.hp < hp:
			hp = leader.hp
			hits += 1
			hit_time = animation.current_animation_position if animation.current_animation == ShrineBear.SWIPE else -1.0
	_check(hits == 1 and hit_time >= ShrineBear.CONTACT_BEGIN and hit_time <= ShrineBear.CONTACT_END + 0.017,
		"The paw only damages once during the authored contact window")
	_check(cave.is_active() and leader.is_on_floor() and leader.global_position.distance_to(home) < 3.8,
		"A landed swipe applies knockback on the shrine floor without snapping to the overworld")
	bear.process_mode = Node.PROCESS_MODE_DISABLED
	bear.collision_layer = 0
	bear.global_position = home
	state.spatial_index.update_wildlife(bear)


func _verify_bat_in_hall(bat: CharacterBody3D, leader: CharacterBody3D, controller: Node, cave: Node) -> void:
	if not is_instance_valid(bat):
		return
	var mark := leader.global_position
	var fauna: GDScript = cave.Fauna
	var animation: AnimationPlayer = bat.get("_bite_player")
	var skeleton: Skeleton3D = bat.get("cave_skeleton")
	bat.global_position = Layout.ORIGIN + Layout.BAT_PERCH
	bat.set_meta("cave_mode", "ORBIT")
	bat.set_meta("cave_timer", 0.0)
	bat.set_meta("cave_attack_cd", 0.0)
	bat.process_mode = Node.PROCESS_MODE_INHERIT
	_press(preferences.get_keybind("torch"))
	var lowest := bat.global_position.y
	var swooped := false
	var wings_clear := true
	var hp: float = leader.hp
	var hits := 0
	var hit_time := -1.0
	for frame in 82:
		await physics_frame
		lowest = minf(lowest, bat.global_position.y)
		swooped = swooped or bat.get_meta("cave_mode") == "SWOOP"
		for label: String in fauna.WING_TIPS:
			var tip: Vector3 = fauna._posed_probe(skeleton, label)
			wings_clear = wings_clear and tip.is_finite() and tip.y > 0.25 and cave.rock_hit(bat.global_position, tip).is_empty()
		if leader.hp < hp:
			hp = leader.hp
			hits += 1
			hit_time = animation.current_animation_position if animation.current_animation == &"Swoop" else -1.0
	print("Bat flight pose sample: low=", lowest, " saw_swoop=", swooped, " contact=", hit_time)
	_check(swooped and lowest < 3.5, "The Giant Bat uses Bone Hall's height for a readable diving attack")
	_check(wings_clear, "Both posed wings stay clear of the floor and rock through the live swoop")
	_check(hits == 1 and hit_time >= fauna.clip_time(fauna.BAT["begin"]) and hit_time <= fauna.clip_time(fauna.BAT["end"]) + 0.017,
		"The bat lands one hit during its authored swoop contact frames")
	_check(await _walk_to(leader, controller, [Vector2(0, 25)]), "Withdraw from the swooping bat through the Bone Hall portal")
	_place(leader, mark)
	await physics_frame
	bat.global_position = leader.global_position + Vector3(-3.8, 4.7, -4.0)
	bat.set_meta("cave_mode", "ORBIT")
	_press(preferences.get_keybind("torch"))
	await physics_frame
	await physics_frame
	_check(bat.get_meta("cave_mode") == "WARD" and animation.current_animation == &"TorchRecoil",
		"Relighting the torch wards off the bat and plays the wing recoil at close range")
	bat.global_position = Layout.ORIGIN + Vector3(-5.0, 5.0, 5.0)
	bat.process_mode = Node.PROCESS_MODE_DISABLED


func _verify_rebuilt_fauna(leader: CharacterBody3D, controller: Node, cave: Node, roster: Dictionary) -> void:
	var mark := leader.global_position
	var fauna: GDScript = cave.Fauna
	for specimen: Array in [["hall_hyena", fauna.HYENA, 1.48], ["cave_lion_alpha", fauna.LION, 1.86]]:
		var animal: CharacterBody3D = roster.get(specimen[0])
		if not _check(is_instance_valid(animal), "Live rebuilt predator " + str(specimen[0])):
			continue
		var animation: AnimationPlayer = animal.get("_bite_player")
		var skeleton: Skeleton3D = animal.get("cave_skeleton")
		_check(_gait_has_planted_feet(animation, skeleton, fauna), "%s plants all four feet through their walking stances" % animal.animal_name)
		var home: Vector3 = animal.get("home_pos")
		var attack: Dictionary = specimen[1]
		_place(leader, home + Vector3.BACK * float(specimen[2]))
		_place_animal(animal, home)
		leader.heal(leader.max_hp)
		animal.set_meta("cave_attack_cd", 0.0)
		animal.process_mode = Node.PROCESS_MODE_INHERIT
		animal.collision_layer = 1
		var hp: float = leader.hp
		var hits := 0
		var hit_time := -1.0
		var phases := {}
		for frame in 108:
			await physics_frame
			if animation.current_animation == attack["clip"]:
				phases[fauna.stage(attack, animation.current_animation_position)] = true
			if leader.hp < hp:
				hp = leader.hp
				hits += 1
				hit_time = animation.current_animation_position if animation.current_animation == attack["clip"] else -1.0
		_check(phases.size() == 4 and hits == 1 and hit_time >= fauna.clip_time(attack["begin"])
			and hit_time <= fauna.clip_time(attack["end"]) + 0.017,
			"%s shows all four attack phases and lands one hit at %.3f s within its contact frames" % [animal.animal_name, hit_time])
		animal.process_mode = Node.PROCESS_MODE_DISABLED
		animal.collision_layer = 0
		_place_animal(animal, home)
	await _verify_retreats(leader, controller, roster)
	var salamander: CharacterBody3D = roster.get("salamander")
	if is_instance_valid(salamander):
		var position: Vector3 = salamander.get("home_pos")
		_place(leader, Layout.ORIGIN + Vector3(-12.9, 0.04, -18.5))
		var phase: float = cave._cave_anim_clock * 0.25
		_place_animal(salamander, Layout.ORIGIN + Vector3(-14.9, 0.04, -20.0 if cos(phase) > 0.0 else -17.3))
		var before := salamander.global_position
		var hp: float = leader.hp
		salamander.process_mode = Node.PROCESS_MODE_INHERIT
		await _steps(72)
		var local := salamander.global_position - Layout.ORIGIN
		var animation: AnimationPlayer = salamander.get("_bite_player")
		_check(salamander.global_position.distance_to(before) > 0.10 and animation.current_animation == &"Crawl"
			and Layout.sector_at(Vector2(local.x, local.z)) == "Ford Inlet" and is_equal_approx(leader.hp, hp),
			"The non-hostile salamander crawls along the ford edge without attacking the nearby chieftain")
		salamander.process_mode = Node.PROCESS_MODE_DISABLED
		_place_animal(salamander, position)
	leader.heal(leader.max_hp)
	_place(leader, mark)
	await physics_frame


func _gait_has_planted_feet(animation: AnimationPlayer, skeleton: Skeleton3D, fauna: GDScript) -> bool:
	animation.play(&"GroundedWalk")
	animation.advance(0.0)
	for foot: String in ["Foot_ForeL", "Foot_ForeR", "Foot_HindL", "Foot_HindR"]:
		var bone := skeleton.find_bone(foot)
		if bone < 0:
			return false
		var base := skeleton.to_global(skeleton.get_bone_global_rest(bone).origin).y
		var planted := 0
		var swing := 0.0
		for frame in 24:
			animation.seek(fauna.clip_time(frame), true)
			skeleton.force_update_all_bone_transforms()
			var height := skeleton.to_global(skeleton.get_bone_global_pose(bone).origin).y - base
			if height < -0.035:
				return false
			if absf(height) <= 0.035:
				planted += 1
			swing = maxf(height, swing)
		if planted < 15 or swing < 0.07:
			return false
	return true


func _verify_retreats(leader: CharacterBody3D, controller: Node, roster: Dictionary) -> void:
	var routes := [
		["entrance_hyena", Vector2(2, 36), Vector2(4, 38.25), Vector2(4.5, 41.0)],
		["hall_hyena", Vector2(0, 19.5), Vector2(0, 22.0), Vector2(0, 25.0)],
		["flood_hyena", Vector2(-12, -1.5), Vector2(-12, -4.2), Vector2(-12, -8.4)],
		["cave_lion_alpha", Vector2(-12, -40), Vector2(-12, -37.6), Vector2(-12, -34.8)],
	]
	for route: Array in routes:
		var animal: CharacterBody3D = roster.get(route[0])
		if not is_instance_valid(animal):
			continue
		var home: Vector3 = animal.get("home_pos")
		var start: Vector2 = route[1]
		var bait: Vector2 = route[2]
		var retreat: Vector2 = route[3]
		_place(leader, Layout.ORIGIN + Vector3(bait.x, Layout.floor_y(bait) + 0.04, bait.y))
		_place_animal(animal, Layout.ORIGIN + Vector3(start.x, 0, start.y))
		animal.set_meta("cave_attack_cd", 0.0)
		animal.process_mode = Node.PROCESS_MODE_INHERIT
		animal.collision_layer = 1
		await _steps(8)
		_check(await _walk_to(leader, controller, [retreat]), "Withdraw from %s through the chamber boundary" % animal.animal_name)
		var local := animal.global_position - Layout.ORIGIN
		_check(Layout.sector_at(Vector2(local.x, local.z)) == Layout.sector_at(start), "%s stays in its encounter area after the retreat" % animal.animal_name)
		animal.process_mode = Node.PROCESS_MODE_DISABLED
		animal.collision_layer = 0
		_place_animal(animal, home)


func _verify_first_person(leader: CharacterBody3D, controller: Node, cave: Node) -> void:
	await _capture_views("entrance", leader, controller, Vector3(4.0, 2.75, 40.0))
	_press(preferences.get_keybind("pov_toggle"))
	for frame in 4:
		await physics_frame
	var view: Node = controller._fp_viewmodel
	_check(controller.is_first_person and view._offhand_mount.visible and not view._javelin_mount.visible
		and view._offhand_mount.get_parent() == view._left_pivot and view._spear_mount.get_parent() == view._right_pivot,
		"First-person spear and torch each occupy their own hand")
	_press(preferences.get_keybind("torch"))
	await physics_frame
	_check(view._offhand_mount.visible and not view._torch_flame.visible and not view._javelin_mount.visible,
		"Extinguishing the torch keeps the unlit torch in the left hand")
	_press(preferences.get_keybind("torch"))
	await physics_frame
	var shot_count: int = state.projectiles_container.get_child_count()
	_press(preferences.get_keybind("javelin"))
	for frame in 4:
		await physics_frame
	_check(state.projectiles_container.get_child_count() == shot_count and view._offhand_mount.visible
		and view._javelin_mount.visible and view._javelin_mount.get_parent() == view._right_pivot and not view._spear_mount.visible,
		"Windup puts the javelin alone on the right while the lit torch stays on the left")
	for frame in 20:
		if not controller.is_javelin_held():
			break
		await physics_frame
	_check(not controller.is_javelin_held() and state.projectiles_container.get_child_count() == shot_count + 1
		and view._offhand_mount.visible and not view._javelin_mount.visible and not view._spear_mount.visible,
		"Release launches one projectile, clears the right hand and keeps the torch alone on the left")

	for frame in 125:
		await physics_frame
	_check(state.projectiles_container.get_child_count() == shot_count, "The thrown javelin hits the cave shell and despawns")
	_check(not state.equip_unit_weapon(leader, "FLINT_DIRK") and leader.get_equipped_weapon_id() == "STONE_SPEAR",
		"The cave armory protects the loaned hand from dual-wield gear")
	state.factions[0]["stockpile"]["wooden_clubs"] = 1
	var swapped: bool = state.equip_unit_weapon(leader, "WOODEN_CLUB")
	await physics_frame
	await process_frame
	_check(swapped and view._built_weapon_id == "WOODEN_CLUB" and view._built_offhand_id == "TORCH"
		and view._torch_flame.visible and not view._javelin_mount.visible, "The live armory rebuild keeps the left-hand flame when swapping to a club")
	_check(state.equip_unit_weapon(leader, "STONE_SPEAR"), "The live armory restores the right-hand spear")
	_press(preferences.get_keybind("pov_toggle"))
	await physics_frame
	_check(not controller.is_first_person and cave.torch_lit and leader.is_on_floor(), "POV returns to third person with the torch and player grounded")


func _walk_to(leader: CharacterBody3D, controller: Node, targets: Array[Vector2]) -> bool:
	for target: Vector2 in targets:
		var at := leader.global_position - Layout.ORIGIN
		var offset := target - Vector2(at.x, at.z)
		controller.cam_yaw = rad_to_deg(atan2(-offset.x, -offset.y))
		_key(KEY_W, true)
		var reached := false
		for frame in 450:
			await physics_frame
			at = leader.global_position - Layout.ORIGIN
			offset = target - Vector2(at.x, at.z)
			controller.cam_yaw = rad_to_deg(atan2(-offset.x, -offset.y))
			if Vector2(at.x, at.z).distance_to(target) <= 0.34:
				reached = true
				break
		_key(KEY_W, false)
		leader.velocity = Vector3.ZERO
		if not reached:
			print("Route stalled at ", at, " while walking to ", target)
			return false
	return true


func _capture_views(label: String, leader: CharacterBody3D, controller: Node, look_local: Vector3) -> void:
	var from := leader.global_position - Layout.ORIGIN
	var direction := look_local - from
	controller.camera_pivot.global_position = leader.global_position + Vector3.UP * 1.4
	controller.cam_yaw = rad_to_deg(atan2(-direction.x, -direction.z))
	controller.cam_pitch = 20.0
	controller.target_cam_distance = 6.5
	for frame in 8:
		await process_frame
	await _capture(label + "-third-person")
	var cave: Node = state.world_node.cave_expedition
	var camera: Camera3D = controller.camera
	var pivot: Node3D = controller.camera_pivot
	_check(cave.rock_hit(pivot.global_position, camera.global_position).is_empty(),
		label + " third-person camera stays on the playable side of the rock")
	_press(preferences.get_keybind("pov_toggle"))
	var eye_height: float = leader.get_eye_height()
	controller.fp_pitch = rad_to_deg(atan2(direction.y - eye_height, Vector2(direction.x, direction.z).length()))
	await process_frame
	await _capture(label + "-first-person")
	_check(controller.is_first_person and absf(camera.global_position.y - leader.global_position.y - eye_height) < 0.12
		and cave.rock_hit(leader.global_position + Vector3.UP * 0.2, camera.global_position).is_empty(),
		label + " first-person camera stays at eye height in the playable volume")
	_press(preferences.get_keybind("pov_toggle"))
	await process_frame


func _review_capture_directory() -> String:
	if "--capture-review" in OS.get_cmdline_user_args():
		for argument: String in OS.get_cmdline_user_args():
			if argument.begins_with("--out-dir="):
				return argument.trim_prefix("--out-dir=")
	return ""


func _capture(label: String) -> void:
	var directory := _review_capture_directory()
	if directory.is_empty():
		return
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	var result := picture.save_png(directory.path_join(label + ".png"))
	_check(result == OK, "Captured " + label)


func _verify_recruitment_and_hunt(leader: CharacterBody3D, controller: Node, cave: Node, exterior: Vector3) -> void:
	_place(leader, exterior + Vector3.UP * 0.06)
	for frame in 60:
		await physics_frame
		if cave.can_enter(leader, controller):
			break
	_press(preferences.get_keybind("interact"))
	if not _check(cave.is_active(), "The safe exterior is still a usable entrance"):
		return
	for actor: Node in state.wildlife_container.get_children():
		if not str(actor.get("cave_actor_id")).is_empty():
			actor.process_mode = Node.PROCESS_MODE_DISABLED
			actor.collision_layer = 0
	var deeproot: Node3D = cave._find_cave_kin("deeproot_listener")
	var gloomcap: Node3D = cave._find_cave_kin("gloomcap_tender")
	if not _check(is_instance_valid(deeproot) and is_instance_valid(gloomcap), "Both adults are available on the return visit"):
		return
	_check(not gloomcap.has_meta("cave_retreat_started"), "Cave dwellers wait for an approach before withdrawing")
	var origin: Vector3 = cave.INTERIOR_ORIGIN
	_place(leader, gloomcap.global_position + Vector3(0.0, 0.0, 1.45))
	for frame in 10:
		await physics_frame
	_place(leader, origin + Vector3(20.0, 0.04, 11.0))
	for frame in 10:
		await physics_frame
	_check(gloomcap.has_meta("cave_retreat_started"), "Backing away after an approach triggers withdrawal")
	var faction: Dictionary = state.factions[0]
	faction["is_founded"] = true
	faction["level"] = 2
	faction["resources"]["food"] = 100.0
	deeproot.food_offer_count = FeralRecruitment.FOOD_OFFER_GUARANTEE_OFFERS
	deeproot.food_offer_cd = 0.0
	_place(leader, deeproot.global_position + Vector3(-1.35, 0.0, -0.2))
	var food_before: float = faction["resources"]["food"]
	_press(preferences.get_keybind("interact"))
	_check(deeproot.faction_id == 0 and faction["resources"]["food"] < food_before
		and cave.recruited_cave_kin_ids.has("deeproot_listener") and deeproot.curated_outfit_id == "deeproot",
		"Peaceful Interact uses the food offer and keeps the recruit's curated appearance")

	var hyena: Node3D = cave._find_cave_actor("cave_hyena_den")
	if is_instance_valid(hyena):
		var hide_before: float = faction["resources"]["hide"]
		hyena.take_damage(hyena.max_hp * 4.0, leader, 0)
		_check(hyena.is_dead and cave.defeated_encounters.has("cave_hyena_den") and faction["resources"]["hide"] > hide_before,
			"A cave hunt awards existing wildlife yields and records the defeated encounter")
	var bear: Node3D = cave._find_cave_actor(cave.SHRINE_BOSS_ID)
	if _check(is_instance_valid(bear), "The provisional bear occupies the Shrine Cavern"):
		var at := bear.global_position
		var before: float = bear.hp
		bear.set_physics_process(false)
		leader.equip_loadout("STONE_SPEAR")
		controller.set_first_person(true)
		await _combat_reset(leader, controller, at + Vector3.BACK * 1.8, Vector3.FORWARD)
		await Stroke.thrust(self)
		_check(bear.hp < before, "A live Stone Spear thrust hits the shrine guardian for %.1f" % (before - bear.hp))
		controller.set_first_person(false)
		bear.set_physics_process(true)
		bear.take_damage(bear.max_hp * 4.0, leader, 0)
		_place(leader, origin + Layout.SHRINE + Vector3.UP * 0.04)
		var flint_before: float = faction["resources"]["flint"]
		_press(preferences.get_keybind("interact"))
		_press(preferences.get_keybind("interact"))
		_check(cave.shrine_claimed and is_equal_approx(float(faction["resources"]["flint"]), flint_before + cave.SHRINE_FLINT_REWARD),
			"Defeating the guardian unlocks the shrine's one-time offering")
	_place(leader, origin + Layout.SHORTCUT_GATE + Vector3(-1.1, 0.04, -0.8))
	_check(await _walk_to(leader, controller, [Vector2(Layout.SHORTCUT.x, Layout.SHORTCUT.z)]),
		"Victory clears the stone gate and the return passage becomes walkable")
	_press(preferences.get_keybind("pov_toggle"))
	await process_frame
	_press(preferences.get_keybind("interact"))
	await process_frame
	_check(not cave.is_active() and leader.global_position.distance_to(exterior) < 8.0 and deeproot.faction_id == 0
		and not cave.is_cave_position(deeproot.global_position) and Portraits.get_portrait(deeproot).resource_path.contains("deeproot"),
		"The shortcut returns the chieftain and recruited adult to the original entrance")
	var hands: Node = controller._fp_viewmodel
	_check(hands._built_offhand_id == "WOOD_SHIELD" and hands._offhand_mount.visible and hands._torch_flame == null,
		"First-person exit removes the torch and restores the parked shield")
	_press(preferences.get_keybind("pov_toggle"))
	var saved_id: int = deeproot.unit_id
	_press(KEY_F9)
	_press(KEY_F10)
	for frame in 5:
		await process_frame
	leader = state.get_faction_leader(0)
	controller = state.player_controller
	cave = state.world_node.cave_expedition
	deeproot = cave._find_cave_kin("deeproot_listener")
	_check(is_instance_valid(deeproot) and deeproot.faction_id == 0 and deeproot.unit_id == saved_id
		and deeproot.curated_outfit_id == "deeproot", "Reload keeps the recruit's identity and appearance")
	_place(leader, exterior + Vector3.UP * 0.06)
	for frame in 65:
		await physics_frame
		if cave.can_enter(leader, controller):
			break
	_press(preferences.get_keybind("interact"))
	var adult_count := 0
	for unit: Node in state.units_container.get_children():
		if unit.get("cave_kin_id") == "deeproot_listener":
			adult_count += 1
	_check(cave.is_active() and adult_count == 1 and cave.shrine_claimed and not is_instance_valid(cave._find_cave_actor("cave_hyena_den"))
		and not is_instance_valid(cave._find_cave_actor(cave.SHRINE_BOSS_ID)),
		"Re-entry after reload does not duplicate a recruit or a defeated encounter")


func _uses_clip(rig: Node, name: String) -> bool:
	return is_instance_valid(rig) and str(rig._current_clip).ends_with(name)


func _clip_advances(rig: Node, name: String) -> bool:
	var first := -1.0
	for frame in 32:
		await physics_frame
		if not _uses_clip(rig, name):
			continue
		var at: float = rig._animation.current_animation_position
		if first < 0.0:
			first = at
		elif at - first > 0.06:
			return true
	return false


func _held_weapon(unit: Node, id: String) -> bool:
	if not is_instance_valid(unit) or unit.get_equipped_weapon_id() != id:
		return false
	var rig: Node = unit.get("_skinned_trial")
	if not is_instance_valid(rig):
		return false
	var mount: BoneAttachment3D = rig._skeleton.get_node_or_null("Weapon")
	return is_instance_valid(mount) and mount.bone_name == "Hand.R" and mount.get_child_count() > 0


func _hold(key: Key, frames: int, target_z: float = -INF) -> float:
	_key(key, true)
	var peak := 0.0
	for frame in frames:
		await physics_frame
		var leader: Node3D = state.get_faction_leader(0)
		peak = maxf(peak, leader.global_position.y)
		if leader.global_position.z <= target_z:
			break
	_key(key, false)
	return peak


func _wait_for_campaign() -> bool:
	var deadline := Time.get_ticks_msec() + 120000
	while title._launching and Time.get_ticks_msec() < deadline:
		await process_frame
	for frame in 8:
		await process_frame
	var loaded: bool = not title._launching and state.game_active == true and is_instance_valid(state.get_faction_leader(0))
	if not loaded:
		print("TITLE status: ", title._status.text, " launching=", title._launching)
	return loaded


func _check_restored(at: Vector3, fuel: float, empty: bool, path: String) -> void:
	var leader: CharacterBody3D = state.get_faction_leader(0)
	var cave: Node = state.world_node.cave_expedition
	print(path, " restored: pos=", leader.global_position, " expected=", at, " fuel=", cave.torch_fuel, " expected=", fuel,
		" active=", cave.is_active(), " lit=", cave.torch_lit, " offhand=", leader.get_equipped_offhand_id())
	_check(cave.room_state == "FLOODED" and cave.flint_claimed and cave.discovery_claimed, "%s restores flood and reward flags" % path)
	_check(cave.is_active() and cave.torch_lit != empty and absf(cave.torch_fuel - fuel) < 0.4
		and leader.global_position.distance_to(at) < 1.0 and leader.get_equipped_offhand_id() == "TORCH",
		"%s restores the chamber position, fuel, flame and loaned Hand.L" % path)
	var restored_actors := 0
	var stats_match := true
	for animal: Node3D in state.wildlife_container.get_children():
		if not str(animal.get("cave_actor_id")).is_empty() and cave.is_valid_saved_actor_position(animal.global_position):
			restored_actors += 1
			var vitals: Array = wildlife_vitals.get(str(animal.get("cave_actor_id")), [])
			var matches: bool = vitals.size() == 4 and is_equal_approx(animal.hp, float(vitals[0])) \
				and is_equal_approx(animal.max_hp, float(vitals[1])) and animal.animal_name == vitals[2] and animal.is_aggro == vitals[3]
			stats_match = stats_match and matches
	var restored_residents := 0
	for unit: Node3D in state.units_container.get_children():
		if not str(unit.get("cave_kin_id")).is_empty() and cave.is_valid_saved_actor_position(unit.global_position):
			restored_residents += 1
	_check(restored_actors == 9 and restored_residents == 3,
		"%s rebuilds all twelve cave inhabitants at playable heights (wildlife %d, residents %d)" % [path, restored_actors, restored_residents])
	_check(restored_actors == 9 and stats_match, "%s preserves authored cave wildlife stats and the bear's damage" % path)


func _place(leader: CharacterBody3D, position: Vector3) -> void:
	leader.global_position = position
	leader.velocity = Vector3.ZERO
	state.spatial_index.update_unit(leader)


func _press(key: Key) -> void:
	_key(key, true)
	_key(key, false)


func _key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _check(ok: bool, label: String) -> bool:
	checks += 1
	if ok:
		print("PASS " + label)
	else:
		failures += 1
		push_error("FAIL " + label)
	return ok


func _finish() -> void:
	if is_instance_valid(title):
		root.remove_child(title)
		title.queue_free()
	if failures == 0:
		print("CAVE EXPEDITION VERIFICATION PASSED (%d checks)" % checks)
	quit(0 if failures == 0 else 1)
