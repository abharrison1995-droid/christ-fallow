extends SceneTree
## Swept chieftain combat, layout B, and v5 persistence on Crown Ridges.

const Data = preload("res://scripts/core/game_data.gd")
const Save = preload("res://scripts/core/campaign_save.gd")
const SLOT := "user://verify_chieftain_combat.json"

var _state: Node
var _scene: Node
var _pc: Node
var _leader: Node3D
var _combat: Script
var _melee: Script
var _site: Vector3
var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("PASS ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _steps(count: int) -> void:
	for i in count:
		await physics_frame


func _mount() -> void:
	_scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(_scene)
	_pc = _state.player_controller


func _unmount() -> void:
	_state.end_campaign()
	root.remove_child(_scene)
	_scene.queue_free()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Set APPDATA and CHRIST_FALLOW_QA_APPDATA to isolated campaign data.")
		quit(1)
		return
	seed(91723)
	_state = root.get_node("GameState")
	_combat = load("res://scripts/entities/chieftain_combat.gd")
	_melee = load("res://scripts/entities/unit_combat_ai.gd")
	_mount()
	await process_frame
	if not _state.start_new_campaign("Ada", "Combat control QA", Data.Lineage.CRAG_BORN):
		push_error("Unable to start Crown Ridges")
		quit(1)
		return
	_leader = _state.get_faction_leader(0)
	_state.colony_simulation.auto_hysteresis = false
	_state.set_diplomatic_state(0, 1, Data.DiplomaticState.AT_WAR)
	_site = _state.ground_for_overhaul(_leader.global_position + Vector3(46.0, 0.0, 31.0))
	_place(_leader, _site)
	_pc.set_first_person(true)
	_pc.cam_yaw = 0.0
	_pc.fp_pitch = 0.0
	_pc._update_camera(0.0)
	await _steps(3)
	await _verify_unarmed_start()
	_leader.equip_loadout("GREAT_SPEAR")
	await _steps(2)
	_state.hud_controller._sync_leader_action_hint()
	_check(_state.hud_controller._javelin_label.text == "[F] Javelin Ready", "Equipping a spear switches the HUD to a ready javelin")
	await _verify_swing_input()
	await _verify_command_swing()
	await _verify_javelin_reach()
	await _verify_prone_contact()
	await _verify_guard()
	await _verify_live_parry()
	await _verify_npc_exhaustion()
	await _verify_clash()
	await _verify_stamina()
	await _verify_layout()
	await _verify_reload()
	_unmount()
	await process_frame
	if _failures == 0:
		print("CHIEFTAIN COMBAT VERIFICATION PASSED (%d checks)" % _checks)
	else:
		push_error("CHIEFTAIN COMBAT VERIFICATION FAILED (%d of %d failed)" % [_failures, _checks])
	quit(0 if _failures == 0 else 1)


func _place(unit: Node3D, at: Vector3) -> void:
	unit.global_position = _state.ground_for_overhaul(at)
	_state.spatial_index.update_unit(unit)


func _spawn(faction: int, at: Vector3) -> Node3D:
	var unit: Node3D = _state.faction_controllers[faction].spawn_colonist(at, Data.Lineage.CRAG_BORN,
		Data.Gender.MALE, Data.Role.WARRIOR)
	unit.set_physics_process(false)
	unit.equip_loadout("STONE_SPEAR", "NONE")
	_place(unit, at)
	return unit


func _mouse(which: MouseButton, pressed: bool, position: Vector2 = Vector2.INF) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = which
	event.position = root.get_visible_rect().size * 0.5 if position == Vector2.INF else position
	event.pressed = pressed
	root.push_input(event, true)


func _motion(amount: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = amount
	event.position = root.get_visible_rect().size * 0.5
	event.button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
	root.push_input(event, true)


func _key(which: Key, pressed: bool = true) -> void:
	var event := InputEventKey.new()
	event.keycode = which
	event.pressed = pressed
	root.push_input(event, true)


func _refresh() -> void:
	_pc.reset_cooldowns()
	_leader._stagger_remaining = 0.0
	_leader.combat_wounds.clear()
	_leader.heal(_leader.max_hp)
	_place(_leader, _site)
	_pc.cam_yaw = 0.0
	_pc.fp_pitch = 0.0
	_pc._update_camera(0.0)


func _verify_unarmed_start() -> void:
	var stock: Dictionary = _state.factions[0]["stockpile"]
	_check(_leader.equipped_weapon_id == "UNARMED" and _leader.equipped_armor_id == "NONE"
		and stock.values().all(func(amount: int) -> bool: return amount == 0), "New Chieftain starts with fists, no armor and empty gear stock")
	var foe := _spawn(1, _site + Vector3.FORWARD * 1.35)
	_key(KEY_X)
	var guard_factor: float = _pc.defend_melee(foe, {})
	_check(is_equal_approx(guard_factor, 0.68) and not foe.is_staggered(), "An immediate fist guard absorbs 32 percent and cannot shield parry")
	_key(KEY_X, false)
	_refresh()

	foe.armor = 0.0
	var hp: float = foe.hp
	_mouse(MOUSE_BUTTON_LEFT, true)
	_mouse(MOUSE_BUTTON_LEFT, false)
	_check(is_equal_approx(_pc._chieftain_combat.reach, 1.75) and is_equal_approx(_pc._attack_cd, 0.62),
		"Directional fist combat uses 1.75 m reach and a 0.62 s cooldown")
	await _steps(24)
	_check(foe.hp < hp and hp - foe.hp < 18.0, "The fist sweep finds a close target and deals light damage")
	_refresh()

	_place(foe, _site + Vector3.FORWARD * 5.0)
	var projectiles: Node = _state.projectiles_container
	var before := projectiles.get_child_count()
	_key(KEY_F)
	_key(KEY_F, false)
	var pebble: Node = projectiles.get_child(before) if projectiles.get_child_count() > before else null
	_check(is_instance_valid(pebble) and pebble.proj_type == "PEBBLE" and is_equal_approx(pebble.damage, 7.0)
		and _pc._javelin_cd < 1.0, "F launches a weak pebble on a short cooldown")
	hp = foe.hp
	await _steps(27)
	_check(foe.hp < hp and hp - foe.hp <= 8.0, "A live pebble deals light damage to the crosshair target")
	_place(foe, _site + Vector3.FORWARD * 12.5)
	_refresh()
	hp = foe.hp
	_key(KEY_F)
	_key(KEY_F, false)
	await _steps(40)
	_check(is_equal_approx(foe.hp, hp), "A pebble cannot hit a target beyond ten metres")

	_refresh()
	var prefs := root.get_node("Preferences")
	var hud: Node = _state.hud_controller
	prefs.set_keybind("javelin", KEY_Y)
	hud._sync_leader_action_hint()
	_check(hud._javelin_label.text == "[Y] Throw Rock", "The throw hint tracks the rebound key")
	_pc._layout_a = true
	hud._combat_layout_a = true
	hud._sync_leader_action_hint()
	_check(hud._javelin_label.text == "[Y / RMB] Throw Rock", "Layout A advertises the active key and quick right-click")
	before = projectiles.get_child_count()
	_mouse(MOUSE_BUTTON_RIGHT, true)
	_mouse(MOUSE_BUTTON_RIGHT, false)
	_check(projectiles.get_child_count() == before + 1 and projectiles.get_child(before).proj_type == "PEBBLE",
		"Layout A quick right-click uses the same pebble path")
	if projectiles.get_child_count() > before:
		var test_shot := projectiles.get_child(before)
		projectiles.remove_child(test_shot)
		test_shot.queue_free()
	_pc._layout_a = false
	hud._combat_layout_a = false
	prefs.reset_keybinds()
	foe.queue_free()
	await _steps(2)
	_refresh()


func _verify_swing_input() -> void:
	var foe := _spawn(1, _site + Vector3.FORWARD * 2.10)
	var hp: float = foe.hp
	var aim: Basis = _pc.camera.global_basis
	_mouse(MOUSE_BUTTON_LEFT, true)
	_motion(Vector2(42.0, 0.0))
	_check(_pc._chieftain_combat.windup and _pc.camera.global_basis.is_equal_approx(aim) and foe.hp == hp,
		"First-person hold captures a side flick without turning the camera or dealing damage")
	await _steps(9)
	_check(_pc._chieftain_combat.active() and _pc._chieftain_combat.strike == _combat.Strike.SIDE
		and _pc._chieftain_combat.force > 1.2,
		"A completed flick releases while the mouse remains held with %.2fx force" % _pc._chieftain_combat.force)
	for i in 20:
		if foe.hp < hp:
			break
		await physics_frame
	var after_contact: float = foe.hp
	await _steps(20)
	_mouse(MOUSE_BUTTON_LEFT, false)
	_check(after_contact < hp and foe.hp == after_contact and is_equal_approx(_pc.get_stamina(), 74.0),
		"The physics sweep hits once and spends 26 stamina (%.2f damage)" % (hp - foe.hp))
	foe.queue_free()
	await _steps(1)
	_refresh()
	for sample in [[Vector2.ZERO, _combat.Strike.THRUST], [Vector2(0.0, 32.0), _combat.Strike.OVERHEAD], [Vector2(0.0, -32.0), _combat.Strike.RISING]]:
		_pc.reset_cooldowns()
		_mouse(MOUSE_BUTTON_LEFT, true)
		if sample[0] != Vector2.ZERO:
			_motion(sample[0])
		_mouse(MOUSE_BUTTON_LEFT, false)
		_check(_pc._chieftain_combat.active() and _pc._chieftain_combat.strike == sample[1],
			"Release selects %s from the input direction" % _combat.Strike.keys()[sample[1]])


func _verify_command_swing() -> void:
	_pc.set_first_person(false)
	_refresh()
	_pc.cam_distance = 12.0
	_pc.target_cam_distance = 12.0
	_pc._update_camera(0.0)
	var foe := _spawn(1, _site + Vector3.RIGHT * 2.15)
	var hp: float = foe.hp
	var point: Vector2 = _pc.camera.unproject_position(foe.global_position)
	_mouse(MOUSE_BUTTON_LEFT, true, point)
	_mouse(MOUSE_BUTTON_LEFT, false, point)
	_check(_pc._chieftain_combat.active() and -_leader.global_basis.z.dot(Vector3.RIGHT) > 0.90,
		"Command-zoom attack faces the cursor")
	await _steps(38)
	_check(foe.hp < hp, "The command-zoom thrust hits the target selected by the cursor")
	foe.queue_free()
	await _steps(1)
	_pc.set_first_person(true)
	_refresh()


func _verify_prone_contact() -> void:
	var foe := _spawn(1, _site + Vector3.FORWARD * 1.95)
	foe.enter_wounded_state(0)
	var origin: Vector3 = _leader.global_position + Vector3.UP * _leader.get_eye_height() * 0.76
	var prone: Vector3 = foe._skinned_trial.melee_zone_aim("Chest")
	var line := prone - origin
	_pc.fp_pitch = rad_to_deg(atan2(line.y, Vector2(line.x, line.z).length()))
	_pc.cam_yaw = rad_to_deg(atan2(-line.x, -line.z))
	_pc._update_camera(0.0)
	_mouse(MOUSE_BUTTON_LEFT, true)
	_mouse(MOUSE_BUTTON_LEFT, false)
	await _steps(34)
	_check(foe.is_dead, "A downward directional thrust can finish a hostile prone unit")
	foe.queue_free()
	await _steps(1)
	_refresh()


func _verify_javelin_reach() -> void:
	var weapon: String = _leader.get_equipped_weapon_id()
	_leader.equip_loadout("BARBED_JAVELIN")
	var foe := _spawn(1, _site + Vector3.FORWARD * 5.0)
	var hp: float = foe.hp
	_mouse(MOUSE_BUTTON_LEFT, true)
	_mouse(MOUSE_BUTTON_LEFT, false)
	var reach: float = _pc._chieftain_combat.reach
	await _steps(34)
	_check(is_equal_approx(reach, 2.60) and foe.hp == hp,
		"The held javelin swings at 2.60 m and leaves a 5 m target for the throw")
	_leader.equip_loadout(weapon)
	foe.queue_free()
	await _steps(1)
	_refresh()


func _verify_guard() -> void:
	var foe := _spawn(1, _site + Vector3.FORWARD * 1.08)
	var hp: float = _leader.hp
	_key(KEY_X)
	_apply_enemy_hit(foe)
	_check(_leader.hp == hp and is_equal_approx(foe._stagger_remaining, 0.48)
		and is_equal_approx(_pc.get_stamina(), 88.0), "A timely frontal guard parries and staggers the attacker")
	_key(KEY_X, false)
	_refresh()
	foe._stagger_remaining = 0.0
	_key(KEY_X)
	await _steps(16)
	_apply_enemy_hit(foe)
	_check(_pc._chieftain_combat.guarding and _leader.hp < hp and hp - _leader.hp < 16.0
		and _pc.get_stamina() < 92.0, "A held guard reduces frontal damage after the parry window")
	_key(KEY_X, false)
	_refresh()
	_place(foe, _site + Vector3.BACK * 1.08)
	_key(KEY_X)
	_apply_enemy_hit(foe)
	_check(_leader.hp < hp - 20.0 and _pc.get_stamina() == 100.0,
		"A rear hit bypasses the guard without spending impact stamina")
	_key(KEY_X, false)
	_refresh()
	_place(foe, _site + Vector3.RIGHT * 1.15)
	_key(KEY_X)
	_motion(Vector2(55.0, 0.0))
	_apply_enemy_hit(foe)
	_check(_leader.hp == hp and _pc.get_stamina() == 88.0,
		"A directional guard turns a flank hit into a timed parry")
	_key(KEY_X, false)
	foe.queue_free()
	await _steps(1)
	_refresh()


func _apply_enemy_hit(foe: Node3D) -> void:
	var weapon: Dictionary = Data.WEAPON_DEFS["STONE_SPEAR"].duplicate()
	weapon["knockback_chance"] = 0.0
	_melee.apply_melee_damage(foe, _leader, 36.0, 1, weapon, false, 0.0,
		{"point": _leader.global_position + Vector3.UP * 1.34, "zone": Data.HitZone.TORSO})


func _verify_live_parry() -> void:
	var foe := _spawn(1, _site + Vector3.FORWARD * 1.08)
	var hp: float = _leader.hp
	_melee.engage_target(foe, _leader)
	var swing: RefCounted = foe._npc_melee_swing
	foe.set_physics_process(true)
	await _steps(11)
	_key(KEY_X)
	for i in 18:
		if swing == null or swing._connected:
			break
		await physics_frame
	_check(swing != null and swing._connected and foe.is_staggered() and _leader.hp == hp and not _pc._chieftain_combat.guarding,
		"A live NPC's posed weapon contact runs through the timed player parry")
	_key(KEY_X, false)
	foe.queue_free()
	await _steps(1)
	_refresh()


func _verify_npc_exhaustion() -> void:
	var foe := _spawn(1, _site + Vector3.FORWARD * 1.08)
	var hp: float = _leader.hp
	foe.attack_damage = 38.0
	foe._npc_stamina = 0.0
	_melee.engage_target(foe, _leader)
	var swing: RefCounted = foe._npc_melee_swing
	_check(swing != null and is_equal_approx(swing.clip_speed, 0.65) and swing.duration > 0.80 and swing.damage < 24.0,
		"An exhausted NPC prepares a weaker strike at 65% clip speed")
	foe.set_physics_process(true)
	await _steps(37)
	_check(swing != null and swing._connected and _leader.hp < hp,
		"The slowed NPC animation still resolves on contact")
	foe.queue_free()
	await _steps(1)
	_refresh()


func _verify_clash() -> void:
	var foe := _spawn(1, _site + Vector3.FORWARD * 1.4)
	_mouse(MOUSE_BUTTON_LEFT, true)
	_motion(Vector2(42.0, 0.0))
	_mouse(MOUSE_BUTTON_LEFT, false)
	await _steps(6)
	var blade: PackedVector3Array = _pc._chieftain_combat.blade
	if blade.size() != 2:
		_check(false, "A released swing presents a live blade during its contact phase")
	else:
		var midpoint := (blade[0] + blade[1]) * 0.5
		var distant := PackedVector3Array([midpoint + Vector3.UP, midpoint + Vector3.UP + Vector3.RIGHT])
		var crossing := PackedVector3Array([midpoint + Vector3.UP, midpoint - Vector3.UP])
		_check(not _pc.try_deflect_melee(foe, distant) and _pc._chieftain_combat.active(),
			"Separated weapon segments let the swing continue")
		_check(_pc.try_deflect_melee(foe, crossing) and _leader.is_staggered() and foe.is_staggered()
			and not _pc._chieftain_combat.active(), "Crossing a live chieftain blade recoils both fighters")
	foe.queue_free()
	await _steps(1)
	_refresh()


func _verify_stamina() -> void:
	var start := _leader.global_position
	var shift := InputEventKey.new()
	shift.keycode = KEY_SHIFT
	shift.pressed = true
	var walk := InputEventKey.new()
	walk.keycode = KEY_W
	walk.pressed = true
	Input.parse_input_event(shift)
	Input.parse_input_event(walk)
	Input.flush_buffered_events()
	await _steps(12)
	shift.pressed = false
	walk.pressed = false
	Input.parse_input_event(walk)
	Input.parse_input_event(shift)
	Input.flush_buffered_events()
	_check(_leader.global_position.distance_to(start) > 0.5 and _pc.get_stamina() < 97.0,
		"Moving with Shift spends stamina through the normal sprint path")
	_refresh()
	_key(KEY_SPACE)
	_check(is_equal_approx(_pc.get_stamina(), 74.0) and _pc._dash_timer > 0.0,
		"Space dash debits 26 from the shared stamina pool")
	_refresh()
	_mouse(MOUSE_BUTTON_LEFT, true)
	_mouse(MOUSE_BUTTON_LEFT, false)
	var rested: float = _pc._chieftain_combat.force
	var time: float = _pc._chieftain_combat.duration
	_refresh()
	_pc._chieftain_combat.stamina = 0.0
	_key(KEY_SPACE)
	_check(_pc._dash_timer == 0.0, "Exhaustion prevents another dash")
	_mouse(MOUSE_BUTTON_LEFT, true)
	_mouse(MOUSE_BUTTON_LEFT, false)
	_check(_pc._chieftain_combat.active() and _pc._chieftain_combat.force < rested * 0.6 and _pc._chieftain_combat.duration > time,
		"An exhausted thrust still releases with %.2fx force and %.2fs duration" % [
			_pc._chieftain_combat.force, _pc._chieftain_combat.duration])
	await _steps(12)
	_check(_pc.get_stamina() == 0.0, "Stamina stays empty through its recovery delay")
	await _steps(50)
	_check(_pc.get_stamina() > 4.0, "Stamina regenerates through the campaign physics clock")
	_refresh()
	_pc._chieftain_combat.stamina = 5.0
	_mouse(MOUSE_BUTTON_LEFT, true)
	_mouse(MOUSE_BUTTON_LEFT, false)
	_check(_pc.get_stamina() == 0.0 and _pc._chieftain_combat.force > 0.35 and _pc._chieftain_combat.force < rested,
		"A swing uses the last five stamina and scales its force to the amount paid")
	_refresh()


func _verify_layout() -> void:
	var ally := _spawn(0, _site + Vector3.FORWARD * 1.45)
	var count: int = _state.projectiles_container.get_child_count()
	_mouse(MOUSE_BUTTON_RIGHT, true)
	_mouse(MOUSE_BUTTON_RIGHT, false)
	_check(_state.projectiles_container.get_child_count() == count, "Layout B right-click creates no javelin")
	_pc.fp_pitch = -7.0
	await _steps(2)
	_key(KEY_I)
	_check(_state.hud_controller._inspector_panel.visible and _state.hud_controller._inspector_panel._inspected_unit == ally,
		"I opens the reticle ally Inspector")
	_state.hud_controller._close_inspector()
	_key(KEY_F)
	_check(_state.projectiles_container.get_child_count() == count + 1, "F still throws a javelin")
	_mouse(MOUSE_BUTTON_LEFT, true)
	_key(KEY_M)
	_mouse(MOUSE_BUTTON_LEFT, false)
	_check(not _pc._chieftain_combat.windup and not _pc._chieftain_combat.active(), "The World Map cancels an unfinished gesture")
	_key(KEY_M)
	ally.queue_free()
	await _steps(2)
	_refresh()


func _verify_reload() -> void:
	_pc._chieftain_combat.stamina = 32.5
	_mouse(MOUSE_BUTTON_LEFT, true)
	_check(_state.save_game(SLOT), "Save a v5 snapshot with partial stamina and an unfinished windup")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SLOT))
	var invalid := raw.duplicate(true)
	invalid["player_controller"]["stamina_ratio"] = 1.01
	_check(Save.unpack(invalid).is_empty(), "v5 rejects out-of-range stamina")
	var old := raw.duplicate(true)
	old["player_controller"].erase("stamina_ratio")
	_check(not Save.unpack(old).is_empty(), "Older v5 snapshots may omit stamina")
	_check(_state.load_game(SLOT) and is_equal_approx(_pc.get_stamina(), 32.5) and not _pc._chieftain_combat.windup,
		"Warm v5 load restores stamina and cancels the windup")
	_unmount()
	await process_frame
	_mount()
	await process_frame
	_check(_state.load_game(SLOT) and is_equal_approx(_pc.get_stamina(), 32.5) and not _pc._chieftain_combat.active(),
		"Cold v5 load restores the same stamina from disk")
	DirAccess.remove_absolute(SLOT)
