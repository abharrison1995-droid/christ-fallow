extends RefCounted
## An animated NPC's committed swing against one intended target.

const HumanRagdoll = preload("res://scripts/entities/human_ragdoll.gd")
const ArenaRules = preload("res://scripts/core/arena_rules.gd")
const MountedCombat = preload("res://scripts/entities/mounted_combat.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")

enum Defense { OPEN, GUARD, PARRY }

# Close stance and reference point in each authored strike. Ranges are in rig metres.
const STRIKES := {
	"SPEAR_THRUST": Vector2(1.24, 0.55),
	"LEADER_CLEAVE": Vector2(1.27, 0.48),
	"DUAL_SLASH": Vector2(0.78, 0.34),
	"HEAVY_SMASH": Vector2(0.87, 0.40),
	"JAVELIN_THROW": Vector2(1.04, 0.30),
	"SHAMAN_CAST": Vector2(0.88, 0.55),
	"TOOL_SWING": Vector2(0.88, 0.55),
	"UNARMED_PUNCH": Vector2(1.45, 0.45),
}
const MAX_AIM_ANGLE := PI / 3.0

var target: Node3D
var faction: int
var weapon: Dictionary
var damage: float
var heavy: bool
var duration: float
var clip_speed := 1.0
var finished := false
var _rig: Node3D
var _target_is_human := false
var _fist_reach := 0.0
var _fist_direction := Vector3.ZERO
var _originally_hostile: bool
var _aim: Vector3
var _reference: Vector3
var _strike_phase: float
var _elapsed := 0.0
var _connected := false
var _previous := PackedVector3Array()


## The share of the swing before the blow lands.
func strike_phase() -> float:
	return maxf(0.0, _strike_phase - 0.20)


func in_contact_window() -> bool:
	return not finished and _elapsed >= duration * (_strike_phase - 0.20) and _elapsed <= duration * (_strike_phase + 0.18)


static func rank_skill(rank: int) -> float:
	return clampf((rank - 1) / 4.0, 0.0, 1.0)


static func defense_for_roll(rank: int, roll: float) -> Defense:
	var skill := rank_skill(rank)
	if roll < lerpf(0.04, 0.18, skill):
		return Defense.PARRY
	if roll < lerpf(0.18, 0.52, skill):
		return Defense.GUARD
	return Defense.OPEN


static func aimed_bone(rank: int, armour_id: String, roll: float) -> String:
	if roll >= lerpf(0.06, 0.62, rank_skill(rank)):
		return "Chest"
	var armour: Dictionary = GameData.ARMOR_DEFS[armour_id]
	return "UpperLeg.L" if GameData.HitZone.HEAD in armour["coverage"] else "Head"


static func uses_contact(attacker: Node3D, enemy: Node3D) -> bool:
	if not is_instance_valid(attacker._skinned_trial) or attacker.is_player_controlled or attacker._mounted or attacker._is_warhorn_militia():
		return false
	if enemy.has_method("get_equipped_weapon_id"):
		if not is_instance_valid(enemy._skinned_trial):
			return false
	elif not enemy.has_method("projectile_contact"):
		return false
	var leader := GameState.nearest_player(attacker.global_position)
	return HumanRagdoll.is_near_detail_source(attacker, leader) or HumanRagdoll.is_near_detail_source(enemy, GameState.nearest_player(enemy.global_position))


static func approach_distance(attacker: Node3D, enemy: Node3D, action: String) -> float:
	var profile: Vector2 = STRIKES.get(action, STRIKES["TOOL_SWING"])
	var reach: float = profile.x * attacker._skinned_trial.scale.z
	if enemy.has_method("projectile_hit_center"):
		reach += maxf(0.0, float(enemy.projectile_hit_radius) - 0.45)
	return reach + MountedCombat.target_reach(enemy)


func prepare(attacker: Node3D, enemy: Node3D, action: String, definition: Dictionary, force: float, is_heavy: bool) -> bool:
	_rig = attacker._skinned_trial
	if definition.get("id") == "UNARMED":
		_fist_reach = float(definition["range_override"])
		_fist_direction = -attacker.global_basis.z
	elif not _rig.measure_melee_weapon():
		return false
	target = enemy
	faction = attacker.faction_id
	weapon = definition
	damage = force
	heavy = is_heavy
	var profile: Vector2 = STRIKES.get(action, STRIKES["TOOL_SWING"])
	_strike_phase = profile.y
	if _fist_reach > 0.0:
		duration = 0.36
	else:
		duration = _rig.melee_clip_length(action)
		_reference = _rig.melee_aim_reference(action, _strike_phase)
	_originally_hostile = enemy.get("faction_id") != null and GameState.is_hostile(faction, enemy.faction_id)
	_target_is_human = enemy.has_method("get_equipped_weapon_id")
	if _target_is_human:
		var bone := aimed_bone(attacker.melee_rank, enemy.get_equipped_armor_id(), randf())
		_aim = enemy._skinned_trial.melee_zone_aim(bone)
		# A foot attacker cannot reach over a large mount, and strikes at the animal instead.
		var mount := MountedCombat.mount_of(enemy)
		if mount != null and Farming.is_large_mount(mount.animal_type) and not mount.is_protected_from(faction):
			_aim = mount.projectile_hit_center()
	else:
		_aim = enemy.projectile_hit_center()
	return true


func defense_window() -> float:
	return duration * (_strike_phase + 0.16) + 0.04


func contact_blade() -> PackedVector3Array:
	if _fist_reach > 0.0 or finished or _elapsed < duration * (_strike_phase - 0.14) or _elapsed > duration * (_strike_phase + 0.16):
		return PackedVector3Array()
	return _previous


func advance(attacker: Node3D, delta: float) -> Dictionary:
	if (not is_instance_valid(_rig) or _rig != attacker._skinned_trial or (_fist_reach <= 0.0 and not _rig.melee_weapon_is_current())
			or attacker.is_staggered() or attacker.faction_id != faction):
		finished = true
		return {}
	if not _connected and not _available_target(attacker):
		finished = true
		return {}
	_elapsed += delta
	var phase := _elapsed / duration
	var active_start := _strike_phase - 0.14
	var active_end := _strike_phase + 0.16
	if phase >= 1.0:
		finished = true
		return {}
	var aim_weight := smoothstep(0.08, active_start, phase) * (1.0 - smoothstep(active_end, 0.96, phase))
	if _fist_reach <= 0.0 and aim_weight > 0.0 and (in_contact_window() or not _rig.last_update_deferred):
		_rig.aim_melee_weapon(_reference, _aim, aim_weight, MAX_AIM_ANGLE)
	if _connected or phase > active_end or phase < active_start - 0.05:
		return {}
	var segment: PackedVector3Array
	if _fist_reach > 0.0:
		var chest := MountedCombat.chest_point(attacker)
		var direction := (_aim - chest).normalized()
		if _fist_direction.dot(direction) < 0.5:
			direction = _fist_direction
		var extension := lerpf(0.5, _fist_reach, 1.0 - clampf(absf(phase - _strike_phase) / 0.20, 0.0, 1.0))
		segment = PackedVector3Array([chest + direction * 0.30, chest + direction * extension])
	else:
		segment = _rig.weapon_segment()
	var hit := {}
	if phase >= active_start:
		hit = _sweep(segment)
		if not hit.is_empty():
			hit["direction"] = ((segment[0] + segment[1]) - (_previous[0] + _previous[1])) if _previous.size() == 2 else Vector3.ZERO
			_connected = true
	_previous = segment
	return hit


func _available_target(attacker: Node3D) -> bool:
	if not is_instance_valid(target):
		return false
	if GameState.is_arena_bout_active() and not ArenaRules.allows_attack(attacker, target):
		return false
	if _target_is_human:
		if target.is_dead:
			return false
		if target.is_wounded:
			return target.can_receive_finisher(faction)
		var tf: int = target.faction_id
		return not GameState.has_truce(faction, tf) and (not _originally_hostile or GameState.is_hostile(faction, tf))
	if not ArenaRules.allows_attack(attacker, target) or target.get("is_dead") == true:
		return false
	var target_faction: Variant = target.get("faction_id")
	return target_faction == null or (not GameState.has_truce(faction, target_faction)
		and (not _originally_hostile or GameState.is_hostile(faction, target_faction)))


func _sweep(segment: PackedVector3Array) -> Dictionary:
	var rig: Node3D = target._skinned_trial if _target_is_human else null
	if _target_is_human and not is_instance_valid(rig):
		return {}
	var padding := 0.06 if heavy else 0.035
	var tpos := target.global_position
	var mount: CharacterBody3D = MountedCombat.mount_of(target) if _target_is_human else null
	var range_squared := 6.25 if mount == null else 20.25
	if tpos.distance_squared_to(segment[0]) > range_squared and tpos.distance_squared_to(segment[1]) > range_squared:
		return {}
	if mount != null and not mount.is_protected_from(faction):
		return _first_sweep(rig, mount, segment, padding)
	return _sweep_body(rig, segment, padding)


## The weapon may meet the rider or the mount. The nearer surface stops it.
func _first_sweep(rig: Node3D, mount: Node3D, segment: PackedVector3Array, padding: float) -> Dictionary:
	var rider_hit := _sweep_body(rig, segment, padding)
	var mount_hit: Dictionary = mount.projectile_contact(segment[0], segment[1])
	if mount_hit.is_empty() and not _previous.is_empty():
		mount_hit = mount.projectile_contact(_previous[1], segment[1])
	if mount_hit.is_empty():
		return rider_hit
	mount_hit["target"] = mount
	if rider_hit.is_empty() or segment[0].distance_squared_to(mount_hit.get("entry", mount_hit["point"])) \
			< segment[0].distance_squared_to(rider_hit["point"]):
		return mount_hit
	return rider_hit


func _sweep_body(rig: Node3D, segment: PackedVector3Array, padding: float) -> Dictionary:
	var hit := _contact(rig, segment[0], segment[1], padding)
	if not hit.is_empty() or _previous.is_empty():
		return hit
	# Check both moving ends and an intermediate shaft when the weapon crosses its own width within a tick.
	var a := _previous[0]
	var b := _previous[1]
	if maxf(a.distance_squared_to(segment[0]), b.distance_squared_to(segment[1])) <= 0.10 * 0.10:
		return {}
	hit = _contact(rig, a, segment[0], padding)
	if hit.is_empty():
		hit = _contact(rig, b, segment[1], padding)
	if hit.is_empty():
		hit = _contact(rig, a.lerp(segment[0], 0.5), b.lerp(segment[1], 0.5), padding)
	return hit


func _contact(rig: Node3D, from: Vector3, to: Vector3, padding: float) -> Dictionary:
	if rig != null:
		return rig.resolve_body_contact(from, to, padding)
	return target.projectile_contact(from, to)
