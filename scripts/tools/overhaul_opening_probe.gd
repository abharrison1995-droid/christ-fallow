extends RefCounted
## Exercises normal placement and interaction with staged chieftain positions for opening checks.

const FeralRecruitment = preload("res://scripts/core/feral_recruitment.gd")
const PlayerGathering = preload("res://scripts/core/player_gathering.gd")


static func place_and_build(state: Node, kind: String, site: Vector3) -> Node:
	if not state.is_building_unlocked(0, kind):
		return null
	var costs: Dictionary = GameData.BUILDINGS[kind]["costs"]
	if not state.can_afford(0, costs, true):
		_gather_wood(state, float(costs.get("wood", 0.0)))
	if not state.can_afford(0, costs, true):
		return null
	var player: Node = state.player_controller
	var previous: Array = state.get_faction_buildings(0, kind, false)
	player.enter_build_mode(kind)
	for offset: Vector3 in [Vector3.ZERO, Vector3.RIGHT * 5.0, Vector3.LEFT * 5.0, Vector3.BACK * 5.0, Vector3.FORWARD * 5.0]:
		player._blueprint_ghost.global_position = state.ground_for_overhaul(site + offset)
		if player.blueprint_placement_message().is_empty():
			player._try_place_blueprint()
			break
	player.exit_build_mode()
	for building in state.get_faction_buildings(0, kind, false):
		if building in previous:
			continue
		# The Weapon Crafting Station takes [E] first within reach, so stand on a side clear of it.
		for side: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]:
			_place_leader(state, building.global_position + side * 1.8)
			if state.nearby_weapon_bench(state.get_faction_leader(0)) == null:
				break
		for _interaction in range(10):
			if building.is_constructed:
				return building
			_interact(player)
	return null


static func complete_settlement(state: Node) -> bool:
	var home: Vector3 = state.factions[0]["camp_position"]
	var huts: Array = state.get_faction_buildings(0, "SLEEPING_HUT", true)
	for index in range(huts.size(), 2):
		var site := home + Vector3(12.0 if index == 0 else -12.0, 0.0, 8.0)
		if place_and_build(state, "SLEEPING_HUT", site) == null:
			return false
	if not state.has_building(0, "STORAGE_PIT", true):
		if place_and_build(state, "STORAGE_PIT", home + Vector3(12.0, 0.0, -12.0)) == null:
			return false
	for wanderer in state.get_faction_units(-1, true):
		if wanderer.faction_id == -1:
			_place_leader(state, wanderer.global_position + Vector3.RIGHT)
			if FeralRecruitment.can_peaceful_recruit(state):
				FeralRecruitment.offer_food(state, wanderer, 0.0)
			else:
				state.recruit_wanderer(wanderer)
	return state.has_building(0, "CAMPFIRE", true)


static func check_first_day(state: Node, opening: String) -> bool:
	var food: float = state.factions[0]["resources"]["food"]
	var ration: float = state.get_daily_food_cost(0)
	var members: Array = state.get_faction_units(0, true)
	print("%s OPENING DAY %d POPULATION %d FOOD %.1f RATIONS %.1f XP " % [opening, state.day_count, members.size(), food, ration],
		state.factions[0]["xp_by_source"])
	var ready: bool = state.day_count == 1 and members.size() in range(6, 9) and food >= ration \
		and state.is_building_unlocked(0, "CROP_FIELD") and state.has_building(0, "CAMPFIRE", true) \
		and state.get_faction_buildings(0, "SLEEPING_HUT", true).size() >= 2 and state.has_building(0, "STORAGE_PIT", true)
	state.time_of_day = 23.99
	state._process(1.0)
	return ready and state.day_count == 2 and is_equal_approx(float(state.factions[0]["resources"]["food"]), food - ration) \
		and members.all(func(member: Node): return member.hungry_days == 0)


## Seeded trees no longer answer Interact (Job 5), so the Chieftain gathers wood the player's way: loose sticks by
## hand through Interact, then swings at the player tree through GameState.harvest_player_node() until it falls.
static func _gather_wood(state: Node, target: float) -> void:
	var stock: Dictionary = state.factions[0]["resources"]
	var player: Node = state.player_controller
	# Camp pickups are scattered by the campaign seed. Interact at one in reach of the Weapon Crafting Station opens
	# the station instead (by design), so a pickup that yields nothing is skipped for the next one.
	var skipped: Array[String] = []
	for _round in range(24):
		if float(stock["wood"]) >= target:
			return
		var node := _player_wood_node(state, skipped)
		if node == null:
			return
		_place_leader(state, node.global_position + Vector3.BACK * 1.8)
		if PlayerGathering.is_hand_node(node):
			var before := float(stock["wood"])
			_interact(player)
			if float(stock["wood"]) <= before:
				skipped.append(str(node.get_meta("player_node_id")))
			continue
		var tool_id := "UNARMED"
		var combat = player.get("_chieftain_combat")
		if combat != null and combat.weapon is Dictionary:
			tool_id = str(combat.weapon.get("id", "UNARMED"))
		var result: Dictionary = state.harvest_player_node(str(node.get_meta("player_node_id")), state.get_faction_leader(0), tool_id)
		if result.get("ok") != true:
			return
		if result.get("granted") == true:
			player._credit_solo_harvest()


static func _player_wood_node(state: Node, skipped: Array[String] = []) -> Node3D:
	var best: Node3D = null
	for node: Node3D in state.world_node.player_nodes():
		if str(node.get_meta("player_node_id")) in skipped:
			continue
		var data := PlayerGathering.class_data(str(node.get_meta("player_node_class", "")))
		if str(data.get("resource", "")) != "wood" or PlayerGathering.hits_left(state, str(node.get_meta("player_node_id"))) <= 0:
			continue
		if best == null or PlayerGathering.is_hand_node(node) and not PlayerGathering.is_hand_node(best):
			best = node
	return best


static func _place_leader(state: Node, point: Vector3) -> void:
	var leader: Node3D = state.get_faction_leader(0)
	leader.global_position = state.ground_for_overhaul(point)
	state.spatial_index.update_unit(leader)


static func _interact(player: Node) -> void:
	player._harvest_cd = 0.0
	player._try_interact_or_harvest()
