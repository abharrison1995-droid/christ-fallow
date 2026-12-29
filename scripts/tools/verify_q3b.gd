extends "res://scripts/tools/verify_arena_trials.gd"
const Save = preload("res://scripts/core/campaign_save.gd")
var output := ""


func _run() -> void:
	if not check(preload("res://scripts/tools/gallery_fixture.gd").select(), "Select arena fitting"):
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			output = arg.trim_prefix("--out-dir=")
	_state = root.get_node("GameState")
	_mount()
	await frames(3)
	seed(48219)
	_state.start_new_campaign("Kaelen", "Grand Arena", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID)
	await frames(4)
	_state.skip_awakening_guide()
	_state.time_of_day = 12.0
	_state.bandit_grace_remaining = 300.0
	await physics_frames(8)
	await _exercise()
	_unmount()
	await frames(3)
	if not _failed:
		print("Q3B GRAND ARENA PASSED (", _pass_count, " checks)")
	quit(int(_failed))


func capture(label: String) -> void:
	await frames(5)
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(output.path_join(label+".png")) == OK, label)


func _exercise() -> void:
	var leader: Node3D = _state.get_faction_leader(0)
	var fc: Node = _state.faction_controllers[0]
	var hud: Control = _state.hud_controller
	var pc: Node = _state.player_controller
	var camp: Vector3 = _state.valley_layout.camp_position(0)
	fc.spawn_building("CAMPFIRE", camp, 0.0, true)
	var tribe: Dictionary = _state.factions[0]
	tribe.is_founded = true
	tribe.camp_position = camp
	for resource in ["wood", "stone", "bone", "heartwood", "food"]:
		tribe.resources[resource] = 600.0
	for level in range(1, 8):
		_state.award_xp(0, PerkSystem.xp_for_next_level(level), "Arena unlock")
	key_press(KEY_B)
	await frames(3)
	var drawer: Control = hud._drawer_views["BUILD"]
	var build := _find_tagged_button(drawer, "GRAND_ARENA")
	if not check(build != null, "Build hotkey lists Grand Arena"):
		return
	build.pressed.emit()
	await frames(2)
	_find_tagged_button(drawer, "place").pressed.emit()
	await frames(2)
	if not check(pc.is_build_mode and pc.blueprint_type == "GRAND_ARENA", "Place selects Grand Arena"):
		return
	key_press(KEY_T)
	var ghost: Node3D = pc._blueprint_ghost
	ghost.global_position = camp
	check(not pc.blueprint_placement_message().is_empty(), "Reject overlapping camp")
	var site := Vector3.INF
	var reasons := {}
	for radius in [45, 65, 85, 110, 140, 170, 200]:
		for i in 64:
			var sample: Vector3 = _state.ground_for_overhaul(camp + Vector3.RIGHT.rotated(Vector3.UP, TAU*i/64) * radius)
			ghost.global_position = sample
			var err: String = pc.blueprint_placement_message()
			if err.is_empty():
				site = sample
				break
			reasons[err] = reasons.get(err, 0) + 1
		if site.is_finite():
			break
	if not check(site.is_finite(), "Find usable site %s %s" % [site, reasons]):
		return
	leader.global_position = site
	_state.spatial_index.update_unit(leader)
	pc.cam_pitch = 60.0
	pc.target_cam_distance = 40.0
	await physics_frames(32)
	var cursor := _arena_build_cursor(pc, ghost, site)
	if not check(cursor.is_finite(), "Aim rotated blueprint"):
		return
	click_at(cursor)
	await frames(2)
	var placed: Array = _state.get_faction_buildings(0, "GRAND_ARENA")
	if not check(placed.size() == 1, "LMB places rotated blueprint"):
		return
	var host: Node3D = placed[0]
	host.advance_construction(9999.0)
	await physics_frames(4)
	if not check(is_instance_valid(host.arena_master) and is_equal_approx(host.rotation.y, PI/4), "Construct rotated ring and master"):
		return
	var nav: RefCounted = _state.valley_nav
	check(not nav.is_cell_blocked(nav.world_to_cell(host.global_position)) and nav.is_cell_blocked(nav.world_to_cell(host.to_global(Vector3(18,0,0)))), "Open centre and blocked terrace")
	var intact: Node = host._visual_root.get_node("Stage_Intact")
	if not check(intact.has_node("SouthGate") and intact.has_node("NorthGate") and intact.has_node("Terraces"), "Imported architecture and both gate meshes"):
		return
	for side in [-1,1]:
		var outside := host.to_global(Vector3(0,0,22 * side))
		var inside := host.to_global(Vector3(0,0,12 * side))
		var capsule := CapsuleShape3D.new()
		capsule.height = 1.7
		capsule.radius = 0.36
		var sweep := PhysicsShapeQueryParameters3D.new()
		sweep.shape = capsule
		sweep.transform = Transform3D(Basis.IDENTITY, outside + Vector3.UP * 1.3)
		sweep.motion = inside - outside
		sweep.collision_mask = 1
		var space := host.get_world_3d().direct_space_state
		check(space.cast_motion(sweep)[0] == 1.0, "Open gate clears an adult capsule")
		host.lock_ring(true)
		await physics_frames(2)
		check(space.cast_motion(sweep)[0] < 1.0, "Locked gate stops an adult capsule")
		host.lock_ring(false)
		await physics_frames(2)
	await capture("built")
	leader.global_position = host.arena_master.global_position + host.global_basis.z * 2
	_state.spatial_index.update_unit(leader)
	pc.cam_yaw = rad_to_deg(host.rotation.y)
	pc.cam_pitch = 16
	pc.target_cam_distance = 5
	await physics_frames(30)
	key_press(KEY_E)
	await frames(3)
	if not check(hud.dialogue() != null and hud.dialogue().visible, "E opens Arena Master"):
		return
	await capture("master")
	tribe.stockpile["obsidian_cleavers"] = 2
	_state.equip_unit_weapon(leader, "OBSIDIAN_CLEAVER")
	key_press(KEY_1)
	key_press(KEY_SPACE)
	await physics_frames(5)
	if not check(_state.is_arena_bout_active() and host.gates_locked, "First reply starts solo Gauntlet and locks gates"):
		return
	check(intact.get_node("SouthGate").visible and intact.get_node("NorthGate").visible, "Both gate panels close")
	await capture("duel")
	_state.forfeit_arena_bout()
	check(not host.gates_locked and _state.gauntlet_stage == 1 and not leader.is_arena_combatant, "Forfeit returns player and opens gates")
	_state.arena_cooldown = 0
	key_press(KEY_Z)
	await frames(4)
	var dummy: Node = _state.world_node._spawn_animal("BOAR", camp)
	dummy.owner_faction = 0
	if not check(ArenaRules.start_grand(_state, host, leader, dummy), "Join friendly bout against mount"):
		return
	var target: Node3D = _state.arena_bout.opponent_nodes[0]
	var original_hp: float = target.hp
	for attempt in 4:
		if not is_instance_valid(target) or target.hp < original_hp:
			break
		var direction := leader.global_position.direction_to(target.global_position)
		leader.global_position = target.global_position - direction * 1.45
		_state.spatial_index.update_unit(leader)
		var aim: Vector3 = target.projectile_hit_center() - (leader.global_position + Vector3.UP * leader.get_eye_height() * 0.76)
		pc.cam_yaw = rad_to_deg(atan2(-aim.x,-aim.z))
		pc.fp_pitch = rad_to_deg(atan2(aim.y, Vector2(aim.x,aim.z).length()))
		await frames(2)
		await _cleaver_swing()
	check((not is_instance_valid(target) or target.hp < original_hp) and not dummy.is_dead, "Multi-frame cleaver drag hits the double and spares the tame")
	if _state.is_arena_bout_active():
		_state.forfeit_arena_bout()
	key_press(KEY_Z)
	await frames(4)
	for stage in range(1,11):
		_state.arena_cooldown = 0
		if not check(ArenaRules.start_grand(_state, host, leader), "Begin stage %d" % stage):
			return
		var foes: Array = _state.arena_bout.opponent_nodes
		check(foes.size() == [1,2,1,2,3,1,2,3,1,1][stage-1] and foes[0].is_arena_champion == (stage in [3,6,9,10]), "Opponent count and boss flag")
		leader.global_position = host.to_global(Vector3(0,0,25))
		ArenaRules.tick_bout(_state, 0.01)
		check(leader.global_position.distance_to(_state.arena_bout.arena_pos) <= 15.1, "Leash")
		for foe in foes:
			foe.hp = 0
		ArenaRules.tick_bout(_state, 0.01)
		await accept_result(true)
		check(_state.gauntlet_stage == stage % 10 + 1 and not host.gates_locked, "Victory and gate reset")
		await physics_frames(2)
	var ally: Node = fc.spawn_colonist(camp, GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	var animal: Node = _state.world_node._spawn_animal("BOAR", camp)
	animal.owner_faction = 0
	_state.arena_cooldown = 0
	if not check(ArenaRules.start_grand(_state, host, ally, animal) and pc.is_spectating_arena, "Spectate tribe versus tamed mount"):
		return
	await capture("exhibition")
	ally.take_damage(99999.0, _state.arena_bout.opponent_nodes[0], 5)
	await physics_frames(6)
	await accept_result(false)
	check(not ally.is_dead and ally.arena_recovery_remaining > 0 and not animal.is_dead and not pc.is_spectating_arena, "Non-lethal KO and spectate teardown")
	_state.arena_cooldown = 0
	ally.arena_recovery_remaining = 0
	ally.hp = ally.max_hp
	key_press(KEY_E)
	await frames(3)
	if not check(hud.dialogue() != null, "Reopen dialogue after KO"):
		return
	hud.dialogue().reply_buttons[1].pressed.emit()
	await frames(3)
	key_press(KEY_1)
	key_press(KEY_SPACE)
	await physics_frames(4)
	if not check(_state.is_arena_bout_active() and leader.is_arena_combatant, "Participate button and opponent hotkey"):
		return
	var sparring: Node = _state.arena_bout.opponent_nodes[0]
	sparring.take_damage(99999.0, leader, 0)
	check(not sparring.is_dead and sparring.hp == 0, "Exhibition opponent yields without a death")
	await physics_frames(4)
	await accept_result(true)
	check(not _state.is_arena_bout_active() and not ally.is_dead, "Exhibition victory leaves the roster intact")
	_state.arena_cooldown = 0
	_state.gauntlet_stage = 9
	key_press(KEY_E)
	await frames(2)
	key_press(KEY_3)
	await frames(2)
	key_press(KEY_1)
	await frames(2)
	key_press(KEY_1)
	await frames(3)
	if not check(_state.is_arena_bout_active() and pc.is_spectating_arena, "Spectate and select both sides via dialogue"):
		return
	host.take_damage(host.max_hp * 0.45, 0)
	await physics_frames(6)
	check(not _state.is_arena_bout_active() and not pc.is_spectating_arena and not host.gates_locked, "Damage interrupts the bout and releases the fighters")
	host.repair(host.max_hp)
	_state.arena_cooldown = 0
	check(ArenaRules.start_grand(_state, host, leader), "Repaired ring hosts stage nine")
	var path := "user://q3b.json"
	check(_state.save_game(path), "Save Grand Arena")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for invalid in [-1,0,11,1.5,"9",false,null]:
		data.gauntlet_stage = invalid
		check(Save.unpack(data).is_empty(), "Reject invalid stage %s" % str(invalid))
	data.erase("gauntlet_stage")
	check(not Save.unpack(data).is_empty(), "Accept legacy save")
	check(_state.load_game(path) and _state.gauntlet_stage == 9, "Restore next stage")
	await frames(3)
	var restored := ArenaRules.get_arena_building(_state)
	check(restored != null and not restored.gates_locked and not _state.is_arena_bout_active() and ArenaRules.Grand.at_master(restored, _state.get_faction_leader(0)), "Reload outside an unlocked Grand Arena")
	_unmount()
	await frames(4)
	_mount()
	await frames(3)
	check(_state.load_game(path) and _state.gauntlet_stage == 9, "Cold load restores Gauntlet")
	await frames(4)
	restored = ArenaRules.get_arena_building(_state)
	if check(restored != null and not restored.gates_locked, "Cold load restores open gates"):
		var wall := restored.to_global(Vector3(18,0,0))
		restored.take_damage(restored.max_hp*2, 0)
		await physics_frames(4)
		check(not _state.valley_nav.is_cell_blocked(_state.valley_nav.world_to_cell(wall)), "Demolition releases the ring footprint")
