extends SceneTree
## Reproducible Forward+ capture and scripted Awakening-to-Sunbough playthrough.

const Data = preload("res://scripts/core/game_data.gd")
const Guide = preload("res://scripts/core/awakening_guide.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const World = preload("res://scripts/core/overhaul_world_layout.gd")
const TimeHarness = preload("res://scripts/tools/time_harness.gd")
const CAMPAIGN_SEED := 147
const FOREST_ENTRY_M := 1180.0
const GV_ASSET_COUNT := 32
const PHOTOS := [
	["home-command", "home", Vector2(127, -72), Vector2(106, -92), 16.0, 9.1],
	["home-eye", "home", Vector2(33, -80), Vector2(-115, -56), 1.68, 10.3],
	["home-vista", "home", Vector2(-72, 18), Vector2(-380, -68), 22.0, 12.5],
	["home-dusk", "home", Vector2(119, -69), Vector2(110, -90), 4.7, 18.3],
	["home-hearth-stones", "home", Vector2(521, -81), Vector2(514, -91), 3.4, 10.5],
	["home-ford", "home", Vector2(-150, -35), Vector2(-284, -32), 8.5, 15.6],
	["forest-command", "forest", Vector2(-1584, -554), Vector2(-1610, -585), 22.0, 9.1],
	["forest-eye", "forest", Vector2(-1333, -470), Vector2(-1455, -523), 1.68, 10.3],
	["forest-vista", "forest", Vector2(-1164, -409), Vector2(-1560, -561), 31.0, 13.8],
	["forest-dusk", "forest", Vector2(-1597, -554), Vector2(-1611, -585), 4.7, 18.3],
	["forest-dawnroot", "forest", Vector2(-1512, -329), Vector2(-1520, -351), 4.1, 10.5],
	["forest-approach", "forest", Vector2(-1469, -535), Vector2(-1575, -573), 2.3, 15.6],
]

var _game: Node
var _main: Node3D
var _world: Node
var _pc: Node
var _hud: Control
var _leader: CharacterBody3D
var _layout: Layout
var _road: PackedVector2Array
var _out := ""
var _failures := 0
var _proof: Array[Dictionary] = []
var _photo_camera: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace(String.chr(92), "/").rstrip("/")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out = arg.trim_prefix("--out-dir=").replace(String.chr(92), "/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace(String.chr(92), "/").begins_with(scratch + "/") \
			or not _out.is_absolute_path() or DirAccess.make_dir_recursive_absolute(_out) != OK \
			or RenderingServer.get_rendering_device() == null:
		push_error("Use Forward+ with a fresh QA APPDATA and an absolute --out-dir.")
		quit(1)
		return
	var require_promotion := "--require-promotion" in OS.get_cmdline_user_args()
	if require_promotion and not _check_promotion_resources():
		quit(1)
		return
	_game = root.get_node("GameState")
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await process_frame
	seed(17394)
	if not _check(_game.start_new_campaign("Edda", "Roadkeepers", Data.Lineage.CRAG_BORN,
			Layout.DEFAULT_ID, true, CAMPAIGN_SEED), "Awakening mounts Crown Ridges"):
		quit(1)
		return
	_world = _game.world_node
	_pc = _game.player_controller
	_hud = _game.hud_controller
	_leader = _game.get_faction_leader(0)
	_layout = _game.valley_layout
	_road = _layout.source.item_by_id(_layout.source.routes, "home_forest_main")["line"]
	var dressing: Node = _world._regional_dressing
	print("GV dressing models=%d instances=%d ambience=%d" % [
		dressing.imported_models, dressing.placed_instances, dressing._ambience.size()])
	if require_promotion:
		_check(dressing.imported_models >= 6 and dressing.placed_instances > 0,
			"The campaign places the six GV dressing models among %d imported models" % dressing.imported_models)
		var home_audio: AudioStreamPlayer = dressing._ambience.get("home")
		var forest_audio: AudioStreamPlayer = dressing._ambience.get("forest")
		_check(home_audio != null and home_audio.stream.loop and forest_audio != null and forest_audio.stream.loop,
			"The campaign mounts both imported regional ambience loops")
	if "--gallery-only" in OS.get_cmdline_user_args():
		await _gallery()
	else:
		await _playthrough()
	var report := FileAccess.open(_out.path_join("review.json"), FileAccess.WRITE)
	if report != null:
		report.store_string(JSON.stringify({"seed": CAMPAIGN_SEED, "checks": _proof, "failures": _failures}, "\t"))
		report.close()
	_game.end_campaign()
	root.remove_child(_main)
	_main.queue_free()
	await process_frame
	if _failures == 0:
		print("GV REVIEW PASSED (%d checks)" % _proof.size())
	quit(0 if _failures == 0 else 1)


func _check_promotion_resources() -> bool:
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://gv-assets.json"))
	if not _check(manifest is Dictionary and manifest.get("mode") == "promotion candidate",
			"The candidate uses the GV promotion archive"):
		return false
	var assets: Array = manifest.get("staged_assets", [])
	if not _check(assets.size() == GV_ASSET_COUNT, "The candidate lists all 32 reviewed assets"):
		return false
	for item: Dictionary in assets:
		var relative_path: String = item["destination"]
		var resource_path := "res://" + relative_path
		var bytes_match: bool = FileAccess.get_sha256(resource_path) == item["sha256"]
		var loaded := ResourceLoader.load(resource_path)
		var usable := false
		if loaded is PackedScene and relative_path.ends_with(".glb"):
			var model: Node = loaded.instantiate()
			usable = model is MeshInstance3D or not model.find_children("*", "MeshInstance3D").is_empty()
			model.free()
		elif loaded is AudioStreamOggVorbis and relative_path.ends_with(".ogg"):
			usable = loaded.get_length() > 0.0
		_check(bytes_match and usable, "Reviewed resource loads: " + relative_path)
	return _failures == 0


func _gallery() -> void:
	_game.colony_simulation.auto_hysteresis = false
	if not await _opening(false):
		return
	_hud.hide()
	_hud.process_mode = Node.PROCESS_MODE_DISABLED
	_game.set_process(false)
	_pc.set_physics_process(false)
	for actor in _game.units_container.get_children() + _game.wildlife_container.get_children():
		actor.set_physics_process(false)
	for controller in _game.faction_controllers.values():
		controller.set_process(false)
	_photo_camera = Camera3D.new()
	_photo_camera.far = _layout.camera_far
	_photo_camera.fov = 64.0
	_main.add_child(_photo_camera)
	_photo_camera.make_current()
	for shot in PHOTOS:
		var from: Vector2 = shot[2]
		var target: Vector2 = shot[3]
		var eye: bool = str(shot[0]).ends_with("-eye")
		if eye:
			_place(_leader, _layout.at(from))
			var heading := target - from
			_pc.cam_yaw = rad_to_deg(atan2(-heading.x, -heading.y))
			_pc.set_first_person(true)
			_pc.camera.make_current()
			_pc._update_camera(0.0)
		else:
			_pc.set_first_person(false)
			_place(_leader, _layout.at(target))
			_photo_camera.make_current()
			_photo_camera.global_position = _layout.at(from) + Vector3.UP * float(shot[4])
			_photo_camera.look_at(_layout.at(target) + Vector3.UP * 1.8)
		_game.time_of_day = shot[5]
		await _settle_terrain()
		await _capture(shot[0])


func _opening(record: bool) -> bool:
	await _settle_terrain()
	if record:
		await _beat("01-awakening", 50)
	for i in range(5):
		var recruits: Array = _game.get_faction_units(-1)
		if recruits.is_empty():
			break
		recruits.sort_custom(func(a: Node3D, b: Node3D) -> bool:
			return a.global_position.distance_squared_to(_leader.global_position) < b.global_position.distance_squared_to(_leader.global_position))
		var nearest: Node3D = recruits[0]
		var target := nearest.global_position
		_place(_leader, target + Vector3.FORWARD * 5.0)
		_key(KEY_E)
		await _frames(3)
	var recruited: Array = _game.get_faction_units(0).filter(func(unit): return not unit.is_leader)
	if not _check(recruited.size() >= 3 and _game.tutorial_step == 2, "E recruits the Awakening party"):
		return false

	var camp: Vector3 = _layout.camp_position(0)
	_place(_leader, camp)
	await _frames(5)
	if not await _build("Place Campfire", Vector2(root.size) * Vector2(0.53, 0.44)):
		return false
	if not _check(_game.has_building(0, "CAMPFIRE", true) and _game.tutorial_step == 3, "Build drawer and left click found the village"):
		return false
	if record:
		await _beat("02-first-campfire", 50)

	var guide: Dictionary = Guide.get_objective_target(_game)
	var harvest: Vector3 = guide["position"]
	_place(_leader, harvest + Vector3.BACK * 1.3)
	_key(KEY_E)
	_game.assign_player_role(recruited[0], Data.Role.BUILDER_CRAFTER)
	await _frames(5)
	if not _check(_game.tutorial_step == 4, "Harvest and assign a builder through campaign rules"):
		return false
	var founded: Vector3 = _game.factions[0]["camp_position"]
	_place(_leader, founded + Vector3(14.0, 0.0, 6.0))
	await _frames(7)
	if not await _build("Place Blueprint", Vector2(root.size) * Vector2(0.55, 0.45)):
		return false
	var huts: Array = _game.get_faction_buildings(0, "SLEEPING_HUT", false)
	if not _check(not huts.is_empty(), "Place the Sleeping Hut blueprint"):
		return false
	var hut: Node3D = huts[0]
	_place(_leader, hut.global_position + Vector3.BACK * 1.8)
	for attempt in range(12):
		_pc._harvest_cd = 0.0
		_key(KEY_E)
		await _frames(2)
		if hut.is_constructed:
			break
	if not _check(hut.is_constructed and _game.tutorial_step == 5, "E completes the Sleeping Hut"):
		return false
	await _frames(8)
	_click(Vector2(root.size) * Vector2(0.73, 0.41), Vector2(38.0, 0.0))
	await _frames(4)
	_key(KEY_F)
	_key(KEY_G)
	_key(KEY_1)
	await _frames(4)
	if not _check(_game.tutorial_completed, "Melee practice, javelin and Follow complete Awakening"):
		return false
	if record:
		await _beat("03-awakening-complete", 65)
	return true


func _build(action: String, position: Vector2) -> bool:
	_key(KEY_B)
	await _frames(4)
	var button := _button(_hud._drawer_content, action)
	if not _check(button != null and not button.disabled, "Build drawer offers %s" % action):
		return false
	button.pressed.emit()
	await _frames(4)
	_click(position)
	await _frames(6)
	return true


func _playthrough() -> void:
	if not await _opening(true):
		return
	var party: Array = _game.get_faction_units(0).filter(func(unit): return not unit.is_leader)
	var fighters: Array[Node3D] = []
	for i in range(1, party.size()):
		var unit: Node3D = party[i]
		if _game.assign_player_role(unit, Data.Role.WARRIOR, Data.WarriorClass.SPEARMAN):
			fighters.append(unit)
	_check(fighters.size() >= 2, "At least two recruited warriors take warband roles")
	_game.combat_command_system.issue_player_order(Data.SquadOrder.FOLLOW)
	_place(_leader, _layout.at(_road[0]) + Vector3(0, 0, -8))
	_key(KEY_M)
	await _frames(8)
	_check(_hud._world_map.visible, "M opens the World Map before departure")
	await _beat("04-world-map", 85)
	_key(KEY_M)
	_place(_leader, _layout.at(_road[0]))
	if not await _walk_main_road():
		return
	await _beat("05-sunbough-arrival", 60)

	# The recording cuts from the forest road to the outer camp approach.
	_place(_leader, _layout.at(World.point_at_distance(_road, World.line_length(_road) - 32.0)))
	_game.colony_simulation.step_hysteresis(_game)
	await _settle_terrain()
	var rival: Node3D = _game.get_faction_leader(2)
	if not _check(is_instance_valid(rival), "Sun-Stalkers are live on arrival"):
		return
	_place(_leader, rival.global_position + Vector3.BACK * 3.65)
	_key(KEY_E)
	await _frames(5)
	if not _check(_hud._active_tab == "DIPLOMACY" and _game.factions[0].get("xp_milestones", {}).has("contact:2"),
			"E opens Sun-Stalkers diplomacy and grants first-contact XP"):
		return
	await _beat("06-first-contact", 105)
	_key(KEY_ESCAPE)

	var shrine_id := _forest_shrine()
	if not _check(not shrine_id.is_empty(), "A selected shrine is reachable in Sunbough Forest"):
		return
	var interaction: Vector3 = _world.shrine_interact_position(shrine_id)
	_place(_leader, interaction)
	_muster(fighters, interaction)
	await _settle_terrain()
	_key(KEY_E)
	await _frames(5)
	var card: Control = _hud._overlays._confirmation
	if not _check(is_instance_valid(card), "E opens the shrine danger and reward card"):
		return
	await _beat("07-shrine-offer", 90)
	var activate := _button(card, "Activate Shrine")
	if not _check(activate != null, "Confirmation offers Activate Shrine"):
		return
	activate.pressed.emit()
	if not _check(_game.shrines.active.get("id") == shrine_id, "Confirm starts the selected encounter"):
		return
	_game.combat_command_system.issue_player_order(Data.SquadOrder.CHARGE)
	await _beat("08-shrine-battle", 60)
	var terms: Dictionary = _game.shrines.active.get("terms", {})
	if not terms.is_empty():
		await _fight(shrine_id, interaction, maxf(34.0, float(_game.shrines.active.get("remaining", 0.0)) + 3.0))
	_check(_game.shrines.active.is_empty(), "Shrine encounter resolves")
	var won: bool = _game.shrines.sites[shrine_id]["clears"] > 0
	_check(won, "The live warband earns the shrine victory")
	await _beat("09-shrine-result", 80)

	if not is_instance_valid(_leader) or _leader.is_dead:
		return
	await _skirmish(fighters)


func _forest_shrine() -> String:
	var candidates: Array[Dictionary] = []
	for site in _layout.source.shrine_candidates:
		if site["region"] == "forest" and _game.shrines.sites.has(site["id"]):
			candidates.append(site)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return World.distance_to_line(a["at"], _road) < World.distance_to_line(b["at"], _road))
	if candidates.is_empty():
		return ""
	return candidates[0]["id"]


func _walk_main_road() -> bool:
	var length := World.line_length(_road)
	var finish := FOREST_ENTRY_M
	var target := 3.0
	var steps := 0
	var bypass := Vector2.INF
	var last := _road[0]
	var attempts := 0
	TimeHarness.apply_time_scale(10.0)
	var ticks := TimeHarness.base_physics_ticks()
	_hold_key(KEY_W, true)
	while steps < 230 * ticks:
		var point := Vector2(_leader.global_position.x, _leader.global_position.z)
		var gap := World.point_at_distance(_road, target) - point
		if bypass != Vector2.INF and point.distance_to(bypass) <= 0.85:
			bypass = Vector2.INF
		if bypass != Vector2.INF:
			gap = bypass - point
		elif gap.length() <= 1.2:
			if target >= finish:
				break
			target = minf(finish, target + 5.0)
			gap = World.point_at_distance(_road, target) - point
		if steps > 0 and steps % ticks == 0:
			if point.distance_to(last) < 0.55:
				var direction := gap.normalized()
				var side := 1.0 if attempts % 2 == 0 else -1.0
				bypass = point + direction * 1.9 + direction.orthogonal() * side * 1.65
				gap = bypass - point
				attempts += 1
			last = point
		_pc.cam_yaw = rad_to_deg(atan2(-gap.x, -gap.y))
		await physics_frame
		steps += 1
	_hold_key(KEY_W, false)
	TimeHarness.restore_time_scale()
	print("GV road %.1f m of %.1f m, %.2f simulated s, %d steering recoveries" % [
		target, length, float(steps) / ticks, attempts])
	var remaining := Vector2(_leader.global_position.x, _leader.global_position.z).distance_to(World.point_at_distance(_road, finish))
	return _check(remaining < 2.0 and not _leader.is_dead, "Walk the main road across the river and into Sunbough Forest")


func _fight(shrine_id: String, center: Vector3, timeout: float) -> void:
	var max_frames := ceili(timeout * 60)
	for step in range(max_frames):
		if _game.shrines.active.get("id") != shrine_id or not is_instance_valid(_leader) or _leader.is_dead:
			break
		if step % 40 == 0:
			_game.combat_command_system.issue_player_order(Data.SquadOrder.CHARGE)
		var enemies: Array = _game.shrines.active.get("enemies", [])
		var target: Node3D
		var near := INF
		for enemy in enemies:
			if not is_instance_valid(enemy) or enemy.is_dead or enemy.get("is_wounded") == true:
				continue
			var dist: float = _leader.global_position.distance_squared_to(enemy.global_position)
			if dist < near:
				target = enemy
				near = dist
		if target != null:
			var aim := target.global_position - _leader.global_position
			_pc.cam_yaw = rad_to_deg(atan2(-aim.x, -aim.z))
			# Allow the party to hold the line while the chieftain uses live melee input.
			_hold_key(KEY_W, near > 2.8 ** 2 and _leader.global_position.distance_to(center) < 34.0)
			if near <= 4.6 ** 2 and step % 36 == 0:
				_click(Vector2(root.size) * Vector2(0.5, 0.5), Vector2(40.0, 0.0))
		else:
			_hold_key(KEY_W, false)
		await physics_frame
	_hold_key(KEY_W, false)


func _skirmish(fighters: Array[Node3D]) -> void:
	# Place a small patrol outside the settlement so the encounter has a readable scale.
	var line_end := World.line_length(_road)
	var point := _layout.at(World.point_at_distance(_road, line_end - 242.0))
	_place(_leader, point)
	_muster(fighters, point)
	var patrol: Array[Node3D] = []
	var rival_controller: Node = _game.faction_controllers[2]
	for i in range(3):
		patrol.append(rival_controller.spawn_colonist(point + Vector3(-8, 0, (i - 1) * 2.8),
			Data.Lineage.STALKER, Data.Gender.MALE, Data.Role.WARRIOR))
	_game.combat_command_system.declare_war(2)
	_game.combat_command_system.issue_player_order(Data.SquadOrder.CHARGE)
	_pc.cam_yaw = 90.0
	var base_hp := _patrol_health(patrol)
	await _frames(8)
	await _capture("10-road-skirmish")
	for step in range(420):
		if not is_instance_valid(_leader) or _leader.is_dead:
			break
		var target: Node3D
		var distance := INF
		for unit in patrol:
			if is_instance_valid(unit) and not unit.is_dead and not unit.is_wounded:
				var next_distance := _leader.global_position.distance_squared_to(unit.global_position)
				if next_distance < distance:
					distance = next_distance
					target = unit
		if target == null:
			break
		var aim: Vector3 = target.global_position + Vector3.UP * 1.15 - (_leader.global_position + Vector3.UP * _leader.get_eye_height())
		_pc.cam_yaw = rad_to_deg(atan2(-aim.x, -aim.z))
		_hold_key(KEY_W, distance > 2.65 ** 2)
		if step % 105 == 0 and distance > 3.6 ** 2:
			_pc.set_first_person(true)
			_pc.fp_pitch = rad_to_deg(atan2(aim.y, Vector2(aim.x, aim.z).length()))
			_pc._update_camera(0.0)
			_key(KEY_F)
		elif step % 35 == 0 and distance < 4.6 ** 2:
			_click(Vector2(root.size) * Vector2(0.5, 0.46), Vector2(39, 0))
		if step == 70:
			_pc.set_first_person(false)
		await physics_frame
	_hold_key(KEY_W, false)
	if is_instance_valid(_leader) and not _leader.is_dead:
		_pc.set_first_person(false)
	_check(_patrol_health(patrol) < base_hp, "The chieftain or warband lands a live hit on the Sun-Stalkers patrol")
	await _frames(35)


func _patrol_health(patrol: Array[Node3D]) -> float:
	var hp := 0.0
	for unit in patrol:
		if is_instance_valid(unit):
			hp += maxf(0.0, unit.hp)
	return hp


func _muster(fighters: Array[Node3D], center: Vector3) -> void:
	for i in fighters.size():
		var unit := fighters[i]
		if is_instance_valid(unit) and not unit.is_dead:
			_place(unit, center + Vector3((i - 1) * 1.7, 0, 3.0))


func _place(unit: CharacterBody3D, at: Vector3) -> void:
	var pos: Vector3 = _game.ground_for_overhaul(at) + Vector3.UP * 0.04
	if unit == _leader:
		_world._terrain.prepare_spawn_floor(pos)
	unit.global_position = pos
	unit.velocity = Vector3.ZERO
	_game.spatial_index.update_unit(unit)
	if unit == _leader:
		_pc.camera_pivot.global_position = _pc._get_third_person_pivot()
		_pc._update_camera(0.0)


func _settle_terrain() -> void:
	for i in range(160):
		await process_frame
		if i > 4 and _world._terrain.pending() == 0:
			return


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _beat(label: String, hold: int) -> void:
	await _capture(label)
	await _frames(hold)


func _capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(_out.path_join(label + ".png"))
	_check(error == OK, "Capture " + label)


func _button(scope: Node, label: String) -> Button:
	for candidate in scope.find_children("*", "Button", true, false):
		var button := candidate as Button
		if button.text.to_lower() == label.to_lower() and button.is_visible_in_tree():
			return button
	return null


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)


func _hold_key(code: Key, pressed: bool) -> void:
	if Input.is_key_pressed(code) == pressed:
		return
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _click(at: Vector2, drag: Vector2 = Vector2.ZERO) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at + (Vector2.ZERO if pressed else drag)
		event.global_position = event.position
		event.pressed = pressed
		root.push_input(event, true)
		if pressed and drag != Vector2.ZERO:
			var motion := InputEventMouseMotion.new()
			motion.position = at + drag
			motion.global_position = motion.position
			motion.relative = drag
			motion.button_mask = MOUSE_BUTTON_MASK_LEFT
			root.push_input(motion, true)


func _check(ok: bool, label: String) -> bool:
	_proof.append({"pass": ok, "check": label})
	if ok:
		print("PASS ", label)
	else:
		_failures += 1
		push_error("FAIL " + label)
	return ok
