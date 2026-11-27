extends SceneTree
## Exercises World Map input and real squad movement with an isolated campaign.

const Gate = preload("res://scripts/core/standing_stone_gate.gd")
const Walkability = preload("res://scripts/core/overhaul_walkability.gd")

var _gate_site: Vector3

var _state: Node
var _commands: Node
var _map: Control
var _failed := false
var _out_dir := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if not _check(not scratch.is_empty() and OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"),
		"Use isolated APPDATA and CHRIST_FALLOW_QA_APPDATA"):
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out_dir = arg.trim_prefix("--out-dir=")
			if not _check(_out_dir.is_absolute_path() and DirAccess.make_dir_recursive_absolute(_out_dir) == OK,
				"Use an absolute capture directory"):
				quit(1)
				return
	_state = root.get_node("GameState")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	seed(17394)
	if not _check(_state.start_new_campaign("Enoch", "Rally Review", GameData.Lineage.CRAG_BORN), "Start Crown Ridges"):
		quit(1)
		return
	# The truce sentinel is deliberately live even though the chieftain is far from this ford.
	_state.colony_simulation.auto_hysteresis = false
	_gate_site = _state.ground_for_overhaul(_state.valley_layout.camp_position(0) + Vector3(38, 0, 18))
	_commands = _state.combat_command_system
	_map = _state.hud_controller._world_map
	var squad: Array[Node] = await _verify_ford()
	if not _failed:
		await _verify_gate(squad)
	if not _failed:
		await _verify_expiry_and_load(squad.front())
	RenderingServer.set_render_loop_enabled(true)
	_state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await process_frame
	if not _failed:
		print("WARBAND RALLY VERIFICATION PASSED")
	quit(1 if _failed else 0)


func _verify_ford() -> Array[Node]:
	var layout = _state.valley_layout
	var marker: Dictionary = layout.river_crossings()[0]
	var ford: Vector3 = marker["pos"]
	var river_basis: Basis = layout.river_frame(ford).basis
	var goal: Vector3 = _state.ground_for_overhaul(ford + river_basis.x * 40.0)
	var squad: Array[Node] = []
	for i in range(3):
		var start := ford + river_basis * Vector3(-39 - 2 * i, 0, 6 * (i - 1))
		squad.append(_spawn_warrior(0, start, GameData.WarriorClass.SPEARMAN))
	var archer := _spawn_warrior(0, goal + river_basis.z * 8.0, GameData.WarriorClass.ARCHER)
	archer.set_physics_process(false)
	var rival := _spawn_warrior(1, ford + river_basis * Vector3(34.0, 0, 2.0), GameData.WarriorClass.SPEARMAN)
	rival.set_physics_process(false)
	_state.set_diplomatic_state(0, 1, GameData.DiplomaticState.AT_WAR)
	_state.begin_truce(0, 1)
	var rival_hp: float = rival.hp

	_key(KEY_2)
	_key(KEY_M)
	await _wait_for_map("M")
	var waypoint: Vector3 = _state.ground_for_overhaul(goal + river_basis.z * 10.0)
	_click_map(waypoint)
	_click(_map._rally_button.get_global_rect().get_center())
	await _capture("rally-map")
	_click_map(layout.river_point(float(marker["distance"]) - float(layout.river_length) * 0.5 + 105.0))
	_check(_commands.get_rally_position() == null and _map.visible and _map._controls.modulate == _map.Look.DANGER,
		"Rally rejects deep water and keeps the map open with feedback")
	var sound := root.get_node("SoundManager")
	var horn_count: int = sound.get_cue_play_count("warhorn")
	_click_map(goal)
	var rally: Variant = _commands.get_rally_position()
	if not _check(rally is Vector3 and rally.is_equal_approx(goal) and _commands._rally_marker.is_visible_in_tree()
		and not _map.visible, "A valid map click places the visible marker and returns to the campaign"):
		return squad
	_check(_map.waypoint is Vector3 and _map.waypoint.is_equal_approx(waypoint), "Rally leaves the existing waypoint in place")
	_check(archer.squad_order == GameData.SquadOrder.FOLLOW and _commands.is_reforming(squad.front()),
		"The selected Spearmen receive the rally, with the Archer still following")
	var report: Dictionary = _commands.get_squad_status()
	_check(report["caption"] == "Rallying 3/3" and report["rally_point"].is_equal_approx(goal),
		"Selected squad status reports the rally destination and all three recipients")
	_check(sound.get_cue_play_count("warhorn") == horn_count + 1 and not _state.warhorn_active,
		"Rally sounds the order cue without activating the Tribal Warhorn")

	RenderingServer.set_render_loop_enabled(false)
	var starting_position: Vector3 = squad.front().global_position
	for i in range(18):
		await physics_frame
	_check(squad.front().global_position.distance_to(starting_position) > 0.4, "The squad starts towards the rally")
	var direct_orders := "--combat-layout-a" in OS.get_cmdline_user_args()
	if not direct_orders:
		_key(KEY_G)
	_key(KEY_F1 if direct_orders else KEY_1)
	_check(_commands.get_rally_position() == null and squad.front().squad_order == GameData.SquadOrder.FOLLOW,
		"%s replaces an in-flight Rally and clears the marker" % ("F1" if direct_orders else "G then 1"))

	_click(_state.hud_controller._minimap_panel.get_global_rect().get_center())
	await _wait_for_map("Valley Radar")
	_click(_map._rally_button.get_global_rect().get_center())
	_click_map(goal)
	var nav = _state.valley_nav
	var crossed: Dictionary = {}
	var used_deep_water := false
	for step in range(1400):
		await physics_frame
		for unit in squad:
			var point: Vector3 = unit.global_position
			used_deep_water = used_deep_water or (nav.contact_flags(point) & Walkability.DEEP_WATER) != 0
			if absf((point - ford).dot(river_basis.x)) < layout.river_width * 0.5:
				crossed[unit.get_instance_id()] = true
		if _commands.get_rally_position() == null:
			break
	if not _check(_at_hold_positions(squad) and crossed.size() == squad.size() and not used_deep_water,
		"All three scattered Spearmen reach their Hold positions through the ford"):
		print("Ford crossings=%d, entered a blocked river cell=%s" % [crossed.size(), used_deep_water])
		_print_squad_positions(squad)
	_check(_commands.get_rally_position() == null and not _commands._rally_marker.visible,
		"Assembly clears the visible marker")
	_check(is_instance_valid(rival) and _state.has_truce(0, 1) and is_equal_approx(rival.hp, rival_hp),
		"The squad reaches the rally near a rival without breaking the truce")
	return squad


func _verify_gate(squad: Array[Node]) -> void:
	var gate: Node3D = _state.faction_controllers[0].spawn_building(Gate.TYPE, _gate_site, deg_to_rad(45.0))
	for i in range(squad.size()):
		squad[i].global_position = gate.to_global(Vector3(0, 0.04, -2.4 - 2.0 * i))
		squad[i].velocity = Vector3.ZERO
		_state.spatial_index.update_unit(squad[i])
	await physics_frame
	var marker: Node3D = _commands._rally_marker
	var goal := gate.to_global(Vector3(0, 0, 7.0))
	_check(_commands.issue_rally(goal).is_empty() and _commands._rally_marker == marker,
		"Another Rally reuses the single world marker")
	if not _out_dir.is_empty():
		var preview := Camera3D.new()
		root.add_child(preview)
		preview.global_position = gate.to_global(Vector3(7, 8, -4))
		preview.look_at(gate.to_global(Vector3(0, 1, 3)))
		preview.make_current()
		RenderingServer.set_render_loop_enabled(true)
		await _capture("rally-world")
		_state.player_controller.camera.make_current()
		preview.queue_free()
		RenderingServer.set_render_loop_enabled(false)
	var through_opening: Dictionary = {}
	for step in range(400):
		await physics_frame
		for unit in squad:
			var local := gate.to_local(unit.global_position)
			if absf(local.z) < 0.4 and absf(local.x) < Gate.PIER_OFFSET - Gate.PIER_SIZE.x * 0.5:
				through_opening[unit.get_instance_id()] = true
		if _commands.get_rally_position() == null:
			break
	if not _check(_at_hold_positions(squad) and through_opening.size() == squad.size(),
		"All three warriors pass between the rotated gate piers and reform beyond them"):
		print("Warriors that entered the gate opening: %d" % through_opening.size())
		_print_squad_positions(squad)


func _verify_expiry_and_load(unit: Node) -> void:
	var target := _gate_site + Vector3(24, 0, 10)
	_check(_commands.issue_rally(target).is_empty(), "Set a Rally before testing the Hold button")
	if "--combat-layout-a" not in OS.get_cmdline_user_args():
		_key(KEY_G)
		await process_frame
	var hold_button: Button = _state.hud_controller._order_btns[GameData.SquadOrder.HOLD]
	_click(hold_button.get_global_rect().get_center())
	_check(_commands.get_rally_position() == null and not _commands.is_reforming(unit),
		"The HUD Hold button replaces a Rally even though both use Hold positions")
	_check(_commands.issue_rally(target).is_empty(), "Set a fresh Rally before testing pause and expiry")
	_state.set_manual_pause(true)
	_commands._physics_process(_commands.RALLY_WINDOW + 1.0)
	_check(_commands.is_reforming(unit) and not _commands.issue_rally(target + Vector3.RIGHT).is_empty(),
		"Pause freezes the regroup window and rejects new rally orders")
	_state.set_manual_pause(false)
	_commands._physics_process(_commands.RALLY_WINDOW + 1.0)
	_check(_commands.get_rally_position() == null and not _commands.is_reforming(unit) and unit.squad_order == GameData.SquadOrder.HOLD,
		"Expiry ends the regroup window and keeps the assigned Hold order")

	_check(_commands.issue_rally(target).is_empty(), "Set a new Rally before saving")
	var hold: Vector3 = unit.hold_position
	var unit_id: int = unit.unit_id
	var path := "user://warband-rally-%d.json" % Time.get_ticks_usec()
	if not _check(_state.save_game(path) and _state.load_game(path), "Save and reload during an active Rally"):
		return
	DirAccess.remove_absolute(path)
	var restored: Node
	for candidate in _state.get_faction_units(0):
		if candidate.unit_id == unit_id:
			restored = candidate
			break
	_check(_commands.get_rally_position() == null and restored != null
		and restored.squad_order == GameData.SquadOrder.HOLD and restored.hold_position.is_equal_approx(hold),
		"Reload clears the transient Rally and restores its Hold position")


func _spawn_warrior(faction: int, point: Vector3, warrior_class: int) -> Node:
	var unit: Node = _state.faction_controllers[faction].spawn_colonist(point, GameData.Lineage.CRAG_BORN,
		GameData.Gender.MALE, GameData.Role.WARRIOR)
	unit.set_role_and_class(GameData.Role.WARRIOR, warrior_class)
	return unit


func _at_hold_positions(squad: Array[Node]) -> bool:
	for unit in squad:
		var offset: Vector3 = unit.global_position - unit.hold_position
		if Vector2(offset.x, offset.z).length() > 1.05:
			return false
	return true


func _print_squad_positions(squad: Array[Node]) -> void:
	for unit in squad:
		print("Warrior %d at %s aiming for %s at %s (waypoint %d/%d)" % [
			unit.unit_id, unit.global_position, unit.hold_position, unit.velocity, unit._nav_idx, unit._nav_path.size()])


func _wait_for_map(entry: String) -> void:
	await process_frame
	await process_frame
	_check(_map.visible and _state.hud_controller.blocks_world_input(), "%s opens the World Map and blocks world input" % entry)


func _capture(caption: String) -> void:
	if _out_dir.is_empty():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image.save_png(_out_dir.path_join(caption + ".png")) == OK, "Capture " + caption)


func _click_map(point: Vector3) -> void:
	_click(_map._map_area.get_global_rect().position + _map.world_to_map(point))


func _click(point: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = pressed
		root.push_input(event, true)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)


func _check(passed: bool, caption: String) -> bool:
	if passed:
		print("PASS ", caption)
	else:
		push_error("FAIL " + caption)
		_failed = true
	return passed
