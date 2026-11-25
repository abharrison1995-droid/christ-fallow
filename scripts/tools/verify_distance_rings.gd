extends SceneTree
## Verifies DistanceRingRules (O4b Step 4): outer rival 1.5x XP, larger outer starts,
## wildlife & apex ring scaling, nomad cave scaling, shrine tiers, and idempotent v5 reload.

const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const Data = preload("res://scripts/core/game_data.gd")
const DistanceRingRules = preload("res://scripts/core/distance_ring_rules.gd")

const SAVE_PATH := "user://distance-rings-probe.json"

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

	if not _check(_state.start_new_campaign("Ena", "Ring Scale Probe", Data.Lineage.CRAG_BORN), "Start Crown Ridges"):
		quit(1)
		return
	_state.skip_awakening_guide()

	# 1. Ring classification & Shrine tiers
	_check(DistanceRingRules.faction_ring(_state, 0) == "home"
		and DistanceRingRules.faction_ring(_state, 2) == "middle"
		and DistanceRingRules.faction_ring(_state, 3) == "middle"
		and DistanceRingRules.faction_ring(_state, 1) == "outer"
		and DistanceRingRules.faction_ring(_state, 4) == "outer",
		"Factions map to authored Crown Ridges distance rings")
	_check(DistanceRingRules.shrine_tier("home") == 1
		and DistanceRingRules.shrine_tier("middle") == 2
		and DistanceRingRules.shrine_tier("outer") == 3,
		"Shrine tiers scale 1 / 2 / 3 across home / middle / outer rings")

	# 2. Outer rival 1.5x XP vs middle rival & player 1.0x
	_check(is_equal_approx(DistanceRingRules.xp_multiplier(_state, 0), 1.0)
		and is_equal_approx(DistanceRingRules.xp_multiplier(_state, 2), 1.0)
		and is_equal_approx(DistanceRingRules.xp_multiplier(_state, 4), 1.5),
		"Outer settled rivals receive 1.5x XP multiplier while home/middle get 1.0x")
	var p0_before := float(_state.factions[0]["xp_by_source"].get("Ring probe", 0.0))
	var f2_before := float(_state.factions[2]["xp_by_source"].get("Ring probe", 0.0))
	var f4_before := float(_state.factions[4]["xp_by_source"].get("Ring probe", 0.0))
	_state.award_xp(0, 20.0, "Ring probe")
	_state.award_xp(2, 20.0, "Ring probe")
	_state.award_xp(4, 20.0, "Ring probe")
	_check(is_equal_approx(float(_state.factions[0]["xp_by_source"].get("Ring probe", 0.0)) - p0_before, 20.0)
		and is_equal_approx(float(_state.factions[2]["xp_by_source"].get("Ring probe", 0.0)) - f2_before, 20.0)
		and is_equal_approx(float(_state.factions[4]["xp_by_source"].get("Ring probe", 0.0)) - f4_before, 30.0),
		"GameState.award_xp awards 30 XP to outer rival vs 20 XP to middle rival and player")

	# 3. Outer rivals start with larger population and an extra Sleeping Hut
	var f2_units: int = (_state.get_faction_units(2, true) as Array).size()
	var f4_units: int = (_state.get_faction_units(4, true) as Array).size()
	var f1_units: int = (_state.get_faction_units(1, true) as Array).size()
	var f2_huts: int = (_state.get_faction_buildings(2, "SLEEPING_HUT", true) as Array).size()
	var f4_huts: int = (_state.get_faction_buildings(4, "SLEEPING_HUT", true) as Array).size()
	_check(f2_units == 9 and f1_units == 11 and f4_units == 11 and f2_huts == 2 and f4_huts == 3,
		"Outer-ring rivals start with +1 warrior, +1 civilian, and +1 Sleeping Hut (11 vs 9 pop, 3 vs 2 huts)")

	# 4. Wildlife & Apex ring scaling without double-scaling across warm/cold reloads
	var sample_by_ring := {}
	var apex_outer: Node = null
	for animal in _state.wildlife_container.get_children():
		if not is_instance_valid(animal):
			continue
		var r: String = DistanceRingRules.ring_at_pos(_state, (animal as Node3D).global_position)
		if animal.is_boss and r == "outer" and apex_outer == null:
			apex_outer = animal
		if not sample_by_ring.has(r):
			sample_by_ring[r] = animal
	for r_key in ["home", "middle", "outer"]:
		var a: Node = sample_by_ring.get(r_key)
		_check(a != null, "Wildlife present in %s ring" % r_key)
		if a != null:
			var base_hp := float(Data.WILDLIFE_DATA[a.animal_type]["hp"])
			var expected_s := DistanceRingRules.wildlife_scale(r_key)
			_check(is_equal_approx(float(a.ring_scale), expected_s) and is_equal_approx(float(a.max_hp), base_hp * expected_s),
				"%s-ring %s scaled by %.2fx max_hp" % [r_key.capitalize(), a.animal_type, expected_s])
	_check(apex_outer != null and is_equal_approx(float(apex_outer.ring_scale), 1.35)
		and is_equal_approx(float(apex_outer.max_hp), float(Data.WILDLIFE_DATA[apex_outer.animal_type]["hp"]) * 1.35),
		"Outer-ring apex creature scales by 1.35x")

	var tracked_outer: Node = sample_by_ring.get("outer")
	var tracked_pos: Vector3 = (tracked_outer as Node3D).global_position
	var tracked_hp := float(tracked_outer.max_hp)
	tracked_outer.hp = tracked_hp * 0.5
	_check(_state.save_game(SAVE_PATH), "Save campaign with ring-scaled wildlife")

	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	var bad_scale := raw.duplicate(true)
	bad_scale["wildlife"][0]["ring_scale"] = 99.0
	_check(CampaignSave.unpack(bad_scale).is_empty(), "CampaignSave rejects out-of-range wildlife ring_scale")

	_check(_state.load_game(SAVE_PATH), "Warm reload succeeds with ring-scaled wildlife")
	var warm_match := _find_wildlife_near(tracked_pos)
	_check(warm_match != null and is_equal_approx(float(warm_match.max_hp), tracked_hp)
		and is_equal_approx(float(warm_match.hp), tracked_hp * 0.5),
		"Warm reload preserves ring-scaled max_hp and partial hp without double-scaling")

	# 5. Nomad cave spawning scales with ring
	_state.bandit_grace_remaining = 0.0
	var fc5: Node = _state.faction_controllers[5]
	var caves_before: int = (_state.get_faction_units(5, true) as Array).size()
	var seen_cave_ids := {}
	for existing_cm in _state.get_faction_units(5, true):
		seen_cave_ids[int(existing_cm.unit_id)] = true
	fc5._caveman_spawn_timer = 0.0
	fc5._process(0.1)
	var caves_after: Array = _state.get_faction_units(5, true)
	var scaled_nomad := false
	for cm in caves_after:
		if seen_cave_ids.has(int(cm.unit_id)):
			continue
		var cr := DistanceRingRules.ring_at_pos(_state, (cm as Node3D).global_position)
		var expected_ns := DistanceRingRules.nomad_scale(cr)
		if float(cm.base_hp_stat) >= 88.0 * expected_ns - 0.1:
			scaled_nomad = true
			break
	_check(caves_after.size() > caves_before and scaled_nomad,
		"Outer/middle cave spawns receive Nomad ring stat scaling")

	# 6. Cold reload preserves exact wildlife scale
	_state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await process_frame
	main = scene.instantiate()
	root.add_child(main)
	await process_frame
	_check(_state.load_game(SAVE_PATH), "Cold reload restores ring-scaled wildlife")
	var cold_match := _find_wildlife_near(tracked_pos)
	_check(cold_match != null and is_equal_approx(float(cold_match.max_hp), tracked_hp)
		and is_equal_approx(float(cold_match.hp), tracked_hp * 0.5),
		"Cold reload preserves ring-scaled wildlife stats cleanly")

	DirAccess.remove_absolute(SAVE_PATH)
	_state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await process_frame
	if _failures == 0:
		print("DISTANCE RINGS VERIFICATION PASSED")
	quit(0 if _failures == 0 else 1)


func _find_wildlife_near(target_pos: Vector3) -> Node:
	var best: Node = null
	var best_d := 4.0
	for animal in _state.wildlife_container.get_children():
		if is_instance_valid(animal):
			var d := (animal as Node3D).global_position.distance_to(target_pos)
			if d < best_d:
				best_d = d
				best = animal
	return best
