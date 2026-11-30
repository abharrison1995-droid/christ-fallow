extends SceneTree
## Verifies live campaign XP sources and version 5 progression persistence.

const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const DistanceRingRules = preload("res://scripts/core/distance_ring_rules.gd")
const OpeningProbe = preload("res://scripts/tools/overhaul_opening_probe.gd")

var _state: Node
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, caption: String) -> bool:
	if condition:
		print("PASS ", caption)
	else:
		_failures += 1
		push_error("FAIL " + caption)
	return condition


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Set APPDATA and CHRIST_FALLOW_QA_APPDATA to the same isolated directory.")
		quit(1)
		return
	_state = root.get_node("GameState")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	seed(17394)
	if _check(_state.start_new_campaign("Enoch", "Settlement Probe", GameData.Lineage.CRAG_BORN, "crown_ridges", false),
			"Crown Ridges starts with optional fog off"):
		_verify_settlement()
		_verify_discovery()
		_verify_save()
	for _frame in range(4):
		await process_frame
	if _check(_state.start_new_campaign("Enoch", "Combat Probe", GameData.Lineage.CRAG_BORN), "Start the combat-first opening"):
		_verify_combat()
		_verify_rivals()
	_state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await process_frame
	if _failures == 0:
		print("O4A PROGRESSION VERIFICATION PASSED")
	quit(0 if _failures == 0 else 1)


func _verify_settlement() -> void:
	_state.skip_awakening_guide()
	var home: Vector3 = _state.valley_layout.camp_position(0)
	var recruits: Array = _state.get_faction_units(-1, true)
	var camp := OpeningProbe.place_and_build(_state, "CAMPFIRE", home + Vector3(0, 0, 12))
	var hut := OpeningProbe.place_and_build(_state, "SLEEPING_HUT", home + Vector3(12, 0, 12))
	if not _check(camp != null and hut != null, "The settlement-first opening funds its first Campfire and hut"):
		return
	_check(PerkSystem.get_level(_state.factions[0]) == 1 and _state.day_count == 1
		and is_equal_approx(_source_xp("First construction"), 60.0),
		"The first Campfire and hut earn 60 XP towards Level 2 in a settlement-first opening")
	if not _check(OpeningProbe.complete_settlement(_state), "Harvest and build the second hut and Storage Mound"):
		return
	_check(is_equal_approx(_source_xp("First construction"), 80.0), "Duplicate huts award no construction XP")
	_check(_state.get_faction_units(0, true).size() == 7 and _state.day_count == 1
		and is_equal_approx(_source_xp("Wanderer recruitment"), 30.0),
		"The starting village has seven people and the opening recruits produce 5 XP each")
	var worker: Node = recruits[0]
	_place(worker, camp.global_position + Vector3.RIGHT * 2.7)
	worker._carry_type = "food"
	worker._carry_amount = 4.0
	var food: float = _state.factions[0]["resources"]["food"]
	var xp: float = _state.factions[0]["xp"]
	worker._day_work_routine(0.01)
	_check(is_equal_approx(float(_state.factions[0]["resources"]["food"]), food + 4.0)
		and is_equal_approx(float(_state.factions[0]["xp"]), xp) and worker._carry_amount == 0.0,
		"An ordinary drop-off deposits Food without awarding XP")
	_check(OpeningProbe.check_first_day(_state, "SETTLEMENT"),
		"The Day 1 settlement unlocks fields and feeds every villager at midnight")


func _verify_discovery() -> void:
	var leader: Node3D = _state.get_faction_leader(0)
	var layout = _state.valley_layout.source
	var forest: Vector2 = layout.item_by_id(layout.regions, "forest")["at"]
	_place(leader, Vector3(forest.x, 0.0, forest.y))
	_state._process(0.36)
	_state._process(0.36)
	_check(not _state.map_exploration.enabled and is_equal_approx(_source_xp("Region discovery"), 25.0),
		"The first visit to a new region awards XP even when fog is off")
	var cache: Vector3 = _state.valley_layout.obsidian_cache_position
	_place(leader, cache + Vector3.RIGHT)
	var before := _source_xp("Landmark discovery")
	_state._process(0.36)
	var after := _source_xp("Landmark discovery")
	_state.player_controller._try_interact_or_harvest()
	_check(_state.obsidian_cache_claimed and after >= before + 10.0
		and is_equal_approx(_source_xp("Landmark discovery"), after),
		"Approaching and then opening the Obsidian Cache awards its discovery once")
	# A distant rival is simplified. Make it live before meeting its leader.
	_state.colony_simulation.release(_state, 1)
	var rival: Node3D = _state.get_faction_leader(1)
	_place(leader, _state.valley_layout.camp_position(0))
	_place(rival, leader.global_position + Vector3.RIGHT * 3.0)
	_state.player_controller._try_interact_or_harvest()
	_state.player_controller._try_interact_or_harvest()
	var rival_xp: Dictionary = _state.factions[1]["xp_by_source"]
	var r1_mult: float = DistanceRingRules.xp_multiplier(_state, 1)
	_check(is_equal_approx(_source_xp("First contact"), 36.0)
		and is_equal_approx(float(rival_xp.get("First contact", 0.0)), 36.0 * r1_mult),
		"Meeting a live rival through the interaction credits both tribes once")
	_state.modify_opinion(0, 1, 100)
	_state.combat_command_system.propose_alliance(1)
	_state.combat_command_system.propose_alliance(1)
	_check(is_equal_approx(_source_xp("Alliance"), 65.0), "A repeat alliance with one tribe cannot repeat the XP")


func _verify_save() -> void:
	var path := "user://progression-probe.json"
	var player: Dictionary = _state.factions[0]
	var totals: Dictionary = player["xp_by_source"].duplicate()
	var milestones: Dictionary = player["xp_milestones"].duplicate()
	if not _check(_state.save_game(path) and _state.load_game(path), "Warm reload preserves progression"):
		return
	_check(_state.factions[0]["xp_by_source"] == totals and _state.factions[0]["xp_milestones"] == milestones,
		"Source totals and unlocked milestones round-trip")
	_complete("SLEEPING_HUT", _state.valley_layout.camp_position(0) + Vector3(16, 0, 8))
	_check(is_equal_approx(_source_xp("First construction"), float(totals["First construction"])),
		"A reload cannot repeat a construction milestone")
	var older: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	older["factions"]["0"].erase("xp_by_source")
	older["factions"]["0"].erase("xp_milestones")
	older["factions"]["0"]["level"] = 2
	older["factions"]["0"]["xp"] = 67.5
	var migrated := CampaignSave.unpack(older)
	_check(not migrated.is_empty() and int(migrated["factions"][0]["level"]) == 2
		and is_equal_approx(float(migrated["factions"][0]["xp"]), PerkSystem.xp_for_next_level(2) * 0.5)
		and migrated["factions"][0]["xp_by_source"].is_empty(),
		"An older Crown Ridges v5 save keeps its level and fraction of progress")
	var credit := func(level: int, xp: float, sources: Variant, fid: String = "0") -> Dictionary:
		var capped: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var saved: Dictionary = capped["factions"][fid]
		saved["level"] = level
		saved["xp"] = xp
		if sources == null:
			saved.erase("xp_by_source")
		else:
			saved["xp_by_source"] = sources
		var unpacked := CampaignSave.unpack(capped)
		return {} if unpacked.is_empty() else unpacked["factions"][fid.to_int()]
	var cases := [
		[12, 0.0, {"Combat victory": 4000.0, "Region discovery": 1010.0}, 12, 300.0, "0"],
		[12, 0.0, {"Combat victory": 5010.0}, 12, 300.0, "1"],
		[12, 0.0, {"Combat victory": 9000.0}, 12, 879.0, "0"],
		[12, 0.0, {"Combat victory": 1200.0}, 12, 0.0, "0"],
		[12, 45.0, {"Combat victory": 9000.0}, 12, 45.0, "0"],
		[12, 0.0, null, 12, 0.0, "0"],
		[11, 0.0, {"Combat victory": 9000.0}, 11, 0.0, "0"],
		[13, 500.0, {"Combat victory": 9000.0}, 13, 500.0, "0"],
		[14, 500.0, {"Combat victory": 9000.0}, 14, 0.0, "0"],
	]
	for case: Array in cases:
		var faction: Dictionary = credit.call(case[0], case[1], case[2], case[5])
		_check(not faction.is_empty() and int(faction["level"]) == case[3] and is_equal_approx(float(faction["xp"]), case[4]),
			"Tribe %s saved at Level %d with %.0f XP and sources %s loads with %.0f XP" % [case[5], case[0], case[1], case[2], case[4]])
	DirAccess.remove_absolute(path)


func _verify_combat() -> void:
	var leader: Node3D = _state.get_faction_leader(0)
	var home: Vector3 = _state.valley_layout.camp_position(0)
	for i in range(3):
		var wolf: Node = _state.world_node._spawn_animal("WOLF", home + Vector3(14 + i * 2, 0, 0))
		wolf.take_damage(wolf.hp + 30.0, leader, 0)
	_check(is_equal_approx(_source_xp("Hunted wildlife"), 30.0), "Winning three wolf encounters earns combat XP")
	_check(OpeningProbe.place_and_build(_state, "CAMPFIRE", home + Vector3(0, 0, 12)) != null,
		"The combat-first opening funds its Campfire")
	_check(PerkSystem.get_level(_state.factions[0]) == 1 and _state.day_count == 1
		and is_equal_approx(float(_state.factions[0]["xp"]), 64.0),
		"Predator victories and the first Campfire earn 64 XP towards Level 2")
	_check(OpeningProbe.complete_settlement(_state), "The combat-first chieftain adds both huts and storage")
	_check(OpeningProbe.check_first_day(_state, "COMBAT"),
		"The Day 1 combat-first settlement unlocks fields and feeds every villager at midnight")


func _verify_rivals() -> void:
	const RIVAL := 1
	var faction: Dictionary = _state.factions[RIVAL]
	var controller: Node = _state.faction_controllers[RIVAL]
	var day: int = _state.day_count
	var rations: float = _state.get_daily_food_cost(RIVAL)
	var food: float = faction["resources"]["food"]
	var starting_xp: float = faction["xp"]
	_state.time_of_day = 23.99
	_state._process(2.0)
	_check(_state.day_count == day + 1 and faction["xp"] == starting_xp
		and is_equal_approx(float(faction["resources"]["food"]), food - rations),
		"The rival pays rations at midnight and receives no daily XP")
	_state.bandit_grace_remaining = 0.0
	_state.colony_simulation.release(_state, RIVAL)
	controller._run_rival_leader_ai()
	var lodges: Array = _state.get_faction_buildings(RIVAL, "FORAGER_LODGE", false)
	_check(faction["xp"] == starting_xp and not _state.has_building(RIVAL, "CROP_FIELD", false),
		"The post-buffer planning tick grants no XP and leaves the Level 2 field locked")
	if not _check(lodges.size() == 1 and not lodges[0].is_constructed, "The rival funds a Lodge blueprint at Level 1"):
		return
	var builder: Node = null
	for unit in _state.get_faction_units(RIVAL):
		if unit.role == GameData.Role.BUILDER_CRAFTER:
			builder = unit
			break
	if not _check(builder != null, "The rival assigns a Builder to develop the colony"):
		return
	var lodge: Node3D = lodges[0]
	_place(builder, lodge.global_position + Vector3.RIGHT * 2.5)
	builder._day_work_routine(12.0)
	var r1_mult: float = DistanceRingRules.xp_multiplier(_state, RIVAL)
	_check(lodge.is_constructed and is_equal_approx(float(faction["xp_by_source"].get("First construction", 0.0)), 18.0 * r1_mult),
		"Completing the Lodge through the worker routine earns first-construction XP")
	var pit: Node3D = _state.get_faction_buildings(RIVAL, "CRAFTING_PIT", true)[0]
	_place(builder, pit.global_position + Vector3.RIGHT * 2.5)
	builder._day_work_routine(12.0)
	_check(is_equal_approx(float(faction["xp_by_source"].get("Equipment crafted", 0.0)), 1.0 * r1_mult),
		"Finishing a queued item earns the scaled crafting XP for the rival ring")
	print("RIVAL COLONY XP ", faction["xp_by_source"])


func _complete(kind: String, point: Vector3) -> Node:
	var building: Node = _state.faction_controllers[0].spawn_building(kind, point, 0.0, false)
	building.advance_construction(building.build_time)
	return building


func _place(unit: Node3D, point: Vector3) -> void:
	unit.global_position = _state.ground_for_overhaul(point)
	_state.spatial_index.update_unit(unit)


func _source_xp(source: String) -> float:
	var sources: Dictionary = _state.factions[0]["xp_by_source"]
	return float(sources.get(source, 0.0))
