extends RefCounted
## K1i. A single shoulder trajectory drives the hand, the visible prop and release.
## Mouse deltas steer a target. Only the simulated drive can accelerate the throw.

var weapon_id := ""
var sling := false
var aim := Vector3.ZERO
var charge := 0.0
var phase := 0.0
var speed := 0.0
var hand := Vector3.ZERO
var release_requested := false
var _goal := 0.0
var _travel := 0.0
var _velocity := 0.0
var _chambered := false
var _last_drag := Vector2.ZERO
var _turn := 0.0
var _spin := 0.0
var _sense := 1.0
var _recovery := 0.0
var _prop: Node3D
var _host: Node3D


func active() -> bool:
	return not weapon_id.is_empty()


func begin(p, target: Vector3) -> void:
	cancel(p)
	weapon_id = p.leader_unit.get_equipped_weapon_id()
	sling = p._fighter_weapon().get("projectile_type") == "SLING_STONE"
	aim = target
	_host = p.leader_unit
	if not sling:
		_host.pose_player_javelin(true, true)
	else:
		_set_sling_visible(false)
		_prop = _make_sling()
		_host.add_child(_prop)
		_prop.top_level = true
	hand = hand_target()


func drag(motion: Vector2) -> void:
	if not active() or release_requested:
		return
	if not sling:
		_goal = clampf(_goal - motion.y * 0.005, -0.35, 0.42)
	elif motion.length_squared() > 1.0:
		if not _last_drag.is_zero_approx():
			var angle := _last_drag.angle_to(motion)
			if absf(angle) < 1.25:
				_turn += angle
		_last_drag = motion


func hand_target() -> Vector3:
	if sling:
		return Vector3(0.32, 0.16, -0.10) + radial() * 0.12
	return Vector3(0.12, 0.12 + 0.18 * cos(_travel * 4.0), -_travel)


func radial() -> Vector3:
	return Vector3(cos(phase), 0.0, -sin(phase))


func release_angle() -> float:
	return wrapf(phase + (PI if _sense < 0.0 else 0.0), -PI, PI)


func ready() -> bool:
	return charge >= 0.20 and (absf(release_angle()) <= 0.20 if sling else _chambered)


func advance(p, dt: float) -> void:
	if not active():
		if _recovery > 0.0:
			_recovery -= dt
			if _recovery <= 0.0:
				cancel(p)
		return
	if not valid(p):
		cancel(p)
		return
	if sling and not release_requested:
		_spin = move_toward(_spin, clampf(_turn / dt, -23.0, 23.0), dt * 92.0)
		_turn = 0.0
		if absf(_spin) > 0.01:
			_sense = signf(_spin)
		phase = wrapf(phase + _spin * dt, -PI, PI)
		speed = absf(_spin) * 1.6
		charge = absf(_spin) / 23.0
	elif not sling:
		var prior := hand_target()
		_velocity = move_toward(_velocity, clampf((_goal - _travel) * 32.0, -5.0, 11.0), dt * 110.0)
		_travel = clampf(_travel + _velocity * dt, -0.35, 0.42)
		_chambered = _chambered or _travel <= -0.16
		# Angular leverage from the hand to the point. Keep a short release window.
		var forward_speed := (hand_target() - prior).dot(Vector3.FORWARD) / dt
		speed = maxf(speed - 145.0 * dt, forward_speed * 3.65)
		charge = clampf(speed / 40.0, 0.0, 1.0)
	hand = hand_target()
	if release_requested:
		if charge < 0.20 or (not sling and not _chambered):
			cancel(p)
			return
		var origin := release_origin(p)
		var target := aim
		if sling:
			# A late or early release carries the stone along the tangent.
			var deviation := move_toward(release_angle(), 0.0, 0.20)
			target = origin + (aim - origin).rotated(Vector3.UP, -deviation)
		p._loose_physical_throw(origin, target, speed, sling)
		if not sling:
			_host.pose_player_javelin(true, false)
		if is_instance_valid(_prop):
			_prop.hide()
		weapon_id = ""
		_recovery = 0.20


func valid(p) -> bool:
	return is_instance_valid(_host) and _host == p.leader_unit and p._can_use_melee() and not p.is_mounted() and not p.is_foot_airborne() and not _host.knocked_down and _host.get_equipped_weapon_id() == weapon_id and p._dash_timer <= 0.0


func release_origin(p) -> Vector3:
	var driver: Node3D = _host._physical_body
	var origin: Vector3 = driver.hand_r_world_transform().origin if is_instance_valid(driver) and driver.built else _host.global_position + Vector3.UP * 1.45 + _host.global_basis * hand
	if sling:
		origin += _host.global_basis * radial() * 0.62
	return origin


func cancel(p) -> void:
	if _host == null and not active() and _recovery <= 0.0:
		return
	if is_instance_valid(_host):
		if sling:
			_set_sling_visible(true)
		else:
			_host.pose_player_javelin(false, false)
	if is_instance_valid(_prop):
		if _prop.get_parent() != null:
			_prop.get_parent().remove_child(_prop)
		_prop.queue_free()
	_host = null
	_prop = null
	weapon_id = ""
	release_requested = false
	_chambered = false
	_last_drag = Vector2.ZERO
	_goal = 0.0
	_travel = 0.0
	_velocity = 0.0
	_spin = 0.0
	_sense = 1.0
	_turn = 0.0
	phase = 0.0
	charge = 0.0
	speed = 0.0
	_recovery = 0.0
	if is_instance_valid(p._fp_viewmodel):
		p._fp_viewmodel._idle_settled = false


func _set_sling_visible(value: bool) -> void:
	if is_instance_valid(_host._skinned_trial):
		var slot := _host._skinned_trial._skeleton.get_node_or_null("Weapon") as Node3D
		if slot != null and slot.get_child_count() > 0:
			slot.get_child(0).visible = value


func pose_prop(grip: Vector3, direction: Vector3, size: float) -> void:
	if is_instance_valid(_prop):
		_prop.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, direction.normalized())) * size, grip)


static func _make_sling() -> Node3D:
	var root := Node3D.new()
	root.name = "WhirlingSling"
	for i in 3:
		var part := MeshInstance3D.new()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("665547" if i == 2 else "a47748")
		if i == 2:
			var stone := SphereMesh.new()
			stone.radial_segments = 8
			stone.rings = 4
			stone.radius = 0.058
			stone.height = 0.10
			part.mesh = stone
			part.position.y = 0.62
		else:
			var cord := CylinderMesh.new()
			cord.radial_segments = 5
			cord.top_radius = 0.008
			cord.bottom_radius = 0.008
			cord.height = 0.62
			part.mesh = cord
			part.position = Vector3(0.018 if i == 0 else -0.018, 0.31, 0.0)
		part.material_override = mat
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(part)
	return root
