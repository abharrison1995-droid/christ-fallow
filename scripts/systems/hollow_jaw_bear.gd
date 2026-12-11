extends RefCounted
## The shrine bear's planted gait and its swipe, timed like the chieftain's spear: a readable windup that tracks
## the chieftain, a commit that locks the paw's line, a short contact window with a hit-stop, and a heavy recovery.

const Layout = preload("res://scripts/systems/hollow_jaw_layout.gd")
const Impact = preload("res://scripts/entities/projectile_impact.gd")
const ChieftainCombat = preload("res://scripts/entities/chieftain_combat.gd")
const WALK := &"GroundedWalk"
const SWIPE := &"Swipe"
const HIT := &"Hit"
const DEATH := &"Death"
const SWIPE_REACH := 2.12
## The swipe is baked over frames 0-36 at 24 fps. The bear rears and raises the paw through frame 15, and the paw
## crosses the centerline across frames 18-21. Blender keys each clip from frame 1, so the imported clip leads
## with one held frame and every baked frame lands one frame later in clip time.
const CLIP_LEAD := 1.0 / 24.0
const WINDUP_END := CLIP_LEAD + 15.0 / 24.0
const CONTACT_BEGIN := CLIP_LEAD + 18.0 / 24.0
const CONTACT_END := CLIP_LEAD + 21.0 / 24.0
const SWIPE_SECONDS := CLIP_LEAD + 36.0 / 24.0
const CONTACT_RADIUS := 0.66
## Through the windup the bear turns after the chieftain, slower than a circling chieftain can move.
const WINDUP_TURN_RATE := 1.35
const SWIPE_COOLDOWN := 2.25
# 1.16 m of local stance travel over 0.68 seconds, including the import scale.
const WALK_METERS_PER_SECOND := 2.11


static func tick(expedition, bear: CharacterBody3D, leader: Node3D, delta: float, cooldown: float, boss: Script) -> void:
	var player: AnimationPlayer = bear.get("_bite_player")
	if not is_instance_valid(player):
		return
	var home: Vector3 = bear.get("home_pos")
	var destination := leader.global_position
	var local := destination - Layout.ORIGIN
	var distance := bear.global_position.distance_to(destination)
	var in_shrine := Layout.sector_at(Vector2(local.x, local.z)) == "Shrine Cavern"
	var sees_leader: bool = in_shrine and distance < 16.0 and expedition._has_cave_line_of_sight(bear, leader)
	if player.current_animation == SWIPE:
		_advance_swipe(expedition, bear, leader, player, delta, sees_leader)
		return
	if boss.tick(bear, leader if in_shrine else null, delta,
			sees_leader and cooldown <= 0.0 and bear.get_meta("shrine_swiped", false) == true):
		_play(player, &"Idle", 0.0)
		return
	if float(bear.get_meta("cave_hit_anim_remaining", 0.0)) > 0.0:
		# The wildlife entity plays the flinch. The bear holds its ground until it ends.
		bear.velocity = Vector3.ZERO
		return
	if sees_leader and distance <= SWIPE_REACH and cooldown <= 0.0:
		expedition._face_cave_actor(bear, destination)
		bear.velocity = Vector3.ZERO
		bear.set_meta("shrine_swipe_hit", false)
		bear.set_meta("shrine_swiped", true)
		bear.set_meta("shrine_hitstop", 0.0)
		bear.set_meta("cave_attack_cd", SWIPE_COOLDOWN)
		player.play(SWIPE, 0.09)
		player.advance(0.0)
		expedition._play_sfx("cave_distant_growl_a", bear.global_position, 0.03, -3.0)
		return
	var pursuit := sees_leader and distance > SWIPE_REACH
	var returning := not sees_leader and bear.global_position.distance_squared_to(home) > 0.27
	if pursuit or returning:
		var target := destination if pursuit else home
		var offset := target - bear.global_position
		bear.rotation.y = rotate_toward(bear.rotation.y, atan2(-offset.x, -offset.z), delta * 2.6)
		var flat := Vector3(offset.x, 0.0, offset.z)
		var speed := 2.32 if pursuit else 1.32
		var alignment := flat.normalized().dot(-bear.global_basis.z)
		var step := flat.limit_length(delta * speed * clampf(alignment, 0.0, 1.0))
		var before := bear.global_position
		bear.move_and_collide(step)
		var moved := bear.global_position.distance_to(before)
		bear.velocity = (bear.global_position - before) / maxf(delta, 0.001)
		if moved > 0.0002:
			_play(player, WALK, moved / WALK_METERS_PER_SECOND)
		else:
			_play(player, &"Idle", delta)
	else:
		bear.velocity = Vector3.ZERO
		_play(player, &"Idle", delta)


## The stage of the swipe at a clip time, matching the chieftain's spear stages.
static func stage(time: float) -> String:
	if time < WINDUP_END:
		return "WINDUP"
	if time < CONTACT_BEGIN:
		return "COMMIT"
	if time <= CONTACT_END:
		return "CONTACT"
	return "RECOVERY"


static func _advance_swipe(expedition, bear: CharacterBody3D, leader: Node3D, player: AnimationPlayer,
		delta: float, sees_leader: bool) -> void:
	var before_time := player.current_animation_position
	if before_time < WINDUP_END:
		# The windup reads as a tell: the bear keeps turning after the chieftain until it commits.
		var offset := leader.global_position - bear.global_position
		bear.rotation.y = rotate_toward(bear.rotation.y, atan2(-offset.x, -offset.z), delta * WINDUP_TURN_RATE)
	var step := delta
	var hitstop := float(bear.get_meta("shrine_hitstop", 0.0))
	if hitstop > 0.0:
		bear.set_meta("shrine_hitstop", maxf(0.0, hitstop - delta))
		step = delta * ChieftainCombat.HITSTOP_RATE
	var can_connect: bool = sees_leader and bear.get_meta("shrine_swipe_hit", false) != true \
		and before_time <= CONTACT_END and before_time + step >= CONTACT_BEGIN
	var before := _paw_tip(bear) if can_connect else Vector3.INF
	player.advance(step)
	if not before.is_finite():
		return
	var after := _paw_tip(bear)
	if not after.is_finite():
		return
	var chest := leader.global_position + Vector3.UP * (0.64 if leader.get("is_crouching") == true else 0.91)
	if Impact.sphere_contact(before, after, chest, CONTACT_RADIUS) != null:
		bear.set_meta("shrine_swipe_hit", true)
		bear.set_meta("shrine_hitstop", ChieftainCombat.HITSTOP_SECONDS)
		expedition._apply_cave_strike(bear, leader, 25.0)


static func _paw_tip(bear: CharacterBody3D) -> Vector3:
	var rig: Skeleton3D = bear.get("cave_skeleton")
	if not is_instance_valid(rig):
		return Vector3.INF
	var paw := rig.find_bone("Foot_ForeR")
	if paw < 0:
		return Vector3.INF
	rig.force_update_all_bone_transforms()
	var ankle := rig.to_global(rig.get_bone_global_pose(paw).origin)
	return ankle - bear.global_basis.z * 0.26 - Vector3.UP * 0.13


static func _play(player: AnimationPlayer, clip: StringName, advance: float) -> void:
	if player.current_animation != clip:
		player.play(clip, 0.16)
	player.advance(advance)
