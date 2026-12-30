extends RefCounted

const WeaponGeometry = preload("res://scripts/entities/weapon_geometry.gd")


static func shield(band: int, fallback: String = "shield_block") -> String:
	if not "--shield-audio" in OS.get_cmdline_user_args():
		return fallback
	if band >= WeaponGeometry.StrengthBand.HEAVY:
		return "shield_impact_heavy"
	if band == WeaponGeometry.StrengthBand.LIGHT:
		return "shield_impact_light"
	return "shield_impact_medium"


static func family(weapon: Dictionary, unarmed: bool) -> String:
	if unarmed:
		return "fist"
	match str(weapon.get("id", "")):
		"CRUDE_CLUB", "WOODEN_CLUB":
			return "club"
		"STONE_CLUB", "WAR_CLUB":
			return "stone_club"
		"CRUDE_SPEAR", "STONE_SPEAR", "GREAT_SPEAR", "ANIMAL_TOOTH_SPEAR", "DINO_TOOTH_SPEAR":
			return "spear"
		"CRUDE_CLEAVER", "FLINT_CLEAVER", "CRAFTED_FLINT_CLEAVER", "BONE_CLEAVER", "OBSIDIAN_CLEAVER":
			return "cleaver"
		"HUNTING_BOW":
			return "arrow"
	return ""


static func cue(bank: String, weapon: Dictionary, heavy: bool, mitigated: float, max_hp: float) -> String:
	if weapon.has("strength_band"):
		var band := int(weapon["strength_band"])
		if band >= WeaponGeometry.StrengthBand.HEAVY:
			return bank + "_impact_heavy"
		if band == WeaponGeometry.StrengthBand.BRISK:
			return bank + "_impact_medium"
		return bank + "_impact_light"
	if heavy or mitigated >= maxf(max_hp * 0.16, 1.0):
		return bank + "_impact_heavy"
	if mitigated >= maxf(max_hp * 0.08, 1.0):
		return bank + "_impact_medium"
	return bank + "_impact_light"
