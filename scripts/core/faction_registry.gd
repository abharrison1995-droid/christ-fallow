extends RefCounted
## O15A-0 Dynamic FactionRegistry: monotonic never-recycled dynamic faction IDs (>= 7),
## generalized settled-faction queries, and emergent Stone Age civilization synthesis.

const WorldPlacement = preload("res://scripts/core/world_placement.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")

const RESERVED_SENTINELS := [-3, -2, -1, 0, 5]
const FIRST_DYNAMIC_ID := 7
const MAX_ACTIVE_SETTLED_FACTIONS := 7 # Player (0) + up to 6 active settled rival/emergent tribes

const EMERGENT_NAMES := [
	"Ashen Ridge Kin", "Flintbrook Clan", "Redstone Walkers", "Sunken Hearth Tribe",
	"Mammothbone Folk", "Highcrag Freeholds", "Reedwater Band", "Obsidian Steppe Kin",
	"Stormhollow Clan", "Cindervale Tribe", "Basalt Wardens", "Mosscliff Gatherers",
]
const EMERGENT_LEADERS := [
	"Kaelen", "Tora", "Merek", "Sora", "Bram", "Nessa", "Orin", "Vela", "Durn", "Hala",
]
const EMERGENT_COLORS := [
	Color("#37c9a2"), Color("#7eb2fa"), Color("#c39af5"),
	Color("#a5cf48"), Color("#f191ab"), Color("#ecdfbf"),
]

var next_faction_id: int = FIRST_DYNAMIC_ID


func reset() -> void:
	next_faction_id = FIRST_DYNAMIC_ID


func allocate_faction_id(existing_factions: Dictionary = {}) -> int:
	var candidate: int = maxi(next_faction_id, FIRST_DYNAMIC_ID)
	while existing_factions.has(candidate) or candidate in RESERVED_SENTINELS:
		candidate += 1
	next_faction_id = candidate + 1
	return candidate


func sync_counter_from_factions(factions: Dictionary) -> void:
	var highest: int = FIRST_DYNAMIC_ID - 1
	for k in factions.keys():
		var fid: int = int(k)
		if fid > highest:
			highest = fid
	next_faction_id = maxi(next_faction_id, highest + 1)


## Returns all settled faction IDs (excluding Feral Cavemen 5 and negative sentinels).
static func get_settled_faction_ids(state: Node, include_player: bool = false, active_only: bool = false) -> Array[int]:
	var out: Array[int] = []
	if state == null:
		return out
	var keys: Array = state.factions.keys()
	keys.sort()
	for raw_k in keys:
		var fid: int = int(raw_k)
		if fid < 0 or fid == 5:
			continue
		if fid == 0 and not include_player:
			continue
		var fdata: Dictionary = state.factions[fid]
		if active_only:
			if fdata.get("is_founded") != true or fdata.get("is_defeated") == true:
				continue
		elif fid == 6 and fdata.get("is_founded") != true:
			continue
		out.append(fid)
	return out


static func active_settled_count(state: Node) -> int:
	return get_settled_faction_ids(state, true, true).size()


static func can_found_emergent_tribe(state: Node) -> bool:
	return active_settled_count(state) < MAX_ACTIVE_SETTLED_FACTIONS


static func faction_color(state: Node, fid: int) -> Color:
	if GameData.FACTION_COLORS.has(fid):
		return GameData.FACTION_COLORS[fid]
	if state != null and state.factions.has(fid):
		var col_v: Variant = state.factions[fid].get("banner_color")
		if col_v is Color:
			return col_v as Color
		if col_v is Array and (col_v as Array).size() >= 3:
			var arr: Array = col_v
			return Color(float(arr[0]), float(arr[1]), float(arr[2]), 1.0)
	return EMERGENT_COLORS[abs(fid) % EMERGENT_COLORS.size()]


static func leader_identity(state: Node, fid: int) -> Array:
	if GameData.LEADER_IDENTITIES.has(fid):
		return GameData.LEADER_IDENTITIES[fid]
	if state != null and state.factions.has(fid):
		var fdata: Dictionary = state.factions[fid]
		return [str(fdata.get("leader_title", "Chieftain")), str(fdata.get("name", "Free Clan"))]
	return ["Chieftain", "Emergent Tribe"]


## Allocates and initializes a brand-new monotonic dynamic faction (id >= 7) with fresh identity and diplomacy.
func create_emergent_faction(state: Node, camp_pos: Vector3, lineage: int = -1, leader_name: String = "", seed_hint: int = 0) -> int:
	if state == null or not can_found_emergent_tribe(state):
		return -1
	var fid: int = allocate_faction_id(state.factions)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("o15_emergent:%d:%d:%d" % [int(state.campaign_seed), fid, seed_hint])

	var lineages: Array = GameData.LINEAGE_DATA.keys()
	var chosen_lin: int = lineage if GameData.LINEAGE_DATA.has(lineage) else int(lineages[rng.randi_range(0, lineages.size() - 1)])
	var name_idx: int = (fid - FIRST_DYNAMIC_ID + rng.randi_range(0, EMERGENT_NAMES.size() - 1)) % EMERGENT_NAMES.size()
	var tribe_name: String = EMERGENT_NAMES[name_idx]
	# Ensure unique name among existing factions
	for existing in state.factions.values():
		if str((existing as Dictionary).get("name", "")) == tribe_name:
			tribe_name = "%s %d" % [tribe_name, fid - FIRST_DYNAMIC_ID + 2]
			break
	var chosen_leader: String = leader_name if not leader_name.is_empty() else EMERGENT_LEADERS[rng.randi_range(0, EMERGENT_LEADERS.size() - 1)]
	var personalities := [
		GameData.AIPersonality.GUARDIAN,
		GameData.AIPersonality.OPPORTUNIST,
		GameData.AIPersonality.ZEALOT,
		GameData.AIPersonality.WARLORD,
	]
	var pers: int = int(personalities[rng.randi_range(0, personalities.size() - 1)])
	var pers_names := {
		GameData.AIPersonality.GUARDIAN: "Settler Guardians",
		GameData.AIPersonality.OPPORTUNIST: "Ruin Rebuilders",
		GameData.AIPersonality.ZEALOT: "Pilgrim Seekers",
		GameData.AIPersonality.WARLORD: "Ambitious Claimants",
	}
	var specs := [
		GameData.WarriorClass.SPEARMAN,
		GameData.WarriorClass.ARCHER,
		GameData.WarriorClass.KNIFE_RAIDER,
		GameData.WarriorClass.JAVELINEER,
		GameData.WarriorClass.BRUTE,
	]
	var spec: int = int(specs[rng.randi_range(0, specs.size() - 1)])
	var gods := [
		GameData.PatronGod.GAIA_MAR,
		GameData.PatronGod.KRAG_UL,
		GameData.PatronGod.SOL_KAR,
		GameData.PatronGod.VALK_TOR,
	]
	var god: int = int(gods[rng.randi_range(0, gods.size() - 1)])
	# IDs never recycle, but a retired banner can be used again.
	var used: Array[Color] = []
	for other in get_settled_faction_ids(state, false, true):
		used.append(faction_color(state, other))
	var bcol: Color = EMERGENT_COLORS[0]
	for candidate: Color in EMERGENT_COLORS:
		if candidate not in used:
			bcol = candidate
			break

	state.factions[fid] = {
		"id": fid,
		"name": tribe_name,
		"leader_name": chosen_leader,
		"leader_title": "Founder",
		"ai_personality": pers,
		"personality_name": str(pers_names.get(pers, "Emergent Clan")),
		"primary_lineage": chosen_lin,
		"weapon_specialty": spec,
		"patron_god": god,
		"tenets": [],
		"tech_tier": 1,
		"level": 1,
		"xp": 0.0,
		"xp_by_source": {},
		"skill_points": 0,
		"perks": {},
		"is_founded": true,
		"is_defeated": false,
		"is_emergent": true,
		"founded_day": int(state.day_count),
		"banner_color": [bcol.r, bcol.g, bcol.b],
		"camp_position": camp_pos,
		"captured_cavemen": 0,
		"blessing_cooldown": 0.0,
		"resources": {
			"food": 55.0,
			"wood": 50.0,
			"stone": 35.0,
			"flint": 18.0,
			"hide": 14.0,
			"bone": 8.0,
			"fiber": 6.0, "obsidian": 0.0,
			"faith": 10.0,
		},
		"stockpile": {
			"spears": 3, "knives": 2, "bows": 2, "clubs": 2, "javelins": 2, "armor": 2,
			"crude_javelins": 0, "flint_javelins": 0,
			"animal_tooth_javelins": 0, "dino_tooth_javelins": 0,
			"leaf_slings": 0, "reinforced_slings": 0,
			"crude_knives": 0, "crafted_flint_knives": 0,
			"bone_knives": 0, "obsidian_knives": 0,
			"crude_cleavers": 0, "flint_cleavers": 0,
			"crafted_flint_cleavers": 0, "bone_cleavers": 0,
			"crude_spears": 0, "animal_tooth_spears": 0, "dino_tooth_spears": 0,
			"crude_clubs": 0, "stone_clubs": 0, "barbed_bone_clubs": 0,
			"great_spears": 0, "obsidian_cleavers": 0, "hide_tunic": 0, "pelt_mantle": 0, "obsidian_plate": 0,
		},
		"craft_queue": [],
	}

	# Initialize diplomacy against every existing faction
	for other_raw in state.factions.keys():
		var other: int = int(other_raw)
		if other == fid:
			continue
		var key: String = "%d_%d" % [mini(fid, other), maxi(fid, other)]
		if other == 5:
			state.diplomacy[key] = {"state": GameData.DiplomaticState.AT_WAR, "opinion_mod": -100, "truce_timer": 0.0}
		else:
			var init_mod: int = 8 if other == 0 and pers != GameData.AIPersonality.WARLORD else (-10 if pers == GameData.AIPersonality.WARLORD else 0)
			state.diplomacy[key] = {"state": GameData.DiplomaticState.NEUTRAL, "opinion_mod": init_mod, "truce_timer": 0.0}

	# Attach live FactionController node if world is active
	if is_instance_valid(state.world_node) and not state.faction_controllers.has(fid):
		var fc_script := load("res://scripts/systems/faction_controller.gd")
		if fc_script != null:
			var fc := Node.new()
			fc.name = "FactionController_%d" % fid
			fc.set_script(fc_script)
			state.world_node.add_child(fc)
			fc.setup(fid)
			state.faction_controllers[fid] = fc
	return fid


func serialize() -> Dictionary:
	return {"next_faction_id": next_faction_id}


func restore(data: Variant, factions: Dictionary = {}) -> void:
	reset()
	if typeof(data) == TYPE_DICTIONARY:
		next_faction_id = maxi(FIRST_DYNAMIC_ID, int((data as Dictionary).get("next_faction_id", FIRST_DYNAMIC_ID)))
	sync_counter_from_factions(factions)
