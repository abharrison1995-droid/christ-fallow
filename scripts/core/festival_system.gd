extends RefCounted
## Track D calendar, consecration, shared settlement safety, and persistent festival rewards.

const Data = preload("res://scripts/core/game_data.gd")
const Calendar = preload("res://scripts/core/daily_cycle.gd")
const Generations = preload("res://scripts/core/generations_system.gd")
const Perks = preload("res://scripts/core/perk_system.gd")

const CONSECRATION_LEVEL := 7
const CONSECRATION_FAITH := 60.0
const DEFENSE_RADIUS := 26.0
const BLESSING_RADIUS := 10.0
const BLESSING_INTERVAL := 12.0
const INTERACT_RADIUS := 6.0

const FESTIVALS := {
	"bones": {
		"date": 4, "name": "Gathering of the Bones", "reward": "Ancestor Favor",
		"rite": "We remember the fallen and carry their courage into the valley.",
		"color": Color(0.72, 0.86, 0.90), "faith": 14.0, "morale": 9.0, "bond": 5.0,
	},
	"harvest": {
		"date": 12, "name": "Harvest Festival", "reward": "Abundant Feast",
		"rite": "We share the gifts of field, herd, and hunt around one fire.",
		"color": Color(1.0, 0.70, 0.26), "faith": 5.0, "morale": 16.0, "bond": 10.0,
	},
	"winter": {
		"date": 16, "name": "Winter Mass", "reward": "Solstice Warmth",
		"rite": "Let the hearth hold through the longest night and bring us home.",
		"color": Color(1.0, 0.82, 0.58), "faith": 18.0, "morale": 13.0, "bond": 8.0,
	},
}


static func year_for(day: int) -> int:
	return floori(float(maxi(1, day) - 1) / Calendar.DAYS_PER_YEAR) + 1


static func festival_for(day: int) -> String:
	var date := posmod(day - 1, Calendar.DAYS_PER_YEAR) + 1
	for id: String in FESTIVALS:
		if FESTIVALS[id]["date"] == date:
			return id
	return ""


static func empty_state() -> Dictionary:
	return {"active_festival_id": "", "ceremony_completed": false, "active_buffs": {}, "last_festival_year": {}}


static func snapshot(state: Node) -> Dictionary:
	var day: int = Calendar.dawn_day(state.day_count, state.time_of_day)
	var saved: Dictionary = state.festival_state.duplicate(true)
	var id := festival_for(day)
	saved["active_festival_id"] = id
	saved["ceremony_completed"] = not id.is_empty() and int(saved["last_festival_year"].get(id, 0)) == year_for(day)
	for buff: String in saved["active_buffs"].keys():
		if int(saved["active_buffs"][buff]["until_day"]) <= day:
			saved["active_buffs"].erase(buff)
	return saved


static func validate(data: Dictionary, calendar_day: int, hour: float) -> bool:
	if data.size() != 4 or typeof(data.get("active_festival_id")) != TYPE_STRING \
			or typeof(data.get("ceremony_completed")) != TYPE_BOOL or typeof(data.get("active_buffs")) != TYPE_DICTIONARY \
			or typeof(data.get("last_festival_year")) != TYPE_DICTIONARY:
		return false
	var day := Calendar.dawn_day(calendar_day, hour)
	var year := year_for(day)
	var id: String = data["active_festival_id"]
	if id != festival_for(day):
		return false
	var records: Dictionary = data["last_festival_year"]
	for festival: Variant in records:
		if not FESTIVALS.has(festival) or not _whole_number(records[festival]):
			return false
		var recorded_year := int(records[festival])
		if recorded_year < 1 or recorded_year > year or _festival_date(festival, recorded_year) > day:
			return false
		records[festival] = recorded_year
	if data["ceremony_completed"] != (id != "" and int(records.get(id, 0)) == year):
		return false
	var buffs: Dictionary = data["active_buffs"]
	for festival: Variant in buffs:
		if not records.has(festival) or not buffs[festival] is Dictionary:
			return false
		var buff: Dictionary = buffs[festival]
		if buff.size() != 2 or not _whole_number(buff.get("until_day")) or typeof(buff.get("blessed")) != TYPE_BOOL:
			return false
		var until := int(buff["until_day"])
		if until <= day or until != _festival_date(festival, int(records[festival])) + _buff_duration(buff["blessed"]):
			return false
		buff["until_day"] = until
	return true


static func _whole_number(value: Variant) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value)) \
		and float(value) == floorf(float(value)) and float(value) <= 2147483647.0 and float(value) >= 0.0


static func _festival_date(id: String, year: int) -> int:
	return (year - 1) * Calendar.DAYS_PER_YEAR + int(FESTIVALS[id]["date"])


static func _buff_duration(blessed: bool) -> int:
	return 5 if blessed else 4


static func consecrated_shaman(state: Node) -> Node3D:
	for fid in [0, -3]:
		for unit in state.get_faction_units(fid, true):
			if unit.get("is_shaman") == true:
				return unit as Node3D
	return null


static func consecration_reason(state: Node, unit: Node) -> String:
	if not Generations.can_become_shaman(unit) or not state.can_assign_player_role(unit):
		return "Choose an available Elder of your tribe."
	if unit.get("is_shaman") == true:
		return "This Elder is your consecrated Shaman."
	if not state.game_active or state.is_paused or state.campaign_finished:
		return "Resume the campaign to consecrate an Elder."
	if consecrated_shaman(state) != null:
		return "Your tribe already has a consecrated Shaman."
	if not state.has_building(0, "SACRED_TOTEM", true):
		return "Complete a Sacred Totem to consecrate a Shaman."
	var faction: Dictionary = state.factions[0]
	# Job 29: while Faith is deferred, consecration keeps only its Tribe Level condition.
	if not Data.FAITH_ENABLED:
		if Perks.get_level(faction) < CONSECRATION_LEVEL:
			return "Requires Tribe Level %d." % CONSECRATION_LEVEL
	elif Perks.get_level(faction) < CONSECRATION_LEVEL or float(faction["resources"]["faith"]) < CONSECRATION_FAITH:
		return "Requires Tribe Level %d and %d Faith." % [CONSECRATION_LEVEL, int(CONSECRATION_FAITH)]
	return ""


static func consecrate(state: Node, unit: Node) -> bool:
	if not consecration_reason(state, unit).is_empty():
		return false
	# Cargo already collected belongs to the tribe when the Elder changes duties.
	if float(unit._carry_amount) > 0.0 and not str(unit._carry_type).is_empty():
		state.add_resource(0, unit._carry_type, unit._carry_amount)
	unit.is_shaman = true
	unit.set_role_and_class(GameData.Role.SHAMAN)
	unit._rebuild_visual()
	var summary := "Elder %s was consecrated as the tribe's Shaman." % str(unit.unit_name)
	unit.add_history("Consecrated as Shaman")
	state.world_history.record(state.day_count, "consecration", summary)
	state.daily_report.record_event(summary)
	state.push_log(summary, "success")
	state.festival_changed.emit()
	return true


static func hearth(state: Node) -> Node3D:
	var home: Vector3 = state.factions.get(0, {}).get("camp_position", Vector3.ZERO)
	for type in ["SACRED_TOTEM", "CAMPFIRE"]:
		var nearest: Node3D = null
		var best := 35.0 ** 2
		for b: Node3D in state.get_faction_buildings(0, type, true):
			var distance := home.distance_squared_to(b.global_position)
			if distance < best:
				nearest = b
				best = distance
		if nearest != null:
			return nearest
	return null


static func camp_center(state: Node) -> Vector3:
	var anchor := hearth(state)
	if anchor != null:
		return anchor.global_position
	return state.factions.get(0, {}).get("camp_position", Vector3.ZERO)


static func nearby_hostile(state: Node, center: Vector3, radius: float) -> Node3D:
	var nearest: Node3D = null
	var best := radius * radius
	for enemy: Node3D in state.spatial_index.query_units_in_radius(center, radius):
		if enemy.is_dead or enemy.is_wounded or enemy.is_out_of_commission() or not state.is_hostile(0, enemy.faction_id):
			continue
		var distance := enemy.global_position.distance_squared_to(center)
		if distance < best:
			nearest = enemy
			best = distance
	for animal: Node3D in state.spatial_index.query_wildlife_in_radius(center, radius):
		var distance := animal.global_position.distance_squared_to(center)
		if animal.is_raiding and not animal.is_dead and distance < best:
			nearest = animal
			best = distance
	return nearest


static func host(state: Node) -> Node3D:
	var shaman := consecrated_shaman(state)
	if _available_host(shaman):
		return shaman
	var leader: Node3D = state.get_faction_leader(0)
	if _available_host(leader):
		return leader
	var eldest: Node3D = null
	for unit: Node3D in state.get_faction_units(0, true):
		if _available_host(unit) and (eldest == null or unit.age_years > eldest.age_years):
			eldest = unit
	return eldest


static func _available_host(unit: Node3D) -> bool:
	return is_instance_valid(unit) and not unit.is_dead and not unit.is_wounded and not unit.is_out_of_commission() and not unit.is_child \
		and not unit.is_arena_combatant and not unit.airborne and not unit._mounted and not unit.has_meta("shrine_opponent")


static func score(state: Node, id: String, standard: float, blessed: float) -> float:
	var buffs: Dictionary = state.festival_state["active_buffs"]
	var buff: Dictionary = buffs.get(id, {})
	if buff.is_empty():
		return 0.0
	return blessed if buff["blessed"] == true else standard


static func complete_ceremony(state: Node, leader: Node3D) -> void:
	var id: String = state.festival_state["active_festival_id"]
	if id.is_empty() or state.festival_state["ceremony_completed"] == true:
		return
	var day := Calendar.dawn_day(state.day_count, state.time_of_day)
	var year := year_for(day)
	var spec: Dictionary = FESTIVALS[id]
	var blessed: bool = leader.get("is_shaman") == true
	state.festival_state["ceremony_completed"] = true
	state.festival_state["last_festival_year"][id] = year
	state.festival_state["active_buffs"][id] = {"until_day": day + _buff_duration(blessed), "blessed": blessed}
	var strength := 1.5 if blessed else 1.0
	state.add_resource(0, "faith", float(spec["faith"]) * strength, "BLESSING")
	var members: Array = state.get_faction_units(0, true)
	for unit: Node3D in members:
		unit.modify_morale(float(spec["morale"]) * strength)
		unit.social = minf(100.0, unit.social + float(spec["bond"]) * strength)
		if id == "harvest":
			unit.energy = 100.0
		var partner_id: int = unit.partner_id
		for kin_id: int in unit.children_ids:
			if id == "winter":
				state.social_system.modify_affinity(state, unit.unit_id, kin_id, float(spec["bond"]) * strength)
		if partner_id > unit.unit_id:
			state.social_system.modify_affinity(state, unit.unit_id, partner_id, float(spec["bond"]) * strength)
	if id == "harvest":
		state.is_exhausted = false
		state.hours_awake = 0.0
		var center := camp_center(state)
		for unit: Node3D in members:
			if unit.global_position.distance_squared_to(center) > DEFENSE_RADIUS ** 2:
				continue
			for neighbor: Node3D in state.spatial_index.query_units_in_radius(unit.global_position, 4.0):
				if neighbor.faction_id == 0 and neighbor.unit_id > unit.unit_id and neighbor.unit_id != unit.partner_id:
					state.social_system.modify_affinity(state, unit.unit_id, neighbor.unit_id, 5.0 * strength)
	var title := "Shaman " if blessed else ("Chieftain " if leader.is_leader else "Elder ")
	var tribe: Dictionary = state.factions.get(0, {})
	var entry := "Year %d — %s%s led the %s in %s. %s%s." % [
		year, title, leader.unit_name, spec["name"], tribe.get("name", "the valley"),
		"Shaman-Blessed " if blessed else "", spec["reward"],
	]
	state.world_history.record(day, "festival", entry)
	state.daily_report.record_event(entry)
	state.push_log(entry, "success")
	state.festival_changed.emit()


static func pulse_blessing(state: Node) -> void:
	var shaman := consecrated_shaman(state)
	if not _available_host(shaman):
		return
	var anchor := hearth(state)
	var at_hearth := anchor != null and shaman.global_position.distance_squared_to(anchor.global_position) <= BLESSING_RADIUS ** 2
	var fighting := nearby_hostile(state, shaman.global_position, 16.0) != null
	if not at_hearth and not fighting:
		return
	if at_hearth:
		state.add_resource(0, "faith", 0.8, "BLESSING")
	for unit: Node3D in state.spatial_index.query_units_in_radius(shaman.global_position, BLESSING_RADIUS):
		if unit.faction_id != 0 or unit.is_dead or unit.is_wounded or unit.is_out_of_commission() or unit.is_arena_combatant:
			continue
		if at_hearth or unit.role == GameData.Role.WARRIOR or unit.is_leader:
			unit.modify_morale(1.5)
			unit.heal(3.0 if fighting else 2.0)
			unit.energy = minf(100.0, unit.energy + 4.0)
			unit.recover_combat_stamina(5.0)
