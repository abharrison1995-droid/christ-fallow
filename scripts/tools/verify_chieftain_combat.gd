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
	await _verify_spear_sequence()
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
	_check(_pc._chieftain_combat.windup and not _pc.camera.global_basis.is_equal_approx(aim)
		and _pc._chieftain_combat.swing_basis.is_equal_approx(aim) and foe.hp == hp,
		"A side flick leaves the camera free while the windup keeps its opening aim")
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
	_motion(Vector2(375.0, 0.0))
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
	for i in 24:
		await physics_frame
		if _pc._chieftain_combat.blade.size() == 2:
			break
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


## Spear, shield and torch: windup, commit, contact and recovery shared by both views, and swings that respect rock.
func _verify_spear_sequence() -> void:
	_leader.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id": "WOOD_SHIELD"})
	_pc.set_first_person(true)
	_refresh()
	await _steps(16)
	var view: Node = _pc._fp_viewmodel
	_check(view._built_weapon_id == "STONE_SPEAR" and view._built_offhand_id == "WOOD_SHIELD",
		"The outdoor review loadout holds the spear right and the shield left")
	var rest_r: Vector3 = view._right_pivot.position
	var rest_l: Vector3 = view._left_pivot.position

	# Windup cocks the spear back while the button is held, in both views.
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _steps(14)
	var cocked: Vector3 = view._right_pivot.position
	_check(_pc._chieftain_combat.windup and _pc._chieftain_combat.windup_cock() > 0.99 and cocked.z - rest_r.z > 0.07,
		"A held attack cocks the first-person spear back %.2f m before release" % (cocked.z - rest_r.z))
	_pc._chieftain_combat.cancel()
	_mouse(MOUSE_BUTTON_LEFT, false)
	await _steps(4)

	# First person: a plain thrust into an open target.
	var foe := _spawn(1, _site + Vector3.FORWARD * 2.05)
	_toughen(foe)
	var fp := await _trace_thrust(foe, true)
	_check(fp["stages"] == ["COMMIT", "CONTACT", "RECOVERY"],
		"The first-person thrust runs commit, contact and recovery in order: %s" % str(fp["stages"]))
	_check(fp["hit_frame"] >= 0 and fp["hit_phase"] >= _combat.CONTACT_START and fp["hit_phase"] <= _combat.CONTACT_END
		and fp["impact"] == "HIT", "The first-person thrust connects once at phase %.2f inside contact" % fp["hit_phase"])
	_check(fp["hitstop"], "Contact briefly holds the swing so the hit reads")
	await _steps(10)
	_check(view._right_pivot.position.distance_to(rest_r) < 0.03, "Recovery returns the first-person spear to its ready pose")

	# Third person: the same thrust, with the authored clip timed to the shared contact peak.
	_pc.set_first_person(false)
	_refresh()
	_pc.cam_distance = 6.5
	_pc.target_cam_distance = 6.5
	_pc._update_camera(0.0)
	await _steps(3)
	_place(foe, _site + Vector3.FORWARD * 2.05)
	foe.heal(foe.max_hp)
	var tp := await _trace_thrust(foe, false)
	_check(tp["hit_frame"] >= 0 and tp["hit_phase"] >= _combat.CONTACT_START and tp["hit_phase"] <= _combat.CONTACT_END
		and tp["impact"] == "HIT", "The third-person thrust connects once at phase %.2f inside contact" % tp["hit_phase"])
	_check(absi(int(tp["hit_frame"]) - int(fp["hit_frame"])) <= 1,
		"Both views meet contact on the same physics frame (%d and %d after release)" % [fp["hit_frame"], tp["hit_frame"]])
	_check(absf(tp["clip_at_peak"] - tp["strike_phase"]) <= 0.07,
		"The world rig's attack clip reaches its strike frame (%.2f of %.2f) at the shared contact peak" % [tp["clip_at_peak"], tp["strike_phase"]])
	_check(absf(tp["peak_phase"] - _combat.CONTACT_PEAK) <= 0.12,
		"The world rig's spear tip reaches furthest at phase %.2f" % tp["peak_phase"])
	_check(tp["windup_tilt"] > 0.15, "The third-person windup lifts the spear point %.2f before release" % tp["windup_tilt"])
	await _capture_pair("combat-thrust", foe)

	# A miss spends its stamina, completes its recovery and reports no impact.
	_pc.set_first_person(true)
	_refresh()
	_place(foe, _site + Vector3.FORWARD * (_combat_reach() + 0.95))
	var hp: float = foe.hp
	var miss := await _trace_thrust(foe, true)
	_check(miss["hit_frame"] < 0 and foe.hp == hp and miss["impact"] == "" and is_equal_approx(_pc.get_stamina(), 88.0),
		"A thrust beyond reach misses, spends 12 stamina and recovers")
	_check(absf(miss["peak_phase"] - _combat.CONTACT_PEAK) <= 0.09 and miss["draw_back"] > 0.06,
		"The first-person spear draws back %.2f m and reaches full extension at phase %.2f" % [miss["draw_back"], miss["peak_phase"]])

	# A guarded target absorbs the strike and the spear recoils from the block.
	_refresh()
	_place(foe, _site + Vector3.FORWARD * 2.05)
	foe.heal(foe.max_hp)
	# The fixture does not tick, so hits in the preceding review captures can leave a stagger or stun armed.
	foe._stagger_remaining = 0.0
	foe._stun_remaining = 0.0
	foe.combat_wounds.clear()
	_face(foe, _leader.global_position)
	foe._npc_guard_remaining = 2.0
	foe._npc_parry_ready = false
	foe._npc_stamina = 100.0
	hp = foe.hp
	var guarded := await _trace_thrust(foe, true)
	_check(guarded["impact"] == "GUARDED" and hp - foe.hp < fp["damage"] * 0.8,
		"A guarding target blocks the thrust (%.1f of %.1f damage) and the strike reports a guarded impact" % [hp - foe.hp, fp["damage"]])
	_check(guarded["recoil"] > 0.04, "The guarded strike kicks the first-person spear back %.2f m" % guarded["recoil"])
	foe._npc_guard_remaining = 0.0

	# Repeated attacks: each thrust waits for the last, hits exactly once and spends its own stamina.
	_refresh()
	var hits := 0
	for attack in 3:
		_place(foe, _site + Vector3.FORWARD * 2.05)
		foe.heal(foe.max_hp)
		var before: float = foe.hp
		var pressed := false
		for frame in 60:
			_mouse(MOUSE_BUTTON_LEFT, true)
			_mouse(MOUSE_BUTTON_LEFT, false)
			if _pc._chieftain_combat.active():
				pressed = true
				break
			await physics_frame
		var counted := 0
		var previous := before
		for frame in 50:
			await physics_frame
			if foe.hp < previous:
				counted += 1
				previous = foe.hp
			if not _pc._chieftain_combat.active():
				break
		hits += 1 if pressed and counted == 1 else 0
	_check(hits == 3 and _pc.get_stamina() < 70.0, "Three repeated thrusts each wait their turn and hit once (%d of 3)" % hits)

	# Strafing: the committed strike line holds while the chieftain sidesteps.
	_refresh()
	_place(foe, _site + Vector3.FORWARD * 2.0 + Vector3.RIGHT * 0.9)
	foe.heal(foe.max_hp)
	hp = foe.hp
	var start := _leader.global_position
	var strafe := InputEventKey.new()
	strafe.keycode = KEY_D
	strafe.physical_keycode = KEY_D
	strafe.pressed = true
	Input.parse_input_event(strafe)
	Input.flush_buffered_events()
	await _steps(2)
	_mouse(MOUSE_BUTTON_LEFT, true)
	_mouse(MOUSE_BUTTON_LEFT, false)
	var committed: Basis = _pc._chieftain_combat.swing_basis
	var held := true
	var moved_at_contact := 0.0
	for frame in 40:
		await physics_frame
		held = held and (not _pc._chieftain_combat.active() or _pc._chieftain_combat.swing_basis.is_equal_approx(committed))
		if foe.hp < hp and moved_at_contact == 0.0:
			moved_at_contact = _leader.global_position.distance_to(start)
		if not _pc._chieftain_combat.active():
			break
	strafe.pressed = false
	Input.parse_input_event(strafe)
	Input.flush_buffered_events()
	_check(held and foe.hp < hp and moved_at_contact > 0.4,
		"A strafing thrust keeps its committed line and lands after a %.2f m sidestep" % moved_at_contact)

	# Guard feedback with the shield: an absorbed blow shoves the guard back in first person.
	_refresh()
	_place(foe, _site + Vector3.FORWARD * 1.08)
	_key(KEY_X)
	await _steps(24)
	var guard_l: Vector3 = view._left_pivot.position
	var leader_hp: float = _leader.hp
	_apply_enemy_hit(foe)
	await _steps(3)
	var shoved: float = view._left_pivot.position.z - guard_l.z
	_check(_pc._chieftain_combat.guard_impact_kind == "GUARD" and _leader.hp < leader_hp and shoved > 0.04,
		"A held shield guard absorbs the blow and visibly shoves back %.2f m" % shoved)
	_key(KEY_X, false)
	await _steps(4)

	# Torch in the left hand: the same spear timing, with the torch arm fitted around the strike.
	_leader.equip_loadout("__KEEP__", "__KEEP__", {"equipped_offhand_id": "TORCH"})
	_refresh()
	await _steps(4)
	_check(view._built_offhand_id == "TORCH" and view._built_weapon_id == "STONE_SPEAR",
		"The torch loadout keeps the spear right and moves the torch to the left hand")
	var torch_rest: Vector3 = view._left_pivot.position
	await _capture_pair("combat-torch", foe)
	_pc.set_first_person(true)
	_refresh()
	await _steps(16)
	torch_rest = view._left_pivot.position
	_place(foe, _site + Vector3.FORWARD * 2.05)
	foe.heal(foe.max_hp)
	var torch := await _trace_thrust(foe, true)
	_check(torch["impact"] == "HIT" and absi(int(torch["hit_frame"]) - int(fp["hit_frame"])) <= 1,
		"The torch loadout thrust meets contact on the shield loadout's frame (%d and %d)" % [torch["hit_frame"], fp["hit_frame"]])
	_check(torch["left_back"] > 0.06 and torch["left_out"] > 0.04,
		"The torch arm swings back %.2f m and out %.2f m from the extended spear" % [torch["left_back"], torch["left_out"]])
	_refresh()
	_key(KEY_X)
	await _steps(14)
	var torch_guard: Vector3 = view._left_pivot.position
	_check(torch_guard.y - torch_rest.y > 0.08 and torch_guard.x < torch_rest.x + 0.02,
		"Guarding with the torch lifts it out to the side, clear of the crossed shaft")
	_key(KEY_X, false)
	_leader.equip_loadout("__KEEP__", "__KEEP__", {"equipped_offhand_id": "WOOD_SHIELD"})
	await _steps(3)

	# Rock: a wall in the strike line stops the spear, and a target behind it is safe.
	_refresh()
	var wall := _wall(_site + Vector3.FORWARD * 1.25, Vector3(3.0, 3.0, 0.4))
	_place(foe, _site + Vector3.FORWARD * 2.05)
	foe.heal(foe.max_hp)
	hp = foe.hp
	var blocked := await _trace_thrust(foe, true)
	_check(blocked["impact"] == "ROCK" and foe.hp == hp and blocked["closed"],
		"A rock face inside reach stops the thrust before the target behind it")
	_check(blocked["recoil"] > 0.05, "The rock glance jars the spear back %.2f m" % blocked["recoil"])
	wall.queue_free()
	await _steps(2)
	# A wall beside the line leaves a straight thrust free, but a sweep that starts inside the rock is stopped.
	_refresh()
	wall = _wall(_site + Vector3.LEFT * 1.05 + Vector3.FORWARD * 0.7, Vector3(0.4, 3.0, 3.2))
	_place(foe, _site + Vector3.FORWARD * 2.05)
	foe.heal(foe.max_hp)
	hp = foe.hp
	var beside := await _trace_thrust(foe, true)
	_check(beside["impact"] == "HIT" and foe.hp < hp, "A thrust along a rock face still reaches the target ahead")
	_refresh()
	foe.heal(foe.max_hp)
	hp = foe.hp
	_mouse(MOUSE_BUTTON_LEFT, true)
	_motion(Vector2(42.0, 0.0))
	_mouse(MOUSE_BUTTON_LEFT, false)
	for frame in 40:
		await physics_frame
		if not _pc._chieftain_combat.active():
			break
	_check(_pc._chieftain_combat.impact_kind == "ROCK" and foe.hp == hp,
		"A side sweep that opens into the rock wall glances off before it can reach the target")
	wall.queue_free()
	foe.queue_free()
	await _steps(1)
	_refresh()


func _trace_thrust(foe: Node3D, first_person: bool) -> Dictionary:
	var view: Node = _pc._fp_viewmodel
	var rig: Node = _leader._skinned_trial
	var rest_r: Vector3 = view._right_pivot.position
	var rest_l: Vector3 = view._left_pivot.position
	var result := {"stages": [], "hit_frame": -1, "hit_phase": -1.0, "peak_phase": -1.0, "impact": "", "hitstop": false,
		"draw_back": 0.0, "recoil": 0.0, "left_back": 0.0, "left_out": 0.0, "clip_at_peak": -1.0, "strike_phase": 0.0,
		"windup_tilt": 0.0, "damage": 0.0, "closed": false}
	var point := Vector2.INF
	if not first_person:
		point = _pc.camera.unproject_position(foe.global_position)
	var hp: float = foe.hp
	_mouse(MOUSE_BUTTON_LEFT, true, point)
	if not first_person:
		await _steps(12)
		var segment: PackedVector3Array = rig.weapon_segment()
		var facing: Basis = _pc._chieftain_combat.swing_basis
		var forward: Vector3 = -facing.z
		var tip: Vector3 = segment[0] if (segment[0] - _leader.global_position).dot(forward) > (segment[1] - _leader.global_position).dot(forward) else segment[1]
		var base: Vector3 = segment[1] if tip == segment[0] else segment[0]
		result["windup_tilt"] = (tip - base).normalized().y
	_mouse(MOUSE_BUTTON_LEFT, false, point)
	var combat: RefCounted = _pc._chieftain_combat
	var best := INF if first_person else -INF
	var frame := 0
	var last_elapsed := 0.0
	result["strike_phase"] = rig.attack_strike_phase()
	while combat.active() and frame < 60:
		await physics_frame
		frame += 1
		if not combat.active():
			break
		var t: float = combat.phase()
		var stage: String = _combat.stage(t)
		if result["stages"].is_empty() or result["stages"].back() != stage:
			result["stages"].append(stage)
		if combat.elapsed - last_elapsed < 1.0 / 60.0 * 0.6:
			result["hitstop"] = true
		last_elapsed = combat.elapsed
		if foe.hp < hp and result["hit_frame"] < 0:
			result["hit_frame"] = frame
			result["hit_phase"] = t
			result["damage"] = hp - foe.hp
		if combat.contact_closed:
			result["closed"] = true
		result["draw_back"] = maxf(result["draw_back"], view._right_pivot.position.z - rest_r.z)
		result["recoil"] = maxf(result["recoil"], combat.impact_recoil() * 0.075)
		result["left_back"] = maxf(result["left_back"], view._left_pivot.position.z - rest_l.z)
		result["left_out"] = maxf(result["left_out"], rest_l.x - view._left_pivot.position.x)
		if first_person:
			var z: float = view._right_pivot.position.z
			if z < best:
				best = z
				result["peak_phase"] = t
		else:
			var segment: PackedVector3Array = rig.weapon_segment()
			var swing: Basis = combat.swing_basis
			var forward: Vector3 = -swing.z
			var reach := maxf((segment[0] - _leader.global_position).dot(forward), (segment[1] - _leader.global_position).dot(forward))
			if reach > best:
				best = reach
				result["peak_phase"] = t
			if result["clip_at_peak"] < 0.0 and t >= _combat.CONTACT_PEAK:
				var player: AnimationPlayer = rig._animation
				result["clip_at_peak"] = player.current_animation_position / player.current_animation_length
	result["impact"] = combat.impact_kind
	await _steps(2)
	return result


func _toughen(foe: Node3D) -> void:
	foe.max_hp = 2000.0
	foe.hp = 2000.0


func _face(unit: Node3D, point: Vector3) -> void:
	var flat := Vector3(point.x, unit.global_position.y, point.z)
	unit.look_at(flat, Vector3.UP)


func _combat_reach() -> float:
	return 2.55


func _wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var wall := StaticBody3D.new()
	wall.name = "ReviewRockWall"
	wall.collision_layer = 1
	wall.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	wall.add_child(shape)
	var mesh := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	mesh.mesh = cube
	wall.add_child(mesh)
	_scene.add_child(wall)
	wall.global_position = _state.ground_for_overhaul(at) + Vector3.UP * size.y * 0.5
	return wall


func _capture_pair(label: String, foe: Node3D) -> void:
	var directory := ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out-dir="):
			directory = argument.trim_prefix("--out-dir=")
	if directory.is_empty() or not "--capture-review" in OS.get_cmdline_user_args():
		return
	for first_person in [false, true]:
		_pc.set_first_person(first_person)
		_refresh()
		_place(foe, _site + Vector3.FORWARD * 2.05)
		foe.heal(foe.max_hp)
		if not first_person:
			# A three-quarter view from the spear side shows the draw, the drive and the left hand together.
			_pc.cam_yaw = -62.0
			_pc.cam_pitch = 14.0
			_pc.cam_distance = 5.2
			_pc.target_cam_distance = 5.2
			_pc._update_camera(0.0)
		await _steps(4)
		var point: Vector2 = Vector2.INF if first_person else _pc.camera.unproject_position(foe.global_position)
		_mouse(MOUSE_BUTTON_LEFT, true, point)
		_mouse(MOUSE_BUTTON_LEFT, false, point)
		while _pc._chieftain_combat.active() and _pc._chieftain_combat.phase() < _combat.CONTACT_PEAK:
			await physics_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(directory.path_join("%s-%s.png" % [label, "first-person" if first_person else "third-person"]))
		await _steps(30)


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
	_check(_pc.is_javelin_held() and _state.projectiles_container.get_child_count() == count,
		"F winds up the javelin before spawning a projectile")
	for frame in 20:
		if not _pc.is_javelin_held():
			break
		await physics_frame
	_check(_state.projectiles_container.get_child_count() == count + 1, "F releases one javelin")
	await _steps(18)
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
