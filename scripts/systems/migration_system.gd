extends RefCounted
## O15D & O15E MigrationSystem: scores abandoned ruins, settles nomadic migrant bands into emergent
## dynamic civilizations (faction_id >= 7), and bounds world population/faction caps cleanly.

const FactionRegistry = preload("res://scripts/core/faction_registry.gd")

const MIN_ABANDONED_DAYS_BEFORE_RESETTLE := 2
const FOUNDING_COOLDOWN_DAYS := 3
const MAX_VALLEY_LIVING_UNITS := 260

var last_founding_day: int = -10


func reset() -> void:
	last_founding_day = -10


func on_new_day(state: Node) -> int:
	if state == null or not state.game_active or state.campaign_finished:
		return -1
	if int(state.day_count) - last_founding_day < FOUNDING_COOLDOWN_DAYS:
		return -1
	if not FactionRegistry.can_found_emergent_tribe(state):
		return -1
	if is_instance_valid(state.units_container) and state.units_container.get_child_count() >= MAX_VALLEY_LIVING_UNITS:
		return -1

	var best_sid := score_best_abandoned_site(state, MIN_ABANDONED_DAYS_BEFORE_RESETTLE)
	if best_sid.is_empty():
		return -1
	return attempt_resettlement_now(state, best_sid)


## Scores abandoned sites by safety distance from player/hostiles, ruin presence, and abandonment age.
static func score_best_abandoned_site(state: Node, min_abandoned_days: int = 0) -> String:
	if state == null or state.settlement_registry == null:
		return ""
	var candidates: Array[Dictionary] = state.settlement_registry.abandoned_sites()
	var best_sid := ""
	var best_score := -INF
	var player_camp: Vector3 = state.factions.get(0, {}).get("camp_position", Vector3.ZERO)

	for s in candidates:
		var age: int = int(state.day_count) - int(s.get("abandoned_day", 0))
		if age < min_abandoned_days:
			continue
		var pos: Vector3 = s.get("pos", Vector3.ZERO)
		var dist_player: float = pos.distance_to(player_camp)
		if dist_player < 28.0:
			continue # Too close to player's active camp
		var score: float = minf(dist_player, 180.0) * 0.5 + float(age) * 8.0
		# Bonus for intact ruin shells ready to repair
		if is_instance_valid(state.buildings_container):
			var sid: String = str(s["id"])
			for b in state.buildings_container.get_children():
				if is_instance_valid(b) and b.get("is_persistent_ruin") == true and str(b.get("settlement_id")) == sid:
					score += 12.0
		if score > best_score:
			best_score = score
			best_sid = str(s["id"])
	return best_sid


## Founds an emergent dynamic civilization at an abandoned settlement site (returns new faction_id >= 7 or -1).
func attempt_resettlement_now(state: Node, settlement_id: String = "") -> int:
	if state == null or state.faction_registry == null or state.settlement_registry == null:
		return -1
	if not FactionRegistry.can_found_emergent_tribe(state):
		return -1
	var sid := settlement_id
	if sid.is_empty():
		sid = score_best_abandoned_site(state, 0)
	if sid.is_empty() or not state.settlement_registry.sites.has(sid):
		return -1

	var site: Dictionary = state.settlement_registry.sites[sid]
	var pos: Vector3 = state.ground_for_overhaul(site.get("pos", Vector3.ZERO))
	var new_fid: int = state.faction_registry.create_emergent_faction(state, pos, -1, "", int(state.day_count))
	if new_fid < FactionRegistry.FIRST_DYNAMIC_ID:
		return -1

	state.settlement_registry.reclaim_site(state, sid, new_fid)
	last_founding_day = int(state.day_count)

	var fc: Node = state.faction_controllers.get(new_fid)
	var fdata: Dictionary = state.factions[new_fid]
	var lin: int = int(fdata.get("primary_lineage", GameData.Lineage.CRAG_BORN))
	if is_instance_valid(fc):
		if not state.has_building(new_fid, "CAMPFIRE", true):
			fc.spawn_building("CAMPFIRE", pos, 0.0, true)
		if not state.has_building(new_fid, "SLEEPING_HUT", true):
			fc.spawn_building("SLEEPING_HUT", pos + Vector3(5.0, 0.0, -3.5), 0.25, true)
		var leader: Node = fc.spawn_colonist(pos + Vector3(0.0, 0.0, 2.2), lin, GameData.Gender.MALE, GameData.Role.WARRIOR, true, false, false, str(fdata["leader_name"]))
		if leader != null:
			leader.add_history("Founded %s in the ruins" % str(fdata["name"]))
		var roles := [GameData.Role.FORAGER, GameData.Role.LUMBERJACK, GameData.Role.BUILDER_CRAFTER, GameData.Role.WARRIOR]
		for i in range(roles.size()):
			var ang: float = float(i) * TAU / float(roles.size())
			var sp: Vector3 = pos + Vector3(cos(ang) * 3.8, 0.0, sin(ang) * 3.8)
			var g: int = GameData.Gender.FEMALE if (i % 2 == 1) else GameData.Gender.MALE
			fc.spawn_colonist(sp, lin, g, int(roles[i]), false)

	var msg := "NEW CIVILIZATION: %s settled the abandoned ruins under %s!" % [str(fdata["name"]), str(fdata["leader_name"])]
	if state.world_history != null:
		state.world_history.record(int(state.day_count), "founding", msg)
	state.push_log(msg, "info")
	state.diplomacy_changed.emit()
	return new_fid


func serialize() -> Dictionary:
	return {"last_founding_day": last_founding_day}


func restore(data: Variant) -> void:
	reset()
	if typeof(data) == TYPE_DICTIONARY:
		last_founding_day = int((data as Dictionary).get("last_founding_day", -10))
