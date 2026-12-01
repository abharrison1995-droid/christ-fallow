extends RefCounted
## O14B Unified ActivityRegistry: leak-proof slot leases for work, gathering, hearth seats, recreation, and guard posts.
## Transient runtime table — never serialized as raw Godot node pointers; rebuilt cleanly on start/load.

const DEFAULT_TTL_SEC := 30.0
const SLOT_CAPACITIES := {
	"RESOURCE": 2,
	"BLUEPRINT": 3,
	"CRAFTING_PIT": 2,
	"CROP_FIELD": 1,
	"FISH_WEIR": 1,
	"HEARTH_SEAT": 6,
	"RECREATION": 4,
	"GUARD_POST": 2,
	"TOTEM_PRAY": 3,
}

# target_key (String) -> Dictionary { "kind": String, "cap": int, "holders": { unit_id: { "expires": float, "slot": int } } }
var _slots: Dictionary = {}
# unit_id (int) -> target_key (String)
var _unit_to_key: Dictionary = {}
var _clock: float = 0.0


func clear() -> void:
	_slots.clear()
	_unit_to_key.clear()
	_clock = 0.0


func clear_transient_work() -> void:
	var to_drop: Array[int] = []
	for uid: int in _unit_to_key.keys():
		var key: String = _unit_to_key[uid]
		var entry: Dictionary = _slots.get(key, {})
		if str(entry.get("kind", "")) in ["RESOURCE", "BLUEPRINT", "CRAFTING_PIT", "CROP_FIELD", "FISH_WEIR"]:
			to_drop.append(uid)
	for uid in to_drop:
		release_unit(uid)


func tick(delta: float) -> void:
	_clock += maxf(delta, 0.0)
	var expired_units: Array[int] = []
	for key: String in _slots.keys():
		var holders: Dictionary = _slots[key]["holders"]
		for uid: int in holders.keys():
			if float(holders[uid]["expires"]) <= _clock:
				expired_units.append(uid)
	for uid in expired_units:
		release_unit(uid)


static func key_for_node(kind: String, target: Node) -> String:
	if not is_instance_valid(target):
		return ""
	return "%s:%d" % [kind, target.get_instance_id()]


func reserve(unit_id: int, kind: String, target: Node, ttl: float = DEFAULT_TTL_SEC, custom_cap: int = -1) -> int:
	if unit_id <= 0 or not is_instance_valid(target):
		return -1
	var key := key_for_node(kind, target)
	var existing_key: String = str(_unit_to_key.get(unit_id, ""))
	if existing_key == key and _slots.has(key) and _slots[key]["holders"].has(unit_id):
		_slots[key]["holders"][unit_id]["expires"] = _clock + ttl
		return int(_slots[key]["holders"][unit_id]["slot"])
	if not existing_key.is_empty():
		release_unit(unit_id)

	var cap: int = custom_cap if custom_cap > 0 else int(SLOT_CAPACITIES.get(kind, 2))
	if not _slots.has(key):
		_slots[key] = {"kind": kind, "cap": cap, "holders": {}}
	var holders: Dictionary = _slots[key]["holders"]
	if holders.size() >= cap:
		return -1
	var used_slots := {}
	for h in holders.values():
		used_slots[int(h["slot"])] = true
	var slot_idx := 0
	while used_slots.has(slot_idx):
		slot_idx += 1
	holders[unit_id] = {"expires": _clock + ttl, "slot": slot_idx}
	_unit_to_key[unit_id] = key
	return slot_idx


func release_unit(unit_id: int) -> void:
	if not _unit_to_key.has(unit_id):
		return
	var key: String = _unit_to_key[unit_id]
	_unit_to_key.erase(unit_id)
	if _slots.has(key):
		_slots[key]["holders"].erase(unit_id)
		if _slots[key]["holders"].is_empty():
			_slots.erase(key)


func release_target(kind: String, target: Node) -> void:
	var key := key_for_node(kind, target)
	if key.is_empty() or not _slots.has(key):
		return
	var holders: Dictionary = _slots[key]["holders"]
	for uid: int in holders.keys():
		_unit_to_key.erase(uid)
	_slots.erase(key)


func holder_count(kind: String, target: Node) -> int:
	var key := key_for_node(kind, target)
	if not _slots.has(key):
		return 0
	return (_slots[key]["holders"] as Dictionary).size()


func active_lease_count() -> int:
	return _unit_to_key.size()


func unit_slot(unit_id: int) -> int:
	if not _unit_to_key.has(unit_id):
		return -1
	var key: String = _unit_to_key[unit_id]
	if _slots.has(key) and _slots[key]["holders"].has(unit_id):
		return int(_slots[key]["holders"][unit_id]["slot"])
	return -1


static func ring_position(center: Vector3, slot_idx: int, radius: float = 2.6, total_slots: int = 6) -> Vector3:
	var angle: float = TAU * float(slot_idx % maxi(total_slots, 1)) / float(maxi(total_slots, 1))
	return center + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
