extends RefCounted
## Chieftain input, exertion and the swept melee weapon trajectory.

enum Strike { THRUST, SIDE, OVERHEAD, RISING }

const Mobility = preload("res://scripts/entities/combat_mobility.gd")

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
## One swing timeline shared by hit detection, the first-person arms and the world rig, in fractions of the swing.
## Commit draws the weapon back and drives it out, contact peaks at full extension, and recovery returns to guard.
const CONTACT_START := 0.20
const CONTACT_PEAK := 0.40
const CONTACT_END := 0.62
const WINDUP_COCK_SECONDS := 0.18
const HITSTOP_SECONDS := 0.055
const HITSTOP_RATE := 0.25
const IMPACT_SECONDS := 0.20
const GUARD_IMPACT_SECONDS := 0.26
const JAVELIN_CAST := "PLAYER_JAVELIN_CAST"
const JAVELIN_CAST_SECONDS := 0.50
const JAVELIN_RELEASE_PHASE := 0.45

var stamina := MAX_STAMINA
## Share of REGEN_RATE in use. The controller lowers it while the Chieftain is exhausted (Job 34).
var recovery_scale := 1.0
var held: RefCounted
var solid: RefCounted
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
## Last strike impact (HIT, GUARDED or ROCK) and the incoming blow last absorbed by the guard (GUARD or PARRY).
var impact_kind := ""
var impact_age := INF
var impact_strength := 1.0
var guard_impact_kind := ""
var guard_impact_age := INF
var contact_closed := false
var aerial := false
## How far the weapon was cocked when the attack released, so the strike continues from the held pose.
var released_cock := 0.0
var hitstop_remaining := 0.0

var _regen_remaining := 0.0
var _windup_age := 0.0
var _motion_idle := 0.0
var _drag := Vector2.ZERO
var _sample_motion := Vector2.ZERO
var _peak_speed := 0.0
var _sample_delta := 1.0 / 60.0


func reset() -> void:
	cancel()
	if solid != null:
		solid.teardown()
		solid = null
	stamina = MAX_STAMINA
	_regen_remaining = 0.0
	impact_kind = ""
	impact_age = INF
	impact_strength = 1.0
	guard_impact_kind = ""
	guard_impact_age = INF
	released_cock = 0.0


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
	stamina = minf(MAX_STAMINA, stamina + REGEN_RATE * recovery_scale * elapsed_after_delay)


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
	released_cock = windup_cock()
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
	contact_closed = false
	hitstop_remaining = 0.0
	impact_kind = ""
	impact_age = INF
	impact_strength = 1.0


func active() -> bool:
	return held != null or (solid != null and solid.any_active()) or duration > 0.0


func finish_swing() -> void:
	held = null
	if solid != null:
		solid.release_all()
	duration = 0.0
	aerial = false
	blade.clear()
	hit_ids.clear()
	contact_closed = false
	hitstop_remaining = 0.0


## Swing phase in [0, 1], or -1 between swings.
func phase() -> float:
	return clampf(elapsed / duration, 0.0, 1.0) if duration > 0.0 else -1.0


static func stage(t: float) -> String:
	if t < 0.0:
		return ""
	if t < CONTACT_START:
		return "COMMIT"
	return "CONTACT" if t <= CONTACT_END else "RECOVERY"


## Pull-back during commit, peaking just before the drive begins.
static func draw_amount(t: float) -> float:
	return smoothstep(0.0, CONTACT_START * 0.6, t) * (1.0 - smoothstep(CONTACT_START * 0.6, CONTACT_PEAK, t))


## Forward drive: zero at release, full at the contact peak, held briefly, then returned during recovery.
static func drive_amount(t: float) -> float:
	return smoothstep(CONTACT_START * 0.6, CONTACT_PEAK, t) * (1.0 - smoothstep(CONTACT_END - 0.06, 1.0, t))


## Thrust extension as a fraction of reach. The tip retracts while drawing, peaks at contact and settles to guard.
static func thrust_extension(t: float) -> float:
	return 0.42 - 0.12 * draw_amount(t) + 0.58 * drive_amount(t)


## Overall weight of the swing pose over the idle or guard stance.
static func pose_weight(t: float) -> float:
	return smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(CONTACT_END, 1.0, t))


## Map the swing phase onto an authored attack clip so its strike frame lands at CONTACT_PEAK in either view.
static func clip_phase(t: float, strike_phase: float, from_phase: float = 0.0) -> float:
	if t <= CONTACT_PEAK:
		return lerpf(from_phase, strike_phase, t / CONTACT_PEAK)
	return lerpf(strike_phase, 1.0, (t - CONTACT_PEAK) / (1.0 - CONTACT_PEAK))


## Windup cock in [0, 1]: how far the weapon has been drawn back while the attack is held.
func windup_cock() -> float:
	return smoothstep(0.0, WINDUP_COCK_SECONDS, _windup_age) if windup else 0.0


## Advance the swing clock. A connecting hit briefly slows it so contact reads in both views.
func advance_swing(delta: float) -> void:
	if hitstop_remaining > 0.0:
		var stopped := minf(delta, hitstop_remaining)
		hitstop_remaining -= stopped
		elapsed += stopped * HITSTOP_RATE + (delta - stopped)
	else:
		elapsed += delta


## HIT and GUARDED strike a body. ROCK and WOOD stop the blade: contact closes and the arm recoils.
## Strength scales the hit-stop and recoil, so a bare fist on a trunk lands lighter than a club.
func register_impact(kind: String, strength: float = 1.0) -> void:
	impact_kind = kind
	impact_age = 0.0
	impact_strength = clampf(strength, 0.1, 1.5)
	if kind == "ROCK":
		contact_closed = true
		hitstop_remaining = HITSTOP_SECONDS * 0.6 * impact_strength
	elif kind == "WOOD":
		contact_closed = true
		hitstop_remaining = HITSTOP_SECONDS * 0.8 * impact_strength
	else:
		hitstop_remaining = HITSTOP_SECONDS


func advance_feedback(delta: float) -> void:
	impact_age += delta
	guard_impact_age += delta


## Strike recoil in [0, 1]: a quick kick back that settles over IMPACT_SECONDS.
func impact_recoil() -> float:
	if impact_age >= IMPACT_SECONDS:
		return 0.0
	var k := impact_age / IMPACT_SECONDS
	var kick := 1.6 if impact_kind == "ROCK" else (1.3 if impact_kind == "WOOD" else 1.0)
	return sin(minf(1.0, k * 4.0) * PI * 0.5) * (1.0 - k) * kick * impact_strength


## Guard recoil in [0, 1] after an absorbed blow.
func guard_recoil() -> float:
	if guard_impact_age >= GUARD_IMPACT_SECONDS:
		return 0.0
	var k := guard_impact_age / GUARD_IMPACT_SECONDS
	return sin(minf(1.0, k * 5.0) * PI * 0.5) * (1.0 - k)


func sample_blade(origin: Vector3, t: float) -> PackedVector3Array:
	var direction := Vector3.FORWARD
	var sweep := clampf(inverse_lerp(CONTACT_START, CONTACT_END, t), 0.0, 1.0)
	if aerial:
		return Mobility.plunge_blade(origin, swing_basis, reach, sweep)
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
			extension *= thrust_extension(t)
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
		guard_impact_kind = "PARRY"
		guard_impact_age = 0.0
		return 0.0
	if spend(GUARD_COST * float(shield.get("block_cost_mult", 1.0))):
		guard_impact_kind = "GUARD"
		guard_impact_age = 0.0
		return 0.68 if unarmed else 0.35
	end_guard()
	return 1.0
