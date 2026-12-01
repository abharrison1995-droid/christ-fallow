extends RefCounted
## O14D HousingSystem: explicit unit_id <-> Sleeping Hut bed-slot ownership, homelessness detection, and destruction handling.

const PerkSystem = preload("res://scripts/core/perk_system.gd")
const HUT_MATCH_RADIUS_SQ := 3.5 * 3.5


static func beds_per_hut(state: Node, faction_id: int) -> int:
	var base_beds: int = int(GameData.BUILDINGS["SLEEPING_HUT"]["housing"])
	var fdata: Dictionary = state.factions.get(faction_id, {})
	var bonus: int = PerkSystem.get_extra_housing(fdata, "SLEEPING_HUT")
	return maxi(1, base_beds + bonus)


static func find_hut_at(state: Node, faction_id: int, pos: Vector3) -> Node3D:
	if state == null or pos == Vector3.ZERO:
		return null
	for b in state.get_faction_buildings(faction_id, "SLEEPING_HUT", true):
		if not is_instance_valid(b) or b.get("is_destroyed") == true:
			continue
		var b3d := b as Node3D
		if Vector2(b3d.global_position.x - pos.x, b3d.global_position.z - pos.z).length_squared() <= HUT_MATCH_RADIUS_SQ:
			return b3d
	return null


static func occupants_of_hut(state: Node, faction_id: int, hut: Node3D) -> Array:
	var out: Array = []
	if state == null or not is_instance_valid(hut):
		return out
	var hpos: Vector3 = hut.global_position
	for u in state.get_faction_units(faction_id, true):
		if not is_instance_valid(u) or u.home_hut_pos == Vector3.ZERO:
			continue
		if Vector2(u.home_hut_pos.x - hpos.x, u.home_hut_pos.z - hpos.z).length_squared() <= HUT_MATCH_RADIUS_SQ:
			out.append(u)
	return out


static func assign_bed(state: Node, unit: Node) -> bool:
	if state == null or not is_instance_valid(unit) or unit.is_dead:
		return false
	var fid: int = int(unit.faction_id)
	if fid < 0 or fid == 5:
		return false
	# Keep existing valid bed assignment
	if unit.home_hut_pos != Vector3.ZERO:
		var cur_hut := find_hut_at(state, fid, unit.home_hut_pos)
		if cur_hut != null and int(unit.bed_slot_index) >= 0:
			return true
		unit.home_hut_pos = Vector3.ZERO
		unit.bed_slot_index = -1

	var cap: int = beds_per_hut(state, fid)
	var huts: Array = state.get_faction_buildings(fid, "SLEEPING_HUT", true)
	for b in huts:
		if not is_instance_valid(b) or b.get("is_destroyed") == true:
			continue
		var hut := b as Node3D
		var occ: Array = occupants_of_hut(state, fid, hut)
		if occ.size() >= cap:
			continue
		var used := {}
		for o in occ:
			used[int(o.bed_slot_index)] = true
		var slot := 0
		while used.has(slot):
			slot += 1
		unit.home_hut_pos = hut.global_position
		unit.bed_slot_index = slot
		return true
	return false


static func bed_world_position(state: Node, unit: Node) -> Vector3:
	if not is_instance_valid(unit):
		return Vector3.ZERO
	if unit.home_hut_pos != Vector3.ZERO:
		var hut := find_hut_at(state, int(unit.faction_id), unit.home_hut_pos)
		if hut != null:
			var angle := float(maxi(int(unit.bed_slot_index), 0)) * (TAU * 0.25) + 0.4
			return state.ground_for_overhaul(hut.global_position + Vector3(cos(angle) * 1.35, 0.0, sin(angle) * 1.35))
	return unit._get_home_camp_pos()


static func is_homeless(state: Node, unit: Node) -> bool:
	if not is_instance_valid(unit) or int(unit.faction_id) < 0:
		return false
	return find_hut_at(state, int(unit.faction_id), unit.home_hut_pos) == null


static func count_homeless(state: Node, faction_id: int) -> int:
	var count := 0
	for u in state.get_faction_units(faction_id, true):
		if is_homeless(state, u):
			count += 1
	return count


static func on_hut_destroyed(state: Node, faction_id: int, hut: Node3D) -> void:
	if state == null or not is_instance_valid(hut):
		return
	var displaced: Array = occupants_of_hut(state, faction_id, hut)
	for u in displaced:
		u.home_hut_pos = Vector3.ZERO
		u.bed_slot_index = -1
		assign_bed(state, u)
	if faction_id == 0 and not displaced.is_empty():
		state.push_log("%d resident%s displaced by a destroyed Sleeping Hut." % [displaced.size(), "" if displaced.size() == 1 else "s"], "warning")
