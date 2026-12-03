extends RefCounted
## Kinematic flight for one flyer: takeoff, the height band, stamina, landing and the flight home.
## The rider's body leads while someone is in the saddle. A riderless flyer moves itself.

const Farming = preload("res://scripts/core/farming_rules.gd")
const OverhaulMotion = preload("res://scripts/core/overhaul_ground_motion.gd")
const Terrain = preload("res://scripts/core/overhaul_walkability.gd")

enum Phase { GROUNDED, TAKEOFF, CRUISE, LANDING }

const TIRED := "Out of stamina"
const HURT := "Mount badly hurt"
const DYING := "Mount dying"

const GROUND_OFFSET := 0.05
const LANDING_CLEARANCE := 3.0
const TOUCHDOWN_RANGE := 1.2
const APPROACH_RANGE := 30.0
const CIRCLE_RADIUS := 26.0
const SEARCH_INTERVAL := 1.0
const HOME_DELAY := 4.0
const LEVEL_RETURN := 1.0
const BANK_DEGREES := 34.0
const PITCH_DEGREES := 22.0
const NECK_DEGREES := {"AZHDARCHID": 44.0}
const CAMERA_ROLL_DEGREES := 8.0
const LOOK_AHEAD_SAMPLES := 5
const EDGE_TURN := 60.0
const PERCH_RADIUS := 6.8

var phase := Phase.GROUNDED
var cause := ""
var landing := Vector3.INF
var circle := Vector3.INF
var heading := 0.0
var speed := 0.0
var climb := 0.0
## -1 in a full left turn, 1 in a full right turn.
var bank := 0.0

var _beat := 0.0
var _flight_clip: StringName = &""
var _search_cd := 0.0
var _home_cd := HOME_DELAY
var _killer: Node
var _killer_faction := -1


static func is_flyer(animal: Node) -> bool:
	return is_instance_valid(animal) and animal.flight != null


static func is_airborne(animal: Node) -> bool:
	return is_instance_valid(animal) and animal.flight_state == "airborne"


## Height above the sampled ground.
static func height(point: Vector3) -> float:
	var nav := GameState.get_overhaul_navigation()
	return point.y - nav.ground(point).y if nav != null else point.y


## Foot fighters, wildlife and collisions ignore a rider this far above the ground.
static func out_of_reach(unit: Node3D) -> bool:
	return unit.airborne and height(unit.global_position) > Farming.FLIGHT_TARGET_HEIGHT


## Who a fighter may pick as a target. A thrower needs the flyer inside its 3D range.
static func may_target(attacker: Node3D, unit: Node3D) -> bool:
	if not unit.airborne or not out_of_reach(unit):
		return true
	return attacker.is_ranged_weapon and not attacker._is_warhorn_militia() \
		and attacker.global_position.distance_to(unit.global_position) <= float(attacker.attack_range)


static func in_hostile_camp(point: Vector3, faction: int) -> bool:
	for fid: int in GameState.factions:
		if fid == faction or not GameState.is_hostile(faction, fid):
			continue
		var data: Dictionary = GameState.factions[fid]
		if data.get("is_founded") != true or data.get("is_defeated") == true:
			continue
		var camp: Variant = data.get("camp_position")
		if camp is Vector3 and _flat(point - (camp as Vector3)).length() < Farming.LANDING_CAMP_RADIUS:
			return true
	return false


## "wet", "steep", "blocked" or "" for ground that a flyer can use.
static func ground_problem(point: Vector3, radius: float) -> String:
	var nav := GameState.get_overhaul_navigation()
	if nav == null or not nav.is_ready():
		return "blocked"
	var center: Vector3 = nav.ground(point)
	var limit := tan(deg_to_rad(OverhaulMotion.BUILD_SLOPE_DEGREES))
	for z in [-1.0, 0.0, 1.0]:
		for x in [-1.0, 0.0, 1.0]:
			var sample: Vector3 = nav.ground(center + Vector3(x, 0.0, z) * radius)
			var flags: int = nav.contact_flags(sample)
			if (flags & (Terrain.DEEP_WATER | Terrain.SHALLOWS | Terrain.LAVA)) != 0:
				return "wet"
			if (flags & Terrain.OUTSIDE) != 0:
				return "blocked"
			if absf(sample.y - center.y) > _flat(sample - center).length() * limit + 0.02:
				return "steep"
	if nav.is_cell_blocked(nav.world_to_cell(center)):
		return "blocked"
	return ""


static func body_radius(animal: Node3D) -> float:
	return maxf(1.5, animal.get_mount_shape().radius + 0.3)


static func takeoff_refusal(animal: Node3D) -> String:
	if animal.hp < animal.max_hp * Farming.FORCED_LANDING_HP:
		return "Too hurt to fly"
	if animal.flight_stamina <= 0.0:
		return "Too tired to fly"
	var at: Vector3 = animal.global_position
	match ground_problem(at, body_radius(animal)):
		"wet":
			return "Too wet to take off"
		"steep":
			return "Too steep to take off"
	for building: Node3D in GameState.spatial_index.query_buildings_in_radius(at, Farming.TAKEOFF_BUILDING_CLEARANCE):
		if not building.is_destroyed and building.is_constructed:
			return "Too close to a building"
	return ""


static func landing_refusal(animal: Node3D, point: Vector3, rider: Node3D) -> String:
	match ground_problem(point, body_radius(animal)):
		"wet":
			return "Too wet to land"
		"steep":
			return "Too steep to land"
		"blocked":
			return "No clear ground to land"
	if in_hostile_camp(point, int(animal.owner_faction)):
		return "Too close to a hostile camp"
	var nav := GameState.get_overhaul_navigation()
	if rider != null and nav != null and not rider.can_stand_at(nav.ground(point) + Vector3.UP * 0.22, animal.get_rid()):
		return "No clear ground to land"
	return ""


## Touchdown under the flyer, or at its stopping distance when that ground is clear as well.
func landing_point(animal: Node3D, rider: Node3D) -> Vector3:
	var ahead := rider.global_position + forward() * (speed * speed / (2.0 * Farming.MOUNT_ACCELERATION))
	var nav := GameState.get_overhaul_navigation()
	return nav.ground(ahead if landing_refusal(animal, ahead, rider).is_empty() else rider.global_position)


## Nearest dry walkable cell. Hostile camps only count when nothing else is in range.
static func nearest_landing(point: Vector3, faction: int, range_m: float = Farming.FORCED_LANDING_RANGE,
		avoid: Array = []) -> Vector3:
	var nav := GameState.get_overhaul_navigation()
	if nav == null or not nav.is_ready():
		return Vector3.INF
	var origin: Vector2i = nav.world_to_cell(point)
	var rings := ceili(range_m / Terrain.CELL_SIZE)
	var in_camp := Vector3.INF
	for ring in range(rings + 1):
		var best := Vector3.INF
		for cell: Vector2i in _ring(origin, ring):
			if (nav.terrain_flags(cell) & (OverhaulMotion.TERRAIN_HAZARDS | Terrain.SHALLOWS)) != 0 or nav.is_cell_blocked(cell):
				continue
			var spot: Vector3 = nav.cell_to_world(cell)
			if _flat(spot - point).length() > range_m or _covered(spot, avoid):
				continue
			if in_hostile_camp(spot, faction):
				if in_camp == Vector3.INF:
					in_camp = spot
			elif best == Vector3.INF or _flat(spot - point).length_squared() < _flat(best - point).length_squared():
				best = spot
		if best != Vector3.INF:
			return best
	return in_camp


## Where an airborne flyer comes back to earth when a save is restored.
static func safe_ground(point: Vector3, faction: int, avoid: Array) -> Vector3:
	var spot := nearest_landing(point, faction, Farming.FORCED_LANDING_RANGE, avoid)
	if spot == Vector3.INF:
		spot = nearest_landing(point, faction, 1600.0, avoid)
	return spot if spot != Vector3.INF else GameState.valley_layout.camp_position(0)


static func _covered(spot: Vector3, avoid: Array) -> bool:
	for footprint: Array in avoid:
		if _flat(spot - (footprint[0] as Vector3)).length() < float(footprint[1]):
			return true
	return false


static func _ring(origin: Vector2i, ring: int) -> Array[Vector2i]:
	if ring == 0:
		return [origin]
	var cells: Array[Vector2i] = []
	for i in range(-ring, ring + 1):
		cells.append(origin + Vector2i(i, -ring))
		cells.append(origin + Vector2i(i, ring))
		if absi(i) != ring:
			cells.append(origin + Vector2i(-ring, i))
			cells.append(origin + Vector2i(ring, i))
	return cells


func airborne() -> bool:
	return phase != Phase.GROUNDED


func forced() -> bool:
	return not cause.is_empty()


func forward() -> Vector3:
	return Vector3(-sin(heading), 0.0, -cos(heading))


func take_off(animal: CharacterBody3D, rider: CharacterBody3D) -> void:
	phase = Phase.TAKEOFF
	cause = ""
	landing = Vector3.INF
	circle = Vector3.INF
	speed = 0.0
	climb = 0.0
	bank = 0.0
	_search_cd = 0.0
	_beat = 0.0
	heading = (rider if rider != null else animal).rotation.y
	animal.flight_state = "airborne"
	animal._drill_handler = null
	animal._knockback_vel = Vector3.ZERO
	if rider != null:
		rider.airborne = true
		rider.velocity = Vector3.ZERO
		rider._knockback_vel = Vector3.ZERO
	SoundManager.play_sfx_3d("mount_takeoff", animal.global_position, 0.07, -5.0)


## Start a landing at valid ground. Returns the reason when there is none.
func request_landing(animal: CharacterBody3D, rider: CharacterBody3D) -> String:
	if phase == Phase.LANDING:
		return ""
	if phase == Phase.TAKEOFF and height(rider.global_position) < LANDING_CLEARANCE:
		return "Climbing"
	var reason := landing_refusal(animal, rider.global_position, rider)
	if not reason.is_empty():
		return reason
	landing = landing_point(animal, rider)
	circle = Vector3.INF
	phase = Phase.LANDING
	return ""


func cancel_landing() -> void:
	if phase == Phase.LANDING and not forced():
		phase = Phase.TAKEOFF
		landing = Vector3.INF


## A killing blow in the air leaves 1 HP and a steep landing (C6).
func start_dying(killer: Node, killer_faction: int) -> void:
	if cause != DYING:
		cause = DYING
		_search_cd = 0.0
		landing = Vector3.INF
	_killer = killer
	_killer_faction = killer_faction


## One simulation tick. `wanted` is the wanted direction and `lift` is 1 to climb and -1 to descend.
func step(animal: CharacterBody3D, rider: CharacterBody3D, wanted: Vector3, lift: float, delta: float) -> void:
	var nav := GameState.get_overhaul_navigation()
	if nav == null or not airborne() or delta <= 0.0:
		return
	var body: CharacterBody3D = rider if rider != null else animal
	_check_cause(animal, rider)
	if forced():
		_seek_landing(body, int(animal.owner_faction), delta)
	elif phase == Phase.LANDING and lift > 0.0:
		cancel_landing()
	wanted.y = 0.0
	var at := body.global_position
	var rules: Dictionary = Farming.FLIGHT[animal.animal_type]
	var climb_speed := float(rules["climb_speed"])
	var turn_rate := deg_to_rad(float(Farming.MOUNT_RULES[animal.animal_type]["turn_rate"]))
	var pace := Farming.FLIGHT_GLIDE_SPEED
	var gliding := true
	var settling := phase == Phase.LANDING and landing != Vector3.INF
	var to_landing := _flat(landing - at) if settling else Vector3.ZERO
	var held: bool = settling and rider != null and rider.is_player_controlled and not _ground_ready(landing)
	if settling:
		wanted = to_landing
		pace = Farming.FLIGHT_GLIDE_SPEED if held else minf(Farming.FLIGHT_GLIDE_SPEED, maxf(0.6, to_landing.length()))
	elif forced():
		wanted = _edge_course(at)
	elif not wanted.is_zero_approx():
		circle = Vector3.INF
		gliding = false
		pace = Farming.FLIGHT_SPEED
	elif circle != Vector3.INF:
		wanted = orbit(at, circle, CIRCLE_RADIUS)
	if phase == Phase.TAKEOFF:
		pace = minf(pace, climb_speed)
	var before := heading
	if wanted.length_squared() > 0.0025:
		var course := atan2(-wanted.x, -wanted.z)
		heading = wrapf(rotate_toward(heading, course, turn_rate * delta), -PI, PI)
		if settling:
			pace *= clampf(cos(angle_difference(heading, course)), 0.15, 1.0)
	var turned := clampf(angle_difference(before, heading) / (turn_rate * delta), -1.0, 1.0)
	bank = move_toward(bank, -turned, 3.0 * delta)
	speed = move_toward(speed, pace, Farming.MOUNT_ACCELERATION * delta)

	var next := at + forward() * speed * delta
	next.x = clampf(next.x, -GameState.valley_layout.unit_half_extent, GameState.valley_layout.unit_half_extent)
	next.z = clampf(next.z, -GameState.valley_layout.unit_half_extent, GameState.valley_layout.unit_half_extent)
	var ground_y: float = nav.ground(next).y
	var floor_y := ground_y + Farming.FLIGHT_MIN_HEIGHT
	if phase == Phase.TAKEOFF:
		climb = climb_speed
		next.y = maxf(at.y + climb * delta, ground_y + GROUND_OFFSET)
		if next.y >= floor_y:
			phase = Phase.CRUISE
	elif held and at.y < floor_y:
		climb = 0.0
		next.y = maxf(at.y, ground_y + LANDING_CLEARANCE)
	elif settling and not held:
		var fall := Farming.DYING_FLYER_DESCENT if cause == DYING else Farming.FORCED_LANDING_DESCENT
		var away := to_landing.length()
		var glide_height := away / Farming.FLIGHT_GLIDE_SPEED * fall
		climb = -fall if at.y - landing.y >= glide_height - 1.0 or forced() else 0.0
		next.y = at.y + climb * delta
		if away > TOUCHDOWN_RANGE:
			next.y = maxf(next.y, ground_y + LANDING_CLEARANCE)
		elif next.y <= ground_y + GROUND_OFFSET:
			_touch_down(animal, rider, nav.ground(next))
			return
	else:
		climb = _level_rate(nav, next, floor_y, lift, climb_speed, delta)
		next.y = maxf(at.y + climb * delta, floor_y)
	_spend(animal, rider, rules, gliding, delta)
	body.velocity = (next - at) / delta
	body.global_position = next
	body.rotation.y = heading
	if rider != null:
		GameState.spatial_index.update_unit(rider)
	else:
		GameState.spatial_index.update_wildlife(animal)


## Climb, descend or follow the ground while staying 12 to 50 m above it.
func _level_rate(nav: RefCounted, at: Vector3, floor_y: float, lift: float, climb_speed: float, delta: float) -> float:
	var ceiling := floor_y + Farming.FLIGHT_MAX_HEIGHT - Farming.FLIGHT_MIN_HEIGHT
	var rate := 0.0
	if lift > 0.0:
		rate = minf(climb_speed, maxf(0.0, (ceiling - at.y) / delta))
	elif lift < 0.0:
		rate = maxf(-Farming.FLIGHT_DESCENT, minf(0.0, (floor_y - at.y) / delta))
	if at.y > ceiling:
		rate = minf(rate, maxf(-(at.y - ceiling) * LEVEL_RETURN - Farming.FLIGHT_DESCENT, (ceiling - at.y) / delta))
	# Rise early enough to clear the ground ahead.
	var course := forward() * maxf(speed, Farming.FLIGHT_GLIDE_SPEED)
	for i in range(1, LOOK_AHEAD_SAMPLES + 1):
		var seconds := Farming.FLIGHT_LOOK_AHEAD * float(i) / float(LOOK_AHEAD_SAMPLES)
		var needed: float = nav.ground(at + course * seconds).y + Farming.FLIGHT_MIN_HEIGHT - at.y
		rate = maxf(rate, needed / seconds) if needed > 0.0 else rate
	return rate


func _spend(animal: CharacterBody3D, rider: CharacterBody3D, rules: Dictionary, gliding: bool, delta: float) -> void:
	var rate := float(rules["glide_drain"]) if gliding else 1.0
	if climb > 0.5:
		rate = Farming.FLIGHT_CLIMB_DRAIN
	animal.flight_stamina = maxf(0.0, animal.flight_stamina - rate * delta / Farming.flight_time(animal.animal_type, _is_chieftain(rider)))


static func rest(animal: CharacterBody3D, rider: CharacterBody3D, delta: float) -> void:
	animal.flight_stamina = minf(1.0, animal.flight_stamina
		+ Farming.FLIGHT_RECOVERY * delta / Farming.flight_time(animal.animal_type, _is_chieftain(rider)))


static func _is_chieftain(rider: Node) -> bool:
	return rider != null and rider.is_leader == true


## A riderless flyer ignores its wounds, so a hurt bird can still return to the Roost.
func _check_cause(animal: CharacterBody3D, rider: CharacterBody3D) -> void:
	if cause == DYING or (phase == Phase.LANDING and not forced()):
		return
	if animal.flight_stamina <= 0.0:
		cause = TIRED
	elif rider != null and animal.hp < animal.max_hp * Farming.FORCED_LANDING_HP:
		cause = HURT


func _seek_landing(body: Node3D, faction: int, delta: float) -> void:
	_search_cd -= delta
	if landing != Vector3.INF and phase == Phase.LANDING:
		if _search_cd > 0.0:
			return
		var nav := GameState.get_overhaul_navigation()
		_search_cd = SEARCH_INTERVAL
		if not nav.is_cell_blocked(nav.world_to_cell(landing)):
			return
	if _search_cd > 0.0:
		return
	_search_cd = SEARCH_INTERVAL
	circle = Vector3.INF
	landing = nearest_landing(body.global_position, faction)
	if landing != Vector3.INF:
		phase = Phase.LANDING
	elif phase == Phase.LANDING:
		phase = Phase.TAKEOFF


## Hold a glide over water, and turn back from the map edge so the glide always ends.
func _edge_course(at: Vector3) -> Vector3:
	var extent: float = GameState.valley_layout.unit_half_extent - EDGE_TURN
	if absf(at.x) > extent or absf(at.z) > extent:
		return _flat(GameState.valley_layout.camp_position(0) - at)
	return Vector3.ZERO


## Course that joins and holds a circle, turning the way the flyer already faces.
func orbit(at: Vector3, center: Vector3, radius: float) -> Vector3:
	var out := _flat(at - center)
	if out.length_squared() < 0.01:
		out = -forward()
	var radial := out.normalized()
	var tangent := Vector3(radial.z, 0.0, -radial.x)
	if tangent.dot(forward()) < 0.0:
		tangent = -tangent
	return tangent + radial * clampf((radius - out.length()) / radius, -1.0, 1.0) * 1.5


static func _ground_ready(point: Vector3) -> bool:
	var world := GameState.world_node
	return not is_instance_valid(world) or world.landing_ready(point)


func _touch_down(animal: CharacterBody3D, rider: CharacterBody3D, ground: Vector3) -> void:
	var dying := cause == DYING
	settle(animal, rider, ground)
	SoundManager.play_sfx_3d("mount_land", animal.global_position, 0.07, -5.0)
	if dying:
		animal.hp = 0.0
		animal._die(_killer if is_instance_valid(_killer) else null, _killer_faction)
	elif rider != null and rider.is_wounded:
		rider.dismount_bonded_mount()


## Put the flyer and its rider on the ground.
func settle(animal: CharacterBody3D, rider: CharacterBody3D, ground: Vector3) -> void:
	phase = Phase.GROUNDED
	cause = ""
	landing = Vector3.INF
	circle = Vector3.INF
	speed = 0.0
	climb = 0.0
	bank = 0.0
	_home_cd = HOME_DELAY
	animal.flight_state = "grounded"
	animal.global_position = ground + Vector3.UP * GROUND_OFFSET
	animal.velocity = Vector3.ZERO
	animal._animal_pivot.position = Vector3.ZERO
	animal._animal_pivot.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	GameState.spatial_index.update_wildlife(animal)
	if rider != null:
		rider.airborne = false
		rider.global_position = animal.global_position
		rider.velocity = Vector3.ZERO
		if rider._mount_steering != null:
			rider._mount_steering.heading = heading
			rider._mount_steering.stop()
		GameState.spatial_index.update_unit(rider)


## A rider who dies in the air is laid on the nearest dry ground below.
static func drop_body(rider: CharacterBody3D) -> void:
	rider.airborne = false
	rider.velocity = Vector3.ZERO
	var spot := safe_ground(rider.global_position, int(rider.faction_id), [])
	if spot != Vector3.INF:
		rider.global_position = spot
		GameState.spatial_index.update_unit(rider)


## Riderless flight, and the flight home of an NPC rider without an order.
func fly_home(animal: CharacterBody3D, rider: CharacterBody3D, delta: float) -> void:
	var body: CharacterBody3D = rider if rider != null else animal
	var wanted := Vector3.ZERO
	if not forced() and phase != Phase.LANDING:
		var spot := perch(animal)
		if spot == Vector3.INF:
			spot = nearest_landing(body.global_position, int(animal.owner_faction))
		wanted = _flat(spot - body.global_position) if spot != Vector3.INF else Vector3.ZERO
		if phase == Phase.CRUISE and spot != Vector3.INF and wanted.length() <= APPROACH_RANGE:
			landing = spot
			phase = Phase.LANDING
	step(animal, rider, wanted, 0.0, delta)


## One tick of a tamed flyer with nobody in the saddle.
func riderless_tick(animal: CharacterBody3D, delta: float) -> void:
	if airborne():
		fly_home(animal, null, delta)
		return
	_home_cd -= delta
	if _home_cd > 0.0:
		return
	_home_cd = 1.0
	if is_instance_valid(animal._drill_handler) or animal.maturity_remaining > 0.0:
		return
	var spot := perch(animal)
	if spot == Vector3.INF:
		return
	var away := _flat(spot - animal.global_position).length()
	if away <= Farming.ROOST_RADIUS * 0.35 or animal.global_position.distance_to(animal.home_pos) <= Farming.ROOST_RADIUS:
		return
	var trip := away / Farming.FLIGHT_SPEED / Farming.flight_time(animal.animal_type, false) * Farming.FLIGHT_CLIMB_DRAIN + 0.05
	if animal.flight_stamina >= minf(1.0, trip):
		take_off(animal, null)


## The flyer's own place beside its Roost.
static func perch(animal: CharacterBody3D) -> Vector3:
	var roost: Variant = animal._pen
	if not is_instance_valid(roost) or roost.is_destroyed or not roost.is_constructed:
		return Vector3.INF
	var index := 0
	for other: Node in roost.get_herd():
		if other.livestock_id < animal.livestock_id:
			index += 1
	var nav := GameState.get_overhaul_navigation()
	for turn in range(8):
		var angle: float = roost.global_rotation.y + TAU * (float(index) + 0.5) / float(Farming.ROOST_CAPACITY) + TAU * float(turn) / 8.0
		var spot: Vector3 = roost.global_position + Vector3(sin(angle), 0.0, cos(angle)) * PERCH_RADIUS
		spot = nav.ground(spot)
		if (nav.contact_flags(spot) & (OverhaulMotion.TERRAIN_HAZARDS | Terrain.SHALLOWS)) == 0 \
				and not nav.is_cell_blocked(nav.world_to_cell(spot)):
			return spot
	return nav.ground(roost.global_position + Vector3(sin(0.8), 0.0, cos(0.8)) * PERCH_RADIUS)


## Wings, neck, bank and pitch of the visible body. It tilts about the seat, so the rider stays in the saddle.
func pose(animal: CharacterBody3D, delta: float) -> void:
	var pivot: Node3D = animal._animal_pivot
	var aloft := airborne()
	for node: Node3D in animal._flight_wings:
		node.visible = aloft
	for node: Node3D in animal._folded_wings:
		node.visible = not aloft
	if animal._flight_neck != null:
		var stretch := float(NECK_DEGREES.get(animal.animal_type, 0.0)) if aloft else 0.0
		animal._flight_neck.rotation_degrees.x = move_toward(animal._flight_neck.rotation_degrees.x, stretch, 40.0 * delta)
	if not aloft:
		_flight_clip = &""
		return
	var calm := _calm()
	var effort := 1.0 if phase == Phase.TAKEOFF or climb > 0.5 else (0.55 if speed > Farming.FLIGHT_GLIDE_SPEED + 0.5 else 0.0)
	var beat_step := delta * lerpf(2.6, 6.2, effort)
	if effort > 0.2 and fposmod(PI * 0.5 - _beat, TAU) < beat_step:
		# Start the whoosh at the top of the stroke. Gliding stays quiet.
		SoundManager.play_sfx_3d("mount_wing_flap", animal.global_position, 0.06, lerpf(-13.0, -6.0, effort))
	_beat = wrapf(_beat + beat_step, 0.0, TAU)
	var flap := sin(_beat) * (30.0 * effort) if effort > 0.0 else 3.0 * sin(_beat)
	for node: Node3D in animal._flight_wings:
		node.rotation_degrees.z = signf(node.position.x) * (8.0 + flap)
	if animal._bite_player != null:
		var clip := &"Glide"
		if phase == Phase.TAKEOFF and animal._bite_player.has_animation(&"TakeOff"):
			clip = &"TakeOff"
		elif phase == Phase.LANDING and animal._bite_player.has_animation(&"Land"):
			clip = &"Land"
		elif effort > 0.2 and animal._bite_player.has_animation(&"Flap"):
			clip = &"Flap"
		elif absf(bank) > 0.25 and animal._bite_player.has_animation(&"Bank"):
			clip = &"Bank"
		if animal._bite_player.has_animation(clip) and _flight_clip != clip:
			var blend := 0.14 if animal._bite_player.is_playing() and delta > 0.0 else 0.0
			animal._bite_player.play(clip, blend)
			_flight_clip = clip
		animal._bite_player.speed_scale = lerpf(0.85, 1.35, effort) if clip == &"Flap" else 1.0
		if animal._bite_player.is_playing():
			animal._bite_player.advance(delta)
	pivot.rotation_degrees = Vector3(clampf(climb / 12.0, -1.0, 1.0) * -PITCH_DEGREES, 180.0, bank * BANK_DEGREES)
	var sway := 0.0 if calm else sin(_beat + PI) * 0.10 * effort
	var seat := pivot.get_node_or_null("Seat") as Node3D
	pivot.position = Vector3.UP * sway
	if seat != null:
		pivot.position += Vector3(-seat.position.x, seat.position.y, -seat.position.z) * pivot.scale - pivot.basis * seat.position
	elif animal.mount_profile.has("seat"):
		var s: Vector3 = animal.mount_profile["seat"]
		var seat_local := Vector3(-s.x, s.y, -s.z)
		pivot.position += s * pivot.scale - pivot.basis * seat_local


static func _calm() -> bool:
	return Preferences.get_value("reduced_motion") == true


func camera_roll() -> float:
	return 0.0 if _calm() else -bank * deg_to_rad(CAMERA_ROLL_DEGREES)


static func _flat(offset: Vector3) -> Vector3:
	return Vector3(offset.x, 0.0, offset.z)
