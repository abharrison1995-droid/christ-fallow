extends SceneTree
## Verifies Distant Colony Simulation (O4b Step 5):
## 400m/460m hysteresis, player & player-Outpost immunity, capture/advance/release round-trip,
## full vs simplified parity (+/-15% resources/power, +/-2 pop, matching raid decision),
## off-camera abstract battle resolver, warm/cold v5 save/load, and strict ID conservation.

const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const ColonySimulation = preload("res://scripts/core/colony_simulation.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const Data = preload("res://scripts/core/game_data.gd")
const OutpostRules = preload("res://scripts/core/outpost_rules.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const RivalRules = preload("res://scripts/core/rival_colony_rules.gd")
const TravellingGroups = preload("res://scripts/core/travelling_groups.gd")
const OverhaulNavigation = preload("res://scripts/core/overhaul_navigation.gd")
const TimeHarness = preload("res://scripts/tools/time_harness.gd")

const SAVE_PATH := "user://distant-colonies-probe.json"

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

	await _verify_parity(scene, main)
	await _clear_scene()
	main = scene.instantiate()
	root.add_child(main)
	await process_frame
	await _verify_parity(scene, main, true)

	# Fresh campaign for lifecycle, immunity, battle, and persistence tests
	_state.end_campaign()
	for c in root.get_children():
		if c != _state and not (c is Node and (c.name in ["GameData", "GameState", "MeshFactory", "SoundManager", "Preferences"])):
			root.remove_child(c)
			c.queue_free()
	await process_frame

	main = scene.instantiate()
	root.add_child(main)
	await process_frame
	seed(7005)
	if not _check(_state.start_new_campaign("Ena", "Distant Colony Probe", Data.Lineage.CRAG_BORN), "Start Crown Ridges"):
		quit(1)
		return
	_state.skip_awakening_guide()

	var sim: ColonySimulation = _state.colony_simulation
	var tg: TravellingGroups = _state.travelling_groups

	# 1. Player & distant player Outpost remain 100% live while > 460m rivals simplify
	for lv in range(1, 5):
		_state.award_xp(0, PerkSystem.xp_for_next_level(lv), "Lv5 Test")
	var far_site: Dictionary = _state.valley_layout.source.outposts[-1]
	var far_pos: Vector3 = OutpostRules.site_world_pos(_state, far_site)
	var player_outpost: Node = _state.faction_controllers[0].spawn_building("OUTPOST", far_pos, 0.0, true)
	player_outpost.outpost_site_id = str(far_site["id"])
	player_outpost.sync_visual_from_state()
	var outpost_worker: Node = null
	for u in _state.get_faction_units(0, true):
		if not u.is_leader and not u.is_child and int(u.role) != Data.Role.WARRIOR:
			outpost_worker = u
			break
	if outpost_worker == null:
		outpost_worker = _state.faction_controllers[0].spawn_colonist(far_pos + Vector3(2.0, 0.0, 0.0), Data.Lineage.CRAG_BORN, Data.Gender.FEMALE, Data.Role.FORAGER)
	OutpostRules.assign_worker_to_outpost(_state, outpost_worker, player_outpost)

	sim.step_hysteresis(_state)
	var all_rivals_sim := true
	for rfid in [1, 2, 3, 4]:
		if not sim.is_simplified(rfid):
			all_rivals_sim = false
	_check(not sim.is_simplified(0) and all_rivals_sim
		and OutpostRules.get_site_outpost(_state, str(far_site["id"])) != null
		and OutpostRules.placement_error(_state, far_pos) != "",
		"Player faction & >1km player Outpost remain live while distant rivals simplify")
	_check((tg.build_ledger(_state)["dupes"] as Array).is_empty(),
		"Initial colony capture preserves strict conservation ledger")
	_check_distant_victory(sim, tg)

	# 2. 400m enter / 460m exit hysteresis (chieftain & Watchtower)
	var leader: Node3D = _state.get_faction_leader(0) as Node3D
	var f2_camp: Vector3 = _state.factions[2]["camp_position"]
	var home_pos: Vector3 = leader.global_position
	leader.global_position = f2_camp + Vector3(380.0, 0.0, 0.0)
	_state.spatial_index.update_unit(leader)
	sim.step_hysteresis(_state)
	_check(not sim.is_simplified(2), "Approaching Faction 2 within 400m releases live units & buildings")

	leader.global_position = f2_camp + Vector3(430.0, 0.0, 0.0)
	_state.spatial_index.update_unit(leader)
	sim.step_hysteresis(_state)
	_check(not sim.is_simplified(2), "Colony stays live inside 400m-460m hysteresis band")

	leader.global_position = home_pos
	_state.spatial_index.update_unit(leader)
	var tower_pos: Vector3 = _state.ground_for_overhaul(f2_camp + Vector3(120.0, 0.0, 0.0))
	var tower: Node = _state.faction_controllers[0].spawn_building("WATCHTOWER", tower_pos, 0.0, true)
	sim.step_hysteresis(_state)
	_check(not sim.is_simplified(2), "Constructed player Watchtower within 460m keeps Faction 2 live")
	_state.buildings_container.remove_child(tower)
	tower.queue_free()
	await process_frame
	_state.rebuild_spatial_systems()
	sim.step_hysteresis(_state)
	_check(sim.is_simplified(2), "Removing Watchtower beyond 460m re-captures Faction 2 cleanly")

	# 3. Capture -> Advance -> Release round-trip preserves IDs & progression
	var f3_ids_before: Array = []
	for m in sim.get_members(3):
		f3_ids_before.append(int(m.unit_id))
	var f3_food_before := float(_state.factions[3]["resources"]["food"])
	for _step in range(160):
		sim.advance(_state, 0.25)
	_check(float(_state.factions[3]["resources"]["food"]) > f3_food_before,
		"Simplified Faction 3 generates food resources over daylight work ticks")
	sim.release(_state, 3)
	var f3_ids_after: Array = []
	for u in _state.get_faction_units(3, true):
		f3_ids_after.append(int(u.unit_id))
	f3_ids_before.sort()
	f3_ids_after.sort()
	_check(not sim.is_simplified(3) and f3_ids_before == f3_ids_after
		and _state.get_faction_leader(3) != null and (tg.build_ledger(_state)["dupes"] as Array).is_empty(),
		"Release restores exact unit IDs and leader after simplified advancement")
	sim.step_hysteresis(_state)
	await _check_staged_release(sim, tg, leader, home_pos)
	await _check_staged_capture(sim, tg, leader, home_pos)

	# 4. Off-camera abstract battle between simplified F1 and simplified F4
	_state.bandit_grace_remaining = 0.0
	for fid in [1, 4]:
		_state.factions[fid]["level"] = 7
		for m in sim.get_members(fid):
			if int(m.role) == Data.Role.WARRIOR and m.is_leader != true:
				m.warrior_class = Data.WarriorClass.SPEARMAN
				m.melee_rank = 3
				m.recalculate_stats(_state, true)
				m.snapshot["riding_drill"] = 600.0
				m.snapshot["mount"] = _deer(fid, int(m.unit_id), _state.factions[fid]["camp_position"])
				m.snapshot["bonded_mount_id"] = m.snapshot["mount"]["livestock_id"]
	var ledger_pre_battle: Dictionary = tg.build_ledger(_state)
	var f1_before := sim.get_members(1).size()
	var f4_before := sim.get_members(4).size()
	var f1_xp_before := float(_state.factions[1]["xp_by_source"].get("Combat victory", 0.0))
	_state.set_diplomatic_state(1, 4, Data.DiplomaticState.AT_WAR)
	var raid_gid: int = sim.launch_raid(_state, 1, 4)
	tg.resolve_pending_routes(_state)
	var rg: Dictionary = tg.groups.get(raid_gid, {})
	_check(raid_gid >= 0 and rg.get("state") == "abstract",
		"Simplified Faction 1 launches abstract raid TravellingGroup")
	if not rg.is_empty():
		rg["progress_m"] = float(rg["route_len"])
		tg.step(_state, 0.25)
	var f1_post_atk := sim.get_members(1).size() + ((rg.get("members", []) as Array).size())
	var f4_post_def := sim.get_members(4).size()
	_check(f4_post_def < f4_before and f1_post_atk <= f1_before
		and float(_state.factions[1]["xp_by_source"].get("Combat victory", 0.0)) >= f1_xp_before,
		"Abstract off-camera battle applies permanent casualties on simplified defender and awards combat XP")
	if not rg.is_empty() and rg.get("finished") != true:
		rg["progress_m"] = float(rg["route_len"])
		tg.step(_state, 0.25)
	var ledger_post_battle: Dictionary = tg.build_ledger(_state)
	_check((ledger_post_battle["dupes"] as Array).is_empty()
		and ledger_post_battle["where"].size() < ledger_pre_battle["where"].size(),
		"Off-camera battle casualties never resurrect and ledger stays duplicate-free")
	var mounts_before: Array = ledger_pre_battle["mounts"].keys()
	var mounts_after: Array = ledger_post_battle["mounts"].keys()
	mounts_before.sort()
	mounts_after.sort()
	_check(not mounts_before.is_empty() and mounts_after == mounts_before, "An off-camera battle keeps every livestock ID once")

	# 5. Simplified tribute launch + warm & cold v5 save/load validation
	_state.factions[4]["resources"]["food"] = 20.0 + _state.get_daily_food_cost(4)
	_state.factions[4]["resources"]["flint"] = 10.0
	_state.diplomacy[_state.get_diplomatic_key(0, 4)]["state"] = Data.DiplomaticState.TRIBUTARY
	_state.time_of_day = 23.98
	_state._process(Data.DAY_LENGTH_SECONDS / 24.0 * 0.04)
	tg.resolve_pending_routes(_state)
	var has_sim_trib := false
	for gid: int in tg.groups:
		var gg: Dictionary = tg.groups[gid]
		if gg.get("finished") != true and gg["kind"] == "tribute" and int(gg["home_fid"]) == 4:
			has_sim_trib = true
			break
	_check(has_sim_trib, "Midnight on simplified tributary launches abstract TravellingGroup porter")

	_check(_state.save_game(SAVE_PATH), "Save campaign with simplified colonies and travelling tribute")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	_check(not CampaignSave.unpack(raw).is_empty(), "CampaignSave accepts valid colony_simulation snapshot")
	var dup_id := raw.duplicate(true)
	var first_key: String = str(dup_id["colony_simulation"].keys()[0])
	var cloned_u: Dictionary = (dup_id["colony_simulation"][first_key]["members"][0] as Dictionary).duplicate(true)
	dup_id["units"].append(cloned_u)
	_check(CampaignSave.unpack(dup_id).is_empty(), "CampaignSave rejects unit ID duplicated between units and colony_simulation")

	var f3_saved_count := sim.get_members(3).size()
	_check(_state.load_game(SAVE_PATH) and sim.is_simplified(3) and sim.get_members(3).size() == f3_saved_count
		and (tg.build_ledger(_state)["dupes"] as Array).is_empty(),
		"Warm reload preserves simplified colonies and strict ID ledger")

	_state.end_campaign()
	for c in root.get_children():
		if c != _state and not (c is Node and (c.name in ["GameData", "GameState", "MeshFactory", "SoundManager", "Preferences"])):
			root.remove_child(c)
			c.queue_free()
	await process_frame
	main = scene.instantiate()
	root.add_child(main)
	await process_frame
	_check(_state.load_game(SAVE_PATH) and _state.colony_simulation.is_simplified(3)
		and _state.colony_simulation.get_members(3).size() == f3_saved_count
		and (_state.travelling_groups.build_ledger(_state)["dupes"] as Array).is_empty(),
		"Cold reload restores simplified colonies cleanly with zero ID duplicates")
	_check(_state.save_game(SAVE_PATH) and _state.load_game(SAVE_PATH),
		"Re-saving after simplified-colony cold restore stays schema-valid")

	DirAccess.remove_absolute(SAVE_PATH)
	_state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await process_frame
	if _failures == 0:
		print("DISTANT COLONIES VERIFICATION PASSED")
	quit(0 if _failures == 0 else 1)


## The campaign tick spreads a release across frames. Every intermediate frame keeps
## each member in exactly one place, and the colony stays simplified until it is whole.
func _check_staged_release(sim: ColonySimulation, tg: TravellingGroups, leader: Node3D, home_pos: Vector3) -> void:
	var f3_camp: Vector3 = _state.factions[3]["camp_position"]
	var ids: Array = []
	for m in sim.get_members(3):
		ids.append(int(m.unit_id))
	ids.sort()
	var records := sim.get_buildings(3).size()
	var housing: int = int(_state.get_housing_capacity(3))
	leader.global_position = f3_camp + Vector3(380.0, 0.0, 0.0)
	_state.spatial_index.update_unit(leader)
	sim.step_hysteresis(_state, true)
	_check(sim.is_releasing(3) and sim.is_simplified(3) and _state.get_faction_units(3, true).is_empty(),
		"Staged hysteresis release defers Faction 3 spawns to later frames")
	var steps := 0
	var consistent := true
	while sim.is_releasing(3) and steps < 600:
		sim.tick(_state, 0.0)
		steps += 1
		var ledger: Dictionary = tg.build_ledger(_state)
		var where: Dictionary = ledger["where"]
		for uid in ids:
			if not where.has(uid):
				consistent = false
		if not (ledger["dupes"] as Array).is_empty():
			consistent = false
		if sim.is_releasing(3) and (not sim.is_simplified(3) or _state.get_housing_capacity(3) != housing):
			consistent = false
		await process_frame
	var live_ids: Array = []
	for u in _state.get_faction_units(3, true):
		live_ids.append(int(u.unit_id))
	live_ids.sort()
	var live_count := 0
	for u in _state.units_container.get_children():
		if int(u.get("faction_id")) == 3 and not u.is_queued_for_deletion():
			live_count += 1
	print("STAGED RELEASE members=%d buildings=%d steps=%d" % [ids.size(), records, steps])
	_check(consistent and steps >= 2, "Every staged release frame keeps each Faction 3 member in one place and housing stable")
	_check(not sim.is_simplified(3) and live_ids == ids and live_count == ids.size()
		and _state.get_faction_buildings(3, "", false).size() == records and _state.get_faction_leader(3) != null,
		"Staged release registers every unit, building and the leader without a full spatial rebuild")

	leader.global_position = home_pos
	_state.spatial_index.update_unit(leader)
	sim.step_hysteresis(_state)
	await process_frame
	leader.global_position = f3_camp + Vector3(380.0, 0.0, 0.0)
	_state.spatial_index.update_unit(leader)
	sim.step_hysteresis(_state, true)
	sim.tick(_state, 0.0)
	var path := "user://distant-colonies-staged.json"
	var saved: bool = _state.save_game(path)
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path)) if saved else {}
	var saved_ids: Array = []
	for u in raw.get("units", []):
		if int((u as Dictionary).get("faction_id", -9)) == 3:
			saved_ids.append(int((u as Dictionary)["unit_id"]))
	saved_ids.sort()
	_check(saved and not sim.is_releasing(3) and not (raw.get("colony_simulation", {}) as Dictionary).has("3"),
		"Saving mid-release finishes the release before live entities are written")
	_check(saved_ids == ids and not CampaignSave.unpack(raw).is_empty(),
		"Mid-release save holds every Faction 3 member once and stays schema-valid")
	DirAccess.remove_absolute(path)
	leader.global_position = home_pos
	_state.spatial_index.update_unit(leader)
	sim.step_hysteresis(_state)
	await process_frame


func _faction_3_ids(sim: ColonySimulation) -> Array:
	var ids: Array = []
	for m in sim.get_members(3):
		ids.append(int(m.unit_id))
	for u in _state.get_faction_units(3, true):
		ids.append(int(u.unit_id))
	ids.sort()
	return ids


func _release_faction_3(sim: ColonySimulation, leader: Node3D) -> void:
	var f3_camp: Vector3 = _state.factions[3]["camp_position"]
	leader.global_position = f3_camp + Vector3(380.0, 0.0, 0.0)
	_state.spatial_index.update_unit(leader)
	sim.step_hysteresis(_state)
	await process_frame


func _begin_staged_capture(sim: ColonySimulation, leader: Node3D, home_pos: Vector3) -> void:
	leader.global_position = home_pos
	_state.spatial_index.update_unit(leader)
	sim.step_hysteresis(_state, true)


## The campaign tick spreads a capture across frames as well. The colony is simplified with
## every building record from the first frame, and each member is live or recorded, never both.
func _check_staged_capture(sim: ColonySimulation, tg: TravellingGroups, leader: Node3D, home_pos: Vector3) -> void:
	await _release_faction_3(sim, leader)
	var ids := _faction_3_ids(sim)
	var buildings: int = _state.get_faction_buildings(3, "", false).size()
	var housing: int = int(_state.get_housing_capacity(3))
	var f3_leader: Node = _state.get_faction_leader(3)
	var f3_leader_id: int = int(f3_leader.unit_id) if f3_leader != null else -1
	_begin_staged_capture(sim, leader, home_pos)
	_check(sim.is_capturing(3) and sim.is_simplified(3) and sim.get_buildings(3).size() == buildings
		and int(_state.get_housing_capacity(3)) == housing,
		"Staged hysteresis capture simplifies Faction 3 with every building record at once")
	var steps := 0
	var consistent := true
	var promoted := false
	while sim.is_capturing(3) and steps < 200:
		# A deadline already passed removes exactly one live entity per step. No frame passes
		# between steps, so the campaign tick cannot finish the capture first.
		sim._step_capture(_state, 3, Time.get_ticks_usec())
		steps += 1
		# Another colony finishing its release restores rival leadership while this capture is in progress.
		_state.restore_rival_leadership()
		for u in _state.get_faction_units(3, true):
			if u.get("is_leader") == true and int(u.unit_id) != f3_leader_id:
				promoted = true
		var ledger: Dictionary = tg.build_ledger(_state)
		var where: Dictionary = ledger["where"]
		for uid in ids:
			if not where.has(uid):
				consistent = false
		if not (ledger["dupes"] as Array).is_empty() or _faction_3_ids(sim) != ids:
			consistent = false
		if not sim.is_simplified(3) or int(_state.get_housing_capacity(3)) != housing:
			consistent = false
	var live_units := 0
	for u in _state.units_container.get_children():
		if int(u.get("faction_id")) == 3 and not u.is_queued_for_deletion():
			live_units += 1
	print("STAGED CAPTURE members=%d buildings=%d steps=%d" % [ids.size(), buildings, steps])
	_check(consistent and steps >= ids.size() + buildings - 1,
		"Every staged capture step keeps each Faction 3 member in one place and housing stable")
	_check(not sim.is_capturing(3) and live_units == 0 and _state.get_faction_buildings(3, "", false).is_empty()
		and sim.get_buildings(3).size() == buildings and _faction_3_ids(sim) == ids and not sim.leader_info(3).is_empty(),
		"Staged capture records every unit, building and the leader")
	_check(f3_leader_id >= 0 and not promoted,
		"Restoring rival leadership mid-capture promotes no second Faction 3 leader")

	await _release_faction_3(sim, leader)
	var leaders: Array = []
	for u in _state.get_faction_units(3, true):
		if u.get("is_leader") == true:
			leaders.append(int(u.unit_id))
	_check(leaders == [f3_leader_id], "Faction 3 returns with its original leader and no other")
	_begin_staged_capture(sim, leader, home_pos)
	sim._step_capture(_state, 3, Time.get_ticks_usec())
	var path := "user://distant-colonies-capture.json"
	var saved: bool = _state.save_game(path)
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path)) if saved else {}
	var saved_ids: Array = []
	for u in raw.get("units", []):
		if int((u as Dictionary).get("faction_id", -9)) == 3:
			saved_ids.append(int((u as Dictionary)["unit_id"]))
	var colony: Dictionary = (raw.get("colony_simulation", {}) as Dictionary).get("3", {})
	for m in colony.get("members", []):
		saved_ids.append(int((m as Dictionary)["unit_id"]))
	saved_ids.sort()
	_check(saved and not sim.is_capturing(3) and saved_ids == ids
		and (colony.get("buildings", []) as Array).size() == buildings and not CampaignSave.unpack(raw).is_empty(),
		"Saving mid-capture finishes the capture and holds every Faction 3 member once")
	DirAccess.remove_absolute(path)

	await _release_faction_3(sim, leader)
	_begin_staged_capture(sim, leader, home_pos)
	sim._step_capture(_state, 3, Time.get_ticks_usec())
	var f3_camp: Vector3 = _state.factions[3]["camp_position"]
	leader.global_position = f3_camp + Vector3(380.0, 0.0, 0.0)
	_state.spatial_index.update_unit(leader)
	sim.step_hysteresis(_state)
	await process_frame
	var live_ids: Array = []
	for u in _state.get_faction_units(3, true):
		live_ids.append(int(u.unit_id))
	live_ids.sort()
	_check(not sim.is_capturing(3) and not sim.is_simplified(3) and live_ids == ids
		and _state.get_faction_buildings(3, "", false).size() == buildings
		and (tg.build_ledger(_state)["dupes"] as Array).is_empty(),
		"Returning mid-capture finishes the capture and releases every member and building")
	leader.global_position = home_pos
	_state.spatial_index.update_unit(leader)
	sim.step_hysteresis(_state)
	await process_frame


func _check_distant_victory(sim: ColonySimulation, tg: TravellingGroups) -> void:
	_state.check_victory_conditions()
	_check(not _state.campaign_finished and [1, 2, 3, 4].all(func(fid: int): return not _state.factions[fid]["is_defeated"]),
		"Victory evaluation preserves active distant rivals without live units or buildings")

	var colony: Dictionary = sim.colonies[2]
	var travellers := sim.take_members(2, 1, func(member: RefCounted) -> bool: return not member.is_leader and not member.is_child)
	var home: Vector3 = _state.factions[2]["camp_position"]
	var target: Vector3 = _state.factions[1]["camp_position"]
	var gid := tg.launch_abstract_group(_state, "scout", 2, travellers, home, target, 1)
	if not _check(gid > 0, "Launch a distant survivor for the elimination check"):
		return
	var members: Array = colony["members"]
	var buildings: Array = colony["buildings"]
	colony["members"] = []
	colony["buildings"] = []
	_state.check_victory_conditions()
	_check(not _state.factions[2]["is_defeated"], "A rival with only an abstract traveller remains in the campaign")
	tg.groups[gid]["members"] = []
	tg.groups[gid]["finished"] = true
	_state.check_victory_conditions()
	_check(_state.factions[2]["is_defeated"] and not _state.campaign_finished, "Victory evaluation recognizes a genuinely empty rival colony")
	_state.factions[2]["is_defeated"] = false
	colony["members"] = members
	colony["buildings"] = buildings
	sim.add_members(2, travellers)


func _clear_scene() -> void:
	_state.end_campaign()
	for c in root.get_children():
		if c != _state and not (c is Node and (c.name in ["GameData", "GameState", "MeshFactory", "SoundManager", "Preferences"])):
			root.remove_child(c)
			c.queue_free()
	await process_frame


## A Level 12 colony with a pen, a Barracks and four seasoned warriors: two drilled Deer riders, one
## Deer rider still drilling, and one warrior whose mount is due within the hour.
func _raise_cavalry() -> void:
	_state.factions[2]["level"] = 12
	_state.factions[2]["resources"]["food"] = 900.0
	var camp: Vector3 = _state.factions[2]["camp_position"]
	var fc: Node = _state.faction_controllers[2]
	var pen: Node = fc.spawn_building("ANIMAL_PEN", _state.ground_for_overhaul(camp + Vector3(26.0, 0.0, 10.0)), 0.0, true)
	fc.spawn_building("BARRACKS", _state.ground_for_overhaul(camp + Vector3(-26.0, 0.0, 8.0)), 0.0, true)
	fc._mount_acquire_timer = 40.0
	for i in range(4):
		var u: Node = fc.spawn_colonist(_state.ground_for_overhaul(camp + Vector3(6.0 + i * 2.0, 0.0, 6.0)), Data.Lineage.CRAG_BORN, Data.Gender.MALE, Data.Role.WARRIOR)
		u.set_role_and_class(Data.Role.WARRIOR, Data.WarriorClass.SPEARMAN)
		u.melee_rank = 3
		u.recalculate_stats(true)
		if i < 3:
			u.riding_drill = 600.0 if i < 2 else 520.0
			load("res://scripts/core/mounted_records.gd").unstow(_state, u, _deer(2, u.unit_id, pen.global_position), true)


func _deer(fid: int, rider_id: int, home: Vector3) -> Dictionary:
	return {"animal_type": "DEER", "hp": 70.0, "owner_faction": fid, "maturity_remaining": 0.0, "training_feeds": 2,
		"rider_unit_id": 0, "livestock_id": _state.allocate_livestock_id(), "bonded_rider_id": rider_id,
		"missed_rations": 0, "mount_stamina": 1.0, "pen_position": CampaignSave.pack_position(home)}


## The colony's riders as species and drilled flags, live or recorded.
func _cavalry(simplified: bool) -> Array:
	var out := []
	if simplified:
		for m in _state.colony_simulation.get_members(2):
			if m.snapshot.has("mount"):
				out.append("%s %s" % [m.snapshot["mount"]["animal_type"], float(m.snapshot["riding_drill"]) >= 600.0])
	else:
		for u in _state.get_faction_units(2, true):
			if is_instance_valid(u._bonded_mount):
				out.append("%s %s" % [u._bonded_mount.animal_type, u.riding_drill >= 600.0])
	out.sort()
	return out


func _verify_parity(scene: PackedScene, main: Node, mounted: bool = false) -> void:
	# Run A: Faction 2 fully live for 300s simulated daylight; Run B: Faction 2 simplified over identical window
	var live_res: Dictionary = {}
	var sim_res: Dictionary = {}
	for pass_idx in range(2):
		if pass_idx == 1:
			await _clear_scene()
			main = scene.instantiate()
			root.add_child(main)
			await process_frame
		seed(4202)
		_state.start_new_campaign("Ena", "Parity Probe %d" % pass_idx, Data.Lineage.CRAG_BORN, Layout.DEFAULT_ID, true, 4202)
		_state.skip_awakening_guide()
		_state.bandit_grace_remaining = 1200.0
		_state.colony_simulation.auto_hysteresis = false
		if mounted:
			_raise_cavalry()
		if pass_idx == 1:
			_state.colony_simulation.capture(_state, 2)
		var f2: Dictionary = _state.factions[2]
		var res_start: float = _held_res(f2["resources"])
		var start_day := int(_state.day_count)
		var start_hour := float(_state.time_of_day)
		# At 16x a frame spans 16 physics steps, so route replies must not depend on how fast the
		# worker thread runs. Both passes answer every queued route within the frame.
		_finish_routes_in_poll(true)
		var _scale := TimeHarness.apply_time_scale(16.0)
		var guard := 0
		while TimeHarness.hours_since(_state, start_day, start_hour) < 3.0 and guard < 1200:
			await process_frame
			guard += 1
		TimeHarness.restore_time_scale()
		_finish_routes_in_poll(false)
		print("PARITY PASS %d frames=%d hours=%.2f res=%s" % [pass_idx, guard, TimeHarness.hours_since(_state, start_day, start_hour), f2["resources"]])
		var pop: int = _state.colony_simulation.get_members(2).size() if pass_idx == 1 else (_state.get_faction_units(2, true) as Array).size()
		var entry := {
			"gain": _held_res(f2["resources"]) - res_start,
			"power": _state.get_faction_military_power(2),
			"pop": pop,
			"target": RivalRules.pick_ai_target(_state, 2, int(f2["ai_personality"])),
			"cavalry": _cavalry(pass_idx == 1),
		}
		if pass_idx == 0:
			live_res = entry
		else:
			sim_res = entry

	var gain_diff: float = absf(float(sim_res["gain"]) - float(live_res["gain"])) / maxf(25.0, float(live_res["gain"]))
	var power_diff: float = absf(float(sim_res["power"]) - float(live_res["power"])) / maxf(1.0, float(live_res["power"]))
	var pop_diff: int = absi(int(sim_res["pop"]) - int(live_res["pop"]))
	print("PARITY LIVE=%s SIM=%s gain_diff=%.3f power_diff=%.3f pop_diff=%d" % [live_res, sim_res, gain_diff, power_diff, pop_diff])
	_check(gain_diff <= 0.15 and power_diff <= 0.15 and pop_diff <= 2 and int(sim_res["target"]) == int(live_res["target"]),
		"Full vs Simplified Faction 2 parity holds within +/-15%% resources & power, +/-2 pop, and matching raid target")
	if mounted:
		_check(sim_res["cavalry"] == live_res["cavalry"] and (sim_res["cavalry"] as Array).size() == 4,
			"The mounted colony acquires and drills the same riders live and simplified: %s" % [sim_res["cavalry"]])


func _finish_routes_in_poll(enabled: bool) -> void:
	for nav in [_state.valley_nav, _state.get("_campaign_nav")]:
		if nav is OverhaulNavigation:
			nav.finish_routes_in_poll = enabled


## Faction 2's stock, with what its buildings cost, its Outposts hold and its porters carry. A colony that
## spends most of its income on buildings would otherwise be compared on a small remainder.
func _held_res(stock: Dictionary) -> float:
	var total := _total_basic_res(stock)
	for b in _state.get_faction_buildings(2, "", false):
		total += _total_basic_res(b.outpost_storage) + _total_basic_res(Data.BUILDINGS[b.building_type]["costs"])
	for b: Dictionary in _state.colony_simulation.get_buildings(2):
		total += _total_basic_res(b.get("outpost_storage", {})) + _total_basic_res(Data.BUILDINGS[b["building_type"]]["costs"])
	for g: Dictionary in _state.travelling_groups.groups.values():
		if g.get("finished") != true and int(g["home_fid"]) == 2 and g["kind"] == "porter":
			total += _total_basic_res(g["cargo"])
	return total


func _total_basic_res(r: Dictionary) -> float:
	return float(r.get("food", 0.0)) + float(r.get("wood", 0.0)) + float(r.get("stone", 0.0)) + float(r.get("flint", 0.0))
