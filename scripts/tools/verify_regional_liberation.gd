extends "res://scripts/tools/verify_first_liberation.gd"
## Runs the real story first. Teleports, forced hits and synthetic trial finishes
## exercise the campaign gates without claiming a full manual regional clear.

func _cold_continue(where: String) -> bool:
	if where not in ["after founding", "after liberation"]:
		return await super._cold_continue(where)
	var room: Node = state.opening_cavern()
	var lessons: Array = room.story.lessons.duplicate()
	if where == "after liberation":
		_check(get_nodes_in_group("combat_popups").all(func(popup): return not popup.visible), "Last-hit labels hidden during survivor speech")
	var site: Vector3 = state.shrines.camp.point
	_check_road(room, site, "before " + where)
	var ids := ["kou_ugh", "barrius_of_ugh"]
	if not _check([room.story.companion.get_meta("party_id", ""), room.follower_unit().get_meta("party_id", "")] == ids, "Both story IDs before Continue " + where):
		return false
	if not await super._cold_continue(where):
		return false
	room = state.opening_cavern()
	_check_road(room, site, "restored " + where)
	if not _check(is_instance_valid(room.story.companion) and is_instance_valid(room.follower_unit()), "Both followers present " + where):
		return false
	_check([room.story.companion.get_meta("party_id", ""), room.follower_unit().get_meta("party_id", "")] == ids, "Both story IDs restored " + where)
	_check(not state.can_assign_player_role(room.story.companion) and not state.can_assign_player_role(room.follower_unit()), "Neither follower reassignable " + where)
	return _check(room.story.lessons == lessons and state.hud_controller.dialogue() == null, "No lesson replay " + where)


func _check_road(room: Node, site: Vector3, where: String) -> void:
	var path: PackedVector3Array = state.shrines.camp.road
	if not _check(path.size() > 8 and path[0].distance_to(room._emerge_position()) < 1.0 and path[-1].distance_to(site) < 0.2, "Trail joins exit to saved camp " + where):
		return
	var skin: Node = room._exterior.get_node_or_null("Footpath")
	_check(skin is MeshInstance3D and skin.find_children("*", "CollisionObject3D", true, false).is_empty(), "Trail is visible and nonblocking " + where)
	var length := 0.0
	for i in range(1, path.size()):
		length += ((path[i] - path[i-1]) * Vector3(1,0,1)).length()
	print("Trail ", where, " metres ", length, " from ", path[0], " to ", path[-1])


func _verify_founding(button: bool) -> void:
	await super._verify_founding(button)
	if failures != 0:
		return
	var rules = state.shrines
	var route = rules.regions
	var hut: Node = state.world_node.cave_expedition
	print("ROUTE ", route.order, " OBJECTIVES ", route.objectives, " FRONTS ", rules.infestation.fronts)
	if not _check(route.area.size() == rules.sites.size() + 3 and route.area.has(hut.PILOT_SITE_ID), "Only actual shrine records, Waking Hollow, camp and playable cave"):
		return
	_check(route.done(state, route.CAMP) and route.done(state, route.OPENING), "Opening and first camp both secured")
	var chief: Node3D = state.get_faction_leader(0)
	var locked := ""
	for site in rules.sites:
		if route.locked(site):
			locked = site
			break
	if not _check(not locked.is_empty(), "Future shrine exists"):
		return
	var at: Vector3 = state.world_node.shrine_interact_position(locked)
	await _stand(chief, at)
	_check(rules.nearby_armed(state, chief) == locked and not rules.start(state, locked, chief), "Future encounter refused at real interaction range")
	_press(preferences.get_keybind("interact"))
	await _steps(5)
	_check(state.hud_controller._overlays._confirmation == null and rules.active.is_empty() and log_lines.has(route.refusal()), "Interact explains regional gate without activation")
	_check(route.locked(hut.PILOT_SITE_ID) and not hut.can_enter(chief, state.player_controller), "Hollow Jaw waits for its region")
	for id in rules.infestation.fronts:
		if route.locked(id):
			var n: int = rules.infestation.fronts[id]
			rules.infestation.conquer(state, id)
			rules.infestation.midnight(state)
			_check(rules.infestation.fronts[id] == n, "Locked demon neither auto-clears nor increases pressure")
	var key: Key = preferences.get_keybind("world_map")
	_press(key)
	await _steps(10)
	var map = state.hud_controller._world_map
	var destination: Vector3 = route.waypoint(state, route.track_id(state))
	_check(map.visible and map._regions.is_visible_in_tree() and map._regions.text.contains(route.names[route.current()]) and map._regions.text.contains("Locked"), "Map shows influence and next lock")
	_click_button(map._track)
	await _steps(4)
	var target: String = route.track_id(state)
	var anchor: Vector3 = hut.safe_exterior_arrival() if target == route.cave_id else state.world_node.shrine_interact_position(target)
	print("WAYPOINT button ", map.waypoint, " shrine ", anchor, " ground ", destination)
	_check(map.waypoint.distance_to(destination) < 0.1 and (map.waypoint - anchor).slide(Vector3.UP).length() < 0.1, "Track objective button")
	map.set_waypoint(at)
	_press(KEY_T)
	await _steps(4)
	print("WAYPOINT key ", map.waypoint)
	_check(map.waypoint.distance_to(destination) < 0.1 and (map.waypoint - anchor).slide(Vector3.UP).length() < 0.1, "T tracks the same accessible objective")
	_press(KEY_ESCAPE)
	await _steps(6)
	var checkpoint: String = route.current()
	if not _check(state.save_game() and await _cold_continue("before regional progress"), "Cold regional checkpoint"):
		return
	route = rules.regions
	_check(route.current() == checkpoint and route.locked(locked), "Load preserves locked state")
	var total: int = route.order.size()
	for index in total:
		if route.current().is_empty():
			break
		var here: String = route.current()
		var left: Array = route.remaining(state)
		if button:
			left.reverse()
		for id in left:
			chief = state.get_faction_leader(0)
			var needed: int = route.remaining(state).size()
			_check(not route.locked(id) and not route.done(state, id), "Required once: " + id)
			if id == route.cave_id:
				hut = state.world_node.cave_expedition
				var entry: Vector3 = hut.safe_exterior_arrival()
				await _stand(chief, entry)
				_check(hut.can_enter(chief, state.player_controller), "Unlocked cave accepts equipped player")
				hut.initialized = true
				hut._claim_shrine(chief)
				_check(not route.done(state, id), "Offering cannot bypass guardian")
				hut.on_wildlife_defeated(hut.SHRINE_BOSS_ID)
				_check(not route.done(state, id), "Guardian alone cannot bypass offering")
				hut._claim_shrine(chief)
				var saved_xp: float = PerkSystem.get_xp(state.factions[0])
				hut._claim_shrine(chief)
				_check(PerkSystem.get_xp(state.factions[0]) == saved_xp, "Repeated offering awards no XP")
			else:
				var spot: Vector3 = state.world_node.shrine_interact_position(id)
				state.world_node._terrain.prepare_spawn_floor(spot)
				await _stand(chief, spot)
				_press(preferences.get_keybind("interact"))
				await _steps(4)
				var activate := _button_in(state.hud_controller, "Activate Shrine")
				if not _check(activate != null, "Available shrine via Interact: " + id):
					return
				_click_button(activate)
				await _steps(3)
				if not _check(rules.active.get("id") == id, "Activation confirmed: " + id):
					return
				if rules.infestation.threatened(id):
					rules.active.enemies[1].take_damage(10000.0, chief, 0)
					await _steps(2)
					_check(not route.done(state, id), "Worshipper alone cannot free possessed villager")
					rules.active.enemies[0].take_damage(10000.0, chief, 0)
					await _steps(5)
				else:
					rules._finish(state, true)
			_check(route.done(state, id), "Site secured: " + id)
			_check((route.current() == here) == (needed > 1), "Advance only on the last outstanding requirement")
			var history: int = state.world_history.entries.size()
			var xp: float = PerkSystem.get_xp(state.factions[0])
			rules._finish(state, true)
			route.advance(state)
			_check(state.world_history.entries.size() == history and PerkSystem.get_xp(state.factions[0]) == xp, "No repeat unlock or reward")
			if (index == 0 and needed == 1) or (here == route.area[route.cave_id] and (needed == 2 or needed == 1)):
				var expected: String = route.current()
				if not _check(state.save_game(), "Save on unlock boundary"):
					return
				_press(KEY_F10)
				await _steps(40)
				route = rules.regions
				_check(route.current() == expected and route.done(state, id), "F10 retains progress on boundary")
	_check(route.cursor == total and route.current().is_empty() and not route.locked(locked), "All populated regions secured in sequence")
	var reports: int = _reports()
	_check(reports == total, "One Chronicle liberation per region")
	if state.save_game() and await _cold_continue("after regional clearance"):
		_check(rules.regions.cursor == total and _reports() == reports and rules.regions.overview(state).contains("cleared"), "Final cold Continue keeps clear state without replay")
	else:
		_check(false, "Final cold Continue")


func _reports() -> int:
	return state.world_history.entries.filter(func(row): return str(row.summary).contains(" is free.")).size()
