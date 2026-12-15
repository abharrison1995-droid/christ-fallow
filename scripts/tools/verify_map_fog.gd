extends SceneTree
## Rendered M25 acceptance verifier for World Map routes, 3-state fog, alerts, Radar, and v5 saves.

const Layout = preload("res://scripts/core/world_layout.gd")
const MapExploration = preload("res://scripts/core/map_exploration.gd")
const MapRoutePlanner = preload("res://scripts/core/map_route_planner.gd")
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
	_check(_prefs.get_value("map_legend_collapsed") == false and is_equal_approx(float(_prefs.get_value("radar_range_m")), 150.0),
		"Legend starts expanded and Radar defaults to 150 m")
	_prefs.set_value("ui_scale", 1.1 if "--large-ui" in OS.get_cmdline_user_args() else 0.9)
	_prefs.set_value("reduced_motion", false)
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
	if not _check(toggle != null and toggle.button_pressed, "New campaign fog defaults to On"):
		return false
	_activate(toggle)
	_check(not toggle.button_pressed and _prefs.get_value(DEFAULT_KEY) == false, "Title Settings updates the new-campaign default")
	_activate(toggle)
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
	var deadline := Time.get_ticks_msec() + 120000
	while _title._launching and Time.get_ticks_msec() < deadline:
		await process_frame
	await _frames(8)
	if not _check(_game.game_active and _game.valley_layout.id == Layout.DEFAULT_ID and _game.map_exploration.enabled,
		"Awakening launches Crown Ridges with fog enabled"):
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

	# --- Map opening, M16 recentre, M19 legend, M18 keyboard & M10 zoom bands ---
	_key(KEY_M)
	await _frames(3)
	var hidden_map := await _capture("fog-world-unexplored")
	var rival_pixel := _pixel(hidden_map, _map._surface, _map.world_to_map(rival))
	var cave_pixel := _pixel(hidden_map, _map._surface, _map.world_to_map(cave))
	_check(_map.visible and _map._fog_key.visible and _map.get_zoom_band() == "VALLEY"
		and _dark(rival_pixel) and _dark(cave_pixel),
		"M opens the shrouded Valley map and distant markers are hidden in the rendered frame")
	_check(_map.world_to_map(home).distance_to(_map._map_area.size * 0.5) < 42.0,
		"World Map opens centred on the chieftain")

	# M19 collapsible legend persisted in Preferences
	_check(_map._legend_panel.visible and _prefs.get_value("map_legend_collapsed") == false,
		"Footer legend starts expanded")
	_click(_map._legend_toggle.get_global_rect().get_center())
	await _frames(2)
	_check(not _map._legend_panel.visible and _prefs.get_value("map_legend_collapsed") == true,
		"Collapsing the legend updates Preferences")
	_key(KEY_M)
	await _frames(2)
	_key(KEY_M)
	await _frames(2)
	_check(not _map._legend_panel.visible, "Legend collapsed state persists across map reopen")
	_click(_map._legend_toggle.get_global_rect().get_center())
	await _frames(2)
	_check(_map._legend_panel.visible and _prefs.get_value("map_legend_collapsed") == false,
		"Expanding the legend restores visibility and Preferences")

	# Waypoint placement in shroud + zoom + Backspace + Space + WASD/arrows + 1-6
	var waypoint := _ground(home + Vector3(380, 0, 320))
	_click_map(waypoint)
	_check(_map.waypoint is Vector3 and _map.waypoint.distance_to(waypoint) < 0.1,
		"A click inside the shroud still places a waypoint")
	_key(KEY_BACKSPACE)
	await _frames(2)
	_check(_map.waypoint == null, "Backspace clears the active waypoint")

	var zoom_guard := 0
	while _map.get_zoom_band() != "DISTRICT" and zoom_guard < 10:
		_key(KEY_E)
		zoom_guard += 1
	await _frames(2)
	var district_zoom: float = _map._zoom
	_check(_map.get_zoom_band() == "DISTRICT", "E zooms into the District zoom band")
	var pan_before: Vector2 = _map._pan
	_key(KEY_D)
	_key(KEY_S)
	await _frames(2)
	_check(_map._pan.distance_to(pan_before) > 1.0, "WASD pans the open World Map")
	_key(KEY_SPACE)
	await _frames(2)
	_check(_map.world_to_map(home).distance_to(_map._map_area.size * 0.5) < 42.0,
		"Space recentres the map on the chieftain")

	_key(KEY_4)
	await _frames(1)
	_check(_game.combat_command_system.selected_warrior_class == GameData.WarriorClass.ARCHER,
		"Pressing 4 with the map open selects the Archer squad")
	_key(KEY_1)

	while _map.get_zoom_band() != "CLOSE" and zoom_guard < 24:
		_key(KEY_EQUAL)
		zoom_guard += 1
	await _frames(2)
	_check(_map.get_zoom_band() == "CLOSE", "+ zooms into the Close zoom band")
	_key(KEY_Q)
	_key(KEY_MINUS)
	await _frames(2)
	_check(_map._zoom < 20.0, "Q and - zoom out on the World Map")

	var expected_ctrl_font: int = maxi(11, roundi(14.0 * float(_prefs.get_value("ui_scale"))))
	_check(_map._controls.get_theme_font_size("font_size") == expected_ctrl_font,
		"World Map text size scales with ui_scale (%.1f)" % float(_prefs.get_value("ui_scale")))

	_map._reset_view()
	_key(KEY_E)
	_key(KEY_E)
	_key(KEY_E)
	_key(KEY_E)
	await _frames(2)
	var saved_zoom: float = _map._zoom
	_key(KEY_M)
	await _frames(2)
	_key(KEY_M)
	await _frames(3)
	_check(is_equal_approx(_map._zoom, saved_zoom) and _map.world_to_map(home).distance_to(_map._map_area.size * 0.5) < 42.0,
		"Reopening World Map centres on chieftain at the last-used zoom")
	_map._reset_view()
	_key(KEY_M)
	await _frames(6)

	# --- Radar unexplored, 80/150m toggle, and Radar click ---
	var radar_vantage := rival + Vector3(54, 0, 54)
	_move_scout(leader, radar_vantage)
	_radar.queue_redraw()
	await _frames(4)
	var hidden_radar := await _capture("fog-radar-unexplored")
	_check(not sight.is_explored(rival) and _dark(_pixel(hidden_radar, _radar, _radar.call("_to_map", rival))),
		"The local radar hides an undiscovered camp")
	_check(_hud._radar_range_btn.text == "150 m" and is_equal_approx(_radar.get_radar_range_m(), 150.0),
		"Radar range button starts at 150 m")
	_click(_hud._radar_range_btn.get_global_rect().get_center())
	await _frames(3)
	_check(_hud._radar_range_btn.text == "80 m" and is_equal_approx(_radar.get_radar_range_m(), 80.0)
		and is_equal_approx(float(_prefs.get_value("radar_range_m")), 80.0) and not _map.visible,
		"Radar frame toggle switches to 80 m in Preferences without opening the World Map")
	_click(_hud._radar_range_btn.get_global_rect().get_center())
	await _frames(3)
	_check(_hud._radar_range_btn.text == "150 m" and is_equal_approx(_radar.get_radar_range_m(), 150.0),
		"Radar frame toggle switches back to 150 m")
	_click(_radar.get_global_rect().get_center())
	await _frames(3)
	_check(_map.visible, "Clicking the shrouded Valley Radar still opens the World Map")
	_key(KEY_ESCAPE)
	await _frames(2)
	_check(not _map.visible, "Esc closes the World Map")

	# --- Task 2: Scouting, 3-state fog, last-known rival camp records, and hover -> Diplomacy ---
	_move_scout(leader, rival + Vector3(0, 0, -46))
	await _frames(18)
	_check(sight.is_visible(rival) and sight.is_explored(rival) and not sight.is_explored(cave),
		"Leader sight reaches a camp beyond a tribesman's range")
	var lkc1: Dictionary = sight.get_last_known_camp(1)
	_check(not lkc1.is_empty() and int(lkc1.get("day", 0)) == _game.day_count
		and lkc1.get("structures") is Array and not (lkc1.get("structures") as Array).is_empty()
		and str(lkc1.get("strength_band", "")) in ["Small", "Medium", "Large"],
		"Sighted rival camp records day, structures, and strength band")

	_move_scout(leader, home)
	var scout: Node3D = _game.faction_controllers[0].spawn_colonist(cave + Vector3(-22, 0, 3), GameData.Lineage.CRAG_BORN,
		GameData.Gender.FEMALE, GameData.Role.FORAGER)
	scout.set_physics_process(false)
	var tower: Node = _game.faction_controllers[0].spawn_building("WATCHTOWER", tower_landmark + Vector3(65, 0, 6), 0.0, false)
	await _frames(18)
	_check(sight.is_explored(rival) and not sight.is_visible(rival) and sight.is_visible(cave),
		"A tribesman scouts the cave and an old camp stays discovered")
	_check(_dim_alpha_at(sight, rival) > 200 and _dim_alpha_at(sight, home) == 0 and _dim_alpha_at(sight, later_landmark) == 0,
		"sight_dim_texture dims explored out-of-sight sectors while leaving live and unexplored sectors clear")
	_check(not sight.is_explored(tower_landmark), "An unfinished Watchtower leaves a distant camp hidden")
	tower.advance_construction(tower.build_time)
	await _frames(18)
	_check(sight.is_visible(tower_landmark) and not sight.get_last_known_camp(2).is_empty(),
		"A completed Watchtower reveals Sun-Stalkers camp beyond walking sight and records last-known data")
	tower.take_damage(tower.hp, 5)
	_move_scout(scout, home + Vector3(22, 0, 0))
	await _frames(18)
	_check(sight.is_explored(tower_landmark) and not sight.is_visible(tower_landmark) and not sight.is_visible(cave),
		"Departing scouts and destroyed towers release live sight and preserve discoveries")

	_key(KEY_M)
	await _frames(3)
	_map._reset_view()
	await _frames(2)
	_map.focus_camp(1)
	await _frames(2)
	_check(_map._camp_card.visible and _map._camp_title_label.text == _game.factions[1]["name"]
		and "Last seen: Day" in _map._camp_seen_label.text and "Strength:" in _map._camp_strength_label.text
		and "Relation:" in _map._camp_state_label.text,
		"Rival camp card displays tribe name, relation, last-seen day, and strength band")
	_click(_map._camp_diplomacy_btn.get_global_rect().get_center())
	await _frames(3)
	_check(not _map.visible and _hud._drawer_panel.visible and _hud._active_tab == "DIPLOMACY",
		"Open in Diplomacy closes the World Map and opens the Diplomacy drawer")
	_key(KEY_ESCAPE)
	await _frames(2)

	_key(KEY_M)
	await _frames(2)
	_map._reset_view()
	await _frames(3)
	var scouted_map := await _capture("fog-world-scouted")
	_check(not _dark(_pixel(scouted_map, _map._surface, _map.world_to_map(rival)))
		and not _dark(_pixel(scouted_map, _map._surface, _map.world_to_map(cave))),
		"Scouted camp and cave markers appear on the rendered Valley map")
	_map._reset_view()
	_key(KEY_M)
	await _frames(6)

	_move_scout(leader, radar_vantage)
	_map.set_waypoint(later_landmark)
	_radar.queue_redraw()
	await _frames(4)
	var scouted_radar := await _capture("fog-radar-scouted")
	_check(not _dark(_pixel(scouted_radar, _radar, _radar.call("_to_map", rival))),
		"The local radar draws the discovered camp and off-radar edge arrows")
	_map.clear_waypoint()
	_game.map_alerts.clear()
	_move_scout(leader, home)

	# --- Task 1: Route planning across a ford, unknown ground, foot vs mounted ETA, smoke column, auto-travel ---
	await _verify_routes_and_auto_travel(home, tower_landmark, later_landmark)

	# --- Task 3: 4 map alerts + click-to-centre + Reduced Motion ---
	await _verify_alerts_and_reduced_motion(home, rival)

	# Clean up transient state before saving snapshot
	_map.clear_waypoint()
	_game.map_alerts.clear()
	_move_scout(leader, home)
	await _frames(6)

	_key(KEY_F9)
	if not _check(FileAccess.file_exists(_game.CAMPAIGN_SAVE_PATH), "F9 writes the fog campaign"):
		return
	var save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_game.CAMPAIGN_SAVE_PATH))
	var snapshot: Dictionary = sight.serialize()
	var stored: Dictionary = save.get("map_exploration", {})
	_check(int(save["version"]) == 5 and stored.get("enabled", false) == true and int(stored.get("sector_count", 0)) == 90000
		and stored.get("explored", "") == snapshot["explored"] and str(stored["explored"]).length() == 15000
		and stored.get("last_known_camps", {}) is Dictionary and stored.get("last_known_camps", {}).has("1"),
		"v5 stores explored bitset and last_known_camps records")
	await _verify_pause_toggle(snapshot, later_landmark)

	_key(KEY_M)
	_game.set_map_fog_enabled(true)
	_move_scout(leader, later_landmark)
	await _frames(18)
	_check(sight.is_visible(later_landmark), "Re-enabling fog resumes scouting in the live campaign")
	_key(KEY_F10)
	await _frames(6)
	_hold_background()
	_check(sight.enabled and sight.serialize() == snapshot and not sight.is_explored(later_landmark)
		and _map.waypoint == null and not sight.get_last_known_camp(1).is_empty(),
		"F10 restores the saved discoveries and last_known_camps and leaves a fresh waypoint")
	_verify_save_validation(save)
	await _verify_cold_continue(snapshot, rival, cave)


func _verify_routes_and_auto_travel(home: Vector3, ford_camp: Vector3, unknown_camp: Vector3) -> void:
	var leader: Node3D = _game.get_faction_leader(0)
	var unknown_plan: Dictionary = MapRoutePlanner.plan_route(_game, home, unknown_camp)
	var segs: Array = unknown_plan.get("segments", [])
	var straight_unknown := true
	for seg_v in segs:
		var seg: Dictionary = seg_v as Dictionary
		if bool(seg.get("unknown", false)) and (seg.get("points", PackedVector2Array()) as PackedVector2Array).size() != 2:
			straight_unknown = false
	_check(bool(unknown_plan.get("has_unknown", false)) and straight_unknown and float(unknown_plan.get("distance_m", 0.0)) > 500.0
		and float(unknown_plan.get("eta_seconds", 0.0)) > 0.0 and str(unknown_plan.get("travel_mode", "")) == "foot",
		"Route to distant unexplored camp uses straight 2-point unknown segments without revealing passes")

	var ford_plan: Dictionary = MapRoutePlanner.plan_route(_game, home, ford_camp)
	var foot_eta: float = float(ford_plan.get("eta_seconds", 0.0))
	_check(float(ford_plan.get("distance_m", 0.0)) > 200.0 and foot_eta > 0.0,
		"Route to named camp across Fallow River computes distance and foot ETA")

	_map.set_waypoint(unknown_camp)
	_key(KEY_M)
	await _frames(3)
	_check(_map._route_pill.visible and "On foot" in _map._route_label.text and "Includes unknown ground" in _map._route_label.text,
		"World Map route banner reports distance, On foot ETA, and unknown ground")
	await _capture("map-route-unknown")

	# Verify mounted ETA drops below foot ETA
	var orig_level: int = int(_game.factions[0].get("level", 1))
	_game.factions[0]["level"] = maxi(7, orig_level)
	var deer: Node3D = _game.world_node._spawn_animal("DEER", home + Vector3(2.0, 0.0, 2.0))
	deer.set_physics_process(false)
	deer.owner_faction = 0
	_game.player_controller._mount_livestock(deer, true)
	var mounted_plan: Dictionary = MapRoutePlanner.plan_route(_game, home, ford_camp)
	_map._refresh_route()
	await _frames(2)
	_check(str(mounted_plan.get("travel_mode", "")) == "mounted"
		and float(mounted_plan.get("eta_seconds", 0.0)) < foot_eta
		and "Mounted" in _map._route_label.text,
		"Mounted chieftain route switches to Mounted mode with shorter ETA")
	_game.player_controller.dismount_from(deer)
	_game.wildlife_container.remove_child(deer)
	deer.queue_free()
	_game.factions[0]["level"] = orig_level
	_move_scout(leader, home)

	# Waypoint smoke column + HUD tag in 3rd & 1st person + Reduced Motion pillar
	var beacon: Node3D = _hud.get_waypoint_beacon()
	_check(beacon != null and beacon.is_beacon_visible() and not beacon.is_static_mode(),
		"Active waypoint spawns animated 3D ochre smoke column")
	_check(_hud._waypoint_hud_row.visible and "Waypoint:" in _hud._waypoint_dist_label.text,
		"HUD shows waypoint distance readout in 3rd person")
	_key(KEY_M)
	await _frames(2)
	_key(KEY_Z)
	await _frames(3)
	_check(_game.player_controller.is_first_person and _hud._waypoint_hud_row.visible,
		"HUD waypoint distance readout stays visible in 1st-person POV")
	_key(KEY_Z)
	await _frames(3)
	_prefs.set_value("reduced_motion", true)
	await _frames(2)
	_check(beacon.is_static_mode(), "Reduced Motion switches smoke column to static pillar")
	_prefs.set_value("reduced_motion", false)
	await _frames(2)

	# Auto-travel: move toward waypoint, cancel on input / alert / hostile, auto-clear <= 6m
	_game.map_alerts.clear()
	_game.player_controller.set_physics_process(true)
	var auto_wp := _ground(home + Vector3(28.0, 0.0, 8.0))
	_map.set_waypoint(auto_wp)
	_key(KEY_M)
	await _frames(2)
	_click(_map._auto_travel_button.get_global_rect().get_center())
	await _frames(2)
	_key(KEY_M)
	await _frames(2)
	_check(_game.player_controller.is_auto_travel_active() and _hud._auto_travel_hud_label.visible,
		"Auto-Travel activates from World Map and updates HUD")
	var start_dist := leader.global_position.distance_to(auto_wp)
	for _i in range(24):
		await physics_frame
	_check(leader.global_position.distance_to(auto_wp) < start_dist - 0.8 and _game.player_controller.is_auto_travel_active(),
		"Auto-Travel walks the chieftain along the waypoint route")

	# Cancel on movement input (Input.is_key_pressed reads Input.parse_input_event)
	var ev_down := InputEventKey.new()
	ev_down.keycode = KEY_W
	ev_down.pressed = true
	Input.parse_input_event(ev_down)
	for _i in range(3):
		await physics_frame
	var ev_up := InputEventKey.new()
	ev_up.keycode = KEY_W
	ev_up.pressed = false
	Input.parse_input_event(ev_up)
	await physics_frame
	_check(not _game.player_controller.is_auto_travel_active(), "Movement input cancels Auto-Travel immediately")

	# Cancel on map alert
	_game.player_controller.set_auto_travel(true)
	await physics_frame
	_check(_game.player_controller.is_auto_travel_active(), "Auto-Travel re-engages before map alert check")
	_game.notify_map_alert("chieftain_damaged", leader.global_position, "Probe alert")
	await physics_frame
	await physics_frame
	_check(not _game.player_controller.is_auto_travel_active(), "An active Map Alert cancels Auto-Travel")
	_game.map_alerts.clear()

	# Cancel on nearby hostile
	_game.player_controller.set_auto_travel(true)
	await physics_frame
	_check(_game.player_controller.is_auto_travel_active(), "Auto-Travel re-engages before hostile proximity check")
	var hostile: Node3D = _game.faction_controllers[1].spawn_colonist(
		_ground(leader.global_position + Vector3(16.0, 0.0, 0.0)),
		GameData.Lineage.GOLIATH, GameData.Gender.MALE, GameData.Role.WARRIOR)
	hostile.set_physics_process(false)
	_game.set_diplomatic_state(0, 1, GameData.DiplomaticState.AT_WAR)
	_game.spatial_index.update_unit(hostile)
	await physics_frame
	await physics_frame
	_check(not _game.player_controller.is_auto_travel_active(), "A nearby hostile unit cancels Auto-Travel")
	_game.set_diplomatic_state(0, 1, GameData.DiplomaticState.NEUTRAL)
	_game.units_container.remove_child(hostile)
	hostile.queue_free()
	_game.spatial_index.rebuild_from_world(_game.world_node)
	_game.map_alerts.clear()

	# Arrival auto-clear <= 6m
	var close_wp := _ground(leader.global_position + Vector3(9.0, 0.0, 0.0))
	_map.set_waypoint(close_wp)
	_game.player_controller.set_auto_travel(true)
	_check(_game.player_controller.is_auto_travel_active(), "Auto-Travel engages for 6 m arrival test")
	for _i in range(240):
		await physics_frame
		if _map.waypoint == null:
			break
	_check(_map.waypoint == null and not _game.player_controller.is_auto_travel_active()
		and not beacon.is_beacon_visible() and not _hud._waypoint_hud_row.visible
		and leader.global_position.distance_to(close_wp) <= 6.5,
		"Arriving within 6 m clears the waypoint, 3D smoke column, and HUD tag")
	_game.player_controller.set_physics_process(false)


func _verify_alerts_and_reduced_motion(home: Vector3, rival: Vector3) -> void:
	var targets := [
		["chieftain_damaged", _ground(home + Vector3(20, 0, 20)), "Chieftain hit"],
		["camp_hostile", _ground(home + Vector3(-160, 0, 60)), "Raiders spotted"],
		["building_damaged", _ground(home + Vector3(45, 0, -35)), "Hut damaged"],
		["rally_engaged", _ground(rival + Vector3(-40, 0, 40)), "Spearmen clash"],
	]
	for entry in targets:
		_game.notify_map_alert(str(entry[0]), entry[1] as Vector3, str(entry[2]))
	_key(KEY_M)
	await _frames(3)
	_check(_map._alert_banner_box.get_child_count() == 4, "All 4 map alert kinds appear as edge banners")
	var second_banner: Button = _map._alert_banner_box.get_child(1) as Button
	var focus_target: Vector3 = targets[1][1] as Vector3
	_click(second_banner.get_global_rect().get_center())
	await _frames(3)
	_check(_map.world_to_map(focus_target).distance_to(_map._map_area.size * 0.5) < 42.0,
		"Clicking an alert edge banner centres the World Map on that alert")
	_prefs.set_value("reduced_motion", true)
	_map._surface.queue_redraw()
	await _frames(3)
	await _capture("map-alerts-reduced-motion")
	_prefs.set_value("reduced_motion", false)
	_key(KEY_M)
	await _frames(2)


func _dim_alpha_at(sight: RefCounted, point: Vector3) -> int:
	var tex: Texture2D = sight.sight_dim_texture()
	if tex == null:
		return 0
	var img: Image = tex.get_image()
	var cell: Vector2i = sight._sector_at(Vector2(point.x, point.z))
	return roundi(img.get_pixelv(cell).a * 255.0)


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
		"Fog Off displays the full live valley and hides the three-state fog key")
	while _map.get_zoom_band() != "DISTRICT":
		_key(KEY_E)
	await _frames(3)
	await _capture("map-district")
	while _map.get_zoom_band() != "CLOSE":
		_key(KEY_E)
	await _frames(3)
	await _capture("map-close")
	_map._reset_view()


func _verify_save_validation(save: Dictionary) -> void:
	var good: String = save["map_exploration"]["explored"]
	for invalid in [
		{"enabled": "true", "sector_count": 90000, "explored": good},
		{"enabled": true, "sector_count": 89999, "explored": good},
		{"enabled": true, "sector_count": 90000, "explored": good.substr(0, good.length() - 4)},
		{"enabled": true, "sector_count": 90000, "explored": "!" + good.substr(1)},
		{"enabled": true, "sector_count": 90000, "explored": good + "="},
		{"enabled": true, "sectors": []},
		{"enabled": true, "sector_count": 90000, "explored": good, "last_known_camps": "bad"},
		{"enabled": true, "sector_count": 90000, "explored": good, "last_known_camps": {"99": {"day": 1, "structures": [], "strength_band": "Small", "camp_pos": [0, 0, 0]}}},
		{"enabled": true, "sector_count": 90000, "explored": good, "last_known_camps": {"1": {"day": 1, "structures": [], "strength_band": "Huge", "camp_pos": [0, 0, 0]}}},
		{"enabled": true, "sector_count": 90000, "explored": good, "last_known_camps": {"1": {"day": 0, "structures": [], "strength_band": "Small", "camp_pos": [0, 0, 0]}}},
		{"enabled": true, "sector_count": 90000, "explored": good, "last_known_camps": {"1": {"day": 1, "structures": [{"type": "BOGUS", "pos": [0, 0, 0]}], "strength_band": "Small", "camp_pos": [0, 0, 0]}}},
	]:
		var payload := save.duplicate(true)
		payload["map_exploration"] = invalid
		if _write_fixture(payload):
			_check(_game.read_campaign_save(SAVE_FIXTURE).has("error"), "Reject malformed v5 exploration data %s" % str(invalid).left(90))
	var legacy := save.duplicate(true)
	legacy["version"] = 4
	legacy["map_exploration"] = {"enabled": true, "sectors": []}
	if _write_fixture(legacy):
		_check(_game.read_campaign_save(SAVE_FIXTURE).get("incompatible", false), "The v4 sector-list save is incompatible")
	var older_v5 := save.duplicate(true)
	(older_v5["map_exploration"] as Dictionary).erase("last_known_camps")
	if _write_fixture(older_v5):
		var old_res: Dictionary = _game.read_campaign_save(SAVE_FIXTURE)
		_check(not old_res.has("error") and old_res["data"]["map_exploration"].get("last_known_camps", {}).is_empty(),
			"Older v5 save without last_known_camps loads cleanly with empty records")
	var omitted := save.duplicate(true)
	omitted.erase("map_exploration")
	if _write_fixture(omitted):
		var result: Dictionary = _game.read_campaign_save(SAVE_FIXTURE)
		_check(not result.has("error") and not result["data"].has("map_exploration"), "A v5 save can omit exploration")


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
	_check(not _game.game_active and not sight.enabled and not 1 in sight.explored_flags() and sight.last_known_camps.is_empty(),
		"Return to Title clears live fog state and last_known_camps")
	if not _press(_title, "Continue"):
		return
	await _frames(8)
	_check(_game.game_active and sight.enabled and sight.serialize() == snapshot and sight.is_explored(rival)
		and sight.is_explored(cave) and not sight.is_visible(cave) and not sight.get_last_known_camp(1).is_empty(),
		"Continue restores discoveries, last_known_camps, and derives live sight from restored scouts")
	_check(_game.load_game(SAVE_FIXTURE) and sight.enabled and not sight.is_explored(rival) and sight.last_known_camps.is_empty(),
		"A v5 save without exploration defaults to shrouded with empty last_known_camps")
	_game.set_map_fog_enabled(false)
	_check(_game.save_game(SAVE_FIXTURE) and _game.load_game(SAVE_FIXTURE) and not sight.enabled,
		"An explicit off choice persists even with no distant discoveries")


func _bind_maps() -> void:
	_hud = _game.hud_controller
	_map = _hud._world_map
	_radar = _hud.get_radar_widget()


func _hold_background() -> void:
	_game.player_controller.set_physics_process(false)
	for container in [_game.units_container, _game.wildlife_container]:
		for actor in container.get_children():
			actor.set_physics_process(false)
	for controller in _game.faction_controllers.values():
		controller.set_physics_process(false)


func _ground(point: Vector3) -> Vector3:
	return _game.ground_for_overhaul(point)


func _move_scout(unit: Node3D, point: Vector3) -> void:
	unit.global_position = _ground(point)
	_game.spatial_index.update_unit(unit)


func _write_fixture(payload: Dictionary) -> bool:
	var file := FileAccess.open(SAVE_FIXTURE, FileAccess.WRITE)
	if not _check(file != null, "Write an isolated campaign fixture"):
		return false
	file.store_string(JSON.stringify(payload))
	return true


func _find_button(scope: Node, label: String, by_tooltip: bool = false) -> Button:
	for button in scope.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and not button.disabled and (button.tooltip_text if by_tooltip else button.text).to_lower() == label.to_lower():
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
