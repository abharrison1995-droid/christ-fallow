extends SceneTree
## Crown Ridges resource placement, live harvesting, and version 5 persistence.

const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const Data = preload("res://scripts/core/game_data.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const OutpostRules = preload("res://scripts/core/outpost_rules.gd")
const SAVE_PATH := "user://world-economy-probe.json"
const OUTPOST_SAVE_PATH := "user://world-economy-outposts.json"
var _state: Node
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, title: String) -> bool:
	if ok:
		print("PASS ", title)
	else:
		_failures += 1
		push_error("FAIL " + title)
	return ok


func _run() -> void:
	var roster := Data.active_resource_keys()
	roster.erase("faith")
	_check(roster == ["food", "wood", "stone", "flint", "hide", "bone", "fiber", "obsidian"], "Eight core materials in HUD order")
	_check(Data.CRAFT_RECIPES.hide_tunic.costs.fiber > 0 and Data.CRAFT_RECIPES.bows.costs.fiber > 0
		and Data.BUILDINGS.SLEEPING_HUT.costs.fiber > 0 and Data.CRAFT_RECIPES.obsidian_knives.costs.obsidian > 0,
		"Cloth, bowstrings and roofing consume Fiber and late blades require Obsidian")
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if not _check(not scratch.is_empty() and OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"),
			"Use isolated campaign data"):
		quit(1)
		return
	_state = root.get_node("GameState")
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main := scene.instantiate()
	root.add_child(main)
	await process_frame
	if not _check(_state.start_new_campaign("Ena", "Regional Stock Probe", Data.Lineage.CRAG_BORN), "Start Crown Ridges"):
		quit(1)
		return
	_state.skip_awakening_guide()
	await _verify_samples()
	await _verify_outposts()
	_state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await process_frame
	main = scene.instantiate()
	root.add_child(main)
	await process_frame
	_check(_state.load_game(SAVE_PATH) and _state.signature_samples == {"heartwood": true}
		and _state.factions[0]["resources"].get("heartwood", 0.0) == 2.0, "Cold load preserves the forest stock and spent sample")
	_state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await process_frame
	main = scene.instantiate()
	root.add_child(main)
	await process_frame
	_check(_state.load_game(OUTPOST_SAVE_PATH) and OutpostRules.get_site_outpost(_state, "forest_outpost") != null,
		"Cold load preserves player Outpost, storage, and stationed worker")
	var cold_outpost: Node = OutpostRules.get_site_outpost(_state, "forest_outpost")
	if cold_outpost != null:
		_check(is_equal_approx(float(cold_outpost.outpost_storage.get("heartwood", 0.0)), 4.0)
			and OutpostRules.get_outpost_workers(_state, 0, "forest_outpost").size() == 1,
			"Cold load retains Outpost storage balance and stationed worker assignment")
	_state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await process_frame
	if _failures == 0:
		print("WORLD ECONOMY VERIFICATION PASSED")
	quit(0 if _failures == 0 else 1)


func _verify_samples() -> void:
	var deposits: Dictionary = _state.world_node._signature_deposits
	var layout: RefCounted = _state.valley_layout.source
	_check(deposits.size() == 8, "All eight authored regions have a stock deposit")
	for resource: String in deposits:
		var node: Node3D = deposits[resource]
		var point := Vector2(node.global_position.x, node.global_position.z)
		_check(layout.region_at(point) == Data.SIGNATURE_RESOURCES[resource]["region"]
			and _state.get_overhaul_navigation().ground(node.global_position).is_equal_approx(node.global_position),
			"%s lies on its regional terrain" % Data.resource_label(resource))
	if not _check(deposits.has("heartwood"), "Sunbough Forest exposes an authored Heartwood sample"):
		return
	var tree: Node3D = deposits["heartwood"]
	var leader: Node3D = _state.get_faction_leader(0)
	_check(not _state.collect_signature_sample(leader, tree), "The chieftain must reach the resource")
	leader.global_position = _state.ground_for_overhaul(tree.global_position + Vector3.RIGHT * 0.8)
	_state.spatial_index.update_unit(leader)
	_state.world_node.update_signature_prompts(leader)
	var prompt: Label3D = tree.get_node("Prompt")
	_check(prompt.visible and prompt.text == "[E] Collect Heartwood", "Approaching the site reveals the sample prompt")
	var stock: Dictionary = _state.factions[0]["resources"]
	_check(not _state.can_afford(0, {"heartwood": 2}), "Building costs read the regional stock")
	_tap(KEY_E)
	_check(stock.get("heartwood", 0.0) == 2.0 and _state.can_afford(0, {"heartwood": 2}), "E collects the sample into the colony stock")
	_state.player_controller._harvest_cd = 0.0
	_tap(KEY_E)
	_check(stock["heartwood"] == 2.0, "The regional sample pays once")
	_tap(KEY_TAB)
	var colony: Control = _state.hud_controller._drawer_views["COLONY"]
	colony.select_section("Crafting")
	var shows_stock := colony.find_children("*", "Label", true, false).any(func(label: Label):
		return "Regional stock" in label.text and "2 Heartwood" in label.text)
	_check(shows_stock, "Colony Crafting shows the gathered Heartwood")
	_tap(KEY_ESCAPE)
	if not _check(_state.save_game(SAVE_PATH) and _state.load_game(SAVE_PATH), "Warm load round-trips regional stock"):
		return
	var restored_stock: Dictionary = _state.factions[0]["resources"]
	_check(restored_stock.get("heartwood", 0.0) == 2.0 and _state.signature_samples.has("heartwood"),
		"The spent site and its resource balance both restore")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	var invalid := raw.duplicate(true)
	invalid["signature_samples"]["unknown_resource"] = true
	_check(CampaignSave.unpack(invalid).is_empty(), "Unknown saved sample IDs are rejected")
	invalid = raw.duplicate(true)
	invalid["factions"]["0"]["resources"]["heartwood"] = -2.0
	_check(CampaignSave.unpack(invalid).is_empty(), "Negative regional stock is rejected")
	for material in ["fiber", "obsidian"]:
		for value in [-1, "2", null]:
			invalid = raw.duplicate(true)
			invalid["factions"]["0"]["resources"][material] = value
			_check(CampaignSave.unpack(invalid).is_empty(), "Reject invalid " + material)
		raw["factions"]["0"]["resources"].erase(material)
	var legacy: Dictionary = CampaignSave.unpack(raw.duplicate(true))
	_check(not legacy.is_empty() and legacy.factions[0].resources.fiber == 0 and legacy.factions[0].resources.obsidian == 0,
		"Absent Fiber and Obsidian default to zero")
	raw.erase("signature_samples")
	raw["factions"]["0"]["resources"].erase("heartwood")
	_check(not CampaignSave.unpack(raw).is_empty(), "Earlier Crown Ridges v5 saves read without regional fields")


func _verify_outposts() -> void:
	var fc0: Node = _state.faction_controllers[0]
	var hud: Control = _state.hud_controller
	var pc: Node = _state.player_controller
	var leader: Node3D = _state.get_faction_leader(0)
	var camp: Node = fc0.spawn_building("CAMPFIRE", _state.valley_layout.camp_position(0), 0.0, true)
	_state.factions[0]["is_founded"] = true
	_state.factions[0]["camp_position"] = camp.global_position
	var res0: Dictionary = _state.factions[0]["resources"]
	for rk in ["food", "wood", "stone", "flint", "hide", "bone", "faith"]:
		res0[rk] = 300.0

	# 1. Level 5 unlock gate in BuildDrawer
	_tap(KEY_B)
	await process_frame
	var build_drawer: Control = hud._drawer_views["BUILD"]
	var out_btn: Button = _find_tagged_button(build_drawer, "OUTPOST")
	var place_btn: Button = _find_tagged_button(build_drawer, "place")
	if _check(out_btn != null, "BuildDrawer lists OUTPOST in Settlement"):
		out_btn.pressed.emit()
		await process_frame
		_check(place_btn != null and place_btn.disabled and place_btn.text == "Requires Tribal Level 5",
			"OUTPOST is locked at Lv.1 (%s)" % (place_btn.text if place_btn != null else "null"))
	_tap(KEY_ESCAPE)
	await process_frame

	var xp_to_5 := 0.0
	for lv in range(1, 5):
		xp_to_5 += PerkSystem.xp_for_next_level(lv)
	_state.award_xp(0, xp_to_5, "Outpost gate test")
	_tap(KEY_B)
	await process_frame
	out_btn = _find_tagged_button(build_drawer, "OUTPOST")
	place_btn = _find_tagged_button(build_drawer, "place")
	if out_btn != null:
		out_btn.pressed.emit()
		await process_frame
		_check(place_btn != null and not place_btn.disabled, "OUTPOST unlocks in BuildDrawer at Level 5")
		place_btn.pressed.emit()
		await process_frame
	_check(pc.is_build_mode and pc.blueprint_type == "OUTPOST", "Clicking Place enters OUTPOST build mode")

	# 2. Reject placement off-site, snap & place on forest_outpost, reject duplicate
	pc._blueprint_ghost.global_position = _state.valley_layout.camp_position(0) + Vector3(12.0, 0.0, 12.0)
	_check(not pc.blueprint_placement_message().is_empty(), "Outpost placement rejected away from authored sites")

	var forest_site := OutpostRules.site_by_id(_state.valley_layout, "forest_outpost")
	var forest_pos := OutpostRules.site_world_pos(_state, forest_site)
	pc._blueprint_ghost.global_position = forest_pos
	var place_msg: String = pc.blueprint_placement_message()
	_check(place_msg.is_empty(), "Outpost placement allowed on authored forest_outpost site (%s)" % place_msg)
	pc._try_place_blueprint()
	var outpost: Node = OutpostRules.get_site_outpost(_state, "forest_outpost")
	if not _check(outpost != null and not outpost.is_constructed, "Placed OUTPOST blueprint at forest_outpost"):
		return

	var bp_empty := outpost._visual_root.get_node_or_null("Stock_Empty") as Node3D
	var bp_half := outpost._visual_root.get_node_or_null("Stock_Half") as Node3D
	var bp_full := outpost._visual_root.get_node_or_null("Stock_Full") as Node3D
	_check((bp_empty == null or not bp_empty.visible) and (bp_half == null or not bp_half.visible)
		and (bp_full == null or not bp_full.visible), "Outpost blueprint hides Stock_Empty/Half/Full")

	# Duplicate site rejected
	pc.enter_build_mode("OUTPOST")
	pc._blueprint_ghost.global_position = forest_pos
	_check(pc.blueprint_placement_message() == "This outpost site is already claimed.", "Second OUTPOST at same site rejected")
	pc.exit_build_mode()

	# 3. Construction and Stock_Empty -> Stock_Half -> Stock_Full visibility
	outpost.advance_construction(outpost.build_time + 0.1)
	_check(outpost.is_constructed, "Outpost completes construction")
	if "--legacy-settlement-art" not in OS.get_cmdline_user_args():
		_check(outpost._visual_root.scene_file_path == "res://assets/models/buildings/approved/outpost_tier1_stages.glb", "Exact approved Outpost scene")
	var s_empty := outpost._visual_root.get_node_or_null("Stock_Empty") as Node3D
	var s_half := outpost._visual_root.get_node_or_null("Stock_Half") as Node3D
	var s_full := outpost._visual_root.get_node_or_null("Stock_Full") as Node3D
	_check(s_empty != null and s_empty.visible and not s_half.visible and not s_full.visible,
		"Constructed empty Outpost shows Stock_Empty")
	OutpostRules.add_to_storage(outpost, "heartwood", 4.0)
	_check(not s_empty.visible and s_half.visible and not s_full.visible,
		"Partially stocked Outpost shows Stock_Half")
	OutpostRules.add_to_storage(outpost, "heartwood", 6.0)
	_check(not s_empty.visible and not s_half.visible and s_full.visible,
		"Well-stocked Outpost shows Stock_Full")
	var visible_triangles := 0
	for m: MeshInstance3D in outpost.find_children("*","MeshInstance3D",true,false):
		if m.is_visible_in_tree() and m.mesh != null:
			visible_triangles += m.mesh.get_faces().size()/3
	print("VISIBLE OUTPOST stage=0 full_stock triangles=",visible_triangles)
	OutpostRules.take_porter_batch(outpost, 10.0)
	_check(s_empty.visible and OutpostRules.total_stored(outpost.outpost_storage) <= 0.01,
		"Emptying Outpost returns visual to Stock_Empty")

	# 4. [E] opens Outposts tab, station worker, harvest into storage, dispatch porter & deliver once
	var worker: Node = fc0.spawn_colonist(forest_pos + Vector3(2.0, 0.0, 0.0), Data.Lineage.CRAG_BORN, Data.Gender.FEMALE, Data.Role.FORAGER)
	leader.global_position = _state.ground_for_overhaul(forest_pos + Vector3(3.0, 0.0, 0.0))
	_state.spatial_index.update_unit(leader)
	_tap(KEY_E)
	await process_frame
	var colony_drawer: Control = hud._drawer_views["COLONY"]
	_check(hud._active_tab == "COLONY" and colony_drawer._section == "Outposts",
		"[E] near constructed player Outpost opens Colony -> Outposts tab")
	var assign_btn: Button = _find_tagged_button(colony_drawer, "outpost-assign:forest_outpost")
	if _check(assign_btn != null and not assign_btn.disabled, "Outposts tab offers Assign Worker"):
		assign_btn.pressed.emit()
		await process_frame
	_check(worker.assigned_outpost_id == "forest_outpost", "Assign Worker stations colonist at forest_outpost")
	_tap(KEY_ESCAPE)
	await process_frame

	# Simulate extraction ticks -> store into outpost -> reach porter batch -> carry home -> deliver once
	_state.current_phase = Data.SchedulePhase.DAY_WORK
	var dep := OutpostRules.find_outpost_deposit(_state, "heartwood")
	var work_pt: Vector3 = dep.global_position if (dep != null and dep.global_position.distance_to(outpost.global_position) <= 45.0) else _state.ground_for_overhaul(forest_pos + Vector3(2.4, 0.0, 0.0))
	for _cycle in range(3):
		worker.global_position = work_pt
		worker._outpost_work_timer = Data.OUTPOST_EXTRACT_INTERVAL
		worker._day_work_routine(0.1)
		worker.global_position = outpost.global_position + Vector3(1.0, 0.0, 0.0)
		worker._day_work_routine(0.1)
	_check(is_equal_approx(float(outpost.outpost_storage.get("heartwood", 0.0)), Data.OUTPOST_PORTER_BATCH),
		"Stationed worker harvests regional Heartwood into Outpost storage")

	outpost._outpost_porter_cd = 0.0
	outpost._physics_process(0.1)
	_check(worker.travel_group_id >= 0 and OutpostRules.total_stored(outpost.outpost_storage) <= 0.01,
		"Outpost dispatches porter TravellingGroup and clears taken storage")

	_state.travelling_groups.resolve_pending_routes(_state)
	var hw_before := float(_state.factions[0]["resources"].get("heartwood", 0.0))
	worker.global_position = _state.factions[0]["camp_position"]
	_state.travelling_groups.step(_state, 0.25)
	_check(is_equal_approx(float(_state.factions[0]["resources"].get("heartwood", 0.0)), hw_before + Data.OUTPOST_PORTER_BATCH),
		"Porter TravellingGroup delivers batch home once along route")
	worker.global_position = outpost.global_position
	_state.travelling_groups.step(_state, 0.25)
	_check(worker.travel_group_id < 0 and worker.assigned_outpost_id == "forest_outpost",
		"Porter returns to Outpost and resumes stationed assignment")

	# 5. Warm save/load & schema checks
	OutpostRules.add_to_storage(outpost, "heartwood", 4.0)
	_check(_state.save_game(OUTPOST_SAVE_PATH) and _state.load_game(OUTPOST_SAVE_PATH),
		"Warm save/load round-trips Outpost state")
	var reloaded_outpost: Node = OutpostRules.get_site_outpost(_state, "forest_outpost")
	_check(reloaded_outpost != null and is_equal_approx(float(reloaded_outpost.outpost_storage.get("heartwood", 0.0)), 4.0)
		and OutpostRules.get_outpost_workers(_state, 0, "forest_outpost").size() == 1,
		"Warm load preserves Outpost storage and stationed worker")

	var raw_out: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OUTPOST_SAVE_PATH))
	var bad_site := raw_out.duplicate(true)
	for b in bad_site["buildings"]:
		if b["building_type"] == "OUTPOST":
			b["outpost_site_id"] = "nonexistent_site"
	_check(CampaignSave.unpack(bad_site).is_empty(), "Unknown outpost_site_id is rejected")
	var bad_store := raw_out.duplicate(true)
	for b in bad_store["buildings"]:
		if b["building_type"] == "OUTPOST":
			b["outpost_storage"] = {"heartwood": -1.0}
	_check(CampaignSave.unpack(bad_store).is_empty(), "Negative outpost_storage is rejected")
	var dup_site := raw_out.duplicate(true)
	for b in dup_site["buildings"]:
		if b["building_type"] == "OUTPOST":
			dup_site["buildings"].append(b.duplicate(true))
			break
	_check(CampaignSave.unpack(dup_site).is_empty(), "Duplicate active outpost_site_id is rejected")
	var legacy_out := raw_out.duplicate(true)
	for b in legacy_out["buildings"]:
		b.erase("outpost_site_id")
		b.erase("outpost_storage")
	for u in legacy_out["units"]:
		u.erase("assigned_outpost_id")
		u.erase("porter_cargo")
		u.erase("porter_returning")
	_check(not CampaignSave.unpack(legacy_out).is_empty(), "Earlier v5 saves load cleanly without outpost fields")

	# 6. Raider destroying stocked outpost wipes goods and recalls workers
	var stationed: Array = OutpostRules.get_outpost_workers(_state, 0, "forest_outpost")
	reloaded_outpost.take_damage(reloaded_outpost.hp + 50.0, 1)
	_check(reloaded_outpost.is_destroyed and OutpostRules.total_stored(reloaded_outpost.outpost_storage) == 0.0
		and (stationed.is_empty() or str(stationed[0].assigned_outpost_id).is_empty()),
		"Raider destroying Outpost wipes stored goods and recalls stationed workers")

	# 7. Level 5 rival builds an outpost and dispatches a porter under the same rules
	var fc2: Node = _state.faction_controllers[2]
	var f2: Dictionary = _state.factions[2]
	for lv2 in range(1, 5):
		_state.award_xp(2, PerkSystem.xp_for_next_level(lv2), "Rival Lv5")
	f2["resources"]["wood"] = 200.0
	f2["resources"]["stone"] = 200.0
	fc2._run_rival_leader_ai()
	var rival_outposts: Array = _state.get_faction_buildings(2, "OUTPOST", false)
	_check(rival_outposts.size() == 1 and not str(rival_outposts[0].outpost_site_id).is_empty(),
		"Level 5 rival places an Outpost on an unclaimed authored site")
	if rival_outposts.size() == 1:
		var rout: Node = rival_outposts[0]
		rout.advance_construction(rout.build_time + 0.1)
		fc2._run_rival_leader_ai()
		var rworkers := OutpostRules.get_outpost_workers(_state, 2, rout.outpost_site_id)
		_check(rworkers.size() >= 1, "Rival stations civilian workers at its Outpost")
		if not rworkers.is_empty():
			var rw: Node = rworkers[0]
			var rw_id: int = int(rw.unit_id)
			rw.global_position = rout.global_position + Vector3(1.5, 0.0, 0.0)
			OutpostRules.add_to_storage(rout, "heartwood", Data.OUTPOST_PORTER_BATCH)
			rout._outpost_porter_cd = 0.0
			rout._physics_process(0.1)
			var rival_porter_ok := OutpostRules.total_stored(rout.outpost_storage) <= 0.01
			var found_porter := false
			for gid: int in _state.travelling_groups.groups:
				var grp: Dictionary = _state.travelling_groups.groups[gid]
				if int(grp["home_fid"]) == 2 and grp["kind"] == "porter" and is_equal_approx(float(grp["cargo"].get("heartwood", 0.0)), Data.OUTPOST_PORTER_BATCH):
					found_porter = true
					break
			_check(rival_porter_ok and found_porter and (_state.travelling_groups.build_ledger(_state)["dupes"] as Array).is_empty(),
				"Rival Outpost dispatches TravellingGroup porter with stored regional goods (rw #%d)" % rw_id)


func _find_tagged_button(scope: Node, key: String) -> Button:
	for node in scope.find_children("*", "Button", true, false):
		var btn := node as Button
		if btn != null and btn.get_meta("drawer_focus", "") == key and btn.is_visible_in_tree():
			return btn
	return null


func _tap(code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	root.push_input(key, true)
	key.pressed = false
	root.push_input(key, true)
