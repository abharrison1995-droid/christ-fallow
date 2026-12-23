extends RefCounted
## Deterministic spawn difficulty. Existing units keep earned XP and saved levels.
const Rings = preload("res://scripts/core/distance_ring_rules.gd")
const Perks = preload("res://scripts/core/perk_system.gd")
const DANGER := {"home": 0, "middle": 1, "outer": 2}
const DAYS_PER_LEVEL := 6


static func level(ring: String, tribal: int, day: int, minimum: int = 1) -> int:
	var progress := floori((tribal - 1) / 3.0) + floori((day - 1) / float(DAYS_PER_LEVEL))
	return clampi(maxi(minimum, 1 + int(DANGER.get(ring, 0)) + progress), 1, 10)


static func at(state: Node, pos: Vector3, minimum: int = 1, day: int = -1) -> int:
	return level(Rings.ring_at_pos(state, pos), Perks.get_level(state.factions.get(0, {})),
		int(state.day_count) if day < 0 else day, minimum)


static func tier(level_value: int) -> int:
	return 3 if level_value >= 7 else (2 if level_value >= 4 else 1)


static func outfit(params: Dictionary, level_value: int) -> void:
	params["unit_level"] = level_value
	var gear := tier(level_value)
	params["weapon_tier"] = maxi(gear, int(params.get("weapon_tier", 1)))
	if gear >= 2 and str(params.get("equipped_armor_id", "")).is_empty():
		params["equipped_armor_id"] = "HIDE_TUNIC" if gear == 2 else "BONE_GUARD"


# Live and abstract rival warriors use the same level floor at their normal
# equipment check. Never replace a crafted item, lower a level or heal a wound.
static func advance_rival(state: Node, unit, goal: int) -> void:
	var live := unit is Node
	var current := int(unit.unit_level) if live else int(unit.snapshot.get("unit_level", 1))
	if current >= goal or unit.is_wounded:
		return
	var kit := {"weapon_tier": unit.weapon_tier, "equipped_armor_id": unit.equipped_armor_id}
	outfit(kit, goal)
	unit.weapon_tier = kit.weapon_tier
	if kit.equipped_armor_id != unit.equipped_armor_id:
		unit.equipped_armor_id = kit.equipped_armor_id
		unit.has_armor = true
	if live:
		unit.unit_level = goal
		unit.recalculate_stats(false, true)
	else:
		unit.snapshot["unit_level"] = goal
		var hp_before := float(unit.hp)
		unit.recalculate_stats(state)
		unit.hp = minf(hp_before, unit.max_hp)


static func skill(unit: Node) -> float:
	if unit.get("faction_id") == 0 or unit.get("unit_level") == null:
		return 0.0
	var state := unit.get_node_or_null("/root/GameState") if unit.is_inside_tree() else null
	if state != null and state.is_custom_battle():
		return 0.0
	return clampf((float(unit.get("unit_level")) - 1.0) / 9.0, 0.0, 1.0)
