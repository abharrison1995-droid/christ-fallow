extends RefCounted
## One interruption of the normal Tier A drive. No new bodies or joints.

const REST := 0.9
const BLEND := 0.25
const REST_DAMP := 1.4
const FOLDED_DAMP := 20.0
const FOLD_ANGLE := PI / 3.0
const BRACE_MAX_TIME := 0.42
const COLLAPSE_ARMS_TIME := 0.44
const COLLAPSE_TRUNK_TIME := 0.30
var elapsed := 0.0
var dead := false
var resting: Array[Transform3D] = []
var clip := ""
var provisional := false
var duration := 1.4
var _side_hit := false
var _folded := false
var _ground_y := 0.0
var _fall_dir := Vector3.BACK
var _brace := 0.0
var _impact_rel: Array[Quaternion] = []


func begin(body, fatal: bool, impact := Vector3.ZERO) -> void:
	dead = fatal
	body.ready_targets = true
	body.muscle = 0.0
	_ground_y = body.unit.global_position.y
	# Capture horizontal fall direction from impact velocity (or unit back as fallback).
	var chest_lv: Vector3 = body.parts[body._i_chest].linear_velocity
	var flat_v := Vector3(chest_lv.x, 0.0, chest_lv.z)
	if flat_v.length_squared() > 0.09:
		_fall_dir = flat_v.normalized()
	else:
		var back: Vector3 = body.unit.global_basis.z
		back.y = 0.0
		_fall_dir = back.normalized() if back.length_squared() > 0.01 else Vector3.BACK
	_side_hit = absf(impact.dot(body.unit.global_basis.x)) > absf(impact.dot(body.unit.global_basis.z))
	var standing_fall: bool = body.parts[body._i_chest].global_position.y > _ground_y + 1.02
	_brace = 1.0 if (not fatal and standing_fall) else 0.0
	_impact_rel.clear()
	_impact_rel.resize(body.parts.size())
	for i in body.parts.size():
		var p: int = body.parent_of[i]
		if p >= 0:
			var pq: Quaternion = body.parts[p].global_basis.get_rotation_quaternion()
			var cq: Quaternion = body.parts[i].global_basis.get_rotation_quaternion()
			_impact_rel[i] = pq.inverse() * cq
		else:
			_impact_rel[i] = Quaternion.IDENTITY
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
		# Resist end-over-end rotation on live forward and backward falls. Keep the sideways brace and death slump.
		part.angular_damp = 10.0 if not fatal and not _side_hit else 5.0
		part.linear_damp = REST_DAMP
		part.collision_mask = 1
	for actor in nearby:
		if is_instance_valid(actor):
			body.add_exception(actor)


func _release_all_motors(body) -> void:
	for i in body.parts.size():
		if body.motor_of[i] != null:
			body._set_motor_limit(i, 0.0)


func _apply_alive_brace(body, dt: float) -> void:
	if _brace <= 0.01:
		return
	var chest_pos: Vector3 = body._xf[body._i_chest].origin
	var chest_lv: Vector3 = body._lv[body._i_chest]
	var flat_v := Vector3(chest_lv.x, 0.0, chest_lv.z)
	if flat_v.length_squared() > 0.25:
		_fall_dir = flat_v.normalized()
	var landed: bool = elapsed >= BRACE_MAX_TIME or (elapsed > 0.24 and (chest_pos.y < _ground_y + 0.54 or chest_lv.length() < 0.85))
	if landed:
		_brace = maxf(0.0, _brace - dt * 8.0)
	if _brace <= 0.01:
		_brace = 0.0
		body.muscle = 0.0
		_release_all_motors(body)
		return
	var chest_b: Basis = body._xf[body._i_chest].basis
	var fwd := -chest_b.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.01 else Vector3.FORWARD
	var side_ax := chest_b.x
	side_ax.y = 0.0
	side_ax = side_ax.normalized() if side_ax.length_squared() > 0.01 else Vector3.RIGHT
	var sh_l: Vector3 = body._xf[body._i_chest] * (body.anchor_parent[body._i_ua_l] as Vector3)
	var sh_r: Vector3 = body._xf[body._i_chest] * (body.anchor_parent[body._i_ua_r] as Vector3)
	var sh_axis := sh_r - sh_l
	sh_axis.y = 0.0
	if sh_axis.length_squared() > 0.001:
		side_ax = sh_axis.normalized()
	var f_dot := _fall_dir.dot(fwd)
	var s_dot := _fall_dir.dot(side_ax)
	var facing := Basis(side_ax, Vector3.UP, -fwd)
	# Seed goals from live physical rotations so IK & chin-tuck only drive arms and head.
	for i in body.parts.size():
		body.goals[i] = body._rq[i]
	body._dirty_mask = 0
	for side in 2:
		var sx := side_ax * (-1.0 if side == 0 else 1.0)
		var toward := _fall_dir.dot(sx)
		var d: Vector3
		if toward < -0.5:
			# Falling to the opposite side: bring far arm across in front, clear of the ribs.
			d = (fwd * 0.55 + _fall_dir * 0.35 + Vector3.DOWN * 0.30 + sx * 0.25).normalized()
		elif f_dot > -0.25 or toward > 0.30:
			# Forward or same-side fall: reach hands shoulder-wide ahead and down so arms catch outside the torso.
			d = (_fall_dir * 0.68 + Vector3.DOWN * 0.62 + sx * 0.48).normalized()
		else:
			# Backward ukemi breakfall: splay arms wide to the sides and down beside the hips
			# so hands break the fall cleanly without ever pinning under the falling back.
			d = (sx * 0.84 + Vector3.DOWN * 0.44 + fwd * 0.16).normalized()
		var ui: int = body._i_ua_l if side == 0 else body._i_ua_r
		var li: int = body._i_la_l if side == 0 else body._i_la_r
		var hand_loc: Vector3 = body._hand_l_local if side == 0 else body._hand_r_local
		var reach: float = (body.anchor_parent[li] as Vector3).length() + hand_loc.length()
		var sh: Vector3 = body._xf[body._i_chest] * (body.anchor_parent[ui] as Vector3)
		body.apply_arm_ik(side, sh + d * (reach * 0.76), facing, _brace)
	# Protect the head: tuck chin on backward falls, lift face on forward falls, tilt away on sideways falls.
	var tuck := clampf(-f_dot, 0.0, 1.0) * 0.85
	var lift := clampf(f_dot, 0.0, 1.0) * 0.38
	var side_tilt := clampf(s_dot, -1.0, 1.0) * 0.35
	var head_q: Quaternion = Quaternion(side_ax, (-tuck + lift) * _brace) * Quaternion(fwd, side_tilt * _brace) * (body._rq[body._i_chest] as Quaternion)
	body.goals[body._i_head] = head_q.normalized()
	# Forward/sideways falls brace weight with stronger arms; backward falls splay lightly to avoid
	# slapping the shoulder joint apart against the floor, while keeping smooth floor compliance.
	var hl_y: float = (body._xf[body._i_la_l] * (body._hand_l_local as Vector3)).y
	var hr_y: float = (body._xf[body._i_la_r] * (body._hand_r_local as Vector3)).y
	var arm_l_k := clampf((hl_y - (_ground_y + 0.18)) / 0.24, 0.0, 1.0)
	var arm_r_k := clampf((hr_y - (_ground_y + 0.18)) / 0.24, 0.0, 1.0)
	var arm_base := 0.42 if f_dot > -0.25 else 0.20
	for i in [body._i_ua_l, body._i_la_l, body._i_ua_r, body._i_la_r, body._i_head]:
		if body.motor_of[i] == null:
			continue
		var k := _brace * (0.34 if i == body._i_head else arm_base)
		if i == body._i_ua_l or i == body._i_la_l:
			k *= 0.14 + 0.86 * arm_l_k
		elif i == body._i_ua_r or i == body._i_la_r:
			k *= 0.14 + 0.86 * arm_r_k
		body.muscle = k
		var p: int = body.parent_of[i]
		var rel_q: Quaternion = body.goals[p].inverse() * body.goals[i]
		body._drive_motor(i, rel_q, dt)
	body.muscle = _brace * arm_base
	if body.motor_of[body._i_chest] != null:
		body._set_motor_limit(body._i_chest, 0.0)
	if body.motor_of[body._i_spine] != null:
		body._set_motor_limit(body._i_spine, 0.0)


func _apply_death_slump(body, dt: float) -> void:
	if elapsed >= COLLAPSE_ARMS_TIME:
		if body.muscle > 0.0:
			body.muscle = 0.0
			_release_all_motors(body)
		return
	# Legs stay completely limp so knees buckle first; trunk/head fade over 0.30 s and arms over 0.44 s.
	var trunk_k := clampf(1.0 - elapsed / COLLAPSE_TRUNK_TIME, 0.0, 1.0)
	var arm_k := clampf(1.0 - elapsed / COLLAPSE_ARMS_TIME, 0.0, 1.0)
	trunk_k = trunk_k * trunk_k * (3.0 - 2.0 * trunk_k)
	arm_k = arm_k * arm_k * (3.0 - 2.0 * arm_k)
	for i in [body._i_spine, body._i_chest, body._i_head, body._i_ua_l, body._i_la_l, body._i_ua_r, body._i_la_r]:
		if body.motor_of[i] == null:
			continue
		var k := trunk_k * 0.36 if (i == body._i_spine or i == body._i_chest or i == body._i_head) else arm_k * 0.42
		if k <= 0.01:
			body._set_motor_limit(i, 0.0)
		else:
			body.muscle = k
			body._drive_motor(i, _impact_rel[i], dt)
	body.muscle = maxf(trunk_k, arm_k)


func advance(body, dt: float) -> void:
	elapsed += dt
	var unit: CharacterBody3D = body.unit
	if dead:
		_apply_death_slump(body, dt)
		if elapsed >= 2.0:
			body.write_pose(body.skeleton)
			GameState.physical_tiers.demote_unit(unit)
		return
	if unit.has_meta("arena_down"):
		elapsed = minf(elapsed, REST - 0.001)
	if elapsed < REST:
		_apply_alive_brace(body, dt)
		return
	var player: AnimationPlayer = body.rig._animation
	var start_blend := resting.is_empty()
	if start_blend:
		_brace = 0.0
		_release_all_motors(body)
		body._goal_rel_fresh = true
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
		# Align the character's yaw to the lying torso axis so sideways/rolled falls rise cleanly
		# along their resting heading instead of corkscrewing across the ground during the blend.
		var body_axis := resting[body._i_chest].origin - resting[0].origin
		body_axis.y = 0.0
		if body_axis.length() > 0.12:
			var want_fwd := -body_axis.normalized() if up else body_axis.normalized()
			unit.rotation.y = atan2(-want_fwd.x, -want_fwd.z)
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
	# A leg far from its first get-up pose can yank the opposite hip across the floor.
	# Dampen translation on both legs together until the normal drive takes over.
	if start_blend and _side_hit:
		for i in [body._i_ul_l, body._i_ll_l, body._i_ul_r, body._i_ll_r]:
			var target: Transform3D = body.targets[i]
			if resting[i].basis.get_rotation_quaternion().angle_to(target.basis.get_rotation_quaternion()) > FOLD_ANGLE:
				_folded = true
				break
	if _folded:
		var damping := lerpf(FOLDED_DAMP, REST_DAMP, weight)
		for i in [body._i_ul_l, body._i_ll_l, body._i_ul_r, body._i_ll_r]:
			body.parts[i].linear_damp = damping
		if time >= 0.0:
			_folded = false
	body.muscle = weight
	body._dirty_mask = 0xfff
	for i in body.parts.size():
		var goal := resting[i].interpolate_with(body.targets[i], weight)
		body.goals[i] = goal.basis.get_rotation_quaternion()
		var error: Vector3 = goal * body.com_local[i] - body._xf[i] * body.com_local[i]
		var accel: Vector3 = (error * 130.0 - body._lv[i] * 18.0).limit_length(34.0)
		var f_world: Vector3 = (accel + Vector3.UP * 9.8) * body.masses[i] * weight
		body.parts[i].constant_force = f_world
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
