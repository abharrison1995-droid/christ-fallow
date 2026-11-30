extends SceneTree
## Focused production dispatch checks for the O4b pressure curve.

const Data = preload("res://scripts/core/game_data.gd")
const Rules = preload("res://scripts/core/rival_colony_rules.gd")
const RIVAL := 2

var _state: Node
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		print("PASS ", label)
	else:
		_failures += 1
		push_error(label)


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Use isolated campaign data")
		quit(1)
		return
	_state = root.get_node("GameState")
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	seed(7210)
	for mode: String in ["live", "distant"]:
		for level: int in [1, 12, 14]:
			if not _state.start_new_campaign("Ena", "Pressure probe", Data.Lineage.CRAG_BORN):
				push_error("Start campaign")
				quit(1)
				return
			_verify_rival(mode, level)
	for level: int in [1, 3, 5, 8, 11, 12, 14]:
		if not _state.start_new_campaign("Ena", "Caveman pressure probe", Data.Lineage.CRAG_BORN):
			push_error("Start campaign")
			quit(1)
			return
		_verify_cavemen(level)
	_state.end_campaign()
	root.remove_child(scene)
	scene.queue_free()
	await process_frame
	if _failures == 0:
		print("O4B PRESSURE VERIFICATION PASSED")
	quit(0 if _failures == 0 else 1)


func _verify_rival(mode: String, level: int) -> void:
	var controller: Node = _state.faction_controllers[RIVAL]
	var sim: RefCounted = _state.colony_simulation
	var player: Node3D = _state.get_faction_leader(0)
	player.global_position = _state.factions[0]["camp_position"]
	_state.spatial_index.update_unit(player)
	_state.factions[0]["level"] = level
	_state.factions[0]["is_founded"] = true
	_state.factions[RIVAL]["ai_personality"] = Data.AIPersonality.OPPORTUNIST
	for other in [1, 3, 4]:
		_state.set_diplomatic_state(RIVAL, other, Data.DiplomaticState.ALLIED)
	_state.set_diplomatic_state(RIVAL, 0, Data.DiplomaticState.NEUTRAL)
	_state.modify_opinion(RIVAL, 0, -_state.get_diplomatic_opinion(RIVAL, 0))
	var target: int = Rules.pick_ai_target(_state, RIVAL, Data.AIPersonality.OPPORTUNIST)
	_check(target == (-1 if level == 1 else 0),
		"%s L%d target choice at neutral opinion is %d" % [mode, level, target])

	if level == 1:
		_state.modify_opinion(RIVAL, 0, -70)
	var run_ai: Callable = controller._run_rival_leader_ai
	controller.set("_raid_cooldown", 0.0)
	if mode == "distant":
		_check(sim.capture(_state, RIVAL), "Capture distant rival")
		run_ai = sim._run_ai.bind(_state, sim.colonies[RIVAL])
	run_ai.call()
	_check(_state.day_length_seconds == 1200.0 and _state.bandit_grace_remaining == 1200.0 and _raid_count() == 0,
		"%s L%d respects the full 20 minute opening Peace Buffer" % [mode, level])
	_state._tick_peace_buffer(1200.0)
	run_ai.call()
	var cooldown := float(controller.get("_raid_cooldown")) if mode == "live" else float(sim.colonies[RIVAL]["raid_cooldown"])
	print("RIVAL_PRESSURE mode=%s player_level=%d cooldown=%.2f dispatches=%d" % [mode, level, cooldown, _raid_count()])
	_check(_raid_count() == 1 and is_equal_approx(cooldown, 88.0 if level == 1 else 35.75),
		"%s L%d dispatches one raid against the player at the scaled cadence" % [mode, level])
	var tg: RefCounted = _state.travelling_groups
	for group: Dictionary in tg.groups.values():
		if group["kind"] == "raid" and group["home_fid"] == RIVAL and not group["finished"]:
			controller.set("_raid_cooldown", 0.0)
			if mode == "distant":
				sim.colonies[RIVAL]["raid_cooldown"] = 0.0
			tg._disband(_state, group)
			break
	var after_return := float(controller.get("_raid_cooldown")) if mode == "live" else float(sim.colonies[RIVAL]["raid_cooldown"])
	run_ai.call()
	_check(is_equal_approx(after_return, cooldown) and _raid_count() == 0,
		"%s L%d waits %.2fs again after the warband returns" % [mode, level, after_return])


func _raid_count() -> int:
	var count := 0
	for group: Dictionary in _state.travelling_groups.groups.values():
		if group["kind"] == "raid" and group["home_fid"] == RIVAL and group["target_fid"] == 0 and not group["finished"]:
			count += 1
	return count


func _verify_cavemen(level: int) -> void:
	_state.factions[0]["level"] = level
	var controller: Node = _state.faction_controllers[5]
	var initial: int = _state.get_faction_units(5, true).size()
	controller._process_caveman_faction(120.0)
	_check(_state.get_faction_units(5, true).size() == initial, "L%d Peace Buffer suppresses Caveman spawn" % level)
	_state._tick_peace_buffer(1200.0)
	controller._process_caveman_faction(11.9)
	_check(_state.get_faction_units(5, true).size() == initial, "L%d first Caveman dispatch waits 12 seconds" % level)
	controller._process_caveman_faction(0.2)
	var count: int = _state.get_faction_units(5, true).size() - initial
	var interval := float(controller.get("_caveman_spawn_timer"))
	var tier := Rules.player_pressure_tier(_state)
	print("CAVEMAN_PRESSURE player_level=%d pack=%d next_seconds=%.1f cap=%d" % [level, count, interval, Rules.CAVEMAN_POP_CAP[tier]])
	_check(count >= Rules.CAVEMAN_PACK_MIN[tier] and count <= Rules.CAVEMAN_PACK_MAX[tier]
		and interval == Rules.CAVEMAN_SPAWN_SECONDS[tier], "L%d applies Caveman size and cadence at dispatch" % level)
