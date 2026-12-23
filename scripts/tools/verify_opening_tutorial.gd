extends SceneTree
## Forward+ end-to-end probe for Phase 2A: Playable Opening Tutorial.
## Run with isolated APPDATA and CHRIST_FALLOW_QA_APPDATA.

const AwakeningGuide = preload("res://scripts/core/awakening_guide.gd")
const OpeningProbe = preload("res://scripts/tools/overhaul_opening_probe.gd")
const FeralRecruitment = preload("res://scripts/core/feral_recruitment.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")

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


## PlayerController syncs the tutorial beacon every sixth physics frame. Wait one full period
## before reading the beacon, so the check does not depend on the frame the step started on.
const BEACON_SYNC_PHYSICS_FRAMES := 7


func beacon_sync() -> void:
	for _i in range(BEACON_SYNC_PHYSICS_FRAMES):
		await physics_frame


func screenshot(img_name: String) -> void:
	if not _screens:
		return
	await frames()
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	check(img.save_png(_out.path_join(img_name + ".png")) == OK, "screenshot " + img_name + " " + str(img.get_size()))


func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	event = InputEventKey.new()
	event.keycode = code
	root.push_input(event, true)


func click_at(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	root.push_input(motion, true)
	var event := InputEventMouseButton.new()
	event.position = pos
	event.global_position = pos
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)
	event = InputEventMouseButton.new()
	event.position = pos
	event.global_position = pos
	event.button_index = MOUSE_BUTTON_LEFT
	root.push_input(event, true)


func practice_punch(pos: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.position = pos
	event.global_position = pos
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = true
	root.push_input(event, true)
	await frames(6)
	# The physical fist needs movement over physics ticks while the grip is held.
	for i in 4:
		var motion := InputEventMouseMotion.new()
		motion.position = pos
		motion.global_position = pos
		motion.relative = Vector2(-48, -60)
		motion.screen_relative = motion.relative
		motion.button_mask = MOUSE_BUTTON_MASK_RIGHT
		root.push_input(motion, true)
		await physics_frame
	await frames(10)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)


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


func _find_role_option(scope: Node) -> OptionButton:
	for ctrl in scope.find_children("*", "OptionButton", true, false):
		var meta: String = str(ctrl.get_meta("drawer_focus", ""))
		if meta.begins_with("unit-role:") and ctrl.is_visible_in_tree():
			return ctrl as OptionButton
	return null


func _move_leader(pc: Node, pos: Vector3) -> void:
	pos = _game.ground_for_overhaul(pos)
	pc.leader_unit.global_position = pos
	_game.spatial_index.update_unit(pc.leader_unit)
	if pc.camera_pivot != null:
		pc.camera_pivot.global_position = pos + Vector3(0.0, 1.4, 0.0)


## The screen point nearest `preferred` whose ground the open blueprint accepts. World dressing can stand on a
## fixed point, so the suite looks for open ground there and then clicks it through the real input path.
func _open_ground_screen(pc: Node, vp_size: Vector2, preferred: Vector2) -> Vector2:
	var candidates: Array[Vector2] = []
	for ix in range(-4, 5):
		for iy in range(-4, 5):
			candidates.append(preferred + Vector2(ix, iy) * 0.04)
	candidates.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.distance_squared_to(preferred) < b.distance_squared_to(preferred))
	var ghost: Node3D = pc._blueprint_ghost
	for fraction in candidates:
		var screen := vp_size * fraction
		ghost.global_position = _game.ground_for_overhaul(pc._get_ground_mouse_pos(screen))
		if pc.blueprint_placement_message().is_empty():
			return screen
	return vp_size * preferred


func _in_awakening(point: Vector3) -> bool:
	var area: Rect2 = _game.valley_layout.source.awakening_area
	return area.get_center().distance_to(Vector2(point.x, point.z)) <= area.size.x * 0.5


func _run() -> void:
	_game = root.get_node("GameState")
	_data = root.get_node("GameData")

	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out-dir="):
			_out = argument.trim_prefix("--out-dir=")
	if not _out.is_empty() and (not _out.is_absolute_path() or DirAccess.make_dir_recursive_absolute(_out) != OK):
		push_error("Pass a writable absolute --out-dir.")
		quit(1)
		return
	_screens = not _out.is_empty() and DisplayServer.get_name() != "headless"

	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Set APPDATA and CHRIST_FALLOW_QA_APPDATA to an isolated writable directory.")
		quit(1)
		return

	var probe_path := "user://opening_tutorial_probe_%d.json" % Time.get_ticks_usec()
	var title_scene: PackedScene = load("res://scenes/ui/title_screen.tscn")
	_shell = title_scene.instantiate()
	root.add_child(_shell)
	await frames(2)

	press(_shell._title, "Start")
	await frames(14)
	press(_shell._title, "New Game")
	await frames(2)
	_shell._page._tribe.text = "Tutorial Tribe"
	press(_shell._page, "Awaken in the Valley")
	var deadline := Time.get_ticks_msec() + 120000
	while _shell._launching and Time.get_ticks_msec() < deadline:
		await process_frame
	await frames(12)

	check(_game.game_active and _game.hud_controller != null and _game.player_controller != null, "New campaign starts cleanly")
	if not _game.game_active or _game.hud_controller == null or _game.player_controller == null:
		quit(1)
		return

	var hud: Control = _game.hud_controller
	var pc: Node = _game.player_controller
	check(_game.valley_layout.id == "crown_ridges" and _game.map_exploration.enabled, "Awakening starts on Crown Ridges with fog on")
	check(_game.bandit_grace_remaining > 1190.0 and _game.bandit_grace_remaining <= 1200.0
		and (hud._grace_label.text.begins_with("Peace Buffer: 19:") or hud._grace_label.text == "Peace Buffer: 20:00"),
		"Awakening shows the full 20-minute Peace Buffer countdown")
	var beacon: Node3D = pc.get_tutorial_beacon()
	check(beacon != null and is_instance_valid(beacon), "TutorialBeacon instantiated")
	check(hud._tutorial_panel.visible and hud._tutorial_panel.size.y <= 160.0, "Guide panel visible with compact height")

	# --- STEP 1: Solo exploration & manual gathering (NO proximity auto-recruit, ferals do NOT flee) ---
	var target1: Dictionary = AwakeningGuide.get_objective_target(_game)
	check(bool(target1["active"]) and int(target1["step"]) == 1 and bool(target1["has_position"]), "Step 1 targets nearest resource node for solo gathering")
	await beacon_sync()
	check(beacon.is_beacon_visible(), "Beacon visible on Step 1")

	var ferals_init: Array = _game.get_faction_units(-1, true)
	check(ferals_init.size() >= 4, "Roaming feral tribesmen spawn in the Awakening clearing")
	var start_camp: Vector3 = _game.factions[0]["camp_position"]
	if not ferals_init.is_empty():
		var f0_feral: Node3D = ferals_init[0] as Node3D
		var f0_start: Vector3 = f0_feral.global_position
		check(_in_awakening(f0_start), "Opening roaming feral lies inside the 300 m starting area")
		_move_leader(pc, f0_start + Vector3(0.0, 0.0, 2.5))
		await frames(10)
		check(int(f0_feral.get("faction_id")) == -1 and AwakeningGuide.recruit_count(_game) == 0,
			"Walking up to a roaming feral does NOT auto-recruit them on proximity")
		check(str(f0_feral.get("feral_state")) == "wary" and f0_feral.global_position.distance_to(f0_start) < 2.0,
			"Approached feral becomes wary and holds ground instead of fleeing like wildlife")
		key(KEY_E)
		await frames(3)
		check(int(f0_feral.get("faction_id")) == -1 and AwakeningGuide.recruit_count(_game) == 0,
			"Offering food before founding camp & reaching Level 2 is gated")

	# Gather 3 times by hand: the guide re-targets the next loose pickup or berry bush after each one.
	check(str(target1.get("gather_mode", "")) == "hand", "Step 1 prefers a loose pickup or berry bush near camp")
	var res1_pos: Vector3 = target1["position"]
	_move_leader(pc, res1_pos + Vector3(0.0, 0.0, 1.4))
	await beacon_sync()
	check(beacon.get_prompt_text() == "[E] Gather", "Proximity prompt shows [E] Gather near a hand pickup on Step 1")
	await screenshot("tutorial_01_step1_solo_harvest")
	for _h in range(3):
		var gather_target: Dictionary = AwakeningGuide.get_objective_target(_game)
		if int(gather_target.get("step", 0)) != 1 or not bool(gather_target.get("has_position", false)):
			break
		_move_leader(pc, (gather_target["position"] as Vector3) + Vector3(0.0, 0.0, 1.4))
		# A roaming feral within 4.2 m takes Interact first, as in play; step any that wandered close aside.
		for fu: Node in _game.get_faction_units(-1, true):
			var fb := fu as Node3D
			var away: Vector3 = fb.global_position - pc.leader_unit.global_position
			away.y = 0.0
			if away.length() < 6.0:
				fb.global_position = _game.ground_for_overhaul(pc.leader_unit.global_position + (away.normalized() if away.length() > 0.1 else Vector3.RIGHT) * 9.0)
				_game.spatial_index.update_unit(fb)
		await frames(2)
		pc._harvest_cd = 0.0
		var before_count: int = _game.tutorial_harvest_count
		key(KEY_E)
		await frames(3)
		if _game.tutorial_harvest_count == before_count:
			var gnode: Node = AwakeningGuide.find_gather_target(_game, pc.leader_unit.global_position).get("node") as Node
			var feral_d := INF
			for fu: Node in _game.get_faction_units(-1, true):
				feral_d = minf(feral_d, (fu as Node3D).global_position.distance_to(pc.leader_unit.global_position))
			print("  gather miss mode=%s type=%s nearest_feral=%.2f" % [gather_target.get("gather_mode", ""),
				str(gnode.get_meta("node_type", "")) if gnode != null else "?", feral_d])
	check(_game.tutorial_harvest_count >= 3 and _game.tutorial_harvested and _game.tutorial_step == 2,
		"3 manual solo harvests earn gathering XP and advance tutorial to Step 2")
	# Ensure ample wood for Campfire + Hut + Healing Shack
	_game.add_resource(0, "wood", 10.0)

	# --- STEP 2: Found village (Build highlight + Campfire auto-select + placement) ---
	await frames(2)
	var target2: Dictionary = AwakeningGuide.get_objective_target(_game)
	check(int(target2["step"]) == 2 and str(target2["highlight_hud"]) == "BUILD" and str(target2["highlight_building"]) == "CAMPFIRE", "Step 2 targets Build -> CAMPFIRE")
	check(hud.get_highlighted_hud_tab() == "BUILD", "HUD highlights Build button on Step 2")
	check(beacon.is_beacon_visible(), "Beacon points to clear founding ground on Step 2")

	_move_leader(pc, start_camp)
	await frames(2)
	key(KEY_B)
	await frames(2)
	check(hud._active_tab == "BUILD", "B opens Build drawer")
	var build_drawer: Control = hud._drawer_views["BUILD"]
	check(build_drawer.get_recommended_building() == "CAMPFIRE" and build_drawer.get_selected_building() == "CAMPFIRE", "BuildDrawer recommends and auto-selects CAMPFIRE on Step 2")
	check(build_drawer.is_place_action_highlighted(), "BuildDrawer highlights Place Campfire action on Step 2")
	check(_has_label_containing(build_drawer, "RECOMMENDED"), "BuildDrawer renders RECOMMENDED badge")
	await screenshot("tutorial_02_step2_build_drawer")
	press(hud._drawer_content, "Place Campfire")
	await frames(2)
	check(pc.is_build_mode and pc.blueprint_type == "CAMPFIRE", "Campfire blueprint mode starts")
	check(hud._tutorial_body.text.contains("Left-click [LMB]"), "Guide body updates to placement instruction in build mode")

	var vp_size: Vector2 = root.get_visible_rect().size
	var ghost_motion := InputEventMouseMotion.new()
	ghost_motion.position = vp_size * Vector2(0.54, 0.45)
	ghost_motion.global_position = vp_size * Vector2(0.54, 0.45)
	root.push_input(ghost_motion, true)
	await frames(2)
	await screenshot("tutorial_03_step2_campfire_ghost")
	click_at(_open_ground_screen(pc, vp_size, Vector2(0.54, 0.45)))
	await frames(4)
	check(bool(_game.factions[0]["is_founded"]) and _game.has_building(0, "CAMPFIRE", true), "Campfire placed and village founded")
	check(_in_awakening(_game.factions[0]["camp_position"]), "Founding stays inside the 300 m starting area")
	check(_game.tutorial_step == 3, "Founding Campfire advances tutorial to Step 3")

	# --- STEP 3: Build Sleeping Hut & Shaman's Healing Shack + reach Tribal Level 2 + Save/Load ---
	await frames(2)
	var target3_pre: Dictionary = AwakeningGuide.get_objective_target(_game)
	check(int(target3_pre["step"]) == 3 and str(target3_pre["highlight_hud"]) == "BUILD" and str(target3_pre["highlight_building"]) == "WEAPON_BENCH",
		"Step 3 points the unarmed Chieftain to the Weapon Crafting Station")
	var camp_pos: Vector3 = _game.factions[0]["camp_position"]
	_move_leader(pc, camp_pos + Vector3(-14.0, 0.0, 6.0))
	await frames(3)
	key(KEY_B)
	await frames(2)
	check(build_drawer.get_recommended_building() == "WEAPON_BENCH" and build_drawer.get_selected_building() == "WEAPON_BENCH",
		"BuildDrawer recommends and auto-selects the Tier 1 Weapon Crafting Station")
	press(hud._drawer_content, "Place Blueprint")
	await frames(2)
	check(pc.is_build_mode and pc.blueprint_type == "WEAPON_BENCH", "Weapon Crafting Station blueprint mode starts")
	click_at(_open_ground_screen(pc, vp_size, Vector2(0.55, 0.45)))
	await frames(4)
	var benches: Array = _game.get_faction_buildings(0, "WEAPON_BENCH")
	check(benches.size() == 1, "Weapon Crafting Station blueprint placed")
	if benches.is_empty():
		quit(1)
		return
	var bench: Node3D = benches[0]
	_move_leader(pc, bench.global_position + Vector3(0, 0, 1.8))
	for _i in range(12):
		if bench.is_constructed:
			break
		pc._harvest_cd = 0.0
		key(KEY_E)
		await frames(2)
	check(bench.is_constructed and _game.get_faction_units(0).size() == 1, "Solo Chieftain finishes building the station with E")
	await beacon_sync()
	check(is_instance_valid(pc._weapon_bench_prompt) and pc._weapon_bench_prompt.visible, "The completed station shows its overhead interaction prompt")
	key(KEY_E)
	await frames(2)
	var crafting: Control = hud._drawer_views.get("COLONY")
	check(is_instance_valid(crafting) and crafting._section == "Crafting" and crafting._weapon_bench == bench,
		"E opens Colony Crafting focused on the station")
	var stock: Dictionary = _game.factions[0]["stockpile"]
	var resources: Dictionary = _game.factions[0]["resources"]
	var wood_before: float = resources["wood"]
	# The weapon bench now opens on Spears and separates recipe selection from Craft.
	for tag in ["family:Clubs", "recipe:wooden_clubs", "craft:wooden_clubs"]:
		var selected: Button
		for widget in crafting.find_children("*", "Button", true, false):
			if widget.get_meta("drawer_focus", "") == tag and widget.is_visible_in_tree():
				selected = widget
				break
		check(selected != null and not selected.disabled, "Weapon Bench " + tag)
		if selected == null or selected.disabled:
			break
		selected.grab_focus()
		key(KEY_ENTER)
		await frames(2)
	await frames(2)
	check(int(stock["wooden_clubs"]) == 1 and is_equal_approx(float(resources["wood"]), wood_before - 4.0)
		and _game.factions[0]["craft_queue"].is_empty(), "Recipe button instantly handcrafts a Wooden Club using four wood")
	check(pc.leader_unit.get_equipped_weapon_id() == "UNARMED" and AwakeningGuide.has_opening_weapon(_game),
		"The first crafted weapon advances the objective and stays in stock until equipped")
	key(KEY_ESCAPE)
	await frames(2)
	key(KEY_TAB)
	await frames(2)
	check(crafting._section == "Crafting" and crafting._weapon_bench == null,
		"Opening Tribe Hub normally clears the closed station's crafting focus")
	key(KEY_ESCAPE)
	await frames(2)
	var next_target: Dictionary = AwakeningGuide.get_objective_target(_game)
	check(next_target["highlight_building"] == "SLEEPING_HUT", "Guide points to the Sleeping Hut after the first weapon")
	_move_leader(pc, camp_pos + Vector3(14.0, 0.0, 6.0))
	await frames(3)

	key(KEY_B)
	await frames(2)
	check(build_drawer.get_recommended_building() == "SLEEPING_HUT" and build_drawer.get_selected_building() == "SLEEPING_HUT",
		"BuildDrawer recommends and auto-selects SLEEPING_HUT on Step 3")
	press(hud._drawer_content, "Place Blueprint")
	await frames(2)
	check(pc.is_build_mode and pc.blueprint_type == "SLEEPING_HUT", "Sleeping Hut blueprint mode starts")
	click_at(_open_ground_screen(pc, vp_size, Vector2(0.55, 0.45)))
	await frames(4)
	var huts_all: Array = _game.get_faction_buildings(0, "SLEEPING_HUT", false)
	check(huts_all.size() >= 1, "Sleeping Hut blueprint placed")
	if huts_all.is_empty():
		quit(1)
		return
	var hut: Node3D = huts_all[0] as Node3D
	check(not bool(hut.get("is_constructed")) and _game.tutorial_step == 3, "Unfinished Sleeping Hut keeps tutorial at Step 3")

	# Mid-tutorial Save/Load check at Step 3
	check(_game.save_game(probe_path), "Save mid-tutorial at Step 3")
	check(_game.load_game(probe_path), "Reload mid-tutorial save at Step 3")
	await frames(3)
	pc = _game.player_controller
	hud = _game.hud_controller
	beacon = pc.get_tutorial_beacon()
	build_drawer = hud._drawer_views["BUILD"]
	check(_game.tutorial_step == 3 and hud._tutorial_panel.visible, "Reload restores exact Step 3 and guide panel")
	var reloaded_huts: Array = _game.get_faction_buildings(0, "SLEEPING_HUT", false)
	check(reloaded_huts.size() == 1 and not bool(reloaded_huts[0].get("is_constructed")), "Reload restores unfinished Sleeping Hut blueprint")
	hut = reloaded_huts[0] as Node3D

	# Finish Sleeping Hut via [E]
	_move_leader(pc, hut.global_position + Vector3(0.0, 0.0, 1.8))
	await beacon_sync()
	check(beacon.get_prompt_text() == "[E] Help Build", "Proximity prompt shows [E] Help Build near Sleeping Hut blueprint")
	for _i in range(12):
		if bool(hut.get("is_constructed")):
			break
		pc._harvest_cd = 0.0
		key(KEY_E)
		await frames(2)
	check(bool(hut.get("is_constructed")), "Pressing [E] finishes Sleeping Hut construction")

	# Now Step 3 guides to Shaman's Healing Shack (unlocked at Lv 1)
	await frames(2)
	var target3_shack: Dictionary = AwakeningGuide.get_objective_target(_game)
	check(int(target3_shack["step"]) == 3 and str(target3_shack["highlight_building"]) == "SHAMAN_SHACK",
		"Step 3 next targets SHAMAN_SHACK once Sleeping Hut is finished")
	var shack: Node3D = OpeningProbe.place_and_build(_game, "SHAMAN_SHACK", target3_shack["position"]) as Node3D
	await frames(4)
	check(shack != null and bool(shack.get("is_constructed")), "Shaman's Healing Shack built at Level 1")
	if shack == null:
		quit(1)
		return
	check(PerkSystem.get_level(_game.factions[0]) >= 2 and _game.tutorial_step == 4,
		"Solo gathering + Campfire + Hut + Healing Shack reaches Tribal Level 2 and advances to Step 4")

	# --- STEP 4: Discover Roaming Feral — Test BOTH Path A (Food Offer) & Path B (Subdue -> Healing Shack -> Captive) ---
	var target4: Dictionary = AwakeningGuide.get_objective_target(_game)
	check(int(target4["step"]) == 4 and bool(target4["has_position"]), "Step 4 beacons nearest roaming feral tribesman")
	var wild_ferals: Array = _game.get_faction_units(-1, true)
	check(wild_ferals.size() >= 4, "At least 4 roaming ferals available to verify both O17 paths and edge cases")
	if wild_ferals.size() < 4:
		quit(1)
		return

	# Path B first (while still on Step 4): Fight -> Hostile -> Subdue -> Carry to Healing Shack -> Heal -> Feed -> Join!
	var feral_b: Node = wild_ferals[1]
	_move_leader(pc, (feral_b as Node3D).global_position + Vector3(0.0, 0.0, 1.6))
	await frames(3)
	var b_start_pos: Vector3 = (feral_b as Node3D).global_position
	feral_b.take_damage(10.0, pc.leader_unit, 0)
	check(str(feral_b.get("feral_state")) == "hostile", "Attacking a roaming feral turns them hostile")
	feral_b._physics_process(0.1)
	check((feral_b as Node3D).global_position.distance_to(pc.leader_unit.global_position) <= b_start_pos.distance_to(pc.leader_unit.global_position) + 1.0,
		"Hostile feral engages instead of fleeing")
	# Subdue feral to 0 HP
	feral_b.take_damage(float(feral_b.hp) + 5.0, pc.leader_unit, 0)
	check(FeralRecruitment.is_subdued_feral(feral_b) and feral_b.is_wounded and int(feral_b.faction_id) == -3,
		"Defeating a feral puts them into subdued capture state instead of instant death")
	# Carry to Healing Shack via [E]
	# Ferals roam at random, and the Weapon Crafting Station takes [E] first within 4 m (by design). Carry the
	# subdued feral clear of it so the press can only mean delivery.
	for live_bench: Node3D in _game.get_faction_buildings(0, "WEAPON_BENCH", true):
		var away: Vector3 = (feral_b as Node3D).global_position - live_bench.global_position
		away.y = 0.0
		if away.length() < 7.0:
			var clear_dir: Vector3 = away.normalized() if away.length() > 0.1 else Vector3.RIGHT
			(feral_b as Node3D).global_position = _game.ground_for_overhaul(live_bench.global_position + clear_dir * 8.0)
			_game.spatial_index.update_unit(feral_b)
	_move_leader(pc, (feral_b as Node3D).global_position + Vector3(0.0, 0.0, 1.5))
	await frames(2)
	key(KEY_E)
	await frames(3)
	check(FeralRecruitment.is_captive(feral_b) and feral_b.is_healing_in_shack and is_equal_approx(float(feral_b.captive_resistance), 100.0),
		"Pressing [E] near subdued feral delivers them to Healing Shack as a Captive (100% resistance)")
	check(not _game.get_faction_units(0, true).has(feral_b), "Captive is excluded from player roster & Warhorn until recruited")
	# Verify ColonyDrawer & UnitInspector show Captive
	hud.toggle_drawer("COLONY")
	await frames(2)
	check(_has_label_containing(hud._drawer_views["COLONY"], "Healing Shack Captives"), "ColonyDrawer lists Healing Shack Captives")
	key(KEY_ESCAPE)
	await frames(2)
	hud.inspect_unit(feral_b)
	await frames(2)
	check(hud._inspector_panel._insp_status.text.contains("Captive") and hud._inspector_panel._insp_feral_btn.visible and hud._inspector_panel._insp_release_btn.visible,
		"UnitInspector displays Captive status, Feed button, and Release button")
	hud._inspector_panel.close()
	# Heal captive inside shack
	for _heal_step in range(15):
		if not feral_b.is_wounded:
			break
		feral_b._physics_process(1.0)
	check(not feral_b.is_wounded and FeralRecruitment.is_captive(feral_b) and is_equal_approx(float(feral_b.hp), float(feral_b.max_hp)),
		"Captive heals to full HP at the Healing Shack and remains non-hostile while resistance > 0")
	# Feed captive via [E] once -> resistance drops from 100 to 65
	_game.add_resource(0, "food", 20.0)
	_move_leader(pc, (feral_b as Node3D).global_position + Vector3(0.0, 0.0, 1.5))
	await frames(2)
	key(KEY_E)
	await frames(2)
	check(FeralRecruitment.is_captive(feral_b) and float(feral_b.captive_resistance) < 70.0 and float(feral_b.food_offer_cd) > 0.0,
		"Pressing [E] feeds captive, reduces resistance, and starts feeding cooldown")
	# Advance midnight rations twice -> captive agrees to join Faction 0!
	FeralRecruitment.apply_daily_captive_upkeep(_game)
	FeralRecruitment.apply_daily_captive_upkeep(_game)
	await frames(3)
	check(feral_b.get_equipped_weapon_id() == "UNARMED" and feral_b.get_equipped_armor_id() == "NONE",
		"The recruited feral joins with fists and no armor")
	check(int(feral_b.faction_id) == 0 and str(feral_b.feral_state) == "" and AwakeningGuide.recruit_count(_game) >= 1,
		"Path B captive reaches 0% resistance after feeding/care and joins player tribe")
	check(_game.tutorial_step == 5, "Recruiting first feral advances tutorial to Step 5")

	# Path A verification (Food Offering refusal + acceptance) on another roaming feral
	var feral_a: Node = wild_ferals[0]
	var food_before_a: float = float(_game.factions[0]["resources"]["food"])
	var res_refuse: Dictionary = FeralRecruitment.offer_food(_game, feral_a, 0.99)
	check(bool(res_refuse["ok"]) and not bool(res_refuse["joined"]) and int(feral_a.faction_id) == -1 and int(feral_a.food_offer_count) == 1,
		"Path A food offering refusal spends Food, warms trust, and sets cooldown")
	check(float(_game.factions[0]["resources"]["food"]) < food_before_a, "Food offering deducts camp Food")
	var res_cd: Dictionary = FeralRecruitment.offer_food(_game, feral_a, 0.0)
	check(not bool(res_cd["ok"]) and str(res_cd["reason"]) == "cooldown", "Food offering respects cooldown between attempts")
	feral_a.food_offer_cd = 0.0
	var res_join: Dictionary = FeralRecruitment.offer_food(_game, feral_a, 0.0)
	check(bool(res_join["ok"]) and bool(res_join["joined"]) and int(feral_a.faction_id) == 0 and str(feral_a.feral_state) == "",
		"Path A food offering acceptance recruits feral into player tribe")

	# Captive Edge Cases: Manual Release & Healing Shack Destruction
	var feral_c: Node = wild_ferals[2]
	FeralRecruitment.subdue_feral(_game, feral_c, 0)
	FeralRecruitment.deliver_to_shack(_game, feral_c, shack)
	check(FeralRecruitment.is_captive(feral_c), "Captive C housed for Release edge-case check")
	check(FeralRecruitment.release_captive(_game, feral_c) and int(feral_c.faction_id) == -1 and str(feral_c.feral_state) == "roaming",
		"Manual Release frees captive cleanly back to roaming")
	var feral_d: Node = wild_ferals[3]
	FeralRecruitment.subdue_feral(_game, feral_d, 0)
	FeralRecruitment.deliver_to_shack(_game, feral_d, shack)
	check(FeralRecruitment.is_captive(feral_d), "Captive D housed for Shack Destruction edge-case check")
	shack.take_damage(9999.0, 5)
	check(int(feral_d.faction_id) == -1 and str(feral_d.feral_state) == "roaming",
		"Destroying the Healing Shack releases housed captive cleanly without softlock")

	# --- STEP 5: Assign Follower Role, Combat Readiness & Handover ---
	await frames(2)
	check(hud.get_highlighted_hud_tab() == "COLONY", "Step 5 highlights Tribe/Colony to assign follower role first")
	key(KEY_TAB)
	await frames(2)
	var colony_drawer: Control = hud._drawer_views["COLONY"]
	var role_opt: OptionButton = _find_role_option(colony_drawer)
	check(role_opt != null, "Colony roster exposes follower role selector on Step 5")
	if role_opt != null:
		var builder_idx: int = role_opt.get_item_index(_data.Role.BUILDER_CRAFTER)
		role_opt.select(builder_idx)
		role_opt.item_selected.emit(builder_idx)
	await frames(2)
	key(KEY_ESCAPE)
	await frames(2)
	check(_game.tutorial_assigned_role, "Assigning follower role marks Step 5 role task complete")

	var res_before: Dictionary = _game.factions[0]["resources"].duplicate()
	key(KEY_Z)
	await frames(5)
	check(pc.is_first_person and pc._solid_melee_ready(), "Z captures the mouse for physical melee practice")
	await practice_punch(root.get_visible_rect().get_center())
	await frames(3)
	check(_game.tutorial_cleaved, "RMB drag practices the physical punch")
	# F is refused while the swing is still in its windup or contact window; let it finish first.
	for _wait in range(90):
		if not pc._chieftain_combat.active() and not pc._chieftain_combat.windup:
			break
		await physics_frame
	pc._javelin_cd = 0.0
	key(KEY_F)
	await frames(3)
	check(_game.tutorial_thrown and not _game.tutorial_completed and hud._tutorial_body.text.contains("[G]"),
		"F throws a rock from the unarmed loadout and the guide prompts for Orders")
	key(KEY_G)
	check(hud._order_strip_open and hud._tutorial_body.text.contains("[1]"), "G opens the strip and the guide points to Follow")
	key(KEY_ESCAPE)
	check(not hud._order_strip_open and not _game.is_paused and not _game.tutorial_ordered,
		"Escape dismisses the strip without pausing or recording an order")
	key(KEY_G)
	key(KEY_1)
	await frames(3)
	check(_game.tutorial_ordered and _game.tutorial_completed, "G then 1 practices Follow and completes the O17 Awakening Guide")
	await frames(2)
	check(not hud._tutorial_panel.visible and not beacon.is_beacon_visible(), "Completed tutorial hides guide panel and beacon")
	var res_after: Dictionary = _game.factions[0]["resources"]
	check(is_equal_approx(float(res_after["food"]), float(res_before["food"]) + 10.0), "Completion pays +10 Food")
	check(is_equal_approx(float(res_after["wood"]), float(res_before["wood"]) + 10.0), "Completion pays +10 Wood")
	check(is_equal_approx(float(res_after["flint"]), float(res_before["flint"]) + 5.0), "Completion pays +5 Flint")
	_game._process(0.5)
	check(is_equal_approx(float(_game.factions[0]["resources"]["food"]), float(res_after["food"])), "Completion bonus paid only once")

	# --- FRESH SKIP CHECK ---
	_game.start_new_campaign("Enoch", "Skip Probe", _data.Lineage.CRAG_BORN)
	await beacon_sync()
	check(hud._tutorial_panel.visible and beacon.is_beacon_visible() and _game.is_raid_grace_active(), "Fresh campaign shows guide, beacon, and Peace Buffer")
	press(hud._tutorial_panel, "Skip")
	await frames(3)
	check(_game.tutorial_skipped and not hud._tutorial_panel.visible and not beacon.is_beacon_visible(), "Skip hides guide panel and beacon")
	check(hud.get_highlighted_hud_tab() == "", "Skip clears HUD highlights")
	check(_game.is_raid_grace_active() and _game.bandit_grace_remaining > 1190.0, "Skip keeps the full Peace Buffer active")

	_game.end_campaign()
	root.remove_child(_shell)
	_shell.queue_free()
	if FileAccess.file_exists(probe_path):
		DirAccess.remove_absolute(probe_path)
	await frames(2)

	if _failed:
		print("OPENING TUTORIAL VERIFICATION FAILED")
		quit(1)
	else:
		print("OPENING TUTORIAL VERIFICATION PASSED")
		quit(0)


func _has_label_containing(scope: Node, needle: String) -> bool:
	for node in scope.find_children("*", "Label", true, false):
		var lbl := node as Label
		if lbl != null and lbl.is_visible_in_tree() and lbl.text.contains(needle):
			return true
	return false
