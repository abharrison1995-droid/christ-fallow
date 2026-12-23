extends RefCounted
## K1c upgraded enemy melee AI: weapon-appropriate multi-angle attacks, active directional blocking
## and parrying against physical weapons, reactive weapon-reach spacing, and readable feints.
## Stateless helper loaded via preload() with no class_name so dependencies remain acyclic.

const Scaling = preload("res://scripts/core/enemy_scaling.gd")
const WeaponGeometry = preload("res://scripts/entities/weapon_geometry.gd")
const Armour = preload("res://scripts/entities/physical_armour.gd")
const FEINT_WINDUP_SEC := 0.18
const FEINT_COOLDOWN_SEC := 4.8
const FEINT_MIN_STAMINA := 34.0
const FEINT_MIN_RANK := 3

static var _duel_rng: RandomNumberGenerator = null


static func _next_randf() -> float:
	if _duel_rng == null:
		_duel_rng = RandomNumberGenerator.new()
		_duel_rng.seed = 0x4B3143
	return _duel_rng.randf()


## Classifies a weapon id into its melee fighting family.
static func weapon_family(weapon_id: String, weapon_def: Dictionary = {}) -> String:
	match WeaponGeometry.spec_for(weapon_id).get("frame", weapon_id):
		"STONE_SPEAR", "GREAT_SPEAR", "BARBED_JAVELIN":
			return "SPEAR"
		"WAR_CLUB", "WOODEN_CLUB", "GLOOM_CLUB":
			return "CLUB"
		"OBSIDIAN_CLEAVER":
			return "CLEAVER"
		"FLINT_DIRK", "DEEP_SHIV":
			return "KNIFE"
		"UNARMED", "":
			return "UNARMED"
	var anim: String = str(weapon_def.get("attack_anim", ""))
	if anim == "SPEAR_THRUST" or anim == "LEADER_CLEAVE":
		return "SPEAR"
	if anim == "HEAVY_SMASH":
		return "CLUB"
	if anim == "DUAL_SLASH":
		return "KNIFE"
	return "CLUB"


## Picks a weapon-appropriate attack angle, clip, targeted bone, and swing-plane tilt.
## Higher-rank fighters read the target's guard zone and steer strikes toward open angles.
static func pick_attack_profile(attacker: Node3D, target: Node3D, weapon_def: Dictionary, forced_angle: String = "") -> Dictionary:
	var wid: String = str(weapon_def.get("id", "UNARMED"))
	var family := weapon_family(wid, weapon_def)
	var rank: int = maxi(1, int(attacker.get("melee_rank")))
	var skill := clampf(float(rank - 1) / 4.0, 0.0, 1.0)
	var last_angle: String = str(attacker.get("_duel_last_angle"))
	var target_guard: String = _read_target_guard_zone(target)

	var gap := ""
	if rank >= 3 and is_instance_valid(target) and target.has_method("get_equipped_armor_id") and Armour.active(target):
		gap = Armour.gap(target)
	var angle := forced_angle
	if angle.is_empty() and family == "SPEAR" and not gap.is_empty():
		angle = "LOW_THRUST" if gap == "UpperLeg.L" else "THRUST"
	if angle.is_empty():
		var candidates: Array[Array] = []
		match family:
			"SPEAR":
				candidates = [
					["THRUST", 0.56],
					["LOW_THRUST", 0.26 + (0.22 if target_guard == "HIGH" else 0.0)],
					["SIDE_R", 0.18 + (0.20 if target_guard == "LEFT" else 0.0)],
				]
			"CLUB":
				candidates = [
					["OVERHEAD", 0.38 + (0.12 if target_guard == "LOW" else 0.0)],
					["SIDE_R", 0.34 + (0.22 if target_guard == "LEFT" else 0.0)],
					["SIDE_L", 0.28 + (0.22 if target_guard == "RIGHT" else 0.0)],
				]
			"CLEAVER":
				candidates = [
					["OVERHEAD", 0.50 + (0.18 if target_guard == "LOW" else 0.0)],
					["SIDE_R", 0.30 + (0.18 if target_guard == "LEFT" else 0.0)],
					["LOW_CUT", 0.20 + (0.24 if target_guard == "HIGH" else 0.0)],
				]
			"KNIFE":
				candidates = [
					["THRUST", 0.22],
					["SIDE_L", 0.25 + (0.20 if target_guard == "RIGHT" else 0.0)],
					["SIDE_R", 0.25 + (0.20 if target_guard == "LEFT" else 0.0)],
					["LOW_CUT", 0.28 + (0.24 if target_guard == "HIGH" else 0.0)],
				]
			_:
				candidates = [
					["JAB_L", 0.50],
					["HOOK_R", 0.50],
				]
		# Discourage repeating the exact same angle back-to-back so duels stay varied and readable.
		var total_w := 0.0
		for row in candidates:
			if str(row[0]) == last_angle:
				row[1] = float(row[1]) * lerpf(0.45, 0.22, skill)
			total_w += float(row[1])
		var pick := _next_randf() * maxf(total_w, 0.001)
		var acc := 0.0
		angle = str(candidates[0][0])
		for row in candidates:
			acc += float(row[1])
			if pick <= acc:
				angle = str(row[0])
				break

	attacker.set("_duel_last_angle", angle)
	var profile := _build_profile(family, wid, weapon_def, angle)
	if not gap.is_empty():
		profile["gap"] = gap
		profile["aim_local"] = Vector3.ZERO
	return profile


static func _build_profile(family: String, wid: String, weapon_def: Dictionary, angle: String) -> Dictionary:
	var default_anim := str(weapon_def.get("attack_anim", "TOOL_SWING"))
	var action := default_anim
	var bone := "Chest"
	var aim_local := Vector3.ZERO
	var swing_tilt := 0.0
	var heavy := default_anim == "HEAVY_SMASH"
	var windup_mult := 1.0
	var incoming_zone := "CENTER"

	match angle:
		"THRUST":
			action = default_anim
			bone = "Chest"
			aim_local = Vector3(0.0, 0.02, 0.0)
			swing_tilt = 0.0
			heavy = false
			windup_mult = 1.0
			incoming_zone = "CENTER"
		"LOW_THRUST":
			action = default_anim
			bone = "Spine"
			aim_local = Vector3(0.04, -0.06, 0.0)
			swing_tilt = -0.22
			heavy = false
			windup_mult = 1.0
			incoming_zone = "LOW"
		"OVERHEAD":
			action = default_anim
			bone = "Chest"
			aim_local = Vector3(0.0, 0.14, 0.0)
			swing_tilt = 0.0
			heavy = true
			windup_mult = 1.0
			incoming_zone = "HIGH"
		"SIDE_R":
			action = default_anim
			bone = "Chest"
			aim_local = Vector3(-0.08, 0.03, 0.0)
			swing_tilt = -0.35
			heavy = false
			windup_mult = 1.0
			incoming_zone = "LEFT"
		"SIDE_L":
			action = default_anim
			bone = "Chest"
			aim_local = Vector3(0.08, 0.03, 0.0)
			swing_tilt = 0.38
			heavy = false
			windup_mult = 1.0
			incoming_zone = "RIGHT"
		"LOW_CUT":
			action = default_anim
			bone = "Spine"
			aim_local = Vector3(-0.06, -0.06, 0.0)
			swing_tilt = -0.28
			heavy = false
			windup_mult = 1.0
			incoming_zone = "LOW"
		"JAB_L":
			action = "UNARMED_PUNCH"
			bone = "Head"
			aim_local = Vector3(0.10, 0.14, 0.0)
			swing_tilt = 0.18
			heavy = false
			windup_mult = 0.92
			incoming_zone = "RIGHT"
		"HOOK_R":
			action = "UNARMED_PUNCH"
			bone = "Chest"
			aim_local = Vector3(-0.14, 0.06, 0.0)
			swing_tilt = -0.24
			heavy = false
			windup_mult = 0.96
			incoming_zone = "LEFT"

	# Short wrist-led knife cuts versus a committed diagonal or overhead chop.
	if family == "KNIFE":
		windup_mult = 0.82 if angle == "THRUST" else 0.88
		swing_tilt *= 1.35
	elif family == "CLEAVER":
		heavy = angle != "LOW_CUT"
		windup_mult = 1.14 if heavy else 1.0
		if angle == "SIDE_R":
			swing_tilt = -0.70
			aim_local.y = 0.10

	return {
		"angle": angle,
		"action": action,
		"bone": bone,
		"aim_local": aim_local,
		"swing_tilt": swing_tilt,
		"heavy": heavy,
		"windup_mult": windup_mult,
		"incoming_zone": incoming_zone,
		"family": family,
	}


static func _player_controller() -> Node:
	var loop := Engine.get_main_loop()
	if loop is SceneTree and (loop as SceneTree).root != null:
		var gs := (loop as SceneTree).root.get_node_or_null("GameState")
		if gs != null:
			var pc: Variant = gs.get("player_controller")
			if pc != null and is_instance_valid(pc):
				return pc as Node
	return null


## Determines the directional guard quadrant a defender should raise to intercept a threat's weapon.
static func compute_directional_guard(defender: Node3D, threat: Node3D) -> String:
	if not is_instance_valid(defender) or not is_instance_valid(threat):
		return "CENTER"
	# 1. Reading the Chieftain's live K1b solid weapon position in defender body frame.
	if threat.get("is_player_controlled") == true:
		var pc := _player_controller()
		if pc != null:
			var combat: Variant = pc.get("_chieftain_combat")
			if combat != null and combat.solid != null and combat.solid.any_active():
				var solid: RefCounted = combat.solid
				if solid.thrust_held:
					return "CENTER"
				var side := 1 if solid.arm_active[1] else 0
				var tip_w: Vector3 = solid.world_tip[side]
				if tip_w != Vector3.ZERO:
					var local_pt := defender.to_local(tip_w)
					if local_pt.y > 1.52:
						return "HIGH"
					if local_pt.y < 0.86:
						return "LOW"
					# Defender's +X is defender's RIGHT (facing -Z); -X is defender's LEFT (shield side).
					if local_pt.x < -0.18:
						return "LEFT"
					if local_pt.x > 0.18:
						return "RIGHT"
					return "CENTER"
	# 2. Reading an NPC attacker's committed swing angle.
	var swing: Variant = threat.get("_npc_melee_swing")
	if swing != null:
		var inc := str(swing.get("incoming_zone"))
		if not inc.is_empty():
			return inc
	return "CENTER"


## True when a defender's raised directional guard aligns with an incoming strike quadrant.
static func guard_covers_zone(guard_zone: String, incoming_zone: String) -> bool:
	if guard_zone.is_empty() or incoming_zone.is_empty():
		return true
	if guard_zone == "CENTER" or incoming_zone == "CENTER":
		return guard_zone == "CENTER" or incoming_zone == "CENTER" or guard_zone == "LEFT"
	return guard_zone == incoming_zone


## Classifies an incoming Chieftain solid weapon strike into the defender's quadrant for directional guard checks.
static func incoming_zone_from_point(defender: Node3D, contact_point: Vector3, is_thrust: bool = false) -> String:
	if is_thrust or not is_instance_valid(defender):
		return "CENTER"
	var local_pt := defender.to_local(contact_point)
	if local_pt.y > 1.52:
		return "HIGH"
	if local_pt.y < 0.86:
		return "LOW"
	if local_pt.x < -0.16:
		return "LEFT"
	if local_pt.x > 0.16:
		return "RIGHT"
	return "CENTER"


## Decides if an experienced warrior (rank 3+) opens with a short readable feint before switching angles.
static func try_start_feint(attacker: Node3D, target: Node3D, weapon_def: Dictionary, roll: float = -1.0) -> Dictionary:
	if not is_instance_valid(attacker) or not is_instance_valid(target):
		return {}
	if attacker.get("is_player_controlled") == true or attacker.get("_mounted") == true or attacker.get("is_ranged_weapon") == true:
		return {}
	var skill := Scaling.skill(attacker)
	if int(attacker.get("melee_rank")) < FEINT_MIN_RANK and skill < 0.66:
		return {}
	if float(attacker.get("_duel_feint_cd")) > 0.0 or float(attacker.get("_npc_stamina")) < FEINT_MIN_STAMINA:
		return {}
	var wid := str(weapon_def.get("id", "UNARMED"))
	if wid == "UNARMED":
		return {}
	# Feint primarily when the target is actively guarding or aiming a physical weapon.
	var target_guarding := float(target.get("_npc_guard_remaining")) > 0.0
	if target.get("is_player_controlled") == true:
		var pc_f := _player_controller()
		if pc_f != null:
			var c: Variant = pc_f.get("_chieftain_combat")
			if c != null and c.solid != null and c.solid.any_active():
				target_guarding = true
	if not target_guarding:
		return {}
	var chance := 0.06 * skill + lerpf(0.18, 0.34, clampf(float(int(attacker.get("melee_rank")) - 2) / 3.0, 0.0, 1.0))
	var r := _next_randf() if roll < 0.0 else roll
	if r >= chance:
		return {}
	var family := weapon_family(wid, weapon_def)
	var bait_angle := "SIDE_R" if family != "SPEAR" else "THRUST"
	if family == "KNIFE":
		bait_angle = "SIDE_L"
	var follow_angle := "SIDE_L" if family == "CLUB" else ("LOW_THRUST" if family == "SPEAR" else "LOW_CUT")
	if family == "CLEAVER":
		follow_angle = "OVERHEAD"
	attacker.set("_duel_feint_cd", FEINT_COOLDOWN_SEC)
	attacker.set("_duel_feint_remaining", FEINT_WINDUP_SEC)
	attacker.set("_duel_feint_target", target)
	attacker.set("_duel_feint_next_angle", follow_angle)
	return {"bait_angle": bait_angle, "follow_angle": follow_angle, "duration": FEINT_WINDUP_SEC}


## Weapon-specific preferred spacing range (fraction of effective_range) for tactical footwork.
static func weapon_spacing_band(unit: Node, weapon_id: String) -> Vector2:
	var family := weapon_family(weapon_id)
	match family:
		"SPEAR":
			return Vector2(0.66, 0.96)
		"KNIFE":
			return Vector2(0.48, 0.78)
		"CLEAVER":
			return Vector2(0.56, 0.85)
		"UNARMED":
			return Vector2(0.50, 0.80)
		_:
			return Vector2(0.60, 0.88)


## Applies directional guard bone framing on top of NPC_GUARD / BLOCK_PARRY so both Tier B visuals
## and Tier A physical arm targets visibly shift to meet the incoming attack angle.
static func apply_guard_pose(skeleton: Skeleton3D, guard_zone: String, has_shield: bool) -> void:
	if skeleton == null or guard_zone.is_empty():
		return
	var yaw := 0.0
	var pitch := 0.0
	if has_shield:
		match guard_zone:
			"LEFT":
				yaw = 0.22
				pitch = 0.44
			"RIGHT":
				yaw = -0.46
				pitch = 0.40
			"HIGH":
				yaw = -0.14
				pitch = 0.68
			"LOW":
				yaw = -0.10
				pitch = 0.08
			_:
				yaw = -0.20
				pitch = 0.42
	else:
		match guard_zone:
			"LEFT":
				yaw = 0.34
				pitch = 0.16
			"RIGHT":
				yaw = -0.34
				pitch = 0.16
			"HIGH":
				yaw = 0.04
				pitch = 0.44
			"LOW":
				yaw = 0.0
				pitch = -0.22
			_:
				yaw = 0.0
				pitch = 0.16
	var arm_bone := "UpperArm.L" if has_shield else "UpperArm.R"
	var idx := skeleton.find_bone(arm_bone)
	if idx < 0:
		return
	var parent_idx := skeleton.get_bone_parent(idx)
	var to_parent := skeleton.get_bone_global_rest(parent_idx).basis.inverse() if parent_idx >= 0 else Basis.IDENTITY
	var up_ax := (to_parent * Vector3.UP).normalized()
	var right_ax := (to_parent * Vector3.RIGHT).normalized()
	var q_off := Quaternion(up_ax, yaw) * Quaternion(right_ax, pitch)
	skeleton.set_bone_pose_rotation(idx, (q_off * skeleton.get_bone_pose_rotation(idx)).normalized())


static func _read_target_guard_zone(target: Node3D) -> String:
	if not is_instance_valid(target):
		return ""
	if float(target.get("_npc_guard_remaining")) > 0.0:
		return str(target.get("_duel_guard_zone"))
	if target.get("is_player_controlled") == true:
		var pc_g := _player_controller()
		if pc_g != null:
			var c: Variant = pc_g.get("_chieftain_combat")
			if c != null and c.solid != null and c.solid.any_active():
				var side := 1 if c.solid.arm_active[1] else 0
				var tip_w: Vector3 = c.solid.world_tip[side]
				if tip_w != Vector3.ZERO:
					var loc := target.to_local(tip_w)
					if loc.y > 1.50:
						return "HIGH"
					if loc.x < -0.15:
						return "LEFT"
					if loc.x > 0.15:
						return "RIGHT"
	return ""
