extends RefCounted
## O14D SocialSystem: sparse persistent relationships ("minId_maxId"), affinity tiers, social groups, and bereavement.

const TIER_STRANGER := "STRANGER"
const TIER_ACQUAINTANCE := "ACQUAINTANCE"
const TIER_FRIEND := "FRIEND"
const TIER_CLOSE_FRIEND := "CLOSE_FRIEND"
const TIER_PARTNER := "PARTNER"
const TIER_RIVAL := "RIVAL"

const AFFINITY_MIN := -100.0
const AFFINITY_MAX := 100.0
const MAX_PAIRS := 2400

# "minId_maxId" -> { "affinity": float, "tier": String, "last_day": int }
var records: Dictionary = {}


func clear() -> void:
	records.clear()


static func pair_key(id_a: int, id_b: int) -> String:
	return "%d_%d" % [mini(id_a, id_b), maxi(id_a, id_b)]


static func tier_for_affinity(affinity: float, current_tier: String = "") -> String:
	if current_tier == TIER_PARTNER and affinity >= 30.0:
		return TIER_PARTNER
	if affinity <= -35.0:
		return TIER_RIVAL
	if affinity >= 65.0:
		return TIER_CLOSE_FRIEND
	if affinity >= 30.0:
		return TIER_FRIEND
	if affinity >= 10.0:
		return TIER_ACQUAINTANCE
	return TIER_STRANGER


func get_record(id_a: int, id_b: int) -> Dictionary:
	if id_a <= 0 or id_b <= 0 or id_a == id_b:
		return {"affinity": 0.0, "tier": TIER_STRANGER, "last_day": 0}
	var key := pair_key(id_a, id_b)
	return records.get(key, {"affinity": 0.0, "tier": TIER_STRANGER, "last_day": 0})


func modify_affinity(state: Node, id_a: int, id_b: int, delta: float, unit_a_name: String = "", unit_b_name: String = "") -> String:
	if id_a <= 0 or id_b <= 0 or id_a == id_b or is_zero_approx(delta):
		return TIER_STRANGER
	var key := pair_key(id_a, id_b)
	var prev: Dictionary = records.get(key, {"affinity": 0.0, "tier": TIER_STRANGER, "last_day": 0})
	var prev_tier: String = str(prev["tier"])
	var next_aff: float = clampf(float(prev["affinity"]) + delta, AFFINITY_MIN, AFFINITY_MAX)
	var next_tier: String = tier_for_affinity(next_aff, prev_tier)
	var day: int = int(state.day_count) if state != null else 1
	if next_tier == TIER_STRANGER and absf(next_aff) < 2.0:
		records.erase(key)
		return TIER_STRANGER
	if not records.has(key) and records.size() >= MAX_PAIRS:
		return prev_tier
	records[key] = {"affinity": snappedf(next_aff, 0.1), "tier": next_tier, "last_day": day}
	if state != null and next_tier != prev_tier and not unit_a_name.is_empty() and not unit_b_name.is_empty():
		if next_tier in [TIER_FRIEND, TIER_CLOSE_FRIEND]:
			var msg := "%s and %s became %s." % [unit_a_name, unit_b_name, "Close Friends" if next_tier == TIER_CLOSE_FRIEND else "Friends"]
			state.daily_report.record_event(msg)
		elif next_tier == TIER_RIVAL:
			var msg := "%s and %s formed a rivalry." % [unit_a_name, unit_b_name]
			state.daily_report.record_event(msg)
	return next_tier


func form_partner(state: Node, id_a: int, id_b: int, name_a: String = "", name_b: String = "") -> void:
	if id_a <= 0 or id_b <= 0 or id_a == id_b:
		return
	var key := pair_key(id_a, id_b)
	var cur_aff: float = maxf(65.0, float(get_record(id_a, id_b)["affinity"]))
	records[key] = {"affinity": cur_aff, "tier": TIER_PARTNER, "last_day": int(state.day_count) if state != null else 1}
	if state != null and not name_a.is_empty() and not name_b.is_empty():
		state.daily_report.record_event("%s and %s became Partners." % [name_a, name_b])


func on_unit_died(state: Node, dead_unit: Node) -> int:
	if state == null or not is_instance_valid(dead_unit):
		return 0
	var dead_id: int = int(dead_unit.unit_id)
	var fid: int = int(dead_unit.faction_id)
	var affected := 0
	for u in state.get_faction_units(fid, true):
		if not is_instance_valid(u) or int(u.unit_id) == dead_id:
			continue
		var rec: Dictionary = get_record(dead_id, int(u.unit_id))
		var tier: String = str(rec["tier"])
		if tier in [TIER_FRIEND, TIER_CLOSE_FRIEND, TIER_PARTNER]:
			var hit: float = -18.0 if tier == TIER_PARTNER else (-12.0 if tier == TIER_CLOSE_FRIEND else -7.0)
			u.modify_morale(hit)
			u.add_history("Mourned %s" % str(dead_unit.unit_name))
			u.village_emote = "MOURN"
			u.village_emote_seconds = 3.2
			affected += 1
	if fid == 0 and affected > 0:
		state.daily_report.record_event("%s's loss grieved %d comrade%s." % [str(dead_unit.unit_name), affected, "" if affected == 1 else "s"])
	return affected


## Household carries are short, transient activities chosen during the evening routine.
static func try_household_carry(state: Node, adult: CharacterBody3D) -> bool:
	if adult.is_child or adult.is_leader or adult._skinned_trial == null or adult.is_shaman \
			or adult.role == GameData.Role.WARRIOR or adult.children_ids.is_empty() or adult._mounted \
			or adult.is_out_of_commission() or adult.is_staggered() or adult.get_equipped_weapon_id() != "UNARMED":
		return false
	var nearby: Array = state.spatial_index.query_units_in_radius(adult.global_position, 1.65)
	for child: CharacterBody3D in nearby:
		if child.is_child and child.faction_id == adult.faction_id and child.carried_by == null \
				and child.household_id == adult.household_id and adult.children_ids.has(child.unit_id) \
				and not child.is_out_of_commission() and not child.is_staggered() and child._skinned_trial != null:
			adult.carried_child = child
			child.carried_by = adult
			adult.village_emote_seconds = 4.0
			adult.village_emote = "CARRY_CHILD"
			return true
	return false


func top_relationships_for(unit_id: int, limit: int = 3) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var prefix := "%d_" % unit_id
	var suffix := "_%d" % unit_id
	for key: String in records.keys():
		var other_id := -1
		if key.begins_with(prefix):
			other_id = int(key.trim_prefix(prefix))
		elif key.ends_with(suffix):
			other_id = int(key.trim_suffix(suffix))
		if other_id > 0:
			var rec: Dictionary = records[key]
			found.append({"other_id": other_id, "affinity": float(rec["affinity"]), "tier": str(rec["tier"])})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(float(a["affinity"])) > absf(float(b["affinity"])))
	if found.size() > limit:
		found.resize(limit)
	return found


func serialize() -> Dictionary:
	return records.duplicate(true)


func restore(data: Dictionary) -> void:
	records.clear()
	for k in data.keys():
		var v: Variant = data[k]
		if v is Dictionary:
			records[str(k)] = {
				"affinity": clampf(float(v.get("affinity", 0.0)), AFFINITY_MIN, AFFINITY_MAX),
				"tier": str(v.get("tier", TIER_ACQUAINTANCE)),
				"last_day": int(v.get("last_day", 1)),
			}
