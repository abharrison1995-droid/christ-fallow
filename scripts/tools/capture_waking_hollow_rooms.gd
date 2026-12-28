extends SceneTree
## Waking Hollow room tour (Job 14, Cavern Phase 5). Starts "Awaken at the Waking Hollow", clears the three
## tutorial foes so every room is calm, steps inside by the live Interact key, then stands the Chieftain at one
## fixed station per room. At each station it records the third-person and first-person gameplay views and
## measures frame times in both: wall time per frame, the viewport's measured CPU and GPU render time, draw
## calls, and how many interior lights reach the station. The same stations and the same camera give the
## before and after sheets for the art pass. Run through run-case.ps1 with -Realtime for frame times.
##   --out-dir=<dir>     writes <station>-<view>.png and room_tour.json there
##   --frames=N          measured frames per view (default 120, after 30 warm-up frames)

const Layout = preload("res://scripts/systems/opening_cavern_layout.gd")
const SAVE_PATH := "user://christ_fallow_save.json"

## [label, chieftain local XZ, local look-at point, optional chase-camera distance (default 5.5 m)]
const STATIONS := [
	["01-mouth-tunnel", Vector2(0.0, 59.5), Vector3(-1.0, 1.4, 46.0)],
	["02-waking-hollow", Vector2(4.0, 51.0), Vector3(-3.0, 0.6, 43.5)],
	["03-crawl-run", Vector2(3.5, 39.0), Vector3(12.5, 0.9, 30.5)],
	["04-whelp-nook", Vector2(16.5, 26.0), Vector3(21.5, 0.6, 20.8), 3.0],
	["05-fallen-hunter", Vector2(19.5, 12.5), Vector3(20.5, 0.6, 2.5)],
	["06-trial-gallery", Vector2(23.5, -11.0), Vector3(26.0, 1.6, -30.0)],
	["07-bone-tooth-den", Vector2(43.5, -25.0), Vector3(56.0, 1.6, -30.0)],
	["08-captive-pen", Vector2(37.0, -45.5), Vector3(25.0, 1.1, -43.5)],
	["09-exit-slope", Vector2(25.0, -49.0), Vector3(23.0, 3.4, -61.0)],
]

var state: Node
var preferences: Node
var title: Node
var out_dir := ""
var frames := 120
var failures := 0
var report: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/") or FileAccess.file_exists(SAVE_PATH):
		push_error("Use run-case.ps1 with an isolated empty save slot.")
		quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out-dir="):
			out_dir = argument.trim_prefix("--out-dir=")
		elif argument.begins_with("--frames="):
			frames = maxi(10, int(argument.trim_prefix("--frames=")))
	state = root.get_node("GameState")
	preferences = root.get_node("Preferences")
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	title = (load("res://scenes/ui/title_screen.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await process_frame
	if await _new_game():
		await _tour()
	_finish()


func _tour() -> void:
	var cavern: Node = state.opening_cavern()
	var leader: CharacterBody3D = state.get_faction_leader(0)
	var controller: Node = state.player_controller
	if not _check(cavern != null and cavern.is_pending(), "The Waking Hollow start is pending"):
		return
	# The room tour starts outside before the new story enters the cave.
	cavern.clear_story()
	# Calm rooms: the tutorial foes are recorded as defeated before the interior is built, so none spawn.
	for foe_id: String in ["waking_whelp", "waking_gallery_a", "waking_gallery_b"]:
		cavern.defeated[foe_id] = true
	var to_mouth: Vector3 = cavern.mouth_target() - leader.global_position
	await _measure("00-cave-mouth", leader, controller, cavern.mouth_target() + Vector3.UP * 1.5, to_mouth, null)
	_press(preferences.get_keybind("interact"))
	for frame in 6:
		await physics_frame
	_press(KEY_ENTER)
	await physics_frame
	if not _check(cavern.active and not state.is_paused, "Interact at the mouth enters the Waking Hollow"):
		return
	var interior: Node3D = cavern._interior
	for row: Array in STATIONS:
		var spot: Vector2 = row[1]
		var local := Vector3(spot.x, Layout.floor_y(spot) + 0.04, spot.y)
		var look: Vector3 = row[2]
		var at: Vector3 = Layout.ORIGIN + local
		var direction := (Layout.ORIGIN + look) - at
		cavern._teleport(leader, at, controller, atan2(-direction.x, -direction.z))
		for frame in 4:
			await physics_frame
		var reach: float = row[3] if row.size() > 3 else 5.5
		await _measure(row[0], leader, controller, Layout.ORIGIN + look, direction, interior, reach)
	_check(is_instance_valid(cavern._seal_paint) and cavern._seal_paint.material_override != null, "The dormant altar lights its paintings")
	_check(not is_instance_valid(cavern._boss) and not cavern.shrine_awake, "Walking the den leaves the shrine dormant")


func _measure(label: String, leader: CharacterBody3D, controller: Node, look_at: Vector3, direction: Vector3, interior: Node3D,
		reach: float = 5.5) -> void:
	var row := {"station": label}
	if interior != null:
		row["lights_total"] = interior.find_children("*", "Light3D", true, false).size()
		var reaching := 0
		for light: Light3D in interior.find_children("*", "Light3D", true, false):
			if light is OmniLight3D and light.visible \
					and light.global_position.distance_to(leader.global_position) <= (light as OmniLight3D).omni_range + 6.0:
				reaching += 1
		row["lights_near"] = reaching
	for first_person: bool in [false, true]:
		var view := "first-person" if first_person else "third-person"
		controller.set_first_person(first_person)
		controller.cam_yaw = rad_to_deg(atan2(-direction.x, -direction.z))
		controller.cam_pitch = 16.0
		controller.target_cam_distance = reach
		var rise := look_at.y - leader.global_position.y - float(leader.get_eye_height())
		controller.fp_pitch = rad_to_deg(atan2(rise, Vector2(direction.x, direction.z).length()))
		for frame in 30:
			await process_frame
		var wall: Array[float] = []
		var gpu := 0.0
		var cpu := 0.0
		var draws := 0.0
		var prims := 0.0
		var last := Time.get_ticks_usec()
		for frame in frames:
			await process_frame
			var now := Time.get_ticks_usec()
			wall.append(float(now - last) / 1000.0)
			last = now
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
			draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		wall.sort()
		var total := 0.0
		for ms: float in wall:
			total += ms
		var stats := {
			"wall_avg_ms": snappedf(total / float(wall.size()), 0.01),
			"wall_p95_ms": snappedf(wall[int(float(wall.size() - 1) * 0.95)], 0.01),
			"gpu_ms": snappedf(gpu / float(frames), 0.01),
			"render_cpu_ms": snappedf(cpu / float(frames), 0.01),
			"draw_calls": roundi(draws / float(frames)),
			"primitives": roundi(prims / float(frames)),
		}
		row[view] = stats
		print("ROOM %s %s wall avg=%.2f p95=%.2f gpu=%.2f render_cpu=%.2f draws=%d prims=%d lights_near=%s" % [label, view,
			stats["wall_avg_ms"], stats["wall_p95_ms"], stats["gpu_ms"], stats["render_cpu_ms"], stats["draw_calls"],
			stats["primitives"], str(row.get("lights_near", "-"))])
		if not out_dir.is_empty():
			await RenderingServer.frame_post_draw
			var picture := root.get_texture().get_image()
			_check(picture.save_png(out_dir.path_join("%s-%s.png" % [label, view])) == OK, "Captured %s in %s" % [label, view])
	controller.set_first_person(false)
	report.append(row)


func _new_game() -> bool:
	if _button_in(title, "New Game") == null:
		_press_button(title, "Start")
	if not _press_button(title, "New Game"):
		return _check(false, "The title opens New Game")
	await process_frame
	if not _press_button(title._page, "Awaken at the Waking Hollow"):
		return _check(false, "New Game offers the Waking Hollow")
	var deadline := Time.get_ticks_msec() + 150000
	while title._launching and Time.get_ticks_msec() < deadline:
		await process_frame
	for frame in 8:
		await process_frame
	return _check(not title._launching and state.game_active == true and is_instance_valid(state.get_faction_leader(0)),
		"The Waking Hollow campaign starts")


func _button_in(scope: Node, label: String) -> Button:
	if scope == null:
		return null
	for node in scope.find_children("*", "Button", true, false):
		if (node as Button).text.to_lower() == label.to_lower() and (node as Button).is_visible_in_tree() and not (node as Button).disabled:
			return node
	return null


func _press_button(scope: Node, label: String) -> bool:
	var button := _button_in(scope, label)
	if button == null:
		return false
	button.pressed.emit()
	return true


func _press(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func _check(ok: bool, label: String) -> bool:
	if ok:
		print("PASS " + label)
	else:
		failures += 1
		push_error("FAIL " + label)
	return ok


func _finish() -> void:
	if not out_dir.is_empty():
		var file := FileAccess.open(out_dir.path_join("room_tour.json"), FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "  "))
			file.close()
	if is_instance_valid(title):
		root.remove_child(title)
		title.queue_free()
	if failures == 0:
		print("WAKING HOLLOW ROOM TOUR PASSED (%d stations)" % report.size())
	else:
		push_error("WAKING HOLLOW ROOM TOUR FAILED (%d failures)" % failures)
	quit(1 if failures else 0)
