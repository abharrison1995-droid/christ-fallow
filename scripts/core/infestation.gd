extends RefCounted
## A separate campaign layer over untouched surface sites. Ordinary event
## rewards, ranks and cooldowns resume after the demon falls.
const CAMP_RADIUS := 75.0
const COST := 4
const RESERVE := 6
const NIGHTS := 3
const MAX_PRESSURE := 3
const SECURED := -1
const EVENT := "possession"

var fronts := {}
var patrol := 0
var _scan := 0.0


func serialize() -> Dictionary:
	return {"fronts": fronts.duplicate(), "patrol": patrol}


static func valid(raw: Variant, sites: Dictionary) -> bool:
	if not raw is Dictionary or not raw.get("fronts") is Dictionary or raw.fronts.size() > 2:
		return false
	if not _whole(raw.get("patrol"), 0, NIGHTS):
		return false
	var open := false
	for id in raw.fronts:
		if not id is String or not sites.has(id) or not _whole(raw.fronts[id], SECURED, MAX_PRESSURE):
			return false
		if raw.fronts[id] != SECURED:
			if sites[id].clears != 0:
				return false
			open = true
	return open or raw.patrol == 0


static func _whole(value: Variant, low: int, high: int) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(value) and value >= low and value <= high and value == floor(value)


func restore(raw: Dictionary) -> void:
	patrol = int(raw.get("patrol", 0))
	fronts.clear()
	for id in raw.get("fronts", {}):
		fronts[id] = int(raw.fronts[id])


func threatened(id: String) -> bool:
	return fronts.get(id, SECURED) != SECURED


func target(regions = null) -> String:
	var result := ""
	for id in fronts:
		# JSON sorts keys. Equal pressure must select the same site after loading.
		if threatened(id) and (regions == null or not regions.locked(id)) and (result.is_empty() or fronts[id] > fronts[result]
				or (fronts[id] == fronts[result] and id < result)):
			result = id
	return result


func _campaign(state) -> bool:
	return state.game_active and not state.is_paused and not state.campaign_finished and not state.is_custom_battle() \
		and not state.is_world_held() and not state.is_arena_bout_active() and not state.is_testing_combat()


func region(state, id: String) -> String:
	var source = state.valley_layout.source
	var site: Dictionary = source.item_by_id(source.shrine_candidates, id)
	return source.item_by_id(source.regions, site.region).get("name", str(site.region).capitalize())


func scan(state, delta: float) -> void:
	if not fronts.is_empty():
		return
	_scan -= delta
	if _scan > 0.0:
		return
	_scan = 2.0
	if not _campaign(state) or not state.shrines.active.is_empty():
		return
	var fires: Array = state.get_faction_buildings(0, "CAMPFIRE", true)
	if fires.is_empty():
		return
	var home: Vector3 = fires[0].global_position
	var nearest := {}
	var distances := {}
	for id in state.shrines.sites:
		if state.shrines.sites[id].clears != 0:
			continue
		var area := region(state, id)
		var distance := home.distance_squared_to(state.world_node.shrine_interact_position(id))
		if distance < distances.get(area, INF):
			nearest[area] = id
			distances[area] = distance
	var areas := nearest.keys()
	areas.sort_custom(func(a, b): return distances[a] < distances[b])
	var opening = state.opening_cavern()
	var hollow_won: bool = is_instance_valid(opening) and opening.ascended and opening.boss_defeated and opening.left_cave and opening.state != "skipped"
	for area in areas.slice(0, 2):
		fronts[nearest[area]] = 0 if hollow_won else 1
	if not fronts.is_empty():
		var lead := "Ash Horn’s fall bought us a night. " if hollow_won else ""
		var binding: String = state.get_node("/root/Preferences").keybind_text("world_map")
		_report(state, lead + "Scouts saw demon worship near %s. Open the map [%s] to track the shrine or send a patrol." % [region(state, target()), binding])


func staffed(state) -> bool:
	var fires: Array = state.get_faction_buildings(0, "CAMPFIRE", true)
	for unit in state.get_faction_units(0):
		if unit.is_leader or unit.is_child or unit.is_wounded or unit.is_dead:
			continue
		for fire in fires:
			if unit.global_position.distance_squared_to(fire.global_position) <= CAMP_RADIUS * CAMP_RADIUS:
				return true
	return false


func refusal(state) -> String:
	if not _campaign(state) or target(state.shrines.regions).is_empty() or patrol > 0:
		return "Patrol unavailable"
	if not staffed(state):
		return "Needs a fit adult within 75 m of a Campfire"
	if not state.can_afford(0, {"food": COST + RESERVE}):
		return "Keep 6 Food in reserve"
	return ""


func provision(state) -> bool:
	if not refusal(state).is_empty() or not state.spend_resources(0, {"food": COST}):
		return false
	patrol = NIGHTS
	_report(state, "The watch has supplies for three nights. A fit adult at camp can hold back the infestation.")
	return true


func midnight(state) -> void:
	if not _campaign(state) or target(state.shrines.regions).is_empty():
		return
	var defended: bool = patrol > 0 and staffed(state)
	if defended:
		patrol -= 1
	var lost := 0
	for id in fronts:
		if not threatened(id) or state.shrines.regions.locked(id):
			continue
		if defended:
			fronts[id] = maxi(0, fronts[id] - 1)
		elif fronts[id] < MAX_PRESSURE:
			fronts[id] += 1
		elif state.can_afford(0, {"food": RESERVE + 2}) and state.spend_resources(0, {"food": 2}):
			lost += 2
	if defended:
		_report(state, "The patrol escorted families home. Pressure fell. %d patrol nights remain." % patrol)
	else:
		var id := target(state.shrines.regions)
		var loss := " Raiders took %d Food." % lost if lost else ""
		if patrol > 0:
			loss += " No adult was near a Campfire. Patrol supplies kept."
		_report(state, "%s shrine pressure %d/3.%s Track the demon on the map." % [region(state, id), fronts[id], loss])


func conquer(state, id: String) -> void:
	if not threatened(id) or state.shrines.regions.locked(id):
		return
	fronts[id] = SECURED
	state.shrines.regions.advance(state)
	if target().is_empty():
		patrol = 0
	var message := "The demon at %s fell. A freed villager returned home. This shrine can no longer harm the tribe." % region(state, id)
	state.world_history.record(int(state.day_count), "shrine", message)
	_report(state, message)


func _report(state, message: String) -> void:
	state.daily_report.record_event(message)
	state.push_log(message, "info")
