extends SceneTree
## Forward+ verification of animated NPC weapon contact on Crown Ridges.

const Data = preload("res://scripts/core/game_data.gd")

var _state: Node
var _scene: Node
var _combat: Script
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
	var strike: Script = load("res://scripts/entities/npc_melee_swing.gd")
	var stance: Vector2 = strike.STRIKES[action]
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


func _verify_distant() -> void:
	var site := _origin + Vector3(100.0, 0.0, 0.0)
	var fighter := _spawn(0, "STONE_SPEAR", site)
	var foe := _spawn(2, "STONE_SPEAR", site + Vector3.FORWARD * 2.3)
	_state.set_diplomatic_state(0, 2, Data.DiplomaticState.AT_WAR)
	var hp: float = foe.hp
	_combat.engage_target(fighter, foe)
	_check(fighter._npc_melee_swing == null and foe.hp < hp, "Outside detail range NPCs use the lightweight melee path")
