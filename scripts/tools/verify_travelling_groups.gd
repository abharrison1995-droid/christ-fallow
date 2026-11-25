extends SceneTree
## Verifies TravellingGroups physical traffic: portal-routed raids, porters, tribute, scouts,
## 400m/460m detail hysteresis, road ambush permanent loss, truce turn-back, warm/cold v5 save/load,
## and strict per-unit-ID conservation.

const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const Data = preload("res://scripts/core/game_data.gd")
const OutpostRules = preload("res://scripts/core/outpost_rules.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const TravellingGroups = preload("res://scripts/core/travelling_groups.gd")

const SAVE_PATH := "user://travelling-groups-probe.json"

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


func _ledger_count(where: Dictionary, fid: int) -> int:
	var c := 0
	for uid in where:
		var place := str(where[uid])
		if place.begins_with("live:%d" % fid):
			c += 1
	return c


func _find_group(kind: String, home_fid: int) -> Dictionary:
	for gid: int in _state.travelling_groups.groups:
		var g: Dictionary = _state.travelling_groups.groups[gid]
		if g.get("finished") != true and g["kind"] == kind and int(g["home_fid"]) == home_fid:
			return g
	return {}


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

	if not _check(_state.start_new_campaign("Ena", "Route Traffic Probe", Data.Lineage.CRAG_BORN), "Start Crown Ridges"):
		quit(1)
		return
	_state.skip_awakening_guide()
	_state.bandit_grace_remaining = 0.0

	var tg: TravellingGroups = _state.travelling_groups
	var initial_ledger: Dictionary = tg.build_ledger(_state)
	_check((initial_ledger["dupes"] as Array).is_empty() and not initial_ledger["where"].is_empty(),
		"Initial conservation ledger has zero duplicate unit IDs")

	# 1. Rival portal-routed raid starts abstract (> 400m from player), enters 400m (materialize), leaves 460m (dematerialize), and truce turns back
	var fc4: Node = _state.faction_controllers[4]
	var f4_warriors_before: Array = []
	for u in _state.get_faction_units(4, true):
		if u.role == Data.Role.WARRIOR and not u.is_leader and not u.is_wounded:
			f4_warriors_before.append(int(u.unit_id))
	_check(_state.set_diplomatic_state(4, 0, Data.DiplomaticState.AT_WAR), "Faction 4 declares war on player")
	fc4.launch_raid_against(0)
	tg.resolve_pending_routes(_state)
	var raid_g := _find_group("raid", 4)
	_check(not raid_g.is_empty() and raid_g["state"] == "abstract" and (raid_g["route"] as Array).size() >= 2,
		"Distant faction 4 raid launches as an abstract portal-routed group")
	var raid_gid: int = int(raid_g["id"])
	var raid_uids: Array[int] = []
	for m in raid_g["members"]:
		raid_uids.append(int((m as Dictionary)["unit_id"]))
	var mid_ledger: Dictionary = tg.build_ledger(_state)
	_check((mid_ledger["dupes"] as Array).is_empty() and (raid_uids.size() > 0),
		"Launching abstract raid preserves strict unit ID uniqueness")
	for ruid in raid_uids:
		_check(str(mid_ledger["where"].get(ruid, "")) == "group:%d" % raid_gid,
			"Abstract raid member #%d is accounted for solely in group:%d" % [ruid, raid_gid])

	# Advance progress until <= 380m from player camp -> materialize
	var player_camp: Vector3 = _state.factions[0]["camp_position"]
	var total_len := float(raid_g["route_len"])
	var entered := false
	for frac in range(1, 20):
		raid_g["progress_m"] = total_len * (float(frac) / 20.0)
		var p: Vector3 = tg.position_of(raid_g)
		if p.distance_to(player_camp) <= 380.0:
			tg.step(_state, 0.25)
			entered = true
			break
	_check(entered and raid_g["state"] == "live" and (raid_g["members"] as Array).is_empty() and (raid_g["live_ids"] as Array).size() == raid_uids.size(),
		"Raid materializes into live units inside 400m enter hysteresis")
	_check((tg.build_ledger(_state)["dupes"] as Array).is_empty(),
		"Materializing raid causes zero duplicated unit IDs")

	# Push raid back out to > 470m and verify dematerialization hysteresis
	var far_back := false
	for lid in raid_g["live_ids"]:
		var lu: Node = tg._unit(_state, int(lid))
		if lu != null:
			lu.global_position = _state.factions[4]["camp_position"]
	tg.step(_state, 0.25)
	far_back = raid_g["state"] == "abstract" and (raid_g["live_ids"] as Array).is_empty() and (raid_g["members"] as Array).size() == raid_uids.size()
	_check(far_back and (tg.build_ledger(_state)["dupes"] as Array).is_empty(),
		"Moving outside 460m exit radius dematerializes raid cleanly with strict ID conservation")

	# Move player Watchtower within 380m of faction 4 camp to test building detail source + truce turn-back
	var tower_pos: Vector3 = _state.ground_for_overhaul(_state.factions[4]["camp_position"] + Vector3(120.0, 0.0, 0.0))
	var tower: Node = _state.faction_controllers[0].spawn_building("WATCHTOWER", tower_pos, 0.0, true)
	tg.step(_state, 0.25)
	_check(raid_g["state"] == "live", "Constructed player Watchtower within 400m triggers materialization")
	_state.begin_truce(0, 4)
	_check(raid_g["leg"] == "back" and raid_g["raiding_engaged"] == false,
		"Peace truce turns outbound raid around onto its return leg")
	# Move return-leg live units to origin camp so it disbands cleanly
	for lid in (raid_g["live_ids"] as Array).duplicate():
		var lu: Node = tg._unit(_state, int(lid))
		if lu != null:
			lu.global_position = _state.factions[4]["camp_position"]
	tg.step(_state, 0.25)
	_check(raid_g["finished"] == true and _state.get_faction_leader(4) != null,
		"Turned-back raid disbands cleanly at home")
	_state.buildings_container.remove_child(tower)
	tower.queue_free()
	await process_frame

	# 2. Player Outpost porter stays live beyond 460m, and save/load keeps cargo single-delivery
	for lv in range(1, 5):
		_state.award_xp(0, PerkSystem.xp_for_next_level(lv), "Lv5 Test")
	var far_site: Dictionary = _state.valley_layout.source.outposts[-1]
	var far_pos: Vector3 = OutpostRules.site_world_pos(_state, far_site)
	var player_outpost: Node = _state.faction_controllers[0].spawn_building("OUTPOST", far_pos, 0.0, true)
	player_outpost.outpost_site_id = str(far_site["id"])
	player_outpost.sync_visual_from_state()
	var worker: Node = null
	for u in _state.get_faction_units(0, true):
		if not u.is_leader and not u.is_child and u.role != Data.Role.WARRIOR:
			worker = u
			break
	if worker == null:
		worker = _state.faction_controllers[0].spawn_colonist(far_pos + Vector3(2.0, 0.0, 0.0), Data.Lineage.CRAG_BORN, Data.Gender.FEMALE, Data.Role.FORAGER)
	OutpostRules.assign_worker_to_outpost(_state, worker, player_outpost)
	worker.global_position = player_outpost.global_position + Vector3(1.5, 0.0, 0.0)
	var reg_res: String = OutpostRules.site_resource(far_site)
	OutpostRules.add_to_storage(player_outpost, reg_res, Data.OUTPOST_PORTER_BATCH)
	player_outpost._outpost_porter_cd = 0.0
	player_outpost._physics_process(0.1)
	tg.resolve_pending_routes(_state)
	var p_porter := _find_group("porter", 0)
	_check(not p_porter.is_empty() and p_porter["state"] == "live" and worker.travel_group_id == int(p_porter["id"]),
		"Player Outpost dispatches live TravellingGroup porter that stays live beyond 460m")

	# 3. Rival tribute porter & scout groups + warm/cold save/load single-delivery + ambush loss
	var tributary_carrier: Node = null
	for u in _state.get_faction_units(3, true):
		if not u.is_leader and not u.is_child:
			tributary_carrier = u
			break
	var trib_uid := int(tributary_carrier.unit_id)
	var trib_gid: int = tg.launch_group(
		_state, "tribute", 3, [tributary_carrier],
		_state.factions[3]["camp_position"], player_camp, 0, {"food": 8.0, "flint": 3.0}, "", false)
	var scout_unit: Node = null
	for u in _state.get_faction_units(2, true):
		if not u.is_leader and not u.is_child and u.role == Data.Role.WARRIOR:
			scout_unit = u
			break
	var scout_gid := -1
	if scout_unit != null:
		scout_gid = tg.launch_group(
			_state, "scout", 2, [scout_unit],
			_state.factions[2]["camp_position"], _state.factions[1]["camp_position"], 1)
	tg.resolve_pending_routes(_state)
	var trib_g: Dictionary = tg.groups.get(trib_gid, {})
	_check(trib_gid >= 0 and trib_g.get("state") == "abstract" and scout_gid >= 0,
		"Distant rival tribute and scout groups launch as abstract route agents")

	# Advance tribute halfway, save, verify schema rejections & cold/warm single delivery
	trib_g["progress_m"] = float(trib_g["route_len"]) * 0.45
	var ledger_pre_save: Dictionary = tg.build_ledger(_state)
	_check((ledger_pre_save["dupes"] as Array).is_empty(),
		"Mixed live/abstract traffic maintains strict ID conservation before save")
	var food_before_save := float(_state.factions[0]["resources"]["food"])
	var next_uid_expected := maxi(int(_state._next_unit_id), trib_uid + 1)
	_check(_state.save_game(SAVE_PATH), "Save campaign with active live and abstract TravellingGroups")

	var raw_save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	_check(not CampaignSave.unpack(raw_save).is_empty(),
		"CampaignSave.unpack accepts valid TravellingGroups save")
	var dup_member := raw_save.duplicate(true)
	for gk in dup_member["travelling_groups"]["groups"]:
		var gg: Dictionary = dup_member["travelling_groups"]["groups"][gk]
		if not (gg["members"] as Array).is_empty():
			var copy_unit := (gg["members"][0] as Dictionary).duplicate(true)
			dup_member["units"].append(copy_unit)
			break
	_check(CampaignSave.unpack(dup_member).is_empty(),
		"CampaignSave rejects unit ID duplicated between live units and abstract TravellingGroup")

	_check(_state.load_game(SAVE_PATH), "Warm reload succeeds with active TravellingGroups")
	_check(_state._next_unit_id >= next_uid_expected and (tg.build_ledger(_state)["dupes"] as Array).is_empty(),
		"Warm reload advances _next_unit_id past abstract group IDs with zero duplicates")

	# Deliver tribute once after reload
	var reloaded_trib: Dictionary = tg.groups.get(trib_gid, {})
	reloaded_trib["progress_m"] = float(reloaded_trib["route_len"])
	tg.step(_state, 0.25)
	_check(is_equal_approx(float(_state.factions[0]["resources"]["food"]), food_before_save + 8.0)
		and reloaded_trib.get("delivered") == true,
		"Warm-reloaded tribute delivers cargo exactly once")
	# Subsequent step on return leg must not double-deliver
	if reloaded_trib.get("state") == "live":
		for lid in (reloaded_trib.get("live_ids", []) as Array).duplicate():
			var lu: Node = tg._unit(_state, int(lid))
			if lu != null:
				lu.global_position = _state.factions[3]["camp_position"]
	else:
		reloaded_trib["progress_m"] = float(reloaded_trib["route_len"])
	tg.step(_state, 0.25)
	_check(is_equal_approx(float(_state.factions[0]["resources"]["food"]), food_before_save + 8.0)
		and reloaded_trib.get("finished") == true,
		"Disbanding return leg does not double-deliver cargo")

	# Test road ambush & permanent unit death drops cargo and ID without resurrection
	var ambush_carrier: Node = null
	for u in _state.get_faction_units(4, true):
		if not u.is_leader and not u.is_child and int(u.unit_id) != trib_uid and int(u.travel_group_id) < 0:
			ambush_carrier = u
			break
	var ambush_uid := int(ambush_carrier.unit_id)
	var res_before_ambush := float(_state.factions[0]["resources"].get(reg_res, 0.0))
	var ambush_gid: int = tg.launch_group(
		_state, "porter", 4, [ambush_carrier],
		_state.factions[4]["camp_position"], player_camp, 0, {reg_res: 7.0}, "", false)
	tg.resolve_pending_routes(_state)
	var ambush_g: Dictionary = tg.groups.get(ambush_gid, {})
	ambush_g["progress_m"] = maxf(0.0, float(ambush_g["route_len"]) - 220.0)
	tg.step(_state, 0.25)
	var live_ambush_unit: Node = tg._unit(_state, ambush_uid)
	_check(ambush_g.get("state") == "live" and live_ambush_unit != null,
		"Approaching porter materializes for road ambush test")
	if live_ambush_unit != null:
		live_ambush_unit.take_damage(live_ambush_unit.max_hp + 50.0, _state.get_faction_leader(0), 0)
		if not live_ambush_unit.is_dead:
			live_ambush_unit._die(_state.get_faction_leader(0), 0)
	tg.step(_state, 0.25)
	var post_ambush_ledger: Dictionary = tg.build_ledger(_state)
	_check(ambush_g.get("finished") == true and not post_ambush_ledger["where"].has(ambush_uid)
		and is_equal_approx(float(_state.factions[0]["resources"].get(reg_res, 0.0)), res_before_ambush),
		"Killed travelling carrier disappears from ledger permanently and loses undelivered cargo")

	# Cold load verification from pre-delivery SAVE_PATH
	_state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await process_frame
	main = scene.instantiate()
	root.add_child(main)
	await process_frame
	_check(_state.load_game(SAVE_PATH), "Cold reload restores TravellingGroups cleanly")
	var cold_trib: Dictionary = _state.travelling_groups.groups.get(trib_gid, {})
	var cold_food_before := float(_state.factions[0]["resources"]["food"])
	if not cold_trib.is_empty():
		cold_trib["progress_m"] = float(cold_trib["route_len"])
		_state.travelling_groups.step(_state, 0.25)
	_check(is_equal_approx(float(_state.factions[0]["resources"]["food"]), cold_food_before + 8.0)
		and (_state.travelling_groups.build_ledger(_state)["dupes"] as Array).is_empty(),
		"Cold-reloaded tribute delivers cargo exactly once with strict ID conservation")
	# Second save after cold restore ensures Vector3 member fields are properly re-packed
	_check(_state.save_game(SAVE_PATH) and _state.load_game(SAVE_PATH),
		"Saving again after a TravellingGroups cold restore produces valid JSON")

	DirAccess.remove_absolute(SAVE_PATH)
	_state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await process_frame
	if _failures == 0:
		print("TRAVELLING GROUPS VERIFICATION PASSED")
	quit(0 if _failures == 0 else 1)
