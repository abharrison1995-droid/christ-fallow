extends RefCounted
## O15A-0 & O15A SettlementRegistry: immutable settlement_id decoupled from owner faction_id,
## persistent neutral ruins (faction_id = -1), anti-exploit salvage tracking, and reclamation.

const STATUS_ACTIVE := "ACTIVE"
const STATUS_ABANDONED := "ABANDONED"

# settlement_id (String) -> Dictionary {
#   "id": String, "pos": Vector3, "owner_faction_id": int, "status": String,
#   "abandoned_day": int, "salvage_claimed": bool, "previous_tribe_name": String
# }
var sites: Dictionary = {}
var _next_site_num: int = 1


func reset() -> void:
	sites.clear()
	_next_site_num = 1


func initialize_from_factions(state: Node) -> void:
	reset()
	if state == null:
		return
	for fid_raw in state.factions.keys():
		var fid: int = int(fid_raw)
		if fid < 0 or fid == 5:
			continue
		var fdata: Dictionary = state.factions[fid]
		if fdata.get("is_founded") != true:
			continue
		var sid := "site_%d" % fid
		sites[sid] = {
			"id": sid,
			"pos": fdata.get("camp_position", Vector3.ZERO),
			"owner_faction_id": -1 if fdata.get("is_defeated") == true else fid,
			"status": STATUS_ABANDONED if fdata.get("is_defeated") == true else STATUS_ACTIVE,
			"abandoned_day": int(state.day_count) if fdata.get("is_defeated") == true else 0,
			"salvage_claimed": false,
			"previous_tribe_name": str(fdata.get("name", "Tribe")),
		}
		_next_site_num = maxi(_next_site_num, fid + 1)


func ensure_site_for_faction(state: Node, fid: int) -> String:
	for sid: String in sites.keys():
		if int(sites[sid]["owner_faction_id"]) == fid:
			return sid
	if not state.factions.has(fid):
		return ""
	var fdata: Dictionary = state.factions[fid]
	var sid := "site_%d" % _next_site_num
	_next_site_num += 1
	sites[sid] = {
		"id": sid,
		"pos": fdata.get("camp_position", Vector3.ZERO),
		"owner_faction_id": fid,
		"status": STATUS_ACTIVE,
		"abandoned_day": 0,
		"salvage_claimed": false,
		"previous_tribe_name": str(fdata.get("name", "Tribe")),
	}
	return sid


func site_for_faction(fid: int) -> String:
	for sid: String in sites.keys():
		if int(sites[sid]["owner_faction_id"]) == fid:
			return sid
	return ""


## Converts a fallen faction's settlement into a persistent ABANDONED ruin site (faction_id = -1).
func abandon_settlement(state: Node, faction_id: int) -> String:
	if state == null or not state.factions.has(faction_id):
		return ""
	var sid := ensure_site_for_faction(state, faction_id)
	if sid.is_empty():
		return ""
	var fdata: Dictionary = state.factions[faction_id]
	var site: Dictionary = sites[sid]
	if site.has("review_raid_revision"):site.review_raid_revision=int(site.review_raid_revision)+1
	site["owner_faction_id"] = -1
	site["status"] = STATUS_ABANDONED
	site["abandoned_day"] = int(state.day_count)
	site["salvage_claimed"] = false
	site["previous_tribe_name"] = str(fdata.get("name", "Fallen Tribe"))
	site["pos"] = fdata.get("camp_position", site["pos"])

	# Convert standing/damaged buildings into persistent neutral ruins (never sink-deleted!)
	var buildings: Array = state.get_faction_buildings(faction_id, "", false)
	for b in buildings:
		if not is_instance_valid(b):
			continue
		if b.has_method("convert_to_persistent_ruin"):
			b.convert_to_persistent_ruin(sid)
		else:
			b.faction_id = -1
	fdata["craft_queue"] = []
	return sid


func claim_ruin_salvage(state: Node, settlement_id: String, collector_fid: int = 0) -> Dictionary:
	if state == null or not sites.has(settlement_id):
		return {"ok": false, "reason": "Unknown settlement site."}
	var site: Dictionary = sites[settlement_id]
	if str(site["status"]) != STATUS_ABANDONED:
		return {"ok": false, "reason": "Site is not an abandoned ruin."}
	if bool(site.get("salvage_claimed", false)):
		return {"ok": false, "reason": "Ruins have already been salvaged."}
	site["salvage_claimed"] = true
	var loot := {"wood": 18.0, "stone": 14.0, "flint": 8.0}
	for rk: String in loot.keys():
		state.add_resource(collector_fid, rk, float(loot[rk]), "LOOT")
	if collector_fid == 0:
		state.push_log("Salvaged ruins of %s (+18 Wood, +14 Stone, +8 Flint)." % str(site["previous_tribe_name"]), "success")
	return {"ok": true, "loot": loot}


func reclaim_site(state: Node, settlement_id: String, new_faction_id: int) -> bool:
	if state == null or not sites.has(settlement_id) or not state.factions.has(new_faction_id):
		return false
	var site: Dictionary = sites[settlement_id]
	if site.has("review_raid_revision"):site.review_raid_revision=int(site.review_raid_revision)+1
	site["owner_faction_id"] = new_faction_id
	site["status"] = STATUS_ACTIVE
	site["salvage_claimed"] = false
	site["previous_tribe_name"] = str(state.factions[new_faction_id].get("name", "Emergent Tribe"))

	# Reclaim & repair any standing neutral ruin shells belonging to this site
	if is_instance_valid(state.buildings_container):
		for b in state.buildings_container.get_children():
			if not is_instance_valid(b):
				continue
			if b.get("is_persistent_ruin") == true and str(b.get("settlement_id")) == settlement_id:
				if b.has_method("reclaim_from_ruin"):
					b.reclaim_from_ruin(new_faction_id)
	return true


func abandoned_sites() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sid: String in sites.keys():
		var s: Dictionary = sites[sid]
		if str(s.get("status", "")) == STATUS_ABANDONED:
			out.append(s)
	return out


func serialize() -> Dictionary:
	var packed_sites := {}
	for sid: String in sites.keys():
		var s: Dictionary = sites[sid]
		var pos: Vector3 = s.get("pos", Vector3.ZERO)
		packed_sites[sid] = {
			"id": sid,
			"pos": [pos.x, pos.y, pos.z],
			"owner_faction_id": int(s.get("owner_faction_id", -1)),
			"status": str(s.get("status", STATUS_ACTIVE)),
			"abandoned_day": int(s.get("abandoned_day", 0)),
			"salvage_claimed": bool(s.get("salvage_claimed", false)),
			"previous_tribe_name": str(s.get("previous_tribe_name", "")),
		}
		if s.has("review_raid_revision"):packed_sites[sid].review_raid_revision=int(s.review_raid_revision)
	return {"next_site_num": _next_site_num, "sites": packed_sites}


func restore(data: Variant, state: Node = null) -> void:
	reset()
	if typeof(data) != TYPE_DICTIONARY or (data as Dictionary).is_empty():
		if state != null:
			initialize_from_factions(state)
		return
	var d: Dictionary = data
	_next_site_num = maxi(1, int(d.get("next_site_num", 1)))
	var raw_sites: Variant = d.get("sites", {})
	if typeof(raw_sites) == TYPE_DICTIONARY:
		for sid in (raw_sites as Dictionary).keys():
			var s: Dictionary = (raw_sites as Dictionary)[sid]
			var p: Variant = s.get("pos", Vector3.ZERO)
			var pos := Vector3.ZERO
			if p is Vector3:
				pos = p as Vector3
			elif p is Array and (p as Array).size() >= 3:
				pos = Vector3(float((p as Array)[0]), float((p as Array)[1]), float((p as Array)[2]))
			sites[str(sid)] = {
				"id": str(sid),
				"pos": pos,
				"owner_faction_id": int(s.get("owner_faction_id", -1)),
				"status": str(s.get("status", STATUS_ACTIVE)),
				"abandoned_day": int(s.get("abandoned_day", 0)),
				"salvage_claimed": bool(s.get("salvage_claimed", false)),
				"previous_tribe_name": str(s.get("previous_tribe_name", "")),
			}
			if s.has("review_raid_revision"):sites[str(sid)].review_raid_revision=int(s.review_raid_revision)
