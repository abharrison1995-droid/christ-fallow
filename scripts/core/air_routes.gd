extends RefCounted
## Straight-line flight for a travelling scout on a bird, in detail and off camera.

const Farming = preload("res://scripts/core/farming_rules.gd")

const AUTOPILOT := "res://scripts/entities/scout_autopilot.gd"
const FLIGHT := "res://scripts/entities/flight_controller.gd"


static func route(origin: Vector3, destination: Vector3) -> Dictionary:
	var line := [[origin.x, origin.z], [destination.x, destination.z]]
	return {"route": line, "route_len": Vector2(origin.x - destination.x, origin.z - destination.z).length(), "req_id": -1}


static func begin(state: Node, groups: RefCounted, g: Dictionary) -> void:
	g["air_route"] = true
	g["air_lap"] = Farming.SCOUT_LAP_TIME
	g["air_rest"] = 0.0
	g["speed"] = Farming.FLIGHT_SPEED
	if g["state"] == "live":
		var rider: Node = groups._unit(state, int(g["live_ids"][0]))
		load(AUTOPILOT).order(rider, g["target_pos"], g["origin_pos"])


static func step(state: Node, groups: RefCounted, g: Dictionary, dt: float, sources: Array[Vector3]) -> void:
	if g["state"] == "abstract":
		_advance(state, groups, g, dt)
		if g["finished"] != true and groups._near(groups.position_of(g), sources, groups.DETAIL_ENTER_M):
			groups.materialize(state, g)
		return
	groups._drop_lost_members(state, g)
	if (g["live_ids"] as Array).is_empty():
		groups._finish(state, g)
		return
	var rider: CharacterBody3D = groups._unit(state, int(g["live_ids"][0]))
	if not is_instance_valid(rider._bonded_mount) or rider._bonded_mount.flight == null:
		_walk_home(state, groups, g, rider)
		return
	if rider.scout_task.is_empty():
		groups._disband(state, g)
		return
	if g["leg"] == "out" and float(rider.scout_task["lap"]) <= 0.0:
		turn_home(g, rider.global_position)
	g["progress_m"] = groups._project_live_progress(state, g)
	rider.travel_target = rider.global_position
	if not groups._near(rider.global_position, sources, groups.DETAIL_EXIT_M):
		groups.dematerialize(state, g)


static func turn_home(g: Dictionary, from: Vector3) -> void:
	var back := route(from, g["origin_pos"])
	g["leg"] = "back"
	g["air_lap"] = 0.0
	g["route"] = back["route"]
	g["route_len"] = back["route_len"]
	g["progress_m"] = 0.0


## A scout whose bird is gone finishes the trip on foot.
static func _walk_home(state: Node, groups: RefCounted, g: Dictionary, rider: Node3D) -> void:
	rider.scout_task = {}
	g["air_route"] = false
	g.erase("air_lap")
	g.erase("air_rest")
	g["leg"] = "back"
	var nav = state.get_overhaul_navigation()
	var back: Dictionary = groups._build_route(state, rider.global_position, g["origin_pos"])
	g["route"] = back["route"]
	g["route_len"] = back["route_len"]
	g["route_req_id"] = back["req_id"]
	g["route_revision"] = int(nav.revision) if nav != null else -1
	g["progress_m"] = 0.0
	g["speed"] = groups._compute_speed(state, g)
	groups._assign_live_targets(state, g, true)


static func _advance(state: Node, groups: RefCounted, g: Dictionary, dt: float) -> void:
	var mount: Dictionary = g["members"][0]["mount"]
	var species: String = mount["animal_type"]
	var endurance := Farming.flight_time(species, false)
	var left := dt
	while left > 0.00001:
		var stamina := float(mount.get("flight_stamina", 1.0))
		if float(g["air_rest"]) > 0.0:
			var rested := minf(left, float(g["air_rest"]))
			g["air_rest"] = maxf(0.0, float(g["air_rest"]) - rested)
			mount["flight_stamina"] = minf(1.0, stamina + Farming.FLIGHT_RECOVERY * rested / endurance)
			left -= rested
			continue
		var remaining := maxf(0.0, float(g["route_len"]) - float(g["progress_m"]))
		if remaining <= 0.01:
			if g["leg"] == "back":
				groups._disband(state, g)
				return
			if float(g["air_lap"]) <= 0.0:
				turn_home(g, g["target_pos"])
				continue
		var rest_at := Farming.SCOUT_REST_STAMINA
		if g["leg"] == "back":
			rest_at = minf(rest_at, Farming.flight_cost(species, remaining))
		if stamina < rest_at:
			g["air_rest"] = maxf(0.01, (1.0 - stamina) * endurance / Farming.FLIGHT_RECOVERY)
			continue
		var span := minf(left, maxf(0.1, (stamina - rest_at) * endurance))
		if remaining > 0.01:
			span = minf(span, remaining / Farming.FLIGHT_SPEED)
			g["progress_m"] = minf(float(g["route_len"]), float(g["progress_m"]) + Farming.FLIGHT_SPEED * span)
		else:
			span = minf(span, float(g["air_lap"]))
			g["air_lap"] = maxf(0.0, float(g["air_lap"]) - span)
		mount["flight_stamina"] = maxf(0.0, stamina - span / endurance)
		left -= span


## Give a recorded scout its bird back, in the air unless the pair were resting.
static func place(state: Node, groups: RefCounted, g: Dictionary, rider: CharacterBody3D, animal: CharacterBody3D) -> void:
	var flight: Script = load(FLIGHT)
	var autopilot: Script = load(AUTOPILOT)
	var resting := float(g["air_rest"]) > 0.0
	var at: Vector3 = state.ground_for_overhaul(groups.position_of(g))
	if resting:
		at = flight.safe_ground(at, int(rider.faction_id), [])
	rider.global_position = at
	animal.global_position = at
	load("res://scripts/entities/ground_riding.gd").mount(rider, animal)
	var lap := float(g["air_lap"])
	autopilot.order(rider, g["target_pos"], g["origin_pos"], lap)
	rider.scout_task["phase"] = autopilot.RESTING if resting else (autopilot.RETURNING if lap <= 0.0 else autopilot.OUTBOUND)
	if resting:
		return
	var goal: Vector3 = g["target_pos"] if lap > 0.0 else g["origin_pos"]
	var course := Vector3(goal.x - at.x, 0.0, goal.z - at.z)
	if course.length_squared() > 1.0:
		rider.rotation.y = atan2(-course.x, -course.z)
	animal.flight.take_off(animal, rider)
	animal.flight.phase = flight.Phase.CRUISE
	animal.flight.speed = Farming.FLIGHT_SPEED
	var low: bool = course.length() <= autopilot.LAP_RADIUS * 2.0
	rider.global_position.y += Farming.SCOUT_LAP_HEIGHT if low else Farming.SCOUT_TRAVEL_HEIGHT
	animal.sync_ridden_transform(rider, Vector3.ZERO, 0.0)
	state.spatial_index.update_unit(rider)


## Keep the flight's progress when a live scout becomes a record.
static func record(g: Dictionary, rider: CharacterBody3D) -> void:
	var task: Dictionary = rider.scout_task
	var animal: CharacterBody3D = rider._bonded_mount
	g["air_lap"] = float(task.get("lap", 0.0))
	g["air_rest"] = 0.0
	if task.get("phase") == load(AUTOPILOT).RESTING:
		g["air_rest"] = (1.0 - animal.flight_stamina) * Farming.flight_time(animal.animal_type, false) / Farming.FLIGHT_RECOVERY
	if g["leg"] == "out" and float(g["air_lap"]) <= 0.0:
		turn_home(g, rider.global_position)
