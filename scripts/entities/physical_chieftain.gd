extends RefCounted
## Transient drive for the local Chieftain. The capsule still resolves world collisions.
const Arena = preload("res://scripts/core/arena_rules.gd")
const GeometryData = preload("res://scripts/entities/weapon_geometry.gd")
const Gathering = preload("res://scripts/core/player_gathering.gd")
const Interaction = preload("res://scripts/entities/player_interaction.gd")
const Solid = preload("res://scripts/entities/solid_weapon_melee.gd")
const KICK_COST := 18.0
const KICK_TIME := 0.72
var desired := Vector3.ZERO
var carried := false
var _command := Vector3.ZERO
var _unstable := 0.0
var _shove_window := 0.0
var _grace := 0.0
var _braced := false
var _previous_root := Vector3.INF
var arm_speed := 1.0
var arm_strength := 1.0
var grips: Array[Dictionary] = [{}, {}]
var front := 0
var foot_goal := Vector3.ZERO
var kick_time := KICK_TIME
var kick_speed := 0.0
var _landed := false
var _heading := Basis.IDENTITY
var _previous := Vector3.ZERO
var _eye_offset := Vector3.ZERO
var _contact := Solid.new()


func advance(p, delta: float, input: bool) -> void:
	var u: CharacterBody3D = p.leader_unit
	if u.is_wounded:
		cancel()
		return
	GameState.physical_tiers.ensure_chieftain(GameState, u, self)
	var b: Node = u._physical_body
	if not is_instance_valid(b):
		return
	desired = Vector3.ZERO
	var handoff: bool = p.is_mounted() or p._dash_timer > 0.0 or p.is_foot_airborne() or p._chieftain_combat.aerial
	# Detect even short scripted placements between controller ticks. A small
	# displacement after recovery otherwise looks like a fresh stance push.
	var moved := false
	if _previous_root.is_finite():
		var displacement := _previous_root.distance_to(u.global_position)
		# A short placement can interrupt a walk. Leave stance and arm
		# recovery alone for small floor corrections while standing.
		var walk_stopped := not _command.is_zero_approx() and u.velocity.is_zero_approx()
		moved = displacement > 0.30 or (walk_stopped and displacement > 0.01)
	_previous_root = u.global_position
	if b.steps == 0 or handoff != carried or moved or b._unit_prev_pos.distance_to(u.global_position) > 0.75:
		var was_carried := carried
		var pre_vel := Vector3(u.velocity.x, 0.0, u.velocity.z)
		_eye_offset = Vector3.ZERO
		carried = handoff
		if b.recovery == null:
			_command = Vector3.ZERO
			_grace = 0.35
			_shove_window = 0.0
			_unstable = 0.0
			b.reset_to_targets()
			b._unit_prev_pos = u.global_position
			floor_contact(b, not carried)
			# Preserve sensible horizontal momentum across jump landings and roll exits instead of stopping dead.
			if was_carried and not carried and not moved and not u.knocked_down and not u.is_staggered() and not p.is_mounted():
				var held_dir: Vector3 = p._held_direction() if input else Vector3.ZERO
				var cap_spd: float = p.ground_target_speed(input, held_dir)
				var carry := Vector3.ZERO
				var pre_spd := pre_vel.length()
				if not held_dir.is_zero_approx() and pre_spd > 0.05:
					var align := (pre_vel / pre_spd).dot(held_dir)
					if align > 0.0:
						carry = held_dir * minf(pre_spd * lerpf(0.55, 0.98, align), cap_spd)
				elif held_dir.is_zero_approx() and pre_spd > 0.05:
					carry = pre_vel.limit_length(cap_spd * 0.28)
				if not carry.is_zero_approx():
					_command = carry
					desired = carry
					b.seed_horizontal_velocity(carry)
					u.velocity.x = carry.x
					u.velocity.z = carry.z
	if u.knocked_down:
		_grace = 1.0
		_command = Vector3.ZERO
		_shove_window = 0.0
	if carried or u.knocked_down or not input or p.is_build_mode:
		cancel()
		return
	var level := GeometryData.chieftain_level(u, GameState)
	var reserve := clampf(p.get_stamina() / 100.0, 0.0, 1.0)
	arm_speed = GeometryData.level_speed_mult(level) * lerpf(0.74, 1.0, reserve)
	arm_strength = GeometryData.level_speed_mult(level) * lerpf(0.58, 1.0, reserve)
	for side in 2:
		if holding(side):
			_pull(b, side, delta)
	if kicking():
		kick_time += delta
		var foot := _foot(b, front) - _heading.z * 0.09
		if not _landed and kick_time > 0.12 and kick_time < 0.58:
			var speed := (foot - _previous).dot(-_heading.z) / maxf(delta, 0.001)
			if speed > 0.35:
				_strike(u, _previous, foot, speed)
		_previous = foot


# Only the two lower legs need live floor friction. The main capsule
# handles navigation and the swept foot tests supply the hit response.
func floor_contact(b, enabled: bool) -> void:
	if enabled:
		b.add_exception(b.unit)
		for other in GameState.spatial_index.query_units_in_radius(b.unit.global_position, 2.5):
			b.add_exception(other)
	for index in [b._i_ll_l, b._i_ll_r]:
		b.parts[index].collision_mask = 1 if enabled else 0


func follow_body(u: CharacterBody3D, dt: float, direction: Vector3) -> void:
	var b: Node = u._physical_body
	if carried or u.knocked_down or dt <= 0.0:
		return
	# Input drives the next muscle solve. Only measured core travel moves the
	# capsule. Never feed the decelerating capsule back as fresh stick input.
	if not direction.is_zero_approx():
		desired = Vector3(u.velocity.x, 0, u.velocity.z)
	var travel := Vector3.ZERO
	if not desired.is_zero_approx() or b._stance_pushed or b._step_side >= 0 or not _command.is_zero_approx():
		var center := Vector3.ZERO
		for i in b._core_idx:
			var part: RigidBody3D = b.parts[i]
			var mass: float = b.masses[i]
			center += (part.transform * (b.com_local[i] as Vector3)) * mass
			travel += part.linear_velocity * mass
		var offset: Vector3 = b._cached_target_com - b._cap_unit_pos
		var error: Vector3 = center * b._core_mass_inv - u.global_position - offset
		travel = travel * b._core_mass_inv + error * 12.0
		travel = travel.slide(Vector3.UP).limit_length(12.0)
	u.velocity.x = travel.x
	u.velocity.z = travel.z


func after_move(u: CharacterBody3D) -> void:
	# Compare the next tick with where the capsule actually finished.
	_previous_root = u.global_position
	var b: Node = u._physical_body
	if carried or u.knocked_down or not is_instance_valid(b) or not u.is_on_wall():
		return
	# Only the capsule collides with the wall. Transfer its normal
	# reaction to the core, preserving lateral travel and joint motion.
	var normal := u.get_wall_normal().slide(Vector3.UP).normalized()
	var momentum := Vector3.ZERO
	for i in b._core_idx:
		var part: RigidBody3D = b.parts[i]
		momentum += part.linear_velocity * b.masses[i]
	var inward: float = momentum.dot(normal) * b._core_mass_inv
	if inward < 0.0:
		for i in b._core_idx:
			b.parts[i].apply_central_impulse(-normal * inward * b.masses[i])
	desired -= normal * minf(0.0, desired.dot(normal))
	_command -= normal * minf(0.0, _command.dot(normal))
	# Don't carry an uphill tangent into the air after a blocked step.
	if u.velocity.y > 0.0:
		u.velocity.y = 0.0
		u.apply_floor_snap()
		_previous_root = u.global_position


func steer(dt: float, error: Vector3) -> Vector3:
	# Reduce drive into a wall when the grounded capsule cannot follow the core.
	var lag := error.slide(Vector3.UP)
	if lag.length() > 0.10:
		var normal := lag.normalized()
		desired -= normal * minf(0.0, normal.dot(desired))
		_command -= normal * minf(0.0, normal.dot(_command))
	# On a reversal the core still has to turn under its own ground force.
	# Ramping the target through zero as well drives it the wrong way.
	if desired.dot(_command) < 0.0:
		_command = desired
	var braking := (_command - desired).dot(_command) > 0.0
	_command = _command.move_toward(desired, dt * (34.0 if braking else 20.0))
	return _command


func brace(big_hit: bool) -> void:
	if big_hit:
		_shove_window = 0.5
		_braced = GameState.player_controller.get_stamina() > 0.0


func balance_step(b, dt: float, pos: Vector3, velocity: Vector3) -> void:
	_grace = maxf(_grace - dt, 0.0)
	_shove_window = maxf(_shove_window - dt, 0.0)
	if _grace > 0.0 or b._teleport_grace > 0:
		return
	# During a voluntary turn the requested velocity can be opposite
	# to actual travel. Measure slip against the moving capsule until
	# a shove calls for balance relative to the intended gait.
	var reference: Vector3 = _command if _shove_window > 0.0 else b.unit.velocity
	var excess := (velocity - reference).slide(Vector3.UP)
	var hip: Vector3 = b._xf[0].origin
	var trunk: Vector3 = b._xf[b._i_chest].origin - hip
	var tilt := rad_to_deg(trunk.angle_to(Vector3.UP))
	var drop: float = b.targets[0].origin.y + b.unit.global_position.y - b._cap_unit_pos.y - hip.y
	var capture := (pos + excess * 0.26).slide(Vector3.UP)
	var left := _foot(b, 0).slide(Vector3.UP)
	var right := _foot(b, 1).slide(Vector3.UP)
	var miss := capture.distance_to(Geometry3D.get_closest_point_to_segment(capture, left, right))
	var strain := maxf(inverse_lerp(24.0, 52.0, tilt), inverse_lerp(0.14, 0.36, drop))
	if excess.length() > 0.8:
		strain = maxf(strain, inverse_lerp(0.52, 0.92, miss))
	b.balance *= lerpf(1.0, 0.62 if _braced else 0.40, clampf(strain, 0.0, 1.0))
	var critical := tilt > 38.0 or drop > 0.26 or (miss > 0.80 and excess.length() > 1.8)
	var decay := 6.0 if (not critical and excess.length() < 0.55 and tilt < 20.0) else 2.5
	_unstable = _unstable + dt if critical else maxf(0.0, _unstable - dt * decay)
	# Bracing is decided at impact. An exhausted walk, missed kick or landing
	# alone must never floor the player.
	if _unstable >= 0.14 and _shove_window > 0.0 and not _braced and GameState.player_controller.get_stamina() <= 0.0:
		GameState.player_controller.interrupt_leader_attack()
		b.go_limp(false)


func eye(b, base: Vector3, dt: float, reduced: bool) -> Vector3:
	if carried or not b.ready_targets:
		return base
	var chest: Vector3 = b.parts[b._i_chest].global_position
	var offset: Vector3 = chest - b.unit.global_position - (b.targets[b._i_chest].origin - b._cap_unit_pos)
	if b.unit.knocked_down:
		offset = chest + Vector3.UP * 0.24 - base
	else:
		offset = offset.limit_length(0.22)
		if reduced:
			offset *= 0.25
	_eye_offset = _eye_offset.lerp(offset, 1.0 - exp(-dt * (7.0 if reduced else 15.0)))
	return base + _eye_offset


func cancel() -> void:
	desired = Vector3.ZERO
	kick_time = KICK_TIME
	release(0)
	release(1)


func holding(side: int) -> bool:
	return not grips[side].is_empty()


func release(side: int) -> void:
	var g := grips[side]
	if g.get("kind") == "item" and is_instance_valid(g.visual):
		g.visual.transform = g.home
	g.clear()


func clinching() -> bool:
	return holding(0) and holding(1) and grips[0].target == grips[1].target and grips[0].kind != "item"


func _ready_on_foot(p) -> bool:
	return p._can_use_melee() and not carried and p._dash_timer <= 0.0 and not p.is_mounted() and is_instance_valid(p.leader_unit._physical_body)


func _opponent(u: CharacterBody3D, other: CharacterBody3D) -> bool:
	return (other != u and not other.is_dead and Arena.allows_attack(u, other)
		and GameState.is_hostile(u.faction_id, other.faction_id)
		and not GameState.has_truce(u.faction_id, other.faction_id))


func grab(p, side: int) -> void:
	if not _ready_on_foot(p) or holding(side):
		return
	var u: CharacterBody3D = p.leader_unit
	if (side == 1 and u.get_equipped_weapon_id() != "UNARMED") or (side == 0 and u.get_equipped_offhand_id() != "NONE"):
		return
	var solid: RefCounted = p._chieftain_combat.solid
	if solid != null and solid.is_arm_active(side):
		return
	var facing := Basis(Vector3.UP, deg_to_rad(p.cam_yaw))
	var reach := u.global_position + Vector3.UP * 1.1 - facing.z * 0.62 + facing.x * (-0.23 if side == 0 else 0.23)
	# Pick a single opponent before promotion. A grab in a crowd should
	# never evict multiple fighters or build more than one body.
	var opponent: CharacterBody3D
	var nearest := INF
	for other in GameState.spatial_index.query_units_in_radius(u.global_position, 1.65):
		if not _opponent(u, other) or other.knocked_down:
			continue
		var at: Vector3 = other.global_position + Vector3.UP
		var distance := reach.distance_squared_to(at)
		if distance >= nearest or not _clear(p, at):
			continue
		opponent = other
		nearest = distance
	var best := 0.58
	if opponent != null and GameState.physical_tiers.promote_now(GameState, opponent):
		var body: Node = opponent._physical_body
		for idx in [body._i_la_r, body._i_la_l, body._i_ua_l, body._i_ua_r]:
			var part: RigidBody3D = body.parts[idx]
			var pt := part.global_transform * (body.com_local[idx] as Vector3)
			var weapon: bool = idx == body._i_la_r and opponent.get_equipped_weapon_id() != "UNARMED" and body.rig.measure_melee_weapon()
			if weapon:
				var shaft: PackedVector3Array = body.rig.weapon_segment()
				pt = Geometry3D.get_closest_point_to_segment(reach, shaft[0], shaft[1])
			var distance := reach.distance_to(pt)
			if distance < best:
				best = distance
				grips[side] = {"kind": "weapon" if weapon else "limb", "target": opponent, "part": part, "local": part.to_local(pt)}
	if holding(side):
		return
	for item in GameState.resources_container.get_children():
		if not Gathering.is_hand_node(item) or not Interaction.can_harvest_node(p, item):
			continue
		var gap: float = (reach - item.global_position).slide(Vector3.UP).length()
		if (gap < best and absf(item.global_position.y - u.global_position.y) < 0.8
				and item != grips[1 - side].get("target") and _clear(p, item.global_position + Vector3.UP * 0.15)):
			var visual := item.get_node("Pivot/Visual") as Node3D
			best = gap
			grips[side] = {"kind": "item", "target": item, "visual": visual, "home": visual.transform}


func _clear(p, point: Vector3) -> bool:
	var start: Vector3 = p.leader_unit.global_position + Vector3.UP
	return _contact._sweep_wall(p, start, start, start, start, point, 0.04).is_empty()


func _pull(b, side: int, dt: float) -> void:
	var g := grips[side]
	if (not is_instance_valid(g.target) or (side == 1 and b.unit.get_equipped_weapon_id() != "UNARMED")
			or (side == 0 and b.unit.get_equipped_offhand_id() != "NONE")):
		release(side)
		return
	var hand: Vector3 = b.hand_l_world_transform().origin if side == 0 else b.hand_r_world_transform().origin
	if g.kind == "item":
		# Hold only the mesh. The stable resource id, gather range and save
		# position stay at the pile until the existing Interact authority pays it.
		if not is_instance_valid(g.visual) or not Interaction.can_harvest_node(GameState.player_controller, g.target):
			release(side)
		else:
			g.visual.global_position = hand
		return
	if not is_instance_valid(g.part) or not _opponent(b.unit, g.target) or g.target.knocked_down:
		release(side)
		return
	var part: RigidBody3D = g.part
	var point := part.to_global(g.local)
	var error := point - hand
	if error.length() > 1.25 or not _clear(GameState.player_controller, point):
		release(side)
		return
	var arm: RigidBody3D = b.parts[b._i_la_l if side == 0 else b._i_la_r]
	var impulse := (error * 470.0 + (part.linear_velocity - arm.linear_velocity) * 15.0).limit_length(165.0 * arm_strength) * dt
	arm.apply_impulse(impulse, hand - arm.global_position)
	part.apply_impulse(-impulse, point - part.global_position)
	if g.kind == "weapon" or clinching():
		g.target._stagger_remaining = maxf(g.target._stagger_remaining, 0.08)
		if g.target._npc_melee_swing != null:
			g.target._interrupt_attack_for_stagger()


func _foot(b, side: int) -> Vector3:
	return b.parts[b._i_ll_l].transform * b._foot_l_local if side == 0 else b.parts[b._i_ll_r].transform * b._foot_r_local


func kicking() -> bool:
	return kick_time < KICK_TIME


func kick(p) -> void:
	if not _ready_on_foot(p) or kicking() or not p._chieftain_combat.spend(KICK_COST):
		return
	_heading = Basis(Vector3.UP, deg_to_rad(p.cam_yaw))
	var b: Node = p.leader_unit._physical_body
	front = 0 if (_foot(b, 0) - _foot(b, 1)).dot(-_heading.z) >= 0.0 else 1
	_previous = _foot(b, front) - _heading.z * 0.09
	kick_time = 0.0
	kick_speed = 0.0
	_landed = false


func held_drive() -> RefCounted:
	if not is_instance_valid(GameState.player_controller):
		return null
	var solid: RefCounted = GameState.player_controller._chieftain_combat.solid
	if solid == null or not solid.k1j or (solid.weapon_id != "UNARMED" and solid.haft == null) or not solid.any_active():
		return null
	return solid


func pose(b, facing: Basis) -> void:
	var solid := held_drive()
	if solid != null:
		var turn := 0.0
		var lean := 0.0
		if solid.haft != null:
			turn = (solid.haft.REST_YAW * solid.haft.hand.sign_x - solid.haft.yaw) * 0.48
			if solid.haft.thrust:
				turn = (solid.haft.depth + 0.14) * solid.haft.hand.sign_x * 0.78
			lean = maxf(0.0, -solid.haft.hand.offset.z - 0.36) * 0.54
			if solid.haft.thrust:
				lean = maxf(0.0, solid.haft.depth + 0.14) * 0.38
		for hand in solid.fists:
			if hand == null:
				continue
			var extension := maxf(0.0, -hand.offset.z - hand.GUARD)
			# Straight punches drive shoulder protraction + forward boxing lean;
			# wide hooks wind the torso back then snap it across the centerline.
			turn += extension * hand.sign_x * 1.18 - hand.offset.x * 0.78
			lean = maxf(lean, extension * 0.58 + maxf(0.0, -hand.offset.y - 0.06) * 0.45)
		var twist_ang := clampf(turn, -0.64, 0.64) if solid.twist_enabled else 0.0
		var bend_ang := clampf(lean, 0.0, 0.44)
		var right_axis := facing.x.normalized()
		# Split torso twist and forward lean across Spine and Chest so the Spine PD co-rotates
		# into the blow instead of counter-twisting under Chest motor reaction torque.
		var spine_twist := Quaternion(Vector3.UP, twist_ang * 0.36)
		var spine_bend := Quaternion(right_axis, -bend_ang * 0.36)
		b.goals[b._i_spine] = spine_twist * spine_bend * b.goals[b._i_spine]
		var chest_twist := Quaternion(Vector3.UP, twist_ang)
		var chest_bend := Quaternion(right_axis, -bend_ang)
		b.goals[b._i_chest] = chest_twist * chest_bend * b.goals[b._i_chest]
		b._dirty_mask |= (1 << b._i_spine) | (1 << b._i_chest)
		# Track the live K1j hand grip(s) with matched elbow pole, same-tick priority and 1-step
		# velocity feedforward at 60 Hz so physical arm capsules stay locked to fast swings.
		var combat: RefCounted = GameState.player_controller._chieftain_combat if is_instance_valid(GameState.player_controller) else null
		var swing_b: Basis = combat.swing_basis if combat != null else facing
		var shared: bool = solid.shared_haft()
		var primary: int = solid.primary_side()
		var now_tick := Engine.get_physics_frames()
		var stopped_now: bool = (combat != null and float(combat.hitstop_remaining) > 0.0) or (int(solid.last_contact_tick) >= now_tick - 1)
		const LEAD_DT := (1.0 / 60.0) * 0.90
		for side in 2:
			var driver: int = primary if shared else side
			if not solid.arm_active[driver] or not solid.world_ready[driver]:
				continue
			if not shared and side != driver:
				continue
			var hand_target: Vector3 = solid.world_grip[driver]
			var hand_vel: Vector3 = swing_b * (solid.hand_vel_local[driver] as Vector3)
			var pole_b: Basis = b.unit.global_basis
			if solid.haft != null or (solid.active_weapon_for_side(driver) != "UNARMED"):
				pole_b = swing_b
				if shared and side == 0 and solid.haft != null:
					var shaft: Vector3 = solid.world_tip[driver] - solid.world_grip[driver]
					var shaft_dir := shaft.normalized() if shaft.length_squared() > 1e-6 else -swing_b.z
					hand_target = solid.world_grip[driver] + shaft_dir * float(solid.haft.spacing)
					if is_instance_valid(solid.haft.weapon):
						hand_vel = solid.haft.velocity_at(hand_target)
				if is_instance_valid(b.rig) and b.rig.get("last_solid_wrist_tick") != null:
					var wtick: int = int(b.rig.last_solid_wrist_tick[side])
					if wtick >= 0 and (now_tick - wtick) <= 2:
						var wpos: Vector3 = b.rig.last_solid_wrist_world[side]
						if wpos.is_finite() and wpos.distance_to(hand_target) < 0.22:
							hand_target = wpos
			if not stopped_now:
				hand_target += hand_vel.limit_length(12.0) * LEAD_DT
			b.apply_arm_ik(side, hand_target, pole_b, 1.0, true, true)
	elif is_instance_valid(GameState.player_controller):
		var def_solid: RefCounted = GameState.player_controller._chieftain_combat.solid
		if def_solid != null and not def_solid.k1j and def_solid.weapon_id == "UNARMED" and def_solid.any_active() and def_solid.twist_enabled:
			# Whole-body boxing rotation for default unarmed jabs & sweeping hooks (driven purely by live fist yaw/depth/arc).
			var turn := 0.0
			var lean := 0.0
			var depth_max := float(GeometryData.spec_for("UNARMED")["thrust_depth_m"])
			for side in 2:
				if not def_solid.is_arm_active(side):
					continue
				var sign_x := 1.0 if side == 1 else -1.0
				var drive := clampf(float(def_solid.cur_depth[side]) / maxf(depth_max, 0.01), 0.0, 1.0)
				var yaw: float = float(def_solid.cur_yaw[side])
				var hook: float = float(def_solid.cur_hook[side])
				# Wind-up rotates the torso toward the punching side; inward sweep/jab snaps Spine + Chest across the target.
				turn += sign_x * drive * 0.28 - yaw * lerpf(0.24, 0.56, hook)
				lean = maxf(lean, drive * 0.20 + hook * 0.10)
			var twist_ang := clampf(turn, -0.58, 0.58)
			var bend_ang := clampf(lean, 0.0, 0.30)
			var right_axis := facing.x.normalized()
			b.goals[b._i_spine] = Quaternion(Vector3.UP, twist_ang * 0.38) * Quaternion(right_axis, -bend_ang * 0.38) * b.goals[b._i_spine]
			b.goals[b._i_chest] = Quaternion(Vector3.UP, twist_ang) * Quaternion(right_axis, -bend_ang) * b.goals[b._i_chest]
			b._dirty_mask |= (1 << b._i_spine) | (1 << b._i_chest)
	for side in 2:
		if not holding(side):
			continue
		var upper: int = b._i_ua_l if side == 0 else b._i_ua_r
		var lower: int = b._i_la_l if side == 0 else b._i_la_r
		var goal: Vector3 = b.unit.global_position + Vector3.UP * 1.1 - facing.z * 0.52 + facing.x * (-0.24 if side == 0 else 0.24)
		var grip := grips[side]
		if grip.kind != "item" and is_instance_valid(grip.part):
			goal = grip.part.to_global(grip.local)
		var shoulder: Vector3 = b._xf[b._i_chest] * b.anchor_parent[upper]
		var axis: Vector3 = b.goals[upper] * b.anchor_parent[lower]
		var turn := Quaternion(axis.normalized(), (goal - shoulder).normalized())
		b.goals[upper] = turn * b.goals[upper]
		b.goals[lower] = turn * b.goals[lower]
		b._dirty_mask |= (1 << upper) | (1 << lower)
	if not kicking():
		return
	# Chamber, extend, retract, plant. Both leg muscles and ankle drive follow the same point.
	var lift := smoothstep(0.0, 0.18, kick_time) * (1.0 - smoothstep(0.44, KICK_TIME, kick_time))
	var reach := smoothstep(0.14, 0.32, kick_time) * (1.0 - smoothstep(0.39, 0.60, kick_time))
	foot_goal = b.unit.global_position + _heading * Vector3(-0.12 if front == 0 else 0.12,
		0.08 + 0.50 * lift + 0.32 * reach, -0.23 * lift - 0.76 * reach)
	b._apply_step_leg_ik(front, foot_goal, _heading, lift)


func _strike(u: CharacterBody3D, start: Vector3, end: Vector3, speed: float) -> void:
	var dir := -_heading.z
	var wall := _contact._sweep_wall(GameState.player_controller, u.global_position + Vector3.UP * 0.8, start, start, start, end, 0.10)
	if not wall.is_empty():
		_landed = true
		kick_time = 0.44
		return
	for other in GameState.spatial_index.query_units_in_radius(u.global_position, 1.9):
		if not _opponent(u, other):
			continue
		var shield := _contact._shield_contact(other, start, end, start, 0.14)
		var hit := _contact._human_body_contact(other, start, start, start, end, start, end, 0.19)
		if hit.is_empty() and shield.is_empty():
			continue
		_landed = true
		kick_speed = speed
		var force := clampf(speed * 3.2, 2.0, 22.0)
		if not shield.is_empty():
			if is_instance_valid(other._physical_body):
				other._physical_body.apply_shield_block_impulse(dir, force)
			other._knockback_vel = dir * force * 0.17
		else:
			other.take_damage(force * 0.65, u, u.faction_id, {"physical_momentum": force,
				"strength_band": 3 if force >= 16.0 else 2, "physical_knockback_speed": force * 0.23},
				dir, int(hit.get("zone", GameData.HitZone.TORSO)), hit)
		return
