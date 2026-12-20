extends RefCounted
## K1j. A hand mass in world space. The controller supplies only a target
## relative to the live shoulder. The solid sweep owns all surface contacts.
const TARGET_DEPTH := 0.72
const GUARD := 0.25
const STIFFNESS := 65.0 # N/m at rest
const EFFORT := 116.0 # N at full strength

var body: RigidBody3D
var motor: Generic6DOFJoint3D
var offset := Vector3.ZERO
var shoulder := Vector3.ZERO
var goal := Vector3.ZERO
var incident := Vector3.ZERO
var at_limit := false
var reach := 0.0
var sign_x := 1.0
var effort := 0.0


func raise(side: int) -> void:
	sign_x = 1.0 if side == 1 else -1.0
	offset = Vector3(0, 0.035, -GUARD)


func drag(relative: Vector2, thrust: bool) -> void:
	# Forward/back sets extension. Crossing the body also opens the elbow.
	var across := relative.x * (0.0015 if thrust else 0.0036)
	offset.x = clampf(offset.x + across, -0.62, 0.62)
	offset.z = clampf(offset.z + relative.y * 0.0042 + across * sign_x * 0.50, -TARGET_DEPTH, -0.16)
	offset.y = clampf(offset.y - relative.y * 0.0006, -0.30, 0.28)


func _build(host: Node, start: Vector3, velocity: Vector3, spec: Dictionary) -> void:
	body = RigidBody3D.new()
	body.name = "FistL" if sign_x < 0 else "FistR"
	body.mass = spec.mass_kg
	body.gravity_scale = 0.0
	body.linear_damp = 0.08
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


func sample(b, side: int, basis: Basis, spec: Dictionary, rest := Vector3(0, 0.035, -GUARD), knuckles := true) -> void:
	var upper: int = b._i_ua_r if side == 1 else b._i_ua_l
	var chest: RigidBody3D = b.parts[b._i_chest]
	shoulder = chest.global_transform * b.anchor_parent[upper]
	if not is_instance_valid(body):
		_build(b, shoulder + basis * rest, chest.linear_velocity, spec)
	var lower: int = b._i_la_r if side == 1 else b._i_la_l
	var wrist: Vector3 = b._hand_r_local if side == 1 else b._hand_l_local
	reach = b.anchor_parent[lower].length() + wrist.length() + (float(spec.tip_ahead_m) if knuckles else 0.0) - 0.002
	goal = shoulder + basis * offset.limit_length(TARGET_DEPTH)
	incident = body.linear_velocity
	var arm := body.global_position - shoulder
	at_limit = arm.length() >= reach
	if at_limit:
		var normal := arm.normalized()
		var shoulder_speed := chest.linear_velocity + chest.angular_velocity.cross(shoulder - chest.global_position)
		var outward := (body.linear_velocity - shoulder_speed).dot(normal)
		body.global_position = shoulder + normal * reach
		if outward > 0.0:
			body.linear_velocity -= normal * outward


func drive(strength: float, dt: float) -> void:
	# A force-limited elastic muscle. Request one impulse beyond current
	# velocity in the direction of pull. There is no arrival-speed curve.
	var error := goal - body.global_position
	var pull := (error * (STIFFNESS + 1050.0 * error.length())).limit_length(EFFORT * strength)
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
