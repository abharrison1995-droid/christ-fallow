extends RefCounted
## Shared rival AI planning helpers used identically by live FactionController and simplified ColonySimulation.

const Data = preload("res://scripts/core/game_data.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const OutpostRules = preload("res://scripts/core/outpost_rules.gd")

const COLONY_PROJECTS := [
	"FORAGER_LODGE", "STORAGE_PIT", "CROP_FIELD",
	"CRAFTING_PIT", "BARRACKS", "ANIMAL_PEN", "WATCHTOWER", "SKY_ROOST",
]
const CAVEMAN_SPAWN_SECONDS := [92.0, 70.0, 52.0, 38.0, 28.0]
const CAVEMAN_PACK_MIN := [1, 2, 2, 3, 4]
const CAVEMAN_PACK_MAX := [2, 3, 4, 5, 6]
const CAVEMAN_POP_CAP := [6, 8, 10, 12, 14]
const PLAYER_TARGET_BONUS := [-25.0, 0.0, 15.0, 30.0, 45.0]
const RAID_COOLDOWN_MULTIPLIER := [1.6, 1.25, 1.0, 0.8, 0.65]


static func player_pressure_tier(state: Node) -> int:
	var level := PerkSystem.get_level(state.factions.get(0, {}))
	if level >= 11:
		return 4
	if level >= 8:
		return 3
	if level >= 5:
		return 2
	return 1 if level >= 3 else 0


static func raid_cooldown(state: Node, personality: int) -> float:
	var base := 55.0 if personality == Data.AIPersonality.OPPORTUNIST else 75.0
	return base * RAID_COOLDOWN_MULTIPLIER[player_pressure_tier(state)]


static func desired_warriors(adult_count: int) -> int:
	return maxi(3, int(float(adult_count) * 0.45))


static func warrior_class_for_slot(slot_idx: int, sig_class: int) -> int:
	var comp_class: int = Data.WarriorClass.JAVELINEER if sig_class == Data.WarriorClass.ARCHER else Data.WarriorClass.ARCHER
	var heavy_class: int = Data.WarriorClass.BRUTE if (sig_class == Data.WarriorClass.SPEARMAN or sig_class == Data.WarriorClass.KNIFE_RAIDER) else Data.WarriorClass.SPEARMAN
	if slot_idx % 4 == 2:
		return comp_class
	if slot_idx % 4 == 3:
		return heavy_class
	return sig_class


static func desired_civilian_roles(
	civ_count: int,
	food_amt: float,
	daily_food: float,
	has_totem: bool,
	has_bp: bool,
	craft_queue_size: int,
	farm_ready: bool,
	wood_amt: float,
	stone_amt: float
) -> Array[int]:
	var roles: Array[int] = []
	var food_short := food_amt < maxf(30.0, daily_food * 2.0)
	var need_food := maxi(2, ceili(float(civ_count) * (0.50 if food_short else 0.34)))
	var need_builders := 1
	if civ_count >= need_food + 3 and (has_bp or craft_queue_size > 0):
		need_builders = 2
	var need_shaman := 1 if has_totem and civ_count >= need_food + need_builders + 3 else 0
	var mats := [Data.Role.LUMBERJACK, Data.Role.STONEKNAPPER]
	if stone_amt < wood_amt:
		mats.reverse()

	var a_food := 0
	var a_shaman := 0
	var a_builder := 0
	var toggle := 0
	for _i in range(civ_count):
		var r: int
		if a_food < need_food:
			r = Data.Role.HUNTER if a_food % 2 == 1 else Data.Role.FORAGER
			if not food_short and farm_ready and a_food == 0:
				r = Data.Role.FARMER
			a_food += 1
		elif a_shaman < need_shaman:
			r = Data.Role.SHAMAN
			a_shaman += 1
		elif a_builder < need_builders:
			r = Data.Role.BUILDER_CRAFTER
			a_builder += 1
		else:
			r = mats[toggle % mats.size()]
			toggle += 1
		roles.append(r)
	return roles


static func pick_building_project(
	state: Node,
	fid: int,
	population: int,
	housing: int,
	has_any_building_fn: Callable
) -> String:
	var projects := COLONY_PROJECTS.duplicate()
	if population < state.get_max_population_cap(fid) and population + 1 >= housing:
		projects.push_front("SLEEPING_HUT")
	for kind: String in projects:
		if not state.is_building_unlocked(fid, kind):
			continue
		if kind != "SLEEPING_HUT" and has_any_building_fn.call(kind):
			continue
		var def: Dictionary = Data.BUILDINGS[kind]
		if state.can_afford(fid, def["costs"], true):
			return kind
	return ""


static func pick_craft_item(state: Node, fid: int, fdata: Dictionary, desired_w: int) -> String:
	var queue: Array = fdata.get("craft_queue", [])
	if queue.size() >= 2:
		return ""
	var sig_class: int = int(fdata["weapon_specialty"])
	var cur_tier: int = int(fdata["tech_tier"])
	var spec_key := "spears"
	if sig_class == Data.WarriorClass.KNIFE_RAIDER:
		spec_key = "knives"
	elif sig_class == Data.WarriorClass.ARCHER:
		spec_key = "bows"
	elif sig_class == Data.WarriorClass.BRUTE:
		if cur_tier >= 3 and state.can_afford(fid, Data.CRAFT_RECIPES["obsidian_cleavers"]["costs"]):
			spec_key = "obsidian_cleavers"
		else:
			spec_key = "clubs"
	elif sig_class == Data.WarriorClass.JAVELINEER:
		spec_key = "javelins"
	var armor_key := "armor"
	if cur_tier >= 3 and state.can_afford(fid, Data.CRAFT_RECIPES["obsidian_plate"]["costs"]):
		armor_key = "obsidian_plate"
	elif cur_tier >= 2:
		armor_key = "pelt_mantle"
	var stockpile: Dictionary = fdata["stockpile"]
	if int(stockpile.get(spec_key, 0)) < 2 and state.can_afford(fid, Data.CRAFT_RECIPES[spec_key]["costs"]):
		return spec_key
	if int(stockpile.get(armor_key, 0)) < desired_w and state.can_afford(fid, Data.CRAFT_RECIPES[armor_key]["costs"]):
		return armor_key
	return ""


static func pick_outpost_site(state: Node, camp: Vector3) -> Dictionary:
	var layout = state.valley_layout
	if layout == null or layout.source == null:
		return {}
	var my_region: String = str(layout.source.region_at(Vector2(camp.x, camp.z)))
	var chosen := {}
	var best_score := INF
	for site in layout.source.outposts:
		var site_id: String = str(site["id"])
		if OutpostRules.get_site_outpost(state, site_id) != null \
				or (state.get("colony_simulation") != null and state.colony_simulation.is_site_claimed(site_id)):
			continue
		var pos := OutpostRules.site_world_pos(state, site)
		if pos == Vector3.INF:
			continue
		var score := camp.distance_squared_to(pos)
		if str(site.get("region", "")) == my_region:
			score *= 0.05
		if score < best_score:
			best_score = score
			chosen = site
	return chosen


static func pick_ai_target(state: Node, faction_id: int, personality: int, allowed_targets: Array = []) -> int:
	var best_target := -1
	var best_score := -9999.0

	var ids: Array = state.factions.keys()
	ids.sort()
	for other_id: int in ids:
		if not allowed_targets.is_empty() and other_id not in allowed_targets:continue
		if other_id == faction_id or other_id < 0 or other_id == 5:
			continue
		var other: Dictionary = state.factions[other_id]
		if other["is_defeated"] or not other["is_founded"]:
			continue
		if state.is_treaty_ally(faction_id, other_id) or state.has_truce(faction_id, other_id):
			continue

		var op: int = state.get_diplomatic_opinion(faction_id, other_id)
		var other_pow: float = state.get_faction_military_power(other_id)
		var score := float(-op)
		if faction_id == 6 and other_id == 0:
			score += 120.0

		match personality:
			Data.AIPersonality.WARLORD:
				score += (200.0 - other_pow) * 0.6
			Data.AIPersonality.ZEALOT:
				if op < 10:
					score += 45.0
				else:
					score -= 80.0
			Data.AIPersonality.OPPORTUNIST:
				var other_leader: Node = state.get_faction_leader(other_id)
				if other_leader != null and (other_leader as Node3D).global_position.distance_to(other["camp_position"]) > 28.0:
					score += 95.0
			Data.AIPersonality.GUARDIAN:
				if state.get_diplomatic_state(faction_id, other_id) != Data.DiplomaticState.AT_WAR and op > -45:
					score -= 150.0

		if other_id == 0 and faction_id != 6:
			score += PLAYER_TARGET_BONUS[player_pressure_tier(state)]

		if score > 25.0 and score > best_score:
			best_score = score
			best_target = other_id

	return best_target
