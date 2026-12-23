extends RefCounted
## Tribal level progression, skill points, perks, building unlocks, and stat multipliers.

const MAX_LEVEL := 14
const LEVEL_XP := [100.0, 150.0, 205.0, 270.0, 320.0, 410.0, 490.0, 570.0, 660.0, 735.0, 800.0, 880.0, 960.0]
const BARRACKS_XP_PER_SECOND := 40.0 / GameData.DAY_LENGTH_SECONDS
const NOMAD_HIRE_LEVEL := 3
const NOMAD_HIRES_PER_DAY := 8

const BRANCH_ORDER := ["MASONRY", "MIGHT", "KINSHIP"]

const BRANCH_TITLES := {
	"MASONRY": "Masonry & Settlement",
	"MIGHT": "Chieftain & Lineage Might",
	"KINSHIP": "Kinship & Warband Mastery",
}

const PERK_ORDER := [
	"MASTER_BUILDERS",
	"STONE_FOUNDATIONS",
	"GREAT_LODGES",
	"MASTERWORK_DEFENCES",
	"PRIMAL_VIGOR",
	"WARLORDS_EDGE",
	"SWIFT_STRIDE",
	"DIVINE_CONDUIT",
	"CALL_OF_THE_HEARTH",
	"SEASONED_BLOODLINES",
	"BARRACKS_DRILLMASTERS",
	"BATTLE_VETERANS",
	"WARRIOR_LORDS",
]

const PERK_DEFINITIONS := {
	"MASTER_BUILDERS": {
		"branch": "MASONRY",
		"name": "Master Builders",
		"max_rank": 3,
		"min_level": 1,
		"requires": "",
		"desc": "+25%/+50%/+75% build speed and -10%/-18%/-25% Wood and Stone costs for buildings.",
	},
	"STONE_FOUNDATIONS": {
		"branch": "MASONRY",
		"name": "Stone-Bound Foundations",
		"max_rank": 3,
		"min_level": 2,
		"requires": "MASTER_BUILDERS",
		"desc": "+20%/+40%/+60% building HP. Buildings recover 1.5/3.0/4.5 HP per second outside combat.",
	},
	"GREAT_LODGES": {
		"branch": "MASONRY",
		"name": "Great Lodges & Hearthcraft",
		"max_rank": 2,
		"min_level": 3,
		"requires": "MASTER_BUILDERS",
		"desc": "Huts and Campfires house +1/+2 people. Pens hold +2/+4 animals. Campfire healing rises +50%/+100%, and lodge and crop yields rise +20%/+40%.",
	},
	"MASTERWORK_DEFENCES": {
		"branch": "MASONRY",
		"name": "Masterwork Defences",
		"max_rank": 2,
		"min_level": 4,
		"requires": "STONE_FOUNDATIONS",
		"desc": "Watchtowers fire +25%/+50% faster with +25%/+50% arrow damage and +3/+6 m range.",
	},
	"PRIMAL_VIGOR": {
		"branch": "MIGHT",
		"name": "Primal Vigor",
		"max_rank": 3,
		"min_level": 1,
		"requires": "",
		"desc": "Leader gains +20%/+40%/+60% Max HP & +3/+6/+9 Armor; all tribesfolk gain +10%/+20%/+30% Max HP.",
	},
	"WARLORDS_EDGE": {
		"branch": "MIGHT",
		"name": "Warlord's Edge",
		"max_rank": 3,
		"min_level": 2,
		"requires": "PRIMAL_VIGOR",
		"desc": "Leader Cleave & Javelin deal +20%/+40%/+60% damage with -15%/-25%/-35% cooldown; warriors gain +10%/+20%/+30% damage & +2/+4/+6 Armor.",
	},
	"SWIFT_STRIDE": {
		"branch": "MIGHT",
		"name": "Swift Stride & Harvest Hands",
		"max_rank": 2,
		"min_level": 3,
		"requires": "PRIMAL_VIGOR",
		"desc": "Tribe-wide +10%/+20% Move Speed and +20%/+40% Gather & Craft speed; Chieftain roll cooldown -30%/-50%.",
	},
	"DIVINE_CONDUIT": {
		"branch": "MIGHT",
		"name": "Divine Conduit",
		"max_rank": 1,
		"min_level": 5,
		"requires": "WARLORDS_EDGE",
		"desc": "Patron Blessing [Q] cooldown reduced by 35% and Blessing damage & healing increased by +35%.",
	},
	"CALL_OF_THE_HEARTH": {
		"branch": "KINSHIP",
		"name": "Call of the Hearth",
		"max_rank": 3,
		"min_level": 1,
		"requires": "",
		"desc": "Warrior Food rations fall by 10%/20%/30%, night birth chance rises by 25%/50%/75%, and Nomad hiring costs 12/10/8 Food.",
	},
	"SEASONED_BLOODLINES": {
		"branch": "KINSHIP",
		"name": "Seasoned Bloodlines",
		"max_rank": 3,
		"min_level": 2,
		"requires": "CALL_OF_THE_HEARTH",
		"desc": "New recruits, hired nomads, enlightened captives, and grown children gain +15%/+30%/+45% base stats, +10 Morale, and start at Rank I (R2) or Rank II (R3).",
	},
	"BARRACKS_DRILLMASTERS": {
		"branch": "KINSHIP",
		"name": "Barracks Drillmasters",
		"max_rank": 3,
		"min_level": 2,
		"requires": "CALL_OF_THE_HEARTH",
		"desc": "Training Hall XP rises by 50%/100%/150%.",
	},
	"BATTLE_VETERANS": {
		"branch": "KINSHIP",
		"name": "Battle-Hardened Veterans",
		"max_rank": 1,
		"min_level": 4,
		"requires": "BARRACKS_DRILLMASTERS",
		"desc": "Warriors gain 50% more Training XP from combat.",
	},
	"WARRIOR_LORDS": {
		"branch": "KINSHIP",
		"name": "Warrior Lords",
		"max_rank": 1,
		"min_level": 9,
		"requires": "BATTLE_VETERANS",
		"desc": "Warriors can train to Rank V.",
	},
}

const BUILDING_LEVELS := {
	"CAMPFIRE": 1,
	"SLEEPING_HUT": 1,
	"FORAGER_LODGE": 1,
	"STORAGE_PIT": 1,
	"WEAPON_BENCH": 1,
	"CRAFTING_PIT": 1,
	"PALISADE_WALL": 1,
	"CROP_FIELD": 2,
	"RIVER_FISH_WEIR": 2,
	"SACRED_TOTEM": 3,
	"WEAPON_RACK": 4,
	"SHAMAN_SHACK": 1,
	"BARRACKS": 5,
	"ANIMAL_PEN": 5,
	"OUTPOST": 5,
	"WATCHTOWER": 6,
	"STANDING_STONE_GATE": 7,
	"ARENA_PIT": 8,
	"GRAND_ARENA": 8,
	"SKY_ROOST": 13,
}

const RIVAL_PRIORITIES := {
	GameData.AIPersonality.WARLORD: [
		"PRIMAL_VIGOR", "WARLORDS_EDGE", "CALL_OF_THE_HEARTH", "BARRACKS_DRILLMASTERS",
		"BATTLE_VETERANS", "WARRIOR_LORDS", "DIVINE_CONDUIT", "MASTER_BUILDERS", "STONE_FOUNDATIONS",
		"MASTERWORK_DEFENCES", "SEASONED_BLOODLINES", "SWIFT_STRIDE", "GREAT_LODGES",
	],
	GameData.AIPersonality.ZEALOT: [
		"PRIMAL_VIGOR", "WARLORDS_EDGE", "DIVINE_CONDUIT", "CALL_OF_THE_HEARTH",
		"SEASONED_BLOODLINES", "BARRACKS_DRILLMASTERS", "MASTER_BUILDERS", "STONE_FOUNDATIONS",
		"GREAT_LODGES", "SWIFT_STRIDE", "BATTLE_VETERANS", "WARRIOR_LORDS", "MASTERWORK_DEFENCES",
	],
	GameData.AIPersonality.OPPORTUNIST: [
		"PRIMAL_VIGOR", "SWIFT_STRIDE", "CALL_OF_THE_HEARTH", "WARLORDS_EDGE",
		"SEASONED_BLOODLINES", "BARRACKS_DRILLMASTERS", "MASTER_BUILDERS", "BATTLE_VETERANS", "WARRIOR_LORDS",
		"DIVINE_CONDUIT", "STONE_FOUNDATIONS", "GREAT_LODGES", "MASTERWORK_DEFENCES",
	],
	GameData.AIPersonality.GUARDIAN: [
		"MASTER_BUILDERS", "STONE_FOUNDATIONS", "GREAT_LODGES", "MASTERWORK_DEFENCES",
		"PRIMAL_VIGOR", "CALL_OF_THE_HEARTH", "SEASONED_BLOODLINES", "BARRACKS_DRILLMASTERS",
		"WARLORDS_EDGE", "SWIFT_STRIDE", "DIVINE_CONDUIT", "BATTLE_VETERANS", "WARRIOR_LORDS",
	],
}

const DEFAULT_RIVAL_PRIORITY := [
	"PRIMAL_VIGOR", "WARLORDS_EDGE", "CALL_OF_THE_HEARTH", "BARRACKS_DRILLMASTERS",
	"MASTER_BUILDERS", "STONE_FOUNDATIONS", "SEASONED_BLOODLINES", "SWIFT_STRIDE",
	"GREAT_LODGES", "MASTERWORK_DEFENCES", "DIVINE_CONDUIT", "BATTLE_VETERANS", "WARRIOR_LORDS",
]


static func xp_for_next_level(level: int) -> float:
	return LEVEL_XP[clampi(level, 1, LEVEL_XP.size()) - 1]


## Total XP from a fresh start to the given level.
static func xp_to_reach(level: int) -> float:
	var total := 0.0
	for step in range(1, clampi(level, 1, MAX_LEVEL)):
		total += xp_for_next_level(step)
	return total


static func get_level(faction: Dictionary) -> int:
	return clampi(int(faction.get("level", 1)), 1, MAX_LEVEL)


static func get_xp(faction: Dictionary) -> float:
	return maxf(0.0, float(faction.get("xp", 0.0)))


static func get_skill_points(faction: Dictionary) -> int:
	return maxi(0, int(faction.get("skill_points", 0)))


static func get_perk_rank(faction: Dictionary, perk_id: String) -> int:
	var perks: Variant = faction.get("perks", {})
	if typeof(perks) != TYPE_DICTIONARY:
		return 0
	return maxi(0, int((perks as Dictionary).get(perk_id, 0)))


static func get_total_perk_ranks(faction: Dictionary) -> int:
	var total := 0
	for perk_id in PERK_ORDER:
		total += get_perk_rank(faction, perk_id)
	return total


static func get_perk_lock_reason(faction: Dictionary, perk_id: String) -> String:
	if not PERK_DEFINITIONS.has(perk_id):
		return "Unknown perk"
	var def: Dictionary = PERK_DEFINITIONS[perk_id]
	var cur_rank: int = get_perk_rank(faction, perk_id)
	var max_rank: int = int(def["max_rank"])
	if cur_rank >= max_rank:
		return "Maxed"
	var min_lvl: int = int(def["min_level"])
	if get_level(faction) < min_lvl:
		return "Requires Lv. %d" % min_lvl
	var req_id: String = str(def.get("requires", ""))
	if not req_id.is_empty() and get_perk_rank(faction, req_id) < 1:
		var req_name: String = str(PERK_DEFINITIONS.get(req_id, {}).get("name", req_id))
		return "Requires %s" % req_name
	if get_skill_points(faction) < 1:
		return "No Skill Points"
	return ""


static func can_unlock_perk(faction: Dictionary, perk_id: String) -> bool:
	return get_perk_lock_reason(faction, perk_id).is_empty()


static func get_building_lock_reason(faction: Dictionary, building_type: String) -> String:
	var required_level := int(BUILDING_LEVELS.get(building_type, 1))
	return "Requires Tribal Level %d" % required_level if get_level(faction) < required_level else ""


static func is_building_unlocked(faction: Dictionary, building_type: String) -> bool:
	return get_building_lock_reason(faction, building_type).is_empty()


static func get_build_speed_mult(faction: Dictionary) -> float:
	return 1.0 + 0.25 * float(get_perk_rank(faction, "MASTER_BUILDERS"))


static func get_building_cost_mult(faction: Dictionary) -> float:
	var table := [1.0, 0.90, 0.82, 0.75]
	return float(table[clampi(get_perk_rank(faction, "MASTER_BUILDERS"), 0, 3)])


static func get_building_hp_mult(faction: Dictionary) -> float:
	return 1.0 + 0.20 * float(get_perk_rank(faction, "STONE_FOUNDATIONS"))


static func get_building_regen_per_sec(faction: Dictionary) -> float:
	return 1.5 * float(get_perk_rank(faction, "STONE_FOUNDATIONS"))


static func get_extra_housing(faction: Dictionary, building_type: String) -> int:
	if building_type == "SLEEPING_HUT" or building_type == "CAMPFIRE":
		return get_perk_rank(faction, "GREAT_LODGES")
	return 0


static func get_campfire_heal_mult(faction: Dictionary) -> float:
	return 1.0 + 0.50 * float(get_perk_rank(faction, "GREAT_LODGES"))


static func get_lodge_crop_yield_mult(faction: Dictionary) -> float:
	return 1.0 + 0.20 * float(get_perk_rank(faction, "GREAT_LODGES"))


static func get_watchtower_mult(faction: Dictionary) -> float:
	return 1.0 + 0.25 * float(get_perk_rank(faction, "MASTERWORK_DEFENCES"))


static func get_watchtower_range_bonus(faction: Dictionary) -> float:
	return 3.0 * float(get_perk_rank(faction, "MASTERWORK_DEFENCES"))


static func get_pen_extra_capacity(faction: Dictionary) -> int:
	return 2 * get_perk_rank(faction, "GREAT_LODGES")


static func get_unit_hp_mult(faction: Dictionary, is_leader: bool) -> float:
	var r: int = get_perk_rank(faction, "PRIMAL_VIGOR")
	return (1.0 + 0.20 * float(r)) if is_leader else (1.0 + 0.10 * float(r))


static func get_unit_armor_bonus(faction: Dictionary, is_leader: bool, is_warrior: bool) -> float:
	var armor_bonus := 0.0
	if is_leader:
		armor_bonus += 3.0 * float(get_perk_rank(faction, "PRIMAL_VIGOR"))
	if is_leader or is_warrior:
		armor_bonus += 2.0 * float(get_perk_rank(faction, "WARLORDS_EDGE"))
	return armor_bonus


static func get_unit_damage_mult(faction: Dictionary, is_leader: bool, is_warrior: bool) -> float:
	var r: int = get_perk_rank(faction, "WARLORDS_EDGE")
	if is_leader:
		return 1.0 + 0.20 * float(r)
	if is_warrior:
		return 1.0 + 0.10 * float(r)
	return 1.0


static func get_leader_attack_cd_mult(faction: Dictionary) -> float:
	var table := [1.0, 0.85, 0.75, 0.65]
	return float(table[clampi(get_perk_rank(faction, "WARLORDS_EDGE"), 0, 3)])


static func get_move_speed_mult(faction: Dictionary) -> float:
	return 1.0 + 0.10 * float(get_perk_rank(faction, "SWIFT_STRIDE"))


static func get_work_speed_mult(faction: Dictionary) -> float:
	return 1.0 + 0.20 * float(get_perk_rank(faction, "SWIFT_STRIDE"))


static func get_leader_dash_cd_mult(faction: Dictionary) -> float:
	var table := [1.0, 0.70, 0.50]
	return float(table[clampi(get_perk_rank(faction, "SWIFT_STRIDE"), 0, 2)])


static func get_blessing_cd_mult(faction: Dictionary) -> float:
	return 0.65 if get_perk_rank(faction, "DIVINE_CONDUIT") > 0 else 1.0


static func get_blessing_power_mult(faction: Dictionary) -> float:
	return 1.35 if get_perk_rank(faction, "DIVINE_CONDUIT") > 0 else 1.0


static func get_hire_nomad_cost(faction: Dictionary) -> int:
	var table := [14, 12, 10, 8]
	return int(table[clampi(get_perk_rank(faction, "CALL_OF_THE_HEARTH"), 0, 3)])


static func get_repro_chance_mult(faction: Dictionary) -> float:
	return 1.0 + 0.25 * float(get_perk_rank(faction, "CALL_OF_THE_HEARTH"))


static func get_recruit_stat_mult(faction: Dictionary) -> float:
	return 1.0 + 0.15 * float(get_perk_rank(faction, "SEASONED_BLOODLINES"))


static func get_recruit_starting_rank(faction: Dictionary) -> int:
	return maxi(0, get_perk_rank(faction, "SEASONED_BLOODLINES") - 1)


static func get_recruit_morale_bonus(faction: Dictionary) -> float:
	return 10.0 if get_perk_rank(faction, "SEASONED_BLOODLINES") > 0 else 0.0


static func get_training_xp_mult(faction: Dictionary) -> float:
	return 1.0 + 0.50 * float(get_perk_rank(faction, "BARRACKS_DRILLMASTERS"))


static func get_training_max_rank(faction: Dictionary) -> int:
	var level := get_level(faction)
	if level >= 9 and get_perk_rank(faction, "WARRIOR_LORDS") > 0:
		return 5
	return 4 if level >= 6 else 3


static func training_xp_to_next(rank: int) -> float:
	return 20.0 * float(clampi(rank, 0, 4) + 1)


static func trains_ranged(warrior_class: int) -> bool:
	return warrior_class in [GameData.WarriorClass.ARCHER, GameData.WarriorClass.JAVELINEER, GameData.WarriorClass.SLINGER]


static func has_battle_veterans(faction: Dictionary) -> bool:
	return get_perk_rank(faction, "BATTLE_VETERANS") > 0


static func pick_rival_perk(faction: Dictionary) -> String:
	var personality: int = int(faction.get("ai_personality", GameData.AIPersonality.WARLORD))
	var order: Array = RIVAL_PRIORITIES.get(personality, DEFAULT_RIVAL_PRIORITY)
	for perk_id in order:
		if can_unlock_perk(faction, str(perk_id)):
			return str(perk_id)
	for perk_id in PERK_ORDER:
		if can_unlock_perk(faction, perk_id):
			return perk_id
	return ""
