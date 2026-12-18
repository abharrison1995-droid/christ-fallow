extends SceneTree
## N2. Host input and per-actor interior probes on real Crown Ridges terrain.
const Data = preload("res://scripts/core/game_data.gd")
const Harness = preload("res://scripts/tools/verify_harness.gd")
const SAVE := "user://verify_host_actions.json"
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
	check(state.register_second_player(guest, "local probe".sha256_text()), "bind second actor")
	var remote: Node = load("res://scripts/entities/remote_input_controller.gd").new()
	main.add_child(remote)
	check(remote.bind_guest() and state.player_controller != remote, "remote controller has no host camera")
	check(not remote.submit("move", Vector2.INF) and not state.order_for_slot(3, Data.SquadOrder.CHARGE), "invalid actor and movement refused")
	check(state.transfer_warrior(two, 2) and remote.submit("order", Data.SquadOrder.CHARGE), "P2 order accepted")
	check(two.squad_order == Data.SquadOrder.CHARGE and one.squad_order != Data.SquadOrder.CHARGE, "host squad untouched")
	check(remote.submit("move", Vector2.RIGHT), "accept movement intent")
	var before := guest.global_position
	for i in range(10):
		await physics_frame
	check(guest.global_position.distance_to(before) > 0.1, "guest actually moves")
	check(state.nearest_player(guest.global_position) == guest and state.nearest_player(camp) == leader, "each player can be nearest")
	var bands = load("res://scripts/core/wild_bands.gd")
	check(bands._distance_sq(state, guest.global_position, camp, camp) < 0.01, "guest keeps distant band loaded")
	check(not remote.submit("place", {"type": "CAMPFIRE", "point": Vector3.INF}), "refuse invalid placement")
	check(remote.submit("attack", guest.global_position + Vector3.RIGHT) and not remote.submit("attack", camp), "host refuses a second press while holding the arm")
	check(remote.submit("drag", Vector2(-68, 0)), "host accepts a held stroke")
	await physics_frame
	await physics_frame
	check(remote._chieftain_combat.solid.world_ready[1], "guest weapon advances without a local camera")
	check(remote.submit("release") and not remote.submit("drag", Vector2.LEFT), "release ends the guest stroke")
	var pile: Node3D = state.world_node.player_node("pn:4")
	var original := leader.global_position
	guest.global_position = pile.global_position + Vector3.RIGHT
	leader.global_position = pile.global_position + Vector3.BACK
	var gathering = load("res://scripts/core/player_gathering.gd")
	check(remote.submit("harvest", "pn:4") and state.harvest_player_node("pn:4", leader, gathering.HAND_TOOL).get("reason") == "felled",
		"host resolves competing pickup claims once")
	leader.global_position = original
	guest.global_position = before
	var placed := false
	for i in range(12):
		var point := before + Vector3(6, 0, 0).rotated(Vector3.UP, i * TAU / 12.0)
		if remote.submit("place", {"type": "CAMPFIRE", "point": point}):
			placed = true
			break
	check(placed, "host validates and places a guest blueprint")
	var cave: Node = state.world_node.cave_expedition
	var prior: String = guest.equipped_offhand_id
	var host_pos := leader.global_position
	check(cave._enter(guest, remote, cave._pilot_cave()), "guest takes the Hollow Jaw loan")
	check(state.active_interior(guest) == cave and state.active_interior(leader) == null, "guest inside, host outside")
	check(cave.is_hand_l_loaned(guest) and not cave.is_hand_l_loaned(leader) and not cave.toggle_torch(leader), "torch belongs only to occupant")
	check(remote.submit("torch") and not cave.torch_lit and remote.submit("torch") and cave.torch_lit, "guest controls only their loan")
	check(state.actor_focus(guest) == cave.map_focus() and state.actor_focus(leader) == host_pos, "map anchors split")
	check(not state.save_game(SAVE), "guest interior cannot corrupt v5 host saves")
	guest.global_position = cave.INTERIOR_ORIGIN + cave.Layout.EXIT
	check(remote.submit("interact") and not cave.is_active() and guest.equipped_offhand_id == prior
		and leader.global_position == host_pos, "Interact exits and returns loan without moving host")
	var opening: Node = state.opening_cavern()
	var old_state: String = opening.state
	var old_left: bool = opening.left_cave
	opening.state = "pending"
	opening.left_cave = false
	var guest_pos := guest.global_position
	leader.global_position = opening.INTERIOR_ORIGIN
	check(not state.is_world_held(), "one inside leaves valley running")
	guest.global_position = opening.INTERIOR_ORIGIN
	check(state.is_world_held(), "both inside hold valley")
	leader.global_position = host_pos
	guest.global_position = guest_pos
	opening.state = old_state
	opening.left_cave = old_left
	remote.queue_free()
	await process_frame
	check(not guest.is_player_controlled, "unbind restores NPC control")
	state.end_campaign()
	main.queue_free()
	await process_frame
	print("HOST ACTIONS VERIFICATION ", "PASSED" if failed == 0 else "FAILED", " (", passed, " checks, ", failed, " failed)")
	quit(int(failed > 0))
