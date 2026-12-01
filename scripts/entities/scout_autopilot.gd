extends RefCounted
## Flies a bonded scout to a point, around it once and home again.

const Farming = preload("res://scripts/core/farming_rules.gd")
const Flight = preload("res://scripts/entities/flight_controller.gd")
const GroundRiding = preload("res://scripts/entities/ground_riding.gd")
const MountedCombat = preload("res://scripts/entities/mounted_combat.gd")
const UnitCombatAI = preload("res://scripts/entities/unit_combat_ai.gd")

const OUTBOUND := "outbound"
const CIRCLING := "circling"
const RESTING := "resting"
const RETURNING := "returning"

const LAP_RADIUS := Farming.FLIGHT_SPEED * Farming.SCOUT_LAP_TIME / TAU
const LAP_ENTRY := 10.0
const TRAVEL_BAND := 4.0
const LAP_BAND := 1.0
const REST_RANGE := 200.0
const REST_STEP := 8.0
const SEARCH_INTERVAL := 1.0
const THREAT_RANGE := 12.0
const VOLLEY_INTERVAL := 2.0
const VOLLEY_RANGE := 60.0


## Why a bonded warrior cannot leave on a scout, or "".
static func refusal(rider) -> String:
	var animal: CharacterBody3D = rider._bonded_mount
	if not GroundRiding.available(rider):
		return "%s cannot scout now." % rider.unit_name
	if rider.riding_drill < Farming.RIDING_DRILL_TIME:
		return "%s has finished %d%% of Roost drill." % [rider.unit_name, floori(100.0 * rider.riding_drill / Farming.RIDING_DRILL_TIME)]
	if animal.missed_rations >= Farming.MISSED_RATION_LIMIT:
		return "%s's bird needs a feeding at its Roost." % rider.unit_name
	if animal.hp < animal.max_hp * Farming.SCOUT_RETREAT_HP:
		return "%s's bird is too hurt to scout." % rider.unit_name
	return ""


static func has_flyer(rider) -> bool:
	var animal: Variant = rider._bonded_mount
	return is_instance_valid(animal) and animal.flight != null


## Start a scout, or replace the one already under way. A resting bird finishes its rest first.
static func order(rider, target: Vector3, home: Vector3, lap: float = Farming.SCOUT_LAP_TIME) -> void:
	var animal: CharacterBody3D = rider._bonded_mount
	var phase: String = RESTING if rider.scout_task.get("phase") == RESTING else OUTBOUND
	rider.scout_task = {"target": target, "phase": phase, "lap": lap, "home": home}
	rider._scout_spot = Vector3.INF
	rider._scout_cd = 0.0
	rider.clear_combat_target()
	animal._drill_handler = null
	if animal.flight.phase == Flight.Phase.LANDING:
		animal.flight.cancel_landing()


static func home_point(animal: CharacterBody3D) -> Vector3:
	return animal.pen_position if animal.pen_position is Vector3 else animal.global_position


static func _home_spot(rider, animal: CharacterBody3D) -> Vector3:
	var spot := Flight.perch(animal)
	return spot if spot != Vector3.INF else rider.scout_task["home"]


static func _after_rest(task: Dictionary) -> String:
	return OUTBOUND if float(task["lap"]) > 0.0 else RETURNING


static func _turn_home(rider, animal: CharacterBody3D) -> void:
	var task: Dictionary = rider.scout_task
	if float(task["lap"]) <= 0.0 or animal.hp >= animal.max_hp * Farming.SCOUT_RETREAT_HP:
		return
	task["lap"] = 0.0
	if task["phase"] != RESTING:
		task["phase"] = RETURNING
	if rider.faction_id == 0:
		GameState.push_log("%s's bird is hurt and turns for home." % rider.unit_name, "warning")


## One AI tick on the ground. Returns true while the scout has something to do there.
static func think(rider, delta: float) -> bool:
	if not has_flyer(rider) or not GroundRiding.available(rider):
		rider.scout_task = {}
		return false
	var animal: CharacterBody3D = rider._bonded_mount
	var mounted: bool = animal.rider_unit_id == rider.unit_id
	if rider.scout_task.is_empty():
		if not mounted:
			return false
		order(rider, rider.global_position, home_point(animal), 0.0)
		rider.scout_task["phase"] = RETURNING
	var task: Dictionary = rider.scout_task
	_turn_home(rider, animal)
	if task["phase"] == RESTING and not mounted:
		task["phase"] = _after_rest(task)
	if task["phase"] == RETURNING and _flat(_home_spot(rider, animal) - animal.global_position).length() <= Farming.ROOST_RADIUS:
		finish(rider, animal)
		return true
	var threat: Node = rider._find_nearest_enemy_unit(THREAT_RANGE) if task["phase"] == RESTING else null
	if mounted:
		Flight.rest(animal, rider, delta)
	if is_instance_valid(threat):
		UnitCombatAI.engage_target(rider, threat)
	elif not mounted:
		_board(rider, animal)
	elif task["phase"] == RESTING:
		_stand(rider)
		if animal.flight_stamina >= 1.0:
			task["phase"] = _after_rest(task)
	else:
		_leave_ground(rider, animal, delta)
	return true


static func finish(rider, animal: CharacterBody3D) -> void:
	rider.scout_task = {}
	rider._scout_spot = Vector3.INF
	GroundRiding.dismount(rider, animal)
	if rider.faction_id == 0:
		GameState.push_log("%s is back at the Sky Roost." % rider.unit_name, "info")


static func _stand(rider) -> void:
	rider.velocity.x = 0.0
	rider.velocity.z = 0.0


static func _board(rider, animal: CharacterBody3D) -> void:
	if Flight.is_airborne(animal) or rider.global_position.distance_to(animal.global_position) > GroundRiding.APPROACH_RANGE:
		var spot: Vector3 = _home_spot(rider, animal) if Flight.is_airborne(animal) else animal.global_position
		rider._steer_toward(spot, rider.move_speed)
	else:
		GroundRiding.mount(rider, animal)


static func _leave_ground(rider, animal: CharacterBody3D, delta: float) -> void:
	var task: Dictionary = rider.scout_task
	if animal.flight_stamina < Farming.SCOUT_REST_STAMINA:
		task["phase"] = RESTING
		_stand(rider)
		return
	if animal.hp < animal.max_hp * Farming.FORCED_LANDING_HP:
		rider._steer_toward(_home_spot(rider, animal), rider.move_speed)
		return
	if Flight.takeoff_refusal(animal).is_empty():
		rider._scout_spot = Vector3.INF
		animal.flight.take_off(animal, rider)
		return
	rider._scout_cd -= delta
	if rider._scout_spot == Vector3.INF and rider._scout_cd <= 0.0:
		rider._scout_cd = SEARCH_INTERVAL
		rider._scout_spot = open_ground(animal, animal.global_position)
	if rider._scout_spot == Vector3.INF:
		_stand(rider)
	elif _flat(rider._scout_spot - animal.global_position).length() < 1.5:
		rider._scout_spot = Vector3.INF
		_stand(rider)
	else:
		rider._steer_toward(rider._scout_spot, rider.move_speed)


## Closest ground where this bird can both land and take off.
static func open_ground(animal: CharacterBody3D, from: Vector3) -> Vector3:
	var nav := GameState.get_overhaul_navigation()
	if nav == null or not nav.is_ready():
		return Vector3.INF
	var radius := Flight.body_radius(animal)
	var limit: float = GameState.valley_layout.unit_half_extent
	for ring in range(int(REST_RANGE / REST_STEP) + 1):
		var away := float(ring) * REST_STEP
		var count := maxi(1, ceili(TAU * away / (REST_STEP * 2.0)))
		for i in range(count):
			var angle := TAU * float(i) / float(count)
			var point := from + Vector3(cos(angle), 0.0, sin(angle)) * away
			if absf(point.x) > limit or absf(point.z) > limit or not Flight.ground_problem(point, radius).is_empty() \
					or Flight.in_hostile_camp(point, int(animal.owner_faction)):
				continue
			point = nav.ground(point)
			var crowded := false
			for building: Node3D in GameState.spatial_index.query_buildings_in_radius(point, Farming.TAKEOFF_BUILDING_CLEARANCE):
				crowded = crowded or not building.is_destroyed
			if not crowded:
				return point
	return Vector3.INF


## One simulation tick in the air.
static func fly(rider, animal: CharacterBody3D, delta: float) -> void:
	var flight: RefCounted = animal.flight
	var task: Dictionary = rider.scout_task
	_turn_home(rider, animal)
	if flight.forced():
		task["phase"] = RESTING
	if flight.forced() or flight.phase == Flight.Phase.LANDING:
		flight.step(animal, rider, Vector3.ZERO, 0.0, delta)
		return
	if task["phase"] == RESTING:
		task["phase"] = _after_rest(task)
	var at: Vector3 = rider.global_position
	if _needs_rest(rider, animal) and _land_to_rest(rider, animal, delta):
		flight.step(animal, rider, Vector3.ZERO, 0.0, delta)
		return
	var wanted := Vector3.ZERO
	var goal_height := Farming.SCOUT_TRAVEL_HEIGHT
	var band := TRAVEL_BAND
	match task["phase"]:
		OUTBOUND:
			wanted = _flat((task["target"] as Vector3) - at)
			if wanted.length() - LAP_RADIUS <= _descent_run(at):
				goal_height = Farming.SCOUT_LAP_HEIGHT
				band = LAP_BAND
			if wanted.length() <= LAP_RADIUS + LAP_ENTRY:
				task["phase"] = CIRCLING
		CIRCLING:
			var before := float(task["lap"])
			task["lap"] = maxf(0.0, before - delta)
			wanted = flight.orbit(at, task["target"], LAP_RADIUS)
			goal_height = Farming.SCOUT_LAP_HEIGHT
			band = LAP_BAND
			if ceili(before / VOLLEY_INTERVAL) != ceili(float(task["lap"]) / VOLLEY_INTERVAL):
				_take_volley(rider, animal)
			if float(task["lap"]) <= 0.0:
				task["phase"] = RETURNING
		_:
			var spot := _home_spot(rider, animal)
			wanted = _flat(spot - at)
			if wanted.length() - Flight.APPROACH_RANGE <= _descent_run(at):
				goal_height = Farming.SCOUT_LAP_HEIGHT
				band = LAP_BAND
			if flight.phase == Flight.Phase.CRUISE and wanted.length() <= Flight.APPROACH_RANGE:
				if Flight.perch(animal) == Vector3.INF:
					spot = Flight.nearest_landing(spot, int(animal.owner_faction))
				if spot != Vector3.INF:
					flight.landing = spot
					flight.phase = Flight.Phase.LANDING
	# A volley can kill the rider or down the bird.
	if rider.is_dead or animal.is_dead or not rider.airborne:
		return
	var off := Flight.height(at) - goal_height
	flight.step(animal, rider, wanted, -1.0 if off > band else (1.0 if off < -band else 0.0), delta)


static func _land_to_rest(rider, animal: CharacterBody3D, delta: float) -> bool:
	rider._scout_cd -= delta
	if rider._scout_cd > 0.0:
		return false
	rider._scout_cd = SEARCH_INTERVAL
	var spot := open_ground(animal, rider.global_position)
	if spot == Vector3.INF:
		return false
	rider.scout_task["phase"] = RESTING
	animal.flight.landing = spot
	animal.flight.phase = Flight.Phase.LANDING
	return true


## Ground covered while sinking from travel height to the height of the lap.
static func _descent_run(at: Vector3) -> float:
	return maxf(0.0, Flight.height(at) - Farming.SCOUT_LAP_HEIGHT) / Farming.FLIGHT_DESCENT * Farming.FLIGHT_SPEED + 8.0


static func _needs_rest(rider, animal: CharacterBody3D) -> bool:
	if animal.flight.phase != Flight.Phase.CRUISE or animal.flight_stamina > Farming.SCOUT_REST_STAMINA:
		return false
	if rider.scout_task["phase"] != RETURNING:
		return true
	var away := _flat(_home_spot(rider, animal) - rider.global_position).length()
	return animal.flight_stamina < Farming.flight_cost(animal.animal_type, away)


## A simplified colony has no live defenders, so its recorded shooters fire together.
static func _take_volley(rider, animal: CharacterBody3D) -> void:
	var simulation: RefCounted = GameState.colony_simulation
	if rider.faction_id != 0 or simulation == null:
		return
	for fid: int in simulation.colonies.keys():
		if not simulation.is_simplified(fid) or not GameState.is_hostile(0, fid) \
				or _flat((simulation.colonies[fid]["camp"] as Vector3) - rider.global_position).length() > VOLLEY_RANGE:
			continue
		for damage: float in simulation.scout_volley(GameState, fid, rider.global_position):
			if rider.is_dead or animal.is_dead:
				return
			if randf() < MountedCombat.SMALL_MOUNT_SHARE:
				animal.take_damage(damage, null, fid)
			else:
				rider.take_damage(damage, null, fid)


static func _flat(offset: Vector3) -> Vector3:
	return Vector3(offset.x, 0.0, offset.z)
