extends SceneTree
## Job 7b verifier (U2): verifies crisp 2D WorldPromptsOverlay layering above PSX and below modals,
## camera behind/modal hiding, tiered visibility ranges, single lit keycap among overlapping
## interactables, verb-to-action parity across overworld & caves (including Barrius of Ugh), live keybind
## rebinding, and TP/FP views at 90%/110% UI scale across 1280x720 and 1600x900.

const HollowJawLayout = preload("res://scripts/systems/hollow_jaw_layout.gd")
const PlayerGathering = preload("res://scripts/core/player_gathering.gd")
const SAVE_PATH := "user://christ_fallow_save.json"

var PlayerInteraction
var state: Node
var preferences: Node
var title: Node
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/") or FileAccess.file_exists(SAVE_PATH):
		push_error("Use run-case.ps1 with an isolated empty save slot.")
		quit(1)
		return

	state = root.get_node("GameState")
	PlayerInteraction = load("res://scripts/entities/player_interaction.gd")
	preferences = root.get_node("Preferences")
	title = (load("res://scenes/ui/title_screen.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await process_frame

	# --- Campaign 1: Valley Overworld + Hollow Jaw ---
	title._begin_campaign(false, "Kael", "Ashvale", GameData.Lineage.CRAG_BORN, true, false)
	if not _check(await _wait_for_campaign(), "Valley campaign starts cleanly"):
		_finish()
		return

	await _verify_layering_and_modals()
	await _verify_camera_behind_and_tiered_visibility()
	await _verify_keycap_states_overlap_and_rebind()
	await _verify_overworld_interact_verbs_and_actions()
	await _verify_hollow_jaw_prompts()

	# --- Campaign 2: Waking Hollow (Cavern entry, Loot, Barrius of Ugh talk via hotkey & button) ---
	state.title_requested.emit()
	for _i in range(240):
		await process_frame
		if not state.game_active and not title._launching:
			break
	await process_frame
	title._begin_campaign(false, "Kael", "Ashvale", GameData.Lineage.CRAG_BORN, true, true)
	if not _check(await _wait_for_campaign(), "Waking Hollow campaign starts cleanly"):
		_finish()
		return

	await _verify_waking_hollow_prompts()
	_finish()


func _verify_layering_and_modals() -> void:
	var hud: Control = state.hud_controller
	var world: Node = state.world_node
	var overlay: CanvasLayer = hud.get_world_prompts_overlay()
	var psx_layer: CanvasLayer = world.get("_psx_layer") as CanvasLayer
	var ui_layer: CanvasLayer = hud.get_parent() as CanvasLayer

	_check(overlay != null and overlay is CanvasLayer, "WorldPromptsOverlay is mounted as a CanvasLayer")
	_check(psx_layer != null and overlay.layer > psx_layer.layer,
		"WorldPromptsOverlay layer (%d) sits above PSXPostLayer (%d)" % [overlay.layer, psx_layer.layer if psx_layer != null else -1])
	_check(ui_layer != null and overlay.layer < ui_layer.layer,
		"WorldPromptsOverlay layer (%d) sits below UILayer (%d)" % [overlay.layer, ui_layer.layer if ui_layer != null else -1])
	_check(overlay.is_overlay_active() and overlay.visible, "WorldPromptsOverlay is active during live gameplay")

	# Modals / drawers block world input -> overlay hides
	hud.toggle_drawer("BUILD")
	await _steps(3)
	_check(hud.blocks_world_input() and not overlay.is_overlay_active() and not overlay.visible,
		"Overlay hides while Build drawer blocks world input")
	hud.close_drawer()
	await _steps(3)
	_check(overlay.is_overlay_active() and overlay.visible, "Overlay restores when Build drawer closes")

	hud.toggle_world_map()
	await _steps(3)
	_check(hud.blocks_world_input() and not overlay.is_overlay_active() and not overlay.visible,
		"Overlay hides while World Map blocks world input")
	hud.toggle_world_map()
	await _steps(3)

	hud._overlays.toggle_pause()
	await _steps(3)
	_check(not overlay.is_overlay_active() and not overlay.visible, "Overlay hides while Pause modal is open")
	hud._overlays.toggle_pause()
	await _steps(3)
	_check(overlay.is_overlay_active() and overlay.visible, "Overlay restores after unpausing")


func _verify_camera_behind_and_tiered_visibility() -> void:
	var leader: CharacterBody3D = state.get_faction_leader(0)
	var controller: Node = state.player_controller
	var overlay: CanvasLayer = state.hud_controller.get_world_prompts_overlay()
	var camp: Vector3 = state.valley_layout.camp_position(0)
	var stand: Vector3 = state.ground_for_overhaul(camp + Vector3(0.0, 0.0, 12.0))
	_place_unit(leader, stand)
	var look_ahead: Vector3 = state.ground_for_overhaul(stand + Vector3(0.0, 0.0, -18.0))
	_aim(leader, controller, look_ahead, false)
	await _steps(4)

	# Anchor behind camera is hidden
	var behind_pos := stand + Vector3(0.0, 2.0, 22.0)
	overlay.register_anchor("test:behind", {"position": behind_pos, "title": "Behind Anchor", "tier": "landmark", "max_dist": 60.0})
	overlay.refresh_now()
	_check(_find_nameplate(overlay, "test:behind").is_empty(), "Anchor behind Camera3D is hidden")
	overlay.unregister_anchor("test:behind")

	# Tiered ranges: place a leader or boss, regular villager, and wild animal at 18 m ahead
	var high_tier: Node3D = null
	var high_tier_id := ""
	for fid in range(1, 7):
		var rl: Node3D = state.get_faction_leader(fid) as Node3D
		if is_instance_valid(rl) and rl.get("is_dead") != true:
			high_tier = rl
			high_tier_id = "leader:%d" % int(rl.get("unit_id"))
			break
	if high_tier == null:
		for w: Node in state.wildlife_container.get_children():
			if w.get("is_dead") != true and w.get("is_boss") == true:
				high_tier = w as Node3D
				high_tier_id = "boss:%d" % w.get_instance_id()
				break
	var villager: Node3D = null
	for u: Node in state.units_container.get_children():
		if u != leader and u != high_tier and u.get("is_leader") != true and u.get("is_dead") != true:
			villager = u as Node3D
			break
	var animal: Node3D = null
	for w: Node in state.wildlife_container.get_children():
		if w.get("is_dead") != true and w.get("is_boss") != true:
			animal = w as Node3D
			break

	var far_spot: Vector3 = state.ground_for_overhaul(stand + Vector3(0.0, 0.0, -18.0))
	if high_tier != null:
		high_tier.visible = true
		_place_unit(high_tier, far_spot + Vector3(-1.5, 0.0, 0.0))
		if high_tier.get_parent() == state.wildlife_container:
			state.spatial_index.update_wildlife(high_tier)
	if villager != null:
		villager.visible = true
		_place_unit(villager, far_spot + Vector3(1.5, 0.0, 0.0))
	if animal != null:
		animal.visible = true
		animal.global_position = far_spot + Vector3(3.0, 0.0, 0.0)
		state.spatial_index.update_wildlife(animal)
	await _steps(4)
	overlay.refresh_now()

	var villager_id := "unit:%d" % int(villager.get("unit_id")) if villager != null else ""
	var animal_id := "wildlife:%d" % animal.get_instance_id() if animal != null else ""
	if high_tier != null:
		_check(not _find_nameplate(overlay, high_tier_id).is_empty(), "Leader/boss nameplate is visible at 18 m")
	if villager != null:
		_check(_find_nameplate(overlay, villager_id).is_empty(), "Regular villager nameplate is hidden at 18 m")
	if animal != null:
		_check(_find_nameplate(overlay, animal_id).is_empty(), "Regular wild animal nameplate is hidden at 18 m")

	# Move villager & animal to 5 m -> both become visible
	var near_spot: Vector3 = state.ground_for_overhaul(stand + Vector3(0.0, 0.0, -5.0))
	if villager != null:
		_place_unit(villager, near_spot + Vector3(-1.0, 0.0, 0.0))
	if animal != null:
		animal.global_position = near_spot + Vector3(1.0, 0.0, 0.0)
		state.spatial_index.update_wildlife(animal)
	await _steps(4)
	overlay.refresh_now()
	if villager != null:
		_check(not _find_nameplate(overlay, villager_id).is_empty(), "Regular villager nameplate appears within close proximity (5 m)")
	if animal != null:
		_check(not _find_nameplate(overlay, animal_id).is_empty(), "Wild animal nameplate appears within close proximity (5 m)")

	if high_tier != null and high_tier_id.begins_with("leader:"):
		var original := int(high_tier.unit_level)
		high_tier.unit_level = 9
		overlay.refresh_now()
		var plate := _find_nameplate(overlay, high_tier_id)
		_check(str(plate.get("title", "")).contains("Lv. 9") and plate.get("threat") == true,
			"Overlevelled rival has a threat-tinted level")
		state.hud_controller.inspect_unit(high_tier)
		var inspector: Control = state.hud_controller._inspector_panel
		_check(inspector.visible and inspector._insp_title.text.contains("Lv. 9"), "Inspector shows the same level")
		inspector.close()
		high_tier.unit_level = original

	# Migrated Label3D nodes stay off the 3D render pass (layers == 0)
	_check(leader._leader_nameplate != null and leader._leader_nameplate.layers == 0,
		"Leader Label3D backing has layers=0 (not rendered through 3D/PSX pass)")


func _verify_keycap_states_overlap_and_rebind() -> void:
	var leader: CharacterBody3D = state.get_faction_leader(0)
	var controller: Node = state.player_controller
	var overlay: CanvasLayer = state.hud_controller.get_world_prompts_overlay()
	var camp: Vector3 = state.valley_layout.camp_position(0)
	var bench_pos: Vector3 = state.ground_for_overhaul(camp + Vector3(14.0, 0.0, 14.0))
	var bench: Node3D = state.faction_controllers[0].spawn_building("WEAPON_BENCH", bench_pos, 0.0, true) as Node3D
	await _steps(3)

	# 1. Approach range (7.0 m from Weapon Bench): dim/hollow keycap, no active lit keycap
	var approach_pos: Vector3 = state.ground_for_overhaul(bench_pos + Vector3(0.0, 0.0, 7.0))
	_place_unit(leader, approach_pos)
	_aim(leader, controller, bench_pos + Vector3.UP * 1.5, false)
	await _steps(4)
	overlay.refresh_now()
	var bench_approach := _find_keycap(overlay, "weapon_bench:%d" % bench.get_instance_id())
	_check(not bench_approach.is_empty() and bench_approach.get("active") == false and str(bench_approach.get("verb")) == "",
		"Approach range shows dim/hollow keycap with no verb")
	_check(overlay.get_active_keycap().is_empty(), "No active glowing keycap outside interact range")

	# 2. Overlapping interactables inside interact range: Weapon Bench + Roaming Feral
	var feral: Node3D = null
	for u: Node in state.get_faction_units(-1, false):
		if u.get("is_dead") != true:
			feral = u as Node3D
			break
	if feral != null:
		_place_unit(feral, state.ground_for_overhaul(bench_pos + Vector3(1.2, 0.0, 1.0)))
	_place_unit(leader, state.ground_for_overhaul(bench_pos + Vector3(0.0, 0.0, 2.0)))
	_aim(leader, controller, bench_pos + Vector3.UP * 1.5, false)
	await _steps(4)
	overlay.refresh_now()

	var active_count := 0
	for kc: Dictionary in overlay.get_visible_keycaps():
		if kc.get("active") == true:
			active_count += 1
	var active_kc: Dictionary = overlay.get_active_keycap()
	_check(active_count == 1 and not active_kc.is_empty() and str(active_kc.get("verb")) == "Craft",
		"Exactly one keycap lights up among overlapping interactables, matching Weapon Bench priority ('Craft')")
	_check(str(active_kc.get("key")) == preferences.keybind_text("interact"),
		"Active keycap displays live Interact keybind")

	# 3. Live keybind rebind updates keycap letter immediately
	preferences.set_keybind("interact", KEY_U)
	await _steps(2)
	_check(str(overlay.get_active_keycap().get("key")) == "U",
		"Live Preferences keybind rebind updates floating keycap immediately to 'U'")
	preferences.set_keybind("interact", KEY_E)
	await _steps(2)
	_check(str(overlay.get_active_keycap().get("key")) == "E",
		"Restoring Interact keybind updates floating keycap immediately back to 'E'")


func _verify_overworld_interact_verbs_and_actions() -> void:
	var leader: CharacterBody3D = state.get_faction_leader(0)
	var controller: Node = state.player_controller
	var hud: Control = state.hud_controller
	var overlay: CanvasLayer = hud.get_world_prompts_overlay()

	# A. Weapon Bench: verb == Craft -> pressing Interact opens drawer
	var active_before: Dictionary = PlayerInteraction.get_active_interact_target(controller)
	_check(str(active_before.get("verb")) == "Craft", "Weapon Bench active target reports 'Craft'")
	_press(preferences.get_keybind("interact"))
	await _steps(4)
	_check(hud._drawer_panel.visible and hud._active_tab == "COLONY",
		"Pressing Interact on Weapon Bench opens the Weapon Bench drawer")
	hud.close_drawer()
	await _steps(3)

	# B. Hand Gather (loose pickup or berry bush): verb == Gather -> pressing Interact gathers
	var gather_node: Node3D = null
	for n: Node in state.resources_container.get_children():
		if PlayerGathering.is_hand_node(n):
			gather_node = n as Node3D
			break
	if gather_node == null:
		for n: Node in state.resources_container.get_children():
			if str(n.get_meta("node_type", "")) == "BERRY_BUSH":
				gather_node = n as Node3D
				break
	if _check(gather_node != null, "Found hand-gatherable node for Gather parity check"):
		# Keep roaming ferals clear of the gather node so Gather has priority
		for u: Node in state.get_faction_units(-1, false):
			var u3 := u as Node3D
			if u3 != null and u3.global_position.distance_to(gather_node.global_position) < 8.0:
				_place_unit(u3, state.ground_for_overhaul(gather_node.global_position + Vector3(20.0, 0.0, 20.0)))
		_place_unit(leader, state.ground_for_overhaul(gather_node.global_position + Vector3(0.0, 0.0, 1.5)))
		_aim(leader, controller, gather_node.global_position + Vector3.UP * 0.5, false)
		await _steps(4)
		overlay.refresh_now()
		var g_target: Dictionary = PlayerInteraction.get_active_interact_target(controller)
		_check(str(g_target.get("verb")) == "Gather" and str(overlay.get_active_keycap().get("verb")) == "Gather",
			"Hand-gather node lights up with 'Gather' (got target=%s kc=%s)" % [str(g_target.get("verb")), str(overlay.get_active_keycap().get("verb"))])
		var res_before: float = float(state.factions[0]["resources"]["food"]) + float(state.factions[0]["resources"]["wood"]) + float(state.factions[0]["resources"]["stone"]) + float(state.factions[0]["resources"]["flint"])
		_press(preferences.get_keybind("interact"))
		await _steps(4)
		var res_after: float = float(state.factions[0]["resources"]["food"]) + float(state.factions[0]["resources"]["wood"]) + float(state.factions[0]["resources"]["stone"]) + float(state.factions[0]["resources"]["flint"])
		_check(res_after > res_before, "Pressing Interact on 'Gather' target collects resources")

	# Ensure founded tribe, housing cap, and Tribal Level 8 so Feral Offer Food and Mount are unlocked
	state.factions[0]["is_founded"] = true
	state.factions[0]["level"] = 8
	state.factions[0]["xp"] = 6000.0
	state.factions[0]["resources"]["food"] = 120.0
	var hut_pos: Vector3 = state.ground_for_overhaul(state.valley_layout.camp_position(0) + Vector3(-20.0, 0.0, -20.0))
	state.faction_controllers[0].spawn_building("SLEEPING_HUT", hut_pos, 0.0, true)

	# C. Feral Offer Food: verb == Offer Food -> pressing Interact offers food
	var feral: Node3D = null
	for u: Node in state.get_faction_units(-1, false):
		if u.get("is_dead") != true and str(u.get("feral_state")) in ["", "roaming", "wary"]:
			feral = u as Node3D
			break
	if _check(feral != null, "Found roaming feral for Offer Food parity check"):
		var clear_spot: Vector3 = state.ground_for_overhaul(state.valley_layout.camp_position(0) + Vector3(-28.0, 0.0, 18.0))
		_place_unit(feral, clear_spot)
		_place_unit(leader, state.ground_for_overhaul(clear_spot + Vector3(0.0, 0.0, 2.2)))
		_aim(leader, controller, clear_spot + Vector3.UP * 1.4, false)
		await _steps(4)
		overlay.refresh_now()
		var f_target: Dictionary = PlayerInteraction.get_active_interact_target(controller)
		_check(str(f_target.get("verb")) == "Offer Food" and str(overlay.get_active_keycap().get("verb")) == "Offer Food",
			"Roaming feral lights up with 'Offer Food' (got target=%s kc=%s)" % [str(f_target.get("verb")), str(overlay.get_active_keycap().get("verb"))])
		var food_before: float = float(state.factions[0]["resources"]["food"])
		_press(preferences.get_keybind("interact"))
		await _steps(4)
		var food_after: float = float(state.factions[0]["resources"]["food"])
		_check(food_after < food_before or int(feral.get("faction_id")) == 0,
			"Pressing Interact on 'Offer Food' executes feral food offer")

	# D. Mount / Tame: verb == Mount -> pressing Interact mounts animal
	var pen_pos: Vector3 = state.ground_for_overhaul(state.valley_layout.camp_position(0) + Vector3(-36.0, 0.0, -14.0))
	state.faction_controllers[0].spawn_building("ANIMAL_PEN", pen_pos, 0.0, true)
	var animal: Node3D = null
	for w: Node in state.wildlife_container.get_children():
		if w.get("is_dead") != true and str(w.get("animal_type")) in ["BOAR", "DEER", "MAMMOTH"]:
			animal = w as Node3D
			break
	if _check(animal != null, "Found mountable animal for Mount parity check"):
		var mount_spot: Vector3 = state.ground_for_overhaul(pen_pos + Vector3(6.0, 0.0, 0.0))
		animal.global_position = mount_spot
		animal.owner_faction = 0
		animal.maturity_remaining = 0.0
		animal.training_feeds = 99
		animal.missed_rations = 0
		animal.bonded_rider_id = 0
		state.spatial_index.update_wildlife(animal)
		_place_unit(leader, state.ground_for_overhaul(mount_spot + Vector3(0.0, 0.0, 2.0)))
		_aim(leader, controller, mount_spot + Vector3.UP * 1.0, false)
		await _steps(4)
		overlay.refresh_now()
		var m_target: Dictionary = PlayerInteraction.get_active_interact_target(controller)
		_check(str(m_target.get("verb")) == "Mount" and str(overlay.get_active_keycap().get("verb")) == "Mount",
			"Trained mount lights up with 'Mount'")
		_press(preferences.get_keybind("interact"))
		await _steps(4)
		_check(controller.is_mounted(), "Pressing Interact on 'Mount' mounts the livestock")
		_press(preferences.get_keybind("interact"))
		await _steps(4)
		_check(not controller.is_mounted(), "Pressing Interact while mounted dismounts cleanly")


func _verify_hollow_jaw_prompts() -> void:
	var leader: CharacterBody3D = state.get_faction_leader(0)
	var controller: Node = state.player_controller
	var overlay: CanvasLayer = state.hud_controller.get_world_prompts_overlay()
	var cave: Node = state.world_node.cave_expedition

	leader.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id": "WOOD_SHIELD"})
	var exterior: Vector3 = cave.safe_exterior_arrival()
	_place_unit(leader, exterior + Vector3.UP * 0.06)
	for _i in range(150):
		await physics_frame
		if cave.can_enter(leader, controller) and state.world_node.landing_ready(exterior):
			break
	var pilot_cave: Node3D = cave.call("_pilot_cave") as Node3D
	_aim(leader, controller, pilot_cave.global_position + Vector3(0.0, 2.5, 4.0), false)
	await _steps(4)
	overlay.refresh_now()
	var entry_kc: Dictionary = overlay.get_active_keycap()
	_check(str(entry_kc.get("verb")) == "Enter", "Outside Hollow Jaw mouth keycap lights up with 'Enter'")
	_press(preferences.get_keybind("interact"))
	await _steps(10)
	_check(cave.is_active(), "Pressing Interact on 'Enter' enters Hollow Jaw")

	# Inside Hollow Jaw: check Ember Pit prompt in TP/FP at 90%/110% and 1280x720 / 1600x900
	var embers: Vector3 = cave.INTERIOR_ORIGIN + HollowJawLayout.EMBERS
	_place_unit(leader, embers + Vector3(0.0, 0.05, 1.6))
	await _verify_views_scales_and_resolutions("Hollow Jaw", leader, controller, overlay, embers + Vector3.UP * 1.1, "Rest")


func _verify_waking_hollow_prompts() -> void:
	var leader: CharacterBody3D = state.get_faction_leader(0)
	var controller: Node = state.player_controller
	var hud: Control = state.hud_controller
	var overlay: CanvasLayer = hud.get_world_prompts_overlay()
	var cavern: Node = state.opening_cavern()

	# Outside Waking Hollow mouth -> Enter
	_aim(leader, controller, cavern.mouth_target() + Vector3.UP * 2.5, false)
	await _steps(4)
	overlay.refresh_now()
	_check(str(overlay.get_active_keycap().get("verb")) == "Enter", "Outside Waking Hollow keycap lights up with 'Enter'")
	_press(preferences.get_keybind("interact"))
	await _steps(10)
	_check(cavern.is_active(), "Pressing Interact on 'Enter' enters the Waking Hollow")

	_press(KEY_ENTER)
	await _steps(3)
	# Defeat Ash Horn -> Loot bundle parity
	cavern.boss_defeated = true
	cavern.loot_taken = false
	cavern.call("_update_interior_labels")
	var loot_pos: Vector3 = cavern.INTERIOR_ORIGIN + cavern.Layout.LOOT_POINT
	_place_unit(leader, loot_pos + Vector3(0.0, 0.05, 1.3))
	_aim(leader, controller, loot_pos + Vector3.UP * 0.8, false)
	await _steps(4)
	overlay.refresh_now()
	_check(str(overlay.get_active_keycap().get("verb")) == "Loot", "Ash Horn's bundle lights up with 'Loot'")
	_press(preferences.get_keybind("interact"))
	await _steps(4)
	_check(cavern.loot_taken == true, "Pressing Interact on 'Loot' collects Ash Horn's bundle")

	# Captive Pen: Barrius of Ugh -> Talk parity in TP/FP at 90%/110% and 1280x720 / 1600x900
	var captive_pos: Vector3 = cavern.INTERIOR_ORIGIN + cavern.CAPTIVE_POINT
	_place_unit(leader, captive_pos + Vector3(1.5, 0.05, 1.2))
	await _verify_views_scales_and_resolutions("Waking Hollow (Barrius of Ugh)", leader, controller, overlay, captive_pos + Vector3.UP * 1.4, "Talk")

	# Follow Barrius of Ugh Talk by hotkey -> opens DialogueBox -> hides overlay -> Esc closes
	_press(preferences.get_keybind("interact"))
	await _steps(4)
	_check(hud.dialogue() != null and hud.dialogue().visible, "Pressing Interact beside Barrius of Ugh opens DialogueBox")
	_check(not overlay.is_overlay_active() and not overlay.visible, "WorldPromptsOverlay hides behind Barrius of Ugh's DialogueBox")
	_press(KEY_ESCAPE)
	await _steps(4)
	_check(hud.dialogue() == null or not hud.dialogue().visible, "Esc closes Barrius of Ugh's DialogueBox")

	# Follow Barrius of Ugh Talk by HUD card button -> also opens DialogueBox
	if _check(hud._tutorial_action.visible, "Objective card offers Talk to the captive button"):
		hud._tutorial_action.pressed.emit()
		await _steps(4)
		_check(hud.dialogue() != null and hud.dialogue().visible, "Objective card button also opens Barrius of Ugh's DialogueBox")
		_press(KEY_ESCAPE)
		await _steps(4)


func _verify_views_scales_and_resolutions(label: String, leader: CharacterBody3D, controller: Node,
		overlay: CanvasLayer, look_at_pos: Vector3, expected_verb: String) -> void:
	for res: Vector2i in [Vector2i(1280, 720), Vector2i(1600, 900)]:
		DisplayServer.window_set_size(res)
		await _steps(3)
		for scale_val: float in [0.9, 1.1]:
			preferences.set_value("ui_scale", scale_val)
			await _steps(3)
			for fp: bool in [false, true]:
				_aim(leader, controller, look_at_pos, fp)
				await _steps(4)
				overlay.refresh_now()
				var kc: Dictionary = overlay.get_active_keycap()
				var vp_size: Vector2 = root.get_visible_rect().size
				var pos: Vector2 = kc.get("screen_pos", Vector2(-1, -1)) as Vector2
				var in_bounds := pos.x >= 0.0 and pos.x <= vp_size.x and pos.y >= 0.0 and pos.y <= vp_size.y
				_check(not kc.is_empty() and str(kc.get("verb")) == expected_verb and in_bounds,
					"%s [%s, %.0f%%, %dx%d]: active keycap '%s' projected in bounds" % [
						label, "FP" if fp else "TP", scale_val * 100.0, res.x, res.y, expected_verb])
	preferences.set_value("ui_scale", 1.0)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	await _steps(2)


func _find_nameplate(overlay: CanvasLayer, id: String) -> Dictionary:
	for np: Dictionary in overlay.get_visible_nameplates():
		if str(np.get("id")) == id:
			return np
	return {}


func _find_keycap(overlay: CanvasLayer, id: String) -> Dictionary:
	for kc: Dictionary in overlay.get_visible_keycaps():
		if str(kc.get("id")) == id:
			return kc
	return {}


func _aim(leader: CharacterBody3D, controller: Node, target: Vector3, fp: bool) -> void:
	if controller.is_first_person != fp:
		controller.set_first_person(fp)
	if is_instance_valid(controller.camera_pivot):
		controller.camera_pivot.global_position = leader.global_position + Vector3.UP * 1.4
		controller._last_cam_pivot = Vector3.INF
	var delta := target - leader.global_position
	var flat := Vector2(delta.x, delta.z)
	var yaw := atan2(-flat.x, -flat.y) if flat.length() > 0.05 else 0.0
	leader.rotation.y = yaw
	controller.cam_yaw = rad_to_deg(yaw)
	if fp:
		var eye := leader.global_position + Vector3.UP * 1.55
		var d := target - eye
		var horiz := Vector2(d.x, d.z).length()
		controller.fp_pitch = clampf(rad_to_deg(atan2(d.y, maxf(horiz, 0.1))), -35.0, 35.0)
	else:
		controller.cam_pitch = 20.0
		controller.cam_distance = 7.5
		controller.target_cam_distance = 7.5


func _place_unit(u: Node3D, pos: Vector3) -> void:
	u.global_position = pos
	if u.get_parent() == state.units_container:
		state.spatial_index.update_unit(u)


func _press(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := InputEventKey.new()
	up.keycode = code
	up.pressed = false
	Input.parse_input_event(up)


func _steps(n: int) -> void:
	for _i in range(n):
		await physics_frame
		await process_frame


func _wait_for_campaign() -> bool:
	var deadline := Time.get_ticks_msec() + 120000
	while title._launching and Time.get_ticks_msec() < deadline:
		await process_frame
	for _i in range(12):
		await process_frame
	if not title._launching and state.game_active == true and is_instance_valid(state.get_faction_leader(0)):
		await _steps(10)
		return true
	return false


func _check(cond: bool, msg: String) -> bool:
	checks += 1
	if not cond:
		failures += 1
		print("FAIL %s" % msg)
		push_error("FAIL " + msg)
	return cond


func _finish() -> void:
	if failures == 0:
		print("WORLD PROMPTS VERIFICATION PASSED (%d checks)" % checks)
	else:
		print("WORLD PROMPTS VERIFICATION FAILED (%d/%d failed)" % [failures, checks])
	quit(0 if failures == 0 else 1)
