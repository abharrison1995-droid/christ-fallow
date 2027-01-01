extends RefCounted
## Authored regional Outpost site lookup, placement validation, storage ledger, and worker assignment.

const Data = preload("res://scripts/core/game_data.gd")
const World = preload("res://scripts/core/overhaul_world_layout.gd")
const Walkability = preload("res://scripts/core/overhaul_walkability.gd")
const OverhaulMotion = preload("res://scripts/core/overhaul_ground_motion.gd")


static func site_by_id(layout, site_id: String) -> Dictionary:
	if layout == null or site_id.is_empty():
		return {}
	var src: World = layout.source if layout.get("source") != null else null
	if src == null:
		return {}
	return src.item_by_id(src.outposts, site_id)


static func site_resource(site: Dictionary) -> String:
	return Data.signature_resource_for(str(site.get("region", "")))


static func site_label(site: Dictionary) -> String:
	var res := site_resource(site)
	if not res.is_empty():
		return "%s Outpost" % Data.resource_label(res)
	return str(site.get("name", site.get("id", "Outpost"))).capitalize()


static func site_world_pos(state, site: Dictionary) -> Vector3:
	if site.is_empty() or state == null or state.valley_layout == null:
		return Vector3.INF
	var anchor: Vector2 = site["at"]
	var nav = state.get_overhaul_navigation()
	if nav == null:
		return state.valley_layout.at(anchor)
	var center: Vector3 = state.valley_layout.at(anchor)
	var radius_m: float = float(Data.BUILDINGS["OUTPOST"]["radius"])
	if OverhaulMotion.placement_message(nav, center, radius_m, 0.0).is_empty():
		return center
	for radius: float in [6.0, 12.0, 18.0, 24.0]:
		for sector in range(16):
			var xz := anchor + Vector2.from_angle(float(sector) * TAU / 16.0) * radius
			var pt: Vector3 = state.valley_layout.at(xz)
			if OverhaulMotion.placement_message(nav, pt, radius_m, 0.0).is_empty():
				return pt
	if (nav.terrain_flags(nav.world_to_cell(center)) & (Walkability.BLOCKING | Walkability.SHALLOWS)) == 0:
		return center
	for radius: float in [6.0, 12.0, 18.0, 24.0]:
		for sector in range(16):
			var xz := anchor + Vector2.from_angle(float(sector) * TAU / 16.0) * radius
			var pt: Vector3 = state.valley_layout.at(xz)
			if (nav.terrain_flags(nav.world_to_cell(pt)) & (Walkability.BLOCKING | Walkability.SHALLOWS)) == 0:
				return pt
	return center


static func find_nearest_site(layout, world_pos: Vector3, max_dist: float = INF) -> Dictionary:
	if layout == null or layout.get("source") == null:
		return {}
	var src: World = layout.source
	var xz := Vector2(world_pos.x, world_pos.z)
	var best_site := {}
	var best_sq := max_dist * max_dist if is_finite(max_dist) else INF
	for site in src.outposts:
		var d_sq := xz.distance_squared_to(site["at"])
		if d_sq <= best_sq:
			best_sq = d_sq
			best_site = site
	return best_site


static func get_site_outpost(state, site_id: String) -> Node:
	if state == null or site_id.is_empty() or not is_instance_valid(state.buildings_container):
		return null
	for b in state.buildings_container.get_children():
		if not is_instance_valid(b) or b.is_queued_for_deletion():
			continue
		if b.get("building_type") == "OUTPOST" and not b.get("is_destroyed") and float(b.get("hp")) > 0.0:
			if str(b.get("outpost_site_id")) == site_id:
				return b
	return null


static func placement_error(state, world_pos: Vector3) -> String:
	if state == null or state.valley_layout == null:
		return "No active world layout."
	var site := find_nearest_site(state.valley_layout, world_pos, Data.OUTPOST_SITE_SNAP_RADIUS)
	if site.is_empty():
		return "Place Outposts on an authored regional outpost site."
	if get_site_outpost(state, str(site["id"])) != null \
			or (state.get("colony_simulation") != null and state.colony_simulation.is_site_claimed(str(site["id"]))):
		return "This outpost site is already claimed."
	return ""


static func get_outpost_workers(state, faction_id: int, site_id: String) -> Array:
	var result := []
	if state == null or site_id.is_empty():
		return result
	for u in state.get_faction_units(faction_id, true):
		if str(u.get("assigned_outpost_id")) == site_id:
			result.append(u)
	return result


static func assign_worker_to_outpost(state, unit: Node, outpost: Node) -> bool:
	if state == null or not is_instance_valid(unit) or not is_instance_valid(outpost):
		return false
	if unit.has_meta("personal_party_duty") or unit.get("is_dead") == true or unit.get("is_wounded") == true or unit.get("is_leader") == true or unit.get("is_child") == true:
		return false
	if int(unit.get("faction_id")) != int(outpost.get("faction_id")):
		return false
	if outpost.get("building_type") != "OUTPOST" or outpost.get("is_destroyed") == true:
		return false
	var role_id: int = int(unit.get("role"))
	if role_id == Data.Role.WARRIOR or role_id == Data.Role.TRAINEE:
		return false
	var site_id: String = str(outpost.get("outpost_site_id"))
	if site_id.is_empty():
		return false
	if str(unit.get("assigned_outpost_id")) == site_id:
		return true
	if get_outpost_workers(state, int(outpost.get("faction_id")), site_id).size() >= Data.OUTPOST_MAX_WORKERS:
		return false
	if unit.has_method("_clear_crop_job"):
		unit._clear_crop_job()
	if unit.has_method("_clear_fishing_job"):
		unit._clear_fishing_job()
	if unit.has_method("_clear_gather_job"):
		unit._clear_gather_job()
	unit.assigned_outpost_id = site_id
	unit._carry_amount = 0.0
	unit._carry_type = ""
	unit._outpost_work_timer = 0.0
	return true


static func recall_worker_from_outpost(unit: Node) -> void:
	if not is_instance_valid(unit):
		return
	unit.assigned_outpost_id = ""
	unit._outpost_work_timer = 0.0


static func total_stored(storage: Dictionary) -> float:
	var total := 0.0
	for key in storage:
		total += maxf(0.0, float(storage[key]))
	return total


static func add_to_storage(outpost: Node, resource: String, amount: float) -> float:
	if not is_instance_valid(outpost) or outpost.get("is_destroyed") == true or amount <= 0.0 or resource.is_empty():
		return 0.0
	var storage: Dictionary = outpost.outpost_storage
	var space := maxf(0.0, Data.OUTPOST_STORAGE_CAPACITY - total_stored(storage))
	var added := minf(space, amount)
	if added <= 0.0:
		return 0.0
	storage[resource] = float(storage.get(resource, 0.0)) + added
	if outpost.has_method("sync_visual_from_state"):
		outpost.sync_visual_from_state()
	return added


static func take_porter_batch(outpost: Node, max_amount: float) -> Dictionary:
	var batch := {}
	if not is_instance_valid(outpost) or max_amount <= 0.0:
		return batch
	var storage: Dictionary = outpost.outpost_storage
	var remaining := max_amount
	for key: String in storage.keys():
		if remaining <= 0.001:
			break
		var avail := maxf(0.0, float(storage[key]))
		if avail <= 0.001:
			storage.erase(key)
			continue
		var take := minf(avail, remaining)
		batch[key] = take
		var left := avail - take
		if left <= 0.001:
			storage.erase(key)
		else:
			storage[key] = left
		remaining -= take
	if not batch.is_empty() and outpost.has_method("sync_visual_from_state"):
		outpost.sync_visual_from_state()
	return batch


static func destroy_storage(outpost: Node) -> Dictionary:
	if not is_instance_valid(outpost):
		return {}
	var storage: Dictionary = outpost.outpost_storage
	var lost := storage.duplicate(true)
	storage.clear()
	if outpost.has_method("sync_visual_from_state"):
		outpost.sync_visual_from_state()
	return lost


static func find_outpost_deposit(state, resource: String) -> Node3D:
	if state == null or resource.is_empty() or not is_instance_valid(state.world_node):
		return null
	var deposits: Variant = state.world_node.get("_signature_deposits")
	if typeof(deposits) == TYPE_DICTIONARY and (deposits as Dictionary).has(resource):
		var dep := (deposits as Dictionary)[resource] as Node3D
		if is_instance_valid(dep):
			return dep
	return null
