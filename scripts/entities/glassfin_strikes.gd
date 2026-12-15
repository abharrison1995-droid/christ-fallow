extends RefCounted
## Job 33: the Glassfin, a territorial Siltfen Marsh creature (A5r pilot). Its two strikes, TailSweep and Stomp,
## are mapped by clip name, never by the regional first-special lookup. Each deals damage only inside its active
## window, through contact boxes that follow the tail and forefoot bones once the pose is evaluated. The A5r audit
## sets every window, bone and box. The actor is untyped to keep the preload graph acyclic.

const MountedCombat = preload("res://scripts/entities/mounted_combat.gd")
const ArenaRules = preload("res://scripts/core/arena_rules.gd")
const Flight = preload("res://scripts/entities/flight_controller.gd")

const TYPE := "GLASSFIN"
const REGION := "marsh"
## QA user argument: one more Glassfin beside the Job 30 route meadow, for captures and the route benchmark.
const ROUTE_ARG := "--glassfin-route"
const TAIL_SWEEP := &"TailSweep"
const STOMP := &"Stomp"
## Active window in clip seconds, damage multiplier, and contact boxes as [bone, centre, full size].
const STRIKES := {
	TAIL_SWEEP: {"window": Vector2(0.691667, 1.004167), "damage": 1.0, "boxes": [
		["Tail5", Vector3(0.0, 0.15, 0.095), Vector3(1.3, 0.58, 0.92)]]},
	STOMP: {"window": Vector2(0.733333, 0.804167), "damage": 1.35, "boxes": [
		["FootFore.L", Vector3(0.0, -0.035, -0.085), Vector3(0.43, 0.26, 0.56)],
		["FootFore.R", Vector3(0.0, -0.035, -0.085), Vector3(0.43, 0.26, 0.56)]]},
}
## Hurt boxes that the model's six HitZone markers leave out: the neck and three tail segments.
const EXTRA_HURT := [
	["HitZone_Body_Neck", "Neck", Vector3(0.0, -0.12, -0.36), Vector3(0.53, 0.51, 0.86)],
	["HitZone_Body_TailBase", "Tail0", Vector3(0.0, -0.07, 0.22), Vector3(0.79, 0.71, 0.75)],
	["HitZone_Body_MidTail", "Tail2", Vector3(0.0, -0.04, 0.14), Vector3(0.45, 0.41, 0.7)],
	["HitZone_Body_TailEnd", "Tail4", Vector3(0.0, -0.06, 0.21), Vector3(0.26, 0.26, 0.74)],
]
## The solid trunk, in the actor's frame: the audit's root-following body box.
const BODY_CENTRE := Vector3(0.0, 0.8, 0.0)
const BODY_SIZE := Vector3(1.26, 1.6, 2.24)
## In the active window the tail tip sweeps from straight behind to 43 degrees right, 2.8 to 3.4 m out, at
## 1.1 to 1.4 m. A target behind the shoulders within that band draws the TailSweep, and the actor turns to put
## it at TAIL_BEARING, mid-arc. The forefeet stay planted 0.9 m ahead, so the Stomp only reaches a target pressed
## against the forequarters, within STOMP_REACH of the origin.
const TAIL_MIN := 2.4
const TAIL_REACH := 4.1
const TAIL_BEARING := deg_to_rad(28.0)
const STOMP_REACH := 1.6
## The shoulder line, in metres behind the actor's origin. Targets past it are behind.
const SHOULDER_Z := 0.4
## Contact padding around each sampled point on a target's body (a tribesman's capsule radius and a little more),
## and the heights sampled on a standing target.
const TARGET_PAD := 0.4
const TARGET_HEIGHTS := [0.15, 0.9, 1.5]


static func is_glassfin(actor) -> bool:
	return actor.get("animal_type") == TYPE


## The solid trunk replaces the upright capsule every other animal uses.
static func body_shape() -> BoxShape3D:
	var box := BoxShape3D.new()
	box.size = BODY_SIZE
	return box


## Adds the neck and tail hurt boxes as bone-following HitZone markers. Call before the hit zones bind.
static func add_hurt_markers(visual: Node3D) -> void:
	var skeleton := visual.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		return
	for entry: Array in EXTRA_HURT:
		var bone := _bone(skeleton, str(entry[1]))
		if bone < 0 or skeleton.has_node(NodePath(str(entry[0]))):
			continue
		var attachment := BoneAttachment3D.new()
		attachment.name = str(entry[0])
		attachment.bone_idx = bone
		skeleton.add_child(attachment)
		var marker := MeshInstance3D.new()
		marker.name = str(entry[0])
		var box := BoxMesh.new()
		box.size = entry[3]
		marker.mesh = box
		marker.position = entry[2]
		marker.visible = false
		attachment.add_child(marker)


## Which strike a target draws, or an empty name when neither reaches.
static func choose(actor, target: Node3D) -> StringName:
	var local: Vector3 = actor.to_local(target.global_position)
	var flat := Vector2(local.x, local.z).length()
	if local.z > SHOULDER_Z and flat >= TAIL_MIN and flat <= TAIL_REACH:
		return TAIL_SWEEP
	if flat <= STOMP_REACH:
		return STOMP
	return &""


## How close the actor must come before it strikes: the tail reaches further behind it than the forefeet ahead.
static func reach_for(actor, target: Node3D) -> float:
	return TAIL_REACH if actor.to_local(target.global_position).z > SHOULDER_Z else STOMP_REACH


## Starts a strike. The Stomp turns to face the target, and the TailSweep turns to put it mid-arc behind.
static func begin(actor, target: Node3D) -> void:
	var clip := choose(actor, target)
	if clip == &"":
		clip = STOMP
	var aim: Vector3 = target.global_position - actor.global_position
	if Vector2(aim.x, aim.z).length_squared() > 0.001:
		if clip == STOMP:
			actor.look_at(actor.global_position + Vector3(aim.x, 0.0, aim.z), Vector3.UP)
		else:
			actor.rotation.y = atan2(aim.x, aim.z) - TAIL_BEARING
	actor.glassfin_strike = clip
	actor.glassfin_strike_time = 0.0
	actor.glassfin_struck = {}
	actor._attack_clip = clip
	var player: AnimationPlayer = actor._bite_player
	if player != null and player.has_animation(clip):
		actor._animal_pivot.position = Vector3.ZERO
		actor._animal_pivot.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		player.speed_scale = 1.0
		player.play(clip)
		player.advance(0.0)
	# The actor holds still for the whole clip, and the null bite target lands nothing when the hold ends.
	actor._bite_target = null
	actor._bite_remaining = clip_length(actor, clip)
	actor._play_roar_sfx()


static func clip_length(actor, clip: StringName) -> float:
	var player: AnimationPlayer = actor._bite_player
	if player != null and player.has_animation(clip):
		return player.get_animation(clip).length
	return 1.8 if clip == TAIL_SWEEP else 1.4


## Advances the strike clock after the animation step, and lands contact inside the active window.
static func tick(actor, delta: float) -> void:
	var clip: StringName = actor.glassfin_strike
	if clip == &"":
		return
	var before: float = actor.glassfin_strike_time
	var now := before + delta
	actor.glassfin_strike_time = now
	var window: Vector2 = STRIKES[clip]["window"]
	if now >= window.x and before <= window.y:
		_land(actor, clip)
	if now >= clip_length(actor, clip):
		actor.glassfin_strike = &""


## The contact boxes for the current pose as [world frame, full size], or none when the pose is not live.
static func contact_boxes(actor, clip: StringName) -> Array:
	var boxes: Array = []
	var player: AnimationPlayer = actor._bite_player
	var skeleton: Skeleton3D = null
	if actor._visual_root != null and is_instance_valid(actor._visual_root):
		skeleton = actor._visual_root.find_child("Skeleton3D", true, false) as Skeleton3D
	# Only a clip that advanced this frame gives a live pose: a far actor keeps its last pose, so it falls back.
	if skeleton == null or player == null or player.current_animation != clip \
			or absf(player.current_animation_position - float(actor.glassfin_strike_time)) > 0.06:
		return boxes
	skeleton.force_update_all_bone_transforms()
	for entry: Array in STRIKES[clip]["boxes"]:
		var bone := _bone(skeleton, str(entry[0]))
		if bone >= 0:
			var frame := skeleton.global_transform * skeleton.get_bone_global_pose(bone)
			boxes.append([frame.translated_local(entry[1]).orthonormalized(), entry[2]])
	return boxes


## True when a point lies within a contact box, padded by the target's body.
static func box_reaches(frame: Transform3D, size: Vector3, point: Vector3) -> bool:
	var local := frame.affine_inverse() * point
	var half := size * 0.5 + Vector3.ONE * TARGET_PAD
	return absf(local.x) <= half.x and absf(local.y) <= half.y and absf(local.z) <= half.z


static func _land(actor, clip: StringName) -> void:
	var boxes := contact_boxes(actor, clip)
	var origin: Vector3 = actor.global_position
	var candidates: Array = GameState.spatial_index.query_units_in_radius(origin, TAIL_REACH + 1.5) \
			if GameState.spatial_index.is_populated() else []
	var target: Variant = actor.get("_target_unit")
	if target is Node3D and is_instance_valid(target) and not candidates.has(target):
		candidates.append(target)
	var struck: Dictionary = actor.glassfin_struck
	for unit: Variant in candidates:
		if not (unit is Node3D) or not is_instance_valid(unit) or struck.has(unit.get_instance_id()):
			continue
		var body := unit as Node3D
		if body.get("is_dead") == true or body.get("is_wounded") == true or not ArenaRules.allows_attack(actor, body) \
				or Flight.out_of_reach(body):
			continue
		if not (_box_contact(boxes, body) if not boxes.is_empty() else _fallback_contact(actor, clip, body)):
			continue
		struck[body.get_instance_id()] = true
		MountedCombat.struck(actor, body).take_damage(float(actor.damage) * float(STRIKES[clip]["damage"]), actor, -1)


static func _box_contact(boxes: Array, body: Node3D) -> bool:
	for box: Array in boxes:
		for height: float in TARGET_HEIGHTS:
			if box_reaches(box[0], box[1], body.global_position + Vector3.UP * height):
				return true
	return false


## Without a live pose, the strike reaches the area its clip covers: the rear arc for the tail, the front for the feet.
static func _fallback_contact(actor, clip: StringName, body: Node3D) -> bool:
	var local: Vector3 = actor.to_local(body.global_position)
	var flat := Vector2(local.x, local.z).length()
	if clip == TAIL_SWEEP:
		return local.z > SHOULDER_Z and flat >= TAIL_MIN - 0.4 and flat <= TAIL_REACH + 0.4
	return local.z < 0.0 and flat <= STOMP_REACH


static func _bone(skeleton: Skeleton3D, bone_name: String) -> int:
	var bone := skeleton.find_bone(bone_name)
	return bone if bone >= 0 else skeleton.find_bone(bone_name.replace(".", "_"))
