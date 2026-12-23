extends RefCounted
## W3 band life, run at midnight: refill, relevel, rival and band takeovers, and re-forming.
## Band records stay the truth. Live members follow a takeover in sight; distant ones change on the record.

const Scaling = preload("res://scripts/core/enemy_scaling.gd")
const WildBands = preload("res://scripts/core/wild_bands.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const Sites = preload("res://scripts/core/wild_band_placement.gd")
const Rings = preload("res://scripts/core/distance_ring_rules.gd")
const Regions = preload("res://scripts/systems/regional_dressing_profiles.gd")
const Generations = preload("res://scripts/core/generations_system.gd")

const MAX_TARGET_SIZE := 5
const LEVEL_CAPS := {"home": 3, "middle": 6, "outer": Generations.MAX_UNIT_LEVEL}
const MEMBER_CATCH_UP_DAYS := 3
const REFILL_MIN_DAYS := 2
const REFILL_MAX_DAYS := 3
const REFORM_DAYS := 7
const RIVAL_REACH := 450.0
const RIVAL_CHANCE := 0.03
const RIVAL_DISPOSITION_MULT := {"friendly": 1.5, "wary": 1.0, "hostile": 0.5}
const NEIGHBOUR_REACH := 400.0
const NEIGHBOUR_CHANCE := 0.025
const HOSTILE_NEIGHBOUR_MULT := 1.6
const STRONGER_BY := 1.3
## A takeover in sight: members talk for a beat, then walk to their new band, pinned while they go.
const TALK_MSEC := 5000
const DEPART_MSEC := 60000


static func on_new_day(state: Node) -> void:
	var day := int(state.day_count)
	var rng := Placement.seeded_rng(state.campaign_seed, "band life:%d" % day)
	var ids: Array = state.wild_bands.keys()
	ids.sort()
	var home_lineage: int = state.factions[0]["primary_lineage"]
	# A band that re-forms tonight is left alone by tonight's takeovers.
	var touched := {}
	for id: String in ids:
		var band: Dictionary = state.wild_bands[id]
		relevel(state, band, day)
		if band["members"].is_empty():
			if int(band["reform_day"]) == 0:
				band["reform_day"] = day + REFORM_DAYS
			elif day >= int(band["reform_day"]) and reform(state, band, day, rng, home_lineage):
				touched[id] = true
			continue
		refill(state, band, day, rng, home_lineage)
	for fid: int in state.get_settled_faction_ids(false, true):
		_try_rival_takeover(state, fid, ids, touched, day, rng)
	for id: String in ids:
		_try_neighbour_takeover(state, state.wild_bands[id], ids, touched, day, rng)


static func level_cap(state: Node, band: Dictionary) -> int:
	return int(LEVEL_CAPS.get(Rings.ring_at_pos(state, band["home"]), LEVEL_CAPS["home"]))


static func relevel(state: Node, band: Dictionary, day: int) -> void:
	var goal := mini(Scaling.at(state, band["home"], 1, day), level_cap(state, band))
	while int(band["level"]) < goal:
		band["level"] = int(band["level"]) + 1
		band["target_size"] = mini(MAX_TARGET_SIZE, int(band["target_size"]) + 1)
	for member: Dictionary in band["members"]:
		var uid := int(member["unit_id"])
		if int(member["unit_level"]) >= int(band["level"]) or posmod(day + uid, MEMBER_CATCH_UP_DAYS) != 0:
			continue
		member["unit_level"] = int(member["unit_level"]) + 1
		var unit: Node = state.wild_band_units.get(uid)
		if is_instance_valid(unit):
			unit.unit_level = int(member["unit_level"])
			var kit := {}
			Scaling.outfit(kit, unit.unit_level)
			unit.weapon_tier = kit["weapon_tier"]
			if kit.has("equipped_armor_id"):
				unit.equipped_armor_id = kit["equipped_armor_id"]
				unit.has_armor = true
			unit.recalculate_stats(false, true)


static func refill(state: Node, band: Dictionary, day: int, rng: RandomNumberGenerator, home_lineage: int) -> bool:
	var members: Array = band["members"]
	if members.size() >= int(band["target_size"]) or members.size() >= WildBands.MAX_MEMBERS \
			or day < int(band.get("next_refill_day", 0)):
		return false
	members.append(WildBands.new_member(state, band["region"], home_lineage, maxi(1, int(band["level"]) - 1), rng))
	band["next_refill_day"] = day + rng.randi_range(REFILL_MIN_DAYS, REFILL_MAX_DAYS)
	_ledger(state, "refilled", 1)
	return true


## Moves an emptied band to a spare site in its region and seeds new natives there.
static func reform(state: Node, band: Dictionary, day: int, rng: RandomNumberGenerator, home_lineage: int) -> bool:
	var region: String = band["region"]
	var spares: Array = state.wild_band_reserves.get(region, [])
	var open: Array[int] = []
	for i in spares.size():
		if _spare_is_clear(state, band, spares[i]):
			open.append(i)
	if open.is_empty():
		band["reform_day"] = day + 1
		return false
	var pick: int = open[rng.randi_range(0, open.size() - 1)]
	var old_home: Vector3 = band["home"]
	band["home"] = spares[pick]
	spares[pick] = old_home
	var size := rng.randi_range(2, 3 if region == "home" else MAX_TARGET_SIZE)
	var roll := rng.randf()
	if region == "home":
		band["disposition"] = "friendly" if roll < 0.375 else "wary"
	else:
		band["disposition"] = "hostile" if roll < 0.2 else ("friendly" if roll < 0.5 else "wary")
	band["provoked"] = false
	band["reform_day"] = 0
	band["target_size"] = maxi(size, int(band["target_size"]))
	band["next_refill_day"] = day + rng.randi_range(REFILL_MIN_DAYS, REFILL_MAX_DAYS)
	for j in size:
		band["members"].append(WildBands.new_member(state, region, home_lineage, maxi(1, int(band["level"]) - 1), rng))
	_ledger(state, "reformed", size)
	state.world_history.record(day, "band", "A new %s band gathered in %s." % [_people(band), region_name(region)])
	if is_instance_valid(state.world_node) and state.world_node.has_method("sync_wild_band_forage"):
		state.world_node.sync_wild_band_forage()
	return true


static func _spare_is_clear(state: Node, band: Dictionary, spare: Vector3) -> bool:
	for other: Dictionary in state.wild_bands.values():
		if other != band and Sites.flat(other["home"]).distance_to(Sites.flat(spare)) < Sites.SEPARATION:
			return false
	return true


static func strength(band: Dictionary) -> float:
	return float(band["members"].size()) * (1.0 + 0.25 * float(band["level"]))


static func _try_rival_takeover(state: Node, fid: int, ids: Array, touched: Dictionary, day: int,
		rng: RandomNumberGenerator) -> void:
	var camp: Vector3 = state.factions[fid]["camp_position"]
	var population := _rival_population(state, fid)
	if population <= 0:
		return
	var scale := clampf(float(population) / 8.0, 0.5, 2.0)
	for id: String in ids:
		var band: Dictionary = state.wild_bands[id]
		if touched.has(id) or band["members"].is_empty() or not _movable(state, band) \
				or Sites.flat(camp).distance_to(Sites.flat(band["home"])) > RIVAL_REACH:
			continue
		var chance := RIVAL_CHANCE * scale * float(RIVAL_DISPOSITION_MULT.get(WildBands.band_disposition(band), 1.0))
		if rng.randf() < chance and absorb_into_rival(state, band, fid, day) > 0:
			touched[id] = true
			return


## A rival tribe takes in a band: live members join through the live conversion, records join the
## rival's live camp or its distant colony record. Returns the number who joined.
static func absorb_into_rival(state: Node, band: Dictionary, fid: int, day: int) -> int:
	var joined := 0
	var people := _people(band)
	var simplified: bool = state.colony_simulation.is_simplified(fid)
	var controller: Node = state.faction_controllers.get(fid)
	var camp: Vector3 = state.factions[fid]["camp_position"]
	var cap: int = state.get_max_population_cap(fid)
	for member: Dictionary in band["members"].duplicate():
		var unit: Node = state.wild_band_units.get(int(member["unit_id"]))
		if is_instance_valid(unit):
			if simplified or _rival_population(state, fid) >= cap:
				continue
			unit.convert_to_faction(fid)
			unit.hold_position = camp
			joined += 1
		elif simplified:
			if state.colony_simulation.adopt_wild_member(state, fid, member):
				_remove_record(state, band, member, "rival")
				joined += 1
		elif controller != null and _rival_population(state, fid) < cap:
			var spot: Vector3 = state.ground_for_overhaul(camp + Vector3(cos(float(joined) * 2.399), 0.0,
				sin(float(joined) * 2.399)) * (4.0 + float(joined)))
			var unit_name := str(member["unit_name"])
			_remove_record(state, band, member, "rival")
			controller.spawn_colonist(spot, int(member["lineage"]), int(member["gender"]), GameData.Role.FORAGER,
				false, false, false, unit_name, "", _join_overrides(member))
			joined += 1
	if joined > 0:
		_mark_emptied(band, day)
		state.world_history.record(day, "band", "%s took in a %s band of %s (%d joined)." % [
			str(state.factions[fid]["name"]), people, region_name(band["region"]), joined])
	return joined


static func _join_overrides(member: Dictionary) -> Dictionary:
	var out := {}
	for field: String in ["unit_id", "appearance_seed", "outfit_kit", "unit_level", "unit_xp", "base_hp_stat",
			"base_melee_stat", "base_ranged_stat"]:
		out[field] = member[field]
	return out


static func _try_neighbour_takeover(state: Node, weak: Dictionary, ids: Array, touched: Dictionary, day: int,
		rng: RandomNumberGenerator) -> void:
	if touched.has(weak["id"]) or weak["members"].is_empty() or not _movable(state, weak):
		return
	var best: Dictionary = {}
	for id: String in ids:
		var other: Dictionary = state.wild_bands[id]
		if other == weak or touched.has(id) or other["region"] != weak["region"] or other["members"].is_empty() \
				or other["members"].size() >= WildBands.MAX_MEMBERS or strength(other) < strength(weak) * STRONGER_BY \
				or Sites.flat(other["home"]).distance_to(Sites.flat(weak["home"])) > NEIGHBOUR_REACH:
			continue
		if best.is_empty() or strength(other) > strength(best):
			best = other
	if best.is_empty():
		return
	var chance := NEIGHBOUR_CHANCE * (HOSTILE_NEIGHBOUR_MULT if WildBands.band_disposition(best) == "hostile" else 1.0)
	if rng.randf() < chance and absorb_band(state, best, weak, day) > 0:
		touched[weak["id"]] = true
		touched[best["id"]] = true


## A stronger band takes in members of a weaker neighbour, up to the six-member cap.
static func absorb_band(state: Node, strong: Dictionary, weak: Dictionary, day: int) -> int:
	var moved := 0
	var now := Time.get_ticks_msec()
	while not weak["members"].is_empty() and strong["members"].size() < WildBands.MAX_MEMBERS:
		var member: Dictionary = weak["members"].pop_front()
		strong["members"].append(member)
		moved += 1
		var unit: Node = state.wild_band_units.get(int(member["unit_id"]))
		if is_instance_valid(unit):
			unit.band_id = strong["id"]
			unit.hold_position = strong["home"]
			unit._wild_task = ""
			unit._band_talk_until = now + TALK_MSEC
			unit._band_moving_until = now + DEPART_MSEC
	if moved > 0:
		_mark_emptied(weak, day)
		state.world_history.record(day, "band", "A %s band of %s took in %d from a weaker neighbour." % [
			_people(strong), region_name(strong["region"]), moved])
	return moved


static func _mark_emptied(band: Dictionary, day: int) -> void:
	if band["members"].is_empty() and int(band["reform_day"]) == 0:
		band["reform_day"] = day + REFORM_DAYS


static func _movable(state: Node, band: Dictionary) -> bool:
	for member: Dictionary in band["members"]:
		var unit: Node = state.wild_band_units.get(int(member["unit_id"]))
		if is_instance_valid(unit) and (unit.is_wounded or unit._band_engaged or float(unit.food_offer_cd) > 0.0
				or unit._npc_melee_swing != null or unit.feral_state == "subdued"):
			return false
	return true


static func _rival_population(state: Node, fid: int) -> int:
	if state.colony_simulation.is_simplified(fid):
		return state.colony_simulation.get_members(fid).size()
	return state.get_faction_units(fid, true).size()


static func _remove_record(state: Node, band: Dictionary, member: Dictionary, reason: String) -> void:
	band["members"].erase(member)
	state.wild_band_rig_requests.erase(int(member["unit_id"]))
	_ledger(state, "left", 1)
	_ledger(state, reason, 1)


static func _ledger(state: Node, key: String, amount: int) -> void:
	state.wild_band_ledger[key] = int(state.wild_band_ledger.get(key, 0)) + amount


static func region_name(region: String) -> String:
	var profile: Dictionary = Regions.REGIONS.get(region, {})
	return str(profile.get("name", region.capitalize()))


static func _people(band: Dictionary) -> String:
	var members: Array = band["members"]
	if members.is_empty():
		return "wild"
	return str(GameData.Lineage.keys()[int(members[0]["lineage"])]).capitalize()
