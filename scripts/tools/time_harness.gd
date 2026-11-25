extends RefCounted
## Test-only game-time controls for verifiers and O0 spikes. Never call these from game code.
##   const TimeHarness = preload("res://scripts/tools/time_harness.gd")
##
## There are two ways to pass whole game days:
## - jump_days() moves the calendar forward and applies the day-change rules (truce timers,
##   rival daily XP, tribute) and advances the Peace Buffer without simulating the hours in between. Use it for rules
##   measured in days.
## - run_days() simulates every hour, so work, growth, AI and raids all happen. Combine it
##   with a time scale when the result depends on what units do.
##
## Time scale: apply_time_scale(n) makes each rendered frame cover n times as much game time.
## The physics tick rate rises by the same factor, so every physics step still lasts the
## project's normal 1/60 s and movement and collisions behave as they do at 1x. _process
## callbacks receive an n-times larger delta. Pass --time-scale=N after "--" on the command
## line and read it with time_scale_from_args(). Combine it with --fixed-fps 60 for repeatable
## runs: without a fixed frame rate the engine drops physics steps when the host falls behind.

const TIME_SCALE_ARG := "--time-scale="
const MAX_TIME_SCALE := 32.0
const DEFAULT_MAX_PHYSICS_STEPS := 8


## Reads --time-scale=N from the user arguments. Returns fallback when the flag is absent.
static func time_scale_from_args(fallback: float = 1.0) -> float:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(TIME_SCALE_ARG):
			var value := arg.trim_prefix(TIME_SCALE_ARG)
			if value.is_valid_float() and value.to_float() >= 1.0:
				return minf(value.to_float(), MAX_TIME_SCALE)
			push_error("Ignoring %s: expected a number from 1 to %d." % [arg, int(MAX_TIME_SCALE)])
	return fallback


static func base_physics_ticks() -> int:
	return int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second", 60))


## Speeds up game time while keeping each physics step at its normal length. Returns the
## scale actually applied, which is rounded so that the step length stays exact.
static func apply_time_scale(scale: float) -> float:
	var base := base_physics_ticks()
	var ticks := maxi(base, roundi(float(base) * clampf(scale, 1.0, MAX_TIME_SCALE)))
	var applied := float(ticks) / float(base)
	Engine.physics_ticks_per_second = ticks
	Engine.time_scale = applied
	Engine.max_physics_steps_per_frame = maxi(DEFAULT_MAX_PHYSICS_STEPS, ceili(applied) + 2)
	return applied


static func restore_time_scale() -> void:
	Engine.physics_ticks_per_second = base_physics_ticks()
	Engine.time_scale = 1.0
	Engine.max_physics_steps_per_frame = DEFAULT_MAX_PHYSICS_STEPS


## Real seconds in one game day, matching the clamp in GameState._process().
static func seconds_per_day(state: Node) -> float:
	return maxf(float(state.day_length_seconds), 30.0)


## Game hours elapsed since a recorded (day_count, time_of_day) mark.
static func hours_since(state: Node, start_day: int, start_hour: float) -> float:
	return float(int(state.day_count) - start_day) * 24.0 + float(state.time_of_day) - start_hour


## Moves the calendar forward by whole days at the current hour and applies each day change
## exactly as midnight does. Nothing between the day changes is simulated. Returns false,
## without changing anything, when no campaign is running or the campaign is paused or over.
static func jump_days(state: Node, days: int) -> bool:
	if days < 1 or not state.game_active or state.is_paused or state.campaign_finished:
		return false
	for i in range(days):
		state._tick_peace_buffer(seconds_per_day(state))
		state.day_count += 1
		state._on_new_day()
	state.time_changed.emit(state.time_of_day, state.day_count, state.current_phase)
	return true


## Simulates whole game days and returns once the clock reaches the same hour that many days
## later. Await it: `var report: Dictionary = await TimeHarness.run_days(self, state, 2)`.
## The report has completed, reason, days, game_hours, frames, physics_frames and
## real_seconds. It stops early when the campaign ends, and when max_real_seconds passes,
## for example because the campaign is paused or a conquest choice is waiting.
static func run_days(tree: SceneTree, state: Node, days: int, max_real_seconds: float = 900.0) -> Dictionary:
	var start_day: int = state.day_count
	var start_hour: float = state.time_of_day
	var target_hours := float(maxi(days, 0)) * 24.0
	var counter := [0]
	var count_physics := func() -> void: counter[0] += 1
	tree.physics_frame.connect(count_physics)
	var started_ms := Time.get_ticks_msec()
	var frames := 0
	var reason := "completed"
	while hours_since(state, start_day, start_hour) < target_hours:
		if not state.game_active or state.campaign_finished:
			reason = "campaign ended"
			break
		if float(Time.get_ticks_msec() - started_ms) / 1000.0 > max_real_seconds:
			reason = "timed out"
			break
		await tree.process_frame
		frames += 1
	tree.physics_frame.disconnect(count_physics)
	return {
		"completed": reason == "completed",
		"reason": reason,
		"days": int(state.day_count) - start_day,
		"game_hours": hours_since(state, start_day, start_hour),
		"frames": frames,
		"physics_frames": int(counter[0]),
		"real_seconds": float(Time.get_ticks_msec() - started_ms) / 1000.0,
	}
