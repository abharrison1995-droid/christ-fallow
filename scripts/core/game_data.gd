extends Node

const Layout = preload("res://scripts/core/world_layout.gd")
const OBSIDIAN_CACHE_FLINT := 16
const OBSIDIAN_CACHE_STONE := 1
const SIGNATURE_SAMPLE_AMOUNT := 2.0
const OUTPOST_STORAGE_CAPACITY := 16.0
const OUTPOST_PORTER_BATCH := 6.0
const OUTPOST_MAX_WORKERS := 3
const OUTPOST_SITE_SNAP_RADIUS := 24.0
const OUTPOST_EXTRACT_INTERVAL := 24.0
const OUTPOST_EXTRACT_YIELD := 2.0
const OUTPOST_PORTER_COOLDOWN := 8.0
const SIGNATURE_RESOURCES := {
	"river_clay": {"region": "home", "model": "STONE"},
	"heartwood": {"region": "forest", "model": "TREE"},
	"fish_reeds": {"region": "shore", "model": "BERRY_BUSH", "label": "Fish and Reeds"},
	"highland_stone": {"region": "ridge", "model": "STONE"},
	"obsidian": {"region": "badlands", "model": "FLINT"},
	"red_ochre": {"region": "canyon", "model": "STONE"},
	"chert": {"region": "peaks", "model": "FLINT"},
	"bog_iron": {"region": "marsh", "model": "STONE"},
}
const DAY_LENGTH_SECONDS := 1200.0
const LEGACY_DAY_LENGTH_SECONDS := 180.0
## Keeps the rate per game day for recurring work and faith effects.
const DAILY_INTERVAL_MULT := DAY_LENGTH_SECONDS / LEGACY_DAY_LENGTH_SECONDS
const CHILD_GROWTH_SECONDS := 3.0 * DAY_LENGTH_SECONDS
## Shift multiplies the chieftain's walk speed. PlayerController and the travel-time calculator share it.
const LEADER_SPRINT_MULT := 1.38
## Job 29: the one switch for Faith. Off (the solo V1 default) hides the Faith counter, drawer and
## hotkey, stops Faith income and costs, and makes patron gods and tenets neutral. Saves still read
## and write the `faith` resource, `patron_god` and `tenets` unchanged, so setting this back to true
## restores everything. QA runs can turn it on with the `--faith-enabled` user argument.
static var FAITH_ENABLED := false
## Every stockpile resource, Faith included, in display order.
const ALL_RESOURCE_KEYS := ["food", "wood", "stone", "flint", "hide", "bone", "faith"]


func _init() -> void:
	if OS.get_cmdline_user_args().has("--faith-enabled"):
		FAITH_ENABLED = true


## The resources the player sees and trades: Faith drops out while it is deferred.
static func active_resource_keys() -> Array:
	if FAITH_ENABLED:
		return ALL_RESOURCE_KEYS.duplicate()
	return ALL_RESOURCE_KEYS.filter(func(key: String) -> bool: return key != "faith")


## The patron god whose effects apply to this faction. The stored `patron_god` is kept either way.
static func patron_of(faction: Dictionary) -> int:
	if not FAITH_ENABLED:
		return PatronGod.NONE
	return int(faction.get("patron_god", PatronGod.NONE))


## The tenets whose effects apply to this faction. The stored `tenets` are kept either way.
static func tenets_of(faction: Dictionary) -> Array:
	if not FAITH_ENABLED:
		return []
	return faction.get("tenets", [])


## The Build drawer's heading for crafting and totems, shared with the guide's hints.
static func craft_group_label() -> String:
	return "Craft & faith" if FAITH_ENABLED else "Craft & ritual"


## A building's description, without its Faith promises while Faith is deferred.
static func building_desc(key: String) -> String:
	if not FAITH_ENABLED and key == "SACRED_TOTEM":
		return "A carved ancestor totem that marks the camp's sacred ground and lets you enlighten captured Cavemen."
	return str(BUILDINGS[key]["desc"])


## A copy of `costs` without its Faith part while Faith is deferred.
static func without_deferred_costs(costs: Dictionary) -> Dictionary:
	if FAITH_ENABLED or not costs.has("faith"):
		return costs
	var trimmed := costs.duplicate()
	trimmed.erase("faith")
	return trimmed

enum Lineage {
	GOLIATH,
	SWIFT_KIN,
	STALKER,
	CRAG_BORN,
	ASH_WALKER,
	FEN_TIDAL,
	CAVEMAN,
	PEAKSMEN,
}

enum Gender {
	MALE,
	FEMALE,
}

enum Role {
	FORAGER,
	HUNTER,
	LUMBERJACK,
	STONEKNAPPER,
	BUILDER_CRAFTER,
	SHAMAN,
	TRAINEE,
	WARRIOR,
	FARMER,
}

enum WarriorClass {
	SPEARMAN,
	KNIFE_RAIDER,
	ARCHER,
	BRUTE,
	JAVELINEER,
	SLINGER,
}

enum SquadOrder {
	FOLLOW,
	HOLD,
	CHARGE,
	RETREAT,
	GUARD_BASE,
}

enum SchedulePhase {
	DAY_WORK,
	DUSK_HEARTH,
	NIGHT_SLEEP,
}

enum PatronGod {
	NONE,
	SOL_KAR,
	GAIA_MAR,
	FEN_ROR,
	VALK_TOR,
	KRAG_UL,
}

enum AIPersonality {
	PLAYER,
	WARLORD,
	ZEALOT,
	OPPORTUNIST,
	GUARDIAN,
	FERAL_BANDIT,
}

enum DiplomaticState {
	NEUTRAL,
	ALLIED,
	AT_WAR,
	TRIBUTARY,
}

const NOMADIC_FACTION_ID := -5

const NEUTRAL_UNIT_COLOR := Color(0.75, 0.72, 0.65)
const FACTION_COLORS := {
	-6: Color("#f08d54"), # Wild beast marker
	NOMADIC_FACTION_ID: Color("#e79a70"),
	-4: Color("#93a4ed"), # Shrine defenders
	-3: Color("#bad077"),
	-2: Color("#ff739e"),
	-1: Color("#ddbb92"),
	0: Color(0.95, 0.72, 0.20), # Player: Sun Gold
	1: Color("#f35048"), # Crag-Goliaths: Crimson
	2: Color(0.92, 0.48, 0.14), # Sun-Stalkers: Ember Orange
	3: Color(0.58, 0.28, 0.78), # Swift-Fang Clan: Dusk Violet
	4: Color(0.24, 0.68, 0.36), # Earth-Root Tribe: Moss Green
	5: Color("#51bfce"), # Nomadic Cavemen: Turquoise
	6: Color("#d863bd"), # The Outcast Rebels: Mulberry
}

## Tribal base attire (C0, Job 10). Faction 0 keeps its choice in the optional `tribal_attire` key, and
## members derive their look from it. Colours are sRGB. "tunic" is the dominant dyed hide.
const DEFAULT_TRIBAL_ATTIRE := "hearth_ochre"
const TRIBAL_ATTIRES := {
	"hearth_ochre": {"name": "Hearth Ochre", "tunic": Color("#9a4a24"), "hide": Color("#5c3522"),
		"leather": Color("#38241a"), "fur": Color("#c4ab84")},
	"ash_grey": {"name": "Ash Grey", "tunic": Color("#8a857a"), "hide": Color("#4c4842"),
		"leather": Color("#2e2a27"), "fur": Color("#b9b3a6")},
	"moss_wrap": {"name": "Moss Wrap", "tunic": Color("#5f6b3b"), "hide": Color("#403b25"),
		"leather": Color("#33271b"), "fur": Color("#a99b71")},
}
## "A" recolours the lineage body's clothing slots (0 bytes); "B" adds a skinned tunic overlay
## (assets/models/characters/uniform). The value here is the provisional pick in docs/PLAYTESTS.md.
const UNIFORM_APPROACH := "B"

const SHOW_PEAKSMEN_IN_CREATOR := true

const PLAYABLE_LINEAGES := [
	Lineage.GOLIATH,
	Lineage.SWIFT_KIN,
	Lineage.STALKER,
	Lineage.CRAG_BORN,
	Lineage.ASH_WALKER,
	Lineage.FEN_TIDAL,
	Lineage.PEAKSMEN,
]

const LINEAGE_DATA := {
	Lineage.GOLIATH: {
		"name": "Tall Folk (Goliath)",
		"short_name": "Goliath",
		"playable": true,
		"description": "Towering, heavy-boned giants. Crushing melee power and resilience, slower stride and slower birthrate.",
		"visual_summary": "Massive barrel chest, wide shoulders, heavy brow, topknot & mammoth-fur mantle.",
		"height_scale": 1.35,
		"width_scale": 1.28,
		"shoulder_scale": 1.24,
		"chest_depth": 1.18,
		"limb_thick": 1.22,
		"head_scale": 0.96,
		"jaw_width": 1.22,
		"brow_depth": 1.20,
		"ear_style": "human",
		"hair_style": "topknot",
		"spine_hunch": 4.0,
		"hp_mult": 1.50,
		"melee_mult": 1.35,
		"ranged_mult": 0.90,
		"speed_mult": 0.82,
		"attack_speed_mult": 0.88,
		"repro_mult": 0.65,
		"gather_mult": 1.10,
		"armor_bonus": 4.0,
		"knockback_resist": 0.60,
		"skin_color": Color(0.76, 0.58, 0.45),
		"hair_color": Color(0.14, 0.10, 0.08),
		"warpaint_color": Color(0.82, 0.24, 0.16),
		"accent_color": Color(0.86, 0.78, 0.64),
	},
	Lineage.SWIFT_KIN: {
		"name": "Small Folk (Swift-Kin)",
		"short_name": "Swift-Kin",
		"playable": true,
		"description": "Nimble, compact tribesfolk who sprint rapidly, strike fast with flint knives, and multiply quickly.",
		"visual_summary": "Compact frame, pointed fox-ears, wild spiky hair, light scout wraps & quick forward stance.",
		"height_scale": 0.76,
		"width_scale": 0.86,
		"shoulder_scale": 0.90,
		"chest_depth": 0.90,
		"limb_thick": 0.86,
		"head_scale": 1.14,
		"jaw_width": 0.86,
		"brow_depth": 0.85,
		"ear_style": "pointed",
		"hair_style": "spiky",
		"spine_hunch": 6.0,
		"hp_mult": 0.75,
		"melee_mult": 0.92,
		"ranged_mult": 1.05,
		"speed_mult": 1.30,
		"attack_speed_mult": 1.25,
		"repro_mult": 1.60,
		"gather_mult": 1.00,
		"armor_bonus": 0.0,
		"knockback_resist": 0.0,
		"skin_color": Color(0.85, 0.69, 0.54),
		"hair_color": Color(0.32, 0.18, 0.10),
		"warpaint_color": Color(0.92, 0.78, 0.30),
		"accent_color": Color(0.68, 0.50, 0.30),
	},
	Lineage.STALKER: {
		"name": "Lean Folk (Stalker)",
		"short_name": "Stalker",
		"playable": true,
		"description": "Tall, sinewy trackers with sharp eyes. Exceptional bow range, speed, and hunting accuracy.",
		"visual_summary": "Elongated limbs, narrow athletic waist, swept ears, hunter crest & cheek warpaint.",
		"height_scale": 1.10,
		"width_scale": 0.84,
		"shoulder_scale": 0.96,
		"chest_depth": 0.88,
		"limb_thick": 0.84,
		"head_scale": 0.98,
		"jaw_width": 0.88,
		"brow_depth": 0.95,
		"ear_style": "swept",
		"hair_style": "crest",
		"spine_hunch": 2.0,
		"hp_mult": 0.92,
		"melee_mult": 0.95,
		"ranged_mult": 1.30,
		"speed_mult": 1.15,
		"attack_speed_mult": 1.10,
		"repro_mult": 1.00,
		"gather_mult": 1.05,
		"armor_bonus": 0.0,
		"knockback_resist": 0.10,
		"skin_color": Color(0.68, 0.50, 0.38),
		"hair_color": Color(0.12, 0.10, 0.10),
		"warpaint_color": Color(0.95, 0.52, 0.18),
		"accent_color": Color(0.55, 0.36, 0.22),
	},
	Lineage.CRAG_BORN: {
		"name": "Hardy Folk (Crag-Born)",
		"short_name": "Crag-Born",
		"playable": true,
		"description": "Broad-shouldered stone-workers with natural toughness, fast gathering/building, and steady endurance.",
		"visual_summary": "Stocky broad shoulders, thick forearms, braided beard/crown & heavy stone-worker hide plates.",
		"height_scale": 1.00,
		"width_scale": 1.20,
		"shoulder_scale": 1.18,
		"chest_depth": 1.14,
		"limb_thick": 1.14,
		"head_scale": 1.04,
		"jaw_width": 1.14,
		"brow_depth": 1.08,
		"ear_style": "human",
		"hair_style": "braided_beard",
		"spine_hunch": 2.0,
		"hp_mult": 1.15,
		"melee_mult": 1.05,
		"ranged_mult": 1.00,
		"speed_mult": 0.96,
		"attack_speed_mult": 1.00,
		"repro_mult": 1.05,
		"gather_mult": 1.25,
		"armor_bonus": 6.0,
		"knockback_resist": 0.30,
		"skin_color": Color(0.78, 0.58, 0.44),
		"hair_color": Color(0.24, 0.15, 0.10),
		"warpaint_color": Color(0.84, 0.78, 0.68),
		"accent_color": Color(0.50, 0.46, 0.40),
	},
	Lineage.ASH_WALKER: {
		"name": "Ash-Born (Ember-Kin)",
		"short_name": "Ash-Born",
		"playable": true,
		"description": "Wiry highland mystics dusted in pale hearth-ash and glowing ember markings. Skilled in both blade and bow.",
		"visual_summary": "Pale ash-grey skin, angular jaw, silver-white locks, glowing ember tattoos & obsidian bead collar.",
		"height_scale": 1.05,
		"width_scale": 0.96,
		"shoulder_scale": 1.02,
		"chest_depth": 0.94,
		"limb_thick": 0.94,
		"head_scale": 1.00,
		"jaw_width": 0.92,
		"brow_depth": 1.05,
		"ear_style": "swept",
		"hair_style": "ash_locks",
		"spine_hunch": 0.0,
		"hp_mult": 1.05,
		"melee_mult": 1.12,
		"ranged_mult": 1.15,
		"speed_mult": 1.05,
		"attack_speed_mult": 1.06,
		"repro_mult": 0.90,
		"gather_mult": 1.15,
		"armor_bonus": 2.0,
		"knockback_resist": 0.15,
		"skin_color": Color(0.58, 0.54, 0.56),
		"hair_color": Color(0.82, 0.80, 0.78),
		"warpaint_color": Color(1.0, 0.44, 0.12),
		"accent_color": Color(0.20, 0.16, 0.24),
	},
	Lineage.FEN_TIDAL: {
		"name": "Fen-Tidal (Mire-Folk)",
		"short_name": "Fen-Tidal",
		"playable": true,
		"description": "Sleek river-valley reed-stalkers with finned crests, agile strikes, and bountiful foraging.",
		"visual_summary": "Moss-teal skin, finned ear-frills, kelp dorsal crest, golden eyes & reed/shell necklets.",
		"height_scale": 0.96,
		"width_scale": 0.94,
		"shoulder_scale": 0.98,
		"chest_depth": 0.96,
		"limb_thick": 0.94,
		"head_scale": 1.02,
		"jaw_width": 0.96,
		"brow_depth": 0.92,
		"ear_style": "finned",
		"hair_style": "fin_crest",
		"spine_hunch": 5.0,
		"hp_mult": 0.95,
		"melee_mult": 1.02,
		"ranged_mult": 1.08,
		"speed_mult": 1.14,
		"attack_speed_mult": 1.12,
		"repro_mult": 1.20,
		"gather_mult": 1.18,
		"armor_bonus": 1.0,
		"knockback_resist": 0.10,
		"skin_color": Color(0.46, 0.62, 0.54),
		"hair_color": Color(0.14, 0.28, 0.20),
		"warpaint_color": Color(0.42, 0.90, 0.78),
		"accent_color": Color(0.76, 0.72, 0.52),
	},
	Lineage.PEAKSMEN: {
		"name": "Peaksmen",
		"short_name": "Peaksmen",
		"playable": true,
		"description": "Cold-hardy hunters from the high passes of Crown Ridges.",
		"visual_summary": "Tall and upright, slate hair with frost streaks, white fur headbands and ruffs, frost-marked cheeks.",
		"height_scale": 1.06,
		"width_scale": 1.10,
		"shoulder_scale": 1.08,
		"chest_depth": 1.10,
		"limb_thick": 1.09,
		"head_scale": 1.02,
		"jaw_width": 1.10,
		"brow_depth": 1.05,
		"ear_style": "human",
		"hair_style": "braided_beard",
		"spine_hunch": 0.0,
		"hp_mult": 1.12,
		"melee_mult": 1.05,
		"ranged_mult": 1.04,
		"speed_mult": 0.98,
		"attack_speed_mult": 1.00,
		"repro_mult": 1.02,
		"gather_mult": 1.15,
		"armor_bonus": 5.0,
		"knockback_resist": 0.25,
		"cold_hardy": true,
		"skin_color": Color(0.66, 0.52, 0.45),
		"hair_color": Color(0.24, 0.20, 0.18),
		"warpaint_color": Color(0.76, 0.86, 0.90),
		"accent_color": Color(0.52, 0.64, 0.70),
	},
	Lineage.CAVEMAN: {
		"name": "Feral Caveman (Cave-Kin)",
		"short_name": "Cave-Kin",
		"playable": false,
		"description": "Un-enlightened bone-cave marauders with hunched frames, heavy brows, and wild shaggy pelts.",
		"visual_summary": "Hunched primal spine, protruding jaw & tusks, wild matted mane, shaggy shoulder pelt & bone trophies.",
		"height_scale": 1.06,
		"width_scale": 1.24,
		"shoulder_scale": 1.22,
		"chest_depth": 1.20,
		"limb_thick": 1.20,
		"head_scale": 1.08,
		"jaw_width": 1.26,
		"brow_depth": 1.32,
		"ear_style": "human",
		"hair_style": "wild_mane",
		"spine_hunch": 16.0,
		"hp_mult": 1.18,
		"melee_mult": 1.18,
		"ranged_mult": 0.70,
		"speed_mult": 0.95,
		"attack_speed_mult": 0.96,
		"repro_mult": 0.80,
		"gather_mult": 0.85,
		"armor_bonus": 4.0,
		"knockback_resist": 0.40,
		"skin_color": Color(0.54, 0.41, 0.33),
		"hair_color": Color(0.20, 0.14, 0.10),
		"warpaint_color": Color(0.65, 0.14, 0.10),
		"accent_color": Color(0.40, 0.28, 0.18),
	},
}

const CONSECRATED_STAFF_SCENE := "res://assets/models/gear/shaman/shaman_staff.glb"

const ROLE_NAMES := {
	Role.FORAGER: "Forager",
	Role.HUNTER: "Hunter",
	Role.LUMBERJACK: "Woodcutter",
	Role.STONEKNAPPER: "Stoneknapper",
	Role.BUILDER_CRAFTER: "Builder/Crafter",
	Role.SHAMAN: "Shaman",
	Role.TRAINEE: "Barracks Trainee",
	Role.WARRIOR: "Warrior",
	Role.FARMER: "Farmer",
}

## Squad selection for warriors bonded to a mount. It is never a warrior class.
const RIDERS_SQUAD := 100

const WARRIOR_CLASS_NAMES := {
	WarriorClass.SPEARMAN: "Spearman",
	WarriorClass.KNIFE_RAIDER: "Knife-Raider",
	WarriorClass.ARCHER: "Archer",
	WarriorClass.BRUTE: "Club Brute",
	WarriorClass.JAVELINEER: "Javelineer",
	WarriorClass.SLINGER: "Slinger",
}

const FLINTMASK_SCOUT := "FLINTMASK_SCOUT"
const FLINTMASK_STATS := {"hp": 100.0, "speed": 7.4, "damage": 13.0, "cooldown": 0.85, "reach": 1.9, "armor": 4.0}

const CLASS_DEFINITIONS := {
	"LEADER": {
		"name": "Tribal Warchief",
		"category": "Leader",
		"weapon": "GREAT_SPEAR",
		"offhand": "BUCKLER_SHIELD",
		"headgear": "LEADER_CROWN",
		"back_gear": "JAVELIN_BUNDLE",
		"has_cape": true,
		"attack_anim": "LEADER_CLEAVE",
		"secondary_anim": "JAVELIN_THROW",
		"idle_stance": "COMMAND",
		"summary": "Horned sun-crown, split war-cape, chieftain great-spear, javelin pack & heavy bone pauldrons.",
	},
	"SPEARMAN": {
		"name": "Spearman",
		"category": "Warrior",
		"weapon": "SPEAR",
		"offhand": "BUCKLER_SHIELD",
		"headgear": "BONE_CREST",
		"back_gear": "NONE",
		"has_cape": false,
		"attack_anim": "SPEAR_THRUST",
		"idle_stance": "SHIELD_GUARD",
		"summary": "Long war spear with feather tassel, round hide buckler shield, banded kilt & bone brow crest.",
	},
	"KNIFE_RAIDER": {
		"name": "Knife-Raider",
		"category": "Warrior",
		"weapon": "KNIFE",
		"offhand": "OFFHAND_DIRK",
		"headgear": "PELT_COWL",
		"back_gear": "DUAL_SHEATH",
		"has_cape": false,
		"attack_anim": "DUAL_SLASH",
		"idle_stance": "CROUCH_DUAL",
		"summary": "Dual curved flint/obsidian daggers, wolf-pelt neck cowl, warpaint straps & crouched flanker stance.",
	},
	"ARCHER": {
		"name": "Archer",
		"category": "Warrior",
		"weapon": "ARROW_HAND",
		"offhand": "BOW",
		"headgear": "FEATHER_HOOD",
		"back_gear": "ARROW_QUIVER",
		"has_cape": false,
		"attack_anim": "BOW_SHOT",
		"idle_stance": "BOW_READY",
		"summary": "Curved recurve bow in left hand, drawn arrow, feathered back quiver & scout headband.",
	},
	"BRUTE": {
		"name": "Club Brute",
		"category": "Warrior",
		"weapon": "WAR_CLUB",
		"offhand": "NONE",
		"headgear": "SKULL_CAP",
		"back_gear": "TROPHY_RACK",
		"has_cape": false,
		"attack_anim": "HEAVY_SMASH",
		"idle_stance": "HEAVY_STANCE",
		"summary": "Massive stone-studded jawbone war-maul, beast-skull pauldron, heavy fur harness & bone helm.",
	},
	"JAVELINEER": {
		"name": "Javelineer",
		"category": "Warrior",
		"weapon": "JAVELIN",
		"offhand": "TARGET_SHIELD",
		"headgear": "PLUME_BAND",
		"back_gear": "JAVELIN_BUNDLE",
		"has_cape": false,
		"attack_anim": "JAVELIN_THROW",
		"idle_stance": "SKIRMISHER",
		"summary": "Barbed throwing javelin, 3-javelin back bundle, light hide target shield & plumed runner band.",
	},
	"SLINGER": {
		"name": "Slinger",
		"category": "Warrior",
		"weapon": "SLING",
		"offhand": "NONE",
		"headgear": "PLUME_BAND",
		"back_gear": "NONE",
		"has_cape": false,
		"attack_anim": "SLING_THROW",
		"idle_stance": "SKIRMISHER",
		"summary": "Braided rawhide sling and hip stone pouch launching fast blunt river stones with stun chance.",
	},
	"SHAMAN": {
		"name": "Shaman",
		"category": "Specialist",
		"weapon": "SHAMAN_STAFF",
		"offhand": "FETISH_CHARM",
		"headgear": "SKULL_ANTLER_MASK",
		"back_gear": "TOTEM_POUCH",
		"has_cape": true,
		"attack_anim": "SHAMAN_CAST",
		"work_anim": "WORK_PRAY",
		"idle_stance": "MYSTIC",
		"summary": "Horned stag-skull mask, glowing spirit-totem staff, feathered shawl & medicine fetishes.",
	},
	"HUNTER": {
		"name": "Hunter",
		"category": "Specialist",
		"weapon": "ARROW_HAND",
		"offhand": "SHORT_BOW",
		"headgear": "PELT_HOOD",
		"back_gear": "ARROW_QUIVER",
		"has_cape": true,
		"attack_anim": "BOW_SHOT",
		"work_anim": "BOW_SHOT",
		"idle_stance": "BOW_READY",
		"summary": "Pelt tracker hood & capelet, short hunting bow, fur quiver & bone trophy necklace.",
	},
	"FORAGER": {
		"name": "Forager",
		"category": "Civilian",
		"weapon": "SICKLE_TOOL",
		"offhand": "HERB_BUNDLE",
		"headgear": "LEAF_BAND",
		"back_gear": "FORAGER_BASKET",
		"has_cape": false,
		"attack_anim": "TOOL_SWING",
		"work_anim": "WORK_FORAGE",
		"idle_stance": "RELAXED",
		"summary": "Woven reed back-basket filled with berries, flint sickle, leafy browband & herb apron.",
	},
	"LUMBERJACK": {
		"name": "Woodcutter",
		"category": "Civilian",
		"weapon": "FELLING_AXE",
		"offhand": "NONE",
		"headgear": "WORK_BAND",
		"back_gear": "TIMBER_PACK",
		"has_cape": false,
		"attack_anim": "HEAVY_SMASH",
		"work_anim": "WORK_CHOP",
		"idle_stance": "RELAXED",
		"summary": "Heavy hafted stone felling axe, timber-rope back harness, leather apron & knotted headband.",
	},
	"STONEKNAPPER": {
		"name": "Stoneknapper",
		"category": "Civilian",
		"weapon": "MINING_PICK",
		"offhand": "NONE",
		"headgear": "MINER_WRAP",
		"back_gear": "ORE_SATCHEL",
		"has_cape": false,
		"attack_anim": "TOOL_SWING",
		"work_anim": "WORK_MINE",
		"idle_stance": "RELAXED",
		"summary": "Twin-pointed stone pick-maul, heavy flint satchel, protective brow-wrap & leather shoulder guard.",
	},
	"BUILDER_CRAFTER": {
		"name": "Builder / Crafter",
		"category": "Civilian",
		"weapon": "BUILD_MALLET",
		"offhand": "FLINT_ADZE",
		"headgear": "CRAFT_VISOR",
		"back_gear": "BUILDER_PACK",
		"has_cape": false,
		"attack_anim": "TOOL_SWING",
		"work_anim": "WORK_BUILD",
		"idle_stance": "RELAXED",
		"summary": "Stone builder mallet & flint adze, rolled hide/stake pack, craftsman apron & wrist guards.",
	},
	"TRAINEE": {
		"name": "Barracks Trainee",
		"category": "Specialist",
		"weapon": "SPARRING_SPEAR",
		"offhand": "TARGET_SHIELD",
		"headgear": "TRAINING_BAND",
		"back_gear": "NONE",
		"has_cape": false,
		"attack_anim": "SPEAR_THRUST",
		"work_anim": "WORK_SPAR",
		"idle_stance": "SHIELD_GUARD",
		"summary": "Blunted wooden sparring spear, light hide training shield, padded chest-wrap & tied headband.",
	},
	"CAVEMAN": {
		"name": "Feral Caveman",
		"category": "Feral",
		"weapon": "BONE_CLUB",
		"offhand": "NONE",
		"headgear": "NONE",
		"back_gear": "FUR_PELT",
		"has_cape": false,
		"attack_anim": "HEAVY_SMASH",
		"idle_stance": "HEAVY_STANCE",
		"summary": "Gnarled mammoth-bone club, shaggy shoulder fur pelt, tusk belt & hunched primal silhouette.",
	},
	"FLINTMASK_SCOUT": {
		"name": "Flintmask Scout",
		"category": "Feral",
		"weapon": "BONE_CLUB",
		"offhand": "NONE",
		"headgear": "NONE",
		"back_gear": "FUR_PELT",
		"has_cape": false,
		"attack_anim": "HEAVY_SMASH",
		"idle_stance": "HEAVY_STANCE",
		"summary": "A light cave scout with a carved flint mask and hooked club.",
	},
}

const SQUAD_ORDER_NAMES := {
	SquadOrder.FOLLOW: "Follow Me",
	SquadOrder.HOLD: "Hold Position",
	SquadOrder.CHARGE: "Charge!",
	SquadOrder.RETREAT: "Retreat to Camp",
	SquadOrder.GUARD_BASE: "Guard Base",
}

const GOD_DATA := {
	PatronGod.NONE: {
		"name": "Unawakened Spirit",
		"title": "No Patron Deity",
		"buff_summary": "Build a Sacred Totem or open Religion [R] to choose a Patron God.",
		"blessing_name": "Leader's Rally",
		"blessing_desc": "Inspires nearby allies with +20% speed and heals 15 HP.",
		"color": Color(0.8, 0.8, 0.8),
	},
	PatronGod.SOL_KAR: {
		"name": "Sol-Kar",
		"title": "Sun & Hearth God",
		"buff_summary": "+20% daytime combat damage; +50% faster campfire healing.",
		"blessing_name": "Solar Radiance",
		"blessing_desc": "Scorches nearby enemies for 35 fire damage and heals allies within 10m.",
		"color": Color(1.0, 0.68, 0.18),
	},
	PatronGod.GAIA_MAR: {
		"name": "Gaia-Mar",
		"title": "Earth & Fallow Mother",
		"buff_summary": "+35% reproduction rate; +25% foraging & berry yields.",
		"blessing_name": "Fallow Renewal",
		"blessing_desc": "Restores 45 HP to all nearby tribesfolk and grants +15 Food.",
		"color": Color(0.35, 0.85, 0.42),
	},
	PatronGod.FEN_ROR: {
		"name": "Fen-Ror",
		"title": "Beast & Hunt Spirit",
		"buff_summary": "+20% move speed & hunting yields; +20% knife & bow crit chance.",
		"blessing_name": "Pack Frenzy",
		"blessing_desc": "Grants nearby warriors +40% attack & move speed for 10s.",
		"color": Color(0.85, 0.30, 0.25),
	},
	PatronGod.VALK_TOR: {
		"name": "Valk-Tor",
		"title": "Storm & Sky God",
		"buff_summary": "+25% spear damage, +10 points of spear and javelin knockback chance, and +25% force on a knockback. Warcry strikes foes with lightning.",
		"blessing_name": "Sky-Bolt Strike",
		"blessing_desc": "Calls storm lightning hitting up to 5 enemies around you for 42 damage.",
		"color": Color(0.45, 0.78, 1.0),
	},
	PatronGod.KRAG_UL: {
		"name": "Krag-Ul",
		"title": "Ancestor & Stone Spirit",
		"buff_summary": "+25% building HP; +20% natural armor & stone/flint gathering.",
		"blessing_name": "Stone Bulwark",
		"blessing_desc": "Hardens skin of nearby allies (+18 armor & stun immunity for 10s).",
		"color": Color(0.70, 0.65, 0.58),
	},
}

const TENET_DATA := {
	"PEACEFUL_OFFERING": {
		"name": "Peaceful Offering",
		"opposing": "BLOOD_SACRIFICE",
		"desc": "+15 Diplomatic opinion with neighbors; Shamans generate +30% more Faith.",
	},
	"BLOOD_SACRIFICE": {
		"name": "Blood Sacrifice",
		"opposing": "PEACEFUL_OFFERING",
		"desc": "Slaying enemies or megafauna grants +8 Faith and restores +10 HP.",
	},
	"KINSHIP": {
		"name": "Kinship of Tribes",
		"opposing": "SACRED_CONQUEST",
		"desc": "Assimilated colonists & enlightened cavemen join with +25% bonus stats.",
	},
	"SACRED_CONQUEST": {
		"name": "Sacred Conquest",
		"opposing": "KINSHIP",
		"desc": "+18% attack damage against rival tribesmen and fortifications.",
	},
	"ANCESTRAL_STONE": {
		"name": "Ancestral Stone",
		"opposing": "WILD_HARMONY",
		"desc": "-20% building stone/wood cost; Watchtowers deal +25% damage.",
	},
	"WILD_HARMONY": {
		"name": "Wild Harmony",
		"opposing": "ANCESTRAL_STONE",
		"desc": "+25% Hunter & Forager yield; wildlife less likely to ambush workers.",
	},
}

const TECH_TIER_NAMES := {
	1: "Tier I: Crude Wood & River Stone",
	2: "Tier II: Knapped Flint & Cured Hide",
	3: "Tier III: Obsidian Edge & Carved Bone",
}

const TIER_UNLOCK_LEVELS := {2: 4, 3: 8}
const TIER_UPGRADE_COSTS := {
	2: {"wood": 35, "stone": 30, "flint": 25, "hide": 15},
	3: {"wood": 50, "stone": 45, "flint": 40, "hide": 30, "bone": 25, "obsidian": 1},
}

# The owner confirmed the O13 knockback chances and forces on 24 November 2026.
enum DamageType { BLUNT, SLASH, STAB }
enum HitZone { HEAD, TORSO, ARMS, LEGS }

const SPEAR_DART := {
	"CRUDE_SPEAR": "CRUDE_JAVELIN", "STONE_SPEAR": "FLINT_JAVELIN",
	"GREAT_SPEAR": "BARBED_JAVELIN", "ANIMAL_TOOTH_SPEAR": "ANIMAL_TOOTH_JAVELIN",
	"DINO_TOOTH_SPEAR": "DINO_TOOTH_JAVELIN",
}


static func javelin_model(weapon: String) -> String:
	var id: String = SPEAR_DART.get(weapon, weapon)
	if WEAPON_DEFS.get(id, {}).get("projectile_type") != "JAVELIN":
		id = "BARBED_JAVELIN"
	return WEAPON_DEFS[id].glb_path


const JAVELIN_THROW_WEAPONS := [
	"CRUDE_SPEAR", "STONE_SPEAR", "GREAT_SPEAR", "ANIMAL_TOOTH_SPEAR", "DINO_TOOTH_SPEAR",
	"CRUDE_JAVELIN", "FLINT_JAVELIN", "BARBED_JAVELIN", "ANIMAL_TOOTH_JAVELIN", "DINO_TOOTH_JAVELIN",
]
const PEBBLE_RANGE := 10.0
const PEBBLE_DAMAGE := 7.0
const PEBBLE_WEAPON := {
	"damage_type": DamageType.BLUNT,
	"knockback_chance": 0.0,
	"knockback_force": 0.0,
}

const WEAPON_DEFS := {
	"UNARMED": {
		"id": "UNARMED",
		"name": "Fists",
		"damage_type": DamageType.BLUNT,
		"stock_key": "",
		"knockback_chance": 0.0,
		"knockback_force": 0.0,
		"slot": "MELEE",
		"min_tier": 1,
		"dmg_mult": 0.45,
		"range_override": 1.75,
		"cooldown_override": 0.62,
		"proc_weapon": "NONE",
		"proc_offhand": "NONE",
		"attack_anim": "UNARMED_PUNCH",
		"is_ranged": false,
		"desc": "Short punches and a raised forearm guard.",
	},
	"WOODEN_CLUB": {
		"id": "WOODEN_CLUB",
		"name": "Wooden Club",
		"damage_type": DamageType.BLUNT,
		"stock_key": "wooden_clubs",
		"knockback_chance": 0.08,
		"knockback_force": 4.0,
		"slot": "MELEE",
		"min_tier": 1,
		"dmg_mult": 0.85,
		"range_override": 2.20,
		"cooldown_mult": 1.12,
		"glb_path": "res://assets/models/gear/combat/wooden_club.glb",
		"proc_weapon": "WOODEN_CLUB",
		"proc_offhand": "NONE",
		"attack_anim": "LEADER_CLEAVE",
		"is_ranged": false,
		"desc": "A carved hardwood club with a weighted head.",
	},
	"GREAT_SPEAR": {
		"id": "GREAT_SPEAR",
		"damage_type": DamageType.STAB,
		"name": "Crafted Flint-Tipped Wooden Spear",
		"stock_key": "great_spears",
		"knockback_chance": 0.15,
		"knockback_force": 7.0,
		"warrior_class": WarriorClass.SPEARMAN,
		"slot": "MELEE",
		"min_tier": 1,
		"dmg_mult": 1.08,
		"range_override": 2.95,
		"cooldown_mult": 1.05,
		"move_mult": 0.98,
		"armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/combat/great_spear.glb",
		"proc_weapon": "GREAT_SPEAR",
		"attack_anim": "LEADER_CLEAVE",
		"is_ranged": false,
		"projectile_type": "",
		"desc": "Long-hafted chieftain spear balanced for sweeping cleaves and shield formations.",
	},
	"STONE_SPEAR": {
		"id": "STONE_SPEAR",
		"damage_type": DamageType.STAB,
		"name": "Flint-Tipped Wooden Spear",
		"stock_key": "spears",
		"knockback_chance": 0.10,
		"knockback_force": 6.5,
		"warrior_class": WarriorClass.SPEARMAN,
		"slot": "MELEE",
		"min_tier": 1,
		"dmg_mult": 1.0,
		"range_override": 0.0,
		"cooldown_mult": 1.0,
		"move_mult": 1.0,
		"armor_bonus": 2.0,
		"glb_path": "res://assets/models/gear/combat/stone_spear.glb",
		"proc_weapon": "SPEAR",
		"attack_anim": "SPEAR_THRUST",
		"is_ranged": false,
		"projectile_type": "",
		"desc": "Dependable flint-tipped war spear for thrusts and formations.",
	},
	"FLINT_DIRK": {
		"id": "FLINT_DIRK",
		"damage_type": DamageType.STAB,
		"name": "Flint Dirk Pair",
		"stock_key": "knives",
		"knockback_chance": 0.0,
		"knockback_force": 0.0,
		"warrior_class": WarriorClass.KNIFE_RAIDER,
		"slot": "MELEE",
		"min_tier": 1,
		"dmg_mult": 0.85,
		"range_override": 1.9,
		"cooldown_mult": 0.65,
		"move_mult": 1.12,
		"armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/combat/flint_dirk.glb",
		"offhand_glb": "res://assets/models/gear/combat/flint_dirk.glb",
		"proc_weapon": "KNIFE",
		"proc_offhand": "OFFHAND_DIRK",
		"uses_both_hands": true,
		"attack_anim": "DUAL_SLASH",
		"is_ranged": false,
		"projectile_type": "",
		"desc": "Twin knapped flint blades for rapid flanking strikes and agile movement.",
	},
	"HUNTING_BOW": {
		"id": "HUNTING_BOW",
		"damage_type": DamageType.STAB,
		"name": "Hunting Bow",
		"stock_key": "bows",
		"knockback_chance": 0.0,
		"knockback_force": 0.0,
		"warrior_class": WarriorClass.ARCHER,
		"slot": "RANGED",
		"min_tier": 1,
		"dmg_mult": 1.0,
		"range_override": 17.5,
		"cooldown_mult": 1.22,
		"move_mult": 1.0,
		"armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/archer/arrow.glb",
		"offhand_glb": "res://assets/models/gear/archer/bow_draw.glb",
		"proc_weapon": "ARROW_HAND",
		"proc_offhand": "BOW",
		"uses_both_hands": true,
		"attack_anim": "BOW_SHOT",
		"is_ranged": true,
		"projectile_type": "ARROW",
		"desc": "Curved sinew-backed hunting bow firing flint-headed arrows from afar.",
	},
	"WAR_CLUB": {
		"id": "WAR_CLUB",
		"damage_type": DamageType.BLUNT,
		"name": "Bone Club",
		"stock_key": "clubs",
		"knockback_chance": 0.30,
		"knockback_force": 8.5,
		"warrior_class": WarriorClass.BRUTE,
		"slot": "MELEE",
		"min_tier": 1,
		"dmg_mult": 1.24,
		"range_override": 2.45,
		"cooldown_mult": 1.28,
		"move_mult": 0.94,
		"armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/combat/war_club.glb",
		"offhand_glb": "",
		"proc_weapon": "WAR_CLUB",
		"proc_offhand": "NONE",
		"attack_anim": "HEAVY_SMASH",
		"is_ranged": false,
		"projectile_type": "",
		"desc": "Heavy jawbone and flint maul built for shattering shields and fortifications.",
	},
	"DEEP_SHIV": {
		"id": "DEEP_SHIV", "damage_type": DamageType.STAB, "name": "Deep Shiv", "stock_key": "knives",
		"knockback_chance": 0.0, "knockback_force": 0.0, "warrior_class": WarriorClass.KNIFE_RAIDER,
		"slot": "MELEE", "min_tier": 1, "dmg_mult": 0.88, "range_override": 1.95,
		"cooldown_mult": 0.74, "move_mult": 1.08, "armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/combat/deep_shiv.glb", "proc_weapon": "KNIFE",
		"proc_offhand": "NONE", "attack_anim": "DUAL_SLASH", "is_ranged": false,
		"desc": "A compact obsidian shiv carried by Deeproot cave scouts.",
	},
	"GLOOM_CLUB": {
		"id": "GLOOM_CLUB", "damage_type": DamageType.BLUNT, "name": "Gloom Club", "stock_key": "clubs",
		"knockback_chance": 0.18, "knockback_force": 5.5, "warrior_class": WarriorClass.BRUTE,
		"slot": "MELEE", "min_tier": 1, "dmg_mult": 1.06, "range_override": 2.25,
		"cooldown_mult": 1.05, "move_mult": 0.98, "armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/combat/gloom_club.glb", "proc_weapon": "WAR_CLUB",
		"proc_offhand": "NONE", "attack_anim": "HEAVY_SMASH", "is_ranged": false,
		"desc": "A knotted gloom-wood cudgel kept close by Gloomcap wardens.",
	},
	"BARBED_JAVELIN": {
		"id": "BARBED_JAVELIN",
		"damage_type": DamageType.STAB,
		"name": "Crafted Flint-Tipped Wooden Javelin",
		"stock_key": "javelins",
		"knockback_chance": 0.10,
		"knockback_force": 6.0,
		"warrior_class": WarriorClass.JAVELINEER,
		"slot": "RANGED", "shot_kg": 0.72,
		"min_tier": 1,
		"dmg_mult": 1.0,
		"range_override": 11.5,
		"cooldown_mult": 1.26,
		"move_mult": 1.06,
		"armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/combat/barbed_javelin.glb",
		"proc_weapon": "JAVELIN",
		"attack_anim": "JAVELIN_THROW",
		"is_ranged": true,
		"projectile_type": "JAVELIN",
		"desc": "Balanced throwing spear for mobile skirmishing.",
	},
	"RAWHIDE_SLING": {
		"id": "RAWHIDE_SLING",
		"damage_type": DamageType.BLUNT,
		"name": "Hide Sling",
		"stock_key": "slings",
		"knockback_chance": 0.14,
		"knockback_force": 4.8,
		"warrior_class": WarriorClass.SLINGER,
		"slot": "RANGED", "shot_kg": 0.48,
		"min_tier": 1,
		"dmg_mult": 0.90,
		"range_override": 14.5,
		"cooldown_mult": 0.92,
		"move_mult": 1.08,
		"armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/slinger/sling_rawhide.glb",
		"offhand_glb": "",
		"proc_weapon": "SLING",
		"proc_offhand": "NONE",
		"attack_anim": "SLING_THROW",
		"is_ranged": true,
		"projectile_type": "SLING_STONE",
		"desc": "Braided rawhide sling hurling heavy river stones that bruise armor and can stun targets.",
	},
	"OBSIDIAN_CLEAVER": {
		"id": "OBSIDIAN_CLEAVER",
		"damage_type": DamageType.SLASH,
		"name": "Obsidian Cleaver",
		"stock_key": "obsidian_cleavers",
		"knockback_chance": 0.20,
		"knockback_force": 7.5,
		"warrior_class": WarriorClass.BRUTE,
		"slot": "MELEE",
		"min_tier": 3,
		"dmg_mult": 1.26,
		"range_override": 2.60,
		"cooldown_mult": 1.06,
		"move_mult": 0.97,
		"armor_bonus": 1.0,
		"glb_path": "res://assets/models/gear/combat/obsidian_cleaver.glb",
		"offhand_glb": "",
		"proc_weapon": "WAR_CLUB",
		"proc_offhand": "NONE",
		"attack_anim": "HEAVY_SMASH",
		"is_ranged": false,
		"projectile_type": "",
		"desc": "Tier III volcanic-glass cleaver-maul that carves through armor and bone.",
	},
	"CRUDE_SPEAR": {
		"id": "CRUDE_SPEAR", "model_id": "STONE_SPEAR",
		"damage_type": DamageType.STAB,
		"name": "Crude Wooden Spear",
		"stock_key": "crude_spears",
		"knockback_chance": 0.06,
		"knockback_force": 4.5,
		"warrior_class": WarriorClass.SPEARMAN,
		"slot": "MELEE",
		"min_tier": 1,
		"dmg_mult": 0.81,
		"range_override": 2.05,
		"cooldown_mult": 0.94,
		"move_mult": 1.0,
		"armor_bonus": 2.0,
		"glb_path": "res://assets/models/gear/combat/crude_spear.glb",
		"proc_weapon": "SPEAR",
		"attack_anim": "SPEAR_THRUST",
		"is_ranged": false,
		"projectile_type": "",
		"desc": "Short sharpened wood. Quick to recover, with little weight behind a sweep.",
	},
	"ANIMAL_TOOTH_SPEAR": {
		"id": "ANIMAL_TOOTH_SPEAR", "model_id": "STONE_SPEAR",
		"damage_type": DamageType.STAB,
		"name": "Animal-Tooth Spear",
		"stock_key": "animal_tooth_spears",
		"knockback_chance": 0.12,
		"knockback_force": 6.8,
		"warrior_class": WarriorClass.SPEARMAN,
		"slot": "MELEE",
		"min_tier": 2,
		"dmg_mult": 1.14,
		"range_override": 2.55,
		"cooldown_mult": 1.04,
		"move_mult": 1.0,
		"armor_bonus": 2.0,
		"glb_path": "res://assets/models/gear/combat/animal_tooth_spear.glb",
		"proc_weapon": "SPEAR",
		"attack_anim": "SPEAR_THRUST",
		"is_ranged": false,
		"projectile_type": "",
		"desc": "A short spear with a sinew-bound tooth. Keep a shield in the other hand.",
	},
	"DINO_TOOTH_SPEAR": {
		"id": "DINO_TOOTH_SPEAR", "model_id": "GREAT_SPEAR",
		"damage_type": DamageType.STAB,
		"name": "Dino-Tooth Spear",
		"stock_key": "dino_tooth_spears",
		"knockback_chance": 0.18,
		"knockback_force": 7.6,
		"warrior_class": WarriorClass.SPEARMAN,
		"slot": "MELEE",
		"min_tier": 3,
		"dmg_mult": 1.25,
		"range_override": 3.1,
		"cooldown_mult": 1.18,
		"move_mult": 0.98,
		"armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/combat/dino_tooth_spear.glb",
		"proc_weapon": "GREAT_SPEAR",
		"attack_anim": "LEADER_CLEAVE",
		"is_ranged": false,
		"projectile_type": "",
		"desc": "A long, heavy point. Use both hands for a full thrust.",
	},
	"CRUDE_CLUB": {
		"id": "CRUDE_CLUB", "model_id": "WOODEN_CLUB",
		"name": "Crude Wooden Club",
		"damage_type": DamageType.BLUNT,
		"stock_key": "crude_clubs",
		"knockback_chance": 0.05,
		"knockback_force": 3.6,
		"warrior_class": WarriorClass.BRUTE,
		"slot": "MELEE",
		"min_tier": 1,
		"dmg_mult": 0.74,
		"range_override": 2.0,
		"cooldown_mult": 0.97,
		"glb_path": "res://assets/models/gear/combat/crude_club.glb",
		"proc_weapon": "WOODEN_CLUB",
		"proc_offhand": "NONE",
		"attack_anim": "LEADER_CLEAVE",
		"is_ranged": false,
		"desc": "A light branch for fast, short swings.",
	},
	"STONE_CLUB": {
		"id": "STONE_CLUB", "model_id": "WAR_CLUB",
		"damage_type": DamageType.BLUNT,
		"name": "Stone Club",
		"stock_key": "stone_clubs",
		"knockback_chance": 0.21,
		"knockback_force": 7.0,
		"warrior_class": WarriorClass.BRUTE,
		"slot": "MELEE",
		"min_tier": 1,
		"dmg_mult": 1.06,
		"range_override": 2.28,
		"cooldown_mult": 1.2,
		"move_mult": 0.94,
		"armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/combat/stone_club.glb",
		"offhand_glb": "",
		"proc_weapon": "WAR_CLUB",
		"proc_offhand": "NONE",
		"attack_anim": "HEAVY_SMASH",
		"is_ranged": false,
		"projectile_type": "",
		"desc": "A rawhide-bound stone head. Slower to turn, harder to stop.",
	},
	"BARBED_BONE_CLUB": {
		"id": "BARBED_BONE_CLUB", "model_id": "WAR_CLUB",
		"damage_type": DamageType.BLUNT,
		"name": "Barbed Bone Club",
		"stock_key": "barbed_bone_clubs",
		"knockback_chance": 0.34,
		"knockback_force": 9.2,
		"warrior_class": WarriorClass.BRUTE,
		"slot": "MELEE",
		"min_tier": 3,
		"dmg_mult": 1.32,
		"range_override": 2.55,
		"cooldown_mult": 1.36,
		"move_mult": 0.94,
		"armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/combat/barbed_bone_club.glb",
		"offhand_glb": "",
		"proc_weapon": "WAR_CLUB",
		"proc_offhand": "NONE",
		"attack_anim": "HEAVY_SMASH",
		"is_ranged": false,
		"projectile_type": "",
		"desc": "A heavy, barbed striking head. Commit both hands to the downswing.",
	},
	"CRUDE_KNIFE": {
		"id": "CRUDE_KNIFE", "model_id": "FLINT_DIRK",
		"damage_type": DamageType.STAB,
		"name": "Crude Stone Knife Pair",
		"stock_key": "crude_knives",
		"knockback_chance": 0.0,
		"knockback_force": 0.0,
		"warrior_class": WarriorClass.KNIFE_RAIDER,
		"slot": "MELEE",
		"min_tier": 1,
		"dmg_mult": 0.73,
		"range_override": 1.82,
		"cooldown_mult": 0.68,
		"move_mult": 1.12,
		"armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/combat/crude_knife.glb",
		"offhand_glb": "res://assets/models/gear/combat/crude_knife.glb",
		"proc_weapon": "KNIFE",
		"proc_offhand": "OFFHAND_DIRK",
		"uses_both_hands": true,
		"attack_anim": "DUAL_SLASH",
		"is_ranged": false,
		"projectile_type": "",
		"desc": "Paired blades for fast crossing cuts and a short point-first jab.",
	},
	"CRAFTED_FLINT_KNIFE": {
		"id": "CRAFTED_FLINT_KNIFE", "model_id": "FLINT_DIRK",
		"damage_type": DamageType.STAB,
		"name": "Crafted Flint Knife Pair",
		"stock_key": "crafted_flint_knives",
		"knockback_chance": 0.0,
		"knockback_force": 0.0,
		"warrior_class": WarriorClass.KNIFE_RAIDER,
		"slot": "MELEE",
		"min_tier": 1,
		"dmg_mult": 0.94,
		"range_override": 1.98,
		"cooldown_mult": 0.64,
		"move_mult": 1.12,
		"armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/combat/crafted_flint_knife.glb",
		"offhand_glb": "res://assets/models/gear/combat/crafted_flint_knife.glb",
		"proc_weapon": "KNIFE",
		"proc_offhand": "OFFHAND_DIRK",
		"uses_both_hands": true,
		"attack_anim": "DUAL_SLASH",
		"is_ranged": false,
		"projectile_type": "",
		"desc": "Paired blades for fast crossing cuts and a short point-first jab.",
	},
	"BONE_KNIFE": {
		"id": "BONE_KNIFE", "model_id": "FLINT_DIRK",
		"damage_type": DamageType.STAB,
		"name": "Bone Knife Pair",
		"stock_key": "bone_knives",
		"knockback_chance": 0.0,
		"knockback_force": 0.0,
		"warrior_class": WarriorClass.KNIFE_RAIDER,
		"slot": "MELEE",
		"min_tier": 2,
		"dmg_mult": 1.02,
		"range_override": 2.06,
		"cooldown_mult": 0.62,
		"move_mult": 1.12,
		"armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/combat/bone_knife.glb",
		"offhand_glb": "res://assets/models/gear/combat/bone_knife.glb",
		"proc_weapon": "KNIFE",
		"proc_offhand": "OFFHAND_DIRK",
		"uses_both_hands": true,
		"attack_anim": "DUAL_SLASH",
		"is_ranged": false,
		"projectile_type": "",
		"desc": "Paired blades for fast crossing cuts and a short point-first jab.",
	},
	"OBSIDIAN_KNIFE": {
		"id": "OBSIDIAN_KNIFE", "model_id": "FLINT_DIRK",
		"damage_type": DamageType.STAB,
		"name": "Obsidian Knife Pair",
		"stock_key": "obsidian_knives",
		"knockback_chance": 0.0,
		"knockback_force": 0.0,
		"warrior_class": WarriorClass.KNIFE_RAIDER,
		"slot": "MELEE",
		"min_tier": 3,
		"dmg_mult": 1.14,
		"range_override": 2.14,
		"cooldown_mult": 0.6,
		"move_mult": 1.12,
		"armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/combat/obsidian_knife.glb",
		"offhand_glb": "res://assets/models/gear/combat/obsidian_knife.glb",
		"proc_weapon": "KNIFE",
		"proc_offhand": "OFFHAND_DIRK",
		"uses_both_hands": true,
		"attack_anim": "DUAL_SLASH",
		"is_ranged": false,
		"projectile_type": "",
		"desc": "Paired blades for fast crossing cuts and a short point-first jab.",
	},
	"CRUDE_CLEAVER": {
		"id": "CRUDE_CLEAVER", "model_id": "OBSIDIAN_CLEAVER",
		"damage_type": DamageType.SLASH,
		"name": "Crude Stone Cleaver",
		"stock_key": "crude_cleavers",
		"knockback_chance": 0.12,
		"knockback_force": 5.5,
		"warrior_class": WarriorClass.BRUTE,
		"slot": "MELEE",
		"min_tier": 1,
		"dmg_mult": 0.86,
		"range_override": 2.2,
		"cooldown_mult": 1.14,
		"move_mult": 0.97,
		"armor_bonus": 1.0,
		"glb_path": "res://assets/models/gear/combat/crude_cleaver.glb",
		"offhand_glb": "",
		"proc_weapon": "WAR_CLUB",
		"proc_offhand": "NONE",
		"attack_anim": "HEAVY_SMASH",
		"is_ranged": false,
		"projectile_type": "",
		"desc": "A broad, weighted blade for chopping down or across. Lead with the edge.",
	},
	"FLINT_CLEAVER": {
		"id": "FLINT_CLEAVER", "model_id": "OBSIDIAN_CLEAVER",
		"damage_type": DamageType.SLASH,
		"name": "Flint Cleaver",
		"stock_key": "flint_cleavers",
		"knockback_chance": 0.14,
		"knockback_force": 6.0,
		"warrior_class": WarriorClass.BRUTE,
		"slot": "MELEE",
		"min_tier": 1,
		"dmg_mult": 0.97,
		"range_override": 2.3,
		"cooldown_mult": 1.12,
		"move_mult": 0.97,
		"armor_bonus": 1.0,
		"glb_path": "res://assets/models/gear/combat/flint_cleaver.glb",
		"offhand_glb": "",
		"proc_weapon": "WAR_CLUB",
		"proc_offhand": "NONE",
		"attack_anim": "HEAVY_SMASH",
		"is_ranged": false,
		"projectile_type": "",
		"desc": "A broad, weighted blade for chopping down or across. Lead with the edge.",
	},
	"CRAFTED_FLINT_CLEAVER": {
		"id": "CRAFTED_FLINT_CLEAVER", "model_id": "OBSIDIAN_CLEAVER",
		"damage_type": DamageType.SLASH,
		"name": "Crafted Flint Cleaver",
		"stock_key": "crafted_flint_cleavers",
		"knockback_chance": 0.16,
		"knockback_force": 6.5,
		"warrior_class": WarriorClass.BRUTE,
		"slot": "MELEE",
		"min_tier": 1,
		"dmg_mult": 1.06,
		"range_override": 2.4,
		"cooldown_mult": 1.1,
		"move_mult": 0.97,
		"armor_bonus": 1.0,
		"glb_path": "res://assets/models/gear/combat/crafted_flint_cleaver.glb",
		"offhand_glb": "",
		"proc_weapon": "WAR_CLUB",
		"proc_offhand": "NONE",
		"attack_anim": "HEAVY_SMASH",
		"is_ranged": false,
		"projectile_type": "",
		"desc": "A broad, weighted blade for chopping down or across. Lead with the edge.",
	},
	"BONE_CLEAVER": {
		"id": "BONE_CLEAVER", "model_id": "OBSIDIAN_CLEAVER",
		"damage_type": DamageType.SLASH,
		"name": "Bone Cleaver",
		"stock_key": "bone_cleavers",
		"knockback_chance": 0.18,
		"knockback_force": 7.0,
		"warrior_class": WarriorClass.BRUTE,
		"slot": "MELEE",
		"min_tier": 2,
		"dmg_mult": 1.16,
		"range_override": 2.5,
		"cooldown_mult": 1.08,
		"move_mult": 0.97,
		"armor_bonus": 1.0,
		"glb_path": "res://assets/models/gear/combat/bone_cleaver.glb",
		"offhand_glb": "",
		"proc_weapon": "WAR_CLUB",
		"proc_offhand": "NONE",
		"attack_anim": "HEAVY_SMASH",
		"is_ranged": false,
		"projectile_type": "",
		"desc": "A broad, weighted blade for chopping down or across. Lead with the edge.",
	},
	"CRUDE_JAVELIN": {
		"id": "CRUDE_JAVELIN", "model_id": "BARBED_JAVELIN",
		"damage_type": DamageType.STAB,
		"name": "Crude Wooden Javelin",
		"stock_key": "crude_javelins",
		"knockback_chance": 0.06,
		"knockback_force": 4.0,
		"warrior_class": WarriorClass.JAVELINEER,
		"slot": "RANGED", "shot_kg": 0.43,
		"min_tier": 1,
		"dmg_mult": 0.77,
		"range_override": 9.5,
		"cooldown_mult": 1.26,
		"move_mult": 1.06,
		"armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/combat/crude_javelin.glb",
		"proc_weapon": "JAVELIN",
		"attack_anim": "JAVELIN_THROW",
		"is_ranged": true,
		"projectile_type": "JAVELIN",
		"desc": "Pull back and drive the arm forward to throw. F also makes a quick cast.",
	},
	"FLINT_JAVELIN": {
		"id": "FLINT_JAVELIN", "model_id": "BARBED_JAVELIN",
		"damage_type": DamageType.STAB,
		"name": "Flint-Tipped Wooden Javelin",
		"stock_key": "flint_javelins",
		"knockback_chance": 0.08,
		"knockback_force": 5.0,
		"warrior_class": WarriorClass.JAVELINEER,
		"slot": "RANGED", "shot_kg": 0.57,
		"min_tier": 1,
		"dmg_mult": 0.91,
		"range_override": 10.5,
		"cooldown_mult": 1.26,
		"move_mult": 1.06,
		"armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/combat/flint_javelin.glb",
		"proc_weapon": "JAVELIN",
		"attack_anim": "JAVELIN_THROW",
		"is_ranged": true,
		"projectile_type": "JAVELIN",
		"desc": "Pull back and drive the arm forward to throw. F also makes a quick cast.",
	},
	"ANIMAL_TOOTH_JAVELIN": {
		"id": "ANIMAL_TOOTH_JAVELIN", "model_id": "BARBED_JAVELIN",
		"damage_type": DamageType.STAB,
		"name": "Animal-Tooth Javelin",
		"stock_key": "animal_tooth_javelins",
		"knockback_chance": 0.13,
		"knockback_force": 6.8,
		"warrior_class": WarriorClass.JAVELINEER,
		"slot": "RANGED", "shot_kg": 0.87,
		"min_tier": 2,
		"dmg_mult": 1.13,
		"range_override": 12.0,
		"cooldown_mult": 1.26,
		"move_mult": 1.06,
		"armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/combat/animal_tooth_javelin.glb",
		"proc_weapon": "JAVELIN",
		"attack_anim": "JAVELIN_THROW",
		"is_ranged": true,
		"projectile_type": "JAVELIN",
		"desc": "Pull back and drive the arm forward to throw. F also makes a quick cast.",
	},
	"DINO_TOOTH_JAVELIN": {
		"id": "DINO_TOOTH_JAVELIN", "model_id": "BARBED_JAVELIN",
		"damage_type": DamageType.STAB,
		"name": "Dino-Tooth Javelin",
		"stock_key": "dino_tooth_javelins",
		"knockback_chance": 0.16,
		"knockback_force": 7.5,
		"warrior_class": WarriorClass.JAVELINEER,
		"slot": "RANGED", "shot_kg": 1.04,
		"min_tier": 3,
		"dmg_mult": 1.25,
		"range_override": 12.5,
		"cooldown_mult": 1.26,
		"move_mult": 1.06,
		"armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/combat/dino_tooth_javelin.glb",
		"proc_weapon": "JAVELIN",
		"attack_anim": "JAVELIN_THROW",
		"is_ranged": true,
		"projectile_type": "JAVELIN",
		"desc": "Pull back and drive the arm forward to throw. F also makes a quick cast.",
	},
	"LEAF_SLING": {
		"id": "LEAF_SLING", "model_id": "RAWHIDE_SLING",
		"damage_type": DamageType.BLUNT,
		"name": "Leaf Sling",
		"stock_key": "leaf_slings",
		"knockback_chance": 0.08,
		"knockback_force": 3.7,
		"warrior_class": WarriorClass.SLINGER,
		"slot": "RANGED", "shot_kg": 0.3,
		"min_tier": 1,
		"dmg_mult": 0.73,
		"range_override": 12.0,
		"cooldown_mult": 0.92,
		"move_mult": 1.08,
		"armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/slinger/sling_fiber.glb",
		"offhand_glb": "",
		"proc_weapon": "SLING",
		"proc_offhand": "NONE",
		"attack_anim": "SLING_THROW",
		"is_ranged": true,
		"projectile_type": "SLING_STONE",
		"desc": "Circle to wind up and release as the stone travels forward.",
	},
	"REINFORCED_SLING": {
		"id": "REINFORCED_SLING", "model_id": "RAWHIDE_SLING",
		"damage_type": DamageType.BLUNT,
		"name": "Reinforced Hide Sling",
		"stock_key": "reinforced_slings",
		"knockback_chance": 0.18,
		"knockback_force": 5.8,
		"warrior_class": WarriorClass.SLINGER,
		"slot": "RANGED", "shot_kg": 0.68,
		"min_tier": 3,
		"dmg_mult": 1.12,
		"range_override": 16.0,
		"cooldown_mult": 0.92,
		"move_mult": 1.08,
		"armor_bonus": 0.0,
		"glb_path": "res://assets/models/gear/slinger/sling_bone.glb",
		"offhand_glb": "",
		"proc_weapon": "SLING",
		"proc_offhand": "NONE",
		"attack_anim": "SLING_THROW",
		"is_ranged": true,
		"projectile_type": "SLING_STONE",
		"desc": "Circle to wind up and release as the stone travels forward.",
	},
}

const ARMOR_DEFS := {
	"NONE": {
		"id": "NONE",
		"coverage": [],
		"resistance": {DamageType.BLUNT: 0.00, DamageType.SLASH: 0.00, DamageType.STAB: 0.00},
		"name": "Unarmored",
		"stock_key": "",
		"min_tier": 1,
		"armor_bonus": 0.0,
		"hp_bonus": 0.0,
		"move_mult": 1.0,
		"glb_path": "",
		"tint": Color.WHITE,
		"desc": "Simple tribal wraps offering full agility but no armor protection.",
	},
	"HIDE_TUNIC": {
		"id": "HIDE_TUNIC",
		"coverage": [HitZone.TORSO, HitZone.ARMS],
		"resistance": {DamageType.BLUNT: 0.12, DamageType.SLASH: 0.24, DamageType.STAB: 0.08},
		"name": "Cured Hide Tunic",
		"stock_key": "hide_tunic",
		"min_tier": 1,
		"armor_bonus": 5.0,
		"hp_bonus": 10.0,
		"move_mult": 1.0,
		"glb_path": "res://assets/models/gear/forager/workwear.glb",
		"tint": Color.WHITE,
		"desc": "Lightweight cured leather tunic granting modest protection with zero weight penalty.",
	},
	"BONE_GUARD": {
		"id": "BONE_GUARD",
		"coverage": [HitZone.TORSO, HitZone.ARMS],
		"resistance": {DamageType.BLUNT: 0.13, DamageType.SLASH: 0.18, DamageType.STAB: 0.30},
		"name": "Bone & Hide Guard",
		"stock_key": "armor",
		"min_tier": 1,
		"armor_bonus": 8.0,
		"hp_bonus": 0.0,
		"move_mult": 1.0,
		"glb_path": "res://assets/models/gear/spearman/bone_guard.glb",
		"tint": Color.WHITE,
		"desc": "Stitched hide harness plated with carved beast ribs and shoulder guards.",
	},
	"PELT_MANTLE": {
		"id": "PELT_MANTLE",
		"coverage": [HitZone.TORSO, HitZone.ARMS],
		"resistance": {DamageType.BLUNT: 0.30, DamageType.SLASH: 0.20, DamageType.STAB: 0.12},
		"name": "Trophy Pelt Mantle",
		"stock_key": "pelt_mantle",
		"min_tier": 2,
		"armor_bonus": 10.0,
		"hp_bonus": 25.0,
		"move_mult": 0.98,
		"glb_path": "res://assets/models/gear/caveman/trophy_pelt.glb",
		"tint": Color.WHITE,
		"desc": "Thick predator-fur mantle reinforced with trophy bone plates for hardy frontliners.",
	},
	"OBSIDIAN_PLATE": {
		"id": "OBSIDIAN_PLATE",
		"coverage": [HitZone.TORSO, HitZone.ARMS],
		"resistance": {DamageType.BLUNT: 0.20, DamageType.SLASH: 0.28, DamageType.STAB: 0.40},
		"name": "Obsidian Bone Plate",
		"stock_key": "obsidian_plate",
		"min_tier": 3,
		"armor_bonus": 18.0,
		"hp_bonus": 40.0,
		"move_mult": 0.95,
		"glb_path": "res://assets/models/gear/spearman/bone_guard.glb",
		"tint": Color(0.20, 0.16, 0.26),
		"desc": "Tier III interlocking obsidian and mammoth-bone harness forged for warlords.",
	},
}

const OFFHAND_DEFS := {
	"NONE": {"id": "NONE", "name": "None", "stock_key": "", "min_tier": 1, "kind": "NONE"},
	"TORCH": {
		"id": "TORCH", "name": "Cave Torch (loaned)", "stock_key": "", "min_tier": 1, "kind": "LIGHT",
		"glb_path": "res://scenes/gear/cave_torch.tscn",
		"fp_rot_deg": Vector3(-3.0, -9.0, 3.0), "fp_scale": 0.78,
	},
	"WOOD_SHIELD": {
		"id": "WOOD_SHIELD", "name": "Wood Shield", "stock_key": "wood_shields", "min_tier": 1,
		"armor_bonus": 3.0, "kind": "SHIELD", "guard_chance": 0.13, "block_cost_mult": 0.88, "proc": "WOOD_SHIELD", "glb_path": "res://assets/models/gear/wood_shield.glb",
	},
	"HIDE_BUCKLER": {
		"id": "HIDE_BUCKLER", "name": "Hide Buckler", "stock_key": "hide_bucklers", "min_tier": 1,
		"armor_bonus": 5.0, "kind": "SHIELD", "guard_chance": 0.18, "block_cost_mult": 0.80, "parry_chance": 0.06, "proc": "BUCKLER_SHIELD", "glb_path": "res://assets/models/gear/spearman/hide_buckler.glb",
	},
	"BONE_SHIELD": {
		"id": "BONE_SHIELD", "name": "Bone Shield", "stock_key": "bone_shields", "min_tier": 2,
		"armor_bonus": 8.0, "kind": "SHIELD", "guard_chance": 0.20, "block_cost_mult": 0.68, "proc": "BONE_SHIELD", "glb_path": "res://assets/models/gear/bone_shield.glb",
	},
}

const HEAD_DEFS := {
	"NONE": {"id": "NONE", "name": "None", "stock_key": "", "min_tier": 1},
	"HIDE_HOOD": {
		"id": "HIDE_HOOD", "name": "Hide Hood", "stock_key": "hide_hoods", "min_tier": 1,
		"armor_bonus": 3.0, "coverage": [HitZone.HEAD],
		"resistance": {DamageType.SLASH: 0.16},
		"glb_path": "res://assets/models/gear/hide_hood.glb",
	},
	"BONE_HELM": {
		"id": "BONE_HELM", "name": "Bone Helm", "stock_key": "bone_helms", "min_tier": 2,
		"armor_bonus": 6.0, "coverage": [HitZone.HEAD],
		"resistance": {DamageType.BLUNT: 0.13, DamageType.STAB: 0.20},
		"glb_path": "res://assets/models/gear/bone_helm.glb",
	},
	"OBSIDIAN_HELM": {
		"id": "OBSIDIAN_HELM", "name": "Obsidian Helm", "stock_key": "obsidian_helms", "min_tier": 3,
		"armor_bonus": 9.0, "coverage": [HitZone.HEAD],
		"resistance": {DamageType.BLUNT: 0.16, DamageType.STAB: 0.32}, "hp_bonus": 5.0,
		"glb_path": "res://assets/models/gear/obsidian_helm.glb",
	},
}

const LEGS_DEFS := {
	"NONE": {"id": "NONE", "name": "None", "stock_key": "", "min_tier": 1},
	"HIDE_LEGGINGS": {
		"id": "HIDE_LEGGINGS", "name": "Hide Leggings", "stock_key": "hide_leggings", "min_tier": 1,
		"armor_bonus": 3.0, "coverage": [HitZone.LEGS],
		"resistance": {DamageType.SLASH: 0.12},
		"glb_path": "res://assets/models/gear/hide_leggings.glb",
	},
	"BONE_GREAVES": {
		"id": "BONE_GREAVES", "name": "Bone Greaves", "stock_key": "bone_greaves", "min_tier": 2,
		"armor_bonus": 6.0, "coverage": [HitZone.LEGS],
		"resistance": {DamageType.BLUNT: 0.15, DamageType.STAB: 0.18},
		"glb_path": "res://assets/models/gear/bone_greaves.glb",
	},
	"OBSIDIAN_GREAVES": {
		"id": "OBSIDIAN_GREAVES", "name": "Obsidian Greaves", "stock_key": "obsidian_greaves", "min_tier": 3,
		"armor_bonus": 9.0, "coverage": [HitZone.LEGS],
		"resistance": {DamageType.SLASH: 0.21, DamageType.STAB: 0.24}, "glb_path": "res://assets/models/gear/bone_greaves.glb", "tint": Color(0.23, 0.17, 0.28),
	},
}

const FEET_DEFS := {
	"NONE": {"id": "NONE", "name": "None", "stock_key": "", "min_tier": 1},
	"HIDE_WRAPS": {
		"id": "HIDE_WRAPS", "name": "Hide Wraps", "stock_key": "hide_wraps", "min_tier": 1,
		"armor_bonus": 1.0, "coverage": [HitZone.LEGS],
		"move_mult": 1.04,
		"glb_path": "res://assets/models/gear/hide_wraps.glb",
	},
	"PELT_BOOTS": {
		"id": "PELT_BOOTS", "name": "Pelt Boots", "stock_key": "pelt_boots", "min_tier": 2,
		"armor_bonus": 2.0, "coverage": [HitZone.LEGS],
		"move_mult": 1.06, "sprint_cost_mult": 0.90,
		"glb_path": "res://assets/models/gear/pelt_boots.glb",
	},
	"RIDGE_STRIDERS": {
		"id": "RIDGE_STRIDERS", "name": "Ridge Striders", "stock_key": "ridge_striders", "min_tier": 3,
		"armor_bonus": 3.0, "coverage": [HitZone.LEGS],
		"move_mult": 1.08, "bog_resistance": 0.35, "glb_path": "res://assets/models/gear/pelt_boots.glb", "tint": Color(0.48, 0.31, 0.22),
	},
}

const EQUIPMENT_SLOTS := {
	"equipped_weapon_id": {"label": "Weapon", "defs": WEAPON_DEFS},
	"equipped_offhand_id": {"label": "Off-hand", "defs": OFFHAND_DEFS},
	"equipped_head_id": {"label": "Helmet", "defs": HEAD_DEFS},
	"equipped_armor_id": {"label": "Chest Armor", "defs": ARMOR_DEFS},
	"equipped_legs_id": {"label": "Legs", "defs": LEGS_DEFS},
	"equipped_feet_id": {"label": "Foot Wraps", "defs": FEET_DEFS},
}

const EXTRA_EQUIPMENT_SLOTS := ["equipped_offhand_id", "equipped_head_id", "equipped_legs_id", "equipped_feet_id"]

const CRAFT_RECIPES := {
	"crude_spears": {
		"name": "Crude Wooden Spear", "costs": {"wood": 3},
		"weapon_bench": true, "craft_time": 4.0, "weapon_id": "CRUDE_SPEAR", "min_tier": 1,
	},
	"spears": {
		"name": "Flint-Tipped Wooden Spear",
		"costs": {"wood": 5, "stone": 3, "flint": 2},
		"weapon_bench": true,
		"craft_time": 4.0,
		"weapon_id": "STONE_SPEAR",
		"min_tier": 1,
	},
	"great_spears": {
		"name": "Crafted Flint-Tipped Wooden Spear",
		"costs": {"wood": 6, "flint": 4, "bone": 2},
		"weapon_bench": true,
		"craft_time": 5.2,
		"weapon_id": "GREAT_SPEAR",
		"min_tier": 1,
	},
	"animal_tooth_spears": {
		"name": "Animal-Tooth Spear", "costs": {"wood": 5, "bone": 4, "hide": 2},
		"weapon_bench": true, "craft_time": 6.0, "weapon_id": "ANIMAL_TOOTH_SPEAR", "min_tier": 2,
	},
	"dino_tooth_spears": {
		"name": "Dino-Tooth Spear", "costs": {"wood": 7, "bone": 8, "hide": 3, "flint": 3},
		"weapon_bench": true, "craft_time": 8.0, "weapon_id": "DINO_TOOTH_SPEAR", "min_tier": 3,
	},
	"crude_clubs": {
		"name": "Crude Wooden Club", "costs": {"wood": 2},
		"weapon_bench": true, "craft_time": 4.0, "weapon_id": "CRUDE_CLUB", "min_tier": 1,
	},
	"wooden_clubs": {
		"name": "Wooden Club",
		"costs": {"wood": 4},
		"craft_time": 3.0,
		"weapon_id": "WOODEN_CLUB",
		"min_tier": 1,
		"weapon_bench": true,
	},
	"stone_clubs": {
		"name": "Stone Club", "costs": {"wood": 4, "stone": 4, "hide": 1},
		"weapon_bench": true, "craft_time": 4.0, "weapon_id": "STONE_CLUB", "min_tier": 1,
	},
	"clubs": {
		"name": "Bone Club",
		"costs": {"wood": 4, "stone": 3, "bone": 2},
		"weapon_bench": true,
		"craft_time": 4.2,
		"weapon_id": "WAR_CLUB",
		"min_tier": 1,
	},
	"barbed_bone_clubs": {
		"name": "Barbed Bone Club", "costs": {"wood": 5, "bone": 7, "hide": 3, "flint": 4},
		"weapon_bench": true, "craft_time": 8.0, "weapon_id": "BARBED_BONE_CLUB", "min_tier": 3,
	},
	"crude_knives": {
		"name": "Crude Stone Knife Pair", "costs": {"stone": 3, "wood": 1},
		"weapon_bench": true, "craft_time": 4.0, "weapon_id": "CRUDE_KNIFE", "min_tier": 1,
	},
	"knives": {
		"name": "Flint Knife / Dirk",
		"costs": {"wood": 2, "flint": 3},
		"weapon_bench": true,
		"craft_time": 3.0,
		"weapon_id": "FLINT_DIRK",
		"min_tier": 1,
	},
	"crafted_flint_knives": {
		"name": "Crafted Flint Knife Pair", "costs": {"wood": 3, "flint": 5, "hide": 2},
		"weapon_bench": true, "craft_time": 4.0, "weapon_id": "CRAFTED_FLINT_KNIFE", "min_tier": 1,
	},
	"bone_knives": {
		"name": "Bone Knife Pair", "costs": {"wood": 3, "bone": 5, "hide": 2},
		"weapon_bench": true, "craft_time": 6.0, "weapon_id": "BONE_KNIFE", "min_tier": 2,
	},
	"obsidian_knives": {
		"name": "Obsidian Knife Pair", "costs": {"wood": 2, "flint": 4, "hide": 2, "obsidian": 1},
		"weapon_bench": true, "craft_time": 8.0, "weapon_id": "OBSIDIAN_KNIFE", "min_tier": 3,
	},
	"crude_cleavers": {
		"name": "Crude Stone Cleaver", "costs": {"stone": 3, "wood": 1},
		"weapon_bench": true, "craft_time": 4.0, "weapon_id": "CRUDE_CLEAVER", "min_tier": 1,
	},
	"flint_cleavers": {
		"name": "Flint Cleaver", "costs": {"wood": 3, "flint": 3, "hide": 1},
		"weapon_bench": true, "craft_time": 4.0, "weapon_id": "FLINT_CLEAVER", "min_tier": 1,
	},
	"crafted_flint_cleavers": {
		"name": "Crafted Flint Cleaver", "costs": {"wood": 3, "flint": 5, "hide": 2},
		"weapon_bench": true, "craft_time": 4.0, "weapon_id": "CRAFTED_FLINT_CLEAVER", "min_tier": 1,
	},
	"bone_cleavers": {
		"name": "Bone Cleaver", "costs": {"wood": 3, "bone": 5, "hide": 2},
		"weapon_bench": true, "craft_time": 6.0, "weapon_id": "BONE_CLEAVER", "min_tier": 2,
	},
	"obsidian_cleavers": {
		"name": "Obsidian Cleaver",
		"costs": {"wood": 4, "flint": 6, "bone": 3, "obsidian": 1},
		"weapon_bench": true,
		"craft_time": 5.8,
		"weapon_id": "OBSIDIAN_CLEAVER",
		"min_tier": 3,
	},
	"crude_javelins": {
		"name": "Crude Wooden Javelin", "costs": {"wood": 3},
		"weapon_bench": true, "craft_time": 3.5, "weapon_id": "CRUDE_JAVELIN", "min_tier": 1,
	},
	"flint_javelins": {
		"name": "Flint-Tipped Wooden Javelin", "costs": {"wood": 4, "flint": 2},
		"weapon_bench": true, "craft_time": 3.5, "weapon_id": "FLINT_JAVELIN", "min_tier": 1,
	},
	"javelins": {
		"name": "Crafted Flint-Tipped Wooden Javelin",
		"costs": {"wood": 4, "flint": 3},
		"weapon_bench": true,
		"craft_time": 3.8,
		"weapon_id": "BARBED_JAVELIN",
		"min_tier": 1,
	},
	"animal_tooth_javelins": {
		"name": "Animal-Tooth Javelin", "costs": {"wood": 4, "bone": 4, "hide": 2},
		"weapon_bench": true, "craft_time": 5.0, "weapon_id": "ANIMAL_TOOTH_JAVELIN", "min_tier": 2,
	},
	"dino_tooth_javelins": {
		"name": "Dino-Tooth Javelin", "costs": {"wood": 6, "bone": 8, "hide": 3, "flint": 3},
		"weapon_bench": true, "craft_time": 6.5, "weapon_id": "DINO_TOOTH_JAVELIN", "min_tier": 3,
	},
	"leaf_slings": {
		"name": "Leaf Sling", "costs": {"wood": 1, "stone": 2},
		"weapon_bench": true, "craft_time": 3.5, "weapon_id": "LEAF_SLING", "min_tier": 1,
	},
	"slings": {
		"name": "Hide Sling",
		"costs": {"hide": 2, "stone": 3, "wood": 1},
		"weapon_bench": true,
		"craft_time": 2.8,
		"weapon_id": "RAWHIDE_SLING",
		"min_tier": 1,
	},
	"reinforced_slings": {
		"name": "Reinforced Hide Sling", "costs": {"hide": 4, "stone": 3, "bone": 3, "wood": 1},
		"weapon_bench": true, "craft_time": 6.5, "weapon_id": "REINFORCED_SLING", "min_tier": 3,
	},
	"wood_shields": {
		"gear_field": "equipped_offhand_id", "gear_id": "WOOD_SHIELD",
		"name": "Wood Shield", "costs": {"wood": 5, "hide": 1}, "craft_time": 3.0, "min_tier": 1, "weapon_bench": true,
	},
	"hide_bucklers": {
		"gear_field": "equipped_offhand_id", "gear_id": "HIDE_BUCKLER",
		"name": "Hide Buckler", "costs": {"wood": 3, "hide": 3}, "craft_time": 3.0, "min_tier": 1,
	},
	"bone_shields": {
		"gear_field": "equipped_offhand_id", "gear_id": "BONE_SHIELD",
		"name": "Bone Shield", "costs": {"wood": 3, "hide": 2, "bone": 6}, "craft_time": 4.0, "min_tier": 2,
	},
	"hide_hoods": {
		"gear_field": "equipped_head_id", "gear_id": "HIDE_HOOD",
		"name": "Hide Hood", "costs": {"hide": 3}, "craft_time": 3.0, "min_tier": 1,
	},
	"bone_helms": {
		"gear_field": "equipped_head_id", "gear_id": "BONE_HELM",
		"name": "Bone Helm", "costs": {"hide": 2, "bone": 4}, "craft_time": 4.0, "min_tier": 2,
	},
	"obsidian_helms": {
		"gear_field": "equipped_head_id", "gear_id": "OBSIDIAN_HELM",
		"name": "Obsidian Helm", "costs": {"hide": 2, "bone": 4, "flint": 4, "obsidian": 1}, "craft_time": 5.0, "min_tier": 3,
	},
	"hide_leggings": {
		"gear_field": "equipped_legs_id", "gear_id": "HIDE_LEGGINGS",
		"name": "Hide Leggings", "costs": {"hide": 4}, "craft_time": 3.0, "min_tier": 1,
	},
	"bone_greaves": {
		"gear_field": "equipped_legs_id", "gear_id": "BONE_GREAVES",
		"name": "Bone Greaves", "costs": {"hide": 3, "bone": 4}, "craft_time": 4.0, "min_tier": 2,
	},
	"obsidian_greaves": {
		"gear_field": "equipped_legs_id", "gear_id": "OBSIDIAN_GREAVES",
		"name": "Obsidian Greaves", "costs": {"hide": 3, "bone": 4, "flint": 4, "obsidian": 1}, "craft_time": 5.0, "min_tier": 3,
	},
	"hide_wraps": {
		"gear_field": "equipped_feet_id", "gear_id": "HIDE_WRAPS",
		"name": "Hide Wraps", "costs": {"hide": 2}, "craft_time": 3.0, "min_tier": 1, "weapon_bench": true,
	},
	"pelt_boots": {
		"gear_field": "equipped_feet_id", "gear_id": "PELT_BOOTS",
		"name": "Pelt Boots", "costs": {"hide": 4, "bone": 1}, "craft_time": 4.0, "min_tier": 2,
	},
	"ridge_striders": {
		"gear_field": "equipped_feet_id", "gear_id": "RIDGE_STRIDERS",
		"name": "Ridge Striders", "costs": {"hide": 5, "bone": 3, "flint": 2}, "craft_time": 5.0, "min_tier": 3,
	},
	"bows": {
		"name": "Hunting Bow",
		"costs": {"wood": 5, "hide": 2, "flint": 1},
		"craft_time": 4.5,
		"weapon_id": "HUNTING_BOW",
		"min_tier": 1,
	},
	"armor": {
		"name": "Bone & Hide Guard",
		"costs": {"hide": 4, "bone": 2},
		"craft_time": 5.0,
		"armor_id": "BONE_GUARD",
		"min_tier": 1,
	},
	"hide_tunic": {
		"name": "Cured Hide Tunic",
		"costs": {"hide": 3, "wood": 1},
		"craft_time": 3.5,
		"armor_id": "HIDE_TUNIC",
		"min_tier": 1,
	},
	"pelt_mantle": {
		"name": "Trophy Pelt Mantle",
		"costs": {"hide": 5, "bone": 3},
		"craft_time": 5.2,
		"armor_id": "PELT_MANTLE",
		"min_tier": 2,
	},
	"obsidian_plate": {
		"name": "Obsidian Bone Plate",
		"costs": {"hide": 5, "bone": 4, "flint": 5, "obsidian": 1},
		"craft_time": 6.5,
		"armor_id": "OBSIDIAN_PLATE",
		"min_tier": 3,
	},
}

const WALKABLE_BUILDINGS := ["ARENA_PIT", "CROP_FIELD", "ANIMAL_PEN"]

const BUILDINGS := {
	"CAMPFIRE": {
		"name": "Tribal Campfire",
		"desc": "Heart of your colony. Required to found your tribe, heals nearby units at dusk, and serves as drop-off.",
		"costs": {"wood": 8, "stone": 6},
		"build_time": 3.0,
		"max_hp": 500.0,
		"housing": 2,
		"radius": 2.0,
	},
	"SLEEPING_HUT": {
		"name": "Sleeping Hut",
		"desc": "Houses 4 colonists. Paired men and women reproduce here at night when food is plentiful.",
		"costs": {"wood": 14, "hide": 4},
		"build_time": 7.0,
		"max_hp": 240.0,
		"housing": 4,
		"radius": 2.4,
	},
	"FORAGER_LODGE": {
		"name": "Forager & Hunter Lodge",
		"desc": "Increases local Food, Hide, and Bone gathering yields by +25%.",
		"costs": {"wood": 16, "stone": 6},
		"build_time": 8.0,
		"max_hp": 260.0,
		"housing": 0,
		"radius": 2.4,
	},
	"RIVER_FISH_WEIR": {
		"name": "River Fish Weir",
		"desc": "Place across a riverbank, clear of fords. A Forager gathers fish from the bank and hauls Food to storage.",
		"costs": {"wood": 16, "stone": 8},
		"build_time": 7.0,
		"max_hp": 180.0,
		"housing": 0,
		"radius": 2.8,
		"collider_size": Layout.FISH_WEIR_COLLIDER,
	},
	"WEAPON_BENCH": {
		"name": "Weapon Bench",
		"desc": "Craft spears, clubs, paired knives, cleavers, Wood Shields and Hide Wraps by hand. Interact with the completed station to work at it.",
		"costs": {"wood": 6, "stone": 4},
		"build_time": 5.0,
		"max_hp": 170.0,
		"housing": 0,
		"radius": 1.4,
		"collider_size": Vector3(2.2, 0.9, 1.3),
	},
	"CRAFTING_PIT": {
		"name": "Crafting Pit",
		"desc": "Queue basic and advanced gear for a Crafter and unlock higher Stone Age Gear Tiers.",
		"costs": {"wood": 12, "stone": 14, "flint": 4},
		"build_time": 9.0,
		"max_hp": 300.0,
		"housing": 0,
		"radius": 2.3,
	},
	"WEAPON_RACK": {
		"name": "Gear Rack",
		"desc": "Warriors visit here to automatically equip the best crafted gear for their class.",
		"costs": {"wood": 10, "stone": 4},
		"build_time": 5.0,
		"max_hp": 220.0,
		"housing": 0,
		"radius": 1.6,
	},
	"SACRED_TOTEM": {
		"name": "Sacred Totem",
		"desc": "Unlocks Patron God & Tenets, lets Shamans generate Faith, and enlightens captured Cavemen.",
		"costs": {"wood": 15, "stone": 12, "bone": 4},
		"build_time": 10.0,
		"max_hp": 420.0,
		"housing": 0,
		"radius": 1.8,
	},
	"STORAGE_PIT": {
		"name": "Storage Mound",
		"desc": "Extra drop-off depot that speeds up gathering runs across larger villages.",
		"costs": {"wood": 12, "stone": 10},
		"build_time": 6.0,
		"max_hp": 320.0,
		"housing": 0,
		"radius": 2.0,
		"collider_size": Vector3(3.10, 2.47, 1.83),
	},
	"CROP_FIELD": {
		"name": "Crop Field",
		"desc": "Farmers sow, tend, and harvest grain. Harvests are carried to the nearest food drop-off.",
		"costs": {"wood": 10, "stone": 4},
		"build_time": 6.5,
		"max_hp": 180.0,
		"housing": 0,
		"radius": 2.6,
	},
	"ANIMAL_PEN": {
		"name": "Animal Pen",
		"desc": "Houses tamed deer, boars, and mammoths. Two feedings train an adult to ride.",
		"costs": {"wood": 20, "stone": 6, "fish_reeds": 1},
		"build_time": 8.0,
		"max_hp": 260.0,
		"housing": 0,
		"radius": 3.2,
	},
	"SKY_ROOST": {
		"name": "Sky Roost",
		"desc": "Four perches for tamed flyers. Two feedings train a flyer to carry a rider.",
		"costs": {"wood": 48, "stone": 30, "bone": 12, "heartwood": 4},
		"build_time": 14.0,
		"max_hp": 520.0,
		"housing": 0,
		"radius": 3.4,
	},
	"PALISADE_WALL": {
		"name": "Palisade",
		"desc": "Sturdy sharpened-log fortification that blocks and slows hostile raiders.",
		"costs": {"wood": 10, "stone": 4},
		"build_time": 4.5,
		"max_hp": 450.0,
		"housing": 0,
		"radius": 2.2,
		"collider_size": Vector3(3.2, 2.2, 0.5),
	},
	"STANDING_STONE_GATE": {
		"name": "Stone Gate",
		"desc": "Two standing stones define a walkable opening in your defences.",
		"costs": {"stone": 18, "wood": 4, "highland_stone": 1},
		"build_time": 11.0,
		"max_hp": 430.0,
		"housing": 0,
		"radius": 2.1,
	},
	"WATCHTOWER": {
		"name": "Watchtower",
		"desc": "Elevated wooden tower that automatically fires Stone Age arrows at nearby enemies.",
		"costs": {"wood": 20, "stone": 10, "flint": 6, "highland_stone": 1},
		"build_time": 11.0,
		"max_hp": 380.0,
		"housing": 0,
		"radius": 2.0,
		"collider_size": Vector3(2.65, 3.02, 2.28),
	},
	"BARRACKS": {
		"name": "Training Hall",
		"desc": "Training grounds where Trainees and idle Guards practice Close-Quarters & Ranged skills (up to Rank V).",
		"costs": {"wood": 18, "stone": 12, "hide": 4},
		"build_time": 9.0,
		"max_hp": 340.0,
		"housing": 0,
		"radius": 2.5,
	},
	"SHAMAN_SHACK": {
		"name": "Healing Shack",
		"desc": "Sacred medicine tent where wounded tribesfolk recover and subdued feral captives are healed, fed, and won over (2 captive beds).",
		"costs": {"wood": 12, "stone": 8},
		"build_time": 8.0,
		"max_hp": 280.0,
		"housing": 0,
		"radius": 2.2,
	},
	"GRAND_ARENA": {
		"name": "Grand Arena",
		"desc": "Meet the Arena Master at the south gate for the Gauntlet or a friendly exhibition. Needs 43 m of level, clear ground.",
		"costs": {"wood": 48, "stone": 60, "bone": 16, "heartwood": 4},
		"build_time": 20.0,
		"max_hp": 1040.0,
		"housing": 0,
		"radius": 21.5,
	},
	"ARENA_PIT": {
		"name": "Trial Arena",
		"desc": "Sunken fighting pit where your Chieftain or chosen tribesfolk battle beasts and champions for XP, resources, and masterwork gear. Defeated tribesfolk are knocked out and must recover.",
		"costs": {"wood": 24, "stone": 20, "bone": 8, "heartwood": 2},
		"build_time": 10.0,
		"max_hp": 520.0,
		"housing": 0,
		"radius": 5.8,
	},
	"OUTPOST": {
		"name": "Outpost",
		"desc": "Built at an authored outpost site to store regional goods and dispatch porters home. Raiders destroy stored goods if it falls.",
		"costs": {"wood": 28, "stone": 14},
		"build_time": 10.0,
		"max_hp": 420.0,
		"housing": 0,
		"radius": 3.4,
	},
}

const WILDLIFE_DATA := {
	"DEER": {
		"name": "Stag / Deer",
		"hp": 55.0,
		"speed": 7.5,
		"damage": 4.0,
		"aggro": false,
		"flee": true,
		"is_boss": false,
		"yield": {"food": 18, "hide": 6, "bone": 4},
	},
	"BOAR": {
		"name": "Tusked Boar",
		"hp": 85.0,
		"speed": 6.2,
		"damage": 11.0,
		"aggro": false,
		"flee": false,
		"is_boss": false,
		"yield": {"food": 24, "hide": 8, "bone": 6},
	},
	"SLATEBACK_BOAR": {
		"name": "Slateback Boar",
		"hp": 130.0,
		"speed": 5.8,
		"damage": 16.0,
		"armor": 8.0,
		"body_damage_resistance": {DamageType.BLUNT: 0.10, DamageType.SLASH: 0.20, DamageType.STAB: 0.15},
		"attack_cooldown": 1.6,
		"capsule_height": 1.65,
		"aggro": false,
		"flee": false,
		"is_boss": false,
		"yield": {"food": 28, "hide": 10, "bone": 8},
	},
	"REEDJAW": {
		"name": "Reedjaw",
		"hp": 135.0,
		"speed": 6.6,
		"damage": 18.0,
		"attack_cooldown": 1.45,
		"attack_windup": 0.16,
		"attack_reach": 2.15,
		"capsule_radius": 0.46,
		"capsule_height": 0.94,
		"projectile_hit_height": 0.52,
		"projectile_hit_radius": 0.86,
		"aggro": true,
		"flee": false,
		"is_boss": false,
		"yield": {"food": 18, "hide": 14, "bone": 10},
	},
	"WOLF": {
		"name": "Dire Wolf",
		"hp": 95.0,
		"speed": 7.4,
		"damage": 14.0,
		"aggro": true,
		"flee": false,
		"is_boss": false,
		"yield": {"food": 12, "hide": 10, "bone": 8},
	},
	"SABERTOOTH": {
		"name": "Sabertooth Tiger",
		"hp": 160.0,
		"speed": 8.0,
		"damage": 22.0,
		"aggro": true,
		"flee": false,
		"is_boss": false,
		"yield": {"food": 22, "hide": 16, "bone": 14},
	},
	"MAMMOTH": {
		"name": "Woolly Mammoth",
		"hp": 520.0,
		"speed": 4.4,
		"damage": 34.0,
		"attack_clip": "Stomp",
		"projectile_hit_height": 1.40,
		"aggro": false,
		"flee": false,
		"is_boss": true,
		"yield": {"food": 90, "hide": 30, "bone": 32},
	},
	"WINTER_MAMMOTH_ALPHA": {
		"name": "Winter Mammoth Alpha", "hp": 520.0, "speed": 4.4, "damage": 34.0,
		"attack_clip": "Stomp", "attack_reach": 3.0, "projectile_hit_height": 1.4,
		"capsule_radius": 0.9, "capsule_height": 2.4, "health_bar_height": 3.15,
		"aggro": false, "flee": false, "is_boss": true,
		"yield": {"food": 90, "hide": 30, "bone": 32},
	},
	"WOOLLY_RHINOCEROS": {
		"name": "Woolly Rhinoceros", "hp": 310.0, "speed": 5.8, "damage": 24.0,
		"attack_clip": "Charge", "attack_reach": 2.75, "projectile_hit_height": 1.25,
		"capsule_radius": 0.75, "capsule_height": 1.95, "health_bar_height": 2.65,
		"aggro": false, "flee": false, "is_boss": false,
		"yield": {"food": 58, "hide": 24, "bone": 18},
	},
	"TRICERATOPS": {
		"name": "Triceratops", "hp": 480.0, "armor": 6.0, "speed": 4.4, "damage": 34.0,
		"attack_cooldown": 1.6, "attack_reach": 3.1,
		"capsule_radius": 0.95, "capsule_height": 2.1, "health_bar_height": 2.55,
		"aggro": false, "flee": false, "is_boss": false,
		"yield": {"food": 90, "hide": 30, "bone": 32},
	},
	"AZHDARCHID": {
		"name": "Azhdarchid Pterosaur", "hp": 260.0, "armor": 2.0, "speed": 0.0, "damage": 0.0,
		"capsule_radius": 0.90, "capsule_height": 2.6, "health_bar_height": 2.98,
		"aggro": false, "flee": false, "is_boss": false,
		"yield": {"food": 18, "hide": 6, "bone": 4},
	},
	"TERATORN": {
		"name": "Teratorn", "hp": 120.0, "armor": 0.0, "speed": 0.0, "damage": 0.0,
		"capsule_radius": 0.55, "capsule_height": 1.5, "health_bar_height": 1.90,
		"aggro": false, "flee": false, "is_boss": false,
		"yield": {"food": 18, "hide": 6, "bone": 4},
	},
	"CAVE_BEAR": {
		"name": "Giant Cave Bear",
		"hp": 410.0,
		"speed": 5.2,
		"damage": 29.0,
		"attack_clip": "Swipe",
		"projectile_hit_height": 1.12,
		"aggro": true,
		"flee": false,
		"is_boss": true,
		"yield": {"food": 65, "hide": 26, "bone": 24},
	},
	"EMBERCREST_RAPTOR": {
		"name": "Embercrest Velociraptor",
		"hp": 145.0,
		"speed": 8.3,
		"damage": 18.0,
		"attack_clip": "Pounce",
		"attack_cooldown": 1.50,
		"attack_windup": 0.50,
		"attack_reach": 1.85,
		"attack_half_angle": 50.0,
		"capsule_radius": 0.40,
		"capsule_height": 1.22,
		"projectile_hit_height": 0.79,
		"projectile_hit_radius": 0.82,
		"health_bar_height": 1.56,
		"aggro": true,
		"flee": false,
		"is_boss": true,
		"regional_apex": true,
		"yield": {"food": 18, "hide": 12, "bone": 12},
	},
	"CROWNED_STAG": {
		"name": "Crowned Stag", "hp": 275.0, "speed": 7.0, "damage": 24.0, "armor": 2.0,
		"attack_clip": "AntlerCharge", "attack_cooldown": 1.74, "attack_windup": 0.39, "attack_reach": 2.75,
		"attack_half_angle": 60.0, "capsule_height": 1.55, "capsule_radius": 0.76,
		"aggro": true, "flee": false, "is_boss": true, "regional_apex": true,
		"yield": {"food": 34, "hide": 17, "bone": 19},
	},
	"SHADOW_STALKER": {
		"name": "Shadow Stalker", "hp": 320.0, "speed": 8.8, "damage": 31.0, "armor": 1.0,
		"attack_clip": "ShadowPounce", "attack_cooldown": 1.38, "attack_windup": 0.27, "attack_reach": 2.45,
		"attack_half_angle": 60.0, "capsule_height": 1.35, "capsule_radius": 0.66,
		"aggro": true, "flee": false, "is_boss": true, "regional_apex": true,
		"yield": {"food": 40, "hide": 20, "bone": 22},
	},
	"MIRE_LEVIATHAN": {
		"name": "Mire Leviathan", "hp": 405.0, "speed": 5.2, "damage": 35.0, "armor": 8.0,
		"attack_clip": "TailSlam", "attack_cooldown": 1.93, "attack_windup": 0.54, "attack_reach": 3.35,
		"attack_half_angle": 60.0, "capsule_height": 1.42, "capsule_radius": 0.69,
		"aggro": true, "flee": false, "is_boss": true, "regional_apex": true,
		"yield": {"food": 50, "hide": 25, "bone": 28},
	},
	"IRON_AUROCHS": {
		"name": "Iron Aurochs", "hp": 390.0, "speed": 6.4, "damage": 38.0, "armor": 7.0,
		"attack_clip": "TrampleCharge", "attack_cooldown": 1.86, "attack_windup": 0.48, "attack_reach": 3.1,
		"attack_half_angle": 60.0, "capsule_height": 1.75, "capsule_radius": 0.77,
		"aggro": true, "flee": false, "is_boss": true, "regional_apex": true,
		"yield": {"food": 48, "hide": 24, "bone": 27},
	},
	"OCHRE_TERRORBIRD": {
		"name": "Ochre Terrorbird", "hp": 355.0, "speed": 8.25, "damage": 33.0, "armor": 3.0,
		"attack_clip": "BeakCleave", "attack_cooldown": 1.41, "attack_windup": 0.34, "attack_reach": 2.9,
		"attack_half_angle": 60.0, "capsule_height": 2.08, "capsule_radius": 0.77,
		"aggro": true, "flee": false, "is_boss": true, "regional_apex": true,
		"yield": {"food": 44, "hide": 22, "bone": 25},
	},
	"FROST_MEGACEROPS": {
		"name": "Frost Megacerops", "hp": 520.0, "speed": 4.9, "damage": 43.0, "armor": 9.0,
		"attack_clip": "HornToss", "attack_cooldown": 2.1, "attack_windup": 0.6, "attack_reach": 3.25,
		"attack_half_angle": 60.0, "capsule_height": 2.05, "capsule_radius": 0.77,
		"aggro": true, "flee": false, "is_boss": true, "regional_apex": true,
		"yield": {"food": 65, "hide": 32, "bone": 37},
	},
	"BOG_SNAPPER": {
		"name": "Bog Snapper", "hp": 445.0, "speed": 4.3, "damage": 34.0, "armor": 13.0,
		"attack_clip": "CrushClamp", "attack_cooldown": 2.25, "attack_windup": 0.55, "attack_reach": 2.55,
		"attack_half_angle": 60.0, "capsule_height": 1.15, "capsule_radius": 0.55,
		"aggro": true, "flee": false, "is_boss": true, "regional_apex": true,
		"yield": {"food": 55, "hide": 27, "bone": 31},
	},
	"SANDJAW_TYRANNOSAURUS": {
		"name": "Sandjaw Tyrannosaurus",
		"hp": 720.0,
		"speed": 4.8,
		"damage": 46.0,
		"armor": 6.0,
		"body_damage_resistance": {DamageType.BLUNT: 0.10, DamageType.SLASH: 0.15, DamageType.STAB: 0.10},
		"attack_cooldown": 1.95,
		"attack_windup": 0.55,
		"attack_reach": 3.10,
		"attack_half_angle": 55.0,
		"capsule_radius": 0.82,
		"capsule_height": 2.35,
		"projectile_hit_height": 1.62,
		"projectile_hit_radius": 1.18,
		"projectile_head_offset": Vector3(0, 2.30, -1.75),
		"projectile_head_radius": 0.85,
		"health_bar_height": 3.20,
		"aggro": true,
		"flee": false,
		"is_boss": true,
		"yield": {},
	},
	## Job 33: a territorial Siltfen Marsh creature (A5r). glassfin_strikes.gd maps its TailSweep and Stomp.
	"GLASSFIN": {
		"name": "Glassfin",
		"hp": 480.0,
		"speed": 4.6,
		"damage": 30.0,
		"armor": 9.0,
		"body_damage_resistance": {DamageType.BLUNT: 0.15, DamageType.SLASH: 0.20, DamageType.STAB: 0.10},
		"attack_cooldown": 2.6,
		"attack_reach": 1.6,
		"territory_radius": 30.0,
		"projectile_hit_height": 1.6,
		"projectile_hit_radius": 1.35,
		"health_bar_height": 4.0,
		"aggro": true,
		"flee": false,
		"is_boss": true,
		"yield": {"food": 60, "hide": 28, "bone": 34},
	},
}

const RIVAL_PRESETS := {
	1: {
		"name": "Crag-Goliaths",
		"leader_name": "Brog the Mountain",
		"personality": AIPersonality.WARLORD,
		"personality_name": "Warlord",
		"personality_desc": "Aggressive conqueror who marches heavy Goliath spear walls against weak neighbors.",
		"lineage": Lineage.GOLIATH,
		"specialty": WarriorClass.SPEARMAN,
		"god": PatronGod.KRAG_UL,
		"tenets": ["SACRED_CONQUEST", "ANCESTRAL_STONE"],
	},
	2: {
		"name": "Sun-Stalkers",
		"leader_name": "Syra Dawn-Eye",
		"personality": AIPersonality.ZEALOT,
		"personality_name": "Zealot",
		"personality_desc": "Devout archers who cherish tribes of matching faith and launch crusades against heretics.",
		"lineage": Lineage.STALKER,
		"specialty": WarriorClass.ARCHER,
		"god": PatronGod.SOL_KAR,
		"tenets": ["SACRED_CONQUEST", "PEACEFUL_OFFERING"],
	},
	3: {
		"name": "Swift-Fang Clan",
		"leader_name": "Skrit Quick-Blade",
		"personality": AIPersonality.OPPORTUNIST,
		"personality_name": "Opportunist",
		"personality_desc": "Fast-breeding raiders who ambush unguarded bases when your army leaves home.",
		"lineage": Lineage.SWIFT_KIN,
		"specialty": WarriorClass.KNIFE_RAIDER,
		"god": PatronGod.FEN_ROR,
		"tenets": ["BLOOD_SACRIFICE", "WILD_HARMONY"],
	},
	4: {
		"name": "Earth-Root Tribe",
		"leader_name": "Thoran Stone-Hand",
		"personality": AIPersonality.GUARDIAN,
		"personality_name": "Guardian",
		"personality_desc": "Fortified builders who favor peaceful alliances and defend their fertile basin fiercely.",
		"lineage": Lineage.CRAG_BORN,
		"specialty": WarriorClass.SPEARMAN,
		"god": PatronGod.GAIA_MAR,
		"tenets": ["PEACEFUL_OFFERING", "KINSHIP"],
	},
	5: {
		"name": "Nomadic Cavemen",
		"leader_name": "Feral Pack",
		"personality": AIPersonality.FERAL_BANDIT,
		"personality_name": "Feral Raiders",
		"personality_desc": "Un-enlightened cave marauders who raid settlements at will. Capture and enlighten them!",
		"lineage": Lineage.CAVEMAN,
		"specialty": WarriorClass.BRUTE,
		"god": PatronGod.NONE,
		"tenets": [],
	},
	6: {
		"name": "The Outcast Rebels",
		"leader_name": "Rebel Outcast",
		"personality": AIPersonality.WARLORD,
		"personality_name": "Rebel Defector",
		"personality_desc": "Former members of your tribe who revolted and formed a rival warband targeting your colony.",
		"lineage": Lineage.CRAG_BORN,
		"specialty": WarriorClass.SPEARMAN,
		"god": PatronGod.FEN_ROR,
		"tenets": ["BLOOD_SACRIFICE", "SACRED_CONQUEST"],
	},
}

const LEADER_IDENTITIES := {
	0: ["◆", "Chieftain"],
	1: ["▲", "Mountain Warlord"],
	2: ["☀", "Dawn Seer"],
	3: ["✦", "Fang Chief"],
	4: ["⬟", "Earth Warden"],
	6: ["◇", "Outcast Chief"],
}

const FIRST_NAMES_MALE := [
	"Abel", "Kael", "Toren", "Milo", "Jorah", "Bram", "Oren", "Dagan",
	"Soren", "Ronan", "Caleb", "Garr", "Varn", "Lukas", "Halen", "Tarn",
]

const FIRST_NAMES_FEMALE := [
	"Mara", "Lyra", "Sela", "Nora", "Talia", "Bryn", "Kira", "Elowen",
	"Veya", "Rhea", "Yara", "Hana", "Orla", "Mina", "Sora", "Daria",
]

const CAVEMAN_NAMES := [
	"Grug", "Ugg", "Bork", "Krag", "Zug", "Thok", "Morg", "Ruk",
]


static func resource_label(key: String) -> String:
	return str(SIGNATURE_RESOURCES.get(key, {}).get("label", key.capitalize()))


static func signature_resource_for(region: String) -> String:
	for key: String in SIGNATURE_RESOURCES:
		if SIGNATURE_RESOURCES[key]["region"] == region:
			return key
	return ""


static func resolve_class_key(role_id: int, w_class: int, is_leader_flag: bool, is_caveman_flag: bool, militia_active: bool = false) -> String:
	if is_leader_flag:
		return "LEADER"
	if is_caveman_flag:
		return "CAVEMAN"
	if role_id == Role.WARRIOR or militia_active:
		match w_class:
			WarriorClass.KNIFE_RAIDER:
				return "KNIFE_RAIDER"
			WarriorClass.ARCHER:
				return "ARCHER"
			WarriorClass.BRUTE:
				return "BRUTE"
			WarriorClass.JAVELINEER:
				return "JAVELINEER"
			WarriorClass.SLINGER:
				return "SLINGER"
			_:
				return "SPEARMAN"
	match role_id:
		Role.HUNTER:
			return "HUNTER"
		Role.LUMBERJACK:
			return "LUMBERJACK"
		Role.STONEKNAPPER:
			return "STONEKNAPPER"
		Role.BUILDER_CRAFTER:
			return "BUILDER_CRAFTER"
		Role.SHAMAN:
			return "SHAMAN"
		Role.TRAINEE:
			return "TRAINEE"
		_:
			return "FORAGER"


static func resolve_effective_lineage(lineage_id: int, is_caveman_flag: bool) -> int:
	if is_caveman_flag:
		return Lineage.CAVEMAN
	if LINEAGE_DATA.has(lineage_id):
		return lineage_id
	return Lineage.CRAG_BORN


static func resolve_default_weapon_id(role: int, warrior_class: int, is_leader: bool, is_caveman: bool) -> String:
	if is_leader:
		return "GREAT_SPEAR"
	if is_caveman:
		return ""
	if role == Role.WARRIOR:
		match warrior_class:
			WarriorClass.KNIFE_RAIDER:
				return "FLINT_DIRK"
			WarriorClass.ARCHER:
				return "HUNTING_BOW"
			WarriorClass.BRUTE:
				return "WAR_CLUB"
			WarriorClass.JAVELINEER:
				return "BARBED_JAVELIN"
			WarriorClass.SLINGER:
				return "RAWHIDE_SLING"
			_:
				return "STONE_SPEAR"
	return ""


static func resolve_default_armor_id(has_armor: bool, _weapon_tier: int, _is_leader: bool = false) -> String:
	if not has_armor:
		return "NONE"
	return "BONE_GUARD"


static func find_weapon_by_stock_key(stock_key: String) -> Dictionary:
	if stock_key == "":
		return {}
	for wid in WEAPON_DEFS:
		var wdef: Dictionary = WEAPON_DEFS[wid]
		if str(wdef.get("stock_key", "")) == stock_key:
			return wdef
	return {}


static func find_armor_by_stock_key(stock_key: String) -> Dictionary:
	if stock_key == "":
		return {}
	for aid in ARMOR_DEFS:
		var adef: Dictionary = ARMOR_DEFS[aid]
		if str(adef.get("stock_key", "")) == stock_key:
			return adef
	return {}


static func resolve_weapon_def(weapon_id: String, role: int, warrior_class: int, is_leader: bool, is_caveman: bool) -> Dictionary:
	if weapon_id != "" and WEAPON_DEFS.has(weapon_id):
		return WEAPON_DEFS[weapon_id]
	var default_id: String = resolve_default_weapon_id(role, warrior_class, is_leader, is_caveman)
	if default_id != "" and WEAPON_DEFS.has(default_id):
		return WEAPON_DEFS[default_id]
	return {}


static func resolve_armor_def(armor_id: String, has_armor: bool, weapon_tier: int) -> Dictionary:
	if armor_id != "" and ARMOR_DEFS.has(armor_id):
		return ARMOR_DEFS[armor_id]
	var default_id: String = resolve_default_armor_id(has_armor, weapon_tier)
	return ARMOR_DEFS.get(default_id, ARMOR_DEFS["NONE"])


static func resolve_offhand_id(weapon_id: String, offhand_id: String) -> String:
	var weapon: Dictionary = WEAPON_DEFS.get(weapon_id, {})
	if weapon.get("uses_both_hands") == true:
		return "NONE"
	if offhand_id.is_empty():
		# v5 units and rival starter kits that predate the explicit slot.
		return "HIDE_BUCKLER" if weapon_id in JAVELIN_THROW_WEAPONS else "NONE"
	return offhand_id if OFFHAND_DEFS.has(offhand_id) else "NONE"
