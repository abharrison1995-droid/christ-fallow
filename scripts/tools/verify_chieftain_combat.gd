extends SceneTree

const Stroke = preload("res://scripts/tools/verify_harness.gd")
## Swept chieftain combat, layout B, and v5 persistence on Crown Ridges.

const Data = preload("res://scripts/core/game_data.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const COMBAT_SEED := 91723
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
	seed(COMBAT_SEED)
	_state = root.get_node("GameState")
	_combat = load("res://scripts/entities/chieftain_combat.gd")
	_melee = load("res://scripts/entities/unit_combat_ai.gd")
	_mount()
	await process_frame
	# The narrow parry depends on the test ground and knockback. Neither
	# placement nor the knockback RNG is controlled by the global seed.
	if not _state.start_new_campaign("Ada", "Combat control QA", Data.Lineage.CRAG_BORN, Layout.DEFAULT_ID, true, COMBAT_SEED):
		push_error("Unable to start Crown Ridges")
		quit(1)
		return
	_leader = _state.get_faction_leader(0)
	_state._knockback_rng.seed = COMBAT_SEED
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
	_check(_state.hud_controller._javelin_label.text == "[F] Quick  [MMB/Y] Throw", "Equipping a spear switches the HUD to a ready javelin")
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
	event.screen_relative = amount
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
	if _pc._chieftain_combat.solid != null:
		_pc._chieftain_combat.solid.reset_aim()
	# Separate cases must not inherit stun or motion from a previous live hit.
	_leader._stagger_remaining = 0.0
	_leader._stun_remaining = 0.0
	_leader._pinned_remaining = 0.0
	_leader._knockback_vel = Vector3.ZERO
	_leader.velocity = Vector3.ZERO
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
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _steps(3)
	var guard: RefCounted = _pc._chieftain_combat
	var hand: Vector3 = guard.solid.world_grip[0]
	_check(guard.intercept(hand + Vector3.FORWARD, hand, {}) == "ARM" and is_equal_approx(guard.defend("ARM", {}), 0.68),
		"An intercepted punch absorbs 32 percent and cannot parry")
	_mouse(MOUSE_BUTTON_LEFT, false)
	_refresh()
	foe.armor = 0.0
	var hp: float = foe.hp
	_place(foe, _site + Vector3.FORWARD * 0.85)
	_mouse(MOUSE_BUTTON_RIGHT, true)
	await _steps(4)
	_check(foe.hp == hp and not guard.windup, "Holding still does no damage")
	# Use a quick hook. A slow drag can place the hand without impact.
	for i in 12:
		_motion(Vector2(-24.0, 0.0))
		await physics_frame
	await _steps(10)
	_mouse(MOUSE_BUTTON_RIGHT, false)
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
	_check(hud._javelin_label.text == "[Y] Throw Rock", "The captured right arm takes precedence over Layout A")
	before = projectiles.get_child_count()
	_mouse(MOUSE_BUTTON_RIGHT, true)
	_mouse(MOUSE_BUTTON_RIGHT, false)
	_check(projectiles.get_child_count() == before, "Releasing the right arm cannot also throw a pebble")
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
	var camera: Basis = _pc.camera.global_basis
	_mouse(MOUSE_BUTTON_RIGHT, true)
	await _steps(2)
	var solid: RefCounted = _pc._chieftain_combat.solid
	var tip: Vector3 = solid.world_tip[1]
	_motion(Vector2(70, -40))
	await _steps(8)
	_check(tip.distance_to(solid.world_tip[1]) > 0.2 and camera.is_equal_approx(_pc.camera.global_basis), "A diagonal stroke moves the held point and locks the view")
	_mouse(MOUSE_BUTTON_RIGHT, false)
	_check(not _pc._chieftain_combat.active(), "Release ends the stroke immediately")
	_refresh()


func _verify_command_swing() -> void:
	_pc.set_first_person(false)
	_refresh()
	_pc.cam_distance = 12.0
	_pc.target_cam_distance = 12.0
	_pc._update_camera(0.0)
	_mouse(MOUSE_BUTTON_LEFT, true)
	_mouse(MOUSE_BUTTON_LEFT, false)
	_check(_pc.is_mouse_look_active() and not _pc._chieftain_combat.active(), "A command view press enters mouse look without a release swing")
	var foe := _spawn(1, _site + Vector3.FORWARD * 1.86)
	var hp: float = foe.hp
	_mouse(MOUSE_BUTTON_LEFT, true)
	await Stroke.thrust(self)
	_mouse(MOUSE_BUTTON_LEFT, false)
	_check(foe.hp < hp, "Two-hand Great Spear thrust lands from third person")
	foe.queue_free()
	await _steps(1)
	_pc.set_first_person(true)
	_refresh()


func _verify_prone_contact() -> void:
	var foe := _spawn(1, _site + Vector3.FORWARD * 1.25)
	foe.enter_wounded_state(0)
	var origin: Vector3 = _pc.camera.global_position
	var prone: Vector3 = foe._skinned_trial.melee_zone_aim("Chest")
	var line := prone - origin
	_pc.fp_pitch = rad_to_deg(atan2(line.y, Vector2(line.x, line.z).length()))
	_pc.cam_yaw = rad_to_deg(atan2(-line.x, -line.z))
	_pc._update_camera(0.0)
	await Stroke.thrust(self)
	await _steps(14)
	_check(foe.is_dead, "A downward directional thrust can finish a hostile prone unit")
	foe.queue_free()
	await _steps(1)
	_refresh()


func _verify_javelin_reach() -> void:
	var weapon: String = _leader.get_equipped_weapon_id()
	_leader.equip_loadout("BARBED_JAVELIN")
	var foe := _spawn(1, _site + Vector3.FORWARD * 5.0)
	var hp: float = foe.hp
	await Stroke.thrust(self)
	_check(foe.hp == hp and _pc._chieftain_combat.solid.weapon_id == "BARBED_JAVELIN",
		"The held javelin leaves a 5 m target for the throw")
	_leader.equip_loadout(weapon)
	foe.queue_free()
	await _steps(1)
	_refresh()


func _verify_guard() -> void:
	_leader.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id": "WOOD_SHIELD"})
	var foe := _spawn(1, _site + Vector3.FORWARD * 1.5)
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _steps(3)
	var hand: Vector3 = _pc._chieftain_combat.solid.world_grip[0]
	_check(_pc.defend_melee(foe, {"point": hand}) == 0.0 and foe.is_staggered(), "Fresh shield contact parries the attacker")
	await _steps(14)
	_check(_pc.defend_melee(foe, {"point": hand}) < 1.0, "A held shield reduces a blow on the hand")
	_place(foe, _site + Vector3.BACK * 1.5)
	var stamina: float = _pc.get_stamina()
	_check(_pc.defend_melee(foe, {}) == 1.0 and stamina == _pc.get_stamina(), "A rear hit bypasses the shield")
	_mouse(MOUSE_BUTTON_LEFT, false)
	foe.queue_free()
	await _steps(2)
	_refresh()


func _verify_live_parry() -> void:
	_pc.set_first_person(false)
	await _steps(30)
	_refresh()
	_leader.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id": "NONE"})
	_pc.third_person_combat_look = true
	_leader.rotation.y = 0.0
	_pc.cam_pitch = 16.0
	_pc.cam_distance = 3.9
	_pc.target_cam_distance = 3.9
	_pc._refresh_look_hud()
	await _steps(6)
	var foe := _spawn(1, _site + Vector3.FORWARD * 1.42)
	foe.melee_rank = 3
	foe.move_speed = 0.0
	foe._attack_cd = 6.0
	foe._tactical_think_cd = 6.0
	foe.rotation.y = PI
	foe.set_physics_process(true)
	_state.physical_tiers.promote_now(_state, foe)
	await _steps(14)
	_place(foe, _site + Vector3.FORWARD * 1.42)
	foe.rotation.y = PI
	foe.velocity = Vector3.ZERO
	_mouse(MOUSE_BUTTON_RIGHT, true)
	_mouse(MOUSE_BUTTON_LEFT, true)
	for i in 8:
		_motion(Vector2(8, -6))
		await physics_frame
	# Let the held shaft settle across the incoming chest line.
	await _steps(18)
	var hp: float = _leader.hp
	var swing: RefCounted = load("res://scripts/entities/npc_melee_swing.gd").new()
	var weapon: Dictionary = Data.WEAPON_DEFS["STONE_SPEAR"]
	var profile: Dictionary = load("res://scripts/entities/npc_duel_ai.gd").pick_attack_profile(foe, _leader, weapon, "THRUST")
	# The held diagonal guards a chest thrust. Use the explicit aim override
	# so the rank-3 random head pick cannot move the test strike above it.
	profile["gap"] = "Chest"
	swing.prepare(foe, _leader, "SPEAR_THRUST", weapon, 18.0, false, profile)
	foe._npc_melee_swing = swing
	foe.play_attack_animation("SPEAR_THRUST", swing.duration)
	for i in 52:
		if foe._npc_melee_swing == null:
			break
		foe.rotation.y = PI
		foe.velocity = Vector3.ZERO
		await physics_frame
	_check(swing.stopped_kind == "PARRY" and _leader.hp == hp,
		"A held diagonal spear intercepts the live NPC thrust (%s)" % swing.stopped_kind)
	_mouse(MOUSE_BUTTON_RIGHT, false)
	_mouse(MOUSE_BUTTON_LEFT, false)
	foe.queue_free()
	await _steps(1)
	_refresh()


func _verify_npc_exhaustion() -> void:
	var foe := _spawn(1, _site + Vector3.FORWARD * 1.08)
	var hp: float = _leader.hp
	foe.rotation.y = PI
	foe.attack_damage = 38.0
	foe._npc_stamina = 0.0
	_melee.engage_target(foe, _leader)
	var swing: RefCounted = foe._npc_melee_swing
	_check(swing != null and is_equal_approx(swing.clip_speed, 0.65) and swing.duration > 0.80 and swing.damage < 24.0,
		"An exhausted NPC prepares a weaker strike at 65% clip speed")
	foe.set_physics_process(true)
	await _steps(52)
	_check(swing != null and swing._connected and _leader.hp < hp,
		"The slowed NPC animation still resolves on contact")
	foe.queue_free()
	await _steps(1)
	_refresh()


func _verify_clash() -> void:
	var foe := _spawn(1, _site + Vector3.FORWARD * 1.4)
	_mouse(MOUSE_BUTTON_RIGHT, true)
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


## The full physical suite separately measures wall stops, shields and penetration.
func _verify_spear_sequence() -> void:
	for first_person in [false, true]:
		_pc.set_first_person(first_person)
		_pc.third_person_combat_look = true
		_refresh()
		_pc._refresh_look_hud()
		var foe := _spawn(1, _site + Vector3.FORWARD * 1.5)
		var hp: float = foe.hp
		await _steps(5)
		await Stroke.thrust(self)
		var solid: RefCounted = _pc._chieftain_combat.solid
		_check(foe.hp < hp and solid.last_head_speed > 0.0 and solid.max_penetration_m < 0.03,
			"Stone Spear and shield land a physical thrust in %s person" % ("first" if first_person else "third"))
		foe.queue_free()
		await _steps(3)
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
	await _steps(25)
	shift.pressed = false
	walk.pressed = false
	Input.parse_input_event(walk)
	Input.parse_input_event(shift)
	Input.flush_buffered_events()
	_check(_leader.global_position.distance_to(start) > 0.5 and _pc.get_stamina() < 97.0,
		"Moving with Shift spends stamina through the normal sprint path")
	_refresh()
	_key(root.get_node("Preferences").get_keybind("roll"))
	_check(is_equal_approx(_pc.get_stamina(), 74.0) and _pc._dash_timer > 0.0,
		"Bound roll debits 26 from the shared stamina pool")
	_refresh()
	var geometry := load("res://scripts/entities/weapon_geometry.gd")
	var rested: Dictionary = geometry.evaluate_impact("STONE_SPEAR", 8.0, false, true, 1.0, 1)
	var tired: Dictionary = geometry.evaluate_impact("STONE_SPEAR", 8.0, false, true, 0.0, 1)
	var partial: Dictionary = geometry.evaluate_impact("STONE_SPEAR", 8.0, false, true, 0.4, 1)
	_check(tired.force < partial.force and partial.force < rested.force, "Partial stamina pays for partial impact force")
	_pc._chieftain_combat.spend(100.0)
	_key(root.get_node("Preferences").get_keybind("roll"))
	_check(_pc._dash_timer == 0.0, "Exhaustion prevents another dash")
	await _steps(12)
	_check(_pc.get_stamina() == 0.0, "Stamina stays empty through its recovery delay")
	await _steps(50)
	_check(_pc.get_stamina() > 4.0, "Stamina regenerates through the campaign physics clock")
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


func _arm_appearance() -> Array:
	var actor: Node = _state.get_faction_leader(0)
	_pc.set_first_person(true)
	_pc._update_camera(0.0)
	var vm: Node = _pc._fp_viewmodel
	var arm: MeshInstance3D = vm._right_pivot.get_node("Forearm")
	var skin: Color = arm.material_override.albedo_color
	var rig: Node = actor._skinned_trial
	_check(rig.arm_skin.a > 0.0 and skin.is_equal_approx(rig.arm_skin), "Viewmodel uses the creator rig skin")
	return [actor.body_variant, actor.skin_tone, actor.face_preset, _state.tribal_attire_for(actor), vm._girth, skin]


func _verify_reload() -> void:
	var look := _arm_appearance()
	_pc._chieftain_combat.stamina = 32.5
	_mouse(MOUSE_BUTTON_LEFT, true)
	_check(_state.save_game(SLOT), "Save a v5 snapshot with partial stamina and an held arm")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SLOT))
	var invalid := raw.duplicate(true)
	invalid["player_controller"]["stamina_ratio"] = 1.01
	_check(Save.unpack(invalid).is_empty(), "v5 rejects out-of-range stamina")
	var old := raw.duplicate(true)
	old["player_controller"].erase("stamina_ratio")
	_check(not Save.unpack(old).is_empty(), "Older v5 snapshots may omit stamina")
	_check(_state.load_game(SLOT) and is_equal_approx(_pc.get_stamina(), 32.5) and not _pc._chieftain_combat.active(),
		"Warm v5 load restores stamina and releases the arm")
	_check(_arm_appearance() == look, "Warm load restores creator arm proportions, skin and attire")
	_unmount()
	await process_frame
	_mount()
	await process_frame
	_check(_state.load_game(SLOT) and is_equal_approx(_pc.get_stamina(), 32.5) and not _pc._chieftain_combat.active(),
		"Cold v5 load restores the same stamina from disk")
	_check(_arm_appearance() == look, "Cold load restores creator arm proportions, skin and attire")
	DirAccess.remove_absolute(SLOT)
	if "--capture-31a" in OS.get_cmdline_user_args():
		await _capture_restored_grips()


func _capture_restored_grips() -> void:
	var out := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			out = arg.trim_prefix("--out-dir=")
	if out.is_empty():
		_check(false, "Provide --out-dir for restored grip views")
		return
	_leader = _state.get_faction_leader(0)
	_refresh()
	_leader.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id": "WOOD_SHIELD"})
	_spawn(0, _site + Vector3(-0.3, 0.0, -1.95))
	var observer := Camera3D.new()
	root.add_child(observer)
	for fp in [true, false]:
		_pc.set_first_person(fp)
		_pc.third_person_combat_look = not fp
		_pc._update_camera(0.0)
		if not fp:
			observer.current = true
			observer.global_position = _site + Vector3(2.45, 1.40, -1.65)
			observer.look_at(_site + Vector3(0, 1.23, -0.60))
		await _steps(12)
		_mouse(MOUSE_BUTTON_RIGHT, true)
		_mouse(MOUSE_BUTTON_LEFT, true)
		await _steps(10)
		await RenderingServer.frame_post_draw
		var name := "grip-fp.png" if fp else "grip-side.png"
		var saved := root.get_texture().get_image().save_png(out.path_join(name))
		_check(saved == OK and _pc._chieftain_combat.solid.any_active(), "Cold load grip capture " + name)
		_mouse(MOUSE_BUTTON_LEFT, false)
		_mouse(MOUSE_BUTTON_RIGHT, false)
		await _steps(20)
	_pc.camera.current = true
	root.remove_child(observer)
	observer.queue_free()
