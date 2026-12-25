extends SceneTree
## Last-survivor regression on the live Custom Battle map. Only the
## Chieftain gets the high-HP, stun-resistant harness profile for sustained measurement.

const Data = preload("res://scripts/core/game_data.gd")
const Harness = preload("res://scripts/tools/verify_harness.gd")

var state: Node
var chief: CharacterBody3D
var army: Array
var held := {}
var out := ""
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if ok:
		print("PASS ", label)
	else:
		failures += 1
		push_error("FAIL " + label)


func _photo(label: String) -> void:
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_jpg(out.path_join(label + ".jpg"), 0.93) == OK, label)


func _run() -> void:
	if not Harness.isolated_user_data():
		quit(1)
		return
	state = root.get_node("GameState")
	var session: Node = load("res://scripts/systems/custom_battle_session.gd").new()
	root.add_child(session)
	await process_frame
	seed(421)
	var counts := {"SPEARMAN_T0": 10, "KNIFE_RAIDER_T0": 10, "BRUTE_T0": 10}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			out = arg.trim_prefix("--out-dir=")
		if arg == "--short":
			counts = {"KNIFE_RAIDER_T0": 30}
	var mass := "--mass" in OS.get_cmdline_user_args()
	var setup := {"cap": 1500, "seed": 421, "spectate": false,
		"player": {"counts": {"SPEARMAN_T0": 1}, "units": 1, "chieftain_tier": 0},
		"cpu": {"counts": counts, "units": 30, "chieftain_tier": 0}}
	if mass:
		setup.player = setup.cpu.duplicate(true)
	if not state._use_campaign_world() or not await session.launch(setup):
		push_error("FAIL launch")
		quit(1)
		return
	state.player_controller.follow_window_focus = false
	physics_frame.connect(Harness.keep_held_keys.bind(held))
	chief = state.get_faction_leader(0)
	Harness.steady_reaction_target(chief, 5000.0)
	army = state.get_faction_units(1)
	if mass:
		# Let both armies lock on first. Force only friendly casualties,
		# preserving enemy routes, swings and cooldowns across the change.
		var contact := false
		for tick in 120:
			await physics_frame
			if not contact:
				for enemy in army:
					if is_instance_valid(enemy) and enemy._npc_melee_swing != null:
						contact = true
						break
		await _photo("battle")
		var survivors: Array = state.get_faction_units(0)
		check(survivors.size() > 1 and contact, "Both armies reached contact")
		for ally in survivors:
			if ally != chief and not ally.is_dead:
				ally._die(army[0], 1)
	else:
		await _staged_approach()
	check(state.get_faction_units(0).size() == 1 and army.size() == 31, "Last survivor against thirty warriors and a chief")
	if "--three" in OS.get_cmdline_user_args():
		state.ammo.spears = 3
	var initial: int = state.ammo.spears
	for phase in ["stand", "retreat", "throw"]:
		await _pressure(phase)
	if mass:
		check(state.ammo.spears == 0 and chief.empty_bundle(), "Exhaust %d shafts during live pressure" % initial)
		check(state.ammo.drops.size() == initial, "Recoverable player shots only")
		if not state.ammo.drops.is_empty():
			var drop: Node3D = state.ammo.drops[0]
			Harness.place_unit(state, chief, drop.global_position)
			var event := InputEventKey.new()
			event.keycode = KEY_E
			event.pressed = true
			root.push_input(event, true)
			event.pressed = false
			root.push_input(event, true)
			check(state.ammo.spears == 1 and state.ammo.drops.size() == initial - 1, "Custom E retrieves one spear")
	session.return_to_title()
	await process_frame
	await process_frame
	if failures == 0:
		print("P3 ENGAGEMENT VERIFICATION PASSED")
	quit(0 if failures == 0 else 1)


func _staged_approach() -> void:
	var home := chief.global_position
	var positions := []
	for u in army:
		positions.append(u.global_position)
		u.set_physics_process(false)
		Harness.place_unit(state, u, u.global_position + Vector3.FORWARD * 60.0)
	var friend: CharacterBody3D
	for ally in state.get_faction_units(0):
		if ally != chief:
			friend = ally
	state.combat_command_system.issue_player_order(Data.SquadOrder.FOLLOW)
	friend._patrol_angle = PI * 0.5
	Harness.place_unit(state, friend, home + Vector3.BACK * 4.5)
	for stop in ["straight", "corner", "reverse"]:
		await _follow(friend, stop)
	friend._die(army[0], 1)
	Harness.place_unit(state, chief, home)
	state.player_controller._update_camera(0.0)
	await _retarget(home)
	for i in army.size():
		var u: CharacterBody3D = army[i]
		Harness.place_unit(state, u, positions[i])
		u.clear_combat_target()
		u.set_physics_process(true)


# A defeated ally's last position remains inside the route reuse radius.
# Start just inside arrival tolerance and make the next step cross it.
func _retarget(home: Vector3) -> void:
	var foe: CharacterBody3D = state.get_faction_leader(1)
	var old := home + Vector3.FORWARD * 3.5
	Harness.place_unit(state, foe, old + Vector3.BACK * 0.13)
	foe._nav_waypoint(old)
	foe.clear_combat_target()
	foe.set_physics_process(true)
	var flips := 0
	var last := 0.0
	var committed := false
	for i in 150:
		await physics_frame
		if last * foe.velocity.z < -1.0:
			flips += 1
		last = foe.velocity.z
		if foe._npc_melee_swing != null:
			committed = true
			break
	print("PURSUIT reversals=", flips, " distance=", foe.global_position.distance_to(chief.global_position))
	check(committed and flips < 4, "Pursuer leaves the old destination and commits")
	foe.set_physics_process(false)
	foe.clear_combat_target()
	foe._attack_cd = 0.0
	foe.velocity = Vector3.ZERO
	foe._overhaul_route.cancel()


func _follow(friend: CharacterBody3D, label: String) -> void:
	var worst := 0.0
	var idle := 0.0
	var start := friend.global_position
	var farthest := 0.0
	var drift := 0.0
	var key := KEY_W
	Harness.hold_key(held, key, true)
	for tick in 270:
		if tick == 80 and label != "straight":
			Harness.hold_key(held, key, false)
			key = KEY_D if label == "corner" else KEY_S
			Harness.hold_key(held, key, true)
		if tick == 150:
			Harness.hold_key(held, key, false)
		var yaw := friend.rotation.y
		await physics_frame
		var turn := absf(angle_difference(yaw, friend.rotation.y))
		worst = maxf(worst, turn)
		if tick > 210:
			idle += turn
			drift += Vector2(friend.velocity.x, friend.velocity.z).length() / 60.0
		farthest = maxf(farthest, start.distance_to(friend.global_position))
		if tick == 180:
			await _photo(label)
	print("FOLLOW ", label, " turn=", rad_to_deg(worst), " idle=", rad_to_deg(idle), " distance=", friend.global_position.distance_to(chief.global_position), " travel=", start.distance_to(friend.global_position))
	check(farthest > 2.0 and drift < 0.1 and worst < 0.4 and idle < 0.3, label + " settles without snapping")


func _pressure(label: String) -> void:
	var retreat := label == "retreat"
	var initial := chief.global_position
	var hp: float = chief.hp
	var starts := 0
	var peak := 0
	var quiet := 0
	var gap := 0
	# Do not count a swing already underway at the phase boundary twice.
	var swings := {}
	for u in army:
		if is_instance_valid(u) and not u.is_dead:
			swings[u.unit_id] = u._npc_melee_swing
	# Keep quick throw on cooldown during the first two measurements.
	var throwing := label == "throw"
	state.player_controller._javelin_cd = 0.0 if throwing else 15.0
	var fighters := {}
	var shots := 0
	var closest := INF
	for tick in 540:
		if retreat and tick % 90 == 0:
			Harness.hold_key(held, KEY_S, true)
		if retreat and tick % 90 == 42:
			Harness.hold_key(held, KEY_S, false)
		if throwing and tick % 90 == 0:
			var event := InputEventKey.new()
			event.keycode = KEY_F
			event.pressed = true
			root.push_input(event, true)
			event.pressed = false
			root.push_input(event, true)
			if state.player_controller.is_javelin_held():
				shots += 1
		await physics_frame
		var active := 0
		quiet += 1
		for u in army:
			if not is_instance_valid(u) or u.is_dead:
				continue
			var d: float = u.global_position.distance_to(chief.global_position)
			closest = minf(closest, d)
			var swing: RefCounted = u._npc_melee_swing
			if swing != null and swing.target == chief:
				active += 1
				if swings.get(u.unit_id) != swing:
					starts += 1
					fighters[u.unit_id] = true
					quiet = 0
			swings[u.unit_id] = swing
		gap = maxi(gap, quiet)
		peak = maxi(peak, active)
		if tick == 300:
			await _photo(label)
		if tick % 120 == 119:
			print("TRACE ", label, " t=", tick, " starts=", starts, " active=", active, " hp=", chief.hp, " near=", closest)
	print("PRESSURE ", label, " starts=", starts, " fighters=", fighters.size(), " longest=", gap, " peak=", peak, " damage=", hp - chief.hp, " travel=", initial.distance_to(chief.global_position), " throws=", shots)
	check(peak <= 3, label + " at most three simultaneous melee swings")
	check(shots > 0 if throwing else state.player_controller._javelin_cd > 0.0, label + " throw input isolated")
	if retreat:
		check(initial.distance_to(chief.global_position) > 1.0, "Chieftain retreats under pressure")
	check(starts >= 3 and fighters.size() >= 2 and gap < 240 and hp > chief.hp, label + " sustained physical pressure")
