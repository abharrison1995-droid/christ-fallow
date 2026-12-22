extends RefCounted
## K1j. The grip is the same driven mass as a fist. A second, freely
## rotating Jolt body is pinned to it at the purchase, not at its centre.
const Hand = preload("res://scripts/entities/physical_fist.gd")
const Geometry = preload("res://scripts/entities/weapon_geometry.gd")
const REST := Vector3(-0.075, 0.055, -0.36)
const REST_YAW := 0.42
const REST_PITCH := 0.08

var hand := Hand.new()
var weapon: RigidBody3D
var joint: Generic6DOFJoint3D
var yaw := REST_YAW
var pitch := REST_PITCH
var aim := Vector3.ZERO
var spacing := 0.0
var driver := -1
var motor_frame := Basis.IDENTITY
var hand_side := 1
var thrust := false
var depth := 0.0
var slide := 0.0
var blade := false
var edge_basis := Basis.IDENTITY
var lever := 1.0


static func accepts(spec: Dictionary) -> bool:
	return spec.get("frame") in ["STONE_SPEAR", "GREAT_SPEAR", "WOODEN_CLUB", "WAR_CLUB", "GLOOM_CLUB",
		"FLINT_DIRK", "DEEP_SHIV", "OBSIDIAN_CLEAVER"]


func _init(side := 1) -> void:
	hand_side = side
	hand.raise(side)
	yaw *= hand.sign_x
	hand.offset = REST
	hand.offset.x *= hand.sign_x


func set_thrust(pressed: bool) -> void:
	if thrust == pressed:
		return
	thrust = pressed
	if thrust:
		# Change the goal only. The wrist and the point keep their momentum.
		depth = -0.14
		yaw = -0.06 * hand.sign_x
		pitch = 0.0
		_thrust_goal()


func _thrust_goal() -> void:
	hand.offset = Vector3(-0.15 * hand.sign_x + yaw * 0.23, 0.015, -0.34 - depth)


func drag(relative: Vector2) -> void:
	if thrust:
		yaw = clampf(yaw + relative.x * 0.003, -0.60, 0.60)
		depth = clampf(depth - relative.y * 0.0042, -0.24, 0.38)
		_thrust_goal()
		return
	yaw = clampf(yaw + relative.x * 0.009, -1.65, 1.65)
	pitch = clampf(pitch - relative.y * 0.007, -1.18, 1.35)
	hand.offset.x = hand.sign_x * clampf(REST.x + (yaw * hand.sign_x - REST_YAW) * 0.32, -0.59, 0.41)
	hand.offset.y = REST.y + (pitch - REST_PITCH) * 0.31
	hand.offset.z = REST.z - absf(yaw * hand.sign_x - REST_YAW) * 0.14 - absf(pitch - REST_PITCH) * 0.08


func _build(b, spec: Dictionary, basis: Basis) -> void:
	blade = spec.edge != Vector3.ZERO
	# The wrist has less leverage on a short blade. Keep Jolt's actual
	# mass and inertia, including differences within a recipe family.
	if blade:
		lever = minf(1.0, float(spec.length_m))
	spacing = spec.second_grip_offset
	weapon = RigidBody3D.new()
	weapon.name = "HeldHaft"
	weapon.mass = spec.mass_kg
	weapon.gravity_scale = 0.0
	# Constant passive joint losses, independent of the mouse and target.
	weapon.angular_damp = 4.0
	hand.body.linear_damp = 4.0
	weapon.can_sleep = false
	weapon.collision_mask = 0
	weapon.collision_layer = 0
	# Uniform shaft and binding plus a concentrated head. Local +Y is
	# the point. Parallel-axis theorem about the assembled centre of mass.
	var length: float = spec.length_m
	var head: float = spec.head_kg
	var shaft := weapon.mass - head
	var mid := float(spec.tip_ahead_m) - length * 0.5
	var point := float(spec.tip_ahead_m) - float(spec.head_radius)
	var balance := (shaft * mid + head * point) / weapon.mass
	var transverse := shaft * (length * length / 12.0 + pow(mid - balance, 2)) + head * pow(point - balance, 2)
	weapon.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	weapon.center_of_mass = Vector3.UP * balance
	weapon.inertia = Vector3(transverse, 0.5 * weapon.mass * pow(float(spec.head_radius), 2), transverse)
	var shape := CollisionShape3D.new()
	var rod := CapsuleShape3D.new()
	rod.radius = spec.haft_radius
	rod.height = length
	shape.shape = rod
	shape.position.y = mid
	weapon.add_child(shape)
	b.add_child(weapon)
	var stance := Basis(Quaternion(Vector3.UP, aim))
	if blade:
		var edge := (-basis.x * hand.sign_x).slide(aim).normalized()
		stance = Basis(edge, aim, edge.cross(aim))
	weapon.global_transform = Transform3D(stance, hand.body.global_position)
	weapon.linear_velocity = hand.body.linear_velocity
	joint = Generic6DOFJoint3D.new()
	b.add_child(joint)
	joint.global_position = hand.body.global_position
	for axis in ["x", "y", "z"]:
		joint.call("set_flag_" + axis, Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT, true)
		joint.call("set_flag_" + axis, Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT, false)
		joint.call("set_flag_" + axis, Generic6DOFJoint3D.FLAG_ENABLE_MOTOR, true)
	motor_frame = weapon.global_basis.inverse()
	joint.node_a = joint.get_path_to(hand.body)
	joint.node_b = joint.get_path_to(weapon)


func grip() -> Vector3:
	return weapon.global_position + weapon.global_basis.y * slide


func sample(b, basis: Basis, spec: Dictionary, paired: bool, side: int, purchase: float) -> void:
	# The support arm needs room to extend. Chamber the rear hand
	# behind the shoulder on a long two-hand spear.
	var forward_grip: float = spec.second_grip_offset if paired and spec.second_grip_offset > 0.0 else 0.0
	var rest := REST
	rest.x *= hand.sign_x
	if thrust:
		rest = Vector3(-0.164 * hand.sign_x, 0.015, -0.20 + forward_grip)
		hand.offset.z = -0.34 - depth + forward_grip
	hand.sample(b, hand_side, basis, Geometry.spec_for("UNARMED"), rest, false)
	if not is_instance_valid(weapon):
		# A drag in the button-down tick must still start from guard.
		aim = basis * Vector3(hand.sign_x * sin(REST_YAW) * cos(REST_PITCH), sin(REST_PITCH), -cos(REST_YAW) * cos(REST_PITCH))
		if thrust:
			aim = basis * Vector3(-0.06 * hand.sign_x, 0.0, -1.0).normalized()
		_build(b, spec, basis)
	if slide != purchase:
		# Regrip along the existing shaft. Move the purchase only. The
		# rod stays at its integrated pose with unchanged momentum.
		slide = purchase
		joint.node_b = NodePath()
		hand.body.global_position = grip()
		joint.global_position = grip()
		motor_frame = weapon.global_basis.inverse()
		joint.node_b = joint.get_path_to(weapon)
	if spec.frame in ["FLINT_DIRK", "DEEP_SHIV"]:
		# The held rod has no collision mask. Resolve contact with the
		# wielder before publishing the same pose to the sweep and wrists.
		var point := weapon.to_global(spec.model_point)
		for i in b.parts.size():
			var xf: Transform3D = b.parts[i].global_transform
			var near := Geometry3D.get_closest_point_to_segment(point, xf * b.anchor_child[i], xf * b.tail_local[i])
			var overlap: float = b.part_radius[i] + 0.012 - point.distance_to(near)
			if overlap > 0.0:
				var normal := near.direction_to(point)
				stop(point, normal, overlap)
				point += normal * overlap
	edge_basis = weapon.global_basis
	aim = basis * Vector3(sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
	# Preserve the pin when the arm reaches full extension.
	if hand.at_limit:
		weapon.global_position += hand.body.global_position - grip()
		weapon.linear_velocity += hand.body.linear_velocity - hand.raw_incident
	if paired:
		var chest: RigidBody3D = b.parts[b._i_chest]
		var shoulder: Vector3 = chest.global_transform * b.anchor_parent[b._i_ua_l]
		var reach: float = b.anchor_parent[b._i_la_l].length() + b._hand_l_local.length() - 0.002
		# A shared purchase must be reachable by both arms. An impossible
		# rear-hand target would keep levering the point away from the aim.
		var support := shoulder - aim * spacing
		if thrust:
			hand.goal = hand.shoulder.lerp(shoulder, 0.5) + basis * Vector3(yaw * 0.23, hand.offset.y, hand.offset.z)
		elif side == 0:
			# The left hand steers its own purchase. Keep the same rear pin
			# when changing buttons so no new weapon enters the sweep.
			var offset := hand.offset
			offset.x -= 2.0 * REST.x
			hand.goal = support + basis * offset.limit_length(reach)
			hand.goal = hand.shoulder + (hand.goal - hand.shoulder).limit_length(hand.reach)
		hand.goal = support + (hand.goal - support).limit_length(reach)
		var front := grip() + weapon.global_basis.y * spacing
		var arm := front - shoulder
		if arm.length() > reach:
			var normal := arm.normalized()
			var shift := normal * (reach - arm.length())
			weapon.global_position += shift
			hand.body.global_position += shift
			var motion := chest.linear_velocity + chest.angular_velocity.cross(shoulder - chest.global_position)
			var outward := maxf(0.0, (velocity_at(front + shift) - motion).dot(normal))
			weapon.linear_velocity -= normal * outward
			hand.body.linear_velocity -= normal * outward


func velocity_at(point: Vector3) -> Vector3:
	return weapon.linear_velocity + weapon.angular_velocity.cross(point - weapon.to_global(weapon.center_of_mass))


func drive(strength: float, dt: float) -> void:
	hand.drive(strength, dt)
	var axis := weapon.global_basis.y
	var error := axis.cross(aim).normalized() * axis.angle_to(aim)
	var torque := (error * 42.0).limit_length(48.0 * strength) * lever * lever
	# Jolt's angular motor takes parent minus child in joint space.
	var frame := (weapon.global_basis * motor_frame).inverse()
	var request := -(frame * (weapon.angular_velocity + weapon.get_inverse_inertia_tensor() * torque * dt))
	torque = frame * torque
	for i in 3:
		var setter: String = "set_param_" + ["x", "y", "z"][i]
		joint.call(setter, Generic6DOFJoint3D.PARAM_ANGULAR_DRIVE_TORQUE_LIMIT, absf(torque[i]))
		joint.call(setter, Generic6DOFJoint3D.PARAM_ANGULAR_MOTOR_TARGET_VELOCITY, request[i])


func stop(point: Vector3, normal: Vector3, clearance: float) -> void:
	var arm := point - weapon.to_global(weapon.center_of_mass)
	var closing := minf(velocity_at(point).dot(normal), 0.0)
	var spin := weapon.get_inverse_inertia_tensor() * arm.cross(normal)
	var impulse := -closing / (1.0 / weapon.mass + normal.dot(spin.cross(arm)))
	weapon.linear_velocity += normal * impulse / weapon.mass
	weapon.angular_velocity += spin * impulse
	weapon.global_position += normal * clearance
	# A deep stop can push the whole pin past shoulder reach. Keep the
	# contact plane fixed and solve the remaining reach along its tangent.
	var offset := grip() - hand.shoulder
	if offset.length_squared() > hand.reach * hand.reach:
		var separation := clampf(offset.dot(normal), -hand.reach, hand.reach)
		var radius := sqrt(maxf(0.0, hand.reach * hand.reach - separation * separation))
		weapon.global_position += normal * separation + offset.slide(normal).limit_length(radius) - offset
	hand.stop(grip(), normal)


func release() -> void:
	for node in [joint, weapon]:
		if is_instance_valid(node):
			node.get_parent().remove_child(node)
			node.queue_free()
	hand.release()
