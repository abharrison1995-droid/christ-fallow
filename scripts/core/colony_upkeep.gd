extends RefCounted
## Daily Food costs for the player and settled rivals.

const Farming = preload("res://scripts/core/farming_rules.gd")
const Records = preload("res://scripts/core/mounted_records.gd")
const FeralRecruitment = preload("res://scripts/core/feral_recruitment.gd")

const POPULATION_CEILING := 80
const CIVILIAN_FOOD := 1.0
const WARRIOR_FOOD := 2.0


static func warrior_ration(faction: Dictionary) -> float:
	var hearth: int = int(faction.get("perks", {}).get("CALL_OF_THE_HEARTH", 0))
	return WARRIOR_FOOD * (1.0 - 0.10 * float(clampi(hearth, 0, 3)))


## Live mounts, and the mount snapshots of recorded riders. Both read the same by key.
static func trained_mounts(state: Node, faction_id: int) -> Array:
	var mounts: Array = []
	if state.wildlife_container != null:
		for animal in state.wildlife_container.get_children():
			if animal.is_trained_mount(faction_id):
				mounts.append(animal)
	mounts.append_array(Records.trained(state, faction_id))
	return mounts


static func mount_food_required(mounts: Array) -> float:
	var food := 0.0
	for animal in mounts:
		food += Farming.mount_ration(animal["animal_type"])
	return food


static func food_required(faction: Dictionary, members: Array, mounts: Array = []) -> float:
	var warrior_food := warrior_ration(faction)
	var food := 0.0
	for member in members:
		var m_role: int = int(member.get("role")) if member is Dictionary else int(member.role)
		var m_leader: bool = bool(member.get("is_leader")) if member is Dictionary else bool(member.is_leader)
		food += warrior_food if m_role == GameData.Role.WARRIOR and not m_leader else CIVILIAN_FOOD
	return food + mount_food_required(mounts)


static func campaign_food_required(state: Node, faction_id: int, faction: Dictionary, members: Array, mounts: Array, militia_food: float) -> float:
	var required := food_required(faction, members)
	if faction_id == 0:
		var reduction: float = state.festival_buff("harvest", 0.20, 0.30)
		required = (required + militia_food) * (1.0 - reduction)
	return required + mount_food_required(mounts)


static func charge_day(state: Node, militia_food: float) -> void:
	var owners: Array = [0, 1, 2, 3, 4, 6]
	# Opt-in fixture may contain dynamic native owners. Do not charge twice.
	if "--earthroot-settlement-network" in OS.get_cmdline_user_args():
		for fid in state.get_meta("earthroot_review_owners", []):
			if fid is int and fid >= 7 and not owners.has(fid):
				owners.append(fid)
	for faction_id in owners:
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
		var required := campaign_food_required(state, faction_id, faction, all_members, [], militia_food)
		var before_food:=float(faction["resources"]["food"])
		var paid := clampf(float(faction["resources"]["food"]), 0.0, required)
		if paid > 0.0:
			state.spend_resources(faction_id, {"food": paid})
		if "--earthroot-processing-review" in OS.get_cmdline_user_args() and state.has_meta("earthroot_hunt_review"):
			state.get_meta("earthroot_hunt_review").note_ration(int(faction_id),before_food,float(faction["resources"]["food"]),required,paid)
		var fed := is_equal_approx(paid, required)
		for member in members:
			member.apply_daily_ration(fed)
		for sm in sim_members:
			sm.apply_daily_ration(fed)
		if not fed and faction_id == 0:
			state.push_log("Food shortage. Your tribe shared %.1f of the %.1f Food it needed." % [paid, required], "warning")
		_charge_mounts(state, faction_id, trained_mounts(state, faction_id))
		if faction_id == 0:
			FeralRecruitment.apply_daily_captive_upkeep(state)


static func _charge_mounts(state: Node, faction_id: int, mounts: Array) -> void:
	if mounts.is_empty():
		return
	mounts.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a["livestock_id"]) < int(b["livestock_id"]))
	var paid := 0.0
	var missed := 0
	for animal in mounts:
		var ration := Farming.mount_ration(animal["animal_type"])
		if state.spend_resources(faction_id, {"food": ration}):
			paid += ration
			if int(animal["missed_rations"]) < Farming.MISSED_RATION_LIMIT:
				animal["missed_rations"] = 0
		else:
			animal["missed_rations"] = mini(Farming.MISSED_RATION_LIMIT, int(animal["missed_rations"]) + 1)
			missed += 1
	if faction_id == 0:
		var summary := "Mount rations used %.0f Food." % paid
		if missed > 0:
			summary += " Mounts that missed a ration: %d." % missed
		state.push_log(summary, "warning" if missed > 0 else "info")
