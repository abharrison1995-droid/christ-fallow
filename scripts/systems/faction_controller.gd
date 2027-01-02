extends Node

const Scaling = preload("res://scripts/core/enemy_scaling.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const OverhaulMotion = preload("res://scripts/core/overhaul_ground_motion.gd")
const OutpostRules = preload("res://scripts/core/outpost_rules.gd")
const DistanceRingRules = preload("res://scripts/core/distance_ring_rules.gd")
const RivalRules = preload("res://scripts/core/rival_colony_rules.gd")
const RaidReview = preload("res://scripts/core/raid_review_rules.gd")
const ScoutAutopilot = preload("res://scripts/entities/scout_autopilot.gd")
const RivalMounts = preload("res://scripts/core/rival_mounts.gd")
const COLONY_PROJECTS := ["FORAGER_LODGE", "STORAGE_PIT", "CROP_FIELD", "CRAFTING_PIT", "BARRACKS", "ANIMAL_PEN", "WATCHTOWER", "SKY_ROOST"]

var faction_id: int = 0
var _ai_timer: float = 0.0
var _raid_cooldown: float = 45.0
var _scout_cooldown: float = 65.0
var _caveman_spawn_timer: float = 28.0
var _diplomacy_event_cd: float = 35.0
var _mount_acquire_timer: float = RivalMounts.ACQUIRE_INTERVAL


func setup(p_faction_id: int) -> void:
	faction_id = p_faction_id
	_ai_timer = randf_range(1.5, 4.0)
	_raid_cooldown = randf_range(50.0, 85.0)
	_scout_cooldown = randf_range(55.0, 90.0)
	_diplomacy_event_cd = randf_range(35.0, 65.0)
	_mount_acquire_timer = RivalMounts.ACQUIRE_INTERVAL
	_caveman_spawn_timer = 32.0 if faction_id == 5 else 28.0


func serialize() -> Dictionary:
	return {
		"raid_cooldown": maxf(0.0, _raid_cooldown),
		"scout_cooldown": maxf(0.0, _scout_cooldown),
		"caveman_spawn_timer": maxf(0.0, _caveman_spawn_timer),
		"diplomacy_event_cd": maxf(0.0, _diplomacy_event_cd),
		"mount_acquire_timer": _mount_acquire_timer,
	}


func restore_from_save(data: Dictionary) -> void:
	setup(faction_id)
	if data.has("raid_cooldown"):
		_raid_cooldown = maxf(0.0, float(data["raid_cooldown"]))
	if data.has("scout_cooldown"):
		_scout_cooldown = maxf(0.0, float(data["scout_cooldown"]))
	if data.has("caveman_spawn_timer"):
		_caveman_spawn_timer = maxf(0.0, float(data["caveman_spawn_timer"]))
	if data.has("diplomacy_event_cd"):
		_diplomacy_event_cd = maxf(0.0, float(data["diplomacy_event_cd"]))
	if data.has("mount_acquire_timer"):
		_mount_acquire_timer = maxf(0.0, float(data["mount_acquire_timer"]))


func spawn_colonist(pos: Vector3, lineage: int, gender: int, role: int, is_leader: bool = false, is_child: bool = false, is_caveman: bool = false, custom_name: String = "", archetype: String = "", overrides: Dictionary = {}) -> Node:
	if GameState.units_container == null:
		return null
	var u_script := load("res://scripts/entities/human_unit.gd")
	var unit := CharacterBody3D.new()
	unit.set_script(u_script)
	GameState.units_container.add_child(unit)

	var specialty := GameData.WarriorClass.SPEARMAN
	var tier := 1
	if GameState.factions.has(faction_id):
		specialty = int(GameState.factions[faction_id].get("weapon_specialty", GameData.WarriorClass.SPEARMAN))
		tier = int(GameState.factions[faction_id].get("tech_tier", 1))

	var params := {
		"faction_id": faction_id,
		"pos": pos,
		"lineage": lineage,
		"gender": gender,
		"role": role,
		"warrior_class": specialty,
		"is_leader": is_leader,
		"is_player_controlled": (faction_id == 0 and is_leader),
		"is_child": is_child,
		"is_caveman": is_caveman,
		"archetype": archetype,
		"weapon_tier": tier if (is_leader or is_caveman) else 1,
		"has_equipped_weapon": (role == GameData.Role.WARRIOR or is_leader or is_caveman),
		"has_armor": is_leader,
		"unit_name": custom_name,
	}
	if faction_id == 0 and (is_leader or role != GameData.Role.WARRIOR):
		params["equipped_weapon_id"] = "UNARMED"
		params["equipped_armor_id"] = "NONE"
	params.merge(overrides, true)
	var side := int(params["faction_id"])
	if not GameState.is_custom_battle() and not is_child and (role == GameData.Role.WARRIOR or is_leader):
		if side == GameData.NOMADIC_FACTION_ID or side > 0:
			var level_value := int(params["unit_level"]) if params.has("unit_level") else Scaling.at(GameState, pos)
			Scaling.outfit(params, level_value)
	unit.setup(params)
	return unit


func spawn_building(b_type: String, pos: Vector3, rot_y: float = 0.0, constructed: bool = true) -> Node:
	if GameState.buildings_container == null:
		return null
	var b_script := load("res://scripts/entities/building_entity.gd")
	var b := StaticBody3D.new()
	b.set_script(b_script)
	GameState.buildings_container.add_child(b)
	b.setup(b_type, faction_id, pos, rot_y, constructed)
	return b


func handle_player_leader_death(dead_leader: Node) -> void:
	if faction_id != 0 or GameState.campaign_finished:
		return
	var candidates := []
	for u in GameState.get_faction_units(0, true):
		if u == dead_leader or u.get("is_dead") or u.unit_id == GameState.second_player_id():
			continue
		candidates.append(u)

	if candidates.is_empty():
		if GameState.player_controller != null:
			GameState.player_controller.attach_leader(null)
		GameState.check_victory_conditions()
		return

	# Prefer someone on the ground. Then prefer adult warriors, then any adult colonist.
	var grounded := candidates.filter(func(c: Node) -> bool: return not c.airborne)
	if not grounded.is_empty():
		candidates = grounded
	var successor: Node = candidates[0]
	for c in candidates:
		if not c.get("is_child") and c.get("role") == GameData.Role.WARRIOR:
			successor = c
			break
		elif not c.get("is_child") and successor.get("is_child"):
			successor = c

	successor.promote_to_player_leader()
	if GameState.player_controller != null:
		GameState.player_controller.attach_leader(successor)
	GameState.leader_succeeded.emit(successor.unit_name)
	GameState.push_log("Your Leader fell! %s rises by Tribal Succession to lead the colony." % successor.unit_name, "warning")


static func craft_quote_review_enabled()->bool:
	return "--whole-day-craft-quote-review" in OS.get_cmdline_user_args()

# Read-only delivery route; native queue_craft remains the payment authority.
func craft_delivery_route(item_key:String,weapon_bench:Node3D=null)->String:
	var saddle=preload("res://scripts/core/deer_saddle_review.gd")
	if item_key in [saddle.KEY,saddle.BOAR_KEY]:return "saddle" if is_instance_valid(weapon_bench) and faction_id==0 else "unavailable"
	if not GameState.factions.has(faction_id):return "unavailable"
	var recipe:Dictionary=GameData.CRAFT_RECIPES.get(item_key,{})
	if recipe.is_empty():return "unavailable"
	if not is_instance_valid(weapon_bench):
		return "pit" if GameState.has_building(faction_id,"CRAFTING_PIT",true) else "unavailable"
	if faction_id!=0 or recipe.get("weapon_bench")!=true or weapon_bench!=GameState.nearby_weapon_bench(GameState.get_faction_leader(0)):return "unavailable"
	var smith=preload("res://scripts/core/smith_order_review.gd")
	if smith.enabled() and not GameState.is_custom_battle() and not GameState.is_world_held():
		if smith.pending(GameState):return "reserved"
		if smith.can_commission(GameState,weapon_bench):return "smith"
	return "hand"

func queue_craft(item_key: String, weapon_bench: Node3D = null, expected_route:String="") -> bool:
	# Never silently turn a displayed commission into instant hand crafting.
	# Legacy callers without a displayed quote retain their native behavior.
	if craft_quote_review_enabled() and not expected_route.is_empty() and craft_delivery_route(item_key,weapon_bench)!=expected_route:
		if faction_id==0:GameState.push_log("Craft route changed. Review the updated action before paying.","warning")
		return false
	var saddle=preload("res://scripts/core/deer_saddle_review.gd")
	if item_key in [saddle.KEY,saddle.BOAR_KEY]:
		if faction_id!=0:
			return false
		var reason:String=saddle.order_refusal(GameState,weapon_bench,"DEER" if item_key==saddle.KEY else "BOAR")
		if not reason.is_empty():
			GameState.push_log(reason,"warning")
			return false
		# No instant or Crafting Pit fallback; existing paid smith delivery is authoritative.
		return preload("res://scripts/core/smith_order_review.gd").commission(GameState,item_key,weapon_bench)==1
	if not GameState.factions.has(faction_id):
		return false
	var recipe: Dictionary = GameData.CRAFT_RECIPES.get(item_key, {})
	if recipe.is_empty():
		return false
	var at_bench := is_instance_valid(weapon_bench)
	if at_bench:
		if faction_id != 0 or recipe.get("weapon_bench") != true \
				or weapon_bench != GameState.nearby_weapon_bench(GameState.get_faction_leader(0)):
			return false
	elif not GameState.has_building(faction_id, "CRAFTING_PIT", true):
		if faction_id == 0:
			var message := "Build a Crafting Pit first!"
			if recipe.get("weapon_bench") == true:
				message = "Use a completed Weapon Bench or build a Crafting Pit."
			GameState.push_log(message, "warning")
		return false
	var min_tier: int = int(recipe.get("min_tier", 1))
	if int(GameState.factions[faction_id].get("tech_tier", 1)) < min_tier:
		if faction_id == 0:
			GameState.push_log("Requires %s to craft %s." % [GameData.TECH_TIER_NAMES.get(min_tier, "Tier %d" % min_tier), str(recipe["name"])], "warning")
		return false
	if at_bench:
		var commissioned:int=preload("res://scripts/core/smith_order_review.gd").commission(GameState,item_key,weapon_bench)
		if commissioned>=0:
			return commissioned==1
	if not GameState.spend_resources(faction_id, recipe["costs"]):
		if faction_id == 0:
			GameState.push_log("Insufficient materials to craft %s." % recipe["name"], "warning")
		return false
	if at_bench:
		var stock: Dictionary = GameState.factions[0]["stockpile"]
		stock[item_key] = int(stock.get(item_key, 0)) + 1
		GameState.resources_changed.emit(0)
		GameState.push_log("Crafted %s at the Weapon Bench." % recipe["name"], "success")
		return true
	GameState.factions[faction_id]["craft_queue"].append(item_key)
	if faction_id == 0:
		GameState.push_log("Queued %s at the Crafting Pit." % recipe["name"], "info")
	return true


func upgrade_stone_age_tier() -> bool:
	if not GameState.factions.has(faction_id):
		return false
	var fdata: Dictionary = GameState.factions[faction_id]
	var cur_tier := int(fdata.get("tech_tier", 1))
	if cur_tier >= 3:
		return false
	if not GameState.has_building(faction_id, "CRAFTING_PIT", true):
		if faction_id == 0:
			GameState.push_log("Build a Crafting Pit to advance Stone Age Gear!", "warning")
		return false
	var next_tier := cur_tier + 1
	var required_level: int = GameData.TIER_UNLOCK_LEVELS[next_tier]
	if PerkSystem.get_level(fdata) < required_level:
		if faction_id == 0:
			GameState.push_log("Gear Tier %d requires Tribal Level %d." % [next_tier, required_level], "warning")
		return false
	var costs: Dictionary = GameData.TIER_UPGRADE_COSTS[next_tier]
	if not GameState.spend_resources(faction_id, costs):
		if faction_id == 0:
			GameState.push_log("Not enough resources for %s!" % GameData.TECH_TIER_NAMES[next_tier], "warning")
		return false

	fdata["tech_tier"] = next_tier
	var leader := GameState.get_faction_leader(faction_id)
	if leader != null:
		leader.weapon_tier = next_tier
		leader.recalculate_stats(false)
	for worker: Node in GameState.get_faction_units(faction_id, true):
		if worker != leader and worker.role != GameData.Role.WARRIOR:
			worker._refresh_gear_visual()
	GameState.award_xp(faction_id, 35.0, "Advanced Tech Tier")
	if faction_id == 0:
		GameState.resources_changed.emit(0)
		GameState.push_log("Unlocked %s! Craft new gear to equip warriors." % GameData.TECH_TIER_NAMES[next_tier], "success")
	return true


func _process(delta: float) -> void:
	if not GameState.game_active or GameState.is_paused or GameState.campaign_finished:
		return
	# Custom battles run no rival economy, raids or feral spawns; Job 20 drives the CPU side itself.
	if faction_id == 0 or GameState.is_world_held() or GameState.is_custom_battle():
		return
	if not GameState.factions.has(faction_id) or GameState.factions[faction_id]["is_defeated"]:
		return

	if faction_id == 5:
		_process_caveman_faction(delta)
		return
	if GameState.colony_simulation.is_simplified(faction_id):
		return

	_ai_timer -= delta
	_raid_cooldown = maxf(0.0, _raid_cooldown - delta)
	_scout_cooldown = maxf(0.0, _scout_cooldown - delta)
	_diplomacy_event_cd = maxf(0.0, _diplomacy_event_cd - delta)
	_mount_acquire_timer = maxf(0.0, _mount_acquire_timer - delta)
	if _ai_timer <= 0.0:
		_ai_timer = 5.0
		_run_rival_leader_ai()


func _process_caveman_faction(delta: float) -> void:
	if GameState.is_raid_grace_active():
		_caveman_spawn_timer = 12.0
		return
	_caveman_spawn_timer -= delta
	if _caveman_spawn_timer > 0.0:
		return
	var pressure := RivalRules.player_pressure_tier(GameState)
	_caveman_spawn_timer = RivalRules.CAVEMAN_SPAWN_SECONDS[pressure]

	var current_cavemen := GameState.get_faction_units(5, true)
	var remaining := int(RivalRules.CAVEMAN_POP_CAP[pressure]) - current_cavemen.size()
	if remaining <= 0:
		return

	# Spawn a feral raid pack from one of the caveman caves
	var caves := []
	if GameState.resources_container != null:
		for n in GameState.resources_container.get_children():
			if is_instance_valid(n) and n.get_meta("node_type", "") == "CAVEMAN_CAVE":
				caves.append(n)
	if caves.is_empty():
		return

	var cave: Node3D = caves[randi() % caves.size()]
	var origin := cave.to_global(Vector3(0, 0, 5.5))
	if GameState.campaign_seed > 0 and randi_range(0, 2) != 0:
		origin = GameState.factions[5]["camp_position"]
	var cave_scale: float = DistanceRingRules.nomad_scale(DistanceRingRules.ring_at_pos(GameState, origin))
	var pack_size := mini(remaining, randi_range(RivalRules.CAVEMAN_PACK_MIN[pressure], RivalRules.CAVEMAN_PACK_MAX[pressure]))
	for i in range(pack_size):
		var offset := Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-3.0, 3.0))
		var gender := GameData.Gender.MALE if i % 2 == 0 else GameData.Gender.FEMALE
		var archetype := GameData.FLINTMASK_SCOUT if i == pack_size - 1 else ""
		var title := "Flintmask Scout" if not archetype.is_empty() else ""
		var caveman: Node = spawn_colonist(origin + offset, GameData.Lineage.CAVEMAN, gender, GameData.Role.WARRIOR,
			false, false, true, title, archetype)
		if caveman != null and not is_equal_approx(cave_scale, 1.0):
			caveman.base_hp_stat *= cave_scale
			caveman.base_melee_stat *= cave_scale
			caveman.base_ranged_stat *= cave_scale
			caveman.recalculate_stats(true)
			caveman.hp = caveman.max_hp

	if GameState.factions.has(0) and GameState.factions[0]["is_founded"]:
		var msg := "Nomadic Cavemen emerged from a bone-cave and are prowling for a raid!"
		GameState.raid_alert.emit(5, 0, msg)


func _run_rival_leader_ai() -> void:
	var fdata: Dictionary = GameState.factions[faction_id]
	if not bool(fdata.get("is_founded", false)):
		return
	var units: Array = GameState.get_faction_units(faction_id, true)
	if units.is_empty():
		return

	var camp: Vector3 = fdata["camp_position"]

	# 0. Home-Defense Recall if hostile units threaten camp
	var home_under_attack := false
	if GameState.units_container != null:
		for other_u in GameState.units_container.get_children():
			if is_instance_valid(other_u) and not other_u.get("is_dead"):
				var o_fid: int = int(other_u.get("faction_id"))
				if o_fid >= 0 and GameState.is_hostile(faction_id, o_fid):
					if (other_u as Node3D).global_position.distance_to(camp) <= 28.0:
						home_under_attack = true
						break
	if home_under_attack:
		for u in units:
			if u.get("is_raiding"):
				u.is_raiding = false

	# 1. Dynamic Economy, Combined-Arms & Auto-Equip
	var adults := []
	var travel_total := 0
	var travel_warriors := 0
	for u in units:
		if not u.get("is_leader") and not u.get("is_child") and int(u.get("travel_group_id")) < 0:
			adults.append(u)
	var has_active_raid := false
	if GameState.travelling_groups != null:
		for gid: int in GameState.travelling_groups.groups:
			var g: Dictionary = GameState.travelling_groups.groups[gid]
			if g.get("finished") != true and int(g["home_fid"]) == faction_id:
				if str(g["kind"]) == "raid":
					has_active_raid = true
				for ms in g["members"]:
					travel_total += 1
					if int((ms as Dictionary).get("role", 0)) == GameData.Role.WARRIOR:
						travel_warriors += 1
				for lid in g["live_ids"]:
					travel_total += 1
					var lu: Node = GameState.travelling_groups._unit(GameState, int(lid))
					if lu != null and int(lu.get("role")) == GameData.Role.WARRIOR:
						travel_warriors += 1

	var desired_warriors: int = maxi(3, int(float(adults.size() + travel_total) * 0.45))
	var sig_class: int = int(fdata["weapon_specialty"])
	var comp_class: int = GameData.WarriorClass.JAVELINEER if sig_class == GameData.WarriorClass.ARCHER else GameData.WarriorClass.ARCHER
	var heavy_class: int = GameData.WarriorClass.BRUTE if (sig_class == GameData.WarriorClass.SPEARMAN or sig_class == GameData.WarriorClass.KNIFE_RAIDER) else GameData.WarriorClass.SPEARMAN

	var warriors := []
	var civilians := []
	for u in adults:
		if u.get("role") == GameData.Role.WARRIOR:
			warriors.append(u)
		else:
			civilians.append(u)

	while warriors.size() + travel_warriors < desired_warriors and not civilians.is_empty():
		var recruit: Node = civilians.pop_back()
		var target_cls: int = sig_class
		if (warriors.size() + travel_warriors) % 4 == 2:
			target_cls = comp_class
		elif (warriors.size() + travel_warriors) % 4 == 3:
			target_cls = heavy_class
		if not GameState.assign_colony_role(recruit, GameData.Role.WARRIOR, target_cls):
			civilians.append(recruit)
			break
		warriors.append(recruit)

	# Re-equip all AI warriors and rival leader from stockpile when new weapons/armor are forged
	var goal := Scaling.at(GameState, camp)
	for w in warriors:
		Scaling.advance_rival(GameState, w, goal)
		w.try_equip_from_stockpile()
	var rival_leader := GameState.get_faction_leader(faction_id)
	if rival_leader != null and rival_leader.has_method("try_equip_from_stockpile"):
		Scaling.advance_rival(GameState, rival_leader, goal)
		rival_leader.try_equip_from_stockpile()

	# Allocate civilians dynamically based on colony needs
	var food_amt: float = float(fdata["resources"].get("food", 0.0))
	var has_totem: bool = GameState.has_building(faction_id, "SACRED_TOTEM", true)
	var buildings := GameState.get_faction_buildings(faction_id)
	var has_bp := buildings.any(func(b: Node): return not b.is_constructed)
	var food_short := food_amt < maxf(30.0, GameState.get_daily_food_cost(faction_id) * 2.0)
	var need_food_workers := maxi(2, ceili(float(civilians.size()) * (0.50 if food_short else 0.34)))
	var need_builders := 1
	if civilians.size() >= need_food_workers + 3 and (has_bp or not fdata["craft_queue"].is_empty()):
		need_builders = 2
	var need_shaman := 1 if has_totem and civilians.size() >= need_food_workers + need_builders + 3 else 0
	var farm_ready := GameState.has_building(faction_id, "CROP_FIELD", true)
	var stock: Dictionary = fdata["resources"]
	var materials := [GameData.Role.LUMBERJACK, GameData.Role.STONEKNAPPER]
	if float(stock["stone"]) < float(stock["wood"]):
		materials.reverse()

	var assigned_food := 0
	var assigned_builder := 0
	var assigned_shaman := 0
	var wood_stone_toggle := 0

	for civ in civilians:
		if not str(civ.get("assigned_outpost_id")).is_empty() or civ.get("_porter_returning") == true:
			continue
		var next_role: int
		if assigned_food < need_food_workers:
			next_role = GameData.Role.HUNTER if assigned_food % 2 == 1 else GameData.Role.FORAGER
			if not food_short and farm_ready and assigned_food == 0:
				next_role = GameData.Role.FARMER
			assigned_food += 1
		elif assigned_shaman < need_shaman:
			next_role = GameData.Role.SHAMAN
			assigned_shaman += 1
		elif assigned_builder < need_builders:
			next_role = GameData.Role.BUILDER_CRAFTER
			assigned_builder += 1
		else:
			next_role = materials[wood_stone_toggle % materials.size()]
			wood_stone_toggle += 1
		if civ.role != next_role and civ._carry_amount <= 0.0:
			civ.set_role_and_class(next_role)

	# 2. Construct new buildings around AI camp
	if int(fdata.get("skill_points", 0)) > 0:
		GameState._auto_spend_rival_perks(faction_id)
	if not has_bp:
		_try_expand_rival_camp(camp, units.size())
	_try_manage_rival_outposts(camp, civilians)

	# 3. Craft & tech upgrade (Weapons + Armor)
	if int(fdata["tech_tier"]) < 3:
		upgrade_stone_age_tier()
	var cur_tier: int = int(fdata["tech_tier"])
	var spec_key := "spears"
	if sig_class == GameData.WarriorClass.KNIFE_RAIDER:
		spec_key = "knives"
	elif sig_class == GameData.WarriorClass.ARCHER:
		spec_key = "bows"
	elif sig_class == GameData.WarriorClass.BRUTE:
		if cur_tier >= 3 and GameState.can_afford(faction_id, GameData.CRAFT_RECIPES["obsidian_cleavers"]["costs"]):
			spec_key = "obsidian_cleavers"
		else:
			spec_key = "clubs"
	elif sig_class == GameData.WarriorClass.JAVELINEER:
		spec_key = "javelins"
	var armor_key := "armor"
	if cur_tier >= 3 and GameState.can_afford(faction_id, GameData.CRAFT_RECIPES["obsidian_plate"]["costs"]):
		armor_key = "obsidian_plate"
	elif cur_tier >= 2:
		armor_key = "pelt_mantle"
	if fdata["craft_queue"].size() < 2:
		if int(fdata["stockpile"].get(spec_key, 0)) < 2 and GameState.can_afford(faction_id, GameData.CRAFT_RECIPES[spec_key]["costs"]):
			queue_craft(spec_key)
		elif int(fdata["stockpile"].get(armor_key, 0)) < desired_warriors and GameState.can_afford(faction_id, GameData.CRAFT_RECIPES[armor_key]["costs"]):
			queue_craft(armor_key)

	_mount_acquire_timer = RivalMounts.step(GameState, faction_id, _mount_acquire_timer)

	# 4. Proactive AI Envoy Events toward Player
	if _diplomacy_event_cd <= 0.0 and GameState.factions.has(0) and bool(GameState.factions[0]["is_founded"]):
		_diplomacy_event_cd = randf_range(50.0, 80.0)
		var p_op: int = GameState.get_diplomatic_opinion(faction_id, 0)
		var p_state: int = GameState.get_diplomatic_state(faction_id, 0)
		var personality_val: int = int(fdata["ai_personality"])
		if p_state == GameData.DiplomaticState.NEUTRAL and p_op >= 40:
			GameState.add_resource(0, "food", 10.0)
			GameState.modify_opinion(0, faction_id, 5)
			GameState.push_log("%s (%s) sent a friendly envoy with +10 Food!" % [fdata["leader_name"], fdata["name"]], "success")
		elif p_state == GameData.DiplomaticState.NEUTRAL and p_op <= -30 and (personality_val == GameData.AIPersonality.WARLORD or personality_val == GameData.AIPersonality.ZEALOT):
			GameState.push_log("%s warns your tribe: 'Guard your palisades — war approaches!'" % fdata["leader_name"], "warning")

	# 5. AI-vs-AI & Player Diplomacy + Distinct Personality Raids & Scouts
	if not RaidReview.scoped(GameState,faction_id) and not home_under_attack and not GameState.is_raid_grace_active() and _scout_cooldown <= 0.0:
		if _try_dispatch_rival_scout(warriors, camp):
			_scout_cooldown = randf_range(80.0, 120.0)
	if _raid_cooldown > 0.0 or home_under_attack or GameState.is_raid_grace_active() or warriors.size() < 2 or has_active_raid:
		return

	var personality: int = int(fdata["ai_personality"])
	if RaidReview.scoped(GameState,faction_id):
		var pair:Dictionary=RaidReview.configured(GameState)
		var wanted:int=int(pair.get("defender",-1))
		var eligibility:Dictionary=RaidReview.eligible(GameState,faction_id,wanted)
		if str(eligibility.why).is_empty():
			var selected:int=RivalRules.pick_ai_target(GameState,faction_id,personality,[wanted])
			if selected==wanted:launch_raid_against(selected)
		return
	var target_fid := _pick_ai_target(personality)
	if target_fid >= 0:
		if GameState.get_diplomatic_state(faction_id, target_fid) != GameData.DiplomaticState.AT_WAR \
				and not GameState.set_diplomatic_state(faction_id, target_fid, GameData.DiplomaticState.AT_WAR):
			return
		launch_raid_against(target_fid)
		restart_raid_cooldown()


func restart_raid_cooldown() -> void:
	var personality: int = GameState.factions[faction_id]["ai_personality"]
	var cooldown := RivalRules.raid_cooldown(GameState, personality)
	_raid_cooldown = cooldown
	if GameState.colony_simulation.is_simplified(faction_id):
		GameState.colony_simulation.colonies[faction_id]["raid_cooldown"] = cooldown


func _try_dispatch_rival_scout(warriors: Array, camp: Vector3) -> bool:
	if GameState.travelling_groups == null or warriors.size() < 3:
		return false
	var scout: Node = null
	for w in warriors:
		if is_instance_valid(w) and int(w.get("travel_group_id")) < 0 and not w.get("is_wounded") and not w.get("is_raiding"):
			if scout == null and not ScoutAutopilot.has_flyer(w):
				scout = w
			if ScoutAutopilot.has_flyer(w) and ScoutAutopilot.refusal(w).is_empty():
				scout = w
				break
	if scout == null:
		return false
	var flies: bool = ScoutAutopilot.has_flyer(scout) and ScoutAutopilot.refusal(scout).is_empty()
	var target_pos := Vector3.ZERO
	var target_fid := -1
	var candidates: Array = []
	for other_fid: int in GameState.factions:
		if other_fid != faction_id and other_fid != 5 and not bool(GameState.factions[other_fid].get("is_defeated", false)) and bool(GameState.factions[other_fid].get("is_founded", false)):
			candidates.append({"pos": GameState.factions[other_fid]["camp_position"], "fid": other_fid})
	var layout = GameState.valley_layout
	if layout != null and layout.source != null:
		for lm in layout.source.landmarks:
			candidates.append({"pos": layout.at(lm["at"]), "fid": -1})
	if candidates.is_empty():
		return false
	var pick: Dictionary = candidates[randi() % candidates.size()]
	target_pos = pick["pos"]
	target_fid = int(pick["fid"])
	if camp.distance_squared_to(target_pos) < 400.0:
		return false
	var origin: Vector3 = ScoutAutopilot.home_point(scout._bonded_mount) if flies else camp
	return GameState.travelling_groups.launch_group(
		GameState, "scout", faction_id, [scout], origin, target_pos, target_fid, {}, "", false, {}, flies) >= 0


func _try_expand_rival_camp(camp: Vector3, population: int) -> void:
	var projects := COLONY_PROJECTS.duplicate()
	if population < GameState.get_max_population_cap(faction_id) and population + 1 >= GameState.get_housing_capacity(faction_id):
		projects.push_front("SLEEPING_HUT")
	for kind: String in projects:
		if not GameState.is_building_unlocked(faction_id, kind):
			continue
		if kind != "SLEEPING_HUT" and GameState.has_building(faction_id, kind):
			continue
		var definition: Dictionary = GameData.BUILDINGS[kind]
		if not GameState.can_afford(faction_id, definition["costs"], true):
			continue
		var point := _rival_build_site(camp, float(definition["radius"]))
		if point != Vector3.INF and GameState.spend_resources(faction_id, definition["costs"], true):
			spawn_building(kind, point, 0.0, false)
			return


func _try_manage_rival_outposts(camp: Vector3, civilians: Array) -> void:
	if faction_id < 1 or faction_id > 4 or not GameState.is_building_unlocked(faction_id, "OUTPOST"):
		return
	var owned := GameState.get_faction_buildings(faction_id, "OUTPOST", false)
	if owned.is_empty():
		var layout = GameState.valley_layout
		if layout == null or layout.source == null:
			return
		var my_region: String = layout.source.region_at(Vector2(camp.x, camp.z))
		var chosen_site := {}
		var best_dist := INF
		for site in layout.source.outposts:
			var site_id: String = str(site["id"])
			if OutpostRules.get_site_outpost(GameState, site_id) != null:
				continue
			var pos := OutpostRules.site_world_pos(GameState, site)
			if pos == Vector3.INF:
				continue
			var score := camp.distance_squared_to(pos)
			if str(site.get("region", "")) == my_region:
				score *= 0.05
			if score < best_dist:
				best_dist = score
				chosen_site = site
		if not chosen_site.is_empty():
			var costs: Dictionary = GameData.BUILDINGS["OUTPOST"]["costs"]
			if GameState.can_afford(faction_id, costs, true):
				var site_pos := OutpostRules.site_world_pos(GameState, chosen_site)
				if site_pos != Vector3.INF and GameState.spend_resources(faction_id, costs, true):
					var b: Node = spawn_building("OUTPOST", site_pos, 0.0, false)
					if b != null:
						b.outpost_site_id = str(chosen_site["id"])
						b.sync_visual_from_state()
		return

	var outpost: Node = owned[0]
	var out_site_id: String = str(outpost.get("outpost_site_id"))
	if out_site_id.is_empty():
		return
	var current_workers := OutpostRules.get_outpost_workers(GameState, faction_id, out_site_id)
	var home_civs := []
	for civ in civilians:
		if str(civ.get("assigned_outpost_id")).is_empty() and civ.get("_porter_returning") != true and civ._carry_amount <= 0.0:
			home_civs.append(civ)
	while current_workers.size() < 2 and home_civs.size() >= 3:
		var pick: Node = home_civs.pop_back()
		if OutpostRules.assign_worker_to_outpost(GameState, pick, outpost):
			current_workers.append(pick)
		else:
			break


func _rival_build_site(camp: Vector3, footprint: float) -> Vector3:
	var nav := GameState.get_overhaul_navigation()
	var neighbors := GameState.spatial_index.query_buildings_in_radius(camp, 38.0)
	for ring: float in [12.0, 18.0, 24.0]:
		for sector in range(12):
			var angle := float(sector) * TAU / 12.0 + float(faction_id) * 0.2
			var point := GameState.ground_for_overhaul(camp + Vector3(cos(angle) * ring, 0.0, sin(angle) * ring))
			var occupied := neighbors.any(func(b: Node3D):
				var delta := Vector2(b.global_position.x - point.x, b.global_position.z - point.z)
				var radius := footprint + float(GameData.BUILDINGS[b.building_type]["radius"]) + 1.0
				return delta.length_squared() < radius * radius
			)
			if not occupied and (nav == null or OverhaulMotion.placement_message(nav, point, footprint, 0.0).is_empty()):
				return point
	return Vector3.INF


func _pick_ai_target(personality: int) -> int:
	return RivalRules.pick_ai_target(GameState, faction_id, personality)


func launch_raid_against(target_fid: int) -> void:
	var review:bool=RaidReview.scoped(GameState,faction_id)
	if review and not str(RaidReview.eligible(GameState,faction_id,target_fid).why).is_empty():return
	if GameState.colony_simulation.is_simplified(faction_id):
		GameState.colony_simulation.launch_raid(GameState, faction_id, target_fid)
		return
	if not GameState.factions.has(target_fid) or GameState.has_truce(faction_id, target_fid):
		return
	var target_camp: Vector3 = GameState.factions[target_fid]["camp_position"]
	var raiders := []
	for u in GameState.get_faction_units(faction_id, true):
		if u.get("role") == GameData.Role.WARRIOR and not u.get("is_leader") \
				and not u.get("is_wounded") and int(u.get("travel_group_id")) < 0 and not ScoutAutopilot.has_flyer(u):
			raiders.append(u)
			if raiders.size() >= 5:
				break
	if raiders.is_empty():
		return

	if review:
		raiders=RaidReview.available_fighters(GameState,faction_id).slice(0,5)
	var launched := false
	var group_id:int=-1
	if GameState.travelling_groups != null:
		var origin: Vector3 = GameState.factions[faction_id]["camp_position"]
		group_id=GameState.travelling_groups.launch_group(
			GameState, "raid", faction_id, raiders, origin, target_camp, target_fid)
		launched=group_id>=0
	if review:
		if not launched:return
		restart_raid_cooldown()
	if not launched:
		for u in raiders:
			u.is_raiding = true
			u.raid_target_pos = target_camp

	var attacker_name: String = GameState.factions[faction_id]["name"]
	var leader_name: String = GameState.factions[faction_id]["leader_name"]
	var target_name: String = GameState.factions[target_fid]["name"]
	var msg := "RAID ALERT: %s (%s) sent %d warriors against %s!" % [leader_name, attacker_name, raiders.size(), target_name]
	GameState.raid_alert.emit(faction_id, target_fid, msg)
	if target_fid == 0:
		GameState.push_log(msg, "danger")
	else:
		GameState.push_log("%s is marching on %s!" % [attacker_name, target_name], "info")
