extends RefCounted
## An animated NPC's committed swing against one intended target.

const HumanRagdoll = preload("res://scripts/entities/human_ragdoll.gd")
const ArenaRules = preload("res://scripts/core/arena_rules.gd")
const MountedCombat = preload("res://scripts/entities/mounted_combat.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const WeaponGeometry = preload("res://scripts/entities/weapon_geometry.gd")

enum Defense { OPEN, GUARD, PARRY }

# Close stance and reference point in each authored strike. Ranges are in rig metres.
const STRIKES := {
	"SPEAR_THRUST": Vector2(1.24, 0.55),
	"LEADER_CLEAVE": Vector2(1.27, 0.48),
	"HEAVY_CLEAVE_1H": Vector2(1.22, 0.48),
	"HEAVY_CLEAVE_2H": Vector2(1.28, 0.48),
	"DUAL_SLASH": Vector2(0.78, 0.34),
	"HEAVY_SMASH": Vector2(0.87, 0.40),
	"JAVELIN_THROW": Vector2(1.04, 0.30),
	"SHAMAN_CAST": Vector2(0.88, 0.55),
	"TOOL_SWING": Vector2(0.88, 0.55),
	"UNARMED_PUNCH": Vector2(1.45, 0.45),
}
const MAX_AIM_ANGLE := PI / 3.0
const WALL_MASK := 1
const WALL_NORMAL_Y := 0.58

var target: Node3D
var faction: int
var weapon: Dictionary
var damage: float
var heavy: bool
var duration: float
var clip_speed := 1.0
var finished := false
var attack_angle := ""
var incoming_zone := "CENTER"
var swing_tilt := 0.0
var stopped_kind := ""
var stopped_point := Vector3.ZERO
var stopped_normal := Vector3.ZERO
var stopped_unit: Node3D = null
var recoil_remaining := 0.0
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
var _swing_bystanders: Array[Node3D] = []
var _bystanders_ready := false


## The share of the swing before the blow lands.
func strike_phase() -> float:
	return maxf(0.0, _strike_phase - 0.20)


func winding_up() -> bool:
	return not finished and _elapsed < duration * strike_phase()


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


func prepare(attacker: Node3D, enemy: Node3D, action: String, definition: Dictionary, force: float, is_heavy: bool,
		profile: Dictionary = {}) -> bool:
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
	attack_angle = str(profile.get("angle", ""))
	incoming_zone = str(profile.get("incoming_zone", "CENTER"))
	swing_tilt = float(profile.get("swing_tilt", 0.0))
	stopped_kind = ""
	stopped_point = Vector3.ZERO
	stopped_normal = Vector3.ZERO
	stopped_unit = null
	recoil_remaining = 0.0
	var profile_vec: Vector2 = STRIKES.get(action, STRIKES["TOOL_SWING"])
	_strike_phase = profile_vec.y
	if _fist_reach > 0.0:
		duration = 0.36
	else:
		duration = _rig.melee_clip_length(action)
		_reference = _rig.melee_aim_reference(action, _strike_phase)
	_originally_hostile = enemy.get("faction_id") != null and GameState.is_hostile(faction, enemy.faction_id)
	_target_is_human = enemy.has_method("get_equipped_weapon_id")
	if _target_is_human:
		var aim_pick := aimed_bone(attacker.melee_rank, enemy.get_equipped_armor_id(), randf())
		var bone: String = str(profile.get("bone", ""))
		if bone.is_empty() or (bone == "Chest" and aim_pick == "Head"):
			bone = aim_pick
		_aim = enemy._skinned_trial.melee_zone_aim(profile.get("gap", bone))
		var aim_local: Variant = profile.get("aim_local")
		if aim_local is Vector3 and (aim_local as Vector3) != Vector3.ZERO:
			_aim += enemy.global_basis * (aim_local as Vector3)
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
	var pb: Variant = attacker.get("_physical_body")
	if (not is_instance_valid(_rig) or _rig != attacker._skinned_trial or (_fist_reach <= 0.0 and not _rig.melee_weapon_is_current())
			or attacker.is_staggered() or attacker.faction_id != faction):
		finished = true
		if pb != null and is_instance_valid(pb):
			pb.set_swing_bias("", 0.0, 0.0)
		return {}
	if not _connected and not _available_target(attacker):
		finished = true
		if pb != null and is_instance_valid(pb):
			pb.set_swing_bias("", 0.0, 0.0)
		return {}
	_elapsed += delta
	if recoil_remaining > 0.0:
		recoil_remaining = maxf(0.0, recoil_remaining - delta)
	var phase := _elapsed / duration
	var active_start := _strike_phase - 0.14
	var active_end := _strike_phase + 0.16
	if phase >= 1.0:
		finished = true
		if pb != null and is_instance_valid(pb):
			pb.set_swing_bias("", 0.0, 0.0)
		return {}
	var aim_weight := smoothstep(0.08, active_start, phase) * (1.0 - smoothstep(active_end, 0.96, phase))
	var has_pb: bool = pb != null and is_instance_valid(pb) and pb.built
	if has_pb:
		pb.set_swing_bias(attack_angle if not _connected else "", swing_tilt, aim_weight if not _connected else 0.0)
	if _fist_reach <= 0.0 and not _connected and aim_weight > 0.0 and (in_contact_window() or not _rig.last_update_deferred):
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
		hit = _sweep(attacker, segment)
		if not hit.is_empty():
			var dir_vec := ((segment[0] + segment[1]) - (_previous[0] + _previous[1])) if _previous.size() == 2 else (segment[1] - segment[0])
			hit["direction"] = dir_vec
			if stopped_kind == "BODY" and _previous.size() == 2:
				var along := segment[1] - segment[0]
				var fraction := clampf((hit.point - segment[0]).dot(along) / maxf(along.length_squared(), 0.0001), 0.0, 1.0)
				hit["velocity"] = (segment[0].lerp(segment[1], fraction) - _previous[0].lerp(_previous[1], fraction)) / maxf(delta, 0.001)
			if stopped_kind == "BODY" and WeaponGeometry.is_melee(weapon.get("id", "")):
				weapon = weapon.duplicate()
				var face := attacker.global_basis.rotated(-attacker.global_basis.z, swing_tilt)
				if attack_angle == "OVERHEAD":
					face = face.rotated(-attacker.global_basis.z, PI * 0.5)
				damage *= WeaponGeometry.resolve_landing(weapon, segment[0], segment[1], hit.point, hit.get("velocity", dir_vec), face)
			_connected = true
			if pb != null and is_instance_valid(pb):
				pb.set_swing_bias("", 0.0, 0.0)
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


func _sweep(attacker: Node3D, segment: PackedVector3Array) -> Dictionary:
	var padding := 0.06 if heavy else 0.035
	var seg_a := segment[0]
	var seg_b := segment[1]

	# 1. Solid rock / cave wall stop (either side) prevents NPC blades from passing through walls.
	if attacker.get_world_3d() != null and (GameState.interior_at(seg_a) != null or GameState.interior_at(seg_b) != null):
		var wall_q := PhysicsRayQueryParameters3D.create(seg_a, seg_b, WALL_MASK, [attacker.get_rid()])
		wall_q.hit_back_faces = true
		var wall_hit := attacker.get_world_3d().direct_space_state.intersect_ray(wall_q)
		if not wall_hit.is_empty():
			var col: Object = wall_hit.get("collider")
			if col is StaticBody3D and not col.has_method("take_damage") and absf((wall_hit["normal"] as Vector3).y) <= WALL_NORMAL_Y:
				stopped_kind = "WALL"
				stopped_point = wall_hit["position"]
				stopped_normal = wall_hit["normal"]
				recoil_remaining = 0.22
				_trigger_attacker_recoil(attacker, stopped_normal, 0.95)
				return {"blocked": true, "kind": "WALL", "point": stopped_point, "normal": stopped_normal}

	# 2. Chieftain physical solid weapon clash / parry when K1b solid melee weapon intercepts the blade.
	if _target_is_human and target.get("is_player_controlled") == true and is_instance_valid(GameState.player_controller):
		var clash := _check_chieftain_solid_clash(attacker, segment)
		if not clash.is_empty():
			stopped_kind = "PARRY"
			stopped_point = clash["point"]
			stopped_normal = clash["normal"]
			stopped_unit = target
			recoil_remaining = 0.28
			_trigger_attacker_recoil(attacker, stopped_normal, 1.25)
			return clash

	# 3. Nearest-surface solid sweep across target AND any intervening humans/shields in the blade path
	# so a blow stops on the FIRST body or shield it meets instead of passing through into the fighter behind.
	var attacker_origin := MountedCombat.chest_point(attacker)
	var best_dist := INF
	var best_hit := {}
	var best_kind := ""
	var best_unit: Node3D = null
	var seg_vec_xz := Vector2(seg_b.x - seg_a.x, seg_b.z - seg_a.z)
	var seg_len_xz_sq := seg_vec_xz.length_squared()
	var mid := seg_a.lerp(seg_b, 0.5)
	var target_dist_sq := attacker_origin.distance_squared_to(target.global_position) if is_instance_valid(target) else 9.0
	var max_intervene_dist_sq := (sqrt(target_dist_sq) + 0.55) * (sqrt(target_dist_sq) + 0.55)
	var to_tgt_xz := Vector2(target.global_position.x - attacker_origin.x, target.global_position.z - attacker_origin.z) if is_instance_valid(target) else Vector2(seg_b.x - attacker_origin.x, seg_b.z - attacker_origin.z)

	if not _bystanders_ready:
		_bystanders_ready = true
		_swing_bystanders.clear()
		if GameState.spatial_index != null:
			for raw_u in GameState.spatial_index.query_units_in_radius(mid, 2.2):
				if not is_instance_valid(raw_u) or not (raw_u is Node3D):
					continue
				var nu := raw_u as Node3D
				if nu == attacker or nu == target or nu.is_dead or nu.is_wounded:
					continue
				_swing_bystanders.append(nu)

	var has_human_tgt := _target_is_human and is_instance_valid(target)
	var total_n := (1 if has_human_tgt else 0) + _swing_bystanders.size()
	for idx in total_n:
		var cand: Node3D = null
		if has_human_tgt:
			if idx == 0:
				cand = target
			else:
				cand = _swing_bystanders[idx - 1]
				if not is_instance_valid(cand):
					continue
		else:
			cand = _swing_bystanders[idx]
			if not is_instance_valid(cand):
				continue
		if cand.is_dead or cand.is_wounded:
			continue
		var cpos := cand.global_position
		if cand != target:
			var ax := cpos.x - attacker_origin.x
			var az := cpos.z - attacker_origin.z
			var d_att_sq := ax * ax + az * az
			if d_att_sq > max_intervene_dist_sq or (ax * to_tgt_xz.x + az * to_tgt_xz.y) < -0.15:
				continue
		var mount: CharacterBody3D = MountedCombat.mount_of(cand)
		if mount == null:
			# Fast 2D corridor broadphase rejects crowd bystanders in O(1) before any bone/OBB work.
			var rel_c := Vector2(cpos.x - seg_a.x, cpos.z - seg_a.z)
			var t_c := 0.0 if seg_len_xz_sq < 1e-5 else clampf(rel_c.dot(seg_vec_xz) / seg_len_xz_sq, 0.0, 1.0)
			var closest_xz := Vector2(seg_a.x, seg_a.z) + seg_vec_xz * t_c
			if closest_xz.distance_squared_to(Vector2(cpos.x, cpos.z)) > 0.72 * 0.72:
				continue
		elif cpos.distance_squared_to(seg_a) > 20.25 and cpos.distance_squared_to(seg_b) > 20.25:
			continue
		if cand.is_dodge_evading():
			continue
		# Check offhand shield OBB first (physical shield stops the blade before it reaches the torso).
		var shield_hit := _shield_obb_contact(cand, segment, padding)
		if not shield_hit.is_empty():
			var spt: Vector3 = shield_hit["point"]
			var sd := attacker_origin.distance_to(spt) - 0.22
			if sd < best_dist:
				best_dist = sd
				best_kind = "SHIELD"
				best_unit = cand
				best_hit = {
					"blocked": true,
					"kind": "SHIELD",
					"target": cand,
					"point": spt,
					"normal": shield_hit["normal"],
					"shield": true,
				}
		var rig: Node3D = cand._skinned_trial
		if not is_instance_valid(rig):
			continue
		var body_hit: Dictionary
		if cand != target and (cand._physical_body == null or not is_instance_valid(cand._physical_body) or not cand._physical_body.built):
			# Fast analytical cylinder for non-Tier-A crowd bystanders: stops piercing without flushing
			# deferred AnimationPlayers across dozens of nearby fighters in large Custom Battles.
			body_hit = _bystander_cylinder_contact(cand, segment, padding)
		elif mount != null and not mount.is_protected_from(faction) and cand == target:
			body_hit = _first_sweep(rig, mount, segment, padding)
		else:
			body_hit = _sweep_body(cand, rig, segment, padding)
		if not body_hit.is_empty():
			var bpt: Vector3 = body_hit.get("entry", body_hit["point"])
			var bd := attacker_origin.distance_to(bpt)
			if bd < best_dist:
				best_dist = bd
				best_kind = "BODY"
				best_unit = body_hit.get("target", cand)
				best_hit = body_hit
				best_hit["target"] = best_unit

	# Handle non-human targets (wildlife, bosses, buildings).
	if not _target_is_human and is_instance_valid(target):
		var tpos := target.global_position
		if tpos.distance_squared_to(seg_a) <= 20.25 or tpos.distance_squared_to(seg_b) <= 20.25:
			var nh_hit := _sweep_body(target, null, segment, padding)
			if not nh_hit.is_empty():
				var npt: Vector3 = nh_hit.get("entry", nh_hit["point"])
				if attacker_origin.distance_to(npt) < best_dist:
					best_kind = "BODY"
					best_unit = target
					best_hit = nh_hit
					best_hit["target"] = target

	if best_hit.is_empty():
		return {}

	stopped_kind = best_kind
	stopped_point = best_hit.get("point", seg_b)
	stopped_unit = best_unit
	var blow_dir := (seg_b - seg_a).normalized() if seg_a.distance_squared_to(seg_b) > 0.0001 else -attacker.global_basis.z
	stopped_normal = best_hit.get("normal", -blow_dir)

	# Shield stop: halt blade, recoil Tier A attacker arm, brace Tier A defender shield.
	if best_kind == "SHIELD":
		recoil_remaining = 0.24
		_trigger_attacker_recoil(attacker, stopped_normal, 1.15 if heavy else 0.90)
		if is_instance_valid(best_unit):
			var dpb: Variant = best_unit.get("_physical_body")
			if dpb != null and is_instance_valid(dpb):
				dpb.apply_shield_block_impulse(blow_dir, damage * (1.2 if heavy else 0.8))
		return best_hit

	# Intervening friendly or neutral body physically blocks the swing without damaging them or piercing through.
	if is_instance_valid(best_unit) and best_unit != target and best_unit.has_method("get_equipped_weapon_id"):
		var bf: int = int(best_unit.faction_id)
		var can_hit_intervening: bool = GameState.is_hostile(faction, bf) and not GameState.has_truce(faction, bf) and ArenaRules.allows_attack(attacker, best_unit)
		if not can_hit_intervening:
			stopped_kind = "ALLY_STOP"
			recoil_remaining = 0.18
			_trigger_attacker_recoil(attacker, stopped_normal, 0.70)
			return {"blocked": true, "kind": "ALLY_STOP", "target": best_unit, "point": stopped_point, "normal": stopped_normal}
	return best_hit


func _trigger_attacker_recoil(attacker: Node3D, normal: Vector3, strength_val: float) -> void:
	var pb: Variant = attacker.get("_physical_body")
	if pb != null and is_instance_valid(pb):
		pb.apply_arm_recoil(normal, strength_val)


func _check_chieftain_solid_clash(attacker: Node3D, segment: PackedVector3Array) -> Dictionary:
	var pc: Node = GameState.player_controller
	if not is_instance_valid(pc) or pc.get("leader_unit") != target:
		return {}
	var combat: Variant = pc.get("_chieftain_combat")
	if combat == null or combat.solid == null or not combat.solid.any_active():
		return {}
	var solid: RefCounted = combat.solid
	for side in [1, 0]:
		if not solid.arm_active[side]:
			continue
		var pg: Vector3 = solid.world_grip[side]
		var pt: Vector3 = solid.world_tip[side]
		if pg == Vector3.ZERO or pt == Vector3.ZERO:
			continue
		var test_segs: Array = [[segment[0], segment[1]]]
		if _previous.size() == 2:
			test_segs.append([_previous[1], segment[1]])
			test_segs.append([_previous[0], segment[0]])
		for sp: Array in test_segs:
			var res := _closest_segments(sp[0] as Vector3, sp[1] as Vector3, pg, pt)
			if float(res["dist"]) <= 0.24:
				var clash_pt: Vector3 = res["p1"]
				var norm := (segment[0] - segment[1]).normalized()
				if not norm.is_normalized():
					norm = (attacker.global_position - target.global_position).normalized()
				return {"blocked": true, "kind": "PARRY", "target": target, "point": clash_pt, "normal": norm}
	return {}


static func _closest_segments(a0: Vector3, a1: Vector3, b0: Vector3, b1: Vector3) -> Dictionary:
	var da := a1 - a0
	var db := b1 - b0
	var r := a0 - b0
	var a := da.dot(da)
	var e := db.dot(db)
	var f := db.dot(r)
	var s := 0.0
	var t := 0.0
	if a <= 1e-6 and e <= 1e-6:
		return {"dist": a0.distance_to(b0), "p1": a0, "p2": b0}
	if a <= 1e-6:
		t = clampf(f / e, 0.0, 1.0)
	else:
		var c := da.dot(r)
		if e <= 1e-6:
			s = clampf(-c / a, 0.0, 1.0)
		else:
			var b := da.dot(db)
			var denom := a * e - b * b
			s = clampf((b * f - c * e) / denom, 0.0, 1.0) if absf(denom) > 1e-6 else 0.0
			t = (b * s + f) / e
			if t < 0.0:
				t = 0.0
				s = clampf(-c / a, 0.0, 1.0)
			elif t > 1.0:
				t = 1.0
				s = clampf((b - c) / a, 0.0, 1.0)
	var p1 := a0 + da * s
	var p2 := b0 + db * t
	return {"dist": p1.distance_to(p2), "p1": p1, "p2": p2}


func _shield_obb_contact(defender: Node3D, segment: PackedVector3Array, pad_r: float) -> Dictionary:
	if not defender.has_method("get_equipped_offhand_id"):
		return {}
	var oid: String = str(defender.get_equipped_offhand_id())
	# Heavy rigid shields (Wood/Bone/Obsidian) halt incoming NPC blades cleanly for zero damage;
	# light leather Hide Bucklers resolve through TacticalCombat guard/parry chip and counter-stun.
	if not WeaponGeometry.SHIELDS.has(oid) or oid == "HIDE_BUCKLER":
		return {}
	# A defender must be actively raising their shield guard (or player-controlled) for the shield OBB
	# to physically intercept an incoming NPC blade; an unraised shield hanging at the side does not block.
	var guarding: bool = float(defender.get("_npc_guard_remaining")) > 0.0 or defender.get("is_player_controlled") == true
	if not guarding:
		return {}
	var pad := Vector3.ONE * 0.17
	var sspec := WeaponGeometry.shield_spec(oid)
	var half: Vector3 = (sspec["half_extents"] as Vector3) + pad
	var off_v: Vector3 = sspec["offset"] as Vector3
	var segs: Array = [[segment[0], segment[1]]]
	if _previous.size() == 2:
		segs.append([_previous[1], segment[1]])
		segs.append([_previous[0], segment[0]])
	# Tier A uses exact live Jolt physical hand transform; Tier B/C uses analytical defender-frame shield OBB
	# (zero Skeleton3D dirty bone flushes during crowd melee sweeps).
	var def_b := defender.global_basis
	var hand_xf := Transform3D.IDENTITY
	var pb: Variant = defender._physical_body
	if pb != null and is_instance_valid(pb) and pb.built:
		var hl_pos: Vector3 = pb.hand_l_world_transform().origin
		if guarding:
			hl_pos += (-def_b.z) * 0.14 + Vector3.UP * 0.10
		hand_xf = Transform3D(def_b, hl_pos)
	else:
		var sh_pos := defender.global_position + def_b * (Vector3(-0.24, 1.18, -0.34) if guarding else Vector3(-0.34, 1.02, -0.18))
		hand_xf = Transform3D(def_b, sh_pos)
	var box_xf := Transform3D(hand_xf.basis.orthonormalized(), hand_xf * Vector3(off_v.x, off_v.y, -absf(off_v.z)))
	var inv_b := box_xf.affine_inverse()
	for seg_pair: Array in segs:
		var hit_b := _segment_aabb(inv_b * (seg_pair[0] as Vector3), inv_b * (seg_pair[1] as Vector3), -half, half)
		if not hit_b.is_empty():
			return {
				"point": box_xf * (hit_b["point"] as Vector3),
				"normal": (box_xf.basis * (hit_b["normal"] as Vector3)).normalized(),
			}
	return {}


static func _bystander_cylinder_contact(cand: Node3D, segment: PackedVector3Array, pad: float) -> Dictionary:
	var cpos := cand.global_position
	var y_lo := cpos.y + 0.15
	var y_hi := cpos.y + 1.75
	var seg_a := segment[0]
	var seg_b := segment[1]
	if maxf(seg_a.y, seg_b.y) < y_lo or minf(seg_a.y, seg_b.y) > y_hi:
		return {}
	var r := 0.34 + pad
	var ax := seg_a.x - cpos.x
	var az := seg_a.z - cpos.z
	var dx := seg_b.x - seg_a.x
	var dz := seg_b.z - seg_a.z
	var d2 := dx * dx + dz * dz
	var t := 0.0 if d2 < 1e-6 else clampf(-(ax * dx + az * dz) / d2, 0.0, 1.0)
	var px := ax + dx * t
	var pz := az + dz * t
	if px * px + pz * pz > r * r:
		return {}
	var pt := seg_a.lerp(seg_b, t)
	if pt.y < y_lo or pt.y > y_hi:
		return {}
	var n := Vector3(px, 0.0, pz)
	n = n.normalized() if n.length_squared() > 1e-6 else Vector3.UP
	return {"target": cand, "point": pt, "entry": pt, "normal": n, "zone": GameData.HitZone.TORSO, "bone": -1}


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


## The weapon may meet the rider or the mount. The nearer surface stops it.
func _first_sweep(rig: Node3D, mount: Node3D, segment: PackedVector3Array, padding: float) -> Dictionary:
	var rider_hit := _sweep_body(target, rig, segment, padding)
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


func _sweep_body(cand: Node3D, rig: Node3D, segment: PackedVector3Array, padding: float) -> Dictionary:
	var hit := _contact(cand, rig, segment[0], segment[1], padding)
	if not hit.is_empty() or _previous.is_empty():
		return hit
	# Check both moving ends and an intermediate shaft when the weapon crosses its own width within a tick.
	var a := _previous[0]
	var b := _previous[1]
	if maxf(a.distance_squared_to(segment[0]), b.distance_squared_to(segment[1])) <= 0.10 * 0.10:
		return {}
	hit = _contact(cand, rig, a, segment[0], padding)
	if hit.is_empty():
		hit = _contact(cand, rig, b, segment[1], padding)
	if hit.is_empty():
		hit = _contact(cand, rig, a.lerp(segment[0], 0.5), b.lerp(segment[1], 0.5), padding)
	return hit


func _contact(cand: Node3D, rig: Node3D, from: Vector3, to: Vector3, padding: float) -> Dictionary:
	var pb: Variant = cand.get("_physical_body") if is_instance_valid(cand) else null
	if pb != null and is_instance_valid(pb) and pb.built:
		var phit: Dictionary = pb.resolve_physical_contact(from, to, padding)
		if not phit.is_empty():
			return phit
	if rig != null:
		return rig.resolve_body_contact(from, to, padding, pb)
	return cand.projectile_contact(from, to)
