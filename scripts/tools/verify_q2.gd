extends SceneTree
## Seeded 30v30 with live ranged poses and an isolated impact lane.


var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		push_error("FAIL " + label)
		failures += 1


func _run() -> void:
	var state := root.get_node("GameState")
	var session: Node = load("res://scripts/systems/custom_battle_session.gd").new()
	root.add_child(session)
	await process_frame
	seed(421)
	var army := {"counts": {"SPEARMAN_T0": 15, "ARCHER_T0": 5, "JAVELINEER_T0": 5, "SLINGER_T0": 5}, "units": 30, "chieftain_tier": 0, "cap": 1500, "spent": 900}
	if not state._use_campaign_world() or not await session.launch({"cap": 1500, "seed": 421,
			"spectate": true, "player": army, "cpu": army.duplicate(true)}):
		push_error("FAIL launch")
		quit(1)
		return
	var out := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			out = arg.trim_prefix("--out-dir=")
	var recorded := {}
	for tick in 250:
		await physics_frame
		if recorded.size() < 3:
			for unit in state.get_faction_units(0):
				var kind: String = unit.projectile_type
				if recorded.has(kind) or not unit.is_ranged_weapon or unit._ranged_aim_remaining <= 0.04 or unit._ranged_aim_remaining > 0.14:
					continue
				recorded[kind] = true
				var view := Camera3D.new()
				var previous := root.get_camera_3d()
				root.add_child(view)
				view.make_current()
				var chest: Vector3 = unit.global_position + Vector3.UP
				view.global_position = chest + unit.global_basis * Vector3(1.65, 0.35, -1.3)
				view.look_at(chest)
				await capture(out, kind)
				previous.make_current()
				root.remove_child(view)
				view.queue_free()
				break
		if tick in [60, 180, 249]:
			await capture(out, "battle-%d" % tick)
	var chief: Node3D = state.get_faction_leader(0)
	var center: Vector3 = state.get_overhaul_navigation().ground(chief.global_position + Vector3.RIGHT * 32.0)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	camera.global_position = center + Vector3(0, 1.15, 2.4)
	camera.look_at(center + Vector3.UP * 0.4)
	var shots: Script = load("res://scripts/entities/projectile_3d.gd")
	for i in 3:
		var pos: Vector3 = state.get_overhaul_navigation().ground(center + Vector3.RIGHT * (i - 1))
		shots.spawn(chief, 0, pos + Vector3(0, 3, -2), pos, 1, 12, ["ARROW", "JAVELIN", "SLING_STONE"][i])
	for frame in 15:
		await physics_frame
	await capture(out, "impact")
	var baseline := "--baseline" in OS.get_cmdline_user_args()
	var pool: Node = state.world_node.get_node_or_null("GroundImpacts")
	if not baseline:
		check(recorded.size() == 3, "three live ranged windups " + str(recorded))
		check(is_instance_valid(pool), "ground effects created")
		if pool != null:
			check_lane(pool, center, true)
	for frame in 35:
		await physics_frame
	await capture(out, "settled")
	if not baseline and pool != null:
		check_lane(pool, center, false)
		await stress(state, pool, chief, shots, center)
	await process_frame
	root.remove_child(camera)
	camera.queue_free()
	await process_frame
	check_warmup()
	if not failures:
		print("Q2 PASSED")
	quit(int(failures > 0))


# Sample the real resources without attaching warm-up visuals to the battle.
func check_warmup() -> void:
	var effects: Script = load("res://scripts/core/combat_vfx.gd")
	const Harness = preload("res://scripts/tools/verify_harness.gd")
	if not Harness.isolated_user_data():
		check(false, "Use isolated app data before changing gore preferences")
		return
	var prefs := root.get_node("Preferences")
	var previous: int = prefs.get_value("gore")
	var material: Material
	for mode in [prefs.Gore.OFF, prefs.Gore.REDUCED, prefs.Gore.FULL]:
		prefs.set_value("gore", mode)
		var samples := Node3D.new()
		effects.warm_melee_effects(samples)
		var pool := samples.get_node_or_null("BloodPool") as MeshInstance3D
		check((pool != null) == (mode != prefs.Gore.OFF), "Pool warm-up respects gore %d" % mode)
		check(samples.get_child_count() == (1 if mode == prefs.Gore.OFF else 3), "Only expected effects sampled")
		if pool != null:
			check(not pool.is_in_group("combat_blood"), "Sample stays outside gameplay groups")
			if material != null:
				check(material == pool.material_override, "Pool material survives sample teardown")
			material = pool.material_override
		samples.free()
	prefs.set_value("gore", previous)
	var a: MeshInstance3D = effects._slash_arc(Color.RED)
	var b: MeshInstance3D = effects._slash_arc(Color.BLUE)
	check(a.mesh == b.mesh and a.material_override != b.material_override, "Slash geometry shared and fades independent")
	check(a.material_override.albedo_color == Color.RED and b.material_override.albedo_color == Color.BLUE,
		"Overlapping arcs preserve separate colours")
	a.free()
	b.free()


func capture(out: String, label: String) -> void:
	paused = true
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(out.path_join(label + ".png")) == OK, label)
	paused = false


func check_lane(pool: Node, center: Vector3, dust: bool) -> void:
	var kinds := {}
	for slot: Node3D in pool.get_children():
		if slot.global_position.distance_to(center) > 1.45:
			continue
		var prop := slot.get_child(1) as Node3D
		check(slot.visible and slot.get_child(0).visible == dust, "dust lifetime")
		check(slot.global_basis.z.y > 0.3, "shaft leaves the terrain")
		kinds[str(prop.name).get_slice("_", 0)] = true
	check(kinds.has("ARROW") and kinds.has("JAVELIN") and kinds.has("SLING"), "all models " + str(kinds))


func stress(state: Node, pool: Node, chief: Node3D, shots: Script, center: Vector3) -> void:
	var ai: Script = load("res://scripts/entities/unit_combat_ai.gd")
	for jump in [false, true]:
		check(ai.mobility_chance(1, jump) == 0.0 and ai.mobility_chance(3, jump) > 0.0
			and ai.mobility_chance(3, jump) < ai.mobility_chance(5, jump)
			and ai.mobility_chance(5, jump) == ai.mobility_chance(10, jump), "rank curve")
	var first: Node = pool.get_child(0)
	for i in 96:
		shots.spawn(chief, 0, center + Vector3(0, 3, -2), center, 1, 12, ["ARROW", "JAVELIN", "SLING_STONE"][i % 3])
	for frame in 18:
		await physics_frame
	check(pool.get_child_count() == 48 and pool.get_child(0) == first, "two volleys reuse 48 slots")
	pool._process(17.0)
	check(not pool.is_processing() and not first.visible, "expired pool sleeps")
	var vfx: Script = load("res://scripts/core/combat_vfx.gd")
	vfx.clear_combat_cues(state.world_node)
	check(not state.world_node.has_node("GroundImpacts"), "warm reload clears pool")
	await reactions(state, chief, ai)


# Use live battle actors on a clear strip beside the Chieftain. Run the decisions
# on one staggered beat, without letting another fighter interrupt the test.
func reactions(state: Node, chief: Node3D, ai: Script) -> void:
	var data: Script = load("res://scripts/core/game_data.gd")
	var swing_type: Script = load("res://scripts/entities/npc_melee_swing.gd")
	var site: Vector3 = state.ground_for_overhaul(chief.global_position + Vector3.RIGHT * 13.0)
	var pair: Array[CharacterBody3D] = []
	for faction in [0, 1]:
		var at: Vector3 = site + Vector3.FORWARD * (1.6 * faction)
		var actor: CharacterBody3D = state.faction_controllers[faction].spawn_colonist(
			state.ground_for_overhaul(at), data.Lineage.CRAG_BORN, data.Gender.MALE, data.Role.WARRIOR,
			false, false, false, "Test fighter", "", {})
		actor.equip_loadout("STONE_SPEAR", "NONE")
		actor.squad_order = data.SquadOrder.CHARGE
		actor.set_physics_process(false)
		pair.append(actor)
	var fighter := pair[0]
	var foe := pair[1]
	while (Engine.get_physics_frames() + int(fighter.unit_id)) % 11 != 0:
		await physics_frame
	fighter.set_physics_process(true)
	fighter.look_at(foe.global_position)
	foe._npc_melee_swing = swing_type.new()
	foe._npc_melee_swing.target = fighter
	foe._npc_melee_swing.duration = 1.0
	foe._npc_melee_swing._strike_phase = 0.55
	fighter.melee_rank = 1
	check(not ai.try_combat_mobility(fighter, foe), "rookie avoids speculative roll")
	fighter.melee_rank = 5
	seed(421)
	for trial in 64:
		if ai.try_combat_mobility(fighter, foe):
			break
	check(fighter._npc_roll_remaining > 0.0 and fighter._npc_roll_cd > 0.0, "veteran reads an ordinary swing")
	fighter._npc_roll_remaining = 0.0
	fighter._attack_cd = 0.0
	foe._npc_melee_swing = null
	foe._attack_cd = 0.8
	foe.global_position = state.ground_for_overhaul(site + Vector3.FORWARD * (fighter.attack_range + 0.8))
	state.spatial_index.update_unit(foe)
	fighter.look_at(foe.global_position)
	for trial in 64:
		if ai.try_combat_mobility(fighter, foe):
			break
	check(fighter._npc_jumps == 1 and fighter._npc_air_target == foe, "veteran jumps into melee recovery")
