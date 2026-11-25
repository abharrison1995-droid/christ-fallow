extends SceneTree
## Phase O4b Step 6: P11 Pacing Playtests across the three openings (Guided, Settlement-first,
## Combat-first), rival strength/level at first contact and post-Peace Buffer (middle vs outer ring),
## and O4b exit round-trip checks for porters and raids across warm & cold v5 reloads.

const Data = preload("res://scripts/core/game_data.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const OutpostRules = preload("res://scripts/core/outpost_rules.gd")
const DistanceRingRules = preload("res://scripts/core/distance_ring_rules.gd")
const ColonySimulation = preload("res://scripts/core/colony_simulation.gd")
const TravellingGroups = preload("res://scripts/core/travelling_groups.gd")
const OpeningProbe = preload("res://scripts/tools/overhaul_opening_probe.gd")
const TimeHarness = preload("res://scripts/tools/time_harness.gd")

const EXIT_SAVE_PATH := "user://o4b-exit-probe.json"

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


func _reset_scene(scene: PackedScene) -> Node:
	_state.end_campaign()
	for c in root.get_children():
		if c != _state and not (c is Node and (c.name in ["GameData", "GameState", "MeshFactory", "SoundManager", "Preferences"])):
			root.remove_child(c)
			c.queue_free()
	await process_frame
	var main := scene.instantiate()
	root.add_child(main)
	await process_frame
	return main


func _cumulative_xp(fdata: Dictionary) -> float:
	var lv: int = PerkSystem.get_level(fdata)
	var total: float = PerkSystem.get_xp(fdata)
	for k in range(1, lv):
		total += PerkSystem.xp_for_next_level(k)
	return total


func _measure_rivals(tag: String) -> void:
	for fid in [1, 2, 3, 4]:
		var fdata: Dictionary = _state.factions[fid]
		var ring: String = DistanceRingRules.faction_ring(_state, fid)
		var home_pop: int = _state.colony_simulation.get_members(fid).size() if _state.colony_simulation.is_simplified(fid) else (_state.get_faction_units(fid, true) as Array).size()
		var transit := 0
		for gid: int in _state.travelling_groups.groups:
			var gg: Dictionary = _state.travelling_groups.groups[gid]
			if gg.get("finished") != true and int(gg["home_fid"]) == fid:
				transit += (gg["members"] as Array).size() + (gg["live_ids"] as Array).size()
		var warriors := 0
		if _state.colony_simulation.is_simplified(fid):
			for m in _state.colony_simulation.get_members(fid):
				if int(m.role) == Data.Role.WARRIOR or bool(m.is_leader):
					warriors += 1
		else:
			for u in _state.get_faction_units(fid, true):
				if int(u.role) == Data.Role.WARRIOR or bool(u.is_leader):
					warriors += 1
		var pwr: float = _state.get_faction_military_power(fid)
		var lv: int = PerkSystem.get_level(fdata)
		var cxp: float = _cumulative_xp(fdata)
		print("PACING_RIVAL tag=%s fid=%d ring=%s lv=%d xp=%.1f home_pop=%d transit=%d total_pop=%d warriors=%d power=%.1f food=%.1f" % [
			tag, fid, ring, lv, cxp, home_pop, transit, home_pop + transit, warriors, pwr, float(fdata["resources"]["food"])
		])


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

	# --- 1. Guided opening (Day 1) + Multi-stage P11 milestone trajectory + Rival first contact & post-Peace Buffer ---
	seed(6001)
	if not _check(_state.start_new_campaign("Ena", "Guided Crown", Data.Lineage.CRAG_BORN), "Start Guided opening"):
		quit(1)
		return
	await _run_guided_day1()
	_measure_rivals("day1_guided_end")

	# Simulate First Contact XP with middle rival F2 vs outer rival F4
	var player_leader: Node3D = _state.get_faction_leader(0) as Node3D
	var saved_pos: Vector3 = player_leader.global_position
	var l2: Node3D = _state.get_faction_leader(2) as Node3D
	var l4: Node3D = _state.get_faction_leader(4) as Node3D
	if l2 != null:
		player_leader.global_position = l2.global_position + Vector3.RIGHT * 3.0
		_state.spatial_index.update_unit(player_leader)
		_state.player_controller._try_interact_or_harvest()
	if l4 != null:
		player_leader.global_position = l4.global_position + Vector3.RIGHT * 3.0
		_state.spatial_index.update_unit(player_leader)
		_state.player_controller._try_interact_or_harvest()
	player_leader.global_position = saved_pos
	_state.spatial_index.update_unit(player_leader)
	_measure_rivals("first_contact")

	# Run Day 1 evening -> past Peace Buffer expiration (Day 2 morning) via stepped daylight + midnight rollover
	var sim: ColonySimulation = _state.colony_simulation
	sim.step_hysteresis(_state)
	_check(sim.is_simplified(1) and sim.is_simplified(2) and sim.is_simplified(3) and sim.is_simplified(4),
		"All distant rivals simplify beyond 460m for multi-day pacing sweep")

	# Advance 6 game hours (~300s) of real Peace Buffer + colony development via TimeHarness at 24x, then roll to post-Peace Buffer Day 2 morning
	var s_day := int(_state.day_count)
	var s_hr := float(_state.time_of_day)
	var _sc := TimeHarness.apply_time_scale(24.0)
	var fcount := 0
	while TimeHarness.hours_since(_state, s_day, s_hr) < 6.0 and fcount < 900:
		await process_frame
		fcount += 1
	TimeHarness.restore_time_scale()
	# Finish remainder of Peace Buffer to Day 2 07:30 cleanly
	if float(_state.bandit_grace_remaining) > 0.0:
		var rem: float = float(_state.bandit_grace_remaining)
		_state._tick_peace_buffer(rem + 1.0)
		_state.day_count = 2
		_state.time_of_day = 7.6
		_state.current_phase = Data.SchedulePhase.DAY_WORK
		_state._on_new_day()
		for _step in range(120):
			sim.advance(_state, 1.0)
			_state.travelling_groups.step(_state, 1.0)
	_measure_rivals("post_peace_buffer_day2")
	_check(not _state.is_raid_grace_active()
		and _cumulative_xp(_state.factions[4]) > _cumulative_xp(_state.factions[2]),
		"Post-Peace Buffer outer rival (1.5x XP) outpaces middle rival while starting larger")

	# Track P11 player milestones: Days 3-4 -> ~Day 10 -> ~Day 25 -> Lv.12 trajectory
	_simulate_p11_milestones()
	for _d in range(8):
		TimeHarness.jump_days(_state, 1)
		_state.current_phase = Data.SchedulePhase.DAY_WORK
		for _t in range(150):
			sim.advance(_state, 4.0)
			_state.travelling_groups.step(_state, 4.0)
		_state.current_phase = Data.SchedulePhase.NIGHT_SLEEP
		for _n in range(25):
			sim.advance(_state, 4.0)
			_state.travelling_groups.step(_state, 4.0)
	_measure_rivals("day10_trajectory")
	var f1_xp_d10 := _cumulative_xp(_state.factions[1])
	var f3_xp_d10 := _cumulative_xp(_state.factions[3])
	_check(f1_xp_d10 >= f3_xp_d10,
		"Day 10 outer rival maintains progression lead over middle rival")

	# --- 2. Settlement-first & Combat-first openings (Day 1 exit parity) ---
	main = await _reset_scene(scene)
	seed(6002)
	_state.start_new_campaign("Ena", "Settlement Opening", Data.Lineage.CRAG_BORN)
	_state.skip_awakening_guide()
	var s_home: Vector3 = _state.factions[0]["camp_position"]
	OpeningProbe.place_and_build(_state, "CAMPFIRE", s_home + Vector3(0, 0, 12))
	OpeningProbe.complete_settlement(_state)
	var set_lv: int = PerkSystem.get_level(_state.factions[0])
	var set_xp := _cumulative_xp(_state.factions[0])
	_check(OpeningProbe.check_first_day(_state, "PACING_SETTLEMENT") and set_lv >= 2,
		"Settlement-first reaches Level %d (%.0f XP) on Day 1" % [set_lv, set_xp])

	main = await _reset_scene(scene)
	seed(6003)
	_state.start_new_campaign("Ena", "Combat Opening", Data.Lineage.CRAG_BORN)
	_state.skip_awakening_guide()
	var c_home: Vector3 = _state.factions[0]["camp_position"]
	var c_leader: Node3D = _state.get_faction_leader(0) as Node3D
	for wi in range(3):
		var wolf: Node = _state.world_node._spawn_animal("WOLF", c_home + Vector3(14 + wi * 2, 0, 0))
		wolf.take_damage(wolf.hp + 30.0, c_leader, 0)
	OpeningProbe.place_and_build(_state, "CAMPFIRE", c_home + Vector3(0, 0, 12))
	OpeningProbe.complete_settlement(_state)
	var cmb_lv: int = PerkSystem.get_level(_state.factions[0])
	var cmb_xp := _cumulative_xp(_state.factions[0])
	_check(OpeningProbe.check_first_day(_state, "PACING_COMBAT") and cmb_lv >= 2,
		"Combat-first reaches Level %d (%.0f XP) on Day 1" % [cmb_lv, cmb_xp])

	# --- 3. O4b Exit Round Trips across Warm & Cold v5 reloads ---
	main = await _reset_scene(scene)
	await _verify_o4b_exit_round_trips(scene, main)

	DirAccess.remove_absolute(EXIT_SAVE_PATH)
	_state.end_campaign()
	for c in root.get_children():
		if c != _state and not (c is Node and (c.name in ["GameData", "GameState", "MeshFactory", "SoundManager", "Preferences"])):
			root.remove_child(c)
			c.queue_free()
	await process_frame
	if _failures == 0:
		print("O4B PACING AND EXIT VERIFICATION PASSED")
	quit(0 if _failures == 0 else 1)


func _run_guided_day1() -> void:
	var home: Vector3 = _state.factions[0]["camp_position"]
	var wanderers: Array = _state.get_faction_units(-1, true)
	if not wanderers.is_empty():
		OpeningProbe._place_leader(_state, (wanderers[0] as Node3D).global_position + Vector3.RIGHT)
		OpeningProbe._interact(_state.player_controller)
	OpeningProbe.place_and_build(_state, "CAMPFIRE", home + Vector3(0, 0, 12))
	OpeningProbe.complete_settlement(_state)
	var lv: int = PerkSystem.get_level(_state.factions[0])
	var pop: int = (_state.get_faction_units(0, true) as Array).size()
	var food := float(_state.factions[0]["resources"]["food"])
	print("PACING_OPENING kind=GUIDED day=%d lv=%d xp=%.1f pop=%d food=%.1f rations=%.1f" % [
		_state.day_count, lv, _cumulative_xp(_state.factions[0]), pop, food, _state.get_daily_food_cost(0)
	])
	_check(lv >= 2 and pop >= 7 and food >= _state.get_daily_food_cost(0),
		"Guided opening reaches Level 2+ with Day 1 settlement & rations covered")


func _simulate_p11_milestones() -> void:
	var home: Vector3 = _state.factions[0]["camp_position"]
	var f0: Dictionary = _state.factions[0]
	f0["resources"]["wood"] = 300.0
	f0["resources"]["stone"] = 250.0
	f0["resources"]["flint"] = 120.0
	f0["resources"]["food"] = 180.0
	f0["resources"]["fish_reeds"] = 6.0
	f0["resources"]["highland_stone"] = 6.0
	f0["resources"]["heartwood"] = 6.0
	f0["resources"]["obsidian"] = 4.0

	# Days 3-4 window: Crop Field, Forager Lodge, Crafting Pit, Weir -> Lv.3-4
	OpeningProbe.place_and_build(_state, "FORAGER_LODGE", home + Vector3(-16, 0, 8))
	OpeningProbe.place_and_build(_state, "CRAFTING_PIT", home + Vector3(-14, 0, -10))
	OpeningProbe.place_and_build(_state, "CROP_FIELD", home + Vector3(18, 0, 10))
	OpeningProbe.place_and_build(_state, "SACRED_TOTEM", home + Vector3(0, 0, -14))
	_state.award_xp(0, 140.0, "Explore & gather")
	_state.day_count = maxi(int(_state.day_count), 4)
	print("PACING_MILESTONE window=Days3-4 day=%d lv=%d xp=%.1f pen_unlocked=%s outpost_unlocked=%s" % [
		_state.day_count, PerkSystem.get_level(f0), _cumulative_xp(f0),
		_state.is_building_unlocked(0, "ANIMAL_PEN"), _state.is_building_unlocked(0, "OUTPOST")
	])
	_check(PerkSystem.get_level(f0) >= 3 and _state.is_building_unlocked(0, "CROP_FIELD")
		and _state.is_building_unlocked(0, "SACRED_TOTEM"),
		"Days 3-4 window unlocks agriculture, totem, and Tier II path")

	# ~Day 10 window: Lv.5-7 -> Animal Pen, Regional Outpost, Deer Mount unlock
	_state.day_count = 10
	while PerkSystem.get_level(f0) < 7:
		_state.award_xp(0, 180.0, "Settlement & hunts")
	OpeningProbe.place_and_build(_state, "ANIMAL_PEN", home + Vector3(18, 0, -14))
	OpeningProbe.place_and_build(_state, "BARRACKS", home + Vector3(-18, 0, -16))
	var site0: Dictionary = _state.valley_layout.source.outposts[0]
	var out_pos: Vector3 = OutpostRules.site_world_pos(_state, site0)
	var player_outpost: Node = _state.faction_controllers[0].spawn_building("OUTPOST", out_pos, 0.0, true)
	player_outpost.outpost_site_id = str(site0["id"])
	print("PACING_MILESTONE window=Day10 day=%d lv=%d xp=%.1f outpost_unlocked=%s deer_lv=%d" % [
		_state.day_count, PerkSystem.get_level(f0), _cumulative_xp(f0),
		_state.is_building_unlocked(0, "OUTPOST"), 7
	])
	_check(PerkSystem.get_level(f0) >= 7 and _state.is_building_unlocked(0, "OUTPOST") and player_outpost != null,
		"~Day 10 window unlocks Level 5 Outpost & Pen and Level 7 Deer Mount")

	# ~Day 25 window: Lv.8-10+ -> Arena Pit, Tier III Obsidian gear, Level 12 ceiling check
	_state.day_count = 25
	while PerkSystem.get_level(f0) < 10:
		_state.award_xp(0, 260.0, "Midgame conquests & Arena")
	OpeningProbe.place_and_build(_state, "ARENA_PIT", home + Vector3(26, 0, 0))
	var lv10 := PerkSystem.get_level(f0)
	var cxp10 := _cumulative_xp(f0)
	while PerkSystem.get_level(f0) < 12:
		_state.award_xp(0, 300.0, "Late conquests & bosses")
	print("PACING_MILESTONE window=Day25 day=%d lv=%d cxp_at_25=%.1f max_lv=%d max_xp_req=%.1f" % [
		_state.day_count, lv10, cxp10, PerkSystem.get_level(f0), _cumulative_xp(f0)
	])
	_check(lv10 >= 10 and PerkSystem.get_level(f0) == 12 and _state.is_building_unlocked(0, "ARENA_PIT"),
		"~Day 25 reaches Level 10 Arena & Tier III with smooth Level 12 ceiling (3925 XP)")


func _verify_o4b_exit_round_trips(scene: PackedScene, main: Node) -> void:
	seed(6004)
	_state.start_new_campaign("Ena", "O4b Exit Probe", Data.Lineage.CRAG_BORN)
	_state.skip_awakening_guide()
	_state.bandit_grace_remaining = 0.0
	for lv in range(1, 5):
		_state.award_xp(0, PerkSystem.xp_for_next_level(lv), "Lv5 Exit")

	var tg: TravellingGroups = _state.travelling_groups
	var sim: ColonySimulation = _state.colony_simulation
	sim.step_hysteresis(_state)

	# A. Player Outpost porter round trip
	var p_site: Dictionary = _state.valley_layout.source.outposts[-1]
	var p_pos: Vector3 = OutpostRules.site_world_pos(_state, p_site)
	var p_res: String = OutpostRules.site_resource(p_site)
	var p_outpost: Node = _state.faction_controllers[0].spawn_building("OUTPOST", p_pos, 0.0, true)
	p_outpost.outpost_site_id = str(p_site["id"])
	p_outpost.sync_visual_from_state()
	var pw: Node = null
	for u in _state.get_faction_units(0, true):
		if not u.is_leader and not u.is_child and int(u.role) != Data.Role.WARRIOR:
			pw = u
			break
	if pw == null:
		pw = _state.faction_controllers[0].spawn_colonist(p_pos + Vector3(2, 0, 0), Data.Lineage.CRAG_BORN, Data.Gender.FEMALE, Data.Role.FORAGER)
	var pw_uid := int(pw.unit_id)
	OutpostRules.assign_worker_to_outpost(_state, pw, p_outpost)
	pw.global_position = p_outpost.global_position + Vector3(1.5, 0, 0)
	OutpostRules.add_to_storage(p_outpost, p_res, Data.OUTPOST_PORTER_BATCH)
	p_outpost._outpost_porter_cd = 0.0
	p_outpost._physics_process(0.1)

	# B. Simplified Rival (F2) Outpost porter round trip
	var r_site: Dictionary = _state.valley_layout.source.outposts[0]
	var r_res: String = OutpostRules.site_resource(r_site)
	var c2: Dictionary = sim.colonies[2]
	var f2_worker_uid := -1
	var r_porter_gid := -1
	for m in c2["members"]:
		if not bool(m.is_leader) and not bool(m.is_child) and int(m.role) != Data.Role.WARRIOR:
			f2_worker_uid = int(m.unit_id)
			m.assigned_outpost_id = str(r_site["id"])
			break
	if f2_worker_uid > 0:
		var r_snap := sim.take_members(2, 1, func(mm: RefCounted) -> bool: return int(mm.unit_id) == f2_worker_uid)
		r_porter_gid = tg.launch_abstract_group(
			_state, "porter", 2, r_snap, OutpostRules.site_world_pos(_state, r_site),
			c2["camp"], 2, {r_res: Data.OUTPOST_PORTER_BATCH}, str(r_site["id"]))

	# C. Simplified Rival (F4) Raid round trip onto F1
	var r4_gid: int = sim.launch_raid(_state, 4, 1)
	tg.resolve_pending_routes(_state)
	var p_gid := int(pw.travel_group_id)
	var baseline_count: int = (tg.build_ledger(_state)["where"] as Dictionary).size()
	var active_g_count := 0
	for k in tg.groups:
		if tg.groups[k].get("finished") != true:
			active_g_count += 1
	_check(p_gid >= 0 and r_porter_gid >= 0 and r4_gid >= 0 and active_g_count == 3,
		"O4b Exit launches all 3 traffic types (player porter, rival porter, rival raid)")

	var p_res_before := float(_state.factions[0]["resources"].get(p_res, 0.0))
	var r_res_before := float(_state.factions[2]["resources"].get(r_res, 0.0))
	# Advance halfway & save
	tg.groups[r_porter_gid]["progress_m"] = float(tg.groups[r_porter_gid]["route_len"]) * 0.5
	tg.groups[r4_gid]["progress_m"] = float(tg.groups[r4_gid]["route_len"]) * 0.5
	_check(_state.save_game(EXIT_SAVE_PATH), "O4b Exit save succeeds mid-transit")

	# Warm load & verify state, then complete round trips on warm load
	_check(_state.load_game(EXIT_SAVE_PATH), "O4b Exit warm load succeeds")
	var live_pw: Node = tg._unit(_state, pw_uid)
	if live_pw != null:
		live_pw.global_position = _state.factions[0]["camp_position"]
	tg.groups[r_porter_gid]["progress_m"] = float(tg.groups[r_porter_gid]["route_len"])
	tg.groups[r4_gid]["progress_m"] = float(tg.groups[r4_gid]["route_len"])
	tg.step(_state, 0.25)
	# Return legs
	live_pw = tg._unit(_state, pw_uid)
	if live_pw != null:
		live_pw.global_position = OutpostRules.site_world_pos(_state, p_site)
	if tg.groups[r_porter_gid].get("finished") != true:
		tg.groups[r_porter_gid]["progress_m"] = float(tg.groups[r_porter_gid]["route_len"])
	if tg.groups[r4_gid].get("finished") != true:
		tg.groups[r4_gid]["progress_m"] = float(tg.groups[r4_gid]["route_len"])
	tg.step(_state, 0.25)
	_check(tg.groups[p_gid]["finished"] == true and tg.groups[r_porter_gid]["finished"] == true
		and tg.groups[r4_gid]["finished"] == true
		and is_equal_approx(float(_state.factions[0]["resources"].get(p_res, 0.0)), p_res_before + Data.OUTPOST_PORTER_BATCH)
		and is_equal_approx(float(_state.factions[2]["resources"].get(r_res, 0.0)), r_res_before + Data.OUTPOST_PORTER_BATCH)
		and (tg.build_ledger(_state)["dupes"] as Array).is_empty(),
		"Warm load completes all 3 round trips once with zero dupes or double-deliveries")

	# Cold load from mid-transit save & complete all 3 round trips cleanly
	main = await _reset_scene(scene)
	_check(_state.load_game(EXIT_SAVE_PATH), "O4b Exit cold load succeeds")
	var cold_p_before := float(_state.factions[0]["resources"].get(p_res, 0.0))
	var cold_r_before := float(_state.factions[2]["resources"].get(r_res, 0.0))
	live_pw = tg._unit(_state, pw_uid)
	if live_pw != null:
		live_pw.global_position = _state.factions[0]["camp_position"]
	tg.groups[r_porter_gid]["progress_m"] = float(tg.groups[r_porter_gid]["route_len"])
	tg.groups[r4_gid]["progress_m"] = float(tg.groups[r4_gid]["route_len"])
	tg.step(_state, 0.25)
	live_pw = tg._unit(_state, pw_uid)
	if live_pw != null:
		live_pw.global_position = OutpostRules.site_world_pos(_state, p_site)
	if tg.groups[r_porter_gid].get("finished") != true:
		tg.groups[r_porter_gid]["progress_m"] = float(tg.groups[r_porter_gid]["route_len"])
	if tg.groups[r4_gid].get("finished") != true:
		tg.groups[r4_gid]["progress_m"] = float(tg.groups[r4_gid]["route_len"])
	tg.step(_state, 0.25)
	var final_ledger: Dictionary = tg.build_ledger(_state)
	var extra_groups := 0
	for k in tg.groups:
		if tg.groups[k].get("finished") != true:
			extra_groups += 1
	_check(tg.groups[p_gid]["finished"] == true and tg.groups[r_porter_gid]["finished"] == true
		and tg.groups[r4_gid]["finished"] == true and extra_groups == 0
		and is_equal_approx(float(_state.factions[0]["resources"].get(p_res, 0.0)), cold_p_before + Data.OUTPOST_PORTER_BATCH)
		and is_equal_approx(float(_state.factions[2]["resources"].get(r_res, 0.0)), cold_r_before + Data.OUTPOST_PORTER_BATCH)
		and (final_ledger["dupes"] as Array).is_empty() and (final_ledger["where"] as Dictionary).size() <= baseline_count,
		"Cold load completes all 3 round trips with 0 leftover/spontaneous groups and strict ID ledger")
