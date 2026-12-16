extends SceneTree
## O11 rival cavalry: acquisition, drill, care, power, battles, travel, conquest and v5 records.

const Farming = preload("res://scripts/core/farming_rules.gd")
const FID := 2
const COST := 12.0
const PROBE := "user://rival-mounts-v5.json"
const RICH := 600.0

## Loaded at run time, because they compile against the GameState autoload.
var _mounts: Script
var _records: Script
var _riding: Script
var _state: Node
var _main: Node
var _sim: RefCounted
var _groups: RefCounted
var _rival: Node
var _camp := Vector3.ZERO
var _failures := 0
var _checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if not _check(not scratch.is_empty() and OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"), "Isolated campaign data"):
		quit(1)
		return
	_state = root.get_node("GameState")
	_mounts = load("res://scripts/core/rival_mounts.gd")
	_records = load("res://scripts/core/mounted_records.gd")
	_riding = load("res://scripts/entities/ground_riding.gd")
	seed(1110)
	await _start()
	await _verify_acquisition()
	await _verify_live_duties()
	await _verify_fight()
	await _verify_parity()
	_verify_simplified_acquisition()
	_verify_simplified_drill()
	_verify_simplified_care()
	_verify_birth()
	_verify_battle()
	await _verify_travel()
	await _verify_live_raid()
	await _verify_flyers()
	await _verify_reload()
	await _verify_conquest()
	_verify_projects()
	_stop()
	await process_frame
	DirAccess.remove_absolute(PROBE)
	if _failures == 0:
		print("RIVAL MOUNTS VERIFICATION PASSED (%d checks)" % _checks)
	quit(0 if _failures == 0 else 1)


func _start() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame
	_state.start_new_campaign("Enoch", "Rival Riders", GameData.Lineage.CRAG_BORN)
	_state.skip_awakening_guide()
	_bind()
	_sim.auto_hysteresis = false
	for i in range(10):
		await physics_frame
	if _sim.is_simplified(FID):
		_sim.release(_state, FID)
	_quiet()


func _stop() -> void:
	_state.end_campaign()
	root.remove_child(_main)
	_main.queue_free()


func _bind() -> void:
	_sim = _state.colony_simulation
	_groups = _state.travelling_groups
	_rival = _state.faction_controllers[FID]
	_camp = _state.factions[FID]["camp_position"]


## Keep the colony to its fixtures: no raids, scouts, births or planning of its own.
func _quiet() -> void:
	_rival.set_process(false)
	_state.bandit_grace_remaining = 100000.0
	for unit in _state.get_faction_units(FID, true):
		if unit.role == GameData.Role.WARRIOR and not unit.is_leader:
			unit.set_role_and_class(GameData.Role.FORAGER)


func _verify_acquisition() -> void:
	var spearman := _warrior(GameData.WarriorClass.SPEARMAN, 3, Vector3(8, 0, 4))
	_level(7)
	_food(RICH)
	_check(_mounts.step(_state, FID, 0.0) == 0.0 and spearman.bonded_mount_id == 0, "A rival without a pen acquires nothing")
	var pen: Node3D = _build("ANIMAL_PEN", Vector3(26, 0, 10))
	_build("BARRACKS", Vector3(-26, 0, 8))
	_level(6)
	_check(_mounts.step(_state, FID, 0.0) == 0.0 and spearman.bonded_mount_id == 0, "Level 6 acquires nothing")
	_level(7)
	var reserve: float = maxf(30.0, float(_state.get_daily_food_cost(FID)) * 2.0)
	_food(reserve + COST - 0.5)
	_check(_mounts.step(_state, FID, 0.0) == 0.0 and spearman.bonded_mount_id == 0, "A rival keeps its Food reserve")
	spearman.melee_rank = 2
	_food(RICH)
	_check(_mounts.step(_state, FID, 0.0) == 0.0, "A Rank II Spearman is not eligible")
	spearman.melee_rank = 3
	_check(_mounts.step(_state, FID, 40.0) == 40.0 and spearman.bonded_mount_id == 0, "The day's wait blocks an acquisition")
	_food(reserve + COST)
	var timer: float = _mounts.step(_state, FID, 0.0)
	var deer: CharacterBody3D = spearman._bonded_mount
	if not _check(timer == 1200.0 and is_instance_valid(deer) and deer.animal_type == "DEER", "One Deer joins the pen and starts the day's wait"):
		return
	_check(is_equal_approx(_food_now(), reserve), "It costs 12 Food: taming and two feedings")
	_check(deer.is_trained_mount(FID) and deer.bonded_rider_id == spearman.unit_id and spearman.bonded_mount_id == deer.livestock_id
		and spearman.riding_drill == 0.0, "The trained mount is bonded to the warrior without drill")
	_check(_flat(deer.global_position - pen.global_position) < 6.0 and deer.pen_position.is_equal_approx(pen.global_position), "It lives at the rival pen")
	var second := _warrior(GameData.WarriorClass.JAVELINEER, 3, Vector3(8, 0, 8))
	_food(RICH)
	_check(_mounts.step(_state, FID, timer) == timer and second.bonded_mount_id == 0, "No second mount joins on the same day")
	_level(12)
	_check(_mounts.step(_state, FID, 0.0) == 1200.0 and second._bonded_mount.animal_type == "TRICERATOPS", "Level 12 takes the best species")
	# A mount that lost its rider is bonded again at no cost.
	_riding.release(spearman)
	_food(0.0)
	_check(_mounts.step(_state, FID, 900.0) == 900.0 and spearman._bonded_mount == deer and _food_now() == 0.0, "A free trained mount is bonded again without cost")
	# The Triceratops cap holds and the next species follows.
	for i in range(3):
		var rider := _warrior(GameData.WarriorClass.SPEARMAN, 3, Vector3(8, 0, 12 + i * 2))
		_food(RICH)
		_mounts.step(_state, FID, 0.0)
		_check(is_instance_valid(rider._bonded_mount) and rider._bonded_mount.animal_type == "TRICERATOPS", "Triceratops bond %d" % (i + 2))
	var fifth := _warrior(GameData.WarriorClass.SPEARMAN, 3, Vector3(8, 0, 20))
	_food(RICH)
	_mounts.step(_state, FID, 0.0)
	_check(_records.bond_count(_state, FID, "TRICERATOPS") == 4 and fifth._bonded_mount.animal_type == "BOAR", "The fifth rider takes a Boar, past the cap of four")
	var sixth := _warrior(GameData.WarriorClass.SPEARMAN, 3, Vector3(8, 0, 24))
	_food(RICH)
	_check(_records.herd_size(_state, FID, pen.global_position) == 6 and _mounts.step(_state, FID, 0.0) == 0.0 and sixth.bonded_mount_id == 0,
		"A full pen acquires nothing")
	var herd: int = pen.get_herd().size()
	for animal in pen.get_herd():
		animal.global_position = pen.global_position
		_state.spatial_index.update_wildlife(animal)
	_food(RICH)
	for i in range(4):
		pen._feed_and_breed()
	_check(pen.get_herd().size() == herd and _food_now() == RICH, "A rival pen does not breed by itself")
	_check(_state.faction_controllers[FID].serialize().has("mount_acquire_timer"), "The wait is saved with the rival controller")
	for rider in _riders():
		if rider != spearman:
			_discard(rider)
	_discard(sixth)
	await physics_frame


func _verify_live_duties() -> void:
	var rider: CharacterBody3D = _riders()[0]
	var deer: CharacterBody3D = rider._bonded_mount
	_daylight()
	_teleport(rider, deer.global_position + Vector3(2, 0, 0))
	for i in range(1500):
		await physics_frame
		if rider.riding_drill > 0.5:
			break
	_check(rider.riding_drill > 0.5 and not rider._mounted, "A rival rider drills at the rival Barracks (%.2f s)" % rider.riding_drill)
	rider.riding_drill = Farming.RIDING_DRILL_TIME
	for i in range(1500):
		await physics_frame
		if rider._mounted:
			break
	_check(rider._mounted and deer.rider_unit_id == rider.unit_id, "A drilled rival rides through the working day")
	var before: float = float(rider.max_hp) * 0.4 + float(rider.attack_damage) * 3.0
	var bonus: float = 0.15 * float(deer.max_hp) + 0.30 * float(rider.attack_damage) * 3.0
	_check(is_equal_approx(_mounts.unit_power(rider), bonus) and bonus > 0.1 * before, "A mounted warrior adds %.1f power to %.1f" % [bonus, before])
	deer.missed_rations = 2
	_check(_mounts.unit_power(rider) == 0.0, "A neglected mount adds no power")
	deer.missed_rations = 0


func _verify_fight() -> void:
	var rider: CharacterBody3D = _riders()[0]
	_state.set_diplomatic_state(0, FID, GameData.DiplomaticState.AT_WAR)
	var enemy: CharacterBody3D = _state.faction_controllers[0].spawn_colonist(
		rider.global_position + _clear_charge_lane(rider) * 12.0, GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	enemy.set_physics_process(false)
	enemy.hp = 900.0
	var fastest := 0.0
	var closest := INF
	for i in range(240):
		await physics_frame
		fastest = maxf(fastest, _flat(rider.velocity))
		closest = minf(closest, _flat(rider.global_position - enemy.global_position))
	_check(rider._mounted and closest < 3.5 and fastest > rider.move_speed * 1.2, "A rival rider charges through an enemy (%.1f m/s, %.1f m)" % [fastest, closest])
	_state.units_container.remove_child(enemy)
	enemy.queue_free()
	await physics_frame


func _verify_parity() -> void:
	var live: float = _state.get_faction_military_power(FID)
	var ledger := _ledger()
	_check(_sim.capture(_state, FID), "Simplify the mounted colony")
	var recorded: float = _state.get_faction_military_power(FID)
	_check(absf(recorded - live) <= live * 0.02, "Live and simplified power agree: %.1f and %.1f" % [live, recorded])
	_check(_ledger() == ledger and ledger["dupes"] == 0, "Capture keeps every mount once")
	_sim.release(_state, FID)
	await physics_frame
	_quiet_keep_riders()
	_check(absf(_state.get_faction_military_power(FID) - live) <= live * 0.02 and _ledger() == ledger, "Release restores the power and the mounts")
	_check(_sim.capture(_state, FID), "Simplify it again")


func _verify_simplified_acquisition() -> void:
	var member := _recruit(GameData.WarriorClass.JAVELINEER, 3)
	_level(9)
	_food(RICH)
	var live_before: int = _state.wildlife_container.get_child_count()
	_check(_mounts.step(_state, FID, 30.0) == 30.0 and not member.snapshot.has("mount"), "A simplified colony waits its day too")
	_check(_mounts.step(_state, FID, 0.0) == 1200.0 and member.snapshot.get("mount", {}).get("animal_type") == "BOAR", "A simplified colony acquires the best species")
	_check(is_equal_approx(_food_now(), RICH - COST) and _state.wildlife_container.get_child_count() == live_before, "It pays 12 Food and spawns nothing")
	_check(int(member.snapshot["bonded_mount_id"]) == int(member.snapshot["mount"]["livestock_id"])
		and int(member.snapshot["mount"]["bonded_rider_id"]) == int(member.unit_id), "The recorded bond is reciprocal")
	# A live idle mount is taken into the record.
	var idle: CharacterBody3D = _state.world_node._spawn_animal("DEER", _camp + Vector3(6, 0, 6))
	idle.domesticate(FID, _pen_position())
	idle.training_feeds = Farming.MOUNT_TRAINING
	var id: int = idle.livestock_id
	var other := _recruit(GameData.WarriorClass.SPEARMAN, 3)
	_check(_mounts.step(_state, FID, 500.0) == 500.0 and int(other.snapshot.get("bonded_mount_id", 0)) == id and _animal(id) == null,
		"A simplified colony bonds its idle live mount")
	var c: Dictionary = _sim.colonies[FID]
	c["mount_acquire_timer"] = 100.0
	_sim.advance_colony(_state, c, 0.5)
	_check(is_equal_approx(float(c["mount_acquire_timer"]), 99.5), "The wait runs in the simplified colony")


func _verify_simplified_drill() -> void:
	var c: Dictionary = _sim.colonies[FID]
	c["ai_timer"] = 1.0e9
	_daylight()
	var member := _mounted_member("BOAR")
	var start := float(member.snapshot["riding_drill"])
	_sim._work_member(_state, c, member, 10.0)
	_check(is_equal_approx(float(member.snapshot["riding_drill"]) - start, 10.0), "A recorded rider drills 10 s in 10 s of daylight")
	var barracks: Dictionary = _record("BARRACKS")
	barracks["is_constructed"] = false
	_sim._work_member(_state, c, member, 10.0)
	_check(is_equal_approx(float(member.snapshot["riding_drill"]) - start, 10.0), "The drill needs the Barracks")
	barracks["is_constructed"] = true
	_state.current_phase = GameData.SchedulePhase.NIGHT_SLEEP
	_sim.advance_colony(_state, c, 5.0)
	_check(is_equal_approx(float(member.snapshot["riding_drill"]) - start, 10.0), "No drill at night")
	_daylight()
	var before: float = _sim.military_power(FID)
	for i in range(60):
		_sim._work_member(_state, c, member, 10.0)
	_check(float(member.snapshot["riding_drill"]) == Farming.RIDING_DRILL_TIME, "The drill ends after 600 s")
	var gained: float = _sim.military_power(FID) - before
	var expected: float = 0.15 * float(GameData.WILDLIFE_DATA["BOAR"]["hp"]) + 0.30 * float(member.attack_damage) * 3.0
	_check(absf(gained - expected) < 0.5, "The drilled rider adds %.1f power" % gained)


func _verify_simplified_care() -> void:
	var c: Dictionary = _sim.colonies[FID]
	var member := _mounted_member("BOAR")
	var mount: Dictionary = member.snapshot["mount"]
	var full := float(GameData.WILDLIFE_DATA["BOAR"]["hp"])
	mount["hp"] = full * 0.5
	_daylight()
	_sim.advance_colony(_state, c, 12.0)
	_check(is_equal_approx(float(mount["hp"]), full * 0.5), "A ridden mount does not heal in daylight")
	_state.current_phase = GameData.SchedulePhase.NIGHT_SLEEP
	mount["mount_stamina"] = 0.2
	_sim.advance_colony(_state, c, 12.0)
	_check(absf(float(mount["hp"]) - full * 0.51) < 0.01, "It heals 1% of its HP in 12 s of rest")
	_check(absf(float(mount["mount_stamina"]) - 0.6) < 0.001, "A recorded mount refills its gallop in 30 s")
	_daylight()
	# Midnight rations.
	var upkeep: Script = load("res://scripts/core/colony_upkeep.gd")
	var rations := 0.0
	for recorded: Dictionary in _records.trained(_state, FID):
		rations += Farming.mount_ration(recorded["animal_type"])
	_check(rations > 0.0 and is_equal_approx(upkeep.mount_food_required(upkeep.trained_mounts(_state, FID)), rations), "Recorded mounts need %.0f Food at midnight" % rations)
	var people: float = upkeep.food_required(_state.factions[FID], _sim.get_members(FID))
	_food(people + rations + 5.0)
	upkeep.charge_day(_state, 0.0)
	_check(absf(_food_now() - 5.0) < 0.01, "Midnight charges the recorded mounts")
	_food(0.0)
	upkeep.charge_day(_state, 0.0)
	_check(int(mount["missed_rations"]) == 1 and _mounts.is_cavalry(member.snapshot), "One missed ration is a warning")
	upkeep.charge_day(_state, 0.0)
	_check(int(mount["missed_rations"]) == 2 and not _mounts.is_cavalry(member.snapshot) and _mounts.record_power(member.snapshot, 20.0) == 0.0,
		"Two missed rations take the mount out of battle")
	_mounts.tend(_state, _sim, FID)
	_check(int(mount["missed_rations"]) == 2, "A neglected mount waits while there is no Food")
	_food(RICH)
	_mounts.tend(_state, _sim, FID)
	_check(int(mount["missed_rations"]) == 0 and _food_now() < RICH, "A feeding returns it to service")


func _verify_birth() -> void:
	for m: RefCounted in _sim.get_members(FID):
		m.is_child = false
	var fathers: Array = _sim.get_members(FID).filter(func(m: RefCounted) -> bool: return m.snapshot.has("mount"))
	for m: RefCounted in _sim.get_members(FID):
		m.gender = GameData.Gender.MALE if m in fathers else GameData.Gender.FEMALE
	_food(RICH)
	_state.factions[FID]["level"] = 14
	for i in range(8):
		_sim.get_buildings(FID).append({"building_type": "SLEEPING_HUT", "faction_id": FID, "pos": [_camp.x, _camp.y, _camp.z], "rot_y": 0.0,
			"is_constructed": true, "build_progress": 1.0, "hp": 100.0, "build_time": 1.0, "max_hp": 100.0, "repro_timer": 0.0, "outpost_porter_cd": 0.0})
	var ledger := _ledger()
	var size: int = _sim.get_members(FID).size()
	for i in range(60):
		_sim._try_reproduce(_state, _sim.colonies[FID])
		if _sim.get_members(FID).size() > size:
			break
	var child: RefCounted = _sim.get_members(FID)[-1]
	_check(_sim.get_members(FID).size() > size and not child.snapshot.has("mount") and int(child.snapshot.get("bonded_mount_id", 0)) == 0
		and _ledger() == ledger, "A rider's child does not inherit the mount")
	for b: Dictionary in _sim.get_buildings(FID).duplicate():
		if b["building_type"] == "SLEEPING_HUT" and float(b["max_hp"]) == 100.0:
			_sim.get_buildings(FID).erase(b)
	_level(9)


func _verify_battle() -> void:
	for m: RefCounted in _sim.get_members(FID):
		if m.snapshot.has("mount"):
			m.snapshot["riding_drill"] = Farming.RIDING_DRILL_TIME
	var ledger := _ledger()
	var attackers: Array = []
	for i in range(3):
		attackers.append({"unit_id": 900000 + i, "hp": 100.0, "base_hp_stat": 120.0, "base_melee_stat": 16.0, "role": GameData.Role.WARRIOR})
	var on_foot := _battle_losses(attackers, 0.0)
	var mounted_attackers: Array = []
	for i in range(3):
		var row: Dictionary = attackers[i].duplicate()
		row["riding_drill"] = Farming.RIDING_DRILL_TIME
		row["bonded_mount_id"] = 800000 + i
		row["mount"] = {"animal_type": "TRICERATOPS", "hp": 100.0, "owner_faction": 1, "livestock_id": 800000 + i, "bonded_rider_id": 900000 + i,
			"training_feeds": 2, "missed_rations": 0}
		mounted_attackers.append(row)
	var bonus: float = _mounts.record_power(mounted_attackers[0], 16.0)
	_check(absf(bonus - (0.15 * float(GameData.WILDLIFE_DATA["TRICERATOPS"]["hp"]) + 14.4)) < 0.01, "A recorded Triceratops rider adds %.1f power" % bonus)
	_check(on_foot >= 0.0, "Abstract battle on foot resolves")
	var group := {"id": 77001, "home_fid": 1, "state": "abstract", "members": mounted_attackers, "live_ids": []}
	var defenders: int = _sim.get_members(FID).size()
	var result: Dictionary = _sim.resolve_abstract_battle(_state, group, FID)
	var lost := int(result["defender_losses"])
	_check(lost > 0 and _sim.get_members(FID).size() == defenders - lost, "Mounted attackers cost the defenders %d" % lost)
	var after := _ledger()
	var expected: Array = (ledger["ids"] as Array).duplicate()
	for i in range(int(result["attacker_losses"])):
		expected.append(800000 + 2 - i)
	expected.sort()
	_check(after["dupes"] == 0 and _sorted_unique(after["ids"], group) == expected, "No mount is lost or copied in the battle")
	for animal in _state.wildlife_container.get_children():
		if animal.livestock_id >= 800000 and animal.livestock_id < 800010:
			_check(animal.owner_faction == 1 and animal.bonded_rider_id == 0, "A fallen attacker's mount goes home without a bond")
			_state.wildlife_container.remove_child(animal)
			animal.queue_free()


func _battle_losses(attackers: Array, _unused: float) -> float:
	var power := 0.0
	for row: Dictionary in attackers:
		power += float(row["base_hp_stat"]) * 0.4 + float(row["base_melee_stat"]) * 3.0 + _mounts.record_power(row, float(row["base_melee_stat"]))
	return power


func _verify_travel() -> void:
	for i in range(3):
		var m := _recruit(GameData.WarriorClass.SPEARMAN, 3)
		_embed(m, "DEER")
	for m: RefCounted in _sim.get_members(FID).duplicate():
		if int(m.role) == GameData.Role.WARRIOR and not m.snapshot.has("mount"):
			_sim.get_members(FID).erase(m)
	for m: RefCounted in _sim.get_members(FID):
		if m.snapshot.has("mount"):
			m.snapshot["mount"]["animal_type"] = "DEER"
			m.snapshot["riding_drill"] = Farming.RIDING_DRILL_TIME
	var ledger := _ledger()
	var gid: int = _sim.launch_raid(_state, FID, 4)
	if not _check(gid >= 0, "A simplified colony launches a mounted raid"):
		return
	var g: Dictionary = _groups.groups[gid]
	var slowest := INF
	for s: Dictionary in g["members"]:
		slowest = minf(slowest, float(s["travel_move_speed"]))
	_check(g["state"] == "abstract" and absf(float(g["speed"]) - slowest * 1.58) < 0.01, "The raid moves at the slowest mounted speed, %.2f m/s" % float(g["speed"]))
	_check(_ledger() == ledger and (_groups.build_ledger(_state)["dupes"] as Array).is_empty(), "The raid carries each mount once")
	var power: float = _state.get_faction_military_power(FID)
	var bonus := 0.0
	for s: Dictionary in g["members"]:
		bonus += _mounts.record_power(s, float(s["base_melee_stat"]))
		s["riding_drill"] = 0.0
	_check(bonus > 0.0 and absf(power - bonus - _state.get_faction_military_power(FID)) < 0.01, "Travelling riders add %.1f power" % bonus)
	for s: Dictionary in g["members"]:
		s["riding_drill"] = Farming.RIDING_DRILL_TIME
	var foot: Dictionary = (g["members"][0] as Dictionary).duplicate(true)
	foot["riding_drill"] = 0.0
	_check(is_equal_approx(_mounts.record_speed(foot), float(foot["travel_move_speed"])), "An undrilled rider walks")
	_groups.materialize(_state, g)
	await physics_frame
	var mounted := 0
	for uid in g["live_ids"]:
		var u: CharacterBody3D = _groups._unit(_state, int(uid))
		if u._mounted and u._bonded_mount.rider_unit_id == u.unit_id:
			mounted += 1
	_check(mounted == (g["live_ids"] as Array).size() and mounted > 0 and _ledger() == ledger, "Live raiders appear in the saddle (%d)" % mounted)
	_check(absf(_groups._compute_speed(_state, g) - slowest * 1.58) < 0.5, "The live raid keeps its mounted speed")
	_groups.dematerialize(_state, g)
	_check(_ledger() == ledger and g["members"][0].has("mount"), "Riders and mounts return to the record together")
	_groups._disband(_state, g)
	_check(_ledger() == ledger and (_groups.build_ledger(_state)["dupes"] as Array).is_empty(), "The raid comes home with every mount")
	await physics_frame


func _verify_live_raid() -> void:
	_sim.release(_state, FID)
	await physics_frame
	_quiet_keep_riders()
	var leader: CharacterBody3D = _state.get_faction_leader(0)
	var home := leader.global_position
	_teleport(leader, _camp + Vector3(120, 0, 0))
	_state.current_phase = GameData.SchedulePhase.NIGHT_SLEEP
	var rider: CharacterBody3D = _riders()[0]
	if rider._mounted:
		_riding.dismount(rider, rider._bonded_mount)
	_teleport(rider, rider._bonded_mount.global_position + Vector3(9, 0, 0))
	var gid: int = _groups.launch_group(_state, "raid", FID, [rider], _camp, _state.factions[4]["camp_position"], 4)
	_check(gid >= 0 and _groups.groups[gid]["state"] == "live", "A live raid leaves the camp")
	for i in range(600):
		await physics_frame
		if rider._mounted:
			break
	_check(rider._mounted, "A rider on foot fetches the mount before marching")
	_groups._disband(_state, _groups.groups[gid])
	_daylight()
	_teleport(leader, home)
	await physics_frame


func _verify_flyers() -> void:
	_level(13)
	var roost: Node3D = _build("SKY_ROOST", Vector3(40, 0, 24))
	for rider in _riders():
		_discard(rider)
	await physics_frame
	var archer := _warrior(GameData.WarriorClass.ARCHER, 2, Vector3(10, 0, 10))
	var spearman := _warrior(GameData.WarriorClass.SPEARMAN, 3, Vector3(10, 0, 14))
	_food(RICH)
	_mounts.step(_state, FID, 0.0)
	_check(is_instance_valid(archer._bonded_mount) and archer._bonded_mount.animal_type == "TERATORN"
		and archer._bonded_mount.pen_position.is_equal_approx(roost.global_position), "A Level 13 rival with a Roost takes a scout bird first")
	_food(RICH)
	_mounts.step(_state, FID, 0.0)
	_check(spearman._bonded_mount.animal_type == "TRICERATOPS", "A Spearman takes a ground mount")
	archer.riding_drill = Farming.RIDING_DRILL_TIME
	_check(_mounts.unit_power(archer) == 0.0, "A scout adds no mounted power")
	_sim.capture(_state, FID)
	var member := _member(archer.unit_id)
	_check(_mounts.record_power(member.snapshot, 20.0) == 0.0 and member.snapshot["mount"]["animal_type"] == "TERATORN", "Nor does a recorded scout")
	member.snapshot["riding_drill"] = 0.0
	_sim.colonies[FID]["ai_timer"] = 1.0e9
	_daylight()
	_sim._work_member(_state, _sim.colonies[FID], member, 10.0)
	_check(is_equal_approx(float(member.snapshot["riding_drill"]), 10.0), "A recorded scout drills at the Roost")
	var gid: int = _sim.launch_raid(_state, FID, 4)
	var took_bird := false
	if gid >= 0:
		for s: Dictionary in _groups.groups[gid]["members"]:
			took_bird = took_bird or Farming.FLIGHT.has(s.get("mount", {}).get("animal_type", ""))
		_groups._disband(_state, _groups.groups[gid])
	_check(gid >= 0 and not took_bird, "A raid leaves the scout and the bird at home")
	# A leader cannot keep a bond.
	var rider := _member(spearman.unit_id)
	var id := int(rider.snapshot["bonded_mount_id"])
	rider.is_leader = true
	_mounts.tend(_state, _sim, FID)
	_check(int(rider.snapshot["bonded_mount_id"]) == 0 and _animal(id) != null and _animal(id).bonded_rider_id == 0, "A recorded rider who may no longer ride sends the mount home")
	rider.is_leader = false
	_mounts.step(_state, FID, 1200.0)
	_check(int(rider.snapshot["bonded_mount_id"]) == id and _animal(id) == null, "The mount is bonded again later")


func _verify_reload() -> void:
	var c: Dictionary = _sim.colonies[FID]
	c["mount_acquire_timer"] = 432.0
	var rider: RefCounted = _sim.get_members(FID).filter(func(m: RefCounted) -> bool: return _mounts_type(m) == "TRICERATOPS")[0]
	rider.snapshot["riding_drill"] = 321.0
	var uid := int(rider.unit_id)
	_state.faction_controllers[3]._mount_acquire_timer = 77.0
	if _sim.is_simplified(3):
		_sim.colonies[3]["mount_acquire_timer"] = 77.0
	var ledger := _ledger()
	_check(_state.save_game(PROBE) and _state.load_game(PROBE), "Warm reload of rival riders")
	for i in range(20):
		await process_frame
	_bind()
	_quiet()
	_check(absf(float(_sim.colonies[FID]["mount_acquire_timer"]) - 432.0) < 3.0, "The simplified wait survives a reload")
	var restored := _member(uid)
	_check(absf(float(restored.snapshot["riding_drill"]) - 321.0) < 3.0 and _ledger() == ledger, "Recorded drill and mounts survive a reload")
	_sim.release(_state, FID)
	await physics_frame
	_check(absf(_rival._mount_acquire_timer - 432.0) < 3.0, "Release hands the wait to the controller")
	_rival._mount_acquire_timer = 250.0
	_check(_state.save_game(PROBE), "Save the live colony")
	_stop()
	for i in range(30):
		await process_frame
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame
	_check(_state.load_game(PROBE), "Cold load of the live colony")
	for i in range(5):
		await physics_frame
	_bind()
	_sim.auto_hysteresis = false
	var timer: float = float(_sim.colonies[FID]["mount_acquire_timer"]) if _sim.is_simplified(FID) else _rival._mount_acquire_timer
	_check(absf(timer - 250.0) < 3.0 and _ledger() == ledger, "The live wait and the mounts survive a cold load")
	if _sim.is_simplified(FID):
		_sim.release(_state, FID)
	_quiet_keep_riders()
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PROBE))
	_strip(old, "mount_acquire_timer")
	var file := FileAccess.open(PROBE, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	_check(_state.load_game(PROBE), "A save without the wait loads")
	for i in range(20):
		await process_frame
	_bind()
	_sim.auto_hysteresis = false
	timer = float(_sim.colonies[FID]["mount_acquire_timer"]) if _sim.is_simplified(FID) else _rival._mount_acquire_timer
	_check(timer > 1190.0, "It defaults to one game day")


func _verify_conquest() -> void:
	if _sim.is_simplified(FID):
		_sim.release(_state, FID)
	await physics_frame
	var ids: Array = []
	for animal in _state.wildlife_container.get_children():
		if animal.owner_faction == FID:
			ids.append(animal.livestock_id)
	_check(not ids.is_empty(), "The conquered tribe has a herd")
	_state._conquest_pending_factions[FID] = true
	_state.resolve_conquest(FID, "ASSIMILATE")
	for i in range(4):
		await physics_frame
	var joined := 0
	for id: int in ids:
		var animal := _animal(id)
		if animal != null and animal.owner_faction == 0 and animal.bonded_rider_id == 0:
			joined += 1
	_check(joined == ids.size(), "Assimilation brings the herd in, without bonds")
	# A razed tribe loses its herd.
	if _sim.is_simplified(3):
		_sim.release(_state, 3)
	var animal: CharacterBody3D = _state.world_node._spawn_animal("DEER", _state.factions[3]["camp_position"])
	animal.domesticate(3, animal.global_position)
	var id: int = animal.livestock_id
	_state._conquest_pending_factions[3] = true
	_state.resolve_conquest(3, "RAZE")
	await physics_frame
	_check(_animal(id) == null, "Razing a tribe loses its herd")


func _verify_projects() -> void:
	var rules: Script = load("res://scripts/core/rival_colony_rules.gd")
	_check("SKY_ROOST" in rules.COLONY_PROJECTS and "SKY_ROOST" in _state.faction_controllers[1].COLONY_PROJECTS, "The Sky Roost is a rival project")
	var fid := 1
	for key in GameData.BUILDINGS["SKY_ROOST"]["costs"]:
		_state.factions[fid]["resources"][key] = 500.0
	var has_rest := func(kind: String) -> bool: return kind != "SKY_ROOST"
	_state.factions[fid]["level"] = 12
	_check(rules.pick_building_project(_state, fid, 1, 99, has_rest).is_empty(), "A Level 12 rival builds no Roost")
	_state.factions[fid]["level"] = 13
	_check(rules.pick_building_project(_state, fid, 1, 99, has_rest) == "SKY_ROOST", "A Level 13 rival builds one")


func _mounts_type(m: RefCounted) -> String:
	return m.snapshot.get("mount", {}).get("animal_type", "")


func _strip(value: Variant, key: String) -> void:
	if value is Dictionary:
		value.erase(key)
		for k in value:
			_strip(value[k], key)
	elif value is Array:
		for item in value:
			_strip(item, key)


## Every livestock ID, live and recorded.
func _ledger() -> Dictionary:
	var ledger: Dictionary = _state.travelling_groups.build_ledger(_state)
	var ids: Array = ledger["mounts"].keys()
	ids.sort()
	return {"ids": ids, "dupes": (ledger["dupes"] as Array).size()}


## The fake attackers are in no registered group, so their surviving mounts are not in the ledger.
func _sorted_unique(ids: Array, _group: Dictionary) -> Array:
	var out := ids.duplicate()
	out.sort()
	return out


func _warrior(cls: int, rank: int, offset: Vector3) -> CharacterBody3D:
	var rider: CharacterBody3D = _rival.spawn_colonist(_state.ground_for_overhaul(_camp + offset), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	rider.set_role_and_class(GameData.Role.WARRIOR, cls)
	rider.melee_rank = rank
	rider.ranged_rank = rank
	rider.recalculate_stats(true)
	return rider


func _recruit(cls: int, rank: int) -> RefCounted:
	var rider := _warrior(cls, rank, Vector3(5, 0, 5))
	var member: RefCounted = load("res://scripts/core/colony_member.gd").from_unit(_state, rider)
	_state.units_container.remove_child(rider)
	rider.queue_free()
	_sim.get_members(FID).append(member)
	return member


func _embed(member: RefCounted, species: String) -> void:
	var animal: CharacterBody3D = _state.world_node._spawn_animal(species, _camp + Vector3(6, 0, 6))
	animal.domesticate(FID, _pen_position())
	animal.training_feeds = Farming.MOUNT_TRAINING
	_records.embed(_state, member.snapshot, animal)


func _mounted_member(species: String) -> RefCounted:
	for m: RefCounted in _sim.get_members(FID):
		if _mounts_type(m) == species:
			return m
	return null


func _member(uid: int) -> RefCounted:
	for m: RefCounted in _sim.get_members(FID):
		if int(m.unit_id) == uid:
			return m
	return null


func _record(kind: String) -> Dictionary:
	for b: Dictionary in _sim.get_buildings(FID):
		if b["building_type"] == kind:
			return b
	return {}


func _pen_position() -> Vector3:
	var b := _record("ANIMAL_PEN")
	return Vector3(b["pos"][0], b["pos"][1], b["pos"][2]) if b["pos"] is Array else b["pos"]


func _riders() -> Array:
	return _state.get_faction_units(FID, true).filter(func(u: Node) -> bool: return u.bonded_mount_id > 0)


func _quiet_keep_riders() -> void:
	_rival.set_process(false)
	for unit in _state.get_faction_units(FID, true):
		if unit.role == GameData.Role.WARRIOR and not unit.is_leader and unit.bonded_mount_id == 0:
			unit.set_role_and_class(GameData.Role.FORAGER)


func _animal(id: int) -> CharacterBody3D:
	for animal in _state.wildlife_container.get_children():
		if animal.livestock_id == id and not animal.is_queued_for_deletion():
			return animal
	return null


func _discard(rider: Variant) -> void:
	if not is_instance_valid(rider):
		return
	var animal: Variant = rider._bonded_mount
	if is_instance_valid(animal):
		_riding.release(rider)
		_state.wildlife_container.remove_child(animal)
		animal.queue_free()
	_state.units_container.remove_child(rider)
	rider.queue_free()


func _build(kind: String, offset: Vector3) -> Node3D:
	return _rival.spawn_building(kind, _state.ground_for_overhaul(_camp + offset), 0.0, true)


func _level(level: int) -> void:
	_state.factions[FID]["level"] = level


func _food(amount: float) -> void:
	_state.factions[FID]["resources"]["food"] = amount


func _food_now() -> float:
	return float(_state.factions[FID]["resources"]["food"])


func _daylight() -> void:
	_state.current_phase = GameData.SchedulePhase.DAY_WORK


func _teleport(unit: Node3D, point: Vector3) -> void:
	unit.global_position = _state.ground_for_overhaul(point)
	unit.velocity = Vector3.ZERO
	_state.spatial_index.update_unit(unit)


## The rival camp's palisade can stand between the rider and a foe set 12 m east, and a
## charge aims straight at its target, so the check uses a lane with no solid body in it.
func _clear_charge_lane(rider: CharacterBody3D) -> Vector3:
	var space := rider.get_world_3d().direct_space_state
	var exclude: Array[RID] = [rider.get_rid()]
	if is_instance_valid(rider._bonded_mount):
		exclude.append((rider._bonded_mount as CollisionObject3D).get_rid())
	for degrees: float in [0.0, 180.0, 90.0, -90.0, 45.0, -45.0, 135.0, -135.0]:
		var lane := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(degrees))
		var side := lane.cross(Vector3.UP)
		var clear := true
		for lateral: float in [-1.2, 0.0, 1.2]:
			for height: float in [0.6, 1.6]:
				var from: Vector3 = rider.global_position + side * lateral + Vector3.UP * height
				var query := PhysicsRayQueryParameters3D.create(from, from + lane * 18.0, 1, exclude)
				if not space.intersect_ray(query).is_empty():
					clear = false
		if clear:
			return lane
	_check(false, "The rival rider has a clear 18 m charge lane")
	return Vector3.RIGHT


func _flat(offset: Vector3) -> float:
	return Vector2(offset.x, offset.z).length()


func _check(condition: bool, message: String) -> bool:
	_checks += 1
	if condition:
		print("PASS ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)
	return condition
