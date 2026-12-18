extends SceneTree
## Isolated K0 range. --play leaves the same fixture under live control. --cave starts in room one.
const Data = preload("res://scripts/core/game_data.gd")
const World = preload("res://scripts/core/world_layout.gd")
const Hollow = preload("res://scripts/systems/opening_cavern_layout.gd")
const Harness = preload("res://scripts/tools/verify_harness.gd")
const Gathering = preload("res://scripts/core/player_gathering.gd")

var state: Node
var pc: Node
var leader: CharacterBody3D
var target: CharacterBody3D
var combat: RefCounted
var site: Vector3
var cave := "--cave" in OS.get_cmdline_user_args()
var playing := "--play" in OS.get_cmdline_user_args()
var weapon := "STONE_SPEAR"
var output := ""
var checks := 0
var failures := 0
var legend := Label.new()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok:
		print("PASS ", label)
	else:
		failures += 1
		push_error("FAIL " + label)


func _steps(count: int) -> void:
	for i in count:
		await physics_frame


func _run() -> void:
	if not Harness.isolated_user_data():
		push_error("Use isolated APPDATA and CHRIST_FALLOW_QA_APPDATA for the range.")
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			output = arg.trim_prefix("--out-dir=")
	seed(91723)
	state = root.get_node("GameState")
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	if not state.start_new_campaign("Ada", "Training", Data.Lineage.CRAG_BORN, World.DEFAULT_ID, true, 91723, cave):
		push_error("FAIL Could not start range")
		quit(1)
		return
	if not cave:
		state.skip_awakening_guide()
	state.colony_simulation.auto_hysteresis = false
	state.set_diplomatic_state(0, 1, Data.DiplomaticState.AT_WAR)
	pc = state.player_controller
	combat = pc._chieftain_combat
	leader = state.get_faction_leader(0)
	site = state.ground_for_overhaul(state.valley_layout.camp_position(0) + Vector3(4, 0, 5))
	target = state.faction_controllers[1].spawn_colonist(site, Data.Lineage.CRAG_BORN, Data.Gender.MALE, Data.Role.WARRIOR)
	target.set_physics_process(false)
	physics_frame.connect(_refresh_target)
	target.equip_loadout("STONE_SPEAR", "NONE")
	if cave:
		state.opening_cavern()._enter(leader, pc)
		site = Hollow.ORIGIN + Vector3(0, 0.04, 46)
	else:
		# Keep wanderers and wildlife out of the isolated sparring lane.
		for other in state.spatial_index.query_units_in_radius(site, 50.0):
			if other != leader and other != target:
				other.set_physics_process(false)
				if other.global_position.distance_to(site) < 10.0:
					Harness.place_unit(state, other, site + Vector3(15, 0, 0))
		for animal in state.spatial_index.query_wildlife_in_radius(site, 50.0):
			animal.set_physics_process(false)
	var layer := CanvasLayer.new()
	layer.layer = 5
	scene.add_child(layer)
	layer.add_child(legend)
	legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	legend.add_theme_font_size_override("font_size", 17)
	legend.add_theme_constant_override("outline_size", 6)
	legend.add_theme_color_override("font_outline_color", Color("23180e"))
	legend.position = Vector2(22, 16)
	pc.follow_window_focus = playing
	pc.k0_enabled = true
	_reset()
	await _steps(12)
	root.window_input.connect(_control)
	if playing:
		return
	_key(KEY_F6)
	_check(not pc.k0_enabled, "F6 selects physical melee")
	_key(KEY_F7)
	_check(leader.get_equipped_weapon_id() == "UNARMED", "F7 swaps to fists")
	_key(KEY_F6)
	_key(KEY_F7)
	_key(KEY_F8)
	_check(pc.k0_enabled and leader.get_equipped_weapon_id() == "STONE_SPEAR", "F8 resets the selected mode and gear")
	for first_person in [false, true]:
		pc.set_first_person(first_person)
		for id in ["UNARMED", "STONE_SPEAR"]:
			weapon = id
			await _compare()
	await _interruptions()
	await _wall()
	await _bow()
	if not cave:
		await _harvest()
		await _torch()
	state.end_campaign()
	root.remove_child(scene)
	scene.queue_free()
	await process_frame
	if failures == 0:
		print("HELD MELEE VERIFICATION PASSED (%d checks)" % checks)
	else:
		push_error("HELD MELEE VERIFICATION FAILED (%d/%d)" % [failures, checks])
	quit(0 if failures == 0 else 1)


## The standing opponent has no AI tick. Keep the normal impact flash and allow unlimited practice.
func _refresh_target() -> void:
	if not is_instance_valid(target) or state.is_paused:
		return
	target._update_hit_flash(1.0 / Engine.physics_ticks_per_second)
	if playing and target.hp < target.max_hp * 0.5:
		target.heal(target.max_hp)


func _control(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or state.is_paused:
		return
	match event.keycode:
		KEY_F8:
			pass
		KEY_F6:
			pc.k0_enabled = not pc.k0_enabled
		KEY_F7:
			weapon = "UNARMED" if weapon == "STONE_SPEAR" else "STONE_SPEAR"
		_:
			return
	_reset()


func _reset() -> void:
	pc.reset_cooldowns()
	pc._fp_viewmodel.reset_pose()
	state._knockback_rng.seed = 91723
	pc.third_person_combat_look = true
	pc._first_person_cursor = false
	pc._look_needs_resume = false
	pc.cam_distance = 5.5
	pc.target_cam_distance = 5.5
	pc.cam_pitch = 16.0
	pc.cam_yaw = 0.0
	pc.fp_pitch = 0.0
	leader.equip_loadout(weapon, "NONE", {"equipped_offhand_id": "NONE"})
	leader.global_position = site
	leader.velocity = Vector3.ZERO
	leader.rotation.y = 0.0
	state.spatial_index.update_unit(leader)
	Harness.steady_reaction_target(target, 2000.0)
	target.armor = 0.0
	target.global_position = site + Vector3.FORWARD * 1.32
	if not cave:
		target.global_position = state.ground_for_overhaul(target.global_position)
	target.rotation.y = PI
	state.spatial_index.update_unit(target)
	pc.camera_pivot.global_position = site + Vector3.UP
	pc._update_camera(0.0)
	pc._refresh_look_hud()
	legend.text = "%s    %s    F6 mode    F7 gear    F8 reset    Z view    J mouse" % [
		"K0 · Hold + sweep left" if pc.k0_enabled else "Physical · Hold + steer", Data.WEAPON_DEFS[weapon].name]


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.window_input.emit(event)


func _button(down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = root.get_visible_rect().get_center()
	event.pressed = down
	root.push_input(event, true)


func _move(x: float, y: float = 0.0) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = Vector2(x, y)
	event.position = root.get_visible_rect().get_center()
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event, true)


func _capture(label: String) -> void:
	if output.is_empty():
		return
	await RenderingServer.frame_post_draw
	var path := output.path_join(("hollow-" if cave else "camp-") + label + ".png")
	_check(root.get_texture().get_image().save_png(path) == OK, "Captured " + label)


func _compare() -> void:
	var label := ("fp-" if pc.is_first_person else "tp-") + weapon.to_lower()
	pc.k0_enabled = false
	_reset()
	await _steps(8)
	var start: float = target.hp
	_button(true)
	await _steps(8)
	_check(combat.guarding and combat.held == null and not combat.windup, label + " physical arm")
	_button(false)
	await _steps(10)
	_check(target.hp == start and not combat.active(), label + " release without movement never hits")
	pc.k0_enabled = true
	_reset()
	await _steps(6)
	start = target.hp
	_button(true)
	await _steps(52)
	_check(combat.held != null and target.hp == start, label + " idle beyond classic windup")
	_button(false)
	await _steps(2)
	_check(not combat.active() and target.hp == start and pc._attack_cd == 0.0, label + " release is inert")
	_button(true)
	await _steps(2)
	_move(38, -54)
	await _steps(10)
	await _capture(label + "-pose")
	_check(target.hp == start, label + " raised hand is clear of the opponent")
	_button(false)
	_reset()
	await _steps(4)
	_button(true)
	await _steps(2)
	var hand := _hand()
	var yaw: float = pc.cam_yaw
	_move(-110)
	var sensitivity := 0.24 if pc.is_first_person else 0.28
	_check(is_equal_approx(pc.cam_yaw - yaw, 110.0 * sensitivity * 0.18), label + " 18% look")
	var stopped := false
	for i in 10:
		await physics_frame
		if target.hp < start:
			stopped = combat.hitstop_remaining > 0.0
			break
	_check(stopped and combat.hit_ids.has(target.get_instance_id()), label + " held hit with hit-stop")
	await _capture(label + "-held")
	var hit: float = target.hp
	var fast: float = combat.force
	var push: float = target._knockback_vel.length()
	await _steps(12)
	_check(_hand().distance_to(hand) > 0.1, label + " right hand follows arc")
	_move(36)
	await _steps(12)
	_check(target.hp == hit, label + " no repeat credit on overlap")
	_move(-190)
	await _steps(30)
	_check(combat.held != null and combat.held.aim.length() <= 1.001 and target.hp == hit, label + " bounded backswing")
	_move(235)
	await _steps(18)
	_check(target.hp < hit, label + " deliberate return stroke rearms")
	_button(false)
	yaw = pc.cam_yaw
	_move(10)
	_check(is_equal_approx(yaw - pc.cam_yaw, sensitivity * 10.0) and not combat.active(), label + " normal look on release")
	_reset()
	await _steps(4)
	_button(true)
	for i in 30:
		_move(-3)
		await physics_frame
		if target.hp < start:
			break
	_check(target.hp < start and combat.force < fast * 0.5 and target._knockback_vel.length() < push, label + " slow contact weaker than fast")
	_button(false)


func _hand() -> Vector3:
	if pc.is_first_person:
		return pc._fp_viewmodel._right_pivot.position
	var sk: Skeleton3D = leader._skinned_trial._skeleton
	return sk.get_bone_global_pose(sk.find_bone("Hand.R")).origin


func _interruptions() -> void:
	_reset()
	_button(true)
	pc.follow_window_focus = true
	pc._on_window_focus_exited()
	_check(not combat.active() and not pc.is_mouse_look_active(), "Focus loss cancels hold")
	pc._on_window_focus_entered()
	pc.follow_window_focus = false
	_button(false)
	_reset()
	_button(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _steps(3)
	_check(not combat.active() and not pc.is_mouse_look_active(), "External capture loss cancels hold")
	_button(false)


func _wall() -> void:
	_reset()
	var wall := StaticBody3D.new()
	wall.collision_layer = 2 if cave else 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 3.0, 0.10)
	shape.shape = box
	wall.add_child(shape)
	root.add_child(wall)
	wall.global_position = site + Vector3(0, 1.2, -0.65)
	await _steps(4)
	var hp: float = target.hp
	_button(true)
	_move(-140)
	await _steps(9)
	_check(target.hp == hp and combat.contact_closed and combat.impact_kind == "ROCK", "Stone closes contact before target")
	_button(false)
	root.remove_child(wall)
	wall.queue_free()


func _bow() -> void:
	weapon = "HUNTING_BOW"
	_reset()
	await _steps(4)
	_button(true)
	await _steps(23)
	_check(pc._bow_drawing and combat.held == null, "Bow draws independently")
	_button(false)
	await _steps(2)
	_check(not pc._bow_drawing and pc._attack_cd > 0.0, "Bow fires on release")


func _harvest() -> void:
	weapon = "STONE_SPEAR"
	_reset()
	for node in state.world_node.player_nodes():
		if node.get_meta("player_node_id") != "pn:0":
			continue
		Harness.place_unit(state, leader, node.global_position + Vector3.BACK)
		await _steps(6)
		var before := Gathering.hits_left(state, "pn:0")
		var credits: int = state.tutorial_harvest_count
		_button(true)
		_move(-140)
		await _steps(42)
		_move(220)
		await _steps(15)
		_check(Gathering.hits_left(state, "pn:0") == before - 3 and state.tutorial_harvest_count == credits + 1
			and combat.contact_closed, "Held spear harvest spends one stroke and grants one credit")
		_button(false)
		return
	_check(false, "Missing camp tree")


func _torch() -> void:
	pc.reset_cooldowns()
	var jaw: Node = state.world_node.cave_expedition
	leader.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id": "WOOD_SHIELD"})
	Harness.place_unit(state, leader, jaw.safe_exterior_arrival())
	for i in 250:
		await physics_frame
		if jaw.can_enter(leader, pc):
			break
	jaw.try_interact_outside(leader, pc)
	await _steps(8)
	_button(true)
	_move(-80)
	await _steps(6)
	var view: Node = pc._fp_viewmodel
	_check(combat.held != null and jaw.torch_lit and leader.get_equipped_offhand_id() == "TORCH"
		and view._offhand_mount.visible and is_instance_valid(view._torch_flame) and view._torch_flame.visible,
		"Hollow Jaw keeps the lit Hand.L loan through the sweep")
	await _capture("fp-torch")
	_button(false)
	if jaw.is_active():
		jaw.exit(leader, pc)
	_check(leader.get_equipped_offhand_id() == "WOOD_SHIELD", "Exiting returns the shield")
