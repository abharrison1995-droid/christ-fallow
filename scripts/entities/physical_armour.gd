extends RefCounted
## Physical contact only. UnitStats still owns all HP resistance, including feet.
const GameData = preload("res://scripts/core/game_data.gd")
const TRANSFER := [1.0, 0.90, 0.74, 0.58]


static func active(unit) -> bool:
	return is_instance_valid(unit._physical_body) and unit._physical_body.built


static func tier(id: String) -> int:
	match id:
		"BONE_HELM", "BONE_GUARD", "BONE_GREAVES":
			return 2
		"OBSIDIAN_HELM", "OBSIDIAN_PLATE", "OBSIDIAN_GREAVES":
			return 3
		"HIDE_TUNIC", "HIDE_HOOD", "HIDE_LEGGINGS", "PELT_MANTLE":
			return 1
	return 0


static func piece(unit, bone: String) -> String:
	match bone.get_slice(".", 0):
		"Head":
			return unit.equipped_head_id
		"UpperLeg", "LowerLeg":
			return unit.equipped_legs_id
		"Chest", "Hips", "Spine", "UpperArm":
			return unit.get_equipped_armor_id()
	return "NONE" # Forearms are a physical gap, even with full plate.


static func gap(unit) -> String:
	if tier(unit.get_equipped_armor_id()) < 2:
		return "Chest" if tier(unit.equipped_head_id) >= 2 else ""
	if tier(unit.equipped_head_id) < 2:
		return "Head"
	return "UpperLeg.L" if tier(unit.equipped_legs_id) < 2 else "LowerArm.R"


static func swing_cost(unit) -> float:
	if not active(unit):
		return 0.0
	var load_units := 2 * maxi(0, tier(unit.get_equipped_armor_id()) - 1)
	load_units += maxi(0, tier(unit.equipped_head_id) - 1) + maxi(0, tier(unit.equipped_legs_id) - 1)
	return load_units * 0.25


static func slide(material: int, heavy: bool, blunt: bool, velocity: Vector3, normal: Vector3) -> Vector3:
	if material < 2 or (heavy and material < 3) or not normal.is_normalized():
		return Vector3.ZERO
	var limit := 0.20 if blunt else 0.42
	if heavy:
		limit *= 0.65
	if absf(velocity.normalized().dot(normal)) > limit:
		return Vector3.ZERO
	return velocity.slide(normal) * 0.55


static func glance(unit, contact: Dictionary, weapon: Dictionary, heavy: bool, velocity: Vector3) -> Vector3:
	if not contact.has("part_index"):
		return Vector3.ZERO
	var material := tier(piece(unit, contact.bone_name))
	var blunt: bool = weapon.get("damage_type", GameData.DamageType.BLUNT) == GameData.DamageType.BLUNT
	return slide(material, heavy, blunt, velocity, contact.normal)
