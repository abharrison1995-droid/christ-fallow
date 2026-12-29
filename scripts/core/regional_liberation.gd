extends RefCounted
## A projection of campaign facts. No independent unlock flags or extra rewards.
const OPENING := "opening"
const CAMP := "first_liberation"
var order: Array[String] = []
var names := {}
var objectives := {}
var area := {}
var cursor := 0
var cave_id := ""


func begin(state) -> void:
	var rules = state.shrines
	if not order.is_empty() or not (rules.camp.pending() or rules.camp.stage == "free"):
		return
	var source = state.valley_layout.source
	var origin: Vector3 = rules.camp.point
	var first: String = source.region_at(Vector2(origin.x, origin.z))
	if first.is_empty():
		first = source.regions[0].id
	# The settlement's first chapter includes the opening and its reported camp.
	_add(first, OPENING)
	_add(first, CAMP)
	for site in source.shrine_candidates:
		if rules.sites.has(site.id):
			_add(site.region, site.id)
	var cave: Node = state.world_node.cave_expedition
	if is_instance_valid(cave) and cave._has_pilot_cave():
		cave_id = cave.PILOT_SITE_ID
		var entrance: Dictionary = source.item_by_id(source.landmarks, cave_id)
		if not entrance.is_empty():
			_add(entrance.region, cave_id)
	order.append(first)
	for region in source.regions:
		names[region.id] = region.name
		if region.id != first and objectives.has(region.id):
			order.append(region.id)
	# Already secured sites, including old saves, do not re-announce victories.
	advance(state, false)


func _add(region: String, id: String) -> void:
	if not objectives.has(region):
		objectives[region] = []
	objectives[region].append(id)
	area[id] = region


func done(state, id: String) -> bool:
	var rules = state.shrines
	if id == OPENING:
		var room = state.opening_cavern()
		return room.boss_defeated and room.ascended and room.left_cave
	if id == CAMP:
		return rules.camp.stage == "free"
	if id == cave_id:
		var cave: Node = state.world_node.cave_expedition
		return cave.shrine_claimed and cave.defeated_encounters.has(cave.SHRINE_BOSS_ID)
	if rules.infestation.fronts.has(id):
		return not rules.infestation.threatened(id)
	return rules.sites.has(id) and int(rules.sites[id].clears) > 0


func current() -> String:
	return order[cursor] if cursor < order.size() else ""


func locked(id: String) -> bool:
	return area.has(id) and order.find(area[id]) > cursor


func refusal() -> String:
	return "Free %s first. See the world map for remaining objectives." % names.get(current(), "")


func remaining(state) -> Array[String]:
	var left: Array[String] = []
	for id in objectives.get(current(), []):
		if not done(state, id):
			left.append(id)
	return left


func advance(state, announce := true) -> void:
	while cursor < order.size() and remaining(state).is_empty():
		var freed: String = names[current()]
		cursor += 1
		if announce:
			var message := "%s is free." % freed
			if cursor < order.size():
				message += " %s unlocked." % names[current()]
			state.world_history.record(int(state.day_count), "shrine", message)
			state.daily_report.record_event(message)
			state.push_log(message, "success")


func track_id(state) -> String:
	var left := remaining(state)
	for id in left:
		if state.shrines.infestation.threatened(id):
			return id
	for id in left:
		if id != CAMP and id != OPENING:
			return id
	return CAMP if CAMP in left else ""


func waypoint(state, id: String) -> Vector3:
	if id == CAMP:
		return state.shrines.camp.point
	if id == cave_id:
		return state.world_node.cave_expedition.safe_exterior_arrival()
	return state.ground_for_overhaul(state.world_node.shrine_interact_position(id))


func overview(state) -> String:
	if order.is_empty():
		return ""
	if current().is_empty():
		return "Nameless’s influence cleared · %d/%d regions free" % [cursor, order.size()]
	var left := remaining(state)
	var total: int = objectives[current()].size()
	var line := "%s   ·   Nameless’s influence   ·   %d/%d remaining   ·   %d/%d regions free" % [names[current()], left.size(), total, cursor, order.size()]
	if cursor + 1 < order.size():
		line += "   ·   Locked: %s" % names[order[cursor + 1]]
	var tasks := PackedStringArray()
	if OPENING in left:
		tasks.append("Ash Horn")
	if CAMP in left:
		tasks.append("Liberate tainted camp")
	if cave_id in left:
		var cave: Node = state.world_node.cave_expedition
		tasks.append("Claim Painted Shrine" if cave.defeated_encounters.has(cave.SHRINE_BOSS_ID) else "Hollow Jaw guardian and Painted Shrine")
	var trials := 0
	for id in left:
		if state.shrines.infestation.threatened(id):
			tasks.append("Defeat shrine demon")
		elif state.shrines.sites.has(id):
			trials += 1
	if trials > 0:
		tasks.append("Shrine trials left: %d" % trials)
	return line + "\n" + "   ·   ".join(tasks)
