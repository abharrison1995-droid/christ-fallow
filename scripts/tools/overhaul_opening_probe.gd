extends RefCounted
## Exercises normal placement and interaction with staged chieftain positions for opening checks.

const FeralRecruitment = preload("res://scripts/core/feral_recruitment.gd")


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
		_place_leader(state, building.global_position + Vector3.BACK * 1.8)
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


static func _gather_wood(state: Node, target: float) -> void:
	var stock: Dictionary = state.factions[0]["resources"]
	var home: Vector3 = state.factions[0]["camp_position"]
	var trees: Array = state.resources_container.get_children().filter(func(node: Node3D):
		return node.get_meta("node_type", "") == "TREE" and node.global_position.distance_to(home) < 140.0)
	trees.sort_custom(func(a: Node3D, b: Node3D):
		return a.global_position.distance_squared_to(home) < b.global_position.distance_squared_to(home))
	for tree in trees:
		_place_leader(state, tree.global_position + Vector3.RIGHT * 0.4)
		for _interaction in range(8):
			if float(stock["wood"]) >= target:
				return
			_interact(state.player_controller)


static func _place_leader(state: Node, point: Vector3) -> void:
	var leader: Node3D = state.get_faction_leader(0)
	leader.global_position = state.ground_for_overhaul(point)
	state.spatial_index.update_unit(leader)


static func _interact(player: Node) -> void:
	player._harvest_cd = 0.0
	player._try_interact_or_harvest()
