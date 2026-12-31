extends RefCounted
## Read-only map intel. Observed rival totals are coarse faction-wide estimates,
## not a site census or currency. Only sight of the camp centre updates these.
const MATERIALS := ["food", "wood", "stone", "flint", "hide", "bone", "fiber", "obsidian"]

static func live(state: Node, fid: int, approximate: bool) -> Dictionary:
	var faction: Dictionary = state.factions.get(fid, {})
	var ids := {}
	var chief := ""
	for unit in state.get_faction_units(fid, true):
		if not is_instance_valid(unit) or unit.is_queued_for_deletion() or bool(unit.get("is_dead")) or float(unit.get("hp")) <= 0:
			continue
		ids[int(unit.get("unit_id"))] = true
		if bool(unit.get("is_leader")):
			# With fog enabled, a leader outside current sight is not identified.
			if not approximate or state.map_exploration.is_visible(unit.global_position):
				chief = str(unit.get("unit_name"))
	var sim: Variant = state.colony_simulation
	if sim != null and sim.is_simplified(fid):
		for member in sim.get_members(fid):
			if float(member.hp) > 0:
				ids[int(member.unit_id)] = true
		if chief.is_empty() and not approximate:
			chief = str(sim.leader_info(fid).get("unit_name", ""))
	var routes: Variant = state.travelling_groups
	if routes != null:
		for group in routes.groups.values():
			if bool(group.get("finished", false)) or int(group.get("home_fid", -1)) != fid:
				continue
			for member in group.get("members", []):
				if not bool(member.get("is_dead", false)) and float(member.get("hp", 0)) > 0:
					ids[int(member.get("unit_id", -1))] = true
	ids.erase(-1)
	var stores := 0.0
	var resources: Dictionary = faction.get("resources", {})
	for kind in MATERIALS:
		stores += maxf(0.0, float(resources.get(kind, 0.0)))
	return {
		"day": int(state.day_count), "name": str(faction.get("name", "Settlement")),
		"chief": chief, "pop": ids.size() if not approximate else 5 * (ids.size() / 5),
		"level": maxi(1, int(faction.get("level", 1))),
		"stores": floori(stores) if not approximate else 25 * (floori(stores) / 25),
		"approximate": approximate,
	}

## Snapshot schema is optional in v5. Keep only bounded fields; old saves lack it.
static func valid_snapshot(value: Variant, seen_day: int) -> bool:
	if not value is Dictionary:
		return false
	for key in ["day", "pop", "level", "stores"]:
		if not value.has(key) or not (typeof(value[key]) in [TYPE_INT, TYPE_FLOAT]):
			return false
		var n := float(value[key])
		if not is_finite(n) or n != floor(n) or n < 0 or n > 1000000000:
			return false
	return int(value.day) >= 1 and int(value.day) <= seen_day and int(value.level) >= 1 		and value.get("name") is String and str(value.name).length() <= 256 		and value.get("chief") is String and str(value.chief).length() <= 256 		and value.get("approximate") == true and int(value.pop) % 5 == 0 and int(value.stores) % 25 == 0

# JSON stores integral numbers as floats on decode; canonicalize order and types.
static func normalize_snapshot(value: Dictionary) -> Dictionary:
	return {
		"day": int(value.day), "name": str(value.name), "chief": str(value.chief),
		"pop": int(value.pop), "level": int(value.level), "stores": int(value.stores),
		"approximate": bool(value.approximate),
	}


static func marker(state: Node, fid: int) -> Dictionary:
	if fid == 5 or not state.factions.has(fid):
		return {}
	var faction: Dictionary = state.factions[fid]
	var sight: RefCounted = state.map_exploration
	var pos: Vector3 = faction.get("camp_position", Vector3.ZERO)
	var visible_now: bool = fid == 0 or not sight.enabled or sight.is_visible(pos)
	if visible_now:
		if not bool(faction.get("is_founded", false)) or bool(faction.get("is_defeated", false)):
			return {}
		return {"pos": pos, "live": true, "name": str(faction.get("name", "Settlement"))}
	var seen: Dictionary = sight.get_last_known_camp(fid)
	if seen.is_empty():
		return {}
	return {"pos": seen.get("camp_pos", Vector3.ZERO), "live": false,
		"name": str(seen.get("name", "Scouted settlement")), "day": int(seen.get("day", 1))}

static func details(state: Node, fid: int, mark: Dictionary) -> Dictionary:
	if mark.is_empty():
		return {}
	if bool(mark.live):
		return live(state, fid, fid != 0 and state.map_exploration.enabled)
	return state.map_exploration.get_last_known_camp(fid).get("intel", {})
