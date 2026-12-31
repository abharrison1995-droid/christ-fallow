extends SceneTree
## Builds temporary v1, v2, v4 and v5 fixtures through the real campaign save path, and checks
## that incompatible save versions are reported and kept rather than changed or lost.

const Data = preload("res://scripts/core/game_data.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const CampaignStorage = preload("res://scripts/core/campaign_storage.gd")

var _state: Node
var _main: Node
var _failures := 0
var _checks := 0
var _hunter_id := 0
var _dressing_outpost_position := Vector3.INF
var _dressing_neighbor_position := Vector3.INF
var _dressing_blocked_slot := Vector3.INF
var _dressing_prop_positions: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, caption: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error("FAIL " + caption)


func _mount() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _unmount() -> void:
	_state.end_campaign()
	root.remove_child(_main)
	_main.queue_free()


func _run() -> void:
	_state = root.get_node("GameState")
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Set APPDATA and CHRIST_FALLOW_QA_APPDATA to an isolated writable directory.")
		quit(1)
		return
	var path := "user://probe-%d.json" % Time.get_ticks_usec()
	_mount()
	# Create Your Chieftain: this probe's Chieftain is female, with the Twin Knots body, Deep skin, the Ash Brow face
	# and Voice C.
	_state.start_new_campaign("Enoch", "Restoration Probe", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID, true, 0, false,
		{"body_variant": "twin_knots", "voice_id": "C", "skin_tone": "deep", "face_preset": "ash_brow"})
	var player: Node = _state.get_faction_leader(0)
	_check(player.gender == GameData.Gender.FEMALE and player.body_variant == "twin_knots" and player.voice_id == "C"
		and player.skin_tone == "deep" and player.face_preset == "ash_brow",
		"A Create Your Chieftain profile spawns a female Twin Knots Chieftain with Deep skin, the Ash Brow face and Voice C")
	var leader_id: int = player.unit_id
	var colony: Node = _state.faction_controllers[0]
	_state.factions[0]["stockpile"]["wooden_clubs"] = 2
	colony.spawn_building("WEAPON_BENCH", _home(Vector3(63, 0, 7)), 0.0, true)
	var geared: Node = colony.spawn_colonist(_home(Vector3(66, 0, 0)), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.FORAGER)
	var geared_id: int = geared.unit_id
	var original_outfit: String = geared.outfit_kit
	geared.curated_outfit_id = "cinder_veil"
	var phase4_gear := {"equipped_offhand_id": "BONE_SHIELD", "equipped_head_id": "BONE_HELM",
		"equipped_legs_id": "BONE_GREAVES", "equipped_feet_id": "PELT_BOOTS"}
	geared.gear_upgrade_tier = 2
	geared.equip_loadout("STONE_SPEAR", "BONE_GUARD", phase4_gear)
	var hunter: Node = colony.spawn_colonist(_home(Vector3(70, 0, 10)), GameData.Lineage.CRAG_BORN,
		GameData.Gender.FEMALE, GameData.Role.HUNTER)
	_hunter_id = int(hunter.unit_id)
	hunter.equip_loadout("STONE_SPEAR")
	var faction_data: Dictionary = _state.factions[0]
	var saved_resources: Dictionary = faction_data["resources"].duplicate(true)
	faction_data["tech_tier"] = 2
	hunter.melee_rank = 2
	var gear_upgrade_costs := {"wood": 14, "stone": 5, "hide": 9, "flint": 5, "bone": 6}
	for resource: String in gear_upgrade_costs:
		faction_data["resources"][resource] = maxf(float(faction_data["resources"].get(resource, 0.0)),
			float(gear_upgrade_costs[resource]))
	var tier_one_upgrade: bool = _state.upgrade_tribesman_gear(hunter)
	var tier_two_upgrade: bool = tier_one_upgrade and _state.upgrade_tribesman_gear(hunter)
	hunter.equip_loadout("STONE_SPEAR")
	_check(tier_one_upgrade and tier_two_upgrade and hunter.gear_upgrade_tier == 2
		and _hunter_has_capelet_and_weapon(hunter),
		"Normal tribe gear upgrade equips Hunter capelet while preserving the equipped spear")
	faction_data["resources"] = saved_resources
	_state.factions[0]["stockpile"]["bone_helms"] = 3
	var damaged: Node = colony.spawn_building("SLEEPING_HUT", _home(Vector3(62, 0, 0)), 0.5, true)
	damaged.hp = damaged.max_hp * 0.28
	damaged.sync_visual_from_state()
	var wildlife_hp := {"SLATEBACK_BOAR": 111.0, "REEDJAW": 106.0}
	var livestock_ids := {}
	for animal in _state.wildlife_container.get_children():
		var species: String = animal.animal_type
		if wildlife_hp.has(species):
			animal.hp = wildlife_hp[species]
		if species in ["DEER", "BOAR", "TRICERATOPS"] and not livestock_ids.has(species):
			animal.domesticate(0, _home(Vector3(76, 0, 0)))
			livestock_ids[species] = animal.livestock_id
			if species == "TRICERATOPS":
				animal.missed_rations = 1
				animal.mount_stamina = 0.37
	_check(livestock_ids.size() == 3 and livestock_ids.values().min() > 0
		and livestock_ids.values().count(1) == 1 and livestock_ids.values().max() == 3,
		"Domesticating Deer, Boar and Triceratops allocates distinct IDs")
	colony.spawn_building("CAMPFIRE", _home(Vector3(56, 0, 0)), 0.0, false)
	_state.tutorial_step = 3
	_state.tutorial_harvested = true
	_state.warhorn_active = true
	_state.combat_command_system.issue_order(GameData.SquadOrder.HOLD, player.global_position)
	_state.day_count = 13
	_state.world_node._refresh_season()
	_create_dressing_construction_fixture(colony)
	var frost: Node3D = _state.world_node._seasonal_deposits["frostcap"]
	var original_position: Vector3 = player.global_position
	player.global_position = frost.global_position
	_check(_state.collect_seasonal_deposit(player, frost), "The v5 fixture gathers a real Winter deposit")
	player.global_position = original_position
	var winter_homes := {}
	for animal: Node in _state.wildlife_container.get_children():
		if animal.animal_type in ["WINTER_MAMMOTH_ALPHA", "WOOLLY_RHINOCEROS"]:
			winter_homes[animal.animal_type] = animal.home_pos
	_check(winter_homes.size() == 2, "The save fixture has both seeded winter encounters")
	var fallen: Node = _state.get_faction_leader(1)
	fallen.is_dead = true
	_state.trigger_conquest_if_eligible(1, 0)
	# Job 5: a worn player tree, a picked-up stone pile (pn:5) and a picked-up flint nodule (pn:6).
	var hour_now: float = (float(_state.day_count) - 1.0) * 24.0 + float(_state.time_of_day)
	var worn_nodes := {
		"pn:0": {"hits_left": 7, "respawn_at_hour": 0.0},
		"pn:5": {"hits_left": 0, "respawn_at_hour": hour_now + 30.0},
		"pn:6": {"hits_left": 0, "respawn_at_hour": hour_now + 60.0},
	}
	_state.player_resource_nodes = worn_nodes.duplicate(true)
	var landing: Vector3 = _state.get_faction_leader(0).global_position
	_state.harvest_pieces.drop(_state, "flint", 1.5, landing, landing)
	_state.factions[0].resources.fiber = 7.0
	if not _state.save_game(path):
		push_error("Could not write the v5 fixture.")
		quit(1)
		return
	var current: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(int(current["version"]) == 5 and CampaignSave.VERSION == 5 and current["valley_layout_id"] == Layout.DEFAULT_ID, "The writer emits schema v5")
	_check(float(current.get("day_length_seconds", 0.0)) == 1200.0, "The v5 save declares its timer units")
	_check_livestock_fields(current)
	_unmount()
	await _wait_between_fixtures()
	_mount()
	var events: Array[String] = []
	_state.game_started.connect(func(): events.append("started"))
	_state.campaign_loaded.connect(func():
		_check(_state.get_faction_leader(0).unit_id == leader_id, "The leader is attached with its original ID before campaign_loaded")
		_check(_state.combat_command_system.last_issued_order == GameData.SquadOrder.HOLD, "Commands restore before campaign_loaded")
		events.append("loaded")
	, CONNECT_ONE_SHOT)
	_state.conquest_triggered.connect(func(_faction: int): events.append("conquest"), CONNECT_ONE_SHOT)
	_check(_state.load_game(path), "Cold load v5")
	await process_frame
	_check(_state.harvest_pieces.pieces.size() == 1 and _state.harvest_pieces.pieces[0].amount == 1.5
		and _state.factions[0].resources.fiber == 7.0, "Cold load restores fractional loose flint and Fiber")
	_check(_same_player_nodes(worn_nodes), "Cold load keeps the worn player tree and the picked-up pn:5 and pn:6 pickups")
	_verify_phase_six_restore(winter_homes, "Cold")
	var loaded_player: Node = _state.get_faction_leader(0)
	_check(loaded_player.get_equipped_weapon_id() == "UNARMED" and loaded_player.get_equipped_armor_id() == "NONE"
		and _state.factions[0]["stockpile"]["wooden_clubs"] == 2 and _state.has_building(0, "WEAPON_BENCH", true),
		"Cold load restores Phase 3 unarmed gear, club stock and the Weapon Crafting Station")
	var loaded_geared: Node
	for unit: Node in _state.get_faction_units(0):
		if unit.unit_id == geared_id:
			loaded_geared = unit
			break
	_check(loaded_geared != null and loaded_geared.extra_equipment() == phase4_gear
		and loaded_geared.gear_upgrade_tier == 2 and _state.factions[0]["stockpile"]["bone_helms"] == 3,
		"Cold v5 load restores the four new slots, upgrade tier and crafted gear stock")
	_check(loaded_geared != null and loaded_geared.curated_outfit_id == "cinder_veil"
		and loaded_geared.outfit_kit == original_outfit and loaded_geared.carried_by == null,
		"Cold v5 load restores both visual identities and clears transient carry state")
	var cold_leader: Node = _state.get_faction_leader(0)
	_check(cold_leader.gender == GameData.Gender.FEMALE and cold_leader.body_variant == "twin_knots"
		and cold_leader.voice_id == "C", "Cold v5 load restores the Chieftain's body and voice")
	_check(cold_leader.skin_tone == "deep" and cold_leader.face_preset == "ash_brow"
		and cold_leader._skinned_trial != null and cold_leader._skinned_trial.look_key == "deep/ash_brow",
		"Cold v5 load restores the Chieftain's skin tone and face on the rig")
	for invalid: Array in [["equipped_offhand_id", "FLINT_DIRK"], ["equipped_head_id", 12],
			["equipped_legs_id", "BONE_HELM"], ["equipped_feet_id", "BOGUS"],
			["gear_upgrade_tier", 4], ["gear_upgrade_tier", 1.5], ["curated_outfit_id", 1], ["curated_outfit_id", "future_kit"]]:
		var malformed: Dictionary = current.duplicate(true)
		malformed["units"][0][invalid[0]] = invalid[1]
		_check(CampaignSave.unpack(malformed).is_empty(), "Save v5 rejects invalid %s %s" % invalid)
	for invalid_level in [0, 11, 2.5, "3", null, true]:
		var bad_animal: Dictionary = current.duplicate(true)
		bad_animal["wildlife"][0]["unit_level"] = invalid_level
		_check(CampaignSave.unpack(bad_animal).is_empty(), "Reject invalid wildlife level " + str(invalid_level))
	var leader_entry := -1
	for i in current["units"].size():
		if int(current["units"][i]["unit_id"]) == leader_id:
			leader_entry = i
	_check(leader_entry >= 0 and current["units"][leader_entry].get("body_variant") == "twin_knots"
		and current["units"][leader_entry].get("voice_id") == "C", "The v5 writer saves the Chieftain's body and voice")
	_check(leader_entry >= 0 and current["units"][leader_entry].get("skin_tone") == "deep"
		and current["units"][leader_entry].get("face_preset") == "ash_brow", "The v5 writer saves the Chieftain's skin tone and face")
	var plain_entries := 0
	for entry: Dictionary in current["units"]:
		if int(entry["unit_id"]) != leader_id and not entry.has("skin_tone") and not entry.has("face_preset"):
			plain_entries += 1
	_check(plain_entries == current["units"].size() - 1, "Units without a chosen look write neither key")
	for invalid: Array in [["body_variant", 7], ["voice_id", 3], ["skin_tone", 2], ["face_preset", ["ochre_mask"]]]:
		var mistyped: Dictionary = current.duplicate(true)
		mistyped["units"][leader_entry][invalid[0]] = invalid[1]
		_check(CampaignSave.unpack(mistyped).is_empty(), "Save v5 rejects a non-string %s" % invalid[0])
	for unknown: Array in [["body_variant", "broad"], ["body_variant", "future_body"], ["voice_id", "Z"],
			["skin_tone", "future_tone"], ["face_preset", "future_face"]]:
		var odd: Dictionary = current.duplicate(true)
		odd["units"][leader_entry][unknown[0]] = unknown[1]
		var kept := CampaignSave.unpack(odd)
		_check(not kept.is_empty() and not kept["units"][leader_entry].has(unknown[0]),
			"Save v5 drops an unusable %s %s and keeps the save" % unknown)
	_check(events == ["started", "loaded", "conquest"], "Cold-load signals retain their order")
	for animal in _state.wildlife_container.get_children():
		if wildlife_hp.has(animal.animal_type):
			_check(is_equal_approx(float(animal.hp), float(wildlife_hp[animal.animal_type])) and animal._bite_player != null,
				"%s restores its HP and imported bite" % animal.animal_type)
			wildlife_hp.erase(animal.animal_type)
	_check(wildlife_hp.is_empty(), "Both promoted wildlife species survive the save round trip")
	var restored_livestock := {}
	var flyer_count := 0
	for animal in _state.wildlife_container.get_children():
		if animal.owner_faction == 0:
			restored_livestock[animal.animal_type] = animal.livestock_id
			if animal.animal_type == "TRICERATOPS":
				_check(animal.missed_rations == 1 and is_equal_approx(float(animal.mount_stamina), 0.37)
					and animal.bonded_rider_id == 0, "Triceratops restores its O11 snapshot fields on a cold load")
		elif animal.animal_type in ["TERATORN", "AZHDARCHID"]:
			if animal.has_node("Nest") and animal.flight_state == "grounded" and animal.flight_stamina == 1.0:
				flyer_count += 1
	_check(restored_livestock == livestock_ids and flyer_count == 4, "Cold load restores stable livestock IDs and all four grounded nests")
	var new_livestock: Node = _state.world_node._spawn_animal("DEER", _home(Vector3(76, 0, 4)))
	new_livestock.domesticate(0, _home(Vector3(76, 0, 0)))
	_check(new_livestock.livestock_id > livestock_ids.values().max(), "New livestock IDs follow the restored IDs")
	var buildings: Array = _state.get_faction_buildings(0, "SLEEPING_HUT")
	_check(buildings.size() == 1 and buildings[0].damage_stage == 2, "Critical stage derives from saved HP")
	_check(not _state.get_faction_buildings(0, "CAMPFIRE")[0].is_constructed, "Blueprint remains unfinished")
	_check(_state.tutorial_step == 3 and _state.tutorial_harvested and _state.warhorn_active, "Guide and warhorn restore")
	var live_world: Node = _state.world_node
	var live_leader: Node = _state.get_faction_leader(0)
	_write(path, "{ malformed")
	_check(not _state.load_game(path) and _state.get_faction_leader(0) == live_leader, "Malformed input preserves live entities")
	var future := current.duplicate(true)
	future["version"] = 99
	_write(path, JSON.stringify(future))
	_check(not _state.load_game(path) and _state.world_node == live_world, "Unsupported input preserves the world")
	var invalid_clock := current.duplicate(true)
	invalid_clock["day_length_seconds"] = 0
	_write(path, JSON.stringify(invalid_clock))
	_check(not _state.load_game(path) and _state.get_faction_leader(0) == live_leader,
		"An invalid calendar duration is rejected before restoring the world")
	_check_version_gate(current)
	for invalid: Array in [["seasonal_deposits_collected", {"future_site": true}],
			["seasonal_deposits_collected", {"frostcap": false}], ["seasonal_deposits_collected", {"fly_agaric": true}],
			["winter_encounter_year", -2], ["winter_encounter_year", 1]]:
		var malformed: Dictionary = current.duplicate(true)
		malformed[invalid[0]] = invalid[1]
		_check(CampaignSave.unpack(malformed).is_empty(), "Save v5 rejects invalid seasonal field %s" % invalid[0])
	_write(path, JSON.stringify(current))
	_check(_state.load_game(path), "Warm reload restores the seasonal v5")
	await process_frame
	_verify_phase_six_restore(winter_homes, "Warm")
	live_leader = _state.get_faction_leader(0)
	var units: Array = current["units"]
	var old_ranks := current.duplicate(true)
	old_ranks["units"][0]["melee_rank"] = 8
	old_ranks["units"][0]["ranged_rank"] = 6
	var migrated_ranks := CampaignSave.unpack(old_ranks)
	_check(not migrated_ranks.is_empty() and migrated_ranks["units"][0]["melee_rank"] == 5
		and migrated_ranks["units"][0]["ranged_rank"] == 5, "Older v5 saves preserve ranks up to the new Rank V ceiling")
	var missing_leader := current.duplicate(true)
	missing_leader["units"] = units.filter(func(unit: Dictionary): return int(unit["faction_id"]) != 0 or not unit["is_leader"])
	_write(path, JSON.stringify(missing_leader))
	_check(not _state.load_game(path) and _state.get_faction_leader(0) == live_leader, "A v5 save missing its recorded leader is rejected before restore")
	missing_leader["units"] = units.filter(func(unit: Dictionary): return int(unit["faction_id"]) != 0)
	missing_leader.erase("player_leader_id")
	_write(path, JSON.stringify(missing_leader))
	_check(_state.read_campaign_save(path).has("data"), "A v5 save with no surviving player units remains readable")
	await _wait_between_fixtures()
	var open_campaign := current.duplicate(true)
	open_campaign["day_count"] = 9
	var old_buildings: Array = open_campaign["buildings"]
	open_campaign["buildings"] = old_buildings.filter(func(building: Dictionary) -> bool: return building["building_type"] != "WEAPON_BENCH")
	for faction: Dictionary in open_campaign["factions"].values():
		faction["stockpile"].erase("wooden_clubs")
		faction["stockpile"].erase("bone_helms")
	for entry: Dictionary in open_campaign["units"]:
		for field: String in GameData.EXTRA_EQUIPMENT_SLOTS:
			entry.erase(field)
		entry.erase("gear_upgrade_tier")
		if entry["equipped_weapon_id"] == "UNARMED":
			entry["equipped_weapon_id"] = ""
			entry["equipped_armor_id"] = ""
			entry["has_equipped_weapon"] = entry["is_leader"]
			entry["has_armor"] = entry["is_leader"]
	open_campaign.erase("pending_conquests")
	open_campaign.erase("day_length_seconds")
	open_campaign.erase("seasonal_deposits_collected")
	open_campaign.erase("winter_encounter_year")
	var old_wildlife: Array = open_campaign["wildlife"]
	open_campaign["wildlife"] = old_wildlife.filter(func(animal: Dictionary) -> bool:
		return animal["animal_type"] not in ["TRICERATOPS", "AZHDARCHID", "TERATORN", "WINTER_MAMMOTH_ALPHA", "WOOLLY_RHINOCEROS"])
	for animal: Dictionary in open_campaign["wildlife"]:
		for field in ["unit_level", "livestock_id", "bonded_rider_id", "missed_rations", "mount_stamina"]:
			animal.erase(field)
	open_campaign["bandit_grace_remaining"] = 105.0
	open_campaign["player_controller"]["blessing_cooldown"] = 8.0
	for entry in open_campaign["units"]:
		if int(entry["faction_id"]) == 2 and entry["is_leader"]:
			entry["leader_blessing_cd"] = 9.0
	for entry: Dictionary in open_campaign["units"]:
		entry.erase("curated_outfit_id")
		entry.erase("body_variant")
		entry.erase("voice_id")
		entry.erase("skin_tone")
		entry.erase("face_preset")
	var legacy_text := JSON.stringify(open_campaign)
	_write(path, legacy_text)
	_unmount()
	await _wait_between_fixtures()
	_mount()
	_check(_state.load_game(path), "Cold load restores a Crown Ridges v5 save from before the new clock")
	_check(_state.seasonal_deposits_collected.is_empty() and _state.winter_encounter_year == -1,
		"Pre-Phase 6 v5 defaults both optional seasonal fields")
	_check(int(_state.factions[0]["stockpile"].get("wooden_clubs", -1)) == 0
		and _state.get_faction_leader(0).get_equipped_weapon_id() == "GREAT_SPEAR"
		and _state.get_faction_leader(0).get_equipped_armor_id() == "BONE_GUARD",
		"Pre-Phase 3 v5 defaults wooden club stock to zero and retains the legacy Chieftain kit")
	var old_geared := _find_unit_by_id(geared_id)
	_check(old_geared != null and old_geared.curated_outfit_id.is_empty() and old_geared.outfit_kit == original_outfit,
		"A v5 save before Phase 5 defaults the curated outfit and keeps the original kit")
	var old_leader: Node = _state.get_faction_leader(0)
	_check(old_leader.gender == GameData.Gender.FEMALE and old_leader.body_variant.is_empty() and old_leader.voice_id.is_empty(),
		"A v5 save before Create Your Chieftain keeps the saved gender, the ID-picked body and the shared voice")
	_check(old_leader.skin_tone.is_empty() and old_leader.face_preset.is_empty() and old_leader._skinned_trial != null
		and old_leader._skinned_trial.look_key.is_empty(), "A v5 save before C2 keeps the lineage's own skin and a bare face")
	_check(old_leader.get_equipped_offhand_id() == "HIDE_BUCKLER" and old_leader.equipped_head_id == "NONE"
		and old_leader.equipped_feet_id == "NONE" and old_leader.equipped_legs_id == "NONE"
		and old_leader.gear_upgrade_tier == 0 and _state.factions[0]["stockpile"]["bone_helms"] == 0,
		"Legacy v5 retains the spear buckler and defaults all new armor, stock and upgrade fields")
	_check(_state.valley_layout.id == Layout.DEFAULT_ID and _state.get_overhaul_navigation() != null,
		"Cold load mounts Crown Ridges terrain and navigation")
	_check(is_equal_approx(float(_state.bandit_grace_remaining), 600.0)
		and is_equal_approx(float(_state.player_controller._blessing_cd), 8.0 * GameData.DAILY_INTERVAL_MULT)
		and is_equal_approx(float(_state.get_faction_leader(2)._leader_blessing_cd), 60.0),
		"The previous v5 clock preserves the fraction remaining on peace and both blessing cooldowns")
	_check(FileAccess.get_file_as_string(path) == legacy_text, "Reading an older v5 save leaves its bytes intact")
	var migrated_livestock := {}
	var has_new_species := false
	for animal in _state.wildlife_container.get_children():
		has_new_species = has_new_species or animal.animal_type in ["TRICERATOPS", "AZHDARCHID", "TERATORN"]
		if animal.owner_faction == 0:
			migrated_livestock[animal.animal_type] = animal.livestock_id
			_check(animal.bonded_rider_id == 0 and animal.missed_rations == 0 and animal.mount_stamina == 1.0,
				"%s gets the O11 defaults from an older v5 save" % animal.animal_type)
	_check(migrated_livestock == {"DEER": 1, "BOAR": 2} and not has_new_species,
		"An older v5 save preserves its roster and numbers existing livestock")
	_check_guide_reward()
	_check_combat()
	# Job 29: these figures are patron maths (Sol-Kar daylight, Valk-Tor javelin and blessing), so the
	# fixture turns the Faith switch on for itself; _check_faith_deferral covers the neutral default.
	var faith_was: bool = Data.FAITH_ENABLED
	Data.FAITH_ENABLED = true
	_check_leader_damage()
	Data.FAITH_ENABLED = faith_was
	await _wait_between_fixtures()
	await _check_faith_deferral()
	await _wait_between_fixtures()
	await _check_slice_0a()
	await _wait_between_fixtures()
	await _check_slice_0b()
	await _wait_between_fixtures()
	await _check_slice_0c(path)
	await _wait_between_fixtures()
	await _check_mounted_save(path)
	_unmount()
	DirAccess.remove_absolute(path)
	await process_frame
	if _failures == 0:
		print("CAMPAIGN SAVE VERIFICATION PASSED (%d checks)" % _checks)
	quit(0 if _failures == 0 else 1)


## O11: every mounted record restores exactly, and each broken pair, cap or conservation rule is refused.
func _verify_phase_six_restore(winter_homes: Dictionary, how: String) -> void:
	_check(_state.seasonal_deposits_collected == {"frostcap": true} and _state.winter_encounter_year == 0,
		how + " v5 retains the exhausted deposit and winter encounter year")
	var tree: Node3D
	var berry: Node3D
	for resource: Node3D in _state.resources_container.get_children():
		if resource.get_meta("node_type", "") == "TREE" and tree == null:
			tree = resource
		if resource.get_meta("node_type", "") == "BERRY_BUSH" and resource.get_meta("seasonal_pick", 0) % 8 != 0 and berry == null:
			berry = resource
	var world: Node = _state.world_node
	var tree_visual := tree.get_node_or_null("SeasonVisual") as Node3D if tree != null else null
	var berry_visual := berry.get_node_or_null("SeasonVisual") as Node3D if berry != null else null
	var snow_enabled := false
	if world._terrain_material != null:
		snow_enabled = world._terrain_material.get_shader_parameter("winter_snow_enabled") == true
	var winter_visible: bool = tree_visual != null and berry_visual != null \
		and tree_visual.get_meta("id", "").contains("winter") \
		and berry_visual.get_meta("id", "") == "berry_thicket_snow"
	var winter_ground := false
	if world._terrain_material != null:
		var ground: Vector4 = world._terrain_material.get_shader_parameter("season_ground")
		winter_ground = ground.w > 0.4 and is_instance_valid(world._regional_dressing) and world._regional_dressing.season == 3
	_check(_state.get_season_index() == 3 and world._season == 3
		and snow_enabled and winter_visible and winter_ground,
		how + " v5 restores Winter terrain presentation, ground and foliage")
	var frost: Node3D = world._seasonal_deposits.get("frostcap")
	world.update_signature_prompts(_state.get_faction_leader(0))
	var frost_prompt := frost.get_node_or_null("Prompt") as Label3D if frost != null else null
	_check(frost_prompt != null and not frost_prompt.visible,
		how + " v5 keeps the claimed Winter deposit exhausted")
	var restored := {}
	var saddled := 0
	var winter_count := 0
	for animal: Node in _state.wildlife_container.get_children():
		var species: String = animal.animal_type
		if species in ["DEER", "BOAR", "TRICERATOPS"] and animal.owner_faction == 0 and animal._animal_pivot.has_node("Saddle"):
			saddled += 1
		if species in winter_homes:
			winter_count += 1
			restored[species] = animal.home_pos
			if species == "WINTER_MAMMOTH_ALPHA":
				_check(animal.is_rare_alpha and animal.scale.is_equal_approx(Vector3.ONE * 1.2),
					how + " v5 applies alpha scale once")
	_check(restored == winter_homes and winter_count == 2 and saddled == 3,
		how + " v5 retains both winter records and saddle visuals without duplicates")
	world._spawn_winter_encounters()
	_check(_state.wildlife_container.get_children().filter(func(animal: Node) -> bool:
		return animal.animal_type in ["WINTER_MAMMOTH_ALPHA", "WOOLLY_RHINOCEROS"]).size() == 2,
		how + " Winter refresh does not duplicate restored encounters")
	_verify_hunter_restore(how)
	_verify_phase_six_dressing(how)


func _hunter_has_capelet_and_weapon(unit: Node, check_hand_mesh: bool = true) -> bool:
	if not is_instance_valid(unit):
		return false
	var rig: Node = unit.get("_skinned_trial")
	if not is_instance_valid(rig):
		return false
	var skeleton: Node = rig.get("_skeleton")
	if not is_instance_valid(skeleton):
		return false
	var chest := skeleton.get_node_or_null("Chestwear") as Node3D
	var weapon := skeleton.get_node_or_null("Weapon") as Node3D
	var chest_item := chest.get_child(0) if chest != null and chest.get_child_count() > 0 else null
	if unit.get_equipped_weapon_id() != "STONE_SPEAR" or chest_item == null \
			or not _saved_gear_matches(chest_item, "res://assets/models/gear/seasonal/pelt_capelet_t2.glb", "wearables30"):
		return false
	if not check_hand_mesh:
		return true
	var spear := weapon.get_child(0) if weapon != null and weapon.get_child_count() > 0 else null
	return spear != null and _saved_gear_matches(spear, GameData.WEAPON_DEFS["STONE_SPEAR"]["glb_path"], "weapons30")


func _saved_gear_matches(item: Node, original: String, group: String) -> bool:
	# Verify the saved role/weapon resolves to the exact approved source table,
	# including explicit rollback. Do not accept any arbitrary mounted mesh.
	if "--legacy-" + group in OS.get_cmdline_user_args():
		return item.scene_file_path == original
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/entities/" + group + ".json"))
	var approved: Dictionary = table.get(original, {})
	if approved.is_empty():
		return false
	return item.scene_file_path == approved.path and FileAccess.get_sha256(approved.path) == approved.sha256


func _verify_hunter_restore(how: String) -> void:
	var hunter: Node
	for unit: Node in _state.get_faction_units(0):
		if int(unit.get("unit_id")) == _hunter_id:
			hunter = unit
			break
	_check(_hunter_has_capelet_and_weapon(hunter, false),
		how + " v5 restores the upgraded Hunter capelet and equipped spear while militia is called")
	if not is_instance_valid(hunter) or not _state.warhorn_active:
		return
	_state.combat_command_system.toggle_warhorn()
	_check(_hunter_has_capelet_and_weapon(hunter),
		how + " v5 equips the saved spear mesh with the capelet when the Hunter stands down")
	_state.combat_command_system.toggle_warhorn()


func _create_dressing_construction_fixture(colony: Node) -> void:
	var nav: RefCounted = _state.get_overhaul_navigation()
	var rng := RandomNumberGenerator.new()
	rng.seed = 608
	var point: Vector3 = Placement.dry_point(nav, _state.valley_layout,
		_state.valley_layout.camp_position(0), 90.0, 145.0, rng)
	if point == Vector3.INF:
		_check(false, "Settlement fixture finds a reachable dry outpost site")
		return
	var outpost: Node3D = colony.spawn_building("OUTPOST", point, 0.0, true)
	if outpost == null:
		_check(false, "Settlement fixture builds a completed outpost")
		return
	_check(true, "Settlement fixture builds a completed outpost")
	var root_props: Node3D = outpost.get("_settlement_props")
	var gate := root_props.get_node_or_null("outpost_gate") as Node3D if root_props != null else null
	if gate == null:
		_check(false, "Settlement fixture begins with an outpost gate in a clear slot")
		return
	_check(true, "Settlement fixture begins with an outpost gate in a clear slot")
	_dressing_outpost_position = outpost.global_position
	_dressing_blocked_slot = gate.global_position
	var neighbor: Node3D = colony.spawn_building("PALISADE_WALL", _dressing_blocked_slot, 0.0, false)
	if neighbor == null:
		_check(false, "Settlement fixture places a wall blueprint over an earlier prop slot")
		return
	_check(true, "Settlement fixture places a wall blueprint over an earlier prop slot")
	neighbor.call("advance_construction", float(neighbor.get("build_time")))
	_dressing_neighbor_position = neighbor.global_position
	for prop: Node3D in outpost._settlement_props.get_children():
		_dressing_prop_positions[prop.name] = prop.global_position
	_verify_phase_six_dressing("Later construction")


func _verify_phase_six_dressing(how: String) -> void:
	if _dressing_outpost_position == Vector3.INF or _dressing_neighbor_position == Vector3.INF:
		return
	var outpost: Node3D
	var neighbor: Node3D
	for building: Node3D in _state.get_faction_buildings(0, "OUTPOST", true):
		if building.global_position.distance_to(_dressing_outpost_position) < 0.25:
			outpost = building
	for candidate: Node3D in _state.get_faction_buildings(0, "PALISADE_WALL", true):
		if candidate.global_position.distance_to(_dressing_neighbor_position) < 0.25:
			neighbor = candidate
	if outpost == null or neighbor == null:
		_check(false, how + " v5 restores the construction/dressing fixture")
		return
	_check(true, how + " v5 restores the construction/dressing fixture")
	var props: Node3D = outpost.get("_settlement_props")
	var gate := props.get_node_or_null("outpost_gate") as Node3D if props != null else null
	_check(gate == null or gate.global_position.distance_to(_dressing_blocked_slot) > 1.0,
		how + " v5 moves the gate away from the later wall footprint")
	var nav: RefCounted = _state.get_overhaul_navigation()
	for id: String in _dressing_prop_positions:
		var prop := props.get_node_or_null(id) as Node3D if props != null else null
		if prop == null:
			_check(false, how + " v5 retains valid outpost prop " + id)
			continue
		var cell: Vector2i = nav.world_to_cell(prop.global_position)
		_check(prop.global_position.distance_to(_dressing_prop_positions[id]) < 0.1
			and not nav.is_cell_blocked(cell) and prop.position.z < outpost.get("physics_reach"),
			how + " v5 keeps " + id + " in its clear worker approach slot")
	var leader: Node3D = _state.get_faction_leader(0)
	var reach: float = float(neighbor.get("physics_reach")) + 4.0
	var route_found := false
	for offset: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		var target: Vector3 = nav.ground(neighbor.global_position + offset * reach)
		if nav.is_cell_blocked(nav.world_to_cell(target)):
			continue
		var request: int = nav.request_path(leader.global_position, target)
		nav.finish_routes_in_poll = true
		nav.poll()
		nav.finish_routes_in_poll = false
		var result: Variant = nav.take_path(request)
		if result != null and not (result["path"] as PackedVector3Array).is_empty():
			route_found = true
			break
	_check(route_found, how + " v5 preserves a worker approach and haul route to the later neighbor")


func _check_mounted_save(path: String) -> void:
	_state.start_new_campaign("Enoch", "Mounted Records", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID)
	_state.skip_awakening_guide()
	_state.bandit_grace_remaining = 100000.0
	_state.colony_simulation.auto_hysteresis = false
	var riding: Script = load("res://scripts/entities/ground_riding.gd")
	for fid in [0, 2]:
		_state.factions[fid]["level"] = 13
	var pen: Node3D = _state.faction_controllers[0].spawn_building("ANIMAL_PEN", _home(Vector3(26, 0, 12)), 0.0, true)
	var roost: Node3D = _state.faction_controllers[0].spawn_building("SKY_ROOST", _home(Vector3(44, 0, 30)), 0.0, true)
	var riders := {
		"mounted": _rider(0, "DEER", GameData.WarriorClass.SPEARMAN, pen.global_position, 600.0),
		"drilling": _rider(0, "TRICERATOPS", GameData.WarriorClass.JAVELINEER, pen.global_position, 212.5),
		"wounded": _rider(0, "BOAR", GameData.WarriorClass.SPEARMAN, pen.global_position, 600.0),
		"scout": _rider(0, "TERATORN", GameData.WarriorClass.ARCHER, roost.global_position, 600.0),
	}
	var ids := {}
	for key in riders:
		ids[key] = [int(riders[key].unit_id), int(riders[key].bonded_mount_id)]
	riders["mounted"].global_position = riders["mounted"]._bonded_mount.global_position
	riding.mount(riders["mounted"], riders["mounted"]._bonded_mount)
	riders["drilling"]._bonded_mount.missed_rations = 2
	riders["drilling"]._bonded_mount.mount_stamina = 0.25
	riders["scout"]._bonded_mount.flight_stamina = 0.5
	var downed: Node = riders["wounded"]
	downed.hp = 1.0
	downed.enter_wounded_state(1)
	var camp: Vector3 = _state.factions[2]["camp_position"]
	var rival_pen: Node3D = _state.faction_controllers[2].spawn_building("ANIMAL_PEN", _state.ground_for_overhaul(camp + Vector3(26, 0, 10)), 0.0, true)
	for key in ["recorded", "raider"]:
		var rider: Node = _rider(2, "TRICERATOPS" if key == "recorded" else "DEER", GameData.WarriorClass.SPEARMAN, rival_pen.global_position, 600.0)
		ids[key] = [int(rider.unit_id), int(rider.bonded_mount_id)]
	_state.faction_controllers[2]._mount_acquire_timer = 321.0
	_state.faction_controllers[3]._mount_acquire_timer = 654.0
	if _state.colony_simulation.is_simplified(3):
		_state.colony_simulation.release(_state, 3)
		_state.faction_controllers[3]._mount_acquire_timer = 654.0
	if not _state.colony_simulation.is_simplified(2):
		_state.colony_simulation.capture(_state, 2)
	var raiders: Array = _state.colony_simulation.take_members(2, 1, func(m: RefCounted) -> bool: return int(m.unit_id) == ids["raider"][0])
	_state.travelling_groups.launch_abstract_group(_state, "raid", 2, raiders, camp, _state.factions[4]["camp_position"], 4)
	for i in range(2):
		await process_frame
	var ledger: Array = _state.travelling_groups.build_ledger(_state)["mounts"].keys()
	ledger.sort()
	_check(_state.save_game(path), "Save a campaign with every kind of mounted record")
	var save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(not CampaignSave.unpack(save.duplicate(true)).is_empty(), "Every kind of mounted record is valid")
	_check(save["factions"]["3"].has("mount_acquire_timer") and save["colony_simulation"]["2"].has("mount_acquire_timer"),
		"Live and simplified rivals save their wait for another mount")
	_check_mounted_refusals(save, ids)

	for cold in [false, true]:
		if cold:
			_unmount()
			await process_frame
			_mount()
		else:
			await _wait_between_fixtures()
		_state.colony_simulation.auto_hysteresis = false
		_check(_state.load_game(path), "%s load of every kind of mounted record" % ("Cold" if cold else "Warm"))
		_check_mounted_restore(ids, ledger, cold)
	await _wait_between_fixtures()
	var old := save.duplicate(true)
	for unit in old["units"]:
		for key in ["bonded_mount_id", "riding_drill", "scout_task"]:
			unit.erase(key)
	for animal in old["wildlife"]:
		for key in ["bonded_rider_id", "missed_rations", "mount_stamina", "flight_state", "flight_stamina", "rider_unit_id"]:
			animal.erase(key)
	for member in old["colony_simulation"]["2"]["members"]:
		for key in ["bonded_mount_id", "riding_drill", "mount"]:
			member.erase(key)
	old["colony_simulation"]["2"].erase("mount_acquire_timer")
	old["travelling_groups"]["groups"] = {}
	old["factions"]["3"].erase("mount_acquire_timer")
	_write(path, JSON.stringify(old))
	_check(_state.load_game(path), "A v5 save without mounted records loads")
	var clean := true
	for unit in _state.get_faction_units(0, true):
		clean = clean and unit.bonded_mount_id == 0 and unit.riding_drill == 0.0 and unit.scout_task.is_empty()
	for animal in _state.wildlife_container.get_children():
		if animal.owner_faction == 0:
			clean = clean and animal.bonded_rider_id == 0 and animal.missed_rations == 0 and animal.mount_stamina == 1.0 \
				and (animal.flight == null or (animal.flight_state == "grounded" and animal.flight_stamina == 1.0))
	_check(clean and float(_state.colony_simulation.colonies[2]["mount_acquire_timer"]) > 1190.0,
		"Absent mounted fields take their defaults")
	_state.colony_simulation.auto_hysteresis = true


func _check_mounted_restore(ids: Dictionary, ledger: Array, cold: bool) -> void:
	var how := "cold" if cold else "warm"
	var found := {}
	for unit in _state.units_container.get_children():
		if not unit.is_queued_for_deletion():
			found[int(unit.unit_id)] = unit
	for key in ["mounted", "drilling", "wounded", "scout"]:
		var unit: Node = found.get(ids[key][0])
		_check(unit != null and unit.bonded_mount_id == ids[key][1] and is_instance_valid(unit._bonded_mount)
			and unit._bonded_mount.livestock_id == ids[key][1] and unit._bonded_mount._bonded_rider == unit,
			"The %s rider keeps the bond on a %s load" % [key, how])
		_check(unit != null and (unit._mounted == true) == (key == "mounted"), "The %s rider restores in the right place on a %s load" % [key, how])
	var drilling: Node = found[ids["drilling"][0]]
	_check(absf(drilling.riding_drill - 212.5) < 2.0 and drilling._bonded_mount.missed_rations == 2
		and absf(drilling._bonded_mount.mount_stamina - 0.25) < 0.1, "Drill, rations and stamina restore on a %s load" % how)
	_check(absf(found[ids["scout"][0]]._bonded_mount.flight_stamina - 0.5) < 0.1, "Flight stamina restores on a %s load" % how)
	var recorded: Dictionary = {}
	for rider: Dictionary in load("res://scripts/core/mounted_records.gd").riders(_state):
		recorded[int(rider["unit_id"])] = int(rider["mount"]["livestock_id"])
	_check(recorded == {ids["recorded"][0]: ids["recorded"][1], ids["raider"][0]: ids["raider"][1]}, "Recorded mounts restore on a %s load" % how)
	var now: Dictionary = _state.travelling_groups.build_ledger(_state)
	var restored: Array = now["mounts"].keys()
	restored.sort()
	_check(restored == ledger and (now["dupes"] as Array).is_empty(), "No mount is lost or copied on a %s load" % how)
	_check(_state.allocate_livestock_id() > ledger.max(), "New livestock IDs follow the recorded mounts on a %s load" % how)
	_check(absf(float(_state.colony_simulation.colonies[2]["mount_acquire_timer"]) - 321.0) < 3.0
		and absf(_state.faction_controllers[3]._mount_acquire_timer - 654.0) < 3.0, "Both waits restore on a %s load" % how)


func _check_mounted_refusals(save: Dictionary, ids: Dictionary) -> void:
	var unit := func(s: Dictionary, key: String) -> Dictionary:
		for u: Dictionary in s["units"]:
			if int(u["unit_id"]) == ids[key][0]:
				return u
		return {}
	var animal := func(s: Dictionary, key: String) -> Dictionary:
		for a: Dictionary in s["wildlife"]:
			if int(a.get("livestock_id", 0)) == ids[key][1]:
				return a
		return {}
	var member := func(s: Dictionary) -> Dictionary:
		for m: Dictionary in s["colony_simulation"]["2"]["members"]:
			if int(m["unit_id"]) == ids["recorded"][0]:
				return m
		return {}
	var raider := func(s: Dictionary) -> Dictionary:
		for g: Dictionary in s["travelling_groups"]["groups"].values():
			for m: Dictionary in g["members"]:
				if int(m["unit_id"]) == ids["raider"][0]:
					return m
		return {}
	var cases := {
		"a unit without its mount's bond": func(s: Dictionary) -> void: animal.call(s, "mounted")["bonded_rider_id"] = 0,
		"a mount without its rider's bond": func(s: Dictionary) -> void: unit.call(s, "mounted")["bonded_mount_id"] = 0; unit.call(s, "mounted")["riding_drill"] = 0.0,
		"a bond to a missing unit": func(s: Dictionary) -> void: animal.call(s, "drilling")["bonded_rider_id"] = 999999,
		"two mounts for one rider": func(s: Dictionary) -> void: animal.call(s, "drilling")["bonded_rider_id"] = ids["mounted"][0],
		"two riders for one mount": func(s: Dictionary) -> void: unit.call(s, "drilling")["bonded_mount_id"] = ids["mounted"][1],
		"a forager rider": func(s: Dictionary) -> void: unit.call(s, "mounted")["role"] = GameData.Role.FORAGER,
		"a Brute rider": func(s: Dictionary) -> void: unit.call(s, "mounted")["warrior_class"] = GameData.WarriorClass.BRUTE,
		"a Rank II rider": func(s: Dictionary) -> void: unit.call(s, "mounted")["melee_rank"] = 2,
		"a Rank I scout": func(s: Dictionary) -> void: unit.call(s, "scout")["ranged_rank"] = 1,
		"a child rider": func(s: Dictionary) -> void: unit.call(s, "drilling")["is_child"] = true,
		"a Triceratops below Level 12": func(s: Dictionary) -> void: s["factions"]["0"]["level"] = 11,
		"a rider of another tribe": func(s: Dictionary) -> void: unit.call(s, "mounted")["faction_id"] = 1,
		"a mount of another tribe": func(s: Dictionary) -> void: animal.call(s, "mounted")["owner_faction"] = 1,
		"an untrained bonded mount": func(s: Dictionary) -> void: animal.call(s, "drilling")["training_feeds"] = 1,
		"a young bonded mount": func(s: Dictionary) -> void: animal.call(s, "drilling")["maturity_remaining"] = 5.0,
		"a dead bonded mount": func(s: Dictionary) -> void: animal.call(s, "drilling")["hp"] = 0.0,
		"an undrilled rider in the saddle": func(s: Dictionary) -> void: unit.call(s, "mounted")["riding_drill"] = 599.0,
		"a wounded rider in the saddle": func(s: Dictionary) -> void: animal.call(s, "wounded")["rider_unit_id"] = ids["wounded"][0],
		"a stranger in the saddle": func(s: Dictionary) -> void: animal.call(s, "drilling")["rider_unit_id"] = ids["scout"][0],
		"one rider in two saddles": func(s: Dictionary) -> void: animal.call(s, "drilling")["rider_unit_id"] = ids["mounted"][0],
		"a negative rider": func(s: Dictionary) -> void: animal.call(s, "drilling")["rider_unit_id"] = -1,
		"a negative bond": func(s: Dictionary) -> void: unit.call(s, "drilling")["bonded_mount_id"] = -1,
		"drill past its length": func(s: Dictionary) -> void: unit.call(s, "mounted")["riding_drill"] = 600.5,
		"negative drill": func(s: Dictionary) -> void: unit.call(s, "drilling")["riding_drill"] = -1.0,
		"drill without a bond": func(s: Dictionary) -> void: _first_free_unit(s)["riding_drill"] = 5.0,
		"drill as text": func(s: Dictionary) -> void: unit.call(s, "drilling")["riding_drill"] = "long",
		"flight stamina above one": func(s: Dictionary) -> void: animal.call(s, "scout")["flight_stamina"] = 1.5,
		"an unknown flight state": func(s: Dictionary) -> void: animal.call(s, "scout")["flight_state"] = "diving",
		"a live unit that carries a recorded mount": func(s: Dictionary) -> void: unit.call(s, "mounted")["mount"] = member.call(s)["mount"].duplicate(true),
		"a scout task without drill": func(s: Dictionary) -> void: _give_task(unit.call(s, "scout"), "outbound", 20.0); unit.call(s, "scout")["riding_drill"] = 10.0,
		"a scout task on a Deer": func(s: Dictionary) -> void: _give_task(unit.call(s, "mounted"), "outbound", 20.0),
		"an unknown scout phase": func(s: Dictionary) -> void: _give_task(unit.call(s, "scout"), "lost", 20.0),
		"a scout lap past its length": func(s: Dictionary) -> void: _give_task(unit.call(s, "scout"), "circling", 21.0),
		"a recorded bond without its mount": func(s: Dictionary) -> void: member.call(s).erase("mount"),
		"a recorded mount without its bond": func(s: Dictionary) -> void: member.call(s)["bonded_mount_id"] = 0; member.call(s)["riding_drill"] = 0.0,
		"a recorded mount with another rider": func(s: Dictionary) -> void: member.call(s)["mount"]["bonded_rider_id"] = ids["raider"][0],
		"a recorded mount ridden by another": func(s: Dictionary) -> void: member.call(s)["mount"]["rider_unit_id"] = ids["raider"][0],
		"a recorded mount that is also live": func(s: Dictionary) -> void: member.call(s)["bonded_mount_id"] = ids["mounted"][1]; member.call(s)["mount"]["livestock_id"] = ids["mounted"][1],
		"one recorded mount in two records": func(s: Dictionary) -> void: raider.call(s)["bonded_mount_id"] = ids["recorded"][1]; raider.call(s)["mount"]["livestock_id"] = ids["recorded"][1],
		"a recorded mount with a position": func(s: Dictionary) -> void: member.call(s)["mount"]["pos"] = [0.0, 0.0, 0.0],
		"an untrained recorded mount": func(s: Dictionary) -> void: member.call(s)["mount"]["training_feeds"] = 1,
		"a young recorded mount": func(s: Dictionary) -> void: member.call(s)["mount"]["maturity_remaining"] = 5.0,
		"a dead recorded mount": func(s: Dictionary) -> void: member.call(s)["mount"]["hp"] = 0.0,
		"a recorded mount of another tribe": func(s: Dictionary) -> void: member.call(s)["mount"]["owner_faction"] = 3,
		"a wild recorded mount": func(s: Dictionary) -> void: member.call(s)["mount"]["owner_faction"] = -1,
		"an unknown recorded species": func(s: Dictionary) -> void: member.call(s)["mount"]["animal_type"] = "UNICORN",
		"a recorded species nobody rides": func(s: Dictionary) -> void: member.call(s)["mount"]["animal_type"] = "REEDJAW",
		"recorded rations out of range": func(s: Dictionary) -> void: member.call(s)["mount"]["missed_rations"] = 3,
		"recorded stamina out of range": func(s: Dictionary) -> void: member.call(s)["mount"]["mount_stamina"] = 1.5,
		"a recorded pen that is no position": func(s: Dictionary) -> void: member.call(s)["mount"]["pen_position"] = [1.0],
		"a recorded rider with a scout task": func(s: Dictionary) -> void: _give_task(member.call(s), "outbound", 20.0),
		"a recorded forager rider": func(s: Dictionary) -> void: member.call(s)["role"] = GameData.Role.FORAGER,
		"a recorded rival leader on a mount": func(s: Dictionary) -> void: member.call(s)["is_leader"] = true,
		"a recorded bird in the air": func(s: Dictionary) -> void: _record_bird(raider.call(s), "airborne"),
		"an air route without a bird": func(s: Dictionary) -> void: _group(s)["air_route"] = true; _group(s)["air_lap"] = 20.0; _group(s)["air_rest"] = 0.0,
		"a lap without an air route": func(s: Dictionary) -> void: _group(s)["air_lap"] = 20.0,
		"a negative wait in a faction": func(s: Dictionary) -> void: s["factions"]["3"]["mount_acquire_timer"] = -1.0,
		"a wait that is text in a faction": func(s: Dictionary) -> void: s["factions"]["3"]["mount_acquire_timer"] = "soon",
		"a negative wait in a colony": func(s: Dictionary) -> void: s["colony_simulation"]["2"]["mount_acquire_timer"] = -1.0,
		"a wait that is null in a colony": func(s: Dictionary) -> void: s["colony_simulation"]["2"]["mount_acquire_timer"] = null,
		"a fifth Triceratops rider": func(s: Dictionary) -> void: _add_pairs(s, ids, "drilling", 4),
		"a third scout": func(s: Dictionary) -> void: _add_pairs(s, ids, "scout", 2),
		"a fifth Triceratops across records and live riders": func(s: Dictionary) -> void: _add_recorded(s, member.call(s), 4),
	}
	for caption: String in cases:
		var broken := save.duplicate(true)
		cases[caption].call(broken)
		_check(CampaignSave.unpack(broken).is_empty(), "Refuse " + caption)
	for fixture in [["drilling", 3, "Four Triceratops riders"], ["scout", 1, "Two scouts"]]:
		var full := save.duplicate(true)
		_add_pairs(full, ids, fixture[0], fixture[1])
		_check(not CampaignSave.unpack(full).is_empty(), "%s are the cap" % fixture[2])


func _first_free_unit(s: Dictionary) -> Dictionary:
	for u: Dictionary in s["units"]:
		if int(u.get("bonded_mount_id", 0)) == 0:
			return u
	return {}


func _give_task(u: Dictionary, phase: String, lap: float) -> void:
	u["scout_task"] = {"target": [0.0, 0.0, 0.0], "home": [0.0, 0.0, 0.0], "phase": phase, "lap": lap}


func _record_bird(m: Dictionary, flight: String) -> void:
	m["mount"]["animal_type"] = "TERATORN"
	m["mount"]["flight_state"] = flight
	m["warrior_class"] = GameData.WarriorClass.ARCHER
	m["ranged_rank"] = 3


func _group(s: Dictionary) -> Dictionary:
	return s["travelling_groups"]["groups"].values()[0]


## Copy one live pair under new IDs.
func _add_pairs(s: Dictionary, ids: Dictionary, key: String, count: int) -> void:
	for i in range(count):
		for u: Dictionary in s["units"].duplicate():
			if int(u["unit_id"]) == ids[key][0]:
				var copy := u.duplicate(true)
				copy["unit_id"] = 700000 + i
				copy["bonded_mount_id"] = 600000 + i
				s["units"].append(copy)
		for a: Dictionary in s["wildlife"].duplicate():
			if int(a.get("livestock_id", 0)) == ids[key][1]:
				var copy := a.duplicate(true)
				copy["livestock_id"] = 600000 + i
				copy["bonded_rider_id"] = 700000 + i
				s["wildlife"].append(copy)


func _add_recorded(s: Dictionary, m: Dictionary, count: int) -> void:
	for i in range(count):
		var copy := m.duplicate(true)
		copy["unit_id"] = 700000 + i
		copy["bonded_mount_id"] = 600000 + i
		copy["mount"]["livestock_id"] = 600000 + i
		copy["mount"]["bonded_rider_id"] = 700000 + i
		copy["mount"]["rider_unit_id"] = 0
		s["colony_simulation"]["2"]["members"].append(copy)


func _rider(fid: int, species: String, cls: int, home: Vector3, drill: float) -> Node:
	var rider: Node = _state.faction_controllers[fid].spawn_colonist(_state.ground_for_overhaul(home + Vector3(6, 0, 6)),
		GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	rider.set_role_and_class(GameData.Role.WARRIOR, cls)
	rider.melee_rank = 3
	rider.ranged_rank = 3
	rider.recalculate_stats(true)
	rider.riding_drill = drill
	load("res://scripts/core/mounted_records.gd").unstow(_state, rider, {"animal_type": species, "hp": 60.0, "owner_faction": fid,
		"maturity_remaining": 0.0, "training_feeds": 2, "rider_unit_id": 0, "livestock_id": _state.allocate_livestock_id(),
		"bonded_rider_id": rider.unit_id, "missed_rations": 0, "mount_stamina": 1.0,
		"pen_position": CampaignSave.pack_position(home)}, true)
	return rider


func _wait_between_fixtures() -> void:
	# Let queued world nodes and their GPU buffers retire between independent fixtures.
	var was_paused: bool = _state.is_paused
	_state.is_paused = true
	for _frame in range(4):
		await process_frame
	_state.is_paused = was_paused


## W11: a save this build cannot load is reported as incompatible, never changed by reading,
## and kept as a copy when a new campaign saves over it.
func _check_livestock_fields(current: Dictionary) -> void:
	var owned: Array[int] = []
	var wild_flyer := -1
	for i in current["wildlife"].size():
		var animal: Dictionary = current["wildlife"][i]
		if int(animal.get("owner_faction", -1)) == 0:
			owned.append(i)
		elif animal["animal_type"] == "AZHDARCHID":
			wild_flyer = i
	if owned.size() != 3 or wild_flyer == -1:
		_check(false, "The save fixture has three owned mounts and a wild pterosaur")
		return
	var legacy := current.duplicate(true)
	for i in owned:
		var animal: Dictionary = legacy["wildlife"][i]
		for field in ["livestock_id", "bonded_rider_id", "missed_rations", "mount_stamina"]:
			animal.erase(field)
	var parsed := CampaignSave.unpack(legacy)
	_check(not parsed.is_empty() and parsed["wildlife"][owned[0]]["livestock_id"] == 1
		and parsed["wildlife"][owned[1]]["livestock_id"] == 2 and parsed["wildlife"][owned[2]]["livestock_id"] == 3,
		"Older v5 livestock without IDs are numbered in save order")
	var mixed := current.duplicate(true)
	mixed["wildlife"][owned[0]].erase("livestock_id")
	mixed["wildlife"][owned[1]]["livestock_id"] = 1.0
	mixed["wildlife"][owned[2]]["livestock_id"] = 2.0
	parsed = CampaignSave.unpack(mixed)
	_check(not parsed.is_empty() and parsed["wildlife"][owned[0]]["livestock_id"] == 3
		and typeof(parsed["wildlife"][owned[1]]["livestock_id"]) == TYPE_INT,
		"Missing IDs skip explicit IDs and JSON numeric IDs normalize to integers")
	var duplicate := current.duplicate(true)
	duplicate["wildlife"][owned[1]]["livestock_id"] = duplicate["wildlife"][owned[0]]["livestock_id"]
	_check(CampaignSave.unpack(duplicate).is_empty(), "Duplicate livestock IDs are rejected")
	for fixture in [["livestock_id", 0], ["livestock_id", 1.5], ["livestock_id", "4"], ["missed_rations", 3],
			["missed_rations", -1], ["mount_stamina", -0.01], ["mount_stamina", 1.01], ["mount_stamina", null],
			["bonded_rider_id", 1], ["flight_state", "airborne"], ["flight_stamina", 1.0]]:
		var invalid := current.duplicate(true)
		invalid["wildlife"][owned[0]][fixture[0]] = fixture[1]
		_check(CampaignSave.unpack(invalid).is_empty(), "Reject invalid livestock %s value %s" % fixture)
	for field in ["livestock_id", "flight_state", "flight_stamina"]:
		var invalid := current.duplicate(true)
		var wild_values := {"livestock_id": 12, "flight_state": "airborne", "flight_stamina": 0.6}
		invalid["wildlife"][wild_flyer][field] = wild_values[field]
		_check(CampaignSave.unpack(invalid).is_empty(), "Reject owned-livestock field %s on wild flyers" % field)


func _check_version_gate(current: Dictionary) -> void:
	var gate := "user://version-gate-%d.json" % Time.get_ticks_usec()
	var newer := CampaignSave.VERSION + 1
	var future := current.duplicate(true)
	future["version"] = newer
	var text := JSON.stringify(future)
	_write(gate, text)
	var modified := FileAccess.get_modified_time(gate)
	var result: Dictionary = _state.read_campaign_save(gate)
	_check(result.get("incompatible", false) == true and int(result.get("version", 0)) == newer
		and not result.has("data") and str(result.get("error", "")).contains("incompatible"),
		"A newer save version reads as incompatible")
	_check(not _state.load_game(gate), "An incompatible save does not load")
	_check(FileAccess.get_file_as_string(gate) == text and FileAccess.get_modified_time(gate) == modified,
		"Reading and loading an incompatible save leave the file unchanged")
	var keep := CampaignStorage.preserved_copy_path(gate, newer)
	_check(_state.save_game(gate) and FileAccess.get_file_as_string(keep) == text,
		"Saving over an incompatible file first keeps it as a .v%d copy" % newer)
	var written: Variant = JSON.parse_string(FileAccess.get_file_as_string(gate))
	_check(written is Dictionary and int(written["version"]) == CampaignSave.VERSION and _state.read_campaign_save(gate).has("data"),
		"The replacement is a loadable version 5 save")
	_check(_state.save_game(gate) and FileAccess.get_file_as_string(keep) == text, "Later saves leave the kept copy alone")
	for version in range(1, CampaignSave.VERSION):
		var legacy := current.duplicate(true)
		legacy["version"] = version
		if version == 1:
			legacy.erase("version")
		var old_text := JSON.stringify(legacy)
		_write(gate, old_text)
		_check(_state.read_campaign_save(gate).get("incompatible", false) and not _state.load_game(gate)
			and FileAccess.get_file_as_string(gate) == old_text, "Version %d is incompatible and stays intact" % version)
		var old_copy := CampaignStorage.preserved_copy_path(gate, version)
		_check(_state.save_game(gate) and FileAccess.get_file_as_string(old_copy) == old_text,
			"Only an explicit save replaces version %d and keeps a copy" % version)
		DirAccess.remove_absolute(old_copy)
	for layout_id in CampaignSave.RETIRED_LAYOUTS:
		var retired := current.duplicate(true)
		retired["valley_layout_id"] = layout_id
		var old_text := JSON.stringify(retired)
		_write(gate, old_text)
		_check(_state.read_campaign_save(gate).get("incompatible", false) and not _state.load_game(gate)
			and FileAccess.get_file_as_string(gate) == old_text, "%s v5 reads as incompatible and stays intact" % layout_id)
		var old_copy := CampaignStorage.preserved_copy_path(gate, CampaignSave.VERSION, layout_id)
		_check(_state.save_game(gate) and FileAccess.get_file_as_string(old_copy) == old_text,
			"Explicit save keeps a named copy of the retired layout")
		DirAccess.remove_absolute(old_copy)
	for invalid in [null, {}, [42], [{"resource": "faith", "amount": 1, "pos": [0, 1, 2]}],
			[{"resource": "wood", "amount": -1, "pos": [0, 0, 0]}],
			[{"resource": "stone", "amount": 2, "pos": [0, "bad", 0]}]]:
		var broken := current.duplicate(true)
		broken["harvest_pieces"] = invalid
		_write(gate, JSON.stringify(broken))
		_check(not _state.load_game(gate), "Reject malformed loose material before changing live state")
	for bad: Dictionary in [{"pn:999": {"hits_left": 0, "respawn_at_hour": 0.0}}, {"pn:5": {"hits_left": 2, "respawn_at_hour": 0.0}}]:
		var broken := current.duplicate(true)
		broken["player_resource_nodes"] = bad
		var broken_text := JSON.stringify(broken)
		_write(gate, broken_text)
		_check(not _state.load_game(gate) and FileAccess.get_file_as_string(gate) == broken_text,
			"A player_resource_nodes block with an unknown id or an oversized pickup is refused: %s" % JSON.stringify(bad))
	_check(not CampaignSave.is_loadable_version(0) and CampaignSave.is_loadable_version(CampaignSave.OLDEST_LOADABLE_VERSION)
		and CampaignSave.saved_version({"version": 4.5}) == -1 and CampaignSave.saved_version([]) == -1,
		"Version gate rejects invalid version numbers")
	DirAccess.remove_absolute(gate)
	DirAccess.remove_absolute(keep)


func _same_player_nodes(expected: Dictionary) -> bool:
	if _state.player_resource_nodes.size() != expected.size():
		return false
	for id: String in expected:
		var got: Dictionary = _state.player_resource_nodes.get(id, {})
		var hits_differ: bool = int(got.get("hits_left", -1)) != int(expected[id]["hits_left"])
		if hits_differ or absf(float(got.get("respawn_at_hour", -1.0)) - float(expected[id]["respawn_at_hour"])) > 0.01:
			return false
	return true


func _home(offset: Vector3) -> Vector3:
	return _state.ground_for_overhaul(_state.valley_layout.camp_position(0) + offset)


func _write(path: String, contents: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_check(false, "Could not rewrite the temporary fixture")
		return
	file.store_string(contents)
	file.close()


func _check_guide_reward() -> void:
	_state.hud_controller.hide()
	_state.tutorial_step = 5
	_state.tutorial_assigned_role = true
	_state.tutorial_cleaved = true
	_state.tutorial_thrown = true
	_state.tutorial_ordered = true
	var resources: Dictionary = _state.factions[0]["resources"]
	var before := resources.duplicate()
	_state._process(0.36)
	_check(_state.tutorial_completed, "Guide completes while the HUD is hidden")
	for key in ["food", "wood", "flint"]:
		var reward := 5.0 if key == "flint" else 10.0
		_check(is_equal_approx(float(resources[key]), float(before[key]) + reward), "Guide pays the expected " + key + " reward")
	var after := resources.duplicate()
	_state._process(0.36)
	_check(resources == after, "Guide reward is paid once")


func _check_combat() -> void:
	if _state.warhorn_active:
		_state.combat_command_system.toggle_warhorn()
	var ally: Node = _state.faction_controllers[0]
	var rival: Node = _state.faction_controllers[2]
	var center := _home(Vector3(62, 0, 32))
	var civilian: Node = ally.spawn_colonist(center, GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.FORAGER)
	civilian.base_melee_stat = 10.0
	civilian.recalculate_stats(true)
	var opponent: Node = rival.spawn_colonist(center + Vector3.RIGHT, GameData.Lineage.SWIFT_KIN, GameData.Gender.MALE, GameData.Role.FORAGER)
	opponent.armor = 0.0
	_state.set_diplomatic_state(0, 2, GameData.DiplomaticState.AT_WAR)
	var before: float = opponent.hp
	civilian._process_tribal_ai(0.0)
	_check(is_equal_approx(before - float(opponent.hp), 3.78), "Cornered adult civilian delivers the baseline unarmed strike")
	_check(is_equal_approx(float(civilian._attack_cd), 1.15), "Unarmed strike uses the baseline cooldown")

	var brute: Node = ally.spawn_colonist(center + Vector3(0, 0, 8), GameData.Lineage.GOLIATH, GameData.Gender.MALE, GameData.Role.WARRIOR)
	brute.base_hp_stat = 100.0
	brute.base_melee_stat = 10.0
	brute.set_role_and_class(GameData.Role.WARRIOR, GameData.WarriorClass.BRUTE)
	_check(is_equal_approx(float(brute.max_hp), 207.0), "Fixed Goliath Brute derives baseline maximum HP")
	var wall: Node = rival.spawn_building("PALISADE_WALL", brute.global_position + Vector3.RIGHT, 0.0, true)
	before = wall.hp
	brute._engage_building(wall)
	_check(is_equal_approx(before - float(wall.hp), 31.438125), "Brute retains the baseline multiplier against buildings")

	var impact: Vector3 = opponent.global_position + Vector3.UP
	var projectile: Node = load("res://scripts/entities/projectile_3d.gd").spawn(brute, 0, impact - Vector3.RIGHT, impact, 12.0)
	_state.units_container.remove_child(brute)
	brute.free()
	opponent.armor = 10.0
	before = opponent.hp
	projectile.global_position = impact
	projectile.velocity = Vector3.ZERO
	projectile.gravity = 0.0
	projectile._physics_process(0.016)
	_check(is_equal_approx(before - float(opponent.hp), 7.5), "Projectile retains faction attribution and armor mitigation after its shooter is freed")


func _check_leader_damage() -> void:
	var player: Node = _state.player_controller
	var leader: Node = player.leader_unit
	var rival: Node = _state.faction_controllers[2]
	leader.global_position = _home(Vector3(68, 0, -30))
	_state.spatial_index.update_unit(leader)
	var target: Node = rival.spawn_colonist(leader.global_position, GameData.Lineage.SWIFT_KIN,
		GameData.Gender.MALE, GameData.Role.FORAGER)
	target.armor = 10.0
	target.hp = 100.0
	leader.equip_loadout("GREAT_SPEAR")
	leader.attack_damage = 20.0
	leader.ranged_attack_damage = 16.0
	_state.factions[0]["patron_god"] = GameData.PatronGod.SOL_KAR
	_state.time_of_day = 12.0
	player._attack_cd = 0.0
	var damage: float = player._melee_base_damage()
	_check(is_equal_approx(damage, 30.0), "Daylight boosts the base damage before physical force")
	load("res://scripts/entities/unit_combat_ai.gd").apply_melee_damage(leader, target, damage, 0, player._fighter_weapon(), false, 0.0)
	_check(is_equal_approx(float(target.hp), 74.5) and not target.is_dead,
		"Daylight melee at unit force applies 30 raw and 25.5 after armor and leaves a living target")

	_state.factions[0]["patron_god"] = GameData.PatronGod.VALK_TOR
	player._javelin_cd = 0.0
	var projectiles: Node = _state.projectiles_container
	var previous_count := projectiles.get_child_count()
	player._try_throw_javelin()
	_check(player.is_javelin_held() and projectiles.get_child_count() == previous_count,
		"Javelin starts in hand before the release tick")
	# Step the release clock directly to keep AI and other projectiles out of this damage fixture.
	for frame in 20:
		if player._advance_javelin_throw(1.0 / 60.0):
			player._release_throw(true)
			break
	if projectiles.get_child_count() == previous_count + 1:
		var javelin: Node = projectiles.get_child(previous_count)
		_check(javelin.proj_type == "JAVELIN" and is_equal_approx(float(javelin.damage), 25.0),
			"Valk-Tor javelin launches with 25 raw damage from the ranged stat")
		javelin.global_position = target.global_position + Vector3.UP
		javelin.velocity = Vector3.ZERO
		javelin.gravity = 0.0
		javelin._physics_process(0.016)
		_check(is_equal_approx(float(target.hp), 54.0) and javelin.is_queued_for_deletion(),
			"Javelin contact applies 20.5 after armor and consumes the projectile")
	else:
		_check(false, "Leader launches one javelin")

	var boar: Node = _state.world_node._spawn_animal("BOAR", leader.global_position + Vector3(3, 0, 0))
	boar.take_damage(12.0, leader, 0)
	_check(is_equal_approx(float(boar.hp), 73.0), "Ordinary boar takes 12 raw damage without mitigation")
	player._blessing_cd = 0.0
	player._try_god_blessing()
	_check(is_equal_approx(float(target.hp), 16.5) and is_equal_approx(float(boar.hp), 31.0),
		"Valk-Tor blessing applies 42 raw, 37.5 after human armor, and 42 to ordinary wildlife")


## Job 29: deferred Faith (the default) keeps a save's Faith, patron and tenets but applies none of them.
func _check_faith_deferral() -> void:
	if Data.FAITH_ENABLED:
		_check(Data.patron_of({"patron_god": GameData.PatronGod.SOL_KAR}) == GameData.PatronGod.SOL_KAR
			and Data.active_resource_keys().has("faith") and Data.tenets_of({"tenets": ["KINSHIP"]}) == ["KINSHIP"],
			"Faith switch on: patrons and tenets apply and Faith is a live resource")
		return
	_state.start_new_campaign("Enoch", "Faith Deferral Probe", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID)
	var f0: Dictionary = _state.factions[0]
	f0["resources"]["faith"] = 42.0
	f0["patron_god"] = GameData.PatronGod.KRAG_UL
	f0["tenets"] = ["ANCESTRAL_STONE", "KINSHIP"]
	_check(Data.patron_of(f0) == GameData.PatronGod.NONE and not _state.has_tenet(0, "ANCESTRAL_STONE")
		and not Data.active_resource_keys().has("faith"),
		"Deferred Faith keeps a stored patron and tenets but applies neither")
	_state.add_resource(0, "faith", 10.0, "BLESSING")
	_state.add_resource(0, "faith", -5.0)
	_check(is_equal_approx(float(f0["resources"]["faith"]), 42.0), "Deferred Faith neither grows nor drains")
	_state.select_player_patron(GameData.PatronGod.SOL_KAR)
	_state.set_player_tenet("KINSHIP", false)
	_check(int(f0["patron_god"]) == GameData.PatronGod.KRAG_UL and (f0["tenets"] as Array).size() == 2,
		"Patron and tenet choices are refused while Faith is deferred")
	f0["resources"]["wood"] = 10.0
	f0["resources"]["stone"] = 10.0
	_check(not _state.can_afford(0, {"wood": 12, "stone": 12}, true), "A stored Ancestral Stone gives no building discount")
	_check(Data.without_deferred_costs({"food": 8, "faith": 5}) == {"food": 8}, "Captive enlightenment drops its Faith cost")
	var wall: Node = _state.faction_controllers[0].spawn_building("PALISADE_WALL", _home(Vector3(32.0, 0, 0)), 0.0, true)
	_check(is_equal_approx(float(wall.max_hp), float(GameData.BUILDINGS["PALISADE_WALL"]["max_hp"])),
		"A stored Krag-Ul adds no building HP")
	f0["patron_god"] = int(_state.factions[4]["patron_god"])
	f0["tenets"] = ["PEACEFUL_OFFERING"]
	var bd: Dictionary = _state.get_diplomatic_opinion_breakdown(0, 4)
	_check(int(bd["god"]) == 0 and int(bd["tenets"]) == 0 and int(bd["peaceful_offering"]) == 0,
		"Shared gods and tenets add no opinion while Faith is deferred")
	var zealot := -1
	for fid: int in _state.factions:
		if int(_state.factions[fid].get("ai_personality", -1)) == GameData.AIPersonality.ZEALOT:
			zealot = fid
	var faith_demands := 0
	for raid_id in 40:
		if str(load("res://scripts/core/raid_parley_rules.gd").offer(_state, {"home_fid": zealot, "id": raid_id})["resource"]) == "faith":
			faith_demands += 1
	_check(zealot > 0 and faith_demands == 0, "Raiders never demand Faith while it is deferred, even from a Zealot tribe")
	f0["patron_god"] = GameData.PatronGod.KRAG_UL
	f0["tenets"] = ["ANCESTRAL_STONE", "KINSHIP"]
	var path := "user://faith-deferral-%d.json" % Time.get_ticks_usec()
	_check(_state.save_game(path) and _state.load_game(path), "Save and load with deferred Faith")
	f0 = _state.factions[0]
	_check(is_equal_approx(float(f0["resources"]["faith"]), 42.0) and int(f0["patron_god"]) == GameData.PatronGod.KRAG_UL
		and (f0["tenets"] as Array) == ["ANCESTRAL_STONE", "KINSHIP"],
		"A save keeps the faith key, patron and tenets unchanged while Faith is deferred")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _check_slice_0a() -> void:
	_state.start_new_campaign("Enoch", "Slice0A Probe", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID)

	# (g) Diplomatic opinion breakdown matches get_diplomatic_opinion() across states & tenets
	_state.factions[0]["patron_god"] = int(_state.factions[4]["patron_god"])
	_state.factions[0]["tenets"] = ["PEACEFUL_OFFERING"]
	for fid in range(1, 5):
		var bd: Dictionary = _state.get_diplomatic_opinion_breakdown(0, fid)
		var expected_sum: int = int(bd["god"]) + int(bd["tenets"]) + int(bd["peaceful_offering"]) + int(bd["actions"]) + int(bd["state_bound"])
		_check(expected_sum == int(bd["total"]), "Opinion breakdown sums cleanly to total for faction %d" % fid)
		_check(int(bd["total"]) == _state.get_diplomatic_opinion(0, fid), "Opinion breakdown total matches get_diplomatic_opinion for faction %d" % fid)
	var neutral_bd: Dictionary = _state.get_diplomatic_opinion_breakdown(0, 4)
	if Data.FAITH_ENABLED:
		_check(int(neutral_bd["god"]) == 30 and int(neutral_bd["peaceful_offering"]) == 15, "Breakdown exposes god and peaceful_offering bonuses")
	else:
		_check(int(neutral_bd["god"]) == 0 and int(neutral_bd["peaceful_offering"]) == 0, "Breakdown keeps god and peaceful_offering at zero while Faith is deferred")
	_state.set_diplomatic_state(0, 4, GameData.DiplomaticState.AT_WAR)
	var war_bd: Dictionary = _state.get_diplomatic_opinion_breakdown(0, 4)
	_check(int(war_bd["total"]) == -35 and int(war_bd["state_bound"]) < 0, "AT_WAR opinion cap is captured in state_bound")
	_check(
		int(war_bd["god"]) + int(war_bd["tenets"]) + int(war_bd["peaceful_offering"]) + int(war_bd["actions"]) + int(war_bd["state_bound"]) == int(war_bd["total"]),
		"AT_WAR opinion breakdown sums to total"
	)

	# (e) Succession creates the selection ring, preserves gear, and clears raid and retreat flags.
	var colony: Node = _state.faction_controllers[0]
	var heir: Node = colony.spawn_colonist(_home(Vector3(12, 0, 0)), GameData.Lineage.CRAG_BORN, GameData.Gender.FEMALE, GameData.Role.FORAGER)
	heir.is_raiding = true
	heir._retreating_to_heal = true
	heir.has_armor = false
	heir.has_equipped_weapon = false
	_check(heir._selection_ring == null, "Non-leader starts without _selection_ring")
	heir.promote_to_player_leader()
	_check(heir._selection_ring != null and is_instance_valid(heir._selection_ring), "promote_to_player_leader creates _selection_ring")
	_check(not heir.has_armor and not heir.has_equipped_weapon and heir.get_equipped_weapon_id() == "UNARMED",
		"Succession preserves the heir's unarmed loadout")
	_check(not heir.is_raiding and not heir._retreating_to_heal, "promote_to_player_leader clears raiding and retreat state")

	# (f) Replacement Campfire updates camp_position after original Campfire is destroyed
	var orig_camp_pos := _home(Vector3(16.0, 0, 0))
	var camp_a: Node = colony.spawn_building("CAMPFIRE", orig_camp_pos, 0.0, true)
	_state.factions[0]["is_founded"] = true
	_state.factions[0]["camp_position"] = orig_camp_pos
	camp_a.take_damage(camp_a.max_hp + 50.0, 5)
	_check(camp_a.is_destroyed, "Original Campfire enters destroyed state")
	var new_camp_pos := _home(Vector3(30, 0, -4))
	var camp_b: Node = colony.spawn_building("CAMPFIRE", new_camp_pos, 0.0, false)
	camp_b.advance_construction(camp_b.build_time + 1.0)
	var updated_camp: Vector3 = _state.factions[0]["camp_position"]
	_check(updated_camp.distance_to(new_camp_pos) < 0.05, "Completed replacement Campfire updates camp_position")

	# (d) Pause and campaign_finished freeze entity ticks, rubble sinking, and PlayerController cooldowns
	var pc: Node = _state.player_controller
	pc._dash_cd = 1.5
	pc._attack_cd = 0.4
	pc._javelin_cd = 1.0
	pc._blessing_cd = 10.0
	pc._harvest_cd = 0.4
	var sink_before: float = float(camp_a._sink_timer)
	heir._attack_cd = 2.0
	var wild: Node = _state.wildlife_container.get_child(0)
	wild._attack_cd = 1.2
	_state.is_paused = true
	camp_a._physics_process(0.5)
	heir._physics_process(0.5)
	wild._physics_process(0.5)
	pc._physics_process(0.5)
	_check(is_equal_approx(float(camp_a._sink_timer), sink_before), "Paused rubble does not tick _sink_timer")
	_check(is_equal_approx(float(heir._attack_cd), 2.0), "Paused HumanUnit does not tick cooldowns")
	_check(is_equal_approx(float(wild._attack_cd), 1.2), "Paused WildlifeEntity does not tick cooldowns")
	_check(
		is_equal_approx(float(pc._dash_cd), 1.5) and is_equal_approx(float(pc._attack_cd), 0.4)
		and is_equal_approx(float(pc._javelin_cd), 1.0) and is_equal_approx(float(pc._blessing_cd), 10.0)
		and is_equal_approx(float(pc._harvest_cd), 0.4),
		"Paused PlayerController does not tick cooldowns"
	)
	_state.is_paused = false
	_state.campaign_finished = true
	camp_a._physics_process(0.5)
	heir._physics_process(0.5)
	wild._physics_process(0.5)
	pc._physics_process(0.5)
	_check(is_equal_approx(float(camp_a._sink_timer), sink_before), "campaign_finished freezes rubble _sink_timer")
	_check(is_equal_approx(float(heir._attack_cd), 2.0), "campaign_finished freezes HumanUnit ticks")
	_check(is_equal_approx(float(wild._attack_cd), 1.2), "campaign_finished freezes WildlifeEntity ticks")
	_check(
		is_equal_approx(float(pc._dash_cd), 1.5) and is_equal_approx(float(pc._attack_cd), 0.4)
		and is_equal_approx(float(pc._javelin_cd), 1.0) and is_equal_approx(float(pc._blessing_cd), 10.0)
		and is_equal_approx(float(pc._harvest_cd), 0.4),
		"campaign_finished freezes PlayerController cooldowns"
	)
	_state.campaign_finished = false

	# (a) RAZE conquest frees living enemy leader
	var rival1_leader: Node = _state.get_faction_leader(1)
	_check(rival1_leader != null and not rival1_leader.is_dead, "Rival 1 has a living leader before RAZE")
	for b in _state.get_faction_buildings(1, "CAMPFIRE", true):
		b.take_damage(b.max_hp + 50.0, 0)
	for b in _state.get_faction_buildings(1, "SACRED_TOTEM", true):
		b.take_damage(b.max_hp + 50.0, 0)
	_check(_state._conquest_pending_factions.has(1), "Destroying rival 1 Campfire+Totem triggers conquest while leader lives")
	_state.resolve_conquest(1, "RAZE")
	_check(_state.factions[1]["is_defeated"] == true, "RAZE marks rival 1 defeated")
	_check(rival1_leader.is_queued_for_deletion(), "RAZE queues living enemy leader for deletion")
	_check(_state.get_faction_units(1, true).is_empty(), "RAZE leaves no living units in faction 1")

	# (b) Third-party rival wipe marks is_defeated = true and allows victory
	var victory_events: Array[String] = []
	var on_victory := func(reason: String): victory_events.append(reason)
	_state.victory_achieved.connect(on_victory)
	# These tribes have lost their settlement anchors, so a fallen leader ends the tribe.
	for fid in [2, 3, 4]:
		for kind in ["CAMPFIRE", "SACRED_TOTEM"]:
			for building in _state.get_faction_buildings(fid, kind, true):
				_state.buildings_container.remove_child(building)
				building.queue_free()
	var rival2_leader: Node = _state.get_faction_leader(2)
	rival2_leader.is_dead = true
	_state.trigger_conquest_if_eligible(2, 5)
	_check(_state.factions[2]["is_defeated"] == true and not _state._conquest_pending_factions.has(2), "Cavemen eliminating rival 2 marks it defeated without conquest modal")

	var rival3_leader: Node = _state.get_faction_leader(3)
	rival3_leader.is_dead = true
	_state.trigger_conquest_if_eligible(3, -1)
	_check(_state.factions[3]["is_defeated"] == true and not _state._conquest_pending_factions.has(3), "Wildlife eliminating rival 3 marks it defeated without conquest modal")

	var rival4_leader: Node = _state.get_faction_leader(4)
	rival4_leader.is_dead = true
	_state.trigger_conquest_if_eligible(4, 2)
	_check(_state.factions[4]["is_defeated"] == true, "Non-allied rival eliminating rival 4 marks it defeated")
	_check(_state.campaign_finished and victory_events.size() == 1, "Victory triggers cleanly once all rivals are defeated including third-party wipes")
	_state.victory_achieved.disconnect(on_victory)

	# (c) Field aid without Shaman Shack does not freeze being_rescued, Shaman claim clears on interruption,
	#     and wounded defection triggers defeat when no healthy player units remain
	await _wait_between_fixtures()
	_state.start_new_campaign("Enoch", "Wounded Probe", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID)
	var p_leader: Node = _state.get_faction_leader(0)
	var p_colony: Node = _state.faction_controllers[0]
	var rebel_unit: Node = p_colony.spawn_colonist(p_leader.global_position + Vector3(1.5, 0.0, 0.0), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.FORAGER)
	rebel_unit.enter_wounded_state()
	var timer_before_aid: float = float(rebel_unit.wounded_timer)
	_state.player_controller._try_interact_or_harvest()
	_check(not rebel_unit.being_rescued, "Field aid without Shaman Shack does not freeze being_rescued")
	_check(float(rebel_unit.wounded_timer) > timer_before_aid, "First field aid applies one-time stabilization")
	var timer_after_first: float = float(rebel_unit.wounded_timer)
	_state.player_controller._try_interact_or_harvest()
	_check(is_equal_approx(float(rebel_unit.wounded_timer), timer_after_first), "Repeated field aid cannot extend wounded_timer indefinitely")
	rebel_unit._physics_process(1.0)
	_check(float(rebel_unit.wounded_timer) < timer_after_first, "Wounded timer keeps ticking after field aid without a shack")

	var shaman: Node = p_colony.spawn_colonist(p_leader.global_position + Vector3(8.0, 0.0, 0.0), GameData.Lineage.CRAG_BORN, GameData.Gender.FEMALE, GameData.Role.SHAMAN)
	rebel_unit.claim_rescue(shaman, 1.5)
	_check(rebel_unit.being_rescued, "Shaman claim marks wounded unit as being_rescued")
	shaman.set_role_and_class(GameData.Role.FORAGER)
	rebel_unit._physics_process(0.1)
	_check(not rebel_unit.being_rescued, "Shaman role change clears being_rescued automatically")

	var defeat_events: Array[String] = []
	var on_defeat := func(reason: String): defeat_events.append(reason)
	_state.defeat_triggered.connect(on_defeat)
	for u in _state.get_faction_units(0, true):
		u.is_dead = true
	rebel_unit.wounded_timer = 0.05
	rebel_unit._physics_process(0.1)
	_check(_state.campaign_finished and defeat_events.size() == 1, "Wounded defection triggers defeat when no healthy player units remain")
	_state.defeat_triggered.disconnect(on_defeat)


func _check_slice_0b() -> void:
	# Keep the timed guard lane reproducible across generated resource layouts and AI rolls.
	seed(48119)
	_state.start_new_campaign("Enoch", "Slice0B Probe", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID, true, 48119)
	var colony: Node = _state.faction_controllers[0]
	var leader: Node = _state.get_faction_leader(0)
	var base := _home(Vector3(20, 0, 2))
	_state.factions[0]["is_founded"] = true
	_state.factions[0]["camp_position"] = base

	# 1. Warrior & Watchtower engage hostile Wildlife (WOLF) without errors
	var wolf_script: Script = load("res://scripts/entities/wildlife_entity.gd") as Script
	var wolf := CharacterBody3D.new()
	wolf.set_script(wolf_script)
	_state.wildlife_container.add_child(wolf)
	wolf.setup("WOLF", base + Vector3(2.0, 0.0, 0.0))
	wolf.set_physics_process(false)

	var guard: Node = colony.spawn_colonist(base, GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	guard.set_role_and_class(GameData.Role.WARRIOR, GameData.WarriorClass.SPEARMAN)
	guard.squad_order = GameData.SquadOrder.GUARD_BASE
	var wolf_hp_before: float = float(wolf.hp)
	for i in 100:
		if wolf.hp < wolf_hp_before:
			break
		await physics_frame
	if wolf.hp >= wolf_hp_before:
		print("Guard probe seed %d, guard %s, wolf %s, weapon %s, target is wolf %s" % [
			_state.campaign_seed, guard.global_position, wolf.global_position,
			guard.get_equipped_weapon_id(), guard._scan_wild == wolf])
	_check(float(wolf.hp) < wolf_hp_before, "Guard warrior closes on a hostile Wolf and lands a timed strike")

	var tower: Node = colony.spawn_building("WATCHTOWER", base + Vector3(0.0, 0.0, 8.0), 0.0, true)
	var wt_target: Node3D = tower._find_nearest_hostile(22.0)
	_check(wt_target == wolf, "Watchtower acquires hostile Wolf as target")
	var proj_count_before: int = _state.projectiles_container.get_child_count()
	tower._watchtower_cd = 0.0
	tower._physics_process(0.016)
	_check(_state.projectiles_container.get_child_count() > proj_count_before, "Watchtower fires arrow at hostile Wolf")
	# Ensure Watchtower damaging Wolf does not set BuildingEntity as _target_unit
	wolf.take_damage(5.0, tower, 0)
	_check(wolf._target_unit != tower, "Watchtower hit does not assign BuildingEntity as wildlife _target_unit")
	wolf._physics_process(0.016)

	# 2. Stoneknapper balances STONE and FLINT instead of locking onto one forever
	for n in _state.resources_container.get_children():
		if is_instance_valid(n) and (n.get_meta("node_type", "") == "STONE" or n.get_meta("node_type", "") == "FLINT"):
			_state.resources_container.remove_child(n)
			n.queue_free()
	var knap_camp := _home(Vector3(-80, 0, 30))
	_state.factions[0]["camp_position"] = knap_camp
	var stone_node := Node3D.new()
	stone_node.set_meta("node_type", "STONE")
	_state.resources_container.add_child(stone_node)
	stone_node.global_position = knap_camp + Vector3(2.0, 0.0, 0.0)
	var flint_node := Node3D.new()
	flint_node.set_meta("node_type", "FLINT")
	_state.resources_container.add_child(flint_node)
	flint_node.global_position = knap_camp + Vector3(-2.0, 0.0, 0.0)
	_state.factions[0]["resources"]["stone"] = 20.0
	_state.factions[0]["resources"]["flint"] = 5.0
	var knapper: Node = colony.spawn_colonist(knap_camp, GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.STONEKNAPPER)
	knapper._day_work_routine(0.1)
	_check(knapper._target_node == flint_node, "Stoneknapper picks FLINT when flint stockpile is lower than stone")
	knapper.global_position = flint_node.global_position
	knapper._day_work_routine(3.5)
	_check(knapper._carry_type == "flint" and float(knapper._carry_amount) > 0.0, "Stoneknapper gathers flint")
	_state.factions[0]["resources"]["flint"] = 30.0
	knapper.global_position = knap_camp
	knapper._day_work_routine(0.1)
	_check(knapper._target_node == null, "Stoneknapper clears _target_node on drop-off")
	knapper._day_work_routine(0.1)
	_check(knapper._target_node == stone_node, "Stoneknapper switches to STONE when stone stockpile is lower than flint")
	stone_node.free()
	knapper._day_work_routine(0.1)
	_check(knapper._target_node == flint_node, "Stoneknapper reassigns after its resource is freed between work updates")

	# 3. The Warhorn mobilises eligible adults with their own work kits.
	var child: Node = colony.spawn_colonist(base + Vector3(4.0, 0.0, 0.0), GameData.Lineage.CRAG_BORN, GameData.Gender.FEMALE, GameData.Role.FORAGER, false, true)
	var archer_civ: Node = colony.spawn_colonist(base + Vector3(5.0, 0.0, 0.0), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.FORAGER, false, false)
	archer_civ.warrior_class = GameData.WarriorClass.ARCHER
	archer_civ.recalculate_stats(false)
	_state.combat_command_system.toggle_warhorn()
	_check(_state.warhorn_active, "Warhorn activated")
	_check(child._get_class_key() == "FORAGER" and not child._is_warhorn_militia(), "Warhorn does NOT arm children")
	_check(archer_civ._get_class_key() == "FORAGER" and archer_civ._get_effective_warrior_class() == -1
		and is_equal_approx(float(archer_civ.attack_range), 1.9), "Warhorn militia use their work kit and tool reach")
	_state.combat_command_system.toggle_warhorn()

	# 4. Tech Tier upgrade advances tech_tier & Leader weapon_tier without upgrading ordinary living warriors until crafted
	colony.spawn_building("CRAFTING_PIT", base + Vector3(8.0, 0.0, 0.0), 0.0, true)
	for rk in ["wood", "stone", "flint", "hide", "bone"]:
		_state.factions[0]["resources"][rk] = 100.0
	_state.factions[0]["stockpile"]["spears"] = 0
	_state.factions[0]["level"] = 4
	var spear_before_tier: int = int(guard.weapon_tier)
	var upgraded: bool = colony.upgrade_stone_age_tier()
	_check(upgraded and int(_state.factions[0]["tech_tier"]) == 2, "upgrade_stone_age_tier advances faction tech_tier to 2")
	_check(int(leader.weapon_tier) == 2, "Leader auto-scales to new weapon_tier")
	_check(int(guard.weapon_tier) == spear_before_tier, "Living ordinary warrior keeps old weapon_tier until crafted gear is equipped")
	_state.factions[0]["stockpile"]["spears"] = 1
	guard.try_equip_from_stockpile()
	_check(int(guard.weapon_tier) == 2 and int(_state.factions[0]["stockpile"]["spears"]) == 0, "Living warrior upgrades weapon_tier by consuming crafted stockpile")

	# 5. HumanUnit & WildlifeEntity stay clamped inside World_state.valley_layout.unit_half_extent
	var beyond: float = _state.valley_layout.unit_half_extent + 6.0
	guard.global_position = _state.ground_for_overhaul(Vector3(beyond, 0, -beyond))
	guard.velocity = Vector3(10.0, 0.0, -10.0)
	guard._physics_process(0.1)
	_check(absf(guard.global_position.x) <= _state.valley_layout.unit_half_extent + 0.01 and absf(guard.global_position.z) <= _state.valley_layout.unit_half_extent + 0.01, "HumanUnit XZ stays clamped inside world bounds")
	wolf.global_position = _state.ground_for_overhaul(Vector3(-beyond, 0, beyond))
	wolf.velocity = Vector3(-10.0, 0.0, 10.0)
	wolf._physics_process(0.1)
	_check(absf(wolf.global_position.x) <= _state.valley_layout.unit_half_extent + 0.01 and absf(wolf.global_position.z) <= _state.valley_layout.unit_half_extent + 0.01, "WildlifeEntity XZ stays clamped inside world bounds")

	# 6. ANCESTRAL_STONE discounts buildings (is_building=true) ONLY, not crafting/tier/gifts (is_building=false)
	_state.factions[0]["tenets"] = ["ANCESTRAL_STONE"]
	_state.factions[0]["resources"]["wood"] = 10.0
	_state.factions[0]["resources"]["stone"] = 10.0
	if Data.FAITH_ENABLED:
		_check(_state.can_afford(0, {"wood": 12, "stone": 12}, true), "ANCESTRAL_STONE discounts building wood/stone cost (-20%)")
	else:
		_check(not _state.can_afford(0, {"wood": 12, "stone": 12}, true), "A stored ANCESTRAL_STONE gives no building discount while Faith is deferred")
	_check(not _state.can_afford(0, {"wood": 12, "stone": 12}, false), "ANCESTRAL_STONE does NOT discount non-building wood/stone costs")
	_check(not _state.can_afford(0, {"wood": 12, "stone": 12}), "Default can_afford does NOT apply building discount")

	# 7. Vertical projectile (horiz == 0) spawns/flies cleanly, and swept segment catches fast low-FPS hits
	var proj_script: Script = load("res://scripts/entities/projectile_3d.gd") as Script
	var eye: Vector3 = leader.global_position + Vector3.UP * 2.0
	var vert_proj: Node3D = proj_script.spawn(leader, 0, eye, eye + Vector3.UP * 6.0, 10.0, 20.0, "ARROW", 1, false)
	_check(vert_proj != null, "Vertical projectile spawns cleanly without look_at error")
	vert_proj._physics_process(0.05)
	if is_instance_valid(vert_proj) and not vert_proj.is_queued_for_deletion():
		vert_proj.queue_free()

	var rival_fc: Node = _state.faction_controllers[1]
	_state.set_diplomatic_state(0, 1, GameData.DiplomaticState.AT_WAR)
	var target_u: Node = rival_fc.spawn_colonist(_home(Vector3(18, 0, -12)), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.FORAGER)
	target_u.armor = 0.0
	var t_hp_before: float = float(target_u.hp)
	var aim: Vector3 = target_u.global_position + Vector3.UP
	var fast_proj: Node3D = proj_script.spawn(leader, 0, aim - Vector3.RIGHT * 4.0, aim + Vector3.RIGHT * 4.0, 15.0, 32.0, "JAVELIN", 1, false)
	fast_proj.gravity = 0.0
	fast_proj.velocity = Vector3(32.0, 0.0, 0.0)
	# Single 0.25s step moves 8m from x=36 to x=44 right through target at x=40
	fast_proj._physics_process(0.25)
	_check(float(target_u.hp) < t_hp_before, "Swept projectile segment detects hit at low FPS without tunneling")

	# 8. Post-truce civilian _self_defense_target clears, Campfire heals only at Dusk & doesn't stack,
	#    and toggle_fire_at_will propagates to newly assigned warriors
	var civ: Node = colony.spawn_colonist(target_u.global_position + Vector3.RIGHT * 1.5, GameData.Lineage.CRAG_BORN, GameData.Gender.FEMALE, GameData.Role.FORAGER)
	civ._self_defense_target = target_u
	civ._self_defense_timer = 5.0
	_state.set_diplomatic_state(0, 1, GameData.DiplomaticState.NEUTRAL)
	var truce_hp_before: float = float(target_u.hp)
	civ._process_tribal_ai(0.016)
	_check(civ._self_defense_target == null and is_equal_approx(float(target_u.hp), truce_hp_before), "Civilian clears _self_defense_target and stops attacking after truce")

	_state.combat_command_system.toggle_fire_at_will()
	_check(not _state.combat_command_system.global_fire_at_will, "Fire-at-will toggled off")
	civ.set_role_and_class(GameData.Role.WARRIOR, GameData.WarriorClass.ARCHER)
	_check(not civ.fire_at_will, "Newly assigned warrior inherits faction fire_at_will state")
	_state.combat_command_system.toggle_fire_at_will()

	var camp1: Node = colony.spawn_building("CAMPFIRE", Vector3(-60.0, 0.0, -60.0), 0.0, true)
	var camp2: Node = colony.spawn_building("CAMPFIRE", Vector3(-58.0, 0.0, -60.0), 0.0, true)
	var hurt_u: Node = colony.spawn_colonist(Vector3(-59.0, 0.0, -60.0), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.FORAGER)
	hurt_u.hp = hurt_u.max_hp * 0.5
	var hp_day_before: float = float(hurt_u.hp)
	_state.current_phase = GameData.SchedulePhase.DAY_WORK
	camp1._dusk_heal_timer = camp1.DUSK_HEAL_INTERVAL
	camp1._physics_process(0.1)
	_check(is_equal_approx(float(hurt_u.hp), hp_day_before), "Campfire does not heal during DAY_WORK")
	_state.current_phase = GameData.SchedulePhase.DUSK_HEARTH
	camp1._dusk_heal_timer = camp1.DUSK_HEAL_INTERVAL
	camp2._dusk_heal_timer = camp2.DUSK_HEAL_INTERVAL
	camp1._physics_process(0.1)
	camp2._physics_process(0.1)
	_check(is_equal_approx(float(hurt_u.hp), hp_day_before + 5.0), "Campfire heals at Dusk and does not stack linearly across overlapping Campfires")

	_state.current_phase = GameData.SchedulePhase.DAY_WORK
	var prayer_site: Vector3 = _state.factions[0]["camp_position"] + Vector3.RIGHT
	var shaman: Node = colony.spawn_colonist(prayer_site, GameData.Lineage.CRAG_BORN,
		GameData.Gender.FEMALE, GameData.Role.SHAMAN)
	var faith_before: float = _state.factions[0]["resources"]["faith"]
	var interval := 4.0 * GameData.DAILY_INTERVAL_MULT
	shaman._day_work_routine(interval - 0.1)
	_check(float(_state.factions[0]["resources"]["faith"]) == faith_before, "Faith waits for a full prayer interval")
	shaman._day_work_routine(0.2)
	if Data.FAITH_ENABLED:
		_check(float(_state.factions[0]["resources"]["faith"]) > faith_before, "A completed prayer accrues Faith")
	else:
		_check(float(_state.factions[0]["resources"]["faith"]) == faith_before, "A completed prayer accrues no Faith while it is deferred")

	child.growth_progress = 1.0 - 1.0 / 3600.0
	child._physics_process(0.5)
	_check(child.is_child, "A child remains young just before three game days")
	child._physics_process(0.6)
	_check(not child.is_child, "A child matures after three game days")


func _find_unit_by_id(uid: int) -> Node:
	if _state.units_container == null:
		return null
	for u in _state.units_container.get_children():
		if is_instance_valid(u) and int(u.get("unit_id")) == uid:
			return u
	return null


func _check_slice_0c(path: String) -> void:
	_state.start_new_campaign("Enoch", "Slice0C Probe", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID)
	var colony: Node = _state.faction_controllers[0]
	var pc: Node = _state.player_controller

	# A. Destroyed/rubble buildings (damage_stage == 3) excluded from get_faction_buildings() & save/load, and hp clamp on load
	var rubble_hut: Node = colony.spawn_building("SLEEPING_HUT", _home(Vector3(20.0, 0, 0)), 0.0, true)
	colony.spawn_building("PALISADE_WALL", _home(Vector3(26.0, 0, 0)), 0.2, true)
	rubble_hut.take_damage(rubble_hut.max_hp + 100.0, 5)
	_check(rubble_hut.is_destroyed and int(rubble_hut.damage_stage) == 3, "Destroyed building enters rubble stage 3")
	_check(_state.get_faction_buildings(0, "SLEEPING_HUT", false).is_empty(), "Rubble building excluded from get_faction_buildings()")
	_check(_state.save_game(path), "Save succeeds with rubble building present")
	var snap_a: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var saved_player_huts := 0
	for bd in snap_a["buildings"]:
		if int(bd["faction_id"]) == 0 and str(bd["building_type"]) == "SLEEPING_HUT":
			saved_player_huts += 1
		if int(bd["faction_id"]) == 0 and str(bd["building_type"]) == "PALISADE_WALL":
			bd["hp"] = 9999.0
	_check(saved_player_huts == 0, "Rubble building is not written to save payload")
	_write(path, JSON.stringify(snap_a))
	_check(_state.load_game(path), "Reload succeeds with over-max building HP fixture")
	var reloaded_walls: Array = _state.get_faction_buildings(0, "PALISADE_WALL", true)
	_check(reloaded_walls.size() == 1 and is_equal_approx(float(reloaded_walls[0].hp), float(reloaded_walls[0].max_hp)), "Building restore_snapshot clamps hp to max_hp")
	_check(_state.get_faction_buildings(0, "SLEEPING_HUT", false).is_empty(), "No rubble building remains after load")

	await _wait_between_fixtures()
	# B. Live KRAG_UL building max_hp scaling & clamp + PatronGod / Tenet persistence
	var base_wall_hp: float = float(GameData.BUILDINGS["PALISADE_WALL"]["max_hp"])
	var wall_full: Node = reloaded_walls[0]
	colony = _state.faction_controllers[0]
	var wall_half: Node = colony.spawn_building("PALISADE_WALL", _home(Vector3(32.0, 0, 0)), 0.0, true)
	wall_half.hp = wall_half.max_hp * 0.5
	wall_half.sync_visual_from_state()
	if not Data.FAITH_ENABLED:
		# Job 29: a stored Krag-Ul and tenets survive a save but leave building HP alone.
		_state.factions[0]["patron_god"] = GameData.PatronGod.KRAG_UL
		_state.factions[0]["tenets"] = ["ANCESTRAL_STONE", "KINSHIP"]
		for b in _state.get_faction_buildings(0):
			if b.has_method("recalculate_max_hp"):
				b.recalculate_max_hp(true)
		_check(is_equal_approx(float(wall_full.max_hp), base_wall_hp) and is_equal_approx(float(wall_half.hp), base_wall_hp * 0.5),
			"A stored KRAG_UL leaves building max_hp and hp unchanged while Faith is deferred")
		_check(_state.save_game(path) and _state.load_game(path), "Save/load a stored PatronGod and Tenets while Faith is deferred")
		_check(int(_state.factions[0]["patron_god"]) == GameData.PatronGod.KRAG_UL
			and (_state.factions[0]["tenets"] as Array) == ["ANCESTRAL_STONE", "KINSHIP"],
			"A stored patron and tenets persist across save/load while Faith is deferred")
		for wb in _state.get_faction_buildings(0, "PALISADE_WALL", true):
			_check(is_equal_approx(float(wb.max_hp), base_wall_hp), "Building max_hp stays at base after reload while Faith is deferred")
	else:
		_state.select_player_patron(GameData.PatronGod.KRAG_UL)
		_check(is_equal_approx(float(wall_full.max_hp), base_wall_hp * 1.25) and is_equal_approx(float(wall_full.hp), base_wall_hp * 1.25), "KRAG_UL scales existing full-HP building max_hp and hp by 1.25x")
		_check(is_equal_approx(float(wall_half.max_hp), base_wall_hp * 1.25) and is_equal_approx(float(wall_half.hp), base_wall_hp * 1.25 * 0.5), "KRAG_UL preserves damaged building HP ratio")
		_state.select_player_patron(GameData.PatronGod.VALK_TOR)
		_check(is_equal_approx(float(wall_full.max_hp), base_wall_hp) and float(wall_full.hp) <= float(wall_full.max_hp) + 0.001, "Switching away from KRAG_UL reverts building max_hp and clamps hp")
		_check(is_equal_approx(float(wall_half.max_hp), base_wall_hp) and is_equal_approx(float(wall_half.hp), base_wall_hp * 0.5), "Switching away from KRAG_UL preserves damaged building ratio")
		_state.select_player_patron(GameData.PatronGod.KRAG_UL)
		_state.set_player_tenet("ANCESTRAL_STONE", true)
		_state.set_player_tenet("KINSHIP", true)
		_check(_state.save_game(path) and _state.load_game(path), "Save/load PatronGod and Tenets")
		_check(int(_state.factions[0]["patron_god"]) == GameData.PatronGod.KRAG_UL, "KRAG_UL patron persists across save/load")
		var loaded_tenets: Array = _state.factions[0]["tenets"]
		_check(loaded_tenets.has("ANCESTRAL_STONE") and loaded_tenets.has("KINSHIP") and loaded_tenets.size() == 2, "Adopted tenets persist across save/load")
		for wb in _state.get_faction_buildings(0, "PALISADE_WALL", true):
			_check(is_equal_approx(float(wb.max_hp), base_wall_hp * 1.25) and float(wb.hp) <= float(wb.max_hp) + 0.001, "KRAG_UL building max_hp and hp clamp hold after reload")

	await _wait_between_fixtures()
	# C. captured_cavemen, craft_queue, blessing_cooldown, transient cooldown resets, unit buffs/carry/daily flags, and faction AI timers
	colony = _state.faction_controllers[0]
	pc = _state.player_controller
	_state.factions[0]["captured_cavemen"] = 3
	_state.factions[0]["craft_queue"] = ["spears", "armor"]
	pc._blessing_cd = 11.5
	pc._dash_cd = 1.6
	pc._dash_timer = 0.15
	pc._attack_cd = 0.35
	pc._javelin_cd = 0.85
	pc._harvest_cd = 0.30
	var worker: Node = colony.spawn_colonist(_home(Vector3(14.0, 0, 0)), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.STONEKNAPPER)
	var worker_id: int = int(worker.unit_id)
	worker._dusk_eaten_today = 2
	worker._night_morale_today = 2
	worker._buff_timer = 7.5
	worker._buff_speed_mult = 1.35
	worker._buff_armor_bonus = 6.0
	worker._carry_type = "flint"
	worker._carry_amount = 4.0
	var rival1_leader: Node = _state.get_faction_leader(1)
	var rival1_leader_id: int = int(rival1_leader.unit_id)
	rival1_leader._leader_blessing_cd = 12.25
	var fc1: Node = _state.faction_controllers[1]
	var fc5: Node = _state.faction_controllers[5]
	fc1._raid_cooldown = 33.5
	fc1._diplomacy_event_cd = 19.0
	fc5._caveman_spawn_timer = 17.5
	_check(_state.save_game(path), "Save succeeds with full Slice 0C runtime state")
	var snap_c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))

	# Mutate live values to prove load restores from snapshot rather than leaking live state
	pc._blessing_cd = 1.0
	pc._dash_cd = 1.9
	pc._attack_cd = 0.4
	pc._javelin_cd = 0.9
	pc._harvest_cd = 0.4
	fc1._raid_cooldown = 1.0
	fc5._caveman_spawn_timer = 1.0
	_check(_state.load_game(path), "Reload restores Slice 0C runtime state")
	_check(int(_state.factions[0]["captured_cavemen"]) == 3, "captured_cavemen persists across save/load")
	_check(_state.factions[0]["craft_queue"] == ["spears", "armor"], "craft_queue persists across save/load")
	_check(is_equal_approx(float(pc._blessing_cd), 11.5), "PlayerController _blessing_cd persists across save/load")
	_check(
		is_equal_approx(float(pc._dash_cd), 0.0) and is_equal_approx(float(pc._dash_timer), 0.0)
		and is_equal_approx(float(pc._attack_cd), 0.0) and is_equal_approx(float(pc._javelin_cd), 0.0)
		and is_equal_approx(float(pc._harvest_cd), 0.0),
		"Transient PlayerController cooldowns reset cleanly on load"
	)
	var r_worker: Node = _find_unit_by_id(worker_id)
	_check(r_worker != null, "Saved worker restored by unit_id")
	if r_worker != null:
		_check(int(r_worker._dusk_eaten_today) == 2 and int(r_worker._night_morale_today) == 2, "Unit daily eat & morale flags persist")
		_check(
			is_equal_approx(float(r_worker._buff_timer), 7.5)
			and is_equal_approx(float(r_worker._buff_speed_mult), 1.35)
			and is_equal_approx(float(r_worker._buff_armor_bonus), 6.0),
			"Unit buff timer, speed multiplier, and armor bonus persist"
		)
		_check(str(r_worker._carry_type) == "flint" and is_equal_approx(float(r_worker._carry_amount), 4.0), "Unit carried resource persists")
	var r_rival1_leader: Node = _find_unit_by_id(rival1_leader_id)
	_check(r_rival1_leader != null and is_equal_approx(float(r_rival1_leader._leader_blessing_cd), 12.25), "Rival leader _leader_blessing_cd persists")
	_check(
		is_equal_approx(float(_state.faction_controllers[1]._raid_cooldown), 33.5)
		and is_equal_approx(float(_state.faction_controllers[1]._diplomacy_event_cd), 19.0)
		and is_equal_approx(float(_state.faction_controllers[5]._caveman_spawn_timer), 17.5),
		"FactionController AI raid/diplomacy/caveman timers persist"
	)

	await _wait_between_fixtures()
	# D. Mismatched non-zero player_leader_id rejected without mutating live campaign
	var bad_leader_snap: Dictionary = snap_c.duplicate(true)
	bad_leader_snap["player_leader_id"] = 999999
	var live_leader_before: Node = _state.get_faction_leader(0)
	var live_captured_before: int = int(_state.factions[0]["captured_cavemen"])
	_write(path, JSON.stringify(bad_leader_snap))
	_check(not _state.load_game(path), "Mismatched non-zero player_leader_id is rejected")
	_check(
		_state.get_faction_leader(0) == live_leader_before and int(_state.factions[0]["captured_cavemen"]) == live_captured_before,
		"Rejected mismatched player_leader_id leaves live campaign untouched"
	)

	# E. Wounded / healing / revolting unit states persist across save/load
	colony = _state.faction_controllers[0]
	var u_wounded: Node = colony.spawn_colonist(Vector3(10.0, 0.0, 56.0), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.FORAGER)
	var u_wounded_id: int = int(u_wounded.unit_id)
	u_wounded.enter_wounded_state()
	u_wounded.apply_field_aid()
	var wounded_t_saved: float = float(u_wounded.wounded_timer)
	var u_healing: Node = colony.spawn_colonist(Vector3(12.0, 0.0, 56.0), GameData.Lineage.CRAG_BORN, GameData.Gender.FEMALE, GameData.Role.FORAGER)
	var u_healing_id: int = int(u_healing.unit_id)
	u_healing.enter_wounded_state()
	u_healing.send_to_shaman_shack(Vector3(12.0, 0.0, 58.0))
	var u_revolt: Node = colony.spawn_colonist(Vector3(14.0, 0.0, 56.0), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.FORAGER)
	var u_revolt_id: int = int(u_revolt.unit_id)
	u_revolt.is_revolting = true
	u_revolt.faction_id = -2
	u_revolt.original_faction_id = 0
	u_revolt.morale = 12.0
	_check(_state.save_game(path) and _state.load_game(path), "Save/load succeeds with wounded, healing, and revolting units")
	var rw: Node = _find_unit_by_id(u_wounded_id)
	var rh: Node = _find_unit_by_id(u_healing_id)
	var rr: Node = _find_unit_by_id(u_revolt_id)
	_check(
		rw != null and rw.is_wounded and not rw.is_healing_in_shack and int(rw.faction_id) == -3
		and int(rw.original_faction_id) == 0 and rw._field_aid_applied and is_equal_approx(float(rw.wounded_timer), wounded_t_saved),
		"Wounded unit state, timer, and field-aid flag persist"
	)
	_check(
		rh != null and rh.is_wounded and rh.is_healing_in_shack and rh.being_rescued
		and int(rh.faction_id) == -3 and int(rh.original_faction_id) == 0,
		"Healing-in-shack unit state persists"
	)
	_check(
		rr != null and rr.is_revolting and int(rr.faction_id) == -2
		and int(rr.original_faction_id) == 0 and is_equal_approx(float(rr.morale), 12.0),
		"Revolting unit state persists"
	)

	await _wait_between_fixtures()
	# F. Multi-tribe + faction-6 pending_conquests persistence across cold load
	var defector: Node = _state.faction_controllers[0].spawn_colonist(Vector3(8.0, 0.0, 56.0), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.FORAGER)
	_state.found_rebel_faction(defector)
	_check(bool(_state.factions[6]["is_founded"]), "Outcast Rebels (faction 6) founded for conquest persistence test")
	for cid in [1, 2, 6]:
		var cl: Node = _state.get_faction_leader(cid)
		_check(cl != null, "Faction %d has a leader before triggering conquest" % cid)
		if cl != null:
			cl.is_dead = true
		_state.trigger_conquest_if_eligible(cid, 0)
	_check(
		_state._conquest_pending_factions.has(1) and _state._conquest_pending_factions.has(2) and _state._conquest_pending_factions.has(6),
		"Multi-tribe + faction-6 conquests queued"
	)
	_check(_state.save_game(path), "Save succeeds with multi-tribe + faction-6 pending_conquests")
	_unmount()
	await _wait_between_fixtures()
	_mount()
	_check(_state.load_game(path), "Cold load restores multi-tribe + faction-6 pending_conquests")
	_check(
		_state._conquest_pending_factions.has(1) and _state._conquest_pending_factions.has(2) and _state._conquest_pending_factions.has(6)
		and _state.is_paused,
		"All three pending conquests (1, 2, 6) and conquest pause restore on cold load"
	)
	_state.resolve_conquest(1, "RAZE")
	_state.resolve_conquest(2, "TRIBUTARY")
	_check(_state.get_diplomatic_state(0, 2) == GameData.DiplomaticState.TRIBUTARY
		and _state.get_faction_leader(2) != null, "Tributary conquest appoints a surviving leader")
	_state.resolve_conquest(6, "RAZE")
	_check(_state._conquest_pending_factions.is_empty() and not _state.is_paused, "Resolving all restored conquests clears queue and pause")

	await _wait_between_fixtures()
	# G. AwakeningGuide steps 1, 2, 4, and skip persist across save/load
	_state.start_new_campaign("Enoch", "Guide Persistence", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID)
	_check(is_equal_approx(float(_state.player_controller._blessing_cd), 0.0), "start_new_campaign resets PlayerController _blessing_cd")
	_check(_state.save_game(path) and _state.load_game(path), "Save/load guide step 1")
	_check(_state.tutorial_step == 1 and not _state.tutorial_skipped and not _state.tutorial_completed, "AwakeningGuide step 1 persists")
	await _wait_between_fixtures()
	_state.tutorial_step = 2
	_check(_state.save_game(path) and _state.load_game(path), "Save/load guide step 2")
	_check(_state.tutorial_step == 2 and not _state.tutorial_skipped, "AwakeningGuide step 2 persists")
	await _wait_between_fixtures()
	_state.tutorial_step = 3
	_state.tutorial_harvested = true
	_state.tutorial_harvest_count = 3
	_state.factions[0]["is_founded"] = true
	_state.factions[0]["level"] = 2
	_check(_state.save_game(path) and _state.load_game(path), "Save/load guide step 3")
	_check(_state.tutorial_step == 3 and _state.tutorial_harvested and _state.tutorial_harvest_count == 3, "AwakeningGuide step 3 persists")
	var step3_hut: Node = _state.faction_controllers[0].spawn_building("SLEEPING_HUT", _home(Vector3(6.0, 0.0, 12.0)), 0.0, false)
	var step3_shack: Node = _state.faction_controllers[0].spawn_building("SHAMAN_SHACK", _home(Vector3(-8.0, 0.0, 12.0)), 0.0, true)
	_state._process(0.36)
	_check(_state.tutorial_step == 3 and not step3_hut.is_constructed and step3_shack.is_constructed, "Unfinished Sleeping Hut blueprint keeps AwakeningGuide at step 3")
	step3_hut.advance_construction(step3_hut.build_time + 1.0)
	_state._process(0.36)
	_check(step3_hut.is_constructed and _state.tutorial_step == 3, "Completed housing and healing keep the guide at step 3 until the first weapon")
	var guide_leader: Node3D = _state.get_faction_leader(0)
	var guide_faction: Node = _state.faction_controllers[0]
	var guide_bench: Node3D = guide_faction.spawn_building("WEAPON_BENCH", guide_leader.global_position + Vector3(0.0, 0.0, 2.0), 0.0, true)
	_check(guide_faction.queue_craft("wooden_clubs", guide_bench), "Craft the guide's first weapon at a completed station")
	_state._process(0.36)
	_check(_state.tutorial_step == 4, "At Level 2, a crafted weapon and completed housing and healing advance the guide to step 4")
	_state.skip_awakening_guide()
	_check(_state.save_game(path) and _state.load_game(path), "Save/load guide skip")
	_check(_state.tutorial_skipped and not _state.tutorial_completed and _state.bandit_grace_remaining > 0.0, "AwakeningGuide skip and Peace Buffer persist")

	await _wait_between_fixtures()
	# H. Synchronous player leader succession prevents 1-frame leaderless save window
	_state.start_new_campaign("Enoch", "Succession Sync", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID)
	var old_leader: Node = _state.get_faction_leader(0)
	var heir: Node = _state.faction_controllers[0].spawn_colonist(_home(Vector3(6.0, 0, 0)), GameData.Lineage.CRAG_BORN, GameData.Gender.FEMALE, GameData.Role.WARRIOR,
		false, false, false, "", "", {"skin_tone": "pale", "face_preset": "clay_split"})
	var heir_id: int = int(heir.unit_id)
	old_leader.skin_tone = "dark"
	old_leader.face_preset = "ochre_mask"
	old_leader.take_damage(9999.0, null, 5)
	_check(old_leader.is_dead, "Old player leader dies on lethal hit")
	_check(_state.get_faction_leader(0) == heir and heir.is_leader and heir.is_player_controlled, "Successor is promoted synchronously with zero leaderless frame")
	_check(heir.skin_tone == "pale" and heir.face_preset == "clay_split" and heir._skinned_trial != null
		and heir._skinned_trial.look_key == "pale/clay_split", "The successor keeps their own skin tone and face, not the fallen Chieftain's")
	_check(_state.player_controller.leader_unit == heir, "PlayerController attaches promoted successor synchronously")
	_check(_state.save_game(path), "Immediate same-frame save after leader death succeeds")
	var succ_snap: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(int(succ_snap.get("player_leader_id", 0)) == heir_id, "Same-frame save records successor as player_leader_id")
	_check(_state.load_game(path) and int(_state.get_faction_leader(0).unit_id) == heir_id, "Reloading same-frame succession save restores promoted leader")
	_check(_state.get_faction_leader(0).skin_tone == "pale" and _state.get_faction_leader(0).face_preset == "clay_split",
		"A warm load keeps the successor's own look")

	await _wait_between_fixtures()
	# I. O17 Roaming feral, subdued feral, and Healing Shack captive save round-trip + malformed refusals
	var FeralRec = preload("res://scripts/core/feral_recruitment.gd")
	_state.start_new_campaign("Enoch", "O17 Feral Save", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID)
	var fc_o17: Node = _state.faction_controllers[0]
	var shack_o17: Node3D = fc_o17.spawn_building("SHAMAN_SHACK", _home(Vector3(10.0, 0.0, 8.0)), 0.0, true) as Node3D
	var ferals_o17: Array = _state.get_faction_units(-1, true)
	_check(ferals_o17.size() >= 4, "O17 save fixture has at least 4 roaming ferals")
	if ferals_o17.size() >= 4 and shack_o17 != null:
		var f_wary: Node = ferals_o17[0]
		f_wary.feral_state = "wary"
		f_wary.food_offer_count = 2
		f_wary.food_offer_cd = 7.5
		var f_subdued: Node = ferals_o17[1]
		FeralRec.subdue_feral(_state, f_subdued, 0)
		var f_cap_heal: Node = ferals_o17[2]
		FeralRec.subdue_feral(_state, f_cap_heal, 0)
		FeralRec.deliver_to_shack(_state, f_cap_heal, shack_o17)
		f_cap_heal.captive_resistance = 68.0
		var f_cap_ok: Node = ferals_o17[3]
		FeralRec.subdue_feral(_state, f_cap_ok, 0)
		FeralRec.deliver_to_shack(_state, f_cap_ok, shack_o17)
		f_cap_ok.is_wounded = false
		f_cap_ok.is_healing_in_shack = false
		f_cap_ok.being_rescued = false
		f_cap_ok.hp = f_cap_ok.max_hp
		f_cap_ok.captive_resistance = 32.0
		f_cap_ok.captive_missed_rations = 1
		var id_wary: int = int(f_wary.unit_id)
		var id_sub: int = int(f_subdued.unit_id)
		var id_ch: int = int(f_cap_heal.unit_id)
		var id_co: int = int(f_cap_ok.unit_id)
		_check(_state.save_game(path), "Save succeeds with O17 wary, subdued, and captive ferals")
		var o17_raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		# Warm reload
		_check(_state.load_game(path), "Warm reload restores O17 feral & captive states")
		var r_wary: Node = _find_unit_by_id(id_wary)
		var r_sub: Node = _find_unit_by_id(id_sub)
		var r_ch: Node = _find_unit_by_id(id_ch)
		var r_co: Node = _find_unit_by_id(id_co)
		_check(r_wary != null and r_wary.feral_state == "wary" and int(r_wary.food_offer_count) == 2 and is_equal_approx(float(r_wary.food_offer_cd), 7.5),
			"Warm load preserves wary feral offer count and cooldown")
		_check(r_sub != null and r_sub.feral_state == "subdued" and r_sub.is_wounded and int(r_sub.faction_id) == -3 and int(r_sub.original_faction_id) == -1,
			"Warm load preserves subdued feral state")
		_check(r_ch != null and r_ch.feral_state == "captive" and r_ch.is_wounded and r_ch.is_healing_in_shack and is_equal_approx(float(r_ch.captive_resistance), 68.0),
			"Warm load preserves healing captive state and resistance")
		_check(r_co != null and r_co.feral_state == "captive" and not r_co.is_wounded and is_equal_approx(float(r_co.captive_resistance), 32.0) and int(r_co.captive_missed_rations) == 1,
			"Warm load preserves healed captive state, resistance, and missed rations")
		# Cold reload
		_unmount()
		await process_frame
		_mount()
		_check(_state.load_game(path), "Cold reload restores O17 feral & captive states")
		var c_co: Node = _find_unit_by_id(id_co)
		_check(c_co != null and c_co.feral_state == "captive" and FeralRec.get_captives(_state).size() == 2,
			"Cold load preserves both Healing Shack captives")
		# Malformed O17 save refusals
		var bad_state: Dictionary = o17_raw.duplicate(true)
		for u in bad_state["units"]:
			if int(u["unit_id"]) == id_wary:
				u["feral_state"] = "tamed_magic"
				break
		_check(CampaignSave.unpack(bad_state).is_empty(), "CampaignSave rejects unknown feral_state")
		var bad_res: Dictionary = o17_raw.duplicate(true)
		for u in bad_res["units"]:
			if int(u["unit_id"]) == id_ch:
				u["captive_resistance"] = -5.0
				break
		_check(CampaignSave.unpack(bad_res).is_empty(), "CampaignSave rejects negative captive_resistance")
		var bad_orphan: Dictionary = o17_raw.duplicate(true)
		bad_orphan["buildings"] = bad_orphan["buildings"].filter(func(b): return str(b.get("building_type", "")) != "SHAMAN_SHACK")
		_check(CampaignSave.unpack(bad_orphan).is_empty(), "CampaignSave rejects captive without matching constructed SHAMAN_SHACK")
		var bad_cap: Dictionary = o17_raw.duplicate(true)
		var extra_cap: Dictionary = {}
		for u in bad_cap["units"]:
			if int(u["unit_id"]) == id_co:
				extra_cap = u.duplicate(true)
				extra_cap["unit_id"] = 99991
				break
		bad_cap["units"].append(extra_cap)
		_check(CampaignSave.unpack(bad_cap).is_empty(), "CampaignSave rejects >2 captives bound to one SHAMAN_SHACK")
