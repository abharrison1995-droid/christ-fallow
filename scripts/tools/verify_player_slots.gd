extends SceneTree
## N1. Two local command contexts, no network or connection IDs.
const Data = preload("res://scripts/core/game_data.gd")
const Harness = preload("res://scripts/tools/verify_harness.gd")
const SAVE := "user://verify_player_slots.json"
var state: Node
var passed := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, caption: String) -> void:
	if ok:
		passed += 1
		print("PASS ", caption)
	else:
		failed += 1
		push_error("FAIL " + caption)


func spawn(point: Vector3, role: int = Data.Role.WARRIOR) -> Node3D:
	var unit: Node3D = state.faction_controllers[0].spawn_colonist(state.ground_for_overhaul(point),
		Data.Lineage.CRAG_BORN, Data.Gender.FEMALE, role)
	unit.set_physics_process(false)
	return unit


func _run() -> void:
	if not Harness.isolated_user_data():
		push_error("FAIL use isolated QA data")
		quit(1)
		return
	state = root.get_node("GameState")
	var prefs: Node = root.get_node("Preferences")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	seed(23001)
	if not state.start_new_campaign("Host", "Two slots", Data.Lineage.CRAG_BORN):
		push_error("FAIL mount Crown Ridges")
		quit(1)
		return
	state.skip_awakening_guide()
	for i in range(12):
		await process_frame
	var first: Node = state.combat_command_system
	var leader: Node3D = state.commander(1)
	var camp: Vector3 = leader.global_position
	var guest := spawn(camp + Vector3(16, 0, 0))
	var one := spawn(camp + Vector3(4, 0, 4))
	var two := spawn(camp + Vector3(8, 0, 4))
	var worker := spawn(camp + Vector3(2, 0, 6), Data.Role.FORAGER)
	state.rebuild_spatial_systems()
	check(first.for_slot(2) == null and not state.can_transfer_warrior(two), "solo campaign has no transfer target")
	var token: String = prefs.client_token()
	check(token.length() == 64 and token == prefs.client_token(), "client token persists locally")
	check(not state.register_second_player(leader, token.sha256_text()), "host cannot occupy both slots")
	check(state.register_second_player(guest, token.sha256_text()), "guest assigned to persistent unit")
	check(not state.register_second_player(one, token.sha256_text()), "second registration refused")
	var second: Node = first.for_slot(2)
	check(state.commander(2) == guest and not first._selected_squad().has(guest), "guest is not a follower")
	check(not state.transfer_warrior(worker, 2) and not state.transfer_warrior(guest, 2), "workers and commanders cannot transfer")
	var hud: Node = state.hud_controller
	hud.inspect_unit(two)
	var button: Button = hud._inspector_panel._transfer
	check(button.is_visible_in_tree(), "Inspector offers transfer")
	button.pressed.emit()
	check(two.commander_slot == 2 and button.text.ends_with("P1"), "Inspector transfers to P2")
	hud._open_colony_section("Roster")
	await process_frame
	var roster: Button
	for item in hud.find_children("*", "Button", true, false):
		if item.get_meta("drawer_focus", "") == "transfer:%d" % two.unit_id:
			roster = item
	check(is_instance_valid(roster) and roster.is_visible_in_tree(), "Roster offers transfer")
	if is_instance_valid(roster):
		roster.pressed.emit()
	check(two.commander_slot == 1, "Roster transfers back to P1")
	hud.close_drawer()
	await process_frame
	check(state.transfer_warrior(two, 2), "reassign to P2")
	check(first._selected_squad().has(one) and not first._selected_squad().has(two) and second._selected_squad() == [two],
		"all-warrior selection partitions both armies")
	second.select_squad(Data.WarriorClass.ARCHER)
	check(second._selected_squad().is_empty() and first.selected_warrior_class == -1, "class filter stays local")
	second.select_squad(-1)
	first.issue_player_order(Data.SquadOrder.CHARGE)
	check(one.squad_order == Data.SquadOrder.CHARGE and two.squad_order == Data.SquadOrder.FOLLOW, "P1 Charge isolated")
	second.issue_player_order(Data.SquadOrder.HOLD)
	check(two.hold_position.distance_to(guest.global_position) < 6 and one.squad_order == Data.SquadOrder.CHARGE, "P2 Hold anchors on guest")
	second.toggle_fire_at_will()
	check(one.fire_at_will and not two.fire_at_will, "fire discipline isolated")
	second.toggle_warhorn()
	check(not state.warhorn_active, "guest cannot sound Warhorn")
	first.toggle_warhorn()
	check(first._selected_squad().has(worker) and not second._selected_squad().has(worker), "militia belongs to P1")
	first.toggle_warhorn()
	check(first.issue_rally(camp + Vector3(6, 0, 8)).is_empty(), "P1 Rally")
	check(second.issue_rally(camp + Vector3(13, 0, 8)).is_empty(), "P2 Rally")
	check(first.is_reforming(one) and second.is_reforming(two) and first.get_rally_position() != second.get_rally_position(), "independent Rally markers")
	first.issue_player_order(Data.SquadOrder.FOLLOW)
	check(first.get_rally_position() == null and second.is_reforming(two), "Follow cancels only the issuing slot's Rally")
	check(state.transfer_warrior(two, 1) and second.get_rally_position() == null and two.fire_at_will, "transfer releases old Rally and adopts fire rules")
	state.transfer_warrior(two, 2)
	check(not state.assign_colony_role(guest, Data.Role.FORAGER), "guest protected from workforce reassignment")
	check(not state.transfer_warrior(one, 3), "unknown slot rejected")
	second.issue_player_order(Data.SquadOrder.RETREAT)
	check(one.squad_order == Data.SquadOrder.FOLLOW and two.squad_order == Data.SquadOrder.RETREAT, "P2 Retreat stays local")
	second.issue_player_order(Data.SquadOrder.FOLLOW)
	two._patrol_angle = 0.0
	two._process_player_warrior(0.016, null)
	check(two.velocity.x > 0.0, "Follow steers toward P2 instead of P1")
	var uid: int = two.unit_id
	var guest_id: int = guest.unit_id
	var leader_id: int = leader.unit_id
	check(state.save_game(SAVE), "write slot snapshot")
	var raw := FileAccess.get_file_as_string(SAVE)
	check(not raw.contains(token) and raw.contains(token.sha256_text()), "campaign contains only the hash")
	check(state.load_game(SAVE), "restore two-slot campaign")
	check(state.commander(2) != null and state.commander(2).unit_id == guest_id, "guest survives load")
	second = first.for_slot(2)
	check(second._selected_squad().size() == 1 and second._selected_squad()[0].unit_id == uid and not second.global_fire_at_will, "restore ownership and fire discipline")
	var legacy: Dictionary = JSON.parse_string(raw)
	legacy.factions["0"].player_slots["2"].unit_id = leader_id
	var bad := FileAccess.open(SAVE, FileAccess.WRITE)
	bad.store_string(JSON.stringify(legacy))
	bad.close()
	check(not state.load_game(SAVE) and state.second_player_id() == guest_id, "reject duplicate commanders without touching live state")
	legacy.factions["0"].erase("player_slots")
	legacy.combat_commands.erase("second")
	for unit in legacy.units:
		unit.erase("commander_slot")
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	check(state.load_game(SAVE) and first.for_slot(2) == null and first._selected_squad().size() >= 3, "legacy v5 returns all warriors to P1")
	state.end_campaign()
	main.queue_free()
	await process_frame
	print("PLAYER SLOTS VERIFICATION ", "PASSED" if failed == 0 else "FAILED", " (", passed, " checks, ", failed, " failed)")
	quit(int(failed > 0))
