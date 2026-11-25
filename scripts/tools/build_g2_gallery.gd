extends SceneTree
## Captures the live blockout and times the authored roads with the campaign controller.

const Layout = preload("res://scripts/core/world_layout.gd")
const TravelTime = preload("res://scripts/tools/travel_time.gd")
const TimeHarness = preload("res://scripts/tools/time_harness.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const WorldLayout = preload("res://scripts/core/overhaul_world_layout.gd")
const TEMPLATE := "res://tools/world_layout/g2_gallery.html"
const APPROACH_M := 28.0
const ARRIVAL_M := 0.75
const TOLERANCE := 0.10
const REGION_VIEWS := {
	"shore": [Vector2(1992, 82), Vector2(2240, 155)],
	"badlands": [Vector2(-617, 2780), Vector2(-485, 2850)],
	"canyon": [Vector2(1189, 1263), Vector2(1290, 1190)],
	"peaks": [Vector2(-1303, -1881), Vector2(-1100, -1530)],
	"marsh": [Vector2(1680, 1195), Vector2(2060, 1350)],
}

var _game: Node
var _main: Node
var _player: Node
var _leader: CharacterBody3D
var _world: Node3D
var _terrain: Node3D
var _camera: Camera3D
var _layout: Layout
var _out := ""
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _arg(prefix: String) -> String:
	for option in OS.get_cmdline_user_args():
		if option.begins_with(prefix):
			return option.trim_prefix(prefix).replace("\\", "/")
	return ""


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	_out = _arg("--out-dir=")
	if (scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/")
			or not _out.is_absolute_path() or DirAccess.make_dir_recursive_absolute(_out) != OK):
		push_error("Set isolated APPDATA and CHRIST_FALLOW_QA_APPDATA and an absolute --out-dir.")
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	var captures := not "--timed-only" in args
	var timing := not "--capture-only" in args
	if captures and DisplayServer.get_name() == "headless":
		push_error("G2 captures require the Forward+ renderer.")
		quit(1)
		return

	_game = root.get_node("GameState")
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	seed(17394)
	if not _game.start_new_campaign("Enoch", "Crown Ridges Review", GameData.Lineage.CRAG_BORN):
		quit(1)
		return
	_layout = _game.valley_layout
	_player = _game.player_controller
	_leader = _game.get_faction_leader(0)
	_world = _game.world_node
	_terrain = _world.get_node("Terrain/Chunks")
	_freeze_background()
	var roads := _layout.source.routes.filter(func(road: Dictionary) -> bool: return road["kind"] != "alternate")
	if captures:
		await _capture_world(roads)
	if timing:
		var measured := await _time_roads(roads)
		if not _arg("--road=").is_empty():
			var previous := _read_timings()
			previous.merge(measured, true)
			measured = previous
		_write("travel.json", JSON.stringify(measured, "  "))
	_write_gallery(roads)
	_game.end_campaign()
	_main.queue_free()
	await process_frame
	if _failures == 0:
		print("G2 BLOCKOUT VERIFICATION PASSED")
	quit(0 if _failures == 0 else 1)


func _freeze_background() -> void:
	_game.skip_awakening_guide()
	_game.set_map_fog_enabled(false)
	_game.hud_controller.hide()
	_game.time_of_day = 10.0
	_game.set_process(false)
	_leader.set_physics_process(false)
	for actor in _game.units_container.get_children() + _game.wildlife_container.get_children():
		if actor != _leader:
			actor.process_mode = Node.PROCESS_MODE_DISABLED
	for controller in _game.faction_controllers.values():
		controller.process_mode = Node.PROCESS_MODE_DISABLED
	_player.set_physics_process(false)


func _capture_world(roads: Array[Dictionary]) -> void:
	_camera = Camera3D.new()
	_camera.far = _layout.camera_far
	_main.add_child(_camera)
	_camera.make_current()
	await _overhead("world", _layout.source.bounds())
	for region in _layout.source.regions:
		var key := "region-" + str(region["id"])
		var center: Vector2 = region["at"]
		await _overhead(key, _bounds_for(region["outline"]))
		var view: Array = REGION_VIEWS.get(region["id"], [center + Vector2(-30, 22), center])
		await _eye_level(key, view[0], view[1])
	for road in roads:
		var key := "road-" + str(road["id"])
		var line: PackedVector2Array = road["line"]
		var distance := WorldLayout.line_length(line)
		var viewpoint := distance * 0.50
		for crossing in _layout.source.crossings:
			if WorldLayout.distance_to_line(crossing["at"], line) < 8.0:
				viewpoint = _metres_at(line, crossing["at"])
				break
		var from := WorldLayout.point_at_distance(line, maxf(0.0, viewpoint - 52.0))
		var to := WorldLayout.point_at_distance(line, minf(distance, viewpoint + 40.0))
		await _overhead(key, _bounds_for(line))
		await _eye_level(key, from, to)
	_camera.queue_free()
	_player.camera.make_current()


func _overhead(key: String, bounds: Rect2) -> void:
	var at := bounds.get_center()
	var padding := maxf(90.0, bounds.size.length() * 0.06)
	var aspect := float(root.size.x) / maxf(float(root.size.y), 1.0)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = maxf(bounds.size.y, bounds.size.x / aspect) + padding * 2.0
	_camera.global_position = Vector3(at.x, 1540.0, at.y)
	_camera.look_at(Vector3(at.x, 0.0, at.y), Vector3.FORWARD)
	_world._world_env.environment.fog_enabled = false
	await _save_frame(key + "-top", at)


func _eye_level(key: String, at: Vector2, ahead: Vector2) -> void:
	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_camera.fov = 67.0
	_camera.global_position = _layout.at(at) + Vector3.UP * 1.72
	_camera.look_at(_layout.at(ahead) + Vector3.UP * 1.65)
	_world._world_env.environment.fog_enabled = true
	_world._appearance.apply_haze(_world._world_env.environment, at, 4.0)
	await _save_frame(key + "-eye", at)


func _save_frame(key: String, focus: Vector2) -> void:
	_world.set_process(false)
	var deadline := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < deadline:
		_terrain.stream(_camera.global_position, _layout.at(focus))
		await process_frame
		if _terrain.pending() == 0:
			break
	_check(_terrain.pending() == 0, key + " terrain settled")
	await RenderingServer.frame_post_draw
	var output := _out.path_join(key + ".png")
	_check(root.get_texture().get_image().save_png(output) == OK, key + " rendered")


func _time_roads(roads: Array[Dictionary]) -> Dictionary:
	_world.set_process(false)
	process_frame.connect(_stream_traveller_floor)
	var scale := TimeHarness.apply_time_scale(TimeHarness.time_scale_from_args(32.0))
	var speeds := TravelTime.speeds(TravelTime.live_walk_speed(_game))
	print("G2 timed with %.2f m/s walk at %.0fx fixed physics" % [speeds["walk"], scale])
	var result := {}
	var chosen := _arg("--road=")
	var modes := ["walk", "sprint", "mount_boar"]
	RenderingServer.set_render_loop_enabled(false)
	for road in roads:
		if not chosen.is_empty() and road["id"] != chosen:
			continue
		var line := _approach_line(road["line"])
		var length := WorldLayout.line_length(line)
		var measured := {"metres": length, "modes": {}}
		for mode in modes:
			var expected := length / float(speeds[mode])
			var trial := await _traverse(line, mode, expected)
			var seconds: float = trial["seconds"]
			var passed: bool = trial["arrived"] and absf(seconds - expected) <= expected * TOLERANCE and trial["damage"] == 0.0
			measured["modes"][mode] = {"seconds": seconds, "expected": expected, "passed": passed}
			_check(passed, "%s %s %.2f s vs %.2f s expected, end %s, waypoint %d/%d, damage %.1f" % [
				road["id"], mode, seconds, expected, trial["end"], trial["waypoint"], line.size(), trial["damage"]])
		result[road["id"]] = measured
	RenderingServer.set_render_loop_enabled(true)
	TimeHarness.restore_time_scale()
	process_frame.disconnect(_stream_traveller_floor)
	_check(not result.is_empty(), "Ran the selected roads")
	return result


func _traverse(line: PackedVector2Array, mode: String, expected: float) -> Dictionary:
	if _player.is_mounted():
		_player.dismount_from(_player._mounted_animal)
	_leader.global_position = _layout.at(line[0]) + Vector3.UP * 0.03
	_leader.velocity = Vector3.ZERO
	_game.spatial_index.update_unit(_leader)
	var mount: CharacterBody3D
	if mode == "mount_boar":
		mount = _world._spawn_animal("BOAR", _leader.global_position)
		mount.owner_faction = 0
		mount.training_feeds = Farming.MOUNT_TRAINING
		mount.set_physics_process(false)
		_player._mount_livestock(mount, true)
	_terrain.prepare_spawn_floor(_leader.global_position)
	await physics_frame
	var hp: float = _leader.hp
	var ticks := TimeHarness.base_physics_ticks()
	var delta := 1.0 / float(ticks)
	var step_limit := ceili(expected * (1.0 + TOLERANCE) * ticks)
	_input(KEY_W, true)
	_input(KEY_SHIFT, mode == "sprint")
	var target := 1
	var steps := 0
	var last_progress := line[0]
	var bypass := Vector2.INF
	var recoveries := 0
	while steps < step_limit:
		var point := Vector2(_leader.global_position.x, _leader.global_position.z)
		var gap := line[target] - point
		if bypass != Vector2.INF:
			if point.distance_to(bypass) <= ARRIVAL_M:
				bypass = Vector2.INF
			else:
				gap = bypass - point
		elif gap.length() <= ARRIVAL_M:
			target += 1
			if target >= line.size():
				break
			gap = line[target] - point
		if steps > 0 and steps % ticks == 0:
			if point.distance_to(last_progress) < 0.55:
				# A short sidestep keeps the driver on the road if a capsule catches a triangle edge.
				var heading := (line[target] - point).normalized()
				var side := 1.0 if recoveries % 2 == 0 else -1.0
				bypass = point + heading * 1.8 + heading.orthogonal() * side * 1.6
				gap = bypass - point
				recoveries += 1
				print("G2 adjusted steering near ", point, " on ", mode)
			last_progress = point
		_player.cam_yaw = rad_to_deg(atan2(-gap.x, -gap.y))
		_player._move_leader(delta)
		if is_instance_valid(mount):
			mount.sync_ridden_transform(_leader, _leader.get_real_velocity(), delta)
		await physics_frame
		steps += 1
	_input(KEY_W, false)
	_input(KEY_SHIFT, false)
	if is_instance_valid(mount):
		_player.dismount_from(mount)
		mount.queue_free()
	return {"arrived": target >= line.size(), "seconds": float(steps) / ticks,
		"damage": maxf(0.0, hp - _leader.hp), "end": _leader.global_position, "waypoint": target}


func _stream_traveller_floor() -> void:
	_terrain.stream_collision(_leader.global_position)


static func _approach_line(original: PackedVector2Array) -> PackedVector2Array:
	var line := original.duplicate()
	line[0] = line[0].move_toward(line[1], APPROACH_M)
	line[-1] = line[-1].move_toward(line[-2], APPROACH_M)
	return line


static func _bounds_for(points: PackedVector2Array) -> Rect2:
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	return bounds


static func _metres_at(line: PackedVector2Array, point: Vector2) -> float:
	var walked := 0.0
	var closest := INF
	var metres := 0.0
	for i in range(1, line.size()):
		var a := line[i - 1]
		var b := line[i]
		var mark := Geometry2D.get_closest_point_to_segment(point, a, b)
		var squared := mark.distance_squared_to(point)
		if squared < closest:
			closest = squared
			metres = walked + mark.distance_to(a)
		walked += a.distance_to(b)
	return metres


static func _input(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _write_gallery(roads: Array[Dictionary]) -> void:
	var regions: Array[Dictionary] = []
	var routes: Array[Dictionary] = []
	for region in _layout.source.regions:
		regions.append({"id": region["id"], "name": region["name"], "resource": region["resource"]})
	for road in roads:
		var first := _layout.source.colony(road["from"])
		var last := _layout.source.colony(road["to"])
		routes.append({"id": road["id"], "name": "%s to %s" % [first["name"], last["name"]], "kind": road["kind"]})
	var data := {"regions": regions, "roads": routes, "timings": _read_timings()}
	_write("index.html", FileAccess.get_file_as_string(TEMPLATE).replace("<!--DATA-->", JSON.stringify(data)))


func _read_timings() -> Dictionary:
	var path := _out.path_join("travel.json")
	var timings: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
	return timings if timings is Dictionary else {}


func _write(relative: String, content: String) -> void:
	var output := FileAccess.open(_out.path_join(relative), FileAccess.WRITE)
	if _check(output != null, "Write " + relative):
		output.store_string(content)


func _check(ok: bool, message: String) -> bool:
	if ok:
		print("PASS ", message)
	else:
		_failures += 1
		push_error(message)
	return ok
