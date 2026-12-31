extends Node3D

const ChieftainCombat = preload("res://scripts/entities/chieftain_combat.gd")

const LAUNCH_FLAG := "--skinned-tribesman-trial"
const MODEL_PATH := "res://assets/models/characters/tribesman_base.glb"
const SHADER := preload("res://scripts/shaders/psx_unit_skinned.gdshader")
const WoundVisuals = preload("res://scripts/entities/wound_visuals.gd")
const UnitLook = preload("res://scripts/entities/unit_look.gd")
# Fine snapping matches psx_diablo_post.gdshader and keeps thin tools/braids intact at 12 m.
const DEFAULT_SNAP_RESOLUTION := Vector2(560.0, 315.0)
const DEFAULT_JITTER_INTENSITY := 0.13
const DISTANT_POSE_DISTANCE_SQUARED := 48.0 * 48.0
const POSE_VIEWPORT_MARGIN := 96.0
const DISTANT_POSE_TICKS := 3
const LOOP_BLEND_DURATION := 0.14
const ATTACK_STRIKE_PHASES := {
	&"Attack": 0.50, &"combat/ClubSmash": 0.48, &"leader/LeaderCleave": 0.48, &"combat/KnifeSlash": 0.34,
}
# Zone, centre along the bone, and radii in the shared rig's rest metres.
const PROJECTILE_ZONE_VOLUMES := {
	"Head": [GameData.HitZone.HEAD, 0.12, Vector3(0.15, 0.18, 0.15)],
	"Neck": [GameData.HitZone.HEAD, 0.05, Vector3(0.09, 0.10, 0.10)],
	"Chest": [GameData.HitZone.TORSO, 0.06, Vector3(0.24, 0.20, 0.16)],
	"Spine": [GameData.HitZone.TORSO, 0.08, Vector3(0.19, 0.15, 0.14)],
	"Hips": [GameData.HitZone.TORSO, 0.03, Vector3(0.20, 0.14, 0.14)],
	"UpperArm": [GameData.HitZone.ARMS, 0.13, Vector3(0.09, 0.19, 0.09)],
	"LowerArm": [GameData.HitZone.ARMS, 0.13, Vector3(0.08, 0.18, 0.08)],
	"Hand": [GameData.HitZone.ARMS, 0.05, Vector3(0.08, 0.10, 0.07)],
	"UpperLeg": [GameData.HitZone.LEGS, 0.21, Vector3(0.11, 0.27, 0.11)],
	"LowerLeg": [GameData.HitZone.LEGS, 0.19, Vector3(0.09, 0.24, 0.09)],
	"Foot": [GameData.HitZone.LEGS, 0.08, Vector3(0.09, 0.14, 0.07)],
}

const VILLAGE_CLIPS := {
	"GET_UP_FACE_UP": &"GetUpFaceUp", "GET_UP_FACE_DOWN": &"GetUpFaceDown",
	"ELDER_IDLE": &"elder_idle", "ELDER_WALK": &"elder_walk", "CHILD_RUN": &"child_run",
	"CHILD_PLAY_BALL": &"child_play_mini_max", "CHILD_PLAY_DOLL": &"child_play_muse_spark",
	"CARRY_CHILD": &"carry_child", "RELAX_CHEER": &"emote_cheer", "MOURN": &"emote_mourn",
	"RITUAL_CHANT": &"shaman_chant", "RAIN_SHELTER": &"shelter_rain", "SHIVER": &"shiver_cold",
	"DOWNED_CRAWL": &"downed_crawl", "DEATH_FORWARD": &"death_fall_forward", "DEATH_BACK": &"death_fall_back",
	"RELAX_GESTURE": &"emote_gesticulate", "RELAX_LOUNGE": &"lounge_recline", "WORK_FORAGE_SQUAT": &"forage_squat",
	"RELAX_SCAN": &"scan_horizon",
	# Job 34 (A3): cargo in the arms, the hearth ring and the bed.
	"CARRY_HEAVY": &"carry_bundle", "CARRY_IDLE": &"carry_bundle_idle",
	"SET_BUNDLE_DOWN": &"set_bundle_down", "PICK_UP_BUNDLE": &"pick_up_bundle",
	"RELAX_SIT": &"campfire_sit", "RELAX_LISTEN": &"campfire_sit", "RELAX_TALK": &"campfire_sit_talk",
	"RELAX_SLEEP": &"sleep_lie", "LIE_DOWN": &"lie_down",
	"ROLL": &"Roll", "JUMP": &"Jump", "DOUBLE_JUMP": &"DoubleJump", "AIR_ATTACK": &"AirAttack",
}
static var _village_library: AnimationLibrary


func _attach_village_library() -> void:
	if _village_library == null:
		_village_library = AnimationLibrary.new()
		for id: StringName in VILLAGE_CLIPS.values():
			var extension := "tres" if id in [&"Roll", &"Jump", &"DoubleJump", &"AirAttack"] else "res"
			var path := "res://assets/models/characters/moves/village/%s.%s" % [id, extension]
			if id in [&"GetUpFaceUp", &"GetUpFaceDown"] and not ResourceLoader.exists(path):
				continue  # A10 pending approval
			var clip := load(path) as Animation
			if clip != null:
				_village_library.add_animation(id, clip)
	if not _animation.has_animation_library(&"village"):
		_animation.add_animation_library(&"village", _village_library)


var _animation: AnimationPlayer
var _skeleton: Skeleton3D
var _body_materials: Array[ShaderMaterial] = []
var _base_emissions: Array[Dictionary] = []
var _jitter_enabled := true
var _idle_clip: StringName = &"Idle"
var _walk_clip: StringName = &"Walk"
var _attack_clip: StringName = &"Attack"
var _current_clip: StringName = &""
var _pending_restart_clip: StringName = &""
var _oneshot_elapsed := 0.0
## The player chieftain's swing phase, or -1. While set, the attack clip follows the shared swing clock.
var timed_attack_phase := -1.0
var _deferred_oneshot_time := 0.0
var _oneshot_held := false
var last_update_deferred := false
var reset_before_advance := false
var _loop_blend_remaining := 0.0
var _deferred_pose_time := 0.0
var _deferred_clip_time := 0.0
var _last_hit_flash := -1.0
var _base_scale := Vector3.ONE
var ash_horn_body: Node3D
var _projectile_zone_bones: Dictionary = {}
var wound_visuals: WoundVisuals
var _melee_mount: Node3D
var _melee_shaft := PackedVector3Array()
var _melee_hand := -1
var _melee_shoulder := -1
var _melee_reference_clip: StringName
var _melee_reference := Vector3.ZERO
var _melee_reference_cache: Dictionary = {}
var _riding_pose_spread := NAN
var _riding_fit_params: Array = []
var _riding_pose_skel: Skeleton3D = null
var _riding_pose_bones: PackedInt32Array = PackedInt32Array()
var _riding_pose_quats: Array[Quaternion] = []
var _living_pose_skel: Skeleton3D = null
var _living_bones: Dictionary = {}
var last_living_pose: String = ""
static var _merged_mesh_cache: Dictionary = {}
## Colour-independent merged geometry per source mesh, so a new faction colour only rebuilds vertex colours.
static var _merged_geometry_cache: Dictionary = {}
static var _cam_frame := -1
static var _cached_cam: Camera3D = null
static var _cached_rect := Rect2()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		clear_surface_overrides(self)


static func clear_surface_overrides(root: Node) -> void:
	# Clear render-side overrides before the mesh nodes release their material references.
	# Godot 4.3 can otherwise read a freed RID when the imported mesh is still cached.
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for surface in range(mesh.get_surface_override_material_count()):
			if mesh.get_surface_override_material(surface) != null:
				mesh.set_surface_override_material(surface, null)


func set_rig_scale(rig_scale: Vector3) -> void:
	_base_scale = rig_scale
	scale = rig_scale


func squash_corpse(height_ratio: float) -> void:
	scale = _base_scale * Vector3(1.0, height_ratio, 1.0)


func apply_riding_pose(leg_spread: float, resting_arms: bool = true, params: Array = []) -> void:
	if _skeleton == null:
		return
	if _riding_pose_skel != _skeleton or _riding_pose_spread != leg_spread or _riding_fit_params != params:
		_riding_pose_skel = _skeleton
		_riding_pose_spread = leg_spread
		_riding_fit_params = params.duplicate()
		_riding_pose_bones.clear()
		_riding_pose_quats.clear()
		for side in ["L", "R"]:
			for joint in (["UpperLeg", "LowerLeg", "Foot"] if params.size() == 7 else ["UpperLeg", "LowerLeg"]):
				var index := _skeleton.find_bone("%s.%s" % [joint, side])
				if index < 0:
					continue
				var to_bone := _skeleton.get_bone_global_rest(index).basis.inverse()
				var rest := _skeleton.get_bone_rest(index).basis.get_rotation_quaternion()
				var angle := deg_to_rad((float(params[0]) if joint == "UpperLeg" else (-float(params[3]) if joint == "LowerLeg" else float(params[4]))) if params.size() == 7 else (67.0 if joint == "UpperLeg" else -84.0))
				var pose := Quaternion((to_bone * Vector3.RIGHT).normalized(), angle)
				if joint == "UpperLeg":
					var sign_dir := 1.0 if side == "L" else -1.0
					var spread := deg_to_rad(-sign_dir * (float(params[1]) if params.size() == 7 else leg_spread))
					pose = Quaternion((to_bone * Vector3.UP).normalized(), spread) * pose
					if params.size() == 7:
						pose = Quaternion((to_bone * Vector3.BACK).normalized(), deg_to_rad(sign_dir * float(params[2]))) * pose
				elif joint == "LowerLeg" and params.size() == 7:
					var sign_dir := 1.0 if side == "L" else -1.0
					pose = Quaternion((to_bone * Vector3.BACK).normalized(), deg_to_rad(-sign_dir * float(params[5]))) * pose
				_riding_pose_bones.append(index)
				_riding_pose_quats.append(rest * pose)
	for i in range(_riding_pose_bones.size()):
		_skeleton.set_bone_pose_rotation(_riding_pose_bones[i], _riding_pose_quats[i])
	if params.size() == 7 and float(params[6]) > 0.0:
		_skeleton.force_update_all_bone_transforms()
		for side in ["L", "R"]:
			var i := _skeleton.find_bone("Foot." + side)
			if i < 0:
				continue
			var parent := _skeleton.get_bone_parent(i)
			var sign_dir := 1.0 if side == "L" else -1.0
			var current := _skeleton.get_bone_global_pose(i).basis.get_rotation_quaternion()
			var desired := Quaternion(Vector3.UP, deg_to_rad(-sign_dir * 12.0)) * _skeleton.get_bone_global_rest(i).basis.get_rotation_quaternion()
			var fraction := minf(1.0, deg_to_rad(float(params[6])) / maxf(0.000001, current.angle_to(desired)))
			var target := current.slerp(desired, fraction)
			var parent_q := _skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion()
			_skeleton.set_bone_pose_rotation(i, (parent_q.inverse() * target).normalized())
	if resting_arms:
		_pose_mounted_carry()


func _pose_mounted_carry() -> void:
	var hand: int
	var shoulder: int
	var shaft: Vector3
	if measure_melee_weapon():
		hand = _melee_hand
		shoulder = _melee_shoulder
		shaft = _melee_shaft[1] - _melee_shaft[0]
	else:
		var trial_spear := _skeleton.get_node_or_null("TrialWeaponHand/TrialSpear") as Node3D
		if trial_spear == null:
			return
		hand = _skeleton.find_bone("Hand.R")
		shoulder = _skeleton.find_bone("UpperArm.R")
		shaft = trial_spear.basis.z
	var elbow := _skeleton.get_bone_parent(hand) if hand >= 0 else -1
	if shoulder < 0 or elbow < 0 or _skeleton.get_bone_parent(elbow) != shoulder:
		return
	var to_skeleton := _skeleton.global_basis.inverse()
	var up := (to_skeleton * global_basis.y).normalized()
	var back := (to_skeleton * get_parent_node_3d().global_basis.z).normalized()
	var shoulder_rest := _skeleton.get_bone_global_rest(shoulder)
	var center := _skeleton.get_bone_global_rest(_skeleton.get_bone_parent(shoulder))
	var outward := (shoulder_rest.origin - center.origin).slide(up).slide(back).normalized()

	# Keep the grip beside and behind the saddle, then cant the shaft out of the neck line.
	_point_carry_bone(shoulder, _skeleton.get_bone_rest(elbow).origin, outward * 0.6 - up + back * 0.7)
	_point_carry_bone(elbow, _skeleton.get_bone_rest(hand).origin, outward * 0.3 + up * 0.25 + back)
	if (_skeleton.get_bone_global_rest(hand).basis * shaft).dot(up) < 0.0:
		shaft = -shaft
	_point_carry_bone(hand, shaft, up + outward * 0.23)


func _point_carry_bone(bone: int, local_axis: Vector3, target: Vector3) -> void:
	# Turn only the bone's local rotation. Writing the whole global pose back through
	# set_bone_global_pose let shear from the scaled parents build up frame after frame
	# until the carry arm collapsed, which Godot 4.8 reports as a zero-vector rotation.
	var rotation := _skeleton.get_bone_global_pose(bone).basis.get_rotation_quaternion()
	var from := (rotation * local_axis).normalized()
	var to := target.normalized()
	if not from.is_normalized() or not to.is_normalized():
		return
	var parent := _skeleton.get_bone_parent(bone)
	var parent_rotation := Quaternion.IDENTITY
	if parent >= 0:
		parent_rotation = _skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion()
	_skeleton.set_bone_pose_rotation(bone, (parent_rotation.inverse() * Quaternion(from, to) * rotation).normalized())


func _ensure_living_bones() -> void:
	if _living_pose_skel == _skeleton and not _living_bones.is_empty():
		return
	_living_pose_skel = _skeleton
	_living_bones.clear()
	if _skeleton == null:
		return
	for bname in ["Hips", "Spine", "Chest", "Head", "UpperArm.L", "UpperArm.R", "LowerArm.L", "LowerArm.R", "UpperLeg.L", "UpperLeg.R", "LowerLeg.L", "LowerLeg.R"]:
		var idx := _skeleton.find_bone(bname)
		if idx >= 0:
			_living_bones[bname] = {
				"idx": idx,
				"to_bone": _skeleton.get_bone_global_rest(idx).basis.inverse(),
				"rest": _skeleton.get_bone_rest(idx).basis.get_rotation_quaternion(),
			}


func _pose_bone(bname: String, world_axis: Vector3, deg: float, additive_axis: Vector3 = Vector3.ZERO, additive_deg: float = 0.0) -> void:
	if not _living_bones.has(bname):
		return
	var b: Dictionary = _living_bones[bname]
	var to_bone: Basis = b["to_bone"]
	var rest: Quaternion = b["rest"]
	var q := Quaternion((to_bone * world_axis).normalized(), deg_to_rad(deg))
	if not is_zero_approx(additive_deg) and additive_axis.length_squared() > 0.001:
		q = Quaternion((to_bone * additive_axis).normalized(), deg_to_rad(additive_deg)) * q
	_skeleton.set_bone_pose_rotation(int(b["idx"]), rest * q)


func apply_greeting_nod(remaining: float) -> void:
	_ensure_living_bones()
	_pose_bone("Head", Vector3.RIGHT, 16.0 * sin(PI * clampf(remaining / 0.55, 0.0, 1.0)))


## O14 occupational work & off-duty relaxation bone-pose modulation layered cleanly on the 17-bone shared rig.
func apply_living_pose(anim_state: String, anim_time: float) -> void:
	if _skeleton == null:
		return
	_ensure_living_bones()
	last_living_pose = anim_state
	var s1 := sin(anim_time * 3.2)
	var s2 := sin(anim_time * 1.4)
	match anim_state:
		"WORK_CHOP":
			_pose_bone("Spine", Vector3.UP, 14.0 * s1, Vector3.RIGHT, 12.0 + 10.0 * s1)
			_pose_bone("UpperArm.R", Vector3.RIGHT, 55.0 + 48.0 * s1, Vector3.UP, -20.0)
			_pose_bone("UpperArm.L", Vector3.RIGHT, 45.0 + 38.0 * s1, Vector3.UP, 22.0)
			_pose_bone("LowerArm.R", Vector3.RIGHT, 28.0)
		"WORK_MINE":
			_pose_bone("Spine", Vector3.RIGHT, 18.0 + 18.0 * s1)
			_pose_bone("UpperArm.R", Vector3.RIGHT, 78.0 + 52.0 * s1)
			_pose_bone("UpperArm.L", Vector3.RIGHT, 72.0 + 48.0 * s1)
			_pose_bone("LowerArm.R", Vector3.RIGHT, 22.0)
			_pose_bone("LowerArm.L", Vector3.RIGHT, 22.0)
		"WORK_BUILD":
			_pose_bone("Spine", Vector3.RIGHT, 24.0 + 6.0 * s1)
			_pose_bone("UpperArm.R", Vector3.RIGHT, 48.0 + 34.0 * sin(anim_time * 5.2))
			_pose_bone("LowerArm.R", Vector3.RIGHT, 42.0)
			_pose_bone("UpperArm.L", Vector3.RIGHT, 30.0)
		"WORK_FARM":
			_pose_bone("Spine", Vector3.RIGHT, 32.0 + 8.0 * s1)
			_pose_bone("UpperLeg.L", Vector3.RIGHT, 18.0)
			_pose_bone("LowerLeg.L", Vector3.RIGHT, -22.0)
			_pose_bone("UpperArm.R", Vector3.RIGHT, 42.0 + 20.0 * s1)
			_pose_bone("UpperArm.L", Vector3.RIGHT, 36.0 - 14.0 * s1)
		"WORK_FORAGE":
			_pose_bone("Spine", Vector3.RIGHT, 28.0 + 7.0 * s2)
			_pose_bone("UpperArm.R", Vector3.RIGHT, 52.0 + 16.0 * sin(anim_time * 2.6))
			_pose_bone("UpperArm.L", Vector3.RIGHT, 38.0 - 14.0 * sin(anim_time * 2.6))
			_pose_bone("Head", Vector3.RIGHT, 18.0)
		"WORK_CRAFT":
			_pose_bone("Spine", Vector3.RIGHT, 22.0)
			_pose_bone("Head", Vector3.RIGHT, 20.0)
			_pose_bone("UpperArm.R", Vector3.RIGHT, 44.0 + 14.0 * sin(anim_time * 4.5), Vector3.UP, -18.0)
			_pose_bone("UpperArm.L", Vector3.RIGHT, 42.0 - 10.0 * sin(anim_time * 4.5), Vector3.UP, 18.0)
			_pose_bone("LowerArm.R", Vector3.RIGHT, 52.0)
			_pose_bone("LowerArm.L", Vector3.RIGHT, 52.0)
		"RITUAL_CHANT":
			_pose_bone("Chest", Vector3.RIGHT, -10.0 + 4.0 * s2, Vector3.UP, 8.0 * s1)
			_pose_bone("Head", Vector3.RIGHT, -14.0 + 6.0 * s2)
			_pose_bone("UpperArm.R", Vector3.RIGHT, 34.0 + 12.0 * s2, Vector3.UP, -16.0)
			_pose_bone("LowerArm.R", Vector3.RIGHT, 35.0 - 5.0 * s2)
			_pose_bone("UpperArm.L", Vector3.RIGHT, 76.0 + 18.0 * s2, Vector3.UP, 25.0)
			_pose_bone("LowerArm.L", Vector3.RIGHT, 18.0)
		"RELAX_CHEER":
			_pose_bone("Chest", Vector3.RIGHT, -12.0 + 5.0 * s1)
			_pose_bone("UpperArm.R", Vector3.RIGHT, 142.0 + 16.0 * s1, Vector3.UP, -23.0)
			_pose_bone("UpperArm.L", Vector3.RIGHT, 142.0 - 16.0 * s1, Vector3.UP, 23.0)
		"WORK_PRAY":
			_pose_bone("Chest", Vector3.RIGHT, -12.0 + 5.0 * s2)
			_pose_bone("Head", Vector3.RIGHT, -18.0 + 4.0 * s2)
			_pose_bone("UpperArm.R", Vector3.RIGHT, 62.0 + 10.0 * s2, Vector3.UP, -25.0)
			_pose_bone("UpperArm.L", Vector3.RIGHT, 62.0 + 10.0 * s2, Vector3.UP, 25.0)
		"CARRY_HEAVY":
			_pose_bone("Spine", Vector3.RIGHT, 10.0)
			_pose_bone("UpperArm.R", Vector3.RIGHT, 48.0, Vector3.UP, -16.0)
			_pose_bone("UpperArm.L", Vector3.RIGHT, 48.0, Vector3.UP, 16.0)
			_pose_bone("LowerArm.R", Vector3.RIGHT, 58.0)
			_pose_bone("LowerArm.L", Vector3.RIGHT, 58.0)
		"RELAX_SIT":
			_pose_bone("UpperLeg.L", Vector3.RIGHT, 74.0, Vector3.UP, -12.0)
			_pose_bone("UpperLeg.R", Vector3.RIGHT, 74.0, Vector3.UP, 12.0)
			_pose_bone("LowerLeg.L", Vector3.RIGHT, -86.0)
			_pose_bone("LowerLeg.R", Vector3.RIGHT, -86.0)
			_pose_bone("Spine", Vector3.RIGHT, 8.0 + 3.0 * s2)
			_pose_bone("UpperArm.L", Vector3.RIGHT, 28.0)
			_pose_bone("UpperArm.R", Vector3.RIGHT, 28.0)
		"RELAX_STRETCH":
			_pose_bone("Spine", Vector3.RIGHT, -12.0 - 6.0 * s2)
			_pose_bone("UpperArm.L", Vector3.RIGHT, 138.0 + 12.0 * s2, Vector3.UP, 16.0)
			_pose_bone("UpperArm.R", Vector3.RIGHT, 138.0 + 12.0 * s2, Vector3.UP, -16.0)
			_pose_bone("Head", Vector3.RIGHT, -12.0)
		"RELAX_LEAN":
			_pose_bone("Spine", Vector3.FORWARD, 8.0 + 3.0 * s2)
			_pose_bone("Head", Vector3.UP, 18.0 * sin(anim_time * 0.7))
			_pose_bone("UpperArm.L", Vector3.RIGHT, 14.0)
			_pose_bone("UpperArm.R", Vector3.RIGHT, 24.0)
			_pose_bone("LowerArm.R", Vector3.RIGHT, 44.0)
		"RELAX_EAT":
			_pose_bone("UpperLeg.L", Vector3.RIGHT, 70.0, Vector3.UP, -10.0)
			_pose_bone("UpperLeg.R", Vector3.RIGHT, 70.0, Vector3.UP, 10.0)
			_pose_bone("LowerLeg.L", Vector3.RIGHT, -84.0)
			_pose_bone("LowerLeg.R", Vector3.RIGHT, -84.0)
			_pose_bone("UpperArm.R", Vector3.RIGHT, 52.0 + 26.0 * sin(anim_time * 2.2), Vector3.UP, -20.0)
			_pose_bone("LowerArm.R", Vector3.RIGHT, 62.0 + 14.0 * sin(anim_time * 2.2))
		"RELAX_TALK":
			_pose_bone("Head", Vector3.UP, 10.0 * sin(anim_time * 1.9), Vector3.RIGHT, 6.0 * sin(anim_time * 3.1))
			_pose_bone("UpperArm.R", Vector3.RIGHT, 34.0 + 18.0 * sin(anim_time * 2.7), Vector3.UP, -18.0)
			_pose_bone("LowerArm.R", Vector3.RIGHT, 48.0 + 16.0 * sin(anim_time * 2.7))
			_pose_bone("UpperArm.L", Vector3.RIGHT, 22.0 + 10.0 * cos(anim_time * 2.3), Vector3.UP, 14.0)
		"RELAX_LISTEN":
			_pose_bone("Spine", Vector3.RIGHT, 6.0)
			_pose_bone("Head", Vector3.RIGHT, 8.0 * maxf(0.0, sin(anim_time * 1.6)))
			_pose_bone("UpperArm.L", Vector3.RIGHT, 20.0)
			_pose_bone("UpperArm.R", Vector3.RIGHT, 20.0)
		"RELAX_SLEEP":
			_pose_bone("Hips", Vector3.RIGHT, -82.0)
			_pose_bone("Spine", Vector3.RIGHT, 12.0 + 2.0 * s2)
			_pose_bone("Head", Vector3.RIGHT, 14.0, Vector3.UP, 18.0)
			_pose_bone("UpperLeg.L", Vector3.RIGHT, 26.0)
			_pose_bone("LowerLeg.L", Vector3.RIGHT, -38.0)
			_pose_bone("UpperLeg.R", Vector3.RIGHT, 18.0)
			_pose_bone("LowerLeg.R", Vector3.RIGHT, -26.0)
		"STALK_CROUCH":
			_pose_bone("Spine", Vector3.RIGHT, 28.0)
			_pose_bone("Chest", Vector3.RIGHT, 10.0)
			_pose_bone("Head", Vector3.RIGHT, -22.0)
			_pose_bone("UpperLeg.L", Vector3.RIGHT, 38.0)
			_pose_bone("LowerLeg.L", Vector3.RIGHT, -46.0)
			_pose_bone("UpperLeg.R", Vector3.RIGHT, 38.0)
			_pose_bone("LowerLeg.R", Vector3.RIGHT, -46.0)
			_pose_bone("UpperArm.L", Vector3.RIGHT, 26.0)
			_pose_bone("UpperArm.R", Vector3.RIGHT, 28.0)


func _flush_deferred_pose() -> void:
	if _deferred_pose_time > 0.0:
		_advance_loop_pose(0.0, 1.0)
	if _deferred_oneshot_time > 0.0:
		if _animation != null:
			_animation.advance(_deferred_oneshot_time)
		_deferred_oneshot_time = 0.0


func resolve_body_contact(world_from: Vector3, world_to: Vector3, padding: float = 0.0, physical_body = null) -> Dictionary:
	if _skeleton == null:
		return {}
	if is_instance_valid(ash_horn_body):
		return ash_horn_body.contact(world_from, world_to, padding)
	_flush_deferred_pose()
	# Cache the rest volumes only when a broad-phase projectile hit needs them.
	if _projectile_zone_bones.is_empty():
		for bone in _skeleton.get_bone_count():
			var bone_key := _skeleton.get_bone_name(bone).get_slice(".", 0)
			if PROJECTILE_ZONE_VOLUMES.has(bone_key):
				_projectile_zone_bones[bone] = PROJECTILE_ZONE_VOLUMES[bone_key]

	var start := _skeleton.to_local(world_from)
	var end := _skeleton.to_local(world_to)
	var pad := padding
	if maxf(start.x, end.x) < -1.2 - pad or minf(start.x, end.x) > 1.2 + pad \
			or maxf(start.z, end.z) < -1.2 - pad or minf(start.z, end.z) > 1.2 + pad \
			or maxf(start.y, end.y) < -0.4 - pad or minf(start.y, end.y) > 2.5 + pad:
		return {}
	var seg_mid := (start + end) * 0.5
	var seg_half := start.distance_to(end) * 0.5
	var hit := {}
	var first_fraction := INF
	for bone in _projectile_zone_bones:
		var volume: Array = _projectile_zone_bones[bone]
		var radii: Vector3 = volume[2] + Vector3.ONE * padding
		var bone_pose := _skeleton.get_bone_global_pose(bone)
		var max_r := maxf(radii.x, maxf(radii.y, radii.z)) + absf(float(volume[1]))
		var bound := seg_half + max_r
		if seg_mid.distance_squared_to(bone_pose.origin) > bound * bound:
			continue
		var centre := Vector3.UP * float(volume[1])
		var to_bone := bone_pose.affine_inverse()
		# Scaling the ray in bone space turns the posed ellipsoid into a unit sphere.
		var from := (to_bone * start - centre) / radii
		var to := (to_bone * end - centre) / radii
		if from.length_squared() <= 1.0:
			hit = {"zone": volume[0], "bone": bone, "point": world_from}
			break
		var contacts := Geometry3D.segment_intersects_sphere(from, to, Vector3.ZERO, 1.0)
		if not contacts.is_empty():
			var fraction := from.distance_to(contacts[0]) / from.distance_to(to)
			if fraction < first_fraction:
				first_fraction = fraction
				hit = {"zone": volume[0], "bone": bone, "point": world_from.lerp(world_to, fraction)}
	# A posed ellipsoid can extend outside its Jolt capsule. Use the gradient
	# at the actual skin contact, transformed by the inverse transpose.
	if not hit.is_empty() and is_instance_valid(physical_body) and physical_body.built:
		var name_key := String(_skeleton.get_bone_name(hit.bone))
		if name_key == "Neck":
			name_key = "Head"
		var index: int = physical_body._name_to_idx.get(name_key, -1)
		if index >= 0:
			var volume: Array = _projectile_zone_bones[hit.bone]
			var radii: Vector3 = volume[2] + Vector3.ONE * padding
			var pose := _skeleton.global_transform * _skeleton.get_bone_global_pose(hit.bone)
			var offset: Vector3 = pose.affine_inverse() * hit.point - Vector3.UP * float(volume[1])
			hit["normal"] = (pose.basis.inverse().transposed() * (offset / (radii * radii))).normalized()
			hit["bone_name"] = name_key
			hit["part_index"] = index
	return hit


func melee_clip_length(action: String) -> float:
	return _animation.get_animation(_resolve_clip(action)).length


func measure_melee_weapon() -> bool:
	var mount := _skeleton.get_node_or_null("Weapon") as Node3D
	if is_instance_valid(mount) and mount == _melee_mount:
		return _melee_shaft.size() == 2
	_melee_mount = mount
	_melee_shaft.clear()
	_melee_reference_clip = &""
	_melee_reference_cache.clear()
	if mount == null:
		return false
	_melee_hand = _skeleton.find_bone("Hand.R")
	_melee_shoulder = _skeleton.find_bone("UpperArm.R")
	if _melee_hand < 0 or _melee_shoulder < 0:
		return false
	var longest := 0.0
	var to_mount := mount.global_transform.affine_inverse()
	for node in mount.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var bounds := mesh.get_aabb()
		var axis := bounds.get_longest_axis_index()
		var half := Vector3.ZERO
		half[axis] = bounds.size[axis] * 0.5
		var relative := to_mount * mesh.global_transform
		var length := (relative.basis * half).length_squared()
		if length > longest:
			longest = length
			_melee_shaft = PackedVector3Array([relative * (bounds.get_center() - half), relative * (bounds.get_center() + half)])
	return _melee_shaft.size() == 2


func weapon_segment() -> PackedVector3Array:
	var hand := _skeleton.global_transform * _skeleton.get_bone_global_pose(_melee_hand)
	return PackedVector3Array([hand * _melee_shaft[0], hand * _melee_shaft[1]])


func melee_weapon_is_current() -> bool:
	return is_instance_valid(_melee_mount) and _melee_mount.get_parent() == _skeleton


func melee_aim_reference(action: String, strike_phase: float) -> Vector3:
	var clip := _resolve_clip(action)
	if _melee_reference_cache.has(clip):
		return _melee_reference_cache[clip]
	# Sample each authored strike clip once per loadout before its windup starts (bypass any active pose tap).
	var tap_node := _skeleton.get_node_or_null("K1CPoseTap")
	var saved_body: Variant = null
	if tap_node != null:
		saved_body = tap_node.get("body")
		tap_node.set("body", null)
	if reset_before_advance and _skeleton != null:
		_skeleton.reset_bone_poses()
	_animation.stop(true)
	_animation.play(clip)
	_animation.seek(_animation.get_animation(clip).length * strike_phase, true)
	var hand := _skeleton.get_bone_global_pose(_melee_hand)
	var shoulder := _skeleton.get_bone_global_pose(_melee_shoulder).origin
	if tap_node != null:
		tap_node.set("body", saved_body)
	var a := hand * _melee_shaft[0]
	var b := hand * _melee_shaft[1]
	var body_forward := _skeleton.global_basis.inverse() * -global_basis.z
	var leading := a if a.dot(body_forward) > b.dot(body_forward) else b
	var ref_vec := (leading - shoulder).normalized()
	_melee_reference = ref_vec
	_melee_reference_clip = clip
	_melee_reference_cache[clip] = ref_vec
	return ref_vec


func aim_melee_weapon(reference: Vector3, world_aim: Vector3, weight: float, max_angle: float) -> void:
	if weight <= 0.0:
		return
	var shoulder := _skeleton.get_bone_global_pose(_melee_shoulder)
	var aim := _skeleton.to_local(world_aim) - shoulder.origin
	if aim.length_squared() < 0.0001:
		return
	var correction := Quaternion(reference, aim.normalized())
	var angle := correction.get_angle()
	if angle < 0.0001:
		return
	var rotation := Quaternion.IDENTITY.slerp(correction, weight * minf(1.0, max_angle / angle))
	_skeleton.set_bone_global_pose(_melee_shoulder, Transform3D(Basis(rotation) * shoulder.basis, shoulder.origin))


func pose_chieftain_weapon(world_axis: Vector3, weight: float) -> void:
	if weight <= 0.0 or not measure_melee_weapon():
		return
	var shoulder := _skeleton.get_bone_global_pose(_melee_shoulder)
	var hand := _skeleton.get_bone_global_pose(_melee_hand)
	var shaft := (hand.basis * (_melee_shaft[1] - _melee_shaft[0])).normalized()
	var aim := (_skeleton.global_basis.inverse() * world_axis).normalized()
	if shaft.dot(aim) < 0.0:
		aim = -aim
	var correction := Quaternion(shaft, aim)
	var rotation := Quaternion.IDENTITY.slerp(correction, weight)
	_skeleton.set_bone_global_pose(_melee_shoulder, Transform3D(Basis(rotation) * shoulder.basis, shoulder.origin))


func melee_zone_aim(bone_name: String) -> Vector3:
	_flush_deferred_pose()
	var bone := _skeleton.find_bone(bone_name)
	if bone < 0:
		return global_position + Vector3.UP
	var volume: Array = PROJECTILE_ZONE_VOLUMES[bone_name.get_slice(".", 0)]
	return _skeleton.to_global(_skeleton.get_bone_global_pose(bone) * (Vector3.UP * float(volume[1])))


func enable_wound_visuals() -> void:
	if wound_visuals == null and _skeleton != null:
		wound_visuals = WoundVisuals.new()
		wound_visuals.bind(self, _skeleton)


func paint_wound(damage_type: int, zone: int, contact: Dictionary, direction: Vector3, ratio: float, now: float) -> Vector3:
	enable_wound_visuals()
	var bone_name: String = ["Head", "Chest", "UpperArm.R", "UpperLeg.R"][zone]
	var bone: int = int(contact.get("bone", _skeleton.find_bone(bone_name)))
	var point: Vector3 = contact.get("point", Vector3.INF)
	if not point.is_finite():
		point = melee_zone_aim(bone_name) - direction * (0.15 if zone == GameData.HitZone.TORSO else 0.08)
	elif bone >= 0:
		var joint := _skeleton.to_global(_skeleton.get_bone_global_pose(bone).origin)
		point = point.lerp(joint, 0.10)
	if wound_visuals != null:
		wound_visuals.add_hit(point, direction, bone, damage_type, ratio, now)
	return point


func riding_hip_height() -> float:
	var hips := _skeleton.find_bone("Hips") if _skeleton != null else -1
	if hips < 0:
		return 0.0
	return _skeleton.get_bone_global_rest(hips).origin.y * _base_scale.y


func setup(mesh_factory: Node, faction_color: Color, spear_template: Node3D) -> bool:
	if spear_template == null or not ResourceLoader.exists(MODEL_PATH, "PackedScene"):
		return false
	var scene := load(MODEL_PATH) as PackedScene
	if scene == null:
		return false
	var model := scene.instantiate()
	add_child(model)
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if skeletons.is_empty() or players.is_empty():
		return false
	var skeleton := skeletons[0] as Skeleton3D
	_skeleton = skeleton
	_animation = players[0] as AnimationPlayer
	for child in skeleton.get_children():
		if child is MeshInstance3D:
			var sm := child as MeshInstance3D
			if sm.skin != null and sm.skeleton.is_empty():
				sm.skeleton = NodePath("..")
	var hand_idx := skeleton.find_bone("Hand.R")
	if hand_idx < 0 or not _animation.has_animation("Idle") or not _animation.has_animation("Walk"):
		return false

	var hand := BoneAttachment3D.new()
	hand.name = "TrialWeaponHand"
	hand.bone_name = "Hand.R"
	skeleton.add_child(hand)
	var spear := spear_template.duplicate() as Node3D
	spear.name = "TrialSpear"
	hand.add_child(spear)
	spear.position = Vector3(0.0, 0.057, 0.0)
	var hand_rest := skeleton.get_bone_global_rest(hand_idx)
	var carry_direction := hand_rest.basis.inverse() * Vector3(0.0, 0.96, -0.28)
	spear.quaternion = Quaternion(Vector3.BACK, carry_direction.normalized())
	spear.show()

	_body_materials = apply_materials(mesh_factory, model, faction_color)
	if _body_materials.is_empty():
		return false
	_capture_base_emissions()

	_animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	return true


func _capture_base_emissions() -> void:
	_base_emissions.clear()
	for material in _body_materials:
		var col_v: Variant = material.get_shader_parameter("emission_color")
		var energy_v: Variant = material.get_shader_parameter("emission_energy")
		var col: Color = col_v if col_v is Color else Color(0.0, 0.0, 0.0, 1.0)
		var energy: float = float(energy_v) if energy_v != null else 0.0
		_base_emissions.append({"color": col, "energy": energy})


## Fraction of the current attack clip at its authored strike, matching the NPC strike references.
func attack_strike_phase() -> float:
	return float(ATTACK_STRIKE_PHASES.get(_attack_clip, 0.5))


func restart_clip(clip_name: StringName) -> void:
	_pending_restart_clip = _attack_clip if clip_name == &"Attack" else clip_name
	_oneshot_elapsed = 0.0


func set_hit_flash(hit_flash: float) -> void:
	var clamped := maxf(0.0, hit_flash)
	if clamped <= 0.0 and _last_hit_flash == 0.0:
		return
	if is_equal_approx(_last_hit_flash, clamped):
		return
	_last_hit_flash = clamped
	for i in range(_body_materials.size()):
		var material: ShaderMaterial = _body_materials[i]
		if clamped > 0.0:
			material.set_shader_parameter("emission_color", Color(1.0, 0.25, 0.2))
			material.set_shader_parameter("emission_energy", clamped * 1.4)
		else:
			var base_col := Color(0.0, 0.0, 0.0, 1.0)
			var base_energy := 0.0
			if i < _base_emissions.size():
				var entry: Dictionary = _base_emissions[i]
				base_col = entry["color"]
				base_energy = float(entry["energy"])
			material.set_shader_parameter("emission_color", base_col)
			material.set_shader_parameter("emission_energy", base_energy)


func set_hand_mounts_visible(vis: bool) -> void:
	for slot_name in ["Weapon", "Offhand", "TrialWeaponHand"]:
		var slot := find_child(slot_name, true, false) as Node3D
		if slot != null:
			slot.visible = vis


func _ga_or(ga_clip: StringName, fallback: StringName) -> StringName:
	if _animation != null and _animation.has_animation(ga_clip):
		return ga_clip
	return fallback


func has_ga_clip(clip_name: StringName) -> bool:
	return _animation != null and _animation.has_animation(clip_name)


func _resolve_clip(anim_state: String) -> StringName:
	if anim_state == "IDLE":
		return _idle_clip
	if anim_state.begins_with("cave/"):
		var cave_clip := StringName(anim_state)
		if not _animation.has_animation(cave_clip):
			var clip_name := anim_state.trim_prefix("cave/")
			var clip := load("res://assets/models/cave/clips/%s.res" % clip_name) as Animation
			if clip == null:
				return _idle_clip
			var library := _animation.get_animation_library(&"cave") if _animation.has_animation_library(&"cave") else null
			if library == null:
				library = AnimationLibrary.new()
				_animation.add_animation_library(&"cave", library)
			library.add_animation(StringName(clip_name), clip)
		return cave_clip
	if VILLAGE_CLIPS.has(anim_state):
		var village_clip := StringName("village/" + str(VILLAGE_CLIPS[anim_state]))
		if _animation != null and _animation.has_animation(village_clip):
			return village_clip
	match anim_state:
		"WALK", "KITE":
			return _walk_clip
		"TOOL_SWING":
			return &"Work"
		"WORK_CHOP":
			return _ga_or(&"ga/Work_Woodchop", &"Work")
		"WORK_MINE":
			return _ga_or(&"ga/Work_Mine", &"Work")
		"WORK_FARM":
			return _ga_or(&"ga/Work_Hoe", &"Work")
		"WORK_FORAGE", "WORK_FORAGE_SQUAT":
			return _ga_or(&"ga/Work_Harvest", &"Work")
		"WORK_FISH":
			return _ga_or(&"ga/Work_Fish", &"Work")
		"WORK_CRAFT":
			return _ga_or(&"ga/Work_Craft", &"Work")
		"WORK_BUILD":
			return _ga_or(&"ga/Work_Build", &"Work")
		"CARRY_HEAVY":
			return _ga_or(&"ga/Work_Carry", _walk_clip)
		"RELAX_SIT", "RELAX_LOUNGE":
			return _ga_or(&"ga/Relax_SitFire", _idle_clip)
		"RELAX_SLEEP":
			return _ga_or(&"ga/Relax_Sleep", _idle_clip)
		"CARRIED_SIT":
			return _ga_or(&"ga/Relax_SitFire", _idle_clip)
		"RELAX_EAT":
			return _ga_or(&"ga/Relax_Eat", _idle_clip)
		"RELAX_TALK", "RELAX_LISTEN", "RELAX_GESTURE":
			return _ga_or(&"ga/Relax_Chat", _idle_clip)
		"RELAX_STRETCH", "RELAX_LEAN":
			return _ga_or(&"ga/Relax_Stretch", _idle_clip)
		"STALK_CROUCH":
			return _ga_or(&"ga/Stealth_CrouchIdle", _idle_clip)
		"STALK_CROUCH_WALK":
			return _ga_or(&"ga/Stealth_CrouchWalk", _walk_clip)
		"GUARD_BREAK":
			return _ga_or(&"ga/Combat_GuardBreak", &"Hit")
		"STUNNED":
			return _ga_or(&"ga/Combat_Stunned", &"Hit")
		"STRAFE_L":
			return _ga_or(&"ga/Combat_StrafeL", _walk_clip)
		"STRAFE_R":
			return _ga_or(&"ga/Combat_StrafeR", _walk_clip)
		"BOW_DRAW":
			return _ga_or(&"ga/Combat_BowDraw", _attack_clip)
		"JAVELIN_AIM", ChieftainCombat.JAVELIN_CAST:
			return _ga_or(&"v2/RangedThrow", _ga_or(&"ga/Combat_JavelinThrow", _attack_clip))
		"RUN":
			return _ga_or(&"v2/Run", _walk_clip)
		"HEAVY_CLEAVE_2H":
			return _ga_or(&"v2/HeavyCleave", _attack_clip)
		"HEAVY_CLEAVE_1H":
			return _ga_or(&"v2/HeavyCleave1H", _attack_clip)
		"BLOCK_PARRY":
			return _ga_or(&"v2/BlockParry", &"GuardIdle" if _animation != null and _animation.has_animation(&"GuardIdle") else _idle_clip)
		"WAR_CRY":
			return _ga_or(&"v2/Emote_WarCry", _idle_clip)
		"SLING_SPIN":
			return _ga_or(&"ga/Combat_SlingSpin", _idle_clip)
		"SLING_THROW":
			return _ga_or(&"ga/Combat_SlingRelease", _attack_clip)
		"SPEAR_THRUST", "DUAL_SLASH", "BOW_SHOT", "HEAVY_SMASH", "JAVELIN_THROW", "LEADER_CLEAVE", "SHAMAN_CAST", "UNARMED_PUNCH":
			return _attack_clip
		"WOUNDED":
			return &"Wounded"
		"NPC_GUARD":
			if _animation != null and _animation.has_animation(&"ga/Combat_Block"):
				return &"ga/Combat_Block"
			if _animation != null and _animation.has_animation(&"GuardIdle"):
				return &"GuardIdle"
			return _idle_clip
	if anim_state.begins_with("WORK_"):
		return &"Work"
	if anim_state.begins_with("DAMAGE_"):
		return &"Hit"
	if anim_state.begins_with("DEATH_"):
		return &"Death"
	return _idle_clip


func _is_oneshot_clip(clip: StringName) -> bool:
	if String(clip).begins_with("cave/"):
		return _animation.get_animation(clip).loop_mode == Animation.LOOP_NONE
	return clip == _attack_clip or clip == &"Hit" or clip == &"Death" \
		or clip == &"ga/Combat_GuardBreak" or clip == &"ga/Combat_BowDraw" \
		or clip == &"ga/Combat_JavelinThrow" or clip == &"ga/Combat_SlingRelease" \
		or clip in [&"v2/RangedThrow", &"v2/HeavyCleave", &"v2/HeavyCleave1H", &"v2/BlockParry", &"v2/Emote_WarCry"] \
		or clip in [&"village/emote_cheer", &"village/death_fall_back", &"village/death_fall_forward",
			&"village/Roll", &"village/Jump", &"village/DoubleJump", &"village/AirAttack",
			&"village/set_bundle_down", &"village/pick_up_bundle", &"village/lie_down"]


func update_action(anim_state: String, speed: float, delta: float, jitter_enabled: bool, hit_flash: float = 0.0,
		npc_id: int = -1, allow_half_rate: bool = false) -> void:
	last_update_deferred = false
	if wound_visuals != null and wound_visuals.count > 0:
		if npc_id < 0 or ((Engine.get_physics_frames() + npc_id) & 15) == 0:
			var gs := get_node_or_null("/root/GameState")
			if gs != null:
				wound_visuals.expire(float(gs.get("wound_visual_time")))
	if _jitter_enabled != jitter_enabled:
		_jitter_enabled = jitter_enabled
		for material in _body_materials:
			material.set_shader_parameter("enable_jitter", jitter_enabled)
	if hit_flash > 0.0 or _last_hit_flash != 0.0:
		set_hit_flash(hit_flash)
	if _animation == null:
		return

	var target_clip := _resolve_clip(anim_state)
	if target_clip != _current_clip and not _animation.has_animation(target_clip):
		target_clip = _idle_clip

	var is_oneshot := _is_oneshot_clip(target_clip)
	var need_start := (_current_clip != target_clip) or (_pending_restart_clip == target_clip)
	if need_start:
		# Finish the outgoing clip before its pose contributes to a blend.
		if _deferred_pose_time > 0.0:
			_advance_loop_pose(0.0, 1.0)
		_current_clip = target_clip
		if _pending_restart_clip == target_clip:
			_pending_restart_clip = &""
		_oneshot_elapsed = 0.0
		_deferred_oneshot_time = 0.0
		_oneshot_held = false
		if is_oneshot:
			_loop_blend_remaining = 0.0
			# Keep the outgoing draw or spin alive through the release blend.
			var blend_shot := anim_state in ["BOW_DRAW", "BOW_SHOT", "SLING_THROW", "JAVELIN_AIM", "JAVELIN_THROW"] and _animation.is_playing() and _animation.current_animation != target_clip
			if not blend_shot:
				_animation.stop(true)
			if reset_before_advance and _skeleton != null:
				_skeleton.reset_bone_poses()
			_animation.play(target_clip, 0.10 if blend_shot else 0.06)
			if not blend_shot:
				_animation.seek(0.0, true)

	var dt := maxf(0.0, delta)
	if is_oneshot:
		var clip_res: Animation = _animation.get_animation(target_clip)
		var clip_len := clip_res.length if clip_res != null else 0.5
		if anim_state == ChieftainCombat.JAVELIN_CAST:
			dt *= clip_len / ChieftainCombat.JAVELIN_CAST_SECONDS
		elif timed_attack_phase >= 0.0 and target_clip == &"village/AirAttack":
			dt = maxf(0.0, clip_len * timed_attack_phase - _oneshot_elapsed)
		elif timed_attack_phase >= 0.0 and target_clip == _attack_clip:
			var timed := clip_len * ChieftainCombat.clip_phase(timed_attack_phase, attack_strike_phase())
			dt = maxf(0.0, timed - _oneshot_elapsed)
		var hold_pos := maxf(0.0, clip_len - 0.001)
		_oneshot_elapsed = minf(_oneshot_elapsed + dt, hold_pos)
		if _oneshot_elapsed >= hold_pos:
			_deferred_oneshot_time = 0.0
			if _animation.current_animation != target_clip:
				_animation.play(target_clip, 0.0)
				_oneshot_held = false
			if not _oneshot_held:
				_animation.speed_scale = 0.0
				if reset_before_advance and _skeleton != null:
					_skeleton.reset_bone_poses()
				_animation.seek(hold_pos, true)
				_oneshot_held = true
			elif reset_before_advance:
				last_update_deferred = true
		else:
			_oneshot_held = false
			if not need_start and allow_half_rate and npc_id >= 0 and dt > 0.0 \
					and ((Engine.get_physics_frames() + npc_id) & 1) != 0 \
					and _animation.current_animation == target_clip:
				_deferred_oneshot_time += dt
				last_update_deferred = true
				return
			_animation.speed_scale = 1.0
			if reset_before_advance and _skeleton != null:
				_skeleton.reset_bone_poses()
			if _animation.current_animation != target_clip:
				_animation.play(target_clip, 0.0)
				_animation.seek(_oneshot_elapsed, true)
				_deferred_oneshot_time = 0.0
			else:
				_animation.advance(dt + _deferred_oneshot_time)
				_deferred_oneshot_time = 0.0
	else:
		var pose_speed := clampf(speed / 4.3, 0.45, 1.85) if (target_clip == _walk_clip or target_clip in [&"village/elder_walk", &"village/child_run", &"village/carry_child", &"village/carry_bundle"] or target_clip == &"ga/Work_Carry" or target_clip == &"ga/Stealth_CrouchWalk") else 1.0
		var is_loop_deferrable := anim_state in ["IDLE", "WALK", "ELDER_IDLE", "ELDER_WALK", "CHILD_RUN", "KITE", "NPC_GUARD", "WOUNDED", "CARRY_HEAVY", "CARRY_IDLE", "STUNNED", "STALK_CROUCH", "STALK_CROUCH_WALK"] or anim_state.begins_with("WORK_") or anim_state.begins_with("RELAX_")
		if need_start or _animation.current_animation != target_clip:
			_loop_blend_remaining = LOOP_BLEND_DURATION if _animation.is_playing() else 0.0
			if reset_before_advance and _skeleton != null:
				_skeleton.reset_bone_poses()
			_animation.play(target_clip, LOOP_BLEND_DURATION)
		elif _loop_blend_remaining <= 0.0 and npc_id >= 0 and is_loop_deferrable and dt > 0.0:
			var frame := Engine.get_physics_frames()
			if allow_half_rate:
				var stationary_loop := anim_state == "IDLE" or anim_state == "NPC_GUARD" or anim_state == "WOUNDED"
				var defer := (((frame + npc_id) & 3) != 0) if stationary_loop else (((frame + npc_id) & 1) != 0)
				if defer:
					_deferred_pose_time += dt
					_deferred_clip_time += dt * pose_speed
					last_update_deferred = true
					return
			elif _outside_distant_pose_view():
				if frame % DISTANT_POSE_TICKS != npc_id % DISTANT_POSE_TICKS:
					_deferred_pose_time += dt
					_deferred_clip_time += dt * pose_speed
					last_update_deferred = true
					return
		_advance_loop_pose(dt, pose_speed)


func _outside_distant_pose_view() -> bool:
	var frame := Engine.get_physics_frames()
	if _cam_frame != frame:
		_cam_frame = frame
		var viewport := get_viewport()
		_cached_cam = viewport.get_camera_3d()
		_cached_rect = viewport.get_visible_rect().grow(POSE_VIEWPORT_MARGIN)
	if _cached_cam == null or not is_instance_valid(_cached_cam):
		return false
	var center := global_position + Vector3.UP
	if _cached_cam.global_position.distance_squared_to(center) < DISTANT_POSE_DISTANCE_SQUARED:
		return false
	return _cached_cam.is_position_behind(center) or not _cached_rect.has_point(_cached_cam.unproject_position(center))


func _advance_loop_pose(delta: float, pose_speed: float) -> void:
	if _deferred_pose_time > 0.0:
		# Preserve clip time across variable walking speeds and keep real time for blends.
		var elapsed := delta + _deferred_pose_time
		pose_speed = (delta * pose_speed + _deferred_clip_time) / elapsed
		delta = elapsed
		_deferred_pose_time = 0.0
		_deferred_clip_time = 0.0
	# AnimationPlayer weights the incoming and outgoing clips on each advance.
	if _loop_blend_remaining > 0.0:
		_loop_blend_remaining = maxf(0.0, _loop_blend_remaining - delta * pose_speed)
	_animation.speed_scale = pose_speed
	if reset_before_advance and _skeleton != null:
		_skeleton.reset_bone_poses()
	_animation.advance(delta)


func update_locomotion(speed: float, delta: float, jitter_enabled: bool) -> void:
	update_action("WALK" if speed > 0.25 else "IDLE", speed, delta, jitter_enabled, 0.0)


static func _resolve_texture_kind(mat_name: String) -> String:
	var key := mat_name.to_lower()
	if "skin" in key:
		return "skin"
	if "bone" in key or "ivory" in key or "horn" in key:
		return "bone"
	if "wood" in key or "reed" in key or "straw" in key or "bark" in key or "oak" in key:
		return "wood"
	if "flint" in key or "stone" in key or "edge" in key or "slate" in key or "obsidian" in key:
		return "stone"
	if "hair" in key or "auburn" in key:
		return "wood"
	if "cloth" in key or "trim" in key or "leather" in key or "hide" in key or "fur" in key:
		return "hide"
	return "hide"


static func _make_skinned_shader_material(mesh_factory: Node, source: StandardMaterial3D, faction_color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	var mat_name: String = source.resource_name
	var is_trim := mat_name == "FactionTrim" or mat_name == "Mat_Trim"
	var tint := faction_color if is_trim else source.albedo_color
	var tex: Texture2D = source.albedo_texture
	if tex == null:
		tex = mesh_factory.get_gritty_texture(_resolve_texture_kind(mat_name))
	material.set_shader_parameter("base_color", tint)
	material.set_shader_parameter("roughness", source.roughness)
	material.set_shader_parameter("albedo_texture", tex)
	material.set_shader_parameter("snap_resolution", DEFAULT_SNAP_RESOLUTION)
	material.set_shader_parameter("jitter_intensity", DEFAULT_JITTER_INTENSITY)
	material.set_shader_parameter("enable_jitter", true)
	if source.emission_enabled and source.emission_energy_multiplier > 0.0:
		material.set_shader_parameter("emission_color", source.emission)
		material.set_shader_parameter("emission_energy", source.emission_energy_multiplier)
	return material


static func apply_materials(mesh_factory: Node, model: Node, faction_color: Color) -> Array[ShaderMaterial]:
	var materials: Array[ShaderMaterial] = []
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		if instance.mesh == null:
			continue
		if instance.material_override is StandardMaterial3D:
			var override_mat := _make_skinned_shader_material(mesh_factory, instance.material_override as StandardMaterial3D, faction_color)
			instance.material_override = override_mat
			materials.append(override_mat)
			continue
		for surface in range(instance.mesh.get_surface_count()):
			var imported := instance.get_surface_override_material(surface) as StandardMaterial3D
			if imported == null:
				imported = instance.mesh.surface_get_material(surface) as StandardMaterial3D
			if imported == null:
				continue
			var material := _make_skinned_shader_material(mesh_factory, imported, faction_color)
			var arrays := instance.mesh.surface_get_arrays(surface)
			var vcol: Variant = arrays[Mesh.ARRAY_COLOR] if arrays.size() > Mesh.ARRAY_COLOR else null
			if vcol != null and not (vcol as PackedColorArray).is_empty():
				material.set_shader_parameter("use_vertex_color", true)
			instance.set_surface_override_material(surface, material)
			materials.append(material)
	return materials


## palette maps source material names to sRGB colours (the tribal uniform, a unit's skin tone and hair tint) and can
## carry a face preset under UnitLook.PAINT_KEY; palette_key names it in the cache.
static func merge_and_apply_materials(mesh_factory: Node, model: Node, faction_color: Color,
		preserve_stone_tier: bool = false, bake_rest_custom0: bool = false,
		palette: Dictionary = {}, palette_key: String = "") -> Array[ShaderMaterial]:
	var materials: Array[ShaderMaterial] = []
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		if instance.mesh == null:
			continue
		if instance.material_override is StandardMaterial3D:
			var override_mat := _make_skinned_shader_material(mesh_factory, instance.material_override as StandardMaterial3D, faction_color)
			instance.material_override = override_mat
			materials.append(override_mat)
			continue
		var source := instance.mesh
		var has_trim := false
		for s in range(source.get_surface_count()):
			var smat := instance.get_surface_override_material(s) as StandardMaterial3D
			if smat == null:
				smat = source.surface_get_material(s) as StandardMaterial3D
			if smat != null and (smat.resource_name == "FactionTrim" or smat.resource_name == "Mat_Trim"):
				has_trim = true
				break
		var trim_key := faction_color.to_html(false) if has_trim else "none"
		var stable_source := str(source.get_meta("fit_source_cache_key", source.resource_path))
		var src_id := stable_source if not stable_source.is_empty() else str(source.get_instance_id())
		var cache_key := "%s|%s|%d|%d|%s" % [src_id, trim_key, int(preserve_stone_tier), int(bake_rest_custom0),
			palette_key if not palette.is_empty() else ""]
		var cached: Variant = _merged_mesh_cache.get(cache_key)
		if cached == null:
			cached = _merged_mesh_for_color(_cached_geometry(instance, source, preserve_stone_tier, bake_rest_custom0),
				faction_color, palette)
			if not stable_source.is_empty():
				_merged_mesh_cache[cache_key] = cached
		var merged_data: Dictionary = cached
		var merged_mesh: ArrayMesh = merged_data["mesh"]
		var specs: Array = merged_data["specs"]
		if merged_mesh.get_surface_count() == 0:
			continue
		instance.mesh = merged_mesh
		for s_idx in range(specs.size()):
			var spec: Dictionary = specs[s_idx]
			var mat := ShaderMaterial.new()
			mat.shader = SHADER
			mat.set_shader_parameter("base_color", spec["base_color"])
			mat.set_shader_parameter("roughness", spec["roughness"])
			mat.set_shader_parameter("albedo_texture", mesh_factory.get_gritty_texture(spec["tex_kind"]))
			mat.set_shader_parameter("snap_resolution", DEFAULT_SNAP_RESOLUTION)
			mat.set_shader_parameter("jitter_intensity", DEFAULT_JITTER_INTENSITY)
			mat.set_shader_parameter("enable_jitter", true)
			mat.set_shader_parameter("use_vertex_color", spec["use_vertex_color"])
			if float(spec["emission_energy"]) > 0.0:
				mat.set_shader_parameter("emission_color", spec["emission_color"])
				mat.set_shader_parameter("emission_energy", float(spec["emission_energy"]))
			if spec["wound_body"]:
				mat.set_meta("merged_wound_surface", true)
			if bool(spec.get("is_stone", false)):
				mat.set_meta("stone_tier_surface", true)
			if bool(spec.get("has_faction_trim", false)):
				mat.set_meta("has_faction_trim", true)
				mat.set_meta("faction_tint", spec.get("faction_tint", faction_color))
			instance.set_surface_override_material(s_idx, mat)
			materials.append(mat)
	return materials


static func _cached_geometry(instance: MeshInstance3D, source: Mesh,
		preserve_stone_tier: bool, bake_rest_custom0: bool) -> Array:
	var path := str(source.get_meta("fit_source_cache_key", source.resource_path))
	if path.is_empty():
		return _merged_geometry(instance, source, preserve_stone_tier, bake_rest_custom0)
	var geo_key := "%s|%d|%d" % [path, int(preserve_stone_tier), int(bake_rest_custom0)]
	if not _merged_geometry_cache.has(geo_key):
		_merged_geometry_cache[geo_key] = _merged_geometry(instance, source, preserve_stone_tier, bake_rest_custom0)
	return _merged_geometry_cache[geo_key]


static func _merged_geometry(instance: MeshInstance3D, source: Mesh,
		preserve_stone_tier: bool, bake_rest_custom0: bool) -> Array:
	var body_indices: Array[int] = []
	var stone_indices: Array[int] = []
	var emissive_indices: Array[int] = []
	var src_mats: Dictionary = {}
	for s in range(source.get_surface_count()):
		var smat := instance.get_surface_override_material(s) as StandardMaterial3D
		if smat == null:
			smat = source.surface_get_material(s) as StandardMaterial3D
		if smat == null:
			continue
		src_mats[s] = smat
		if smat.emission_enabled and smat.emission_energy_multiplier > 0.0:
			emissive_indices.append(s)
		elif preserve_stone_tier and _resolve_texture_kind(smat.resource_name) == "stone":
			stone_indices.append(s)
		else:
			body_indices.append(s)

	var buckets: Array = []
	if not body_indices.is_empty():
		var first_mat: StandardMaterial3D = src_mats[body_indices[0]]
		buckets.append(_collect_merged_bucket(source, body_indices, src_mats, bake_rest_custom0, false, first_mat))
	if not stone_indices.is_empty():
		var stone_placeholder := StandardMaterial3D.new()
		stone_placeholder.resource_name = "stone"
		buckets.append(_collect_merged_bucket(source, stone_indices, src_mats, bake_rest_custom0, true, stone_placeholder))
	for s in emissive_indices:
		var em_mat: StandardMaterial3D = src_mats[s]
		var single: Array[int] = [s]
		buckets.append(_collect_merged_bucket(source, single, src_mats, bake_rest_custom0, false, em_mat, true))
	return buckets


## Builds the merged mesh and material specs for one faction colour from cached geometry.
static func _merged_mesh_for_color(geometry: Array, faction_color: Color, palette: Dictionary = {}) -> Dictionary:
	var merged := ArrayMesh.new()
	var specs: Array = []
	var painted := 0
	for geo: Dictionary in geometry:
		var is_emissive: bool = geo["is_emissive"]
		var is_stone: bool = geo["is_stone"]
		var first_tint: Color = faction_color if bool(geo["first_is_trim"]) else geo["first_albedo"]
		var arrays: Array = geo["arrays"]
		if not is_emissive:
			arrays = arrays.duplicate()
			arrays[Mesh.ARRAY_COLOR] = _merged_colors(geo, faction_color, first_tint.srgb_to_linear(), palette)
			if not is_stone and palette.has(UnitLook.PAINT_KEY):
				painted += UnitLook.paint_face(arrays, geo, palette[UnitLook.PAINT_KEY])
		var surf_idx := merged.get_surface_count()
		merged.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, int(geo["flags"]))
		merged.surface_set_material(surf_idx, geo["surface_mat"])
		specs.append({
			"use_vertex_color": not is_emissive,
			"base_color": first_tint if (is_stone or is_emissive) else Color.WHITE,
			"roughness": geo["roughness"],
			"tex_kind": geo["tex_kind"],
			"emission_color": geo["emission_color"],
			"emission_energy": geo["emission_energy"],
			"wound_body": geo["wound_body"],
			"is_stone": is_stone,
			"has_faction_trim": geo["has_faction_trim"],
			"faction_tint": faction_color,
		})
	# Verifiers and the review read how many face triangles a preset painted.
	merged.set_meta("face_paint_triangles", painted)
	return {"mesh": merged, "specs": specs}


static func _range_tint(r: Array, faction_color: Color, palette: Dictionary) -> Color:
	if bool(r[1]):
		return faction_color
	return palette.get(r[4], r[2]) if r.size() > 4 and not palette.is_empty() else r[2]


static func _merged_colors(geo: Dictionary, faction_color: Color, first_lin: Color,
		palette: Dictionary = {}) -> PackedColorArray:
	var colors := PackedColorArray()
	var is_stone: bool = geo["is_stone"]
	var has_src: bool = bool(geo.get("has_source_colors", false))
	var src_cols: PackedColorArray = geo.get("source_colors", PackedColorArray())
	if has_src and not src_cols.is_empty():
		var cursor := 0
		for r: Array in geo["ranges"]:
			var vc: int = int(r[0])
			var tint: Color = _range_tint(r, faction_color, palette)
			var lin: Color = tint.srgb_to_linear()
			if is_stone:
				lin = Color(
					lin.r / first_lin.r if first_lin.r > 0.0001 else 1.0,
					lin.g / first_lin.g if first_lin.g > 0.0001 else 1.0,
					lin.b / first_lin.b if first_lin.b > 0.0001 else 1.0,
					1.0
				)
			var resp_a := float(r[3])
			for k in range(vc):
				var sc := src_cols[cursor + k]
				colors.append(Color(lin.r * sc.r, lin.g * sc.g, lin.b * sc.b, resp_a))
			cursor += vc
		return colors
	var segment := PackedColorArray()
	for r: Array in geo["ranges"]:
		var tint: Color = _range_tint(r, faction_color, palette)
		var lin: Color = tint.srgb_to_linear()
		if is_stone:
			lin = Color(
				lin.r / first_lin.r if first_lin.r > 0.0001 else 1.0,
				lin.g / first_lin.g if first_lin.g > 0.0001 else 1.0,
				lin.b / first_lin.b if first_lin.b > 0.0001 else 1.0,
				1.0
			)
		segment.resize(int(r[0]))
		segment.fill(Color(lin.r, lin.g, lin.b, float(r[3])))
		colors.append_array(segment)
	return colors


## Gathers one merged surface's geometry. Vertex colours depend on the faction colour and are built later.
static func _collect_merged_bucket(source: Mesh, bucket: Array[int], src_mats: Dictionary,
		bake_rest_custom0: bool, is_stone_bucket: bool,
		surface_mat: StandardMaterial3D, is_emissive: bool = false) -> Dictionary:
	var has_bones := false
	var use_8_weights := false
	var has_woundable := false
	# Each read waits for the GPU, so it is made once per surface.
	var surface_arrays := {}
	for s in bucket:
		var arrays := source.surface_get_arrays(s)
		surface_arrays[s] = arrays
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var b: Variant = arrays[Mesh.ARRAY_BONES]
		if b != null and not (b as PackedInt32Array).is_empty():
			has_bones = true
			if (b as PackedInt32Array).size() == v.size() * 8:
				use_8_weights = true
		if bake_rest_custom0 and not is_emissive and WoundVisuals._surface_response(src_mats[s]) >= 0:
			has_woundable = true

	var first_src_mat: StandardMaterial3D = src_mats[bucket[0]]
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var custom0 := PackedFloat32Array()
	var source_colors := PackedColorArray()
	var has_source_colors := false
	var ranges: Array = []
	var has_faction_trim := false

	for s in bucket:
		var smat: StandardMaterial3D = src_mats[s]
		var arrays: Array = surface_arrays[s]
		var sv: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var vc := sv.size()
		var base_v := verts.size()
		verts.append_array(sv)

		var sn: Variant = arrays[Mesh.ARRAY_NORMAL]
		if sn != null and (sn as PackedVector3Array).size() == vc:
			normals.append_array(sn as PackedVector3Array)
		else:
			for _k in range(vc):
				normals.append(Vector3.UP)

		var suv: Variant = arrays[Mesh.ARRAY_TEX_UV]
		if suv != null and (suv as PackedVector2Array).size() == vc:
			uvs.append_array(suv as PackedVector2Array)
		else:
			for _k in range(vc):
				uvs.append(Vector2.ZERO)

		var is_trim := smat.resource_name == "FactionTrim" or smat.resource_name == "Mat_Trim"
		if is_trim:
			has_faction_trim = true
		var resp: int = WoundVisuals._surface_response(smat) if (bake_rest_custom0 and not is_emissive) else -1
		ranges.append([vc, is_trim, smat.albedo_color, float(resp + 1) * 0.25, smat.resource_name])

		var sc_var: Variant = arrays[Mesh.ARRAY_COLOR] if arrays.size() > Mesh.ARRAY_COLOR else null
		if sc_var != null and (sc_var as PackedColorArray).size() == vc:
			has_source_colors = true
			source_colors.append_array(sc_var as PackedColorArray)
		else:
			var white_cols := PackedColorArray()
			white_cols.resize(vc)
			white_cols.fill(Color.WHITE)
			source_colors.append_array(white_cols)

		if bake_rest_custom0:
			# Rest positions are the vertex positions laid out as consecutive floats.
			custom0.append_array(sv.to_byte_array().to_float32_array())

		if has_bones:
			var stride := 8 if use_8_weights else 4
			var sb: Variant = arrays[Mesh.ARRAY_BONES]
			var sw: Variant = arrays[Mesh.ARRAY_WEIGHTS]
			if sb != null and sw != null:
				var sb_arr: PackedInt32Array = sb
				var sw_arr: PackedFloat32Array = sw
				var src_stride := sb_arr.size() / maxi(vc, 1)
				if src_stride == stride:
					bones.append_array(sb_arr)
					weights.append_array(sw_arr)
				else:
					for k in range(vc):
						for j in range(stride):
							bones.append(sb_arr[k * src_stride + j] if j < src_stride else 0)
							weights.append(sw_arr[k * src_stride + j] if j < src_stride else 0.0)
			else:
				for _k in range(vc * stride):
					bones.append(0)
					weights.append(0.0)

		var si: Variant = arrays[Mesh.ARRAY_INDEX]
		if si != null and not (si as PackedInt32Array).is_empty():
			var si_arr: PackedInt32Array = si
			if base_v == 0:
				indices.append_array(si_arr)
			else:
				var i_base := indices.size()
				indices.resize(i_base + si_arr.size())
				for k in range(si_arr.size()):
					indices[i_base + k] = base_v + si_arr[k]
		else:
			var i_base := indices.size()
			indices.resize(i_base + vc)
			for k in range(vc):
				indices[i_base + k] = base_v + k

	var out_arrays := []
	out_arrays.resize(Mesh.ARRAY_MAX)
	out_arrays[Mesh.ARRAY_VERTEX] = verts
	out_arrays[Mesh.ARRAY_NORMAL] = normals
	out_arrays[Mesh.ARRAY_TEX_UV] = uvs
	out_arrays[Mesh.ARRAY_INDEX] = indices
	if has_bones:
		out_arrays[Mesh.ARRAY_BONES] = bones
		out_arrays[Mesh.ARRAY_WEIGHTS] = weights
	var flags := 0
	if bake_rest_custom0:
		out_arrays[Mesh.ARRAY_CUSTOM0] = custom0
		flags |= Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if use_8_weights:
		flags |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS

	return {
		"arrays": out_arrays,
		"flags": flags,
		"surface_mat": surface_mat,
		"ranges": ranges,
		"is_emissive": is_emissive,
		"is_stone": is_stone_bucket,
		"first_is_trim": first_src_mat.resource_name == "FactionTrim" or first_src_mat.resource_name == "Mat_Trim",
		"first_albedo": first_src_mat.albedo_color,
		"roughness": first_src_mat.roughness,
		"tex_kind": "skin" if has_woundable else ("stone" if is_stone_bucket else _resolve_texture_kind(first_src_mat.resource_name)),
		"emission_color": first_src_mat.emission if is_emissive else Color.BLACK,
		"emission_energy": first_src_mat.emission_energy_multiplier if is_emissive else 0.0,
		"wound_body": has_woundable,
		"has_faction_trim": has_faction_trim,
		"source_colors": source_colors,
		"has_source_colors": has_source_colors,
	}
