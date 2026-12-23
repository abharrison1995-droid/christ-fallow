extends SceneTree
## Fixed-step input trials on the production Crown Ridges combat and Arena paths.

const Data = preload("res://scripts/core/game_data.gd")
const WEAPONS := ["WAR_CLUB", "OBSIDIAN_CLEAVER", "STONE_SPEAR"]
const OPPONENTS := [
	{"name": "Spearman", "class": Data.WarriorClass.SPEARMAN, "weapon": "STONE_SPEAR", "count": 1},
	{"name": "Club Brute", "class": Data.WarriorClass.BRUTE, "weapon": "WAR_CLUB", "count": 1},
	{"name": "Three Knife-Raiders", "class": Data.WarriorClass.KNIFE_RAIDER, "weapon": "FLINT_DIRK", "count": 3},
]
const STEP := 1.0 / 60.0
const LIMIT := 720

var _state: Node
var _arena_rules: Script
var _player: Node
var _leader: Node3D
var _hud: Control
var _layout_a := false
var _walking := false
var _errors := 0
var _inputs := 0
var _out := ""


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		_errors += 1


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Set both app data variables to the same isolated directory.")
		quit(1)
		return
	_out = scratch
	var smoke := "--smoke" in OS.get_cmdline_user_args()
	_layout_a = "--combat-layout-a" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out = arg.trim_prefix("--out-dir=")
		elif arg == "--small-ui" or arg == "--large-ui":
			root.get_node("Preferences").set_value("ui_scale", 0.9 if arg == "--small-ui" else 1.1)
	seed(53205)
	_state = root.get_node("GameState")
	_arena_rules = load("res://scripts/core/arena_rules.gd")
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	if not _state.start_new_campaign("Ada", "Arena Controls", Data.Lineage.CRAG_BORN):
		quit(1)
		return
	_state.skip_awakening_guide()
	_leader = _state.get_faction_leader(0)
	_player = _state.player_controller
	_hud = _state.hud_controller
	var site: Vector3 = _state.ground_for_overhaul(_leader.global_position + Vector3(46, 0, 31))
	_state.faction_controllers[0].spawn_building("GRAND_ARENA", site, 0.0, true)
	_state.set_diplomatic_state(0, 5, Data.DiplomaticState.AT_WAR)

	if "--controls-only" in OS.get_cmdline_user_args():
		await _verify_field_controls(site)
	else:
		var rows: Array[Dictionary] = []
		for first_person in [false, true]:
			for opponent in OPPONENTS:
				for weapon in WEAPONS:
					for armour in ["NONE", "BONE_GUARD"]:
						if smoke and (opponent != OPPONENTS[0] or armour != "NONE"):
							continue
						rows.append(await _duel(first_person, opponent, weapon, armour))
		var completed := rows.filter(func(row: Dictionary) -> bool: return row.has("outcome")).size()
		_check(completed == (6 if smoke else 36), "Matched Arena matrix completed")
		var file := FileAccess.open(_out.path_join("arena-results.json"), FileAccess.WRITE)
		_check(file != null, "Recorded one JSON result per Arena bout")
		if file != null:
			file.store_string(JSON.stringify(rows, "\t"))
	_state.end_campaign()
	root.remove_child(scene)
	scene.queue_free()
	await process_frame
	print("O5E ARENA CONTROLS ", "PASSED" if _errors == 0 else "FAILED",
		" layout=", "A" if _layout_a else "B", " checks_failed=", _errors)
	quit(0 if _errors == 0 else 1)


func _duel(first_person: bool, opponent: Dictionary, weapon: String, armour: String) -> Dictionary:
	# Repeat the same starting gear, wounds, fighter ranks and random rolls for A and B.
	seed(53213)
	_leader.treat_bleeding()
	_leader.combat_wounds.clear()
	_leader.arena_recovery_remaining = 0.0
	_leader._stagger_remaining = 0.0
	_leader._pinned_remaining = 0.0
	_leader._knockback_vel = Vector3.ZERO
	_leader._interrupt_attack_for_stagger()
	_leader.equip_loadout(weapon, armour)
	_leader.heal(_leader.max_hp)
	_player.reset_cooldowns()
	_state.arena_cooldown = 0.0
	if not _state.start_arena_bout(_arena_rules.MODE_CHIEFTAIN, 1, []):
		_check(false, "Could not start the live Arena bout")
		return {}
	for original in _state.arena_bout["opponent_nodes"]:
		original._unregister_from_index()
		original.queue_free()
	var origin: Vector3 = _state.arena_bout["arena_pos"]
	var enemies: Array[Node3D] = []
	for index in int(opponent["count"]):
		var offset: float = _arena_rules._spread_offset(index, opponent["count"], 1.35)
		var position := origin + Vector3(2.6, 0, offset)
		var foe: Node3D = _arena_rules._spawn_opponent(_state, {
			"kind": "human", "lineage": Data.Lineage.CRAG_BORN, "warrior_class": opponent["class"],
			"weapon_id": opponent["weapon"], "armor_id": armour, "unit_name": opponent["name"],
		}, position, origin)
		foe.look_at(origin + Vector3(-2.6, 0, offset))
		enemies.append(foe)
	_state.arena_bout["opponent_nodes"] = enemies
	_player.set_first_person(first_person)
	_player.cam_yaw = -90.0
	_player.fp_pitch = -9.0
	_player.camera_pivot.global_position = _leader.global_position + Vector3.UP * 1.4
	_player._update_camera(0.0)
	await _steps(3)

	_inputs = 0
	var start := Engine.get_physics_frames()
	var first_swing := -1
	var first_contact := -1
	var swings := 0
	var guards := 0
	var defended_swing: RefCounted
	var wrong_actions := 0
	var health := _health_total(enemies)
	while _state.is_arena_bout_active() and Engine.get_physics_frames() - start < LIMIT:
		var foe := _nearest_enemy(enemies)
		if foe == null:
			await physics_frame
			continue
		var distance := Vector2(_leader.global_position.x - foe.global_position.x,
			_leader.global_position.z - foe.global_position.z).length()
		var combat: RefCounted = _player._chieftain_combat
		if not combat.active() and not _leader.is_staggered():
			_aim_at(foe, distance > 1.95)
			_walk(distance > 1.95)
			var incoming: RefCounted = foe._npc_melee_swing
			if not _walking and incoming != null and incoming != defended_swing and _player.get_stamina() >= 20.0:
				var window: float = incoming.defense_window() - incoming._elapsed
				if window > 0.0 and window <= 0.15:
					defended_swing = incoming
					_motion(_point(foe), Vector2.ZERO)
					_key_edge(KEY_X, true)
					guards += int(combat.guarding)
					await _steps(9)
					_key_edge(KEY_X, false)
					continue
			if not _walking and _player._attack_cd <= 0.0:
				var point := _point(foe)
				_mouse(MOUSE_BUTTON_LEFT, true, point)
				_motion(point, Vector2(39, 0))
				_mouse(MOUSE_BUTTON_LEFT, false, point)
				if combat.active():
					swings += 1
					if first_swing < 0:
						first_swing = Engine.get_physics_frames() - start
				else:
					wrong_actions += 1
		await _steps(3)
		var remaining := _health_total(enemies)
		if remaining < health and first_contact < 0 and _leader.arena_recovery_remaining <= 0.0:
			first_contact = Engine.get_physics_frames() - start
		health = remaining
	_walk(false)
	var elapsed := Engine.get_physics_frames() - start
	var outcome := "Knockout" if _leader.arena_recovery_remaining > 0.0 else (
		"Time limit" if _state.is_arena_bout_active() else "Victory")
	if _state.is_arena_bout_active():
		_state.forfeit_arena_bout()
	await _steps(2)
	_check(not _state.is_arena_bout_active() and not _leader.is_arena_combatant and not _player.is_spectating_arena,
		"Exited live Arena and restored campaign controls")
	var row := {
		"layout": "A" if _layout_a else "B", "pov": "first person" if first_person else "command zoom",
		"opponents": opponent["name"], "weapon": weapon, "armour": armour,
		"outcome": outcome, "first_swing_s": _seconds(first_swing), "first_contact_s": _seconds(first_contact),
		"duration_s": _seconds(elapsed), "inputs": _inputs, "swings": swings, "guards": guards, "wrong_actions": wrong_actions,
	}
	print("ARENA_ROW ", JSON.stringify(row))
	return row


func _verify_field_controls(site: Vector3) -> void:
	_place(_leader, site)
	_player.cam_yaw = 0.0
	_player.camera_pivot.global_position = site + Vector3.UP * 1.4
	_player._update_camera(0.0)
	var spear := _spawn(site + Vector3(0, 0, -1.7), Data.WarriorClass.SPEARMAN)
	var knife := _spawn(site + Vector3(-3.0, 0, -2.0), Data.WarriorClass.KNIFE_RAIDER)
	var recovering := _spawn(site + Vector3(3.0, 0, -2.0), Data.WarriorClass.SPEARMAN)
	recovering.arena_recovery_remaining = 60.0
	var commands: Node = _state.combat_command_system
	knife.squad_order = Data.SquadOrder.HOLD
	await _steps(3)
	_hud._update_squad_bar()
	_check(_hud._squad_status.text == "Mixed" and commands.get_squad_status()["selected_count"] == 2,
		"Mixed orders count the two eligible members and exclude the recovering fighter")
	_hud.toggle_drawer("MENU")
	await _steps(2)
	var drawer: Node = _hud._drawer_views["MENU"]
	_check(drawer._orders_status.text == "Mixed" and drawer._squad_buttons[-1].text.ends_with("(2)"),
		"Tribal Command reports the same order and recipient count")
	_hud.close_drawer()
	for first_person in [false, true]:
		_player.set_first_person(first_person)
		await _steps(2)
		for order in [Data.SquadOrder.RETREAT, Data.SquadOrder.GUARD_BASE]:
			_inputs = 0
			var start := Engine.get_physics_frames()
			if _layout_a:
				_key(KEY_F4 if order == Data.SquadOrder.RETREAT else KEY_F6)
			else:
				_key(KEY_G)
				await physics_frame
				_key(KEY_4 if order == Data.SquadOrder.RETREAT else KEY_5)
			var recipients := int(spear.squad_order == order) + int(knife.squad_order == order)
			var extra := int(recovering.squad_order == order)
			_check(recipients == 2 and extra == 0 and commands.selected_warrior_class == -1
				and not _hud._order_strip_open, "Order applied to the same two recipients and left selection intact")
			print("ORDER_ROW ", JSON.stringify({"layout": "A" if _layout_a else "B", "first_person": first_person,
				"order": Data.SQUAD_ORDER_NAMES[order], "edges": _inputs, "seconds": _seconds(Engine.get_physics_frames() - start),
				"correct_recipients": recipients, "wrong_recipients": extra}))
		if not _layout_a:
			_key(KEY_G)
			var old_yaw: float = _player.cam_yaw
			var point: Vector2 = root.get_visible_rect().size * 0.5
			_mouse(MOUSE_BUTTON_RIGHT, true, point)
			_motion(point, Vector2(14, 0))
			_mouse(MOUSE_BUTTON_RIGHT, false, point)
			_check(_hud._order_strip_open and _player.cam_yaw != old_yaw, "Right drag still turns the camera with Orders open")
			_key(KEY_6)
			_check(commands.selected_warrior_class == -1, "6 cannot change squad selection while Orders is open")
			_key(KEY_ESCAPE)
			_check(not _hud._order_strip_open and not _state.is_paused, "Escape only dismisses Orders")
			_key(KEY_G)
			_key(KEY_M)
			_check(_hud._world_map.visible and not _hud._order_strip_open, "World Map closes Orders")
			_key(KEY_ESCAPE)
	_player.set_first_person(false)
	_player.cam_yaw = 0.0
	_player._update_camera(0.0)
	var before_fire: bool = commands.global_fire_at_will
	_key(KEY_F5)
	_key(KEY_H)
	_check(commands.global_fire_at_will != before_fire and _state.warhorn_active, "Fire at Will and Warhorn keep their shortcuts")
	_key(KEY_H)
	_key(KEY_F5)
	_key(KEY_4)
	_check(commands.get_squad_status()["selected_count"] == 0 and _hud._squad_status.text == "No available warriors",
		"An empty Archer squad reports no recipients")
	_key(KEY_1)
	_player.reset_cooldowns()
	_player._update_camera(0.0)
	var hostile: Node3D = _arena_rules._spawn_opponent(_state, {
		"kind": "human", "lineage": Data.Lineage.CRAG_BORN, "warrior_class": Data.WarriorClass.SPEARMAN,
		"weapon_id": "STONE_SPEAR", "unit_name": "Rival Spearman"
	}, site + Vector3(2.0, 0, 2.65), site)
	hostile.is_arena_opponent = false
	hostile.set_physics_process(false)
	_place(hostile, hostile.global_position)
	await _steps(2)
	var ally_point := _point(spear)
	_mouse(MOUSE_BUTTON_LEFT, true, ally_point)
	_mouse(MOUSE_BUTTON_LEFT, false, ally_point)
	var inspected: bool = _hud._inspector_panel.visible
	var swung: bool = _player._chieftain_combat.active()
	_check(inspected == _layout_a and swung != _layout_a, "Friendly click exposes the intended A/B separation")
	print("FRIENDLY_CLICK intent=swing inspected=", inspected, " swung=", swung, " wrong_actions=", int(inspected))
	_hud._close_inspector()
	_player.reset_cooldowns()
	_place(hostile, site + Vector3(0.35, 0, -2.25))
	_player.set_first_person(true)
	_player.fp_pitch = -7.0
	_player._update_camera(0.0)
	var reticle := root.get_visible_rect().size * 0.5
	_mouse(MOUSE_BUTTON_LEFT, true, reticle)
	_mouse(MOUSE_BUTTON_LEFT, false, reticle)
	_check(_player._chieftain_combat.active() and not _hud._inspector_panel.visible,
		"First-person attack still swings with a friendly and hostile nearby")
	_player.set_first_person(false)
	_player.reset_cooldowns()
	_leader.equip_loadout("HUNTING_BOW", "NONE")
	var point: Vector2 = root.get_visible_rect().size * 0.44
	_mouse(MOUSE_BUTTON_LEFT, true, point)
	_mouse(MOUSE_BUTTON_LEFT, false, point)
	var shots: Node = _state.projectiles_container
	_check(shots.get_child_count() > 0, "Hunting Bow still launches from the attack input")
	_leader.equip_loadout("STONE_SPEAR", "NONE")
	var before := shots.get_child_count()
	if _layout_a:
		_mouse(MOUSE_BUTTON_RIGHT, true, point)
		_mouse(MOUSE_BUTTON_RIGHT, false, point)
	else:
		_key(KEY_F)
	_check(shots.get_child_count() == before + 1, "Javelin throws through the selected layout after switching gear")
	_hud._update_squad_bar()
	_check(_hud._javelin_label.text.ends_with("2s") and _hud._leader_weapon_label.text == "Flint-Tipped Wooden Spear",
		"The shared HUD identifies the equipped spear and javelin cooldown")
	if "--capture" in OS.get_cmdline_user_args():
		if not _layout_a:
			_key(KEY_G)
		await process_frame
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png(_out.path_join("orders.png")) == OK, "Capture the live order HUD")


func _spawn(point: Vector3, warrior_class: int) -> Node3D:
	var unit: Node3D = _state.faction_controllers[0].spawn_colonist(point, Data.Lineage.CRAG_BORN,
		Data.Gender.MALE, Data.Role.WARRIOR)
	unit.set_role_and_class(Data.Role.WARRIOR, warrior_class)
	unit.set_physics_process(false)
	_place(unit, point)
	return unit


func _place(unit: Node3D, point: Vector3) -> void:
	unit.global_position = _state.ground_for_overhaul(point)
	_state.spatial_index.update_unit(unit)


func _nearest_enemy(enemies: Array[Node3D]) -> Node3D:
	var nearest: Node3D
	var best := INF
	for foe in enemies:
		if not is_instance_valid(foe) or foe.is_dead:
			continue
		var distance := _leader.global_position.distance_squared_to(foe.global_position)
		if distance < best:
			nearest = foe
			best = distance
	return nearest


func _health_total(enemies: Array[Node3D]) -> float:
	var total := 0.0
	for foe in enemies:
		if is_instance_valid(foe) and not foe.is_dead:
			total += foe.hp
	return total


func _aim_at(foe: Node3D, moving: bool) -> void:
	if not moving and not _player.is_first_person:
		return
	var target: Vector3 = foe.projectile_aim_point()
	var from: Vector3 = _leader.global_position if moving else _player.camera.global_position
	var delta := target - from
	var yaw := rad_to_deg(atan2(-delta.x, -delta.z))
	var dx := wrapf(yaw - _player.cam_yaw, -180.0, 180.0)
	var dy := 0.0
	if _player.is_first_person:
		var pitch := rad_to_deg(atan2(delta.y, Vector2(delta.x, delta.z).length()))
		dy = (pitch - _player.fp_pitch) / -0.20 if not moving else 0.0
	var relative := Vector2(dx / (-0.24 if _player.is_first_person else -0.28), dy)
	if relative.length() >= 8.0:
		var point := _point(foe)
		_mouse(MOUSE_BUTTON_RIGHT, true, point)
		_motion(point, relative)
		_mouse(MOUSE_BUTTON_RIGHT, false, point)


func _point(unit: Node3D) -> Vector2:
	return root.get_visible_rect().size * 0.5 if _player.is_first_person else _player.camera.unproject_position(unit.global_position)


func _walk(pressed: bool) -> void:
	if _walking == pressed:
		return
	_walking = pressed
	var event := InputEventKey.new()
	event.keycode = KEY_W
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	_inputs += 1


func _key(code: Key) -> void:
	for pressed in [true, false]:
		_key_edge(code, pressed)


func _key_edge(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	root.push_input(event, true)
	_inputs += 1


func _mouse(button: MouseButton, pressed: bool, point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = button
	event.pressed = pressed
	root.push_input(event, true)
	_inputs += 1


func _motion(point: Vector2, relative: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	event.relative = relative
	root.push_input(event, true)
	_inputs += 1


func _steps(count: int) -> void:
	for i in count:
		await physics_frame


func _seconds(ticks: int) -> Variant:
	return snappedf(ticks * STEP, 0.001) if ticks >= 0 else null
