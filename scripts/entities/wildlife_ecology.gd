extends RefCounted
## Phase O16 — The Living Wilderness:
## Skittish flight prey & stealth crouch/cover detection, passive grazing & retaliatory-only herbivores,
## grazing/resting animations, seasonal ecology (Spring/Summer/Autumn/Winter), and herd migration.

const PlayerGathering = preload("res://scripts/core/player_gathering.gd")

enum Season {
	SPRING,
	SUMMER,
	AUTUMN,
	WINTER,
}

const DAYS_PER_SEASON := 4
const SEASON_NAMES := ["Spring", "Summer", "Autumn", "Winter"]

const SKITTISH_PREY := ["DEER"]
const PASSIVE_GRAZERS := ["BOAR", "SLATEBACK_BOAR", "MAMMOTH", "TRICERATOPS", "WINTER_MAMMOTH_ALPHA", "WOOLLY_RHINOCEROS"]
const TERRITORIAL_PREDATORS := [
	"WOLF", "SABERTOOTH", "CAVE_BEAR", "REEDJAW",
	"EMBERCREST_RAPTOR", "SHADOW_STALKER", "MIRE_LEVIATHAN", "OCHRE_TERRORBIRD",
]

const SKITTISH_BASE_DETECT_RADIUS := 13.5
const CROUCH_DETECT_MULT := 0.42
const COVER_DETECT_MULT := 0.72
const SPRINT_DETECT_MULT := 1.35
const BEHIND_DETECT_MULT := 0.75
const CROUCH_SPEED_MULT := 0.58
const AMBUSH_DAMAGE_MULT := 1.35
const COVER_NODE_RADIUS := 3.6


static func season_index(day_count: int) -> int:
	return posmod(int((maxi(1, day_count) - 1) / DAYS_PER_SEASON), 4)


static func season_name(day_count: int) -> String:
	return SEASON_NAMES[season_index(day_count)]


static func seasonal_fish_yield_mult(day_count: int) -> float:
	match season_index(day_count):
		Season.SPRING: return 1.00 # Baseline spring thaw catch (matches Fish Weir base yield)
		Season.SUMMER: return 1.10
		Season.AUTUMN: return 1.15
		_: return 0.85 # Winter river ice / cold water


static func is_skittish_prey(animal_type: String) -> bool:
	return animal_type in SKITTISH_PREY


static func is_passive_grazer(animal_type: String) -> bool:
	return animal_type in PASSIVE_GRAZERS


static func is_territorial_predator(animal_type: String) -> bool:
	return animal_type in TERRITORIAL_PREDATORS


## Checks whether a hunter is concealed near dense foliage (trees/berry bushes).
static func is_in_cover(state: Node, pos: Vector3) -> bool:
	if state == null or not is_instance_valid(state.resources_container):
		return false
	var r2 := COVER_NODE_RADIUS * COVER_NODE_RADIUS
	for n in state.resources_container.get_children():
		if not is_instance_valid(n):
			continue
		var nt: String = str(n.get_meta("node_type", ""))
		# A felled player tree leaves only a stump, which hides nobody.
		if nt in ["BERRY_BUSH", "TREE"] or (nt == "PLAYER_TREE" and not PlayerGathering.is_felled(state, str(n.get_meta("player_node_id", "")))):
			var p: Vector3 = (n as Node3D).global_position
			var dx := p.x - pos.x
			var dz := p.z - pos.z
			if dx * dx + dz * dz <= r2:
				return true
	return false


## Computes effective detection radius of an animal toward a specific human based on stance, speed, cover, and facing.
static func detection_radius_for(state: Node, animal: Node3D, human: Node3D, base_radius: float) -> float:
	if not is_instance_valid(animal) or not is_instance_valid(human):
		return base_radius
	var r := base_radius
	var crouched: bool = human.get("is_crouching") == true
	var vel: Vector3 = human.get("velocity") if human.get("velocity") is Vector3 else Vector3.ZERO
	var hspeed: float = Vector2(vel.x, vel.z).length()
	if crouched:
		r *= CROUCH_DETECT_MULT
		if is_in_cover(state, human.global_position):
			r *= COVER_DETECT_MULT
	elif hspeed >= 5.8:
		r *= SPRINT_DETECT_MULT
	if state != null and state.get("weather_system") != null:
		r *= float(state.weather_system.get_stealth_detect_mult())

	# Animals are less alert to quiet approaches from behind their facing cone
	var to_human := human.global_position - animal.global_position
	to_human.y = 0.0
	if to_human.length_squared() > 0.01:
		var fwd := -animal.global_basis.z
		fwd.y = 0.0
		if fwd.length_squared() > 0.01 and fwd.normalized().dot(to_human.normalized()) < 0.1:
			r *= BEHIND_DETECT_MULT
	return r


## Evaluates whether wild skittish prey spooks from an approaching human (returns flee direction or Vector3.ZERO).
static func evaluate_skittish_spook(state: Node, animal: Node3D, delta: float) -> Vector3:
	if state == null or not is_instance_valid(animal):
		return Vector3.ZERO
	if int(animal.get("owner_faction")) >= 0 or animal.get("is_arena_opponent") == true:
		return Vector3.ZERO
	if not is_skittish_prey(str(animal.get("animal_type"))):
		return Vector3.ZERO

	var max_scan := SKITTISH_BASE_DETECT_RADIUS * SPRINT_DETECT_MULT
	var candidates: Array = []
	if state.spatial_index != null and state.spatial_index.is_populated():
		candidates = state.spatial_index.query_units_in_radius(animal.global_position, max_scan)
	elif is_instance_valid(state.units_container):
		candidates = state.units_container.get_children()

	var closest_threat: Node3D = null
	var closest_ratio := 999.0
	for u in candidates:
		if not is_instance_valid(u) or u.get("is_dead") == true or u.get("is_wounded") == true:
			continue
		var u3d := u as Node3D
		if u3d == null:
			continue
		var eff_r := detection_radius_for(state, animal, u3d, SKITTISH_BASE_DETECT_RADIUS)
		var dist := animal.global_position.distance_to(u3d.global_position)
		if dist <= eff_r:
			var ratio := dist / maxf(eff_r, 0.5)
			if ratio < closest_ratio:
				closest_ratio = ratio
				closest_threat = u3d

	if closest_threat != null:
		var vel: Vector3 = closest_threat.get("velocity") if closest_threat.get("velocity") is Vector3 else Vector3.ZERO
		var fast_approach := Vector2(vel.x, vel.z).length() >= 5.2
		var rate := 3.5 if (fast_approach or closest_ratio < 0.65) else 1.4
		animal.alert_level = clampf(float(animal.alert_level) + delta * rate, 0.0, 1.0)
		animal.ecology_state = "ALERT"
		if float(animal.alert_level) >= 1.0 or fast_approach or closest_ratio < 0.55:
			animal.alert_level = 1.0
			animal.ecology_state = "FLEE"
			var away := animal.global_position - closest_threat.global_position
			away.y = 0.0
			return away.normalized() if away.length_squared() > 0.01 else Vector3.FORWARD
	else:
		animal.alert_level = maxf(0.0, float(animal.alert_level) - delta * 0.6)
	return Vector3.ZERO


## Returns ambush bonus damage multiplier (1.35x) for an undetected stealth-crouch strike on wild fauna.
static func ambush_damage_multiplier(animal: Node, attacker: Node) -> float:
	if not is_instance_valid(animal) or not is_instance_valid(attacker):
		return 1.0
	if int(animal.get("owner_faction")) >= 0 or animal.get("is_arena_opponent") == true:
		return 1.0
	if attacker.get("is_crouching") != true:
		return 1.0
	if animal.get("_target_unit") == attacker or float(animal.get("_flee_timer")) > 0.0:
		return 1.0
	return AMBUSH_DAMAGE_MULT


## Deterministic seasonal migration pasture shift so wild herds move naturally across Crown Ridges seasons.
static func seasonal_migration_offset(animal_type: String, home_pos: Vector3, day_count: int) -> Vector3:
	if not (is_passive_grazer(animal_type) or is_skittish_prey(animal_type)):
		return Vector3.ZERO
	var s_idx := season_index(day_count)
	var base_ang: float = fmod(absf(home_pos.x * 0.13 + home_pos.z * 0.19), TAU)
	var angle: float = base_ang + float(s_idx) * (TAU * 0.25)
	var dist := 9.5 if animal_type in ["MAMMOTH", "TRICERATOPS", "WINTER_MAMMOTH_ALPHA", "WOOLLY_RHINOCEROS"] else 7.0
	return Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)


static func choose_idle_behavior(animal: Node, day_count: int) -> String:
	var atype: String = str(animal.get("animal_type"))
	if not (is_passive_grazer(atype) or is_skittish_prey(atype)):
		return "ROAM"
	var h := int(abs(animal.get_instance_id() + day_count * 7)) % 3
	if h == 0:
		return "REST"
	return "GRAZE"


## Applies subtle believable grazing head-dip or lowered resting posture to stationary wildlife pivots.
static func apply_ecology_pose(animal: Node, pivot: Node3D, anim_time: float, delta: float) -> void:
	if pivot == null or not is_instance_valid(animal):
		return
	var estate: String = str(animal.get("ecology_state"))
	if estate == "GRAZE":
		var dip := 11.0 + 4.0 * sin(anim_time * 2.4)
		pivot.rotation_degrees.x = lerpf(pivot.rotation_degrees.x, dip, minf(1.0, 6.0 * delta))
		pivot.position.y = lerpf(pivot.position.y, -0.04, minf(1.0, 6.0 * delta))
	elif estate == "REST":
		pivot.rotation_degrees.x = lerpf(pivot.rotation_degrees.x, 4.0, minf(1.0, 5.0 * delta))
		pivot.position.y = lerpf(pivot.position.y, -0.14, minf(1.0, 5.0 * delta))
	elif estate == "ALERT":
		pivot.rotation_degrees.x = lerpf(pivot.rotation_degrees.x, -8.0, minf(1.0, 8.0 * delta))
		pivot.position.y = lerpf(pivot.position.y, 0.02, minf(1.0, 8.0 * delta))
