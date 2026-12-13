extends SceneTree
## Run against the Crown Ridges campaign with isolated APPDATA and CHRIST_FALLOW_QA_APPDATA.

const Data = preload("res://scripts/core/game_data.gd")
const Wounds = preload("res://scripts/core/wound_rules.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const UnitStats = preload("res://scripts/entities/unit_stats.gd")
const SLOT := "user://verify_combat_wounds.json"

var _state: Node
var _scene: Node
var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("PASS ", label)
	else:
		_failures += 1
		push_error("FAIL " + label)


func _mount() -> void:
	_scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(_scene)


func _unmount() -> void:
	_state.end_campaign()
	root.remove_child(_scene)
	_scene.queue_free()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Set both app data variables to the same isolated directory.")
		quit(1)
		return
	seed(5582)
	_state = root.get_node("GameState")
	_mount()
	await process_frame
	if not _state.start_new_campaign("Ena", "Wound verification", Data.Lineage.CRAG_BORN):
		push_error("Could not start Crown Ridges.")
		quit(1)
		return
	_state.colony_simulation.auto_hysteresis = false
	var home: Vector3 = _state.factions[0]["camp_position"]
	var field: Vector3 = _state.ground_for_overhaul(home + Vector3(52.0, 0.0, 55.0))
	var patient := _spawn(0, field)
	var attacker := _spawn(5, field + Vector3.RIGHT * 25.0)
	var patient_id: int = patient.unit_id
	var base_speed: float = patient.move_speed
	var base_attack: float = patient.attack_damage
	var base_cooldown: float = patient.attack_cooldown_max

	_hit(patient, attacker, "STONE_SPEAR", Data.HitZone.ARMS, 0.04)
	_check(patient.combat_wounds.is_empty(), "Glancing stab leaves no persistent wound")
	_hit(patient, attacker, "STONE_SPEAR", Data.HitZone.ARMS, 0.32)
	_check(patient.combat_wounds.get("bleeding") == true and patient.combat_wounds.has("arm_days"),
		"A typed stab to the arm opens bleeding and injures the arm")
	_check(is_equal_approx(patient.attack_damage, base_attack * 0.75)
		and is_equal_approx(patient.attack_cooldown_max, base_cooldown * 1.25),
		"An arm injury reduces attack damage and increases the attack cooldown")
	patient.heal(patient.max_hp)
	_hit(patient, attacker, "WAR_CLUB", Data.HitZone.LEGS, 0.32)
	_check(patient.combat_wounds.has("leg_days") and is_equal_approx(patient.move_speed, base_speed * 0.75),
		"A typed leg hit reduces derived movement speed")
	patient.heal(patient.max_hp)
	_hit(patient, attacker, "WAR_CLUB", Data.HitZone.HEAD, 0.32)
	_check(patient.is_staggered() and is_equal_approx(patient.combat_wounds.get("daze_seconds", 0.0), 3.0),
		"A heavy blunt head hit starts a three-second daze")

	var hp_before: float = patient.hp
	patient.set_physics_process(true)
	for i in range(33):
		await physics_frame
	patient.set_physics_process(false)
	var bleed_loss: float = hp_before - patient.hp
	_check(bleed_loss > 0.19 and bleed_loss < 0.29,
		"Ordinary fixed physics drains bleeding HP (%.3f HP in about half a second)" % bleed_loss)
	var inspector: Node = _state.hud_controller._inspector_panel
	inspector.inspect_unit(patient)
	_check(inspector._insp_status.text.contains("Bleeding") and inspector._insp_status.text.contains("Leg injury"),
		"Unit Inspector displays active combat injuries")
	inspector.close()
	patient._process_combat_wounds(3.0)
	_check(not patient.is_staggered() and patient.combat_wounds.get("bleeding") == true,
		"Daze expires while untreated bleeding continues")

	var saved_wounds: Dictionary = patient.combat_wounds.duplicate()
	var saved_hp: float = patient.hp
	if not _state.save_game(SLOT):
		push_error("Could not save the wounded campaign.")
		quit(1)
		return
	_verify_save_validation(patient_id)
	if not _state.load_game(SLOT):
		push_error("Warm load failed.")
		quit(1)
		return
	patient = _find_patient(patient_id)
	_verify_restored(patient, saved_wounds, saved_hp, base_speed, "Warm")
	_unmount()
	await process_frame
	_mount()
	await process_frame
	if not _state.load_game(SLOT):
		push_error("Cold load failed.")
		quit(1)
		return
	patient = _find_patient(patient_id)
	_verify_restored(patient, saved_wounds, saved_hp, base_speed, "Cold")
	patient.set_physics_process(false)
	_state.colony_simulation.auto_hysteresis = false
	attacker = _spawn(5, field + Vector3.RIGHT * 25.0)
	_verify_treatments(patient, attacker, field, base_speed, base_attack)
	_verify_distant_wounds(attacker)

	DirAccess.remove_absolute(SLOT)
	_unmount()
	await process_frame
	if _failures == 0:
		print("COMBAT WOUND VERIFICATION PASSED (%d checks)" % _checks)
	else:
		push_error("COMBAT WOUND VERIFICATION FAILED (%d of %d failed)" % [_failures, _checks])
	quit(0 if _failures == 0 else 1)


func _spawn(faction_id: int, position: Vector3, role: int = Data.Role.WARRIOR) -> Node:
	var unit: Node = _state.faction_controllers[faction_id].spawn_colonist(position, Data.Lineage.CRAG_BORN,
		Data.Gender.FEMALE, role)
	unit.set_physics_process(false)
	unit.equip_loadout("", "NONE")
	_place(unit, position)
	return unit


func _place(unit: Node3D, position: Vector3) -> void:
	unit.global_position = _state.ground_for_overhaul(position)
	_state.spatial_index.update_unit(unit)


func _hit(patient: Node, attacker: Node, weapon_id: String, zone: int, ratio: float) -> void:
	var weapon: Dictionary = Data.WEAPON_DEFS[weapon_id].duplicate()
	weapon["knockback_chance"] = 0.0
	patient.take_damage(float(patient.max_hp) * ratio, attacker, attacker.faction_id, weapon, Vector3.FORWARD, zone)


func _find_patient(id: int) -> Node:
	for unit in _state.get_faction_units(0, true):
		if int(unit.unit_id) == id:
			return unit
	return null


func _verify_restored(patient: Node, expected_wounds: Dictionary, expected_hp: float, base_speed: float, mode: String) -> void:
	var restored_wounds: Dictionary = patient.combat_wounds if patient != null else {}
	var restored_hp: float = patient.hp if patient != null else 0.0
	var wounds_match := restored_wounds.size() == expected_wounds.size()
	for key in expected_wounds:
		if key == "bleeding":
			wounds_match = wounds_match and restored_wounds.get(key) == expected_wounds[key]
		else:
			wounds_match = wounds_match and is_equal_approx(float(restored_wounds.get(key, -1.0)), float(expected_wounds[key]))
	_check(wounds_match and is_equal_approx(restored_hp, expected_hp),
		"%s v5 load restores HP %.3f vs %.3f and wounds %s vs %s" % [mode, restored_hp, expected_hp, restored_wounds, expected_wounds])
	_check(patient != null and is_equal_approx(patient.move_speed, base_speed * 0.75),
		"%s v5 load applies the persisted leg penalty" % mode)
	_check(patient != null and patient._skinned_trial.wound_visuals.count == restored_wounds.size()
		and patient._wound_indicator.visible and patient._wound_indicator.texture == patient.wound_marker_texture(),
		"%s v5 load rebuilds representative masks and overhead markers from the wound record" % mode)


func _verify_save_validation(patient_id: int) -> void:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SLOT))
	for saved in raw["units"]:
		if int(saved["unit_id"]) != patient_id:
			continue
		var good: Dictionary = saved["combat_wounds"].duplicate()
		saved["combat_wounds"]["arm_days"] = -1.0
		_check(CampaignSave.unpack(raw.duplicate(true)).is_empty(), "v5 rejects negative wound durations")
		saved["combat_wounds"] = good
		saved["combat_wounds"]["bleeding"] = 1
		_check(CampaignSave.unpack(raw.duplicate(true)).is_empty(), "v5 rejects non-boolean bleeding state")
		saved.erase("combat_wounds")
		_check(not CampaignSave.unpack(raw.duplicate(true)).is_empty(), "An older v5 unit may omit the wound record")
		return


func _verify_treatments(patient: Node, attacker: Node, field: Vector3, base_speed: float, base_attack: float) -> void:
	var fc: Node = _state.faction_controllers[0]
	var fire_pos: Vector3 = field + Vector3.RIGHT * 13.0
	fc.spawn_building("CAMPFIRE", _state.ground_for_overhaul(fire_pos), 0.0, true)
	_place(patient, fire_pos + Vector3.FORWARD * 3.0)
	patient._process_combat_wounds(0.5)
	_check(not patient.combat_wounds.has("bleeding") and patient.combat_wounds.has("arm_days"),
		"Standing near a friendly Campfire stops bleeding and leaves the arm injury")

	_place(patient, field)
	var shaman := _spawn(0, field + Vector3.FORWARD * 2.0, Data.Role.SHAMAN)
	patient.heal(patient.max_hp)
	_hit(patient, attacker, "STONE_SPEAR", Data.HitZone.TORSO, 0.30)
	patient._process_combat_wounds(0.5)
	_check(not patient.combat_wounds.has("bleeding"), "A nearby friendly Shaman stops bleeding")
	_place(shaman, field + Vector3.FORWARD * 32.0)

	var leader: Node = _state.get_faction_leader(0)
	_place(leader, field + Vector3.BACK * 3.0)
	# Job 29: this fixture compares two patron blessings, so it turns the Faith switch on for itself.
	var faith_was: bool = Data.FAITH_ENABLED
	Data.FAITH_ENABLED = true
	_state.factions[0]["patron_god"] = Data.PatronGod.FEN_ROR
	_hit(patient, attacker, "STONE_SPEAR", Data.HitZone.TORSO, 0.30)
	var player: Node = _state.player_controller
	player._blessing_cd = 0.0
	player._try_god_blessing()
	_check(patient.combat_wounds.get("bleeding") == true, "A speed-only blessing leaves bleeding active")
	_state.factions[0]["patron_god"] = Data.PatronGod.GAIA_MAR
	player._blessing_cd = 0.0
	var hp_before: float = patient.hp
	player._try_god_blessing()
	_check(patient.hp > hp_before and not patient.combat_wounds.has("bleeding"),
		"The chieftain's healing blessing restores HP and stops bleeding")
	Data.FAITH_ENABLED = faith_was

	var days_before: float = patient.combat_wounds["leg_days"]
	patient._process_combat_wounds(_state.day_length_seconds * 0.25)
	_check(is_equal_approx(patient.combat_wounds["leg_days"], days_before - 0.25),
		"Quarter of a campaign day removes a quarter day of natural recovery")
	var shack_pos: Vector3 = field + Vector3.LEFT * 16.0
	fc.spawn_building("SHAMAN_SHACK", _state.ground_for_overhaul(shack_pos), 0.0, true)
	_place(patient, shack_pos + Vector3.FORWARD * 3.0)
	_hit(patient, attacker, "STONE_SPEAR", Data.HitZone.TORSO, 0.30)
	days_before = patient.combat_wounds["leg_days"]
	patient._process_combat_wounds(_state.day_length_seconds * 0.25)
	_check(not patient.combat_wounds.has("bleeding")
		and is_equal_approx(patient.combat_wounds["leg_days"], days_before - 1.0),
		"The finished Healing Shack stops bleeding and gives 4× recovery")
	patient._process_combat_wounds(_state.day_length_seconds * 0.25)
	_check(patient.combat_wounds.is_empty() and is_equal_approx(patient.move_speed, base_speed)
		and is_equal_approx(patient.attack_damage, base_attack),
		"Natural and assisted recovery clear the injury penalties")
	_place(patient, field)
	patient.heal(patient.max_hp)
	_hit(patient, attacker, "STONE_SPEAR", Data.HitZone.TORSO, 0.30)
	patient.hp = 1.1
	patient._process_combat_wounds(1.0)
	_check(not patient.is_dead and is_equal_approx(patient.hp, 1.0) and patient.combat_wounds.get("bleeding") == true,
		"Untreated bleed drains to one HP and stays active")
	var raw_damage := float(patient.max_hp) * 0.32
	var arm_damage := UnitStats.zoned_damage(raw_damage, patient.armor, Data.ARMOR_DEFS["NONE"],
		Data.DamageType.STAB, Data.HitZone.ARMS)
	patient.hp = arm_damage + 0.5
	_hit(patient, attacker, "STONE_SPEAR", Data.HitZone.ARMS, 0.32)
	_check(patient.combat_wounds.has("arm_days") and is_equal_approx(patient.hp, 0.5),
		"Applying a limb injury preserves the exact HP left by the direct hit")


func _verify_distant_wounds(attacker: Node) -> void:
	const RIVAL := 2
	var camp: Vector3 = _state.factions[RIVAL]["camp_position"]
	var rival := _spawn(RIVAL, camp + Vector3.RIGHT * 45.0)
	var rival_id: int = rival.unit_id
	_hit(rival, attacker, "STONE_SPEAR", Data.HitZone.LEGS, 0.35)
	var hp_before: float = rival.hp
	var sim: RefCounted = _state.colony_simulation
	var captured: bool = sim.capture(_state, RIVAL)
	_check(captured, "Rival colony enters distant simulation")
	if not captured:
		return
	_state.current_phase = Data.SchedulePhase.DAY_WORK
	sim.advance_colony(_state, sim.colonies[RIVAL], 1.0)
	for member in sim.get_members(RIVAL):
		if int(member.unit_id) != rival_id:
			continue
		_check(is_equal_approx(member.hp, hp_before - Wounds.BLEED_HP_PER_SECOND)
			and member.combat_wounds["leg_days"] < Wounds.LIMB_RECOVERY_DAYS,
			"Distant colony ticks the wound with the same drain and recovery rules")
		var group: RefCounted = _state.travelling_groups
		var destination := camp + Vector3.RIGHT * 120.0
		var gid: int = group.launch_abstract_group(_state, "scout", RIVAL, [member.to_snapshot(camp)], camp, destination)
		_check(gid >= 1, "Abstract travel fixture dispatches the saved wound record")
		if gid < 1:
			return
		sim.get_members(RIVAL).erase(member)
		var record: Dictionary = group.groups[gid]
		var traveller: Dictionary = record["members"][0]
		var prior_hp: float = traveller["hp"]
		var prior_days: float = traveller["combat_wounds"]["leg_days"]
		group.step(_state, 1.0)
		_check(record["state"] == "abstract" and is_equal_approx(float(traveller["hp"]), prior_hp - Wounds.BLEED_HP_PER_SECOND)
			and float(traveller["combat_wounds"]["leg_days"]) < prior_days, "An abstract traveller's wound progresses on the road")
		var wounded_speed: float = traveller["travel_move_speed"]
		traveller["combat_wounds"]["leg_days"] = 0.5 / _state.day_length_seconds
		group.step(_state, 1.0)
		_check(not traveller["combat_wounds"].has("leg_days")
			and is_equal_approx(float(record["speed"]), wounded_speed / Wounds.LEG_SPEED_MULT),
			"Abstract route speed recovers when the leg injury expires")
		_check(_state.save_game(SLOT) and not _state.read_campaign_save(SLOT).has("error"),
			"v5 validates a saved campaign with a bleeding abstract traveller")
		return
	_check(false, "The distant colony contains the injured rival ID")
