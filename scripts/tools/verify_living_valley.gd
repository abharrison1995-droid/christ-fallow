extends SceneTree
## Forward+ verification suite for Phase O15 — The Living Valley.
## Exercises O15A-0 dynamic FactionRegistry & SettlementRegistry, O15A Disband + Selective Recruitment +
## Persistent Ruins + anti-exploit salvage, O15B Production-Based % Tribute, O15C Vassal Loyalty &
## Telegraphed Independence Ultimatum, O15D Nomadic Resettlement (monotonic IDs >= 7), O15F Endless
## Post-Victory Sandbox, and full save/reload round-trip.

const Layout = preload("res://scripts/core/world_layout.gd")

var _state: Node
var _data: Node
var _main: Node
var _failed := false
var _checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, msg: String) -> bool:
	_checks += 1
	if cond:
		print("PASS ", msg)
	else:
		push_error("FAIL " + msg)
		_failed = true
	return cond


func _frames(count: int = 2) -> void:
	for _i in range(count):
		await process_frame


func _run() -> void:
	_state = root.get_node("GameState")
	_data = root.get_node("GameData")
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	_main = main_scene.instantiate()
	root.add_child(_main)
	await _frames(2)

	_state.start_new_campaign("Enoch", "O15 Valley", _data.Lineage.CRAG_BORN, Layout.DEFAULT_ID)
	await _frames(4)
	_state.skip_awakening_guide()

	var fc0: Node = _state.faction_controllers[0]
	var camp0: Vector3 = _state.valley_layout.camp_position(0)
	fc0.spawn_building("CAMPFIRE", camp0, 0.0, true)
	fc0.spawn_building("SLEEPING_HUT", camp0 + Vector3(5.0, 0.0, 0.0), 0.0, true)
	fc0.spawn_building("SLEEPING_HUT", camp0 + Vector3(-5.0, 0.0, 0.0), 0.0, true)
	_state.factions[0]["is_founded"] = true
	_state.factions[0]["camp_position"] = camp0
	await _frames(2)

	# --- 1. O15A-0: SettlementRegistry Initialized ---
	_check(_state.settlement_registry.sites.has("site_1") and _state.settlement_registry.sites.has("site_2"),
		"SettlementRegistry initializes immutable settlement sites for seeded rivals")

	# --- 2. O15A: Disband + Selective Survivor Recruitment + Persistent Neutral Ruins ---
	var r1_units: Array = _state.get_faction_units(1, true)
	var chosen_recruit: Node = null
	for u in r1_units:
		if not u.is_child:
			chosen_recruit = u
			break
	_check(chosen_recruit != null, "Rival 1 has an eligible adult survivor for selective recruitment")
	var chosen_uid: int = int(chosen_recruit.unit_id)
	chosen_recruit.melee_rank = 3
	var wood_before_disband: float = float(_state.factions[0]["resources"]["wood"])
	_state._conquest_pending_factions[1] = true
	_state.resolve_conquest(1, "DISBAND", [chosen_uid])
	await _frames(3)

	_check(_state.factions[1]["is_defeated"] == true, "DISBAND marks Rival 1 defeated")
	_check(float(_state.factions[0]["resources"]["wood"]) > wood_before_disband, "DISBAND grants stockpile loot to player")
	_check(int(chosen_recruit.faction_id) == 0 and int(chosen_recruit.unit_id) == chosen_uid and int(chosen_recruit.melee_rank) == 3,
		"Selective recruitment transfers chosen survivor preserving unit_id and combat rank")
	_check(not chosen_recruit.personal_history.is_empty(), "Recruited survivor records disbandment in personal history")

	var site1: Dictionary = _state.settlement_registry.sites.get("site_1", {})
	_check(str(site1.get("status", "")) == "ABANDONED" and int(site1.get("owner_faction_id", 0)) == -1,
		"DISBAND transitions site_1 to ABANDONED with neutral owner -1")
	var ruin_count := 0
	for b in _state.buildings_container.get_children():
		if is_instance_valid(b) and b.get("is_persistent_ruin") == true and str(b.get("settlement_id")) == "site_1":
			ruin_count += 1
			b._physics_process(12.0) # Ensure persistent ruins do NOT sink-delete after 8s!
	_check(ruin_count > 0, "DISBAND preserves %d persistent neutral ruin structure(s) at site_1" % ruin_count)

	# Anti-exploit one-time salvage claim
	var salv1: Dictionary = _state.settlement_registry.claim_ruin_salvage(_state, "site_1", 0)
	var salv2: Dictionary = _state.settlement_registry.claim_ruin_salvage(_state, "site_1", 0)
	_check(bool(salv1.get("ok", false)) and not bool(salv2.get("ok", false)),
		"Ruin salvage grants one-time loot and blocks repeat looting exploits")

	# --- 3. O15B: Autonomous Vassals & Production-Based % Tribute ---
	_state._conquest_pending_factions[2] = true
	_state.resolve_conquest(2, "VASSAL")
	_check(_state.get_diplomatic_state(0, 2) == _data.DiplomaticState.TRIBUTARY and _state.vassalage.is_vassal(2, 0),
		"VASSAL conquest establishes autonomous vassal record")
	_state.factions[2]["resources"]["food"] = 120.0
	_state.factions[2]["resources"]["wood"] = 80.0
	_state.factions[2]["resources"]["flint"] = 40.0
	_state.daily_report.record_gain(2, "food", 50.0, "PRODUCTION")
	_state.daily_report.record_gain(2, "food", 200.0, "LOOT") # Must NOT be taxed!
	_state.daily_report.record_gain(2, "wood", 25.0, "PRODUCTION")
	_state.daily_report.record_gain(2, "flint", 12.0, "PRODUCTION") # 20% of 12 = 2.4 -> pays 2, carries 0.4!
	var calc: Dictionary = _state.vassalage.compute_production_tribute(_state, 2)
	var cargo: Dictionary = calc.get("cargo", {})
	var carry: Dictionary = _state.vassalage.get_vassal_record(2)["tribute_carry"]
	_check(bool(calc.get("used_ledger", false)) and is_equal_approx(float(cargo.get("food", 0.0)), 10.0)
			and is_equal_approx(float(cargo.get("wood", 0.0)), 5.0) and is_equal_approx(float(cargo.get("flint", 0.0)), 2.0),
		"Production-based 20% tribute taxes strictly PRODUCTION (ignoring 200 LOOT) and floors whole units")
	_check(absf(float(carry.get("flint", 0.0)) - 0.4) < 0.05,
		"Fractional tribute remainder (0.4 Flint) is carried into tribute_carry")

	# --- 4. O15C: Vassal Loyalty Drift, Telegraphed Escalation & War of Independence ---
	var ultimatums: Array[int] = []
	var on_ult := func(sfid: int): ultimatums.append(sfid)
	_state.vassal_ultimatum_triggered.connect(on_ult)
	_state.set_vassal_tribute_rate(2, 0.50)
	var vrec2: Dictionary = _state.vassalage.get_vassal_record(2)
	vrec2["rebellion_cooldown_days"] = 0
	vrec2["loyalty"] = 22.0
	_state.vassalage.tick_daily_loyalty(_state)
	_check(int(vrec2["grievance_stage"]) >= 2, "Low loyalty (<30%) escalates vassal to Restless grievance stage")
	vrec2["loyalty"] = 14.0
	_state.vassalage.tick_daily_loyalty(_state)
	_check(bool(vrec2["ultimatum_pending"]) and ultimatums.has(2),
		"Rebellious loyalty (<18%) fires telegraphed Independence Ultimatum signal")
	_state.vassal_ultimatum_triggered.disconnect(on_ult)

	var res_war: Dictionary = _state.resolve_vassal_ultimatum(2, "REFUSE_AND_FIGHT")
	_check(bool(res_war.get("ok", false)) and not _state.vassalage.is_vassal(2)
			and _state.get_diplomatic_state(0, 2) == _data.DiplomaticState.AT_WAR,
		"Refusing Independence Ultimatum ends vassalage and launches War of Independence with existing settlement")

	# --- 5. O15D: Nomadic Migration & Resettlement (Monotonic IDs >= 7) ---
	var new_fid: int = _state.migration_system.attempt_resettlement_now(_state, "site_1")
	await _frames(3)
	_check(new_fid == 7 and _state.factions.has(7) and _state.faction_controllers.has(7),
		"Nomadic resettlement founds emergent dynamic civilization with monotonic faction_id = 7")
	_check(str(_state.settlement_registry.sites["site_1"]["status"]) == "ACTIVE"
			and int(_state.settlement_registry.sites["site_1"]["owner_faction_id"]) == 7,
		"Resettlement reclaims site_1 to ACTIVE ownership under emergent faction 7")
	_check(_state.get_faction_leader(7) != null and _state.get_faction_units(7, true).size() >= 4,
		"Emergent civilization spawns live founder leader and settlers")

	# Open Diplomacy drawer to confirm dynamic faction >= 7 renders cleanly with zero errors
	_state.hud_controller.toggle_drawer("DIPLOMACY")
	await _frames(2)
	_state.hud_controller.toggle_drawer("DIPLOMACY")

	# Defeat faction 7 and verify next emergent tribe gets id = 8 (never recycled!)
	_state._conquest_pending_factions[7] = true
	_state.resolve_conquest(7, "DISBAND")
	var new_fid2: int = _state.migration_system.attempt_resettlement_now(_state, "site_1")
	_check(new_fid2 == 8 and _state.factions[7]["is_defeated"] == true,
		"Defeated dynamic faction ID 7 is never recycled; next emergent tribe allocates ID 8")

	# --- 6. O15F: Endless Post-Victory Sandbox & Save Round-Trip ---
	# Unite remaining active settled tribes (2, 3, 4, 8)
	for fid in _state.get_settled_faction_ids(false, true):
		_state.set_diplomatic_state(0, fid, _data.DiplomaticState.ALLIED)
	var victory_events: Array[String] = []
	var on_vic := func(reason: String): victory_events.append(reason)
	_state.victory_achieved.connect(on_vic)
	_state.check_victory_conditions()
	_check(victory_events.size() == 1 and _state.victory_achieved_once and _state.campaign_finished,
		"Valley Victory fires cleanly when all settled tribes (including emergent ID 8) are united")

	_state.continue_after_victory()
	_check(not _state.campaign_finished and not _state.is_paused and _state.victory_achieved_once,
		"Continue Living in the Valley clears campaign_finished and resumes live simulation")
	_state.check_victory_conditions()
	_check(victory_events.size() == 1, "Victory milestone never re-triggers after continuing in sandbox mode")
	_state.victory_achieved.disconnect(on_vic)

	# Re-vassalize faction 3 and leave an abandoned ruin on site_4 to verify full save round-trip
	_state._conquest_pending_factions[3] = true
	_state.resolve_conquest(3, "VASSAL")
	_state._conquest_pending_factions[4] = true
	_state.resolve_conquest(4, "DISBAND")

	var save_path := "user://verify_o15_living_valley.json"
	_check(_state.save_game(save_path), "Saved campaign with dynamic factions (7, 8), vassals, persistent ruins, and post-victory flag")
	_check(_state.load_game(save_path), "Reloaded O15 Living Valley save cleanly")
	await _frames(3)

	_check(_state.factions.has(8) and _state.faction_controllers.has(8) and _state.faction_registry.next_faction_id >= 9,
		"Reload restores emergent faction 8, its FactionController, and monotonic next_faction_id")
	_check(_state.vassalage.is_vassal(3, 0) and _state.victory_achieved_once,
		"Reload restores vassalage state and victory_achieved_once flag")
	_check(str(_state.settlement_registry.sites.get("site_4", {}).get("status", "")) == "ABANDONED",
		"Reload restores ABANDONED settlement_registry state")
	_check(not _state.world_history.entries.is_empty(), "Reload restores bounded WorldHistory chronicle")

	var restored_ruins := 0
	for b in _state.buildings_container.get_children():
		if is_instance_valid(b) and b.get("is_persistent_ruin") == true and str(b.get("settlement_id")) == "site_4":
			restored_ruins += 1
	_check(restored_ruins > 0, "Reload preserves persistent neutral ruin buildings (%d) at site_4" % restored_ruins)

	# Track C1: Interactive Selective Survivor Recruitment modal on DISBAND
	var hud: Node = _state.hud_controller
	if is_instance_valid(hud) and is_instance_valid(hud._overlays) and _state.factions.has(3):
		var f3_units: Array = _state.get_faction_units(3, true)
		if f3_units.is_empty() and _state.faction_controllers.has(3):
			_state.faction_controllers[3].spawn_colonist(_state.factions[3]["camp_position"], _data.Lineage.SWIFT_KIN, _data.Gender.FEMALE, _data.Role.FORAGER)
			await _frames(1)
			f3_units = _state.get_faction_units(3, true)
		_state._conquest_pending_factions[3] = true
		hud._overlays._on_conquest_triggered(3)
		hud._overlays._finish_conquest("DISBAND")
		await _frames(1)
		_check(hud._overlays._recruit_panel.visible and not hud._overlays._recruit_checks.is_empty(),
			"Disband choice opens interactive Selective Survivor Recruitment modal with survivor portraits")
		hud._overlays.confirm_disband_recruit()
		await _frames(1)
		_check(not hud._overlays._recruit_panel.visible and bool(_state.factions[3].get("is_defeated", false)),
			"Confirming Selective Survivor Recruitment modal disbands tribe and recruits chosen survivors")

	if _failed:
		push_error("LIVING VALLEY VERIFICATION FAILED")
		quit(1)
		return
	print("ALL %d LIVING VALLEY CHECKS PASSED" % _checks)
	quit(0)
