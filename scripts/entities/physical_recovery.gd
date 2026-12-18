extends RefCounted
## One interruption of the normal Tier A drive. No new bodies or joints.

const REST := 0.9
const BLEND := 0.25
var elapsed := 0.0
var dead := false
var resting: Array[Transform3D] = []
var clip := ""
var provisional := false
var duration := 1.4


func begin(body, fatal: bool) -> void:
	dead = fatal
	body.ready_targets = true
	body.muscle = 0.0
	# Character capsules share the terrain layer. Exclude nearby fighters, including self.
	# Include the next wave walking into melee during the 2.7 s recovery.
	var nearby: Array = GameState.spatial_index.query_units_in_radius(body.unit.global_position, 12.0)
	if not nearby.has(body.unit):
		nearby.append(body.unit)
	body._goal_rel_fresh = true
	body._stance_pushed = false
	body._recoil_timer = 0.0
	body._step_side = -1
	body._step_fade_side = -1
	for i in body.parts.size():
		var part: RigidBody3D = body.parts[i]
		part.constant_force = Vector3.ZERO
		part.constant_torque = Vector3.ZERO
		if body.motor_of[i] != null:
			body._set_motor_limit(i, 0.0)
		part.angular_damp = 5.0
		part.linear_damp = 1.4
		part.collision_mask = 1
	for actor in nearby:
		if is_instance_valid(actor):
			body.add_exception(actor)


func advance(body, dt: float) -> void:
	elapsed += dt
	var unit: CharacterBody3D = body.unit
	if dead:
		if elapsed >= 2.0:
			body.write_pose(body.skeleton)
			GameState.physical_tiers.demote_unit(unit)
		return
	if elapsed < REST:
		return
	var player: AnimationPlayer = body.rig._animation
	if resting.is_empty():
		resting.assign(body._xf)
		var up := -resting[2].basis.z.y > 0.0
		body.last_get_up = "GetUpFaceUp" if up else "GetUpFaceDown"
		clip = "village/" + body.last_get_up
		provisional = not player.has_animation(clip)
		if provisional:
			# Provisional A10 stand-in: unwind the matching fall into Idle frame zero.
			clip = "village/death_fall_back" if up else "village/death_fall_forward"
		else:
			duration = player.get_animation(clip).length
		var offset := resting[0].origin - unit.global_position
		offset.y = 0.0
		unit.move_and_collide(offset)
		unit.apply_floor_snap()
		GameState.spatial_index.update_unit(unit)
		body.body_yaw = unit.global_rotation.y
		player.play(clip, 0.0)
	var time := elapsed - REST - BLEND
	var weight := smoothstep(0.0, BLEND, time + BLEND)
	if time >= duration:
		player.play(body.rig._idle_clip, 0.0)
		player.seek(0.0, true)
	else:
		var sample := maxf(time, 0.0)
		if provisional:
			sample = player.get_animation(clip).length * (1.0 - smoothstep(0.0, duration, sample))
		if player.current_animation != clip:
			player.play(clip, 0.0)
		player.seek(sample, true)
	body.capture_targets(body.skeleton)
	body.muscle = weight
	body._dirty_mask = 0xfff
	for i in body.parts.size():
		var goal := resting[i].interpolate_with(body.targets[i], weight)
		body.goals[i] = goal.basis.get_rotation_quaternion()
		var error: Vector3 = goal * body.com_local[i] - body._xf[i] * body.com_local[i]
		var accel: Vector3 = (error * 130.0 - body._lv[i] * 18.0).limit_length(34.0)
		body.parts[i].constant_force = (accel + Vector3.UP * 9.8) * body.masses[i] * weight
	body._upright_fast(0, body._up_hips_kp, body._up_hips_kd, body._up_hips_inv, 900.0, dt)
	body._upright_fast(2, body._up_chest_kp, body._up_chest_kd, body._up_chest_inv, 500.0, dt)
	body._apply_muscles(dt)
	for i in body.parts.size():
		body.parts[i].constant_torque = body._net_t[i]
		body.slack[i] = move_toward(body.slack[i], 0.0, dt * 2.0)
	if time >= duration + 0.15:
		for part in body.parts:
			part.angular_damp = 0.85
			part.linear_damp = 0.08
			part.collision_mask = 0
			part.constant_force = Vector3.ZERO
		if body.chief != null:
			body.chief.floor_contact(body, true)
		body.rig._current_clip = body.rig._idle_clip
		body._feet_fresh = true
		body._com_target_prev = Vector3.INF
		body._unit_prev_pos = unit.global_position
		body.hip_target_prev = body.targets[0].origin
		unit._attack_cd = maxf(unit._attack_cd, 0.15)
		unit.knocked_down = false
		body.recovery = null
