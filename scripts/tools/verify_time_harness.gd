extends SceneTree
## O0 step 4: test time harness and travel-time calculator.
## Checks the calculator on Crown Ridges, jump_days() against the truce rule,
## a real-time walk and sprint across a ford against the calculator's prediction, and
## run_days() for one simulated day at the chosen time scale.
## Run (Forward+, isolated APPDATA):
##   godot --path . --rendering-method forward_plus --resolution 1280x720 --fixed-fps 60
##     --quit-after 9500 -s res://scripts/tools/verify_time_harness.gd -- --time-scale=32
## Add --travel-only to check just the headless calculator.

const Layout = preload("res://scripts/core/world_layout.gd")
const TimeHarness = preload("res://scripts/tools/time_harness.gd")
const Navigation = preload("res://scripts/core/overhaul_navigation.gd")
const TerrainCache = preload("res://scripts/core/campaign_terrain_cache.gd")
const TravelTime = preload("res://scripts/tools/travel_time.gd")

## Scripted walks must land within this fraction of the calculator's estimate (O3 uses 10%).
const WALK_TOLERANCE := 0.10

var _state: Node
var _main: Node
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, caption: String) -> bool:
	if not condition:
		_failures += 1
		push_error("FAILED: " + caption)
	else:
		print("ok: ", caption)
	return condition


func _run() -> void:
	_state = root.get_node("GameState")
	var scale := TimeHarness.time_scale_from_args(32.0)
	if "--travel-only" in OS.get_cmdline_user_args():
		var layout := Layout.new()
		var cache := TerrainCache.new()
		cache.begin(layout.source)
		cache.finish()
		if _check(cache.heightfield != null, "Crown Ridges tiles load"):
			var nav := Navigation.new()
			nav.configure_overhaul(layout.source, cache.heightfield)
			nav.finish_initial_build()
			await _check_calculator(nav, Layout.new(cache.heightfield))
			nav.clear()
	else:
		await _check_campaign(scale)
	if _failures == 0:
		print("TIME HARNESS VERIFICATION PASSED")
		quit(0)
	else:
		push_error("TIME HARNESS VERIFICATION FAILED (%d)" % _failures)
		quit(1)


func _check_calculator(nav: Navigation, layout: Layout) -> void:
	var walk := TravelTime.REFERENCE_WALK_SPEED
	var speeds := TravelTime.speeds(walk)
	_check(is_equal_approx(float(speeds["sprint"]), walk * GameData.LEADER_SPRINT_MULT)
		and float(speeds["mount_deer"]) > float(speeds["mount_boar"])
		and float(speeds["mount_boar"]) > float(speeds["mount_mammoth"])
		and float(speeds["mount_mammoth"]) > walk,
		"Speeds cover walk, sprint and every mount, deer fastest")
	var home := layout.camp_position(0)
	for rival in range(1, 5):
		var target := layout.camp_position(rival)
		var reply := await TravelTime.path_reply(self, nav, home, target)
		var est := TravelTime.estimate(nav, reply["path"], home, target, walk, GameData.DAY_LENGTH_SECONDS)
		print("  Crown Ridges camp 0 -> %d: %s" % [rival, TravelTime.describe(est)])
		var seconds: Dictionary = est["seconds"]
		_check(bool(est["reachable"]) and float(est["length"]) >= float(est["straight"]) - 5.0
			and is_equal_approx(float(seconds["walk"]), float(est["length"]) / walk)
			and is_equal_approx(float(seconds["sprint"]) * GameData.LEADER_SPRINT_MULT, float(seconds["walk"]))
			and is_equal_approx(float(est["game_hours"]["walk"]), float(seconds["walk"]) * 24.0 / GameData.DAY_LENGTH_SECONDS),
			"Crown Ridges camp %d is reachable and times follow path length" % rival)


func _ford_approaches(layout: Layout) -> Array[Vector3]:
	var ford: Vector3 = layout.river_crossings()[0]["pos"]
	var across := layout.river_frame(ford).basis.x
	return [layout.heightfield.ground(ford + across * 42.0), layout.heightfield.ground(ford - across * 42.0)]


func _check_campaign(scale: float) -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame
	seed(4242)
	_state.start_new_campaign("Enoch", "Clock Probe", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID)
	await physics_frame
	var leader: Node = _state.get_faction_leader(0)
	if not _check(leader != null and _state.valley_nav.is_ready(), "Campaign started with a leader and navigation"):
		return
	_check(is_equal_approx(TravelTime.live_walk_speed(_state), float(leader.move_speed)),
		"The live walk speed reads the leader's own speed")
	_check(TimeHarness.seconds_per_day(_state) == 1200.0 and _state.BANDIT_GRACE_DURATION == 1200.0
		and _state.bandit_grace_remaining > 1199.0, "New Game starts with twenty minutes of peace")
	_check(_state.get_schedule_phase(5.99) == GameData.SchedulePhase.NIGHT_SLEEP
		and _state.get_schedule_phase(6.0) == GameData.SchedulePhase.DAY_WORK
		and _state.get_schedule_phase(17.99) == GameData.SchedulePhase.DAY_WORK
		and _state.get_schedule_phase(18.0) == GameData.SchedulePhase.DUSK_HEARTH
		and _state.get_schedule_phase(20.99) == GameData.SchedulePhase.DUSK_HEARTH
		and _state.get_schedule_phase(21.0) == GameData.SchedulePhase.NIGHT_SLEEP,
		"The clock keeps 12 hours of work, 3 hours of dusk and 9 hours of rest")

	await _check_calculator(_state.valley_nav, _state.valley_layout)
	_state.skip_awakening_guide()
	for actor in _state.units_container.get_children() + _state.wildlife_container.get_children():
		if actor != leader:
			actor.set_physics_process(false)
	for controller in _state.faction_controllers.values():
		controller.set_process(false)
		controller.set_physics_process(false)

	# jump_days: truces last through two day changes, and a paused campaign refuses to jump.
	_state.begin_truce(0, 1)
	var start_day: int = _state.day_count
	_check(_state.has_truce(0, 1), "Truce begins with the first rival")
	_state.set_manual_pause(true)
	var paused_grace: float = _state.bandit_grace_remaining
	var paused_hour: float = _state.time_of_day
	_state._process(1200.0)
	_check(_state.bandit_grace_remaining == paused_grace and _state.time_of_day == paused_hour,
		"The Peace Buffer and calendar freeze while paused")
	_check(not TimeHarness.jump_days(_state, 1) and _state.day_count == start_day, "jump_days refuses while paused")
	_state.set_manual_pause(false)
	_check(TimeHarness.jump_days(_state, 1) and _state.day_count == start_day + 1 and _state.has_truce(0, 1),
		"After one day change the truce still holds")
	_check(not _state.is_raid_grace_active(), "Skipping one game day uses up the full Peace Buffer")
	_check(TimeHarness.jump_days(_state, 1) and _state.day_count == start_day + 2 and not _state.has_truce(0, 1),
		"After the second day change the truce has expired")

	# Time scale keeps each physics step at the normal length.
	var applied := TimeHarness.apply_time_scale(scale)
	await physics_frame
	await physics_frame
	_check(is_equal_approx(root.get_physics_process_delta_time(), 1.0 / float(TimeHarness.base_physics_ticks())),
		"At %.1fx each physics step still lasts 1/%d s" % [applied, TimeHarness.base_physics_ticks()])

	# Real walks across a ford, measured in physics steps, against the calculator.
	var approaches := _ford_approaches(_state.valley_layout)
	var start := approaches[0]
	var goal := approaches[1]
	for sprint in [false, true]:
		var from: Vector3 = start if not sprint else goal
		var to: Vector3 = goal if not sprint else start
		leader.global_position = from
		leader.velocity = Vector3.ZERO
		_state.spatial_index.update_unit(leader)
		await physics_frame
		var reply := await TravelTime.path_reply(self, _state.valley_nav, from, to)
		var est := TravelTime.estimate(_state.valley_nav, reply["path"], from, to, TravelTime.live_walk_speed(_state),
			TimeHarness.seconds_per_day(_state))
		if not _check(est["reachable"], "A live route crosses the ford"):
			continue
		var mode := "sprint" if sprint else "walk"
		var predicted: float = est["seconds"][mode]
		var walked := await _walk(est["path"], sprint, predicted)
		var measured: float = walked["game_seconds"]
		print("  %s: predicted %.1f s, measured %.1f s (clock %.1f s), %d frames for %d steps" % [
			mode, predicted, measured, float(walked["clock_seconds"]), int(walked["frames"]), int(walked["steps"])])
		_check(bool(walked["arrived"]) and absf(measured - predicted) <= predicted * WALK_TOLERANCE,
			"A scripted %s across the ford lands within 10%% of the estimate" % mode)
		_check(absf(float(walked["clock_seconds"]) - measured) <= maxf(1.0, measured * 0.02),
			"The game clock and the physics steps agree during the %s" % mode)
		# Input starts and stops mid-frame, so at most two frames are sampled only in part.
		_check(absf(float(walked["steps"]) - float(walked["frames"]) * applied) <= 2.0 * applied,
			"Each rendered frame runs about %.0f physics steps during the %s" % [applied, mode])

	# run_days: one fully simulated day.
	_state.bandit_grace_remaining = _state.BANDIT_GRACE_DURATION
	_state._grace_30s_warned = false
	_state._grace_ended_announced = false
	var report: Dictionary = await TimeHarness.run_days(self, _state, 1)
	print("  run_days: ", report)
	var expected_steps := TimeHarness.seconds_per_day(_state) * float(TimeHarness.base_physics_ticks())
	_check(bool(report["completed"]) and int(report["days"]) == 1 and float(report["game_hours"]) >= 24.0
		and float(report["game_hours"]) < 24.5,
		"run_days simulates exactly one day")
	_check(absf(float(report["physics_frames"]) - expected_steps) <= expected_steps * 0.02,
		"One simulated day runs %.0f physics steps" % expected_steps)
	_check(not _state.is_raid_grace_active() and _state._grace_30s_warned and _state._grace_ended_announced,
		"One day of live simulation warns and then lifts the raid protection")

	TimeHarness.restore_time_scale()
	_check(Engine.time_scale == 1.0 and Engine.physics_ticks_per_second == TimeHarness.base_physics_ticks(),
		"restore_time_scale returns the engine to normal speed")
	_state.end_campaign()
	root.remove_child(_main)
	_main.queue_free()
	await process_frame


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


## Holds W (and Shift) and turns the camera toward each waypoint until the leader arrives.
func _walk(path: PackedVector3Array, sprint: bool, predicted: float) -> Dictionary:
	var pc: Node = _state.player_controller
	var leader: Node3D = pc.leader_unit
	var start_day: int = _state.day_count
	var start_hour: float = _state.time_of_day
	var limit := int(predicted * 3.0 * float(TimeHarness.base_physics_ticks())) + 600
	var counter := [0]
	var count_frames := func() -> void: counter[0] += 1
	process_frame.connect(count_frames)
	_key(KEY_W, true)
	if sprint:
		_key(KEY_SHIFT, true)
	var index := 0
	var steps := 0
	var arrived := false
	while steps < limit:
		var p := leader.global_position
		while index < path.size() - 1 and Vector2(path[index].x - p.x, path[index].z - p.z).length() < 1.2:
			index += 1
		var target: Vector3 = path[index]
		var to_target := Vector2(target.x - p.x, target.z - p.z)
		if index == path.size() - 1 and to_target.length() < 0.6:
			arrived = true
			break
		pc.cam_yaw = rad_to_deg(atan2(-to_target.x, -to_target.y))
		await physics_frame
		steps += 1
	_key(KEY_W, false)
	_key(KEY_SHIFT, false)
	process_frame.disconnect(count_frames)
	if not arrived:
		push_error("Walk stopped at %s, waypoint %d of %d" % [leader.global_position, index, path.size()])
	return {
		"arrived": arrived,
		"steps": steps,
		"frames": int(counter[0]),
		"game_seconds": float(steps) / float(TimeHarness.base_physics_ticks()),
		"clock_seconds": TimeHarness.hours_since(_state, start_day, start_hour) * TimeHarness.seconds_per_day(_state) / 24.0,
	}
