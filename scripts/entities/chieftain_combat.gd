extends RefCounted
## Chieftain input, exertion and the swept melee weapon trajectory.

enum Strike { THRUST, SIDE, OVERHEAD, RISING }

const MAX_STAMINA := 100.0
const DASH_COST := 26.0
const SPRINT_DRAIN := 18.0
const SPRINT_MIN := 6.0
const GUARD_DRAIN := 10.0
const GUARD_COST := 8.0
const PARRY_COST := 12.0
const PARRY_TIME := 0.16
const REGEN_RATE := 24.0
const REGEN_DELAY := 0.70
const FLICK_PIXELS := 18.0
const FLICK_IDLE := 0.066
const WINDUP_LIMIT := 0.80
const CONTACT_START := 0.13
const CONTACT_END := 0.75

var stamina := MAX_STAMINA
var windup := false
var guarding := false
var guard_age := 0.0
var guard_aim := Vector2.ZERO
var guard_basis := Basis.IDENTITY
var strike := Strike.THRUST
var side := 1.0
var force := 0.0
var damage := 0.0
var weapon: Dictionary = {}
var reach := 0.0
var swing_basis := Basis.IDENTITY
var elapsed := 0.0
var duration := 0.0
var blade := PackedVector3Array()
var hit_ids: Dictionary = {}

var _regen_remaining := 0.0
var _windup_age := 0.0
var _motion_idle := 0.0
var _drag := Vector2.ZERO
var _sample_motion := Vector2.ZERO
var _peak_speed := 0.0
var _sample_delta := 1.0 / 60.0


func reset() -> void:
	cancel()
	stamina = MAX_STAMINA
	_regen_remaining = 0.0


func cancel() -> void:
	windup = false
	end_guard()
	finish_swing()


func spend(amount: float) -> bool:
	if amount > stamina:
		return false
	stamina -= amount
	_regen_remaining = REGEN_DELAY
	return true


func recover(delta: float) -> void:
	var elapsed_after_delay := maxf(0.0, delta - _regen_remaining)
	_regen_remaining = maxf(0.0, _regen_remaining - delta)
	stamina = minf(MAX_STAMINA, stamina + REGEN_RATE * elapsed_after_delay)


func begin_windup(facing: Basis) -> void:
	windup = true
	swing_basis = facing
	_windup_age = 0.0
	_drag = Vector2.ZERO
	_sample_motion = Vector2.ZERO
	_motion_idle = 0.0
	_peak_speed = 0.0


func move_mouse(relative: Vector2) -> void:
	if windup:
		_drag = (_drag + relative).limit_length(100.0)
		_sample_motion += relative
	elif guarding:
		guard_aim = (guard_aim + relative / 56.0).limit_length()


func windup_gesture() -> Vector2:
	return _drag / 100.0


func advance_windup(delta: float) -> bool:
	_windup_age += delta
	_sample_delta = maxf(delta, 0.008)
	var motion := _sample_motion.length()
	if motion >= 0.5:
		_peak_speed = maxf(_peak_speed, motion / _sample_delta)
		_motion_idle = 0.0
	else:
		_motion_idle += delta
	_sample_motion = Vector2.ZERO
	return _windup_age >= WINDUP_LIMIT or (_drag.length() >= FLICK_PIXELS and _motion_idle >= FLICK_IDLE)


func release(definition: Dictionary, base_damage: float) -> void:
	windup = false
	strike = Strike.THRUST
	var speed := maxf(_peak_speed, _sample_motion.length() / _sample_delta)
	if _drag.length() >= FLICK_PIXELS:
		if absf(_drag.x) >= absf(_drag.y):
			strike = Strike.SIDE
			side = signf(_drag.x)
		else:
			strike = Strike.OVERHEAD if _drag.y > 0.0 else Strike.RISING
	var effort := clampf((speed - 160.0) / 1900.0, 0.0, 1.0)
	var cost := lerpf(12.0, 26.0, effort)
	var paid := minf(stamina, cost)
	var supplied := paid / cost
	spend(paid)
	force = lerpf(0.45, 1.0, supplied) * lerpf(0.78, 1.40, effort)
	duration = lerpf(0.54, 0.31, effort) + (1.0 - supplied) * 0.20
	weapon = definition.duplicate()
	weapon["knockback_force"] = float(weapon.get("knockback_force", 0.0)) * force
	damage = base_damage * force
	var default_reach := float(weapon.get("range_override", 0.0))
	# A javelin's ranged stat is its throw distance. A swing uses the held shaft.
	reach = 2.60 if weapon.get("is_ranged", false) else (default_reach if default_reach > 0.0 else 2.55)
	elapsed = 0.0
	blade.clear()
	hit_ids.clear()


func active() -> bool:
	return duration > 0.0


func finish_swing() -> void:
	duration = 0.0
	blade.clear()
	hit_ids.clear()


func sample_blade(origin: Vector3, t: float) -> PackedVector3Array:
	var direction := Vector3.FORWARD
	var sweep := clampf(inverse_lerp(CONTACT_START, CONTACT_END, t), 0.0, 1.0)
	var extension := reach
	var arc_scale := 0.62 if weapon.get("id") == "UNARMED" else 1.0
	match strike:
		Strike.SIDE:
			direction = direction.rotated(Vector3.UP, deg_to_rad(lerpf(78.0, -78.0, sweep) * side * arc_scale))
		Strike.OVERHEAD:
			direction = direction.rotated(Vector3.RIGHT, deg_to_rad(lerpf(65.0, -54.0, sweep) * arc_scale))
		Strike.RISING:
			direction = direction.rotated(Vector3.RIGHT, deg_to_rad(lerpf(-58.0, 62.0, sweep) * arc_scale))
		Strike.THRUST:
			extension *= 0.42 + 0.58 * sin(sweep * PI)
	direction = swing_basis * direction
	return PackedVector3Array([origin + direction * 0.26, origin + direction * extension])


func begin_guard(facing: Basis) -> bool:
	if stamina < GUARD_COST:
		return false
	guarding = true
	guard_age = 0.0
	guard_aim = Vector2.ZERO
	guard_basis = facing
	return true


func end_guard() -> void:
	guarding = false
	guard_aim = Vector2.ZERO


func advance_guard(delta: float) -> void:
	guard_age += delta
	if not spend(GUARD_DRAIN * delta):
		end_guard()


func guard_direction() -> Vector3:
	var offset := deg_to_rad(guard_aim.x * -56.0)
	var lift := deg_to_rad(guard_aim.y * -42.0)
	return guard_basis * Vector3.FORWARD.rotated(Vector3.RIGHT, lift).rotated(Vector3.UP, offset)


func defend(direction: Vector3, unarmed: bool = false, shield: Dictionary = {}) -> float:
	if not guarding or direction.normalized().dot(guard_direction()) < 0.67:
		return 1.0
	if not unarmed and guard_age <= PARRY_TIME + float(shield.get("parry_chance", 0.0)) and spend(PARRY_COST):
		end_guard()
		return 0.0
	if spend(GUARD_COST * float(shield.get("block_cost_mult", 1.0))):
		return 0.68 if unarmed else 0.35
	end_guard()
	return 1.0
