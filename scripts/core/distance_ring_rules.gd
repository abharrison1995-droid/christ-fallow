extends RefCounted
## Distance-ring progression, wildlife/nomad, and shrine scaling rules for Crown Ridges (O4b Step 4).

const Data = preload("res://scripts/core/game_data.gd")

const WILDLIFE_SCALES := {"home": 1.0, "middle": 1.15, "outer": 1.35}
const NOMAD_SCALES := {"home": 1.0, "middle": 1.15, "outer": 1.35}
const RIVAL_XP_MULTS := {"home": 1.0, "middle": 1.0, "outer": 1.5}
const SHRINE_TIERS := {"home": 1, "middle": 2, "outer": 3}


static func ring_at_pos(state: Node, pos: Vector3) -> String:
	if state == null or state.valley_layout == null:
		return "home"
	var src: RefCounted = state.valley_layout.source if state.valley_layout.get("source") != null else null
	if src == null or not src.has_method("ring_at"):
		return "home"
	var ring: String = str(src.ring_at(Vector2(pos.x, pos.z)))
	return ring if WILDLIFE_SCALES.has(ring) else "home"


static func faction_ring(state: Node, faction_id: int) -> String:
	if faction_id == 0 or state == null or not state.factions.has(faction_id):
		return "home"
	var camp_v: Variant = state.factions[faction_id].get("camp_position", Vector3.ZERO)
	if not (camp_v is Vector3):
		return "home"
	return ring_at_pos(state, camp_v as Vector3)


static func xp_multiplier(state: Node, faction_id: int) -> float:
	if not (faction_id in [1, 2, 3, 4]):
		return 1.0
	return float(RIVAL_XP_MULTS.get(faction_ring(state, faction_id), 1.0))


static func starting_rival_bonus(ring: String) -> Dictionary:
	if ring == "outer":
		return {"warriors": 1, "civilians": 1, "huts": 1}
	return {"warriors": 0, "civilians": 0, "huts": 0}


static func wildlife_scale(ring: String) -> float:
	return float(WILDLIFE_SCALES.get(ring, 1.0))


static func nomad_scale(ring: String) -> float:
	return float(NOMAD_SCALES.get(ring, 1.0))


static func shrine_tier(ring: String) -> int:
	return int(SHRINE_TIERS.get(ring, 1))
