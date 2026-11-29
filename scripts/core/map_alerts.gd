extends RefCounted
## Live World Map & Radar alert tracker (12s lifetime, camp hostile detection <=55m, Arena filtering).

const ALERT_LIFETIME := 12.0
const CAMP_HOSTILE_RADIUS := 55.0
const DEDUP_RADIUS_SQ := 18.0 * 18.0
const VALID_KINDS := ["chieftain_damaged", "camp_hostile", "building_damaged", "rally_engaged"]
const ARENA_ALLOWED_KINDS := ["camp_hostile", "building_damaged"]

var _alerts: Array[Dictionary] = []
var _next_id: int = 1


## The camp is checked for hostiles at this interval, not every frame. A camp alert lasts 12 s.
const CAMP_SCAN_INTERVAL := 0.25
var _camp_scan_wait := 0.0


func clear() -> void:
	_alerts.clear()
	_camp_scan_wait = 0.0
	_next_id = 1


func record(kind: String, pos: Vector3, label: String, arena_active: bool = false) -> void:
	if not VALID_KINDS.has(kind):
		return
	if arena_active and not ARENA_ALLOWED_KINDS.has(kind):
		return
	for i in range(_alerts.size()):
		var existing: Dictionary = _alerts[i]
		if str(existing["kind"]) != kind:
			continue
		var same_bucket: bool = (kind == "chieftain_damaged" or kind == "camp_hostile")
		if not same_bucket:
			var ep: Vector3 = existing["pos"] as Vector3
			var dx: float = ep.x - pos.x
			var dz: float = ep.z - pos.z
			same_bucket = (dx * dx + dz * dz) <= DEDUP_RADIUS_SQ
		if same_bucket:
			existing["pos"] = pos
			if not label.is_empty():
				existing["label"] = label
			existing["age"] = 0.0
			return
	_alerts.append({
		"id": _next_id,
		"kind": kind,
		"pos": pos,
		"label": label if not label.is_empty() else _default_label(kind),
		"age": 0.0,
	})
	_next_id += 1


func tick(delta: float, state: Node) -> void:
	if delta > 0.0:
		for i in range(_alerts.size() - 1, -1, -1):
			var alert: Dictionary = _alerts[i]
			var new_age: float = float(alert["age"]) + delta
			if new_age >= ALERT_LIFETIME:
				_alerts.remove_at(i)
			else:
				alert["age"] = new_age
	if state == null or state.get("game_active") != true:
		return
	_camp_scan_wait -= delta
	if _camp_scan_wait > 0.0:
		return
	_camp_scan_wait = CAMP_SCAN_INTERVAL
	var factions: Variant = state.get("factions")
	if not (factions is Dictionary) or not (factions as Dictionary).has(0):
		return
	var f0: Dictionary = (factions as Dictionary)[0]
	var raw_camp: Variant = f0.get("camp_position")
	if not (raw_camp is Vector3):
		return
	var camp_pos: Vector3 = raw_camp as Vector3
	var hostile_pos: Variant = _find_hostile_near_camp(state, camp_pos)
	if hostile_pos is Vector3:
		var arena_active: bool = state.has_method("is_arena_bout_active") and bool(state.is_arena_bout_active())
		record("camp_hostile", hostile_pos as Vector3, "Hostiles near camp", arena_active)


func get_active_alerts(arena_active: bool = false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for alert in _alerts:
		var kind: String = str(alert["kind"])
		if arena_active and not ARENA_ALLOWED_KINDS.has(kind):
			continue
		out.append(alert.duplicate())
	return out


func has_active_alert(arena_active: bool = false) -> bool:
	if not arena_active:
		return not _alerts.is_empty()
	for alert in _alerts:
		if ARENA_ALLOWED_KINDS.has(str(alert["kind"])):
			return true
	return false


func _find_hostile_near_camp(state: Node, camp_pos: Vector3) -> Variant:
	var candidates: Array = []
	var spatial: Variant = state.get("spatial_index")
	if spatial != null and spatial.is_populated():
		candidates = spatial.query_units_in_radius(camp_pos, CAMP_HOSTILE_RADIUS)
	else:
		var container: Variant = state.get("units_container")
		if container != null and is_instance_valid(container):
			candidates = (container as Node).get_children()
	var best_pos: Variant = null
	var best_d2: float = CAMP_HOSTILE_RADIUS * CAMP_HOSTILE_RADIUS
	for u in candidates:
		if u == null or not is_instance_valid(u) or (u as Node).is_queued_for_deletion():
			continue
		if u.get("is_dead") == true or u.get("is_wounded") == true or float(u.get("hp")) <= 0.0:
			continue
		if u.get("is_arena_combatant") == true or u.get("is_arena_opponent") == true or u.get("is_child") == true:
			continue
		var u_fid: int = int(u.get("faction_id"))
		if u_fid == 0 or not state.is_hostile(0, u_fid) or state.has_truce(0, u_fid):
			continue
		var u_pos: Vector3 = (u as Node3D).global_position
		var dx: float = u_pos.x - camp_pos.x
		var dz: float = u_pos.z - camp_pos.z
		var d2: float = dx * dx + dz * dz
		if d2 <= best_d2:
			best_d2 = d2
			best_pos = u_pos
	return best_pos


static func _default_label(kind: String) -> String:
	match kind:
		"chieftain_damaged":
			return "Chieftain under attack"
		"camp_hostile":
			return "Hostiles near camp"
		"building_damaged":
			return "Building damaged"
		"rally_engaged":
			return "Rallying squad engaged"
	return "Alert"
