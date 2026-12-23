extends RefCounted
## Lightweight simplified-colony member record (O4b Step 5).
## Mirrors HumanUnit's save snapshot fields and stats cleanly with strict unit_id conservation.

const Data = preload("res://scripts/core/game_data.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const UnitStats = preload("res://scripts/entities/unit_stats.gd")
const WoundRules = preload("res://scripts/core/wound_rules.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")

var snapshot: Dictionary = {}
var combat_wounds: Dictionary = {}

var unit_id: int = 0
var faction_id: int = 0
var gender: int = 0
var lineage: int = 0
var role: int = 0
var warrior_class: int = 0
var is_leader: bool = false
var is_caveman: bool = false
var archetype: String = ""
var is_child: bool = false
var growth_progress: float = 0.0
var hungry_days: int = 0
var base_hp_stat: float = 100.0
var base_melee_stat: float = 12.0
var base_ranged_stat: float = 12.0
var melee_rank: int = 0
var ranged_rank: int = 0
var training_xp: float = 0.0
var weapon_tier: int = 1
var has_equipped_weapon: bool = false
var has_armor: bool = false
var equipped_weapon_id: String = ""
var equipped_armor_id: String = ""
var is_arena_champion: bool = false
var is_dead: bool = false
var is_wounded: bool = false
var is_arena_combatant: bool = false
var morale: float = 78.0
var hp: float = 100.0
var _recruit_perks_mult: float = 1.0
var assigned_outpost_id: String = ""

var max_hp: float = 100.0
var attack_damage: float = 12.0
var ranged_attack_damage: float = 12.0
var is_ranged_weapon: bool = false
var move_speed: float = 5.8
var attack_range: float = 1.9

# Simplified work state
var job_progress: float = 0.0
var job_length: float = 0.0
var job_key: String = ""
var outpost_work_timer: float = 0.0
var dusk_eaten_day: int = -1
var night_morale_day: int = -1


static func from_unit(state: Node, u: Node) -> RefCounted:
	var m: RefCounted = load("res://scripts/core/colony_member.gd").new()
	m.load_snapshot(state, u.serialize())
	m.max_hp = float(u.max_hp)
	m.attack_damage = float(u.attack_damage)
	m.ranged_attack_damage = float(u.ranged_attack_damage)
	m.is_ranged_weapon = bool(u.is_ranged_weapon)
	m.move_speed = float(u.move_speed)
	m.attack_range = float(u.attack_range)
	m.outpost_work_timer = float(u.get("_outpost_work_timer"))
	return m


func load_snapshot(state: Node, s: Dictionary) -> void:
	snapshot = s.duplicate(true)
	var saved_wounds: Dictionary = s.get("combat_wounds", {})
	combat_wounds = saved_wounds.duplicate()
	unit_id = int(s["unit_id"])
	faction_id = int(s["faction_id"])
	gender = int(s["gender"])
	lineage = int(s["lineage"])
	role = int(s["role"])
	warrior_class = int(s["warrior_class"])
	is_leader = s["is_leader"] == true
	is_caveman = s["is_caveman"] == true
	archetype = str(s.get("archetype", ""))
	is_child = s["is_child"] == true
	growth_progress = float(s["growth_progress"])
	hungry_days = clampi(int(s.get("hungry_days", 0)), 0, 2)
	base_hp_stat = float(s["base_hp_stat"])
	base_melee_stat = float(s["base_melee_stat"])
	base_ranged_stat = float(s["base_ranged_stat"])
	melee_rank = int(s.get("melee_rank", 0))
	ranged_rank = int(s.get("ranged_rank", 0))
	training_xp = float(s.get("training_xp", 0.0))
	weapon_tier = int(s.get("weapon_tier", 1))
	has_equipped_weapon = s.get("has_equipped_weapon") == true
	has_armor = s.get("has_armor") == true
	equipped_weapon_id = str(s.get("equipped_weapon_id", ""))
	equipped_armor_id = str(s.get("equipped_armor_id", ""))
	is_arena_champion = s.get("is_arena_champion") == true
	is_wounded = s.get("is_wounded") == true
	morale = float(s.get("morale", 78.0))
	hp = float(s["hp"])
	_recruit_perks_mult = float(s.get("recruit_perks_mult", 1.0))
	assigned_outpost_id = str(s.get("assigned_outpost_id", ""))
	dusk_eaten_day = int(s.get("dusk_eaten_today", -1))
	night_morale_day = int(s.get("night_morale_today", -1))
	outpost_work_timer = float(s.get("outpost_work_timer", 0.0))
	job_key = str(s.get("sim_job_key", ""))
	job_progress = float(s.get("sim_job_progress", 0.0))
	job_length = float(s.get("sim_job_length", 0.0))
	recalculate_stats(state, false)
	hp = clampf(float(s["hp"]), 1.0, max_hp)


func to_snapshot(pos: Vector3) -> Dictionary:
	var s := snapshot.duplicate(true)
	s["role"] = role
	s["warrior_class"] = warrior_class
	s["is_leader"] = is_leader
	s["is_child"] = is_child
	s["growth_progress"] = growth_progress
	s["hungry_days"] = hungry_days
	s["base_hp_stat"] = base_hp_stat
	s["base_melee_stat"] = base_melee_stat
	s["base_ranged_stat"] = base_ranged_stat
	s["melee_rank"] = melee_rank
	s["ranged_rank"] = ranged_rank
	s["training_xp"] = training_xp
	s["weapon_tier"] = weapon_tier
	s["has_equipped_weapon"] = has_equipped_weapon
	s["has_armor"] = has_armor
	s["equipped_weapon_id"] = equipped_weapon_id
	s["equipped_armor_id"] = equipped_armor_id
	s["is_wounded"] = is_wounded
	s["combat_wounds"] = combat_wounds.duplicate()
	s["morale"] = morale
	s["hp"] = hp
	s["recruit_perks_mult"] = _recruit_perks_mult
	s["assigned_outpost_id"] = assigned_outpost_id
	s["dusk_eaten_today"] = dusk_eaten_day
	s["night_morale_today"] = night_morale_day
	s["carry_amount"] = 0.0
	s["carry_type"] = ""
	s["porter_cargo"] = {}
	s["porter_returning"] = false
	s["travel_group_id"] = -1
	s["travel_target"] = CampaignSave.pack_position(Vector3.ZERO)
	s["is_raiding"] = false
	s["raid_target_pos"] = CampaignSave.pack_position(Vector3.ZERO)
	s["hold_position"] = CampaignSave.pack_position(pos)
	s["pos"] = CampaignSave.pack_position(pos)
	s["travel_move_speed"] = move_speed
	return s


func serialize_save_record(camp: Vector3) -> Dictionary:
	var s := to_snapshot(camp)
	s.erase("sim_job_key")
	s.erase("sim_job_progress")
	s.erase("sim_job_length")
	s.erase("outpost_work_timer")
	return s


func recalculate_stats(state: Node, reset_hp: bool = false) -> void:
	var faction: Dictionary = state.factions.get(faction_id, {}) if state != null else {}
	var stats := UnitStats.derive({
		"unit_level": int(snapshot.get("unit_level", 1)), "campaign_enemy": faction_id > 0,
		"lineage": lineage, "archetype": archetype, "is_caveman": is_caveman, "role": role,
		"warrior_class": warrior_class, "is_leader": is_leader, "is_child": is_child,
		"base_hp_stat": base_hp_stat, "base_melee_stat": base_melee_stat, "base_ranged_stat": base_ranged_stat,
		"melee_rank": melee_rank, "ranged_rank": ranged_rank, "weapon_tier": weapon_tier,
		"has_equipped_weapon": has_equipped_weapon, "has_armor": has_armor,
		"equipped_weapon_id": equipped_weapon_id, "equipped_armor_id": equipped_armor_id,
		"is_arena_champion": is_arena_champion, "combat_wounds": combat_wounds,
	}, Data.patron_of(faction), faction)
	var ratio := hp / maxf(max_hp, 1.0)
	max_hp = float(stats["max_hp"])
	attack_damage = float(stats["attack_damage"])
	ranged_attack_damage = float(stats.get("ranged_attack_damage", attack_damage))
	is_ranged_weapon = stats["is_ranged"] == true
	move_speed = float(stats["move_speed"])
	attack_range = float(stats["attack_range"])
	hp = max_hp if reset_hp else clampf(ratio * max_hp, 1.0, max_hp)


func advance_wounds(state: Node, seconds: float, at_campfire: bool, at_healing_shack: bool) -> void:
	if combat_wounds.is_empty():
		return
	if at_campfire or at_healing_shack:
		combat_wounds.erase("bleeding")
	var arm_injured := combat_wounds.has("arm_days")
	var leg_injured := combat_wounds.has("leg_days")
	var recovery_mult := WoundRules.SHACK_RECOVERY_MULT if at_healing_shack else 1.0
	hp = WoundRules.advance(combat_wounds, hp, seconds, state.day_length_seconds, recovery_mult)
	if arm_injured != combat_wounds.has("arm_days") or leg_injured != combat_wounds.has("leg_days"):
		recalculate_stats(state, false)


func modify_morale(d: float) -> void:
	morale = clampf(morale + d, 0.0, 100.0)


func heal(amount: float) -> void:
	if not is_dead and amount > 0.0:
		hp = minf(max_hp, hp + amount)


func apply_daily_ration(fed: bool) -> void:
	if fed:
		hungry_days = 0
		return
	hungry_days = mini(hungry_days + 1, 2)
	modify_morale(-18.0 if hungry_days == 1 else -26.0)
	if hungry_days >= 2:
		hp = maxf(1.0, hp - max_hp * 0.12)


func set_role_and_class(state: Node, new_role: int, new_class: int = -1) -> void:
	role = new_role
	if new_class >= 0:
		warrior_class = new_class
	if role != Data.Role.WARRIOR and not is_leader:
		has_equipped_weapon = false
		assigned_outpost_id = assigned_outpost_id if (role != Data.Role.TRAINEE) else ""
	else:
		has_equipped_weapon = true
		assigned_outpost_id = ""
		try_equip_from_stockpile(state)
	recalculate_stats(state, false)


func assign_role_from_colony(state: Node, new_role: int, new_class: int, member_count: int, housing_cap: int) -> bool:
	if is_leader or is_child or is_dead or is_wounded:
		return false
	if new_role == Data.Role.WARRIOR and role != Data.Role.WARRIOR:
		if member_count > housing_cap:
			return false
		if not has_equipped_weapon and equipped_weapon_id.is_empty():
			var target_class: int = new_class if new_class >= 0 else warrior_class
			var weapon_id := Data.resolve_default_weapon_id(Data.Role.WARRIOR, target_class, false, false)
			if state == null or not state._exchange_gear(faction_id, Data.WEAPON_DEFS[weapon_id], {}):
				return false
			equipped_weapon_id = weapon_id
			weapon_tier = int(state.factions[faction_id].get("tech_tier", 1))
			has_equipped_weapon = true
	set_role_and_class(state, new_role, new_class)
	return true


func try_equip_from_stockpile(state: Node) -> void:
	if is_child or is_dead or is_wounded or state == null or not state.factions.has(faction_id):
		return
	if not (is_leader or role == Data.Role.WARRIOR):
		return
	var faction: Dictionary = state.factions[faction_id]
	var stock: Dictionary = faction["stockpile"]
	var tier := int(faction.get("tech_tier", 1))
	var changed := false

	var target_wid := ""
	if (is_leader or warrior_class == Data.WarriorClass.BRUTE) and tier >= 3 \
			and int(stock.get("obsidian_cleavers", 0)) > 0 and equipped_weapon_id != "OBSIDIAN_CLEAVER":
		target_wid = "OBSIDIAN_CLEAVER"
	elif not has_equipped_weapon or weapon_tier < tier:
		target_wid = Data.resolve_default_weapon_id(Data.Role.WARRIOR, warrior_class, is_leader, false)
	if not target_wid.is_empty() and Data.WEAPON_DEFS.has(target_wid):
		var weapon: Dictionary = Data.WEAPON_DEFS[target_wid]
		var wkey: String = str(weapon["stock_key"])
		if tier >= int(weapon["min_tier"]) and int(stock.get(wkey, 0)) > 0:
			stock[wkey] = int(stock[wkey]) - 1
			var old_weapon: Dictionary = Data.WEAPON_DEFS.get(equipped_weapon_id, {})
			var old_key: String = str(old_weapon.get("stock_key", ""))
			if not old_key.is_empty() and old_key != wkey:
				stock[old_key] = int(stock.get(old_key, 0)) + 1
			equipped_weapon_id = target_wid
			has_equipped_weapon = true
			weapon_tier = tier
			changed = true

	var cur_armor := equipped_armor_id if not equipped_armor_id.is_empty() else ("BONE_GUARD" if has_armor else "")
	var cur_rank := 4 if cur_armor == "OBSIDIAN_PLATE" else (3 if cur_armor == "PELT_MANTLE" else (2 if cur_armor == "BONE_GUARD" else (1 if cur_armor == "HIDE_TUNIC" else 0)))
	var upgrade_aid := ""
	if tier >= 3 and cur_rank < 4 and int(stock.get("obsidian_plate", 0)) > 0:
		upgrade_aid = "OBSIDIAN_PLATE"
	elif tier >= 2 and cur_rank < 3 and int(stock.get("pelt_mantle", 0)) > 0:
		upgrade_aid = "PELT_MANTLE"
	elif cur_rank < 2 and int(stock.get("armor", 0)) > 0:
		upgrade_aid = "BONE_GUARD"
	elif cur_rank < 1 and int(stock.get("hide_tunic", 0)) > 0:
		upgrade_aid = "HIDE_TUNIC"
	if not upgrade_aid.is_empty() and Data.ARMOR_DEFS.has(upgrade_aid):
		var akey: String = str(Data.ARMOR_DEFS[upgrade_aid]["stock_key"])
		stock[akey] = int(stock[akey]) - 1
		var old_armor: Dictionary = Data.ARMOR_DEFS.get(equipped_armor_id, {})
		var old_akey: String = str(old_armor.get("stock_key", ""))
		if not old_akey.is_empty():
			stock[old_akey] = int(stock.get(old_akey, 0)) + 1
		equipped_armor_id = upgrade_aid
		has_armor = true
		changed = true

	if changed:
		recalculate_stats(state, false)


func apply_recruit_perks(state: Node, mult: float) -> void:
	if is_equal_approx(mult, 1.0) or is_equal_approx(mult, _recruit_perks_mult):
		return
	var ratio := mult / maxf(0.1, _recruit_perks_mult)
	base_hp_stat *= ratio
	base_melee_stat *= ratio
	base_ranged_stat *= ratio
	_recruit_perks_mult = mult
	if not is_child and state != null and state.factions.has(faction_id):
		var bonus_rank := PerkSystem.get_recruit_starting_rank(state.factions[faction_id])
		if bonus_rank > 0:
			var cls_key := Data.resolve_class_key(role, warrior_class, is_leader, is_caveman)
			if cls_key in ["archer", "javelineer", "slinger"]:
				ranged_rank = maxi(ranged_rank, bonus_rank)
			else:
				melee_rank = maxi(melee_rank, bonus_rank)
	recalculate_stats(state, true)
