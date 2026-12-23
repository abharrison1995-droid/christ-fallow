extends RefCounted
## Custom Battles points model (B1, Job 19). Pure and static: no scene, no GameState.
##
## A unit costs its class base cost scaled by its level and combat rank, plus the cost of each of
## its six gear slots. Gear costs come from the craft recipes in GameData: each resource carries a
## weight and the weighted sum is rounded to the nearest POINT_STEP. Every cost is a whole multiple
## of POINT_STEP, so random fill (battle_fill.gd) can work in steps of POINT_STEP exactly.
##
## Presets T0-T3 follow the tribesman gear upgrade: T0 is a fresh warrior with the class's default
## weapon, and T1-T3 are the kits and level and rank gates of GameState.can_upgrade_tribesman_gear(),
## which reads them from here. The basic Chieftain is free on both sides; only upgrades cost.
##
## Costs, weights, the default cap and the army size are provisional picks (PLAYTESTS.md, Session 6).

const POINT_STEP := 5
const MIN_LEVEL := 1
const MAX_LEVEL := 10
const MAX_RANK := 5
## Percentage points added per level above 1 and per combat rank.
const LEVEL_STEP_PCT := 10
const RANK_STEP_PCT := 10
const TIER_COUNT := 4
## Level and combat rank of each preset tier. T1-T3 are the tribesman gear upgrade gates.
const TIER_LEVELS := [1, 2, 4, 7]
const TIER_RANKS := [0, 1, 2, 4]

## Battle points per unit of each craft resource. Unknown resources count 1.
const RESOURCE_WEIGHTS := {
	"wood": 1.0,
	"stone": 1.0,
	"food": 1.0,
	"hide": 1.5,
	"flint": 1.5,
	"bone": 2.0,
	"obsidian": 8.0,
	# Campaign cordage adds no combat power. Preserve the existing kit and random-fill budgets.
	"fiber": 0.0,
}

## Class base cost at level 1, rank 0, before gear (GameData.WarriorClass keys).
const CLASS_BASE_COSTS := {
	0: 30, # SPEARMAN
	1: 30, # KNIFE_RAIDER
	2: 35, # ARCHER
	3: 35, # BRUTE
	4: 30, # JAVELINEER
	5: 25, # SLINGER
}
const CLASS_KEYS := {
	0: "SPEARMAN",
	1: "KNIFE_RAIDER",
	2: "ARCHER",
	3: "BRUTE",
	4: "JAVELINEER",
	5: "SLINGER",
}
## The Chieftain's level and rank are priced from this base; his level 1, rank 0 self is free.
const CHIEFTAIN_LEVEL_BASE := 40
const CHIEFTAIN_ID := "CHIEFTAIN"

## Default and maximum points cap per side, and the army size bound (the battle-30 benchmark).
## Provisional until the B6 cap benchmark (Job 21) measures them.
const DEFAULT_CAP := 600
const MIN_CAP := 0
const MAX_CAP := 3000
const MAX_ARMY_UNITS := 30

const SLOTS := [
	"equipped_weapon_id",
	"equipped_offhand_id",
	"equipped_head_id",
	"equipped_armor_id",
	"equipped_legs_id",
	"equipped_feet_id",
]
## Items a battle never offers: the cave torch is a loan, and fists are not a kit.
const EXCLUDED_ITEMS := ["TORCH", "UNARMED"]


static func round_points(value: float) -> int:
	return roundi(value / float(POINT_STEP)) * POINT_STEP


## The recipe that crafts an item in a slot, or {} for a free or uncraftable item.
static func recipe_for(slot: String, item_id: String) -> Dictionary:
	if item_id.is_empty() or item_id == "NONE":
		return {}
	var key := ""
	match slot:
		"equipped_weapon_id":
			key = "weapon_id"
		"equipped_armor_id":
			key = "armor_id"
		_:
			key = "gear_id"
	for recipe_id: String in GameData.CRAFT_RECIPES:
		var recipe: Dictionary = GameData.CRAFT_RECIPES[recipe_id]
		if str(recipe.get(key, "")) != item_id:
			continue
		if key == "gear_id" and str(recipe.get("gear_field", "")) != slot:
			continue
		return recipe
	return {}


## Points for one item in one slot. "NONE" and empty slots cost nothing; an unknown or excluded item is -1.
static func gear_cost(slot: String, item_id: String) -> int:
	if item_id.is_empty() or item_id == "NONE":
		return 0
	if not GameData.EQUIPMENT_SLOTS.has(slot) or item_id in EXCLUDED_ITEMS:
		return -1
	var defs: Dictionary = GameData.EQUIPMENT_SLOTS[slot]["defs"]
	if not defs.has(item_id):
		return -1
	var recipe := recipe_for(slot, item_id)
	if recipe.is_empty():
		return -1
	var weighted := 0.0
	var costs: Dictionary = recipe.get("costs", {})
	for resource: String in costs:
		weighted += float(costs[resource]) * float(RESOURCE_WEIGHTS.get(resource, 1.0))
	return maxi(POINT_STEP, round_points(weighted))


## Items a side may put in a slot: craftable gear, plus NONE outside the weapon slot. A warrior's
## weapon must be his class's or a classless one (the Wooden Club, which the T1 Brute carries); the
## Chieftain may carry any craftable weapon.
static func legal_items(slot: String, warrior_class: int = -1, is_leader: bool = false) -> Array[String]:
	var result: Array[String] = []
	if not GameData.EQUIPMENT_SLOTS.has(slot):
		return result
	var defs: Dictionary = GameData.EQUIPMENT_SLOTS[slot]["defs"]
	for item_id: String in defs:
		if item_id == "NONE":
			if slot != "equipped_weapon_id":
				result.append(item_id)
			continue
		if gear_cost(slot, item_id) < 0:
			continue
		if slot == "equipped_weapon_id" and not is_leader:
			var item: Dictionary = defs[item_id]
			if item.has("warrior_class") and int(item["warrior_class"]) != warrior_class:
				continue
		result.append(item_id)
	return result


static func is_legal_kit(kit: Dictionary, warrior_class: int = -1, is_leader: bool = false) -> bool:
	for slot: String in SLOTS:
		var item_id := str(kit.get(slot, "NONE"))
		if not item_id in legal_items(slot, warrior_class, is_leader):
			return false
	var weapon: Dictionary = GameData.WEAPON_DEFS.get(str(kit.get("equipped_weapon_id", "")), {})
	return not (weapon.get("uses_both_hands") == true and str(kit.get("equipped_offhand_id", "NONE")) != "NONE")


static func level_factor_pct(level: int, rank: int) -> int:
	return 100 + LEVEL_STEP_PCT * (clampi(level, MIN_LEVEL, MAX_LEVEL) - 1) + RANK_STEP_PCT * clampi(rank, 0, MAX_RANK)


static func class_cost(warrior_class: int, level: int = 1, rank: int = 0) -> int:
	if not CLASS_BASE_COSTS.has(warrior_class):
		return -1
	return round_points(float(int(CLASS_BASE_COSTS[warrior_class]) * level_factor_pct(level, rank)) / 100.0)


static func kit_cost(kit: Dictionary) -> int:
	var total := 0
	for slot: String in SLOTS:
		var cost := gear_cost(slot, str(kit.get(slot, "NONE")))
		if cost < 0:
			return -1
		total += cost
	return total


## Class cost x level and rank factor, plus the six gear slots. -1 for an illegal unit.
static func unit_cost(warrior_class: int, level: int, rank: int, kit: Dictionary) -> int:
	var base := class_cost(warrior_class, level, rank)
	if base < 0 or not is_legal_kit(kit, warrior_class):
		return -1
	return base + kit_cost(kit)


## The six slots of a tier preset. T0 is a fresh warrior; T1-T3 are the tribesman gear upgrade kits.
static func tier_kit(warrior_class: int, tier: int) -> Dictionary:
	tier = clampi(tier, 0, TIER_COUNT - 1)
	var weapon_id: String = GameData.resolve_default_weapon_id(GameData.Role.WARRIOR, warrior_class, false, false)
	if tier == 0:
		return {
			"equipped_weapon_id": weapon_id,
			"equipped_offhand_id": GameData.resolve_offhand_id(weapon_id, ""),
			"equipped_head_id": "NONE",
			"equipped_armor_id": "NONE",
			"equipped_legs_id": "NONE",
			"equipped_feet_id": "NONE",
		}
	if warrior_class == GameData.WarriorClass.BRUTE:
		weapon_id = ["WOODEN_CLUB", "WAR_CLUB", "OBSIDIAN_CLEAVER"][tier - 1]
	elif warrior_class == GameData.WarriorClass.SPEARMAN and tier == 3:
		weapon_id = "GREAT_SPEAR"
	var shielded: bool = GameData.resolve_offhand_id(weapon_id, "") == "HIDE_BUCKLER"
	return {
		"equipped_weapon_id": weapon_id,
		"equipped_offhand_id": ["WOOD_SHIELD", "HIDE_BUCKLER", "BONE_SHIELD"][tier - 1] if shielded else "NONE",
		"equipped_head_id": ["NONE", "BONE_HELM", "OBSIDIAN_HELM"][tier - 1],
		"equipped_armor_id": ["HIDE_TUNIC", "BONE_GUARD", "OBSIDIAN_PLATE"][tier - 1],
		"equipped_legs_id": ["NONE", "HIDE_LEGGINGS", "OBSIDIAN_GREAVES"][tier - 1],
		"equipped_feet_id": ["HIDE_WRAPS", "PELT_BOOTS", "RIDGE_STRIDERS"][tier - 1],
	}


static func preset_id(warrior_class: int, tier: int) -> String:
	return "%s_T%d" % [CLASS_KEYS.get(warrior_class, "CLASS_%d" % warrior_class), tier]


static func preset(warrior_class: int, tier: int) -> Dictionary:
	tier = clampi(tier, 0, TIER_COUNT - 1)
	var kit := tier_kit(warrior_class, tier)
	var level: int = TIER_LEVELS[tier]
	var rank: int = TIER_RANKS[tier]
	return {
		"id": preset_id(warrior_class, tier),
		"kind": "unit",
		"warrior_class": warrior_class,
		"tier": tier,
		"level": level,
		"rank": rank,
		"kit": kit,
		"cost": unit_cost(warrior_class, level, rank, kit),
	}


## Every warrior preset a side may field, in a stable order: class, then tier.
static func roster() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for warrior_class: int in CLASS_KEYS:
		for tier in range(TIER_COUNT):
			result.append(preset(warrior_class, tier))
	return result


## The free Chieftain: level 1, rank 0, the Chieftain Great-Spear and its default buckler.
static func chieftain_basic_kit() -> Dictionary:
	var weapon_id: String = GameData.resolve_default_weapon_id(GameData.Role.WARRIOR, -1, true, false)
	return {
		"equipped_weapon_id": weapon_id,
		"equipped_offhand_id": GameData.resolve_offhand_id(weapon_id, ""),
		"equipped_head_id": "NONE",
		"equipped_armor_id": "NONE",
		"equipped_legs_id": "NONE",
		"equipped_feet_id": "NONE",
	}


## Only upgrades cost: levels and ranks above the basic Chieftain, and each slot that differs from his basic kit.
static func chieftain_cost(level: int, rank: int, kit: Dictionary) -> int:
	if not is_legal_kit(kit, -1, true):
		return -1
	var total := round_points(float(CHIEFTAIN_LEVEL_BASE * (level_factor_pct(level, rank) - 100)) / 100.0)
	var basic := chieftain_basic_kit()
	for slot: String in SLOTS:
		var item_id := str(kit.get(slot, "NONE"))
		if item_id != str(basic[slot]):
			total += gear_cost(slot, item_id)
	return total


## Chieftain presets: T0 is the free basic Chieftain. T1-T3 keep the Great-Spear and take the tier's armor.
static func chieftain_kit(tier: int) -> Dictionary:
	tier = clampi(tier, 0, TIER_COUNT - 1)
	var kit := chieftain_basic_kit()
	if tier == 0:
		return kit
	var armor := tier_kit(GameData.WarriorClass.SPEARMAN, tier)
	for slot: String in ["equipped_head_id", "equipped_armor_id", "equipped_legs_id", "equipped_feet_id"]:
		kit[slot] = armor[slot]
	if tier == 3:
		kit["equipped_offhand_id"] = "BONE_SHIELD"
	return kit


static func chieftain_preset(tier: int) -> Dictionary:
	tier = clampi(tier, 0, TIER_COUNT - 1)
	var kit := chieftain_kit(tier)
	var level: int = TIER_LEVELS[tier]
	var rank: int = TIER_RANKS[tier]
	return {
		"id": "%s_T%d" % [CHIEFTAIN_ID, tier],
		"kind": "chieftain",
		"warrior_class": -1,
		"tier": tier,
		"level": level,
		"rank": rank,
		"kit": kit,
		"cost": chieftain_cost(level, rank, kit),
	}


static func chieftain_presets() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for tier in range(TIER_COUNT):
		result.append(chieftain_preset(tier))
	return result


static func clamp_cap(cap: int) -> int:
	return clampi(cap, MIN_CAP, MAX_CAP)


## Total points of an army: {"chieftain_tier": int, "counts": {preset_id: count}}. -1 when illegal.
static func army_cost(army: Dictionary) -> int:
	var tier := int(army.get("chieftain_tier", 0))
	if tier < 0 or tier >= TIER_COUNT:
		return -1
	var total := int(chieftain_preset(tier)["cost"])
	var by_id := {}
	for entry: Dictionary in roster():
		by_id[entry["id"]] = entry
	var counts: Dictionary = army.get("counts", {})
	var units := 0
	for id: Variant in counts:
		var count := int(counts[id])
		if count < 0 or not by_id.has(str(id)):
			return -1
		units += count
		total += count * int((by_id[str(id)] as Dictionary)["cost"])
	if units > MAX_ARMY_UNITS:
		return -1
	return total
