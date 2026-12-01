extends SceneTree
## Forward+ verification suite for Phase O14 — The Living Tribe.
## Exercises DailyCycle (6-band schedule, exhaustion gate, 12-step sleep), DailyReport provenance,
## ActivityRegistry slot leases, HousingSystem bed ownership, NPCNeeds/Traits/Animations,
## SocialSystem affinity & bereavement, UnitInspector readout, and v5 save round-trip.

const Layout = preload("res://scripts/core/world_layout.gd")

var DailyCycle
var HousingSystem
var NPCBrain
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


func _place(u: Node3D, pos: Vector3) -> void:
	u.global_position = _state.ground_for_overhaul(pos)
	_state.spatial_index.update_unit(u)


func _run() -> void:
	DailyCycle = load("res://scripts/core/daily_cycle.gd")
	HousingSystem = load("res://scripts/core/housing_system.gd")
	NPCBrain = load("res://scripts/entities/npc_brain.gd")
	_state = root.get_node("GameState")
	_data = root.get_node("GameData")

	var main_scene: PackedScene = load("res://scenes/main.tscn")
	_main = main_scene.instantiate()
	root.add_child(_main)
	await _frames(2)

	_state.start_new_campaign("Enoch", "O14 Tribe", _data.Lineage.CRAG_BORN, Layout.DEFAULT_ID)
	await _frames(4)
	_state.skip_awakening_guide()

	var fc0: Node = _state.faction_controllers[0]
	var leader: Node3D = _state.get_faction_leader(0) as Node3D
	var camp: Vector3 = _state.valley_layout.camp_position(0)
	var fire: Node3D = fc0.spawn_building("CAMPFIRE", camp, 0.0, true) as Node3D
	var hut: Node3D = fc0.spawn_building("SLEEPING_HUT", camp + Vector3(5.5, 0.0, 0.0), 0.0, true) as Node3D
	var craft_pit: Node3D = fc0.spawn_building("CRAFTING_PIT", camp + Vector3(-5.5, 0.0, 0.0), 0.0, true) as Node3D
	_state.factions[0]["is_founded"] = true
	_state.factions[0]["camp_position"] = camp
	_state.factions[0]["level"] = 3
	_state.factions[0]["skill_points"] = 2
	_state.add_resource(0, "food", 60.0, "PRODUCTION")
	_state.add_resource(0, "wood", 40.0, "PRODUCTION")
	_state.add_resource(0, "stone", 30.0, "PRODUCTION")
	_state.add_resource(0, "flint", 20.0, "PRODUCTION")
	_state.add_resource(0, "bone", 10.0, "LOOT")
	await _frames(2)

	# --- 1. O14A: 6-Band Schedule & DailyReport Provenance ---
	_check(DailyCycle.band_for_hour(6.5) == DailyCycle.Band.MORNING_AWAKE, "06:30 maps to MORNING_AWAKE")
	_check(DailyCycle.band_for_hour(12.0) == DailyCycle.Band.WORKDAY, "12:00 maps to WORKDAY")
	_check(DailyCycle.band_for_hour(18.0) == DailyCycle.Band.WIND_DOWN, "18:00 maps to WIND_DOWN")
	_check(DailyCycle.band_for_hour(20.0) == DailyCycle.Band.EVENING_SOCIETY, "20:00 maps to EVENING_SOCIETY")
	_check(DailyCycle.band_for_hour(23.0) == DailyCycle.Band.NIGHT_WATCH, "23:00 maps to NIGHT_WATCH")
	_check(DailyCycle.band_for_hour(12.0, true) == DailyCycle.Band.EXHAUSTED, "is_exhausted forces EXHAUSTED band")

	var prod0: Dictionary = _state.daily_report.get_daily_production(0)
	_check(float(prod0.get("food", 0.0)) >= 60.0 and float(prod0.get("bone", 0.0)) == 0.0,
		"DailyReport tags PRODUCTION separately from LOOT provenance")

	# --- 2. O14A: Exhaustion Enforcement & Physical [E] Sleep Rollover ---
	DailyCycle.advance_awake_clock(_state, 20.5)
	_check(_state.is_exhausted == true, "20+ hours awake triggers is_exhausted")
	var xp_before: float = float(_state.factions[0]["xp"])
	_state.award_xp(0, 25.0, "Test")
	_check(is_equal_approx(float(_state.factions[0]["xp"]), xp_before), "Exhausted player cannot gain XP")
	_check(not _state.unlock_perk(0, "STONE_CRAFT", true), "Exhausted player cannot unlock perks")
	_check(_state.hire_nomad_villager(0) == null, "Exhausted player cannot hire nomad villagers")
	_check(not fc0.queue_craft("SPEAR"), "Exhausted player cannot queue crafting")
	_check(not fc0.upgrade_stone_age_tier(), "Exhausted player cannot upgrade tech tier")

	# Direct [E] harvest blocked while exhausted, then physical [E] sleep at hut succeeds
	var bp: Node3D = fc0.spawn_building("STORAGE_PIT", camp + Vector3(0.0, 0.0, 6.0), 0.0, false) as Node3D
	var bp_before: float = float(bp.build_progress)
	_place(leader, bp.global_position + Vector3(0.8, 0.0, 0.0))
	_state.player_controller._try_interact_or_harvest()
	_check(is_equal_approx(float(bp.build_progress), bp_before), "Exhausted Chieftain cannot manually assist blueprints")
	bp.queue_free()
	await _frames(1)

	# Give a worker carried cargo to confirm cargo preservation on sleep
	var u1: Node3D = fc0.spawn_colonist(camp + Vector3(2.0, 0.0, 2.0), _data.Lineage.CRAG_BORN, _data.Gender.MALE, _data.Role.LUMBERJACK) as Node3D
	var u2: Node3D = fc0.spawn_colonist(camp + Vector3(-2.0, 0.0, 2.0), _data.Lineage.STALKER, _data.Gender.FEMALE, _data.Role.FORAGER) as Node3D
	u1._carry_type = "wood"
	u1._carry_amount = 7.0
	u1.energy = 30.0
	var wood_pre_sleep: float = float(_state.factions[0]["resources"]["wood"])
	var day_pre_sleep: int = int(_state.day_count)

	_state.time_of_day = 21.0
	_place(leader, hut.global_position + Vector3(1.5, 0.0, 0.0))
	_state.player_controller._try_interact_or_harvest()
	_check(not _state.is_exhausted and is_equal_approx(_state.time_of_day, 6.0) and int(_state.day_count) == day_pre_sleep + 1,
		"Physical [E] sleep at Sleeping Hut advances to Dawn (06:00) of Day %d and clears exhaustion" % (day_pre_sleep + 1))
	_check(float(_state.factions[0]["resources"]["wood"]) >= wood_pre_sleep + 6.9 and u1._carry_amount == 0.0,
		"Sleep transition preserves carried worker cargo cleanly")
	_check(float(u1.energy) >= 80.0 and not _state.daily_report.latest_report.is_empty(),
		"Sleep transition restores unit energy and finalizes Daily Tribal Report")

	# Verify post-midnight (02:00) sleep does NOT double-settle or skip a day
	_state.time_of_day = 2.0
	_state.is_exhausted = true
	var day_at_2am: int = int(_state.day_count)
	var settled_at_2am: int = int(_state.last_settled_day)
	var sleep_2am: Dictionary = _state.sleep_until_dawn()
	_check(bool(sleep_2am.get("ok", false)) and int(_state.day_count) == day_at_2am and int(_state.last_settled_day) == settled_at_2am,
		"02:00 post-midnight sleep wakes at 06:00 same day without double-charging rations or skipping a day")

	# --- 3. O14B: ActivityRegistry Slot Leases, Caps, TTL Expiry & Safe Releases ---
	var reg = _state.activity_registry
	var s1: int = reg.reserve(u1.unit_id, "HEARTH_SEAT", fire, 2.0, 2)
	var s2: int = reg.reserve(u2.unit_id, "HEARTH_SEAT", fire, 2.0, 2)
	var s3: int = reg.reserve(leader.unit_id, "HEARTH_SEAT", fire, 2.0, 2)
	_check(s1 >= 0 and s2 >= 0 and s1 != s2 and s3 == -1,
		"ActivityRegistry assigns distinct slots up to capacity and rejects overflow")
	reg.tick(2.5)
	_check(reg.active_lease_count() == 0, "ActivityRegistry TTL expiry releases stale leases automatically")
	reg.reserve(u1.unit_id, "CRAFTING_PIT", craft_pit, 30.0)
	u1.set_role_and_class(_data.Role.STONEKNAPPER)
	_check(reg.unit_slot(u1.unit_id) == -1, "Role change immediately releases active ActivityRegistry lease")
	reg.reserve(u2.unit_id, "CRAFTING_PIT", craft_pit, 30.0)
	craft_pit.take_damage(9999.0, 1)
	_check(reg.unit_slot(u2.unit_id) == -1, "Building destruction releases all ActivityRegistry leases targeting it")

	# --- 4. O14C: Traits, Needs, Occupational Work & Off-Duty Relaxation Poses ---
	_check(not u1.personality_traits.is_empty() and u1.personality_traits == NPCBrain.generate_traits(_state.campaign_seed, u1.unit_id),
		"Personality traits are deterministic per (campaign_seed, unit_id)")
	var h0: float = float(u1.hunger)
	NPCBrain.tick_needs(u1, 10.0, true, false, false)
	_check(float(u1.hunger) < h0, "Dynamic hunger ticks during physics simulation")

	# Verify occupational work pose and off-duty relaxation pose on SkinnedTribesmanTrial
	u1._is_working_this_frame = true
	u1._work_activity = 1 # GATHER (STONEKNAPPER -> WORK_MINE)
	u1.velocity = Vector3.ZERO
	u1._update_procedural_animation(0.016)
	_check(u1._skinned_trial != null and u1._skinned_trial.last_living_pose == "WORK_MINE",
		"SkinnedTribesmanTrial applies occupational WORK_MINE bone pose for Stoneknapper")
	u1._is_working_this_frame = false
	u1.relax_activity = "RELAX_SIT"
	u1._update_procedural_animation(0.016)
	_check(u1._skinned_trial.last_living_pose == "RELAX_SIT",
		"SkinnedTribesmanTrial applies off-duty RELAX_SIT seated bone pose")

	# --- 5. O14D: HousingSystem Bed Slots, SocialSystem Affinity/Bereavement & Inspector ---
	_check(HousingSystem.assign_bed(_state, u1) and HousingSystem.assign_bed(_state, u2),
		"HousingSystem assigns explicit Sleeping Hut bed slots")
	_check(u1.bed_slot_index != u2.bed_slot_index and not HousingSystem.is_homeless(_state, u1),
		"Distinct residents receive distinct bed indices in the same Sleeping Hut")

	var tier_friend: String = _state.social_system.modify_affinity(_state, u1.unit_id, u2.unit_id, 38.0, u1.unit_name, u2.unit_name)
	_check(tier_friend == "FRIEND", "SocialSystem promotes affinity >= 30 to FRIEND tier")
	_state.hud_controller.inspect_unit(u1)
	await _frames(2)
	var insp_txt: String = str(_state.hud_controller._inspector_panel._insp_stats_lbl.text)
	_check("Traits:" in insp_txt and "Needs:" in insp_txt and "Bonds:" in insp_txt,
		"UnitInspector renders Traits, Needs, and Social Bonds cleanly")

	# Destroy Sleeping Hut -> displaces occupants cleanly
	hut.take_damage(9999.0, 1)
	_check(HousingSystem.is_homeless(_state, u1), "Destroying Sleeping Hut marks displaced resident homeless")

	# --- 6. Save v5 Warm Round-Trip of O14 State ---
	var u1_id: int = int(u1.unit_id)
	var u2_id: int = int(u2.unit_id)
	u1.add_history("Built the hearth")
	u1.hunger = 62.5
	u1.energy = 44.0
	u1.social = 81.5
	var save_path := "user://verify_o14_living_tribe.json"
	_check(_state.save_game(save_path), "Saved v5 snapshot with O14 fields")
	_check(_state.load_game(save_path), "Loaded v5 snapshot with O14 fields")
	await _frames(3)
	var restored_u1: Node = null
	var restored_u2: Node = null
	for ru in _state.get_faction_units(0, true):
		if int(ru.unit_id) == u1_id:
			restored_u1 = ru
		elif int(ru.unit_id) == u2_id:
			restored_u2 = ru
	_check(restored_u1 != null and absf(float(restored_u1.hunger) - 62.5) < 0.2 and absf(float(restored_u1.energy) - 44.0) < 0.2,
		"v5 save/load restores dynamic unit needs")
	_check(restored_u1 != null and not restored_u1.personal_history.is_empty(),
		"v5 save/load restores unit personal history")
	var rel_after: Dictionary = _state.social_system.get_record(u1_id, u2_id)
	_check(str(rel_after.get("tier", "")) == "FRIEND", "v5 save/load restores sparse SocialSystem relationships")
	_check(not _state.daily_report.latest_report.is_empty(), "v5 save/load restores DailyReport history")

	# Bereavement morale hit on friend death
	var u1_morale_before: float = float(restored_u1.morale)
	restored_u2._die(null, 1)
	_check(float(restored_u1.morale) < u1_morale_before, "Friend death inflicts bereavement morale loss on surviving friend")

	if _failed:
		push_error("LIVING TRIBE VERIFICATION FAILED")
		quit(1)
		return
	print("ALL %d LIVING TRIBE CHECKS PASSED" % _checks)
	quit(0)
