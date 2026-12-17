extends RefCounted
## K1c Tier B procedural hit reaction: a lightweight damped rotational spring applied to the struck bone
## and its parent, settling cleanly to zero in 0.35-0.55 s for non-Tier-A humans within 25 m.

const MIN_DURATION := 0.36
const MAX_DURATION := 0.54
const MAX_ANGLE_RAD := 0.48
const PARENT_SHARE := 0.55
const SPRING_OMEGA := 20.0
const SPRING_DAMP := 13.5

const ZONE_DEFAULT_BONE := {
	GameData.HitZone.HEAD: "Head",
	GameData.HitZone.TORSO: "Chest",
	GameData.HitZone.ARMS: "UpperArm.R",
	GameData.HitZone.LEGS: "UpperLeg.R",
}

const PARENT_MAP := {
	"Head": "Chest",
	"Neck": "Chest",
	"Chest": "Spine",
	"Spine": "Hips",
	"UpperArm.L": "Chest",
	"LowerArm.L": "UpperArm.L",
	"Hand.L": "LowerArm.L",
	"UpperArm.R": "Chest",
	"LowerArm.R": "UpperArm.R",
	"Hand.R": "LowerArm.R",
	"UpperLeg.L": "Hips",
	"LowerLeg.L": "UpperLeg.L",
	"UpperLeg.R": "Hips",
	"LowerLeg.R": "UpperLeg.R",
}

var active := false
var bone_name := "Chest"
var parent_name := "Spine"
var world_axis := Vector3.RIGHT
var angle := 0.0
var angular_vel := 0.0
var elapsed := 0.0
var duration := 0.44
var peak_angle := 0.0
var triggers := 0
var _cached_skel: Skeleton3D = null
var _bone_idx := -1
var _parent_idx := -1
var _bone_parent_rest_inv := Basis.IDENTITY
var _parent_parent_rest_inv := Basis.IDENTITY
var _axis_dirty := true


func trigger(hit_bone: String, hit_zone: int, world_dir: Vector3, strength: float) -> void:
	var resolved := hit_bone
	if resolved.is_empty() or not PARENT_MAP.has(resolved):
		resolved = str(ZONE_DEFAULT_BONE.get(hit_zone, "Chest"))
	if resolved != bone_name:
		bone_name = resolved
		parent_name = str(PARENT_MAP.get(resolved, ""))
		_axis_dirty = true
	var dir := world_dir
	dir.y *= 0.35
	if dir.length_squared() < 0.0001:
		dir = Vector3.BACK
	else:
		dir = dir.normalized()
	# Rotate away from the incoming blow: UP x blow_dir pitches the upper end back in the blow's direction.
	var axis := Vector3.UP.cross(dir)
	if axis.length_squared() < 0.001:
		axis = Vector3.RIGHT
	else:
		axis = axis.normalized()
	world_axis = axis
	var amp := clampf(strength, 0.25, 1.0)
	duration = lerpf(MIN_DURATION, MAX_DURATION, amp)
	elapsed = 0.0
	active = true
	triggers += 1
	# Kick angular velocity so the struck bone snaps back on frame 1 and springs back cleanly.
	angular_vel = clampf(angular_vel + lerpf(4.6, 10.2, amp), -12.0, 12.0)
	angle = clampf(angle + lerpf(0.06, 0.14, amp), -MAX_ANGLE_RAD, MAX_ANGLE_RAD)
	peak_angle = maxf(peak_angle, absf(angle))


func apply_to_skeleton(skeleton: Skeleton3D, delta: float, write_bones: bool = true) -> void:
	if not active or skeleton == null:
		return
	var dt := clampf(delta, 0.001, 0.05)
	elapsed += dt
	var accel := -(SPRING_OMEGA * SPRING_OMEGA) * angle - SPRING_DAMP * angular_vel
	angular_vel += accel * dt
	angle = clampf(angle + angular_vel * dt, -MAX_ANGLE_RAD, MAX_ANGLE_RAD)
	peak_angle = maxf(peak_angle, absf(angle))
	# Smooth fade envelope guarantees full settle inside 0.36-0.54 s with zero residual snap.
	var env := 1.0 - smoothstep(duration * 0.62, duration, elapsed)
	var eff_angle := angle * env
	if elapsed >= duration or (elapsed > 0.18 and absf(eff_angle) < 0.002 and absf(angular_vel) < 0.05):
		active = false
		angle = 0.0
		angular_vel = 0.0
		return
	if not write_bones or absf(eff_angle) < 0.001:
		return
	if _axis_dirty or _cached_skel != skeleton:
		_cached_skel = skeleton
		_axis_dirty = false
		_bone_idx = skeleton.find_bone(bone_name)
		_parent_idx = skeleton.find_bone(parent_name) if not parent_name.is_empty() else -1
		if _bone_idx >= 0:
			var bp := skeleton.get_bone_parent(_bone_idx)
			_bone_parent_rest_inv = skeleton.get_bone_global_rest(bp).basis.inverse() if bp >= 0 else Basis.IDENTITY
		if _parent_idx >= 0:
			var pp := skeleton.get_bone_parent(_parent_idx)
			_parent_parent_rest_inv = skeleton.get_bone_global_rest(pp).basis.inverse() if pp >= 0 else Basis.IDENTITY
	var sk_axis := skeleton.global_basis.inverse() * world_axis
	if _bone_idx >= 0:
		var la := (_bone_parent_rest_inv * sk_axis).normalized()
		if la.is_normalized():
			skeleton.set_bone_pose_rotation(_bone_idx, (Quaternion(la, eff_angle) * skeleton.get_bone_pose_rotation(_bone_idx)).normalized())
	if _parent_idx >= 0:
		var lpa := (_parent_parent_rest_inv * sk_axis).normalized()
		if lpa.is_normalized():
			skeleton.set_bone_pose_rotation(_parent_idx, (Quaternion(lpa, eff_angle * PARENT_SHARE) * skeleton.get_bone_pose_rotation(_parent_idx)).normalized())
