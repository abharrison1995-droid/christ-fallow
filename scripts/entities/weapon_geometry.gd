extends RefCounted
## K1b / Job 31 shared per-weapon physical geometry, weight, grip, speed-cap and momentum-band table.
## Stateless; loaded via preload() with no class_name so the dependency graph stays acyclic.

const PerkSystem = preload("res://scripts/core/perk_system.gd")

## Strength bands produced from real head momentum at contact (slow / brisk / full).
enum StrengthBand { NONE = 0, LIGHT = 1, BRISK = 2, HEAVY = 3 }

## Level scaling bounds (owner 17 Dec: gradual per-level hit-force and arm-strength scaling).
const FORCE_BONUS_PER_LEVEL := 0.055
const MAX_FORCE_LEVEL_BONUS := 0.55
const SPEED_BONUS_PER_LEVEL := 0.025
const MAX_SPEED_LEVEL_BONUS := 0.25

## Per-weapon physical specs in metres, kilograms and radians/sec.
## Job 31 populates mesh-derived grip poses and dimensions for remaining weapons on top of this table.
const WEAPONS := {
	"UNARMED": {
		"id": "UNARMED",
		"is_fist": true,
		"supports_two_hand": false,
		"requires_two_hand": false,
		"mass_kg": 0.65,
		"effective_mass": 0.90,
		"two_hand_mass_mult": 1.0,
		"length_m": 0.14,
		"tip_ahead_m": 0.08,
		"butt_behind_m": 0.06,
		"visual_scale": 1.0,
		"haft_radius": 0.052,
		"head_radius": 0.062,
		"grip_offset_1h": Vector3.ZERO,
		"second_grip_offset": 0.0,
		"arm_reach_m": 0.50,
		"arm_speed_cap": 15.5,
		"hand_speed_cap": 9.8,
		"accel_rate": 46.0,
		"two_hand_speed_mult": 1.0,
		"thrust_speed_mult": 1.12,
		"thrust_depth_m": 0.22,
		"min_speed": 1.2,
		"brisk_momentum": 3.4,
		"heavy_momentum": 6.4,
		"full_momentum": 9.6,
		"knockback_base": 4.4,
		"fp_hand_base": Vector3(0.16, -0.17, -0.34),
		"fp_left_base": Vector3(-0.16, -0.17, -0.34),
		"fp_reach_m": 0.52,
	},
	"STONE_SPEAR": {
		"id": "STONE_SPEAR",
		"is_fist": false,
		"supports_two_hand": true,
		"requires_two_hand": false,
		"mass_kg": 1.15,
		"effective_mass": 1.45,
		"two_hand_mass_mult": 1.24,
		# Owner 16 Dec: shorter one-handed balance (~1.74 m overall, 1.16 m ahead of Hand.R, 0.58 m butt)
		# so one-handed swings feel nimble, the butt clears the torso, and thrusts read cleanly.
		"length_m": 1.74,
		"tip_ahead_m": 1.16,
		"butt_behind_m": 0.58,
		"visual_scale": 0.86,
		"haft_radius": 0.024,
		"head_radius": 0.044,
		"grip_offset_1h": Vector3(0.0, 0.06, 0.0),
		"second_grip_offset": 0.22,
		"arm_reach_m": 0.50,
		"arm_speed_cap": 11.2,
		"hand_speed_cap": 8.4,
		"accel_rate": 38.0,
		"two_hand_speed_mult": 1.16,
		"thrust_speed_mult": 1.28,
		"thrust_depth_m": 0.36,
		"min_speed": 1.3,
		"brisk_momentum": 6.8,
		"heavy_momentum": 15.2,
		"full_momentum": 22.4,
		"knockback_base": 6.8,
		"fp_hand_base": Vector3(0.18, -0.19, -0.34),
		"fp_left_base": Vector3(-0.18, -0.19, -0.34),
		"fp_reach_m": 0.44,
	},
	"WOODEN_CLUB": {
		"id": "WOODEN_CLUB",
		"is_fist": false,
		"supports_two_hand": true,
		"requires_two_hand": false,
		"mass_kg": 1.85,
		"effective_mass": 2.05,
		"two_hand_mass_mult": 1.18,
		"length_m": 0.88,
		"tip_ahead_m": 0.72,
		"butt_behind_m": 0.16,
		"visual_scale": 1.0,
		"haft_radius": 0.032,
		"head_radius": 0.072,
		"grip_offset_1h": Vector3.ZERO,
		"second_grip_offset": -0.14,
		"arm_reach_m": 0.64,
		"arm_speed_cap": 11.4,
		"hand_speed_cap": 7.6,
		"accel_rate": 30.0,
		"two_hand_speed_mult": 1.08,
		"thrust_speed_mult": 1.0,
		"thrust_depth_m": 0.24,
		"min_speed": 1.3,
		"brisk_momentum": 7.2,
		"heavy_momentum": 14.0,
		"full_momentum": 21.0,
		"knockback_base": 7.4,
		"fp_hand_base": Vector3(0.18, -0.19, -0.34),
		"fp_left_base": Vector3(-0.18, -0.19, -0.34),
		"fp_reach_m": 0.42,
	},
	"WAR_CLUB": {
		"id": "WAR_CLUB",
		"is_fist": false,
		"supports_two_hand": true,
		"requires_two_hand": true,
		"mass_kg": 2.60,
		"effective_mass": 2.75,
		"two_hand_mass_mult": 1.22,
		"length_m": 1.04,
		"tip_ahead_m": 0.84,
		"butt_behind_m": 0.20,
		"visual_scale": 1.0,
		"haft_radius": 0.036,
		"head_radius": 0.090,
		"grip_offset_1h": Vector3.ZERO,
		"second_grip_offset": -0.16,
		"arm_reach_m": 0.64,
		"arm_speed_cap": 10.2,
		"hand_speed_cap": 6.8,
		"accel_rate": 24.0,
		"two_hand_speed_mult": 1.10,
		"thrust_speed_mult": 1.0,
		"thrust_depth_m": 0.22,
		"min_speed": 1.2,
		"brisk_momentum": 8.4,
		"heavy_momentum": 16.5,
		"full_momentum": 24.5,
		"knockback_base": 9.2,
		"fp_hand_base": Vector3(0.18, -0.19, -0.34),
		"fp_left_base": Vector3(-0.18, -0.19, -0.34),
		"fp_reach_m": 0.40,
	},
	"GREAT_SPEAR": {
		"id": "GREAT_SPEAR",
		"is_fist": false,
		"supports_two_hand": true,
		"requires_two_hand": true,
		"mass_kg": 1.95,
		"effective_mass": 2.10,
		"two_hand_mass_mult": 1.28,
		"length_m": 2.28,
		"tip_ahead_m": 1.48,
		"butt_behind_m": 0.80,
		"visual_scale": 1.0,
		"haft_radius": 0.028,
		"head_radius": 0.052,
		"grip_offset_1h": Vector3.ZERO,
		"second_grip_offset": 0.30,
		"arm_reach_m": 0.64,
		"arm_speed_cap": 11.8,
		"hand_speed_cap": 7.6,
		"accel_rate": 29.0,
		"two_hand_speed_mult": 1.16,
		"thrust_speed_mult": 1.30,
		"thrust_depth_m": 0.42,
		"min_speed": 1.3,
		"brisk_momentum": 8.2,
		"heavy_momentum": 16.0,
		"full_momentum": 23.5,
		"knockback_base": 8.2,
		"fp_hand_base": Vector3(0.18, -0.19, -0.34),
		"fp_left_base": Vector3(-0.18, -0.19, -0.34),
		"fp_reach_m": 0.44,
	},
	"FLINT_DIRK": {
		"id": "FLINT_DIRK",
		"is_fist": false,
		"supports_two_hand": false,
		"requires_two_hand": false,
		"mass_kg": 0.55,
		"effective_mass": 0.85,
		"two_hand_mass_mult": 1.0,
		"length_m": 0.42,
		"tip_ahead_m": 0.34,
		"butt_behind_m": 0.08,
		"visual_scale": 1.0,
		"haft_radius": 0.022,
		"head_radius": 0.036,
		"grip_offset_1h": Vector3.ZERO,
		"second_grip_offset": 0.0,
		"arm_reach_m": 0.50,
		"arm_speed_cap": 15.0,
		"hand_speed_cap": 9.6,
		"accel_rate": 46.0,
		"two_hand_speed_mult": 1.0,
		"thrust_speed_mult": 1.18,
		"thrust_depth_m": 0.24,
		"min_speed": 1.2,
		"brisk_momentum": 3.6,
		"heavy_momentum": 7.0,
		"full_momentum": 11.0,
		"knockback_base": 3.8,
		"fp_hand_base": Vector3(0.16, -0.17, -0.34),
		"fp_left_base": Vector3(-0.16, -0.17, -0.34),
		"fp_reach_m": 0.48,
	},
	"DEEP_SHIV": {
		"id": "DEEP_SHIV",
		"is_fist": false,
		"supports_two_hand": false,
		"requires_two_hand": false,
		"mass_kg": 0.50,
		"effective_mass": 0.80,
		"two_hand_mass_mult": 1.0,
		"length_m": 0.40,
		"tip_ahead_m": 0.32,
		"butt_behind_m": 0.08,
		"visual_scale": 1.0,
		"haft_radius": 0.022,
		"head_radius": 0.035,
		"grip_offset_1h": Vector3.ZERO,
		"second_grip_offset": 0.0,
		"arm_reach_m": 0.50,
		"arm_speed_cap": 15.0,
		"hand_speed_cap": 9.6,
		"accel_rate": 46.0,
		"two_hand_speed_mult": 1.0,
		"thrust_speed_mult": 1.18,
		"thrust_depth_m": 0.24,
		"min_speed": 1.2,
		"brisk_momentum": 3.5,
		"heavy_momentum": 6.8,
		"full_momentum": 10.6,
		"knockback_base": 3.6,
		"fp_hand_base": Vector3(0.16, -0.17, -0.34),
		"fp_left_base": Vector3(-0.16, -0.17, -0.34),
		"fp_reach_m": 0.48,
	},
	"GLOOM_CLUB": {
		"id": "GLOOM_CLUB",
		"is_fist": false,
		"supports_two_hand": true,
		"requires_two_hand": false,
		"mass_kg": 2.05,
		"effective_mass": 2.25,
		"two_hand_mass_mult": 1.18,
		"length_m": 0.92,
		"tip_ahead_m": 0.74,
		"butt_behind_m": 0.18,
		"visual_scale": 1.0,
		"haft_radius": 0.034,
		"head_radius": 0.076,
		"grip_offset_1h": Vector3.ZERO,
		"second_grip_offset": -0.14,
		"arm_reach_m": 0.58,
		"arm_speed_cap": 11.0,
		"hand_speed_cap": 7.4,
		"accel_rate": 28.0,
		"two_hand_speed_mult": 1.08,
		"thrust_speed_mult": 1.0,
		"thrust_depth_m": 0.24,
		"min_speed": 1.3,
		"brisk_momentum": 7.6,
		"heavy_momentum": 14.8,
		"full_momentum": 22.0,
		"knockback_base": 7.8,
		"fp_hand_base": Vector3(0.18, -0.19, -0.34),
		"fp_left_base": Vector3(-0.18, -0.19, -0.34),
		"fp_reach_m": 0.42,
	},
	"OBSIDIAN_CLEAVER": {
		"id": "OBSIDIAN_CLEAVER",
		"is_fist": false,
		"supports_two_hand": true,
		"requires_two_hand": true,
		"mass_kg": 2.35,
		"effective_mass": 2.55,
		"two_hand_mass_mult": 1.20,
		"length_m": 1.02,
		"tip_ahead_m": 0.82,
		"butt_behind_m": 0.20,
		"visual_scale": 1.0,
		"haft_radius": 0.034,
		"head_radius": 0.082,
		"grip_offset_1h": Vector3.ZERO,
		"second_grip_offset": -0.15,
		"arm_reach_m": 0.60,
		"arm_speed_cap": 10.6,
		"hand_speed_cap": 7.0,
		"accel_rate": 26.0,
		"two_hand_speed_mult": 1.10,
		"thrust_speed_mult": 1.0,
		"thrust_depth_m": 0.22,
		"min_speed": 1.2,
		"brisk_momentum": 8.0,
		"heavy_momentum": 15.8,
		"full_momentum": 23.8,
		"knockback_base": 8.6,
		"fp_hand_base": Vector3(0.18, -0.19, -0.34),
		"fp_left_base": Vector3(-0.18, -0.19, -0.34),
		"fp_reach_m": 0.40,
	},
	"BARBED_JAVELIN": {
		"id": "BARBED_JAVELIN",
		"is_fist": false,
		"supports_two_hand": false,
		"requires_two_hand": false,
		"mass_kg": 1.05,
		"effective_mass": 1.35,
		"two_hand_mass_mult": 1.0,
		"length_m": 1.62,
		"tip_ahead_m": 1.08,
		"butt_behind_m": 0.54,
		"visual_scale": 1.0,
		"haft_radius": 0.022,
		"head_radius": 0.040,
		"grip_offset_1h": Vector3.ZERO,
		"second_grip_offset": 0.20,
		"arm_reach_m": 0.50,
		"arm_speed_cap": 12.2,
		"hand_speed_cap": 8.8,
		"accel_rate": 40.0,
		"two_hand_speed_mult": 1.0,
		"thrust_speed_mult": 1.24,
		"thrust_depth_m": 0.34,
		"min_speed": 1.3,
		"brisk_momentum": 6.4,
		"heavy_momentum": 14.0,
		"full_momentum": 20.8,
		"knockback_base": 6.2,
		"fp_hand_base": Vector3(0.18, -0.19, -0.34),
		"fp_left_base": Vector3(-0.18, -0.19, -0.34),
		"fp_reach_m": 0.44,
	},
}

## Offhand shield physical box half-extents (metres) mounted on Hand.L.
const SHIELDS := {
	"WOOD_SHIELD": {"half_extents": Vector3(0.24, 0.30, 0.05), "offset": Vector3(0.0, 0.02, -0.06)},
	"HIDE_BUCKLER": {"half_extents": Vector3(0.21, 0.21, 0.045), "offset": Vector3(0.0, 0.02, -0.05)},
	"BONE_SHIELD": {"half_extents": Vector3(0.26, 0.32, 0.055), "offset": Vector3(0.0, 0.02, -0.06)},
}


static func spec_for(weapon_id: String) -> Dictionary:
	if WEAPONS.has(weapon_id):
		return WEAPONS[weapon_id]
	return WEAPONS["UNARMED"]


static func is_melee(weapon_id: String) -> bool:
	return WEAPONS.has(weapon_id)


static func heavy_haft(weapon_id: String) -> bool:
	return bool(spec_for(weapon_id)["requires_two_hand"])


static func shield_spec(offhand_id: String) -> Dictionary:
	return SHIELDS.get(offhand_id, {})


static func chieftain_level(leader_unit: Node, state: Node = null) -> int:
	var lv := 1
	if is_instance_valid(leader_unit) and leader_unit.get("unit_level") != null:
		lv = maxi(lv, int(leader_unit.get("unit_level")))
	if is_instance_valid(state) and state.get("factions") is Dictionary:
		var factions: Dictionary = state.get("factions")
		if factions.has(0):
			lv = maxi(lv, PerkSystem.get_level(factions[0]))
	return lv


static func level_force_mult(level: int) -> float:
	return 1.0 + clampf(float(maxi(1, level) - 1) * FORCE_BONUS_PER_LEVEL, 0.0, MAX_FORCE_LEVEL_BONUS)


static func level_speed_mult(level: int) -> float:
	return 1.0 + clampf(float(maxi(1, level) - 1) * SPEED_BONUS_PER_LEVEL, 0.0, MAX_SPEED_LEVEL_BONUS)


## Computes physical momentum, strength band (1=LIGHT, 2=BRISK, 3=HEAVY), damage force multiplier
## and recipient knockback speed from the weapon's real head speed at contact.
static func evaluate_impact(weapon_id: String, head_speed: float, two_handed: bool, thrusting: bool,
		stamina_supply: float, level: int) -> Dictionary:
	var spec := spec_for(weapon_id)
	var min_speed := float(spec["min_speed"])
	if head_speed < min_speed:
		return {
			"momentum": 0.0,
			"band": StrengthBand.NONE,
			"band_name": "NONE",
			"force": 0.0,
			"knockback": 0.0,
			"stagger": 0.0,
			"level_mult": level_force_mult(level),
		}
	var eff_mass := float(spec["effective_mass"]) * (float(spec["two_hand_mass_mult"]) if two_handed else 1.0)
	# A heavy haft needs both arms for leverage. A blunt head rewards a sweep.
	if heavy_haft(weapon_id) and not two_handed:
		eff_mass *= 0.56
	var thrust_bonus := 1.0
	if thrusting and not bool(spec["is_fist"]):
		thrust_bonus = 0.78 if weapon_id in ["GLOOM_CLUB", "WAR_CLUB", "WOODEN_CLUB", "OBSIDIAN_CLEAVER"] else 1.15
	var lvl_mult := level_force_mult(level)
	var stamina_factor := lerpf(0.55, 1.0, clampf(stamina_supply, 0.0, 1.0))
	var momentum := head_speed * eff_mass * thrust_bonus * lvl_mult * stamina_factor

	var brisk_m := float(spec["brisk_momentum"])
	var heavy_m := float(spec["heavy_momentum"])
	var full_m := float(spec["full_momentum"])
	var min_m := min_speed * float(spec["effective_mass"]) * 0.55

	var band := StrengthBand.LIGHT
	var band_name := "LIGHT"
	var force := 0.36
	var kb_ratio := 0.38
	var stagger := 0.0
	if momentum < brisk_m:
		var t := clampf(inverse_lerp(min_m, brisk_m, momentum), 0.0, 1.0)
		band = StrengthBand.LIGHT
		band_name = "LIGHT"
		force = lerpf(0.32, 0.66, t)
		kb_ratio = lerpf(0.32, 0.56, t)
		stagger = 0.0
	elif momentum < heavy_m:
		var t := clampf(inverse_lerp(brisk_m, heavy_m, momentum), 0.0, 1.0)
		band = StrengthBand.BRISK
		band_name = "BRISK"
		force = lerpf(0.72, 1.12, t)
		kb_ratio = lerpf(0.64, 0.96, t)
		stagger = lerpf(0.16, 0.28, t)
	else:
		var t := clampf(inverse_lerp(heavy_m, full_m, momentum), 0.0, 1.0)
		band = StrengthBand.HEAVY
		band_name = "HEAVY"
		# Allow level scaling to carry top-end heavy strikes smoothly above 1.40 without flat clipping.
		force = lerpf(1.20, 1.56, t) + maxf(0.0, (momentum - full_m) / maxf(full_m, 1.0)) * 0.65
		force = minf(force, 2.25)
		kb_ratio = lerpf(1.04, 1.42, t) + maxf(0.0, (momentum - full_m) / maxf(full_m, 1.0)) * 0.35
		stagger = lerpf(0.34, 0.52, t)

	var knockback := float(spec["knockback_base"]) * kb_ratio * sqrt(lvl_mult)
	return {
		"momentum": momentum,
		"band": band,
		"band_name": band_name,
		"force": force,
		"knockback": knockback,
		"stagger": stagger,
		"level_mult": lvl_mult,
	}
