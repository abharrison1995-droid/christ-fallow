extends RefCounted
## K1j. A hand mass in world space. The controller supplies only a target
## relative to the live shoulder. The solid sweep owns all surface contacts.
const TARGET_DEPTH := 0.80
const GUARD := 0.29
const GUARD_AZ := -0.14
const GUARD_ELEV := 0.085
const STIFFNESS := 78.0 # N/m at rest
const EFFORT := 148.0 # N at full strength
const BARE_DAMP := 2.0 # Passive joint viscosity for bare fists (PhysicalHaft overrides to 4.0)

var body: RigidBody3D
var motor: Generic6DOFJoint3D
var offset := Vector3.ZERO
var shoulder := Vector3.ZERO
var shoulder_vel := Vector3.ZERO
var goal := Vector3.ZERO
var incident := Vector3.ZERO
var raw_incident := Vector3.ZERO
var at_limit := false
var reach := 0.0
var sign_x := 1.0
var effort := 0.0
var bare_fist := true
var _blocked_normal := Vector3.ZERO
var _blocked_tick := -10
var _last_basis := Basis.IDENTITY

# Cylindrical boxing workspace around the live shoulder: radial extension r,
# horizontal swing azimuth az (+right), and vertical elevation elev (+up).
var box_r := GUARD
var box_az := 0.0
var box_elev := GUARD_ELEV


func raise(side: int) -> void:
	sign_x = 1.0 if side == 1 else -1.0
	box_r = GUARD
	box_az = GUARD_AZ * sign_x
	box_elev = GUARD_ELEV
	_blocked_normal = Vector3.ZERO
	_blocked_tick = -10
	_sync_offset()


func _sync_offset() -> void:
	var max_r := reach - 0.001 if (bare_fist and reach > 0.1) else TARGET_DEPTH
	var r := clampf(box_r, 0.16, max_r)
	var horiz := sqrt(maxf(0.01, r * r - box_elev * box_elev * 0.45))
	offset = Vector3(sin(box_az) * horiz, box_elev, -cos(box_az) * horiz)


func drag(relative: Vector2, thrust: bool) -> void:
	var max_r := reach - 0.001 if (bare_fist and reach > 0.1) else TARGET_DEPTH
	var fwd := -relative.y
	if thrust:
		# Straight jab/cross pipe: locks azimuth tightly near the boxing centerline.
		box_az = clampf(move_toward(box_az, -0.09 * sign_x, absf(fwd) * 0.0045) + relative.x * 0.0022,
			-0.30, 0.30)
		box_r = clampf(box_r + fwd * 0.0056, 0.16, max_r)
		box_elev = clampf(box_elev + fwd * 0.0005, -0.26, 0.28)
		_sync_offset()
		return
	var abs_x := absf(relative.x)
	var abs_y := absf(fwd)
	var inward := -relative.x * sign_x
	var horiz_w := smoothstep(0.35, 1.35, abs_x / maxf(abs_y, 0.001))
	var ext_ratio := clampf(box_r / maxf(0.1, max_r), 0.0, 1.0)
	var ext_t := clampf((box_r - GUARD) / maxf(0.15, max_r - GUARD), 0.0, 1.0)
	# Smoothly blend radial drive and curved hook arc so straight jabs, diagonal crosses/overhands,
	# wide hooks and rising uppercuts flow without packet-by-packet mode switching.
	var r_straight := clampf(box_r + fwd * 0.0052, 0.16, max_r)
	var hook_r := 0.58 if inward > 0.0 else 0.50
	var r_hook := clampf(move_toward(box_r, minf(hook_r, max_r), abs_x * 0.0028) + fwd * 0.0036, 0.16, max_r)
	box_r = lerpf(r_straight, r_hook, horiz_w)
	# Straight forward gently funnels crosses toward the centerline; lateral sweeps arc freely around torso.
	var az_sens := lerpf(0.0074, 0.0046, smoothstep(0.84, 0.99, ext_ratio))
	var az_hook := clampf(box_az + relative.x * az_sens, -1.02, 1.02)
	var az_straight := clampf(box_az + relative.x * 0.0054, -0.98, 0.98)
	if fwd > 0.0:
		az_straight = lerpf(az_straight, clampf(az_straight, -0.58, 0.58), ext_t * 0.24)
	box_az = lerpf(az_straight, az_hook, horiz_w)
	# Pulling back lowers naturally toward ribs/uppercut chamber; rising forward from low scoops a true uppercut.
	var elev_step: float
	if fwd > 0.0:
		var upper_gain := lerpf(0.0009, 0.0038, smoothstep(0.02, -0.10, box_elev))
		elev_step = fwd * lerpf(upper_gain, 0.0018, horiz_w)
	else:
		elev_step = fwd * lerpf(0.0028, 0.0018, horiz_w)
	box_elev = clampf(box_elev + elev_step, -0.30, 0.30)
	_sync_offset()


func _build(host: Node, start: Vector3, velocity: Vector3, spec: Dictionary) -> void:
	body = RigidBody3D.new()
	body.name = "FistL" if sign_x < 0 else "FistR"
	body.mass = spec.mass_kg
	body.gravity_scale = 0.0
	body.linear_damp = BARE_DAMP if bare_fist else 0.08
	body.can_sleep = false
	body.lock_rotation = true
	body.collision_layer = 0
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = spec.head_radius
	shape.shape = sphere
	body.add_child(shape)
	host.add_child(body)
	body.global_position = start
	body.linear_velocity = velocity
	motor = Generic6DOFJoint3D.new()
	host.add_child(motor)
	motor.global_position = start
	for axis in ["x", "y", "z"]:
		motor.call("set_flag_" + axis, Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT, false)
		motor.call("set_flag_" + axis, Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT, false)
		motor.call("set_flag_" + axis, Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_MOTOR, true)
	motor.node_b = motor.get_path_to(body)


func release() -> void:
	for node in [motor, body]:
		if is_instance_valid(node):
			if node.get_parent() != null:
				node.get_parent().remove_child(node)
			node.queue_free()
	motor = null
	body = null


func sample(b, side: int, basis: Basis, spec: Dictionary, rest := Vector3.INF, knuckles := true) -> void:
	bare_fist = knuckles
	_last_basis = basis
	var upper: int = b._i_ua_r if side == 1 else b._i_ua_l
	var chest: RigidBody3D = b.parts[b._i_chest]
	shoulder = chest.global_transform * b.anchor_parent[upper]
	shoulder_vel = chest.linear_velocity + chest.angular_velocity.cross(shoulder - chest.global_position)
	var lower: int = b._i_la_r if side == 1 else b._i_la_l
	var wrist: Vector3 = b._hand_r_local if side == 1 else b._hand_l_local
	reach = b.anchor_parent[lower].length() + wrist.length() + (float(spec.tip_ahead_m) if knuckles else 0.0) - 0.002
	if rest == Vector3.INF:
		rest = Vector3(sin(GUARD_AZ * sign_x) * GUARD, GUARD_ELEV, -cos(GUARD_AZ * sign_x) * GUARD)
	if not is_instance_valid(body):
		_build(b, shoulder + basis * rest, chest.linear_velocity, spec)
	if knuckles:
		box_r = minf(box_r, reach - 0.001)
		_sync_offset()
		goal = shoulder + basis * offset.limit_length(reach - 0.001)
	else:
		goal = shoulder + basis * offset.limit_length(TARGET_DEPTH)
	raw_incident = body.linear_velocity
	incident = raw_incident
	var arm := body.global_position - shoulder
	at_limit = arm.length() >= reach
	if at_limit:
		var normal := arm.normalized()
		var outward := (body.linear_velocity - shoulder_vel).dot(normal)
		body.global_position = shoulder + normal * reach
		if outward > 0.0:
			body.linear_velocity -= normal * outward
		if knuckles:
			# Never count phantom outward reach-wall velocity as striking speed.
			incident = body.linear_velocity


func drive(strength: float, dt: float) -> void:
	# A force-limited viscoelastic muscle. Request one impulse beyond current
	# velocity in the direction of pull. There is no arrival-speed curve or speed cap.
	var error := goal - body.global_position
	var pull: Vector3
	if bare_fist:
		var err_len := error.length()
		var rel_v := body.linear_velocity - shoulder_vel
		var arm_vec := body.global_position - shoulder
		var arm_len := arm_vec.length()
		var radial := arm_vec / maxf(arm_len, 0.001)
		var lock_t := smoothstep(0.88, 0.99, arm_len / maxf(reach, 0.1))
		var spring := error * (STIFFNESS + 1080.0 * err_len)
		# At full locked-elbow extension, a straight arm has much less lateral/tangential
		# muscle torque than a bent-elbow hook or radial straight punch.
		if lock_t > 0.0:
			var sp_rad := radial * spring.dot(radial)
			var sp_tan := spring - sp_rad
			spring = sp_rad + sp_tan * lerpf(1.0, 0.35, lock_t)
		# Light damping during a flung stroke (full momentum & follow-through);
		# firmer viscoelastic settling near target plus transverse stabilization.
		var damp_k := lerpf(7.8, 0.9, clampf(err_len / 0.14, 0.0, 1.0)) + lock_t * 2.6
		var damp := -rel_v * damp_k
		if err_len > 0.04:
			var err_dir := error / err_len
			var v_perp := rel_v - err_dir * rel_v.dot(err_dir)
			damp -= v_perp * 3.2
		pull = (spring + damp).limit_length(EFFORT * strength)
		if at_limit:
			var out_pull := pull.dot(radial)
			if out_pull > 0.0:
				pull -= radial * out_pull
		# Bridge the 6 mm surface-clearance bounce window so a hand resting against a solid
		# chest or guard stays calmly pressed instead of ping-ponging every 2 ticks.
		var now_tick := Engine.get_physics_frames()
		if (now_tick - _blocked_tick) <= 3 and _blocked_normal.length_squared() > 0.5:
			var into := pull.dot(_blocked_normal)
			if into < 0.0:
				pull -= _blocked_normal * into
			# Yield target depth/angle buried behind a solid surface so resting or sliding
			# gently against an opponent never stores coiled slingshot energy.
			var local_now := _last_basis.inverse() * arm_vec
			var actual_az := atan2(local_now.x, maxf(0.05, -local_now.z))
			box_r = move_toward(box_r, minf(box_r, arm_len + 0.008), dt * 6.0)
			box_az = move_toward(box_az, actual_az, dt * 4.5)
			box_elev = move_toward(box_elev, local_now.y, dt * 3.5)
			_sync_offset()
	else:
		pull = (error * (STIFFNESS + 1050.0 * error.length())).limit_length(EFFORT * strength)
	effort = pull.length()
	var request := body.linear_velocity + pull * (dt / body.mass)
	motor.set_param_x(Generic6DOFJoint3D.PARAM_LINEAR_DRIVE_FORCE_LIMIT, absf(pull.x))
	motor.set_param_y(Generic6DOFJoint3D.PARAM_LINEAR_DRIVE_FORCE_LIMIT, absf(pull.y))
	motor.set_param_z(Generic6DOFJoint3D.PARAM_LINEAR_DRIVE_FORCE_LIMIT, absf(pull.z))
	motor.set_param_x(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_TARGET_VELOCITY, request.x)
	motor.set_param_y(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_TARGET_VELOCITY, request.y)
	motor.set_param_z(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_TARGET_VELOCITY, request.z)


func stop(point: Vector3, normal: Vector3) -> void:
	body.global_position = point
	body.linear_velocity -= normal * minf(body.linear_velocity.dot(normal), 0.0)
	_blocked_normal = normal
	_blocked_tick = Engine.get_physics_frames()
