extends RefCounted

const Infestation = preload("res://scripts/core/infestation.gd")
const Hollow = preload("res://scripts/systems/opening_cavern_layout.gd")
const Ammo = preload("res://scripts/core/chieftain_ammo.gd")
const Pack = preload("res://scripts/core/chieftain_inventory.gd")
const HarvestPieces = preload("res://scripts/core/harvest_pieces.gd")
const Calendar = preload("res://scripts/core/daily_cycle.gd")
const Seasonal = preload("res://scripts/systems/seasonal_surface.gd")
const WorldPlacement = preload("res://scripts/core/world_placement.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const World = preload("res://scripts/core/overhaul_world_layout.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const MapExploration = preload("res://scripts/core/map_exploration.gd")
const WoundRules = preload("res://scripts/core/wound_rules.gd")
const Festivals = preload("res://scripts/core/festival_system.gd")
const Generations = preload("res://scripts/core/generations_system.gd")
const WildBands = preload("res://scripts/core/wild_bands.gd")
const WildBandPlacement = preload("res://scripts/core/wild_band_placement.gd")
const FeralRecruitment = preload("res://scripts/core/feral_recruitment.gd")
const PlayerGathering = preload("res://scripts/core/player_gathering.gd")
const ChieftainProfile = preload("res://scripts/core/chieftain_profile.gd")
## The version this build writes. Overhaul fields are added to version 5, each with validation
## and a missing-field default, so saves taken during the overhaul keep loading (W11).
const VERSION := 5
const OLDEST_LOADABLE_VERSION := 5
const RETIRED_LAYOUTS := ["valley_classic_380", "valley_expanded_760"]
const LEGACY_PEACE_BUFFER := 210.0
const LEGACY_CROP_GROW_TIME := 48.0
const LEGACY_PEN_INTERVAL := 18.0
const LEGACY_MATURITY_TIME := 45.0

const FACTION_FIELDS := {
	"name": TYPE_STRING, "leader_name": TYPE_STRING, "personality_name": TYPE_STRING,
	"ai_personality": TYPE_INT, "primary_lineage": TYPE_INT, "weapon_specialty": TYPE_INT,
	"patron_god": TYPE_INT, "tech_tier": TYPE_INT, "is_founded": TYPE_BOOL, "is_defeated": TYPE_BOOL,
	"tenets": TYPE_ARRAY, "resources": TYPE_DICTIONARY, "stockpile": TYPE_DICTIONARY,
	"craft_queue": TYPE_ARRAY,
}
const RESOURCE_FIELDS := {
	"food": TYPE_FLOAT, "wood": TYPE_FLOAT, "stone": TYPE_FLOAT, "flint": TYPE_FLOAT,
	"hide": TYPE_FLOAT, "bone": TYPE_FLOAT, "faith": TYPE_FLOAT,
}
const STOCKPILE_FIELDS := {
	"spears": TYPE_INT, "knives": TYPE_INT, "bows": TYPE_INT, "clubs": TYPE_INT,
	"javelins": TYPE_INT, "armor": TYPE_INT,
}
const OPTIONAL_STOCKPILE_FIELDS := {
	"deer_saddles": TYPE_INT, "boar_saddles": TYPE_INT,
	"crude_javelins": TYPE_INT, "flint_javelins": TYPE_INT,
	"animal_tooth_javelins": TYPE_INT, "dino_tooth_javelins": TYPE_INT,
	"leaf_slings": TYPE_INT, "reinforced_slings": TYPE_INT,
	"crude_knives": TYPE_INT, "crafted_flint_knives": TYPE_INT,
	"bone_knives": TYPE_INT, "obsidian_knives": TYPE_INT,
	"crude_cleavers": TYPE_INT, "flint_cleavers": TYPE_INT,
	"crafted_flint_cleavers": TYPE_INT, "bone_cleavers": TYPE_INT,
	"crude_spears": TYPE_INT, "animal_tooth_spears": TYPE_INT, "dino_tooth_spears": TYPE_INT,
	"crude_clubs": TYPE_INT, "stone_clubs": TYPE_INT, "barbed_bone_clubs": TYPE_INT,
	"slings": TYPE_INT, "wooden_clubs": TYPE_INT, "great_spears": TYPE_INT, "obsidian_cleavers": TYPE_INT, "hide_tunic": TYPE_INT,
	"pelt_mantle": TYPE_INT, "obsidian_plate": TYPE_INT,
	"wood_shields": TYPE_INT, "hide_bucklers": TYPE_INT, "bone_shields": TYPE_INT,
	"hide_hoods": TYPE_INT, "bone_helms": TYPE_INT, "obsidian_helms": TYPE_INT,
	"hide_leggings": TYPE_INT, "bone_greaves": TYPE_INT, "obsidian_greaves": TYPE_INT,
	"hide_wraps": TYPE_INT, "pelt_boots": TYPE_INT, "ridge_striders": TYPE_INT,
}
const UNIT_FIELDS := {
	"unit_id": TYPE_INT, "unit_name": TYPE_STRING, "cave_kin_id": TYPE_STRING, "original_faction_id": TYPE_INT,
	"gender": TYPE_INT, "lineage": TYPE_INT, "role": TYPE_INT, "warrior_class": TYPE_INT,
	"is_player_controlled": TYPE_BOOL, "is_child": TYPE_BOOL, "is_caveman": TYPE_BOOL, "is_shaman": TYPE_BOOL,
	"growth_progress": TYPE_FLOAT, "base_hp_stat": TYPE_FLOAT, "base_melee_stat": TYPE_FLOAT,
	"hungry_days": TYPE_INT,
	"base_ranged_stat": TYPE_FLOAT, "melee_rank": TYPE_INT, "ranged_rank": TYPE_INT,
	"training_xp": TYPE_FLOAT, "morale": TYPE_FLOAT, "is_revolting": TYPE_BOOL,
	"is_wounded": TYPE_BOOL, "is_healing_in_shack": TYPE_BOOL, "being_rescued": TYPE_BOOL,
	"wounded_timer": TYPE_FLOAT, "field_aid_applied": TYPE_BOOL, "has_equipped_weapon": TYPE_BOOL,
	"weapon_tier": TYPE_INT, "has_armor": TYPE_BOOL, "equipped_weapon_id": TYPE_STRING,
	"equipped_armor_id": TYPE_STRING, "squad_order": TYPE_INT, "fire_at_will": TYPE_BOOL,
	"equipped_offhand_id": TYPE_STRING, "equipped_head_id": TYPE_STRING,
	"equipped_legs_id": TYPE_STRING, "equipped_feet_id": TYPE_STRING, "gear_upgrade_tier": TYPE_INT,
	"is_raiding": TYPE_BOOL, "dusk_eaten_today": TYPE_INT, "night_morale_today": TYPE_INT,
	"leader_blessing_cd": TYPE_FLOAT, "buff_timer": TYPE_FLOAT, "buff_speed_mult": TYPE_FLOAT,
	"buff_armor_bonus": TYPE_FLOAT, "carry_type": TYPE_STRING, "carry_amount": TYPE_FLOAT,
	"recruit_perks_mult": TYPE_FLOAT, "arena_recovery_remaining": TYPE_FLOAT,
	"combat_wounds": TYPE_DICTIONARY, "downed_by_faction": TYPE_INT,
	"is_arena_champion": TYPE_BOOL, "is_arena_combatant": TYPE_BOOL,
	"assigned_outpost_id": TYPE_STRING, "porter_cargo": TYPE_DICTIONARY, "porter_returning": TYPE_BOOL,
	"travel_group_id": TYPE_INT, "bonded_mount_id": TYPE_INT, "riding_drill": TYPE_FLOAT,
	"band_id": TYPE_STRING, "feral_state": TYPE_STRING, "captive_resistance": TYPE_FLOAT, "food_offer_cd": TYPE_FLOAT,
	"food_offer_count": TYPE_INT, "captive_missed_rations": TYPE_INT,
	"hunger": TYPE_FLOAT, "energy": TYPE_FLOAT, "social": TYPE_FLOAT,
	"bed_slot_index": TYPE_INT, "personality_traits": TYPE_ARRAY, "personal_history": TYPE_ARRAY,
	"age_years": TYPE_INT, "life_stage": TYPE_INT, "unit_level": TYPE_INT, "unit_xp": TYPE_FLOAT,
	"partner_id": TYPE_INT, "parent_ids": TYPE_ARRAY, "children_ids": TYPE_ARRAY,
	"household_id": TYPE_INT, "outfit_kit": TYPE_STRING, "appearance_seed": TYPE_INT,
	"curated_outfit_id": TYPE_STRING, "body_variant": TYPE_STRING, "voice_id": TYPE_STRING,
	"skin_tone": TYPE_STRING, "face_preset": TYPE_STRING,
}
const BUILDING_FIELDS := {
	"building_type": TYPE_STRING, "faction_id": TYPE_INT, "rot_y": TYPE_FLOAT,
	"is_constructed": TYPE_BOOL, "build_progress": TYPE_FLOAT, "hp": TYPE_FLOAT,
}
const COMMAND_FIELDS := {
	"selected_warrior_class": TYPE_INT, "last_issued_order": TYPE_INT, "global_fire_at_will": TYPE_BOOL,
}


## The version recorded in a parsed save, 1 for early saves with no version field, or -1 when
## the data is not a save at all.
static func saved_version(parsed: Variant) -> int:
	if typeof(parsed) != TYPE_DICTIONARY:
		return -1
	if not parsed.has("version"):
		return 1
	var raw: Variant = parsed["version"]
	if (typeof(raw) != TYPE_INT and typeof(raw) != TYPE_FLOAT) or not is_finite(float(raw)) 			or float(raw) != floorf(float(raw)):
		return -1
	return int(raw)


static func is_loadable_version(version: int) -> bool:
	return version >= OLDEST_LOADABLE_VERSION and version <= VERSION


static func has_retired_layout(parsed: Variant) -> bool:
	return saved_version(parsed) == VERSION and parsed.get("valley_layout_id") in RETIRED_LAYOUTS


static func unpack(parsed: Variant) -> Dictionary:
	if not _matches(parsed, {"factions": TYPE_DICTIONARY, "diplomacy": TYPE_DICTIONARY, "units": TYPE_ARRAY, "buildings": TYPE_ARRAY}):
		return {}
	var save: Dictionary = parsed
	if not _matches(save, {
		"version": TYPE_INT, "valley_layout_id": TYPE_STRING, "time_of_day": TYPE_FLOAT, "day_count": TYPE_INT,
		"day_length_seconds": TYPE_FLOAT,
		"militia_food": TYPE_FLOAT,
		"bandit_grace_remaining": TYPE_FLOAT, "warhorn_active": TYPE_BOOL, "tutorial_step": TYPE_INT,
		"tutorial_completed": TYPE_BOOL, "tutorial_skipped": TYPE_BOOL, "tutorial_harvested": TYPE_BOOL,
		"tutorial_harvest_count": TYPE_INT,
		"tutorial_assigned_role": TYPE_BOOL, "tutorial_cleaved": TYPE_BOOL, "tutorial_thrown": TYPE_BOOL,
		"tutorial_ordered": TYPE_BOOL,
		"builder_tip_shown": TYPE_BOOL, "wildlife": TYPE_ARRAY, "combat_commands": TYPE_DICTIONARY,
		"seasonal_deposits_collected": TYPE_DICTIONARY, "winter_encounter_year": TYPE_INT,
		"signature_samples": TYPE_DICTIONARY, "campaign_seed": TYPE_INT, "gauntlet_stage": TYPE_INT, "shrines": TYPE_DICTIONARY,
		"pending_conquests": TYPE_ARRAY, "player_leader_id": TYPE_INT, "player_controller": TYPE_DICTIONARY,
		"is_exhausted": TYPE_BOOL, "hours_awake": TYPE_FLOAT, "last_settled_day": TYPE_INT,
		"daily_report": TYPE_DICTIONARY, "social_relationships": TYPE_DICTIONARY,
		"faction_registry": TYPE_DICTIONARY, "settlement_registry": TYPE_DICTIONARY,
		"vassalage": TYPE_DICTIONARY, "migration_system": TYPE_DICTIONARY,
		"world_history": TYPE_ARRAY, "victory_achieved_once": TYPE_BOOL, "festival_state": TYPE_DICTIONARY,
		"weather": TYPE_DICTIONARY,
		"animal_raid": TYPE_DICTIONARY, "nomadic_raid": TYPE_DICTIONARY, "wild_bands": TYPE_DICTIONARY,
	}, false):
		return {}
	if save.has("cave_expedition"):
		save["cave_expedition"] = _unpack_cave_expedition(save["cave_expedition"])
	if save.has("opening_cavern"):
		if save.opening_cavern is Dictionary:
			for key in ["spears_taken", "shield_taken", "shrine_awake", "ascended"]:
				if save.opening_cavern.has(key) and not save.opening_cavern[key] is bool:
					return {}
			var opening: Dictionary = save.opening_cavern
			var rise: Variant = opening.get("rise_remaining", 0.0)
			if typeof(rise) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(rise) or rise < 0.0 or rise > 2.4:
				return {}
			if opening.has("rise_at"):
				var at: Variant = _position(opening.rise_at)
				if rise <= 0.0 or not opening.rise_at is Array or not at is Vector3 or not at.is_finite():
					return {}
				var spot := Vector2(at.x - Hollow.ORIGIN.x, at.z - Hollow.ORIGIN.z)
				if Hollow.walkable_sector_at(spot) != Hollow.ROOMS[4][0] or absf(at.y - Hollow.floor_y(spot)) > 1.0:
					return {}
			if rise > 0.0 and (opening.get("ascended") == true or opening.get("boss_defeated") == true or opening.get("active") != true):
				return {}
			if (rise > 0.0 or opening.get("ascended") == true) and opening.get("shrine_awake") != true:
				return {}
		save["opening_cavern"] = _unpack_opening_cavern(save["opening_cavern"])
	if save.has("hours_awake") and (float(save["hours_awake"]) < 0.0 or float(save["hours_awake"]) > 24.0):
		return {}
	if save.has("last_settled_day") and int(save["last_settled_day"]) < 0:
		return {}
	if save.has("player_controller"):
		var controller: Dictionary = save["player_controller"]
		if not _matches(controller, {"blessing_cooldown": TYPE_FLOAT, "stamina_ratio": TYPE_FLOAT}, false):
			return {}
		var stamina := float(controller.get("stamina_ratio", 1.0))
		if not is_finite(stamina) or stamina < 0.0 or stamina > 1.0:
			return {}
	if not is_loadable_version(saved_version(save)) or not Layout.has_layout(str(save.get("valley_layout_id", ""))):
		return {}
	if save.has("tutorial_harvest_count") and int(save["tutorial_harvest_count"]) < 0:
		return {}
	if save.has("gauntlet_stage") and (save.gauntlet_stage < 1 or save.gauntlet_stage > 10):
		return {}
	if save.has("campaign_seed") and (int(save["campaign_seed"]) < 0 or int(save["campaign_seed"]) > WorldPlacement.MAX_SEED):
		return {}
	if save.has("shrines") and not _validate_shrines(save["shrines"]):
		return {}
	if save.has("infestation") and not Infestation.valid(save.infestation, save.get("shrines", {})):
		return {}
	if not save.has_all(["wildlife", "combat_commands"]):
		return {}
	if float(save.get("militia_food", 0.0)) < 0.0:
		return {}
	var saved_day_length := float(save.get("day_length_seconds", GameData.LEGACY_DAY_LENGTH_SECONDS))
	if not saved_day_length in [GameData.LEGACY_DAY_LENGTH_SECONDS, GameData.DAY_LENGTH_SECONDS]:
		return {}
	var legacy_clock := saved_day_length == GameData.LEGACY_DAY_LENGTH_SECONDS
	if legacy_clock:
		var grace := clampf(float(save.get("bandit_grace_remaining", 0.0)), 0.0, LEGACY_PEACE_BUFFER)
		save["bandit_grace_remaining"] = grace / LEGACY_PEACE_BUFFER * GameData.DAY_LENGTH_SECONDS
		_scale_legacy_blessing_timer(save.get("player_controller", {}), "blessing_cooldown", 16.0)
	save["day_length_seconds"] = GameData.DAY_LENGTH_SECONDS
	if save.has("map_exploration"):
		var exploration := _unpack_map_exploration(save["map_exploration"])
		if exploration.is_empty():
			return {}
		save["map_exploration"] = exploration
	if save.has("obsidian_cache_claimed") and typeof(save["obsidian_cache_claimed"]) != TYPE_BOOL:
		return {}
	if save.has("ammunition") and not Ammo.valid(save.ammunition):
		return {}
	if save.has("chieftain_inventory") and not Pack.valid(save.chieftain_inventory):
		return {}
	if save.has("harvest_pieces") and not HarvestPieces.valid(save.harvest_pieces):
		return {}
	if save.has("player_resource_nodes"):
		var player_nodes: Variant = PlayerGathering.unpack_save(save["player_resource_nodes"])
		if player_nodes == null:
			return {}
		save["player_resource_nodes"] = player_nodes
	var winter_year: int = int(save.get("winter_encounter_year", -1))
	if winter_year < -1 or winter_year > floori(float(int(save["day_count"]) - 1) / Calendar.DAYS_PER_YEAR):
		return {}
	for key: String in save.get("seasonal_deposits_collected", {}):
		if not Seasonal.DEPOSITS.has(key) or Seasonal.DEPOSITS[key][1] == "" or save["seasonal_deposits_collected"][key] != true:
			return {}
	for key in save.get("signature_samples", {}):
		if not GameData.SIGNATURE_RESOURCES.has(key) or typeof(save["signature_samples"][key]) != TYPE_BOOL \
				or not save["signature_samples"][key]:
			return {}
	var commands: Dictionary = save.get("combat_commands", {})
	for context in [commands, commands.get("second", commands)]:
		if not _matches(context, COMMAND_FIELDS):
			return {}
		var selected_class := int(context.get("selected_warrior_class", -1))
		if selected_class not in [-1, GameData.RIDERS_SQUAD] and not GameData.WARRIOR_CLASS_NAMES.has(selected_class):
			return {}
		if not GameData.SQUAD_ORDER_NAMES.has(int(context.get("last_issued_order", GameData.SquadOrder.FOLLOW))):
			return {}

	var loaded_factions: Dictionary = save["factions"]
	var factions := {}
	for id in range(7):
		var faction: Variant = loaded_factions.get(str(id))
		if not _matches(faction, FACTION_FIELDS) or not _normalize_faction(faction, id):
			return {}
		if legacy_clock:
			_scale_legacy_blessing_timer(faction, "blessing_cooldown", 16.0)
		if id == 0 and save.get("obsidian_cache_claimed") == true and int(faction["tech_tier"]) < 3 \
				and not faction["resources"].has("obsidian"):
			faction["resources"]["obsidian"] = float(GameData.OBSIDIAN_CACHE_STONE)
		factions[id] = faction
	# O15A-0: Unpack any dynamic emergent civilizations (faction_id >= 7)
	for raw_k in loaded_factions.keys():
		var k_str: String = str(raw_k)
		if not k_str.is_valid_int():
			continue
		var dyn_id: int = int(k_str)
		if dyn_id < 7:
			continue
		var dyn_faction: Variant = loaded_factions[raw_k]
		if not _matches(dyn_faction, FACTION_FIELDS) or not _normalize_faction(dyn_faction, dyn_id):
			return {}
		factions[dyn_id] = dyn_faction
	save["factions"] = factions
	# A remembered camp may belong to a defeated or dynamic tribe, but
	# never to a faction that does not exist in this campaign.
	if save.has("map_exploration"):
		for fid in save.map_exploration.last_known_camps:
			if not factions.has(fid):
				return {}
	for target_id in save.get("pending_conquests", []):
		if typeof(target_id) != TYPE_FLOAT and typeof(target_id) != TYPE_INT:
			return {}
		var id := int(target_id)
		if float(target_id) != float(id) or not factions.has(id) or id <= 0 or id == 5 or factions[id]["is_defeated"]:
			return {}
	for relation in save["diplomacy"].values():
		if not _matches(relation, {"state": TYPE_INT, "opinion_mod": TYPE_INT, "truce_timer": TYPE_FLOAT}):
			return {}
		relation["state"] = int(relation["state"])
		if not GameData.DiplomaticState.values().has(relation["state"]):
			return {}
		relation["opinion_mod"] = int(relation["opinion_mod"])
		relation["truce_timer"] = maxf(0.0, float(relation["truce_timer"]))

	var expected_leader := int(save.get("player_leader_id", 0))
	if save.has("player_leader_id") and expected_leader <= 0:
		return {}
	var saved_leader: Dictionary = {}
	var live_units := {}
	var seen_unit_ids := {}
	var has_shaman := false
	if save.has("festival_state") and not Festivals.validate(save["festival_state"], int(save["day_count"]), float(save["time_of_day"])):
		return {}
	for unit in save["units"]:
		if not _matches(unit, {"faction_id": TYPE_INT, "is_leader": TYPE_BOOL, "hp": TYPE_FLOAT}):
			return {}
		if not _unpack_unit(unit, factions):
			return {}
		var uid := int(unit["unit_id"])
		if uid <= 0 or seen_unit_ids.has(uid):
			return {}
		seen_unit_ids[uid] = true
		live_units[uid] = unit
		if unit.get("is_shaman") == true:
			if has_shaman:
				return {}
			has_shaman = true
		if legacy_clock:
			_scale_legacy_blessing_timer(unit, "leader_blessing_cd", 18.0)
		if int(unit["faction_id"]) == 0 and unit["is_leader"] and int(unit.get("unit_id", 0)) == expected_leader:
			saved_leader = unit
	var slots: Variant = factions[0].get("player_slots", {})
	if not slots is Dictionary:
		return {}
	if not slots.is_empty():
		var second: Variant = slots.get("2")
		if slots.size() != 1 or not _matches(second, {"unit_id": TYPE_INT, "token_hash": TYPE_STRING, "name": TYPE_STRING}):
			return {}
		if second.size() != 3 or second.token_hash.length() != 64 or not second.token_hash.is_valid_hex_number(false) or int(second.unit_id) <= 0:
			return {}
		var player: Dictionary = live_units.get(int(second.unit_id), {})
		if not player.is_empty() and (player.is_leader or int(player.faction_id) not in [0, -3]):
			return {}
	factions[0]["player_slots"] = slots
	var opening: Dictionary = save.get("opening_cavern",{})
	# Story-owned actors are outside the native save roster until released. Preserve their reserved positions.
	var reserved_slots: Array[int] = []
	if int(opening.get("guide_unit_id",0)) > 0 and not opening.get("guide_released",false):
		reserved_slots.append(1)
	if int(opening.get("guide_unit_id",0)) > 0 and opening.get("pen_stage","") == "party" and not opening.get("healer_released",false):
		reserved_slots.append(2)
	for unit in live_units.values():
		var key: Variant = unit.get("named_companion_key","")
		var guide_ok: bool = key == "kou_ugh" and opening.get("guide_released",false) and int(unit.unit_id) == int(opening.get("guide_unit_id",0)) and unit.get("unit_name") == "Kou-ugh"
		var healer_ok: bool = key == "barrius_of_ugh" and opening.get("healer_released",false) and int(unit.unit_id) == int(opening.get("captive_unit_id",0)) and unit.get("unit_name") == "Barrius of Ugh"
		if not guide_ok and not healer_ok:
			unit.erase("named_companion_key")
	if not opening.get("guide_released",false) and live_units.has(int(opening.get("guide_unit_id",0))):
		opening.erase("guide_unit_id")
	_normalize_personal_party(live_units, int(slots.get("2", {}).get("unit_id", 0)), reserved_slots)
	for unit in live_units.values():
		if not _matches(unit, {"commander_slot": TYPE_INT}, false) or int(unit.get("commander_slot", 1)) not in [1, 2]:
			return {}
		if slots.is_empty():
			unit.erase("commander_slot")
	# A snapshot can legitimately have no leader during succession or after defeat.
	if expected_leader > 0 and saved_leader.is_empty():
		return {}
	if not _unpack_raid_directors(save, live_units) or not _unpack_travelling_groups(save, seen_unit_ids):
		return {}
	var valid_sites := _valid_outpost_site_ids()
	var claimed_sites := {}
	for building in save["buildings"]:
		if not _matches(building, BUILDING_FIELDS) or (building.building_type != "ARENA_PIT" and not GameData.BUILDINGS.has(building.building_type)):
			return {}
		if not _matches(building, {"is_persistent_ruin": TYPE_BOOL, "settlement_id": TYPE_STRING}, false):
			return {}
		building["pos"] = _position(building.get("pos"))
		var b_fid: int = int(building["faction_id"])
		var valid_ruin: bool = b_fid == -1 and building.get("is_persistent_ruin") == true
		if building["pos"] == null or (not valid_ruin and not factions.has(b_fid)):
			return {}
		if not _unpack_farm_building(building, legacy_clock):
			return {}
		if not _unpack_outpost_building(building, valid_sites, claimed_sites):
			return {}
	if not _unpack_colony_simulation(save, seen_unit_ids, valid_sites, claimed_sites, legacy_clock):
		return {}
	if not _unpack_wild_bands(save, live_units, seen_unit_ids):
		return {}
	var mounted_units := {}
	var bonded_units := {}
	var bond_counts := {}
	var livestock_ids := {}
	if not _unpack_tribute_mounts(save, factions, livestock_ids):
		return {}
	var unnumbered_livestock: Array[Dictionary] = []
	for rider in _recorded_riders(save):
		if not _unpack_recorded_mount(rider, factions, legacy_clock):
			return {}
		if not rider.has("mount"):
			continue
		var mount: Dictionary = rider["mount"]
		var key := "%d:%s" % [int(mount["owner_faction"]), mount["animal_type"]]
		var count := int(bond_counts.get(key, 0))
		if livestock_ids.has(mount["livestock_id"]) or not _valid_mount_bond(rider, mount, factions, count):
			return {}
		livestock_ids[mount["livestock_id"]] = true
		bond_counts[key] = count + 1
	for animal in save["wildlife"]:
		if not _matches(animal, {"animal_type": TYPE_STRING, "hp": TYPE_FLOAT, "rot_y": TYPE_FLOAT}):
			return {}
		if not _matches(animal, {"unit_level": TYPE_INT}, false) or int(animal.get("unit_level", 1)) not in range(1, 11):
			return {}
		animal["pos"] = _position(animal.get("pos"))
		animal["home_pos"] = _position(animal.get("home_pos"))
		if animal["pos"] == null or animal["home_pos"] == null or not GameData.WILDLIFE_DATA.has(animal["animal_type"]) \
				or animal["animal_type"] == "SANDJAW_TYRANNOSAURUS":
			return {}
		if animal.has("regional_species"):
			if typeof(animal["regional_species"]) != TYPE_STRING:
				return {}
			var rspec: String = str(animal["regional_species"])
			if not rspec.is_empty():
				var reg_cat: Variant = load("res://scripts/core/regional_wildlife_catalog.gd")
				if reg_cat != null and not reg_cat.has_species(rspec):
					return {}
		if not _unpack_animal_raid(animal) or not _unpack_livestock(animal, factions, legacy_clock):
			return {}
		if int(animal.get("owner_faction", -1)) >= 0:
			if animal.has("livestock_id"):
				var id := int(animal["livestock_id"])
				if livestock_ids.has(id):
					return {}
				livestock_ids[id] = true
				animal["livestock_id"] = id
			else:
				unnumbered_livestock.append(animal)
		var owner := int(animal.get("owner_faction", -1))
		var bonded_rider := int(animal.get("bonded_rider_id", 0))
		var rider := int(animal.get("rider_unit_id", 0))
		if (bonded_rider > 0 or rider > 0) and (float(animal["hp"]) <= 0.0 \
				or owner < 0 or not Farming.MOUNTS.has(animal["animal_type"]) \
				or float(animal.get("maturity_remaining", 0.0)) > 0.0 \
				or int(animal.get("training_feeds", 0)) < Farming.MOUNT_TRAINING):
			return {}
		if bonded_rider > 0:
			var unit: Dictionary = live_units.get(bonded_rider, {})
			var species: String = animal["animal_type"]
			var key := "%d:%s" % [owner, species]
			var count := int(bond_counts.get(key, 0))
			if bonded_units.has(bonded_rider) or not _valid_mount_bond(unit, animal, factions, count):
				return {}
			if unit.has("scout_task") and not Farming.FLIGHT.has(species):
				return {}
			bonded_units[bonded_rider] = true
			bond_counts[key] = count + 1
			animal["bonded_rider_id"] = bonded_rider
		if rider > 0:
			var unit: Dictionary = live_units.get(rider, {})
			if mounted_units.has(rider) or float(unit.get("hp", 0.0)) <= 0.0 or int(unit.get("faction_id", -1)) != owner:
				return {}
			if rider == expected_leader:
				if owner != 0 or bonded_rider > 0:
					return {}
			elif rider != bonded_rider or float(unit.get("riding_drill", 0.0)) < Farming.RIDING_DRILL_TIME \
					or unit.get("is_wounded") == true or unit.get("is_arena_combatant") == true \
					or float(unit.get("arena_recovery_remaining", 0.0)) > 0.0:
				return {}
			mounted_units[rider] = true
			animal["rider_unit_id"] = rider
	for uid in live_units:
		if live_units[uid].has("mount") or (int(live_units[uid].get("bonded_mount_id", 0)) > 0 and not bonded_units.has(uid)):
			return {}
	# Validate O17 captive-to-Healing-Shack bindings and 2-bed capacity per shack.
	var shack_positions: Array[Vector3] = []
	for b in save["buildings"]:
		if int(b["faction_id"]) == 0 and str(b["building_type"]) == "SHAMAN_SHACK" and b["is_constructed"] == true and float(b["hp"]) > 0.0:
			shack_positions.append(b["pos"] as Vector3)
	var shack_counts: Dictionary = {}
	for uid in live_units:
		var u: Dictionary = live_units[uid]
		if str(u.get("feral_state", "")) == "captive":
			var cpos: Vector3 = u["captive_shack_pos"]
			var matched_idx := -1
			for si in range(shack_positions.size()):
				var sp: Vector3 = shack_positions[si]
				if Vector2(cpos.x - sp.x, cpos.z - sp.z).length_squared() <= 3.5 * 3.5:
					matched_idx = si
					break
			if matched_idx < 0:
				return {}
			var cur_cnt := int(shack_counts.get(matched_idx, 0)) + 1
			if cur_cnt > FeralRecruitment.CAPTIVE_SLOTS_PER_SHACK:
				return {}
			shack_counts[matched_idx] = cur_cnt
	var next_id := 1
	for animal in unnumbered_livestock:
		while livestock_ids.has(next_id):
			next_id += 1
		animal["livestock_id"] = next_id
		next_id += 1
	# The hunt envelope exists only in isolated review saves. Refuse to load
	# it without its flag rather than silently losing undelivered cargo.
	if save.has("earthroot_hunt_review"):
		if "--earthroot-hunt-review" not in OS.get_cmdline_user_args():return {}
		var envelope:Dictionary=preload("res://scripts/core/hunt_save_envelope.gd").validate(save["earthroot_hunt_review"],"--earthroot-processing-review" in OS.get_cmdline_user_args())
		if envelope.is_empty():return {}
		var sites:Variant=save.get("settlement_registry",{}).get("sites",{})
		if not sites is Dictionary:return {}
		for row in envelope.rows:
			if int(row.owner) not in [0,7,8] or not factions.has(int(row.owner)) or not sites.has(row.site):return {}
			var site:Variant=sites[row.site]
			if not site is Dictionary or int(site.get("owner_faction_id",-1))!=int(row.owner) or site.get("status")!="ACTIVE":return {}
			var point:=Vector3(float(row.position[0]),float(row.position[1]),float(row.position[2]))
			if not point.is_finite() or point.distance_to(factions[int(row.owner)].camp_position)>2000.0:return {}
		save["earthroot_hunt_review"]=envelope
	if not preload("res://scripts/core/raid_loot_envelope.gd").validate(save):return {}
	if not preload("res://scripts/core/earthroot_polity_envelope.gd").validate(save):return {}
	_retire_pits(save.buildings, factions)
	for colony in save.get("colony_simulation", {}).values():
		_retire_pits(colony.buildings, factions)
	return save


# A 43 m ring cannot safely replace an 11.6 m plot. Refund paid builds and
# blueprints after validation. Removing the record keeps the next save idempotent.
static func _retire_pits(buildings: Array, factions: Dictionary) -> void:
	const COST := {"wood": 24, "stone": 20, "bone": 8, "heartwood": 2}
	for i in range(buildings.size() - 1, -1, -1):
		var b: Dictionary = buildings[i]
		if b.building_type != "ARENA_PIT":
			continue
		buildings.remove_at(i)
		var owner := int(b.faction_id)
		if not factions.has(owner) or b.get("is_persistent_ruin") == true or (b.is_constructed and float(b.hp) <= 0.0):
			continue
		var resources: Dictionary = factions[owner].resources
		for key in COST:
			resources[key] = float(resources.get(key, 0.0)) + COST[key]


static func _unpack_cave_expedition(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {}
	var cave: Dictionary = raw
	if not _matches(cave, {
		"active": TYPE_BOOL, "site_id": TYPE_STRING, "torch_fuel": TYPE_FLOAT, "torch_lit": TYPE_BOOL,
		"prior_offhand_id": TYPE_STRING, "flint_claimed": TYPE_BOOL, "discovery_claimed": TYPE_BOOL,
		"rest_used": TYPE_BOOL, "shrine_claimed": TYPE_BOOL, "room_state": TYPE_STRING, "room_cycle_elapsed": TYPE_FLOAT,
		"defeated_encounters": TYPE_ARRAY, "recruited_cave_kin_ids": TYPE_ARRAY,
	}, false):
		return {}
	var packed_position: Array = []
	if cave.has("arrival_position"):
		var arrival: Variant = _position(cave["arrival_position"])
		if arrival is Vector3:
			packed_position = pack_position(arrival)
	var prior := str(cave.get("prior_offhand_id", ""))
	if prior == "TORCH" or not GameData.OFFHAND_DEFS.has(prior):
		prior = ""
	var room_state := str(cave.get("room_state", "DRY"))
	if room_state not in ["DRY", "DAMP", "PUDDLED", "FLOODED"]:
		room_state = "DRY"
	var defeated: Array[String] = []
	for raw_id in cave.get("defeated_encounters", []):
		var actor_id := str(raw_id)
		if actor_id in ["salamander", "giant_bat", "cave_lion_alpha", "cave_hyena_den", "cave_bear_alpha",
				"entrance_hyena", "hall_hyena", "flood_hyena", "alpha_hyena"] \
				and not defeated.has(actor_id):
			defeated.append(actor_id)
	var recruited_kin: Array[String] = []
	for raw_id in cave.get("recruited_cave_kin_ids", []):
		var kin_id := str(raw_id)
		if kin_id in ["deeproot_listener", "gloomcap_tender"] and not recruited_kin.has(kin_id):
			recruited_kin.append(kin_id)
	return {
		"active": cave.get("active") == true,
		"site_id": str(cave.get("site_id", "hollow_jaw_bone_cave")),
		"arrival_position": packed_position,
		"torch_fuel": clampf(float(cave.get("torch_fuel", 180.0)), 0.0, 180.0),
		"torch_lit": cave.get("torch_lit") == true,
		"prior_offhand_id": prior,
		"flint_claimed": cave.get("flint_claimed") == true,
		"discovery_claimed": cave.get("discovery_claimed") == true,
		"rest_used": cave.get("rest_used") == true,
		"shrine_claimed": cave.get("shrine_claimed") == true and defeated.has("cave_bear_alpha"),
		"room_state": room_state,
		"room_cycle_elapsed": clampf(float(cave.get("room_cycle_elapsed", 0.0)), 0.0, 86400.0),
		"defeated_encounters": defeated,
		"recruited_cave_kin_ids": recruited_kin,
	}


## The optional Waking Hollow block. An unusable block becomes {} (no opening). A pending opening
## whose mouth position is lost keeps a non-finite mouth, and OpeningCavern treats it as completed.
static func _unpack_opening_cavern(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {}
	var cavern: Dictionary = raw
	if not _matches(cavern, {
		"state": TYPE_STRING, "active": TYPE_BOOL, "entered": TYPE_BOOL, "cache_taken": TYPE_BOOL,
		"boss_defeated": TYPE_BOOL, "tribesman_taken": TYPE_BOOL, "left_cave": TYPE_BOOL,
		"checkpoint": TYPE_INT, "mouth_yaw": TYPE_FLOAT,
	}, false):
		return {}
	var state := str(cavern.get("state", ""))
	if state not in ["pending", "completed", "skipped"]:
		return {}
	var mouth: Variant = _position(cavern.get("mouth_position", []))
	var yaw := float(cavern.get("mouth_yaw", 0.0))
	var left: bool = cavern.get("left_cave") == true or state != "pending"
	var raw_hp: Variant = cavern.get("boss_hp")
	var beat: Variant = cavern.get("story_beat")
	var result := {
		"story_beat": beat if beat is String and beat in ["prologue", "wake", "joined"] else "",
		"state": state,
		"active": cavern.get("active") == true and not left,
		"entered": cavern.get("entered") == true or left,
		"cache_taken": cavern.get("cache_taken") == true,
		"ascended": cavern.get("ascended") == true,
		"rise_remaining": cavern.get("rise_remaining", 0.0),
		"spears_taken": cavern.get("spears_taken") == true,
		"shield_taken": cavern.get("shield_taken") == true,
		"shrine_awake": cavern.get("shrine_awake", _opening_int(cavern.get("checkpoint"), 0, 6) >= 4) == true,
		"boss_defeated": cavern.get("boss_defeated") == true,
		"tribesman_taken": cavern.get("tribesman_taken") == true,
		"left_cave": left,
		"checkpoint": clampi(int(cavern.get("checkpoint", 0)), 0, 6),
		"gathered": _opening_ids(cavern.get("gathered", [])),
		"defeated": _opening_ids(cavern.get("defeated", [])),
		"target_struck": cavern.get("target_struck") is bool and cavern.get("target_struck") == true,
		# Phase 3: optional, so an older v5 block leaves a defeated Ash Horn's bundle waiting.
		"loot_taken": cavern.get("loot_taken") is bool and cavern.get("loot_taken") == true,
		# Phase 4: optional. A malformed value falls back to its default rather than dropping the block.
		"captive_unit_id": _opening_int(cavern.get("captive_unit_id", 0), 0, 0x7fffffff),
		"refused": cavern.get("refused") is bool and cavern.get("refused") == true,
		"command_tutorial": _opening_int(cavern.get("command_tutorial", 0), 0, 3),
		"mouth_position": mouth if mouth is Vector3 else Vector3.INF,
		"mouth_yaw": yaw if is_finite(yaw) else 0.0,
	}
	if result.story_beat == "joined":
		if result.active and result.shrine_awake and not result.boss_defeated and not result.ascended and result.rise_remaining == 0:
			var center: Variant = _position(cavern.get("vow_at", []))
			if cavern.get("den_intro") is bool and cavern.den_intro:
				result["den_intro"] = true
			elif center is Vector3 and center.is_finite():
				result["vow_at"] = center
		var camp: Variant = cavern.get("first_camp")
		if result.boss_defeated and result.left_cave and state != "skipped" and camp is Dictionary:
			var origin: Variant = _position(camp.get("origin"))
			var point: Variant = _position(camp.get("point"))
			if origin is Vector3 and origin.is_finite() and camp.get("origin") is Array:
				if camp.get("stage") == "searching":
					result.first_camp = {"stage": "searching", "origin": origin}
				elif camp.get("stage") in ["reported", "scouted", "free"] and camp.get("point") is Array and point is Vector3 and point.is_finite():
					result.first_camp = {"stage": camp.stage, "origin": origin, "point": point}
			if result.has("first_camp") and result.first_camp.stage != "free":
				if camp.get("warning_pending") is bool and camp.warning_pending:
					result.first_camp.warning_pending = true
				elif result.first_camp.stage == "scouted" and camp.get("contact") in ["meeting", "lesson", "hostile", "deferred"]:
					result.first_camp.contact = camp.contact
				if result.first_camp.stage in ["reported", "scouted"] and camp.get("track_selected") is bool and camp.track_selected:
					result.first_camp.track_selected = true
				var shift: Variant = camp.get("shift_time")
				if (shift is float or shift is int) and is_finite(float(shift)) and float(shift) >= 0.0 and float(shift) < 72.0:
					result.first_camp.shift_time = float(shift)
			if result.has("first_camp"):
				var site: Dictionary = result.first_camp
				var living := _opening_int(camp.get("living"), 1, 63)
				if living > 0 and (site.stage == "free" or site.get("contact") == "hostile"):
					site.living = living
					site.sheltered = (living & (living - 1)) == 0 and camp.get("sheltered") is bool and camp.sheltered
					if site.stage == "free":
						site.rebuild = _rebuilding(camp.get("rebuild"))
		var pen: Variant = cavern.get("pen_stage")
		if result.boss_defeated and pen is String:
			if result.active and not result.tribesman_taken and pen in ["listening", "heard", "free"]:
				result["pen_stage"] = pen
			elif result.tribesman_taken and pen == "party":
				result["pen_stage"] = pen
				var profile: Variant = cavern.get("protected_healer_profile",{})
				if profile is Dictionary and not profile.is_empty():
					var safe_profile := {}
					for key in ["base_hp_stat","base_melee_stat","base_ranged_stat","hp","morale"]:
						var value: Variant = profile.get(key)
						if (value is int or value is float) and is_finite(float(value)) and float(value)>0.0 and float(value)<=1000.0:
							safe_profile[key] = float(value)
					for key in ["body_variant","skin_tone","face_preset"]:
						if profile.get(key) is String and str(profile[key]).length() <= 48:
							safe_profile[key] = profile[key]
					result.protected_healer_profile = safe_profile
				if result.state == "pending" and result.left_cave and not result.active and cavern.get("founding_pending") is bool and cavern.founding_pending:
					result["founding_pending"] = true
				var healer: Variant = _position(cavern.get("healer_post", []))
				if result.active and healer is Vector3 and healer.is_finite():
					result["healer_post"] = healer
		var guide_id := _opening_int(cavern.get("guide_unit_id",0),0,0x7fffffff)
		if guide_id > 0:
			result.guide_unit_id = guide_id
			result.guide_warning_complete = cavern.get("guide_warning_complete") is bool and cavern.guide_warning_complete and result.left_cave and result.has("first_camp") and result.first_camp.stage in ["reported","scouted","free"] and not result.first_camp.get("warning_pending",false)
			result.guide_released = cavern.get("guide_released") is bool and cavern.guide_released and (result.guide_warning_complete or state == "skipped") and not result.get("founding_pending",false)
		if cavern.get("healer_released") is bool and cavern.healer_released and result.tribesman_taken and result.boss_defeated and result.left_cave and not result.get("founding_pending",false):
			result.healer_released = true
		result["story_lessons"] = _opening_ids(cavern.get("story_lessons", []))
		var post: Variant = _position(cavern.get("guide_post", []))
		if result.active and post is Vector3 and post.is_finite():
			result["guide_post"] = post
	if cavern.has("rise_at"):
		result["rise_at"] = _position(cavern.rise_at)
	if (raw_hp is float or raw_hp is int) and is_finite(float(raw_hp)) and float(raw_hp) > 0.0:
		result["boss_hp"] = float(raw_hp)
	return result


## A whole number within [low, high] (JSON may hand it over as a float), else 0.
static func _rebuilding(raw: Variant) -> Dictionary:
	var result := {"pending": false, "completed": 0, "progress": 0.0, "cycle": 0.0, "stock": {"wood": 0, "stone": 0, "fiber": 0}}
	if not raw is Dictionary:
		return result
	if raw.get("pending") is bool and raw.pending:
		result.pending = true
		return result
	var plan := ["CAMPFIRE", "STORAGE_PIT", "FORAGER_LODGE"]
	result.completed = _opening_int(raw.get("completed"), 0, plan.size())
	if raw.get("stock") is Dictionary:
		for key in result.stock:
			result.stock[key] = _opening_int(raw.stock.get(key), 0, 48)
	if result.completed < plan.size():
		var progress: Variant = raw.get("progress")
		var cycle: Variant = raw.get("cycle")
		if (progress is float or progress is int) and progress > 0.0 and progress < GameData.BUILDINGS[plan[result.completed]].build_time:
			result.progress = float(progress)
		elif (cycle is float or cycle is int) and cycle >= 0 and cycle < 11.0:
			result.cycle = float(cycle)
	return result


static func _opening_int(raw: Variant, low: int, high: int) -> int:
	if typeof(raw) == TYPE_INT:
		return int(raw) if int(raw) >= low and int(raw) <= high else 0
	if typeof(raw) == TYPE_FLOAT and is_finite(float(raw)) and float(raw) == floorf(float(raw)) \
			and float(raw) >= float(low) and float(raw) <= float(high):
		return int(raw)
	return 0


## Phase 2 gather and foe ids: optional, and a malformed list loses only its bad entries.
static func _opening_ids(raw: Variant) -> Array:
	var ids: Array = []
	if typeof(raw) != TYPE_ARRAY:
		return ids
	for entry: Variant in raw:
		if typeof(entry) == TYPE_STRING and not str(entry).is_empty() and not ids.has(str(entry)) and ids.size() < 32:
			ids.append(str(entry))
	return ids


static func _valid_mount_bond(unit: Dictionary, animal: Dictionary, factions: Dictionary, count: int) -> bool:
	if float(unit.get("hp", 0.0)) <= 0.0 or unit.get("is_child") == true or unit.get("is_leader") == true \
			or unit.get("is_caveman") == true or int(unit.get("role", -1)) != GameData.Role.WARRIOR \
			or int(unit.get("bonded_mount_id", 0)) != int(animal.get("livestock_id", -1)):
		return false
	var owner := int(animal["owner_faction"])
	var fid := int(unit.get("original_faction_id", -1)) if unit.get("is_wounded") == true else int(unit["faction_id"])
	var warrior_class := int(unit.get("warrior_class", GameData.WarriorClass.SPEARMAN))
	var rank_key := "ranged_rank" if PerkSystem.trains_ranged(warrior_class) else "melee_rank"
	return fid == owner and Farming.can_bond_warrior(animal["animal_type"], PerkSystem.get_level(factions[owner]),
		warrior_class, int(unit.get(rank_key, 0)), count)


static func _validate_shrines(records: Dictionary) -> bool:
	if records.size() < 12 or records.size() > 16:
		return false
	var source: Resource = load(Layout.SOURCE_PATH)
	for id in records:
		if not id is String:
			return false
		var site: Dictionary = source.item_by_id(source.shrine_candidates, id)
		var record: Variant = records[id]
		if site.is_empty() or not _matches(record, {"event": TYPE_STRING, "clears": TYPE_INT, "ready_at": TYPE_FLOAT}):
			return false
		var clears := int(record["clears"])
		var ready := float(record["ready_at"])
		if not record["event"] in WorldPlacement.EVENTS[site["kind"]] or clears < 0 or clears > 3:
			return false
		if ready < 0.0 or (ready > 0.0) != (clears in [1, 2]):
			return false
		var at: Vector2 = site["at"]
		for colony in source.colonies:
			if at.distance_squared_to(colony["at"]) < 300.0 ** 2:
				return false
	return true


static func _scale_legacy_blessing_timer(owner: Dictionary, key: String, legacy_cooldown: float) -> void:
	if owner.has(key):
		owner[key] = clampf(float(owner[key]), 0.0, legacy_cooldown) * GameData.DAILY_INTERVAL_MULT


## Returns {enabled, explored_flags, last_known_camps} for MapExploration.reset(), or {} when the data is invalid.
static func _unpack_map_exploration(data: Variant) -> Dictionary:
	var dimensions := MapExploration.grid_dimensions(Layout.WORLD_SIZE)
	var count := dimensions.x * dimensions.y
	if not _matches(data, {"enabled": TYPE_BOOL, "sector_count": TYPE_INT, "explored": TYPE_STRING}):
		return {}
	if int(data["sector_count"]) != count:
		return {}
	var flags := MapExploration.unpack_flags(data["explored"], count)
	if flags.is_empty():
		return {}
	var camps_out: Dictionary = {}
	var raw_map: Dictionary = data as Dictionary
	if raw_map.has("last_known_camps"):
		var raw_camps: Variant = raw_map["last_known_camps"]
		if typeof(raw_camps) != TYPE_DICTIONARY:
			return {}
		var camps_dict: Dictionary = raw_camps as Dictionary
		for raw_fid in camps_dict:
			var fid_str: String = str(raw_fid)
			if not fid_str.is_valid_int():
				return {}
			var fid: int = int(fid_str)
			if fid <= 0 or fid == 5 or str(fid) != fid_str:
				return {}
			var entry: Variant = camps_dict[raw_fid]
			if not _matches(entry, {"day": TYPE_INT, "structures": TYPE_ARRAY, "strength_band": TYPE_STRING}):
				return {}
			var ed: Dictionary = entry as Dictionary
			if int(ed["day"]) < 1 or not (str(ed["strength_band"]) in ["Small", "Medium", "Large"]):
				return {}
			var camp_pos: Variant = _position(ed.get("camp_pos"))
			if camp_pos == null:
				return {}
			var structs_out: Array[Dictionary] = []
			for raw_s in (ed["structures"] as Array):
				if not _matches(raw_s, {"type": TYPE_STRING}):
					return {}
				var sd: Dictionary = raw_s as Dictionary
				var b_type: String = str(sd["type"])
				if not GameData.BUILDINGS.has(b_type):
					return {}
				var s_pos: Variant = _position(sd.get("pos"))
				if s_pos == null:
					return {}
				structs_out.append({"type": b_type, "pos": s_pos})
			camps_out[fid] = {
				"day": int(ed["day"]),
				"structures": structs_out,
				"strength_band": str(ed["strength_band"]),
				"camp_pos": camp_pos,
			}
			if ed.has("name") and ed.name is String and str(ed.name).length() <= 256:
				camps_out[fid]["name"] = ed.name
			if ed.has("intel") and MapExploration.SettlementIntel.valid_snapshot(ed.intel, int(ed.day)):
				camps_out[fid]["intel"] = MapExploration.SettlementIntel.normalize_snapshot(ed.intel)
	return {"enabled": data["enabled"], "explored_flags": flags, "last_known_camps": camps_out}


static func _unpack_farm_building(building: Dictionary, legacy_clock: bool) -> bool:
	if building.has("pen_review_columns") or building.has("pen_review_rows") or building.has("pen_review_gate_open"):
		if building.get("building_type")!="ANIMAL_PEN" or int(building.get("faction_id",-1))!=0 or not _matches(building,{"pen_review_columns":TYPE_INT,"pen_review_rows":TYPE_INT,"pen_review_gate_open":TYPE_BOOL}):return false
		if int(building.pen_review_columns) not in [1,2] or int(building.pen_review_rows) not in [1,2]:return false
		building.pen_review_columns=int(building.pen_review_columns)
		building.pen_review_rows=int(building.pen_review_rows)
	if not _matches(building, {"crop_stage": TYPE_INT, "crop_progress": TYPE_FLOAT, "crop_work": TYPE_FLOAT,
		"crop_tended": TYPE_BOOL, "pen_clock": TYPE_FLOAT}, false):
		return false
	if building.has("review_preferred_breed_species") and (building.get("building_type")!="ANIMAL_PEN" or int(building.get("faction_id",-1))!=0 or typeof(building.review_preferred_breed_species)!=TYPE_STRING or building.review_preferred_breed_species not in ["DEER","BOAR"]):return false
	var stage := int(building.get("crop_stage", Farming.CropStage.EMPTY))
	if not Farming.CropStage.values().has(stage):
		return false
	var grow_time := LEGACY_CROP_GROW_TIME if legacy_clock else Farming.CROP_GROW_TIME
	var pen_interval := LEGACY_PEN_INTERVAL if legacy_clock else Farming.PEN_INTERVAL
	var progress := float(building.get("crop_progress", 0.0))
	var work := float(building.get("crop_work", 0.0))
	var pen_clock := float(building.get("pen_clock", 0.0))
	if progress < 0.0 or progress > grow_time or work < 0.0 or work > Farming.CROP_WORK_TIMES[stage] \
			or pen_clock < 0.0 or pen_clock > pen_interval:
		return false
	if legacy_clock:
		if building.has("crop_progress"):
			building["crop_progress"] = progress / grow_time * Farming.CROP_GROW_TIME
		if building.has("pen_clock"):
			building["pen_clock"] = pen_clock / pen_interval * Farming.PEN_INTERVAL
	return true


static func _unpack_raid_directors(save: Dictionary, units: Dictionary) -> bool:
	var animals: Dictionary = save.get("animal_raid", {})
	if not _matches(animals, {"remaining": TYPE_FLOAT, "sequence": TYPE_INT, "loot": TYPE_DICTIONARY}, false):
		return false
	var beast_loot: Dictionary = animals.get("loot", {})
	for key in beast_loot:
		if key not in ["food", "hide", "bone"] or not _matches(beast_loot, {key: TYPE_FLOAT}) or float(beast_loot[key]) < 0.0:
			return false
	var nomads: Dictionary = save.get("nomadic_raid", {})
	if not _matches(nomads, {"remaining": TYPE_FLOAT, "sequence": TYPE_INT, "elapsed": TYPE_FLOAT,
			"members": TYPE_ARRAY, "pending": TYPE_ARRAY}, false):
		return false
	for director: Dictionary in [animals, nomads]:
		if float(director.get("remaining", 0.0)) < 0.0 or float(director.get("remaining", 0.0)) > 1200.0 \
				or int(director.get("sequence", 0)) < 0 or float(director.get("sequence", 0)) > 2147483647.0:
			return false
	var elapsed := float(nomads.get("elapsed", 0.0))
	if elapsed < 0.0 or elapsed > 125.0:
		return false
	var seen := {}
	for key: String in ["members", "pending"]:
		var ids: Array = nomads.get(key, [])
		if ids.size() > 5:
			return false
		var normalized: Array[int] = []
		for id in ids:
			if not _matches({"id": id}, {"id": TYPE_INT}) or not units.has(int(id)) or seen.has(int(id)):
				return false
			var unit: Dictionary = units[int(id)]
			var faction := int(unit["faction_id"])
			var downed: bool = faction == -3 and int(unit.get("original_faction_id", 0)) == GameData.NOMADIC_FACTION_ID \
				and unit.get("is_wounded") == true
			if not downed and (key == "pending" or faction != GameData.NOMADIC_FACTION_ID \
					or unit.get("is_raiding") != true or unit.get("is_wounded") == true):
				return false
			if int(unit.get("original_faction_id", 0)) != GameData.NOMADIC_FACTION_ID or float(unit["hp"]) <= 0.0 \
					or int(unit.get("role", -1)) != GameData.Role.WARRIOR or unit["is_leader"] == true \
					or unit.get("is_player_controlled") == true or unit.get("is_child") == true or unit.get("is_caveman") == true:
				return false
			seen[int(id)] = true
			normalized.append(int(id))
		if nomads.has(key):
			nomads[key] = normalized
	if not (nomads.get("members", []) as Array).is_empty() and not (nomads.get("pending", []) as Array).is_empty():
		return false
	for uid: int in units:
		var unit: Dictionary = units[uid]
		var nomad := int(unit["faction_id"]) == GameData.NOMADIC_FACTION_ID \
			or int(unit.get("original_faction_id", 0)) == GameData.NOMADIC_FACTION_ID
		if nomad and not seen.has(uid):
			return false
	return true


static func _unpack_animal_raid(animal: Dictionary) -> bool:
	if not _matches(animal, {"is_raiding": TYPE_BOOL, "is_rare_alpha": TYPE_BOOL}, false):
		return false
	var raiding: bool = animal.get("is_raiding") == true
	if raiding and (int(animal.get("owner_faction", -1)) != -1 or not animal.has("raid_target_pos")):
		return false
	if animal.has("raid_target_pos"):
		var raw: Variant = animal["raid_target_pos"]
		if not (raw is Array or raw is Vector3):
			return false
		var target: Variant = _position(raw)
		if not raiding or target == null or not (target as Vector3).is_finite():
			return false
		animal["raid_target_pos"] = target
	return true


static func _unpack_tribute_mounts(save: Dictionary, factions: Dictionary, taken: Dictionary) -> bool:
	for group: Dictionary in (save.get("travelling_groups", {}) as Dictionary).get("groups", {}).values():
		if not group.has("tribute_mount"):
			continue
		var mount: Variant = group["tribute_mount"]
		if not _matches(mount, {"animal_type": TYPE_STRING, "hp": TYPE_FLOAT, "owner_faction": TYPE_INT,
				"livestock_id": TYPE_INT, "bonded_rider_id": TYPE_INT, "training_feeds": TYPE_INT}) \
				or group.get("finished") == true or group.get("parley_done") != true or group["leg"] != "back" \
				or int(mount["owner_faction"]) != int(group["home_fid"]) or not Farming.MOUNTS.has(mount["animal_type"]) \
				or not _unpack_livestock(mount, factions, false):
			return false
		var id := int(mount["livestock_id"])
		if taken.has(id) or int(mount["bonded_rider_id"]) != 0 or int(mount.get("rider_unit_id", 0)) != 0 \
				or float(mount["hp"]) <= 0.0 or float(mount.get("maturity_remaining", 0.0)) != 0.0 \
				or int(mount["training_feeds"]) != Farming.MOUNT_TRAINING or mount.has("pen_position") \
				or mount.has("home_pos") or mount.has("pos") or mount.get("flight_state", "grounded") != "grounded" \
				or not _unpack_animal_raid(mount) or mount.get("is_raiding") == true:
			return false
		mount["livestock_id"] = id
		taken[id] = true
	return true


static func _unpack_livestock(animal: Dictionary, factions: Dictionary, legacy_clock: bool) -> bool:
	if not _matches(animal, {"owner_faction": TYPE_INT, "maturity_remaining": TYPE_FLOAT,
		"training_feeds": TYPE_INT, "rider_unit_id": TYPE_INT, "tame_cooldown": TYPE_FLOAT,
		"ring_scale": TYPE_FLOAT, "livestock_id": TYPE_INT, "bonded_rider_id": TYPE_INT,
		"missed_rations": TYPE_INT, "mount_stamina": TYPE_FLOAT,
		"flight_state": TYPE_STRING, "flight_stamina": TYPE_FLOAT}, false):
		return false
	if animal.has("ring_scale"):
		var rscale := float(animal["ring_scale"])
		if rscale < 0.5 or rscale > 3.0:
			return false
	var owner := int(animal.get("owner_faction", -1))
	if not animal.get("deer_saddle_fitted") is bool or animal.get("deer_saddle_fitted")!=true or owner!=0 or animal.get("animal_type")!="DEER" or not str(animal.get("regional_species","")).is_empty() or float(animal.get("maturity_remaining",0.0))>0.0:
		animal.erase("deer_saddle_fitted")
	if not animal.get("boar_saddle_fitted") is bool or animal.get("boar_saddle_fitted")!=true or owner!=0 or animal.get("animal_type")!="BOAR" or not str(animal.get("regional_species","")).is_empty() or float(animal.get("maturity_remaining",0.0))>0.0:
		animal.erase("boar_saddle_fitted")
	var training := int(animal.get("training_feeds", 0))
	var maturity := float(animal.get("maturity_remaining", 0.0))
	var maturity_time := LEGACY_MATURITY_TIME if legacy_clock else Farming.MATURITY_TIME
	var rider := int(animal.get("rider_unit_id", 0))
	if owner != -1 and (not factions.has(owner) or not Farming.TAME_CHANCES.has(animal["animal_type"])):
		return false
	if training < 0 or training > Farming.MOUNT_TRAINING or maturity < 0.0 or maturity > maturity_time or rider < 0:
		return false
	if owner == -1 and (training != 0 or maturity > 0.0 or rider != 0 or animal.has("pen_position")):
		return false
	if owner == -1 and (animal.has("livestock_id") or animal.has("bonded_rider_id")
			or animal.has("missed_rations") or animal.has("mount_stamina")):
		return false
	if animal.has("livestock_id") and (float(animal["livestock_id"]) < 1.0 or float(animal["livestock_id"]) >= 9007199254740991.0):
		return false
	if int(animal.get("bonded_rider_id", 0)) < 0 or int(animal.get("missed_rations", 0)) not in [0, 1, 2]:
		return false
	var stamina := float(animal.get("mount_stamina", 1.0))
	if stamina < 0.0 or stamina > 1.0:
		return false
	if animal.has("flight_state") or animal.has("flight_stamina"):
		if owner == -1 or not Farming.FLIGHT.has(animal["animal_type"]):
			return false
		var flight_stamina := float(animal.get("flight_stamina", 1.0))
		var flight_state: String = animal.get("flight_state", "grounded")
		if flight_stamina < 0.0 or flight_stamina > 1.0 or flight_state not in ["grounded", "airborne"]:
			return false
	if animal.has("pen_position"):
		animal["pen_position"] = _position(animal["pen_position"])
		if animal["pen_position"] == null:
			return false
	if legacy_clock and animal.has("maturity_remaining"):
		animal["maturity_remaining"] = maturity / maturity_time * Farming.MATURITY_TIME
	return float(animal.get("tame_cooldown", 0.0)) >= 0.0


static func _normalize_faction(faction: Dictionary, id: int) -> bool:
	if not _matches(faction, {
		"captured_cavemen": TYPE_INT,
		"nomad_hires_today": TYPE_INT,
		"blessing_cooldown": TYPE_FLOAT,
		"raid_cooldown": TYPE_FLOAT,
		"mount_acquire_timer": TYPE_FLOAT,
		"caveman_spawn_timer": TYPE_FLOAT,
		"diplomacy_event_cd": TYPE_FLOAT,
		"level": TYPE_INT,
		"xp": TYPE_FLOAT,
		"xp_by_source": TYPE_DICTIONARY,
		"xp_milestones": TYPE_DICTIONARY,
		"skill_points": TYPE_INT,
		"perks": TYPE_DICTIONARY,
	}, false) or float(faction.get("mount_acquire_timer", 0.0)) < 0.0:
		return false
	faction["camp_position"] = _position(faction.get("camp_position"))
	if faction["camp_position"] == null:
		return false
	# Optional tribal attire (C0, Job 10): a non-string rejects the save; an unknown one falls back to the default.
	if faction.has("tribal_attire"):
		if faction["tribal_attire"] is not String:
			return false
		if not GameData.TRIBAL_ATTIRES.has(faction["tribal_attire"]):
			faction.erase("tribal_attire")
	faction["id"] = id
	for key in ["ai_personality", "primary_lineage", "weapon_specialty", "patron_god", "tech_tier"]:
		faction[key] = int(faction[key])
	if not GameData.LINEAGE_DATA.has(faction["primary_lineage"]) or not GameData.WARRIOR_CLASS_NAMES.has(faction["weapon_specialty"]):
		return false
	if not GameData.PatronGod.values().has(faction["patron_god"]) or not GameData.TECH_TIER_NAMES.has(faction["tech_tier"]):
		return false
	faction["captured_cavemen"] = int(faction.get("captured_cavemen", 0))
	var hires := int(faction.get("nomad_hires_today", 0))
	if hires < 0 or hires > PerkSystem.NOMAD_HIRES_PER_DAY:
		return false
	faction["nomad_hires_today"] = hires
	if not _matches(faction["resources"], RESOURCE_FIELDS) or not _matches(faction["stockpile"], STOCKPILE_FIELDS):
		return false
	for key in ["fiber", "obsidian"]:
		if not faction.resources.has(key):
			faction.resources[key] = 0.0
	if not _matches(faction.resources, {"fiber": TYPE_FLOAT}) or faction.resources.fiber < 0:
		return false
	for key in GameData.SIGNATURE_RESOURCES:
		if not _matches(faction["resources"], {key: TYPE_FLOAT}, false) or float(faction["resources"].get(key, 0.0)) < 0.0:
			return false
	for saddle_key in ["deer_saddles", "boar_saddles"]:
		var saddle_qty:Variant=faction["stockpile"].get(saddle_key)
		if faction["stockpile"].has(saddle_key) and (not (saddle_qty is int or saddle_qty is float) or not is_finite(float(saddle_qty)) or floorf(float(saddle_qty))!=float(saddle_qty) or float(saddle_qty)<0 or float(saddle_qty)>1000000):
			faction["stockpile"].erase(saddle_key)
	if not _matches(faction["stockpile"], OPTIONAL_STOCKPILE_FIELDS, false):
		return false
	for key in STOCKPILE_FIELDS:
		faction["stockpile"][key] = int(faction["stockpile"][key])
	for key in OPTIONAL_STOCKPILE_FIELDS:
		if faction["stockpile"].has(key):
			faction["stockpile"][key] = int(faction["stockpile"][key])
	if faction.has("smith_order_review") and (id!=0 or not preload("res://scripts/core/smith_order_review.gd").valid(faction.smith_order_review)):
		return false
	if faction.has("worker_tool_review") and (id!=0 or not preload("res://scripts/core/worker_tool_review.gd").valid(faction.worker_tool_review)):
		return false
	if faction.has("smith_order_review") and preload("res://scripts/core/worker_tool_review.gd").RECIPES.has(faction.smith_order_review.recipe):
		var so:Dictionary=faction.smith_order_review
		var tool:Dictionary=faction.get("worker_tool_review",{})
		if tool.is_empty() or int(so.target)!=int(tool.worker):
			return false
		if not so.phase in ["delivered","cancelled"] and (int(so.id)!=int(tool.service_id) or int(so.tool_serial)!=int(tool.serial) or not tool.ready.is_empty()):
			return false
		if not tool.ready.is_empty() and (so.phase!="delivered" or int(so.id)!=int(tool.ready.id) or str(so.recipe)!=str(tool.ready.kind)):
			return false
	if faction.has("army_upkeep_review") and (id!=0 or not preload("res://scripts/core/army_upkeep_review.gd").valid(faction.army_upkeep_review)):
		return false
	for recipe in faction["craft_queue"]:
		if not GameData.CRAFT_RECIPES.has(recipe):
			return false
	for tenet in faction["tenets"]:
		if typeof(tenet) != TYPE_STRING:
			return false
	var level := clampi(int(faction.get("level", 1)), 1, PerkSystem.MAX_LEVEL)
	var xp := maxf(0.0, float(faction.get("xp", 0.0)))
	var xp_by_source: Dictionary = faction.get("xp_by_source", {})
	for key in xp_by_source:
		var amount: Variant = xp_by_source[key]
		if key is not String or key.is_empty() or (amount is not float and amount is not int) \
				or not is_finite(float(amount)) or float(amount) < 0.0:
			return false
	if not faction.has("xp_by_source"):
		var old_threshold := 80.0 + float(level - 1) * 55.0
		xp *= PerkSystem.xp_for_next_level(level) / old_threshold
	elif level == 12 and xp == 0.0:
		# Level 12 was the cap before O11, so those saves kept only the source totals past it.
		var earned := 0.0
		for amount in xp_by_source.values():
			earned += float(amount)
		xp = clampf(earned - PerkSystem.xp_to_reach(level), 0.0, PerkSystem.xp_for_next_level(level) - 1.0)
	var milestones: Dictionary = faction.get("xp_milestones", {})
	for key in milestones:
		if key is not String or key.is_empty() or typeof(milestones[key]) != TYPE_BOOL or not milestones[key]:
			return false
	faction["level"] = level
	faction["xp"] = 0.0 if level == PerkSystem.MAX_LEVEL else xp
	faction["xp_by_source"] = xp_by_source
	faction["skill_points"] = maxi(0, int(faction.get("skill_points", 0)))
	var clean_perks := {}
	if faction.has("perks"):
		var raw_perks: Dictionary = faction["perks"]
		for perk_id in raw_perks:
			if typeof(perk_id) != TYPE_STRING or not PerkSystem.PERK_DEFINITIONS.has(perk_id):
				return false
			var raw_rank: Variant = raw_perks[perk_id]
			if (typeof(raw_rank) != TYPE_INT and typeof(raw_rank) != TYPE_FLOAT) or not is_finite(float(raw_rank)):
				return false
			if float(raw_rank) != floorf(float(raw_rank)):
				return false
			var max_r: int = int(PerkSystem.PERK_DEFINITIONS[perk_id]["max_rank"])
			var rank_i: int = int(raw_rank)
			if rank_i < 0 or rank_i > max_r:
				return false
			if rank_i > 0:
				clean_perks[perk_id] = rank_i
	faction["perks"] = clean_perks
	return true


static func _unpack_wild_bands(save: Dictionary, live_units: Dictionary, seen_unit_ids: Dictionary) -> bool:
	var matching_members := {}
	if save.has("wild_bands"):
		var snapshot: Dictionary = save["wild_bands"]
		if not _matches(snapshot, {"bands": TYPE_DICTIONARY, "reserves": TYPE_DICTIONARY}):
			return false
		var source: Resource = load(Layout.SOURCE_PATH)
		var bands: Dictionary = snapshot["bands"]
		if bands.size() > source.regions.size() * WildBandPlacement.SECTORS:
			return false
		for id: Variant in bands:
			if not _unpack_wild_band(id, bands[id], source, live_units, seen_unit_ids, matching_members):
				return false
		var reserves: Dictionary = snapshot["reserves"]
		if reserves.size() > source.regions.size():
			return false
		for region: Variant in reserves:
			if not region is String or (region != "home" and not WildBands.NATIVES.has(region)) \
					or not reserves[region] is Array or reserves[region].size() > WildBandPlacement.SPARE_SITES:
				return false
			var points: Array = reserves[region]
			for i in points.size():
				var point := _wild_band_position(points[i], source, region)
				if point == Vector3.INF:
					return false
				points[i] = point
	for uid: int in live_units:
		var unit: Dictionary = live_units[uid]
		if unit.get("band_id", "") != matching_members.get(uid, ""):
			return false
	return true


static func _unpack_wild_band(id: Variant, band: Variant, source: Resource, live_units: Dictionary,
		seen_unit_ids: Dictionary, matching_members: Dictionary) -> bool:
	if not id is String or not _matches(band, {"id": TYPE_STRING, "region": TYPE_STRING,
			"disposition": TYPE_STRING, "provoked": TYPE_BOOL, "level": TYPE_INT, "target_size": TYPE_INT,
			"members": TYPE_ARRAY, "reform_day": TYPE_INT}):
		return false
	var region: String = band["region"]
	var sector := str(id).get_slice(":", 1).to_int()
	if id != band["id"] or id != "%s:%d" % [region, sector] or sector not in range(1, WildBandPlacement.SECTORS + 1) \
			or band["disposition"] not in WildBands.DISPOSITIONS or (region == "home" and band["disposition"] == "hostile") \
			or int(band["level"]) not in range(1, Generations.MAX_UNIT_LEVEL + 1) or int(band["reform_day"]) < 0 \
			or int(band["target_size"]) not in range(2, WildBands.MAX_MEMBERS + 1) \
			or band["members"].size() > WildBands.MAX_MEMBERS or (region != "home" and not WildBands.NATIVES.has(region)):
		return false
	# Job 9 adds the next refill day. Job 8 saves lack it, so a band may refill on its first midnight.
	if not _matches(band, {"next_refill_day": TYPE_INT}, false) or int(band.get("next_refill_day", 0)) < 0:
		return false
	var home := _wild_band_position(band.get("home"), source, region)
	if home == Vector3.INF:
		return false
	band["home"] = home
	for member: Variant in band["members"]:
		if not _matches(member, {"unit_id": TYPE_INT, "lineage": TYPE_INT, "gender": TYPE_INT,
				"appearance_seed": TYPE_INT, "outfit_kit": TYPE_STRING, "unit_level": TYPE_INT, "hp": TYPE_FLOAT,
				"unit_name": TYPE_STRING, "base_hp_stat": TYPE_FLOAT, "base_melee_stat": TYPE_FLOAT,
				"base_ranged_stat": TYPE_FLOAT, "food_offer_count": TYPE_INT, "unit_xp": TYPE_FLOAT}):
			return false
		var uid := int(member["unit_id"])
		var lineage := int(member["lineage"])
		if uid <= 0 or uid >= 0x7fffffff or matching_members.has(uid) or lineage not in GameData.PLAYABLE_LINEAGES \
				or int(member["gender"]) not in GameData.Gender.values() or int(member["appearance_seed"]) <= 0 \
				or int(member["unit_level"]) not in range(1, Generations.MAX_UNIT_LEVEL + 1) \
				or float(member["hp"]) < 0.0 or float(member["hp"]) > 1000.0 or float(member["unit_xp"]) < 0.0 \
				or float(member["base_hp_stat"]) <= 0.0 or float(member["base_melee_stat"]) <= 0.0 \
				or float(member["base_ranged_stat"]) <= 0.0 or int(member["food_offer_count"]) < 0:
			return false
		# Takeovers can mix the member's original lineage and kit into a different band's records.
		var kit: String = member["outfit_kit"]
		if kit not in Generations.BASELINE_KITS and kit not in Generations.LINEAGE_KITS[lineage]:
			return false
		if live_units.has(uid):
			var live: Dictionary = live_units[uid]
			if live.get("band_id", "") != id or live.get("is_leader") == true or live.get("is_child") == true \
					or live.get("is_caveman") == true or live.get("feral_state", "") not in ["roaming", "wary", "hostile", "subdued"]:
				return false
			for field: String in ["lineage", "gender", "appearance_seed", "outfit_kit", "unit_level", "hp"]:
				if live.get(field) != member[field]:
					return false
		elif seen_unit_ids.has(uid):
			return false
		matching_members[uid] = id
		seen_unit_ids[uid] = true
	return true


static func _wild_band_position(raw: Variant, source: Resource, region: String) -> Vector3:
	var unpacked: Variant = _position(raw)
	if not unpacked is Vector3 or not unpacked.is_finite() or unpacked.y < 0.0 or unpacked.y > World.HEIGHTMAP_MAX_M:
		return Vector3.INF
	if source.region_at(Vector2(unpacked.x, unpacked.z)) != region:
		return Vector3.INF
	return unpacked


## Optional duty belongs to the validated native unit, never an independent reconstructed actor.
static func _normalize_personal_party(units: Dictionary, guest_id: int, reserved_slots: Array[int] = []) -> void:
	var candidates: Array = []
	var counts := {}
	for unit in units.values():
		if "--p2-diagnostic" in OS.get_cmdline_user_args() and not str(unit.get("named_companion_key","")).is_empty():
			print("P2 normalize ",unit.get("unit_name")," order=",unit.get("personal_party_order")," returning=",unit.get("personal_party_returning")," role=",unit.get("role")," cargo=",unit.get("carry_amount")," porter=",unit.get("porter_cargo")," group=",unit.get("travel_group_id")," mount=",unit.get("bonded_mount_id"))
		if not unit.has("personal_party_order"):
			unit.erase("personal_party_returning")
			unit.erase("party_combat_mode")
			continue
		var raw: Variant = unit.personal_party_order
		var valid: bool = (raw is int or raw is float) and is_finite(float(raw)) and floorf(float(raw)) == float(raw) and float(raw) > 0 and float(raw) < 1000000000
		if valid:
			var order := int(raw)
			counts[order] = int(counts.get(order,0)) + 1
			if not unit.is_leader and not unit.get("is_child",false) and not unit.get("is_player_controlled",false) and int(unit.unit_id) != guest_id and int(unit.faction_id) in [0,-3] and (int(unit.faction_id)==0 or (unit.get("is_wounded",false) and int(unit.get("original_faction_id",-1))==0)) and unit.get("personal_party_returning",false) is bool and float(unit.get("carry_amount",0.0)) <= 0.0 and unit.get("porter_cargo",{}).is_empty() and int(unit.get("travel_group_id",-1)) < 0 and int(unit.get("bonded_mount_id",0)) == 0:
				candidates.append({"unit":unit,"order":order,"returning":unit.get("personal_party_returning",false),"mode":"DEFEND" if unit.get("party_combat_mode")=="DEFEND" else "PACIFIST"})
		unit.erase("personal_party_order")
		unit.erase("personal_party_returning")
		unit.erase("party_combat_mode")
	candidates.sort_custom(func(a,b): return a.order < b.order)
	var accepted := 0
	for row in candidates:
		if accepted >= 4 - reserved_slots.size() or counts.get(row.order,0) != 1 or row.order in reserved_slots or (not reserved_slots.is_empty() and row.order > 4):
			continue
		row.unit.personal_party_order = row.order if not reserved_slots.is_empty() else accepted + 1
		row.unit.personal_party_returning = row.returning
		if row.mode=="DEFEND":
			row.unit.party_combat_mode="DEFEND"
		if "--p2-diagnostic" in OS.get_cmdline_user_args() and not str(row.unit.get("named_companion_key","")).is_empty():
			print("P2 accepted ",row.unit.unit_name," order=",row.unit.personal_party_order)
		accepted += 1


static func _unpack_unit(unit: Dictionary, factions: Dictionary = {}) -> bool:
	var u_fid: int = int(unit["faction_id"])
	var valid_u_fid: bool = u_fid == GameData.NOMADIC_FACTION_ID or u_fid in range(-3, 7) \
		or (u_fid >= 7 and (factions.is_empty() or factions.has(u_fid)))
	if not _matches(unit, UNIT_FIELDS, false) or not valid_u_fid:
		return false
	if unit.get("is_shaman") == true:
		var player_member: bool = u_fid == 0 or (u_fid == -3 and unit.get("is_wounded") == true and int(unit.get("original_faction_id", -1)) == 0)
		if not player_member or unit["is_leader"] == true or unit.get("is_child") == true \
				or int(unit.get("role", -1)) != GameData.Role.SHAMAN or int(unit.get("life_stage", -1)) != Generations.LifeStage.ELDER \
				or int(unit.get("age_years", 0)) < Generations.ELDER_AGE or float(unit["hp"]) <= 0.0:
			return false
	var bonded_mount := int(unit.get("bonded_mount_id", 0))
	var riding_drill := float(unit.get("riding_drill", 0.0))
	if bonded_mount < 0 or riding_drill < 0.0 or riding_drill > Farming.RIDING_DRILL_TIME \
			or (bonded_mount == 0 and riding_drill != 0.0):
		return false
	if unit.has("bonded_mount_id"):
		unit["bonded_mount_id"] = bonded_mount
	if unit.has("riding_drill"):
		unit["riding_drill"] = riding_drill
	if unit.has("scout_task") and not _unpack_scout_task(unit):
		return false
	if not WoundRules.is_valid_snapshot(unit.get("combat_wounds", {})):
		return false
	var kin_id := str(unit.get("cave_kin_id", ""))
	if not kin_id.is_empty() and kin_id not in ["deeproot_listener", "gloomcap_tender", "gloomcap_child"]:
		return false
	var feral_state: String = str(unit.get("feral_state", ""))
	if not feral_state in FeralRecruitment.VALID_STATES:
		return false
	var feral_cd := float(unit.get("food_offer_cd", 0.0))
	var feral_offers := int(unit.get("food_offer_count", 0))
	var captive_res := float(unit.get("captive_resistance", 0.0))
	var captive_missed := int(unit.get("captive_missed_rations", 0))
	if feral_cd < 0.0 or feral_offers < 0 or captive_res < 0.0 or captive_res > FeralRecruitment.CAPTIVE_RESISTANCE_MAX \
			or not captive_missed in range(FeralRecruitment.CAPTIVE_MAX_MISSED_RATIONS + 1):
		return false
	if feral_state == "":
		if unit.has("captive_shack_pos") or feral_cd > 0.0 or feral_offers > 0 or captive_res > 0.0 or captive_missed > 0:
			return false
	elif feral_state in ["roaming", "wary", "hostile"]:
		if int(unit["faction_id"]) != -1 or unit.get("is_wounded") == true or unit.has("captive_shack_pos") \
				or captive_res > 0.0 or captive_missed > 0:
			return false
	elif feral_state == "subdued":
		if int(unit["faction_id"]) != -3 or int(unit.get("original_faction_id", -99)) != -1 \
				or unit.get("is_wounded") != true or unit.get("is_healing_in_shack") == true \
				or unit.has("captive_shack_pos") or captive_missed > 0:
			return false
	elif feral_state == "captive":
		var shack_pos: Variant = _position(unit.get("captive_shack_pos"))
		if int(unit["faction_id"]) != -3 or int(unit.get("original_faction_id", -99)) != -1 or shack_pos == null:
			return false
		unit["captive_shack_pos"] = shack_pos
	if unit.has("food_offer_count"):
		unit["food_offer_count"] = feral_offers
	if unit.has("captive_missed_rations"):
		unit["captive_missed_rations"] = captive_missed
	var downed_by := int(unit.get("downed_by_faction", -3))
	var orig := int(unit.get("original_faction_id", -1))
	var valid_orig_fid := orig in range(7) or (orig >= 7 and (factions.is_empty() or factions.has(orig))) \
		or orig == GameData.NOMADIC_FACTION_ID or (feral_state == "subdued" and orig == -1)
	var valid_attacker := downed_by in range(-2, 7) or (downed_by >= 7 and (factions.is_empty() or factions.has(downed_by))) \
		or downed_by == GameData.NOMADIC_FACTION_ID
	if downed_by != -3 and (not valid_attacker or unit.get("is_wounded") != true or u_fid != -3 or not valid_orig_fid):
		return false
	if not int(unit.get("hungry_days", 0)) in range(3):
		return false
	for key in ["melee_rank", "ranged_rank"]:
		if unit.has(key):
			unit[key] = clampi(int(unit[key]), 0, 5)
	if not GameData.LINEAGE_DATA.has(int(unit.get("lineage", GameData.Lineage.CRAG_BORN))):
		return false
	if not GameData.ROLE_NAMES.has(int(unit.get("role", GameData.Role.FORAGER))):
		return false
	if not GameData.WARRIOR_CLASS_NAMES.has(int(unit.get("warrior_class", GameData.WarriorClass.SPEARMAN))):
		return false
	if not GameData.SQUAD_ORDER_NAMES.has(int(unit.get("squad_order", GameData.SquadOrder.FOLLOW))):
		return false
	var archetype: Variant = unit.get("archetype", "")
	var archetype_faction := int(unit.get("original_faction_id", -1)) if unit.get("is_wounded") == true else int(unit["faction_id"])
	if typeof(archetype) != TYPE_STRING or (archetype != "" and (archetype != GameData.FLINTMASK_SCOUT
			or archetype_faction != 5 or unit.get("is_caveman") != true or unit.get("is_child") == true)):
		return false
	var equipped_weapon_id: String = str(unit.get("equipped_weapon_id", ""))
	if equipped_weapon_id != "" and not GameData.WEAPON_DEFS.has(equipped_weapon_id):
		return false
	unit["equipped_weapon_id"] = equipped_weapon_id
	var equipped_armor_id: String = str(unit.get("equipped_armor_id", ""))
	if equipped_armor_id != "" and not GameData.ARMOR_DEFS.has(equipped_armor_id):
		return false
	unit["equipped_armor_id"] = equipped_armor_id
	for field: String in GameData.EXTRA_EQUIPMENT_SLOTS:
		var item_id: String = unit.get(field, "" if field == "equipped_offhand_id" else "NONE")
		if not GameData.EQUIPMENT_SLOTS[field]["defs"].has(item_id) and not (field == "equipped_offhand_id" and item_id.is_empty()):
			return false
		unit[field] = item_id
	var upgrade_tier := int(unit.get("gear_upgrade_tier", 0))
	if upgrade_tier < 0 or upgrade_tier > 3:
		return false
	unit["gear_upgrade_tier"] = upgrade_tier
	if unit.has("arena_recovery_remaining"):
		unit["arena_recovery_remaining"] = maxf(0.0, float(unit["arena_recovery_remaining"]))
	if unit.has("is_arena_combatant"):
		unit["is_arena_combatant"] = false
	unit["pos"] = _position(unit.get("pos"))
	unit["hold_position"] = _position(unit.get("hold_position", unit["pos"]))
	unit["raid_target_pos"] = _position(unit.get("raid_target_pos", Vector3.ZERO))
	unit["travel_target"] = _position(unit.get("travel_target", Vector3.ZERO))
	if unit.has("home_hut_pos"):
		unit["home_hut_pos"] = _position(unit.get("home_hut_pos"))
		if unit["home_hut_pos"] == null:
			return false
	for need_key in ["hunger", "energy", "social"]:
		if unit.has(need_key):
			var nv := float(unit[need_key])
			if not is_finite(nv) or nv < 0.0 or nv > 100.0:
				return false
	if unit.has("bed_slot_index") and int(unit["bed_slot_index"]) < -1:
		return false
	if unit.has("age_years") and (int(unit["age_years"]) < 0 or int(unit["age_years"]) > 120):
		return false
	if unit.has("life_stage") and (int(unit["life_stage"]) < 0 or int(unit["life_stage"]) > 2):
		return false
	if unit.has("unit_level") and (int(unit["unit_level"]) < 1 or int(unit["unit_level"]) > 10):
		return false
	if unit.has("unit_xp"):
		var uxp: float = float(unit["unit_xp"])
		if not is_finite(uxp) or uxp < 0.0:
			return false
	if unit.has("partner_id") and int(unit["partner_id"]) < -1:
		return false
	if unit.has("household_id") and int(unit["household_id"]) < 0:
		return false
	if unit.has("curated_outfit_id") and unit["curated_outfit_id"] != "" and unit["curated_outfit_id"] not in Generations.CURATED_OUTFITS:
		return false
	if unit.has("appearance_seed") and int(unit["appearance_seed"]) < 0:
		return false
	# Create Your Chieftain (optional): an unknown body or voice falls back to the ID-picked body and shared voice.
	if unit.has("body_variant") and (unit.get("is_child") == true
			or not ChieftainProfile.fits(int(unit.get("gender", GameData.Gender.MALE)), unit["body_variant"])):
		unit.erase("body_variant")
	if unit.has("voice_id") and not ChieftainProfile.is_voice(unit["voice_id"]):
		unit.erase("voice_id")
	# C2 (Job 13, optional): an unknown skin tone or face falls back to the lineage's own skin and a bare face.
	if unit.has("skin_tone") and not ChieftainProfile.UnitLook.is_skin_tone(unit["skin_tone"]):
		unit.erase("skin_tone")
	if unit.has("face_preset") and not ChieftainProfile.UnitLook.is_face_preset(unit["face_preset"]):
		unit.erase("face_preset")
	unit["travel_group_id"] = int(unit.get("travel_group_id", -1))
	var out_id: String = str(unit.get("assigned_outpost_id", ""))
	if not out_id.is_empty() and not _valid_outpost_site_ids().has(out_id):
		return false
	if not _is_valid_cargo_dict(unit.get("porter_cargo", {})):
		return false
	return unit["pos"] != null and unit["hold_position"] != null and unit["raid_target_pos"] != null and unit["travel_target"] != null


static func _unpack_scout_task(unit: Dictionary) -> bool:
	var task: Variant = unit["scout_task"]
	if not _matches(task, {"phase": TYPE_STRING, "lap": TYPE_FLOAT}):
		return false
	task["target"] = _position(task.get("target"))
	task["home"] = _position(task.get("home"))
	task["lap"] = float(task["lap"])
	return task["target"] != null and task["home"] != null \
		and task["phase"] in ["outbound", "circling", "resting", "returning"] \
		and task["lap"] >= 0.0 and task["lap"] <= Farming.SCOUT_LAP_TIME \
		and int(unit.get("bonded_mount_id", 0)) > 0 and float(unit.get("riding_drill", 0.0)) >= Farming.RIDING_DRILL_TIME


## A record keeps its rider's mount inside its own snapshot, without a position.
static func _unpack_recorded_mount(rider: Dictionary, factions: Dictionary, legacy_clock: bool) -> bool:
	if rider.has("scout_task"):
		return false
	var bonded := int(rider.get("bonded_mount_id", 0))
	if not rider.has("mount"):
		return bonded == 0
	var mount: Variant = rider["mount"]
	if not _matches(mount, {"animal_type": TYPE_STRING, "hp": TYPE_FLOAT, "owner_faction": TYPE_INT,
			"livestock_id": TYPE_INT, "bonded_rider_id": TYPE_INT, "training_feeds": TYPE_INT}) \
			or mount.has("pos") or mount.has("home_pos") or not GameData.WILDLIFE_DATA.has(mount["animal_type"]) \
			or int(mount["owner_faction"]) < 0 or not _unpack_livestock(mount, factions, legacy_clock):
		return false
	if mount.has("pen_position"):
		mount["pen_position"] = pack_position(mount["pen_position"])
	var uid := int(rider["unit_id"])
	mount["livestock_id"] = int(mount["livestock_id"])
	mount["bonded_rider_id"] = int(mount["bonded_rider_id"])
	mount["rider_unit_id"] = int(mount.get("rider_unit_id", 0))
	return bonded == mount["livestock_id"] and mount["bonded_rider_id"] == uid and mount["rider_unit_id"] in [0, uid] \
		and float(mount["hp"]) > 0.0 and Farming.MOUNTS.has(mount["animal_type"]) \
		and float(mount.get("maturity_remaining", 0.0)) <= 0.0 and int(mount["training_feeds"]) >= Farming.MOUNT_TRAINING \
		and mount.get("flight_state", "grounded") == "grounded"


static func _recorded_riders(save: Dictionary) -> Array[Dictionary]:
	var riders: Array[Dictionary] = []
	for group: Dictionary in (save.get("travelling_groups", {}) as Dictionary).get("groups", {}).values():
		if group["finished"] == false:
			riders.append_array(group["members"])
	for colony: Dictionary in (save.get("colony_simulation", {}) as Dictionary).values():
		riders.append_array(colony["members"])
	return riders


static func _unpack_air_route(group: Dictionary) -> bool:
	if not _matches(group, {"air_route": TYPE_BOOL, "air_lap": TYPE_FLOAT, "air_rest": TYPE_FLOAT}, false):
		return false
	if group.get("air_route") != true:
		return not group.has("air_lap") and not group.has("air_rest")
	var lap := float(group.get("air_lap", -1.0))
	var rest := float(group.get("air_rest", -1.0))
	if group["kind"] != "scout" or lap < 0.0 or lap > Farming.SCOUT_LAP_TIME or rest < 0.0 or rest > GameData.DAY_LENGTH_SECONDS:
		return false
	if group["state"] == "live":
		return group["live_ids"].size() <= 1 and group["members"].is_empty()
	return group["members"].size() == 1 and group["live_ids"].is_empty() \
		and Farming.FLIGHT.has(group["members"][0].get("mount", {}).get("animal_type", ""))


static func _unpack_travelling_groups(save: Dictionary, seen_unit_ids: Dictionary) -> bool:
	if not save.has("travelling_groups"):
		return true
	var tg: Variant = save["travelling_groups"]
	if not _matches(tg, {"next_group_id": TYPE_INT, "groups": TYPE_DICTIONARY}):
		return false
	var tg_dict: Dictionary = tg
	if int(tg_dict["next_group_id"]) < 1:
		return false
	var raw_groups: Dictionary = tg_dict["groups"]
	for g_key in raw_groups:
		var g: Variant = raw_groups[g_key]
		if not _matches(g, {
			"id": TYPE_INT, "kind": TYPE_STRING, "home_fid": TYPE_INT, "target_fid": TYPE_INT,
			"leg": TYPE_STRING, "state": TYPE_STRING, "route": TYPE_ARRAY, "route_len": TYPE_FLOAT,
			"progress_m": TYPE_FLOAT, "speed": TYPE_FLOAT, "cargo": TYPE_DICTIONARY, "delivered": TYPE_BOOL,
			"members": TYPE_ARRAY, "live_ids": TYPE_ARRAY, "finished": TYPE_BOOL,
		}):
			return false
		var gd: Dictionary = g
		if not gd["kind"] in ["raid", "porter", "tribute", "scout", "trade"]:
			return false
		if gd.has("review_loot_op") and ("--earthroot-raid-loot-review" not in OS.get_cmdline_user_args() or not gd.has("review_empty_raid")):return false
		if gd.has("review_empty_raid"):
			if gd.review_empty_raid!=true or "--earthroot-empty-raid-review" not in OS.get_cmdline_user_args() or gd.kind!="raid" or gd.state!="live" or int(gd.home_fid)<7 or int(gd.target_fid)<7 or gd.home_fid==gd.target_fid:return false
			if not _matches(gd,{"review_origin_site":TYPE_STRING,"review_target_site":TYPE_STRING}):return false
			if not gd.get("return_cargo",{}) is Dictionary or not (gd.cargo as Dictionary).is_empty() or not (gd.get("return_cargo",{}) as Dictionary).is_empty():return false
			if not _matches(gd,{"review_route_hold":TYPE_BOOL,"review_route_restore_pending":TYPE_BOOL},false):return false
			if not (gd.members as Array).is_empty() or gd.get("air_route",false)==true:return false
			if not gd.finished:
				var review_ids:Dictionary={}
				for raw_id in gd.live_ids:
					if typeof(raw_id) not in [TYPE_FLOAT,TYPE_INT] or float(raw_id)!=float(int(raw_id)) or int(raw_id)<=0 or review_ids.has(int(raw_id)):return false
					review_ids[int(raw_id)]=true
					var actors:Array=save.units.filter(func(u):return int(u.get("unit_id",-1))==int(raw_id) and int(u.get("faction_id",-1))==int(gd.home_fid))
					if actors.size()!=1 or actors[0].get("is_dead",false) or int(actors[0].get("travel_group_id",-1))!=int(gd.id):return false
				if review_ids.is_empty():return false
			var review_sites:Variant=save.get("settlement_registry",{}).get("sites",{})
			if not review_sites is Dictionary or not review_sites.has(gd.review_origin_site) or not review_sites.has(gd.review_target_site):return false
			var raid_a:Variant=review_sites[gd.review_origin_site];var raid_b:Variant=review_sites[gd.review_target_site]
			if not raid_a is Dictionary or not raid_b is Dictionary or int(raid_a.get("owner_faction_id",-1))!=int(gd.home_fid) or int(raid_b.get("owner_faction_id",-1))!=int(gd.target_fid) or raid_a.get("status")!="ACTIVE" or raid_b.get("status")!="ACTIVE":return false

		if not _matches(gd, {"return_cargo": TYPE_DICTIONARY, "return_delivered": TYPE_BOOL,
				"trade_exchanged": TYPE_BOOL, "route_pending": TYPE_BOOL, "parley_done": TYPE_BOOL,
				"parley_pending": TYPE_BOOL, "tribute_mount": TYPE_DICTIONARY}, false):
			return false
		if (gd.has("parley_done") or gd.has("parley_pending") or gd.has("tribute_mount")) \
				and (gd["kind"] != "raid" or int(gd["target_fid"]) != 0 or int(gd["home_fid"]) <= 0 or int(gd["home_fid"]) == 5):
			return false
		if gd.get("parley_pending") == true and (gd.get("parley_done") == true or gd["leg"] != "out" \
				or gd["state"] != "live" or gd["finished"] == true or gd.get("raiding_engaged") == true or (gd["live_ids"] as Array).is_empty()):
			return false
		if gd.has("return_cargo") and not _is_valid_cargo_dict(gd["return_cargo"]):
			return false
		if not gd["leg"] in ["out", "back"] or not gd["state"] in ["abstract", "live"]:
			return false
		if int(gd["id"]) < 1 or float(gd["route_len"]) < 0.0 or float(gd["progress_m"]) < 0.0 or float(gd["speed"]) <= 0.0:
			return false
		if not _is_valid_cargo_dict(gd["cargo"]):
			return false
		gd["origin_pos"] = _position(gd.get("origin_pos", Vector3.ZERO))
		gd["target_pos"] = _position(gd.get("target_pos", Vector3.ZERO))
		if gd["origin_pos"] == null or gd["target_pos"] == null:
			return false
		var route: Array = gd["route"]
		if route.size() < 2:
			return false
		for pt in route:
			if not (pt is Array) or (pt as Array).size() != 2:
				return false
			if not is_finite(float(pt[0])) or not is_finite(float(pt[1])):
				return false
		if gd["finished"] == false:
			for lid in gd["live_ids"]:
				if (typeof(lid) != TYPE_INT and typeof(lid) != TYPE_FLOAT) or not seen_unit_ids.has(int(lid)):
					return false
			for snap in gd["members"]:
				if not _matches(snap, {"faction_id": TYPE_INT, "is_leader": TYPE_BOOL, "hp": TYPE_FLOAT}):
					return false
				if not _unpack_unit(snap):
					return false
				var m_uid := int((snap as Dictionary)["unit_id"])
				if m_uid <= 0 or seen_unit_ids.has(m_uid):
					return false
				seen_unit_ids[m_uid] = true
			if not _unpack_air_route(gd):
				return false
	return true


static func _unpack_colony_simulation(save: Dictionary, seen_unit_ids: Dictionary, valid_sites: Dictionary, claimed_sites: Dictionary, legacy_clock: bool) -> bool:
	if not save.has("colony_simulation"):
		return true
	var cs: Variant = save["colony_simulation"]
	if typeof(cs) != TYPE_DICTIONARY:
		return false
	var cs_dict: Dictionary = cs
	for key in cs_dict:
		var raw_c: Variant = cs_dict[key]
		if not _matches(raw_c, {
			"fid": TYPE_INT, "members": TYPE_ARRAY, "buildings": TYPE_ARRAY,
			"ai_timer": TYPE_FLOAT, "raid_cooldown": TYPE_FLOAT, "scout_cooldown": TYPE_FLOAT, "diplomacy_cd": TYPE_FLOAT,
		}):
			return false
		if not _matches(raw_c, {"mount_acquire_timer": TYPE_FLOAT}, false) or float(raw_c.get("mount_acquire_timer", 0.0)) < 0.0:
			return false
		var cd: Dictionary = raw_c
		var fid := int(cd["fid"])
		if not (fid in [1, 2, 3, 4, 6]) or str(fid) != str(key):
			return false
		cd["camp"] = _position(cd.get("camp"))
		if cd["camp"] == null:
			return false
		for m in cd["members"]:
			if not _matches(m, {"faction_id": TYPE_INT, "is_leader": TYPE_BOOL, "hp": TYPE_FLOAT}):
				return false
			if int((m as Dictionary)["faction_id"]) != fid or not _unpack_unit(m):
				return false
			var uid := int((m as Dictionary)["unit_id"])
			if uid <= 0 or seen_unit_ids.has(uid):
				return false
			seen_unit_ids[uid] = true
		for b in cd["buildings"]:
			if not _matches(b, BUILDING_FIELDS) or (b.building_type != "ARENA_PIT" and not GameData.BUILDINGS.has(b.building_type)):
				return false
			b["pos"] = _position(b.get("pos"))
			if b["pos"] == null or int(b["faction_id"]) != fid:
				return false
			if not _unpack_farm_building(b, legacy_clock):
				return false
			if not _unpack_outpost_building(b, valid_sites, claimed_sites):
				return false
	return true


static func _valid_outpost_site_ids() -> Dictionary:
	var ids := {}
	var world_res := load(Layout.SOURCE_PATH) as World
	if world_res != null:
		for site in world_res.outposts:
			ids[str(site["id"])] = true
	return ids


static func _is_valid_cargo_dict(cargo: Variant) -> bool:
	if typeof(cargo) != TYPE_DICTIONARY:
		return false
	for k in (cargo as Dictionary):
		if typeof(k) != TYPE_STRING or (k != "fiber" and not RESOURCE_FIELDS.has(k) and not GameData.SIGNATURE_RESOURCES.has(k)):
			return false
		var v: Variant = (cargo as Dictionary)[k]
		if (typeof(v) != TYPE_INT and typeof(v) != TYPE_FLOAT) or not is_finite(float(v)) or float(v) < 0.0:
			return false
	return true


static func _unpack_outpost_building(building: Dictionary, valid_sites: Dictionary, claimed_sites: Dictionary) -> bool:
	if not _matches(building, {"outpost_site_id": TYPE_STRING, "outpost_storage": TYPE_DICTIONARY}, false):
		return false
	var site_id: String = str(building.get("outpost_site_id", ""))
	if not site_id.is_empty():
		if building["building_type"] != "OUTPOST" or not valid_sites.has(site_id):
			return false
		if float(building["hp"]) > 0.0:
			if claimed_sites.has(site_id):
				return false
			claimed_sites[site_id] = true
	if building.has("outpost_storage") and (building["building_type"] != "OUTPOST" or not _is_valid_cargo_dict(building["outpost_storage"])):
		return false
	return true


static func _matches(value: Variant, fields: Dictionary, require_all: bool = true) -> bool:
	if typeof(value) != TYPE_DICTIONARY:
		return false
	for key in fields:
		if not value.has(key):
			if require_all:
				return false
			continue
		var actual_type := typeof(value[key])
		var expected_type: int = fields[key]
		if expected_type == TYPE_INT or expected_type == TYPE_FLOAT:
			if (actual_type != TYPE_INT and actual_type != TYPE_FLOAT) or not is_finite(float(value[key])):
				return false
			if expected_type == TYPE_INT and float(value[key]) != floorf(float(value[key])):
				return false
		elif actual_type != expected_type:
			return false
	return true


static func _position(value: Variant) -> Variant:
	if value is Vector3:
		return value
	# Older saves contain the JSON string form of the faction camp position.
	if value is String:
		var parts: PackedStringArray = value.trim_prefix("(").trim_suffix(")").split(",")
		if parts.size() != 3:
			return null
		for part in parts:
			if not part.strip_edges().is_valid_float():
				return null
		value = [parts[0].to_float(), parts[1].to_float(), parts[2].to_float()]
	if value is Array and value.size() == 3:
		for coordinate in value:
			if (typeof(coordinate) != TYPE_FLOAT and typeof(coordinate) != TYPE_INT) or not is_finite(float(coordinate)):
				return null
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return null


static func pack_position(position: Vector3) -> Array[float]:
	return [position.x, position.y, position.z]
