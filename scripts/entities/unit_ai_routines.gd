extends RefCounted
## Civilian work routines, Barracks training, and spatial target queries for tribesfolk.
## Target queries read GameState.spatial_index and fall back to container scans while it is empty.

const Data = preload("res://scripts/core/game_data.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const ArenaRules = preload("res://scripts/core/arena_rules.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const GroundRiding = preload("res://scripts/entities/ground_riding.gd")
const Flight = preload("res://scripts/entities/flight_controller.gd")
const OutpostRules = preload("res://scripts/core/outpost_rules.gd")
const NPCBrain = preload("res://scripts/entities/npc_brain.gd")
const CarryLoad = preload("res://scripts/entities/carry_load.gd")
const TacticalCombat = preload("res://scripts/entities/tactical_combat.gd")

enum WorkActivity { IDLE, GATHER, BUILD, CRAFT, HUNT, RESCUE, PRAY, TRAIN, NO_GATHER_TARGET, NO_BARRACKS, THREAT, FISH, OUTPOST }

const DROPOFF_TYPES: Array[String] = ["CAMPFIRE", "STORAGE_PIT", "FORAGER_LODGE"]
const FISHING_SEARCH_INTERVAL := 1.0
const SHAMAN_PRAYER_INTERVAL := 4.0 * GameData.DAILY_INTERVAL_MULT
const GATHER_CLAIMS := &"gather_claims"
const GATHER_CLAIM_COST := 7.0
const GATHER_STALL_WINDOW := 1.15
const GATHER_BLOCKED_RETRY := 4.0
const GATHER_MIN_PROGRESS_SQUARED := 0.45 * 0.45


static func _units_near(point: Vector3, radius: float) -> Array:
	if GameState.spatial_index.is_populated():
		return GameState.spatial_index.query_units_in_radius(point, radius)
	if GameState.units_container == null:
		return []
	return GameState.units_container.get_children()


static func _wildlife_near(point: Vector3, radius: float) -> Array:
	if GameState.spatial_index.is_populated():
		return GameState.spatial_index.query_wildlife_in_radius(point, radius)
	if GameState.wildlife_container == null:
		return []
	return GameState.wildlife_container.get_children()


static func _buildings_near(point: Vector3, radius: float) -> Array:
	if GameState.spatial_index.is_populated():
		return GameState.spatial_index.query_buildings_in_radius(point, radius)
	if GameState.buildings_container == null:
		return []
	return GameState.buildings_container.get_children()


static func run_dusk_routine(u, delta: float) -> void:
	if _run_outpost_duty(u, delta, false, true):
		return
	NPCBrain.run_relaxation_routine(GameState, u, delta, true)
	var camp: Vector3 = u._get_home_camp_pos()
	if u.global_position.distance_to(camp) <= 7.5 and u._dusk_eaten_today != GameState.day_count:
		u._dusk_eaten_today = GameState.day_count
		u.hunger = minf(100.0, float(u.hunger) + 45.0)
		if u.hungry_days == 0:
			u.heal(15.0)
			u.modify_morale(12.0)


static func run_night_routine(u, delta: float) -> void:
	if _run_outpost_duty(u, delta, false, false):
		return
	NPCBrain.run_sleep_routine(GameState, u, delta)


static func run_festival_routine(u, delta: float) -> void:
	if not u._festival_attending:
		u._festival_attending = true
		u._clear_crop_job()
		u._clear_fishing_job()
		u._clear_gather_job()
		u._target_node = null
		u.relax_activity = ""
		GameState.activity_registry.release_unit(u.unit_id)
	u._work_activity = WorkActivity.IDLE
	var enemy: Node3D = GameState.festival_threat
	if is_instance_valid(enemy) and not enemy.is_dead and enemy.get("is_wounded") != true:
		var defender: bool = u.role == GameData.Role.WARRIOR or u._is_warhorn_militia()
		if defender or respond_to_civilian_threat(u, enemy):
			u.relax_activity = ""
			u._work_activity = WorkActivity.THREAT
			if defender:
				u.engage_festival_raider(enemy)
			return
	NPCBrain.run_festival_leisure(GameState, u, delta)


static func run_day_work_routine(u, delta: float) -> void:
	_run_day_work(u, delta)
	# Job 34: a load that just reached the arms plays PickUpBundle where it was gathered, and the villager stands
	# still while cargo is picked up or set down. The routine's own choices (drop-off, next target) go on as usual.
	var carrying: bool = u._carry_amount > 0.0
	if carrying and not u._load_in_arms:
		CarryLoad.begin(u, CarryLoad.PICK_UP, u._carry_type)
	u._load_in_arms = carrying
	if not CarryLoad.handling(u).is_empty():
		u.velocity.x = 0.0
		u.velocity.z = 0.0


static func _run_day_work(u, delta: float) -> void:
	var camp: Vector3 = u._get_home_camp_pos()
	if u.hungry_days >= 2:
		delta *= 0.75
	u._work_activity = WorkActivity.IDLE
	u.relax_activity = ""
	if _run_outpost_duty(u, delta, true, false):
		return

	if u._carry_amount > 0.0:
		var drop_pos: Vector3 = get_nearest_dropoff_pos(u)
		if u.global_position.distance_to(drop_pos) > 3.2:
			u._steer_toward(drop_pos, u.move_speed)
		else:
			GameState.add_resource(u.faction_id, u._carry_type, u._carry_amount)
			CarryLoad.begin(u, CarryLoad.SET_DOWN, u._carry_type)
			u._load_in_arms = false
			u._carry_amount = 0.0
			u._carry_type = ""
			u._target_node = null
		return

	if preload("res://scripts/core/worker_tool_review.gd").try_collect(GameState,u):
		return
	if u.role == GameData.Role.BUILDER_CRAFTER and preload("res://scripts/core/smith_order_review.gd").try_work(GameState,u,delta,WorkActivity.CRAFT):
		return
	if u.role == GameData.Role.BUILDER_CRAFTER and _try_builder_crafter_work(u, delta):
		return
	if u.role == GameData.Role.WARRIOR and GameState.has_building(u.faction_id, "BARRACKS", true):
		run_train_at_barracks(u, delta)
		return
	if u.role == GameData.Role.TRAINEE:
		run_train_at_barracks(u, delta)
		return
	if u.role == GameData.Role.SHAMAN:
		_run_shaman_work(u, camp, delta)
		return
	if u.role == GameData.Role.HUNTER and "--earthroot-husbandry-review" in OS.get_cmdline_user_args() and GameState.has_meta("earthroot_husbandry_review"):
		if GameState.get_meta("earthroot_husbandry_review").try_work(u,delta):return
	if u.role == GameData.Role.HUNTER and "--earthroot-hunt-review" in OS.get_cmdline_user_args():
		var review:Variant=GameState.get_meta("earthroot_hunt_review") if GameState.has_meta("earthroot_hunt_review") else null
		if review!=null and review.try_work(u,delta):return
	if u.role == GameData.Role.HUNTER and _try_hunter_work(u):
		return
	if u.role == GameData.Role.FARMER and _try_crop_work(u, delta):
		return
	if u.role == GameData.Role.FORAGER and not u.is_child and _try_fishing(u, delta):
		return

	_run_gatherer_work(u, camp, delta)


static func _run_outpost_duty(u, delta: float, is_day: bool, is_dusk: bool) -> bool:
	if u._porter_returning:
		if u._porter_cargo.is_empty():
			u._porter_returning = false
		else:
			u._work_activity = WorkActivity.OUTPOST
			var drop_pos: Vector3 = get_nearest_dropoff_pos(u)
			if u.global_position.distance_to(drop_pos) > 3.2:
				u._steer_toward(drop_pos, u.move_speed, true)
			else:
				var delivered := PackedStringArray()
				for k: String in u._porter_cargo:
					var amt := float(u._porter_cargo[k])
					if amt > 0.0:
						GameState.add_resource(u.faction_id, k, amt)
						delivered.append("%.0f %s" % [amt, GameData.resource_label(k)])
				u._porter_cargo.clear()
				u._porter_returning = false
				if u.faction_id == 0 and not delivered.is_empty():
					GameState.push_log("Porter %s delivered %s from outpost." % [u.unit_name, ", ".join(delivered)], "success")
			return true

	var site_id: String = str(u.assigned_outpost_id)
	if site_id.is_empty():
		return false
	var outpost: Node = OutpostRules.get_site_outpost(GameState, site_id)
	if outpost == null or int(outpost.faction_id) != int(u.faction_id):
		u.assigned_outpost_id = ""
		return false

	var outpost_pos: Vector3 = (outpost as Node3D).global_position
	if not is_day:
		u._work_activity = WorkActivity.OUTPOST
		if u.global_position.distance_to(outpost_pos) > 4.0:
			u._steer_toward(outpost_pos, u.move_speed * 0.9, true)
			return true
		u.velocity.x = 0.0
		u.velocity.z = 0.0
		if is_dusk and u._dusk_eaten_today != GameState.day_count:
			u._dusk_eaten_today = GameState.day_count
			if u.hungry_days == 0:
				u.heal(15.0)
				u.modify_morale(12.0)
		elif not is_dusk and u._night_morale_today != GameState.day_count:
			u._night_morale_today = GameState.day_count
			u.modify_morale(6.0)
		return true

	var faction_dict: Dictionary = GameState.factions.get(u.faction_id, {})
	if not outpost.is_constructed:
		u._work_activity = WorkActivity.BUILD
		if u.global_position.distance_to(outpost_pos) > 3.6:
			u._steer_toward(outpost_pos, u.move_speed, true)
		else:
			u.velocity.x = 0.0
			u.velocity.z = 0.0
			u._face_point(outpost_pos)
			u._is_working_this_frame = true
			var build_spd := float(GameData.LINEAGE_DATA[u.lineage]["gather_mult"]) * PerkSystem.get_build_speed_mult(faction_dict)
			outpost.advance_construction(delta * build_spd)
		return true

	u._work_activity = WorkActivity.OUTPOST
	if u._carry_amount > 0.0:
		if u.global_position.distance_to(outpost_pos) > 3.2:
			u._steer_toward(outpost_pos, u.move_speed, true)
		else:
			OutpostRules.add_to_storage(outpost, u._carry_type, u._carry_amount)
			CarryLoad.begin(u, CarryLoad.SET_DOWN, u._carry_type)
			u._load_in_arms = false
			u._carry_amount = 0.0
			u._carry_type = ""
		return true

	if OutpostRules.total_stored(outpost.outpost_storage) >= GameData.OUTPOST_STORAGE_CAPACITY:
		if u.global_position.distance_to(outpost_pos) > 3.6:
			u._steer_toward(outpost_pos, u.move_speed, true)
		else:
			u.velocity.x = 0.0
			u.velocity.z = 0.0
		return true

	var site := OutpostRules.site_by_id(GameState.valley_layout, site_id)
	var res_key := OutpostRules.site_resource(site)
	var dep := OutpostRules.find_outpost_deposit(GameState, res_key)
	var work_pt := outpost_pos + Vector3(2.4, 0.0, 0.0)
	if dep != null and dep.global_position.distance_to(outpost_pos) <= 45.0:
		work_pt = dep.global_position
	if u.global_position.distance_to(work_pt) > 2.8:
		u._steer_toward(work_pt, u.move_speed, true)
	else:
		u.velocity.x = 0.0
		u.velocity.z = 0.0
		u._face_point(work_pt)
		u._is_working_this_frame = true
		var gather_spd := float(GameData.LINEAGE_DATA[u.lineage]["gather_mult"]) * PerkSystem.get_work_speed_mult(faction_dict)
		u._outpost_work_timer += delta * gather_spd
		if u._outpost_work_timer >= GameData.OUTPOST_EXTRACT_INTERVAL:
			u._outpost_work_timer = 0.0
			u._carry_type = res_key
			u._carry_amount = GameData.OUTPOST_EXTRACT_YIELD
	return true


static func _nearest_building(origin: Vector3, buildings: Array) -> Node3D:
	var best: Node3D = null
	var best_d := 999999999.0
	for b in buildings:
		if not is_instance_valid(b):
			continue
		var b3d := b as Node3D
		if b3d == null:
			continue
		var d := origin.distance_squared_to(b3d.global_position)
		if d < best_d:
			best_d = d
			best = b3d
	return best


static func _try_crop_work(u, delta: float) -> bool:
	var field: Node = u._crop_field
	if not is_instance_valid(field) or not field.try_reserve_crop(u):
		if is_instance_valid(field):
			field.release_crop_reservation(u)
		u._crop_field = null
		field = _find_unreserved_crop_field(u)
		if field == null or not field.try_reserve_crop(u):
			return false
		u._nav_revision = -1
	u._crop_wait = Farming.CropWait.NONE
	var point: Vector3 = field.global_position
	if u.global_position.distance_to(point) > Farming.CROP_WORK_RADIUS:
		u._steer_toward(point, u.move_speed, true)
	else:
		u.velocity.x = 0.0
		u.velocity.z = 0.0
		u._is_working_this_frame = true
		u._face_point(point)
		var harvest: float = field.work_crop(u, delta)
		if harvest > 0.0:
			u._carry_type = "food"
			u._carry_amount = harvest
	return true


static func _find_unreserved_crop_field(u) -> Node:
	var field: Node = null
	var origin: Vector3 = u.global_position
	var range_squared := Layout.SCAN_RANGE_BLUEPRINT * Layout.SCAN_RANGE_BLUEPRINT
	var nearest := range_squared
	var wait: int = Farming.CropWait.NO_FIELD
	for building in GameState.get_faction_buildings(u.faction_id, "CROP_FIELD", true):
		var distance: float = origin.distance_squared_to(building.global_position)
		if distance >= range_squared:
			wait = maxi(wait, Farming.CropWait.OUT_OF_RANGE)
		elif not building.crop_needs_work():
			wait = maxi(wait, Farming.CropWait.GROWING)
		elif u._crop_retry_remaining > 0.0 and building == u._crop_blocked_field:
			wait = Farming.CropWait.BLOCKED
		elif building.get_crop_worker() != null:
			wait = maxi(wait, Farming.CropWait.CLAIMED)
		elif distance < nearest:
			nearest = distance
			field = building
	u._crop_wait = wait
	return field


static func _try_fishing(u, delta: float) -> bool:
	if u._fishing_retry_remaining > 0.0:
		u._fishing_retry_remaining = maxf(0.0, u._fishing_retry_remaining - delta)
		return false
	var weir: Node = u._fishing_weir
	if not is_instance_valid(weir) or not weir.try_reserve_fishing(u):
		u._clear_fishing_job()
		weir = _find_open_fishing_weir(u)
		if weir == null or not weir.try_reserve_fishing(u):
			u._fishing_retry_remaining = FISHING_SEARCH_INTERVAL
			return false
		u._target_node = null
		u._work_timer = 0.0
		u._nav_revision = -1

	u._work_activity = WorkActivity.FISH
	var point := GameState.valley_layout.fish_weir_work_point(weir.global_position)
	if u.global_position.distance_to(point) > Layout.FISH_WEIR_WORK_REACH:
		u._steer_toward(point, u.move_speed, true)
	else:
		u.velocity.x = 0.0
		u.velocity.z = 0.0
		u._face_point(weir.global_position)
		u._is_working_this_frame = true
		var faction: Dictionary = GameState.factions.get(u.faction_id, {})
		var speed := float(GameData.LINEAGE_DATA[u.lineage]["gather_mult"]) * PerkSystem.get_work_speed_mult(faction)
		var catch_amount: float = weir.work_fishing(u, delta * speed)
		if catch_amount > 0.0:
			u._carry_type = "food"
			u._carry_amount = _food_gather_yield(u.faction_id, faction, catch_amount)
	return true


static func _find_open_fishing_weir(u) -> Node:
	var nearest: Node
	var best := Layout.SCAN_RANGE_FISH_WEIR * Layout.SCAN_RANGE_FISH_WEIR
	var origin: Vector3 = u.global_position
	for weir in GameState.get_faction_buildings(u.faction_id, "RIVER_FISH_WEIR", true):
		var distance := origin.distance_squared_to(weir.global_position)
		if distance < best and weir.get_fishing_worker() == null:
			best = distance
			nearest = weir
	return nearest


static func _try_builder_crafter_work(u, delta: float) -> bool:
	var faction_dict: Dictionary = GameState.factions.get(u.faction_id, {})
	var bp: Node = find_nearest_blueprint(u)
	if bp != null:
		u._work_activity = WorkActivity.BUILD
		u._active_craft_item = ""
		var bp_pos: Vector3 = (bp as Node3D).global_position
		var is_weir: bool = bp.building_type == "RIVER_FISH_WEIR"
		var work_pos := GameState.valley_layout.fish_weir_work_point(bp_pos) if is_weir else bp_pos
		var work_reach := Layout.FISH_WEIR_WORK_REACH if is_weir else 3.2
		if u.global_position.distance_to(work_pos) > work_reach:
			u._steer_toward(work_pos, u.move_speed, is_weir)
		else:
			u.velocity.x = 0.0
			u.velocity.z = 0.0
			u._face_point(bp_pos)
			u._is_working_this_frame = true
			var build_spd := float(GameData.LINEAGE_DATA[u.lineage]["gather_mult"]) * PerkSystem.get_build_speed_mult(faction_dict)
			bp.advance_construction(delta * build_spd)
		return true

	if GameState.factions.has(u.faction_id) and not GameState.factions[u.faction_id]["craft_queue"].is_empty():
		var origin: Vector3 = (u as Node3D).global_position
		var pit: Node3D = GameState.spatial_index.find_nearest_constructed_building(u.faction_id, "CRAFTING_PIT", origin) \
			if GameState.spatial_index.is_populated() \
			else _nearest_building(origin, GameState.get_faction_buildings(u.faction_id, "CRAFTING_PIT", true))
		if pit == null:
			return false
		u._work_activity = WorkActivity.CRAFT
		var pit_pos: Vector3 = pit.global_position
		if u.global_position.distance_to(pit_pos) > 3.0:
			u._steer_toward(pit_pos, u.move_speed)
		else:
			u.velocity.x = 0.0
			u.velocity.z = 0.0
			u._face_point(pit_pos)
			u._is_working_this_frame = true
			var queue: Array = GameState.factions[u.faction_id]["craft_queue"]
			var current_item: String = str(queue[0])
			if u._active_craft_item != current_item:
				u._active_craft_item = current_item
				u._work_timer = 0.0
			var recipe: Dictionary = GameData.CRAFT_RECIPES.get(current_item, {})
			var craft_time: float = float(recipe.get("craft_time", 3.2))
			u._work_timer += delta * PerkSystem.get_work_speed_mult(faction_dict)
			if u._work_timer >= craft_time:
				u._work_timer = 0.0
				u._active_craft_item = ""
				var item_key: String = str(queue.pop_front())
				GameState.factions[u.faction_id]["stockpile"][item_key] = int(GameState.factions[u.faction_id]["stockpile"].get(item_key, 0)) + 1
				GameState.award_xp(u.faction_id, 1.0, "Equipment crafted")
				if u.faction_id == 0:
					GameState.resources_changed.emit(0)
					GameState.push_log("Crafted 1x %s into Weapon Rack stockpile!" % item_key.capitalize(), "success")
		return true
	if u._active_craft_item != "":
		u._active_craft_item = ""
		u._work_timer = 0.0
	return false


static func _run_shaman_work(u, camp: Vector3, delta: float) -> void:
	var shacks: Array = GameState.get_faction_buildings(u.faction_id, "SHAMAN_SHACK", true)
	if not shacks.is_empty():
		var wounded: Node = find_wounded_ally(u)
		if wounded != null:
			u._work_activity = WorkActivity.RESCUE
			wounded.claim_rescue(u, 1.5)
			var w_pos: Vector3 = (wounded as Node3D).global_position
			if u.global_position.distance_to(w_pos) > 2.6:
				u._steer_toward(w_pos, u.move_speed * 1.1)
			else:
				var shack := _nearest_building(w_pos, shacks)
				if shack != null:
					wounded.send_to_shaman_shack(shack.global_position)
					GameState.push_log("Shaman %s brought wounded %s to the Shaman Shack!" % [u.unit_name, wounded.unit_name], "success")
			return

	var totems: Array = GameState.get_faction_buildings(u.faction_id, "SACRED_TOTEM", true)
	var nearest_totem := _nearest_building((u as Node3D).global_position, totems)
	var pray_pos: Vector3 = nearest_totem.global_position if nearest_totem != null else camp
	u._work_activity = WorkActivity.PRAY
	if u.global_position.distance_to(pray_pos) > 3.5:
		u._steer_toward(pray_pos, u.move_speed)
		return
	u.velocity.x = 0.0
	u.velocity.z = 0.0
	u._face_point(pray_pos)
	u._is_working_this_frame = true
	u._work_timer += delta
	if u._work_timer >= SHAMAN_PRAYER_INTERVAL:
		u._work_timer = 0.0
		if u.is_shaman:
			return
		var faith_gain := 2.5 if not totems.is_empty() else 1.0
		if GameState.has_tenet(u.faction_id, "PEACEFUL_OFFERING"):
			faith_gain *= 1.30
		GameState.add_resource(u.faction_id, "faith", faith_gain)
		u.modify_morale(3.0)


static func _try_hunter_work(u) -> bool:
	var prey: Node = find_nearest_prey(u, 48.0)
	if "--earthroot-hunt-review" in OS.get_cmdline_user_args() and u.has_meta("hunt_review_member"):
		var review:Variant=GameState.get_meta("earthroot_hunt_review") if GameState.has_meta("earthroot_hunt_review") else null
		if review!=null:prey=review.target_for(u)
	if prey == null:
		u.is_crouching = false
		return false
	u._work_activity = WorkActivity.HUNT
	var prey_pos: Vector3 = (prey as Node3D).global_position
	var dist: float = u.global_position.distance_to(prey_pos)
	var stalking: bool = str(prey.get("animal_type")) == "DEER" and dist <= 18.0 and float(prey.get("_flee_timer")) <= 0.0
	u.is_crouching = stalking
	if dist > 11.0:
		u._steer_toward(prey_pos, u.move_speed * (0.62 if stalking else 1.0))
		return true
	u.velocity.x = 0.0
	u.velocity.z = 0.0
	u._face_point(prey_pos)
	if u._attack_cd <= 0.0:
		u._attack_cd = 1.1
		u.play_attack_animation("BOW_SHOT", 0.42)
		var dmg := float(u.ranged_attack_damage) * (1.35 if stalking else 1.0)
		u._fire_arrow_at(prey_pos + Vector3(0.0, 0.7, 0.0), dmg)
	return true


static func _run_gatherer_work(u, camp: Vector3, delta: float) -> void:
	var desired_node_types := ["BERRY_BUSH"]
	var res_out := "food"
	if u.role == GameData.Role.LUMBERJACK:
		desired_node_types = ["TREE"]
		res_out = "wood"
	elif u.role == GameData.Role.STONEKNAPPER:
		desired_node_types = ["FLINT", "STONE"]
		res_out = "stone"

	u._gather_time += delta
	u._gather_search_remaining = maxf(0.0, u._gather_search_remaining - delta)
	var target: Variant = u._target_node
	if typeof(target) != TYPE_NIL and (not is_instance_valid(target) or target.is_queued_for_deletion()
			or target.get_parent() != GameState.resources_container):
		u._target_node = null
		target = null
	if target == null and u._gather_search_remaining <= 0.0:
		for blocked_id in u._gather_blocked_until.keys():
			if u._gather_blocked_until[blocked_id] <= u._gather_time:
				u._gather_blocked_until.erase(blocked_id)
		if u.role == GameData.Role.STONEKNAPPER:
			var prefer_flint := false
			if GameState.factions.has(u.faction_id):
				var res: Dictionary = GameState.factions[u.faction_id]["resources"]
				var stone_amt := float(res.get("stone", 0.0))
				var flint_amt := float(res.get("flint", 0.0))
				if is_equal_approx(flint_amt, stone_amt):
					prefer_flint = (int(u.unit_id) % 2 == 0)
				else:
					prefer_flint = flint_amt < stone_amt
			var primary_type: String = "FLINT" if prefer_flint else "STONE"
			var fallback_type: String = "STONE" if prefer_flint else "FLINT"
			u._target_node = find_nearest_resource_node([primary_type], camp, Layout.SCAN_RANGE_GATHER, u)
			if u._target_node == null:
				u._target_node = find_nearest_resource_node([fallback_type], camp, Layout.SCAN_RANGE_GATHER, u)
		else:
			u._target_node = find_nearest_resource_node(desired_node_types, camp, Layout.SCAN_RANGE_GATHER, u)
		if is_instance_valid(u._target_node):
			u._nav_revision = -1
		else:
			u._gather_search_remaining = 0.75 + (int(u.unit_id) % 7) * 0.04

	if not is_instance_valid(u._target_node):
		u._work_activity = WorkActivity.NO_GATHER_TARGET
		NPCBrain.run_relaxation_routine(GameState, u, delta, false)
		return

	u._work_activity = WorkActivity.GATHER
	var n_pos: Vector3 = (u._target_node as Node3D).global_position
	if u.global_position.distance_to(n_pos) > 2.6:
		if _gather_approach_stalled(u, delta):
			u._gather_blocked_until[u._target_node.get_instance_id()] = u._gather_time + GATHER_BLOCKED_RETRY
			u._target_node = null
			u._work_activity = WorkActivity.NO_GATHER_TARGET
			u.velocity.x = 0.0
			u.velocity.z = 0.0
		else:
			u._steer_toward(n_pos, u.move_speed, true)
		return

	u._gather_progress_remaining = 0.0
	u.velocity.x = 0.0
	u.velocity.z = 0.0
	u._face_point(n_pos)
	u._is_working_this_frame = true
	var faction_dict: Dictionary = GameState.factions.get(u.faction_id, {})
	var gather_spd := float(GameData.LINEAGE_DATA[u.lineage]["gather_mult"]) * PerkSystem.get_work_speed_mult(faction_dict) * NPCBrain.work_speed_multiplier(u) * preload("res://scripts/core/worker_tool_review.gd").speed(GameState,u)
	u._work_timer += delta * gather_spd
	if u._work_timer >= 3.2:
		u._work_timer = 0.0
		var ntype: String = u._target_node.get_meta("node_type", "BERRY_BUSH")
		if ntype == "FLINT":
			res_out = "flint"
		elif ntype == "STONE":
			res_out = "stone"
		var base_yield := 5.0
		if res_out == "food":
			# Wild gathering also supplies cordage. Crops and fishing use separate work paths.
			GameState.add_resource(u.faction_id, "fiber", 1.0)
			base_yield = _food_gather_yield(u.faction_id, faction_dict, base_yield)
		if (res_out == "stone" or res_out == "flint") and Data.patron_of(GameState.factions[u.faction_id]) == GameData.PatronGod.KRAG_UL:
			base_yield *= 1.20
		u._carry_type = res_out
		u._carry_amount = preload("res://scripts/core/worker_tool_review.gd").completed_work(GameState,u,base_yield)
		u._target_node = null
		u._nav_revision = -1


static func _gather_approach_stalled(u, delta: float) -> bool:
	var position: Vector3 = u.global_position
	if u._gather_progress_remaining <= 0.0:
		u._gather_progress_remaining = GATHER_STALL_WINDOW
		u._gather_progress_origin = position
		return false
	u._gather_progress_remaining -= delta
	if u._gather_progress_remaining > 0.0:
		return false
	var travel: Vector3 = position - u._gather_progress_origin
	return travel.x * travel.x + travel.z * travel.z < GATHER_MIN_PROGRESS_SQUARED


static func _food_gather_yield(faction_id: int, faction: Dictionary, base_yield: float) -> float:
	if GameState.has_building(faction_id, "FORAGER_LODGE", true):
		base_yield *= 1.25 * PerkSystem.get_lodge_crop_yield_mult(faction)
	if Data.patron_of(faction) == GameData.PatronGod.GAIA_MAR:
		base_yield *= 1.25
	return base_yield


static func run_riding_duties(rider, delta: float) -> bool:
	var animal: CharacterBody3D = rider._bonded_mount
	if not is_instance_valid(animal) or not GroundRiding.available(rider):
		return false
	var mounted: bool = animal.rider_unit_id == rider.unit_id
	var daylight := GameState.current_phase == GameData.SchedulePhase.DAY_WORK
	var pen: Node3D = GroundRiding.pen_for(animal)
	if not daylight:
		if mounted:
			if pen != null and rider.global_position.distance_to(pen.global_position) > GroundRiding.APPROACH_RANGE:
				rider._steer_toward(pen.global_position, rider.move_speed)
			else:
				GroundRiding.dismount(rider, animal)
			return true
		animal._drill_handler = null
		return false
	if mounted or pen == null or animal.missed_rations >= Farming.MISSED_RATION_LIMIT:
		animal._drill_handler = null
		return false
	var origin: Vector3 = rider.global_position
	var distance := origin.distance_to(animal.global_position)
	if animal.flight != null:
		return _run_roost_drill(rider, animal, pen, distance, delta)
	if rider.riding_drill >= Farming.RIDING_DRILL_TIME:
		if distance > GroundRiding.APPROACH_RANGE:
			rider._steer_toward(animal.global_position, rider.move_speed)
		else:
			GroundRiding.mount(rider, animal)
		return true
	var barracks: Node3D = GameState.spatial_index.find_nearest_constructed_building(rider.faction_id, "BARRACKS", origin)
	if barracks == null:
		animal._drill_handler = null
		return false
	rider._work_activity = WorkActivity.TRAIN
	if animal._drill_handler != rider:
		if distance > GroundRiding.APPROACH_RANGE:
			rider._steer_toward(animal.global_position, rider.move_speed)
			return true
		animal._drill_handler = rider
	var position := barracks.global_position
	if origin.distance_to(position) > 3.4 and distance < 4.2:
		rider._steer_toward(position, minf(rider.move_speed, animal.move_speed * 0.58))
	else:
		rider.velocity.x = 0.0
		rider.velocity.z = 0.0
		if origin.distance_to(position) <= 3.4 and distance <= 4.2:
			var faction: Dictionary = GameState.factions.get(rider.faction_id, {})
			rider._is_working_this_frame = true
			rider.riding_drill = minf(Farming.RIDING_DRILL_TIME, rider.riding_drill + delta * PerkSystem.get_training_xp_mult(faction))
	return true


## Scouts drill beside their bird at the Roost and then wait on foot for a Scout order.
static func _run_roost_drill(rider, animal: CharacterBody3D, roost: Node3D, distance: float, delta: float) -> bool:
	if rider.riding_drill >= Farming.RIDING_DRILL_TIME or Flight.is_airborne(animal) \
			or animal.global_position.distance_to(roost.global_position) > Farming.ROOST_RADIUS + 2.0:
		animal._drill_handler = null
		return false
	rider._work_activity = WorkActivity.TRAIN
	if distance > GroundRiding.APPROACH_RANGE:
		rider._steer_toward(animal.global_position, rider.move_speed)
		return true
	animal._drill_handler = rider
	rider.velocity.x = 0.0
	rider.velocity.z = 0.0
	rider._face_point(animal.global_position)
	rider._is_working_this_frame = true
	rider.riding_drill = minf(Farming.RIDING_DRILL_TIME, rider.riding_drill + delta)
	return true


static func run_train_at_barracks(u, delta: float) -> void:
	var origin: Vector3 = (u as Node3D).global_position
	var nearest_b: Node3D = GameState.spatial_index.find_nearest_constructed_building(u.faction_id, "BARRACKS", origin) \
		if GameState.spatial_index.is_populated() \
		else _nearest_building(origin, GameState.get_faction_buildings(u.faction_id, "BARRACKS", true))
	if nearest_b == null:
		u._work_activity = WorkActivity.NO_BARRACKS
		u._patrol_around(u._get_home_camp_pos(), 7.0, delta)
		return
	u._work_activity = WorkActivity.TRAIN
	var b_pos: Vector3 = nearest_b.global_position
	if u.global_position.distance_to(b_pos) > 3.4:
		u._steer_toward(b_pos, u.move_speed)
		return
	u.velocity.x = 0.0
	u.velocity.z = 0.0
	u._face_point(b_pos)
	u._is_working_this_frame = true
	var faction: Dictionary = GameState.factions.get(u.faction_id, {})
	gain_training_xp(u, delta * PerkSystem.BARRACKS_XP_PER_SECOND * PerkSystem.get_training_xp_mult(faction))


static func gain_training_xp(u, xp_gain: float) -> void:
	if xp_gain <= 0.0 or u.is_leader or u.is_child or u.role not in [GameData.Role.WARRIOR, GameData.Role.TRAINEE]:
		return
	var faction_dict: Dictionary = GameState.factions.get(u.faction_id, {})
	var max_rank: int = PerkSystem.get_training_max_rank(faction_dict)
	var ranged: bool = u.is_ranged_weapon if u.role == GameData.Role.WARRIOR else PerkSystem.trains_ranged(u.warrior_class)
	var rank: int = u.ranged_rank if ranged else u.melee_rank
	if rank >= max_rank:
		return
	u.training_xp += xp_gain
	var original_rank := rank
	while rank < max_rank and u.training_xp >= PerkSystem.training_xp_to_next(rank):
		u.training_xp -= PerkSystem.training_xp_to_next(rank)
		rank += 1
	if rank >= max_rank:
		u.training_xp = 0.0
	if rank == original_rank:
		return
	if ranged:
		u.ranged_rank = rank
	else:
		u.melee_rank = rank
	u.recalculate_stats(false)
	if u.faction_id == 0:
		GameState.push_log("%s reached warrior rank %d." % [u.unit_name, rank], "success")


static func find_wounded_ally(u) -> Node:
	var best: Node = null
	var best_d := Layout.SCAN_RANGE_WOUNDED
	for other in _units_near((u as Node3D).global_position, Layout.SCAN_RANGE_WOUNDED):
		if is_instance_valid(other) and not other.get("is_dead") and other.get("is_wounded") and not other.get("is_healing_in_shack"):
			if int(other.get("original_faction_id")) == u.faction_id:
				var claimer: Variant = other.get("_rescue_shaman")
				if other.get("being_rescued") == true and claimer != null and claimer != u and is_instance_valid(claimer):
					continue
				var d: float = (u as Node3D).global_position.distance_to((other as Node3D).global_position)
				if d < best_d:
					best_d = d
					best = other
	return best


static func get_nearest_dropoff_pos(u) -> Vector3:
	var best_pos: Vector3 = u._get_home_camp_pos()
	var origin: Vector3 = (u as Node3D).global_position
	if GameState.spatial_index.is_populated():
		return GameState.spatial_index.find_nearest_dropoff_pos(u.faction_id, DROPOFF_TYPES, origin, best_pos)
	var best_d: float = origin.distance_to(best_pos)
	for bt: String in DROPOFF_TYPES:
		for b in GameState.get_faction_buildings(u.faction_id, bt, true):
			var bp: Vector3 = (b as Node3D).global_position
			var d: float = origin.distance_to(bp)
			if d < best_d:
				best_d = d
				best_pos = bp
	return best_pos


static func find_nearest_blueprint(u) -> Node:
	var origin: Vector3 = (u as Node3D).global_position
	if GameState.spatial_index.is_populated():
		return GameState.spatial_index.find_nearest_blueprint(u.faction_id, origin, Layout.SCAN_RANGE_BLUEPRINT, Layout.SCAN_RANGE_FISH_WEIR)
	var best: Node = null
	var best_d := Layout.SCAN_RANGE_FISH_WEIR
	for b in GameState.get_faction_buildings(u.faction_id, "", false):
		if not b.get("is_constructed"):
			var d: float = origin.distance_to((b as Node3D).global_position)
			var max_dist := Layout.SCAN_RANGE_FISH_WEIR if b.building_type == "RIVER_FISH_WEIR" else Layout.SCAN_RANGE_BLUEPRINT
			if d < minf(best_d, max_dist):
				best_d = d
				best = b
	return best


static func find_nearest_resource_node(types: Array, around: Vector3, max_dist: float, worker: Node3D = null, npc_only: bool = false) -> Node:
	if GameState.resources_container == null:
		return null
	var best: Node = null
	var best_cost := INF
	var origin := worker.global_position if worker != null else around
	for node in GameState.resources_container.get_children():
		if node.is_queued_for_deletion() or not types.has(node.get_meta("node_type", "")) \
				or (npc_only and node.get_meta("npc_only", false) != true):
			continue
		var point: Vector3 = node.global_position
		var camp_distance := around.distance_to(point)
		if camp_distance >= max_dist:
			continue
		var cost := camp_distance
		if worker != null:
			if worker._gather_blocked_until.has(node.get_instance_id()):
				continue
			cost = origin.distance_to(point) + 0.35 * camp_distance + GATHER_CLAIM_COST * int(node.get_meta(GATHER_CLAIMS, 0))
		if cost < best_cost:
			best_cost = cost
			best = node
	return best


static func find_nearest_prey(u, max_dist: float) -> Node:
	var origin: Vector3 = (u as Node3D).global_position
	var best: Node = null
	var best_d2 := max_dist * max_dist
	for w in _wildlife_near(origin, max_dist):
		if not is_instance_valid(w) or w.is_dead or ArenaRules.is_opponent(w):
			continue
		if "--earthroot-husbandry-review" in OS.get_cmdline_user_args():
			if w.has_meta("review_capture_target"):continue
			if GameState.has_meta("earthroot_husbandry_review") and GameState.get_meta("earthroot_husbandry_review").should_preserve(w):continue
		var at: String = w.animal_type
		if w.owner_faction < 0 and (at == "DEER" or at == "BOAR"):
			var d2: float = origin.distance_squared_to((w as Node3D).global_position)
			if d2 < best_d2:
				best_d2 = d2
				best = w
	return best


static func is_wildlife_hostile_to_faction(w: Node, faction_id: int, unit_ref: Node = null) -> bool:
	if not is_instance_valid(w) or w.get("is_dead") == true or not ArenaRules.allows_attack(unit_ref, w):
		return false
	if w.get("is_aggro") == true:
		return true
	var wt: Variant = w.get("_target_unit")
	if wt != null and is_instance_valid(wt):
		if unit_ref != null and wt == unit_ref:
			return true
		var wt_fid: Variant = wt.get("faction_id")
		if wt_fid != null and int(wt_fid) == faction_id:
			return true
	return false


static func find_hostile_wildlife_near_point(u, point: Vector3, radius: float) -> Node:
	if ArenaRules.is_opponent(u):
		return null
	var best: Node = null
	var best_d := radius
	var u_fid: int = int(u.faction_id)
	for w in _wildlife_near(point, radius):
		if not is_wildlife_hostile_to_faction(w, u_fid, u):
			continue
		var d: float = point.distance_to((w as Node3D).global_position)
		if d < best_d:
			best_d = d
			best = w
	return best


static func find_nearest_hostile_wildlife(u, radius: float) -> Node:
	return find_hostile_wildlife_near_point(u, (u as Node3D).global_position, radius)


static func find_enemy_near_point(u, point: Vector3, radius: float) -> Node:
	var faction: int = u.faction_id
	var candidates: Array = GameState.spatial_index.query_hostile_candidates_in_radius(point, radius, faction) \
		if GameState.spatial_index.is_populated() else _units_near(point, radius)
	if candidates.is_empty():
		return null
	var best: Node = null
	var best_score := 999999.0
	var warrior_class: int = u.warrior_class if u.role == GameData.Role.WARRIOR else -1
	var spear_camp: Vector3 = u._get_home_camp_pos() if warrior_class == GameData.WarriorClass.SPEARMAN else Vector3.ZERO
	var arena_active: bool = GameState.is_arena_bout_active()
	var r2: float = radius * radius
	var hostility := {}
	for other in candidates:
		var other_faction: int = other.faction_id
		if other_faction == faction:
			continue
		if not hostility.has(other_faction):
			hostility[other_faction] = GameState.is_hostile(faction, other_faction)
		var feral_threat: bool = (faction == 0 and other_faction == -1 and str(other.get("feral_state")) == "hostile")
		if not hostility[other_faction] and not feral_threat:
			continue
		if other.is_dead or other.is_wounded or not Flight.may_target(u, other):
			continue
		if arena_active and not ArenaRules.allows_attack(u, other):
			continue
		var o_pos: Vector3 = (other as Node3D).global_position
		var d_sq: float = point.distance_squared_to(o_pos)
		if d_sq > r2:
			continue
		var score := sqrt(d_sq)
		if warrior_class == GameData.WarriorClass.KNIFE_RAIDER:
			if other.role == GameData.Role.WARRIOR and other.warrior_class == GameData.WarriorClass.ARCHER:
				score -= 7.0
			if float(other.hp) / maxf(float(other.max_hp), 1.0) < 0.45:
				score -= 4.0
		elif warrior_class == GameData.WarriorClass.SPEARMAN and o_pos.distance_squared_to(spear_camp) < 256.0:
			score -= 4.0
		if warrior_class >= 0 and not arena_active:
			# Only a threat to the leader can improve this score. Ties keep the first target.
			if score - TacticalCombat.LEADER_THREAT_BONUS >= best_score:
				continue
			score += TacticalCombat.target_pressure(u, other, o_pos, score >= best_score)
		if score < best_score:
			best_score = score
			best = other
	return best


static func find_nearest_enemy_building(u, radius: float) -> Node:
	if ArenaRules.is_in_bout(u):
		return null
	var best: Node = null
	var best_d := radius
	for b in _buildings_near((u as Node3D).global_position, radius):
		if not is_instance_valid(b) or float(b.get("hp")) <= 0.0:
			continue
		if not GameState.is_hostile(u.faction_id, int(b.get("faction_id"))):
			continue
		var d: float = (u as Node3D).global_position.distance_to((b as Node3D).global_position)
		if d < best_d:
			best_d = d
			best = b
	return best


static func _is_valid_self_defense_target(target: Variant) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	if not (target is CharacterBody3D):
		return false
	var target_node: Node = target as Node
	if target_node.get("is_dead") == true or target_node.get("is_wounded") == true or target_node.get("is_destroyed") != null:
		return false
	if target_node.get("airborne") == true and Flight.out_of_reach(target_node):
		return false
	return true


static func respond_to_civilian_threat(u, enemy: Node) -> bool:
	# Civilian self-defense (weak unarmed hand attacks) or fleeing to camp
	var threat: Node = enemy if _is_valid_self_defense_target(enemy) else null
	if u._self_defense_target != null:
		if not _is_valid_self_defense_target(u._self_defense_target) or not ArenaRules.allows_attack(u, u._self_defense_target):
			u._self_defense_target = null
		else:
			var sd_fid: Variant = u._self_defense_target.get("faction_id")
			var sd_hostile_feral: bool = (u.faction_id == 0 and sd_fid != null and int(sd_fid) == -1 and str(u._self_defense_target.get("feral_state")) == "hostile")
			if sd_fid != null and not GameState.is_hostile(u.faction_id, int(sd_fid)) and not sd_hostile_feral:
				u._self_defense_target = null
	if threat == null and u._self_defense_target != null:
		if u.global_position.distance_to((u._self_defense_target as Node3D).global_position) <= 6.5:
			threat = u._self_defense_target
	if threat == null:
		var wildlife_threat: Node = u._find_nearest_hostile_wildlife(7.5)
		if _is_valid_self_defense_target(wildlife_threat):
			threat = wildlife_threat

	if _is_valid_self_defense_target(threat):
		var t_pos := (threat as Node3D).global_position
		var dist_t: float = u.global_position.distance_to(t_pos)
		var shelter: Vector3 = u._get_home_camp_pos()
		if not str(u.assigned_outpost_id).is_empty():
			var outpost: Node = OutpostRules.get_site_outpost(GameState, str(u.assigned_outpost_id))
			if outpost != null:
				shelter = (outpost as Node3D).global_position
		var at_camp: bool = u.global_position.distance_to(shelter) <= 6.0
		var was_hit_by_threat: bool = (u._self_defense_timer > 0.0 and u._self_defense_target == threat)
		if dist_t <= 2.35 or (was_hit_by_threat and dist_t <= 4.2) or (at_camp and dist_t <= 4.5):
			if "--earthroot-safe-capture-review" in OS.get_cmdline_user_args() and GameState.has_meta("earthroot_husbandry_review"):
				GameState.get_meta("earthroot_husbandry_review").cancel_capture_on_threat(u,threat)
			if "--earthroot-civilian-shelter-review" in OS.get_cmdline_user_args() and GameState.has_meta("earthroot_hunt_review"):
				GameState.get_meta("earthroot_hunt_review").shelter_prepared(u,threat,false)
			u._engage_unarmed_self_defense(threat)
			return true
		elif dist_t < 8.5 and not u._porter_returning:
			if "--earthroot-safe-capture-review" in OS.get_cmdline_user_args() and GameState.has_meta("earthroot_husbandry_review"):
				GameState.get_meta("earthroot_husbandry_review").cancel_capture_on_threat(u,threat)
			if "--earthroot-civilian-shelter-review" in OS.get_cmdline_user_args() and GameState.has_meta("earthroot_hunt_review") and GameState.get_meta("earthroot_hunt_review").shelter_prepared(u,threat,true):
				return true
			u._steer_toward(shelter, u.move_speed * 1.1)
			return true
	return false
