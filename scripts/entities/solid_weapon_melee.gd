extends RefCounted
const ImpactAudio = preload("res://scripts/entities/impact_audio.gd")
## Held physical weapons and fists for the local Chieftain.
## LMB drives the left arm, RMB drives the right arm, both together take a two-hand grip on the
## Stone Spear, and holding the Thrust binding (default T) locks onto a straight thrust line.
## Contact runs against Jolt world/cave rock (from either side), offhand shield boxes, and body
## surface zones with zero pass-through (< 3 cm depth). Hit strength comes from real head momentum.

const CombatVFX = preload("res://scripts/core/combat_vfx.gd")
const Armour = preload("res://scripts/entities/physical_armour.gd")
const BossMechanics = preload("res://scripts/core/boss_mechanics.gd")
const WeaponGeometry = preload("res://scripts/entities/weapon_geometry.gd")
const NpcDuelAI = preload("res://scripts/entities/npc_duel_ai.gd")
const MountedCombat = preload("res://scripts/entities/mounted_combat.gd")
const TacticalCombat = preload("res://scripts/entities/tactical_combat.gd")
const ArenaRules = preload("res://scripts/core/arena_rules.gd")
const UnitCombatAI = preload("res://scripts/entities/unit_combat_ai.gd")
const PlayerCombatSweep = preload("res://scripts/entities/player_combat_sweep.gd")
const ProjectileImpact = preload("res://scripts/entities/projectile_impact.gd")
const PlayerGathering = preload("res://scripts/core/player_gathering.gd")

const PhysicalFist = preload("res://scripts/entities/physical_fist.gd")
const PhysicalHaft = preload("res://scripts/entities/physical_haft.gd")
var main_haft: PhysicalHaft
var left_knife: PhysicalHaft
var haft: PhysicalHaft:
	get:
		return main_haft if main_haft != null else left_knife
var k1j := false
var twist_enabled := true
var fists: Array[RefCounted] = [null, null]

const MOUSE_YAW_SENS := 0.0046
const MOUSE_PITCH_SENS := 0.0042
const THRUST_YAW_SENS := 0.0018
const THRUST_DEPTH_SENS := 0.0030
const YAW_LIMIT := 1.18
const PITCH_MIN := -0.78
const PITCH_MAX := 0.88
const THRUST_YAW_LIMIT := 0.42
const THRUST_PITCH_MIN := -0.45
const THRUST_PITCH_MAX := 0.48
const REARM_CLEAR_DIST := 0.24
const REARM_REVERSAL_DIST := 0.14
const SURFACE_CLEARANCE := 0.006
const MAX_SURFACE_SLIDE_DEPTH := 0.018
const WALL_MASK := 3
const WALL_NORMAL_Y := 0.65

## Per-arm state: index 0 = left arm (LMB), index 1 = right arm (RMB).
var arm_active: Array[bool] = [false, false]
var thrust_held := false
# Independent from the rebindable thrust lock. Only a spear-bearing arm
# may convert a lengthwise mouse gesture to travel along the point.
var point_drive := false
var two_handed := false
## A two-button release can span physics ticks. The remaining hand keeps
## its independent contact state, but has not yet requested a solo motion.
var separating_grip := false
var offhand_free := true
var weapon_id := "UNARMED"

## Persistent aim angles in the camera frame (never reset on release).
var aim_yaw: Array[float] = [-0.26, 0.26]
var aim_pitch: Array[float] = [0.04, 0.04]
var thrust_depth: Array[float] = [0.0, 0.0]
var hook_arc: Array[float] = [0.0, 0.0]

## Physical spherical-arc arm state (yaw, pitch, depth & their velocities) so fast swings follow a
## true full-reach arc around the shoulder rather than cutting chords across the torso.
var cur_yaw: Array[float] = [-0.26, 0.26]
var cur_pitch: Array[float] = [0.04, 0.04]
var cur_depth: Array[float] = [0.0, 0.0]
var cur_hook: Array[float] = [0.0, 0.0]
var vel_yaw: Array[float] = [0.0, 0.0]
var vel_pitch: Array[float] = [0.0, 0.0]
var vel_depth: Array[float] = [0.0, 0.0]

## Physical hand & tip state in the Chieftain's aim frame (local to swing_basis + anchor).
var hand_local: Array[Vector3] = [Vector3(-0.22, -0.05, -0.32), Vector3(0.22, -0.05, -0.32)]
var hand_vel_local: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var tip_local: Array[Vector3] = [Vector3(-0.22, -0.05, -0.40), Vector3(0.22, -0.05, -0.40)]
var tip_vel_local: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]

## Clamped world-space endpoints of the solid weapon / fist on the latest physics tick.
var world_grip: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var world_tip: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var world_butt: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var prev_world_grip: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var prev_world_tip: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var world_ready: Array[bool] = [false, false]

## Clamped camera-local endpoints for first-person viewmodel parity.
var fp_grip_local: Array[Vector3] = [Vector3(-0.16, -0.17, -0.34), Vector3(0.16, -0.17, -0.34)]
var fp_tip_local: Array[Vector3] = [Vector3(-0.16, -0.17, -0.42), Vector3(0.16, -0.17, -0.42)]

## Per-arm stroke tracking (one hit credit per stroke until clear + reversal).
var stroke_committed: Array[bool] = [false, false]
var stroke_supply: Array[float] = [1.0, 1.0]
var stroke_hit_ids: Array[Dictionary] = [{}, {}]
var stroke_clear: Array[bool] = [true, true]
var stroke_last_contact: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var stroke_furthest: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var stroke_origin: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var stroke_recoil: Array[float] = [0.0, 0.0]
var stroke_closed_rock: Array[bool] = [false, false]
var stroke_speed: Array[float] = [0.0, 0.0]

## Latest contact telemetry (read by HUD reticle and verify_physical_combat.gd).
var last_head_speed := 0.0
var last_momentum := 0.0
var last_band := WeaponGeometry.StrengthBand.NONE
var last_band_name := "NONE"
var last_force := 0.0
var last_knockback := 0.0
var last_penetration_m := 0.0
var max_penetration_m := 0.0
var last_stop_kind := ""
var last_stop_point := Vector3.ZERO
var last_stop_normal := Vector3.ZERO
var last_aim_world := Vector3.ZERO
var last_level := 1
var last_level_mult := 1.0
var hit_count := 0
var wall_stop_count := 0
var shield_stop_count := 0

## Live Jolt RigidBody3D weapon / fist proxies (kinematic-driven with CCD shapes matching WeaponGeometry).
var _weapon_body: RigidBody3D = null
var _weapon_body_id := ""
var _shape_query_sphere := SphereShape3D.new()


var grip_slide := 0.0
var last_landing := ""
var glance_count := 0
var last_part := ""
var last_damage := 0.0
var last_contact_tick := -1
var last_drag_tick := -1


func reset_metrics() -> void:
	last_landing = ""
	glance_count = 0
	last_part = ""
	last_damage = 0.0
	last_contact_tick = -1
	last_drag_tick = -1
	last_head_speed = 0.0
	last_momentum = 0.0
	last_band = WeaponGeometry.StrengthBand.NONE
	last_band_name = "NONE"
	last_force = 0.0
	last_knockback = 0.0
	last_penetration_m = 0.0
	max_penetration_m = 0.0
	last_stop_kind = ""
	last_stop_point = Vector3.ZERO
	last_stop_normal = Vector3.ZERO
	hit_count = 0
	wall_stop_count = 0
	shield_stop_count = 0


func reset_aim() -> void:
	point_drive = false
	aim_yaw = [-0.26, 0.26]
	aim_pitch = [0.04, 0.04]
	thrust_depth = [0.0, 0.0]
	hook_arc = [0.0, 0.0]
	cur_yaw = [-0.26, 0.26]
	cur_pitch = [0.04, 0.04]
	cur_depth = [0.0, 0.0]
	cur_hook = [0.0, 0.0]
	vel_yaw = [0.0, 0.0]
	vel_pitch = [0.0, 0.0]
	vel_depth = [0.0, 0.0]


func any_active() -> bool:
	return arm_active[0] or arm_active[1]


func is_arm_active(side: int) -> bool:
	return arm_active[side] if (side == 0 or side == 1) else false


func set_weapon(id: String) -> void:
	if id == weapon_id:
		return
	for s in 2:
		_release_fist(s)
	_drop_haft()
	weapon_id = id
	grip_slide = 0.0
	point_drive = false
	two_handed = false
	for s in 2:
		world_ready[s] = false
		_reset_stroke(s)


func set_arm(side: int, pressed: bool, current_weapon_id: String = "") -> void:
	if side != 0 and side != 1:
		return
	if not current_weapon_id.is_empty():
		set_weapon(current_weapon_id)
	if arm_active[side] == pressed:
		return
	var was_joined := two_handed
	arm_active[side] = pressed
	if point_drive and (not any_active() or (not pressed and side == 1 and not was_joined)):
		_reset_point()
	if not pressed:
		_release_fist(side)
	elif k1j and weapon_id == "UNARMED":
		fists[side] = PhysicalFist.new()
		fists[side].raise(side)
	var spec := WeaponGeometry.spec_for(weapon_id)
	two_handed = arm_active[0] and arm_active[1] and offhand_free and bool(spec["supports_two_hand"])
	_update_haft(spec)
	separating_grip = was_joined and not two_handed
	if separating_grip:
		# A hand changing grip is a placement, never an impact.
		world_ready[1 - side] = false
	if pressed:
		_reset_stroke(side)
		world_ready[side] = false
		if haft != null and drive_for(side) != null:
			thrust_depth[side] = drive_for(side).depth
		if weapon_id == "UNARMED" and not thrust_held:
			# A fresh hold raises this hand even after a fully extended punch.
			aim_yaw[side] = 0.10 if side == 1 else -0.10
			aim_pitch[side] = 0.04
			thrust_depth[side] = 0.0
			hook_arc[side] = 0.0
			cur_hook[side] = 0.0
		if two_handed:
			# Align left hand with right arm's aim when taking the two-hand haft grip.
			aim_yaw[0] = aim_yaw[1]
			aim_pitch[0] = aim_pitch[1]
			thrust_depth[0] = thrust_depth[1]
	else:
		hook_arc[side] = 0.0
		cur_hook[side] = 0.0
		vel_yaw[side] = 0.0
		vel_pitch[side] = 0.0
		vel_depth[side] = 0.0
		hand_vel_local[side] = Vector3.ZERO
		tip_vel_local[side] = Vector3.ZERO
		if main_haft != null and main_haft.driver == side:
			# Releasing the primary grip must not clear the shared stroke.
			return
		stroke_closed_rock[side] = false
		stroke_committed[side] = false
		stroke_hit_ids[side].clear()


func set_thrust(pressed: bool) -> void:
	if thrust_held == pressed:
		return
	thrust_held = pressed
	point_drive = false
	_update_haft(WeaponGeometry.spec_for(weapon_id))
	if haft != null:
		for s in 2:
			if arm_active[s] and drive_for(s) != null:
				thrust_depth[s] = drive_for(s).depth
		return
	if pressed:
		# Snap onto a clean forward center thrust line and slightly chamber so pushing forward stabs cleanly.
		for s in 2:
			if arm_active[s]:
				aim_yaw[s] = clampf(aim_yaw[s] * 0.18, -THRUST_YAW_LIMIT, THRUST_YAW_LIMIT)
				aim_pitch[s] = clampf(aim_pitch[s] * 0.35, THRUST_PITCH_MIN, THRUST_PITCH_MAX)
				thrust_depth[s] = minf(thrust_depth[s], -0.14)


func _release_fist(side: int) -> void:
	if fists[side] != null:
		fists[side].release()
		fists[side] = null


func drive_for(side: int) -> PhysicalHaft:
	return left_knife if side == 0 and left_knife != null else main_haft


func _drop_haft() -> void:
	if main_haft != null:
		main_haft.release()
		main_haft = null
		world_ready.fill(false)
	if left_knife != null:
		left_knife.release()
		left_knife = null
		world_ready[0] = false


func _update_haft(spec: Dictionary) -> void:
	if not k1j or not any_active() or not PhysicalHaft.accepts(spec) or active_weapon_for_side(primary_side()) != weapon_id:
		_drop_haft()
		return
	var pair: bool = spec.frame == "FLINT_DIRK"
	if pair and arm_active[0]:
		if left_knife == null:
			_clear_proxy()
			left_knife = PhysicalHaft.new(0)
			world_ready[0] = false
		left_knife.set_thrust(thrust_held)
	elif left_knife != null:
		left_knife.release()
		left_knife = null
		world_ready[0] = false
	if not pair or arm_active[1]:
		if main_haft == null:
			_clear_proxy()
			main_haft = PhysicalHaft.new()
			world_ready[1] = false
			if not pair:
				world_ready[0] = false
		main_haft.set_thrust(thrust_held)
	elif main_haft != null:
		main_haft.release()
		main_haft = null
		world_ready[1] = false


func release_all() -> void:
	_drop_haft()
	for side in 2:
		_release_fist(side)
	separating_grip = false
	grip_slide = 0.0
	arm_active[0] = false
	arm_active[1] = false
	two_handed = false
	thrust_held = false
	point_drive = false
	for s in 2:
		hook_arc[s] = 0.0
		cur_hook[s] = 0.0
		vel_yaw[s] = 0.0
		vel_pitch[s] = 0.0
		vel_depth[s] = 0.0
		hand_vel_local[s] = Vector3.ZERO
		tip_vel_local[s] = Vector3.ZERO
		stroke_closed_rock[s] = false
		stroke_committed[s] = false
		stroke_hit_ids[s].clear()
		world_ready[s] = false


func teardown() -> void:
	release_all()
	_clear_proxy()


func _clear_proxy() -> void:
	if is_instance_valid(_weapon_body):
		var parent := _weapon_body.get_parent()
		if parent != null:
			parent.remove_child(_weapon_body)
		_weapon_body.queue_free()
	_weapon_body = null
	_weapon_body_id = ""


func _reset_stroke(side: int) -> void:
	stroke_committed[side] = false
	stroke_supply[side] = 1.0
	stroke_hit_ids[side].clear()
	stroke_clear[side] = true
	stroke_closed_rock[side] = false
	stroke_origin[side] = tip_local[side]
	stroke_furthest[side] = tip_local[side]
	stroke_last_contact[side] = tip_local[side]
	stroke_speed[side] = 0.0


func _reset_point() -> void:
	point_drive = false
	for side in 2:
		if active_weapon_for_side(side) == weapon_id:
			aim_yaw[side] = 0.26 if side == 1 else -0.26
			aim_pitch[side] = 0.04
			thrust_depth[side] = 0.0


func _guide_point(side: int, motion: Vector2, limit: float) -> bool:
	# Angle the point first, then slide along that axis. The motor
	# integrates both targets. No target query or direct hit velocity.
	var axial := absf(motion.y) > absf(motion.x) * 1.5
	if not point_drive:
		# A diagonal pull can lower the tip toward a short opponent before
		# engaging the thrust lock. Only a near-straight pull starts a draw.
		# Keep the wider tolerance for forward strokes and ongoing guidance.
		var aiming_down := motion.y > 0.0 and motion.y <= absf(motion.x) * 4.0
		if aiming_down or not axial or absf(aim_yaw[side]) > 0.65:
			return false
		point_drive = true
		var sign_x := 1.0 if side == 1 else -1.0
		aim_yaw[side] = (aim_yaw[side] - sign_x * 0.26) * 0.55 - sign_x * 0.135
		aim_pitch[side] = clampf(aim_pitch[side] + 0.055, -0.35, 0.35)
	elif absf(motion.x) > absf(motion.y) * 2.0 and absf(aim_yaw[side] + motion.x * THRUST_YAW_SENS) > THRUST_YAW_LIMIT:
		# A wide lateral cut leaves the rail and resumes the normal arc.
		point_drive = false
		return false
	aim_yaw[side] = clampf(aim_yaw[side] + motion.x * THRUST_YAW_SENS, -THRUST_YAW_LIMIT, THRUST_YAW_LIMIT)
	if axial:
		thrust_depth[side] = clampf(thrust_depth[side] - motion.y * 0.0038, -0.22, limit)
	else:
		aim_pitch[side] = clampf(aim_pitch[side] - motion.y * 0.002, -0.35, 0.35)
	return true


func _thrusting(side: int) -> bool:
	return thrust_held or (point_drive and active_weapon_for_side(side) == weapon_id)


## Camera-frame mouse input: +X moves striking point right on screen, -Y moves it up (or forward during thrust).
func drag(relative: Vector2) -> void:
	if not any_active() or relative.is_zero_approx():
		return
	last_drag_tick = Engine.get_physics_frames()
	separating_grip = false
	var spec := WeaponGeometry.spec_for(weapon_id)
	var depth_max := float(spec["thrust_depth_m"])
	var sides: Array[int] = []
	if two_handed:
		sides.append(1)
	else:
		for s in 2:
			if arm_active[s]:
				sides.append(s)
	for s in sides:
		if haft != null and active_weapon_for_side(s) == weapon_id:
			var drive := drive_for(s)
			drive.drag(relative)
			aim_yaw[s] = drive.yaw
			aim_pitch[s] = drive.pitch
			thrust_depth[s] = drive.depth
			continue
		if fists[s] != null:
			fists[s].drag(relative, thrust_held)
			continue
		if not thrust_held and spec.get("frame") in ["STONE_SPEAR", "GREAT_SPEAR"]:
			# Keep a raised offhand guard steady while the spear advances.
			if s == 0 and arm_active[1] and not offhand_free and absf(relative.y) > absf(relative.x) * 1.5:
				continue
			if active_weapon_for_side(s) == weapon_id and _guide_point(s, relative, depth_max):
				continue
		if thrust_held:
			aim_yaw[s] = clampf(aim_yaw[s] + relative.x * THRUST_YAW_SENS, -THRUST_YAW_LIMIT, THRUST_YAW_LIMIT)
			# Pushing mouse forward (relative.y < 0) thrusts the spear forward along the shaft line.
			thrust_depth[s] = clampf(thrust_depth[s] - relative.y * THRUST_DEPTH_SENS, -0.24, depth_max)
		elif weapon_id == "UNARMED":
			# Straight/diagonal pushes extend cleanly along the aimed line without locking pitch or yaw to one rail.
			# Lateral wind-ups and sweeps drive a wide curved boxing hook arc purely from live mouse motion.
			var sign_x := 1.0 if s == 1 else -1.0
			var inward := -relative.x * sign_x
			if absf(relative.y) >= absf(relative.x):
				thrust_depth[s] = clampf(thrust_depth[s] - relative.y * 0.0034, -0.09, depth_max)
				var extension := maxf(thrust_depth[s], 0.0) / maxf(depth_max, 0.01)
				var line := sign_x * lerpf(0.10, -0.14, extension)
				aim_yaw[s] = clampf(move_toward(aim_yaw[s], line, absf(relative.y) * 0.0028) + relative.x * 0.0036, -YAW_LIMIT, YAW_LIMIT)
				aim_pitch[s] = clampf(move_toward(aim_pitch[s], 0.04 + extension * 0.10, absf(relative.y) * 0.0014) - relative.y * 0.0012, -0.48, 0.56)
				hook_arc[s] = move_toward(hook_arc[s], 0.0, absf(relative.y) * 0.008)
			else:
				var angle := aim_yaw[s] * sign_x - inward * 0.0062
				aim_yaw[s] = sign_x * clampf(angle, -0.56, 1.16)
				aim_pitch[s] = clampf(aim_pitch[s] - relative.y * 0.0028, -0.52, 0.62)
				if inward < 0.0:
					# Outward lateral mouse chambers the hook wide & back.
					thrust_depth[s] = clampf(thrust_depth[s] + inward * 0.0014, -0.09, depth_max)
					hook_arc[s] = move_toward(hook_arc[s], 1.0, absf(relative.x) * 0.013)
				else:
					# Inward horizontal mouse sweeps the hook powerfully across the target arc.
					thrust_depth[s] = clampf(thrust_depth[s] + inward * 0.0019, -0.09, depth_max)
					hook_arc[s] = move_toward(hook_arc[s], 1.0, inward * 0.011)
		else:
			aim_yaw[s] = clampf(aim_yaw[s] + relative.x * MOUSE_YAW_SENS, -YAW_LIMIT, YAW_LIMIT)
			aim_pitch[s] = clampf(aim_pitch[s] - relative.y * MOUSE_PITCH_SENS, PITCH_MIN, PITCH_MAX)
			# Gentle auto-return of thrust depth toward neutral when not thrusting.
			thrust_depth[s] = move_toward(thrust_depth[s], 0.0, relative.length() * 0.0012)
	if two_handed:
		aim_yaw[0] = aim_yaw[1]
		aim_pitch[0] = aim_pitch[1]
		thrust_depth[0] = thrust_depth[1]


## Desired camera-frame aiming direction (local to swing_basis, where -Z is forward, +X right, +Y up).
func aim_direction_local(side: int) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.RIGHT, aim_pitch[side]).rotated(Vector3.UP, -aim_yaw[side]).normalized()


func aim_world_point() -> Vector3:
	return last_aim_world


## Primary active arm index (1 for right/two-hand spear, 0 when only left is active).
func primary_side() -> int:
	if two_handed or arm_active[1]:
		return 1
	return 0 if arm_active[0] else 1


func active_weapon_for_side(side: int) -> String:
	if two_handed or (offhand_free and WeaponGeometry.heavy_haft(weapon_id)):
		return weapon_id
	if side == 1 or WeaponGeometry.spec_for(weapon_id).get("frame") == "FLINT_DIRK":
		return weapon_id
	# Left arm alone uses bare fist (or shield guard) even when the right hand carries the Stone Spear.
	return "UNARMED"


func _ensure_jolt_body(p, active_id: String) -> void:
	if not is_instance_valid(p.leader_unit):
		return
	var host: Node = GameState.world_node if is_instance_valid(GameState.world_node) else p.leader_unit.get_parent()
	if host == null:
		return
	if is_instance_valid(_weapon_body) and _weapon_body_id == active_id:
		return
	if is_instance_valid(_weapon_body):
		var old_parent := _weapon_body.get_parent()
		if old_parent != null:
			old_parent.remove_child(_weapon_body)
		_weapon_body.queue_free()
	var spec := WeaponGeometry.spec_for(active_id)
	var body := RigidBody3D.new()
	body.name = "ChieftainSolidWeaponBody"
	body.collision_layer = 8
	body.collision_mask = WALL_MASK
	body.mass = float(spec["mass_kg"])
	body.gravity_scale = 0.0
	body.can_sleep = false
	body.continuous_cd = true
	body.freeze = true
	body.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	body.add_collision_exception_with(p.leader_unit)
	if bool(spec["is_fist"]):
		var shape := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = float(spec["head_radius"])
		cap.height = maxf(float(spec["length_m"]), cap.radius * 2.0 + 0.01)
		shape.shape = cap
		body.add_child(shape)
	else:
		# Two-capsule solid weapon: haft + continuous-collision striking head.
		var haft_shape := CollisionShape3D.new()
		var haft_cap := CapsuleShape3D.new()
		haft_cap.radius = float(spec["haft_radius"])
		var tip_ahead := float(spec["tip_ahead_m"])
		var butt_behind := float(spec["butt_behind_m"])
		haft_cap.height = maxf(tip_ahead + butt_behind, haft_cap.radius * 2.0 + 0.02)
		haft_shape.shape = haft_cap
		haft_shape.position = Vector3(0.0, (tip_ahead - butt_behind) * 0.5, 0.0)
		body.add_child(haft_shape)
		var head_shape := CollisionShape3D.new()
		var head_cap := CapsuleShape3D.new()
		head_cap.radius = float(spec["head_radius"])
		head_cap.height = maxf(float(spec.head_length_m), head_cap.radius * 2.0)
		head_shape.shape = head_cap
		head_shape.position = Vector3(0.0, tip_ahead - head_cap.height * 0.5, 0.0)
		body.add_child(head_shape)
	host.add_child(body)
	_weapon_body = body
	_weapon_body_id = active_id


func advance(p, c, delta: float) -> void:
	c.blade.clear()
	if not is_instance_valid(p.leader_unit) or (p.is_first_person and not is_instance_valid(p.camera)):
		return
	var current_id: String = p.leader_unit.get_equipped_weapon_id()
	if current_id.is_empty():
		current_id = "UNARMED"
	set_weapon(current_id)
	var active_spec := WeaponGeometry.spec_for(weapon_id)
	offhand_free = p.leader_unit.get_equipped_offhand_id() == "NONE"
	two_handed = arm_active[0] and arm_active[1] and offhand_free and bool(active_spec["supports_two_hand"])

	# Keep combat facing aligned with the camera heading in BOTH 1st and 3rd person (K0 fix #4).
	if p.is_first_person:
		c.swing_basis = p.camera.global_basis.orthonormalized()
	else:
		c.swing_basis = Basis(Vector3.UP, deg_to_rad(p.cam_yaw))
		if any_active() and not p.is_mounted():
			p.leader_unit.global_basis = c.swing_basis

	if c.hitstop_remaining > 0.0:
		c.hitstop_remaining = maxf(0.0, c.hitstop_remaining - delta)
		for fist in fists:
			if fist != null and is_instance_valid(fist.body):
				fist.drive(0.0, delta)
		if haft == null:
			_sync_jolt_body(primary_side())
			return
		# The dynamic weapon coasts through hitstop. Keep sweeping it
		# against surfaces, with no motor effort or new damage.

	for s in 2:
		stroke_recoil[s] = maxf(0.0, stroke_recoil[s] - delta * 4.5)
		stroke_speed[s] = 0.0

	if not any_active():
		grip_slide = 0.0
		return

	var level := WeaponGeometry.chieftain_level(p.leader_unit, GameState)
	last_level = level
	last_level_mult = WeaponGeometry.level_force_mult(level)
	var speed_level_mult := WeaponGeometry.level_speed_mult(level)

	# Pulling a long thrust fully back slides the grip toward the point.
	# Hold that purchase through the drive. Releasing thrust restores reach.
	if active_spec.get("frame") == "GREAT_SPEAR":
		var close := _thrusting(1) and two_handed and (grip_slide > 0.0 or thrust_depth[1] <= -0.20)
		grip_slide = move_toward(grip_slide, 0.29 if close else 0.0, delta * 1.9)
	else:
		grip_slide = 0.0
	var sides_to_step: Array[int] = []
	if two_handed:
		sides_to_step.append(1)
	else:
		for s in 2:
			if arm_active[s]:
				sides_to_step.append(s)

	if k1j and weapon_id == "UNARMED" and is_instance_valid(p.leader_unit._physical_body):
		for side in sides_to_step:
			if fists[side] == null:
				fists[side] = PhysicalFist.new()
				fists[side].raise(side)
			_step_fist(p, c, side, delta, level, active_spec)
		return

	if k1j:
		_update_haft(active_spec)
	if haft == null or not is_instance_valid(p.leader_unit._physical_body):
		_ensure_jolt_body(p, active_weapon_for_side(primary_side()))
		for s in sides_to_step:
			_step_arm(p, c, s, delta, level, speed_level_mult)
	else:
		for s in sides_to_step:
			if active_weapon_for_side(s) == weapon_id:
				_step_haft(p, c, s, delta, level, active_spec, drive_for(s))
			else:
				_step_arm(p, c, s, delta, level, speed_level_mult)

	if two_handed:
		# Mirror left hand onto the forward haft grip point.
		var shaft_dir := (world_tip[1] - world_grip[1]).normalized()
		if not shaft_dir.is_normalized():
			shaft_dir = -c.swing_basis.z
		var second_off := float(active_spec["second_grip_offset"])
		world_grip[0] = world_grip[1] + shaft_dir * second_off
		world_tip[0] = world_tip[1]
		world_butt[0] = world_butt[1]
		var fp_shaft := (fp_tip_local[1] - fp_grip_local[1]).normalized()
		if not fp_shaft.is_normalized():
			fp_shaft = Vector3.FORWARD
		fp_grip_local[0] = fp_grip_local[1] + fp_shaft * (second_off if haft != null else second_off * 0.80)
		fp_tip_local[0] = fp_tip_local[1]

	_sync_jolt_body(primary_side())


func _anchor_frame(p, c, side: int) -> Dictionary:
	if p.is_first_person:
		# Exact camera-attached visible viewmodel frame (K0 fix #2: zero early contact in FP).
		return {
			"origin": p.camera.global_position,
			"basis": p.camera.global_basis.orthonormalized(),
			"fp": true,
		}
	var leader: CharacterBody3D = p.leader_unit
	# Anchor to the stable un-twisted chest/shoulder frame so torso lead never drags the aim target around.
	var shoulder_world: Vector3 = MountedCombat.chest_point(leader) + c.swing_basis.x * (0.20 if side == 1 else -0.20) + Vector3.UP * 0.14
	return {
		"origin": shoulder_world,
		"basis": c.swing_basis,
		"fp": false,
	}


func _pose_at_angles(side: int, spec: Dictionary, is_fp: bool, yaw: float, pitch: float, depth: float, hook: float = 0.0) -> Dictionary:
	var dir := Vector3.FORWARD.rotated(Vector3.RIGHT, pitch).rotated(Vector3.UP, -yaw).normalized()
	var is_fist := bool(spec["is_fist"])
	var tip_ahead := float(spec["tip_ahead_m"])
	var butt_behind := float(spec["butt_behind_m"])
	if spec.get("frame") == "GREAT_SPEAR":
		tip_ahead -= grip_slide
		butt_behind += grip_slide
	var sign_x := 1.0 if side == 1 else -1.0
	if is_fp:
		var base_hand: Vector3 = spec["fp_hand_base"] if side == 1 else spec["fp_left_base"]
		var reach_fp := float(spec["fp_reach_m"])
		var hand_goal: Vector3
		if thrust_held:
			hand_goal = base_hand + Vector3(yaw * 0.24, pitch * 0.20, -0.06) + dir * (0.12 + depth)
		elif is_fist:
			var drive := clampf(depth / float(spec["thrust_depth_m"]), 0.0, 1.0)
			var reach := lerpf(0.265, reach_fp, drive) + minf(depth, 0.0) * 0.55
			var hook_bow := maxf(0.0, cos(yaw * 1.15)) * 0.095 * hook
			var hook_wind := maxf(0.0, yaw * sign_x - 0.20) * 0.075 * hook
			var hook_wrap := maxf(0.0, -yaw * sign_x) * 0.035 * hook
			hand_goal = base_hand + dir * (reach + hook_bow)
			hand_goal += Vector3(-sign_x * (drive * 0.060 + hook_wrap) + sign_x * hook_wind,
				lerpf(0.115, 0.065, drive) + 0.022 * hook, 0.0)
			hand_goal.z = minf(hand_goal.z, -0.22)
		else:
			var lateral := sin(yaw) * 0.26
			var vertical := sin(pitch) * 0.22
			hand_goal = base_hand + Vector3(lateral, vertical, -0.08) + dir * 0.14
			if spec.get("frame") in ["STONE_SPEAR", "GREAT_SPEAR"]:
				hand_goal += dir * depth
			else:
				hand_goal.z -= maxf(0.0, depth)
		var fp_tip_len := tip_ahead * (1.0 if is_fist else 0.78)
		var fp_butt_len := butt_behind * (1.0 if is_fist else 0.78)
		var tip_goal := hand_goal + dir * fp_tip_len
		return {
			"hand": hand_goal,
			"tip": tip_goal,
			"tip_len": fp_tip_len,
			"butt_len": fp_butt_len,
			"dir": dir,
		}
	# Third person: anchor is shoulder; arm reaches along spherical-arc direction.
	var arm_reach := float(spec["arm_reach_m"])
	var hand_goal_tp: Vector3
	var tip_goal_tp: Vector3
	if thrust_held:
		var ext := clampf(0.28 + depth, 0.08, arm_reach * 0.96)
		var center_shift := Vector3(-sign_x * 0.18, -0.05, 0.0)
		hand_goal_tp = center_shift + dir * ext
		tip_goal_tp = hand_goal_tp + dir * tip_ahead
	elif is_fist:
		var drive := clampf(depth / float(spec["thrust_depth_m"]), 0.0, 1.0)
		var hook_bow_tp := maxf(0.0, cos(yaw * 1.15)) * 0.09 * hook
		var hook_wind_tp := maxf(0.0, yaw * sign_x - 0.20) * 0.07 * hook
		var hook_wrap_tp := maxf(0.0, -yaw * sign_x) * 0.035 * hook
		hand_goal_tp = dir * (lerpf(0.24, arm_reach, drive) + minf(depth, 0.0) + hook_bow_tp)
		hand_goal_tp.y += lerpf(0.135, 0.075, drive) + 0.022 * hook
		hand_goal_tp.x += -sign_x * (drive * 0.060 + hook_wrap_tp) + sign_x * hook_wind_tp
		tip_goal_tp = hand_goal_tp + dir * tip_ahead
	else:
		# Two-hand grip brings the rear right hand close to the chest/hip so Hand.L reaches the forward
		# haft comfortably within the 0.515 m Crag-Born arm length, while maintaining full 1.40+ m reach.
		var keep_out := Vector3(-0.12 if two_handed else 0.02, -0.06 if two_handed else -0.04, 0.0)
		var base_ext := 0.24 if two_handed else 0.38
		var travel := depth if spec.get("frame") in ["STONE_SPEAR", "GREAT_SPEAR"] else depth * 0.62
		var ext := clampf(base_ext + travel, 0.10, arm_reach * 0.96)
		hand_goal_tp = keep_out + dir * ext
		tip_goal_tp = hand_goal_tp + dir * tip_ahead
	return {
		"hand": hand_goal_tp,
		"tip": tip_goal_tp,
		"tip_len": tip_ahead,
		"butt_len": butt_behind,
		"dir": dir,
	}


func _step_arm(p, c, side: int, delta: float, level: int, speed_level_mult: float) -> void:
	var eff_id := active_weapon_for_side(side)
	var spec := WeaponGeometry.spec_for(eff_id)
	var frame := _anchor_frame(p, c, side)
	var origin: Vector3 = frame["origin"]
	var basis: Basis = frame["basis"]
	var is_fp: bool = frame["fp"]

	var goals := _pose_at_angles(side, spec, is_fp, aim_yaw[side], aim_pitch[side], thrust_depth[side], hook_arc[side])
	var tip_goal: Vector3 = goals["tip"]
	var tip_len: float = float(goals["tip_len"])
	var butt_len: float = float(goals["butt_len"])

	# Initialize smoothly from the current aim pose on the first tick after press so there is no snap spike.
	if not world_ready[side]:
		cur_yaw[side] = aim_yaw[side]
		cur_pitch[side] = aim_pitch[side]
		cur_depth[side] = thrust_depth[side]
		cur_hook[side] = hook_arc[side]
		vel_yaw[side] = 0.0
		vel_pitch[side] = 0.0
		vel_depth[side] = 0.0
		hand_local[side] = goals["hand"]
		tip_local[side] = tip_goal
		hand_vel_local[side] = Vector3.ZERO
		tip_vel_local[side] = Vector3.ZERO
		var init_grip := origin + basis * hand_local[side]
		var init_tip := origin + basis * tip_local[side]
		var init_axis := (init_tip - init_grip).normalized()
		if not init_axis.is_normalized():
			init_axis = -basis.z
		world_grip[side] = init_grip
		world_tip[side] = init_tip
		world_butt[side] = init_grip - init_axis * butt_len
		prev_world_grip[side] = init_grip
		prev_world_tip[side] = init_tip
		if is_fp:
			fp_grip_local[side] = hand_local[side]
			fp_tip_local[side] = tip_local[side]
		world_ready[side] = true
		stroke_origin[side] = tip_local[side]
		stroke_furthest[side] = tip_local[side]
		last_aim_world = init_tip
		return

	var prev_grip := world_grip[side]
	var prev_tip := world_tip[side]
	# Contact may translate the whole shaft back to a surface. Its correction
	# must never become attack velocity on the following frame.
	var previous_pose := _pose_at_angles(side, spec, is_fp, cur_yaw[side], cur_pitch[side], cur_depth[side], cur_hook[side])
	var prev_tip_loc: Vector3 = previous_pose["tip"]
	var prev_hand_loc: Vector3 = previous_pose["hand"]
	prev_world_grip[side] = prev_grip
	prev_world_tip[side] = prev_tip

	# Real physical spherical-arc muscle acceleration & angular speed caps: heavier weapons lag more,
	# tired arms slow down, level scaling adds bounded strength, and swings follow a true full-reach arc.
	var stamina_ratio := clampf(c.stamina / 100.0, 0.25, 1.0)
	var grip_speed_mult := float(spec["two_hand_speed_mult"]) if two_handed else 1.0
	if WeaponGeometry.heavy_haft(eff_id) and not two_handed:
		grip_speed_mult *= 0.68
	var thrust_mult := float(spec["thrust_speed_mult"]) if _thrusting(side) else 1.0
	var rate_scale := speed_level_mult * grip_speed_mult * thrust_mult * lerpf(0.66, 1.0, stamina_ratio)
	var is_unarmed := eff_id == "UNARMED"
	var ang_cap := float(spec["arm_speed_cap"]) * rate_scale
	var ang_accel := (float(spec["accel_rate"]) / maxf(tip_len, 0.42)) * rate_scale
	var depth_cap := float(spec["hand_speed_cap"]) * (0.92 if is_unarmed else 0.72) * rate_scale
	var depth_accel := float(spec["accel_rate"]) * rate_scale * (2.4 if _thrusting(side) else (1.75 if is_unarmed else 1.0))

	var dyaw := aim_yaw[side] - cur_yaw[side]
	var dpitch := aim_pitch[side] - cur_pitch[side]
	var ang_err := Vector2(dyaw, dpitch)
	var ang_dist := ang_err.length()
	var desired_ang_vel := Vector2.ZERO
	if ang_dist > 0.0004:
		var brake_ang := minf(ang_cap, ang_dist * (24.0 if is_unarmed else 18.0))
		desired_ang_vel = (ang_err / ang_dist) * brake_ang
	var cur_ang_vel := Vector2(vel_yaw[side], vel_pitch[side]).move_toward(desired_ang_vel, ang_accel * delta)
	if cur_ang_vel.length() > ang_cap:
		cur_ang_vel = cur_ang_vel.normalized() * ang_cap
	vel_yaw[side] = cur_ang_vel.x
	vel_pitch[side] = cur_ang_vel.y
	var next_yaw := clampf(cur_yaw[side] + vel_yaw[side] * delta, -YAW_LIMIT, YAW_LIMIT)
	var next_pitch := clampf(cur_pitch[side] + vel_pitch[side] * delta, PITCH_MIN, PITCH_MAX)

	var ddepth := thrust_depth[side] - cur_depth[side]
	# Give a short jab room to accelerate before braking at extension.
	var response := (40.0 if ddepth > 0.0 else 26.0) if is_unarmed else 20.0
	var desired_depth_vel := clampf(ddepth * response, -depth_cap, depth_cap) if absf(ddepth) > 0.0004 else 0.0
	vel_depth[side] = move_toward(vel_depth[side], desired_depth_vel, depth_accel * delta)
	var next_depth := clampf(cur_depth[side] + vel_depth[side] * delta, -0.24, float(spec["thrust_depth_m"]))
	var next_hook := move_toward(cur_hook[side], hook_arc[side], delta * 10.5) if is_unarmed else 0.0

	var next_pose := _pose_at_angles(side, spec, is_fp, next_yaw, next_pitch, next_depth, next_hook)
	var proposed_hand_local: Vector3 = next_pose["hand"]
	var proposed_tip_local: Vector3 = next_pose["tip"]
	hand_vel_local[side] = (proposed_hand_local - prev_hand_loc) / maxf(delta, 0.001)
	tip_vel_local[side] = (proposed_tip_local - prev_tip_loc) / maxf(delta, 0.001)

	var next_grip := origin + basis * proposed_hand_local
	var next_tip := origin + basis * proposed_tip_local
	var head_speed := tip_vel_local[side].length()
	# A withdrawal chambers the weapon. Only an advancing thrust can hit.
	if _thrusting(side):
		head_speed = maxf(0.0, tip_vel_local[side].dot(next_pose["dir"]))
	stroke_speed[side] = head_speed
	if not GameState.tutorial_cleaved and head_speed >= float(spec["min_speed"]):
		GameState.tutorial_cleaved = true
		p._notify_tutorial_progress()
	last_aim_world = origin + basis * tip_goal

	# If a wall/rock previously closed this stroke, require pulling clear before striking again.
	var head_radius := float(spec["head_radius"])
	var wall_hit := _sweep_wall(p, origin, prev_grip, prev_tip, next_grip, next_tip, head_radius)
	if not wall_hit.is_empty():
		var stop_pt: Vector3 = wall_hit["position"]
		var stop_n: Vector3 = wall_hit["normal"]
		# A newly raised weapon may start beyond the rock. The wielder's
		# anchor is on the playable side even when the previous tip isn't.
		if stop_n.dot(origin - stop_pt) < 0.0:
			stop_n = -stop_n
		var clamped_tip := stop_pt + stop_n * (head_radius * 0.55 + SURFACE_CLEARANCE)
		var clamped_dir := (clamped_tip - next_grip).normalized()
		if not clamped_dir.is_normalized():
			clamped_dir = (prev_tip - prev_grip).normalized()
		var clamped_grip := clamped_tip - clamped_dir * tip_len
		# Convert back into local frame so the weapon physically stops against the rock.
		hand_local[side] = basis.inverse() * (clamped_grip - origin)
		tip_local[side] = basis.inverse() * (clamped_tip - origin)
		vel_yaw[side] *= -0.20
		vel_pitch[side] *= -0.20
		vel_depth[side] = minf(0.0, vel_depth[side])
		cur_depth[side] = minf(cur_depth[side], next_depth)
		world_grip[side] = clamped_grip
		world_tip[side] = clamped_tip
		world_butt[side] = clamped_grip - clamped_dir * butt_len
		if is_fp:
			fp_grip_local[side] = hand_local[side]
			fp_tip_local[side] = tip_local[side]
		# Pull aim target back toward the stopped pose so holding into the wall doesn't drift far behind it.
		var stopped_dir := (tip_local[side] - hand_local[side]).normalized()
		if stopped_dir.is_normalized():
			var sy := clampf(atan2(stopped_dir.x, -stopped_dir.z), -YAW_LIMIT, YAW_LIMIT)
			var sp := clampf(asin(clampf(stopped_dir.y, -0.95, 0.95)), PITCH_MIN, PITCH_MAX)
			cur_yaw[side] = sy
			cur_pitch[side] = sp
			aim_yaw[side] = lerpf(aim_yaw[side], sy, 0.65)
			aim_pitch[side] = lerpf(aim_pitch[side], sp, 0.65)
		if not stroke_closed_rock[side] and head_speed >= float(spec["min_speed"]) * 0.75:
			stroke_closed_rock[side] = true
			stroke_recoil[side] = 1.0
			wall_stop_count += 1
			last_stop_kind = "ROCK"
			last_stop_point = stop_pt
			last_stop_normal = stop_n
			last_penetration_m = 0.0
			last_contact_tick = Engine.get_physics_frames()
			c.register_impact("ROCK", clampf(head_speed / 8.0, 0.45, 1.3))
			c.blade = PackedVector3Array([clamped_grip, stop_pt])
			p._play_sfx_3d("stone_mine", stop_pt, 0.12, -4.0)
			GameState.notify_combat_audio(10.0)
		return
	else:
		# Pulling back off the rock cleanly reopens the stroke once clear.
		if stroke_closed_rock[side] and next_tip.distance_to(last_stop_point) > 0.18:
			stroke_closed_rock[side] = false

	# Check solid contact against shields, bodies, wildlife, buildings and harvest nodes.
	var contact := _find_nearest_solid_contact(p, side, origin, prev_grip, prev_tip, next_grip, next_tip, head_radius)
	if not contact.is_empty():
		var stop_pt: Vector3 = contact["entry"]
		var hit_target: Node3D = contact.get("target")
		var stop_kind: String = str(contact["kind"])
		var surface_n: Vector3 = contact.normal if contact.has("part_index") else _estimate_surface_normal(prev_tip, next_tip, stop_pt, hit_target)
		# Clamp the weapon strictly at the struck surface (< 3 cm penetration guarantee!).
		var clamped_tip := stop_pt + surface_n * SURFACE_CLEARANCE
		var seg_dir := (next_tip - next_grip).normalized()
		if not seg_dir.is_normalized():
			seg_dir = -basis.z
		var clamped_grip := clamped_tip - seg_dir * tip_len
		var depth_m := _measure_body_depth(hit_target, clamped_tip, stop_pt, surface_n)
		last_penetration_m = depth_m
		max_penetration_m = maxf(max_penetration_m, depth_m)
		last_stop_kind = stop_kind
		last_stop_point = stop_pt
		last_stop_normal = surface_n
		last_contact_tick = Engine.get_physics_frames()

		hand_local[side] = basis.inverse() * (clamped_grip - origin)
		tip_local[side] = basis.inverse() * (clamped_tip - origin)
		# Sync spherical state to the stopped pose and bounce cleanly off the surface.
		var stopped_body_dir := (tip_local[side] - hand_local[side]).normalized()
		if stopped_body_dir.is_normalized():
			cur_yaw[side] = clampf(atan2(stopped_body_dir.x, -stopped_body_dir.z), -YAW_LIMIT, YAW_LIMIT)
			cur_pitch[side] = clampf(asin(clampf(stopped_body_dir.y, -0.95, 0.95)), PITCH_MIN, PITCH_MAX)
		# Resolve the hand at the surface while the motor continues along its
		# requested arc. This lets a resting blade slide free without a snap.
		cur_depth[side] = next_depth
		cur_hook[side] = next_hook
		if head_speed >= float(spec["min_speed"]):
			vel_yaw[side] *= -0.15
			vel_pitch[side] *= -0.15
			vel_depth[side] = minf(0.0, vel_depth[side])
		world_grip[side] = clamped_grip
		world_tip[side] = clamped_tip
		world_butt[side] = clamped_grip - seg_dir * butt_len
		if is_fp:
			fp_grip_local[side] = hand_local[side]
			fp_tip_local[side] = tip_local[side]
		c.blade = PackedVector3Array([clamped_grip, stop_pt])

		_apply_solid_contact(p, c, side, eff_id, spec, level, head_speed, contact, prev_tip, next_tip, next_grip)
		return

	# Unobstructed advance along the full-reach spherical arc.
	cur_yaw[side] = next_yaw
	cur_pitch[side] = next_pitch
	cur_depth[side] = next_depth
	cur_hook[side] = next_hook
	hand_local[side] = proposed_hand_local
	tip_local[side] = proposed_tip_local
	world_grip[side] = next_grip
	world_tip[side] = next_tip
	var final_axis := (next_tip - next_grip).normalized()
	if not final_axis.is_normalized():
		final_axis = -basis.z
	world_butt[side] = next_grip - final_axis * butt_len
	if is_fp:
		fp_grip_local[side] = hand_local[side]
		fp_tip_local[side] = tip_local[side]
	c.blade = PackedVector3Array([next_grip, next_tip])

	_rearm(p, side)


func _step_fist(p, c, side: int, dt: float, level: int, spec: Dictionary) -> void:
	var fist: RefCounted = fists[side]
	var basis: Basis = c.swing_basis
	var b: Node = p.leader_unit._physical_body
	fist.sample(b, side, basis, spec)
	var origin: Vector3 = fist.shoulder
	var tip: Vector3 = fist.body.global_position
	var velocity: Vector3 = fist.incident
	var axis := (tip - origin).normalized()
	var grip := tip - axis * float(spec.tip_ahead_m)
	if not world_ready[side]:
		world_tip[side] = tip
		world_grip[side] = grip
		stroke_origin[side] = basis.inverse() * (tip - origin)
		stroke_furthest[side] = stroke_origin[side]
		world_ready[side] = true
	var previous := world_tip[side]
	var old_grip := world_grip[side]
	prev_world_tip[side] = previous
	prev_world_grip[side] = old_grip
	stroke_speed[side] = velocity.length()
	tip_vel_local[side] = basis.inverse() * velocity
	hand_vel_local[side] = tip_vel_local[side]
	last_aim_world = fist.goal
	if not GameState.tutorial_cleaved and stroke_speed[side] >= float(spec.min_speed):
		GameState.tutorial_cleaved = true
		p._notify_tutorial_progress()
	var wall := _sweep_wall(p, origin, old_grip, previous, grip, tip, spec.head_radius)
	var hit := _find_nearest_solid_contact(p, side, origin, old_grip, previous, grip, tip, spec.head_radius)
	var proposed := tip
	if not wall.is_empty() and (hit.is_empty() or previous.distance_to(wall.position) <= previous.distance_to(hit.entry)):
		hit.clear()
		var n: Vector3 = wall.normal
		if n.dot(origin - wall.position) < 0.0:
			n = -n
		tip = wall.position + n * (float(spec.head_radius) + SURFACE_CLEARANCE)
		fist.stop(tip, n)
		last_stop_kind = "ROCK"
		last_stop_point = wall.position
		last_stop_normal = n
		last_contact_tick = Engine.get_physics_frames()
		if not stroke_closed_rock[side] and stroke_speed[side] >= float(spec.min_speed):
			stroke_closed_rock[side] = true
			wall_stop_count += 1
			c.register_impact("ROCK", clampf(stroke_speed[side] / 8.0, 0.45, 1.3), 1.0 if side == 1 else -1.0)
			p._play_sfx_3d("stone_mine", wall.position, 0.12, -4.0)
			GameState.notify_combat_audio(10.0)
	elif not hit.is_empty():
		last_stop_kind = hit.kind
		last_stop_point = hit.entry
		last_stop_normal = hit.normal if hit.has("normal") else _estimate_surface_normal(previous, tip, hit.entry, hit.target)
		last_contact_tick = Engine.get_physics_frames()
		tip = last_stop_point + last_stop_normal * SURFACE_CLEARANCE
		fist.stop(tip, last_stop_normal)
	elif stroke_closed_rock[side] and tip.distance_to(last_stop_point) > 0.18:
		stroke_closed_rock[side] = false
	grip = tip - (tip - origin).normalized() * float(spec.tip_ahead_m)
	world_tip[side] = tip
	world_grip[side] = grip
	world_butt[side] = grip
	hand_local[side] = basis.inverse() * (grip - origin)
	tip_local[side] = basis.inverse() * (tip - origin)
	var direction := tip_local[side].normalized()
	cur_yaw[side] = atan2(direction.x, -direction.z)
	cur_pitch[side] = asin(clampf(direction.y, -1.0, 1.0))
	cur_depth[side] = 0.22 * inverse_lerp(fist.GUARD, fist.reach, tip_local[side].length())
	if p.is_first_person:
		var cam_inv: Basis = p.camera.global_basis.orthonormalized().inverse()
		var fp_g: Vector3 = cam_inv * (grip - p.camera.global_position)
		var fp_t: Vector3 = cam_inv * (tip - p.camera.global_position)
		if fp_g.z > -0.22:
			var shift_z: float = -0.22 - fp_g.z
			fp_g.z += shift_z
			fp_t.z += shift_z
		fp_grip_local[side] = fp_g
		fp_tip_local[side] = fp_t
	c.blade = PackedVector3Array([grip, tip])
	if not hit.is_empty():
		var impact_speed := velocity.length()
		if hit.kind in ["BODY", "SHIELD"]:
			var target_vel := Vector3.ZERO
			var t_node: Node3D = hit.get("target")
			if is_instance_valid(t_node):
				var t_pb: Variant = t_node.get("_physical_body")
				if t_pb != null and is_instance_valid(t_pb) and t_pb.built and hit.has("part_idx"):
					var pidx: int = int(hit["part_idx"])
					if pidx >= 0 and pidx < t_pb.parts.size():
						target_vel = (t_pb.parts[pidx] as RigidBody3D).linear_velocity
				elif t_node is CharacterBody3D:
					target_vel = (t_node as CharacterBody3D).velocity
			var rel_vel := velocity - target_vel
			var rel_speed := rel_vel.length()
			# Blunt knuckles must close into the struck surface; tangential brushing or waving
			# along a torso at full extension transfers negligible normal impulse.
			var closing := maxf(0.0, -rel_vel.dot(last_stop_normal)) / maxf(rel_speed, 0.001)
			if closing < 0.32:
				impact_speed = 0.0
			elif closing < 0.72:
				impact_speed *= smoothstep(0.32, 0.72, closing)
			# A locked-out straight arm waving sideways at its reach limit lacks elbow/shoulder
			# leverage unless driven by radial extension or forward body/shoulder lunge.
			var arm_vec := tip - origin
			var arm_ratio := arm_vec.length() / maxf(fist.reach, 0.1)
			if arm_ratio > 0.86 and impact_speed > 0.0:
				var arm_dir := arm_vec.normalized()
				var drive_speed := maxf(0.0, (velocity - fist.shoulder_vel).dot(arm_dir)) + maxf(0.0, -fist.shoulder_vel.dot(last_stop_normal))
				var straight_lock := smoothstep(0.86, 0.96, arm_ratio)
				var drive_trust := smoothstep(0.5, 2.4, drive_speed)
				impact_speed *= lerpf(1.0, lerpf(0.20, 1.0, drive_trust), straight_lock)
		_apply_solid_contact(p, c, side, "UNARMED", spec, level, impact_speed, hit, previous, proposed, grip)
	else:
		_rearm(p, side)
	# During impact pause no new motor impulse should slip past the stop.
	fist.drive(p._physical_chief.arm_strength if c.hitstop_remaining <= 0.0 else 0.0, dt)


func shared_haft() -> bool:
	return haft != null and offhand_free and (two_handed or WeaponGeometry.heavy_haft(weapon_id))


func _step_haft(p, c, side: int, dt: float, level: int, spec: Dictionary, drive: PhysicalHaft) -> void:
	var basis: Basis = c.swing_basis
	drive.sample(p.leader_unit._physical_body, basis, spec, shared_haft(), side, grip_slide)
	var origin := drive.hand.shoulder
	var grip := drive.grip()
	var axis := drive.weapon.global_basis.y
	var tip := grip + axis * (float(spec.tip_ahead_m) - grip_slide)
	if drive.driver != side:
		if drive.driver >= 0:
			var old := drive.driver
			stroke_hit_ids[side] = stroke_hit_ids[old].duplicate()
			stroke_committed[side] = stroke_committed[old]
			stroke_supply[side] = stroke_supply[old]
			stroke_closed_rock[side] = stroke_closed_rock[old]
			stroke_clear[side] = stroke_clear[old]
			stroke_last_contact[side] = stroke_last_contact[old]
		drive.driver = side
		world_ready[side] = false
	if not world_ready[side]:
		world_tip[side] = tip
		world_grip[side] = grip
		stroke_origin[side] = basis.inverse() * (tip - origin)
		stroke_furthest[side] = stroke_origin[side]
		world_ready[side] = true
	var previous := world_tip[side]
	var old_grip := world_grip[side]
	prev_world_tip[side] = previous
	prev_world_grip[side] = old_grip
	last_aim_world = drive.hand.goal + drive.aim * (float(spec.tip_ahead_m) - grip_slide)
	var wall := _sweep_wall(p, origin, old_grip, previous, grip, tip, spec.head_radius)
	var hit := _find_nearest_solid_contact(p, side, origin, old_grip, previous, grip, tip, spec.head_radius)
	var proposed := tip
	var proposed_grip := grip
	var velocity := drive.velocity_at(tip)
	hand_vel_local[side] = basis.inverse() * drive.velocity_at(grip)
	if not wall.is_empty() and (hit.is_empty() or previous.distance_to(wall.position) <= previous.distance_to(hit.entry)):
		hit.clear()
		var n: Vector3 = wall.normal
		if n.dot(origin - wall.position) < 0.0:
			n = -n
		last_stop_kind = "ROCK"
		last_stop_point = wall.position
		last_stop_normal = n
		last_contact_tick = Engine.get_physics_frames()
		drive.stop(tip, n, maxf(0.0, float(spec.head_radius) + SURFACE_CLEARANCE - n.dot(tip - last_stop_point)))
		if not stroke_closed_rock[side] and velocity.length() >= float(spec.min_speed):
			stroke_closed_rock[side] = true
			wall_stop_count += 1
			c.register_impact("ROCK", clampf(velocity.length() / 8.0, 0.45, 1.3))
			p._play_sfx_3d("stone_mine", wall.position, 0.12, -4.0)
			GameState.notify_combat_audio(10.0)
	elif not hit.is_empty():
		last_stop_kind = hit.kind
		last_stop_point = hit.entry
		last_stop_normal = hit.normal if hit.has("normal") else _estimate_surface_normal(previous, tip, hit.entry, hit.target)
		last_contact_tick = Engine.get_physics_frames()
		velocity = drive.velocity_at(last_stop_point)
		var contact := grip + axis * clampf(axis.dot(last_stop_point - grip), 0.0, spec.tip_ahead_m - grip_slide)
		drive.stop(contact, last_stop_normal, maxf(0.0, SURFACE_CLEARANCE - last_stop_normal.dot(contact - last_stop_point)))
	elif stroke_closed_rock[side] and tip.distance_to(last_stop_point) > 0.18:
		stroke_closed_rock[side] = false
	stroke_speed[side] = velocity.length()
	tip_vel_local[side] = basis.inverse() * velocity
	if not GameState.tutorial_cleaved and stroke_speed[side] >= float(spec.min_speed):
		GameState.tutorial_cleaved = true
		p._notify_tutorial_progress()
	grip = drive.grip()
	tip = grip + axis * (float(spec.tip_ahead_m) - grip_slide)
	world_tip[side] = tip
	world_grip[side] = grip
	world_butt[side] = grip - axis * (float(spec.butt_behind_m) + grip_slide)
	hand_local[side] = basis.inverse() * (grip - origin)
	tip_local[side] = basis.inverse() * (tip - origin)
	var direction := basis.inverse() * axis
	cur_yaw[side] = atan2(direction.x, -direction.z)
	cur_pitch[side] = asin(clampf(direction.y, -1.0, 1.0))
	if p.is_first_person:
		fp_grip_local[side] = basis.inverse() * (grip - p.camera.global_position)
		fp_tip_local[side] = basis.inverse() * (tip - p.camera.global_position)
	c.blade = PackedVector3Array([grip, tip])
	if c.hitstop_remaining <= 0.0:
		if not hit.is_empty():
			_apply_solid_contact(p, c, side, weapon_id, spec, level, velocity.length(), hit, previous, proposed, proposed_grip)
		else:
			_rearm(p, side)
	var strength: float = p._physical_chief.arm_strength * (1.35 if two_handed else 1.0)
	drive.drive(strength if c.hitstop_remaining <= 0.0 else 0.0, dt)


func _rearm(p, side: int) -> void:
	# Track stroke reversal / clear-of-targets so a deliberate follow-up swing rearms cleanly.
	var clear_dist := 0.14 if fists[side] != null else REARM_CLEAR_DIST
	var rev_dist := 0.09 if fists[side] != null else REARM_REVERSAL_DIST
	if tip_local[side].distance_to(stroke_origin[side]) > stroke_furthest[side].distance_to(stroke_origin[side]):
		stroke_furthest[side] = tip_local[side]
	if not stroke_clear[side] and tip_local[side].distance_to(stroke_last_contact[side]) > clear_dist:
		stroke_clear[side] = true
	if stroke_committed[side] and stroke_clear[side] and p._attack_cd <= 0.0 \
			and tip_local[side].distance_to(stroke_furthest[side]) > rev_dist \
			and (tip_vel_local[side]).dot(stroke_furthest[side] - stroke_origin[side]) < 0.0:
		stroke_origin[side] = stroke_furthest[side]
		stroke_committed[side] = false
		stroke_hit_ids[side].clear()


## Tests Jolt world geometry and Waking Hollow cave walls from EITHER side using both cast_motion
## and backface-enabled rays so neither a fast sweep nor a slow poke can pass through rock.
func _sweep_wall(p, origin: Vector3, prev_grip: Vector3, prev_tip: Vector3,
		next_grip: Vector3, next_tip: Vector3, radius: float) -> Dictionary:
	var leader: CharacterBody3D = p.leader_unit
	var space := leader.get_world_3d().direct_space_state
	var exclude: Array[RID] = [leader.get_rid()]
	if is_instance_valid(_weapon_body):
		exclude.append(_weapon_body.get_rid())

	# 1. Ray along the weapon shaft from anchor/grip to proposed tip (catches walls on slow pokes & either side).
	for pair: Array in [[origin, next_tip], [next_grip, next_tip], [prev_tip, next_tip]]:
		var from: Vector3 = pair[0]
		var to: Vector3 = pair[1]
		if from.distance_squared_to(to) < 0.00001:
			continue
		var q := PhysicsRayQueryParameters3D.create(from, to, WALL_MASK, exclude)
		q.hit_back_faces = true
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			var collider: Object = hit.get("collider")
			if collider is StaticBody3D and not collider.has_method("take_damage") \
					and absf((hit["normal"] as Vector3).y) <= WALL_NORMAL_Y:
				return hit

	# 2. Continuous Jolt sphere sweep along the head's motion path (catches thin ribs & angled walls).
	var motion := next_tip - prev_tip
	if motion.length_squared() >= 0.00002:
		_shape_query_sphere.radius = maxf(0.025, radius * 0.85)
		var sq := PhysicsShapeQueryParameters3D.new()
		sq.shape = _shape_query_sphere
		sq.transform = Transform3D(Basis.IDENTITY, prev_tip)
		sq.motion = motion
		sq.collision_mask = WALL_MASK
		sq.exclude = exclude
		var cast := space.cast_motion(sq)
		if cast.size() == 2 and cast[1] < 1.0:
			var impact_pos := prev_tip + motion * cast[1]
			var probe := PhysicsRayQueryParameters3D.create(prev_tip, impact_pos + motion.normalized() * (radius + 0.08), WALL_MASK, exclude)
			probe.hit_back_faces = true
			var rhit := space.intersect_ray(probe)
			if not rhit.is_empty():
				var collider: Object = rhit.get("collider")
				if collider is StaticBody3D and not collider.has_method("take_damage") \
						and absf((rhit["normal"] as Vector3).y) <= WALL_NORMAL_Y:
					return rhit
	return {}


## Finds the nearest solid hit along the swept weapon segment: shield OBB, human body zones,
## wildlife spheres, hostile buildings, or player harvest nodes.
func _find_nearest_solid_contact(p, _side: int, origin: Vector3, prev_grip: Vector3, prev_tip: Vector3,
		next_grip: Vector3, next_tip: Vector3, head_radius: float) -> Dictionary:
	var leader: CharacterBody3D = p.leader_unit
	var best_t := INF
	var best := {}
	var max_reach := origin.distance_to(next_tip) + 1.2
	var mid_grip := prev_grip.lerp(next_grip, 0.5)
	var mid_tip := prev_tip.lerp(next_tip, 0.5)

	# 1. Human targets (shields first, then posed body zones).
	for target: Node3D in GameState.spatial_index.query_units_in_radius(origin, max_reach):
		if target == leader or not ArenaRules.allows_attack(leader, target) or not PlayerCombatSweep.can_target_human(p, target):
			continue
		if target.has_method("is_dodge_evading") and target.is_dodge_evading():
			continue
		# Check offhand shield OBB first so a physical shield stops the blade before it reaches the torso.
		var shield_hit := _shield_contact(target, prev_tip, next_tip, next_grip, head_radius)
		if not shield_hit.is_empty():
			# Prioritize the first surface met along the sweep path (shield sits in front of / beside torso).
			var d := prev_tip.distance_to(shield_hit["entry"])
			if d < best_t:
				best_t = d
				best = {
					"kind": "SHIELD",
					"target": target,
					"entry": shield_hit["entry"],
					"point": shield_hit["entry"],
					"normal": shield_hit["normal"],
					"shield": shield_hit.get("shield_node"),
				}
		var body_hit := _human_body_contact(target, prev_grip, prev_tip, mid_grip, mid_tip, next_grip, next_tip, head_radius)
		if not body_hit.is_empty():
			var entry: Vector3 = body_hit["point"]
			var d := prev_tip.distance_to(entry)
			if d < best_t:
				best_t = d
				best = body_hit.duplicate()
				best["kind"] = "BODY"
				best["target"] = target
				best["entry"] = entry

	# 2. Wildlife / bosses.
	for target: Node3D in GameState.spatial_index.query_wildlife_in_radius(origin, max_reach + 1.2):
		if not ArenaRules.allows_attack(leader, target) or target.is_protected_from(0):
			continue
		var w_hit := PlayerCombatSweep.swing_contact(p, target, PackedVector3Array([prev_grip, prev_tip]), PackedVector3Array([next_grip, next_tip]))
		if not w_hit.is_empty():
			var entry: Vector3 = w_hit.get("entry", w_hit["point"])
			var d := origin.distance_to(entry)
			if d < best_t:
				best_t = d
				best = w_hit.duplicate()
				best["kind"] = "WILDLIFE"
				best["target"] = target
				best["entry"] = entry

	# 3. Hostile buildings.
	if not leader.is_arena_combatant:
		for target: Node3D in GameState.spatial_index.query_buildings_in_radius(origin, max_reach):
			if target.hp <= 0.0 or not GameState.is_hostile(0, target.faction_id):
				continue
			var b_hit := PlayerCombatSweep.swing_contact(p, target, PackedVector3Array([prev_grip, prev_tip]), PackedVector3Array([next_grip, next_tip]))
			if not b_hit.is_empty():
				var entry: Vector3 = b_hit["point"]
				var d := origin.distance_to(entry)
				if d < best_t:
					best_t = d
					best = b_hit.duplicate()
					best["kind"] = "BUILDING"
					best["target"] = target
					best["entry"] = entry

	# 4. Player harvest nodes (trees & rocks in the valley).
	var interior: Node = p._cave_expedition()
	var in_cave: bool = is_instance_valid(interior) and interior.is_active() == true
	if not leader.is_arena_combatant and not p.is_mounted() and not in_cave \
			and is_instance_valid(GameState.world_node) and GameState.world_node.has_method("player_nodes"):
		var prev_seg := PackedVector3Array([prev_grip, prev_tip])
		var cur_seg := PackedVector3Array([next_grip, next_tip])
		for node: Node3D in GameState.world_node.player_nodes():
			var nid := str(node.get_meta("player_node_id"))
			if not PlayerGathering.is_swing_node(node) or PlayerGathering.is_felled(GameState, nid):
				continue
			if Vector2(node.global_position.x - origin.x, node.global_position.z - origin.z).length() > max_reach + PlayerGathering.ROCK_RADIUS:
				continue
			var h_pt := PlayerCombatSweep.harvest_contact(p, node, prev_seg, cur_seg)
			if h_pt != Vector3.INF:
				var d := origin.distance_to(h_pt)
				if d < best_t:
					best_t = d
					best = {
						"kind": "HARVEST",
						"target": node,
						"entry": h_pt,
						"point": h_pt,
					}
	return best


func _human_body_contact(target: Node3D, prev_grip: Vector3, prev_tip: Vector3,
		mid_grip: Vector3, mid_tip: Vector3, next_grip: Vector3, next_tip: Vector3, head_radius: float) -> Dictionary:
	var pad := maxf(0.025, head_radius * 0.65)
	var pb: Variant = target.get("_physical_body")
	if pb != null and is_instance_valid(pb) and pb.built:
		var phit: Dictionary = pb.resolve_physical_contact(prev_tip, next_tip, pad)
		if not phit.is_empty():
			return phit
		phit = pb.resolve_physical_contact(next_grip, next_tip, pad)
		if not phit.is_empty():
			return phit
	if target._skinned_trial != null:
		# Test the weapon's motion path first so we always catch the outer entry face cleanly.
		var hit: Dictionary = target._skinned_trial.resolve_body_contact(prev_tip, next_tip, pad, pb)
		if not hit.is_empty():
			return hit
		hit = target._skinned_trial.resolve_body_contact(next_grip, next_tip, pad, pb)
		if not hit.is_empty():
			return hit
		return target._skinned_trial.resolve_body_contact(mid_grip, mid_tip, pad, pb)
	var point: Variant = ProjectileImpact.sphere_contact(prev_tip, next_tip, target.projectile_aim_point(), 0.42 + pad)
	if not (point is Vector3):
		point = ProjectileImpact.sphere_contact(next_grip, next_tip, target.projectile_aim_point(), 0.42 + pad)
	return {"point": point, "zone": target.projectile_hit_zone(point)} if point is Vector3 else {}


## Solid oriented-box contact test against the visible offhand shield mounted on Hand.L.
func _shield_contact(target: Node3D, prev_tip: Vector3, next_tip: Vector3, next_grip: Vector3, head_radius: float) -> Dictionary:
	if target.get("knocked_down") == true or not TacticalCombat.has_shield(target):
		return {}
	var offhand_id: String = target.get_equipped_offhand_id() if target.has_method("get_equipped_offhand_id") else ""
	var sspec := WeaponGeometry.shield_spec(offhand_id)
	if sspec.is_empty():
		return {}
	var pad := Vector3.ONE * maxf(0.05, head_radius * 0.9)
	var rig: Node = target.get("_skinned_trial")
	if rig != null and rig.get("_skeleton") is Skeleton3D:
		var sk: Skeleton3D = rig.get("_skeleton")
		var slot := sk.get_node_or_null("Offhand") as Node3D
		if slot != null and slot.visible:
			# Test directly against the mounted shield mesh's oriented bounding box in world space.
			for node in slot.find_children("*", "MeshInstance3D", true, false):
				var mi := node as MeshInstance3D
				if mi == null or not mi.visible or mi.mesh == null:
					continue
				var aabb := mi.get_aabb()
				var bmin := aabb.position - pad
				var bmax := aabb.end + pad
				var xf := mi.global_transform
				var inv := xf.affine_inverse()
				for seg: Array in [[prev_tip, next_tip], [next_grip, next_tip]]:
					var a := inv * (seg[0] as Vector3)
					var b := inv * (seg[1] as Vector3)
					var hit_local := _segment_aabb(a, b, bmin, bmax)
					if not hit_local.is_empty():
						var pt_world := xf * (hit_local["point"] as Vector3)
						var n_world := (xf.basis * (hit_local["normal"] as Vector3)).normalized()
						return {"entry": pt_world, "normal": n_world, "shield_node": slot}
	var shield_xf := Transform3D(target.global_basis, target.global_position + Vector3.UP * 1.15 - target.global_basis.x * 0.34 - target.global_basis.z * 0.25)
	var half: Vector3 = (sspec["half_extents"] as Vector3) + pad
	var center_local: Vector3 = sspec["offset"]
	var box_xf := Transform3D(shield_xf.basis.orthonormalized(), shield_xf * center_local)
	var inv_fb := box_xf.affine_inverse()
	for seg: Array in [[prev_tip, next_tip], [next_grip, next_tip]]:
		var a := inv_fb * (seg[0] as Vector3)
		var b := inv_fb * (seg[1] as Vector3)
		var hit_local := _segment_aabb(a, b, -half, half)
		if not hit_local.is_empty():
			var pt_world := box_xf * (hit_local["point"] as Vector3)
			var n_world := (box_xf.basis * (hit_local["normal"] as Vector3)).normalized()
			return {"entry": pt_world, "normal": n_world, "shield_node": null}
	return {}


static func _segment_aabb(a: Vector3, b: Vector3, bmin: Vector3, bmax: Vector3) -> Dictionary:
	var d := b - a
	var tmin := 0.0
	var tmax := 1.0
	var hit_n := Vector3.FORWARD
	for axis in 3:
		var o := a[axis]
		var dir := d[axis]
		if absf(dir) < 1e-6:
			if o < bmin[axis] or o > bmax[axis]:
				return {}
		else:
			var inv_d := 1.0 / dir
			var t1 := (bmin[axis] - o) * inv_d
			var t2 := (bmax[axis] - o) * inv_d
			var n := Vector3.ZERO
			n[axis] = -1.0
			if t1 > t2:
				var tmp := t1
				t1 = t2
				t2 = tmp
				n[axis] = 1.0
			if t1 > tmin:
				tmin = t1
				hit_n = n
			tmax = minf(tmax, t2)
			if tmin > tmax:
				return {}
	return {"point": a + d * tmin, "normal": hit_n}


func _estimate_surface_normal(prev_tip: Vector3, next_tip: Vector3, stop_pt: Vector3, target: Node3D) -> Vector3:
	var motion := prev_tip - next_tip
	if motion.length_squared() > 0.0001:
		return motion.normalized()
	if is_instance_valid(target):
		var away := stop_pt - (target.global_position + Vector3.UP * 1.1)
		if away.length_squared() > 0.0001:
			return away.normalized()
	return Vector3.BACK


## Measures penetration depth of the clamped weapon tip past the struck body's outer surface (m).
func _measure_body_depth(target: Node3D, clamped_tip: Vector3, entry_pt: Vector3, surface_n: Vector3) -> float:
	if not is_instance_valid(target):
		return 0.0
	var inward := -(clamped_tip - entry_pt).dot(surface_n)
	return maxf(0.0, inward)


func _apply_solid_contact(p, c, side: int, eff_id: String, spec: Dictionary, level: int,
		head_speed: float, contact: Dictionary, prev_tip: Vector3, next_tip: Vector3, next_grip: Vector3) -> void:
	var kind: String = str(contact["kind"])
	var target: Node3D = contact.get("target")
	if not is_instance_valid(target):
		return
	var tid := target.get_instance_id()

	# Line-of-sight wall check (cave-safe with hit_back_faces = true).
	var origin: Vector3 = _anchor_frame(p, c, side)["origin"]
	var leader_u: CharacterBody3D = p.leader_unit
	var los_mask := WALL_MASK
	var los_q := PhysicsRayQueryParameters3D.create(origin, contact["entry"], los_mask, [leader_u.get_rid()])
	los_q.hit_back_faces = true
	var los_hit: Dictionary = leader_u.get_world_3d().direct_space_state.intersect_ray(los_q)
	if not los_hit.is_empty():
		var col: Object = los_hit.get("collider")
		if col != target and col is StaticBody3D and not col.has_method("take_damage") \
				and absf((los_hit["normal"] as Vector3).y) <= WALL_NORMAL_Y:
			return

	# Solid shield contact stops the blow cleanly without passing through into the torso.
	if kind == "SHIELD":
		if stroke_hit_ids[side].has(tid):
			return
		var impact := WeaponGeometry.evaluate_impact(eff_id, head_speed, two_handed, _thrusting(side), stroke_supply[side], level)
		if int(impact["band"]) == WeaponGeometry.StrengthBand.NONE:
			return
		stroke_hit_ids[side][tid] = true
		stroke_last_contact[side] = tip_local[side]
		stroke_clear[side] = false
		stroke_recoil[side] = 1.0
		shield_stop_count += 1
		var sh_pb: Variant = target.get("_physical_body")
		if sh_pb != null and is_instance_valid(sh_pb):
			var sh_dir := (next_tip - prev_tip).normalized()
			if not sh_dir.is_normalized():
				sh_dir = (target.global_position - leader_u.global_position).normalized()
			sh_pb.apply_shield_block_impulse(sh_dir, float(impact["momentum"]))
		c.register_impact("GUARDED", clampf(float(impact["force"]), 0.4, 1.4))
		p._play_sfx_3d(ImpactAudio.shield(int(impact["band"])), contact["entry"], 0.08, -1.0)
		GameState.notify_combat_audio(14.0)
		return

	# Player harvest node (tree/rock): keeps K0's exact one-credit harvest authority.
	if kind == "HARVEST":
		if stroke_hit_ids[side].has(tid):
			return
		var min_sp := float(spec["min_speed"])
		if head_speed < min_sp:
			return
		stroke_hit_ids[side][tid] = true
		stroke_last_contact[side] = tip_local[side]
		stroke_clear[side] = false
		stroke_recoil[side] = 1.0
		var w_def: Dictionary = GameData.WEAPON_DEFS.get(eff_id, GameData.WEAPON_DEFS["UNARMED"]).duplicate()
		c.weapon = w_def
		PlayerCombatSweep.strike_player_node(p, target, contact["entry"])
		return

	# Body / wildlife / building strike.
	if stroke_hit_ids[side].has(tid):
		return
	var impact := WeaponGeometry.evaluate_impact(eff_id, head_speed, two_handed, _thrusting(side), stroke_supply[side], level)
	var band: int = int(impact["band"])
	if band == WeaponGeometry.StrengthBand.NONE:
		return

	# Spend stamina once per committed stroke.
	if not stroke_committed[side]:
		var effort := clampf(float(impact["force"]) / 1.50, 0.0, 1.0)
		var cost := lerpf(10.0, 24.0, effort) * (0.88 if two_handed else 1.0)
		stroke_supply[side] = minf(c.stamina, cost) / maxf(cost, 1.0)
		c.spend(minf(c.stamina, cost * stroke_supply[side] + Armour.swing_cost(leader_u)))
		# Re-evaluate with exact stamina supply for this committed strike.
		impact = WeaponGeometry.evaluate_impact(eff_id, head_speed, two_handed, _thrusting(side), stroke_supply[side], level)
		band = int(impact["band"])
		if band == WeaponGeometry.StrengthBand.NONE:
			return

	var base_def: Dictionary = GameData.WEAPON_DEFS.get(eff_id, GameData.WEAPON_DEFS["UNARMED"]).duplicate()
	BossMechanics.receive_melee(target, impact)
	var motion: Vector3 = c.swing_basis * tip_vel_local[side]
	var orientation: Basis = c.swing_basis
	var drive := drive_for(side)
	if drive != null and drive.blade and eff_id == weapon_id:
		orientation = drive.edge_basis
	var scale := WeaponGeometry.resolve_landing(base_def, next_grip, next_tip, contact.entry, motion, orientation)
	last_landing = base_def.landing
	var force: float = float(impact["force"]) * scale
	var kb_speed: float = float(impact["knockback"])
	var stagger_sec: float = float(impact["stagger"])
	base_def["knockback_force"] = kb_speed
	base_def["knockback_chance"] = 1.0 if band >= WeaponGeometry.StrengthBand.HEAVY else (0.55 if band == WeaponGeometry.StrengthBand.BRISK else 0.0)
	base_def["push_scale"] = force
	base_def["strength_band"] = band
	base_def["physical_momentum"] = float(impact["momentum"])
	base_def["physical_knockback_speed"] = kb_speed
	base_def["physical_stagger"] = stagger_sec

	# K1c directional guard check: an alert NPC guarding the struck quadrant blocks/parries;
	# striking around their guard quadrant lands cleanly with full physical impact.
	if kind == "BODY" and target.has_method("get_equipped_weapon_id") and float(target.get("_npc_guard_remaining")) > 0.0 \
			and not target.is_wounded and not target.is_staggered():
		var to_chief := (leader_u.global_position - target.global_position) * Vector3(1.0, 0.0, 1.0)
		var facing_chief := to_chief.length_squared() > 0.001 and (-target.global_basis.z).dot(to_chief.normalized()) >= 0.45
		var g_zone: String = str(target.get("_duel_guard_zone"))
		var inc_zone := NpcDuelAI.incoming_zone_from_point(target, contact["entry"], _thrusting(side))
		if facing_chief and NpcDuelAI.guard_covers_zone(g_zone, inc_zone):
			var g_res: Dictionary = TacticalCombat.resolve_guard_hit(target, leader_u, p._melee_base_damage() * force, base_def, band >= WeaponGeometry.StrengthBand.HEAVY)
			var g_outcome := str(g_res.get("outcome", "guard"))
			if g_outcome == "parry" or g_outcome == "guard":
				stroke_hit_ids[side][tid] = true
				stroke_last_contact[side] = tip_local[side]
				stroke_clear[side] = false
				stroke_recoil[side] = 1.0
				shield_stop_count += 1
				last_stop_kind = "PARRY" if g_outcome == "parry" else "GUARD"
				var g_pb: Variant = target.get("_physical_body")
				if g_pb != null and is_instance_valid(g_pb):
					var g_dir := (next_tip - prev_tip).normalized()
					if not g_dir.is_normalized():
						g_dir = (target.global_position - leader_u.global_position).normalized()
					g_pb.apply_shield_block_impulse(g_dir, float(impact["momentum"]))
				c.register_impact("GUARDED", clampf(force, 0.4, 1.4))
				if float(g_res.get("damage", 0.0)) <= 0.01:
					return
				c.damage = float(g_res["damage"])
				c.weapon = base_def
				c.force = force
				var chip_hit := contact.duplicate()
				chip_hit["direction"] = (next_tip - prev_tip).normalized() if next_tip.distance_squared_to(prev_tip) > 0.0001 else -leader_u.global_basis.z
				chip_hit["shield"] = true
				var chip_hp_before: float = float(target.get("hp")) if "hp" in target else 0.0
				target.take_damage(c.damage, leader_u, 0, base_def, chip_hit["direction"], int(contact.get("zone", GameData.HitZone.TORSO)), chip_hit)
				if "hp" in target:
					last_damage = maxf(0.0, chip_hp_before - float(target.get("hp")))
				return

	c.weapon = base_def
	c.force = force
	var base_dmg: float = p._melee_base_damage()
	if eff_id == "UNARMED" and weapon_id != "UNARMED":
		# Left-hand punch while holding a spear in the right hand uses unarmed base damage.
		base_dmg = float(p.leader_unit.unarmed_attack_damage) * 1.45
	c.damage = base_dmg * force

	if not stroke_committed[side]:
		stroke_committed[side] = true
		p._commit_melee(base_def, 0.28, false)

	stroke_hit_ids[side][tid] = true
	stroke_last_contact[side] = tip_local[side]
	stroke_clear[side] = false
	stroke_recoil[side] = clampf(0.45 + float(band) * 0.25, 0.5, 1.2)

	last_head_speed = head_speed
	last_momentum = float(impact["momentum"])
	last_band = band
	last_band_name = str(impact["band_name"])
	last_force = force
	last_knockback = kb_speed
	last_part = contact.get("bone_name", "")
	if last_part.is_empty() and contact.has("bone") and kind == "BODY":
		last_part = target._skinned_trial._skeleton.get_bone_name(contact.bone)
	var tangent := Armour.glance(target, contact, base_def, band >= WeaponGeometry.StrengthBand.HEAVY, c.swing_basis * tip_vel_local[side])
	if tangent != Vector3.ZERO:
		# Preserve tangential motion in the motor. Next frame still sweeps the full shaft.
		var local: Vector3 = c.swing_basis.inverse() * tangent
		var radius := maxf(0.25, tip_local[side].length())
		var right := Vector3.RIGHT.rotated(Vector3.UP, -cur_yaw[side])
		var axis := (tip_local[side] - hand_local[side]).normalized()
		tip_vel_local[side] = local
		vel_yaw[side] = local.dot(right) / radius
		vel_pitch[side] = local.dot(right.cross(axis)) / radius
		vel_depth[side] = local.dot(axis)
		stroke_recoil[side] = 0.18
		CombatVFX.spawn_damage_popup(target, "Glance", Color("9beafa"))
		glance_count += 1
		last_stop_kind = "GLANCE"
		last_damage = 0.0
		c.damage = 0.0
		c.register_impact("GLANCE", 0.45)
		p._play_sfx_3d("guard_block", contact.point, 0.06, -2.0)
		GameState.notify_combat_audio(14.0)
		return
	hit_count += 1

	var hit_info := contact.duplicate()
	hit_info["direction"] = (next_tip - prev_tip)
	hit_info["facing"] = -c.swing_basis.z
	var heavy: bool = band >= WeaponGeometry.StrengthBand.HEAVY
	var damage := UnitCombatAI.resolve_melee_defense(target, p.leader_unit, c.damage, base_def, heavy)
	var hit_strength_visual := clampf(0.45 + float(band) * 0.30, 0.45, 1.35)
	c.register_impact("GUARDED" if damage < c.damage * 0.99 else "HIT", hit_strength_visual, 1.0 if side == 1 else -1.0)
	var hp_before: float = float(target.get("hp")) if "hp" in target else 0.0
	if damage > 0.0:
		UnitCombatAI.apply_melee_damage(p.leader_unit, target, damage, 0, base_def, heavy, 0.0, hit_info)
	last_damage = maxf(0.0, hp_before - float(target.get("hp"))) if "hp" in target else damage
	GameState.notify_combat_audio(14.0)


func _sync_jolt_body(side: int) -> void:
	if not is_instance_valid(_weapon_body) or not world_ready[side]:
		return
	var grip := world_grip[side]
	var tip := world_tip[side]
	var axis := (tip - grip).normalized()
	if not axis.is_normalized():
		axis = Vector3.UP
	var b := Basis(Quaternion(Vector3.UP, axis)).orthonormalized()
	_weapon_body.global_transform = Transform3D(b, grip - axis * grip_slide)
