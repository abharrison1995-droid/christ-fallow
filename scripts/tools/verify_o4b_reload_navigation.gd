extends SceneTree
## Phase O4b Review Fix 4: Verifies actual portal/ground navigation across warm and cold v5 reloads
## (no position teleports and no synthetic progress_m jumps). Tests:
##   1. Player Outpost porter (live)
##   2. Rival Outpost porter (abstract, simplified F2)
##   3. Rival warband raid (abstract F4 -> simplified F3, with full casualty ID reconciliation)
##   4. Player Diplomacy Trade porter (live F0 <-> F2)

const Data = preload("res://scripts/core/game_data.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const OutpostRules = preload("res://scripts/core/outpost_rules.gd")
const ColonySimulation = preload("res://scripts/core/colony_simulation.gd")
const TravellingGroups = preload("res://scripts/core/travelling_groups.gd")
const TimeHarness = preload("res://scripts/tools/time_harness.gd")

const SAVE_PATH := "user://o4b-real-nav-reload.json"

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


func _nearest_site(to_pos: Vector3, exclude_id: String = "") -> Dictionary:
	var best := {}
	var best_sq := INF
	for site in _state.valley_layout.source.outposts:
		if str(site["id"]) == exclude_id:
			continue
		var wp: Vector3 = OutpostRules.site_world_pos(_state, site)
		if wp == Vector3.INF:
			continue
		var d_sq := to_pos.distance_squared_to(wp)
		if d_sq < best_sq:
			best_sq = d_sq
			best = site
	return best


func _advance_until_mid_route(gids: Array[int], min_progress_m: float = 30.0, max_frames: int = 1200) -> bool:
	var tg: TravellingGroups = _state.travelling_groups
	TimeHarness.apply_time_scale(TimeHarness.time_scale_from_args(24.0))
	for f in range(max_frames):
		await process_frame
		var all_ready := true
		for gid in gids:
			var g: Dictionary = tg.groups.get(gid, {})
			if g.is_empty() or g.get("finished") == true or g.get("delivered") == true or str(g.get("leg")) != "out":
				all_ready = false
				break
			if int(g.get("route_req_id", -1)) >= 0 or float(g.get("progress_m", 0.0)) < min_progress_m:
				all_ready = false
				break
		if all_ready:
			TimeHarness.restore_time_scale()
			return true
	TimeHarness.restore_time_scale()
	return false


func _advance_until_all_finished(gids: Array[int], returning: Dictionary, returns: Dictionary, max_frames: int = 3000) -> bool:
	var tg: TravellingGroups = _state.travelling_groups
	var observed := {}
	var nav = _state.get_overhaul_navigation()
	TimeHarness.apply_time_scale(TimeHarness.time_scale_from_args(32.0))
	var start_ms := Time.get_ticks_msec()
	for f in range(max_frames):
		await process_frame
		var done := true
		for gid in gids:
			var g: Dictionary = tg.groups.get(gid, {})
			if g.is_empty() or g.get("finished") != true:
				done = false
			elif not observed.has(gid):
				observed[gid] = true
				_observe_returns(gid, returning, returns)
		if done:
			TimeHarness.restore_time_scale()
			print("INFO All %d real-nav groups finished in %d frames (%.1fs wall)" % [gids.size(), f + 1, float(Time.get_ticks_msec() - start_ms) / 1000.0])
			return true
		if (f + 1) % 250 == 0:
			var summary := PackedStringArray()
			for gid in gids:
				var gg: Dictionary = tg.groups.get(gid, {})
				summary.append("g%d(%s/%s/%.0f/%.0f/fin=%s)" % [
					gid, str(gg.get("kind", "")), str(gg.get("leg", "")),
					float(gg.get("progress_m", 0.0)), float(gg.get("route_len", 0.0)), str(gg.get("finished", false))
				])
			print("INFO nav progress frame=%d (%.1fs): %s" % [f + 1, float(Time.get_ticks_msec() - start_ms) / 1000.0, ", ".join(summary)])
			for gid in gids:
				var gg: Dictionary = tg.groups.get(gid, {})
				if gg.get("finished") != true and str(gg.get("state")) == "live":
					for uid in gg.get("live_ids", []):
						var lu: Node = tg._unit(_state, int(uid))
						if lu != null:
							var tgt: Vector3 = lu.travel_target
							var pos: Vector3 = (lu as Node3D).global_position
							var blocked: bool = nav != null and nav.is_cell_blocked(nav.world_to_cell(tgt))
							var req_st: int = lu._overhaul_route._request if lu._overhaul_route != null else -99
							var path_sz: int = lu._overhaul_route._path.size() if lu._overhaul_route != null else -1
							var c_count: int = lu.get_slide_collision_count() if lu.has_method("get_slide_collision_count") else 0
							var col_desc := "none"
							if c_count > 0:
								var kc: KinematicCollision3D = lu.get_slide_collision(0)
								if kc != null and kc.get_collider() != null:
									var col_obj: Object = kc.get_collider()
									var col_name := str(col_obj.get("name")) if col_obj.has_method("get") else col_obj.get_class()
									col_desc = "%s(%s) n=(%.2f,%.2f,%.2f)" % [col_name, col_obj.get_class(), kc.get_normal().x, kc.get_normal().y, kc.get_normal().z]
							var cflags := int(nav.contact_flags(pos)) if nav != null else -1
							var tflags := int(nav.terrain_flags(nav.world_to_cell(pos))) if nav != null else -1
							var gy_here: float = nav.ground(pos).y if nav != null else pos.y
							var step_ahead: Vector3 = pos + Vector3(tgt.x - pos.x, 0.0, tgt.z - pos.z).normalized() * 1.0
							var gy_ahead: float = nav.ground(step_ahead).y if nav != null else pos.y
							print("  LIVE g%d u#%d pos=(%.1f,%.1f,%.1f) tgt=(%.1f,%.1f) vel=(%.2f,%.2f) blocked=%s cflags=%d tflags=%d dy1m=%.2f col=%s path=%d req=%d" % [
								gid, int(uid), pos.x, pos.y, pos.z, tgt.x, tgt.z, lu.velocity.x, lu.velocity.z, str(blocked), cflags, tflags, gy_ahead - gy_here, col_desc, path_sz, req_st
							])
	TimeHarness.restore_time_scale()
	return false


func _observe_returns(gid: int, returning: Dictionary, returns: Dictionary) -> void:
	var tg: TravellingGroups = _state.travelling_groups
	var sim: ColonySimulation = _state.colony_simulation
	var ledger: Dictionary = tg.build_ledger(_state)
	for uid: int in returning:
		if int(returning[uid][1]) != gid:
			continue
		var home: int = returning[uid][0]
		var unit: Node = tg._unit(_state, uid)
		var station := str(unit.assigned_outpost_id) if unit != null else ""
		for member: RefCounted in sim.get_members(home):
			if int(member.unit_id) == uid:
				station = str(member.assigned_outpost_id)
		returns[uid] = {"place": ledger["where"].get(uid, "missing"), "station": station}


func _verify_deliveries(gid: int, cargo_by_leg: Dictionary) -> void:
	var actual := {}
	for delivery: Dictionary in _state.travelling_groups.delivery_log:
		if int(delivery["group_id"]) != gid:
			continue
		var leg: String = delivery["leg"]
		if actual.has(leg):
			_check(false, "Group %d duplicated its %s delivery" % [gid, leg])
		actual[leg] = delivery["cargo"]
	_check(actual == cargo_by_leg, "Group %d exact delivery by leg: %s" % [gid, actual])


func _verify_snapshot(label: String, save: String) -> void:
	if not _check(_state.load_game(save), "%s: loaded shared mid-route snapshot" % label):
		return
	seed(6105)
	var tg: TravellingGroups = _state.travelling_groups
	var sim: ColonySimulation = _state.colony_simulation
	var gids: Array[int] = []
	var expected := {}
	var returning := {}
	var stations := {}
	var raid_id := -1
	var raid_defender := -1
	for gid: int in tg.groups:
		var g: Dictionary = tg.groups[gid]
		gids.append(gid)
		_check(g["leg"] == "out" and float(g["progress_m"]) >= 30.0 and not g["delivered"],
			"%s: group %d restored at %.1f / %.1f m (%s)" % [label, gid, g["progress_m"], g["route_len"], g["state"]])
		var members: Array = (g["live_ids"] as Array).duplicate()
		for member: Dictionary in g["members"]:
			members.append(int(member["unit_id"]))
		var cargo: Dictionary = g["cargo"]
		expected[gid] = {"out": cargo.duplicate()} if not cargo.is_empty() else {}
		if g["kind"] == "trade":
			expected[gid]["back"] = (g["return_cargo"] as Dictionary).duplicate()
			_check(cargo == {"food": 15.0, "wood": 15.0} and g["return_cargo"] == {"heartwood": 2.0},
				"%s: agreed cargo is 15 Food and 15 Wood for 2 Heartwood" % label)
		elif g["kind"] == "raid":
			raid_id = gid
			raid_defender = int(g["target_fid"])
		for uid: int in members:
			returning[uid] = [int(g["home_fid"]), gid]
			if g["kind"] == "porter":
				stations[uid] = str(g["home_site_id"])
	_check(gids.size() == 4 and raid_id >= 0 and raid_defender >= 0, "%s: four expected travel groups" % label)
	var defenders := {}
	for member: RefCounted in sim.get_members(raid_defender):
		defenders[int(member.unit_id)] = true
	var returns := {}
	var completed := await _advance_until_all_finished(gids, returning, returns)
	_check(completed, "%s: four groups finished via production movement and campaign updates" % label)
	for gid: int in gids:
		_check(tg.groups[gid]["leg"] == "back", "%s: group %d made the return leg" % [label, gid])
		_verify_deliveries(gid, expected[gid])
	var ledger: Dictionary = tg.build_ledger(_state)
	var where: Dictionary = ledger["where"]
	_check((ledger["dupes"] as Array).is_empty(), "%s: zero duplicate IDs" % label)

	var casualties := {}
	var defender_casualties := {}
	var battles := 0
	var raid_survivors := 0
	for report: Dictionary in sim.last_battle_reports:
		if int(report["group_id"]) != raid_id:
			continue
		battles += 1
		for uid: int in report["attacker_casualties"]:
			casualties[uid] = true
			_check(returning.has(uid) and not where.has(uid), "%s: attacker casualty #%d removed" % [label, uid])
		for uid: int in report["defender_casualties"]:
			defender_casualties[uid] = true
			_check(defenders.has(uid) and not where.has(uid), "%s: defender casualty #%d removed" % [label, uid])
		print("BATTLE ", label, " ", report)
	for uid: int in defenders:
		_check(where.has(uid) != defender_casualties.has(uid), "%s: defender #%d reconciled" % [label, uid])
	for uid: int in returning:
		if casualties.has(uid):
			continue
		var home: int = returning[uid][0]
		var observation: Dictionary = returns.get(uid, {})
		var location := str(observation.get("place", "missing"))
		_check(location in ["live:%d" % home, "sim:%d" % home] and where.has(uid),
			"%s: survivor #%d returned to faction %d (%s)" % [label, uid, home, location])
		if int(returning[uid][1]) == raid_id and where.has(uid):
			raid_survivors += 1
		if stations.has(uid):
			var station := str(observation.get("station", ""))
			_check(station == stations[uid], "%s: worker #%d resumed outpost %s" % [label, uid, station])
	_check(battles == 1 and raid_survivors > 0, "%s: one scored raid with %d returning survivors" % [label, raid_survivors])
	_check(_state.factions[0]["xp_milestones"].get("trade:2") == true,
		"%s: first trade earns XP on successful return" % label)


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

	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--navigation-save="):
			var save := arg.trim_prefix("--navigation-save=")
			var warm := "--warm-reload" in OS.get_cmdline_user_args()
			if not warm or _check(_state.load_game(save), "Mounted the source campaign before warm reload"):
				await _verify_snapshot("WARM" if warm else "COLD", save)
			await _finish(main)
			return

	seed(6104)
	if not _check(_state.start_new_campaign("Ena", "Real Nav Probe", Data.Lineage.CRAG_BORN), "Start Crown Ridges"):
		quit(1)
		return
	_state.skip_awakening_guide()

	for lv in range(1, 5):
		_state.award_xp(0, PerkSystem.xp_for_next_level(lv), "Outpost Setup")

	var tg: TravellingGroups = _state.travelling_groups
	var sim: ColonySimulation = _state.colony_simulation
	var camp0: Vector3 = _state.factions[0]["camp_position"]
	var camp2: Vector3 = _state.factions[2]["camp_position"]

	# Extra player workers at home so both outpost porter & trade porter have carriers
	var fc0: Node = _state.faction_controllers[0]
	var pw: Node = fc0.spawn_colonist(camp0 + Vector3(2.0, 0.0, 0.0), Data.Lineage.CRAG_BORN, Data.Gender.FEMALE, Data.Role.FORAGER)
	fc0.spawn_colonist(camp0 + Vector3(-2.0, 0.0, 0.0), Data.Lineage.CRAG_BORN, Data.Gender.MALE, Data.Role.FORAGER)

	# Group A: Player Outpost porter at nearest authored site
	var p_site := _nearest_site(camp0)
	var p_site_id := str(p_site["id"])
	var p_pos := OutpostRules.site_world_pos(_state, p_site)
	var p_res := OutpostRules.site_resource(p_site)
	var p_outpost: Node = fc0.spawn_building("OUTPOST", p_pos, 0.0, true)
	p_outpost.outpost_site_id = p_site_id
	p_outpost.sync_visual_from_state()
	var pw_uid := int(pw.unit_id)
	OutpostRules.assign_worker_to_outpost(_state, pw, p_outpost)
	pw.global_position = _state.ground_for_overhaul(p_outpost.global_position + Vector3(1.5, 0.0, 0.0))
	_state.spatial_index.update_unit(pw)
	OutpostRules.add_to_storage(p_outpost, p_res, Data.OUTPOST_PORTER_BATCH)
	p_outpost._outpost_porter_cd = 0.0
	p_outpost._physics_process(0.1)
	var p_gid := int(pw.travel_group_id)

	# Group D: Player in-person Diplomacy Trade porter to F2 (Sun-Stalkers)
	_state.factions[0]["resources"]["food"] = 100.0
	_state.factions[0]["resources"]["wood"] = 100.0
	_state.factions[2]["resources"]["heartwood"] = 6.0
	var leader0 := _state.get_faction_leader(0) as Node3D
	var f2_leader := _state.get_faction_leader(2) as Node3D
	leader0.global_position = _state.ground_for_overhaul(f2_leader.global_position + Vector3(0.0, 0.0, 2.5))
	_state.spatial_index.update_unit(leader0)
	var t_gid: int = _state.combat_command_system.propose_trade(2)
	leader0.global_position = _state.ground_for_overhaul(camp0)
	_state.spatial_index.update_unit(leader0)

	# Simplify distant rivals & give F2 an unclaimed authored Outpost
	sim.step_hysteresis(_state)
	var r_site := _nearest_site(camp2, p_site_id)
	var r_site_id := str(r_site["id"])
	var r_pos := OutpostRules.site_world_pos(_state, r_site)
	var r_res := OutpostRules.site_resource(r_site)
	sim.colonies[2]["buildings"].append({
		"building_type": "OUTPOST", "faction_id": 2, "pos": [r_pos.x, r_pos.y, r_pos.z],
		"rot_y": 0.0, "is_constructed": true, "build_progress": 1.0, "hp": 200.0, "build_time": 12.0,
		"max_hp": 200.0, "outpost_site_id": r_site_id, "outpost_storage": {}, "repro_timer": 0.0, "outpost_porter_cd": 0.0,
	})
	var rw_uid := -1
	var r_gid := -1
	for m in sim.colonies[2]["members"]:
		if not bool(m.is_leader) and not bool(m.is_child) and int(m.role) != Data.Role.WARRIOR:
			rw_uid = int(m.unit_id)
			m.assigned_outpost_id = r_site_id
			break
	if rw_uid > 0:
		var r_snap := sim.take_members(2, 1, func(mm: RefCounted) -> bool: return int(mm.unit_id) == rw_uid)
		r_gid = tg.launch_abstract_group(_state, "porter", 2, r_snap, r_pos, camp2, 2, {r_res: Data.OUTPOST_PORTER_BATCH}, r_site_id)

	# Group C: Rival Raid F4 -> nearest distant rival (e.g. F3) so route is realistic without crossing 5.5 km diagonally
	var raid_atk := 4
	var raid_def := 3
	var raid_gid: int = sim.launch_raid(_state, raid_atk, raid_def)

	var gids: Array[int] = [p_gid, r_gid, raid_gid, t_gid]
	_check(p_gid >= 0 and r_gid >= 0 and raid_gid >= 0 and t_gid >= 0,
		"Launched all 4 groups (player_porter=%d, rival_porter=%d, raid=%d, trade=%d)" % [p_gid, r_gid, raid_gid, t_gid])

	# Advance real frames until every group has resolved its route and walked mid-route on outbound leg
	var mid_ok := await _advance_until_mid_route(gids, 30.0)
	_check(mid_ok, "All 4 groups resolved real routes and moved >= 30m mid-outbound without teleports")
	for gid in gids:
		var gg: Dictionary = tg.groups.get(gid, {})
		print("INFO mid-route group %d (%s): state=%s leg=%s progress=%.1f / %.1f" % [
			gid, str(gg.get("kind")), str(gg.get("state")), str(gg.get("leg")),
			float(gg.get("progress_m", 0.0)), float(gg.get("route_len", 0.0))
		])

	if mid_ok and _check(_state.save_game(SAVE_PATH), "Saved genuine mid-route snapshot"):
		print("NAVIGATION_SAVE ", ProjectSettings.globalize_path(SAVE_PATH))
		await _verify_snapshot("WARM", SAVE_PATH)
	await _finish(main)


func _finish(main: Node) -> void:
	TimeHarness.restore_time_scale()
	_state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await process_frame
	if _failures == 0:
		print("O4B RELOAD NAVIGATION VERIFICATION PASSED")
	quit(0 if _failures == 0 else 1)
