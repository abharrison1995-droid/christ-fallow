extends SceneTree
## Forward+ review for placement, dry-bank work, storage, and v5 recovery.

const Layout = preload("res://scripts/core/world_layout.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const TYPE := "RIVER_FISH_WEIR"
const SAVE := "user://fish-weir-verification.json"
const MODEL := "res://assets/models/buildings/building_river_fish_weir_o9_stages.glb"

var _game: Node
var _player: Node
var _hud: Control
var _passes := 0
var _fails := 0
var _out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_game = root.get_node("GameState")
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if not _check(not scratch.is_empty() and OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/")
		and not FileAccess.file_exists(SAVE), "Use isolated campaign data"):
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out = arg.trim_prefix("--out-dir=")
	if not _out.is_empty() and not _check(_out.is_absolute_path() and DirAccess.make_dir_recursive_absolute(_out) == OK, "Use a writable capture directory"):
		quit(1)
		return
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	seed(17394)
	if _check(_game.start_new_campaign("Enoch", "Ford Settlement", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID), "Start Crown Ridges"):
		await _verify_campaign()
	_game.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	if _fails == 0:
		print("RIVER FISH WEIR VERIFICATION PASSED (%d checks)" % _passes)
	quit(0 if _fails == 0 else 1)


func _verify_campaign() -> void:
	_player = _game.player_controller
	_player.set_physics_process(false)
	_hud = _game.hud_controller
	_hold_background()
	var layout: Layout = _game.valley_layout
	var nav: RefCounted = _game.valley_nav
	_verify_bank_geometry(nav.CELL_SIZE)
	var ford_z: float = layout.river_ford_local_z[0]
	var width: float = layout.river_crossings()[0]["half_width"]
	var east := _bank(layout, ford_z + width + 21.0)
	var west := _bank(layout, ford_z + width + 44.0, -1.0)
	var across := layout.river_frame(layout.river_point(ford_z)).basis.x
	var work_point := layout.fish_weir_work_point(east)
	var leader: Node = _game.get_faction_leader(0)
	leader.global_position = layout.heightfield.ground(work_point + across * 4.4 + Vector3(0, 0, 3.0))
	_game.spatial_index.update_unit(leader)
	_player.camera_pivot.global_position = work_point + Vector3.UP
	_player.camera.global_position = work_point + Vector3(8, 7, 9)
	_player.camera.look_at(work_point)
	var camp := layout.heightfield.ground(east + across * 25.0)
	var depot: Node = _game.faction_controllers[0].spawn_building("STORAGE_PIT", east + across * 13.0)
	_game.faction_controllers[0].spawn_building("CAMPFIRE", camp)
	_game.factions[0]["camp_position"] = camp
	_game.factions[0]["is_founded"] = true
	_game.factions[0]["resources"]["wood"] = 100.0
	_game.factions[0]["resources"]["stone"] = 100.0
	_game.award_xp(0, PerkSystem.xp_for_next_level(1), "Weir fixture")
	var routes := _ford_routes()

	if not await _select_weir():
		return
	_key(KEY_T)
	var timber: float = _game.factions[0]["resources"]["wood"]
	_aim_blueprint(_bank(layout, ford_z))
	await process_frame
	_check("crossing clear" in _hud._build_banner_label.text, "Build banner explains ford clearance")
	_click_world()
	_check(_game.get_faction_buildings(0, TYPE).is_empty() and _game.factions[0]["resources"]["wood"] == timber,
		"A ford placement leaves the blueprint and stock untouched")
	if not _check(is_instance_valid(_player._blueprint_ghost), "The rejected blueprint stays active"):
		return
	_aim_blueprint(east)
	await _capture("weir-blueprint")
	_click_world()
	var weirs: Array = _game.get_faction_buildings(0, TYPE)
	if not _check(weirs.size() == 1, "Settlement → River Fish Weir → LMB places the east-bank blueprint"):
		return
	var first: Node = weirs[0]
	var expected_model := MODEL if "--legacy-settlement-art" in OS.get_cmdline_user_args() else MODEL.replace("/buildings/", "/buildings/approved/")
	_check(is_equal_approx(first.rotation.y, PI * 0.25) and first._visual_root.scene_file_path == expected_model and not first.is_constructed,
		"The 45-degree blueprint uses the imported intact stage")
	_check(_game.factions[0]["resources"]["wood"] == timber - 16.0, "Placement spends the displayed Wood cost once")

	var builder := _spawn_worker(work_point + across * 5.0, GameData.Role.BUILDER_CRAFTER)
	for tick in range(620):
		if first.is_constructed:
			break
		await physics_frame
	builder.set_physics_process(false)
	var visible_triangles := 0
	for m: MeshInstance3D in first.find_children("*","MeshInstance3D",true,false):
		if m.is_visible_in_tree() and m.mesh != null:
			visible_triangles += m.mesh.get_faces().size()/3
	print("VISIBLE RIVER_FISH_WEIR stage=0 triangles=",visible_triangles)
	if not _check(first.is_constructed and first._obstacle_registered and first._col_shape.shape.size == Layout.FISH_WEIR_COLLIDER,
		"A Builder completes the weir from the dry bank and registers its collider and navigation"):
		print("Builder at %s work spot %s progress %s" % [builder.global_position, work_point, first.build_progress])
		return

	if not await _select_weir():
		return
	_aim_blueprint(east)
	_check("existing building" in _player.blueprint_placement_message(), "The occupied shoreline rejects an overlapping weir")
	_key(KEY_T)
	_key(KEY_T)
	_aim_blueprint(west)
	_click_world()
	weirs = _game.get_faction_buildings(0, TYPE)
	if not _check(weirs.size() == 2, "LMB accepts a second rotation on the opposite bank"):
		return
	var second: Node = weirs[1] if weirs[0] == first else weirs[0]
	_check(is_equal_approx(second.rotation.y, PI * 0.5) and _ford_routes() == routes,
		"All seven ford routes match their original paths after placement and construction")

	var fisher := _spawn_worker(work_point + Vector3(0.2, 0, -5.2) + across * 3.7, GameData.Role.FORAGER)
	for tick in range(280):
		if first.get_fishing_worker() == fisher and fisher._is_working_this_frame:
			break
		await physics_frame
	if not _check(first.get_fishing_worker() == fisher and fisher._is_working_this_frame
		and (fisher.global_position - work_point).length() <= Layout.FISH_WEIR_WORK_REACH,
		"A Forager walks to the dry bank and performs the harvest pose"):
		print("Forager at %s work spot %s reservation %s" % [fisher.global_position, work_point, first.get_fishing_worker()])
		return
	var rig: Node = fisher._skinned_trial
	# Fishing uses the actual dedicated shared fishing clip when available,
	# with the historical generic Work clip as the shipped fallback.
	var expected: StringName = &"ga/Work_Fish" if rig != null and rig._animation.has_animation(&"ga/Work_Fish") else &"Work"
	for frame in range(8):
		if rig != null and rig._animation.current_animation == expected:
			break
		await physics_frame
	_check(rig != null and rig._animation.current_animation == expected, "The skinned Forager plays its resolved fishing Work clip")
	var other := _spawn_worker(work_point + across * 5.0 + Vector3(0, 0, -3.0), GameData.Role.FORAGER)
	_check(not first.try_reserve_fishing(other), "A second Forager leaves the occupied work slot alone")
	other.set_physics_process(false)
	_key(root.get_node("Preferences").get_keybind("command_drawer"))
	await process_frame
	var colony: Control = _hud._drawer_views.get("COLONY")
	if not _check(is_instance_valid(colony), "Current Tribe Menu binding opens Colony"):
		return
	for button in colony.find_children("*", "Button", true, false):
		if button.text == "Workforce":
			button.pressed.emit()
			break
	await process_frame
	_check(colony._workforce_jobs_label != null and "Fishing at River Fish Weir" in colony._workforce_jobs_label.text,
		"Colony Workforce reports the fishing job")
	_key(KEY_ESCAPE)
	await _capture("weir-fishing")
	var starting_food: float = _game.factions[0]["resources"]["food"]
	for tick in range(320):
		if fisher._carry_amount > 0:
			break
		await physics_frame
	if not _check(fisher._carry_type == "food" and fisher._carry_amount == 8.0 and first.get_fishing_worker() == null
		and _game.factions[0]["resources"]["food"] == starting_food, "The catch becomes 8 Food in transit and frees the slot"):
		return

	first.take_damage(first.max_hp * 0.50, 5)
	_check(first.damage_stage == 1 and first._get_active_stage_node().name == "Stage_Damaged", "Damage exposes the broken weir rails")
	var fisher_id: int = fisher.unit_id
	var storage: Vector3 = depot.global_position
	if not _check(_game.save_game(SAVE) and _game.load_game(SAVE), "Reload a v5 campaign with finished work, a blueprint, and Food in transit"):
		return
	weirs = _game.get_faction_buildings(0, TYPE)
	var restored: Node
	for weir in weirs:
		if weir.is_constructed:
			restored = weir
	fisher = null
	for unit in _game.get_faction_units(0):
		if unit.unit_id == fisher_id:
			fisher = unit
			break
	_hold_background(fisher)
	if not _check(weirs.size() == 2 and restored != null and fisher != null and fisher._carry_amount == 8.0
		and restored.damage_stage == 1 and restored.get_fishing_worker() == null and _ford_routes() == routes,
		"The damaged weir, second blueprint, Food cargo, and clear ford routes survive reload"):
		return
	for tick in range(450):
		if fisher._carry_amount == 0.0:
			break
		await physics_frame
	if not _check(fisher._carry_amount == 0.0 and fisher.global_position.distance_to(storage) <= 3.2
		and _game.factions[0]["resources"]["food"] == starting_food + 8.0, "The restored Forager delivers the catch once at the Storage Mound"):
		print("Forager at %s, Storage Mound at %s, Food still carried %s" % [fisher.global_position, storage, fisher._carry_amount])
	fisher.set_physics_process(false)
	_check(restored.try_reserve_fishing(fisher), "The damaged weir still accepts a Forager")
	for tick in range(130):
		await physics_frame
	_check(restored.get_fishing_worker() == null and fisher._fishing_retry_remaining > 0.0,
		"An approach without progress releases the slot and backs off before retrying")
	restored.take_damage(restored.max_hp * 0.28, 5)
	_check(restored.damage_stage == 2 and restored._get_active_stage_node().name == "Stage_Critical", "A critical hit shows the collapsed fences")
	restored.take_damage(restored.max_hp, 5)
	await process_frame
	_check(restored.is_destroyed and restored._get_active_stage_node().name == "Stage_Rubble" and restored._col_shape.disabled
		and not restored._obstacle_registered and _ford_routes() == routes, "Rubble releases collision and navigation and keeps every ford clear")
	for tick in range(500):
		if not is_instance_valid(restored):
			break
		await physics_frame
	_check(not is_instance_valid(restored), "The rubble sinks and frees itself")


func _verify_bank_geometry(cell_width: float) -> void:
	var layout: Layout = _game.valley_layout
	var ford_z: float = layout.river_ford_local_z[0]
	var z := ford_z + float(layout.river_crossings()[0]["half_width"]) + 8.0
	var valid := true
	for yaw in [0.0, PI * 0.25, PI * 0.5, PI * 0.75]:
		for side in [-1.0, 1.0]:
			valid = valid and layout.fish_weir_site(_bank(layout, z, side), yaw, cell_width) == Layout.FishWeirSite.BANK
			valid = valid and layout.fish_weir_site(_bank(layout, ford_z, side), yaw, cell_width) == Layout.FishWeirSite.FORD
	valid = valid and layout.fish_weir_site(layout.river_point(z), 0.0, cell_width) == Layout.FishWeirSite.OFF_BANK
	valid = valid and layout.fish_weir_site(_bank(layout, z, 1, 8.0), 0.0, cell_width) == Layout.FishWeirSite.OFF_BANK
	_check(valid, "Crown Ridges accepts rotations on both banks and rejects deep water, dry land, and fords")


func _ford_routes() -> Array:
	var layout: Layout = _game.valley_layout
	var routes := []
	for z in layout.river_ford_local_z:
		routes.append(_game.valley_nav.find_path(_bank(layout, z, 1, 7.0), _bank(layout, z, -1, 7.0)))
	return routes


func _bank(layout: Layout, z: float, side: float = 1.0, offset: float = 0.0) -> Vector3:
	var point := layout.river_point(z)
	var across := layout.river_frame(point).basis.x
	return layout.heightfield.ground(point + across * side * (layout.river_width * 0.5 + offset))


func _spawn_worker(point: Vector3, role: int) -> Node:
	return _game.faction_controllers[0].spawn_colonist(point, GameData.Lineage.CRAG_BORN, GameData.Gender.FEMALE, role)


func _hold_background(except: Node = null) -> void:
	for unit in _game.units_container.get_children():
		unit.set_physics_process(unit == except)
	for animal in _game.wildlife_container.get_children():
		animal.set_physics_process(false)
	for controller in _game.faction_controllers.values():
		controller.set_physics_process(false)


func _select_weir() -> bool:
	_key(KEY_B)
	await process_frame
	var build: Control = _hud._drawer_views["BUILD"]
	var selected := false
	for option in build.find_children("*", "Button", true, false):
		if option.get_meta("drawer_focus", "") == TYPE and option.is_visible_in_tree():
			option.pressed.emit()
			selected = true
			break
	if not _check(selected and build.get_selected_building() == TYPE and not build._place_button.disabled, "B → Settlement lists a buildable River Fish Weir"):
		return false
	build._place_button.pressed.emit()
	await process_frame
	return _check(_player.is_build_mode and _player.blueprint_type == TYPE, "Place Blueprint enters weir placement")


func _aim_blueprint(point: Vector3) -> void:
	_player._blueprint_ghost.global_position = point
	_player._blueprint_ghost.rotation.y = _player.blueprint_rot_y
	# The build controller now re-rays the actual click's screen position.
	# Put each authored site in the camera's view instead of clicking a
	# constant screen fraction that targets a different piece of terrain.
	_player.camera_pivot.global_position = point + Vector3.UP
	_player.camera.global_position = point + Vector3(8, 7, 9)
	_player.camera.look_at(point)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var input := InputEventKey.new()
		input.keycode = code
		input.pressed = pressed
		root.push_input(input, true)


func _click_world() -> void:
	var point: Vector2 = _player.camera.unproject_position(_player._blueprint_ghost.global_position)
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	for pressed in [true, false]:
		var input := InputEventMouseButton.new()
		input.button_index = MOUSE_BUTTON_LEFT
		input.pressed = pressed
		input.position = point
		input.global_position = point
		root.push_input(input, true)


func _capture(name: String) -> void:
	if _out.is_empty():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(_out.path_join(name + ".png")) == OK, "Capture " + name)


func _check(condition: bool, description: String) -> bool:
	if condition:
		_passes += 1
		print("PASS ", description)
	else:
		_fails += 1
		push_error("FAIL " + description)
	return condition
