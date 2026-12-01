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


func _ids(mounts: Dictionary) -> Array:
	var ids: Array = mounts.keys()
	ids.sort()
	return ids


func _mount_ids() -> Array:
	return _ids(_state.travelling_groups.build_ledger(_state)["mounts"])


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
	var mount_records: Script = load("res://scripts/core/mounted_records.gd")
	for u in _state.get_faction_units(4, true):
		if u.role == Data.Role.WARRIOR and not u.is_leader and not u.is_wounded:
			u.riding_drill = 600.0
			mount_records.unstow(_state, u, {"animal_type": "DEER", "hp": 70.0, "owner_faction": 4, "maturity_remaining": 0.0,
				"training_feeds": 2, "rider_unit_id": 0, "livestock_id": _state.allocate_livestock_id(), "bonded_rider_id": u.unit_id,
				"missed_rations": 0, "mount_stamina": 1.0,
				"pen_position": CampaignSave.pack_position(_state.factions[4]["camp_position"])}, true)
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
	_check(raid_g["members"].all(func(m: Dictionary) -> bool: return m.has("mount"))
		and _ids(mid_ledger["mounts"]) == _ids(initial_ledger["mounts"]),
		"Each raider carries one mount and no livestock ID is lost")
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
	_check(raid_uids.all(func(uid: int) -> bool: return tg._unit(_state, uid)._mounted)
		and _mount_ids() == _ids(initial_ledger["mounts"]), "Raiders materialize in the saddle with every livestock ID once")

	# Push raid back out to > 470m and verify dematerialization hysteresis
	var far_back := false
	for lid in raid_g["live_ids"]:
		var lu: Node = tg._unit(_state, int(lid))
		if lu != null:
			lu.global_position = _state.factions[4]["camp_position"]
	tg.step(_state, 0.25)
	far_back = raid_g["state"] == "abstract" and (raid_g["live_ids"] as Array).is_empty() and (raid_g["members"] as Array).size() == raid_uids.size()
	_check(raid_g["members"].all(func(m: Dictionary) -> bool: return m.has("mount")) and _mount_ids() == _ids(initial_ledger["mounts"]),
		"Dematerialized raiders take their mounts back into the record")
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

	var mounts_before_load := _mount_ids()
	_check(_state.load_game(SAVE_PATH), "Warm reload succeeds with active TravellingGroups")
	_check(not mounts_before_load.is_empty() and _mount_ids() == mounts_before_load, "Warm reload keeps every livestock ID once")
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
	# 4. Physical Trade Porters: in-person enforcement (W21), cargo escrow, delivery, warm/cold v5 save, and ambush outcomes
	var fc0: Node = _state.faction_controllers[0]
	for _ex in range(3):
		fc0.spawn_colonist(player_camp + Vector3(2.0 + float(_ex), 0.0, 2.0), Data.Lineage.CRAG_BORN, Data.Gender.MALE, Data.Role.FORAGER)
	var leader0: Node3D = _state.get_faction_leader(0) as Node3D
	var f2_camp: Vector3 = _state.factions[2]["camp_position"]
	leader0.global_position = _state.ground_for_overhaul(player_camp)
	_state.spatial_index.update_unit(leader0)
	_state.factions[0]["resources"]["food"] = 120.0
	_state.factions[0]["resources"]["wood"] = 120.0
	_state.factions[2]["resources"]["heartwood"] = 10.0
	_check(_state.combat_command_system.propose_trade(2) < 0 and is_equal_approx(float(_state.factions[0]["resources"]["food"]), 120.0),
		"Remote trade without visiting rival leader rejects cleanly with zero resource charge")

	var f2_leader: Node3D = _state.get_faction_leader(2) as Node3D
	leader0.global_position = _state.ground_for_overhaul(f2_leader.global_position + Vector3(0.0, 0.0, 2.5))
	_state.spatial_index.update_unit(leader0)
	f2_leader._refresh_negotiation_prompt()
	_verify_failed_trade(f2_leader, f2_camp, player_camp)
	leader0 = _state.get_faction_leader(0)
	f2_leader = _state.get_faction_leader(2)
	leader0.global_position = _state.ground_for_overhaul(f2_leader.global_position + Vector3.BACK * 2.5)
	_state.spatial_index.update_unit(leader0)
	var f2_wood_pre := float(_state.factions[2]["resources"]["wood"])
	var p0_wood_pre := float(_state.factions[0]["resources"]["wood"])
	var f2_food_pre := float(_state.factions[2]["resources"]["food"])
	var f2_hw_pre := float(_state.factions[2]["resources"].get("heartwood", 0.0))
	var p0_food_pre := float(_state.factions[0]["resources"]["food"])
	var p0_hw_pre := float(_state.factions[0]["resources"].get("heartwood", 0.0))
	_state.player_controller._try_interact_or_harvest()
	await process_frame
	var dip_drawer: Node = _state.hud_controller._drawer_views["DIPLOMACY"]
	var trade_btn_ok := false
	for btn in dip_drawer.find_children("*", "Button", true, false):
		if btn.get_meta("drawer_focus", "") == "trade" and not btn.disabled:
			btn.emit_signal("pressed")
			trade_btn_ok = true
			break
	_state.hud_controller.close_drawer()
	await process_frame
	var trade_g := _find_group("trade", 0)
	var trade_gid := int(trade_g.get("id", -1))
	tg.resolve_pending_routes(_state)
	leader0.global_position = _state.ground_for_overhaul(player_camp)
	_state.spatial_index.update_unit(leader0)
	_check(trade_btn_ok and trade_gid >= 0 and trade_g.get("kind") == "trade" and trade_g.get("state") == "live"
		and is_equal_approx(float(_state.factions[0]["resources"]["food"]), p0_food_pre - 15.0)
		and is_equal_approx(float(_state.factions[0]["resources"]["wood"]), p0_wood_pre - 15.0)
		and is_equal_approx(float(_state.factions[2]["resources"].get("heartwood", 0.0)), f2_hw_pre - 2.0),
		"In-person DiplomacyDrawer Trade button charges player payment & escrows rival regional goods once on dispatch")

	trade_g["progress_m"] = float(trade_g["route_len"]) * 0.45
	_check(_state.save_game(SAVE_PATH), "Save active mid-route trade porter cleanly")
	var raw_trade: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	var bad_trade := raw_trade.duplicate(true)
	bad_trade["travelling_groups"]["groups"][str(trade_gid)]["return_cargo"] = {"heartwood": -1.0}
	_check(not CampaignSave.unpack(raw_trade).is_empty() and CampaignSave.unpack(bad_trade).is_empty(),
		"CampaignSave validates trade return_cargo schema cleanly")

	# Warm reload: finish outbound + return trade legs once
	_check(_state.load_game(SAVE_PATH), "Warm reload succeeds with active trade porter")
	leader0 = _state.get_faction_leader(0) as Node3D
	if _state.colony_simulation.is_simplified(2):
		_state.colony_simulation.release(_state, 2)
	f2_leader = _state.get_faction_leader(2) as Node3D
	var warm_trade: Dictionary = _state.travelling_groups.groups.get(trade_gid, {})
	var tw_uid := int((warm_trade["live_ids"] as Array)[0])
	var live_tw: Node = _state.travelling_groups._unit(_state, tw_uid)
	if live_tw != null:
		live_tw.global_position = _state.ground_for_overhaul(f2_camp + Vector3.BACK * 4.0)
	_state.travelling_groups.step(_state, 0.25)
	_check(warm_trade.get("delivered") == true and warm_trade.get("leg") == "back"
		and is_equal_approx(float(_state.factions[2]["resources"]["food"]), f2_food_pre + 15.0)
		and is_equal_approx(float(_state.factions[2]["resources"]["wood"]), f2_wood_pre + 15.0)
		and not _state.factions[0]["xp_milestones"].has("trade:2"),
		"Outbound trade arrival delivers payment to rival once and turns porter homeward")
	tg.resolve_pending_routes(_state)
	live_tw = _state.travelling_groups._unit(_state, tw_uid)
	if live_tw != null:
		live_tw.global_position = player_camp
	_state.travelling_groups.step(_state, 0.25)
	_check(warm_trade.get("finished") == true and warm_trade.get("return_delivered") == true
		and is_equal_approx(float(_state.factions[0]["resources"].get("heartwood", 0.0)), p0_hw_pre + 2.0)
		and live_tw != null and int(live_tw.travel_group_id) < 0
		and _state.factions[0]["xp_milestones"].get("trade:2") == true,
		"Return trade arrival delivers agreed regional goods to player once and disbands carrier")

	# Trade outbound ambush: payment lost permanently, rival escrowed goods refunded once
	leader0.global_position = _state.ground_for_overhaul(f2_leader.global_position + Vector3(0.0, 0.0, 2.5))
	_state.spatial_index.update_unit(leader0)
	var f2_food_out_ambush := float(_state.factions[2]["resources"]["food"])
	var f2_hw_out_ambush := float(_state.factions[2]["resources"].get("heartwood", 0.0))
	var p0_hw_out_ambush := float(_state.factions[0]["resources"].get("heartwood", 0.0))
	var out_ambush_gid: int = _state.combat_command_system.propose_trade(2)
	tg.resolve_pending_routes(_state)
	leader0.global_position = _state.ground_for_overhaul(player_camp)
	_state.spatial_index.update_unit(leader0)
	var out_amb_g: Dictionary = tg.groups.get(out_ambush_gid, {})
	var out_amb_uid := int((out_amb_g["live_ids"] as Array)[0])
	var out_amb_u: Node = tg._unit(_state, out_amb_uid)
	if out_amb_u != null:
		out_amb_u.take_damage(out_amb_u.max_hp + 50.0, null, 5)
		if not out_amb_u.is_dead:
			out_amb_u._die(null, 5)
	tg.step(_state, 0.25)
	_check(out_amb_g.get("finished") == true and not (tg.build_ledger(_state)["where"] as Dictionary).has(out_amb_uid)
		and is_equal_approx(float(_state.factions[2]["resources"]["food"]), f2_food_out_ambush)
		and is_equal_approx(float(_state.factions[2]["resources"].get("heartwood", 0.0)), f2_hw_out_ambush)
		and is_equal_approx(float(_state.factions[0]["resources"].get("heartwood", 0.0)), p0_hw_out_ambush),
		"Outbound trade ambush drops porter permanently, loses payment, and refunds rival escrow")

	# Trade return ambush: rival keeps payment, return goods lost permanently (never credited or refunded)
	leader0.global_position = _state.ground_for_overhaul(f2_leader.global_position + Vector3(0.0, 0.0, 2.5))
	_state.spatial_index.update_unit(leader0)
	var f2_food_ret_ambush := float(_state.factions[2]["resources"]["food"])
	var f2_hw_ret_ambush := float(_state.factions[2]["resources"].get("heartwood", 0.0))
	var p0_hw_ret_ambush := float(_state.factions[0]["resources"].get("heartwood", 0.0))
	var ret_ambush_gid: int = _state.combat_command_system.propose_trade(2)
	tg.resolve_pending_routes(_state)
	leader0.global_position = _state.ground_for_overhaul(player_camp)
	_state.spatial_index.update_unit(leader0)
	var ret_amb_g: Dictionary = tg.groups.get(ret_ambush_gid, {})
	var ret_amb_uid := int((ret_amb_g["live_ids"] as Array)[0])
	var ret_amb_u: Node = tg._unit(_state, ret_amb_uid)
	if ret_amb_u != null:
		ret_amb_u.global_position = f2_camp
	tg.step(_state, 0.25)
	_check(ret_amb_g.get("leg") == "back"
		and is_equal_approx(float(_state.factions[2]["resources"]["food"]), f2_food_ret_ambush + 15.0),
		"Return ambush test finishes outbound leg and delivers payment to rival")
	ret_amb_u = tg._unit(_state, ret_amb_uid)
	if ret_amb_u != null:
		ret_amb_u.take_damage(ret_amb_u.max_hp + 50.0, null, 5)
		if not ret_amb_u.is_dead:
			ret_amb_u._die(null, 5)
	tg.step(_state, 0.25)
	_check(ret_amb_g.get("finished") == true and not (tg.build_ledger(_state)["where"] as Dictionary).has(ret_amb_uid)
		and is_equal_approx(float(_state.factions[0]["resources"].get("heartwood", 0.0)), p0_hw_ret_ambush)
		and is_equal_approx(float(_state.factions[2]["resources"].get("heartwood", 0.0)), f2_hw_ret_ambush - 2.0),
		"Return trade ambush drops porter permanently and destroys unreturned trade goods")

	# Second save after cold restore ensures Vector3 member fields are properly re-packed
	_check(_state.save_game(SAVE_PATH) and _state.load_game(SAVE_PATH),
		"Saving again after a TravellingGroups cold restore produces valid JSON")

	# Cold reload specifically verifying active trade porter completion after cold load
	leader0 = _state.get_faction_leader(0) as Node3D
	f2_leader = _state.get_faction_leader(2) as Node3D
	if leader0 != null and f2_leader != null:
		leader0.global_position = _state.ground_for_overhaul(f2_leader.global_position + Vector3(0.0, 0.0, 2.5))
		_state.spatial_index.update_unit(leader0)
		var c_f2_food_pre := float(_state.factions[2]["resources"]["food"])
		var c_p0_hw_pre := float(_state.factions[0]["resources"].get("heartwood", 0.0))
		var c_trade_gid: int = _state.combat_command_system.propose_trade(2)
		tg.resolve_pending_routes(_state)
		leader0.global_position = _state.ground_for_overhaul(player_camp)
		_state.spatial_index.update_unit(leader0)
		var trade_cold_path := "user://travelling-groups-trade-cold.json"
		if _check(c_trade_gid >= 0 and _state.save_game(trade_cold_path), "Save active trade porter for cold reload"):
			_state.end_campaign()
			root.remove_child(main)
			main.queue_free()
			await process_frame
			main = scene.instantiate()
			root.add_child(main)
			await process_frame
			_check(_state.load_game(trade_cold_path), "Cold reload restores active trade porter")
			_state.travelling_groups.resolve_pending_routes(_state)
			var cold_tr: Dictionary = _state.travelling_groups.groups.get(c_trade_gid, {})
			var c_tw_uid := int((cold_tr["live_ids"] as Array)[0])
			var c_tw: Node = _state.travelling_groups._unit(_state, c_tw_uid)
			if c_tw != null:
				c_tw.global_position = _state.ground_for_overhaul(f2_camp + Vector3.BACK * 4.0)
			_state.travelling_groups.step(_state, 0.25)
			_state.travelling_groups.resolve_pending_routes(_state)
			c_tw = _state.travelling_groups._unit(_state, c_tw_uid)
			if c_tw != null:
				c_tw.global_position = _state.factions[0]["camp_position"]
			_state.travelling_groups.step(_state, 0.25)
			_check(cold_tr.get("finished") == true and cold_tr.get("return_delivered") == true
				and is_equal_approx(float(_state.factions[2]["resources"]["food"]), c_f2_food_pre + 15.0)
				and is_equal_approx(float(_state.factions[0]["resources"].get("heartwood", 0.0)), c_p0_hw_pre + 2.0)
				and (_state.travelling_groups.build_ledger(_state)["dupes"] as Array).is_empty(),
				"Cold-reloaded trade completes outbound and return deliveries once with strict ID conservation")
			DirAccess.remove_absolute(trade_cold_path)
			_verify_warrior_carrier(player_camp)

	DirAccess.remove_absolute(SAVE_PATH)
	_state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await process_frame
	if _failures == 0:
		print("TRAVELLING GROUPS VERIFICATION PASSED")
	quit(0 if _failures == 0 else 1)


func _trade_near_leader(rival: Node3D, home: Vector3) -> Dictionary:
	var leader: Node3D = _state.get_faction_leader(0)
	leader.global_position = _state.ground_for_overhaul(rival.global_position + Vector3.BACK * 2.5)
	_state.spatial_index.update_unit(leader)
	var gid: int = _state.combat_command_system.propose_trade(2)
	leader.global_position = _state.ground_for_overhaul(home)
	_state.spatial_index.update_unit(leader)
	return _state.travelling_groups.groups.get(gid, {})


func _verify_warrior_carrier(home: Vector3) -> void:
	if _state.colony_simulation.is_simplified(2):
		_state.colony_simulation.release(_state, 2)
	var controller: Node = _state.faction_controllers[0]
	var carrier: Node = controller.spawn_colonist(home + Vector3.BACK * 5.0, Data.Lineage.CRAG_BORN, Data.Gender.MALE, Data.Role.WARRIOR)
	for unit: Node in _state.get_faction_units(0, true):
		if not unit.is_leader and unit != carrier:
			unit.assigned_outpost_id = "busy"
	carrier.squad_order = Data.SquadOrder.RETREAT
	var trade := _trade_near_leader(_state.get_faction_leader(2), home)
	if not _check(trade.get("live_ids", []) == [int(carrier.unit_id)], "Trade can dispatch a warrior when civilians are busy"):
		return
	var tg: TravellingGroups = _state.travelling_groups
	tg.resolve_pending_routes(_state, 1500)
	var heading: Vector3 = carrier.travel_target - carrier.global_position
	carrier._process_tribal_ai(1.0 / 60.0)
	var walking: Vector3 = carrier.velocity
	_check(Vector2(heading.x, heading.z).dot(Vector2(walking.x, walking.z)) > 0.1,
		"Assigned warrior follows the trade route during a Retreat order")


func _verify_failed_trade(rival: Node3D, rival_camp: Vector3, home: Vector3) -> void:
	var tg: TravellingGroups = _state.travelling_groups
	var player_stock: Dictionary = _state.factions[0]["resources"]
	var rival_stock: Dictionary = _state.factions[2]["resources"]
	rival_stock["flint"] = 20.0
	var player_before := player_stock.duplicate()
	var rival_before := rival_stock.duplicate()
	var unreachable_camp := Vector3(4000, 0, 0)
	_state.factions[2]["camp_position"] = unreachable_camp
	var unreachable := _trade_near_leader(rival, home)
	_state.factions[2]["camp_position"] = rival_camp
	tg.resolve_pending_routes(_state, 1500)
	if unreachable.is_empty() or unreachable.get("finished") != true or player_stock != player_before or rival_stock != rival_before:
		print("Unreachable trade diagnostic: id=%s pending=%s finished=%s delivered=%s; player Food/Wood=%s/%s; rival Flint=%s" % [
			unreachable.get("id"), unreachable.get("route_req_id"), unreachable.get("finished"), unreachable.get("delivered"),
			player_stock["food"], player_stock["wood"], rival_stock["flint"],
		])
	_check(not unreachable.is_empty() and unreachable["finished"] and not unreachable["delivered"]
		and unreachable["cargo"].is_empty() and unreachable["return_cargo"].is_empty()
		and player_stock == player_before and rival_stock == rival_before
		and not _state.factions[0]["xp_milestones"].has("trade:2"),
		"Unreachable outbound trade refunds both parties and does not earn XP")

	var cancelled := _trade_near_leader(rival, home)
	if not _check(not cancelled.is_empty(), "Dispatched trade for hostility cancellation"):
		return
	tg.resolve_pending_routes(_state)
	_state.set_diplomatic_state(2, 0, Data.DiplomaticState.AT_WAR)
	var uid := int(cancelled["live_ids"][0])
	var porter: Node3D = tg._unit(_state, uid)
	porter.global_position = _state.ground_for_overhaul(rival_camp + Vector3.BACK * 4.0)
	tg.step(_state, 0.25)
	tg.resolve_pending_routes(_state)
	_check(cancelled["leg"] == "back" and not cancelled["trade_exchanged"] and rival_stock == rival_before,
		"Hostility cancels the exchange and releases rival escrow")
	var legacy_save := "user://travel-trade-cancelled-v5.json"
	if not _check(_state.save_game(legacy_save), "Saved cancelled trade on its return leg"):
		return
	var snapshot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(legacy_save))
	snapshot["travelling_groups"]["groups"][str(cancelled["id"])].erase("trade_exchanged")
	var file := FileAccess.open(legacy_save, FileAccess.WRITE)
	file.store_string(JSON.stringify(snapshot))
	file.close()
	if not _check(_state.load_game(legacy_save), "Reloaded earlier v5 cancelled trade with no exchange field"):
		return
	cancelled = tg.groups[int(cancelled["id"])]
	porter = tg._unit(_state, uid)
	porter.global_position = home
	tg.step(_state, 0.25)
	player_stock = _state.factions[0]["resources"]
	_check(cancelled["finished"] and cancelled["return_delivered"]
		and is_equal_approx(float(player_stock["food"]), float(player_before["food"]))
		and is_equal_approx(float(player_stock["wood"]), float(player_before["wood"]))
		and not _state.factions[0]["xp_milestones"].has("trade:2"),
		"Cancelled trade returns 15 Food and 15 Wood after reload without first-trade XP")
	_state.set_diplomatic_state(2, 0, Data.DiplomaticState.NEUTRAL)
	if _state.colony_simulation.is_simplified(2):
		_state.colony_simulation.release(_state, 2)
	DirAccess.remove_absolute(legacy_save)

	var stranded := _trade_near_leader(_state.get_faction_leader(2), home)
	if not _check(not stranded.is_empty(), "Dispatched trade for unreachable return"):
		return
	tg.resolve_pending_routes(_state, 1500)
	uid = int(stranded["live_ids"][0])
	porter = tg._unit(_state, uid)
	porter.global_position = _state.ground_for_overhaul(rival_camp + Vector3.BACK * 4.0)
	stranded["origin_pos"] = unreachable_camp
	tg.step(_state, 0.25)
	tg.resolve_pending_routes(_state, 1500)
	rival_stock = _state.factions[2]["resources"]
	_check(stranded["finished"] and stranded["trade_exchanged"] and not stranded["return_delivered"]
		and stranded["return_cargo"].is_empty() and porter.travel_group_id < 0
		and float(rival_stock["food"]) == float(rival_before["food"]) + 15.0
		and float(rival_stock["wood"]) == float(rival_before["wood"]) + 15.0
		and float(rival_stock["heartwood"]) == float(rival_before["heartwood"]) - 2.0
		and float(player_stock.get("heartwood", 0.0)) == float(player_before.get("heartwood", 0.0))
		and not _state.factions[0]["xp_milestones"].has("trade:2"),
		"Unreachable return preserves the completed payment, loses stranded goods, and awards no XP")
