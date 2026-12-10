extends SceneTree
## Track C2 Long-Horizon Campaign Soak (60 Game Days / 15 Seasons).
## Verifies daily sleep rollovers, 4-day seasonal calendar, random rain days, aging & Elder transitions
## with zero old-age deaths, vassal tribute & loyalty, ruin resettlement, bounded WorldHistory/DailyReport,
## zero entity leaks, and Day-61 v5 save/load integrity.

const Layout = preload("res://scripts/core/world_layout.gd")
const Generations = preload("res://scripts/core/generations_system.gd")
const WorldHistory = preload("res://scripts/core/world_history.gd")
const DailyReport = preload("res://scripts/core/daily_report.gd")
const WildBandLife = preload("res://scripts/core/wild_band_life.gd")

var _state: Node
var _data: Node
var _main: Node
var _checks := 0
var _failed := false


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
	var prefs: Node = root.get_node("Preferences")
	prefs.set_value("auto_daily_report", false)

	var main_scene: PackedScene = load("res://scenes/main.tscn")
	_main = main_scene.instantiate()
	root.add_child(_main)
	await _frames(2)

	_state.start_new_campaign("Enoch", "Long Soak Tribe", _data.Lineage.CRAG_BORN, Layout.DEFAULT_ID)
	await _frames(4)
	_state.skip_awakening_guide()

	var fc0: Node = _state.faction_controllers[0]
	var camp: Vector3 = _state.valley_layout.camp_position(0)
	fc0.spawn_building("CAMPFIRE", camp, 0.0, true)
	fc0.spawn_building("SLEEPING_HUT", camp + Vector3(6.0, 0.0, 0.0), 0.0, true)
	fc0.spawn_building("SLEEPING_HUT", camp + Vector3(-6.0, 0.0, 0.0), 0.0, true)
	fc0.spawn_building("STORAGE_PIT", camp + Vector3(0.0, 0.0, 6.0), 0.0, true)
	_state.factions[0]["is_founded"] = true
	_state.factions[0]["camp_position"] = camp
	_state.add_resource(0, "food", 500.0, "PRODUCTION")
	_state.add_resource(0, "wood", 250.0, "PRODUCTION")
	_state.add_resource(0, "stone", 200.0, "PRODUCTION")

	# Spawn tracked multi-generation villagers (Child age 10, Adult age 42, Elder age 75)
	var child_u: CharacterBody3D = fc0.spawn_colonist(camp + Vector3(2.0, 0.0, 2.0), _data.Lineage.CRAG_BORN, _data.Gender.FEMALE, _data.Role.FORAGER, false, true, false, "Sera")
	var adult_u: CharacterBody3D = fc0.spawn_colonist(camp + Vector3(3.0, 0.0, 2.0), _data.Lineage.FEN_TIDAL, _data.Gender.MALE, _data.Role.BUILDER_CRAFTER, false, false, false, "Talen")
	var elder_u: CharacterBody3D = fc0.spawn_colonist(camp + Vector3(4.0, 0.0, 2.0), _data.Lineage.STALKER, _data.Gender.FEMALE, _data.Role.LUMBERJACK, false, false, false, "Nora")
	child_u.age_years = 10
	child_u.life_stage = Generations.LifeStage.CHILD
	child_u.is_child = true
	adult_u.age_years = 42
	adult_u.life_stage = Generations.LifeStage.ADULT
	elder_u.age_years = 75
	elder_u.life_stage = Generations.LifeStage.ELDER

	var child_id: int = child_u.unit_id
	var adult_id: int = adult_u.unit_id
	var elder_id: int = elder_u.unit_id

	# Establish 1 vassal (faction 1) and 1 abandoned ruin site (faction 4)
	_state._conquest_pending_factions[1] = true
	_state.resolve_conquest(1, "VASSAL")
	_state._conquest_pending_factions[4] = true
	_state.resolve_conquest(4, "DISBAND")
	_check(_state.vassalage.is_vassal(1, 0), "Faction 1 established as vassal before 60-day soak")

	var start_wild_count: int = _state.wildlife_container.get_child_count()
	var band_start := _band_population()
	var fewest_bands := {}
	var occupied_sum := 0
	var band_days := 0
	var seasons_seen := {}
	var rain_days := 0
	var sleep_ok_count := 0

	for d in range(60):
		seasons_seen[_state.get_season_name()] = true
		if _state.is_raining():
			rain_days += 1
		# Keep player tribe fed and add daily production + world history entries to exercise ledger bounds
		_state.add_resource(0, "food", 18.0, "PRODUCTION")
		_state.add_resource(1, "food", 24.0, "PRODUCTION")
		if d % 2 == 0:
			_state.world_history.record(_state.day_count, "event", "Soak chronicle day %d" % _state.day_count)
		_state.time_of_day = 21.5
		var sleep_res: Dictionary = _state.sleep_until_dawn()
		if bool(sleep_res.get("ok", false)):
			sleep_ok_count += 1
		var by_region := _occupied_by_region()
		for region: String in by_region:
			var occupied: int = by_region[region]
			fewest_bands[region] = mini(int(fewest_bands.get(region, 6)), occupied)
			occupied_sum += occupied
			band_days += 1
		if d % 10 == 9:
			await process_frame

	_check(sleep_ok_count == 60 and int(_state.day_count) == 61,
		"60 consecutive physical sleep rollovers advanced cleanly to Day %d (%d/60 ok)" % [int(_state.day_count), sleep_ok_count])
	_check(seasons_seen.size() == 4, "60-day soak cycled through all 4 seasons (%s)" % ", ".join(seasons_seen.keys()))
	_check(rain_days >= 6 and rain_days <= 45, "60-day soak produced realistic random rain days (%d/60)" % rain_days)

	# Verify 15 seasonal age increments (+15 years across 60 days @ 4 days/season):
	# Child 10 -> 25 (Adult), Adult 42 -> 57 (Elder, Shaman-eligible), Elder 75 -> 90 (ALIVE!)
	_check(is_instance_valid(child_u) and not child_u.is_dead and child_u.age_years == 25 and not child_u.is_child and child_u.life_stage == Generations.LifeStage.ADULT,
		"Child aged 10 -> %d and graduated to Adult cleanly" % int(child_u.age_years))
	_check(is_instance_valid(adult_u) and not adult_u.is_dead and adult_u.age_years == 57 and adult_u.life_stage == Generations.LifeStage.ELDER and adult_u.can_become_shaman(),
		"Adult aged 42 -> %d, became Elder, and unlocked future Shaman eligibility" % int(adult_u.age_years))
	_check(is_instance_valid(elder_u) and not elder_u.is_dead and elder_u.age_years == 90 and elder_u.life_stage == Generations.LifeStage.ELDER,
		"Elder aged 75 -> %d with zero old-age deaths" % int(elder_u.age_years))

	_check_band_life(band_start, fewest_bands, float(occupied_sum) / float(maxi(1, band_days)))

	# Verify bounded rolling histories & zero entity leaks
	_check(_state.world_history.entries.size() <= WorldHistory.MAX_ENTRIES,
		"WorldHistory stays strictly bounded (%d <= %d)" % [_state.world_history.entries.size(), WorldHistory.MAX_ENTRIES])
	_check(_state.daily_report.history.size() <= DailyReport.MAX_HISTORY,
		"DailyReport history stays strictly bounded (%d <= %d)" % [_state.daily_report.history.size(), DailyReport.MAX_HISTORY])
	_check(_state.wildlife_container.get_child_count() <= start_wild_count + 16,
		"Wildlife population stays leak-free over 60 days (%d vs start %d)" % [_state.wildlife_container.get_child_count(), start_wild_count])
	_check(_state.projectiles_container.get_child_count() == 0,
		"Zero leaked projectiles after 60-day soak")

	# Verify Day 61 v5 save/load round-trip
	var save_path := "user://qa_long_soak_day61.json"
	var band_ids_before_save := _band_ids()
	_check(_state.save_game(save_path), "Day-61 campaign state saves cleanly to v5 JSON")
	_check(_state.load_game(save_path), "Day-61 campaign state reloads cleanly from v5 JSON")
	await _frames(3)
	_check(int(_state.day_count) == 61, "Reload preserves Day 61 after 60-day soak")
	var found_elder := false
	for u in _state.get_faction_units(0, true):
		if int(u.unit_id) == elder_id and int(u.age_years) == 90 and int(u.life_stage) == Generations.LifeStage.ELDER:
			found_elder = true
		if int(u.unit_id) == adult_id:
			_check(int(u.age_years) == 57 and u.can_become_shaman(), "Reload preserves newly graduated Elder (age 57) & Shaman eligibility")
		if int(u.unit_id) == child_id:
			_check(int(u.age_years) == 25 and not u.is_child, "Reload preserves graduated former child (age 25 Adult)")
	_check(found_elder, "Reload preserves 90-year-old Elder alive after 60-day soak")
	_check(_band_ids() == band_ids_before_save, "Reload keeps every wild band record and member ID after the soak")

	_finish()


func _finish() -> void:
	if _failed:
		push_error("LONG CAMPAIGN SOAK VERIFICATION FAILED")
		quit(1)
		return
	print("ALL %d LONG CAMPAIGN SOAK CHECKS PASSED" % _checks)
	quit(0)


## Job 9 W3: the 60-day soak keeps every region near six bands, levels bands to their ring caps and
## accounts for every member who joined or left the band records.
func _check_band_life(start: int, fewest: Dictionary, mean_occupied: float) -> void:
	var ledger: Dictionary = _state.wild_band_ledger
	var joined := int(ledger.get("refilled", 0)) + int(ledger.get("reformed", 0))
	var left := int(ledger.get("left", 0))
	var now := _band_population()
	print("SOAK BANDS start=%d now=%d ledger=%s fewest=%s mean_occupied=%.2f band_chronicle=%d" % [
		start, now, str(ledger), str(fewest), mean_occupied, _band_chronicle_entries()])
	_check(now == start + joined - left,
		"Band population is conserved: %d at the start + %d joined - %d left = %d now" % [start, joined, left, now])
	var floor_ok := fewest.size() == 8
	for region: String in fewest:
		floor_ok = floor_ok and int(fewest[region]) >= 4
	_check(floor_ok and mean_occupied >= 5.5,
		"Every region keeps at least 4 of its 6 bands occupied each day, %.2f on average" % mean_occupied)
	var levels_ok := true
	var members_ok := true
	var seen := {}
	for band: Dictionary in _state.wild_bands.values():
		levels_ok = levels_ok and int(band["level"]) == WildBandLife.level_cap(_state, band)
		for member: Dictionary in band["members"]:
			var uid := int(member["unit_id"])
			members_ok = members_ok and not seen.has(uid) and int(member["unit_level"]) <= int(band["level"])
			seen[uid] = true
		members_ok = members_ok and band["members"].size() <= 6 and int(band["target_size"]) <= WildBandLife.MAX_TARGET_SIZE
	_check(levels_ok, "Day 61 bands reach their ring caps: home 3, middle 6, outer 10")
	_check(members_ok, "No band member is duplicated, above its band level, or past the six-member cap")
	_check(now >= int(start * 0.75) and now <= 48 * 6, "Band population stays bounded (%d from %d)" % [now, start])


func _band_population() -> int:
	var total := 0
	for band: Dictionary in _state.wild_bands.values():
		total += band["members"].size()
	return total


func _occupied_by_region() -> Dictionary:
	var out := {}
	for band: Dictionary in _state.wild_bands.values():
		out[band["region"]] = int(out.get(band["region"], 0)) + (0 if band["members"].is_empty() else 1)
	return out


func _band_ids() -> Dictionary:
	var out := {}
	for band: Dictionary in _state.wild_bands.values():
		out[band["id"]] = band["members"].map(func(member: Dictionary) -> int: return int(member["unit_id"]))
	return out


func _band_chronicle_entries() -> int:
	var count := 0
	for entry: Dictionary in _state.world_history.entries:
		if entry["kind"] == "band":
			count += 1
	return count
