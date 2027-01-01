extends SceneTree

const Stroke = preload("res://scripts/tools/verify_harness.gd")
## Waking Hollow Phases 1-2: the walkable blockout, the cave-mouth New Game start and objective card, the held
## clock, emergence, founding anywhere, Skip and the optional v5 state. Drives the live title buttons, the mouth
## and in-cave Interact, the crouch key, the HUD Skip button, F9, F10 and title Continue. Walks the whole route
## on foot, including the low lip, the closed bone gate and the chasm. Phase 2: Room 1's gathers by the card's
## button and the Interact key, the cave lion by a thrown spear, shield and physical strikes, the Fallen Hunter's spear
## and shield, the javelin key into the hide target, both gallery hyenas, and their v5 keys on warm and cold loads.
## Phase 3: the den threshold checkpoint and the card's Challenge button, the den pillars against rock rays and
## Ash Horn's approach, his spear-thrust tell turned by the held left arm and parried by a timed guard, the shield
## bash breaking a held guard and missing a dodge, the low-health stagger, Return to Last Checkpoint and a felling
## blow both resetting him, his transformation and final collapse with the one-time Level 2, the bone gate, his
## bundle by the card's button and the Interact key, and warm F10 and cold Continue before his defeat, before the
## loot and after it, plus an older v5 block without loot_taken. Phase 4: F9, warm F10 and cold Continue in
## every room; the bound captive; the dialogue opened by the card's button and the Interact key, with the
## Chieftain's voiced beat, Join me disabled with its reason, and both replies by click, number key and Esc; the
## hire; the command tutorial's Follow by the order strip's button and Hold by [G] then [2]; the follower walking
## at heel and holding; the follower leaving with the chieftain; and the Phase 4 save keys. With --capture-review
## it also writes matched first- and third-person captures of each room for the owner playtests.
## Phase 6: runs the creator-to-Campfire flow across both views, alternates prompt routes in the capture run,
## and forks a real pen save to check the refused-Barrius of Ugh route through founding.

const Layout = preload("res://scripts/systems/opening_cavern_layout.gd")
const Dressing = preload("res://scripts/systems/opening_cavern_dressing.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const AwakeningGuide = preload("res://scripts/core/awakening_guide.gd")
const FeralRecruitment = preload("res://scripts/core/feral_recruitment.gd")
const SAVE_PATH := "user://christ_fallow_save.json"

## Ash Horn's helper reads GameState, so it loads once the autoloads exist.
var Boss
var state: Node
var preferences: Node
var sound: Node
var title: Node
var out_dir := ""
var checks := 0
var failures := 0
var log_lines: PackedStringArray = []
var pen_save: PackedByteArray
var use_buttons := false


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
	use_buttons = "--capture-review" in OS.get_cmdline_user_args()
	state = root.get_node("GameState")
	sound = root.get_node("SoundManager")
	Boss = load("res://scripts/systems/opening_cavern_boss.gd")
	preferences = root.get_node("Preferences")
	state.notification_pushed.connect(func(msg: String, _severity: String) -> void: log_lines.append(msg))
	title = (load("res://scenes/ui/title_screen.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await process_frame
	_check_save_rules()
	if await _new_game("Awaken at the Waking Hollow"):
		await _campaign_full_route()
	if not pen_save.is_empty():
		await _campaign_refuse_brok()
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

func _lesson(hud: Control, lesson: String) -> void:
	var panel: Control = hud.dialogue()
	if not _check(is_instance_valid(panel) and panel.name == "HollowLesson" and state.is_paused and hud.blocks_world_input(), lesson + " pauses play"):
		return
	var words := ""
	for label in panel.find_children("*", "Label", true, false):
		words += label.text + " "
	var bindings := ["jump", "crouch", "interact"] if lesson == "movement" else ["pause", "build_drawer", "command_drawer", "pack", "orders"]
	for action in bindings:
		_check(words.contains(preferences.keybind_text(action)), lesson + " shows " + action)
	var pos: Vector3 = state.get_faction_leader(0).global_position
	_press(preferences.get_keybind("javelin"))
	_press(preferences.get_keybind("interact"))
	await _steps(4)
	_check(state.is_paused and state.get_faction_leader(0).global_position.distance_to(pos) < 0.1, "Lesson consumes gameplay input")
	if not out_dir.is_empty():
		var old_size := root.size
		var old_scale: float = preferences.get_value("ui_scale")
		for scale in [1.0, 1.1]:
			preferences.set_value("ui_scale", scale)
			for width: int in [1280, 1600, 1920]:
				var pixels := Vector2i(width, width * 9 / 16)
				var shot: Image
				for attempt in 4:
					root.size = pixels
					await _steps(10)
					await RenderingServer.frame_post_draw
					shot = root.get_texture().get_image()
					if shot.get_size() == pixels:
						break
				var label := "%s-%d-%d" % [lesson, width, roundi(scale * 100)]
				_check(panel.get_global_rect().encloses(panel.frame.get_global_rect()), "Lesson fits " + label)
				_check(shot.get_size() == pixels and shot.save_png(out_dir.path_join(label + ".png")) == OK, "Capture " + label)
		root.size = old_size
		preferences.set_value("ui_scale", old_scale)
		await _steps(6)
	if use_buttons:
		_click_button(panel.resume)
	else:
		_press(KEY_ENTER)
	await _steps(4)
	_check(not state.is_paused and hud.dialogue() == null, lesson + " releases input")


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
		and hud._tutorial_progress.text.count("○") == 3 and hud._tutorial_progress.text.contains("four spears") and hud._tutorial_body.text.contains("Something stirs"),
		"The objective card lists the first three steps, none done")
	_check(hud._tutorial_body.text.contains("[%s]" % preferences.keybind_text("interact")) and hud._tutorial_body.text.contains("enter"),
		"The card says to enter the cave with the live Interact key")
	_check(hud._objective_label.text == "Objective: Enter the cave." and hud._grace_label.text.ends_with("waiting"),
		"The top banner names the first opening step and shows the waiting Peace Buffer")
	_check(hud._tutorial_action.visible and hud._tutorial_action.text.begins_with("Enter the Waking Hollow"),
		"The mouth offers the same Enter action on the objective card")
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
		"The large mouth sign is the only prompt at the start: the guide beacon borrows no [E] Gather")
	_check(state.get_faction_units(-1, false).is_empty() and not _log_contains("Pick up loose sticks"),
		"The cave start places none of the valley start's Day 1 wanderers and skips the valley launch message")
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

	# Enter with the key in first person, or by clicking the objective card in the capture run.
	if not use_buttons:
		controller.set_first_person(false)
		await _steps(3)
		_press(preferences.get_keybind("pov_toggle"))
		await _steps(2)
		_check(controller.is_first_person, "Z toggles first person at the Waking Hollow mouth")
	_prompt(hud, use_buttons)
	await _steps(4)
	_check(cavern.is_active() and _near(leader.global_position - Layout.ORIGIN, Layout.SPAWN, 0.8) and cavern.entered,
		"Interact at the mouth enters the Waking Hollow")
	_check(state.world_node._cave_lighting_active and state.active_interior() == cavern, "The cave lighting is on and the cavern is the active interior")
	await _lesson(hud, "movement")
	_check(hud._tutorial_progress.text.begins_with("✓ Enter the cave"), "The card ticks Enter the cave")
	if controller.is_first_person:
		_press(preferences.get_keybind("pov_toggle"))
		await _steps(2)
		_check(not controller.is_first_person, "Z returns to the chase view inside the Hollow")
	await _steps(65)
	var ambience: Node = state.world_node.find_child("RegionalAmbience", true, false)
	_check(ambience.cave_active and cavern._ambience.playing and sound.get_active_music_state() == "CAVE",
		"The cave bed and cave score replace surface ambience and peace score inside the Waking Hollow")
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
		await _steps(3)
		_prompt(hud, use_buttons)
		await _steps(4)
	_check(not cavern.is_active() and _near(leader.global_position, cavern._exterior_spawn(), 1.0)
		and not state.world_node._cave_lighting_active and absf(state.time_of_day - 7.5) < 0.01,
		"Interact at the entry steps back outside with the clock still held")
	_check(not ambience.cave_active and sound.get_active_music_state() == "PEACE_DAY",
		"Stepping back outside restores the surface ambience and peace score")
	_press(preferences.get_keybind("interact"))
	await _steps(4)
	_check(cavern.is_active(), "Interact at the mouth goes back in")

	# Room 1: three hand gathers by the embers, by the card's button and by the Interact key.
	await _room_one_gathers(cavern, leader, controller, hud)
	if not await _room_loads("the Waking Hollow", func() -> bool: return state.opening_cavern().gathered_count() == 3):
		return
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	controller = state.player_controller
	hud = state.hud_controller

	_check(await _walk_to(leader, controller, [Vector2(2.3, 39.1)]), "Reach the cache before crawling")
	await _steps(4)
	_check(cavern._hunter_gear.visible and hud._tutorial_action.text.begins_with("Take four spears") and state.ammo.spears == 0, "The rack offers four shafts")
	await _capture_pair("02-cache", leader, controller, Layout.ORIGIN + cavern.CACHE_POINT + Vector3.UP * 0.78)
	_prompt(hud, use_buttons)
	await _steps(4)
	_check(cavern.spears_taken and not cavern.cache_taken and state.ammo.spears == 4 and hud._tutorial_action.text.begins_with("Take the wood shield"), "Spears alone leave the shield objective open")
	_press(KEY_F9)
	await _steps(3)
	var partial := _saved_raw()
	var prior := partial.duplicate(true)
	prior.opening_cavern.erase("ascended")
	prior.opening_cavern.erase("rise_remaining")
	var migrated := CampaignSave.unpack(prior)
	_check(not migrated.is_empty() and not migrated.opening_cavern.ascended and migrated.opening_cavern.rise_remaining == 0.0, "Legacy v5 begins in the first form")
	for field in ["spears_taken", "shield_taken", "shrine_awake", "ascended", "rise_remaining"]:
		var broken := partial.duplicate(true)
		broken.opening_cavern[field] = "invalid"
		_check(CampaignSave.unpack(broken).is_empty(), "Reject malformed opening field " + field)
	_press(KEY_F10)
	await _steps(8)
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	controller = state.player_controller
	hud = state.hud_controller
	_check(cavern.spears_taken and not cavern.shield_taken and state.ammo.spears == 4 and not cavern._hunter_gear.get_node("Spear").visible, "Partial cache survives F9 and F10")
	_prompt(hud, not use_buttons)
	await _steps(3)
	_check(cavern.cache_taken and not cavern._hunter_gear.visible and leader.get_equipped_weapon_id() == "STONE_SPEAR" and leader.get_equipped_offhand_id() == "WOOD_SHIELD", "Shield completes the cache")
	# Room 1 to the low lip, which needs a crouch.
	_check(await _walk_to(leader, controller, [Vector2(5, 37), Vector2(8, 34.5)]),
		"Walks from the mouth tunnel through the Waking Hollow into the Crawl Run")
	var stalled := not await _walk_to(leader, controller, [Vector2(14, 28.5)], 220)
	var at := leader.global_position - Layout.ORIGIN
	_check(stalled and at.z > 29.0, "Standing, the chieftain cannot pass under the low lip")
	await _capture_pair("03-crawl-run-lip", leader, controller, Layout.ORIGIN + Layout.LIP + Vector3.UP * 0.8)
	_press(preferences.get_keybind("pov_toggle"))
	await _steps(2)
	_check(controller.is_first_person, "Z switches to first person for the crawl")
	_press(preferences.get_keybind("crouch"))
	await _steps(2)
	_check(leader.is_crouching, "The crouch key crouches")
	# The whelp holds still while the route walk passes the lip; its lesson follows in the nook.
	var whelp: Node3D = _foe(cavern, "waking_whelp")
	if whelp != null:
		whelp.set_physics_process(false)
	_check(await _walk_to(leader, controller, [Vector2(11.5, 30.5), Vector2(14, 28.5), Vector2(18, 23)]),
		"Crouched, the chieftain passes the low lip into the Whelp Nook")
	_press(preferences.get_keybind("pov_toggle"))
	_press(preferences.get_keybind("crouch"))
	await _steps(3)
	_check(not leader.is_crouching, "The chieftain stands again in the Whelp Nook")
	await _room_two_whelp(cavern, leader, controller, hud)
	var whelp_gone := func() -> bool:
		var hollow: Node = state.opening_cavern()
		return hollow.defeated.has("waking_whelp") and _foe(hollow, "waking_whelp") == null
	if not await _room_loads("the Whelp Nook", whelp_gone):
		return
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	controller = state.player_controller
	hud = state.hud_controller

	# Room 3: the Fallen Hunter's remains, his spear and shield, and the hide target.
	_check(await _walk_to(leader, controller, [Vector2(19.5, 17), Vector2(19.5, 11), Vector2(20, 5), Vector2(21.5, 5.8)]),
		"Walks the Hunter Passage into the Fallen Hunter")
	await _steps(3)
	_check(cavern._coal_trail.visible and hud._tutorial_progress.text.contains("Investigate the sound"), "The visual trail and objective work without sound")
	await _room_three_target(cavern, leader, controller, hud)
	await _capture_pair("04-fallen-hunter", leader, controller, Layout.ORIGIN + Vector3(19, 1.5, -6))
	var armed := func() -> bool:
		var hollow: Node = state.opening_cavern()
		return hollow.cache_taken and hollow.target_struck and state.get_faction_leader(0).get_equipped_weapon_id() == "STONE_SPEAR"
	if not await _room_loads("the Fallen Hunter", armed):
		return
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	controller = state.player_controller
	hud = state.hud_controller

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
	_check(hud._tutorial_title.text == "The Waking Hollow" and hud._tutorial_progress.text.begins_with("✓ Enter the cave"),
		"Cold Continue restores the objective card")
	_check(_phase_two_restored(cavern), "Cold Continue keeps the gathers taken, the target struck and every defeated foe gone")

	# Room 5: Ash Horn's den, his tells and phases, the retry checkpoint, his defeat, his bundle and the saves.
	if not await _room_five_boss():
		return
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	controller = state.player_controller
	hud = state.hud_controller
	_check(await _walk_to(leader, controller, [Vector2(55, -33.5)]), "Walks back across the den")
	await _check_route_pointer(cavern, leader, controller, Layout.ROUTE_DEN + 1, "After Ash Horn the ground arrow points to the bone gate and the Captive Pen")
	_check(await _walk_to(leader, controller, [Vector2(53, -37.6)]), "Walks to the open bone gate")
	await _steps(3)
	_check(hud._tutorial_action.visible and hud._tutorial_action.text.begins_with("Go through the bone gate")
		and (cavern._labels.get("GateMarker") as Label3D).text.contains("open"), "At the open bone gate the card offers Go through the bone gate")
	_prompt(hud, use_buttons)
	await _steps(3)
	at = leader.global_position - Layout.ORIGIN
	_check(_side_of_gate(at) > 0.0 and _near(leader.global_position - Layout.ORIGIN, Layout.GATE_THROUGH, 0.8) and leader.is_on_floor(),
		"The open gate prompt steps through toward the Captive Pen via %s" % _input_route(use_buttons))
	_check(await _walk_to(leader, controller, [Vector2(45, -43.5), Vector2(40, -46), Vector2(31, -45.5), Vector2(27, -44)]),
		"The open gate leads through to the Captive Pen")
	await _capture_pair("07-captive-pen", leader, controller, Layout.ORIGIN + Vector3(25, 1.0, -31))
	_press(KEY_F9)
	await _steps(2)
	pen_save = FileAccess.get_file_as_bytes(SAVE_PATH)
	if not await _captive_pen():
		return
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	controller = state.player_controller
	hud = state.hud_controller

	# Room 7: climb out, the rockfall seals the cave, and the clock starts.
	_check(await _walk_to(leader, controller, [Vector2(24, -50), Vector2(23, -57), Vector2(23, -60.6)]),
		"Climbs the Exit Slope")
	await _capture_pair("08-exit-slope", leader, controller, Layout.ORIGIN + Layout.EXIT + Vector3(0, 1.4, -1.5))
	var follower: Node3D = cavern.follower_unit()
	# Barrius of Ugh starts from his restored Hold post. Give him time to round the corner on foot.
	for frame in 120:
		if follower != null and follower.global_position.distance_to(leader.global_position) < 5.0:
			break
		await physics_frame
	_check(follower != null and follower.global_position.distance_to(leader.global_position) < 5.0,
		"On Follow, Barrius of Ugh climbs the Exit Slope at the chieftain's heel (gap %.2f m)" % _flat(follower, leader) if follower != null else "Barrius of Ugh climbs the Exit Slope")
	var with_follower := func() -> bool:
		var hollow: Node = state.opening_cavern()
		var kin: Node3D = hollow.follower_unit()
		return hollow.tribesman_taken and hollow.command_tutorial == hollow.COMMAND_DONE and kin != null and kin.unit_name == "Barrius of Ugh" 			and hollow.is_cave_position(kin.global_position) and kin.global_position.distance_to(state.get_faction_leader(0).global_position) < 4.0
	if not await _room_loads("the Exit Slope", with_follower):
		return
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	controller = state.player_controller
	hud = state.hud_controller
	var units_before: int = state.get_faction_units(0).size()
	# Force a recent combat cue, as when sprinting from the boss straight to the exit.
	state.notify_combat_audio()
	_prompt(hud, use_buttons)
	await _steps(6)
	await _lesson(hud, "settlement")
	_check(not cavern.is_active() and cavern.left_cave and not cavern.is_cave_position(leader.global_position)
		and not state.world_node._cave_lighting_active and cavern._rubble.visible, "The exit prompt seals the mouth via %s" % _input_route(use_buttons))
	follower = cavern.follower_unit()
	_check(state.get_faction_units(0).size() == units_before and follower != null and not cavern.is_cave_position(follower.global_position)
		and follower.global_position.distance_to(leader.global_position) < 6.0 and not follower.has_meta("opening_follower")
		and int(follower.get("squad_order")) == GameData.SquadOrder.FOLLOW,
		"Barrius of Ugh comes out with the chieftain on Follow; no second follower is spawned")
	_check(leader.global_position.distance_to(cavern.mouth_position) < 12.0, "The Exit Slope comes out beside the original mouth")
	_check(hud._tutorial_progress.text.contains("✓ Leave the cave") and hud._tutorial_body.text.contains("Campfire anywhere"),
		"The card ticks Leave the cave and says to found a home anywhere")
	target = AwakeningGuide.get_objective_target(state)
	_check(str(target["highlight_hud"]) == "BUILD" and str(target["highlight_building"]) == "CAMPFIRE", "The guide highlights Build and the Campfire")
	clock = state.time_of_day
	grace = state.bandit_grace_remaining
	await _steps(120)
	_check(state.time_of_day > clock and state.bandit_grace_remaining < grace, "The clock and Peace Buffer run after emergence")
	ambience = state.world_node.find_child("RegionalAmbience", true, false)
	_check(not ambience.cave_active and not cavern._ambience.playing and sound.get_active_music_state() == "PEACE_DAY",
		"Emergence releases the valley bed and peace music even with a recent cavern combat cue")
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
		and state.get_faction_units(0).size() == units_before and cavern.follower_unit() != null and not state.is_world_held(),
		"Cold Continue after emergence keeps the seal, the follower and a running clock")
	_check(AwakeningGuide.recruit_goal(state) == 2 and AwakeningGuide.follower_goal_text(state) == "Win a second follower",
		"With Barrius of Ugh hired, the guide's follower step asks for a second follower")
	# Preserve the playthrough with the guide active for the original founding test.
	_click_button(state.hud_controller._tutorial_skip)
	await _steps(4)
	_check(state.tutorial_skipped and cavern.is_pending() and cavern.ascended and cavern.tribesman_taken
		and state.get_faction_units(0).size() == units_before and cavern.follower_unit() != null,
		"Hiding after rescue keeps one companion and the shrine victory")
	_press(KEY_F10)
	await _steps(8)
	await _found_campfire(true)


func _found_campfire(use_build_button: bool) -> void:
	var cavern: Node = state.opening_cavern()
	var leader: CharacterBody3D = state.get_faction_leader(0)
	var controller: Node = state.player_controller
	var hud: Control = state.hud_controller
	if not state.tutorial_skipped:
		_check(state.tutorial_step == 2 and hud._tutorial_body.text.contains("Campfire anywhere")
			and hud._objective_label.text.contains("Found your own place"), "The guide, card and banner agree on the Campfire step")
	var camp: Vector3 = state.valley_layout.camp_position(0)
	var away := (leader.global_position - camp) * Vector3(1, 0, 1)
	var far_spot: Vector3 = cavern._find_safe_world_position(camp + (away.normalized() if away.length() > 1.0 else Vector3.RIGHT) * 40.0)
	await _stand(leader, far_spot)
	controller.target_cam_distance = 10.0
	controller.cam_pitch = 35.0
	await _steps(10)
	if use_build_button:
		_click_button(hud._drawer_links["BUILD"])
	else:
		_press(preferences.get_keybind("build_drawer"))
	await _steps(4)
	var place := _button_in(hud._drawer_content, "Place Campfire")
	if not _check(hud._active_tab == "BUILD" and place != null, "Build via %s offers Place Campfire" % _input_route(use_build_button)):
		return
	_click_button(place)
	await _steps(4)
	_check(controller.is_build_mode and controller.blueprint_type == "CAMPFIRE", "Place Campfire starts the live blueprint")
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
	if "--opening-transition-review" in OS.get_cmdline_user_args() and "--o2-first-person-check" in OS.get_cmdline_user_args():
		if not controller.is_first_person:
			_press(preferences.get_keybind("pov_toggle"))
		await _steps(3)
		_check(controller.is_first_person and leader.is_first_person_hidden() and not state.is_paused, "Before warning, actual POV key enters first-person")
	await _steps(25)
	var guide_ok: bool = not hud._tutorial_panel.visible if state.tutorial_skipped else (state.tutorial_step == 3
		and hud._tutorial_title.text.begins_with("Awakening Guide") and hud._tutorial_progress.text.contains("Healing Shack"))
	_check(cavern.state == "completed" and guide_ok and PerkSystem.get_level(state.factions[0]) == 2,
		"Founding completes the opening and hands over to the camp-building step at Level 2")
	await _steps(125)
	var fronts: Dictionary = state.shrines.infestation.fronts
	_check(fronts.size() == 2 and fronts.values().all(func(value): return value == 0),
		"Ash Horn's defeat buys one night at the two surface shrines")
	_check(state.world_history.entries.any(func(row): return str(row.get("summary", "")).contains("Waking Hollow shrine was liberated")),
		"The Chronicle keeps the cave liberation")


func _campaign_refuse_brok() -> void:
	var slot := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	slot.store_buffer(pen_save)
	slot.close()
	if not await _cold_continue("from the pre-dialogue branch save"):
		return
	var cavern: Node = state.opening_cavern()
	var leader: CharacterBody3D = state.get_faction_leader(0)
	var controller: Node = state.player_controller
	var hud: Control = state.hud_controller
	_press(preferences.get_keybind("pov_toggle"))
	await _steps(2)
	_check(controller.is_first_person, "The refusal branch runs in first person")
	_prompt(hud, false)
	await _steps(3)
	_press(KEY_2)
	await _steps(3)
	_check(cavern.refused and hud.dialogue() == null and cavern.follower_unit() == null,
		"2 refuses the hire and leaves Barrius of Ugh bound")
	_check(await _walk_to(leader, controller, [Vector2(24, -50)]), "Walks away from Barrius of Ugh towards the Exit Slope")
	await _check_route_pointer(cavern, leader, controller, Layout.ROUTE_EXIT - 1, "The beacon points out after refusing Barrius of Ugh")
	_check(await _walk_to(leader, controller, [Vector2(23, -57), Vector2(23, -60.6)]), "Climbs the Exit Slope after the refusal")
	_prompt(hud, false)
	await _steps(6)
	_press(KEY_ENTER)
	await _steps(2)
	var remembered := false
	for entry: Dictionary in state.world_history.entries:
		remembered = remembered or str(entry.get("summary", "")).contains("left Barrius of Ugh bound")
	_check(cavern.left_cave and cavern.refused and cavern._rubble.visible and not state.is_world_held()
		and cavern.follower_unit() == null and state.get_faction_units(0).size() == 1 and remembered,
		"Leaving Barrius of Ugh seals the cave, runs the clock, and records the choice without granting a follower")
	# Emergence refreshes the card immediately. The objective banner belongs
	# to the top bar, whose 0.35 s refresh may land after the first six ticks.
	for tick in range(ceili(Engine.physics_ticks_per_second * 0.35) + 1):
		if hud._objective_label.text.contains("Found your own place"):
			break
		await physics_frame
	_check(hud._tutorial_progress.text.contains("– Barrius of Ugh stayed behind")
		and hud._objective_label.text.contains("Found your own place")
		and AwakeningGuide.follower_goal_text(state) == "Win your first follower",
		"The card closes the captive objective and the guide asks for the first valley recruit")
	_press(preferences.get_keybind("pov_toggle"))
	await _steps(2)
	_check(hud._tutorial_skip.text == "Hide", "After emergence only guide dismissal is offered")
	_click_button(hud._tutorial_skip)
	await _steps(4)
	_check(state.tutorial_skipped and not hud._tutorial_panel.visible and hud._overlays._confirmation == null
		and cavern.refused and cavern.follower_unit() == null and cavern.is_pending(), "Hide preserves the refusal and the victory")
	_press(KEY_F9)
	await _steps(3)
	_press(KEY_F10)
	await _steps(8)
	cavern = state.opening_cavern()
	_check(state.tutorial_skipped and cavern.left_cave and cavern.ascended and cavern.refused
		and cavern.follower_unit() == null and state.get_faction_units(0).size() == 1, "Reload keeps the guide hidden and Barrius behind")
	await _found_campfire(false)


# ---- Phase 5 art pass --------------------------------------------------------------------------

## Job 14: every dressing GLB loads, the lights stay in budget and nothing solid stands on the route.
func _check_dressing(cavern: Node) -> void:
	var interior: Node3D = cavern._interior
	var dressing := interior.get_node_or_null("Dressing") as Node3D
	var expected := Dressing.PROPS.size() + Dressing.WALL_PIECES.size() + Dressing.SCONCES.size() + Dressing.CEILING_WORMS.size()
	var pieces: Array[Node3D] = []
	var loaded := dressing != null
	if dressing != null:
		for child in dressing.get_children():
			if child.has_meta(Dressing.DRESSING_META):
				pieces.append(child as Node3D)
				loaded = loaded and not child.find_children("*", "MeshInstance3D", true, false).is_empty()
	_check(loaded and pieces.size() == expected,
		"Phase 5 dressing loads every room piece, wall vein, torch and glow-worm patch as GLB art (%d of %d)" % [pieces.size(), expected])
	var gameplay_art := true
	var missing_art := ""
	for path: String in ["FallenHunter/Remains", "HunterGear/Spear", "HunterGear/Shield", "HideTarget/Frame",
			"CaptivePost", "CaptiveStake", "Dressing/GateTusks", "AshHornBundle/Bundle"]:
		var node := interior.get_node_or_null(path)
		if node == null or (not node is MeshInstance3D and node.find_children("*", "MeshInstance3D", true, false).is_empty()):
			gameplay_art = false
			missing_art += " " + path
	# The gatherables' roots share their names with their labels, so they are read from the cavern.
	for gather_id: String in cavern.GATHER_ORDER:
		var root: Node3D = cavern._gather_props.get(gather_id)
		if root == null or root.get_node_or_null("Art") == null or root.get_node("Art").find_children("*", "MeshInstance3D", true, false).is_empty():
			gameplay_art = false
			missing_art += " gather:" + gather_id
	var fence := interior.get_node_or_null("BoneFence")
	var gate := interior.get_node_or_null("BoneGate")
	var fence_art := fence.find_children("Post*", "Node3D", false, false).size() if fence != null else 0
	var gate_art := gate.find_children("Post*", "Node3D", false, false).size() if gate != null else 0
	if fence_art < 5 or gate_art < 4:
		gameplay_art = false
		missing_art += " fence=%d gate=%d" % [fence_art, gate_art]
	_check(gameplay_art, "The hunter's remains and gear, the hide target, stake, fences, gate, bundle and gatherables use the new GLB art%s" % missing_art)
	var lights: Array[Node] = interior.find_children("*", "Light3D", true, false)
	var shadowless := true
	for light: Node in lights:
		shadowless = shadowless and not (light as Light3D).shadow_enabled
	_check(lights.size() >= 14 and lights.size() <= Dressing.LIGHT_BUDGET and shadowless and cavern._flames.size() >= 4,
		"The interior holds %d shadowless lights (budget %d) with %d flickering fires and torches" % [lights.size(), Dressing.LIGHT_BUDGET, cavern._flames.size()])
	var crowded := ""
	for row: Array in [[Vector3(0, 0, 59.5), "mouth"], [Vector3(4, 0, 51), "hollow"], [Vector3(13.5, 0, 27.5), "nook"], [Vector3(19.5, 0, 12.5), "hunter"],
			[Vector3(23.5, 0, -11), "gallery"], [Vector3(43.5, 0, -25), "den"], [Vector3(37, 0, -45.5), "pen"], [Vector3(25, 0, -49), "exit"]]:
		var near := 0
		for light: Node in lights:
			var omni := light as OmniLight3D
			if omni != null and Vector2(omni.position.x - row[0].x, omni.position.z - row[0].z).length() <= omni.omni_range + 6.0:
				near += 1
		if near > Dressing.NEAR_LIGHT_BUDGET:
			crowded += " %s=%d" % [row[1], near]
	_check(crowded.is_empty(), "No room station is reached by more than %d lights%s" % [Dressing.NEAR_LIGHT_BUDGET, crowded])
	var shafts := 0
	for row: Array in Dressing.SHAFTS:
		shafts += 1 if interior.get_node_or_null(str(row[0])) is MeshInstance3D else 0
	_check(shafts == Dressing.SHAFTS.size(), "Daylight shafts fall at the mouth, the Fallen Hunter's crack, the gallery roof and the exit")
	var anchors: Array[Vector3] = [Layout.ENTRY, Layout.EXIT, Layout.DEN_THRESHOLD, Layout.LOOT_POINT, Layout.GATE_THROUGH,
		cavern.CACHE_POINT, cavern.TARGET_POINT, cavern.CAPTIVE_POINT]
	for gather_id: String in cavern.GATHER_ORDER:
		anchors.append(cavern.GATHERABLES[gather_id]["at"])
	var blocking := ""
	var outside := ""
	for piece: Node3D in pieces:
		var flat := Vector2(piece.position.x, piece.position.z)
		var radius := float(piece.get_meta(Dressing.DRESSING_META))
		var solid := not piece.find_children("*", "CollisionObject3D", true, false).is_empty()
		if solid != (radius > 0.0):
			blocking += " %s(collider)" % piece.name
		if solid:
			var gap := _route_gap(flat) - radius
			for anchor: Vector3 in anchors:
				gap = minf(gap, Vector2(anchor.x, anchor.z).distance_to(flat) - radius)
			if gap < Dressing.SOLID_CLEARANCE:
				blocking += " %s(%.2f)" % [piece.name, gap]
		var on_floor := absf(piece.position.y - Layout.floor_y(flat)) < 0.05
		if on_floor and Layout.walkable_sector_at(flat).is_empty() and Layout.sector_at(flat).is_empty():
			outside += " " + str(piece.name)
	_check(blocking.is_empty(), "Solid dressing stands at least %.1f m off the walking route and every prompt%s" % [Dressing.SOLID_CLEARANCE, blocking])
	_check(outside.is_empty(), "Every floor piece stands inside a cavern room%s" % outside)


## Flat distance from a local point to the nearest leg of the walking route.
func _route_gap(point: Vector2) -> float:
	var best := INF
	for i in Layout.ROUTE.size() - 1:
		var a: Vector3 = Layout.ROUTE[i]
		var b: Vector3 = Layout.ROUTE[i + 1]
		var closest := Geometry2D.get_closest_point_to_segment(point, Vector2(a.x, a.z), Vector2(b.x, b.z))
		best = minf(best, closest.distance_to(point))
	return best


# ---- Phase 2 room beats -----------------------------------------------------------------------

## Room 1: the forage by the card's button, the flint nodule and deadwood by the Interact key.
func _room_one_gathers(cavern: Node, leader: CharacterBody3D, controller: Node, hud: Control) -> void:
	_check_dressing(cavern)
	var interact_key := "[%s]" % preferences.keybind_text("interact")
	var shown := true
	for gather_id: String in cavern.GATHER_ORDER:
		var label: Label3D = cavern._labels.get("Gather_" + gather_id)
		shown = shown and (cavern._gather_props[gather_id] as Node3D).visible and label != null and label.text.contains(interact_key)
	_check(shown, "Room 1 shows the cave forage, flint nodule and deadwood, each with an Interact prompt")
	_check(_foe(cavern, "waking_whelp") != null and _foe(cavern, "waking_gallery_a") != null and _foe(cavern, "waking_gallery_b") != null,
		"The cave lion waits in the Whelp Nook and two hyenas in the Trial Gallery")
	var resources: Dictionary = state.factions[0]["resources"]
	var harvests: int = state.tutorial_harvest_count
	var food := float(resources.get("food", 0.0))
	_check(await _walk_to(leader, controller, [Vector2(0, 50), Vector2(-5.6, 44.2)]), "Walks to the cave forage")
	await _steps(3)
	_check(hud._tutorial_body.text.contains("(0/3)") and hud._tutorial_body.text.contains(interact_key) and hud._tutorial_action.visible
		and hud._tutorial_action.text == "Gather cave forage  %s" % interact_key,
		"Beside the forage the card coaches the gathers and offers Gather cave forage with the Interact key")
	_prompt(hud, not use_buttons)
	await _steps(2)
	_check(cavern.gathered.has("cave_forage") and not (cavern._gather_props["cave_forage"] as Node3D).visible
		and is_equal_approx(float(resources["food"]), food + 2.0) and state.tutorial_harvest_count == harvests + 1,
		"The forage prompt grants +2 Food and a harvest via %s" % _input_route(not use_buttons))
	var flint := float(resources.get("flint", 0.0))
	_check(await _walk_to(leader, controller, [Vector2(2.2, 48.0)]), "Walks to the flint nodule")
	await _steps(3)
	_prompt(hud, use_buttons)
	await _steps(2)
	_check(cavern.gathered.has("flint_nodule") and is_equal_approx(float(resources["flint"]), flint + 1.0)
		and state.tutorial_harvest_count == harvests + 2, "The flint prompt grants +1 Flint and a harvest via %s" % _input_route(use_buttons))
	var wood := float(resources.get("wood", 0.0))
	_check(await _walk_to(leader, controller, [Vector2(-1.3, 40.6)]), "Walks to the deadwood")
	await _steps(3)
	_prompt(hud, use_buttons)
	await _steps(3)
	_check(cavern.gathered_count() == 3 and is_equal_approx(float(resources["wood"]), wood + 2.0)
		and state.tutorial_harvest_count == harvests + 3 and state.tutorial_harvest_count >= AwakeningGuide.HARVEST_GOAL,
		"The deadwood completes the three gathers and the guide's harvest goal")
	_press(preferences.get_keybind("interact"))
	await _steps(3)
	_check(state.tutorial_harvest_count == harvests + 3 and not hud._tutorial_action.visible and hud._tutorial_body.text.contains("Follow the glow"),
		"A spent gather grants nothing more and the card moves on to the route")


## Room 2: approach, pounce, guard and a physical spear counter.
func _room_two_whelp(cavern: Node, leader: CharacterBody3D, controller: Node, hud: Control) -> void:
	var whelp: Node3D = _foe(cavern, "waking_whelp")
	if not _check(whelp != null, "The cave lion waits in the Whelp Nook"):
		return
	await _capture_pair("03-lion", leader, controller, whelp.projectile_hit_center())
	var start := _flat(whelp, leader)
	whelp.set_physics_process(true)
	await _steps(3)
	_check(hud._tutorial_body.text.contains("cave lion") and hud._tutorial_body.text.contains("[%s]" % preferences.keybind_text("javelin"))
		and hud._tutorial_body.text.contains("[%s]" % preferences.keybind_text("arm_left")),
		"The card coaches the shield and spear throw with the live keys")
	await _steps(90)
	_check(_flat(whelp, leader) < start - 0.5, "The cave lion notices the chieftain in the nook and closes in")

	var stand := Vector2(16.5, 23.0)
	controller.set_first_person(true)
	await _combat_stand(leader, controller, stand, Vector3.RIGHT)
	_place_foe(whelp, stand + Vector2(5.0, 0.0), leader)
	whelp.set_meta("cave_attack_cd", 3.0)
	_aim(leader, controller, whelp.projectile_hit_center())
	await _steps(2)
	var hp: float = whelp.hp
	var carried: int = state.ammo.spears
	_press(preferences.get_keybind("javelin"))
	await _steps(17)
	var thrown: bool = state.ammo.spears == carried - 1
	for frame in 45:
		if whelp.hp < hp:
			break
		await physics_frame
	_check(thrown and whelp.hp < hp and whelp.hp > 0, "A thrown spear hits the lion without ending the lesson (%.0f -> %.0f)" % [hp, whelp.hp])

	await _combat_stand(leader, controller, stand, Vector3.RIGHT)
	_place_foe(whelp, stand + Vector2(1.7, 0.0), leader)
	whelp.set_meta("cave_attack_cd", 0.0)
	whelp.set_meta("cave_attack_connected", false)
	whelp.set_meta("cave_hit_anim_remaining", 0.0)
	(whelp.get("_bite_player") as AnimationPlayer).play(&"Idle")
	_aim(leader, controller, whelp.projectile_hit_center())
	await _steps(1)
	var combat: RefCounted = controller._chieftain_combat
	_key(preferences.get_keybind("arm_left"), true)
	await _steps(2)
	var guarding: bool = combat.guarding
	var before_hp: float = leader.hp
	var connected := false
	var kind := ""
	for frame in 150:
		await physics_frame
		if (whelp.get("_bite_player") as AnimationPlayer).current_animation == &"Pounce" \
				and whelp.get_meta("cave_attack_connected", false) == true:
			connected = true
			kind = str(combat.guard_impact_kind)
			break
	_key(preferences.get_keybind("arm_left"), false)
	var lost: float = before_hp - leader.hp
	_check(guarding and connected and kind == "GUARD" and lost < 11.9,
		"Shield turns the lion’s pounce, %.2f of 12 damage lands" % lost)
	_check(_log_contains("coils to pounce"), "The lion’s first pounce warns the player to guard")
	controller.set_first_person(false)

	var fists: Dictionary = await _strike_until_down(leader, controller, whelp, stand, Vector3.RIGHT, 18)
	_check(fists["first_hit"] == true and leader.get_equipped_weapon_id() == "STONE_SPEAR", "Physical spear strikes land on the lion")
	await _steps(2)
	_check(fists["down"] == true and cavern.defeated.has("waking_whelp") and _log_contains("Investigate the sound")
		and not _log_contains("Slain Hyena Whelp"), "Spear strikes finish the lion; the cavern records it and it leaves no harvest")


## Room 3: with the spear in hand, the javelin key throws it into the hide target.
func _room_three_target(cavern: Node, leader: CharacterBody3D, controller: Node, hud: Control) -> void:
	await _steps(3)
	var marker: Label3D = cavern._labels.get("TargetMarker")
	_check(not cavern.target_struck and marker.visible and marker.text.contains("[%s]" % preferences.keybind_text("javelin"))
		and hud._tutorial_body.text.contains("hide target"), "With the spear in hand the hide target and the card ask for a javelin throw")
	var remaining: int = state.ammo.spears
	state.ammo.spears = 0
	await _steps(4)
	_check(marker.text.contains("Optional") and not marker.text.contains("Throw")
		and hud._tutorial_body.text.contains("skip the target"), "An empty rack offers recovery or bypass")
	var sample_at := leader.global_position + Vector3.RIGHT * 3.0
	state.ammo._place(state, sample_at)
	var sample: Node3D = state.ammo.drops.back()
	var entries: Array = cavern.get_overlay_prompts(leader.global_position)
	_check(entries.any(func(row): return row.id == "cavern:recovery")
		and state.ammo.nearest(state, leader) == null, "The recovery marker does not extend pickup range")
	state.ammo.drops.erase(sample)
	state.ammo._remove(sample)
	state.ammo.spears = remaining
	await _steps(4)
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
	_check(hud._tutorial_body.text.contains("Two hyenas") and hud._tutorial_body.text.contains("[%s]" % preferences.keybind_text("arm_left")),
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


# ---- Phase 3: Ash Horn ----------------------------------------------------------------------

## Where the fight beats stand the chieftain: open den floor, clear of all three pillars.
const FIGHT_STAND := Vector2(52.0, -31.0)


## Room 5 from the den threshold through Ash Horn's defeat and his bundle, with the three save states.
## Returns false when a cold Continue fails.
func _room_five_boss() -> bool:
	var cavern: Node = state.opening_cavern()
	var leader: CharacterBody3D = state.get_faction_leader(0)
	var controller: Node = state.player_controller
	var hud: Control = state.hud_controller
	var interact_key := "[%s]" % preferences.keybind_text("interact")
	_check(not is_instance_valid(cavern._boss) and not cavern.shrine_awake, "Shrine starts dormant")
	_check(await _walk_to(leader, controller, [Vector2(36, -24), Vector2(42, -25), Vector2(43.5, -25)]), "Walks to the ash shrine")
	await _steps(4)
	_check(not is_instance_valid(cavern._boss) and hud._tutorial_action.text.begins_with("Activate the shrine"), "Approach alone never starts the fight")
	_check(is_instance_valid(cavern._seal_paint) and cavern._seal_paint.material_override != null, "Dormant shrine illuminates its painted relief")
	await _capture_pair("06-shrine", leader, controller, Layout.ORIGIN + cavern.SHRINE + Vector3.UP)
	_prompt(hud, use_buttons)
	await _steps(3)
	_check(cavern.shrine_awake and cavern.boss_engaged() and not cavern._coal_trail.visible and is_instance_valid(cavern._seal_paint) and cavern._seal_paint.material_override == null, "Deliberate shrine interaction releases the guardian")
	cavern._reset_boss()
	await _steps(4)
	var boss: CharacterBody3D = cavern._boss
	_check(is_instance_valid(boss) and boss.get_parent() == cavern._interior and not state.units_container.is_ancestor_of(boss)
		and boss.get_equipped_weapon_id() == "STONE_SPEAR" and boss.get_equipped_offhand_id() == "WOOD_SHIELD"
		and str(boss.get("unit_name")) == "Ash Horn" and boss.get("_skinned_trial") != null,
		"Ash Horn stands in his den on the human rig with a Stone Spear and Wood Shield, under the cavern and not the valley units")
	if not is_instance_valid(boss):
		return true
	_check(Boss.phase(boss) == "IDLE" and is_equal_approx(boss.hp, Boss.MAX_HP) and _boss_indexed(boss) and _boss_nodes() == 1,
		"He waits by his fires at full health, registered in the spatial index")
	_check(await _walk_to(leader, controller, [Vector2(36, -24), Vector2(42, -25), Vector2(43.5, -25)]),
		"Walks the Den Approach to the den threshold")
	await _steps(4)
	_check(cavern.checkpoint == cavern.BOSS_ROOM and _log_contains("Checkpoint: the threshold of Ash Horn's den")
		and _near(cavern._checkpoint_position() - Layout.ORIGIN, Layout.DEN_THRESHOLD, 0.2), "The den threshold sets the pre-boss checkpoint")
	_check(Boss.phase(boss) == "IDLE" and not cavern.boss_engaged() and hud._tutorial_body.text.contains("Ash Horn waits")
		and hud._tutorial_action.visible and hud._tutorial_action.text == "Challenge Ash Horn  %s" % interact_key
		and (cavern._labels.get("BossMarker") as Label3D).text.contains("Ash Horn"),
		"At the threshold he waits, and the card coaches the den and offers Challenge Ash Horn")
	await _capture_pair("06-ash-horn-den", leader, controller, boss.global_position + Vector3.UP * 1.2)

	# The den pillars block rock rays and his sight, and neither knockback nor his walk sticks on one.
	var space: PhysicsDirectSpaceState3D = (cavern as Node3D).get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(Layout.ORIGIN + Vector3(49.6, 1.0, -26.0), Layout.ORIGIN + Vector3(53.4, 1.0, -26.0), 1 | Layout.ROCK_LAYER)
	var threshold_at := leader.global_position
	leader.global_position = Layout.ORIGIN + Vector3(49.4, 0.04, -26.0)
	boss.global_position = Layout.ORIGIN + Vector3(53.6, 0.04, -26.0)
	var hidden: bool = not cavern.has_line_of_sight(boss, leader)
	leader.global_position = Layout.ORIGIN + Vector3(49.4, 0.04, -30.5)
	var open_sight: bool = cavern.has_line_of_sight(boss, leader)
	leader.global_position = threshold_at
	state.spatial_index.update_unit(leader)
	_check(not space.intersect_ray(ray).is_empty() and hidden and open_sight, "A den pillar blocks rock rays and Ash Horn's line of sight; open floor does not")
	boss.global_position = Layout.ORIGIN + Vector3(49.8, 0.04, -26.0)
	boss.set("_knockback_vel", Vector3(12.0, 0.0, 0.0))
	var pillar: Vector2 = Layout.DEN_PILLARS[0]
	var pushed_east := 0.0
	var inside_pillar := false
	var homed := false
	for frame in 480:
		await physics_frame
		var local: Vector3 = boss.global_position - Layout.ORIGIN
		pushed_east = maxf(pushed_east, local.x - 49.8)
		inside_pillar = inside_pillar or (absf(local.x - pillar.x) < 1.0 and absf(local.z - pillar.y) < 1.0)
		if not Boss.in_den(boss.global_position):
			break
		if frame > 30 and _flat_points(boss.global_position, Boss.home()) < 0.6:
			homed = true
			break
	_check(pushed_east > 0.15 and not inside_pillar and homed and Boss.phase(boss) == "IDLE",
		"Knocked into a pillar he stops at its face, then walks around it back to his fires (pushed %.2f m, in pillar %s, home %s, %s at %s)" % [
		pushed_east, inside_pillar, homed, Boss.phase(boss), boss.global_position - Layout.ORIGIN])

	# Measure the button from the settled position after the pillar exercise.
	threshold_at = leader.global_position
	_prompt(hud, true)
	await _steps(3)
	_check(cavern.boss_engaged() and _log_contains("levels the spear") and hud._tutorial_body.text.contains("[%s]" % preferences.keybind_text("arm_left"))
		and hud._tutorial_body.text.contains("shield bash") and not (cavern._labels.get("BossMarker") as Label3D).visible,
		"Challenge Ash Horn wakes him, and the card coaches guard, parry, the bash dodge and the punish")
	_check(_near(leader.global_position, threshold_at, 0.3), "Challenging him leaves the chieftain at the threshold")

	# The spear thrust: a drawn-back tell, then a guarded hit and a punishable recovery.
	var thrust: Dictionary = await _boss_attack(cavern, boss, leader, controller, "THRUST", 1.7, "guard")
	_check(thrust["tell_pose"] == true and thrust["phases"].slice(0, 3) == ["THRUST_TELL", "THRUST", "RECOVER"],
		"The thrust shows its drawn-back tell, strikes, then recovers")
	_check(thrust["result"] == "GUARD" and thrust["kind"] == "GUARD" and thrust["lost"] > 0.0 and thrust["lost"] < Boss.THRUST_DAMAGE * 0.5
		and thrust["hitstop"] > 0.0, "The held left arm turns the thrust: %.1f of %.0f lands, with hit-stop (result %s, guard %s)"
		% [thrust["lost"], Boss.THRUST_DAMAGE, thrust["result"], thrust["kind"]])
	var recovering: bool = Boss.phase(boss) == "RECOVER"
	var punish: bool = await _strike_boss(leader, controller, boss)
	_check(recovering and punish, "A strike in his thrust recovery lands (%.0f health left)" % boss.hp)
	_check(_boss_indexed(boss) and boss.hp < Boss.MAX_HP, "He stays in the spatial index while he fights")
	var shield_up: bool = await _strike_boss(leader, controller, boss, true)
	_check(shield_up, "He raises his shield against a swing he sees coming")

	# A timed guard parries the thrust, staggering him into the longest recovery. Played in first person.
	controller.set_first_person(true)
	var parried: Dictionary = {}
	for delay in range(0, 48, 3):
		parried = await _boss_attack(cavern, boss, leader, controller, "THRUST", 1.7, "parry:%d" % delay)
		if parried["result"] in ["PARRY", "DEFLECT"]:
			break
	_check(parried["result"] in ["PARRY", "DEFLECT"] and parried["lost"] <= 0.0 and parried["recover"] > Boss.THRUST_RECOVER,
		"In first person a guard raised as the spear strikes parries it (%s), costing nothing and opening a %.2fs recovery" % [parried["result"], parried["recover"]])
	_check(_log_contains("Parried! Ash Horn reels"), "The first parry tells the player to strike")
	controller.set_first_person(false)

	# The shield bash: a crouched coil, then a lunge behind the shield that breaks a held guard.
	var bash: Dictionary = await _boss_attack(cavern, boss, leader, controller, "BASH", 2.0, "guard")
	_check(bash["crouched"] == true and bash["shield_up"] == true and bash["phases"].slice(0, 3) == ["BASH_TELL", "BASH_LUNGE", "RECOVER"],
		"The bash crouches behind the shield as its tell, then lunges shield-first")
	_check(bash["result"] == "GUARD_BREAK" and bash["guarding"] == false and bash["kind"] == "BREAK" and bash["stagger"] > 0.5
		and bash["lost"] > 0.0 and _log_contains("smashes through your guard"), "A held guard cannot stop the bash: it breaks the guard and staggers the chieftain")
	controller.set_first_person(true)
	var dodged: Dictionary = await _boss_attack(cavern, boss, leader, controller, "BASH", 2.0, "dodge")
	_check(dodged["result"] == "WHIFF" and dodged["lost"] <= 0.0 and dodged["recover"] > Boss.BASH_RECOVER and _log_contains("meets only air"),
		"In first person a dash aside on the tell makes the bash whiff into a long recovery")
	controller.set_first_person(false)
	_check(_boss_nodes() == 1 and Boss.in_den(boss.global_position), "Every beat keeps one Ash Horn inside his den")

	# Below a third of his health he staggers once, long and clearly, and strikes land through it.
	boss.hp = Boss.MAX_HP * Boss.STAGGER_RATIO + 4.0
	var staggered := false
	for swing in 24:
		await _strike_boss(leader, controller, boss)
		if Boss.phase(boss) == "STAGGER":
			staggered = true
			break
	var data: Dictionary = Boss.state_of(boss)
	_check(staggered and data["enraged"] == true and float(boss._stun_remaining) > 1.0 and _log_contains("Ash Horn staggers, gasping"),
		"Below a third of his health he staggers, stunned, and the log says to press the attack")
	await _capture_pair("06b-ash-horn-staggered", leader, controller, boss.global_position + Vector3.UP * 1.1)
	var masked := boss.get_node("AshHornBody")
	for side in [".L", ".R"]:
		var wrist: Vector3 = masked._joint(masked.rig, masked.rig.find_bone("Hand" + side))
		var grip: Vector3 = masked._joint(masked.source, masked.source.find_bone("Hand" + side))
		_check(wrist.distance_to(grip) < 0.03, "Masked wrist follows the combat grip " + side)
	var reeling_hp: float = boss.hp
	await _strike_boss(leader, controller, boss)
	_check(boss.hp < reeling_hp and Boss.next_attack(data) in Boss.ENRAGED_PATTERN, "A strike lands while he reels, and he comes out of it with the quicker pattern")

	# Return to Last Checkpoint puts the chieftain at the threshold and Ash Horn back at full health, waiting.
	hud._overlays.toggle_pause()
	await _steps(2)
	var back_button: Button = hud._overlays._pause_checkpoint
	_check(back_button.visible, "In the den the pause menu offers Return to Last Checkpoint")
	back_button.pressed.emit()
	await _steps(4)
	var retried: CharacterBody3D = cavern._boss
	_check(not is_instance_valid(boss) and is_instance_valid(retried) and is_equal_approx(retried.hp, Boss.MAX_HP) and Boss.phase(retried) == "IDLE"
		and not cavern.boss_engaged() and _boss_indexed(retried) and _boss_nodes() == 1,
		"Return to Last Checkpoint resets Ash Horn to full health and waiting, with no duplicate")
	_check(_near(leader.global_position - Layout.ORIGIN, Layout.DEN_THRESHOLD, 0.8) and leader.is_on_floor() and not state.is_paused,
		"...and resumes the chieftain at the den threshold")
	boss = retried
	_check(hud._tutorial_action.text.begins_with("Challenge Ash Horn"), "The threshold offers the challenge again")
	_press(preferences.get_keybind("interact"))
	await _steps(3)
	_check(cavern.boss_engaged(), "The Interact key challenges him from the threshold")

	# A thrust that would fell the chieftain wakes him at the threshold instead, with Ash Horn reset.
	boss.hp = 70.0
	var felled: Dictionary = await _boss_attack(cavern, boss, leader, controller, "THRUST", 1.7, "none", 6.0)
	retried = cavern._boss
	_check(felled["reset"] == true and is_instance_valid(retried) and retried != boss and is_equal_approx(retried.hp, Boss.MAX_HP)
		and Boss.phase(retried) == "IDLE" and _boss_nodes() == 1, "A felling blow resets Ash Horn to full health and waiting")
	_check(leader.get("is_dead") != true and is_equal_approx(leader.hp, leader.max_hp) and _near(leader.global_position - Layout.ORIGIN, Layout.DEN_THRESHOLD, 0.8)
		and _log_contains("knocks you senseless") and leader.is_on_floor(), "...and the chieftain comes to at the den threshold, healed")
	boss = retried

	# State a: before his defeat. Warm F10 and cold Continue bring back one fresh, waiting Ash Horn.
	_press(KEY_F9)
	await _steps(2)
	_export_kit_save("03-ash-horn-den")
	var block: Dictionary = _saved_block()
	_check(block.get("boss_defeated") == false and block.get("loot_taken") == false and int(block.get("checkpoint", 0)) == cavern.BOSS_ROOM
		and not _saved_units_hold_boss(), "F9 before his defeat writes him undefeated, the bundle untaken and the den checkpoint, and no Ash Horn unit")
	Boss.engage(cavern, boss)
	boss.hp = 90.0
	_press(KEY_F10)
	await _steps(8)
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	boss = cavern._boss
	_check(is_instance_valid(boss) and Boss.phase(boss) == "IDLE" and is_equal_approx(boss.hp, Boss.MAX_HP) and not cavern.boss_engaged()
		and _boss_nodes() == 1 and _boss_indexed(boss) and _near(leader.global_position - Layout.ORIGIN, Layout.DEN_THRESHOLD, 1.0),
		"Warm F10 before his defeat brings back one fresh, waiting Ash Horn and the chieftain at the threshold")
	if not await _cold_continue("before Ash Horn's defeat"):
		return false
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	controller = state.player_controller
	hud = state.hud_controller
	boss = cavern._boss
	_check(is_instance_valid(boss) and Boss.phase(boss) == "IDLE" and is_equal_approx(boss.hp, Boss.MAX_HP) and _boss_nodes() == 1
		and _boss_indexed(boss) and not cavern.boss_defeated and cavern.checkpoint == cavern.BOSS_ROOM
		and _near(leader.global_position - Layout.ORIGIN, Layout.DEN_THRESHOLD, 1.0),
		"Cold Continue before his defeat brings back one waiting Ash Horn and the den checkpoint")
	if not is_instance_valid(boss):
		return true

	# Only the second defeat grants Level 2, the gate and the bundle.
	Boss.engage(cavern, boss)
	var resources: Dictionary = state.factions[0]["resources"]
	var food := float(resources.get("food", 0.0))
	var level_before: int = PerkSystem.get_level(state.factions[0])
	var level_ups := _log_count("LEVEL UP!")
	boss.hp = 10.0
	Boss.state_of(boss)["staggered"] = true
	if not out_dir.is_empty():
		await _combat_stand(leader, controller, FIGHT_STAND, Vector3.RIGHT)
		_place_boss(boss, FIGHT_STAND + Vector2(4.7, 0.0), leader)
		await _capture_pair("06a-mask", leader, controller, boss.global_position + Vector3.UP * 1.35)
	var body := boss.get_node("AshHornBody")
	_check(body.rig.get_bone_count() == 17 and body.limbs.size() == 8, "Ash Horn drives both arms and legs on the supplied rig")
	for strike in 24:
		await _strike_boss(leader, controller, boss)
		if Boss.phase(boss) == "RISING":
			break
	_check(Boss.phase(boss) == "RISING" and not cavern.boss_defeated and not _boss_indexed(boss)
		and cavern._gate.visible and not cavern._loot.visible and PerkSystem.get_level(state.factions[0]) == 1,
		"First defeat keeps the gate, level and bundle locked")
	boss.take_damage(500.0, leader, 0)
	_check(not cavern.boss_defeated and Boss.phase(boss) == "RISING", "Follow-through cannot skip the transformation")
	var fell_at: Vector3 = boss.global_position
	if not out_dir.is_empty():
		await _combat_stand(leader, controller, FIGHT_STAND - Vector2(4.2, 0), Vector3.RIGHT)
	var rising := func() -> bool:
		var room: Node = state.opening_cavern()
		return Boss.phase(room._boss) == "RISING" and room._boss.global_position.distance_to(fell_at) < 0.05 and not room.boss_defeated and room._gate.visible and _boss_nodes() == 1
	if not await _room_loads("the transformation", rising):
		return false
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	controller = state.player_controller
	hud = state.hud_controller
	boss = cavern._boss
	_check(is_instance_valid(boss), "The same encounter survives Continue")
	if not is_instance_valid(boss):
		return false
	_check(not controller.get_tutorial_beacon().is_pointer_visible(), "No route arrow during transformation")
	hud._overlays.toggle_pause()
	await _steps(2)
	_click_button(hud._overlays._pause_checkpoint)
	await _steps(4)
	_check(not state.is_paused and cavern.ascended and cavern._boss.hp == Boss.BEAST_HP
		and not cavern.boss_defeated and _boss_nodes() == 1 and cavern._gate.visible, "Retry during the mask break keeps only the Ascendant")
	_press(KEY_F10)
	await _steps(8)
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	controller = state.player_controller
	boss = cavern._boss
	_check(rising.call(), "Reload still resumes the uninterrupted rise")
	var pending := _saved_raw()
	for value in [-0.1, 2.5, INF]:
		var invalid := pending.duplicate(true)
		invalid.opening_cavern.rise_remaining = value
		_check(CampaignSave.unpack(invalid).is_empty(), "Reject invalid transformation duration " + str(value))
	for point in [[0, 0, 0], [1, 2], ["x", 2, 3]]:
		var invalid := pending.duplicate(true)
		invalid.opening_cavern.rise_at = point
		_check(CampaignSave.unpack(invalid).is_empty(), "Reject invalid transformation location " + str(point))
	await _steps(56)
	await _capture_pair("06d-rising", leader, controller, boss.global_position + Vector3.UP * 1.2)
	await _steps(100)
	body = boss.get_node("AshHornBody")
	_check(cavern.ascended and body.beast and body.rig.get_bone_count() == 34 and _boss_indexed(boss)
		and boss.unit_name == "Ash Horn Ascendant" and boss.hp == Boss.BEAST_HP and not cavern.boss_defeated,
		"The winged Ascendant rises with a fresh health pool and one spatial registration")
	if not cavern.ascended:
		return false
	var labels: Array = cavern.get_overlay_prompts(leader.global_position)
	_check(not labels.any(func(row): return row.id in ["cavern:boss_lbl", "cavern:room_%d" % (cavern.BOSS_ROOM + 1)])
		and not controller.get_tutorial_beacon().is_pointer_visible(), "Active Ascendant uses one bar and no route arrow")
	await _capture_pair("06e-ascendant", leader, controller, boss.global_position + Vector3.UP * 1.3)
	boss.hp = 112.0
	var winged := func() -> bool:
		var room: Node = state.opening_cavern()
		return room.ascended and _boss_nodes() == 1 and is_instance_valid(room._boss) and room._boss.hp == 112.0 and room._gate.visible
	if not await _room_loads("the Ascendant fight", winged):
		return false
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	controller = state.player_controller
	hud = state.hud_controller
	boss = cavern._boss
	resources = state.factions[0].resources
	_check(cavern.return_to_checkpoint() and cavern.ascended and cavern._boss.hp == Boss.BEAST_HP,
		"Retry keeps the second form without granting victory")
	boss = cavern._boss
	await _combat_stand(leader, controller, FIGHT_STAND, Vector3.RIGHT)
	_place_boss(boss, FIGHT_STAND + Vector2(2.7, 0.0), leader)
	var moves := load("res://scripts/core/boss_mechanics.gd")
	var warning := false
	var recovery := false
	for frame in 380:
		await physics_frame
		var attack: Dictionary = moves.state(boss)
		warning = warning or (attack.mode == "windup" and moves.active_tell(boss) != "")
		if attack.mode == "recover":
			recovery = true
			break
	_check(warning and recovery, "The beast telegraphs and recovers from a committed attack")
	boss.hp = 10.0
	var downed := false
	for swing in 24:
		await _strike_boss(leader, controller, boss)
		if Boss.phase(boss) == "DOWNED":
			downed = true
			break
	_check(downed and boss.get("is_dead") != true and is_equal_approx(boss.hp, 1.0) and not _boss_indexed(boss) and boss.collision_layer == 0,
		"The Ascendant leaves the spatial index on the killing blow")
	var xp_after_down: float = PerkSystem.get_xp(state.factions[0])
	_check(cavern.boss_defeated and level_before == 1 and PerkSystem.get_level(state.factions[0]) == 2 and _log_count("LEVEL UP!") == level_ups + 1
		and _log_contains("reached Level 2"), "His defeat reaches Tribal Level 2 once, with the level-up toast")
	_check(not (cavern._gate as Node3D).visible and (cavern._labels.get("GateMarker") as Label3D).text.contains("open")
		and _log_contains("The bone gate swings open"), "The bone gate swings open")
	_check((cavern._loot as Node3D).visible and (cavern._labels.get("LootMarker") as Label3D).text.contains(interact_key)
		and hud._tutorial_progress.text.contains("✓ Defeat Ash Horn"), "His bundle appears by the den fire and the card ticks Defeat Ash Horn")
	await _steps(110)
	_check(cavern._boss == null and _boss_nodes() == 0 and _log_contains("shrine’s hold breaks"),
		"The Ascendant collapses and leaves one clear passage")
	_check(is_equal_approx(float(state.factions[0]["resources"].get("food", 0.0)), food) and is_equal_approx(PerkSystem.get_xp(state.factions[0]), xp_after_down)
		and _log_count("LEVEL UP!") == level_ups + 1 and not _log_contains("Slain Ash Horn"), "He leaves no corpse, food or hunt XP")
	_check(hud._tutorial_body.text.contains("bundle"), "The card points to his bundle")

	# State b: defeated, bundle waiting.
	_check(await _walk_to(leader, controller, [Vector2(57.0, -31.8)]), "Walks to Ash Horn's bundle")
	await _steps(3)
	_check(hud._tutorial_action.visible and hud._tutorial_action.text == "Take Ash Horn's bundle  %s" % interact_key,
		"Beside the bundle the card offers Take Ash Horn's bundle")
	await _capture_pair("06c-ash-horn-bundle", leader, controller, Layout.ORIGIN + Layout.LOOT_POINT + Vector3.UP * 0.3)
	_press(KEY_F9)
	await _steps(2)
	_export_kit_save("04-ash-horn-defeated")
	block = _saved_block()
	_check(block.get("boss_defeated") == true and block.get("loot_taken") == false and not _saved_units_hold_boss(),
		"F9 after his defeat writes him defeated and the bundle untaken, and no Ash Horn unit")
	_press(KEY_F10)
	await _steps(8)
	cavern = state.opening_cavern()
	_check(_defeated_restored(cavern, false) and _log_count("LEVEL UP!") == level_ups + 1, "Warm F10 after his defeat keeps him gone, the gate open, Level 2 once and the bundle waiting")
	if not await _cold_continue("after Ash Horn's defeat"):
		return false
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	controller = state.player_controller
	hud = state.hud_controller
	_check(_defeated_restored(cavern, false) and _log_count("LEVEL UP!") == level_ups + 1, "Cold Continue after his defeat keeps him gone, the gate open, Level 2 once and the bundle waiting")

	# His bundle by the card's button, then (from the warm save) by the Interact key; each grants once.
	resources = state.factions[0]["resources"]
	food = float(resources.get("food", 0.0))
	var hides := float(resources.get("hide", 0.0))
	await _steps(3)
	_prompt(hud, true)
	await _steps(3)
	_check(cavern.loot_taken and is_equal_approx(float(resources["food"]), food + 5.0) and is_equal_approx(float(resources.get("hide", 0.0)), hides + 1.0)
		and not (cavern._loot as Node3D).visible and _log_contains("You take Ash Horn's bundle"), "The card's button takes his bundle: +5 Food and a hide")
	_press(preferences.get_keybind("interact"))
	await _steps(3)
	_check(is_equal_approx(float(resources["food"]), food + 5.0) and is_equal_approx(float(resources.get("hide", 0.0)), hides + 1.0),
		"A second Interact at the spent bundle grants nothing")
	_check(hud._tutorial_body.text.contains("Captive Pen"), "The card then points through the bone gate to the Captive Pen")
	_press(KEY_F10)
	await _steps(8)
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	resources = state.factions[0]["resources"]
	_check(not cavern.loot_taken and (cavern._loot as Node3D).visible and is_equal_approx(float(resources["food"]), food)
		and is_equal_approx(float(resources.get("hide", 0.0)), hides), "Warm F10 to the save before the loot puts the bundle back and the resources with it")
	_press(preferences.get_keybind("interact"))
	await _steps(3)
	_check(cavern.loot_taken and is_equal_approx(float(resources["food"]), food + 5.0) and is_equal_approx(float(resources.get("hide", 0.0)), hides + 1.0),
		"The Interact key takes his bundle: +5 Food and a hide")
	_press(preferences.get_keybind("interact"))
	await _steps(3)
	_check(is_equal_approx(float(resources["food"]), food + 5.0), "...once")

	# State c: after the loot.
	_press(KEY_F9)
	await _steps(2)
	_export_kit_save("05-ash-horn-looted")
	_check(_saved_block().get("loot_taken") == true and not _saved_units_hold_boss(), "F9 after the loot writes the bundle taken")
	_press(KEY_F10)
	await _steps(8)
	cavern = state.opening_cavern()
	_check(_defeated_restored(cavern, true) and is_equal_approx(float(state.factions[0]["resources"]["food"]), food + 5.0),
		"Warm F10 after the loot keeps the bundle taken with no second helping")
	if not await _cold_continue("after Ash Horn's bundle"):
		return false
	cavern = state.opening_cavern()
	_check(_defeated_restored(cavern, true) and is_equal_approx(float(state.factions[0]["resources"]["food"]), food + 5.0)
		and is_equal_approx(float(state.factions[0]["resources"].get("hide", 0.0)), hides + 1.0) and _log_count("LEVEL UP!") == level_ups + 1,
		"Cold Continue after the loot keeps the bundle taken, Level 2 once and no duplicate")
	return true


## Starts one of Ash Horn's attacks with the chieftain set up in front of him and follows it into his
## recovery. mode: "guard" holds the held left arm throughout; "parry:N" raises it N frames into the strike;
## "dodge" dashes aside near the end of the tell; "none" leaves the chieftain open.
func _boss_attack(cavern: Node, boss: CharacterBody3D, leader: CharacterBody3D, controller: Node, attack: String, distance: float,
		mode: String, leader_hp: float = -1.0) -> Dictionary:
	var combat: RefCounted = controller._chieftain_combat
	await _combat_stand(leader, controller, FIGHT_STAND, Vector3.RIGHT)
	combat.reset()
	_boss_hold(boss)
	_place_boss(boss, FIGHT_STAND + Vector2(distance, 0.0), leader)
	if leader_hp > 0.0:
		leader.hp = leader_hp
	var guard_key: Key = preferences.get_keybind("arm_left")
	if mode == "guard":
		_key(guard_key, true)
		_pin_guard(leader, combat, boss)
		await _steps(2)
	var hp_before: float = leader.hp
	var seen := {"phases": [], "tell_pose": false, "crouched": false, "shield_up": false, "hitstop": 0.0, "result": "",
		"guarding": false, "kind": "", "stagger": 0.0, "lost": 0.0, "recover": 0.0, "reset": false}
	var data: Dictionary = Boss.state_of(boss)
	var key := "last_bash" if attack == "BASH" else "last_thrust"
	var parry_at := int(mode.trim_prefix("parry:")) if mode.begins_with("parry:") else -1
	var strike_frames := 0
	var dashed := false
	Boss.start_attack(cavern, boss, attack)
	for frame in 300:
		if not is_instance_valid(boss) or not boss.is_inside_tree() or cavern._boss != boss:
			seen["reset"] = true
			break
		var current: String = Boss.phase(boss)
		if seen["phases"].is_empty() or seen["phases"].back() != current:
			seen["phases"].append(current)
		seen["tell_pose"] = seen["tell_pose"] or (current == "THRUST_TELL" and float(boss._ranged_aim_remaining) > 0.0)
		seen["crouched"] = seen["crouched"] or (current == "BASH_TELL" and boss.is_crouching)
		seen["shield_up"] = seen["shield_up"] or (current == "BASH_LUNGE" and float(boss._npc_guard_remaining) > 0.0)
		if current == "THRUST":
			if strike_frames == parry_at:
				_key(guard_key, true)
			strike_frames += 1
		if mode == "dodge" and not dashed and current == "BASH_TELL" and float(data["timer"]) <= 0.1:
			dashed = true
			leader.rotation.y = 0.0
			controller.cam_yaw = 0.0
			_press(preferences.get_keybind("roll"))
		_pin_guard(leader, combat, boss)
		if not str(seen["result"]).is_empty() and current == "RECOVER":
			seen["recover"] = float(data["timer"])
			break
		await physics_frame
		if not is_instance_valid(boss):
			seen["reset"] = true
			break
		seen["hitstop"] = maxf(float(seen["hitstop"]), float(data["hitstop"]))
		if str(seen["result"]).is_empty() and not str(data[key]).is_empty():
			seen["result"] = str(data[key])
			seen["guarding"] = combat.guarding
			seen["kind"] = str(combat.guard_impact_kind)
			seen["stagger"] = float(leader._stagger_remaining)
			seen["lost"] = hp_before - leader.hp
	_key(guard_key, false)
	await _steps(2)
	return seen


## Keep the shield facing the approaching boss.
func _pin_guard(leader: CharacterBody3D, combat: RefCounted, foe: Node3D) -> void:
	if combat.guarding and is_instance_valid(foe):
		var toward := foe.global_position - leader.global_position
		state.player_controller.cam_yaw = rad_to_deg(atan2(-toward.x, -toward.z))


## Swings at Ash Horn a step in front of the chieftain. With watch_guard he may raise his shield, and the
## result is whether he did; otherwise his guard is held off and the result is whether the strike landed.
func _strike_boss(leader: CharacterBody3D, controller: Node, boss: CharacterBody3D, watch_guard: bool = false) -> bool:
	var combat: RefCounted = controller._chieftain_combat
	await _combat_stand(leader, controller, FIGHT_STAND, Vector3.RIGHT)
	if not is_instance_valid(boss) or not boss.is_inside_tree():
		return false
	var data: Dictionary = Boss.state_of(boss)
	data["cd"] = 99.0
	data["guard_cd"] = 0.0 if watch_guard else 99.0
	if data["phase"] in ["THRUST_TELL", "BASH_TELL", "THRUST", "BASH_LUNGE"]:
		data["phase"] = "STALK"
		boss._npc_melee_swing = null
		boss.is_crouching = false
	if watch_guard:
		data["phase"] = "STALK"
		boss._stagger_remaining = 0.0
		boss._stun_remaining = 0.0
	boss._npc_guard_remaining = 0.0
	_place_boss(boss, FIGHT_STAND + Vector2(1.48, 0.14), leader)
	await _steps(1)
	var hp: float = boss.hp
	var raised := false
	# Isolate his scripted guard from the random defence roll on contact.
	# Sample while the weapon is raised, before a hit can consume his guard.
	if watch_guard:
		Stroke.arm(self, true)
		for frame in 8:
			await physics_frame
			raised = raised or float(boss._npc_guard_remaining) > 0.0
	var stamina: float = boss._npc_stamina
	if not watch_guard:
		boss._npc_stamina = 0.0
	await Stroke.thrust(self)
	for frame in 70:
		await physics_frame
		if not is_instance_valid(boss):
			break
		if not watch_guard:
			boss._npc_stamina = 0.0
		raised = raised or float(boss._npc_guard_remaining) > 0.0
		if frame > 4 and not combat.windup and not combat.active():
			break
	if not watch_guard and is_instance_valid(boss):
		boss._npc_stamina = stamina
	await _steps(2)
	if watch_guard:
		return raised
	return not is_instance_valid(boss) or boss.hp < hp


## Holds his own attacks and guard so the verifier can start each beat on demand.
func _boss_hold(boss: CharacterBody3D) -> void:
	var data: Dictionary = Boss.state_of(boss)
	data["cd"] = 99.0
	data["guard_cd"] = 99.0
	data["phase"] = "STALK"
	data["engaged"] = true
	boss._npc_melee_swing = null
	boss._npc_guard_remaining = 0.0
	boss._ranged_aim_remaining = 0.0
	boss._stun_remaining = 0.0
	boss._stagger_remaining = 0.0
	boss.is_crouching = false


func _place_boss(boss: CharacterBody3D, local: Vector2, leader: Node3D) -> void:
	boss.global_position = Layout.ORIGIN + Vector3(local.x, Layout.floor_y(local) + 0.04, local.y)
	var toward := leader.global_position - boss.global_position
	boss.rotation.y = atan2(-toward.x, -toward.z)
	boss.velocity = Vector3.ZERO
	boss.set("_knockback_vel", Vector3.ZERO)
	if boss._index_registered:
		state.spatial_index.update_unit(boss)


func _boss_indexed(boss: Node) -> bool:
	return is_instance_valid(boss) and state.spatial_index._unit_at.has(boss.get_instance_id()) \
		and state.spatial_index.query_units_in_radius(boss.global_position, 1.0).has(boss)


## Live Ash Horn nodes anywhere in the tree.
func _boss_nodes() -> int:
	var count := 0
	for node: Node in root.find_children("*", "CharacterBody3D", true, false):
		if Boss.is_boss(node) and node.is_inside_tree() and not node.is_queued_for_deletion():
			count += 1
	return count


func _saved_units_hold_boss() -> bool:
	return JSON.stringify(_saved_raw().get("units", [])).contains("Ash Horn")


## After his defeat: no Ash Horn, the gate open, Level 2 and his bundle waiting or taken.
func _defeated_restored(cavern: Node, taken: bool) -> bool:
	return (cavern.is_active() and cavern.boss_defeated and cavern.loot_taken == taken and cavern._boss == null and _boss_nodes() == 0
		and not (cavern._gate as Node3D).visible and (cavern._loot as Node3D).visible != taken
		and PerkSystem.get_level(state.factions[0]) == 2 and state.get_faction_leader(0).is_on_floor())


func _log_count(text: String) -> int:
	var count := 0
	for line: String in log_lines:
		if line.contains(text):
			count += 1
	return count


func _flat_points(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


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
		controller.set_first_person(true)
		# The 31A hook starts in guard. The gallery spear's high aim
		# passes over the whelp once it recoils from the first punch.
		var unarmed: bool = leader.get_equipped_weapon_id() in ["", "UNARMED"]
		var aim: Vector3 = foe.projectile_head_center() if unarmed else foe.projectile_hit_center() + Vector3.UP * 0.22
		_aim(leader, controller, aim)
		await _steps(2)
		Stroke.arm(self, true)
		await _steps(2)
		# Release ends physical contact. At frame 22 the spear tip is
		# still about 33 cm right of the foe. Hold through the centre.
		var drag_frames := 22 if unarmed else 25
		for frame in drag_frames:
			Stroke.drag_arm(self, Vector2(14.0 if frame < 7 else -20.0, 0.0))
			await physics_frame
			if foe.hp < hp:
				break
		Stroke.arm(self, false)
		controller.set_first_person(false)
		for frame in 70:
			await physics_frame
			if frame > 4 and not combat.windup and not combat.active():
				break
		foe.set_physics_process(true)
		if foe.hp < hp:
			result["first_hit"] = true
		await _steps(4)
	result["down"] = foe.get("is_dead") == true
	if not result.down and combat.solid != null:
		print("Cavern strikes ", foe.name, " hp ", foe.hp, " after ", swings, " attempts, last landing ", combat.solid.last_landing, " force ", combat.solid.last_force)
	return result


func _combat_stand(leader: CharacterBody3D, controller: Node, stand: Vector2, facing: Vector3) -> void:
	controller.reset_cooldowns()
	controller.third_person_combat_look = true
	controller._refresh_look_hud()
	if controller._chieftain_combat.solid != null:
		controller._chieftain_combat.solid.reset_aim()
	# A blunt blow can stun or daze the chieftain at random, and the daze is saved. Clear both so each beat
	# starts the same: a leftover stun or daze refuses the dash and every swing.
	leader._stagger_remaining = 0.0
	leader._stun_remaining = 0.0
	leader._stun_immunity_remaining = 0.0
	leader.combat_wounds.erase("daze_seconds")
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
	var original: int = preferences.get_keybind("interact")
	preferences.set_keybind("interact", KEY_J)
	_press(KEY_J)
	await _steps(4)
	_check(cavern.is_active(), "The second campaign enters the cave with rebound Interact")
	var rebound := false
	if hud.dialogue() != null:
		for label in hud.dialogue().find_children("*", "Label", true, false):
			if label.text == preferences.keybind_text("interact"):
				rebound = true
	_check(rebound, "The lesson shows the new Interact binding")
	_press(KEY_ESCAPE)
	await _steps(3)
	_check(not state.is_paused and hud.dialogue() == null, "Escape resumes from the lesson")
	cavern._teleport(leader, Layout.ORIGIN + cavern.CACHE_POINT + Vector3(0.85, 0.06, 1.0), state.player_controller)
	await _steps(4)
	_press(KEY_J)
	await _steps(4)
	_check(cavern.shield_taken and not cavern.spears_taken and state.ammo.spears == 0 and leader.get_equipped_offhand_id() == "WOOD_SHIELD", "Taking the shield first grants no spears")
	preferences.set_keybind("interact", original)
	var skip := _button_in(hud._tutorial_panel, "Skip")
	_check(skip != null and skip.tooltip_text.begins_with("Skip the Waking Hollow"), "The objective card offers Skip and says what it does")
	if skip != null:
		_click_button(skip)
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
		_click_button(skip)
	await _steps(3)
	var confirm_skip: Button = _button_in(hud._overlays._confirmation, "Skip the cave") if hud._overlays._confirmation != null else null
	if confirm_skip != null:
		_click_button(confirm_skip)
	await _steps(6)
	leader = state.get_faction_leader(0)
	_check(cavern.state == "skipped" and not cavern.is_active() and not cavern.is_cave_position(leader.global_position)
		and not state.world_node._cave_lighting_active and cavern._rubble.visible, "Skip inside moves the chieftain out and seals the cave")
	_check(leader.get_equipped_weapon_id() == "STONE_SPEAR" and leader.get_equipped_offhand_id() == "WOOD_SHIELD"
		and PerkSystem.get_level(state.factions[0]) == 2 and state.get_faction_units(0).size() == 2,
		"Skip grants the spear, shield, Tribal Level 2 and the first follower")
	_check(state.ammo.spears == 4, "Skip after taking only the shield supplies one bundle")
	var granted: Node3D = cavern.follower_unit()
	_check(granted != null and str(granted.get("unit_name")) == "Barrius of Ugh" and int(granted.get("role")) == GameData.Role.WARRIOR
		and cavern.tribesman_taken and cavern.command_tutorial == cavern.COMMAND_DONE and state.tutorial_ordered
		and not cavern.is_cave_position(granted.global_position),
		"Skip's follower is Barrius of Ugh, a warrior outside, with the command tutorial's flag set")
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
	_check(state.hud_controller._tutorial_title.text.begins_with("Awakening Guide") and _log_contains("Pick up loose sticks"),
		"The valley start shows the Awakening Guide and the gathering launch message")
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
	var den := CampaignSave._unpack_opening_cavern({"state": "pending", "checkpoint": 4, "cache_taken": true})
	_check(not legacy.shrine_awake and den.shrine_awake, "Legacy saves keep a reached den awake and an unvisited shrine dormant")
	_check(legacy["gathered"] == [] and legacy["defeated"] == [] and legacy["target_struck"] == false,
		"A Phase 1 block without the Phase 2 keys starts every gather, foe and the target fresh")
	var messy: Dictionary = CampaignSave._unpack_opening_cavern({"state": "pending", "gathered": "deadwood",
		"defeated": [3, "waking_whelp", "waking_whelp", ""], "target_struck": "yes"})
	_check(messy["gathered"] == [] and messy["defeated"] == ["waking_whelp"] and messy["target_struck"] == false,
		"Malformed Phase 2 keys lose only their bad entries")
	var phase_two: Dictionary = CampaignSave._unpack_opening_cavern({"state": "pending", "mouth_position": [1, 2, 3], "boss_defeated": true,
		"gathered": ["deadwood"], "target_struck": true})
	_check(legacy["loot_taken"] == false and phase_two["loot_taken"] == false and phase_two["boss_defeated"] == true and phase_two["target_struck"] == true,
		"An older v5 block without loot_taken loads unchanged, leaving a defeated Ash Horn's bundle waiting")
	var looted: Dictionary = CampaignSave._unpack_opening_cavern({"state": "pending", "boss_defeated": true, "loot_taken": true})
	var odd: Dictionary = CampaignSave._unpack_opening_cavern({"state": "pending", "boss_defeated": true, "loot_taken": "yes"})
	_check(looted["loot_taken"] == true and odd["loot_taken"] == false, "loot_taken reads true only as a true bool")
	_check(legacy["captive_unit_id"] == 0 and legacy["refused"] == false and legacy["command_tutorial"] == 0,
		"An older v5 block without the Phase 4 keys has no follower id, no refusal and no command tutorial")
	var hired: Dictionary = CampaignSave._unpack_opening_cavern({"state": "pending", "tribesman_taken": true,
		"captive_unit_id": 41.0, "refused": true, "command_tutorial": 2})
	_check(hired["captive_unit_id"] == 41 and hired["refused"] == true and hired["command_tutorial"] == 2,
		"The Phase 4 keys round-trip, a whole-number float id included")
	var bad: Dictionary = CampaignSave._unpack_opening_cavern({"state": "pending", "captive_unit_id": -3, "refused": "yes",
		"command_tutorial": 9})
	var fraction: Dictionary = CampaignSave._unpack_opening_cavern({"state": "pending", "captive_unit_id": 2.5, "command_tutorial": "1"})
	_check(not bad.is_empty() and bad["captive_unit_id"] == 0 and bad["refused"] == false and bad["command_tutorial"] == 0
		and fraction["captive_unit_id"] == 0 and fraction["command_tutorial"] == 0,
		"Malformed Phase 4 keys fall back to their defaults and keep the block")


# ---- Phase 4: the Captive Pen ----------------------------------------------------------------

## Room 6: the bound captive, the dialogue by button and key, both replies, the hire, the command tutorial
## by the order strip's button and by [G] then [2], and loads before talking, after a refusal and mid-lesson.
func _captive_pen() -> bool:
	var cavern: Node = state.opening_cavern()
	var leader: CharacterBody3D = state.get_faction_leader(0)
	var hud: Control = state.hud_controller
	var interact: String = preferences.keybind_text("interact")
	await _steps(3)
	var captive: Node3D = cavern._captive
	_check(is_instance_valid(captive) and captive.has_meta("opening_captive") and str(captive.get("unit_name")) == "Barrius of Ugh"
		and int(captive.get("faction_id")) == -1 and int(captive.get("lineage")) == GameData.Lineage.CRAG_BORN
		and captive.get_parent() == cavern._interior and not state.get_faction_units(-1, false).has(captive)
		and (cavern._interior.get_node("CaptiveStake") as Node3D).visible,
		"Barrius of Ugh, Ash Horn's captive, is tied to a stake in the pen on the shared rig, out of every valley unit query")
	_check(hud._tutorial_action.visible and hud._tutorial_action.text.begins_with("Talk to the captive")
		and hud._tutorial_body.text.contains("[%s] to talk" % interact)
		and (cavern._labels.get("CaptiveMarker") as Label3D).text.contains("[%s] talk" % interact),
		"Beside Barrius of Ugh the card and his label offer Talk to the captive with the live Interact key")
	var bound := func() -> bool:
		var hollow: Node = state.opening_cavern()
		return not hollow.tribesman_taken and not hollow.refused and is_instance_valid(hollow._captive) and hollow.follower_unit() == null
	if not await _room_loads("the Captive Pen before talking", bound):
		return false
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	hud = state.hud_controller
	var food_key := "food"
	var resources: Dictionary = state.factions[0]["resources"]
	var plea_before: int = sound.get_cue_play_count("waking_hollow_brok_plea")

	# Without the bundle the card's button opens the dialogue with Join me disabled, and Esc leaves him.
	cavern.loot_taken = false
	leader.voice_id = "B"
	await _steps(3)
	_prompt(hud, true)
	await _steps(3)
	var box: Control = hud.dialogue()
	_check(box != null and box.title_label.text == "The Captive Pen" and box.line_label.text.contains("deep forces") and box.line_label.text.contains("haven’t eaten")
		and (box.find_child("Portrait", true, false) as TextureRect).texture != null and hud.blocks_world_input(),
		"The card's button opens the dialogue: Barrius of Ugh's portrait, name and plea, with world input blocked")
	await _dialogue_shot("07a-barrius")
	_check(cavern.voice_log == ["chieftain:B", "captive:text"],
		"The Chieftain's chosen voice speaks first and Barrius of Ugh answers in text")
	await _steps(34)
	_check(sound.get_cue_play_count("waking_hollow_brok_plea") == plea_before,
		"The previous captive recording stays silent")
	var join: Button = box.reply_buttons[0] if box != null else null
	var reason: Label = box.find_child("Reason1", true, false) if box != null else null
	_check(join != null and join.disabled and join.text.contains("Free him and share food (3 Food)") and reason != null and reason.text.contains("bundle")
		and box.reply_buttons[1].text.contains("Leave him for now"),
		"Join me shows its 3 Food cost and is disabled until Ash Horn's bundle is taken, saying why")
	_press(KEY_1)
	await _steps(2)
	_check(hud.dialogue() == box and not cavern.tribesman_taken, "The 1 key does nothing on a disabled Join me")
	_press(KEY_ESCAPE)
	await _steps(3)
	_check(hud.dialogue() == null and cavern.refused and not cavern.tribesman_taken and is_instance_valid(cavern._captive)
		and not state.is_paused and not hud._overlays.is_pause_visible() and _log_contains("You leave Barrius of Ugh bound"),
		"Esc picks Leave him for now: Barrius of Ugh stays bound and the pause menu stays shut")
	cavern.loot_taken = true
	leader.voice_id = ""
	await _steps(3)
	_check(hud._tutorial_body.text.contains("You left Barrius of Ugh bound") and hud._tutorial_action.text.begins_with("Talk to the captive"),
		"After a refusal the card says he can be asked again")
	var left_bound := func() -> bool:
		var hollow: Node = state.opening_cavern()
		return hollow.refused and not hollow.tribesman_taken and is_instance_valid(hollow._captive)
	if not await _room_loads("the Captive Pen after a refusal", left_bound, false):
		return false
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	hud = state.hud_controller
	resources = state.factions[0]["resources"]

	# With too little Food the Interact key opens it; Join me says how much is held, and a click on Leave closes it.
	var food: float = float(resources[food_key])
	resources[food_key] = 1.0
	_press(preferences.get_keybind("interact"))
	await _steps(3)
	box = hud.dialogue()
	reason = box.find_child("Reason1", true, false) if box != null else null
	_check(box != null and box.reply_buttons[0].disabled and reason != null and reason.text.contains("You hold 1"),
		"The Interact key opens the dialogue; with 1 Food Join me is disabled and says so")
	_check(cavern.voice_log.slice(-2) == ["chieftain:silent", "captive:text"],
		"A Chieftain without a chosen voice stays quiet and Barrius of Ugh answers at once")
	if box != null:
		_click_button(box.reply_buttons[1])
	await _steps(3)
	_check(hud.dialogue() == null and cavern.refused and not cavern.tribesman_taken, "Clicking Leave him for now closes the dialogue")

	# With the Food the 1 key hires him.
	resources[food_key] = food
	_press(preferences.get_keybind("interact"))
	await _steps(3)
	box = hud.dialogue()
	_check(box != null and not box.reply_buttons[0].disabled and box.find_child("Reason1", true, false) == null,
		"Holding the bundle's Food, Join me is enabled")
	var units_before: int = state.get_faction_units(0).size()
	if use_buttons and box != null:
		_click_button(box.reply_buttons[0])
	else:
		_press(KEY_1)
	await _steps(4)
	var follower: Node3D = cavern.follower_unit()
	box = hud.dialogue()
	_check(is_instance_valid(box) and box.line_label.text.contains("Find a place you trust"), "After eating, Barrius proposes a settlement")
	await _dialogue_shot("07b-promise")
	_press(KEY_1)
	await _steps(3)
	_check(hud.dialogue() == null and cavern.tribesman_taken and not cavern.refused and follower != null
		and is_equal_approx(float(resources[food_key]), food - 3.0) and state.get_faction_units(0).size() == units_before + 1,
		"Join me spends 3 Food and recruits Barrius of Ugh via %s" % _input_route(use_buttons))
	_check(follower != null and str(follower.get("unit_name")) == "Barrius of Ugh" and int(follower.get("role")) == GameData.Role.WARRIOR
		and cavern.captive_unit_id == int(follower.get("unit_id"))
		and int(follower.get("squad_order")) == GameData.SquadOrder.HOLD and follower.has_meta("opening_follower")
		and not is_instance_valid(cavern._captive) and not (cavern._interior.get_node("CaptiveStake") as Node3D).visible,
		"The bound captive becomes Barrius of Ugh the warrior, standing where he was tied, the stake bare")
	_check(hud._tutorial_progress.text.contains("✓ Free Barrius of Ugh") and cavern.command_tutorial == cavern.COMMAND_FOLLOW
		and hud._tutorial_body.text.contains("[%s] then [1]" % preferences.keybind_text("orders")),
		"The card ticks Free Barrius of Ugh and the command tutorial asks for Follow with the live keys")
	var chronicle_ok := false
	for entry: Dictionary in state.world_history.entries:
		chronicle_ok = chronicle_ok or str(entry.get("summary", "")).contains("Barrius of Ugh, Ash Horn's captive, joined")
	_check(chronicle_ok and AwakeningGuide.recruit_count(state) == 1, "The Chronicle records the hire and the tribe counts one follower")
	follower.unit_name = "Renamed"
	cavern._restore_follower(leader)
	_check(follower.unit_name == "Renamed", "Keep a player-assigned companion name")
	follower.unit_name = "Brok"
	var mid_lesson := func() -> bool:
		var hollow: Node = state.opening_cavern()
		var kin: Node3D = hollow.follower_unit()
		return hollow.tribesman_taken and hollow.command_tutorial == hollow.COMMAND_FOLLOW and kin != null and kin.unit_name == "Barrius of Ugh" 			and kin.has_meta("opening_follower") and kin.global_position.distance_to(state.get_faction_leader(0).global_position) < 4.0 			and is_equal_approx(float(state.factions[0]["resources"]["food"]), food - 3.0)
	if not await _room_loads("the Captive Pen mid-lesson", mid_lesson):
		return false
	cavern = state.opening_cavern()
	leader = state.get_faction_leader(0)
	var controller: Node = state.player_controller
	hud = state.hud_controller
	follower = cavern.follower_unit()

	# Follow by the order strip's button: he walks at heel across the pen.
	_press(preferences.get_keybind("orders"))
	await _steps(2)
	var follow_button: Button = hud._order_btns.get(GameData.SquadOrder.FOLLOW)
	_check(hud._order_strip_open and follow_button != null and follow_button.is_visible_in_tree(), "[G] opens the order strip with its Follow button")
	if use_buttons:
		_press(KEY_1)
	elif follow_button != null:
		_click_button(follow_button)
	await _steps(3)
	_check(cavern.command_tutorial == cavern.COMMAND_HOLD and int(follower.get("squad_order")) == GameData.SquadOrder.FOLLOW
		and hud._tutorial_body.text.contains("[%s] then [2]" % preferences.keybind_text("orders")),
		"Follow moves the card on to Hold via %s" % _input_route(not use_buttons))
	_check(await _walk_to(leader, controller, [Vector2(31, -45.5), Vector2(35, -45.5)]), "Walks across the Captive Pen")
	await _steps(90)
	_check(follower.global_position.distance_to(leader.global_position) < 3.6 and leader.is_on_floor(), "On Follow, Barrius of Ugh walks at the chieftain's heel")

	# Hold by [G] then [2]: he stays put while the chieftain walks away.
	_press(preferences.get_keybind("orders"))
	await _steps(2)
	var hold_button: Button = hud._order_btns.get(GameData.SquadOrder.HOLD)
	if use_buttons and hold_button != null:
		_click_button(hold_button)
	else:
		_press(KEY_2)
	await _steps(3)
	var held_at := follower.global_position
	_check(cavern.command_tutorial == cavern.COMMAND_DONE and int(follower.get("squad_order")) == GameData.SquadOrder.HOLD
		and state.tutorial_ordered and _log_contains("holds his ground") and _log_contains("Not every tribesman is this desperate"),
		"Hold finishes the lesson with the order flag and the note on wary ferals via %s" % _input_route(use_buttons))
	_check(await _walk_to(leader, controller, [Vector2(30, -50)]), "Walks away from Barrius of Ugh")
	await _steps(60)
	_check(follower.global_position.distance_to(held_at) < 0.3 and follower.global_position.distance_to(leader.global_position) > 4.5,
		"On Hold, Barrius of Ugh stays put as the chieftain walks away")
	var lesson_done := func() -> bool:
		var hollow: Node = state.opening_cavern()
		var kin: Node3D = hollow.follower_unit()
		return hollow.command_tutorial == hollow.COMMAND_DONE and state.tutorial_ordered and kin != null and kin.unit_name == "Barrius of Ugh" \
			and int(kin.get("squad_order")) == GameData.SquadOrder.HOLD and kin.global_position.distance_to(held_at) < 0.3
	if not await _room_loads("the Captive Pen with Barrius of Ugh holding at his post", lesson_done):
		return false
	cavern = state.opening_cavern()
	controller = state.player_controller
	hud = state.hud_controller
	# Follow again for the climb out.
	_press(preferences.get_keybind("orders"))
	await _steps(2)
	_press(KEY_1)
	await _steps(3)
	_check(int(cavern.follower_unit().get("squad_order")) == GameData.SquadOrder.FOLLOW
		and hud._tutorial_body.text.contains("Exit Slope"), "[G] then [1] calls Barrius of Ugh to heel, and the card points to the Exit Slope")
	return true


## F9 where the chieftain stands, then warm F10 and (unless cold is false) cold Continue, each checked against
## the saved spot and the room's own state.
func _room_loads(room: String, expect: Callable, cold: bool = true) -> bool:
	var leader: CharacterBody3D = state.get_faction_leader(0)
	var saved_at := leader.global_position
	_press(KEY_F9)
	await _steps(2)
	_check(_saved_block().get("active") == true, "F9 in %s writes the active cavern" % room)
	var cavern: Node = state.opening_cavern()
	cavern._teleport(leader, Layout.ORIGIN + Layout.SPAWN, state.player_controller)
	_press(KEY_F10)
	await _steps(8)
	leader = state.get_faction_leader(0)
	_check(state.opening_cavern().is_active() and _near(leader.global_position, saved_at, 1.0) and leader.is_on_floor()
		and absf(state.time_of_day - 7.5) < 0.01 and expect.call() == true, "Warm F10 in %s resumes in place with its state" % room)
	if not cold:
		return true
	if not await _cold_continue("in " + room):
		return false
	leader = state.get_faction_leader(0)
	_check(state.opening_cavern().is_active() and _near(leader.global_position, saved_at, 1.0) and leader.is_on_floor()
		and state.world_node._cave_lighting_active and absf(state.time_of_day - 7.5) < 0.01 and expect.call() == true,
		"Cold Continue in %s resumes in place, lit, with its state" % room)
	return true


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
	var creator_visible := false
	for heading: Label in page.find_children("*", "Label", true, false):
		creator_visible = creator_visible or (heading.is_visible_in_tree() and heading.text == "Create Your Chieftain")
	_check(creator_visible, "New Game opens Create Your Chieftain")
	_check(_button_in(page, "Awaken in the Valley") != null and _button_in(page, "Awaken at the Waking Hollow") != null,
		"New Game offers the Waking Hollow and the valley starts")
	var hollow := _button_in(page, "Awaken at the Waking Hollow")
	_check(hollow != null and hollow.theme_type_variation == &"PrimaryButton", "The Waking Hollow start is the primary choice")
	if not _press_button(page, label):
		return false
	var launched := await _wait_for_campaign()
	# Exercise the legacy exterior entry route. verify_opening_story covers the new default.
	if launched and label == "Awaken at the Waking Hollow" and _legacy_entry():
		state.opening_cavern().clear_story()
	return _check(launched, "%s starts the campaign" % label)


func _legacy_entry() -> bool:
	return true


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


func _dialogue_shot(label: String) -> void:
	if not out_dir.is_empty():
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png(out_dir.path_join(label + ".png")) == OK, "Capture " + label)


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
		if (node as Button).text.to_lower() == label.to_lower() and (node as Button).is_visible_in_tree() and not (node as Button).disabled:
			return node
	return null


func _press_button(scope: Node, label: String) -> bool:
	var button := _button_in(scope, label)
	if button == null:
		print("No button labelled ", label)
		return false
	button.pressed.emit()
	return true


func _input_route(button: bool) -> String:
	return "button" if button else "hotkey"


func _prompt(hud: Control, button: bool) -> void:
	if button:
		if _check(hud._tutorial_action.is_visible_in_tree(), "The contextual action button is visible"):
			_click_button(hud._tutorial_action)
	else:
		_press(preferences.get_keybind("interact"))


func _click_button(button: Button) -> void:
	var at := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	root.push_input(motion, true)
	_click(at)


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
