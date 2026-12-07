extends SceneTree
## Waking Hollow Phases 1-2: the walkable blockout, the cave-mouth New Game start and objective card, the held
## clock, emergence, founding anywhere, Skip and the optional v5 state. Drives the live title buttons, the mouth
## and in-cave Interact, the crouch key, the HUD Skip button, F9, F10 and title Continue. Walks the whole route
## on foot, including the low lip, the closed bone gate and the chasm. Phase 2: Room 1's gathers by the card's
## button and the Interact key, the whelp by the pebble key, the guard key and fists, the Fallen Hunter's spear
## and shield, the javelin key into the hide target, both gallery hyenas, and their v5 keys on warm and cold loads. With --capture-review it also writes
## matched first- and third-person captures of each room for Owner playtest A.

const Layout = preload("res://scripts/systems/opening_cavern_layout.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const AwakeningGuide = preload("res://scripts/core/awakening_guide.gd")
const FeralRecruitment = preload("res://scripts/core/feral_recruitment.gd")
const SAVE_PATH := "user://christ_fallow_save.json"

var state: Node
var preferences: Node
var title: Node
var out_dir := ""
var checks := 0
var failures := 0
var log_lines: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/") or FileAccess.file_exists(SAVE_PATH):
		push_error("Use run-case.ps1 with an isolated empty save slot.")
		quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out-dir=") and "--capture-review" in OS.get_cmdline_user_args():
			out_dir = argument.trim_prefix("--out-dir=")
	state = root.get_node("GameState")
	preferences = root.get_node("Preferences")
	state.notification_pushed.connect(func(msg: String, _severity: String) -> void: log_lines.append(msg))
	title = (load("res://scenes/ui/title_screen.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await process_frame
	_check_save_rules()
	if await _new_game("Awaken at the Waking Hollow"):
		await _campaign_full_route()
	if await _return_and_new_game("Awaken at the Waking Hollow"):
		await _campaign_skip_inside()
	if await _return_and_new_game("Awaken in the Valley"):
		await _campaign_valley_start()
	_finish()


## Whether any event-log line pushed since the run began contains this text.
func _log_contains(text: String) -> bool:
	for line: String in log_lines:
		if line.contains(text):
			return true
	return false


# ---- Campaign A: the whole route, saves, emergence and founding -----------------------------------

func _campaign_full_route() -> void:
	var cavern: Node = state.opening_cavern()
	var leader: CharacterBody3D = state.get_faction_leader(0)
	var controller: Node = state.player_controller
	var hud: Control = state.hud_controller
	_check(cavern.is_pending() and cavern.mouth_position.is_finite(), "New Game at the Waking Hollow places the cave mouth and starts the opening")
	_check(_near(leader.global_position, cavern._exterior_spawn(), 0.6), "The chieftain starts just outside the cave mouth")
	_check_landmarks_kept(cavern)
	var to_mouth: Vector3 = (cavern.mouth_target() - leader.global_position) * Vector3(1, 0, 1)
	var forward := -leader.global_transform.basis.z
	_check(forward.dot(to_mouth.normalized()) > 0.9, "The chieftain and camera face the cave mouth")
	_check(hud._tutorial_panel.visible and hud._tutorial_title.text == "The Waking Hollow"
		and hud._tutorial_progress.text.count("[ ]") == 5 and hud._tutorial_progress.text.contains("Defeat Bone-Tooth"),
		"The objective card lists the five opening steps, none done")
	_check(hud._tutorial_body.text.contains("[%s]" % preferences.keybind_text("interact")) and hud._tutorial_body.text.contains("enter"),
		"The card says to enter the cave with the live Interact key")
	_check(hud._objective_label.text == "Objective: Enter the cave." and hud._grace_label.text.ends_with("waiting"),
		"The top banner names the first opening step and shows the waiting Peace Buffer")
	var target: Dictionary = AwakeningGuide.get_objective_target(state)
	_check(target["has_position"] == true and _near(target["position"], cavern.mouth_target(), 0.1), "The guide beacon points at the cave mouth")
	var clock: float = state.time_of_day
	var grace: float = state.bandit_grace_remaining
	await _steps(150)
	_check(is_equal_approx(state.time_of_day, clock) and is_equal_approx(state.bandit_grace_remaining, grace) and state.day_count == 1
		and absf(clock - 7.5) < 0.01, "The clock holds at 07:30 on Day 1 and the Peace Buffer waits")
	_check(cavern._prompt != null and cavern._prompt.visible and cavern._prompt.text.contains("Enter the Waking Hollow"),
		"The mouth shows the Enter prompt")
	var beacon: Node = controller.get_tutorial_beacon()
	_check(cavern._prompt.fixed_size and cavern._prompt.no_depth_test
		and is_instance_valid(beacon) and beacon.is_beacon_visible() and str(beacon.get_prompt_text()).is_empty(),
		"The large mouth sign is the only prompt at the start: the guide beacon borrows no [E] Harvest")
	_check(state.get_faction_units(-1, false).is_empty() and not _log_contains("Approach wanderers"),
		"The cave start places none of the valley start's Day 1 wanderers and the log does not ask for any")
	_check(FeralRecruitment.opening_blocks_recruiting(state) and _log_contains("Take in the Waking Hollow's captive"),
		"Recruiting anyone else waits until the chieftain has left the cave")
	_check(leader._leader_nameplate != null and leader._leader_nameplate.visible and leader._leader_nameplate.fixed_size and leader._leader_nameplate.pixel_size < 0.002,
		"The player's own Chieftain nameplate is the smaller size")
	hud._overlays.toggle_pause()
	await _steps(2)
	_check(hud._overlays.is_pause_visible() and not hud._overlays._pause_checkpoint.visible,
		"Outside the cave the pause menu offers no Return to Last Checkpoint")
	hud._overlays.toggle_pause()
	await _steps(2)
	await _capture_pair("01-cave-mouth", leader, controller, cavern.mouth_target() + Vector3.UP * 1.5)

	# Warm and cold loads before entering keep the mouth, the pending objectives and the held clock.
	var mouth: Vector3 = cavern.mouth_position
	var spawn := leader.global_position
	_press(KEY_F9)
	await _steps(2)
	_export_kit_save("01-cave-mouth")
	leader.global_position = spawn + Vector3(5.0, 0.0, 5.0)
	state.spatial_index.update_unit(leader)
	_press(KEY_F10)
	await _steps(8)
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	_check(cavern.is_pending() and not cavern.entered and _near(cavern.mouth_position, mouth, 0.01)
		and _near(leader.global_position, spawn, 1.0) and absf(state.time_of_day - 7.5) < 0.01, "Warm F10 outside keeps the mouth, objectives and held clock")

	# Enter by Interact at the mouth.
	_press(preferences.get_keybind("interact"))
	await _steps(4)
	_check(cavern.is_active() and _near(leader.global_position - Layout.ORIGIN, Layout.SPAWN, 0.8) and cavern.entered,
		"Interact at the mouth enters the Waking Hollow")
	_check(state.world_node._cave_lighting_active and state.active_interior() == cavern, "The cave lighting is on and the cavern is the active interior")
	_check(hud._tutorial_progress.text.begins_with("[x] Enter the cave"), "The card ticks Enter the cave")
	_check(_near(state.get_faction_world_anchor(0), cavern.mouth_target(), 0.1), "The map anchor stays at the cave mouth while inside")
	controller.enter_build_mode("CAMPFIRE")
	_check(not controller.is_build_mode, "Build mode is refused inside the cave")
	_press(preferences.get_keybind("torch"))
	await _steps(1)
	_check(not cavern.torch_lit and leader.get_equipped_offhand_id() != "TORCH", "The torch key changes nothing in the lit Waking Hollow")
	await _capture_pair("02-waking-hollow", leader, controller, Layout.ORIGIN + Vector3(0, 1.5, 40))
	await _check_route_pointer(cavern, leader, controller, 1, "From the mouth tunnel the ground arrow points into the Waking Hollow")

	# Step back outside and return.
	if await _walk_to(leader, controller, [Vector2(0, 61.6)]):
		_press(preferences.get_keybind("interact"))
		await _steps(4)
	_check(not cavern.is_active() and _near(leader.global_position, cavern._exterior_spawn(), 1.0)
		and not state.world_node._cave_lighting_active and absf(state.time_of_day - 7.5) < 0.01,
		"Interact at the entry steps back outside with the clock still held")
	_press(preferences.get_keybind("interact"))
	await _steps(4)
	_check(cavern.is_active(), "Interact at the mouth goes back in")

	# Room 1: three hand gathers by the embers, by the card's button and by the Interact key.
	await _room_one_gathers(cavern, leader, controller, hud)

	# Room 1 to the low lip, which needs a crouch.
	_check(await _walk_to(leader, controller, [Vector2(0, 50), Vector2(0, 44), Vector2(5, 37), Vector2(8, 34.5)]),
		"Walks from the mouth tunnel through the Waking Hollow into the Crawl Run")
	var stalled := not await _walk_to(leader, controller, [Vector2(14, 28.5)], 220)
	var at := leader.global_position - Layout.ORIGIN
	_check(stalled and at.z > 29.0, "Standing, the chieftain cannot pass under the low lip")
	await _capture_pair("03-crawl-run-lip", leader, controller, Layout.ORIGIN + Layout.LIP + Vector3.UP * 0.8)
	_press(preferences.get_keybind("crouch"))
	await _steps(2)
	_check(leader.is_crouching, "The crouch key crouches")
	# The whelp holds still while the route walk passes the lip; its lesson follows in the nook.
	var whelp: Node3D = _foe(cavern, "waking_whelp")
	if whelp != null:
		whelp.set_physics_process(false)
	_check(await _walk_to(leader, controller, [Vector2(11.5, 30.5), Vector2(14, 28.5), Vector2(18, 23)]),
		"Crouched, the chieftain passes the low lip into the Whelp Nook")
	_press(preferences.get_keybind("crouch"))
	await _steps(3)
	_check(not leader.is_crouching, "The chieftain stands again in the Whelp Nook")
	await _room_two_whelp(cavern, leader, controller, hud)

	# Room 3: the Fallen Hunter's remains, his spear and shield, and the hide target.
	_check(await _walk_to(leader, controller, [Vector2(19.5, 17), Vector2(19.5, 11), Vector2(20, 5), Vector2(21.5, 5.8)]),
		"Walks the Hunter Passage into the Fallen Hunter")
	await _steps(3)
	var cache_label: Label3D = cavern._labels.get("CacheMarker")
	_check(cavern._hunter_gear.visible and cache_label.visible and cache_label.text.contains("[%s]" % preferences.keybind_text("interact"))
		and not cache_label.text.contains("stand-in") and hud._tutorial_body.text.contains("Fallen Hunter"),
		"The Fallen Hunter's remains hold the spear and shield, with an Interact prompt and the card's coaching")
	_check(hud._tutorial_action.visible and hud._tutorial_action.text.begins_with("Take the spear and shield"),
		"Beside the remains the card offers Take the spear and shield")
	_press(preferences.get_keybind("interact"))
	await _steps(3)
	_check(cavern.cache_taken and leader.get_equipped_weapon_id() == "STONE_SPEAR" and leader.get_equipped_offhand_id() == "WOOD_SHIELD"
		and not cavern._hunter_gear.visible and not hud._tutorial_action.visible,
		"Interact at the Fallen Hunter's remains equips the Stone Spear and Wood Shield")
	await _room_three_target(cavern, leader, controller, hud)
	await _capture_pair("04-fallen-hunter", leader, controller, Layout.ORIGIN + Vector3(19, 1.5, -6))

	# Room 4: two gallery hyenas at once, then the chasm keeps the captive in sight and out of reach.
	for foe_id: String in ["waking_gallery_a", "waking_gallery_b"]:
		var hyena: Node3D = _foe(cavern, foe_id)
		if hyena != null:
			hyena.set_physics_process(false)
	_check(await _walk_to(leader, controller, [Vector2(20, 2), Vector2(22.5, -6), Vector2(24, -12)]),
		"Walks into the Gallery Approach")
	await _room_four_gallery(cavern, leader, controller, hud)
	_check(await _walk_to(leader, controller, [Vector2(26, -21), Vector2(25, -28)]),
		"Walks the Gallery Approach into the Trial Gallery")
	stalled = not await _walk_to(leader, controller, [Vector2(25, -37)], 200)
	at = leader.global_position - Layout.ORIGIN
	_check(stalled and at.z > -32.4 and at.y > -0.3, "The chasm lip stops the chieftain on the gallery side")
	await _capture_pair("05-trial-gallery-chasm", leader, controller, Layout.ORIGIN + Vector3(25, 1.0, -43.5))

	# Warm and cold loads inside keep the room, the cache and the active cavern.
	_check(cavern.checkpoint >= 3, "The checkpoint reaches the Trial Gallery")
	# Return to Last Checkpoint from the pause menu puts the chieftain back in the furthest room reached.
	cavern._teleport(leader, Layout.ORIGIN + Layout.SPAWN, controller)
	await _steps(2)
	hud._overlays.toggle_pause()
	await _steps(2)
	var back_button: Button = hud._overlays._pause_checkpoint
	_check(hud._overlays.is_pause_visible() and back_button.visible and back_button.text == "Return to Last Checkpoint",
		"Inside the cave the pause menu offers Return to Last Checkpoint")
	back_button.pressed.emit()
	await _steps(4)
	_check(not hud._overlays.is_pause_visible() and not state.is_paused and _near(leader.global_position, cavern._checkpoint_position(), 0.8)
		and cavern.is_active() and cavern.cache_taken and leader.is_on_floor(),
		"Return to Last Checkpoint resumes in the Trial Gallery with progress kept")
	await _walk_to(leader, controller, [Vector2(27, -22)])
	var saved_inside := leader.global_position
	_press(KEY_F9)
	await _steps(2)
	_export_kit_save("02-trial-gallery")
	var saved: Dictionary = _saved_block()
	_check(saved.get("active") == true and saved.get("cache_taken") == true and int(saved.get("checkpoint", 0)) >= 3,
		"F9 inside writes the active cavern, cache and checkpoint")
	_check(saved.get("gathered") == ["cave_forage", "deadwood", "flint_nodule"]
		and saved.get("defeated") == ["waking_gallery_a", "waking_gallery_b", "waking_whelp"] and saved.get("target_struck") == true,
		"F9 inside writes the three gathers, the three defeated foes and the struck target")
	var foe_wildlife := 0
	for entry: Variant in _saved_raw().get("wildlife", []):
		if str((entry as Dictionary).get("cave_actor_id", "")).begins_with("waking_"):
			foe_wildlife += 1
	_check(foe_wildlife == 0, "The cavern's foes are never written as wildlife")
	cavern.cache_taken = false
	cavern.checkpoint = 0
	cavern.gathered.clear()
	cavern.defeated.clear()
	cavern.target_struck = false
	cavern._teleport(leader, Layout.ORIGIN + Layout.SPAWN, controller)
	_press(KEY_F10)
	await _steps(8)
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	_check(cavern.is_active() and cavern.cache_taken and _near(leader.global_position, saved_inside, 1.0) and leader.is_on_floor(),
		"Warm F10 inside resumes in the Trial Gallery with the cache taken")
	_check(_phase_two_restored(cavern), "Warm F10 keeps the gathers taken, the target struck and every defeated foe gone")
	if not await _cold_continue("inside the cavern"):
		return
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	controller = state.player_controller
	hud = state.hud_controller
	_check(cavern.is_active() and cavern.cache_taken and _near(leader.global_position, saved_inside, 1.0) and leader.is_on_floor()
		and state.world_node._cave_lighting_active and absf(state.time_of_day - 7.5) < 0.01,
		"Cold Continue inside resumes in the Trial Gallery, lit, with the clock held")
	_check(hud._tutorial_title.text == "The Waking Hollow" and hud._tutorial_progress.text.begins_with("[x] Enter the cave"),
		"Cold Continue restores the objective card")
	_check(_phase_two_restored(cavern), "Cold Continue keeps the gathers taken, the target struck and every defeated foe gone")

	# Room 5: the bone gate holds until Bone-Tooth falls.
	_check(await _walk_to(leader, controller, [Vector2(36, -24), Vector2(42, -25), Vector2(47, -27), Vector2(53, -33)]),
		"Walks the Den Approach into Bone-Tooth's Den")
	stalled = not await _walk_to(leader, controller, [Vector2(48, -44)], 200)
	at = leader.global_position - Layout.ORIGIN
	_check(stalled and _side_of_gate(at) < 0.0, "The closed bone gate blocks the way on")
	_check(await _walk_to(leader, controller, [Vector2(55, -31)]), "Walks back into the den")
	await _capture_pair("06-bone-tooth-den", leader, controller, Layout.ORIGIN + Layout.DEN + Vector3.UP * 1.0 + Vector3(-1.0, 0, 0))
	var level_before: int = PerkSystem.get_level(state.factions[0])
	_press(preferences.get_keybind("interact"))
	await _steps(3)
	_check(cavern.boss_defeated and level_before == 1 and PerkSystem.get_level(state.factions[0]) == 2,
		"Interact at Bone-Tooth's stand-in defeats him and reaches Tribal Level 2")
	_check(hud._tutorial_progress.text.contains("[x] Defeat Bone-Tooth"), "The card ticks Defeat Bone-Tooth")
	await _check_route_pointer(cavern, leader, controller, Layout.ROUTE_DEN + 1, "After Bone-Tooth the ground arrow points to the bone gate and the Captive Pen")
	_check(await _walk_to(leader, controller, [Vector2(53, -38.5), Vector2(48, -44), Vector2(40, -46), Vector2(31, -45.5), Vector2(27, -44)]),
		"The open gate leads through to the Captive Pen")
	await _capture_pair("07-captive-pen", leader, controller, Layout.ORIGIN + Vector3(25, 1.0, -31))
	_press(preferences.get_keybind("interact"))
	await _steps(3)
	_check(cavern.tribesman_taken and hud._tutorial_progress.text.contains("[x] Take in a tribesman"),
		"Interact at the captive's stand-in takes in a tribesman")

	# Room 7: climb out, the rockfall seals the cave, and the clock starts.
	_check(await _walk_to(leader, controller, [Vector2(24, -50), Vector2(23, -57), Vector2(23, -60.6)]),
		"Climbs the Exit Slope")
	await _capture_pair("08-exit-slope", leader, controller, Layout.ORIGIN + Layout.EXIT + Vector3(0, 1.4, -1.5))
	var units_before: int = state.get_faction_units(0).size()
	_press(preferences.get_keybind("interact"))
	await _steps(6)
	_check(not cavern.is_active() and cavern.left_cave and not cavern.is_cave_position(leader.global_position)
		and not state.world_node._cave_lighting_active and cavern._rubble.visible, "Interact at the exit climbs out and a rockfall seals the mouth")
	_check(state.get_faction_units(0).size() == units_before + 1, "The freed captive follows the chieftain out")
	_check(leader.global_position.distance_to(cavern.mouth_position) < 12.0, "The Exit Slope comes out beside the original mouth")
	_check(hud._tutorial_progress.text.contains("[x] Leave the cave") and hud._tutorial_body.text.contains("Campfire anywhere"),
		"The card ticks Leave the cave and says to found a home anywhere")
	target = AwakeningGuide.get_objective_target(state)
	_check(str(target["highlight_hud"]) == "BUILD" and str(target["highlight_building"]) == "CAMPFIRE", "The guide highlights Build and the Campfire")
	clock = state.time_of_day
	grace = state.bandit_grace_remaining
	await _steps(120)
	_check(state.time_of_day > clock and state.bandit_grace_remaining < grace, "The clock and Peace Buffer run after emergence")
	_check(not FeralRecruitment.opening_blocks_recruiting(state), "Recruiting opens up once the chieftain has left the cave")
	await _capture_pair("09-emergence-sealed", leader, controller, cavern.mouth_target() + Vector3.UP * 1.2)
	await _stand(leader, cavern._exterior_spawn())
	_press(preferences.get_keybind("interact"))
	await _steps(3)
	_check(not cavern.is_active() and cavern._prompt.text.contains("sealed"), "The sealed mouth cannot be entered again")

	# The sealed state survives a cold load.
	_press(KEY_F9)
	await _steps(2)
	if not await _cold_continue("after emergence"):
		return
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	controller = state.player_controller
	_check(cavern.is_pending() and cavern.left_cave and cavern._rubble.visible and not cavern.is_active()
		and state.get_faction_units(0).size() == units_before + 1 and not state.is_world_held(), "Cold Continue after emergence keeps the seal, the follower and a running clock")

	# Found a home well away from the Awakening clearing.
	var camp: Vector3 = state.valley_layout.camp_position(0)
	var away := (leader.global_position - camp) * Vector3(1, 0, 1)
	var far_spot: Vector3 = cavern._find_safe_world_position(camp + (away.normalized() if away.length() > 1.0 else Vector3.RIGHT) * 40.0)
	await _stand(leader, far_spot)
	controller.target_cam_distance = 10.0
	controller.cam_pitch = 35.0
	await _steps(10)
	state.factions[0]["resources"]["wood"] = maxf(float(state.factions[0]["resources"]["wood"]), 20.0)
	controller.enter_build_mode("CAMPFIRE")
	await _steps(2)
	var view: Vector2 = root.get_visible_rect().size
	var motion := InputEventMouseMotion.new()
	motion.position = view * Vector2(0.5, 0.62)
	motion.global_position = motion.position
	root.push_input(motion, true)
	await _steps(3)
	_click(view * Vector2(0.5, 0.62))
	await _steps(6)
	var founded_at: Vector3 = state.factions[0].get("camp_position", camp)
	_check(state.factions[0]["is_founded"] == true and founded_at.distance_to(camp) > 25.0,
		"A Campfire founds the tribe well away from the Awakening clearing")
	await _steps(4)
	_check(cavern.state == "completed" and not state.hud_controller._tutorial_title.text.begins_with("The Waking Hollow"),
		"Founding completes the opening and hands over to the Awakening Guide")


# ---- Phase 2 room beats -----------------------------------------------------------------------

## Room 1: the forage by the card's button, the flint nodule and deadwood by the Interact key.
func _room_one_gathers(cavern: Node, leader: CharacterBody3D, controller: Node, hud: Control) -> void:
	var interact_key := "[%s]" % preferences.keybind_text("interact")
	var shown := true
	for gather_id: String in cavern.GATHER_ORDER:
		var label: Label3D = cavern._labels.get("Gather_" + gather_id)
		shown = shown and (cavern._gather_props[gather_id] as Node3D).visible and label != null and label.text.contains(interact_key)
	_check(shown, "Room 1 shows the cave forage, flint nodule and deadwood, each with an Interact prompt")
	_check(_foe(cavern, "waking_whelp") != null and _foe(cavern, "waking_gallery_a") != null and _foe(cavern, "waking_gallery_b") != null,
		"The whelp waits in the Whelp Nook and two hyenas in the Trial Gallery")
	var resources: Dictionary = state.factions[0]["resources"]
	var harvests: int = state.tutorial_harvest_count
	var food := float(resources.get("food", 0.0))
	_check(await _walk_to(leader, controller, [Vector2(0, 50), Vector2(-5.6, 44.2)]), "Walks to the cave forage")
	await _steps(3)
	_check(hud._tutorial_body.text.contains("(0/3)") and hud._tutorial_body.text.contains(interact_key) and hud._tutorial_action.visible
		and hud._tutorial_action.text == "Gather cave forage  %s" % interact_key,
		"Beside the forage the card coaches the gathers and offers Gather cave forage with the Interact key")
	hud._tutorial_action.pressed.emit()
	await _steps(2)
	_check(cavern.gathered.has("cave_forage") and not (cavern._gather_props["cave_forage"] as Node3D).visible
		and is_equal_approx(float(resources["food"]), food + 2.0) and state.tutorial_harvest_count == harvests + 1,
		"The card's button gathers the forage: +2 Food and one harvest credit")
	var flint := float(resources.get("flint", 0.0))
	_check(await _walk_to(leader, controller, [Vector2(2.2, 48.0)]), "Walks to the flint nodule")
	_press(preferences.get_keybind("interact"))
	await _steps(2)
	_check(cavern.gathered.has("flint_nodule") and is_equal_approx(float(resources["flint"]), flint + 1.0)
		and state.tutorial_harvest_count == harvests + 2, "The Interact key picks up the flint nodule: +1 Flint and a second credit")
	var wood := float(resources.get("wood", 0.0))
	_check(await _walk_to(leader, controller, [Vector2(-1.3, 40.6)]), "Walks to the deadwood")
	_press(preferences.get_keybind("interact"))
	await _steps(3)
	_check(cavern.gathered_count() == 3 and is_equal_approx(float(resources["wood"]), wood + 2.0)
		and state.tutorial_harvest_count == harvests + 3 and state.tutorial_harvest_count >= AwakeningGuide.HARVEST_GOAL,
		"The deadwood completes the three gathers and the guide's harvest goal")
	_press(preferences.get_keybind("interact"))
	await _steps(3)
	_check(state.tutorial_harvest_count == harvests + 3 and not hud._tutorial_action.visible and hud._tutorial_body.text.contains("Follow the glow"),
		"A spent gather grants nothing more and the card moves on to the route")


## Room 2: the whelp notices the chieftain in its nook; the pebble key, the guard key and fists all work on it.
func _room_two_whelp(cavern: Node, leader: CharacterBody3D, controller: Node, hud: Control) -> void:
	var whelp: Node3D = _foe(cavern, "waking_whelp")
	if not _check(whelp != null, "The hyena whelp waits in the Whelp Nook"):
		return
	whelp.set_physics_process(true)
	await _steps(3)
	_check(hud._tutorial_body.text.contains("whelp") and hud._tutorial_body.text.contains("[%s]" % preferences.keybind_text("javelin"))
		and hud._tutorial_body.text.contains("[%s]" % preferences.keybind_text("guard")),
		"The card coaches fists, guard and the pebble throw with the live keys")
	var start := _flat(whelp, leader)
	await _steps(90)
	_check(_flat(whelp, leader) < start - 0.5, "The whelp notices the chieftain in the nook and closes in")

	var stand := Vector2(16.5, 23.0)
	controller.set_first_person(true)
	await _combat_stand(leader, controller, stand, Vector3.RIGHT)
	_place_foe(whelp, stand + Vector2(5.0, 0.0), leader)
	whelp.set_meta("cave_attack_cd", 3.0)
	_aim(leader, controller, whelp.projectile_hit_center())
	await _steps(2)
	var hp: float = whelp.hp
	var shots: int = state.projectiles_container.get_child_count()
	_press(preferences.get_keybind("javelin"))
	await _steps(1)
	var thrown: bool = state.projectiles_container.get_child_count() == shots + 1 and not controller.can_throw_javelin()
	for frame in 45:
		if whelp.hp < hp:
			break
		await physics_frame
	_check(thrown and whelp.hp < hp, "The pebble key throws a pebble that strikes the whelp (%.0f -> %.0f)" % [hp, whelp.hp])

	await _combat_stand(leader, controller, stand, Vector3.RIGHT)
	_place_foe(whelp, stand + Vector2(1.0, 0.0), leader)
	whelp.set_meta("cave_attack_cd", 0.0)
	whelp.set_meta("cave_attack_connected", false)
	whelp.set_meta("cave_hit_anim_remaining", 0.0)
	(whelp.get("_bite_player") as AnimationPlayer).play(&"Idle")
	_aim(leader, controller, whelp.projectile_hit_center())
	await _steps(1)
	var combat: RefCounted = controller._chieftain_combat
	_key(preferences.get_keybind("guard"), true)
	await _steps(2)
	var guarding: bool = combat.guarding
	var before_hp: float = leader.hp
	var connected := false
	var kind := ""
	for frame in 150:
		await physics_frame
		if (whelp.get("_bite_player") as AnimationPlayer).current_animation == &"Snap" \
				and whelp.get_meta("cave_attack_connected", false) == true:
			connected = true
			kind = str(combat.guard_impact_kind)
			break
	_key(preferences.get_keybind("guard"), false)
	var lost: float = before_hp - leader.hp
	_check(guarding and connected and kind == "GUARD" and lost > 0.0 and lost < 2.9,
		"Holding the guard key turns the whelp's bite: %.2f of 3 damage lands" % lost)
	_check(_log_contains("crouches to snap"), "The whelp's first snap warns the player to guard")
	controller.set_first_person(false)

	var fists: Dictionary = await _strike_until_down(leader, controller, whelp, stand, Vector3.RIGHT, 18)
	_check(fists["first_hit"] == true and leader.get_equipped_weapon_id() in ["", "UNARMED"], "Bare fists land on the whelp")
	await _steps(2)
	_check(fists["down"] == true and cavern.defeated.has("waking_whelp") and _log_contains("whelp yelps")
		and not _log_contains("Slain Hyena Whelp"), "Fists finish the whelp; the cavern records it and it leaves no harvest")


## Room 3: with the spear in hand, the javelin key throws it into the hide target.
func _room_three_target(cavern: Node, leader: CharacterBody3D, controller: Node, hud: Control) -> void:
	await _steps(3)
	var marker: Label3D = cavern._labels.get("TargetMarker")
	_check(not cavern.target_struck and marker.visible and marker.text.contains("[%s]" % preferences.keybind_text("javelin"))
		and hud._tutorial_body.text.contains("hide target"), "With the spear in hand the hide target and the card ask for a javelin throw")
	var hide_center: Vector3 = Layout.ORIGIN + (cavern.TARGET_POINT as Vector3) + Vector3.UP * 1.3
	var stand := Vector2(19.0, 3.0)
	var toward := (hide_center - (Layout.ORIGIN + Vector3(stand.x, 0.0, stand.y))) * Vector3(1, 0, 1)
	controller.set_first_person(true)
	await _combat_stand(leader, controller, stand, toward.normalized())
	_aim(leader, controller, hide_center)
	await _steps(2)
	var shots: int = state.projectiles_container.get_child_count()
	_press(preferences.get_keybind("javelin"))
	var released := false
	for frame in 150:
		await physics_frame
		released = released or state.projectiles_container.get_child_count() > shots
		if cavern.target_struck:
			break
	await _steps(2)
	_check(released and cavern.target_struck and _log_contains("strikes the hide target") and not marker.visible,
		"The javelin key throws the spear into the hide target and completes the lesson")
	_check(leader.get_equipped_weapon_id() == "STONE_SPEAR", "The thrown spear stays the chieftain's weapon")
	controller.set_first_person(false)


## Room 4: both gallery hyenas close in and snap in the same fight, and the spear downs them.
func _room_four_gallery(cavern: Node, leader: CharacterBody3D, controller: Node, hud: Control) -> void:
	var a: Node3D = _foe(cavern, "waking_gallery_a")
	var b: Node3D = _foe(cavern, "waking_gallery_b")
	if not _check(a != null and b != null, "Both gallery hyenas wait in the Trial Gallery"):
		return
	_check(await _walk_to(leader, controller, [Vector2(25, -16)]), "Steps into the Trial Gallery")
	a.set_physics_process(true)
	b.set_physics_process(true)
	await _steps(3)
	_check(hud._tutorial_body.text.contains("Two hyenas") and hud._tutorial_body.text.contains("[%s]" % preferences.keybind_text("guard")),
		"The card warns of two hyenas at once and coaches the guard")
	var both_close := false
	for frame in 360:
		await physics_frame
		if _flat(a, leader) < 2.4 and _flat(b, leader) < 2.4:
			both_close = true
			break
	_check(both_close, "Both gallery hyenas close on the chieftain together")
	var snapped := {}
	for frame in 360:
		await physics_frame
		leader.heal(leader.max_hp)
		for hyena: Node3D in [a, b]:
			if (hyena.get("_bite_player") as AnimationPlayer).current_animation == &"Snap":
				snapped[hyena.name] = true
		if snapped.size() == 2:
			break
	_check(snapped.size() == 2, "Both hyenas snap at the chieftain in the same fight")
	var hits := 0
	for hyena: Node3D in [a, b]:
		var other: Node3D = b if hyena == a else a
		if other.get("is_dead") != true:
			other.set_physics_process(false)
		var result: Dictionary = await _strike_until_down(leader, controller, hyena, Vector2(25.0, -17.0), Vector3.FORWARD, 14)
		hits += 1 if result["down"] == true else 0
		if is_instance_valid(other):
			other.set_physics_process(true)
	await _steps(2)
	_check(hits == 2 and cavern.gallery_cleared() and _log_contains("Trial Gallery falls quiet") and not _log_contains("Slain Gallery Hyena"),
		"The spear downs both gallery hyenas; the cavern records them and they leave no harvest")


func _phase_two_restored(cavern: Node) -> bool:
	var ok: bool = cavern.target_struck and cavern.gallery_cleared() and cavern.defeated.has("waking_whelp") \
		and not (cavern._hunter_gear as Node3D).visible
	for gather_id: String in cavern.GATHER_ORDER:
		ok = ok and cavern.gathered.has(gather_id) and not (cavern._gather_props[gather_id] as Node3D).visible
	for foe_id: String in ["waking_whelp", "waking_gallery_a", "waking_gallery_b"]:
		ok = ok and cavern._interior.get_node_or_null("WakingFoe_" + foe_id) == null
	return ok


## Swings at a foe held a step in front of the chieftain until it falls or the swings run out.
func _strike_until_down(leader: CharacterBody3D, controller: Node, foe: Node3D, stand: Vector2, facing: Vector3, swings: int) -> Dictionary:
	var result := {"first_hit": false, "down": false}
	var combat: RefCounted = controller._chieftain_combat
	for swing in swings:
		if foe.get("is_dead") == true:
			break
		await _combat_stand(leader, controller, stand, facing)
		_place_foe(foe, stand + Vector2(facing.x, facing.z) * 1.05, leader)
		foe.set_meta("cave_attack_cd", 2.0)
		# The foe holds still for the swing, so the check measures the strike's reach rather than its footwork.
		foe.set_physics_process(false)
		await _steps(2)
		var hp: float = foe.hp
		var point: Vector2 = (controller.camera as Camera3D).unproject_position(foe.global_position + Vector3.UP * 0.35)
		_click(point)
		for frame in 70:
			await physics_frame
			if frame > 4 and not combat.windup and not combat.active():
				break
		foe.set_physics_process(true)
		if foe.hp < hp:
			result["first_hit"] = true
		await _steps(4)
	result["down"] = foe.get("is_dead") == true
	return result


func _combat_stand(leader: CharacterBody3D, controller: Node, stand: Vector2, facing: Vector3) -> void:
	controller.reset_cooldowns()
	leader._stagger_remaining = 0.0
	leader.heal(leader.max_hp)
	var at := Layout.ORIGIN + Vector3(stand.x, Layout.floor_y(stand) + 0.04, stand.y)
	leader.global_position = at
	leader.velocity = Vector3.ZERO
	leader.rotation.y = atan2(-facing.x, -facing.z)
	state.spatial_index.update_unit(leader)
	controller.camera_pivot.global_position = at + Vector3.UP * 1.4
	controller.cam_yaw = rad_to_deg(atan2(-facing.x, -facing.z))
	controller.cam_pitch = 18.0
	controller.fp_pitch = -4.0
	controller.cam_distance = 5.0
	controller.target_cam_distance = 5.0
	controller._update_camera(0.0)
	await _steps(8)


func _aim(leader: CharacterBody3D, controller: Node, point: Vector3) -> void:
	var direction := point - leader.global_position
	controller.cam_yaw = rad_to_deg(atan2(-direction.x, -direction.z))
	controller.fp_pitch = rad_to_deg(atan2(direction.y - leader.get_eye_height(), Vector2(direction.x, direction.z).length()))
	leader.rotation.y = atan2(-direction.x, -direction.z)
	controller._update_camera(0.0)


func _place_foe(foe: Node3D, local: Vector2, leader: Node3D) -> void:
	foe.global_position = Layout.ORIGIN + Vector3(local.x, Layout.floor_y(local) + 0.06, local.y)
	var toward := leader.global_position - foe.global_position
	foe.rotation.y = atan2(-toward.x, -toward.z)
	foe.set("_knockback_vel", Vector3.ZERO)
	state.spatial_index.update_wildlife(foe)


func _foe(cavern: Node, foe_id: String) -> Node3D:
	if not is_instance_valid(cavern._interior):
		return null
	var actor := cavern._interior.get_node_or_null("WakingFoe_" + foe_id) as Node3D
	return actor if actor != null and actor.get("is_dead") != true else null


func _flat(a: Node3D, b: Node3D) -> float:
	return Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length()


## Lets the guide beacon settle, then checks that only the ground arrow shows and that it points along the
## route toward ROUTE[expected_index].
func _check_route_pointer(cavern: Node, leader: Node3D, controller: Node, expected_index: int, label: String) -> void:
	await _steps(4)
	var beacon: Node = controller.get_tutorial_beacon()
	var waypoint: Vector3 = cavern.route_waypoint(leader.global_position)
	var expected: Vector3 = Layout.ORIGIN + (Layout.ROUTE[expected_index] as Vector3)
	var pointer: Node3D = beacon.get_node_or_null("LeaderPointerPivot") as Node3D
	var ok: bool = (is_instance_valid(beacon) and beacon.visible and beacon.is_pointer_visible() and pointer != null
		and not (beacon.get_node("GroundRing") as Node3D).visible and not (beacon.get_node("MarkerPivot") as Node3D).visible
		and Vector2(waypoint.x - expected.x, waypoint.z - expected.z).length() < 0.1)
	if ok:
		var to_point := ((waypoint - leader.global_position) * Vector3(1, 0, 1)).normalized()
		var pointing := Vector3(sin(pointer.rotation.y), 0.0, cos(pointer.rotation.y))
		ok = pointing.dot(to_point) > 0.95 and absf(pointer.global_position.y - leader.global_position.y) < 0.5
	_check(ok, label)


# ---- Campaign B: Skip from inside the cave ------------------------------------------------------

func _campaign_skip_inside() -> void:
	var cavern: Node = state.opening_cavern()
	var leader: CharacterBody3D = state.get_faction_leader(0)
	var hud: Control = state.hud_controller
	_check(cavern.is_pending() and state.is_world_held(), "A second New Game starts a fresh opening with the clock held")
	_check_landmarks_kept(cavern)
	_press(preferences.get_keybind("interact"))
	await _steps(4)
	_check(cavern.is_active(), "The second campaign enters the cave")
	var skip := _button_in(hud._tutorial_panel, "Skip")
	_check(skip != null and skip.tooltip_text.begins_with("Skip the Waking Hollow"), "The objective card offers Skip and says what it does")
	if skip != null:
		skip.pressed.emit()
	await _steps(3)
	var confirm: Control = hud._overlays._confirmation
	_check(confirm != null and confirm.title_label.text == "Skip the Waking Hollow?" and _button_in(confirm, "Skip the cave") != null
		and _button_in(confirm, "Keep playing") != null and cavern.is_active() and cavern.state == "pending",
		"Skip asks first: Skip the cave or Keep playing")
	_press(KEY_ESCAPE)
	await _steps(3)
	_check(hud._overlays._confirmation == null and cavern.is_active() and cavern.state == "pending" and not state.tutorial_skipped,
		"Esc keeps playing in the cave")
	if skip != null:
		skip.pressed.emit()
	await _steps(3)
	var confirm_skip: Button = _button_in(hud._overlays._confirmation, "Skip the cave") if hud._overlays._confirmation != null else null
	if confirm_skip != null:
		confirm_skip.pressed.emit()
	await _steps(6)
	leader = state.get_faction_leader(0)
	_check(cavern.state == "skipped" and not cavern.is_active() and not cavern.is_cave_position(leader.global_position)
		and not state.world_node._cave_lighting_active and cavern._rubble.visible, "Skip inside moves the chieftain out and seals the cave")
	_check(leader.get_equipped_weapon_id() == "STONE_SPEAR" and leader.get_equipped_offhand_id() == "WOOD_SHIELD"
		and PerkSystem.get_level(state.factions[0]) == 2 and state.get_faction_units(0).size() == 2,
		"Skip grants the spear, shield, Tribal Level 2 and the first follower")
	_check(state.tutorial_skipped and not hud._tutorial_panel.visible and not state.is_world_held(), "Skip hides the guide and releases the clock")
	var clock: float = state.time_of_day
	await _steps(90)
	_check(state.time_of_day > clock, "The clock runs after Skip")


# ---- Campaign C: the valley start and the empty-block fallbacks ---------------------------------

func _campaign_valley_start() -> void:
	var cavern: Node = state.opening_cavern()
	var leader: CharacterBody3D = state.get_faction_leader(0)
	_check(cavern.state.is_empty() and not cavern.mouth_position.is_finite() and not is_instance_valid(cavern._exterior)
		and not state.is_world_held(), "Awaken in the Valley starts with no opening cave and a running clock")
	_check(state.hud_controller._tutorial_title.text.begins_with("Awakening Guide") and _log_contains("Approach wanderers"),
		"The valley start shows the Awakening Guide and still asks for wanderers")
	_press(KEY_F9)
	await _steps(2)
	var raw := _saved_raw()
	_check(not raw.has("opening_cavern"), "A valley start writes no opening block")
	_check(_near(state.get_faction_world_anchor(0), leader.global_position, 0.01), "The map anchor follows the chieftain in the valley")
	# A chieftain left in the chamber by a lost block is rescued instead of falling through the world.
	leader.global_position = Layout.ORIGIN + Layout.SPAWN
	state.spatial_index.update_unit(leader)
	cavern.restore_from_save({}, leader, state.player_controller)
	await _steps(3)
	_check(not cavern.is_cave_position(leader.global_position) and leader.global_position.distance_to(state.valley_layout.camp_position(0)) < 20.0,
		"An empty block rescues a chieftain stranded in the chamber to the clearing")


# ---- Save rules -------------------------------------------------------------------------------

func _check_save_rules() -> void:
	_check(CampaignSave._unpack_opening_cavern("bad").is_empty() and CampaignSave._unpack_opening_cavern({"state": "unknown"}).is_empty(),
		"An unusable opening block becomes no opening")
	var lost: Dictionary = CampaignSave._unpack_opening_cavern({"state": "pending", "active": true, "checkpoint": 99})
	_check(lost["mouth_position"] == Vector3.INF and lost["checkpoint"] == 6 and lost["active"] == true,
		"A pending block without a mouth keeps a lost mouth for the completed fallback and clamps the checkpoint")
	var done: Dictionary = CampaignSave._unpack_opening_cavern({"state": "completed", "active": true, "mouth_position": [1, 2, 3]})
	_check(done["left_cave"] == true and done["active"] == false and done["mouth_position"] == Vector3(1, 2, 3),
		"A completed block is never active and keeps its mouth")
	var legacy: Dictionary = CampaignSave._unpack_opening_cavern({"state": "pending", "mouth_position": [1, 2, 3]})
	_check(legacy["gathered"] == [] and legacy["defeated"] == [] and legacy["target_struck"] == false,
		"A Phase 1 block without the Phase 2 keys starts every gather, foe and the target fresh")
	var messy: Dictionary = CampaignSave._unpack_opening_cavern({"state": "pending", "gathered": "deadwood",
		"defeated": [3, "waking_whelp", "waking_whelp", ""], "target_struck": "yes"})
	_check(messy["gathered"] == [] and messy["defeated"] == ["waking_whelp"] and messy["target_struck"] == false,
		"Malformed Phase 2 keys lose only their bad entries")


# ---- Helpers ----------------------------------------------------------------------------------

func _new_game(label: String) -> bool:
	# The first visit opens the menu with Start; after Return to Title the menu is already open.
	if _button_in(title, "New Game") == null:
		_press_button(title, "Start")
	if not _press_button(title, "New Game"):
		_check(false, "The title opens New Game")
		return false
	await process_frame
	var page: Node = title._page
	_check(_button_in(page, "Awaken in the Valley") != null and _button_in(page, "Awaken at the Waking Hollow") != null,
		"New Game offers the Waking Hollow and the valley starts")
	var hollow := _button_in(page, "Awaken at the Waking Hollow")
	_check(hollow != null and hollow.theme_type_variation == &"PrimaryButton", "The Waking Hollow start is the primary choice")
	if not _press_button(page, label):
		return false
	return _check(await _wait_for_campaign(), "%s starts the campaign" % label)


func _return_and_new_game(label: String) -> bool:
	state.title_requested.emit()
	for frame in 240:
		await process_frame
		if not state.game_active and not title._launching:
			break
	await process_frame
	return await _new_game(label)


func _cold_continue(where: String) -> bool:
	state.title_requested.emit()
	for frame in 240:
		await process_frame
		if not state.game_active and not title._continue.disabled and not title._launching:
			break
	_check(not state.game_active and not title._continue.disabled, "The title offers Continue %s" % where)
	title._continue.pressed.emit()
	if not _check(await _wait_for_campaign(), "Continue mounts the saved campaign %s" % where):
		return false
	for frame in 30:
		await physics_frame
	return true


func _walk_to(leader: CharacterBody3D, controller: Node, targets: Array, frames: int = 600) -> bool:
	for target: Vector2 in targets:
		var reached := false
		_key(KEY_W, true)
		for frame in frames:
			var at := leader.global_position - Layout.ORIGIN
			var offset := target - Vector2(at.x, at.z)
			if offset.length() <= 0.4:
				reached = true
				break
			controller.cam_yaw = rad_to_deg(atan2(-offset.x, -offset.y))
			await physics_frame
		_key(KEY_W, false)
		leader.velocity = Vector3.ZERO
		await physics_frame
		if not reached:
			var at := leader.global_position - Layout.ORIGIN
			print("Route stopped at ", at, " walking to ", target)
			return false
	return true


func _stand(leader: CharacterBody3D, at: Vector3) -> void:
	leader.global_position = at + Vector3.UP * 0.05
	leader.velocity = Vector3.ZERO
	state.spatial_index.update_unit(leader)
	for frame in 60:
		await physics_frame
		if state.world_node.landing_ready(at):
			break
	await _steps(4)


## Signed side of the bone gate line: negative on the den side.
func _side_of_gate(local: Vector3) -> float:
	var a := Layout.GATE_A
	var b := Layout.GATE_B
	var den := Vector2(Layout.DEN.x, Layout.DEN.z)
	var p := Vector2(local.x, local.z)
	var side := (b - a).cross(p - a)
	return side * signf((b - a).cross(den - a)) * -1.0


func _capture_pair(label: String, leader: CharacterBody3D, controller: Node, look_at: Vector3) -> void:
	if out_dir.is_empty():
		return
	var direction := look_at - leader.global_position
	for first_person: bool in [false, true]:
		controller.set_first_person(first_person)
		controller.cam_yaw = rad_to_deg(atan2(-direction.x, -direction.z))
		controller.cam_pitch = 16.0
		controller.target_cam_distance = 5.5
		controller.fp_pitch = rad_to_deg(atan2(direction.y - leader.get_eye_height(), Vector2(direction.x, direction.z).length()))
		for frame in 10:
			await process_frame
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		_check(picture.save_png(out_dir.path_join("%s-%s.png" % [label, "first-person" if first_person else "third-person"])) == OK,
			"Captured %s in %s" % [label, "first person" if first_person else "third person"])
	controller.set_first_person(false)


## The mouth never clears or overlaps the unique landmarks the world generator still tracks.
func _check_landmarks_kept(cavern: Node) -> void:
	var tracked := 0
	var all_valid := true
	for table: Dictionary in [state.world_node._signature_deposits, state.world_node._seasonal_deposits, state.world_node._seasonal_props]:
		for entry: Variant in table.values():
			tracked += 1
			all_valid = all_valid and is_instance_valid(entry)
	var clear := true
	for child: Node in state.resources_container.get_children():
		if child is Node3D and str(child.get_meta("node_type", "")) in cavern.PROTECTED_NODE_TYPES:
			clear = clear and (child as Node3D).global_position.distance_to(cavern.mouth_position) >= cavern.LANDMARK_CLEARANCE - 0.01
	_check(tracked > 0 and all_valid and clear, "Placing the mouth keeps all %d tracked landmarks and stays clear of them" % tracked)


## With --capture-review, keeps a copy of the live save for the owner playtest kit.
func _export_kit_save(label: String) -> void:
	if out_dir.is_empty():
		return
	var folder := out_dir.path_join("saves")
	DirAccess.make_dir_recursive_absolute(folder)
	_check(DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE_PATH), folder.path_join(label + ".json")) == OK,
		"Exports the %s playtest save" % label)


func _saved_raw() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	return parsed if parsed is Dictionary else {}


func _saved_block() -> Dictionary:
	return _saved_raw().get("opening_cavern", {})


func _near(a: Vector3, b: Vector3, reach: float) -> bool:
	return a.is_finite() and b.is_finite() and a.distance_to(b) <= reach


func _wait_for_campaign() -> bool:
	var deadline := Time.get_ticks_msec() + 150000
	while title._launching and Time.get_ticks_msec() < deadline:
		await process_frame
	for frame in 8:
		await process_frame
	return not title._launching and state.game_active == true and is_instance_valid(state.get_faction_leader(0))


func _button_in(scope: Node, label: String) -> Button:
	if scope == null:
		return null
	for node in scope.find_children("*", "Button", true, false):
		if (node as Button).text == label and (node as Button).is_visible_in_tree() and not (node as Button).disabled:
			return node
	return null


func _press_button(scope: Node, label: String) -> bool:
	var button := _button_in(scope, label)
	if button == null:
		print("No button labelled ", label)
		return false
	button.pressed.emit()
	return true


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		event.global_position = at
		root.push_input(event, true)


func _steps(count: int) -> void:
	for i in count:
		await physics_frame


func _key(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _press(key: Key) -> void:
	_key(key, true)
	_key(key, false)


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
		print("OPENING CAVERN VERIFICATION PASSED (%d checks)" % checks)
	else:
		push_error("OPENING CAVERN VERIFICATION FAILED (%d of %d failed)" % [failures, checks])
	quit(1 if failures else 0)
