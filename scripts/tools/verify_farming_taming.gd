extends SceneTree
## Verifies building entry points, crop work, wildlife ownership, husbandry, riding and persistence.

const Placement = preload("res://scripts/core/world_placement.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const MOUNT_SPEEDS := {"MAMMOTH": 1.15, "TRICERATOPS": 1.25, "BOAR": 1.32, "DEER": 1.58}
const MOUNT_LEVELS := {"DEER": 7, "BOAR": 9, "MAMMOTH": 11, "TRICERATOPS": 12}

var _state: Node
var _failures := 0
var _checks := 0
var _out_dir := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Set APPDATA and CHRIST_FALLOW_QA_APPDATA to the same isolated directory.")
		quit(1)
		return
	_state = root.get_node("GameState")
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out-dir="):
			_out_dir = argument.trim_prefix("--out-dir=")
	if not _out_dir.is_empty() and not _check(_out_dir.is_absolute_path() and DirAccess.make_dir_recursive_absolute(_out_dir) == OK,
			"Pass a writable capture directory"):
		quit(1)
		return
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	seed(17394)
	_state.start_new_campaign("Enoch", "Farm Probe", GameData.Lineage.CRAG_BORN)
	if "--crop-jobs" in OS.get_cmdline_user_args():
		var scale := 1.1 if "--large-ui" in OS.get_cmdline_user_args() else 0.9
		root.get_node("Preferences").set_value("ui_scale", scale)
		await process_frame
		await _verify_crop_jobs()
		_state.end_campaign()
		root.remove_child(main)
		main.queue_free()
		await process_frame
		if _failures == 0:
			print("CROP JOB VERIFICATION PASSED")
		quit(0 if _failures == 0 else 1)
		return
	_verify_mount_rules()
	var origin := Vector3(82, 0, 72)
	_state.factions[0]["level"] = 5
	var stock: Dictionary = _state.factions[0]["resources"]
	for resource in ["food", "wood", "stone"]:
		stock[resource] = 180.0
	stock["fish_reeds"] = 1.0
	var faction: Node = _state.faction_controllers[0]
	var camp: Node = faction.spawn_building("CAMPFIRE", origin - Vector3(14, 0, 0))
	_state.factions[0]["is_founded"] = true
	_state.factions[0]["camp_position"] = camp.global_position
	var field := _build("CROP_FIELD", origin)
	var pen := _build("ANIMAL_PEN", origin + Vector3(14, 0, 0))
	if field != null and pen != null:
		_verify_husbandry_dressing(faction, pen, stock)
		var worker: Node = faction.spawn_colonist(origin + Vector3(1, 0, 0), GameData.Lineage.CRAG_BORN,
			GameData.Gender.FEMALE, GameData.Role.FORAGER)
		_check(_state.assign_player_role(worker, GameData.Role.FARMER), "Colony role assignment makes a Farmer")
		worker.set_physics_process(false)
		_sow_and_tend(field, worker)
		await _verify_taming_and_breeding(pen)
		await _verify_mount_and_reload(field, pen, worker.unit_id, "user://farm-probe-%d.json" % Time.get_ticks_usec())
		await _verify_mount_roster()
	_state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await process_frame
	if _failures == 0:
		await _verify_title_continue()
	DirAccess.remove_absolute(_state.CAMPAIGN_SAVE_PATH)
	if _failures == 0:
		print("FARMING AND TAMING VERIFICATION PASSED (%d checks)" % _checks)
	quit(0 if _failures == 0 else 1)


func _verify_husbandry_dressing(faction: Node, pen: Node3D, stock: Dictionary) -> void:
	var nav: RefCounted = _state.get_overhaul_navigation()
	var rng := RandomNumberGenerator.new()
	rng.seed = 931
	var roost_site := Placement.dry_point(nav, _state.valley_layout, pen.global_position, 25.0, 35.0, rng)
	if not _check(roost_site != Vector3.INF, "A dry Sky Roost site clear of the Animal Pen"):
		return
	var roost: Node3D = faction.spawn_building("SKY_ROOST", roost_site, 0.0, true)
	for building: Node3D in [pen, roost]:
		var props: Node3D = building._settlement_props
		var feed_id := "pen_feed_trough" if building == pen else "feed_trough"
		if not _check(props != null and props.has_node(feed_id) and props.has_node("pen_water_bucket"),
				"%s has its trough and water bucket" % building.building_type):
			continue
		var feed := props.get_node(feed_id + "/Contents") as MeshInstance3D
		var water := props.get_node("pen_water_bucket/Contents") as MeshInstance3D
		var dressing: Script = load("res://scripts/systems/settlement_props.gd")
		var original: float = stock["food"]
		stock["food"] = 0.0
		dressing.sync(building, props, _state.factions[0])
		_check(not feed.visible and water.visible, "Feed availability follows Food and water remains ordinary bucket dressing")
		stock["food"] = original
		dressing.sync(building, props, _state.factions[0])
		_check(feed.visible and not nav.is_cell_blocked(nav.world_to_cell(feed.global_position))
			and not nav.is_cell_blocked(nav.world_to_cell(water.global_position))
			and props.find_children("*", "CollisionObject3D", true, false).is_empty(),
			"%s stocked trough and bucket stay off blocked cells and have no collision" % building.building_type)
	roost.get_parent().remove_child(roost)
	roost.queue_free()


func _verify_mount_rules() -> void:
	var levels := {}
	var rations := {}
	for species: String in Farming.MOUNT_RULES:
		levels[species] = int(Farming.MOUNT_RULES[species]["min_level"])
		rations[species] = Farming.mount_ration(species)
	_check(levels == {"DEER": 7, "BOAR": 9, "MAMMOTH": 11, "TRICERATOPS": 12, "TERATORN": 13, "AZHDARCHID": 14},
		"Six mount species unlock in the approved order")
	_check(rations == {"DEER": 2.0, "BOAR": 3.0, "MAMMOTH": 5.0, "TRICERATOPS": 5.0, "TERATORN": 3.0, "AZHDARCHID": 4.0},
		"Each mount species has its approved midnight ration")
	var live := true
	for species: String in MOUNT_LEVELS:
		live = live and int(Farming.MOUNTS[species]["min_level"]) == MOUNT_LEVELS[species] \
			and is_equal_approx(float(Farming.MOUNTS[species]["speed_mult"]), MOUNT_SPEEDS[species])
	_check(live and Farming.MOUNTS.size() == 6 \
		and Farming.TAME_CHANCES == {"DEER": 0.82, "BOAR": 0.62, "MAMMOTH": 0.40, "TRICERATOPS": 0.35,
			"AZHDARCHID": 0.30, "TERATORN": 0.45},
		"The four ground mounts and two flyers have their approved levels, speeds and taming chances")
	for species: String in ["TERATORN", "AZHDARCHID"]:
		_check(Farming.home_building(species) == "SKY_ROOST" and Farming.home_building("DEER") == "ANIMAL_PEN",
			"%s lives at the Sky Roost" % species)
	var spear := GameData.WarriorClass.SPEARMAN
	var javelin := GameData.WarriorClass.JAVELINEER
	var archer := GameData.WarriorClass.ARCHER
	_check(Farming.can_bond_warrior("DEER", 7, spear, 3, 40) and Farming.can_bond_warrior("BOAR", 9, javelin, 5, 40)
		and not Farming.can_bond_warrior("DEER", 6, spear, 3, 0) and not Farming.can_bond_warrior("DEER", 7, spear, 2, 0)
		and not Farming.can_bond_warrior("DEER", 7, archer, 5, 0)
		and not Farming.can_bond_warrior("BOAR", 9, GameData.WarriorClass.BRUTE, 5, 0),
		"Cavalry needs the tribe level, Rank III and a Spearman or Javelineer")
	_check(Farming.can_bond_warrior("TRICERATOPS", 12, spear, 3, 3)
		and not Farming.can_bond_warrior("TRICERATOPS", 12, spear, 3, 4)
		and not Farming.can_bond_warrior("TRICERATOPS", 11, spear, 3, 0),
		"Triceratops cavalry stops at four warriors")
	_check(Farming.can_bond_warrior("TERATORN", 13, archer, 2, 1) and Farming.can_bond_warrior("TERATORN", 13, javelin, 2, 0)
		and not Farming.can_bond_warrior("TERATORN", 13, archer, 2, 2) and not Farming.can_bond_warrior("TERATORN", 13, archer, 1, 0)
		and not Farming.can_bond_warrior("TERATORN", 13, spear, 5, 0) and not Farming.can_bond_warrior("TERATORN", 12, archer, 2, 0),
		"Two Rank II Archers or Javelineers can scout on the teratorn")
	_check(not Farming.can_bond_warrior("MAMMOTH", 14, spear, 5, 0) and not Farming.can_bond_warrior("AZHDARCHID", 14, archer, 5, 0)
		and not Farming.can_bond_warrior("WOLF", 14, spear, 5, 0), "Only the chieftain rides Mammoth and the pterosaur")
	_check(not Farming.is_large_mount("DEER") and not Farming.is_large_mount("BOAR") and not Farming.is_large_mount("TERATORN")
		and Farming.is_large_mount("MAMMOTH") and Farming.is_large_mount("TRICERATOPS") and Farming.is_large_mount("AZHDARCHID"),
		"Mammoth, Triceratops and the pterosaur use the large mount class")
	_check(Farming.flight_time("TERATORN", false) == 240.0 and Farming.flight_time("TERATORN", true) == 360.0
		and Farming.flight_time("AZHDARCHID", true) == 480.0 and Farming.flight_time("DEER", true) == 0.0
		and Farming.RIDING_DRILL_TIME == 600.0, "Flight endurance and the riding drill use the approved times")


func _build(kind: String, point: Vector3) -> Node:
	var player: Node = _state.player_controller
	var stat: Dictionary = GameData.BUILDINGS[kind]
	var stock: Dictionary = _state.factions[0]["resources"]
	var wood: float = stock["wood"]
	player.enter_build_mode(kind)
	player._blueprint_ghost.global_position = point
	# Build refuses trees, rocks and deposits, so a seeded node on the planned spot moves the plot to open ground.
	var start := point
	for ring in range(1, 6):
		if player.blueprint_placement_message().is_empty():
			break
		for step in 8:
			point = start + Vector3(4.0 * ring, 0.0, 0.0).rotated(Vector3.UP, TAU * step / 8.0)
			player._blueprint_ghost.global_position = point
			if player.blueprint_placement_message().is_empty():
				break
	# Placement follows the cursor, so frame the plot and point the cursor at it as a player would.
	var ground: Vector3 = _state.ground_for_overhaul(point)
	var camera: Camera3D = player.camera
	player.camera_pivot.global_position = ground + Vector3.UP * 1.4
	player._update_camera(0.0)
	var cursor := InputEventMouseMotion.new()
	cursor.position = camera.unproject_position(ground)
	cursor.global_position = cursor.position
	root.push_input(cursor)
	player._try_place_blueprint()
	var buildings: Array = _state.get_faction_buildings(0, kind)
	if not _check(buildings.size() == 1, "%s is available to place through Build" % kind):
		return null
	var building: Node = buildings[0]
	_check(not building.is_constructed and is_equal_approx(float(stock["wood"]), wood - float(stat["costs"]["wood"])),
		"%s placement consumes its advertised cost and creates a blueprint" % kind)
	building.advance_construction(building.build_time + 0.1)
	var nav: RefCounted = _state.valley_nav
	_check(building.is_constructed and building._col_shape.disabled and not nav.is_cell_blocked(nav.world_to_cell(point)),
		"%s completes and remains walkable" % kind)
	return building


func _sow_and_tend(field: Node, worker: Node) -> void:
	worker._day_work_routine(2.1)
	_check(field.crop_stage == Farming.CropStage.GROWING and worker._carry_amount == 0.0, "Farmer sows an empty field")
	var before_tending := Farming.CROP_GROW_TIME * 0.375
	field._physics_process(before_tending)
	worker._day_work_routine(1.6)
	_check(field.crop_tended and field.crop_progress > before_tending, "Tending speeds crop growth")
	_check(field._get_active_stage_node().get_node("Crops").visible, "A growing field shows its crop rows")
	var growth: float = field.crop_progress
	_state.set_manual_pause(true)
	field._physics_process(Farming.CROP_GROW_TIME)
	_check(is_equal_approx(float(field.crop_progress), growth), "Crop timers freeze while the campaign is paused")
	_state.set_manual_pause(false)
	_check(Farming.CROP_GROW_TIME == GameData.DAY_LENGTH_SECONDS
		and Farming.PEN_INTERVAL == 120.0 and Farming.MATURITY_TIME == 300.0,
		"Crop, pen and livestock growth use the 20-minute day")


func _verify_crop_jobs() -> void:
	var home: Vector3 = _state.valley_layout.camp_position(0)
	var origin: Vector3 = _state.ground_for_overhaul(home + Vector3(11, 0, 17))
	var faction: Node = _state.faction_controllers[0]
	var camp: Node = faction.spawn_building("CAMPFIRE", origin - Vector3(14, 0, 0))
	_state.factions[0]["is_founded"] = true
	_state.factions[0]["camp_position"] = camp.global_position
	var first: Node = faction.spawn_building("CROP_FIELD", origin)
	var second: Node = faction.spawn_building("CROP_FIELD", origin + Vector3(15, 0, 0))
	var workers: Array[Node] = []
	var starts := [Vector3(-1, 0, 0), Vector3(-2, 0, 4), Vector3(-2, 0, -4)]
	for i in range(starts.size()):
		var worker: Node = faction.spawn_colonist(origin + starts[i], GameData.Lineage.CRAG_BORN,
			GameData.Gender.FEMALE, GameData.Role.FORAGER, false, false, false, ["Ava", "Ena", "Mora"][i])
		_state.assign_player_role(worker, GameData.Role.FARMER)
		worker.set_physics_process(false)
		workers.append(worker)
		worker._day_work_routine(0.05)
	var ava: Node = workers[0]
	var ena: Node = workers[1]
	var mora: Node = workers[2]
	if not _check(first.get_crop_worker() == ava and second.get_crop_worker() == ena and mora._crop_field == null
		and mora._crop_wait == Farming.CropWait.CLAIMED, "Three Farmers take two separate claims and one uses the fallback"):
		return
	var progress: float = first.crop_work
	first.work_crop(mora, Farming.CROP_WORK_TIMES[Farming.CropStage.EMPTY])
	_check(is_equal_approx(first.crop_work, progress), "Crop work advances only for the Farmer who holds the claim")
	_state.set_manual_pause(true)
	first._physics_process(Farming.CROP_RESERVATION_TIME + 1.0)
	_check(first.get_crop_worker() == ava, "Pause freezes a crop claim")
	_state.set_manual_pause(false)

	var drawer: Control = await _open_colony_section("Fields & Herds")
	_check("Ava · Sowing" in drawer._farm_label.text and "Ena · Going to sow" in drawer._farm_label.text,
		"Fields & Herds shows both reserved jobs and their current actions")
	await _capture_crop_jobs("crop-fields")
	drawer = await _open_colony_section("Workforce")
	var workforce: String = drawer._workforce_jobs_label.text
	_check("Sowing · Crop Field 1" in workforce and "Going to sow · Crop Field 2" in workforce
		and "Nearby field jobs claimed" in workforce, "Workforce explains active jobs and field waits")
	await _capture_crop_jobs("crop-workforce", drawer._workforce_jobs_label)

	ava.set_physics_process(true)
	ena.set_physics_process(true)
	for step in range(225):
		await physics_frame
		if first.crop_stage == Farming.CropStage.GROWING and second.crop_work > 0.0:
			break
	ava.set_physics_process(false)
	ena.set_physics_process(false)
	if not _check(first.crop_stage == Farming.CropStage.GROWING and first.get_crop_worker() == null
		and second.crop_work > 0.0 and second.get_crop_worker() == ena,
		"Ava finishes sowing and Ena reaches the farther field with an active claim"):
		return
	_check(_state.assign_player_role(ena, GameData.Role.FORAGER) and second.get_crop_worker() == null
		and ena._crop_field == null, "Changing Ena's role releases her claim immediately")
	mora._day_work_routine(0.05)
	_check(second.get_crop_worker() == mora, "Mora takes the field released by Ena")
	second.take_damage(second.max_hp * 2.0, 5)
	_check(second.is_destroyed and second.get_crop_worker() == null and mora._crop_field == null,
		"Rubble releases its Farmer immediately")

	first._physics_process(Farming.CROP_GROW_TIME)
	_teleport(ava, origin - Vector3(7, 0, 0))
	var wall := StaticBody3D.new()
	var obstacle := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 2.0, 12.0)
	obstacle.shape = box
	wall.add_child(obstacle)
	_state.world_node.add_child(wall)
	wall.global_position = _state.ground_for_overhaul(origin + Vector3(-4, 0, 0)) + Vector3.UP
	ava.set_physics_process(true)
	var hit_wall := false
	for step in range(210):
		await physics_frame
		for index in range(ava.get_slide_collision_count()):
			hit_wall = hit_wall or ava.get_slide_collision(index).get_collider() == wall
		if ava._crop_retry_remaining > 0.0:
			break
	ava.set_physics_process(false)
	ava._day_work_routine(0.05)
	wall.queue_free()
	if not _check(hit_wall and ava._crop_blocked_field == first and ava._crop_wait == Farming.CropWait.BLOCKED
		and first.get_crop_worker() == null, "A physical obstruction expires the claim and starts a retry delay"):
		return
	drawer = await _open_colony_section("Fields & Herds")
	_check("Approach blocked" in drawer._farm_label.text, "Fields & Herds flags the blocked field")
	drawer = await _open_colony_section("Workforce")
	_check("Crop Field 1 approach blocked" in drawer._workforce_jobs_label.text, "Workforce shows why Ava fell back from crop work")
	await _capture_crop_jobs("crop-blocked", drawer._workforce_jobs_label)

	_teleport(mora, origin + Vector3(1, 0, 0))
	mora._day_work_routine(0.05)
	_check(first.get_crop_worker() == mora, "Mora reassigns to the ripe field from a clear approach")
	mora._day_work_routine(Farming.CROP_WORK_TIMES[Farming.CropStage.RIPE])
	var load_amount: float = mora._carry_amount
	var carrier_id: int = mora.unit_id
	_check(first.get_crop_worker() == null and mora._carry_type == "food" and load_amount == 18.0,
		"Harvest frees the field and puts Food in transit")
	drawer.update_live_values()
	_check("Hauling" in drawer._workforce_jobs_label.text and "Food" in drawer._workforce_jobs_label.text,
		"Workforce displays the Food being hauled")
	_state.assign_player_role(ena, GameData.Role.FARMER)
	_teleport(ena, origin + Vector3(2.5, 0, 0))
	ena._day_work_routine(0.25)
	_check(first.get_crop_worker() == ena, "Another Farmer can start sowing while Mora hauls")
	await _verify_crop_jobs_reload(carrier_id, load_amount, first.crop_work)


func _verify_crop_jobs_reload(carrier_id: int, amount: float, work: float) -> void:
	var path := "user://crop-jobs-%d.json" % Time.get_ticks_usec()
	if not _check(_state.save_game(path) and _state.load_game(path), "Save and reload with a field claim and Food in transit"):
		return
	DirAccess.remove_absolute(path)
	var fields: Array = _state.get_faction_buildings(0, "CROP_FIELD", true)
	_check(fields.size() == 1 and fields[0].get_crop_worker() == null and is_equal_approx(fields[0].crop_work, work),
		"Reload restores crop progress with a vacant claim")
	var carrier: Node
	for unit in _state.get_faction_units(0):
		if unit.unit_id == carrier_id:
			carrier = unit
			break
	if not _check(carrier != null and carrier._carry_type == "food" and is_equal_approx(carrier._carry_amount, amount),
		"Reload restores the Farmer's Food cargo"):
		return
	var stock: Dictionary = _state.factions[0]["resources"]
	var prior_food: float = stock["food"]
	var camp: Vector3 = _state.factions[0]["camp_position"]
	_teleport(carrier, camp + Vector3(2, 0, 0))
	carrier._day_work_routine(0.0)
	carrier._day_work_routine(0.0)
	_check(is_equal_approx(float(stock["food"]), prior_food + amount) and carrier._carry_amount == 0.0,
		"Food in transit is credited once after reload")
	await process_frame


func _open_colony_section(section: String) -> Control:
	var hud: Node = _state.hud_controller
	if hud._active_tab != "COLONY":
		_key(KEY_C, true)
		_key(KEY_C, false)
	await process_frame
	var drawer: Control = hud._drawer_views["COLONY"]
	for button in drawer.find_children("*", "Button", true, false):
		if button.get_meta("drawer_focus", "") == "section:" + section:
			button.pressed.emit()
			break
	await process_frame
	return drawer


func _capture_crop_jobs(name: String, focus: Control = null) -> void:
	if _out_dir.is_empty():
		return
	if focus != null:
		var drawer: Control = _state.hud_controller._drawer_views["COLONY"]
		drawer.scroll_host.ensure_control_visible(focus)
	await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(_out_dir.path_join(name + ".png")) == OK, "Capture " + name)


func _verify_taming_and_breeding(pen: Node) -> void:
	var leader: Node = _state.get_faction_leader(0)
	var center: Vector3 = pen.global_position
	var first: Node = _state.world_node._spawn_animal("BOAR", center + Vector3(-8.0, 0, 0))
	var second: Node = _state.world_node._spawn_animal("BOAR", center + Vector3(1.4, 0, 0))
	for animal in [first, second]:
		_teleport(leader, animal.global_position + Vector3(0, 0, 1.4))
		_choose_taming_roll("BOAR", true)
		_key(KEY_E, true)
		_key(KEY_E, false)
		_check(animal.owner_faction == 0 and animal.pen_position == center, "E tames a wild boar and assigns a pen")
	var rejected: Node = _state.world_node._spawn_animal("BOAR", center + Vector3(10, 0, 0))
	_teleport(leader, rejected.global_position + Vector3(0, 0, 2.4))
	_choose_taming_roll("BOAR", false)
	_key(KEY_E, true)
	_key(KEY_E, false)
	_check(rejected.owner_faction == -1 and rejected._target_unit == leader and rejected._tame_cooldown > 0.0,
		"A failed attempt provokes a wild boar")
	_teleport(leader, center + Vector3(8, 0, 6))
	for frame in range(180):
		if first.global_position.distance_to(center) <= Farming.PEN_RADIUS:
			break
		await physics_frame
	_check(first.global_position.distance_to(center) <= Farming.PEN_RADIUS, "Tamed livestock walks into its pen")
	var stock: Dictionary = _state.factions[0]["resources"]
	var food: float = stock["food"]
	stock["food"] = 0.0
	pen._physics_process(Farming.PEN_INTERVAL)
	_check(pen.get_herd().size() == 2 and first.training_feeds == 0, "An unfed herd neither breeds nor trains")
	stock["food"] = food
	pen._physics_process(Farming.PEN_INTERVAL)
	_check(pen.get_herd().size() == 3 and pen.get_herd()[2].maturity_remaining > 0.0,
		"Two fed adults produce a juvenile")
	pen._physics_process(Farming.PEN_INTERVAL)
	_check(pen.get_herd().size() == 4 and first.training_feeds == Farming.MOUNT_TRAINING
		and second.is_trained_mount(0) and not second.can_mount(0),
		"A Level 5 pen breeds and trains adult boars before riding unlocks")
	var hp: float = first.hp
	first.take_damage(20.0, leader, 0)
	_check(is_equal_approx(first.hp, hp), "Owned livestock is protected from friendly attacks")


func _verify_mount_and_reload(field: Node, pen: Node, worker_id: int, path: String) -> void:
	var leader: Node = _state.get_faction_leader(0)
	var player: Node = _state.player_controller
	var herd: Array = pen.get_herd()
	if not _check(not herd.is_empty(), "A herd is available for mount verification"):
		return
	_state.factions[0]["level"] = 9
	_teleport(leader, herd[0].global_position + Vector3(0, 0, 3))
	_key(KEY_E, true)
	_key(KEY_E, false)
	if not _check(player.is_mounted() and leader._mounted and leader._rider_lift > 0.0,
		"E mounts a trained adult with an elevated rider pose"):
		return
	var mounted: Node = player._mounted_animal
	var begin: Vector3 = leader.global_position
	_key(KEY_W, true)
	for frame in range(60):
		await physics_frame
	_key(KEY_W, false)
	_check(leader.global_position.distance_to(begin) > 0.1 and leader.global_position.distance_to(mounted.global_position) < 0.1,
		"Mounted movement drives the leader and boar together")
	_check(player.camera_pivot.global_position.y > leader.global_position.y + 1.45, "The camera frames the mounted rider")
	if not _out_dir.is_empty():
		player.cam_yaw += 68.0
		for frame in range(22):
			await physics_frame
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png(_out_dir.path_join("mounted-leader.png")) == OK, "Write the mounted review")
	var saved_growth: float = field.crop_progress
	var growth_tended: bool = field.crop_tended
	var pen_pos: Vector3 = pen.global_position
	var lead_id: int = leader.unit_id
	_state.factions[0]["level"] = 8
	_check(_state.save_game(path), "Write a growing field, herd and rider to a real save")
	var original := FileAccess.get_file_as_string(path)
	var invalid: Dictionary = JSON.parse_string(original)
	for animal in invalid["wildlife"]:
		if int(animal.get("rider_unit_id", 0)) > 0:
			animal["rider_unit_id"] = lead_id + 9999
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(invalid))
	file.close()
	_check(not _state.load_game(path) and player.is_mounted(), "An invalid rider reference leaves the live campaign intact")
	_verify_legacy_farm_timers(path.get_basename() + "-short-day.json", original)
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(original)
	file.close()
	_check(_state.load_game(path), "Reload a mounted campaign")
	field = _state.get_faction_buildings(0, "CROP_FIELD", true)[0]
	pen = _state.get_faction_buildings(0, "ANIMAL_PEN", true)[0]
	leader = _state.get_faction_leader(0)
	_check(field.crop_stage == Farming.CropStage.GROWING and is_equal_approx(field.crop_progress, saved_growth)
		and field.crop_tended == growth_tended, "Growth stage and tending survive reload")
	_check(pen.global_position.is_equal_approx(pen_pos) and pen.get_herd().size() == herd.size(),
		"The pen and its herd survive reload")
	_check(player.is_mounted() and player._mounted_animal.owner_faction == 0
		and player._mounted_animal.rider_unit_id == lead_id and leader._mounted and _state.factions[0]["level"] == 8,
		"Reload preserves a saved boar rider below the new Level 9 requirement")
	var restored_mount: Node = player._mounted_animal
	_key(KEY_E, true)
	_key(KEY_E, false)
	_check(not player.is_mounted() and restored_mount.rider_unit_id == 0 and not leader._mounted,
		"E dismounts and clears the rider reference")
	_harvest_and_haul(field, worker_id)
	for animal in pen.get_herd():
		animal._physics_process(Farming.MATURITY_TIME)
	var herd_before: int = pen.get_herd().size()
	var food_before: float = _state.factions[0]["resources"]["food"]
	_check(pen.harvest_surplus_livestock() and pen.get_herd().size() == herd_before - 1
		and _state.factions[0]["resources"]["food"] > food_before,
		"A pen can harvest surplus adults while retaining a breeding pair")
	DirAccess.remove_absolute(path)


func _verify_legacy_farm_timers(path: String, original: String) -> void:
	var legacy: Dictionary = JSON.parse_string(original)
	legacy.erase("day_length_seconds")
	for building in legacy["buildings"]:
		match building["building_type"]:
			"CROP_FIELD":
				building["crop_progress"] = 24.0
			"ANIMAL_PEN":
				building["pen_clock"] = 9.0
	for animal in legacy["wildlife"]:
		if float(animal.get("maturity_remaining", 0.0)) > 0.0:
			animal["maturity_remaining"] = 22.5
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not _check(file != null, "Write the short-day farming save fixture"):
		return
	file.store_string(JSON.stringify(legacy))
	file.close()
	var result: Dictionary = _state.read_campaign_save(path)
	DirAccess.remove_absolute(path)
	if not _check(result.has("data"), "Read the original Crown Ridges crop and herd timers"):
		return
	var data: Dictionary = result["data"]
	var field_found := false
	var pen_found := false
	var juvenile_found := false
	for building in data["buildings"]:
		match building["building_type"]:
			"CROP_FIELD":
				field_found = is_equal_approx(float(building["crop_progress"]), Farming.CROP_GROW_TIME * 0.5)
			"ANIMAL_PEN":
				pen_found = is_equal_approx(float(building["pen_clock"]), Farming.PEN_INTERVAL * 0.5)
	for animal in data["wildlife"]:
		if float(animal.get("maturity_remaining", 0.0)) > 0.0:
			juvenile_found = is_equal_approx(float(animal["maturity_remaining"]), Farming.MATURITY_TIME * 0.5)
	_check(field_found and pen_found and juvenile_found, "Older farm timers keep their fraction of a crop or livestock cycle")


func _harvest_and_haul(field: Node, worker_id: int) -> void:
	var farmer: Node = null
	for unit in _state.get_faction_units(0):
		if unit.unit_id == worker_id:
			farmer = unit
			break
	if not _check(farmer != null and farmer.role == GameData.Role.FARMER, "The assigned Farmer survives reload"):
		return
	field._physics_process(Farming.CROP_GROW_TIME)
	_check(field.crop_stage == Farming.CropStage.RIPE, "An established field reaches harvest")
	_teleport(farmer, field.global_position + Vector3(1, 0, 0))
	farmer._day_work_routine(2.6)
	_check(field.crop_stage == Farming.CropStage.EMPTY and farmer._carry_type == "food" and farmer._carry_amount == 24.0,
		"Farmer harvests the tended crop into a load")
	var stock: Dictionary = _state.factions[0]["resources"]
	var food: float = stock["food"]
	var camp: Vector3 = _state.factions[0]["camp_position"]
	_teleport(farmer, camp + Vector3(2, 0, 0))
	farmer._day_work_routine(0.1)
	_check(is_equal_approx(float(stock["food"]), food + 24.0) and farmer._carry_amount == 0.0,
		"The Farmer hauls the crop to camp and credits the food once")


## Moves a mount plot along +Z until the pen, the animal and the ride east are clear of solid trees and rocks.
func _open_ride_plot(plot: Vector3) -> Vector3:
	for attempt in range(40):
		var clear := true
		for step in range(-3, 10):
			if not _state.world_node.footprint_obstruction(plot + Vector3(step * 2.0, 0, 0), 2.5).is_empty():
				clear = false
				break
		if clear:
			return plot
		plot.z += 4.0
	return plot


func _verify_mount_roster() -> void:
	var plot := Vector3(99, 0, 100)
	var previous_speed := 0.0
	var valley_species := {}
	for wildlife in _state.wildlife_container.get_children():
		valley_species[wildlife.animal_type] = true
	for species: String in MOUNT_SPEEDS:
		_check(valley_species.has(species), "%s is available in the campaign valley" % species)
		var required_level: int = MOUNT_LEVELS[species]
		_state.factions[0]["level"] = required_level - 1
		var leader: Node = _state.get_faction_leader(0)
		var player: Node = _state.player_controller
		var faction: Node = _state.faction_controllers[0]
		plot = _open_ride_plot(plot)
		var pen: Node = faction.spawn_building("ANIMAL_PEN", plot)
		var animal: Node = _state.world_node._spawn_animal(species, plot + Vector3(2.2, 0, 0))
		plot.z += 16.0
		_teleport(leader, animal.global_position + Vector3(0, 0, 2.0))
		_choose_taming_roll(species, true)
		_key(KEY_E, true)
		_key(KEY_E, false)
		_check(animal.owner_faction == 0 and animal.pen_position == pen.global_position, "%s can be tamed through E" % species)
		pen._physics_process(Farming.PEN_INTERVAL)
		_key(KEY_E, true)
		_key(KEY_E, false)
		_check(animal.training_feeds == 1 and not player.is_mounted(), "%s needs both feedings" % species)
		pen._physics_process(Farming.PEN_INTERVAL)
		if not _check(animal.is_trained_mount(0), "%s trains through normal pen feeding" % species):
			continue
		animal._refresh_interaction_label()
		_key(KEY_E, true)
		_key(KEY_E, false)
		_check(not player.is_mounted() and animal._interaction_label.text.ends_with("Mount at Tribal Level %d" % required_level),
			"E and the herd prompt respect the %s riding level" % species)
		_state.factions[0]["level"] = required_level

		_key(KEY_C, true)
		_key(KEY_C, false)
		_key(KEY_E, true)
		_key(KEY_E, false)
		_check(not player.is_mounted(), "The Colony drawer blocks mounting")
		_key(KEY_C, true)
		_key(KEY_C, false)
		_key(KEY_E, true)
		_key(KEY_E, false)
		if not _check(player.is_mounted() and player._mounted_animal == animal, "E mounts the trained %s" % species):
			continue
		var hud: Node = _state.hud_controller
		var prefs: Node = root.get_node("Preferences")
		_check(hud._blessing_label.text == "%s  ·  [%s] Gallop  ·  [%s] Dismount" % [
			animal.animal_name, prefs.keybind_text("sprint_gallop"), prefs.keybind_text("interact")],
			"The HUD immediately names the active mount and shows its gallop and dismount controls")

		# The last mount died under the chieftain, so let the fall wear off.
		for frame in range(120):
			if not leader.is_staggered():
				break
			await physics_frame
		player.cam_yaw = -90.0
		leader._mount_steering.heading = deg_to_rad(-90.0)
		var start: Vector3 = leader.global_position
		_key(KEY_W, true)
		var early := 0.0
		for frame in range(150):
			await physics_frame
			var pace: Vector3 = leader.get_real_velocity()
			var pace_speed := Vector2(pace.x, pace.z).length()
			if frame == 11:
				early = pace_speed
			if absf(pace_speed / leader.move_speed - float(MOUNT_SPEEDS[species])) < 0.002:
				break
		_key(KEY_W, false)
		_check(early > 0.6 and early <= Farming.MOUNT_ACCELERATION * 0.25, "%s gathers speed at the mount acceleration" % species)
		var speed: Vector3 = leader.get_real_velocity()
		var ground_speed := Vector2(speed.x, speed.z).length()
		var ratio: float = ground_speed / leader.move_speed
		_check(absf(ratio - float(MOUNT_SPEEDS[species])) < 0.002 and ground_speed > previous_speed
			and leader.global_position.distance_to(start) > 0.75, "%s moves at its unique mounted speed (%.3fx)" % [species, ratio])
		previous_speed = ground_speed
		_check(leader.global_position.is_equal_approx(animal.global_position) and leader._rider_lift > 0.0
			and leader._collider.shape == animal.get_mount_shape() and animal._collider.disabled,
			"%s carries the rider with its own collision capsule" % species)
		print("MOUNT %s: %.2f m/s (%.0f%% of walking speed)" % [species, ground_speed, ratio * 100.0])

		if not _out_dir.is_empty():
			await _capture_mount(player, hud, species)
		var livestock_id: int = animal.livestock_id
		if not _check(_state.save_game() and _state.load_game(), "%s round-trips through a campaign save" % species):
			continue
		leader = _state.get_faction_leader(0)
		animal = player._mounted_animal
		if not _check(player.is_mounted() and animal.animal_type == species and animal.rider_unit_id == leader.unit_id
				and livestock_id > 0 and animal.livestock_id == livestock_id,
			"Campaign load restores the %s and its rider" % species):
			continue
		_key(KEY_E, true)
		_key(KEY_E, false)
		await physics_frame
		_check(not player.is_mounted() and animal.rider_unit_id == 0 and not animal._collider.disabled
			and leader._collider.shape == leader._foot_shape and leader.global_position.distance_to(animal.global_position) > 1.0,
			"E dismounts the %s into clear space and restores both collision shapes" % species)
		if species == "MAMMOTH":
			_key(KEY_E, true)
			_key(KEY_E, false)
			if _check(player._mounted_animal == animal, "The leader can mount again after dismounting"):
				animal.take_damage(animal.hp + 1.0, null, 5)
				_check(not player.is_mounted() and not leader._mounted and animal.rider_unit_id == 0,
					"Losing a mount immediately releases the rider")
				_check(hud._blessing_label.text.begins_with("[Q] Blessing"),
					"Losing a mount immediately restores the blessing hint")


func _verify_title_continue() -> void:
	var title: Node = load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	title._show_main_menu()
	if _check(not title._continue.disabled, "Continue finds the save with a mounted leader"):
		title._continue.pressed.emit()
		for frame in range(6):
			await process_frame
		var player: Node = _state.player_controller
		_check(_state.game_active and player != null and player.is_mounted() and player._mounted_animal.animal_type == "DEER",
			"Continue mounts a fresh campaign with the saved deer and rider")
	root.remove_child(title)
	title.queue_free()
	await process_frame


func _capture_mount(player: Node, hud: Node, species: String) -> void:
	var preferences := root.get_node("Preferences")
	player.cam_yaw -= 72.0
	player.target_cam_distance = 8.5
	preferences.set_value("ui_scale", 1.1)
	for frame in range(22):
		await physics_frame
	await RenderingServer.frame_post_draw
	var hud_rect: Rect2 = hud._squad_bar.get_global_rect()
	_check(root.get_visible_rect().encloses(hud_rect), "The mounted HUD fits at maximum interface scale")
	_check(root.get_texture().get_image().save_png(_out_dir.path_join("mount-%s.png" % species.to_lower())) == OK,
		"Write the %s mount review" % species)
	preferences.set_value("ui_scale", 0.9)
	await process_frame
	_check(root.get_visible_rect().encloses(hud._squad_bar.get_global_rect()), "The mounted HUD fits at minimum interface scale")
	preferences.set_value("ui_scale", 1.0)
	player.target_cam_distance = 12.0


func _choose_taming_roll(species: String, success: bool) -> void:
	for value in range(100):
		seed(value)
		if (randf() < Farming.TAME_CHANCES[species]) == success:
			seed(value)
			return


func _teleport(unit: Node, point: Vector3) -> void:
	unit.global_position = point
	_state.spatial_index.update_unit(unit)


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _check(condition: bool, caption: String) -> bool:
	_checks += 1
	if not condition:
		_failures += 1
		push_error(caption)
	return condition
