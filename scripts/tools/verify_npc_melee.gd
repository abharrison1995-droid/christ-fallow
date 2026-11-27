extends SceneTree
## Forward+ verification of animated NPC weapon contact on Crown Ridges.

const Data = preload("res://scripts/core/game_data.gd")

var _state: Node
var _scene: Node
var _combat: Script
var _swing_rules: Script
var _checks := 0
var _failed := 0
var _origin := Vector3.ZERO
var _leader: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	_checks += 1
	if ok:
		print("PASS ", message)
	else:
		_failed += 1
		push_error("FAIL " + message)


func _place(unit: Node3D, point: Vector3) -> void:
	unit.global_position = _state.ground_for_overhaul(point)
	_state.spatial_index.update_unit(unit)


func _spawn(faction_id: int, weapon: String, point: Vector3) -> Node:
	var unit: Node = _state.faction_controllers[faction_id].spawn_colonist(point, Data.Lineage.CRAG_BORN,
		Data.Gender.FEMALE, Data.Role.WARRIOR)
	unit.equip_loadout(weapon, "NONE")
	unit.set_physics_process(false)
	_place(unit, point)
	return unit


func _steps(count: int) -> void:
	for i in count:
		await physics_frame


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Set APPDATA and CHRIST_FALLOW_QA_APPDATA to isolated campaign data.")
		quit(1)
		return
	seed(59175)
	_state = root.get_node("GameState")
	_combat = load("res://scripts/entities/unit_combat_ai.gd")
	_swing_rules = load("res://scripts/entities/npc_melee_swing.gd")
	_scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(_scene)
	await process_frame
	if not _state.start_new_campaign("Ara", "NPC melee verification", Data.Lineage.CRAG_BORN):
		push_error("Could not start Crown Ridges.")
		quit(1)
		return
	_state.colony_simulation.auto_hysteresis = false
	_state.set_diplomatic_state(0, 1, Data.DiplomaticState.AT_WAR)
	_leader = _state.get_faction_leader(0)
	var home: Vector3 = _state.factions[0]["camp_position"]
	_origin = _state.ground_for_overhaul(home + Vector3(46.0, 0.0, 31.0))
	_place(_leader, _origin + Vector3(0.0, 0.0, 9.0))
	for weapon in ["STONE_SPEAR", "WAR_CLUB", "FLINT_DIRK", "BARBED_JAVELIN", "GREAT_SPEAR", "OBSIDIAN_CLEAVER"]:
		await _verify_landing(weapon)
	await _verify_miss()
	await _verify_target_removed()
	await _verify_charge_approach(false)
	await _verify_charge_approach(true)
	await _verify_retreat_inputs()
	await _verify_npc_overkill()
	await _verify_rank_defenses()
	if "--rank-duels" in OS.get_cmdline_user_args():
		await _verify_rank_duels()
	await _verify_truce()
	_verify_distant()
	_state.end_campaign()
	root.remove_child(_scene)
	_scene.queue_free()
	await process_frame
	if _failed == 0:
		print("NPC MELEE VERIFICATION PASSED (%d checks)" % _checks)
	else:
		push_error("NPC MELEE VERIFICATION FAILED (%d of %d failed)" % [_failed, _checks])
	quit(0 if _failed == 0 else 1)


func _verify_landing(weapon: String) -> void:
	var fighter := _spawn(0, weapon, _origin)
	var action: String = Data.WEAPON_DEFS[weapon]["attack_anim"]
	var stance: Vector2 = _swing_rules.STRIKES[action]
	var foe := _spawn(1, "STONE_SPEAR", _origin + Vector3.FORWARD * stance.x * 0.94)
	var hp: float = foe.hp
	var training: float = fighter.training_xp
	_combat.engage_target(fighter, foe)
	var swing: RefCounted = fighter._npc_melee_swing
	_check(swing != null and foe.hp == hp, "%s winds up before dealing any damage" % weapon)
	fighter.set_physics_process(true)
	await _steps(30)
	fighter.set_physics_process(false)
	_check(swing != null and swing._connected and foe.hp < hp and fighter.training_xp > training,
		"%s hits a posed target and earns training (%.2f damage)" % [weapon, hp - foe.hp])
	fighter.queue_free()
	foe.queue_free()
	await _steps(1)


func _verify_miss() -> void:
	var fighter := _spawn(0, "STONE_SPEAR", _origin)
	var foe := _spawn(1, "STONE_SPEAR", _origin + Vector3.FORWARD * 1.12)
	var hp: float = foe.hp
	var training: float = fighter.training_xp
	_combat.engage_target(fighter, foe)
	var swing: RefCounted = fighter._npc_melee_swing
	_place(foe, _origin + Vector3.RIGHT * 7.0)
	fighter.set_physics_process(true)
	await _steps(38)
	fighter.set_physics_process(false)
	_check(swing != null and not swing._connected and foe.hp == hp and fighter.training_xp == training,
		"Leaving the weapon arc during windup causes a clean miss and awards no training")
	fighter.queue_free()
	foe.queue_free()
	await _steps(1)


func _verify_truce() -> void:
	var fighter := _spawn(0, "STONE_SPEAR", _origin)
	var foe := _spawn(1, "STONE_SPEAR", _origin + Vector3.FORWARD * 1.12)
	var hp: float = foe.hp
	_combat.engage_target(fighter, foe)
	var swing: RefCounted = fighter._npc_melee_swing
	_state.begin_truce(0, 1)
	fighter.set_physics_process(true)
	await _steps(27)
	fighter.set_physics_process(false)
	_check(swing != null and not swing._connected and fighter._npc_melee_swing == null and foe.hp == hp,
		"A truce cancels a committed strike before contact")
	fighter.queue_free()
	foe.queue_free()
	await _steps(1)


func _verify_npc_overkill() -> void:
	var fighter := _spawn(0, "WAR_CLUB", _origin)
	var foe := _spawn(1, "STONE_SPEAR", _origin + Vector3.FORWARD * 0.80)
	foe.hp = 4.0
	fighter.attack_damage = 220.0
	_combat.engage_target(fighter, foe)
	var swing: RefCounted = fighter._npc_melee_swing
	fighter.set_physics_process(true)
	await _steps(20)
	fighter.set_physics_process(false)
	foe.set_physics_process(true)
	await _steps(4)
	_check(swing != null and swing._connected and foe.is_dead and is_instance_valid(foe._ragdoll),
		"A lethal NPC weapon contact can drive the existing nearby overkill ragdoll")
	fighter.queue_free()
	foe.queue_free()
	await _steps(1)


func _verify_target_removed() -> void:
	var fighter := _spawn(0, "STONE_SPEAR", _origin)
	var foe := _spawn(1, "STONE_SPEAR", _origin + Vector3.FORWARD * 1.10)
	var training: float = fighter.training_xp
	_combat.engage_target(fighter, foe)
	var swing: RefCounted = fighter._npc_melee_swing
	foe.queue_free()
	await _steps(2)
	fighter.set_physics_process(true)
	await _steps(2)
	_check(swing != null and swing.finished and not swing._connected and fighter.training_xp == training,
		"A removed target cancels the committed swing cleanly")
	fighter.queue_free()
	await _steps(1)


func _verify_charge_approach(use_button: bool) -> void:
	var fighter := _spawn(0, "STONE_SPEAR", _origin)
	var ally := _spawn(0, "STONE_SPEAR", _origin + Vector3.FORWARD * 1.05)
	ally.set_role_and_class(Data.Role.FORAGER, Data.WarriorClass.SPEARMAN)
	var foe := _spawn(1, "STONE_SPEAR", _origin + Vector3.FORWARD * 4.4)
	var hp: float = foe.hp
	var training: float = fighter.training_xp
	var path := "HUD Charge" if use_button else "G then 3"
	_state.hud_controller.close_order_strip()
	for code in ([KEY_G] if use_button else [KEY_G, KEY_3]):
		var key := InputEventKey.new()
		key.keycode = code
		key.pressed = true
		root.push_input(key, true)
	if use_button:
		_state.hud_controller._order_btns[Data.SquadOrder.CHARGE].pressed.emit()
	_check(fighter.squad_order == Data.SquadOrder.CHARGE, "%s sends the Spearman to Charge" % path)
	fighter.set_physics_process(true)
	var first_lateral_tick := -1
	var first_hit_tick := -1
	var min_gap := INF
	var swung := false
	for tick in range(1, 151):
		await physics_frame
		var offset: Vector3 = fighter.global_position - ally.global_position
		min_gap = minf(min_gap, Vector2(offset.x, offset.z).length())
		if first_lateral_tick < 0 and absf(fighter.global_position.x - _origin.x) > 0.05 and min_gap > 0.78:
			first_lateral_tick = tick
		swung = swung or fighter._npc_melee_swing != null
		if foe.hp < hp:
			first_hit_tick = tick
			break
	fighter.set_physics_process(false)
	_check(first_lateral_tick > 0, "%s takes a wider route before reaching the allied capsule" % path)
	_check(min_gap >= 0.68, "%s keeps capsule clearance (%.3f m minimum)" % [path, min_gap])
	_check(swung and first_hit_tick > 0 and fighter.training_xp > training,
		"%s lands a posed hit past the standing ally at tick %d and earns training" % [path, first_hit_tick])
	fighter.queue_free()
	ally.queue_free()
	foe.queue_free()
	await _steps(1)


func _verify_retreat_inputs() -> void:
	var fighter := _spawn(0, "STONE_SPEAR", _origin)
	var foe := _spawn(1, "STONE_SPEAR", _origin + Vector3.FORWARD * 1.10)
	var hp: float = foe.hp
	var retreat: Button = _state.hud_controller._order_btns[Data.SquadOrder.RETREAT]
	for path in ["G then 4", "Retreat button"]:
		fighter.squad_order = Data.SquadOrder.FOLLOW
		fighter._attack_cd = 0.0
		_combat.engage_target(fighter, foe)
		var swing: RefCounted = fighter._npc_melee_swing
		for code in ([KEY_G, KEY_4] if path == "G then 4" else [KEY_G]):
			var key := InputEventKey.new()
			key.keycode = code
			key.pressed = true
			root.push_input(key, true)
		if path == "Retreat button":
			retreat.pressed.emit()
		_check(swing != null and fighter._npc_melee_swing == null and fighter.squad_order == Data.SquadOrder.RETREAT and foe.hp == hp,
			"%s cancels the warrior's committed attack" % path)
	fighter.queue_free()
	foe.queue_free()
	await _steps(1)


func _verify_rank_defenses() -> void:
	var guard_chances: Array[int] = []
	var parry_chances: Array[int] = []
	var aimed_head: Array[int] = []
	for rank in [1, 5]:
		var guards := 0
		var parries := 0
		var head_aims := 0
		for i in 100:
			var roll := (float(i) + 0.5) / 100.0
			var stance: int = _swing_rules.defense_for_roll(rank, roll)
			guards += int(stance == _swing_rules.Defense.GUARD)
			parries += int(stance == _swing_rules.Defense.PARRY)
			head_aims += int(_swing_rules.aimed_bone(rank, "BONE_GUARD", roll) == "Head")
		guard_chances.append(guards)
		parry_chances.append(parries)
		aimed_head.append(head_aims)
	_check(guard_chances == [14, 34] and parry_chances == [4, 18] and aimed_head == [6, 62],
		"Ranks I/V guard %s%%, parry %s%% and aim above Bone Guard %s%%" % [guard_chances, parry_chances, aimed_head])

	for expected in [_swing_rules.Defense.GUARD, _swing_rules.Defense.PARRY]:
		var fighter := _spawn(0, "STONE_SPEAR", _origin)
		var foe := _spawn(1, "STONE_SPEAR", _origin + Vector3.FORWARD * 1.10)
		foe.melee_rank = 5
		foe._face_point(fighter.global_position)
		foe.set_physics_process(true)
		# Choose a seed that aims at the chest and produces the required defense.
		var trial := 0
		for sample in 100:
			seed(sample)
			var aim_roll := randf()
			if _swing_rules.defense_for_roll(5, randf()) == expected and aim_roll >= 0.06:
				trial = sample
				break
		seed(trial)
		var hp: float = foe.hp
		var training: float = fighter.training_xp
		_combat.engage_target(fighter, foe)
		var swing: RefCounted = fighter._npc_melee_swing
		fighter.set_physics_process(true)
		for i in 30:
			if swing == null or swing._connected:
				break
			await physics_frame
		fighter.set_physics_process(false)
		foe.set_physics_process(false)
		if expected == _swing_rules.Defense.GUARD:
			_check(swing != null and swing._connected and foe.hp < hp and hp - foe.hp <= swing.damage * 0.5 and foe._attack_cd <= 0.04,
				"A Rank V rival guards an actual incoming contact (%.2f damage)" % (hp - foe.hp))
		else:
			_check(swing != null and swing._connected and foe.hp == hp and fighter._stagger_remaining > 0.35 and fighter.training_xp == training,
				"A Rank V rival parries contact for %.2fs and awards no attacker training" % fighter._stagger_remaining)
		fighter.queue_free()
		foe.queue_free()
		await _steps(1)


func _verify_rank_duels() -> void:
	var wins := 0
	for fid in [0, 1]:
		_state.factions[fid]["patron_god"] = Data.PatronGod.NONE
		_state.factions[fid]["camp_position"] = _origin
	for duel in 4:
		seed(61000 + duel)
		var weapon := "STONE_SPEAR" if duel < 2 else "WAR_CLUB"
		var veteran_faction := duel % 2
		var opposite := _origin + Vector3.FORWARD * (1.1 if duel < 2 else 0.82)
		var first := _spawn(0, weapon, _origin)
		var second := _spawn(1, weapon, opposite)
		var veteran := first if veteran_faction == 0 else second
		var rookie := second if veteran_faction == 0 else first
		var role_class := Data.WarriorClass.SPEARMAN if duel < 2 else Data.WarriorClass.BRUTE
		rookie.melee_rank = 1
		veteran.melee_rank = 5
		for fighter in [rookie, veteran]:
			fighter.set_role_and_class(Data.Role.WARRIOR, role_class)
			fighter.equip_loadout(weapon, "NONE")
			fighter.base_hp_stat = 95.0
			fighter.max_hp = 130.0
			fighter.hp = 130.0
			fighter.attack_damage = 23.0
			fighter.squad_order = Data.SquadOrder.CHARGE
			fighter.is_raiding = fighter.faction_id != 0
			fighter.raid_target_pos = _origin
			fighter.set_physics_process(true)
		rookie._face_point(veteran.global_position)
		veteran._face_point(rookie.global_position)
		for i in 300:
			if rookie.is_wounded or rookie.is_dead or veteran.is_wounded or veteran.is_dead:
				break
			await physics_frame
		wins += int(not veteran.is_wounded and not veteran.is_dead and (rookie.is_wounded or rookie.is_dead or veteran.hp > rookie.hp))
		print("RANK DUEL %d %s, veteran faction %d. HP novice=%.2f veteran=%.2f downed=%s/%s" % [
			duel + 1, weapon, veteran_faction, rookie.hp, veteran.hp, rookie.is_wounded or rookie.is_dead, veteran.is_wounded or veteran.is_dead])
		rookie.queue_free()
		veteran.queue_free()
		await _steps(1)
	_check(wins >= 3, "Rank V leads %d/4 staged duels with equal starting HP and damage across both factions" % wins)


func _verify_distant() -> void:
	var site := _origin + Vector3(100.0, 0.0, 0.0)
	var fighter := _spawn(0, "STONE_SPEAR", site)
	var foe := _spawn(2, "STONE_SPEAR", site + Vector3.FORWARD * 2.3)
	_state.set_diplomatic_state(0, 2, Data.DiplomaticState.AT_WAR)
	var hp: float = foe.hp
	_combat.engage_target(fighter, foe)
	_check(fighter._npc_melee_swing == null and foe.hp < hp, "Outside detail range NPCs use the lightweight melee path")
