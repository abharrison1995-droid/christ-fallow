extends SceneTree
## Reproducible Crown Ridges checks for C12 and C13.

const Data = preload("res://scripts/core/game_data.gd")
const Save = preload("res://scripts/core/campaign_save.gd")
const Diplomacy = preload("res://scripts/core/diplomacy_conquest_rules.gd")
const Harness = preload("res://scripts/tools/verify_harness.gd")
const SLOT := "user://verify_downed_combat.json"

var _state: Node
var _scene: Node
var _projectile: Script
var _failures := 0
var _checks := 0
var _field := Vector3.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	_checks += 1
	if ok:
		print("PASS ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _mount() -> void:
	_scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(_scene)


func _unmount() -> void:
	_state.end_campaign()
	root.remove_child(_scene)
	_scene.queue_free()


func _run() -> void:
	if not Harness.isolated_user_data():
		push_error("Set APPDATA and CHRIST_FALLOW_QA_APPDATA to isolated campaign data.")
		quit(1)
		return
	seed(66020)
	_state = root.get_node("GameState")
	_projectile = load("res://scripts/entities/projectile_3d.gd")
	_mount()
	await process_frame
	if not _state.start_new_campaign("Ena", "Downed combat verification", Data.Lineage.CRAG_BORN):
		push_error("Could not start Crown Ridges.")
		quit(1)
		return
	_state.colony_simulation.auto_hysteresis = false
	var home: Vector3 = _state.factions[0]["camp_position"]
	_field = home + Vector3(47.0, 0.0, 31.0)
	_state.set_diplomatic_state(0, 1, Data.DiplomaticState.AT_WAR)
	var leader: Node = _state.get_faction_leader(0)
	_place(leader, _field)
	var enemy := _spawn(1, _field + Vector3.RIGHT * 2.1)
	var supporter := _spawn(0, _field + Vector3.LEFT * 3.0)
	var enemy_id: int = enemy.unit_id
	var ally_id: int = supporter.unit_id
	var xp_start := _combat_xp()
	enemy.hp = 10.0
	_hit(enemy, leader, "STONE_SPEAR", 29.0)
	_check(enemy.is_wounded and not enemy.is_dead and enemy.faction_id == -3 and enemy.original_faction_id == 1
		and enemy.downed_by_faction == 0 and _combat_xp() == xp_start,
		"A normal lethal combat hit incapacitates the enemy without awarding death XP")
	var rival := _spawn(1, _field + Vector3.BACK * 14.0)
	supporter.hp = 10.0
	_hit(supporter, rival, "STONE_SPEAR", 29.0)
	_check(supporter.is_wounded and not supporter.can_receive_finisher(0) and supporter.can_receive_finisher(1),
		"Finisher eligibility uses the downed unit's original faction")
	_check(Diplomacy._has_downed_members(_state, 0) and Diplomacy._has_downed_members(_state, 1),
		"Downed colonists still count for their original factions' survival")
	if not _state.save_game(SLOT):
		push_error("Unable to save the downed fixture.")
		quit(1)
		return
	_verify_validation(enemy_id)
	if not _state.load_game(SLOT):
		push_error("Warm load failed.")
		quit(1)
		return
	_verify_loaded(ally_id, enemy_id, "Warm")
	_unmount()
	await process_frame
	_mount()
	await process_frame
	if not _state.load_game(SLOT):
		push_error("Cold load failed.")
		quit(1)
		return
	_verify_loaded(ally_id, enemy_id, "Cold")
	_state.colony_simulation.auto_hysteresis = false
	leader = _state.get_faction_leader(0)
	enemy = _find(enemy_id)
	supporter = _find(ally_id)
	enemy.set_physics_process(false)
	supporter.set_physics_process(false)
	await _verify_finishers(leader, enemy, supporter)
	_verify_rescue_and_expiry(leader, supporter)
	_verify_reactions(leader)
	_verify_training()
	DirAccess.remove_absolute(SLOT)
	_unmount()
	await process_frame
	if _failures == 0:
		print("DOWNED COMBAT VERIFICATION PASSED (%d checks)" % _checks)
	else:
		push_error("DOWNED COMBAT VERIFICATION FAILED (%d of %d failed)" % [_failures, _checks])
	quit(0 if _failures == 0 else 1)


func _place(unit: Node3D, point: Vector3) -> void:
	Harness.place_unit(_state, unit, point)


func _spawn(faction: int, point: Vector3) -> Node:
	var unit: Node = _state.faction_controllers[faction].spawn_colonist(point, Data.Lineage.CRAG_BORN,
		Data.Gender.FEMALE, Data.Role.WARRIOR)
	unit.set_physics_process(false)
	unit.equip_loadout("STONE_SPEAR", "NONE")
	_place(unit, point)
	return unit


func _hit(target: Node, attacker: Node, weapon_id: String, amount: float) -> void:
	var weapon: Dictionary = Data.WEAPON_DEFS[weapon_id].duplicate()
	weapon["knockback_chance"] = 0.0
	target.take_damage(amount, attacker, attacker.faction_id, weapon, Vector3.RIGHT)


func _combat_xp() -> float:
	return float(_state.factions[0].get("xp_by_source", {}).get("Combat victory", 0.0))


func _find(unit_id: int) -> Node:
	return Harness.find_unit(_state, unit_id)


func _verify_loaded(ally_id: int, enemy_id: int, mode: String) -> void:
	var ally := _find(ally_id)
	var enemy := _find(enemy_id)
	_check(ally != null and ally.is_wounded and ally.downed_by_faction == 1 and ally.original_faction_id == 0
		and enemy != null and enemy.is_wounded and enemy.downed_by_faction == 0 and enemy.original_faction_id == 1,
		"%s v5 restore retains the downed side and attacker" % mode)


func _verify_validation(enemy_id: int) -> void:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SLOT))
	for unit in raw["units"]:
		if int(unit["unit_id"]) != enemy_id:
			continue
		unit["downed_by_faction"] = 19
		_check(Save.unpack(raw.duplicate(true)).is_empty(), "v5 rejects an unknown downing faction")
		unit.erase("downed_by_faction")
		_check(not Save.unpack(raw.duplicate(true)).is_empty(), "Older v5 downed records may omit the new field")
		return


func _verify_finishers(leader: Node, enemy: Node, ally: Node) -> void:
	var previous := _combat_xp()
	_hit(ally, leader, "STONE_SPEAR", 30.0)
	_check(ally.is_wounded and not ally.is_dead, "A friendly typed hit cannot finish a downed ally")
	_state.begin_truce(0, 1)
	_hit(enemy, leader, "STONE_SPEAR", 30.0)
	_check(enemy.is_wounded and not enemy.is_dead, "An active truce protects a downed enemy")
	var relation_key := Diplomacy.get_diplomatic_key(0, 1)
	_state.diplomacy[relation_key]["truce_timer"] = 0.0
	_state.set_diplomatic_state(0, 1, Data.DiplomaticState.AT_WAR)

	var player: Node = _state.player_controller
	leader.equip_loadout("STONE_SPEAR", "NONE")
	player.set_first_person(true)
	player.cam_yaw = -90.0
	player.fp_pitch = 0.0
	player._update_camera(0.0)
	_check(player._get_cleave_targets().has(enemy), "First-person cleave can target a prone hostile")
	# The old cleave query reaches beyond the physical Stone Spear.
	# Step in with W, then aim from the moving first-person camera.
	var held := {}
	Harness.hold_key(held, KEY_W, true)
	for frame in 12:
		await physics_frame
	Harness.hold_key(held, KEY_W, false)
	for frame in 18:
		await physics_frame
	player._attack_cd = 0.0
	var chest: Vector3 = enemy._skinned_trial.melee_zone_aim("Chest")
	var line: Vector3 = chest - player.camera.global_position
	player.cam_yaw = rad_to_deg(atan2(-line.x, -line.z))
	player.fp_pitch = rad_to_deg(atan2(line.y, Vector2(line.x, line.z).length()))
	player._update_camera(0.0)
	await Harness.thrust(self)
	_check(enemy.is_dead and not ally.is_dead and is_equal_approx(_combat_xp() - previous, 18.0),
		"The aimed thrust finishes the enemy and awards death XP once")
	_hit(enemy, leader, "STONE_SPEAR", 30.0)
	_check(is_equal_approx(_combat_xp() - previous, 18.0), "A corpse cannot award a duplicate kill")

	var bypass := _spawn(1, _field + Vector3(2.1, 0.0, 4.0))
	_hit(bypass, leader, "WAR_CLUB", float(bypass.max_hp) * 2.0)
	_check(bypass.is_dead and not bypass.is_wounded, "Overkill bypasses incapacitation")
	enemy.set_physics_process(true)
	bypass.set_physics_process(true)
	for i in range(32):
		await physics_frame
	_verify_ragdoll(enemy, "A finishing blow")
	_verify_ragdoll(bypass, "Overkill")
	player.set_first_person(false)

	var bow_target := _spawn(1, _field + Vector3(8.0, 0.0, 1.0))
	bow_target.hp = 8.0
	_hit(bow_target, leader, "STONE_SPEAR", 30.0)
	var aim: Vector3 = bow_target.projectile_aim_point()
	_shoot(leader, aim + Vector3.RIGHT * 4.0, aim)
	_check(bow_target.is_dead, "A live arrow can finish a hostile at prone height")


func _shoot(attacker: Node, from: Vector3, to: Vector3) -> void:
	var shot: Node = _projectile.spawn(attacker, attacker.faction_id, from, to, 25.0, 35.0, "ARROW")
	for i in range(32):
		shot._physics_process(1.0 / 60.0)
		if shot.is_queued_for_deletion():
			return


func _verify_ragdoll(unit: Node, label: String) -> void:
	var simulator: PhysicalBoneSimulator3D = unit._ragdoll
	_check(simulator != null and simulator.is_simulating_physics() and simulator.get_child_count() == 12,
		"%s starts the twelve-body skinned ragdoll" % label)
	if simulator == null:
		return
	var stable := true
	for body: PhysicalBone3D in simulator.get_children():
		var scale := body.global_basis.get_scale()
		stable = stable and body.collision_layer == 0 and body.collision_mask == 1 and body.global_position.is_finite() \
			and body.global_position.distance_to(unit.global_position) < 3.0 and scale.is_equal_approx(Vector3.ONE)
	_check(stable, "%s creates unscaled, bounded world-only physical bodies" % label)


func _verify_rescue_and_expiry(leader: Node, supporter: Node) -> void:
	_place(leader, supporter.global_position + Vector3.RIGHT * 1.5)
	var player: Node = _state.player_controller
	var previous_timer: float = supporter.wounded_timer
	player._try_interact_or_harvest()
	_check(supporter._field_aid_applied and supporter.wounded_timer > previous_timer,
		"Chieftain field aid extends the same allied combat casualty")
	var shack_pos: Vector3 = supporter.global_position + Vector3.BACK * 5.0
	_state.faction_controllers[0].spawn_building("SHAMAN_SHACK", _state.ground_for_overhaul(shack_pos), 0.0, true)
	player._try_interact_or_harvest()
	_check(supporter.is_healing_in_shack and not supporter.can_receive_finisher(1),
		"Chieftain rescue moves the ally to a protected Healing Shack")
	supporter._physics_process(20.0)
	_check(not supporter.is_wounded and supporter.faction_id == 0 and supporter.hp == supporter.max_hp
		and _state.get_faction_units(0, true).has(supporter), "Shack recovery restores the same unit to its tribe")

	var other := _spawn(1, _field + Vector3(17.0, 0.0, 0.0))
	other.hp = 6.0
	_hit(other, leader, "STONE_SPEAR", 20.0)
	var xp := _combat_xp()
	other.wounded_timer = 0.01
	other._physics_process(0.03)
	_check(other.is_dead and is_equal_approx(_combat_xp() - xp, 18.0) and not _state.factions[6]["is_founded"],
		"An untreated combat casualty dies with original attacker credit and no revolt")


func _verify_reactions(leader: Node) -> void:
	# Fixed stats and controlled damage, with the random hit-stun roll held off so each check sees only the typed
	# reaction. verify_tactical_combat covers the stun chance with controlled rolls.
	var target := _spawn(1, _field + Vector3(14.0, 0.0, 5.0))
	Harness.steady_reaction_target(target)
	var max_hp: float = target.max_hp
	_reaction_hit(target, leader, "STONE_SPEAR", max_hp * 0.25)
	_check(target.hit_movement_multiplier() == 0.65 and not target.is_staggered(),
		"A clean stab pins movement without a full stagger")
	var combat := load("res://scripts/entities/unit_combat_ai.gd") as Script
	var stance_point: Vector3 = target.global_position
	_place(target, leader.global_position + Vector3.RIGHT * 3.0)
	target.equip_loadout("HUNTING_BOW", "NONE")
	target._attack_cd = 1.0
	combat.engage_target(target, leader)
	var kite_speed := Vector2(target.velocity.x, target.velocity.z).length()
	_check(target._kiting_this_frame and is_equal_approx(kite_speed, target.move_speed * combat.RANGED_KITE_SPEED_MULT * 0.65),
		"The stab pin also slows a kiting archer")
	_place(target, stance_point)
	target.equip_loadout("STONE_SPEAR", "NONE")
	target._physics_process(0.5)
	_check(target.hit_movement_multiplier() == 1.0, "The transient stab pin expires")
	target.heal(max_hp)
	var blunt_force := max_hp * 0.48
	_reaction_hit(target, leader, "WAR_CLUB", blunt_force)
	_check(target.is_staggered() and target._stagger_remaining >= 0.30 and target._animator._damage_heavy,
		"A heavy blunt blow staggers for %.2fs and uses the heavy reaction" % target._stagger_remaining)
	target._physics_process(0.65)
	target.heal(max_hp)
	_reaction_hit(target, leader, "OBSIDIAN_CLEAVER", max_hp * 0.35)
	_check(not target.is_staggered() and target._animator.is_taking_damage() and not target._animator._damage_heavy,
		"A slash with no knockback roll uses the light flinch")
	target.equip_loadout("STONE_SPEAR", "PELT_MANTLE")
	Harness.steady_reaction_target(target)
	_reaction_hit(target, leader, "WAR_CLUB", blunt_force)
	_check(not target.is_staggered(), "Pelt Mantle mitigation keeps the same blunt attack below the stagger threshold")


func _reaction_hit(target: Node, attacker: Node, weapon_id: String, amount: float) -> void:
	var before: float = target.hp
	_hit(target, attacker, weapon_id, amount)
	print("INFO reaction %s %.1f on max_hp %.1f armor %.1f (%s, %s): lost %.1f, pinned %.2fs, stagger %.2fs, stun %.2fs" % [
		weapon_id, amount, target.max_hp, target.armor, target.equipped_weapon_id, target.equipped_armor_id,
		before - target.hp, target._pinned_remaining, target._stagger_remaining, target._stun_remaining])


func _verify_training() -> void:
	var warrior := _spawn(0, _field + Vector3(17.0, 0.0, 23.0))
	var fighter := _spawn(1, _field + Vector3(19.0, 0.0, 23.0))
	var archer_target := _spawn(1, _field + Vector3(25.0, 0.0, 23.0))
	var training: float = warrior.training_xp
	var combat := load("res://scripts/entities/unit_combat_ai.gd") as Script
	fighter.hp = 3.0
	combat.apply_melee_damage(warrior, fighter, 24.0, 0, Data.WEAPON_DEFS["STONE_SPEAR"], false, 0.0)
	_check(fighter.is_wounded and warrior.training_xp > training, "Melee training counts the hit that incapacitates a low-HP enemy")
	training = warrior.training_xp
	archer_target.hp = 3.0
	var point: Vector3 = archer_target.projectile_aim_point()
	_shoot(warrior, point + Vector3.BACK * 4.0, point)
	_check(archer_target.is_wounded and warrior.training_xp > training, "Ranged training counts incapacitation on projectile contact")
