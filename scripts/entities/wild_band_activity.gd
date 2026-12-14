extends RefCounted
## Seeded, non-consuming activities for exterior ferals.

const DailyCycle = preload("res://scripts/core/daily_cycle.gd")
const NPCBrain = preload("res://scripts/entities/npc_brain.gd")
const UnitAIRoutines = preload("res://scripts/entities/unit_ai_routines.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const WildBands = preload("res://scripts/core/wild_bands.gd")
const GREETING_SECONDS := 0.55
const RANGE := 18.0
const CONVERSATION_TASKS := ["WORK_FORAGE", "RELAX_SIT", "RELAX_EAT", "RELAX_STRETCH"]
## Job 12 village clips: the speaker gesticulates, idlers lounge or keep watch, foragers squat at the patch.
const WORKDAY_IDLE := ["RELAX_SIT", "RELAX_LOUNGE", "RELAX_EAT", "RELAX_SCAN", "RELAX_STRETCH"]


static func hostile_target(state: Node, unit: Node, leader: Node3D) -> Node3D:
	if state.is_world_held() or state.is_raid_grace_active():
		return null
	var home: Vector3 = unit.hold_position
	var camp: Vector3 = state.valley_layout.camp_position(0)
	var target := unit._self_defense_target as Node3D
	if not is_instance_valid(target) or target.get("is_dead") == true or target.get("is_wounded") == true:
		target = leader
	if not is_instance_valid(target) or target.get("is_dead") == true or target.get("is_wounded") == true:
		return null
	var pos: Vector3 = unit.global_position
	if pos.distance_squared_to(camp) <= WildBands.HOME_AGGRESSION_CLEARANCE ** 2 \
			or target.global_position.distance_squared_to(camp) <= WildBands.HOME_AGGRESSION_CLEARANCE ** 2:
		return null
	if target.global_position.distance_squared_to(home) <= WildBands.DEFENCE_RADIUS ** 2:
		return target
	return null


## Job 34: an intruder inside this ring around a hostile band's home, but outside DEFENCE_RADIUS, is warned off
## with a war cry before the band attacks.
const WARNING_RADIUS := 32.0
const WARNING_SECONDS := 1.3
## One log line per band per approach, however many members cry.
const WARNING_LOG_MS := 20000

static var _band_warning_ms: Dictionary = {}


## The intruder a hostile member should warn off, or null. The same gates as hostile_target apply.
static func warning_target(state: Node, unit: Node, leader: Node3D) -> Node3D:
	if state.is_world_held() or state.is_raid_grace_active() or not is_instance_valid(leader) \
			or leader.get("is_dead") == true or leader.get("is_wounded") == true:
		return null
	var home: Vector3 = unit.hold_position
	var camp: Vector3 = state.valley_layout.camp_position(0)
	if unit.global_position.distance_squared_to(camp) <= WildBands.HOME_AGGRESSION_CLEARANCE ** 2 \
			or leader.global_position.distance_squared_to(camp) <= WildBands.HOME_AGGRESSION_CLEARANCE ** 2:
		return null
	var distance := leader.global_position.distance_to(home)
	return leader if distance > WildBands.DEFENCE_RADIUS and distance <= WARNING_RADIUS else null


## Stops, faces the intruder and gives one war cry per approach. The first member to cry logs the warning.
static func warn(state: Node, unit: Node, intruder: Node3D) -> void:
	stop(unit)
	unit._face_point(intruder.global_position)
	if unit._band_warned:
		return
	unit._band_warned = true
	unit.village_emote = "WAR_CRY"
	unit.village_emote_seconds = WARNING_SECONDS
	var band := str(unit.band_id)
	var now := Time.get_ticks_msec()
	if now - int(_band_warning_ms.get(band, -WARNING_LOG_MS)) >= WARNING_LOG_MS:
		_band_warning_ms[band] = now
		state.push_log("A hostile band warns you away from their camp. Come closer and they attack.", "warning")


static func greet(unit: Node, leader_pos: Vector3, distance: float, delta: float) -> bool:
	if distance > 14.0:
		unit._wild_greeted = false
		unit._wild_greeting_remaining = 0.0
	elif distance <= 8.5 and not unit._wild_greeted:
		unit._wild_greeted = true
		unit._wild_greeting_remaining = GREETING_SECONDS
	if float(unit._wild_greeting_remaining) <= 0.0:
		return false
	unit._wild_greeting_remaining = maxf(0.0, float(unit._wild_greeting_remaining) - delta)
	stop(unit)
	unit._face_point(leader_pos)
	return true


static func run(state: Node, unit: Node) -> void:
	if Time.get_ticks_msec() < int(unit._band_talk_until):
		# A takeover in sight: talk it over facing the new home, then walk there through the home pull below.
		stop(unit)
		unit.relax_activity = "RELAX_TALK"
		unit._face_point(unit.hold_position)
		return
	var pos: Vector3 = unit.global_position
	if unit.hold_position == Vector3.ZERO:
		unit.hold_position = pos
	var home: Vector3 = unit.hold_position
	var hour := _member_hour(state, unit)
	var pulse := floori(hour * 4.0)
	var task := _task(state, unit, hour)
	var peer: Node3D = null
	var chat_slot := floori(float(state.time_of_day) * 6.0)
	if task in CONVERSATION_TASKS:
		peer = _chat_partner(state, unit, chat_slot)
	if peer != null:
		var goes_first: bool = unit.unit_id < peer.unit_id
		task = "RELAX_GESTURE" if goes_first == (chat_slot % 2 == 0) else "RELAX_LISTEN"
	var task_key := "%s:%d" % [task, pulse]
	if task_key != unit._wild_task:
		unit._wild_task = task_key
		unit._wild_goal = _destination(state, unit, home, task, pulse)
	var goal: Vector3 = unit._wild_goal
	if peer != null:
		goal = peer.global_position.move_toward(pos, 1.65)
	if pos.distance_squared_to(home) > RANGE ** 2:
		goal = home
	if pos.distance_squared_to(goal) > 0.9 ** 2:
		unit.relax_activity = ""
		unit._steer_toward(goal, float(unit.move_speed) * 0.45)
		return
	stop(unit)
	if task == "WORK_FORAGE" and goal == home:
		task = "RELAX_STRETCH"
	elif task == "WORK_FORAGE" and posmod(int(unit.appearance_seed) + pulse, 2) == 1:
		task = "WORK_FORAGE_SQUAT"
	unit.relax_activity = task
	if peer != null:
		unit._face_point(peer.global_position)
	elif task in ["RELAX_SIT", "RELAX_LOUNGE"]:
		unit._face_point(home)
	elif task == "RELAX_SCAN" and pos.distance_squared_to(home) > 1.0:
		unit._face_point(pos + (pos - home))


static func _member_hour(state: Node, unit: Node) -> float:
	return fposmod(float(state.time_of_day) + (float(int(unit.appearance_seed) % 29) - 14.0) / 50.0, 24.0)


static func _task(state: Node, unit: Node, hour: float) -> String:
	var choice := posmod(hash(Vector3i(state.day_count, floori(hour * 4.0), unit.appearance_seed)), 12)
	var band := DailyCycle.band_for_hour(hour)
	if state.is_raining() and (band != DailyCycle.Band.NIGHT_WATCH or choice < 6):
		return "RAIN_SHELTER"
	if int(state.get_season_index()) == 3 and (hour < 8.0 or hour >= 19.0) and choice < 3:
		if GameData.LINEAGE_DATA[int(unit.lineage)].get("cold_hardy") != true or choice == 0:
			return "SHIVER"
	match band:
		DailyCycle.Band.NIGHT_WATCH:
			return "RELAX_SLEEP" if choice < 10 else "RELAX_SIT"
		DailyCycle.Band.MORNING_AWAKE:
			return "WORK_FORAGE" if choice < 10 else ("RELAX_STRETCH" if choice == 10 else "RELAX_SCAN")
		DailyCycle.Band.WORKDAY:
			if hour < 11.0 and choice < 8:
				return "WORK_FORAGE"
			return WORKDAY_IDLE[choice % WORKDAY_IDLE.size()]
		_:
			return "RELAX_SIT" if choice < 8 else ("RELAX_EAT" if choice < 10 else "RELAX_LOUNGE")


static func _chat_partner(state: Node, unit: Node, slot: int) -> Node3D:
	if str(unit.band_id).is_empty():
		return null
	var band: Dictionary = state.wild_bands.get(unit.band_id, {})
	var members: Array = band.get("members", [])
	for i in members.size():
		if int(members[i]["unit_id"]) != int(unit.unit_id):
			continue
		var partner := i ^ 1
		if partner >= members.size() or posmod(hash(Vector3i(state.day_count, slot, mini(i, partner))), 5) != 0:
			return null
		var peer: Node3D = state.wild_band_units.get(int(members[partner]["unit_id"]))
		if NPCBrain.can_converse(unit, peer) and not peer._band_engaged \
				and peer.feral_state != "wary" and _task(state, peer, _member_hour(state, peer)) in CONVERSATION_TASKS \
				and peer.global_position.distance_squared_to(unit.global_position) < 5.0 ** 2:
			return peer
		return null
	return null


static func _destination(state: Node, unit: Node, home: Vector3, task: String, pulse: int) -> Vector3:
	if task == "WORK_FORAGE":
		var bush: Node3D = UnitAIRoutines.find_nearest_resource_node(["BERRY_BUSH", "TREE"], home, 25.0, null, true)
		if is_instance_valid(bush):
			var reach := clampf(home.distance_to(bush.global_position) - 1.5, 0.0, 17.5)
			var point: Vector3 = state.ground_for_overhaul(home.move_toward(bush.global_position, reach))
			if state.valley_nav.can_traverse(home, point):
				return point
		return home
	var angle := TAU * float(posmod(int(unit.appearance_seed) * 31 + pulse * 7, 997)) / 997.0
	var radius := 3.0 if task in ["RELAX_SIT", "RELAX_LOUNGE"] else (7.0 if task in ["RELAX_SLEEP", "RELAX_SCAN"] else 5.0)
	var point: Vector3 = state.ground_for_overhaul(home + Vector3(cos(angle), 0.0, sin(angle)) * radius)
	if Placement.is_dry(state.valley_nav, point) and state.valley_nav.can_traverse(home, point):
		return point
	return home


static func stop(unit: Node) -> void:
	unit.velocity.x = 0.0
	unit.velocity.z = 0.0
	unit.relax_activity = ""
