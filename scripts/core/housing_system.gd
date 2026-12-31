extends RefCounted
## O14D HousingSystem: explicit unit_id <-> Sleeping Hut bed-slot ownership, homelessness detection, and destruction handling.

const PerkSystem = preload("res://scripts/core/perk_system.gd")
const HUT_MATCH_RADIUS_SQ := 3.5 * 3.5
const Placement = preload("res://scripts/core/world_placement.gd")
const REST_REACH := 0.48


## Candidate stays opt-in until the eight capitals and normal campaign are qualified.
static func review_enabled(state: Node, faction_id: int = 0) -> bool:
	if state == null:
		return false
	# Only the isolated network fixture supplies an explicit set of owners.
	if "--earthroot-settlement-network" in OS.get_cmdline_user_args() and faction_id in state.get_meta("earthroot_review_owners", []):
		return true
	return faction_id == 0 and (state.has_meta("household_review_enabled") or "--household-homes" in OS.get_cmdline_user_args())


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x-b.x, a.z-b.z).length()


## Deterministic accessible exterior resting places. The current hut is solid,
## so no claim is made that these are walk-in interiors. Preserve the stored
## hut+slot pair rather than moving people every night.
static func rest_slots(state: Node, hut: Node3D, faction_id: int) -> Array[Vector3]:
	var cap := beds_per_hut(state, faction_id)
	var result: Array[Vector3] = []
	result.resize(cap)
	result.fill(Vector3.INF)
	var nav = state.get_overhaul_navigation()
	if nav == null or not is_instance_valid(hut) or not is_instance_valid(state.world_node):
		return result
	var cache: Dictionary = hut.get_meta("household_rest_slots", {})
	if cache.get("capacity", -1) == cap and cache.get("revision", -1) == nav.revision:
		return cache["slots"]
	var buildings: Array = state.get_faction_buildings(faction_id, "", true)
	for slot in cap:
		var angle := hut.rotation.y + TAU * float(slot) / float(cap) + 0.4
		var found := false
		for radius in [3.9, 4.6, 5.3, 6.0]:
			for adjust in [0.0, -0.14, 0.14, -0.25, 0.25]:
				var a: float = angle + adjust
				var at: Vector3 = state.ground_for_overhaul(hut.global_position + Vector3(cos(a),0,sin(a)) * radius)
				if not at.is_finite() or not Placement.is_dry(nav,at) or nav.is_cell_blocked(nav.world_to_cell(at)) or not state.world_node.footprint_obstruction(at,0.85).is_empty():
					continue
				if result.any(func(q): return q.is_finite() and _flat_distance(q, at)<2.15):
					continue
				var clear := true
				for b in buildings:
					if not is_instance_valid(b) or b == hut or b.get("is_destroyed") == true:
						continue
					var r: float = float(GameData.BUILDINGS.get(b.building_type, {}).get("radius", 1.0))
					if _flat_distance(at, b.global_position) < r + 1.15 or (b.building_type=="SLEEPING_HUT" and _flat_distance(at,b.global_position)<radius+0.9):
						clear = false
						break
				# Stay outside solid geometry and off steep terrain at the full lie-down footprint.
				for d in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
					var q: Vector3 = state.ground_for_overhaul(at+d*0.85)
					if not q.is_finite() or absf(q.y-at.y)>0.35 or not Placement.is_dry(nav,q) or not nav.can_traverse(at,q):
						clear=false
						break
				if not clear:
					continue
				result[slot]=at
				found=true
				break
			if found:
				break
	hut.set_meta("household_rest_slots", {"capacity": cap,"revision":nav.revision,"slots":result})
	return result


static func _free_slots(state: Node, hut: Node3D, fid: int, excluding: Array = []) -> Array[int]:
	var anchors := rest_slots(state,hut,fid)
	var free: Array[int] = []
	var used := {}
	for other in occupants_of_hut(state,fid,hut):
		if other not in excluding:
			used[int(other.bed_slot_index)] = true
	for i in anchors.size():
		if anchors[i].is_finite() and not used.has(i):
			free.append(i)
	return free


static func _claim(unit: Node, hut: Node3D, slot: int) -> void:
	unit.home_hut_pos=hut.global_position
	unit.bed_slot_index=slot


static func _valid_claim(state: Node, unit: Node) -> bool:
	var hut := find_hut_at(state,int(unit.faction_id),unit.home_hut_pos)
	if not is_instance_valid(hut):
		return false
	var slot: int = unit.bed_slot_index
	var anchors := rest_slots(state,hut,int(unit.faction_id))
	if slot<0 or slot>=anchors.size() or not anchors[slot].is_finite():
		return false
	# Lowest stable ID keeps a duplicate legacy reservation; repair later claims.
	for o in occupants_of_hut(state,int(unit.faction_id),hut):
		if o!=unit and o.bed_slot_index==slot and int(o.unit_id)<int(unit.unit_id):
			return false
	return true


## Only actual partners/dependents are regrouped, and only if the entire
## household fits; existing outsider reservations are never evicted.
static func colocate_family(state: Node, anchor: Node, mover: Node) -> bool:
	if not is_instance_valid(anchor) or not is_instance_valid(mover) or anchor.faction_id!=mover.faction_id:
		return false
	var fid: int=anchor.faction_id
	var members: Array=[anchor,mover]
	var family_ids: Array=[int(anchor.unit_id),int(mover.unit_id)]
	if int(anchor.partner_id)>0:
		for u in state.get_faction_units(fid,true):
			if int(u.unit_id)==int(anchor.partner_id) and u not in members:
				members.append(u)
				family_ids.append(int(u.unit_id))
	for u in state.get_faction_units(fid,true):
		if u not in members and u.is_child and u.parent_ids.any(func(id):return id in family_ids):
			members.append(u)
	var huts: Array=state.get_faction_buildings(fid,"SLEEPING_HUT",true)
	var preferred: Array=[]
	for u in members:
		var h:=find_hut_at(state,fid,u.home_hut_pos)
		if is_instance_valid(h) and h not in preferred:
			preferred.append(h)
	# Prefer an existing family-only home, then a vacant hut. Shared
	# households are a fallback, never evicting a valid unrelated resident.
	var shared: Array=[]
	for hut in preferred.duplicate():
		if occupants_of_hut(state,fid,hut).any(func(u): return u not in members):
			preferred.erase(hut)
			shared.append(hut)
	for hut in huts:
		if is_instance_valid(hut) and hut not in preferred and occupants_of_hut(state,fid,hut).is_empty():
			preferred.append(hut)
	preferred.append_array(shared)
	for hut in preferred:
		var free:=_free_slots(state,hut,fid,members)
		if free.size()<members.size():
			continue
		var assigned: Array=[]
		for u in members:
			if find_hut_at(state,fid,u.home_hut_pos)==hut and u.bed_slot_index in free:
				free.erase(u.bed_slot_index)
				assigned.append(u)
		for u in members:
			if u not in assigned:
				_claim(u,hut,free.pop_front())
		return true
	return false


static func _assign_review_bed(state: Node, unit: Node) -> bool:
	if state.get_overhaul_navigation()==null:
		return false
	if _valid_claim(state,unit):
		return true
	var fid: int=unit.faction_id
	unit.home_hut_pos=Vector3.ZERO
	unit.bed_slot_index=-1
	for u in state.get_faction_units(fid,true):
		if u==unit:
			continue
		if int(unit.partner_id)==int(u.unit_id) or (unit.is_child and int(u.unit_id) in unit.parent_ids):
			if colocate_family(state,u,unit):
				return true
	var huts: Array=state.get_faction_buildings(fid,"SLEEPING_HUT",true)
	# Preserve vacant family growth capacity when an ordinary shared home fits.
	var costs: Dictionary={}
	for hut in huts:
		var occ:=occupants_of_hut(state,fid,hut)
		var family:=occ.any(func(u):return u.is_child or int(u.partner_id)>0)
		costs[hut]=_flat_distance(hut.global_position,unit.global_position)+(1000.0 if family else 0.0)
	huts.sort_custom(func(a,b):return float(costs[a])<float(costs[b]))
	for hut in huts:
		var free:=_free_slots(state,hut,fid)
		if not free.is_empty():
			_claim(unit,hut,free[0])
			return true
	return false



static func beds_per_hut(state: Node, faction_id: int) -> int:
	var base_beds: int = int(GameData.BUILDINGS["SLEEPING_HUT"]["housing"])
	var fdata: Dictionary = state.factions.get(faction_id, {})
	var bonus: int = PerkSystem.get_extra_housing(fdata, "SLEEPING_HUT")
	return maxi(1, base_beds + bonus)


static func find_hut_at(state: Node, faction_id: int, pos: Vector3) -> Node3D:
	if state == null or pos == Vector3.ZERO:
		return null
	var nearest: Node3D = null
	var best := HUT_MATCH_RADIUS_SQ
	for b in state.get_faction_buildings(faction_id, "SLEEPING_HUT", true):
		if not is_instance_valid(b) or b.get("is_destroyed") == true:
			continue
		var b3d := b as Node3D
		var d := Vector2(b3d.global_position.x - pos.x, b3d.global_position.z - pos.z).length_squared()
		if d <= HUT_MATCH_RADIUS_SQ:
			if not review_enabled(state,faction_id):
				return b3d
			if d <= best:
				nearest=b3d
				best=d
	return nearest


static func occupants_of_hut(state: Node, faction_id: int, hut: Node3D) -> Array:
	var out: Array = []
	if state == null or not is_instance_valid(hut):
		return out
	var hpos: Vector3 = hut.global_position
	for u in state.get_faction_units(faction_id, true):
		if not is_instance_valid(u) or u.home_hut_pos == Vector3.ZERO:
			continue
		var d := _flat_distance(u.home_hut_pos,hpos)
		if review_enabled(state,faction_id):
			if d<0.15 or (d*d<=HUT_MATCH_RADIUS_SQ and find_hut_at(state,faction_id,u.home_hut_pos)==hut):
				out.append(u)
		elif d*d<=HUT_MATCH_RADIUS_SQ:
			out.append(u)
	return out


static func assign_bed(state: Node, unit: Node) -> bool:
	if state == null or not is_instance_valid(unit) or unit.is_dead:
		return false
	var fid: int = int(unit.faction_id)
	if fid < 0 or fid == 5:
		return false
	# Keep existing valid bed assignment
	if review_enabled(state,fid):
		return _assign_review_bed(state,unit)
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
			if review_enabled(state,int(unit.faction_id)):
				var slots:=rest_slots(state,hut,int(unit.faction_id))
				if unit.bed_slot_index>=0 and unit.bed_slot_index<slots.size() and slots[unit.bed_slot_index].is_finite():
					return slots[unit.bed_slot_index]
				return unit._get_home_camp_pos()
			var angle := float(maxi(int(unit.bed_slot_index), 0)) * (TAU * 0.25) + 0.4
			return state.ground_for_overhaul(hut.global_position + Vector3(cos(angle) * 1.35, 0.0, sin(angle) * 1.35))
	return unit._get_home_camp_pos()


static func is_homeless(state: Node, unit: Node) -> bool:
	if not is_instance_valid(unit) or int(unit.faction_id) < 0:
		return false
	if review_enabled(state,int(unit.faction_id)):
		return not _valid_claim(state,unit)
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
	if review_enabled(state,faction_id):
		# The destroyed hut is already excluded from find_hut_at().
		displaced=state.get_faction_units(faction_id,true).filter(func(u):return u.home_hut_pos != Vector3.ZERO and _flat_distance(u.home_hut_pos,hut.global_position)<0.15)
		for u in displaced:
			u.home_hut_pos=Vector3.ZERO
			u.bed_slot_index=-1
	for u in displaced:
		if not review_enabled(state,faction_id):
			u.home_hut_pos = Vector3.ZERO
			u.bed_slot_index = -1
		assign_bed(state, u)
	if faction_id == 0 and not displaced.is_empty():
		state.push_log("%d resident%s displaced by a destroyed Sleeping Hut." % [displaced.size(), "" if displaced.size() == 1 else "s"], "warning")
