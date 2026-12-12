extends RefCounted
## K0. The cursor and the arm are separate so a flick crosses the cone over several physics ticks.
## Recompute both samples at the same chest/facing. Walking, camera movement and idle never add speed.
const LOOK_SCALE := 0.18
const RADIUS_PX := 148.0
const MAX_RATE := 9.0
const START := Vector2(0.43, 0.0)
const MIN_SPEED := 0.8
const FULL_SPEED := 13.0
const MountedCombat = preload("res://scripts/entities/mounted_combat.gd")

var target := START
var aim := START
var speed := 0.0
var committed := false
var supply := 1.0
var _start := START
var _furthest := START
var _last_contact := START
var _clear_of_targets := true


func drag(relative: Vector2) -> void:
	target = (target + relative / RADIUS_PX).limit_length()


func direction(point: Vector2) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.RIGHT, -point.y * 0.69).rotated(Vector3.UP, -point.x * 0.96)


func advance(p, c, delta: float) -> void:
	c.blade.clear()
	speed = 0.0
	if c.hitstop_remaining > 0.0:
		c.hitstop_remaining = maxf(0.0, c.hitstop_remaining - delta)
		return
	if c.contact_closed:
		return
	c.swing_basis = p.camera.global_basis.orthonormalized() if p.is_first_person else Basis(Vector3.UP, deg_to_rad(p.cam_yaw))
	if not p.is_first_person:
		p.leader_unit.global_basis = c.swing_basis
	var previous := aim
	var next := aim.move_toward(target, MAX_RATE * delta)
	if next.is_equal_approx(previous):
		return
	var origin := MountedCombat.chest_point(p.leader_unit)
	var a: Vector3 = c.swing_basis * direction(previous)
	var b: Vector3 = c.swing_basis * direction(next)
	var before := PackedVector3Array([origin + a * 0.26, origin + a * c.reach])
	var blade := PackedVector3Array([origin + b * 0.26, origin + b * c.reach])
	speed = before[1].distance_to(blade[1]) / maxf(delta, 0.001)
	# Test stone before any target. Include the short section between chest and blade root.
	p._check_blade_glance(before, PackedVector3Array([origin, blade[1]]))
	if c.contact_closed:
		target = aim
		return
	aim = next
	if speed < MIN_SPEED:
		return
	# A reversal must leave the last contact, travel well across the cone, then come back.
	# Closed wood/rock strokes always require release.
	if aim.distance_to(_start) > _furthest.distance_to(_start):
		_furthest = aim
	if not _clear_of_targets and aim.distance_to(_last_contact) > 0.65:
		_clear_of_targets = true
		for id in c.hit_ids:
			var body := instance_from_id(id) as Node3D
			if is_instance_valid(body) and not p._blade_contact(body, blade[0], blade[1]).is_empty():
				_clear_of_targets = false
				break
	if committed and _clear_of_targets and p._attack_cd <= 0.0 and _furthest.distance_to(_start) > 0.85 \
			and _furthest.distance_to(_last_contact) > 0.65 and aim.distance_to(_furthest) > 0.22 \
			and (aim - previous).dot(_furthest - _start) < 0.0:
		_start = _furthest
		committed = false
		c.hit_ids.clear()
	if not committed and aim.distance_to(_start) < 0.065:
		return
	var effort := clampf(inverse_lerp(MIN_SPEED, FULL_SPEED, speed), 0.0, 1.0)
	if not committed:
		var cost := lerpf(12.0, 26.0, effort)
		supply = minf(c.stamina, cost) / cost
		c.spend(cost * supply)
	c.force = lerpf(0.12, 1.4, effort) * lerpf(0.45, 1.0, supply)
	c.damage = p._melee_base_damage() * c.force
	var fists: bool = c.weapon.id == "UNARMED"
	var base: Dictionary = GameData.WEAPON_DEFS[c.weapon.id]
	c.weapon.knockback_force = (3.5 if fists else float(base.knockback_force)) * c.force
	c.weapon.knockback_chance = (0.08 if fists else float(base.knockback_chance)) * effort
	c.weapon.push_scale = c.force
	if not committed:
		committed = true
		p._commit_melee(c.weapon, 0.36, false)
	c.blade = blade
	var count: int = c.hit_ids.size()
	p._sweep_chieftain_weapon(origin, before, blade)
	if c.hit_ids.size() > count:
		_last_contact = aim
		_clear_of_targets = false
