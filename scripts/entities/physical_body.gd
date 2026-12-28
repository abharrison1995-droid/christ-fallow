extends Node3D
## K1c production Tier A physical human body (the spec's 12 bones: Hips, Spine, Chest, Head,
## upper/lower arms, upper/lower legs). Follows authored animation clips through strength-limited
## implicit PD muscles and ConeTwist joint limits, with capsule-leading CoM walking, stance push,
## capture-point catch-up steps, localized hit response, and physical arm recoil.

const PoseTap = preload("res://scripts/entities/physical_body_pose.gd")
const WeaponGeometry = preload("res://scripts/entities/weapon_geometry.gd")

const BODY_LAYER := 1 << 9
const WORLD_MASK := 1
const MIRROR := Transform3D(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3.ZERO)
const GRAVITY := 9.8
const BLOW_SPEED := 32.0
const BLOW_STRETCH := 0.14
const COM_ACCEL_CAPSULE := 34.0
const HIP_ACCEL := 40.0
const WALK_LEAN_PITCH_MAX := 0.22
const WALK_LEAN_BANK_MAX := 0.16
const TURN_RATE := 7.5
const FOOT_FORCE := 310.0
const CHEST_COUPLE := 0.9
const TRUNK_INERTIA := 0.42
const LIMB_INERTIA_SCALE := 1.45
const CAPTURE_LEAD := 0.26
const STEP_TRIGGER_DIST := 0.20
const STEP_LIFT := 0.11
const STEP_MAX_REACH := 0.46
# Arm joints are turned by Jolt Generic6DOF angular velocity motors (K1a steps 2-3) beside their cone-twist
# limits. The script PD below can only stay stable at 30 Hz with ~2 Nm/rad at the shoulder, which left the
# arms 90-170 deg off the animation while walking and swinging; the solver enforces a motor every step.
const MOTOR_SIGN := -1.0  # Godot 4.8's Jolt joint turns the child opposite to the target velocity's sign.
const MOTOR_GAIN := {"UpperArm": 9.0, "LowerArm": 10.0, "Head": 8.0, "Spine": 8.0, "Chest": 8.0}  # 1/s: joint speed asked per radian of error.
# Shoulder and elbow motor limits in rad/s. Keep head-heavy weapons slower.
const ARM_SPEED := {
	"UNARMED": 20.0, "FLINT_DIRK": 20.0, "DEEP_SHIV": 20.0,
	"BARBED_JAVELIN": 18.5, "STONE_SPEAR": 18.0, "GREAT_SPEAR": 16.5,
	"WOODEN_CLUB": 17.5, "GLOOM_CLUB": 17.0, "WAR_CLUB": 16.0, "OBSIDIAN_CLEAVER": 16.0,
}
const ARM_SPEED_DEFAULT := 17.0
const HEAD_SPEED := 10.0
const TRUNK_SPEED := 7.0
const SHIELD_ARM_SPEED := 8.0  # A braced shield arm moves deliberately; fast whips yank the chest over.

# The spec's 12 physical bones (PHYSICAL_COMBAT.md):
# Bone -> [parent part, tail bone or "" (cap), cap length, radius, mass, strength Nm, omega, swing deg, twist deg]
const PARTS := {
	"Hips": ["", "Spine", 0.0, 0.13, 9.0, 0.0, 0.0, 0.0, 0.0],
	"Spine": ["Hips", "Chest", 0.0, 0.13, 8.0, 520.0, 15.0, 35.0, 25.0],
	"Chest": ["Spine", "Neck", 0.0, 0.14, 9.0, 520.0, 15.0, 35.0, 25.0],
	"Head": ["Chest", "", 0.21, 0.11, 4.0, 95.0, 14.0, 50.0, 60.0],
	"UpperArm.L": ["Chest", "LowerArm.L", 0.0, 0.055, 2.5, 240.0, 20.0, 150.0, 80.0],
	"LowerArm.L": ["UpperArm.L", "Hand.L", 0.0, 0.052, 2.3, 210.0, 20.0, 150.0, 70.0],
	"UpperArm.R": ["Chest", "LowerArm.R", 0.0, 0.055, 2.5, 250.0, 20.0, 150.0, 80.0],
	"LowerArm.R": ["UpperArm.R", "Hand.R", 0.0, 0.052, 2.3, 220.0, 20.0, 150.0, 70.0],
	"UpperLeg.L": ["Hips", "LowerLeg.L", 0.0, 0.075, 6.0, 460.0, 16.0, 110.0, 40.0],
	"LowerLeg.L": ["UpperLeg.L", "Foot.L", 0.0, 0.06, 4.5, 380.0, 16.0, 150.0, 25.0],
	"UpperLeg.R": ["Hips", "LowerLeg.R", 0.0, 0.075, 6.0, 460.0, 16.0, 110.0, 40.0],
	"LowerLeg.R": ["UpperLeg.R", "Foot.R", 0.0, 0.06, 4.5, 380.0, 16.0, 150.0, 25.0],
}

const BONE_HIT_ZONE := {
	"Head": GameData.HitZone.HEAD,
	"Chest": GameData.HitZone.TORSO,
	"Spine": GameData.HitZone.TORSO,
	"Hips": GameData.HitZone.TORSO,
	"UpperArm.L": GameData.HitZone.ARMS,
	"LowerArm.L": GameData.HitZone.ARMS,
	"UpperArm.R": GameData.HitZone.ARMS,
	"LowerArm.R": GameData.HitZone.ARMS,
	"UpperLeg.L": GameData.HitZone.LEGS,
	"LowerLeg.L": GameData.HitZone.LEGS,
	"UpperLeg.R": GameData.HitZone.LEGS,
	"LowerLeg.R": GameData.HitZone.LEGS,
}


class Part extends RigidBody3D:
	var owner_body: Node
	var index := -1


var unit: Node3D
var rig: Node3D
var skeleton: Skeleton3D
var tap: SkeletonModifier3D
var weapon_id := "UNARMED"
var offhand_id := "NONE"
var built := false
var ready_targets := false
var mirrored := false

var parts: Array[Part] = []
var names: PackedStringArray = []
var parent_of: PackedInt32Array = []
var bone_of: PackedInt32Array = []
var part_of_bone: PackedInt32Array = []
var _skel_parent: PackedInt32Array = []
var _write_bones: PackedInt32Array = []
var _cap_order: PackedInt32Array = []
var _cap_global: Array[Transform3D] = []
var anchor_child: PackedVector3Array = []
var anchor_parent: PackedVector3Array = []
var tail_local: PackedVector3Array = []
var part_radius: PackedFloat32Array = []
var com_local: PackedVector3Array = []
var own_inertia: PackedFloat32Array = []
var masses: PackedFloat32Array = []
var sub_mass: PackedFloat32Array = []
var _motor_speed := PackedFloat64Array()
var _motor_gain := PackedFloat64Array()
var _motor_inertia := PackedFloat64Array()
var _pd_kp: PackedFloat32Array = []
var _pd_kd: PackedFloat32Array = []
var _pd_inv_denom: PackedFloat32Array = []
var _core_idx: PackedInt32Array = []
var _core_mass_inv := 0.0
var _inv_total_mass := 0.0
var _cached_target_com := Vector3.ZERO
var _cap_unit_pos := Vector3.ZERO
var _up_hips_kp := 0.0
var _up_hips_kd := 0.0
var _up_hips_inv := 0.0
var _up_chest_kp := 0.0
var _up_chest_kd := 0.0
var _up_chest_inv := 0.0
var _ft_kp_n := 0.0
var _ft_kd_n := 0.0
var _ft_inv_n := 0.0
var _ft_kp_s := 0.0
var _ft_kd_s := 0.0
var _ft_inv_s := 0.0
var _st_kp := 0.0
var _st_kd := 0.0
var _st_inv := 0.0
var _st_lim_sq := 0.0
var _vy_kp := 0.0
var _vy_kd := 0.0
var _vy_inv := 0.0
var _grav_f := 0.0
var _h_cap := 0.0
var _c_cap := 0.0
var _dirty_mask := 0
var _hand_l_in_la_l := Transform3D.IDENTITY
var _hand_r_in_la_r := Transform3D.IDENTITY
var part_w: PackedFloat32Array = []
var part_w_sum := 0.0
var strength: PackedFloat32Array = []
var omega: PackedFloat32Array = []
var slack: PackedFloat32Array = []
var joint_count: PackedInt32Array = []
var targets: Array[Transform3D] = []
var _target_q: Array[Quaternion] = []
var _rel_goal: Array[Quaternion] = []
var goals: Array[Quaternion] = []
var _net_f: PackedVector3Array = []
var _net_t: PackedVector3Array = []
var joint_in_parent: Array[Quaternion] = []
var joint_in_child: Array[Quaternion] = []
var joint_span: PackedVector2Array = []
var _name_to_idx: Dictionary = {}
var _excepted_ids: Dictionary = {}
var _rids: Array[RID] = []
var _hand_l_local := Vector3.ZERO
var _hand_r_local := Vector3.ZERO
var _foot_l_local := Vector3.ZERO
var _foot_r_local := Vector3.ZERO

# Pre-allocated single-pass per-tick state caches (zero per-tick allocations, 1x C++ read per part).
var _xf: Array[Transform3D] = []
var _lv: PackedVector3Array = []
var _av: PackedVector3Array = []
var _rq: Array[Quaternion] = []
var _com_w: PackedVector3Array = []
var _sub_com_sum: PackedVector3Array = []
var _sub_com: PackedVector3Array = []
var _sub_i: PackedFloat32Array = []
var _write_bases: Array[Basis] = []
var _write_q: Array[Quaternion] = []
var _has_slack := false

# Cached indices for hot loops (also expose _i_hand_l/_i_hand_r aliased to forearms for shield/recoil parity).
var _i_hips := 0
var _i_spine := 1
var _i_chest := 2
var _i_head := 3
var _i_ua_l := 4
var _i_la_l := 5
var _i_hand_l := 5
var _i_ua_r := 6
var _i_la_r := 7
var _i_hand_r := 7
var _i_ul_l := 8
var _i_ll_l := 9
var _i_foot_l := 9
var _i_ul_r := 10
var _i_ll_r := 11
var _i_foot_r := 11

var total_mass := 0.0
var body_yaw := NAN
var recovery: RefCounted
var knockdowns := 0
var last_get_up := ""
var muscle := 1.0
var chief: RefCounted
var balance := 1.0
var support := 1.0

# CoM walking & stance state.
var hip_target_prev := Vector3.ZERO
var hip_target_vel := Vector3.ZERO
var _com_target_prev := Vector3.INF
var _com_target_vel := Vector3.ZERO
var _com_accel_smooth := Vector3.ZERO
var _walk_lean_pitch := 0.0
var _walk_lean_bank := 0.0
var _unit_prev_pos := Vector3.INF
var _teleport_grace := 0
var _last_com_pos := Vector3.ZERO
var _last_com_vel := Vector3.ZERO
var _foot_prev: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _foot_vel: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _feet_fresh := true

# Stance push & capture-point catch-up step state.
var _stance_pushed := false
var _stance_quiet_time := 0.0
var _step_side := -1
var _step_time := 0.0
var _step_dur := 0.24
var _step_from := Vector3.ZERO
var _step_to := Vector3.ZERO
var _step_pos := Vector3.ZERO
var _step_is_gather := false
var _step_gather_needed := false
var _step_cooldown := 0.0
var _last_step_side := -1
var _last_step_end_tick := -999
var _step_fade_side := -1
var _step_fade_time := 0.0
var _step_fade_from := Vector3.ZERO

# Combat bias (directional guard / multi-angle attack / recoil feedback).
var _guard_zone := ""
var _swing_angle := ""
var _swing_tilt := 0.0
var _swing_weight := 0.0
var _recoil_timer := 0.0
var _k1j_arm_mask := 0
var _gs_node: Node = null
var motor_of: Array = []  # Part index -> Generic6DOFJoint3D on its parent joint, or null.
var motor_frame: Array[Basis] = []  # The motor joint's frame in the child body's frame.
var motor_limit: PackedFloat32Array = []  # Last torque limit sent, so it is only resent when it changes.
var _goal_rel_prev: Array[Quaternion] = []
var _goal_rel_fresh := true
var _tick_phase := 0
var _paused_frozen := false
var _last_step_frame := -100
var _last_capture_frame := -100

# Telemetry for verification and performance inspection.
var steps := 0
var max_stretch := 0.0
var blowups := 0
var hits_received := 0
var catchup_steps := 0
var arm_recoil_count := 0
var shield_blocks := 0
var last_hit_bone := ""
var last_hit_impulse := 0.0
var last_recoil_speed := 0.0
var peak_hit_vel := 0.0
var _anchor_idle_pos := Vector3.INF


func build(owner_unit: Node3D, exceptions: Array) -> bool:
	unit = owner_unit
	if not is_instance_valid(unit) or not unit.is_inside_tree():
		return false
	rig = unit.get("_skinned_trial")
	if rig == null or not is_instance_valid(rig) or not rig.is_inside_tree():
		return false
	skeleton = rig.get("_skeleton")
	if skeleton == null or not is_instance_valid(skeleton) or not skeleton.is_inside_tree():
		return false
	for bone_name: String in PARTS:
		if skeleton.find_bone(bone_name) < 0:
			return false

	top_level = true
	global_transform = Transform3D.IDENTITY
	_gs_node = get_node_or_null("/root/GameState")
	weapon_id = str(unit.get_equipped_weapon_id()) if unit.has_method("get_equipped_weapon_id") else "UNARMED"
	offhand_id = str(unit.get_equipped_offhand_id()) if unit.has_method("get_equipped_offhand_id") else "NONE"
	var wspec := WeaponGeometry.spec_for(weapon_id)
	var m := skeleton.global_transform
	var is_chief_body: bool = unit.get("is_player_controlled") == true
	if is_chief_body:
		# Step after PlayerController (priority 0) so K1j world_grip and hand velocity are same-tick fresh.
		process_physics_priority = 10
	mirrored = m.basis.determinant() < 0.0
	var scale_factor := pow(absf(m.basis.determinant()), 1.0 / 3.0)
	var bone_cnt := skeleton.get_bone_count()
	part_of_bone.resize(bone_cnt)
	part_of_bone.fill(-1)
	_skel_parent.resize(bone_cnt)
	_write_bases.resize(bone_cnt)
	_write_q.resize(bone_cnt)
	_write_q.fill(Quaternion.IDENTITY)
	for b in bone_cnt:
		_skel_parent[b] = skeleton.get_bone_parent(b)

	for bone_name: String in PARTS:
		var spec: Array = PARTS[bone_name]
		var bone := skeleton.find_bone(bone_name)
		var g := skeleton.get_bone_global_pose(bone)
		var world := _proper(m * g)
		var head_w := m * g.origin
		var tail_w: Vector3
		if str(spec[1]).is_empty():
			tail_w = m * (g * (Vector3.UP * float(spec[2])))
		else:
			tail_w = m * skeleton.get_bone_global_pose(skeleton.find_bone(str(spec[1]))).origin
		var anchor_w := head_w
		if bone_name == "Head":
			var neck_i := skeleton.find_bone("Neck")
			if neck_i >= 0:
				anchor_w = m * skeleton.get_bone_global_pose(neck_i).origin
		var to_local := world.affine_inverse()
		var a := to_local * anchor_w
		var b := to_local * tail_w

		var part := Part.new()
		part.name = "K1C_" + bone_name.replace(".", "_")
		part.owner_body = self
		part.index = parts.size()
		# Upright capsule_com NPCs resolve weapon/shield contact analytically against part transforms
		# while CharacterBody3D handles terrain/walls, keeping all 12 bodies out of Jolt broadphase pairs.
		part.collision_layer = 0
		part.collision_mask = 0
		part.can_sleep = false
		part.linear_damp = 0.08
		part.angular_damp = 0.85

		var radius := float(spec[3]) * scale_factor
		_add_capsule(part, a, b, radius)
		var mass := float(spec[4])
		var com := (a + b) * 0.5

		if bone_name == "LowerArm.R":
			_hand_r_local = b
			if weapon_id != "UNARMED":
				var w_mass := clampf(float(wspec.get("mass_kg", 1.2)), 0.4, 2.2) * 0.65
				mass += w_mass
		elif bone_name == "LowerArm.L":
			_hand_l_local = b
			if WeaponGeometry.SHIELDS.has(offhand_id):
				mass += 0.75
		elif bone_name == "LowerLeg.L":
			_foot_l_local = b
		elif bone_name == "LowerLeg.R":
			_foot_r_local = b

		part.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		part.center_of_mass = com
		var seg := a.distance_to(b)
		var i_com := mass * (seg * seg / 12.0 + radius * radius / 4.0)
		i_com = maxf(i_com, TRUNK_INERTIA) if bone_name in ["Hips", "Spine", "Chest"] else i_com * LIMB_INERTIA_SCALE
		part.inertia = Vector3(i_com, i_com, i_com)
		part.mass = mass
		add_child(part)
		part.global_transform = world

		var parent_index: int = -1 if str(spec[0]).is_empty() else int(_name_to_idx.get(str(spec[0]), -1))
		var idx := parts.size()
		_name_to_idx[bone_name] = idx
		parts.append(part)
		names.append(bone_name)
		parent_of.append(parent_index)
		bone_of.append(bone)
		part_of_bone[bone] = idx
		anchor_child.append(a)
		anchor_parent.append(Vector3.ZERO if parent_index < 0 else parts[parent_index].global_transform.affine_inverse() * anchor_w)
		tail_local.append(b)
		part_radius.append(radius)
		com_local.append(com)
		own_inertia.append(part.inertia.x + mass * com.distance_squared_to(a))
		masses.append(mass)
		var is_light_part := (bone_name == "Head" or bone_name.contains("Arm"))
		var pw := mass * (0.85 if is_light_part else 1.05)
		part_w.append(pw)
		part_w_sum += pw
		strength.append(float(spec[5]))
		omega.append(float(spec[6]))
		slack.append(0.0)
		targets.append(world)
		var wq := world.basis.get_rotation_quaternion()
		_target_q.append(wq)
		_rel_goal.append(Quaternion.IDENTITY)
		goals.append(wq)
		total_mass += mass
		joint_in_parent.append(Quaternion.IDENTITY)
		joint_in_child.append(Quaternion.IDENTITY)
		joint_span.append(Vector2(PI, PI))
		motor_of.append(null)
		motor_frame.append(Basis.IDENTITY)
		motor_limit.append(-1.0)
		_goal_rel_prev.append(Quaternion.IDENTITY)
		if parent_index >= 0:
			_add_joint(parts[parent_index], part, anchor_w, (tail_w - anchor_w).normalized(), float(spec[7]), float(spec[8]))
			if bone_name.contains("Arm") or bone_name == "Head" or bone_name == "Chest" or (is_chief_body and bone_name == "Spine"):
				_add_motor(parts[parent_index], part, anchor_w)

	var count := parts.size()
	_i_hips = int(_name_to_idx.get("Hips", 0))
	_i_spine = int(_name_to_idx.get("Spine", 1))
	_i_chest = int(_name_to_idx.get("Chest", 2))
	_i_head = int(_name_to_idx.get("Head", 3))
	_i_ua_l = int(_name_to_idx.get("UpperArm.L", 4))
	_i_la_l = int(_name_to_idx.get("LowerArm.L", 5))
	_i_hand_l = _i_la_l
	_i_ua_r = int(_name_to_idx.get("UpperArm.R", 6))
	_i_la_r = int(_name_to_idx.get("LowerArm.R", 7))
	_i_hand_r = _i_la_r
	_i_ul_l = int(_name_to_idx.get("UpperLeg.L", 8))
	_i_ll_l = int(_name_to_idx.get("LowerLeg.L", 9))
	_i_foot_l = _i_ll_l
	_i_ul_r = int(_name_to_idx.get("UpperLeg.R", 10))
	_i_ll_r = int(_name_to_idx.get("LowerLeg.R", 11))
	_i_foot_r = _i_ll_r

	joint_count.resize(count)
	joint_count.fill(0)
	sub_mass.resize(count)
	for i in count:
		sub_mass[i] = masses[i]
		if parent_of[i] >= 0:
			joint_count[i] += 1
			joint_count[parent_of[i]] += 1
	for i in range(count - 1, 0, -1):
		sub_mass[parent_of[i]] += sub_mass[i]

	# Precompute rest-pose implicit PD muscle gains (60 Hz for the single Chieftain, staggered 30 Hz for NPCs).
	_motor_speed.resize(count)
	_motor_gain.resize(count)
	_motor_inertia.resize(count)
	_pd_kp.resize(count)
	_pd_kd.resize(count)
	_pd_inv_denom.resize(count)
	var dt0 := (1.0 / 60.0) if is_chief_body else (2.0 / 60.0)
	var rest_com := PackedVector3Array()
	var rest_i := PackedFloat32Array()
	rest_com.resize(count)
	rest_i.resize(count)
	for i in count:
		rest_com[i] = (parts[i].global_transform * com_local[i]) * masses[i]
		rest_i[i] = parts[i].inertia.x
	for i in range(count - 1, 0, -1):
		rest_com[parent_of[i]] += rest_com[i]
	for i in count:
		rest_com[i] /= maxf(sub_mass[i], 0.001)
	for i in range(count - 1, 0, -1):
		var p_i := parent_of[i]
		rest_i[p_i] += rest_i[i] + sub_mass[i] * rest_com[i].distance_squared_to(rest_com[p_i])
	for i in range(1, count):
		var p_i := parent_of[i]
		var j_pos := parts[i].global_transform * anchor_child[i]
		var i_sub := rest_i[i] + sub_mass[i] * rest_com[i].distance_squared_to(j_pos)
		var i_eff := minf(i_sub, own_inertia[i])
		var p_com := parts[p_i].global_transform * com_local[p_i]
		var i_parent := parts[p_i].inertia.x + masses[p_i] * p_com.distance_squared_to(j_pos)
		i_eff = (i_eff * i_parent / maxf(i_eff + i_parent, 0.0001)) / (float(maxi(joint_count[i], joint_count[p_i])) * 1.5)
		var w := omega[i]
		var kp := i_sub * w * w
		var kd := 2.0 * i_sub * w
		_pd_kp[i] = kp
		# Equipment and joint definitions are fixed for the lifetime of this body.
		_motor_speed[i] = HEAD_SPEED if i == _i_head else (TRUNK_SPEED if (names[i] == "Spine" or i == _i_chest) else _arm_speed())
		if names[i].ends_with(".L") and offhand_id != "NONE" and WeaponGeometry.SHIELDS.has(offhand_id):
			_motor_speed[i] = SHIELD_ARM_SPEED
		_motor_gain[i] = MOTOR_GAIN.get(names[i].get_slice(".", 0), 9.0)
		_motor_inertia[i] = _pd_kp[i] / maxf(w * w, 0.01)
		_pd_kd[i] = kd
		_pd_inv_denom[i] = 1.0 / (1.0 + (kd * dt0 + kp * dt0 * dt0) / maxf(i_eff, 0.0001))

	# Precompute minimal bone visit list for write_pose() and topological capture_targets() order.
	var needed: Array[bool] = []
	needed.resize(bone_cnt)
	needed.fill(false)
	for i in count:
		var walk := bone_of[i]
		while walk >= 0 and not needed[walk]:
			needed[walk] = true
			walk = _skel_parent[walk]
	_write_bones.clear()
	for b in bone_cnt:
		if needed[b]:
			_write_bones.append(b)
	_cap_order.clear()
	var added: Array[bool] = []
	added.resize(bone_cnt)
	added.fill(false)
	var remaining := _write_bones.size()
	while remaining > 0:
		var progressed := false
		for b in _write_bones:
			if added[b]:
				continue
			var par := _skel_parent[b]
			if par < 0 or not needed[par] or added[par]:
				_cap_order.append(b)
				added[b] = true
				remaining -= 1
				progressed = true
		if not progressed:
			break
	_cap_global.resize(bone_cnt)
	_cap_global.fill(Transform3D.IDENTITY)

	# Precompute core CoM subset (Hips, Spine, Chest, LowerLegs) & upright/foot PD gains.
	_core_idx = PackedInt32Array([_i_hips, _i_spine, _i_chest, _i_ll_l, _i_ll_r])
	var cm_sum := 0.0
	for ci in _core_idx:
		cm_sum += masses[ci]
	_core_mass_inv = 1.0 / maxf(cm_sum, 0.001)
	var tcom0 := Vector3.ZERO
	for ci in _core_idx:
		tcom0 += (targets[ci] * com_local[ci]) * masses[ci]
	_cached_target_com = tcom0 * _core_mass_inv
	_cap_unit_pos = unit.global_position

	_inv_total_mass = 1.0 / maxf(total_mass, 0.001)
	_up_hips_kp = 8.0 * 12.0 * 12.0
	_up_hips_kd = 2.0 * 8.0 * 12.0
	_up_hips_inv = 1.0 / (1.0 + (_up_hips_kd * dt0 + _up_hips_kp * dt0 * dt0) / (parts[_i_hips].inertia.x * 0.55))
	_up_chest_kp = 4.0 * 10.0 * 10.0
	_up_chest_kd = 2.0 * 4.0 * 10.0
	_up_chest_inv = 1.0 / (1.0 + (_up_chest_kd * dt0 + _up_chest_kp * dt0 * dt0) / (parts[_i_chest].inertia.x * 0.55))
	var fm := masses[_i_ll_l] * 0.85
	_ft_kp_n = fm * 11.0 * 11.0
	_ft_kd_n = 2.0 * fm * 11.0
	_ft_inv_n = 1.0 / (1.0 + (2.0 * 11.0 * dt0 + 11.0 * 11.0 * dt0 * dt0) * 0.5)
	_ft_kp_s = fm * 14.0 * 14.0
	_ft_kd_s = 2.0 * fm * 14.0
	_ft_inv_s = 1.0 / (1.0 + (2.0 * 14.0 * dt0 + 14.0 * 14.0 * dt0 * dt0) * 0.5)
	_st_kp = total_mass * 10.5 * 10.5
	_st_kd = 2.0 * total_mass * 10.5
	_st_inv = 1.0 / (1.0 + (_st_kd * dt0 + _st_kp * dt0 * dt0) / (masses[0] * 2.0))
	var h_lim0 := total_mass * HIP_ACCEL
	_st_lim_sq = h_lim0 * h_lim0
	_vy_kp = total_mass * 9.0 * 9.0
	_vy_kd = 2.0 * total_mass * 9.0
	_vy_inv = 1.0 / (1.0 + (_vy_kd * dt0 + _vy_kp * dt0 * dt0) / (masses[0] * 2.0))
	_grav_f = total_mass * GRAVITY
	_h_cap = total_mass * COM_ACCEL_CAPSULE
	_c_cap = total_mass * 12.0

	var hl_b := skeleton.find_bone("Hand.L")
	_hand_l_in_la_l = (parts[_i_la_l].transform.affine_inverse() * (m * skeleton.get_bone_global_pose(hl_b))) if hl_b >= 0 else Transform3D(Basis.IDENTITY, _hand_l_local)
	var hr_b := skeleton.find_bone("Hand.R")
	_hand_r_in_la_r = (parts[_i_la_r].transform.affine_inverse() * (m * skeleton.get_bone_global_pose(hr_b))) if hr_b >= 0 else Transform3D(Basis.IDENTITY, _hand_r_local)

	_xf.resize(count)
	_lv.resize(count)
	_av.resize(count)
	_rq.resize(count)
	_com_w.resize(count)
	_sub_com_sum.resize(count)
	_sub_com.resize(count)
	_sub_i.resize(count)
	_net_f.resize(count)
	_net_t.resize(count)
	for i in range(1, count):
		_rel_goal[i] = _target_q[parent_of[i]].inverse() * _target_q[i]
	for i in count:
		_rids.append(parts[i].get_rid())

	tap = PoseTap.new()
	tap.name = "K1CPoseTap"
	tap.body = self
	skeleton.add_child(tap)
	_tick_phase = int(unit.get("unit_id")) & 1
	hip_target_prev = targets[0].origin
	_anchor_idle_pos = targets[0].origin
	_unit_prev_pos = unit.global_position
	built = true
	return true


func wants_capture(frame: int) -> bool:
	return not ready_targets or (frame - _last_capture_frame) >= (1 if chief != null else 2)


func add_exception(other: Node) -> void:
	var id := other.get_instance_id()
	if _excepted_ids.has(id):
		return
	_excepted_ids[id] = true
	for part in parts:
		part.add_collision_exception_with(other)


func part_rids() -> Array[RID]:
	return _rids


func hand_l_world_transform() -> Transform3D:
	if not built or parts.size() <= _i_la_l:
		return Transform3D.IDENTITY
	var xf := parts[_i_la_l].transform
	return Transform3D(xf.basis, xf * _hand_l_local)


func hand_r_world_transform() -> Transform3D:
	if not built or parts.size() <= _i_la_r:
		return Transform3D.IDENTITY
	return parts[_i_la_r].transform * _hand_r_in_la_r


# A campaign or fixture can detach the actor while its exit notification
# is running. Only the current parent may remove a child on the next frame.
static func _detach_if_owned(parent, child) -> void:
	if is_instance_valid(parent) and is_instance_valid(child) and child.get_parent() == parent:
		parent.remove_child(child)


func teardown(deferred_parent_remove: bool = false) -> void:
	built = false
	ready_targets = false
	for p in parts:
		if is_instance_valid(p):
			p.constant_force = Vector3.ZERO
			p.constant_torque = Vector3.ZERO
	if is_instance_valid(tap):
		tap.body = null
		var tp := tap.get_parent()
		if tp != null:
			if deferred_parent_remove:
				_detach_if_owned.call_deferred(tp, tap)
			else:
				tp.remove_child(tap)
		tap.queue_free()
	tap = null
	for child in get_children():
		remove_child(child)
		child.queue_free()
	parts.clear()
	_rids.clear()
	_excepted_ids.clear()
	var par := get_parent()
	if par != null:
		if deferred_parent_remove:
			_detach_if_owned.call_deferred(par, self)
		else:
			par.remove_child(self)
	queue_free()


func _proper(t: Transform3D) -> Transform3D:
	var u := t * MIRROR if mirrored else t
	return Transform3D(u.basis.orthonormalized(), u.origin)


func _add_capsule(part: Part, a: Vector3, b: Vector3, radius: float) -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	var length := a.distance_to(b)
	capsule.height = maxf(length, radius * 2.0 + 0.01)
	shape.shape = capsule
	var axis := (b - a).normalized() if length > 0.001 else Vector3.UP
	shape.transform = Transform3D(Basis(Quaternion(Vector3.UP, axis)), (a + b) * 0.5)
	part.add_child(shape)


func _add_joint(parent: Part, child: Part, at: Vector3, axis: Vector3, swing: float, twist: float) -> void:
	var cone := ConeTwistJoint3D.new()
	cone.name = "J_" + child.name
	add_child(cone)
	cone.global_transform = Transform3D(Basis(Quaternion(Vector3.RIGHT, axis)), at)
	cone.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, deg_to_rad(swing))
	cone.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, deg_to_rad(twist))
	var frame := cone.global_basis.get_rotation_quaternion()
	joint_in_parent[child.index] = parent.global_basis.get_rotation_quaternion().inverse() * frame
	joint_in_child[child.index] = child.global_basis.get_rotation_quaternion().inverse() * frame
	joint_span[child.index] = Vector2(deg_to_rad(swing), deg_to_rad(twist))
	cone.node_a = cone.get_path_to(parent)
	cone.node_b = cone.get_path_to(child)


## Three angular velocity motors and nothing else (no linear rows, no limits): the cone-twist keeps the
## joint together and in range, the motor turns it.
func _add_motor(parent: Part, child: Part, at: Vector3) -> void:
	var motor := Generic6DOFJoint3D.new()
	motor.name = "M_" + child.name
	add_child(motor)
	motor.global_transform = Transform3D(Basis.IDENTITY, at)
	for axis in ["x", "y", "z"]:
		motor.call("set_flag_" + axis, Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT, false)
		motor.call("set_flag_" + axis, Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT, false)
		motor.call("set_flag_" + axis, Generic6DOFJoint3D.FLAG_ENABLE_MOTOR, true)
		motor.call("set_param_" + axis, Generic6DOFJoint3D.PARAM_ANGULAR_MOTOR_TARGET_VELOCITY, 0.0)
		motor.call("set_param_" + axis, Generic6DOFJoint3D.PARAM_ANGULAR_DRIVE_TORQUE_LIMIT, 0.0)
	motor.node_a = motor.get_path_to(parent)
	motor.node_b = motor.get_path_to(child)
	motor_of[child.index] = motor
	motor_frame[child.index] = child.global_basis.inverse()


func _set_motor_limit(i: int, limit: float) -> void:
	if absf(limit - motor_limit[i]) <= maxf(1.0, limit * 0.02):
		return
	motor_limit[i] = limit
	var motor: Generic6DOFJoint3D = motor_of[i]
	motor.set_param_x(Generic6DOFJoint3D.PARAM_ANGULAR_DRIVE_TORQUE_LIMIT, limit)
	motor.set_param_y(Generic6DOFJoint3D.PARAM_ANGULAR_DRIVE_TORQUE_LIMIT, limit)
	motor.set_param_z(Generic6DOFJoint3D.PARAM_ANGULAR_DRIVE_TORQUE_LIMIT, limit)


func _arm_speed() -> float:
	return float(ARM_SPEED.get(WeaponGeometry.spec_for(weapon_id).get("frame", weapon_id), ARM_SPEED_DEFAULT))


## Arm joint i by its motor: a joint speed toward the goal (proportional to the error, capped by the weapon,
## and never faster than the joint can still stop from), plus the goal's own turn rate so a moving animation
## is followed rather than chased. The torque cap is the joint's strength, scaled by slack after hits.
func _drive_motor(i: int, rel_q: Quaternion, delta: float) -> void:
	var p := parent_of[i]
	var scale_now := muscle * (1.0 - slack[i])
	var arm := i == _i_ua_l or i == _i_la_l or i == _i_ua_r or i == _i_la_r
	var k1j_arm := chief != null and arm and (_k1j_arm_mask & (1 << i)) != 0
	if chief != null and arm:
		scale_now *= chief.arm_strength * (0.58 if k1j_arm else 1.0)
	var limit := strength[i] * maxf(scale_now, 0.06)
	_set_motor_limit(i, limit)
	var cap := _motor_speed[i]
	var gain := _motor_gain[i]
	if chief != null and arm:
		cap *= chief.arm_speed
		if k1j_arm:
			cap = maxf(cap, 32.0 * chief.arm_speed)
			gain = 22.0
	var qp := _rq[p]
	var i_sub := _motor_inertia[i]
	var rel_goal := _clamp_to_joint(i, rel_q)
	var e := _axis_angle((qp * rel_goal) * _rq[i].inverse())
	var angle := e.length()
	var want := Vector3.ZERO
	if angle > 1e-4:
		var speed := minf(gain * angle, cap)
		var brake_k := 1.0 if k1j_arm else 0.7
		speed = minf(speed, brake_k * sqrt(2.0 * limit / maxf(i_sub, 0.01) * angle))
		want = e / angle * speed
	if not _goal_rel_fresh:
		var turn := _axis_angle(rel_goal * _goal_rel_prev[i].inverse()) / delta
		want += (qp * turn).limit_length(cap)
	_goal_rel_prev[i] = rel_goal
	want = want.limit_length(cap)
	var cs := (parts[i].global_basis * motor_frame[i]).inverse() * want * MOTOR_SIGN
	var motor: Generic6DOFJoint3D = motor_of[i]
	motor.set_param_x(Generic6DOFJoint3D.PARAM_ANGULAR_MOTOR_TARGET_VELOCITY, cs.x)
	motor.set_param_y(Generic6DOFJoint3D.PARAM_ANGULAR_MOTOR_TARGET_VELOCITY, cs.y)
	motor.set_param_z(Generic6DOFJoint3D.PARAM_ANGULAR_MOTOR_TARGET_VELOCITY, cs.z)


func _clamp_to_joint(i: int, rel: Quaternion) -> Quaternion:
	var jp := joint_in_parent[i]
	var jc := joint_in_child[i]
	var r := (jp.inverse() * rel * jc).normalized()
	if r.w < 0.0:
		r = -r
	var twist := Quaternion(r.x, 0.0, 0.0, r.w)
	if twist.length_squared() < 1e-8:
		twist = Quaternion.IDENTITY
	twist = twist.normalized()
	var swing := r * twist.inverse()
	var span := joint_span[i] * 0.95
	var t_angle := 2.0 * atan2(twist.x, twist.w)
	if absf(t_angle) > span.y:
		twist = Quaternion(Vector3.RIGHT, signf(t_angle) * span.y)
	if swing.w < 0.0:
		swing = -swing
	var s_angle := 2.0 * acos(clampf(swing.w, -1.0, 1.0))
	if s_angle > span.x:
		var axis := Vector3(swing.x, swing.y, swing.z).normalized()
		swing = Quaternion(axis, span.x)
	return jp * (swing * twist) * jc.inverse()


func capture_targets(sk: Skeleton3D) -> void:
	if not built or not is_instance_valid(unit):
		return
	# Read raw local poses written by AnimationPlayer and chain ONLY physical bones + ancestors.
	# Never calls get_bone_global_pose() or toggles tap.active, so Skeleton3D never triggers
	# write_pose() or BoneAttachment3D flushes mid-_physics_process().
	var m := sk.global_transform
	var has_turn := false
	var turn := Transform3D.IDENTITY
	if not is_nan(body_yaw):
		var diff := angle_difference(unit.global_rotation.y, body_yaw)
		if absf(diff) > 0.002:
			has_turn = true
			var correction := Basis(Vector3.UP, diff)
			var pivot := unit.global_position
			turn = Transform3D(correction, pivot - correction * pivot)
	for b in _cap_order:
		var par := _skel_parent[b]
		var lp := sk.get_bone_pose(b)
		_cap_global[b] = lp if par < 0 else (_cap_global[par] * lp)
	var count := parts.size()
	for i in count:
		var w := m * _cap_global[bone_of[i]]
		var u := w * MIRROR if mirrored else w
		var t := Transform3D(u.basis.orthonormalized(), u.origin)
		var ft := turn * t if has_turn else t
		targets[i] = ft
		_target_q[i] = ft.basis.get_rotation_quaternion()
	for i in range(1, count):
		_rel_goal[i] = _target_q[parent_of[i]].inverse() * _target_q[i]
	var tcom := Vector3.ZERO
	for ci in _core_idx:
		tcom += (targets[ci] * com_local[ci]) * masses[ci]
	_cached_target_com = tcom * _core_mass_inv
	_cap_unit_pos = unit.global_position
	_last_capture_frame = Engine.get_physics_frames()
	ready_targets = true


func write_pose(sk: Skeleton3D) -> void:
	# The string and both wrists form a single constrained pose. Keep the
	# solved draw on screen while Jolt tracks it, until hit or release.
	if built and recovery == null and (unit.bow_draw_ratio >= 0.0 or (unit._ranged_aim_remaining > 0.0 and unit.projectile_type == "ARROW")) and not unit.is_staggered():
		return
	if not built:
		return
	var m_inv := sk.global_transform.affine_inverse()
	if not mirrored:
		var m_inv_q := m_inv.basis.orthonormalized().get_rotation_quaternion()
		for b in _cap_order:
			var parent := _skel_parent[b]
			var part := part_of_bone[b]
			if part < 0:
				var pq := _write_q[parent] if parent >= 0 else Quaternion.IDENTITY
				_write_q[b] = pq * sk.get_bone_pose_rotation(b)
				continue
			var pxf := parts[part].transform
			var q_sk := m_inv_q * pxf.basis.get_rotation_quaternion()
			_write_q[b] = q_sk
			var local_q := q_sk if parent < 0 else (_write_q[parent].inverse() * q_sk)
			sk.set_bone_pose_rotation(b, local_q)
			if parent < 0:
				sk.set_bone_pose_position(b, m_inv * pxf.origin)
	else:
		var m_inv_b := m_inv.basis.orthonormalized()
		for b in _cap_order:
			var parent := _skel_parent[b]
			var part := part_of_bone[b]
			if part < 0:
				_write_bases[b] = (_write_bases[parent] if parent >= 0 else Basis.IDENTITY) * Basis(sk.get_bone_pose_rotation(b))
				continue
			var pxf := parts[part].transform
			var basis := m_inv_b * (pxf.basis * MIRROR.basis)
			_write_bases[b] = basis
			var local := basis if parent < 0 else _write_bases[parent].inverse() * basis
			sk.set_bone_pose_rotation(b, local.get_rotation_quaternion())
			if parent < 0:
				sk.set_bone_pose_position(b, m_inv * pxf.origin)


func set_guard_bias(zone: String) -> void:
	_guard_zone = zone


func set_swing_bias(angle_kind: String, tilt_rad: float, weight: float) -> void:
	_swing_angle = angle_kind
	_swing_tilt = tilt_rad
	_swing_weight = clampf(weight, 0.0, 1.0)


func apply_physical_hit(hit_bone: String, hit_zone: int, hit_point: Vector3, world_dir: Vector3,
		momentum: float, knockback_speed: float, strength_band: int = 2, projectile := false) -> void:
	if not built or parts.is_empty() or (chief != null and chief.carried):
		return
	var mapped := hit_bone
	if mapped == "Hand.L":
		mapped = "LowerArm.L"
	elif mapped == "Hand.R":
		mapped = "LowerArm.R"
	elif mapped == "Foot.L":
		mapped = "LowerLeg.L"
	elif mapped == "Foot.R":
		mapped = "LowerLeg.R"
	var idx: int = int(_name_to_idx.get(mapped, -1))
	if idx < 0:
		match hit_zone:
			GameData.HitZone.HEAD:
				idx = _i_head
			GameData.HitZone.ARMS:
				idx = _i_ua_r
			GameData.HitZone.LEGS:
				idx = _i_ul_r
			_:
				idx = _i_chest
	var dir := world_dir.normalized() if world_dir.length_squared() > 0.0001 else Vector3.BACK
	var horiz_dir := Vector3(dir.x, 0.0, dir.z)
	horiz_dir = horiz_dir.normalized() if horiz_dir.length_squared() > 0.0001 else dir

	var band_scale := 0.72 if strength_band <= 1 else (1.08 if strength_band == 2 else 1.52)
	var imp_mag := momentum if projectile else clampf(momentum * 1.12 * band_scale, 4.5, 42.0)
	var struck := parts[idx]
	var local_at := (hit_point - struck.global_position) if hit_point.is_finite() else Vector3.ZERO
	if local_at.length() > 0.35:
		local_at = local_at.normalized() * 0.35
	struck.apply_impulse(dir * (imp_mag if projectile else imp_mag * 0.62), local_at)

	var sl := clampf(imp_mag / 24.0, 0.26, 0.85)
	slack[idx] = maxf(slack[idx], sl)
	_has_slack = true
	var par := parent_of[idx]
	if par > 0:
		slack[par] = maxf(slack[par], sl * 0.68)
	if strength_band >= 2 or imp_mag >= 11.0:
		slack[_i_chest] = maxf(slack[_i_chest], clampf(sl * 0.58, 0.25, 0.68))
		slack[_i_spine] = maxf(slack[_i_spine], clampf(sl * 0.48, 0.22, 0.58))

	var shove_vel := clampf(knockback_speed * 0.74 + imp_mag * 0.11, 1.1, 5.8)
	# Melee adds a whole-body push. A projectile has already spent its
	# entire momentum at the impact point and the joints distribute it.
	if not projectile:
		var trunk_imp := horiz_dir * (shove_vel * (masses[_i_hips] + masses[_i_spine] + masses[_i_chest]) * 0.46)
		parts[_i_chest].apply_central_impulse(trunk_imp * 0.46)
		parts[_i_spine].apply_central_impulse(trunk_imp * 0.30)
		parts[_i_hips].apply_central_impulse(trunk_imp * 0.24)
	if shove_vel >= 1.35 or strength_band >= 2:
		_stance_pushed = true
		_stance_quiet_time = 0.0

	hits_received += 1
	last_hit_bone = names[idx]
	last_hit_impulse = imp_mag
	peak_hit_vel = maxf(peak_hit_vel, struck.linear_velocity.length() + shove_vel)
	if chief != null:
		chief.brace(strength_band >= 3 and momentum >= 12.0)
	var footing := balance * (0.7 if recovery != null else 1.0)
	var stamina: float = GameState.player_controller.get_stamina() if chief != null else unit._npc_stamina
	if (chief == null or stamina <= 0.0) and should_fall(momentum, strength_band, names[idx], footing, stamina, _step_side >= 0):
		if chief != null:
			chief.cancel()
			GameState.player_controller.interrupt_leader_attack()
		go_limp(false, horiz_dir)
		var tip := horiz_dir * 24.0
		parts[_i_chest].apply_central_impulse(tip)
		parts[_i_ll_l].apply_central_impulse(-tip * 0.5)
		parts[_i_ll_r].apply_central_impulse(-tip * 0.5)


static func should_fall(momentum: float, band: int, part: String, stability: float, stamina: float, stepping: bool) -> bool:
	# 19.8 always floors an unarmoured fighter. Committed hits exploit poor footing.
	var reserve := clampf(stamina / 100.0, 0.0, 1.0)
	var footing := clampf(stability - (0.25 if stepping else 0.0), 0.0, 1.0)
	var leverage := 1.0 if part == "Head" or part.contains("Leg") else 0.8
	var discount := (1.0 - reserve * footing) * leverage * (6.0 if band >= 3 else 3.0)
	return momentum >= 19.8 - (discount if band >= 2 else 0.0)


func go_limp(dead: bool, impact := Vector3.ZERO) -> void:
	if not dead:
		knockdowns += 1
	unit.knocked_down = not dead
	unit._interrupt_attack_for_stagger()
	recovery = preload("res://scripts/entities/physical_recovery.gd").new()
	recovery.begin(self, dead, impact)


func apply_arm_recoil(stop_normal: Vector3, strength_val: float = 1.0) -> void:
	if not built or parts.is_empty():
		return
	var n := stop_normal.normalized() if stop_normal.length_squared() > 0.0001 else Vector3.BACK
	var s := clampf(strength_val, 0.5, 1.8)
	var forearm := parts[_i_la_r]
	var upper := parts[_i_ua_r]
	var kick_v := n * (5.4 * s) + Vector3.UP * (1.2 * s)
	forearm.apply_central_impulse(kick_v * masses[_i_la_r] * 0.85)
	upper.apply_central_impulse(n * (2.0 * s * masses[_i_ua_r]))
	slack[_i_la_r] = maxf(slack[_i_la_r], clampf(0.55 * s, 0.38, 0.78))
	slack[_i_ua_r] = maxf(slack[_i_ua_r], clampf(0.32 * s, 0.20, 0.55))
	_has_slack = true
	_recoil_timer = clampf(0.22 * s, 0.16, 0.34)
	arm_recoil_count += 1
	last_recoil_speed = maxf(last_recoil_speed, kick_v.length())


func apply_shield_block_impulse(world_dir: Vector3, momentum: float) -> void:
	if not built or parts.is_empty():
		return
	var dir := world_dir.normalized() if world_dir.length_squared() > 0.0001 else Vector3.BACK
	var imp := clampf(momentum * 0.45, 2.5, 16.0)
	parts[_i_la_l].apply_central_impulse(dir * (imp * 0.42))
	parts[_i_chest].apply_central_impulse(Vector3(dir.x, 0.0, dir.z) * (imp * 0.45))
	slack[_i_la_l] = maxf(slack[_i_la_l], clampf(imp / 30.0, 0.16, 0.48))
	_has_slack = true
	if imp >= 7.5:
		_stance_pushed = true
		_stance_quiet_time = 0.0
	shield_blocks += 1


func resolve_physical_contact(from: Vector3, to: Vector3, pad: float = 0.03, projectile := false) -> Dictionary:
	if not built or parts.is_empty():
		return {}
	var best_t := INF
	var best := {}
	var seg_vec := to - from
	var seg_len_sq := seg_vec.length_squared()
	for i in parts.size():
		var xf := parts[i].transform
		var a := xf * anchor_child[i]
		var b := xf * tail_local[i]
		var r := part_radius[i] + pad
		var hit := _segment_capsule_entry(from, to, a, b, r, seg_len_sq, projectile)
		if not hit.is_empty():
			var t_val: float = hit["t"]
			if t_val < best_t:
				best_t = t_val
				best = {
					"point": hit["point"],
					"normal": hit["normal"],
					"bone": bone_of[i],
					"bone_name": names[i],
					"zone": int(BONE_HIT_ZONE.get(names[i], GameData.HitZone.TORSO)),
					"part_index": i,
				}
	return best


static func _segment_capsule_entry(p0: Vector3, p1: Vector3, c0: Vector3, c1: Vector3, radius: float, seg_len_sq: float, projectile := false) -> Dictionary:
	var best_pt := Vector3.ZERO
	var best_c := Vector3.ZERO
	var best_t := 0.0
	var min_d2 := INF
	var d_seg := p1 - p0
	var c_dir := c1 - c0
	var c_len_sq := c_dir.length_squared()
	# A fast arrow can cross a narrow limb between the melee samples.
	if projectile and seg_len_sq > 1e-8:
		var closest := Geometry3D.get_closest_points_between_segments(p0, p1, c0, c1)
		best_pt = closest[0]
		best_c = closest[1]
		best_t = clampf((best_pt - p0).dot(d_seg) / seg_len_sq, 0.0, 1.0)
		min_d2 = best_pt.distance_squared_to(best_c)
	else:
		for k in 5:
			var t := float(k) * 0.25
			var p := p0 + d_seg * t
			var u := 0.0 if c_len_sq < 1e-6 else clampf((p - c0).dot(c_dir) / c_len_sq, 0.0, 1.0)
			var q := c0 + c_dir * u
			var d2 := p.distance_squared_to(q)
			if d2 < min_d2:
				min_d2 = d2
				best_pt = p
				best_c = q
				best_t = t
	if min_d2 > radius * radius:
		return {}
	# The nearest sample can be inside the capsule, giving a false grazing
	# normal even on a direct hit. Refine the first crossing within the interval.
	if best_t > 0.0:
		var lo := 0.0
		var hi := best_t
		for k in 8:
			var mid := (lo + hi) * 0.5
			var p := p0 + d_seg * mid
			var u := 0.0 if c_len_sq < 1e-6 else clampf((p - c0).dot(c_dir) / c_len_sq, 0.0, 1.0)
			var q := c0 + c_dir * u
			if p.distance_squared_to(q) <= radius * radius:
				hi = mid
				best_pt = p
				best_c = q
			else:
				lo = mid
		best_t = hi
	var out := best_pt - best_c
	var n := out.normalized() if out.length_squared() > 1e-6 else (-d_seg.normalized() if seg_len_sq > 1e-6 else Vector3.UP)
	return {"point": best_c + n * radius, "normal": n, "t": best_t}


func idle_drift_m() -> float:
	if not built or _anchor_idle_pos == Vector3.INF:
		return 0.0
	var h := parts[_i_hips].global_position
	return Vector2(h.x - _anchor_idle_pos.x, h.z - _anchor_idle_pos.z).length()


func reset_idle_anchor() -> void:
	if built:
		_anchor_idle_pos = parts[_i_hips].global_position


func _physics_process(delta: float) -> void:
	if not built or not ready_targets:
		return
	if not is_instance_valid(unit):
		return
	if _gs_node != null and (_gs_node.get("is_paused") == true or _gs_node.get("game_active") != true):
		if not _paused_frozen:
			_paused_frozen = true
			for p in parts:
				p.constant_force = Vector3.ZERO
				p.constant_torque = Vector3.ZERO
				p.freeze = true
		return
	if _paused_frozen:
		_paused_frozen = false
		for p in parts:
			p.freeze = false
	if chief != null and chief.carried and recovery == null:
		reset_to_targets()
		return
	# Step the single reserved Chieftain body at full 60 Hz for crisp K1j arm/torso tracking;
	# stagger the up-to-6 Tier A NPC bodies 3+3 at 30 Hz while Jolt integrates all bodies at 60 Hz.
	var pframe := Engine.get_physics_frames()
	var full_rate := chief != null
	if not full_rate and steps > 0 and ((pframe + _tick_phase) & 1) != 0:
		return
	var dt := delta if (full_rate or steps == 0) else delta * 2.0
	_last_step_frame = pframe
	steps += 1
	var count := parts.size()
	var check_stretch := recovery != null or (steps & 3) == 0
	var worst_stretch := 0.0
	var blown := false
	for i in count:
		var p := parts[i]
		var xf := p.transform
		_xf[i] = xf
		_rq[i] = xf.basis.get_rotation_quaternion()
		_av[i] = p.angular_velocity
		_net_t[i] = Vector3.ZERO
		if check_stretch:
			var lv_c := p.linear_velocity
			_lv[i] = lv_c
			if lv_c.length_squared() > BLOW_SPEED * BLOW_SPEED:
				blown = true
			var par := parent_of[i]
			if par >= 0:
				var gap := (_xf[par] * anchor_parent[i]).distance_to(xf * anchor_child[i])
				if gap > worst_stretch:
					worst_stretch = gap
	for i in range(1, count):
		_sub_com_sum[i] = (_xf[i] * com_local[i]) * masses[i]
	for i in range(count - 1, 0, -1):
		var p_sub := parent_of[i]
		if p_sub > 0:
			_sub_com_sum[p_sub] += _sub_com_sum[i]
	var com_pos := Vector3.ZERO
	var com_vel := Vector3.ZERO
	for ci in _core_idx:
		var p_c := parts[ci]
		var xf_c := _xf[ci]
		var lv_c := _lv[ci] if check_stretch else p_c.linear_velocity
		_lv[ci] = lv_c
		_net_f[ci] = Vector3.ZERO
		var m_c := masses[ci]
		com_pos += (xf_c * com_local[ci]) * m_c
		com_vel += lv_c * m_c
	com_pos *= _core_mass_inv
	com_vel *= _core_mass_inv
	var u_shift := unit.global_position - _cap_unit_pos
	var target_com := _cached_target_com + u_shift
	_last_com_pos = com_pos
	_last_com_vel = com_vel
	if check_stretch:
		max_stretch = maxf(max_stretch, worst_stretch)
		if worst_stretch > BLOW_STRETCH:
			blown = true
	if blown:
		blowups += 1
		reset_to_targets()
		return

	if recovery != null:
		recovery.advance(self, dt)
		return
	if chief != null:
		_com_target_vel = chief.steer(dt, target_com - com_pos)
	_update_state(dt, com_pos, com_vel)
	if chief != null:
		chief.balance_step(self, dt, com_pos, com_vel)
		if recovery != null:
			return
	var unit_yaw := unit.global_rotation.y
	body_yaw = unit_yaw if is_nan(body_yaw) else rotate_toward(body_yaw, unit_yaw, TURN_RATE * dt)
	var facing := Basis(Vector3.UP, body_yaw)
	_compute_goals(dt, u_shift, facing)
	if chief != null:
		chief.pose(self, facing)
	_apply_root_com(dt, com_pos, com_vel, target_com, u_shift, facing)
	_apply_muscles(dt)
	_apply_foot_drives(dt, u_shift)
	# Hold muscle forces & torques cleanly across the 2-step 30 Hz interval via constant_force/torque.
	for ci in _core_idx:
		parts[ci].constant_force = _net_f[ci]
	for i in count:
		parts[i].constant_torque = _net_t[i]


func _update_state(delta: float, com_pos: Vector3, com_vel: Vector3) -> void:
	if _has_slack:
		var any_sl := false
		var count := slack.size()
		var decay := delta * 1.75
		for i in count:
			var sv := slack[i]
			if sv > 0.0:
				sv = maxf(0.0, sv - decay)
				slack[i] = sv
				if sv > 0.0:
					any_sl = true
		_has_slack = any_sl
	if _recoil_timer > 0.0:
		_recoil_timer = maxf(0.0, _recoil_timer - delta)
	if _step_cooldown > 0.0:
		_step_cooldown = maxf(0.0, _step_cooldown - delta)
	if _step_fade_side >= 0:
		_step_fade_time += delta
		if _step_fade_time >= 0.16:
			_step_fade_side = -1
			_step_fade_time = 0.0
	muscle = 1.0
	balance = 0.72 if chief != null and chief.kicking() else 1.0
	support = 1.0
	_update_balance_and_step(delta, com_pos, com_vel)


func _compute_goals(delta: float, u_shift: Vector3, facing: Basis) -> void:
	_dirty_mask = 0
	_k1j_arm_mask = 0
	var has_lean := absf(_walk_lean_pitch) > 0.002 or absf(_walk_lean_bank) > 0.002 or _com_accel_smooth.length_squared() > 0.04 or _last_com_vel.length_squared() > 0.25
	var need_bias := chief != null or has_lean or not _guard_zone.is_empty() or (_swing_weight > 0.01 and not _swing_angle.is_empty()) or _recoil_timer > 0.0 or _step_side >= 0 or _step_fade_side >= 0
	goals[_i_hips] = _target_q[_i_hips]
	goals[_i_chest] = _target_q[_i_chest]
	if need_bias:
		var count := parts.size()
		for i in count:
			goals[i] = _target_q[i]
		var fwd_dir := -facing.z
		var right_dir := facing.x
		var a_fwd := _com_accel_smooth.dot(fwd_dir)
		var a_lat := _com_accel_smooth.dot(right_dir)
		var cruise_fwd := clampf(_last_com_vel.dot(fwd_dir) / 6.0, 0.0, 1.0)
		var want_pitch := clampf((a_fwd / GRAVITY) * 0.24 + cruise_fwd * 0.06, -0.14, WALK_LEAN_PITCH_MAX)
		var want_bank := clampf((a_lat / GRAVITY) * 0.20, -WALK_LEAN_BANK_MAX, WALK_LEAN_BANK_MAX)
		var blend := 1.0 - exp(-10.0 * delta)
		_walk_lean_pitch = lerpf(_walk_lean_pitch, want_pitch, blend)
		_walk_lean_bank = lerpf(_walk_lean_bank, want_bank, blend)
		if absf(_walk_lean_pitch) > 0.002 or absf(_walk_lean_bank) > 0.002:
			var q_spine := Quaternion(right_dir, -_walk_lean_pitch * 0.45) * Quaternion(facing.z, -_walk_lean_bank * 0.45)
			var q_chest := Quaternion(right_dir, -_walk_lean_pitch) * Quaternion(facing.z, -_walk_lean_bank)
			var q_head := Quaternion(right_dir, -_walk_lean_pitch * 0.15) * Quaternion(facing.z, -_walk_lean_bank * 0.20)
			goals[_i_spine] = q_spine * goals[_i_spine]
			goals[_i_chest] = q_chest * goals[_i_chest]
			goals[_i_head] = q_head * goals[_i_head]
			_dirty_mask |= (1 << _i_spine) | (1 << _i_chest) | (1 << _i_head)

		if not _guard_zone.is_empty():
			_apply_guard_goal_bias(facing)
		if _swing_weight > 0.01 and not _swing_angle.is_empty():
			_apply_swing_goal_bias(facing)
		if _recoil_timer > 0.0:
			var rw := clampf(_recoil_timer / 0.22, 0.0, 1.0)
			var q_rec := Quaternion(Vector3.UP, -0.35 * rw) * Quaternion(right_dir, 0.28 * rw)
			goals[_i_ua_r] = q_rec * goals[_i_ua_r]
			goals[_i_la_r] = q_rec * goals[_i_la_r]
			_dirty_mask |= (1 << _i_ua_r) | (1 << _i_la_r)

		if _step_side >= 0:
			var u_ik := clampf(_step_time / maxf(_step_dur, 0.05), 0.0, 1.0)
			var w_ik := 0.78 * smoothstep(0.0, 0.14, u_ik)
			_apply_step_leg_ik(_step_side, _step_pos, facing, w_ik)
		elif _step_fade_side >= 0:
			var w_fade := 0.78 * (1.0 - smoothstep(0.0, 0.16, _step_fade_time))
			if w_fade > 0.02:
				_apply_step_leg_ik(_step_fade_side, _step_fade_from, facing, w_fade)

	var hip := targets[0].origin + u_shift
	var raw_vel := (hip - hip_target_prev) / maxf(delta, 0.001)
	hip_target_vel = hip_target_vel.lerp(raw_vel, 0.35) if raw_vel.length_squared() < 400.0 else hip_target_vel
	hip_target_prev = hip


func _apply_guard_goal_bias(_facing: Basis) -> void:
	# NpcDuelAI.apply_guard_pose() already rotates the guard arm in Skeleton3D prior to capture_targets();
	# only add a subtle upright torso turn into the guard without double-rotating the arm or pitching the chest.
	var yaw_off := 0.0
	match _guard_zone:
		"LEFT":
			yaw_off = 0.22
		"RIGHT":
			yaw_off = -0.34
		"HIGH":
			yaw_off = -0.08
		"LOW":
			yaw_off = -0.06
		_:
			yaw_off = -0.14
	goals[_i_chest] = Quaternion(Vector3.UP, yaw_off * 0.20) * goals[_i_chest]
	_dirty_mask |= (1 << _i_chest)


func _apply_swing_goal_bias(facing: Basis) -> void:
	var w := _swing_weight
	var q_arm := Quaternion.IDENTITY
	var q_chest := Quaternion.IDENTITY
	match _swing_angle:
		"OVERHEAD":
			q_arm = Quaternion(facing.x, 0.24 * w) * Quaternion(facing.z, _swing_tilt * 0.35 * w)
			q_chest = Quaternion(facing.x, -0.08 * w)
		"SIDE_R":
			q_arm = Quaternion(Vector3.UP, -0.28 * w) * Quaternion(facing.z, _swing_tilt * 0.63 * w)
			q_chest = Quaternion(Vector3.UP, -0.14 * w)
		"SIDE_L":
			q_arm = Quaternion(Vector3.UP, 0.32 * w) * Quaternion(facing.z, _swing_tilt * 0.68 * w)
			q_chest = Quaternion(Vector3.UP, 0.16 * w)
		"LOW_CUT", "LOW_THRUST":
			q_arm = Quaternion(facing.x, -0.26 * w)
			q_chest = Quaternion(facing.x, -0.10 * w)
		"THRUST":
			q_arm = Quaternion(Vector3.UP, 0.08 * w)
			q_chest = Quaternion(Vector3.UP, 0.12 * w)
	if q_chest != Quaternion.IDENTITY:
		goals[_i_chest] = q_chest * goals[_i_chest]
		_dirty_mask |= (1 << _i_chest)
	if q_arm != Quaternion.IDENTITY:
		goals[_i_ua_r] = q_arm * goals[_i_ua_r]
		goals[_i_la_r] = q_arm * goals[_i_la_r]
		_dirty_mask |= (1 << _i_ua_r) | (1 << _i_la_r)


static func _closest_point_on_seg_xz(p: Vector3, a: Vector3, b: Vector3) -> Vector3:
	var ab := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var len_sq := ab.length_squared()
	if len_sq < 1e-6:
		return Vector3(a.x, 0.0, a.z)
	var ap := Vector3(p.x - a.x, 0.0, p.z - a.z)
	var t := clampf(ap.dot(ab) / len_sq, 0.0, 1.0)
	return Vector3(a.x + ab.x * t, 0.0, a.z + ab.z * t)


func _update_balance_and_step(delta: float, com_pos: Vector3, com_vel: Vector3) -> void:
	if _teleport_grace > 0:
		return
	var u_vel_v: Variant = unit.get("velocity")
	var u_kb_v: Variant = unit.get("_knockback_vel")
	var u_vel_sq := Vector2((u_vel_v as Vector3).x, (u_vel_v as Vector3).z).length_squared() if u_vel_v is Vector3 else 0.0
	var u_kb_sq := Vector2((u_kb_v as Vector3).x, (u_kb_v as Vector3).z).length_squared() if u_kb_v is Vector3 else 0.0
	# Knockback slides the CharacterBody3D while AI velocity stays 0; do not mistake knockback for voluntary walking.
	var walking := _com_target_vel.length_squared() > 0.25 and (u_vel_sq > 0.16 or (u_kb_sq <= 0.04 and not _stance_pushed))
	var ref_vx := _com_target_vel.x if walking else 0.0
	var ref_vz := _com_target_vel.z if walking else 0.0
	var excess_x := com_vel.x - ref_vx
	var excess_z := com_vel.z - ref_vz
	if not _stance_pushed and _step_side < 0 and _step_fade_side < 0 and (excess_x * excess_x + excess_z * excess_z) < 0.90:
		return
	var fl := _xf[_i_ll_l] * _foot_l_local
	var fr := _xf[_i_ll_r] * _foot_r_local
	var fl_xz := Vector3(fl.x, 0.0, fl.z)
	var fr_xz := Vector3(fr.x, 0.0, fr.z)
	var ground_y := minf((targets[_i_ll_l] * _foot_l_local).y, (targets[_i_ll_r] * _foot_r_local).y)
	var com_xz := Vector3(com_pos.x, 0.0, com_pos.z)
	var com_v_xz := Vector3(com_vel.x, 0.0, com_vel.z)
	var excess_v := com_v_xz - Vector3(ref_vx, 0.0, ref_vz)
	var excess_spd := excess_v.length()
	var cp_xz := com_xz + excess_v * CAPTURE_LEAD
	var sup_pt := _closest_point_on_seg_xz(cp_xz, fl_xz, fr_xz)
	var cp_err := cp_xz - sup_pt
	var cp_dist := cp_err.length()
	var com_sup_dist := (com_xz - _closest_point_on_seg_xz(com_xz, fl_xz, fr_xz)).length()

	if walking:
		_step_side = -1
		_step_fade_side = -1
		_stance_pushed = false
		_step_gather_needed = false
		return

	var facing := Basis(Vector3.UP, body_yaw if not is_nan(body_yaw) else unit.global_rotation.y)
	var t_fl := targets[_i_ll_l] * _foot_l_local
	var t_fr := targets[_i_ll_r] * _foot_r_local
	var lat_right := facing.x if (t_fr - t_fl).dot(facing.x) >= 0.0 else -facing.x
	var hip_xz := Vector3(_xf[_i_hips].origin.x, 0.0, _xf[_i_hips].origin.z)
	if _step_side >= 0:
		_step_time += delta
		var u := clampf(_step_time / maxf(_step_dur, 0.05), 0.0, 1.0)
		if not _step_is_gather and u < 0.55 and cp_dist > STEP_TRIGGER_DIST:
			var p_dir := cp_err / maxf(cp_dist, 0.001)
			var raw_u := cp_xz + p_dir * 0.12 + lat_right * (-0.14 if _step_side == 0 else 0.14)
			var off_u := raw_u - hip_xz
			if off_u.length() > STEP_MAX_REACH:
				raw_u = hip_xz + off_u.normalized() * STEP_MAX_REACH
			_step_to = _step_to.lerp(Vector3(raw_u.x, ground_y, raw_u.z), 0.35)
		var s := u * u * (3.0 - 2.0 * u)
		_step_pos = _step_from.lerp(_step_to, s) + Vector3.UP * (STEP_LIFT * sin(PI * u))
		_step_pos.y = minf(_step_pos.y, ground_y + STEP_LIFT + 0.02)
		if u >= 1.0:
			catchup_steps += 1
			_step_fade_side = _step_side
			_step_fade_time = 0.0
			_step_fade_from = _step_to
			_last_step_side = _step_side
			_last_step_end_tick = steps
			_step_cooldown = 0.05
			_step_gather_needed = not _step_is_gather
			_step_side = -1
			_step_is_gather = false

	if _step_side < 0 and _step_cooldown <= 0.0:
		var trig_spd := 0.55 if _stance_pushed else 1.05
		var trig_cp := STEP_TRIGGER_DIST if _stance_pushed else 0.25
		if cp_dist > trig_cp and (excess_spd > trig_spd or com_sup_dist > 0.16):
			_stance_pushed = true
			_stance_quiet_time = 0.0
			var push_dir := cp_err / maxf(cp_dist, 0.001)
			var lateral_push := absf(push_dir.dot(lat_right)) > 0.65
			var chosen := 0 if (fl_xz - com_xz).dot(push_dir) > (fr_xz - com_xz).dot(push_dir) else 1
			var alt_ticks := 56 if chief != null else 28
			if not lateral_push and _last_step_side >= 0 and (steps - _last_step_end_tick) < alt_ticks:
				chosen = 1 - _last_step_side
			var raw_to := cp_xz + push_dir * 0.12 + lat_right * (-0.14 if chosen == 0 else 0.14)
			var max_reach := minf(0.44, 0.22 + excess_spd * 0.12) if lateral_push else STEP_MAX_REACH
			var off_h := raw_to - hip_xz
			if off_h.length() > max_reach:
				raw_to = hip_xz + off_h.normalized() * max_reach
			_step_to = Vector3(raw_to.x, ground_y, raw_to.z)
			_step_from = fl if chosen == 0 else fr
			_step_from.y = ground_y
			_step_pos = _step_from
			var stride_len := Vector2(_step_from.x - _step_to.x, _step_from.z - _step_to.z).length()
			_step_dur = clampf(0.18 + stride_len * 0.16, 0.20, 0.28)
			_step_time = 0.0
			_step_side = chosen
			_step_is_gather = false
			_step_fade_side = -1
		elif _stance_pushed and _step_gather_needed and excess_spd < 1.1:
			var trail := (1 - _last_step_side) if _last_step_side >= 0 else 0
			var trail_xz := fl_xz if trail == 0 else fr_xz
			var ideal_g := com_xz + lat_right * (-0.14 if trail == 0 else 0.14)
			if fl_xz.distance_to(fr_xz) > 0.42 or trail_xz.distance_to(ideal_g) > 0.24:
				var off_g := ideal_g - hip_xz
				if off_g.length() > STEP_MAX_REACH:
					ideal_g = hip_xz + off_g.normalized() * STEP_MAX_REACH
				_step_to = Vector3(ideal_g.x, ground_y, ideal_g.z)
				_step_from = fl if trail == 0 else fr
				_step_from.y = ground_y
				_step_pos = _step_from
				_step_dur = 0.21
				_step_time = 0.0
				_step_side = trail
				_step_is_gather = true
				_step_fade_side = -1
			else:
				_step_gather_needed = false

	if _stance_pushed and _step_side < 0 and not _step_gather_needed:
		if excess_spd < 0.35 and cp_dist < 0.16:
			_stance_quiet_time += delta * (3.0 if excess_spd < 0.22 else 1.4)
			if _stance_quiet_time > 0.14:
				_stance_pushed = false
		else:
			_stance_quiet_time = 0.0


func apply_arm_ik(side: int, target_pos: Vector3, pole_basis: Basis, weight: float, exact_reach := false, k1j_active := false) -> void:
	if weight <= 0.01:
		return
	var ui := _i_ua_l if side == 0 else _i_ua_r
	var li := _i_la_l if side == 0 else _i_la_r
	var hand_loc := _hand_l_local if side == 0 else _hand_r_local
	var shoulder_p := _xf[_i_chest] * anchor_parent[ui]
	var len1 := anchor_parent[li].length()
	var len2 := hand_loc.length()
	var to_h := target_pos - shoulder_p
	var dist := to_h.length()
	if dist < 0.04 or len1 < 0.05 or len2 < 0.05:
		return
	var max_d := (len1 + len2 - 0.002) if exact_reach else ((len1 + len2) * 0.96)
	var d := clampf(dist, 0.06 if exact_reach else 0.14, max_d)
	var dir := to_h / dist
	var pole := pole_basis * Vector3(0.75 if side == 1 else -0.75, -1.0, 0.12)
	var bend := pole - dir * pole.dot(dir)
	if bend.length_squared() < 1e-4:
		bend = Vector3.DOWN - dir * Vector3.DOWN.dot(dir)
	if bend.length_squared() < 1e-4:
		return
	bend = bend.normalized()
	var cos_a := clampf((len1 * len1 + d * d - len2 * len2) / maxf(2.0 * len1 * d, 0.001), -1.0, 1.0)
	var sin_a := sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var elbow_p := shoulder_p + dir * (len1 * cos_a) + bend * (len1 * sin_a)
	var want_upper := (elbow_p - shoulder_p).normalized()
	var want_lower := (target_pos - elbow_p).normalized()
	var cur_upper := (goals[ui] * anchor_parent[li]).normalized()
	var new_upper := (Quaternion(cur_upper, want_upper) * goals[ui]).normalized()
	new_upper = (goals[_i_chest] * _clamp_to_joint(ui, goals[_i_chest].inverse() * new_upper)).normalized()
	var pred_lower := (new_upper * (goals[ui].inverse() * goals[li])).normalized()
	var cur_lower := (pred_lower * hand_loc).normalized()
	var new_lower := (Quaternion(cur_lower, want_lower) * pred_lower).normalized()
	new_lower = (new_upper * _clamp_to_joint(li, new_upper.inverse() * new_lower)).normalized()
	goals[ui] = new_upper if weight >= 0.99 else goals[ui].slerp(new_upper, weight)
	goals[li] = new_lower if weight >= 0.99 else goals[li].slerp(new_lower, weight)
	_dirty_mask |= (1 << ui) | (1 << li)
	if k1j_active:
		_k1j_arm_mask |= (1 << ui) | (1 << li)


func _apply_step_leg_ik(side: int, target_pos: Vector3, facing: Basis, weight: float) -> void:
	if weight <= 0.01:
		return
	var ui := _i_ul_l if side == 0 else _i_ul_r
	var li := _i_ll_l if side == 0 else _i_ll_r
	var foot_loc := _foot_l_local if side == 0 else _foot_r_local
	var hip_p := _xf[_i_hips] * anchor_parent[ui]
	var len1 := anchor_parent[li].length()
	var len2 := foot_loc.length()
	var to_f := target_pos - hip_p
	var dist := to_f.length()
	if dist < 0.12 or len1 < 0.05 or len2 < 0.05:
		return
	var d := clampf(dist, 0.25, (len1 + len2) * 0.96)
	var dir := to_f / dist
	var stride_xz := Vector3(to_f.x, 0.0, to_f.z)
	var pole := -facing.z + (stride_xz.normalized() * 0.35 if stride_xz.length() > 0.05 else Vector3.ZERO)
	var bend := pole - dir * pole.dot(dir)
	if bend.length_squared() < 1e-4:
		bend = -facing.z - dir * (-facing.z).dot(dir)
	if bend.length_squared() < 1e-4:
		return
	bend = bend.normalized()
	var cos_a := clampf((len1 * len1 + d * d - len2 * len2) / maxf(2.0 * len1 * d, 0.001), -1.0, 1.0)
	var sin_a := sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var knee_p := hip_p + dir * (len1 * cos_a) + bend * (len1 * sin_a)
	var want_thigh := (knee_p - hip_p).normalized()
	var want_shin := (target_pos - knee_p).normalized()
	var cur_thigh := (goals[ui] * anchor_parent[li]).normalized()
	var new_upper := (Quaternion(cur_thigh, want_thigh) * goals[ui]).normalized()
	new_upper = (goals[_i_hips] * _clamp_to_joint(ui, goals[_i_hips].inverse() * new_upper)).normalized()
	var pred_lower := (new_upper * (goals[ui].inverse() * goals[li])).normalized()
	var cur_shin := (pred_lower * foot_loc).normalized()
	var new_lower := (Quaternion(cur_shin, want_shin) * pred_lower).normalized()
	new_lower = (new_upper * _clamp_to_joint(li, new_upper.inverse() * new_lower)).normalized()
	goals[ui] = goals[ui].slerp(new_upper, weight)
	goals[li] = goals[li].slerp(new_lower, weight)
	_dirty_mask |= (1 << ui) | (1 << li)


func _apply_root_com(delta: float, com_pos: Vector3, com_vel: Vector3, target_com: Vector3, u_shift: Vector3, facing: Basis) -> void:
	var hips_pos := _xf[_i_hips].origin
	var hips_lv := _lv[_i_hips]
	var chest_pos := _xf[_i_chest].origin
	var chest_lv := _lv[_i_chest]
	var hip_tgt := targets[0].origin + u_shift
	var chest_tgt := targets[_i_chest].origin + u_shift

	var u_pos := unit.global_position
	if _unit_prev_pos == Vector3.INF or u_pos.distance_squared_to(_unit_prev_pos) > 0.75 * 0.75:
		_unit_prev_pos = u_pos
		_com_target_prev = target_com
		_com_target_vel = Vector3.ZERO
		_stance_pushed = false
		_step_side = -1
		_step_fade_side = -1
		_teleport_grace = 3
	if _teleport_grace > 0:
		_teleport_grace -= 1
		_unit_prev_pos = u_pos
		_com_target_prev = target_com
		_com_target_vel = Vector3.ZERO
		if is_nan(body_yaw) or absf(angle_difference(unit.global_rotation.y, body_yaw)) > 1.4:
			body_yaw = unit.global_rotation.y
		if _teleport_grace == 1 and hips_pos.distance_squared_to(hip_tgt) > 0.04:
			reset_to_targets()
			return
	else:
		_unit_prev_pos = u_pos

	if chief != null:
		_com_target_prev = target_com
	elif _com_target_prev == Vector3.INF or target_com.distance_squared_to(_com_target_prev) > 1.0:
		_com_target_prev = target_com
		_com_target_vel = Vector3.ZERO
	else:
		var raw_cv := (target_com - _com_target_prev) / maxf(delta, 0.001)
		_com_target_vel = _com_target_vel.lerp(raw_cv, 0.35) if raw_cv.length_squared() < 400.0 else _com_target_vel
		_com_target_prev = target_com

	var e_h := Vector3(target_com.x - com_pos.x, 0.0, target_com.z - com_pos.z)
	var dv_h := Vector3(_com_target_vel.x - com_vel.x, 0.0, _com_target_vel.z - com_vel.z)
	var com_t_spd := _com_target_vel.length()
	var move_w := clampf((com_t_spd - 0.3) / 1.5, 0.0, 1.0)
	var wh := lerpf(9.0, 11.0, move_w)
	var kph := total_mass * wh * wh
	var kdh := 2.0 * total_mass * wh
	var horiz := (kph * e_h + kdh * dv_h) / (1.0 + (kdh * delta + kph * delta * delta) / total_mass)

	if chief != null and com_t_spd > 0.0:
		horiz = (dv_h * 12.0 + e_h * 36.0) * total_mass / (1.0 + 12.0 * delta)
	if _stance_pushed:
		var com_xz_c := Vector3(com_pos.x, 0.0, com_pos.z)
		var com_vh_c := Vector3(com_vel.x, 0.0, com_vel.z)
		if _step_side >= 0 and not _step_is_gather:
			var kd_p := 2.0 * total_mass * 4.5
			horiz = (-kd_p * com_vh_c) / (1.0 + (kd_p * delta) / total_mass)
		else:
			var fl_c := _xf[_i_ll_l] * _foot_l_local
			var fr_c := _xf[_i_ll_r] * _foot_r_local
			var foot_mid_c := Vector3((fl_c.x + fr_c.x) * 0.5, 0.0, (fl_c.z + fr_c.z) * 0.5)
			var w_c := 7.2
			var kp_c := total_mass * w_c * w_c
			var kd_c := 2.0 * total_mass * w_c
			horiz = (kp_c * (foot_mid_c - com_xz_c) - kd_c * com_vh_c) / (1.0 + (kd_c * delta + kp_c * delta * delta) / total_mass)

	if horiz.length_squared() > _h_cap * _h_cap:
		horiz = horiz.normalized() * _h_cap

	var move_spd := maxf(com_t_spd, Vector2(com_vel.x, com_vel.z).length())
	var loco_blend := 1.0 if (_stance_pushed or _step_side >= 0) else clampf((move_spd - 0.30) / 0.90, 0.0, 1.0)
	if loco_blend <= 0.01:
		var e_stand := Vector3(hip_tgt.x - hips_pos.x, 0.0, hip_tgt.z - hips_pos.z)
		if chief != null:
			e_stand *= 1.4
		var h_st := (_st_kp * e_stand + _st_kd * Vector3(hip_target_vel.x - hips_lv.x, 0.0, hip_target_vel.z - hips_lv.z)) * _st_inv
		if h_st.length_squared() > _st_lim_sq:
			h_st = h_st.normalized() * (total_mass * HIP_ACCEL)
		horiz = h_st

	var cmd_accel := (horiz * _inv_total_mass) * balance * loco_blend
	_com_accel_smooth = _com_accel_smooth.lerp(cmd_accel, 1.0 - exp(-10.0 * delta))

	var h_bal := horiz * balance
	if loco_blend <= 0.01:
		_net_f[_i_hips] += h_bal
	else:
		_net_f[_i_hips] += h_bal * (1.0 - 0.58 * loco_blend)
		_net_f[_i_spine] += h_bal * (0.24 * loco_blend)
		_net_f[_i_chest] += h_bal * (0.34 * loco_blend)

	var ey := hip_tgt.y - hips_pos.y
	var fy := (_vy_kp * ey + _vy_kd * (hip_target_vel.y - hips_lv.y)) * _vy_inv + _grav_f * support
	_net_f[_i_hips].y += clampf(fy, 0.0, _grav_f * 2.2) * balance

	var lean_shift := (-facing.z) * (0.34 * sin(_walk_lean_pitch)) + facing.x * (0.34 * sin(_walk_lean_bank))
	var chest_moving := hips_pos + (chest_tgt - hip_tgt) + lean_shift
	var chest_aim := chest_tgt.lerp(chest_moving, loco_blend)
	var lean_error := chest_aim - chest_pos
	lean_error.y = 0.0
	var lean_vel := chest_lv - hips_lv
	lean_vel.y = 0.0
	var couple := total_mass * CHEST_COUPLE * (81.0 * lean_error - 18.0 * lean_vel)
	if couple.length_squared() > _c_cap * _c_cap:
		couple = couple.normalized() * _c_cap
	var c_bal := couple * balance
	_net_f[_i_chest] += c_bal
	_net_f[_i_hips] -= c_bal
	_upright_fast(_i_hips, _up_hips_kp, _up_hips_kd, _up_hips_inv, 900.0, delta)
	_upright_fast(_i_chest, _up_chest_kp, _up_chest_kd, _up_chest_inv, 500.0, delta)

	var kb_v: Variant = unit.get("_knockback_vel")
	var kb_sq := (kb_v as Vector3).length_squared() if kb_v is Vector3 else 0.0
	if chief == null and _stance_pushed and com_t_spd < 0.25 and kb_sq <= 0.04 and _teleport_grace == 0 and unit is CharacterBody3D:
		var cb := unit as CharacterBody3D
		var step_nx := com_pos.x - cb.global_position.x
		var step_nz := com_pos.z - cb.global_position.z
		if (step_nx * step_nx + step_nz * step_nz) > 0.0025:
			var prev_np := cb.global_position
			var saved_nv := cb.velocity
			cb.velocity = Vector3(clampf(step_nx / maxf(delta, 0.001) * 0.45, -7.0, 7.0), 0.0, clampf(step_nz / maxf(delta, 0.001) * 0.45, -7.0, 7.0))
			var in_cave := _gs_node != null and _gs_node.has_method("active_interior") and _gs_node.call("active_interior", cb) != null
			if not in_cave and cb.has_method("move_on_ground"):
				cb.call("move_on_ground", delta)
			else:
				cb.move_and_slide()
			cb.velocity = saved_nv
			if _com_target_prev != Vector3.INF:
				_com_target_prev += (cb.global_position - prev_np)
			_unit_prev_pos = cb.global_position


func _upright_fast(index: int, kp: float, kd: float, inv_denom: float, limit: float, delta: float) -> void:
	var av := _av[index]
	var q := goals[index] * _rq[index].inverse()
	var qw := q.w
	var sgn := -1.0 if qw < 0.0 else 1.0
	qw *= sgn
	var vx := q.x * sgn
	var vy := q.y * sgn
	var vz := q.z * sgn
	var s2 := vx * vx + vy * vy + vz * vz
	var k := (2.0 / maxf(qw, 0.5)) if s2 < 0.06 else ((2.0 * atan2(sqrt(s2), qw)) / sqrt(s2))
	var e := Vector3(vx * k, vy * k, vz * k)
	var tau := (kp * (e - av * delta) - kd * av) * inv_denom
	if tau.length_squared() > limit * limit:
		tau = tau.normalized() * limit
	_net_t[index] += tau * balance


func _apply_muscles(delta: float) -> void:
	var count := parts.size()
	var dm := _dirty_mask
	for i in range(1, count):
		var p := parent_of[i]
		var rel_q := (goals[p].inverse() * goals[i]) if (dm != 0 and (dm & ((1 << i) | (1 << p))) != 0) else _rel_goal[i]
		if motor_of[i] != null:
			_drive_motor(i, rel_q, delta)
			continue
		var q := (_rq[p] * rel_q) * _rq[i].inverse()
		var qw := q.w
		var sgn := -1.0 if qw < 0.0 else 1.0
		qw *= sgn
		var vx := q.x * sgn
		var vy := q.y * sgn
		var vz := q.z * sgn
		var s2 := vx * vx + vy * vy + vz * vz
		var k := (2.0 / maxf(qw, 0.5)) if s2 < 0.06 else ((2.0 * atan2(sqrt(s2), qw)) / sqrt(s2))
		var e := Vector3(vx * k, vy * k, vz * k)
		var w_rel := _av[i] - _av[p]
		var tau := (_pd_kp[i] * (e - w_rel * delta) - _pd_kd[i] * w_rel) * _pd_inv_denom[i]
		# Exact subtree gravity compensation cancels static inverted-pendulum sag without adding stiffness jitter.
		var c_sub := _sub_com_sum[i] / maxf(sub_mass[i], 0.001)
		var joint_w := _xf[i] * anchor_child[i]
		tau += (c_sub - joint_w).cross(Vector3.UP * (sub_mass[i] * GRAVITY))
		var scale_now := muscle * (1.0 - slack[i])
		tau *= scale_now
		var limit := strength[i] * maxf(scale_now, 0.06)
		if tau.length_squared() > limit * limit:
			tau = tau.normalized() * limit
		_net_t[i] += tau
		_net_t[p] -= tau
	_goal_rel_fresh = false


func _apply_foot_drives(delta: float, u_shift: Vector3) -> void:
	for side in 2:
		var li := _i_ll_l if side == 0 else _i_ll_r
		var foot_loc := _foot_l_local if side == 0 else _foot_r_local
		var is_step_foot := (_step_side == side)
		var target_pos: Vector3 = _step_pos if is_step_foot else ((targets[li] * foot_loc) + u_shift)
		if chief != null and chief.kicking() and side == chief.front:
			is_step_foot = true
			target_pos = chief.foot_goal
		var prev := _foot_prev[side]
		if _feet_fresh:
			_foot_vel[side] = Vector3.ZERO
		else:
			var raw := (target_pos - prev) / maxf(delta, 0.001)
			_foot_vel[side] = _foot_vel[side].lerp(raw, 0.4) if raw.length_squared() < 256.0 else _foot_vel[side]
		_foot_prev[side] = target_pos
		var xf_li := _xf[li]
		var cur_foot := xf_li * foot_loc
		var err := target_pos - cur_foot
		var cur_vel := _lv[li] + _av[li].cross(cur_foot - xf_li.origin)
		var dv := _foot_vel[side] - cur_vel
		var force := ((_ft_kp_s * err + _ft_kd_s * dv) * _ft_inv_s) if is_step_foot else ((_ft_kp_n * err + _ft_kd_n * dv) * _ft_inv_n)
		if not is_step_foot and force.y < 0.0:
			force.y = 0.0
		if force.length_squared() > FOOT_FORCE * FOOT_FORCE:
			force = force.normalized() * FOOT_FORCE
		_net_f[li] += force
		_net_f[_i_hips] -= force
	_feet_fresh = false


func reset_to_targets() -> void:
	var u_shift := Vector3.ZERO
	if is_instance_valid(unit):
		body_yaw = unit.global_rotation.y
		u_shift = unit.global_position - _cap_unit_pos
		_cap_unit_pos = unit.global_position
		_cached_target_com += u_shift
	var count := parts.size()
	for i in count:
		var t := targets[i]
		if u_shift != Vector3.ZERO:
			t.origin += u_shift
			targets[i] = t
		parts[i].transform = t
		parts[i].linear_velocity = Vector3.ZERO
		parts[i].angular_velocity = Vector3.ZERO
		parts[i].constant_force = Vector3.ZERO
		parts[i].constant_torque = Vector3.ZERO
	if chief != null:
		hip_target_prev = targets[0].origin
		hip_target_vel = Vector3.ZERO
		_last_com_vel = Vector3.ZERO
	_feet_fresh = true
	_goal_rel_fresh = true
	_com_target_prev = Vector3.INF
	_com_target_vel = Vector3.ZERO
	_com_accel_smooth = Vector3.ZERO
	_walk_lean_pitch = 0.0
	_walk_lean_bank = 0.0
	_stance_pushed = false
	_step_side = -1
	_step_fade_side = -1
	_teleport_grace = 2


func seed_horizontal_velocity(vel: Vector3) -> void:
	var horiz := Vector3(vel.x, 0.0, vel.z)
	for i in parts.size():
		parts[i].linear_velocity = horiz
	if chief != null:
		hip_target_vel = horiz
		_last_com_vel = horiz
	_com_target_vel = horiz


static func _axis_angle(q: Quaternion) -> Vector3:
	var w := q.w
	var s_sign := -1.0 if w < 0.0 else 1.0
	w *= s_sign
	var vx := q.x * s_sign
	var vy := q.y * s_sign
	var vz := q.z * s_sign
	var s2 := vx * vx + vy * vy + vz * vz
	if s2 < 0.06:
		# Fast exact-to-0.5% small-angle path (< 28 deg): skips sqrt + atan2 on nearly all ticks.
		var k := 2.0 / maxf(w, 0.5)
		return Vector3(vx * k, vy * k, vz * k)
	var s := sqrt(s2)
	var k := (2.0 * atan2(s, w)) / s
	return Vector3(vx * k, vy * k, vz * k)
