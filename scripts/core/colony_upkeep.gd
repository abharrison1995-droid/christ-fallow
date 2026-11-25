extends RefCounted
## Daily Food costs for the player and settled rivals.

const POPULATION_CEILING := 80
const CIVILIAN_FOOD := 1.0
const WARRIOR_FOOD := 2.0


static func warrior_ration(faction: Dictionary) -> float:
	var hearth: int = int(faction.get("perks", {}).get("CALL_OF_THE_HEARTH", 0))
	return WARRIOR_FOOD * (1.0 - 0.10 * float(clampi(hearth, 0, 3)))


static func food_required(faction: Dictionary, members: Array) -> float:
	var warrior_food := warrior_ration(faction)
	var food := 0.0
	for member in members:
		var m_role: int = int(member.get("role")) if member is Dictionary else int(member.role)
		var m_leader: bool = bool(member.get("is_leader")) if member is Dictionary else bool(member.is_leader)
		food += warrior_food if m_role == GameData.Role.WARRIOR and not m_leader else CIVILIAN_FOOD
	return food


static func charge_day(state: Node, militia_food: float) -> void:
	for faction_id in [0, 1, 2, 3, 4, 6]:
		var faction: Dictionary = state.factions.get(faction_id, {})
		if faction.is_empty() or faction.get("is_defeated") == true:
			continue
		var members: Array = state.get_faction_units(faction_id, true)
		var sim_members: Array = []
		if state.get("colony_simulation") != null and state.colony_simulation.is_simplified(faction_id):
			sim_members = state.colony_simulation.get_members(faction_id)
		var all_members: Array = members.duplicate()
		all_members.append_array(sim_members)
		if state.get("travelling_groups") != null:
			for gid: int in state.travelling_groups.groups:
				var g: Dictionary = state.travelling_groups.groups[gid]
				if g.get("finished") != true and int(g["home_fid"]) == faction_id:
					for m in g.get("members", []):
						all_members.append(m)
		var required := food_required(faction, all_members) + (militia_food if faction_id == 0 else 0.0)
		if required <= 0.0:
			continue
		var paid := clampf(float(faction["resources"]["food"]), 0.0, required)
		if paid > 0.0:
			state.spend_resources(faction_id, {"food": paid})
		var fed := is_equal_approx(paid, required)
		for member in members:
			member.apply_daily_ration(fed)
		for sm in sim_members:
			sm.apply_daily_ration(fed)
		if not fed and faction_id == 0:
			state.push_log("Food shortage. Your tribe shared %.1f of the %.1f Food it needed." % [paid, required], "warning")
