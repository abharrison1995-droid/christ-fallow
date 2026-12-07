extends RefCounted
## Turn and acceleration limits for a ridden ground mount, with wedge slots for mounted squads.

const Farming = preload("res://scripts/core/farming_rules.gd")

const WEDGE_SPACING := 3.5
const LARGE_WEDGE_MARGIN := 1.5
const FOLLOW_TRAIL := 8.0
const FOLLOW_ARRIVAL := 1.2
const CHARGE_OVERRUN := 12.0
const CHARGE_COMMIT_RANGE := 4.0
const CHARGE_ARRIVAL := 2.5
const CHARGE_COMMIT_SECONDS := 4.0
## Share of the wanted speed a mount keeps while it turns away from its heading.
const TURNING_SPEED := 0.2
const WAYPOINT_REACH := 1.6
const AIM_DOT := 0.5
const FOOT_RADIUS := 0.45
const PASS_RANGE := 6.0
const TRAMPLE_INTERVAL := 0.5
## Bodies behind the rider become solid again this long after the last pass that named them.
const PASS_HOLD_TICKS := 8
## A rider held up this long by people on foot squeezes past them.
const SQUEEZE_SECONDS := 0.6
## How far past its own capsule a held-up rider looks for the people in its way.
const SQUEEZE_REACH := 1.0

var heading := 0.0
var charge_target: Node3D
var charge_goal := Vector3.INF
var galloping := false
var gallop_until := -1
var horn_ready := 0
var _trampled: Dictionary = {}
var _charge_until := 0
var _speed := 0.0
var _desired := Vector3.ZERO
var _face := NAN
## People and animals this rider rides through, as a set.
var passing: Dictionary = {}
var _pass_frame := -1
var _settle_until := 0
var _pass_scan_until := 0
var _approach_goal := Vector3.INF
var _approach_from_pos := Vector3.INF
var _approach_target_pos := Vector3.INF
var _approach_until := 0
var _held_for := 0.0


func _init(rider: Node3D) -> void:
	heading = rider.rotation.y


func forward() -> Vector3:
	return Vector3(-sin(heading), 0.0, -cos(heading))


## Expose the last wanted velocity, so ticks without an AI decision keep the current course.
## The ground mover may turn the course around a tree or rock or slide it along a wall. The mount keeps the speed
## that move left it, not only the part still along its heading: a steady sideways correction would otherwise cut
## the speed on every tick until the mount stood still. Only a course turned back past square stops it.
func begin(rider: CharacterBody3D) -> void:
	var moved := Vector3(rider.velocity.x, 0.0, rider.velocity.z)
	_speed = moved.length() if moved.dot(forward()) > 0.0 else 0.0
	rider.velocity.x = _desired.x
	rider.velocity.z = _desired.z


func finish(rider: CharacterBody3D, species: String, delta: float) -> void:
	_desired = Vector3(rider.velocity.x, 0.0, rider.velocity.z)
	if _desired.length_squared() > 0.0025:
		_face = NAN
	elif not is_equal_approx(rider.rotation.y, heading):
		_face = rider.rotation.y
	_advance(rider, _desired, species, delta)
	rider.rotation.y = heading
	if not passing.is_empty():
		_settle_passing(rider)


## The chieftain picks a velocity on every tick. First person keeps the view separate from the course.
func drive(rider: CharacterBody3D, wanted: Vector3, species: String, delta: float) -> void:
	_speed = maxf(0.0, rider.velocity.dot(forward()))
	_face = NAN
	_advance(rider, wanted, species, delta)
	if not passing.is_empty():
		_settle_passing(rider)


## Each victim is run over at most once per interval.
func may_trample(victim: Node3D) -> bool:
	var now := Engine.get_physics_frames()
	var id := victim.get_instance_id()
	if now < int(_trampled.get(id, 0)):
		return false
	if _trampled.size() > 64:
		_trampled.clear()
	_trampled[id] = now + int(TRAMPLE_INTERVAL * Engine.physics_ticks_per_second)
	return true


func stop() -> void:
	_desired = Vector3.ZERO
	_speed = 0.0


## A charge rides through hostile people and its own foot soldiers instead of stopping against them.
func pass_through(rider: CharacterBody3D, foes: Array) -> void:
	_pass_frame = Engine.get_physics_frames()
	for foe: Node3D in foes:
		if not passing.has(foe):
			rider.add_collision_exception_with(foe)
			passing[foe] = true


func pass_one(rider: CharacterBody3D, foe: Node3D) -> void:
	_pass_frame = Engine.get_physics_frames()
	if not passing.has(foe):
		rider.add_collision_exception_with(foe)
		passing[foe] = true


func needs_pass_scan() -> bool:
	var now := Engine.get_physics_frames()
	if now < _pass_scan_until:
		return false
	_pass_scan_until = now + 4
	return true


func _settle_passing(rider: CharacterBody3D) -> void:
	var now := Engine.get_physics_frames()
	if now < _settle_until:
		return
	_settle_until = now + PASS_HOLD_TICKS
	var settled := now - _pass_frame >= PASS_HOLD_TICKS
	for foe: Variant in passing.keys():
		if not is_instance_valid(foe):
			passing.erase(foe)
		elif settled and rider.global_position.distance_squared_to((foe as Node3D).global_position) > CHARGE_COMMIT_RANGE ** 2:
			rider.remove_collision_exception_with(foe)
			passing.erase(foe)


## Navigation does not know where people stand. True once a rider that wants to move has made no headway for a
## moment; the rider then lets the people in its way step through it, as a charge's foes do. A tick that wants no
## speed, such as the one a route replan spends, pauses the count without clearing it; only headway clears it.
func held_up(moved: float, delta: float) -> bool:
	var wanted := _desired.length()
	if wanted < 1.0:
		return false
	if moved > wanted * delta * 0.1:
		_held_for = 0.0
		return false
	_held_for += delta
	if _held_for < SQUEEZE_SECONDS:
		return false
	_held_for = 0.0
	return true


## Whether a body at this offset from the rider stands in its way rather than behind it.
func ahead(offset: Vector3) -> bool:
	offset.y = 0.0
	var wanted := _desired.length()
	return wanted < 0.01 or offset.length_squared() < 0.01 or (_desired / wanted).dot(offset.normalized()) >= -0.2


func clear_passing(rider: CharacterBody3D) -> void:
	for foe: Variant in passing:
		if is_instance_valid(foe):
			rider.remove_collision_exception_with(foe)
	passing.clear()


func _advance(rider: CharacterBody3D, wanted: Vector3, species: String, delta: float) -> void:
	var speed := wanted.length()
	var yaw := heading
	if speed > 0.05:
		yaw = atan2(-wanted.x, -wanted.z)
	elif not is_nan(_face):
		yaw = _face
	heading = wrapf(rotate_toward(heading, yaw, deg_to_rad(float(Farming.MOUNT_RULES[species]["turn_rate"])) * delta), -PI, PI)
	speed *= clampf(cos(angle_difference(heading, yaw)), TURNING_SPEED, 1.0)
	_speed = move_toward(_speed, speed, Farming.MOUNT_ACCELERATION * delta)
	var course := forward() * _speed
	rider.velocity.x = course.x
	rider.velocity.z = course.z


## The fastest approach that can still stop at a point.
static func braking_speed(distance: float) -> float:
	return sqrt(2.0 * Farming.MOUNT_ACCELERATION * maxf(0.0, distance))


func faces(rider: Node3D, point: Vector3) -> bool:
	var offset := point - rider.global_position
	offset.y = 0.0
	return offset.length_squared() < 0.01 or forward().dot(offset.normalized()) >= AIM_DOT


static func extra_reach(animal: Node3D) -> float:
	return maxf(0.0, animal.get_mount_shape().radius - FOOT_RADIUS) if is_instance_valid(animal) else 0.0


## Commit to one target until the mount has run past it, then wheel onto the next.
func charge_goal_for(rider: Node3D, target: Node3D, nav: RefCounted) -> Vector3:
	var at := rider.global_position
	var target_at := target.global_position
	var now := Engine.get_physics_frames()
	if charge_target != target:
		charge_target = target
		charge_goal = Vector3.INF
		_approach_goal = Vector3.INF
	if charge_goal != Vector3.INF:
		if at.distance_squared_to(charge_goal) > CHARGE_ARRIVAL ** 2 and now < _charge_until:
			return charge_goal
		charge_goal = Vector3.INF
		_approach_goal = Vector3.INF
	var offset := target_at - at
	offset.y = 0.0
	var dist_sq := offset.length_squared()
	if dist_sq <= CHARGE_COMMIT_RANGE * CHARGE_COMMIT_RANGE:
		# Too close to turn onto the target: run on and wheel with room.
		var direction := offset / sqrt(dist_sq) if dist_sq > 0.01 else forward()
		charge_goal = _run_out(target_at, direction, nav) if faces(rider, target_at) else _run_out(at, forward(), nav)
		_charge_until = now + int(CHARGE_COMMIT_SECONDS * Engine.physics_ticks_per_second)
		_approach_goal = Vector3.INF
		return charge_goal
	if _approach_goal != Vector3.INF and now < _approach_until \
			and target_at.distance_squared_to(_approach_target_pos) < 1.0 \
			and at.distance_squared_to(_approach_from_pos) < 2.25:
		return _approach_goal
	var direction := offset / sqrt(dist_sq) if dist_sq > 0.01 else forward()
	var beyond := _run_out(target_at, direction, nav)
	_approach_goal = beyond if nav == null or nav.can_traverse(at, beyond) else target_at
	_approach_from_pos = at
	_approach_target_pos = target_at
	_approach_until = now + 4
	return _approach_goal


static func _run_out(from: Vector3, direction: Vector3, nav: RefCounted) -> Vector3:
	for share: float in [1.0, 0.66, 0.33]:
		var point := from + direction * CHARGE_OVERRUN * share
		if nav == null:
			return point
		point = nav.ground(point)
		if nav.can_traverse(from, point):
			return point
	return from


static func wedge_spacing(riders: Array) -> float:
	var spacing := WEDGE_SPACING
	for rider in riders:
		var animal: Node3D = rider._bonded_mount
		if is_instance_valid(animal) and Farming.is_large_mount(animal.animal_type):
			spacing = maxf(spacing, 2.0 * animal.get_mount_shape().radius + LARGE_WEDGE_MARGIN)
	return spacing


## Slot 0 is the apex. Later slots alternate along the two arms behind it.
static func wedge_offset(index: int, direction: Vector3, spacing: float) -> Vector3:
	var row := (index + 1) >> 1
	var side := 1.0 if index % 2 == 1 else -1.0
	var right := Vector3(-direction.z, 0.0, direction.x)
	return (right * side - direction) * float(row) * spacing * sqrt(0.5)
