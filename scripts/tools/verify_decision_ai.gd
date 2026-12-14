extends SceneTree
## Job 35 decision AI. Target choice spreads warriors and answers threats to the leader, a chase that makes no
## headway gives its target up, a heavy smash at the tribe marks the ground first, a raid band runs once half of it
## is down, and each warrior calls out an order. The pilot is the Job 30 first raid against a few camp spearmen,
## which must resolve. Add -- --out-dir=<absolute directory> for first-person and chase captures of that raid.

const Harness = preload("res://scripts/tools/verify_harness.gd")
const TimeHarness = preload("res://scripts/tools/time_harness.gd")
const SEED := 3012

var _issues: Array[String] = []
var _checks := 0
var _state: Node
var _out := ""
var _log: Array[String] = []
var _camp := Vector3.ZERO
var Tactical: GDScript
var Routines: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out = arg.trim_prefix("--out-dir=")
	if not _check(Harness.isolated_user_data(), "Fresh isolated application data"):
		quit(1)
		return
	_state = root.get_node("GameState")
	Tactical = load("res://scripts/entities/tactical_combat.gd")
	Routines = load("res://scripts/entities/unit_ai_routines.gd")
	root.add_child(load("res://scenes/main.tscn").instantiate())
	await process_frame
	_state.notification_pushed.connect(func(msg: String, _severity: String) -> void: _log.append(msg))
	if _check(_state.start_new_campaign("Ena", "Decisions", GameData.Lineage.CRAG_BORN, "crown_ridges", true, SEED),
			"Seeded valley campaign starts"):
		await _steps(30)
		_state.bandit_grace_remaining = 0.0
		_camp = _state.factions[0]["camp_position"]
		await _check_target_choice()
		await _check_stalled_chase()
		await _check_windup()
		await _check_orders()
		await _check_rout()
		await _check_first_raid()
	if _issues.is_empty():
		print("DECISION AI VERIFICATION PASSED (%d checks)" % _checks)
	TimeHarness.restore_time_scale()
	quit(0 if _issues.is_empty() else 1)


## A clear patch of ground east of camp, away from the hearth and huts.
func _field(offset: Vector3) -> Vector3:
	return _state.ground_for_overhaul(_camp + Vector3(-26.0, 0.0, 14.0) + offset)


func _nomad(at: Vector3, weapon := "STONE_SPEAR", warrior_class := GameData.WarriorClass.SPEARMAN) -> Node3D:
	var unit: Node3D = _state.faction_controllers[0].spawn_colonist(_state.ground_for_overhaul(at), GameData.Lineage.CRAG_BORN,
		0, GameData.Role.WARRIOR, false, false, false, "", "", {
			"faction_id": GameData.NOMADIC_FACTION_ID, "warrior_class": warrior_class, "equipped_weapon_id": weapon,
			"original_faction_id": GameData.NOMADIC_FACTION_ID,
		})
	_state.spatial_index.update_unit(unit)
	return unit


func _spearman(at: Vector3) -> Node3D:
	var unit: Node3D = _state.faction_controllers[0].spawn_colonist(_state.ground_for_overhaul(at), GameData.Lineage.CRAG_BORN,
		0, GameData.Role.WARRIOR, false, false, false, "", "", {
			"warrior_class": GameData.WarriorClass.SPEARMAN, "equipped_weapon_id": "STONE_SPEAR",
		})
	_state.spatial_index.update_unit(unit)
	return unit


func _clear(units: Array) -> void:
	for unit: Node in units:
		if is_instance_valid(unit):
			_state.spatial_index.unregister_unit(unit)
			unit.get_parent().remove_child(unit)
			unit.queue_free()
	await _steps(2)


func _check_target_choice() -> void:
	var chooser := _spearman(_field(Vector3.ZERO))
	var near := _nomad(_field(Vector3(4.0, 0, 0)))
	var far := _nomad(_field(Vector3(-5.2, 0, 0)))
	var crowd: Array = []
	for i in 3:
		crowd.append(_spearman(_field(Vector3(4.0, 0, 0) + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 1.3)))
	for unit: Node3D in [chooser, near, far] + crowd:
		Harness.place_unit(_state, unit, unit.global_position)
	var pick: Node = Routines.find_enemy_near_point(chooser, chooser.global_position, 20.0)
	_check(pick == far, "With three spearmen already on the nearer raider, a fourth takes the free one (%s)" % _name(pick))
	await _clear(crowd)
	pick = Routines.find_enemy_near_point(chooser, chooser.global_position, 20.0)
	_check(pick == near, "With no crowd, the nearer raider is chosen (%s)" % _name(pick))
	far._scan_enemy = _state.get_faction_leader(0)
	pick = Routines.find_enemy_near_point(chooser, chooser.global_position, 20.0)
	_check(pick == far, "A raider attacking the Chieftain is chosen over a nearer one (%s)" % _name(pick))
	far._scan_enemy = null
	chooser._unreachable_target = near
	chooser._unreachable_left = Tactical.UNREACHABLE_SECONDS
	pick = Routines.find_enemy_near_point(chooser, chooser.global_position, 20.0)
	_check(pick == far, "A raider given up as unreachable is passed over (%s)" % _name(pick))
	chooser._unreachable_left = 0.0
	await _clear([chooser, near, far])


func _check_stalled_chase() -> void:
	# A raider that cannot move keeps failing to close on its target. It must give it up and turn to another.
	var raider := _nomad(_field(Vector3.ZERO))
	var first := _spearman(_field(Vector3(9.0, 0, 0)))
	var second := _spearman(_field(Vector3(-13.0, 0, 0)))
	for unit: Node3D in [first, second]:
		unit.squad_order = GameData.SquadOrder.HOLD
		unit.hold_position = unit.global_position
	raider.move_speed = 0.0
	var gave_up: Node = null
	var turned := false
	for i in range(600):
		await physics_frame
		raider.global_position = _field(Vector3.ZERO)
		first.global_position = _field(Vector3(9.0, 0, 0))
		second.global_position = _field(Vector3(-13.0, 0, 0))
		if raider._unreachable_target != null and gave_up == null:
			gave_up = raider._unreachable_target
		if gave_up != null and raider._scan_enemy != null and raider._scan_enemy != gave_up:
			turned = true
			break
	_check(gave_up == first, "A raider that makes no headway gives up its target (%s)" % _name(gave_up))
	_check(turned, "It then turns to the other spearman (%s)" % _name(raider._scan_enemy))
	await _clear([raider, first, second])


func _check_windup() -> void:
	var brute := _nomad(_field(Vector3.ZERO), "WAR_CLUB", GameData.WarriorClass.BRUTE)
	var target := _spearman(_field(Vector3(1.6, 0, 0)))
	target.squad_order = GameData.SquadOrder.HOLD
	target.hold_position = target.global_position
	target.max_hp = 100000.0
	target.hp = 100000.0
	# Marks show only inside the fidelity radius around the Chieftain.
	Harness.place_unit(_state, _state.get_faction_leader(0), _field(Vector3(-6.0, 0, 4.0)))
	var warned := false
	var landed_after := false
	var swing_seen := false
	for i in range(420):
		await physics_frame
		var warning: Node = brute.get_node_or_null(Tactical.WINDUP_WARNING)
		if warning != null and not warned:
			warned = true
			swing_seen = brute._npc_melee_swing != null
		if warned and brute._npc_melee_swing == null:
			landed_after = true
			break
	_check(warned and swing_seen, "A brute's heavy smash at a tribesman marks the ground during its windup")
	_check(landed_after, "The mark clears once the smash has played out")
	await _steps(30)
	_check(brute.get_node_or_null(Tactical.WINDUP_WARNING) == null, "No windup mark is left behind")
	await _clear([brute, target])


func _check_orders() -> void:
	var squad: Array = []
	for i in 3:
		squad.append(_spearman(_camp + Vector3(3.0 + i * 1.5, 0, 4.0)))
	await _steps(3)
	var commands: Node = _state.combat_command_system
	commands.select_squad(-1)
	commands.issue_order(GameData.SquadOrder.CHARGE, _camp)
	_check(squad.all(func(unit: Node) -> bool: return unit.village_emote == "WAR_CRY" and unit.village_emote_seconds > 0.0),
		"A Charge order sets every spearman crying out")
	_check(_log.any(func(msg: String) -> bool: return msg.begins_with("Charge")), "The order is logged")
	commands.issue_order(GameData.SquadOrder.FOLLOW, _camp)
	await _clear(squad)


func _check_rout() -> void:
	var raids: RefCounted = _state.nomadic_raids
	if not _check(raids.launch(_state), "A nomadic raid launches for the rout test"):
		return
	var band: Array = _state.get_faction_units(GameData.NOMADIC_FACTION_ID).duplicate()
	var leader: Node3D = _state.get_faction_leader(0)
	var downed := ceili(band.size() * 0.5)
	for i in downed:
		band[i].take_damage(100000.0, leader, 0)
	_log.clear()
	raids.tick(_state, 0.0)
	var runners: Array = band.filter(func(unit: Node) -> bool: return int(unit.faction_id) == GameData.NOMADIC_FACTION_ID)
	_check(raids.routed and not runners.is_empty() and runners.size() == band.size() - downed and runners.all(func(unit: Node) -> bool: return unit._routing == true),
		"With %d of %d raiders down, the rest break and run" % [downed, band.size()])
	_check(_log.any(func(msg: String) -> bool: return msg.contains("break and run")), "The rout is logged")
	var runner: Node3D = runners[0]
	var start: float = runner.global_position.distance_to(runner.raid_target_pos)
	for i in range(150):
		await physics_frame
	var later: float = runner.global_position.distance_to(runner.raid_target_pos)
	_check(later > start + 2.0, "A runner heads away from the camp (%.1f to %.1f m)" % [start, later])
	_check(runners.all(func(unit: Node) -> bool: return unit._npc_melee_swing == null), "No runner swings while fleeing")
	for unit: Node3D in runners:
		var away: Vector3 = unit.global_position - unit.raid_target_pos
		away.y = 0.0
		Harness.place_unit(_state, unit, unit.raid_target_pos + away.normalized() * (float(unit.get_meta("rout_clear")) + 2.0))
	raids.tick(_state, 0.0)
	_check(raids.members.is_empty() and not raids.routed and runners.all(func(unit: Node) -> bool:
		return int(unit.faction_id) == -1 and unit._routing == false), "Once clear, the runners scatter and the raid ends")
	if not raids.pending.is_empty():
		raids.resolve(_state, [])
	_state.hud_controller._overlays._recruit_panel.visible = false
	_state.set_manual_pause(false)
	await _steps(5)


func _check_first_raid() -> void:
	# The Job 30 pilot: four camp spearmen meet the first raid up the east lane. It must end, routed or beaten.
	var raids: RefCounted = _state.nomadic_raids
	raids.sequence = 0
	var guards: Array = []
	for i in 4:
		guards.append(_spearman(_camp + Vector3(6.0 + (i % 2) * 2.0, 0, -2.0 + i * 1.6)))
	if not _check(raids.launch(_state), "The first raid launches up the east lane"):
		return
	var leader: Node3D = _state.get_faction_leader(0)
	Harness.place_unit(_state, leader, _camp + Vector3(-4.0, 0, 6.0))
	_state.time_of_day = 13.0
	TimeHarness.apply_time_scale(3.0)
	var captured := false
	var ended := false
	var routed := false
	var frames := 0
	for i in range(9000):
		await physics_frame
		frames = i
		routed = routed or raids.routed
		if not captured and not _out.is_empty() and _contact(guards):
			captured = true
			TimeHarness.restore_time_scale()
			await _capture_views()
			TimeHarness.apply_time_scale(3.0)
		if raids.members.is_empty():
			ended = true
			break
	TimeHarness.restore_time_scale()
	_check(ended, "The first raid resolves (%s after %.0f game seconds)" % ["routed" if routed else "beaten" if ended else "still fighting",
		frames * 3.0 / 60.0])
	var standing := guards.filter(func(unit: Node) -> bool: return is_instance_valid(unit) and unit.is_dead != true)
	_check(not standing.is_empty(), "%d of 4 spearmen are still standing" % standing.size())
	if not raids.pending.is_empty():
		raids.resolve(_state, [])
	_state.set_manual_pause(false)


func _contact(guards: Array) -> bool:
	for unit: Node3D in _state.get_faction_units(GameData.NOMADIC_FACTION_ID):
		for guard: Node3D in guards:
			if is_instance_valid(guard) and unit.global_position.distance_to(guard.global_position) < 3.0:
				return true
	return false


func _capture_views() -> void:
	var controller: Node = _state.player_controller
	var layers := root.find_children("*", "CanvasLayer", true, false)
	for layer: CanvasLayer in layers:
		layer.visible = false
	for view: String in ["first", "chase"]:
		controller.set_first_person(view == "first")
		var leader: Node3D = _state.get_faction_leader(0)
		var raider: Node3D = _state.get_faction_units(GameData.NOMADIC_FACTION_ID)[0]
		var look := raider.global_position - leader.global_position
		look.y = 0.0
		leader.look_at(leader.global_position + look.normalized(), Vector3.UP)
		await _steps(8)
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(_out)
		root.get_texture().get_image().save_png(_out.path_join("first-raid-%s.png" % view))
	controller.set_first_person(false)
	for layer: CanvasLayer in layers:
		layer.visible = true


func _name(unit: Variant) -> String:
	return str(unit.unit_name) if unit is Node and is_instance_valid(unit) else "none"


func _steps(count: int) -> void:
	for frame in count:
		await physics_frame


func _check(condition: bool, message: String) -> bool:
	_checks += 1
	if not condition:
		_issues.append(message)
		push_error("FAIL " + message)
	else:
		print("PASS " + message)
	return condition
