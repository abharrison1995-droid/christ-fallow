extends RefCounted
## Stateless calculations for an explicitly supplied unit and patron.

const Data = preload("res://scripts/core/game_data.gd")
const WoundRules = preload("res://scripts/core/wound_rules.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")


static func derive(input: Dictionary, patron: int, faction: Dictionary = {}) -> Dictionary:
	var lineage: int = input["lineage"]
	var is_caveman: bool = input["is_caveman"]
	var role: int = input["role"]
	var warrior_class: int = input["warrior_class"]
	var is_leader: bool = input["is_leader"]
	var is_child: bool = input["is_child"]
	var is_militia: bool = input.get("is_militia") == true
	var base_hp_stat: float = input["base_hp_stat"]
	var base_melee_stat: float = input["base_melee_stat"]
	var base_ranged_stat: float = input["base_ranged_stat"]
	var melee_rank: int = input["melee_rank"]
	var ranged_rank: int = input["ranged_rank"]
	var weapon_tier: int = input["weapon_tier"]
	var has_equipped_weapon: bool = input["has_equipped_weapon"]
	var has_armor: bool = input["has_armor"]
	var equipped_weapon_id: String = str(input.get("equipped_weapon_id", ""))
	var equipped_armor_id: String = str(input.get("equipped_armor_id", ""))
	var has_weapon_def: bool = not is_militia and equipped_weapon_id != "" and Data.WEAPON_DEFS.has(equipped_weapon_id)
	var wdef: Dictionary = Data.WEAPON_DEFS[equipped_weapon_id] if has_weapon_def else {}
	var adef: Dictionary = Data.resolve_armor_def(equipped_armor_id, has_armor, weapon_tier)
	var extra: Dictionary = input.get("extra_equipment", {})
	var pieces: Array[Dictionary] = [adef]
	for field: String in Data.EXTRA_EQUIPMENT_SLOTS:
		var catalog: Dictionary = Data.EQUIPMENT_SLOTS[field]["defs"]
		pieces.append(catalog.get(extra.get(field, "NONE"), {}))
	var armor_item_bonus := 0.0
	var armor_hp_bonus := 0.0
	var gear_move_mult := 1.0
	var zone_armor := {}
	for piece in pieces:
		var rating := float(piece.get("armor_bonus", 0.0))
		if piece.get("id") == "BONE_GUARD":
			rating += float(maxi(0, weapon_tier - 1)) * 4.0
		armor_item_bonus += rating
		armor_hp_bonus += float(piece.get("hp_bonus", 0.0))
		gear_move_mult *= float(piece.get("move_mult", 1.0))
		for zone: int in piece.get("coverage", []):
			var entry: Dictionary = zone_armor.get_or_add(zone, {"armor": 0.0, "resistance": {}})
			entry["armor"] += rating
			var resistance: Dictionary = entry["resistance"]
			var piece_resistance: Dictionary = piece.get("resistance", {})
			for type: int in piece_resistance:
				resistance[type] = 1.0 - (1.0 - float(resistance.get(type, 0.0))) * (1.0 - float(piece_resistance[type]))
	var default_weapon_id: String = Data.resolve_default_weapon_id(role, warrior_class, is_leader, is_caveman)
	var is_custom_weapon: bool = has_weapon_def and equipped_weapon_id != default_weapon_id
	var effective_has_weapon: bool = equipped_weapon_id != "UNARMED" and (has_equipped_weapon or has_weapon_def)

	var eff_lin := Data.resolve_effective_lineage(lineage, is_caveman)
	var l_data: Dictionary = Data.LINEAGE_DATA.get(eff_lin, Data.LINEAGE_DATA[Data.Lineage.CRAG_BORN])
	var role_hp_mult := 1.0
	if is_leader:
		role_hp_mult = 2.15
	elif role == Data.Role.WARRIOR:
		role_hp_mult = 1.38 if warrior_class == Data.WarriorClass.BRUTE else 1.25
	elif is_caveman:
		role_hp_mult = 1.15

	var unit_lv: int = clampi(int(input.get("unit_level", 1)), 1, 10)
	var max_hp := base_hp_stat * role_hp_mult * float(l_data["hp_mult"]) + float(melee_rank) * 10.0 + float(unit_lv - 1) * 2.5
	if is_child:
		max_hp *= 0.60
	max_hp *= PerkSystem.get_unit_hp_mult(faction, is_leader)
	max_hp += armor_hp_bonus

	var move_speed := 5.8 * float(l_data["speed_mult"])
	if role == Data.Role.WARRIOR:
		if warrior_class == Data.WarriorClass.KNIFE_RAIDER:
			move_speed *= 1.15
		elif warrior_class == Data.WarriorClass.JAVELINEER:
			move_speed *= 1.08
		elif warrior_class == Data.WarriorClass.SLINGER:
			move_speed *= 1.08
		elif warrior_class == Data.WarriorClass.BRUTE:
			move_speed *= 0.94
	if is_leader:
		move_speed *= 1.12
	move_speed *= PerkSystem.get_move_speed_mult(faction)
	move_speed *= gear_move_mult

	var progress := 1.0 + 0.015 * (unit_lv - 1) if input.get("campaign_enemy") == true else 1.0
	var tier_bonus := 1.0 + float(weapon_tier - 1) * 0.28
	var role_dmg_mult := 1.0
	if is_leader:
		role_dmg_mult = 1.65
	elif role == Data.Role.WARRIOR or is_caveman:
		role_dmg_mult = 1.25 if effective_has_weapon else 1.0

	var perk_dmg_mult: float = progress * PerkSystem.get_unit_damage_mult(faction, is_leader, role == Data.Role.WARRIOR)
	var close_quarters_damage := base_melee_stat * role_dmg_mult * tier_bonus * float(l_data["melee_mult"]) * (1.0 + float(melee_rank) * 0.10) * perk_dmg_mult
	var ranged_attack_damage := base_ranged_stat * role_dmg_mult * tier_bonus * float(l_data["ranged_mult"]) * (1.0 + float(ranged_rank) * 0.10) * perk_dmg_mult
	var unarmed_attack_damage := clampf(base_melee_stat * 0.36 * float(l_data["melee_mult"]), 3.0, 7.5)
	if is_child:
		unarmed_attack_damage *= 0.50

	var attack_damage: float
	var attack_range: float
	var attack_cooldown_max: float
	var is_ranged: bool = false
	var projectile_type: String = ""
	if warrior_class == Data.WarriorClass.ARCHER and (role == Data.Role.WARRIOR or is_leader):
		attack_damage = ranged_attack_damage
		attack_range = 17.5 * (1.28 if lineage == Data.Lineage.STALKER else 1.0)
		attack_cooldown_max = 1.25 / float(l_data["attack_speed_mult"])
		is_ranged = true
		projectile_type = "ARROW"
	elif warrior_class == Data.WarriorClass.JAVELINEER and (role == Data.Role.WARRIOR or is_leader):
		attack_damage = ranged_attack_damage * 0.72 + close_quarters_damage * 0.42
		attack_range = 11.5 * (1.15 if lineage == Data.Lineage.STALKER else 1.0)
		attack_cooldown_max = 1.30 / float(l_data["attack_speed_mult"])
		is_ranged = true
		projectile_type = "JAVELIN"
	elif warrior_class == Data.WarriorClass.SLINGER and (role == Data.Role.WARRIOR or is_leader):
		attack_damage = ranged_attack_damage * 0.88
		attack_range = 14.5 * (1.15 if lineage == Data.Lineage.STALKER else 1.0)
		attack_cooldown_max = 0.95 / float(l_data["attack_speed_mult"])
		is_ranged = true
		projectile_type = "SLING_STONE"
	elif warrior_class == Data.WarriorClass.BRUTE and (role == Data.Role.WARRIOR or is_caveman):
		attack_damage = close_quarters_damage * 1.38
		attack_range = 2.45
		attack_cooldown_max = 1.32 / float(l_data["attack_speed_mult"])
	elif warrior_class == Data.WarriorClass.KNIFE_RAIDER and (role == Data.Role.WARRIOR or is_leader):
		attack_damage = close_quarters_damage * 0.92
		attack_range = 1.9
		attack_cooldown_max = 0.65 / float(l_data["attack_speed_mult"])
	else:
		# Spearman or default
		attack_damage = close_quarters_damage * 1.12
		attack_range = 2.75
		attack_cooldown_max = 1.02 / float(l_data["attack_speed_mult"])

	var armor := float(l_data["armor_bonus"]) + armor_item_bonus
	if warrior_class == Data.WarriorClass.SPEARMAN and role == Data.Role.WARRIOR:
		armor += 3.0
	armor += PerkSystem.get_unit_armor_bonus(faction, is_leader, role == Data.Role.WARRIOR)

	if is_custom_weapon:
		var w_is_ranged: bool = bool(wdef.get("is_ranged", false))
		var w_proj: String = str(wdef.get("projectile_type", ""))
		var w_dmg_mult: float = float(wdef.get("dmg_mult", 1.0))
		var class_was_ranged: bool = (warrior_class == Data.WarriorClass.ARCHER or warrior_class == Data.WarriorClass.JAVELINEER or warrior_class == Data.WarriorClass.SLINGER) and (role == Data.Role.WARRIOR or is_leader)
		if w_is_ranged:
			if w_proj == "JAVELIN":
				attack_damage = (ranged_attack_damage * 0.72 + close_quarters_damage * 0.42) * w_dmg_mult
			else:
				attack_damage = ranged_attack_damage * w_dmg_mult
		elif not w_is_ranged and class_was_ranged:
			attack_damage = close_quarters_damage * 1.12 * w_dmg_mult
		else:
			attack_damage *= w_dmg_mult
		var w_range: float = float(wdef.get("range_override", 0.0))
		if w_range > 0.0:
			attack_range = w_range
			if w_proj == "ARROW" and lineage == Data.Lineage.STALKER:
				attack_range *= 1.28
			elif w_proj == "JAVELIN" and lineage == Data.Lineage.STALKER:
				attack_range *= 1.15
		attack_cooldown_max = float(wdef.get("cooldown_override", attack_cooldown_max * float(wdef.get("cooldown_mult", 1.0))))
		move_speed *= float(wdef.get("move_mult", 1.0))
		armor += float(wdef.get("armor_bonus", 0.0))
		is_ranged = w_is_ranged
		projectile_type = w_proj

	if is_militia:
		attack_damage = maxf(5.0, unarmed_attack_damage * 1.5)
		attack_range = 1.9
		attack_cooldown_max = 1.15 / float(l_data["attack_speed_mult"])
		is_ranged = false
		projectile_type = ""

	if input.get("archetype", "") == Data.FLINTMASK_SCOUT:
		max_hp = Data.FLINTMASK_STATS["hp"]
		move_speed = Data.FLINTMASK_STATS["speed"]
		attack_damage = Data.FLINTMASK_STATS["damage"]
		attack_range = Data.FLINTMASK_STATS["reach"]
		attack_cooldown_max = Data.FLINTMASK_STATS["cooldown"]
		armor = Data.FLINTMASK_STATS["armor"]
		armor_item_bonus = 0.0
		zone_armor.clear()
		is_ranged = false
		projectile_type = ""

	if patron == Data.PatronGod.FEN_ROR:
		move_speed *= 1.20
	elif patron == Data.PatronGod.VALK_TOR and (warrior_class == Data.WarriorClass.SPEARMAN or warrior_class == Data.WarriorClass.JAVELINEER):
		attack_damage *= 1.25
	elif patron == Data.PatronGod.KRAG_UL:
		armor += 6.0

	var is_arena_champion: bool = bool(input.get("is_arena_champion", false))
	if is_arena_champion and not is_child and not is_caveman:
		max_hp += 15.0
		close_quarters_damage *= 1.10
		ranged_attack_damage *= 1.10
		attack_damage *= 1.10

	var wounds: Dictionary = input.get("combat_wounds", {})
	if wounds.has("arm_days"):
		attack_damage *= WoundRules.ARM_DAMAGE_MULT
		close_quarters_damage *= WoundRules.ARM_DAMAGE_MULT
		ranged_attack_damage *= WoundRules.ARM_DAMAGE_MULT
		unarmed_attack_damage *= WoundRules.ARM_DAMAGE_MULT
		attack_cooldown_max *= WoundRules.ARM_COOLDOWN_MULT
	if wounds.has("leg_days"):
		move_speed *= WoundRules.LEG_SPEED_MULT

	return {
		"max_hp": max_hp,
		"move_speed": move_speed,
		"close_quarters_damage": close_quarters_damage,
		"ranged_attack_damage": ranged_attack_damage,
		"unarmed_attack_damage": unarmed_attack_damage,
		"attack_damage": attack_damage,
		"attack_range": attack_range,
		"attack_cooldown_max": attack_cooldown_max,
		"armor": armor,
		"armor_item_bonus": armor_item_bonus,
		"zone_armor": zone_armor,
		"is_ranged": is_ranged,
		"projectile_type": projectile_type,
	}


static func mitigated_damage(raw: float, armor: float) -> float:
	return maxf(2.0, raw - armor * 0.45)


static func zoned_damage(raw: float, intrinsic_armor: float, armor_def: Dictionary,
		damage_type: int, zone: Data.HitZone) -> float:
	var zone_weight := 1.0
	match zone:
		Data.HitZone.HEAD:
			zone_weight = 1.35
		Data.HitZone.ARMS, Data.HitZone.LEGS:
			zone_weight = 0.80
	var resistance := 0.0
	var rating := 0.0
	if armor_def.has("coverage"):
		# Single-piece callers supply their base armor separately.
		if zone in armor_def["coverage"]:
			resistance = float(armor_def["resistance"].get(damage_type, 0.0))
	else:
		var entry: Dictionary = armor_def.get(zone, {})
		var by_type: Dictionary = entry.get("resistance", {})
		resistance = float(by_type.get(damage_type, 0.0))
		rating = float(entry.get("armor", 0.0))
	return mitigated_damage(raw * zone_weight * (1.0 - resistance), intrinsic_armor + rating)
