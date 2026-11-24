extends SceneTree
## Rendered regression for campaign options, scouting, map input, and v4 restoration.

const Layout = preload("res://scripts/core/world_layout.gd")
const MapExploration = preload("res://scripts/core/map_exploration.gd")
const SAVE_FIXTURE := "user://map-fog-fixture.json"
const DEFAULT_KEY := "new_campaign_map_fog"

var _game: Node
var _prefs: Node
var _title: Node
var _hud: Node
var _map: Node
var _radar: Control
var _output := ""
var _passes := 0
var _fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_game = root.get_node("GameState")
	_prefs = root.get_node("Preferences")
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if not _check(not scratch.is_empty() and OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/")
		and not FileAccess.file_exists(_game.CAMPAIGN_SAVE_PATH), "Use an isolated empty campaign slot"):
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_output = arg.trim_prefix("--out-dir=")
	if not _output.is_empty() and not _check(_output.is_absolute_path() and DirAccess.make_dir_recursive_absolute(_output) == OK,
		"Use a writable capture directory"):
		quit(1)
		return
	_prefs.set_value("ui_scale", 1.1 if "--large-ui" in OS.get_cmdline_user_args() else 0.9)
	_prefs.set_value("reduced_motion", true)
	seed(17394)
	_title = load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(_title)
	await _frames(3)
	if await _start_fog_campaign():
		await _verify_scouting_and_save()
	_title.queue_free()
	await _frames(2)
	if _fails == 0:
		print("MAP FOG VERIFICATION PASSED (%d checks)" % _passes)
	quit(0 if _fails == 0 else 1)


func _start_fog_campaign() -> bool:
	if not _press(_title, "Start") or not _press(_title, "Settings"):
		return false
	await _frames(2)
	var toggle := _find_button(_title._page, "Fog of War for new campaigns", true)
	if not _check(toggle != null and not toggle.button_pressed, "New campaign fog defaults to Off"):
		return false
	_activate(toggle)
	_check(toggle.button_pressed and _prefs.get_value(DEFAULT_KEY) == true, "Title Settings updates the new-campaign default")
	await _capture("fog-title-settings")
	if not _press(_title._page, "Done"):
		return false
	var config := ConfigFile.new()
	_check(config.load(_prefs.PATH) == OK and config.get_value("interface", DEFAULT_KEY, false) == true, "Done persists the default")
	if not _press(_title, "New Game"):
		return false
	await _frames(2)
	var setup: Control = _title._page
	var setup_toggle: Button = setup._fog_toggle
	_check(setup_toggle.is_visible_in_tree() and setup_toggle.button_pressed, "Awakening inherits the title default")
	_activate(setup_toggle)
	_check(not setup_toggle.button_pressed and _prefs.get_value(DEFAULT_KEY) == true, "Awakening can override the choice for one campaign")
	_activate(setup_toggle)
	await _capture("fog-awakening")
	if not _press(setup, "Awaken in the Valley"):
		return false
	await _frames(8)
	if not _check(_game.game_active and _game.valley_layout.id == Layout.EXPANDED_ID and _game.map_exploration.enabled,
		"Awakening launches the expanded campaign with fog enabled"):
		return false
	_bind_maps()
	_hold_background()
	return true


func _verify_scouting_and_save() -> void:
	var sight: RefCounted = _game.map_exploration
	var leader: Node3D = _game.get_faction_leader(0)
	var home := leader.global_position
	var rival: Vector3 = _game.factions[1]["camp_position"]
	var cave: Vector3 = _game.valley_layout.cave_positions[1]
	var tower_landmark: Vector3 = _game.factions[2]["camp_position"]
	var later_landmark: Vector3 = _game.factions[4]["camp_position"]
	_check(sight.is_visible(home) and not sight.is_explored(rival) and not sight.is_explored(cave),
		"The leader reveals home and distant camps and caves begin unexplored")

	_key(KEY_M)
	await _frames(3)
	var hidden_map := await _capture("fog-world-unexplored")
	var rival_pixel := _pixel(hidden_map, _map._surface, _map.world_to_map(rival))
	var cave_pixel := _pixel(hidden_map, _map._surface, _map.world_to_map(cave))
	_check(_map.visible and _map._fog_key.visible and _dark(rival_pixel) and _dark(cave_pixel),
		"M opens the shrouded World Map and both distant markers are hidden in the rendered frame")
	var waypoint := Vector3(152, 0, 182)
	_click_map(waypoint)
	_check(_map.waypoint is Vector3 and _map.waypoint.distance_to(waypoint) < 0.1, "A click inside the shroud still places a waypoint")
	_click(_map._map_area.get_global_rect().position + _map.world_to_map(home), MOUSE_BUTTON_WHEEL_UP)
	waypoint = home + Vector3(24, 0, 6)
	_click_map(waypoint)
	_check(_map._zoom > 1.0 and _map.waypoint is Vector3 and _map.waypoint.distance_to(waypoint) < 0.1,
		"A revealed waypoint stays accurate after zooming")
	_press(_map, "Reset view")
	_key(KEY_M)
	await _frames(8)
	var hidden_radar := await _capture("fog-radar-unexplored")
	_check(_dark(_pixel(hidden_radar, _radar, _radar.call("_to_map", rival)))
		and _dark(_pixel(hidden_radar, _radar, _radar.call("_to_map", cave))), "Valley Radar also hides the distant markers")
	_click(_radar.get_global_rect().get_center())
	await _frames(3)
	_check(_map.visible, "Clicking the shrouded Valley Radar still opens the World Map")

	_move_scout(leader, rival + Vector3(0, 0, -46))
	await _frames(18)
	_check(sight.is_visible(rival) and sight.is_explored(rival) and not sight.is_explored(cave), "Leader sight reaches a camp beyond a tribesman's range")
	_move_scout(leader, home)
	var scout: Node3D = _game.faction_controllers[0].spawn_colonist(cave + Vector3(-22, 0, 3), GameData.Lineage.CRAG_BORN,
		GameData.Gender.FEMALE, GameData.Role.FORAGER)
	scout.set_physics_process(false)
	var tower: Node = _game.faction_controllers[0].spawn_building("WATCHTOWER", tower_landmark + Vector3(65, 0, 6), 0.0, false)
	await _frames(18)
	_check(sight.is_explored(rival) and not sight.is_visible(rival) and sight.is_visible(cave), "A tribesman scouts the cave and an old camp stays discovered")
	_check(not sight.is_explored(tower_landmark), "An unfinished Watchtower leaves a distant camp hidden")
	tower.advance_construction(tower.build_time)
	await _frames(18)
	_check(sight.is_visible(tower_landmark), "A completed Watchtower reveals a camp beyond walking sight")
	tower.take_damage(tower.hp, 5)
	_move_scout(scout, home + Vector3(22, 0, 0))
	await _frames(18)
	_check(sight.is_explored(tower_landmark) and not sight.is_visible(tower_landmark) and not sight.is_visible(cave),
		"Departing scouts and destroyed towers release live sight and preserve discoveries")
	var scouted_map := await _capture("fog-world-scouted")
	_check(not _dark(_pixel(scouted_map, _map._surface, _map.world_to_map(rival)))
		and not _dark(_pixel(scouted_map, _map._surface, _map.world_to_map(cave))), "Scouted camp and cave markers appear on the rendered map")
	_key(KEY_M)
	await _frames(8)
	var scouted_radar := await _capture("fog-radar-scouted")
	_check(not _dark(_pixel(scouted_radar, _radar, _radar.call("_to_map", rival)))
		and not _dark(_pixel(scouted_radar, _radar, _radar.call("_to_map", cave))), "Valley Radar shows the same discoveries")

	_key(KEY_F9)
	if not _check(FileAccess.file_exists(_game.CAMPAIGN_SAVE_PATH), "F9 writes the fog campaign"):
		return
	var save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_game.CAMPAIGN_SAVE_PATH))
	var snapshot: Dictionary = sight.serialize()
	var stored: Dictionary = save.get("map_exploration", {})
	_check(int(save["version"]) == 5 and stored.get("enabled", false) == true and int(stored.get("sector_count", 0)) == 1444
		and stored.get("explored", "") == snapshot["explored"] and str(stored["explored"]).length() == 244,
		"v5 stores the campaign setting and explored sectors as a 1,444-bit bitset in 244 characters")
	await _verify_pause_toggle(snapshot, later_landmark)

	_key(KEY_M)
	_game.set_map_fog_enabled(true)
	_move_scout(leader, later_landmark)
	await _frames(18)
	_check(sight.is_visible(later_landmark), "Re-enabling fog resumes scouting in the live campaign")
	_key(KEY_F10)
	await _frames(6)
	_hold_background()
	_check(sight.enabled and sight.serialize() == snapshot and not sight.is_explored(later_landmark) and _map.waypoint == null,
		"F10 restores the saved discoveries and leaves a fresh waypoint")
	_verify_save_validation(save)
	await _verify_cold_continue(snapshot, rival, cave)


func _verify_pause_toggle(snapshot: Dictionary, hidden: Vector3) -> void:
	_key(KEY_P)
	await _frames(2)
	if not _press(_hud._overlays._pause_screen, "Settings"):
		return
	await _frames(2)
	var settings: Control = _hud._overlays._settings
	var toggle := _find_button(settings, "World Map Fog of War", true)
	if not _check(toggle != null and toggle.button_pressed, "Pause Settings shows this campaign's enabled mode"):
		return
	_activate(toggle)
	var sight: RefCounted = _game.map_exploration
	_check(not sight.enabled and sight.is_explored(hidden) and sight.serialize()["explored"] == snapshot["explored"]
		and _prefs.get_value(DEFAULT_KEY) == true, "Turning fog off reveals the map and preserves scouting and the title default")
	await _capture("fog-pause-settings")
	_press(settings, "Done")
	await _frames(2)
	_key(KEY_P)
	_key(KEY_M)
	await _frames(6)
	var full_map := await _capture("fog-world-disabled")
	_check(_map.visible and not _map._fog_key.visible and not _dark(_pixel(full_map, _map._surface, _map.world_to_map(hidden))),
		"The unshrouded map displays the full valley")


func _verify_save_validation(save: Dictionary) -> void:
	var good: String = save["map_exploration"]["explored"]
	var padded := Marshalls.base64_to_raw(good)
	padded[padded.size() - 1] |= 0x80
	for invalid in [
		{"enabled": "true", "sector_count": 1444, "explored": good},
		{"enabled": true, "sector_count": 1443, "explored": good},
		{"enabled": true, "sector_count": 1444, "explored": good.substr(0, good.length() - 4)},
		{"enabled": true, "sector_count": 1444, "explored": "!" + good.substr(1)},
		{"enabled": true, "sector_count": 1444, "explored": Marshalls.raw_to_base64(padded)},
		{"enabled": true, "sectors": []},
	]:
		var payload := save.duplicate(true)
		payload["map_exploration"] = invalid
		if _write_fixture(payload):
			_check(_game.read_campaign_save(SAVE_FIXTURE).has("error"), "Reject malformed v5 exploration data %s" % str(invalid).left(90))
	# Version 4 stored sector IDs. They still load into the same explored sectors until O3.
	var flags := MapExploration.unpack_flags(good, 1444)
	var ids: Array[int] = []
	for id in range(flags.size()):
		if flags[id] != 0:
			ids.append(id)
	var v4 := save.duplicate(true)
	v4["version"] = 4
	v4["map_exploration"] = {"enabled": true, "sectors": ids}
	if _write_fixture(v4):
		var read: Dictionary = _game.read_campaign_save(SAVE_FIXTURE)
		_check(read.has("data") and read["data"]["map_exploration"]["explored_flags"] == flags and not ids.is_empty(),
			"A v4 sector list loads into the same %d explored sectors" % ids.size())
	for invalid in [
		{"enabled": "true", "sectors": []},
		{"enabled": true, "sectors": [1444]},
		{"enabled": true, "sectors": [1.5]},
		{"enabled": true, "sectors": [3, 3]},
		{"enabled": true, "sector_count": 1444, "explored": good},
	]:
		v4["map_exploration"] = invalid
		if _write_fixture(v4):
			_check(_game.read_campaign_save(SAVE_FIXTURE).has("error"), "Reject malformed v4 exploration data %s" % str(invalid).left(90))
	var legacy := save.duplicate(true)
	legacy.erase("map_exploration")
	for version in range(1, 6):
		legacy["version"] = version
		if _write_fixture(legacy):
			var result: Dictionary = _game.read_campaign_save(SAVE_FIXTURE)
			_check(not result.has("error") and not result["data"].has("map_exploration"), "v%d saves can omit exploration" % version)


func _verify_cold_continue(snapshot: Dictionary, rival: Vector3, cave: Vector3) -> void:
	_key(KEY_P)
	await _frames(2)
	if not _press(_hud._overlays._pause_screen, "Return to Title"):
		return
	await _frames(2)
	if not _press(_hud._overlays._confirmation, "Return to Title"):
		return
	await _frames(5)
	var sight: RefCounted = _game.map_exploration
	_check(not _game.game_active and sight.serialize().is_empty(), "Return to Title clears live fog state")
	if not _press(_title, "Continue"):
		return
	await _frames(8)
	_check(_game.game_active and sight.enabled and sight.serialize() == snapshot and sight.is_explored(rival)
		and sight.is_explored(cave) and not sight.is_visible(cave), "Continue restores discoveries and derives live sight from restored scouts")
	_check(_game.load_game(SAVE_FIXTURE) and not sight.enabled and sight.is_explored(rival),
		"A legacy v4 save opens unshrouded even with the title default enabled")


func _bind_maps() -> void:
	_hud = _game.hud_controller
	_map = _hud._world_map
	_radar = _hud._minimap_panel.get_child(0).get_child(1) as Control


func _hold_background() -> void:
	_game.player_controller.set_physics_process(false)
	for container in [_game.units_container, _game.wildlife_container]:
		for actor in container.get_children():
			actor.set_physics_process(false)
	for controller in _game.faction_controllers.values():
		controller.set_physics_process(false)


func _move_scout(unit: Node3D, point: Vector3) -> void:
	unit.global_position = point
	_game.spatial_index.update_unit(unit)


func _write_fixture(payload: Dictionary) -> bool:
	var file := FileAccess.open(SAVE_FIXTURE, FileAccess.WRITE)
	if not _check(file != null, "Write an isolated campaign fixture"):
		return false
	file.store_string(JSON.stringify(payload))
	return true


func _find_button(scope: Node, label: String, by_tooltip: bool = false) -> Button:
	for button in scope.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and not button.disabled and (button.tooltip_text if by_tooltip else button.text) == label:
			return button as Button
	return null


func _press(scope: Node, label: String) -> bool:
	var button := _find_button(scope, label)
	if not _check(button != null, "Use %s" % label):
		return false
	_activate(button)
	return true


func _activate(button: Button) -> void:
	button.grab_focus()
	_key(KEY_ENTER)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)


func _click_map(point: Vector3) -> void:
	_click(_map._map_area.get_global_rect().position + _map.world_to_map(point))


func _click(point: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.position = point
		event.global_position = point
		event.pressed = pressed
		root.push_input(event, true)


func _frames(count: int) -> void:
	for frame in range(count):
		await process_frame


func _capture(name: String) -> Image:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	if not _output.is_empty():
		_check(picture.save_png(_output.path_join(name + ".png")) == OK, "Capture " + name)
	return picture


func _pixel(image: Image, control: Control, point: Vector2) -> Color:
	var pixel := Vector2i(root.get_final_transform() * (control.get_global_transform_with_canvas() * point))
	return image.get_pixelv(pixel.clamp(Vector2i.ZERO, image.get_size() - Vector2i.ONE))


func _dark(color: Color) -> bool:
	return color.r + color.g + color.b < 0.30


func _check(condition: bool, message: String) -> bool:
	if condition:
		_passes += 1
		print("PASS ", message)
	else:
		_fails += 1
		push_error("FAIL " + message)
	return condition
