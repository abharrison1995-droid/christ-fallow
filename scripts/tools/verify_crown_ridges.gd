extends SceneTree
## Live Crown Ridges geography, portal routes, map input and v5 restoration.

const Layout = preload("res://scripts/core/world_layout.gd")
const TravelTime = preload("res://scripts/tools/travel_time.gd")
const SAVE := "user://crown-ridges-probe.json"

var _state: Node
var _main: Node
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if not _check(not scratch.is_empty() and OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"),
			"Use isolated APPDATA and CHRIST_FALLOW_QA_APPDATA"):
		quit(1)
		return
	_state = root.get_node("GameState")
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	seed(17394)
	if _check(_state.start_new_campaign("Enoch", "Crown Ridges Probe", GameData.Lineage.CRAG_BORN), "New Game starts"):
		_verify_geography()
		await _verify_routes()
		await _verify_map()
		await _verify_embercrest()
		_verify_layout_saves()
	_state.end_campaign()
	root.remove_child(_main)
	_main.queue_free()
	await process_frame
	if _failures == 0:
		print("CROWN RIDGES CAMPAIGN VERIFICATION PASSED")
	quit(0 if _failures == 0 else 1)


func _verify_geography() -> void:
	var layout: Layout = _state.valley_layout
	var terrain: Node = _state.world_node.get_node_or_null("Terrain/Chunks")
	_check(layout.id == Layout.DEFAULT_ID and layout.ground_size == Vector2(6000, 6000)
		and terrain != null and _state.get_overhaul_navigation() != null, "New Game mounts the 6 km heightfield and portal navigator")
	_check(_state.map_exploration.enabled and _state.map_exploration.explored_flags().size() == 90000,
		"Default campaign reveals sight on the 300 by 300 exploration grid")
	_check(_state.world_node.get_node("Terrain/Landmarks").get_child_count() == layout.river_crossings().size() * 2 + 1,
		"Every ford has two Antler Beacons and the Cache has a world model")
	for colony in layout.source.colonies:
		var id: int = colony["faction"]
		var camp: Vector3 = _state.factions[id]["camp_position"]
		var lead: Node3D = _state.get_faction_leader(id)
		var found_site: Vector2 = colony["at"]
		_check(layout.at(found_site).is_equal_approx(camp) and lead.global_position.distance_to(camp) < 4.0
			and lead.global_position.is_equal_approx(layout.heightfield.ground(lead.global_position)),
			"%s spawns at its authored, grounded site" % colony["name"])
		var supplies := {}
		for resource in _state.resources_container.get_children():
			if camp.distance_to(resource.global_position) <= 42.0:
				supplies[resource.get_meta("node_type")] = true
		_check(supplies.has_all(["TREE", "STONE", "FLINT", "BERRY_BUSH"]), "%s has local gathering supplies" % colony["name"])
	var home := layout.camp_position(0)
	for wanderer: Node3D in _state.get_faction_units(-1):
		var point := Vector2(wanderer.global_position.x, wanderer.global_position.z)
		_check(layout.source.awakening_area.has_point(point) and wanderer.global_position.distance_to(home) < 10.0,
			"Wanderer %d starts inside Awakening Valley" % wanderer.unit_id)
	_check(_state.bandit_grace_remaining == _state.BANDIT_GRACE_DURATION, "The Peace Buffer begins at its full duration")


func _verify_routes() -> void:
	var nav: RefCounted = _state.valley_nav
	var layout: Layout = _state.valley_layout
	for ford in layout.river_crossings():
		var center: Vector3 = ford["pos"]
		var across := layout.river_frame(center).basis.x
		var west := nav.ground(center - across * 41.0) as Vector3
		var east := nav.ground(center + across * 41.0) as Vector3
		var route := await TravelTime.path_reply(self, nav, west, east)
		var path: PackedVector3Array = route["path"]
		_check(not path.is_empty() and path[-1].distance_to(east) < 4.0 and nav.can_traverse(west, center)
			and nav.can_traverse(center, east), "%s connects its two dry approaches" % ford["id"])
	for id in range(1, 5):
		var from := layout.camp_position(0)
		var goal := layout.camp_position(id)
		var route := await TravelTime.path_reply(self, nav, from, goal)
		var path: PackedVector3Array = route["path"]
		_check(not path.is_empty() and path[-1].distance_to(goal) < 7.0,
			"Live navigation reaches colony %d from the Awakening Camp" % id)


func _verify_map() -> void:
	var hud: Node = _state.hud_controller
	var event := InputEventKey.new()
	event.keycode = KEY_M
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	await process_frame
	var map: Control = hud._world_map
	if not _check(map.visible and hud.blocks_world_input(), "M opens the full-screen map and blocks world input"):
		return
	var location: Vector3 = _state.ground_for_overhaul(_state.valley_layout.camp_position(0) + Vector3(210, 0, -120))
	var rect: Rect2 = map._map_area.get_global_rect()
	var initial: Vector2 = map.world_to_map(location)
	_check(map.map_to_world(initial).is_equal_approx(location), "Default map projection round-trips world coordinates")
	var zoom := InputEventMouseButton.new()
	zoom.button_index = MOUSE_BUTTON_WHEEL_UP
	zoom.pressed = true
	zoom.position = rect.position + initial
	root.push_input(zoom, true)
	_check(map._zoom > 1.0 and map.world_to_map(location).is_equal_approx(initial), "Wheel zoom keeps the world point under the cursor")
	var grab := InputEventMouseButton.new()
	grab.button_index = MOUSE_BUTTON_RIGHT
	grab.position = rect.position + initial
	grab.pressed = true
	root.push_input(grab, true)
	var drag := InputEventMouseMotion.new()
	drag.position = grab.position + Vector2(24, 18)
	drag.relative = Vector2(24, 18)
	drag.button_mask = MOUSE_BUTTON_MASK_RIGHT
	root.push_input(drag, true)
	grab = grab.duplicate()
	grab.pressed = false
	grab.position = drag.position
	root.push_input(grab, true)
	var projected: Vector2 = map.world_to_map(location)
	_check(not projected.is_equal_approx(initial) and map.map_to_world(projected).is_equal_approx(location),
		"Dragging changes projection and preserves world coordinate parity")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = rect.position + projected
	root.push_input(click, true)
	var marker: Variant = hud.get_world_waypoint()
	_check(marker is Vector3 and marker.is_equal_approx(location), "Click places a waypoint at the projected world point")



func _verify_layout_saves() -> void:
	var layout: Layout = _state.valley_layout
	var terrain: Node = _state.world_node.get_node("Terrain/Chunks")
	var nav: RefCounted = _state.valley_nav
	var cache_position: Vector3 = layout.obsidian_cache_position
	var nests: Array = _state.wildlife_container.get_children().filter(func(animal): return animal.animal_type == "EMBERCREST_RAPTOR")
	if _check(nests.size() == 1, "The blockout has one Embercrest at its authored lair"):
		var lair := layout.at(layout.source.item_by_id(layout.source.landmarks, "embercrests_lair")["at"])
		_check(nests[0].home_pos.distance_to(lair) < 18.0, "Embercrest's roaming range begins at the lair")
		nests[0].hp = 117.0
	if not _check(_state.save_game(SAVE), "The campaign writes Crown Ridges to v5"):
		return
	var save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	_check(int(save["version"]) == 5 and save["valley_layout_id"] == layout.id, "The save names the authored layout")
	var loaded: bool = _state.load_game(SAVE)
	_check(loaded and _state.world_node.get_node("Terrain/Chunks") == terrain and _state.valley_nav == nav,
		"Warm reload reuses the static terrain and portal graph")
	_check(_state.valley_layout.obsidian_cache_position == cache_position and _state.hud_controller.get_world_waypoint() == null,
		"Reload preserves landmarks and clears the prior waypoint")
	var caves: Array[Vector3] = []
	for resource in _state.resources_container.get_children():
		if resource.get_meta("node_type") == "CAVEMAN_CAVE":
			caves.append(resource.global_position)
	_check(caves == layout.cave_positions, "The authored cave sites survive reload at the same ground heights")
	var restored: Array = _state.wildlife_container.get_children().filter(func(animal): return animal.animal_type == "EMBERCREST_RAPTOR")
	_check(restored.size() == 1 and is_equal_approx(restored[0].hp, 117.0), "The saved Embercrest restores its remaining HP")
	DirAccess.remove_absolute(SAVE)


func _verify_embercrest() -> void:
	var nests: Array = _state.wildlife_container.get_children().filter(func(animal): return animal.animal_type == "EMBERCREST_RAPTOR")
	if nests.is_empty():
		return
	_state.hud_controller._world_map.close()
	var raptor: Node3D = nests[0]
	var leader: Node3D = _state.get_faction_leader(0)
	var home := leader.global_position
	var health: float = leader.hp
	leader.global_position = _state.ground_for_overhaul(raptor.global_position + Vector3.FORWARD * 1.55)
	_state.world_node.get_node("Terrain/Chunks").prepare_spawn_floor(leader.global_position)
	_state.spatial_index.update_unit(leader)
	raptor._prey_scan_cd = 0.0
	for tick in range(5):
		await physics_frame
	_check(raptor._bite_player != null and raptor._bite_player.current_animation == &"Pounce"
		and raptor._bite_remaining > 0.0 and is_equal_approx(leader.hp, health), "Embercrest telegraphs its pounce")
	for tick in range(32):
		await physics_frame
	_check(leader.hp < health, "Embercrest damages a target that stays in reach")
	leader.global_position = home
	leader.hp = health
	_state.spatial_index.update_unit(leader)


func _check(condition: bool, label: String) -> bool:
	if not condition:
		_failures += 1
		push_error(label)
	else:
		print("PASS ", label)
	return condition
