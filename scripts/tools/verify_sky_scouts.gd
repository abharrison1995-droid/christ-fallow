extends SceneTree
## O11 Roost drill, the Scout order, autopilot flight, distant volleys, rival air scouts and v5.

const Farming = preload("res://scripts/core/farming_rules.gd")
const PROBE := "user://sky-scouts-v5.json"
const STEP := 1.0 / 30.0
const CRUISE := 2
const OUTBOUND := "outbound"
const CIRCLING := "circling"
const RESTING := "resting"
const RETURNING := "returning"

## Loaded at run time, because they compile against the GameState autoload.
var _flight: Script
var _riding: Script
var _pilot: Script
var _records: Script
var _state: Node
var _main: Node
var _hud: Control
var _map: Control
var _colony: Node
var _player: Node
var _commands: Node
var _failures := 0
var _checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if not _check(not scratch.is_empty() and OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/")
			and RenderingServer.get_rendering_device() != null, "Isolated campaign data and Forward+"):
		quit(1)
		return
	_state = root.get_node("GameState")
	_flight = load("res://scripts/entities/flight_controller.gd")
	_riding = load("res://scripts/entities/ground_riding.gd")
	_pilot = load("res://scripts/entities/scout_autopilot.gd")
	_records = load("res://scripts/core/mounted_records.gd")
	root.get_node("Preferences").set_value("ui_scale", 1.1 if "--large-ui" in OS.get_cmdline_user_args() else 0.9)
	seed(1109)
	_mount_scene()
	await process_frame
	_state.start_new_campaign("Enoch", "Scouts", GameData.Lineage.CRAG_BORN)
	_state.skip_awakening_guide()
	_bind()
	_state.factions[0]["level"] = 13
	for i in range(10):
		await physics_frame
	var field := _open_field(_leader().global_position)
	if _check(field != Vector3.INF, "An open field for takeoff"):
		_teleport(_leader(), field)
		await _verify_gates(field)
		await _verify_drill(field)
		await _verify_order(field)
		await _verify_course(field)
		await _verify_rest(field)
		await _verify_hurt_bird(field)
		await _verify_healing(field)
		await _verify_distant_colony(field)
		await _verify_rivals()
		await _verify_reload(field)
	_unmount_scene()
	await process_frame
	DirAccess.remove_absolute(PROBE)
	if _failures == 0:
		print("SKY SCOUTS VERIFICATION PASSED (%d checks)" % _checks)
	quit(0 if _failures == 0 else 1)


func _mount_scene() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _unmount_scene() -> void:
	_state.end_campaign()
	root.remove_child(_main)
	_main.queue_free()


func _bind() -> void:
	_colony = _state.faction_controllers[0]
	_player = _state.player_controller
	_hud = _state.hud_controller
	_map = _hud._world_map
	_commands = _state.combat_command_system


func _leader() -> CharacterBody3D:
	return _state.get_faction_leader(0)


func _verify_gates(field: Vector3) -> void:
	var archer: int = GameData.WarriorClass.ARCHER
	_check(not Farming.can_bond_warrior("TERATORN", 12, archer, 2, 0) and Farming.can_bond_warrior("TERATORN", 13, archer, 2, 0),
		"Scout bonds open at Level 13")
	var bird: CharacterBody3D = _state.world_node._spawn_animal("TERATORN", field + Vector3(2.5, 0, 0))
	await physics_frame
	_state.factions[0]["resources"]["food"] = 500.0
	_check(bird._nests_in_wild and not bird.attempt_tame(_leader()) and bird.owner_faction < 0, "A nesting teratorn needs a Sky Roost")
	var roost: Node3D = _colony.spawn_building("SKY_ROOST", _state.ground_for_overhaul(field + Vector3(26, 0, 0)), 0.0, true)
	_colony.spawn_building("BARRACKS", _state.ground_for_overhaul(field + Vector3(-30, 0, 0)), 0.0, true)
	for i in range(80):
		bird._tame_cooldown = 0.0
		if bird.attempt_tame(_leader()):
			break
	_check(bird.owner_faction == 0 and bird._pen == roost, "The nesting bird is tamed for the Roost")
	bird.training_feeds = Farming.MOUNT_TRAINING
	_teleport_animal(bird, roost.global_position + Vector3(0, 0, 5))
	var second := _perched("TERATORN", roost, Vector3(5, 0, 0))
	var third := _perched("TERATORN", roost, Vector3(-5, 0, 0))
	var rows: Array = [[GameData.WarriorClass.SPEARMAN, 3, false, "A Spearman cannot bond a scout bird"],
		[GameData.WarriorClass.ARCHER, 1, false, "A Rank I Archer cannot bond a scout bird"],
		[GameData.WarriorClass.ARCHER, 2, true, "A Rank II Archer bonds a scout bird"],
		[GameData.WarriorClass.JAVELINEER, 2, true, "A Rank II Javelineer bonds a scout bird"],
		[GameData.WarriorClass.ARCHER, 3, false, "A third bond is refused"]]
	var birds: Array = [bird, bird, bird, second, third]
	var bonded: Array[CharacterBody3D] = []
	for i in range(rows.size()):
		var row: Array = rows[i]
		var rider := _warrior(int(row[0]), int(row[1]), field + Vector3(-4 + i * 2, 0, 5))
		rider.set_physics_process(false)
		_check(_state.assign_player_rider(birds[i], rider) == row[2], str(row[3]))
		if row[2]:
			bonded.append(rider)
		else:
			rider.queue_free()
	_check(bonded[0].bonded_mount_id == bird.livestock_id and bird._bonded_rider == bonded[0], "The scout bond is reciprocal")
	_check(_commands._command_class(bonded[0]) == archer, "A scout on foot stays in the Archers squad")
	_check(not bird.can_mount(0) and third.can_mount(0), "The chieftain rides only a bird without a scout")
	_teleport(_leader(), third.global_position + Vector3(0, 0, 1))
	_player._mount_livestock(third, true)
	_check(_player._mounted_animal == third and _records.bond_count(_state, 0, "TERATORN") == 2, "The chieftain's bird stays outside the two scout bonds")
	_player.dismount_from(third)
	# A travelling record still holds its scout place.
	var away := bonded[1]
	var snapshot: Dictionary = away.serialize()
	_records.stow(_state, away, snapshot)
	_state.units_container.remove_child(away)
	away.queue_free()
	_state.travelling_groups.groups[9001] = {"finished": false, "members": [snapshot], "live_ids": [], "home_fid": 0}
	_check(snapshot["mount"]["livestock_id"] == second.livestock_id and not snapshot["mount"].has("pos"), "A travelling rider keeps the bird in its record")
	_check(_records.bond_count(_state, 0, "TERATORN") == 2 and not _riding.can_offer_bond(third), "The two-scout cap counts recorded riders")
	_state.travelling_groups.groups.erase(9001)
	_check(_records.bond_count(_state, 0, "TERATORN") == 1 and _riding.can_offer_bond(third), "A lost record frees its scout place")
	_discard(bonded[0])
	third.queue_free()
	await physics_frame


func _verify_drill(field: Vector3) -> void:
	var roost := _roost()
	var bird := _perched("TERATORN", roost, Vector3(0, 0, 5))
	var rider := _warrior(GameData.WarriorClass.ARCHER, 2, roost.global_position + Vector3(0, 0, 8))
	_check(_state.assign_player_rider(bird, rider), "Bond a scout for Roost drill")
	rider.squad_order = GameData.SquadOrder.FOLLOW
	rider._process_player_warrior(1.0, null)
	_check(rider.riding_drill == 0.0 and bird._drill_handler == null, "Follow keeps control of the warrior")
	rider.squad_order = GameData.SquadOrder.GUARD_BASE
	var perks: Dictionary = _state.factions[0]["perks"]
	_state.factions[0]["perks"] = {"CALL_OF_THE_HEARTH": 1, "BARRACKS_DRILLMASTERS": 3}
	for i in range(900):
		await physics_frame
		if rider.riding_drill > 0.5:
			break
	_check(rider.riding_drill > 0.5 and not rider._mounted and _flat(rider.global_position - roost.global_position) <= Farming.ROOST_RADIUS + 4.0,
		"Guard Base drills beside the bird at the Roost")
	var before: float = rider.riding_drill
	load("res://scripts/entities/unit_ai_routines.gd").run_riding_duties(rider, 1.0)
	_check(is_equal_approx(rider.riding_drill - before, 1.0), "Roost drill takes 600 seconds without help from Drillmasters")
	_state.factions[0]["perks"] = perks
	_hud_colony()
	await process_frame
	_check("Roost drill" in _mount_text(bird), "Fields & Herds shows Roost drill")
	_check(_commands.issue_scout(field).contains("Roost drill"), "A Scout order names the missing drill")
	rider.riding_drill = Farming.RIDING_DRILL_TIME
	for i in range(30):
		await physics_frame
	_check("Ready to scout" in _mount_text(bird) and bird._drill_handler == null and not rider._mounted, "A drilled scout waits on foot")
	_key(KEY_C)
	_discard(rider)
	await physics_frame


func _verify_order(field: Vector3) -> void:
	_check(_commands.issue_scout(field) == "No warrior is bonded to a scout bird.", "A Scout order needs a bonded scout")
	var near := _scout(field + Vector3(6, 0, 6))
	var far := _scout(field + Vector3(-10, 0, 6))
	for rider: CharacterBody3D in [near, far]:
		rider.set_physics_process(false)
		_riding.dismount(rider, rider._bonded_mount)
		rider._bonded_mount.set_physics_process(false)
	var target: Vector3 = _state.ground_for_overhaul(field + Vector3(300, 0, 0))
	# Refusals.
	var bird: CharacterBody3D = near._bonded_mount
	far.is_wounded = true
	bird.hp = bird.max_hp * 0.4
	_check(_commands.issue_scout(target).contains("too hurt"), "A bird under half HP is refused")
	bird.hp = bird.max_hp
	bird.missed_rations = Farming.MISSED_RATION_LIMIT
	_check(_commands.issue_scout(target).contains("feeding"), "A bird that missed its rations is refused")
	bird.missed_rations = 0
	far.is_wounded = false
	_check(not _commands.issue_scout(Vector3(99999, 0, 0)).is_empty(), "A point outside the valley is refused")
	_state.is_paused = true
	_check(not _commands.issue_scout(target).is_empty(), "Pause refuses a Scout order")
	_state.is_paused = false
	_check(near.scout_task.is_empty() and far.scout_task.is_empty(), "Refused orders send nobody")
	# The World Map.
	_key(KEY_M)
	await _wait_for_map()
	_key(KEY_R)
	_key(KEY_F)
	_check(_map._scout_button.button_pressed and not _map._rally_button.button_pressed, "F arms Scout and disarms Rally")
	_key(KEY_F)
	_check(not _map._scout_button.button_pressed, "F disarms Scout")
	_click(_map._scout_button.get_global_rect().get_center())
	_check(_map._scout_button.button_pressed and _inside_screen(_map._scout_button), "The Scout button arms the click")
	_click(_map._rally_button.get_global_rect().get_center())
	_check(_map._rally_button.button_pressed and not _map._scout_button.button_pressed, "Rally disarms Scout")
	_key(KEY_R)
	_key(KEY_F)
	var waypoint: Variant = _map.waypoint
	bird.hp = bird.max_hp * 0.4
	far.is_wounded = true
	_click_map(target)
	_check(_map.visible and _map._controls.modulate == _map.Look.OCHRE_RED and "too hurt" in _map._controls.text and _map.waypoint == waypoint,
		"The World Map names the reason and stays open")
	bird.hp = bird.max_hp
	far.is_wounded = false
	_click_map(target)
	_check(not _map.visible and near.scout_task.get("phase") == OUTBOUND and far.scout_task.is_empty(), "The click sends the nearest free scout")
	_check(_flat(near.scout_task["target"] - target) < 12.0 and is_equal_approx(near.scout_task["lap"], Farming.SCOUT_LAP_TIME), "The order keeps the clicked point")
	_check(_commands._command_class(near) == -1 and _commands._command_class(far) == GameData.WarriorClass.ARCHER, "A scout under orders leaves the squads")
	_check(_commands.issue_scout(target).is_empty() and far.scout_task.get("phase") == OUTBOUND, "A second order takes the other scout")
	near.scout_task["lap"] = 3.0
	var closer: Vector3 = _state.ground_for_overhaul(near.global_position + Vector3(120, 0, 0))
	_check(_commands.issue_scout(closer).is_empty() and _flat(near.scout_task["target"] - closer) < 1.0 and is_equal_approx(near.scout_task["lap"], Farming.SCOUT_LAP_TIME),
		"A new order replaces the current one")
	# A lake or cliff is a valid scout target.
	var lake := Vector3(2480, 0, 80)
	_check(_commands.issue_scout(lake).is_empty(), "Scouts ignore ground walkability")
	# The Trial.
	_state.factions[0]["level"] = 13
	var arena: Node3D = _colony.spawn_building("GRAND_ARENA", _state.ground_for_overhaul(field + Vector3(0, 0, -40)), 0.0, true)
	_teleport(_leader(), arena.global_position + Vector3(0, 0, 6))
	if _check(_state.start_arena_bout("CHIEFTAIN", 1, []), "Start a Chieftain's Trial"):
		_check(_commands.issue_scout(target).contains("Trial"), "A Trial refuses a Scout order")
		_key(KEY_M)
		await _wait_for_map()
		_key(KEY_F)
		_check(not _map._scout_button.button_pressed and _map._scout_button.disabled, "A Trial disables Scout on the World Map")
		_key(KEY_M)
		_state.forfeit_arena_bout()
		for i in range(20):
			await physics_frame
	_discard(near)
	_discard(far)
	_teleport(_leader(), field)
	_state.buildings_container.remove_child(arena)
	arena.queue_free()
	await physics_frame


func _verify_course(field: Vector3) -> void:
	var scout := _scout(field + Vector3(4, 0, 4))
	var bird: CharacterBody3D = scout._bonded_mount
	var id: int = scout.unit_id
	var start: Vector3 = scout.global_position
	var target := _inland(field, 420.0)
	_check(_commands.issue_scout(target).is_empty(), "Send a scout 420 m")
	var line := _flat3(target - start).normalized()
	var took_off := false
	var strayed := 0.0
	var highest := 0.0
	var travel: Array[float] = []
	var lap: Array[float] = []
	var ring: Array[float] = []
	var lap_time := 0.0
	var turned := 0.0
	var bearing := INF
	var landed_home := false
	var phases: Array[String] = []
	for i in range(9000):
		await _tick(scout)
		var phase: String = scout.scout_task.get("phase", "")
		if phases.is_empty() or phases[-1] != phase:
			phases.append(phase)
		took_off = took_off or scout.airborne
		if phase.is_empty():
			landed_home = true
			break
		if not scout.airborne:
			continue
		var high: float = _flight.height(scout.global_position)
		highest = maxf(highest, high)
		var offset := _flat3(scout.global_position - start)
		if phase == OUTBOUND:
			strayed = maxf(strayed, (offset - line * offset.dot(line)).length())
			if offset.length() > 220.0 and offset.length() < 300.0:
				travel.append(high)
		elif phase == CIRCLING:
			lap_time += STEP
			lap.append(high)
			var arm := _flat3(scout.global_position - target)
			ring.append(arm.length())
			var now := atan2(arm.z, arm.x)
			if bearing != INF:
				turned += absf(wrapf(now - bearing, -PI, PI))
			bearing = now
	travel.sort()
	lap.sort()
	ring.sort()
	print("SCOUT COURSE strayed %.1f m, travel %.1f-%.1f, highest %.1f, lap %.1f s, %.1f-%.1f m high, radius %.1f-%.1f, turned %.0f deg, phases %s" % [
		strayed, travel[0] if not travel.is_empty() else -1.0, travel[-1] if not travel.is_empty() else -1.0, highest, lap_time,
		lap[0] if not lap.is_empty() else -1.0, lap[-1] if not lap.is_empty() else -1.0,
		ring[0] if not ring.is_empty() else -1.0, ring[-1] if not ring.is_empty() else -1.0, rad_to_deg(turned), phases])
	_check(took_off and strayed < 6.0, "The scout flies a straight line (%.1f m off)" % strayed)
	_check(not travel.is_empty() and absf(travel[travel.size() / 2] - 40.0) < 6.0, "It travels at about 40 m")
	_check(not lap.is_empty() and absf(lap[lap.size() / 2] - 14.0) < 2.0, "It circles at about 14 m")
	_check(absf(lap_time - 20.0) < 0.5 and turned > deg_to_rad(300.0), "It flies one 20 s lap")
	_check(not ring.is_empty() and absf(ring[ring.size() / 2] - 44.6) < 6.0, "The lap is about 44 m in radius")
	_check(phases.find(OUTBOUND) < phases.find(CIRCLING) and phases.find(CIRCLING) < phases.find(RETURNING), "It flies out, circles and returns")
	_check(landed_home and not scout._mounted and scout.unit_id == id and scout.bonded_mount_id == bird.livestock_id
		and _flat(bird.global_position - _roost().global_position) <= Farming.ROOST_RADIUS + 0.5, "It lands at the Roost and dismounts")
	_check(_state.map_exploration != null and _state.map_exploration.is_explored(target), "The flight explores its target")
	_discard(scout)
	await physics_frame


func _verify_rest(field: Vector3) -> void:
	var scout := _scout(field + Vector3(4, 0, 4))
	var bird: CharacterBody3D = scout._bonded_mount
	var target := _inland(field, 700.0)
	await _settle()
	_check(_commands.issue_scout(target).is_empty(), "Send a scout 700 m")
	_aloft(bird, field.lerp(target, 0.35), 40.0, scout)
	bird.flight_stamina = 0.25
	var low := 1.0
	for i in range(2400):
		await _tick(scout)
		low = minf(low, bird.flight_stamina)
		if not scout.airborne:
			break
	_check(not scout.airborne and scout._mounted and scout.scout_task.get("phase") == RESTING, "A tired scout lands to rest in the saddle")
	_check(low > 0.0 and not bird.flight.forced(), "It lands before its stamina runs out (%.2f left)" % low)
	_check(_flight.ground_problem(bird.global_position, _flight.body_radius(bird)).is_empty(), "It rests on valid ground")
	var before: float = bird.flight_stamina
	for i in range(60):
		await physics_frame
	var gained: float = bird.flight_stamina - before
	_check(gained > 0.005 and not scout.airborne, "Stamina returns on the ground (+%.3f)" % gained)
	_check(_commands.issue_scout(target).is_empty() and scout.scout_task["target"] is Vector3 and float(scout.scout_task["lap"]) == 20.0, "A resting scout takes a new order")
	for i in range(90):
		await physics_frame
	_check(not scout.airborne and scout.scout_task["phase"] == RESTING, "A resting bird finishes its rest first")
	scout.scout_task["phase"] = RESTING
	bird.flight_stamina = 0.995
	for i in range(400):
		await physics_frame
		if scout.airborne:
			break
	_check(scout.airborne and scout.scout_task["phase"] == OUTBOUND, "A rested scout flies on")
	# Downed on the ground, the task ends.
	_discard(scout)
	await physics_frame


func _verify_hurt_bird(field: Vector3) -> void:
	var scout := _scout(field + Vector3(4, 0, 4))
	var bird: CharacterBody3D = scout._bonded_mount
	var target := _inland(field, 420.0)
	_commands.issue_scout(target)
	_aloft(bird, field.lerp(target, 0.4), 40.0, scout)
	await _tick(scout)
	_check(scout.scout_task["phase"] == OUTBOUND, "A healthy bird keeps flying out")
	bird.hp = bird.max_hp * 0.49
	await _tick(scout)
	_check(scout.scout_task["phase"] == RETURNING and float(scout.scout_task["lap"]) == 0.0, "A bird under half HP turns for home")
	for i in range(2400):
		await _tick(scout)
		if scout.scout_task.is_empty():
			break
	_check(scout.scout_task.is_empty() and not scout._mounted, "The hurt bird returns to its Roost")
	# A forced landing.
	bird.hp = bird.max_hp
	_commands.issue_scout(target)
	_riding.mount(scout, bird)
	_aloft(bird, field + Vector3(120, 0, 0), 30.0, scout)
	bird.hp = bird.max_hp * 0.1
	for i in range(1500):
		await _tick(scout)
		if not scout.airborne:
			break
	_check(not scout.airborne and not scout.is_dead and bird.hp > 0.0 and scout.bonded_mount_id == bird.livestock_id, "A badly hurt bird lands with its scout")
	_check(scout._mounted and float(scout.scout_task.get("lap", -1.0)) == 0.0, "The grounded scout walks the bird home")
	_discard(scout)
	# A scout downed in the air stops scouting.
	scout = _scout(field + Vector3(4, 0, 4))
	bird = scout._bonded_mount
	_commands.issue_scout(target)
	_aloft(bird, field + Vector3(100, 0, 0), 30.0, scout)
	scout.is_wounded = true

	for i in range(1800):
		await _tick(scout)
		if not scout.airborne:
			break
	_check(scout.scout_task.is_empty(), "A wounded scout gives up the order")
	_discard(scout)
	await physics_frame


func _verify_healing(field: Vector3) -> void:
	var roost := _roost()
	var bird := _perched("TERATORN", roost, Vector3(0, 0, 5))
	bird.set_physics_process(false)
	var husbandry: Script = load("res://scripts/entities/wildlife_husbandry.gd")
	bird.hp = bird.max_hp * 0.2
	husbandry.heal_at_home(bird, GameData.DAY_LENGTH_SECONDS * 0.25)
	_check(is_equal_approx(bird.hp, bird.max_hp * 0.45), "A flyer regains a quarter of its HP in a quarter of a day at the Roost")
	husbandry.heal_at_home(bird, GameData.DAY_LENGTH_SECONDS)
	_check(is_equal_approx(bird.hp, bird.max_hp), "A full day heals a mount completely")
	bird.hp = bird.max_hp * 0.2
	_teleport_animal(bird, field + Vector3(-30, 0, 20))
	husbandry.heal_at_home(bird, 100.0)
	_check(is_equal_approx(bird.hp, bird.max_hp * 0.2), "A mount away from home does not heal")
	_teleport_animal(bird, roost.global_position + Vector3(0, 0, 5))
	bird.rider_unit_id = _leader().unit_id
	husbandry.heal_at_home(bird, 100.0)
	bird.rider_unit_id = 0
	_check(is_equal_approx(bird.hp, bird.max_hp * 0.2), "A ridden mount does not heal")
	bird.queue_free()
	var pen: Node3D = _colony.spawn_building("ANIMAL_PEN", _state.ground_for_overhaul(field + Vector3(-30, 0, 26)), 0.0, true)
	var deer: CharacterBody3D = _state.world_node._spawn_animal("DEER", pen.global_position)
	deer.domesticate(0, pen.global_position)
	deer._pen = pen
	deer.hp = deer.max_hp * 0.5
	var before: float = deer.hp
	for i in range(120):
		await physics_frame
	_check(deer.hp > before and deer.hp < deer.max_hp * 0.55, "A penned mount heals through its live tick")
	deer.queue_free()
	_state.buildings_container.remove_child(pen)
	pen.queue_free()
	await physics_frame


func _verify_distant_colony(field: Vector3) -> void:
	var sim: RefCounted = _state.colony_simulation
	sim.step_hysteresis(_state)
	if not _check(sim.is_simplified(1), "The rival colony is simplified"):
		return
	var camp: Vector3 = _state.factions[1]["camp_position"]
	var scout := _scout(field + Vector3(4, 0, 4))
	var bird: CharacterBody3D = scout._bonded_mount
	scout.set_physics_process(false)
	_commands.issue_scout(camp)
	_aloft(bird, camp + Vector3(44, 0, 0), 14.0, scout)
	sim.step_hysteresis(_state)
	_state.travelling_groups.step(_state, 0.0)
	_check(sim.is_simplified(1) and not sim.is_releasing(1), "An airborne scout materialises no colony")
	for i in range(40):
		await physics_frame
	_check(sim.is_simplified(1), "The colony stays simplified while the scout circles")
	# Recorded shooters.
	for m: RefCounted in sim.get_members(1):
		if int(m.role) == GameData.Role.WARRIOR and not m.is_leader:
			m.role = GameData.Role.FORAGER
	for b: Dictionary in sim.get_buildings(1):
		if b["building_type"] == "WATCHTOWER":
			b["is_constructed"] = false
	var above: Vector3 = _state.ground_for_overhaul(camp) + Vector3.UP * 14.0
	_check(sim.scout_volley(_state, 1, above).is_empty(), "A colony without shooters fires nothing")
	var shooter: RefCounted = null
	for m: RefCounted in sim.get_members(1):
		if not m.is_leader and not m.is_child:
			shooter = m
			break
	var index: int = sim.get_members(1).find(shooter)
	shooter.role = GameData.Role.WARRIOR
	shooter.warrior_class = GameData.WarriorClass.ARCHER
	shooter.equipped_weapon_id = ""
	shooter.recalculate_stats(_state)
	var post: Vector3 = _state.ground_for_overhaul(sim.member_spot(camp, index))
	print("VOLLEY reach %.1f, damage %.1f" % [shooter.attack_range, shooter.ranged_attack_damage])
	_check(shooter.is_ranged_weapon and sim.scout_volley(_state, 1, post + Vector3.UP * 14.0).size() == 1, "A recorded Archer reaches a scout at 14 m")
	_check(sim.scout_volley(_state, 1, post + Vector3.UP * 40.0).is_empty(), "No recorded shot reaches a scout at 40 m")
	shooter.is_wounded = true
	_check(sim.scout_volley(_state, 1, post + Vector3.UP * 14.0).is_empty(), "A wounded Archer does not fire")
	shooter.is_wounded = false
	shooter.role = GameData.Role.FORAGER
	sim.get_buildings(1).append({"building_type": "WATCHTOWER", "is_constructed": true, "pos": post, "hp": 100.0, "max_hp": 300.0})
	_check(sim.scout_volley(_state, 1, post + Vector3.UP * 14.0).size() == 1 and sim.scout_volley(_state, 1, post + Vector3.UP * 40.0).is_empty(),
		"A recorded Watchtower reaches 14 m and not 40 m")
	sim.get_buildings(1)[-1]["pos"] = [post.x, post.y, post.z]
	_check(sim.scout_volley(_state, 1, post + Vector3.UP * 14.0).size() == 1, "Saved Watchtower positions fire too")
	# Volleys during the lap.
	for count: int in [0, 1]:
		var hits := 0
		_state.set_diplomatic_state(0, 1, GameData.DiplomaticState.AT_WAR if count == 1 else GameData.DiplomaticState.NEUTRAL)
		if count == 0 and _state.is_hostile(0, 1):
			continue
		sim.get_buildings(1)[-1]["pos"] = camp
		bird.max_hp = 9000.0
		bird.hp = 9000.0
		scout.max_hp = 9000.0
		scout.hp = 9000.0
		_aloft(bird, camp + Vector3(6, 0, 0), 14.0, scout)
		scout.scout_task["phase"] = CIRCLING
		scout.scout_task["lap"] = 20.0
		var taken := 0.0
		var last: float = bird.hp + scout.hp
		for i in range(600):
			_hold_at(bird, camp + Vector3(6, 0, 0), 14.0, scout)
			_pilot.fly(scout, bird, STEP)
			var now: float = bird.hp + scout.hp
			if now < last - 0.1:
				hits += 1
				taken += last - now
			last = now
			if scout.scout_task.get("phase") != CIRCLING:
				break
		if count == 0:
			_check(hits == 0, "A neutral colony holds its fire")
		else:
			_check(hits == 10 or hits == 9, "A hostile colony fires every 2 s of the lap (%d volleys, %.0f damage)" % [hits, taken])
	_check(sim.is_simplified(1), "The volleys leave the colony simplified")
	# Shot down over the camp.
	scout.set_physics_process(true)
	bird.max_hp = 120.0
	bird.hp = 10.0
	scout.hp = 9000.0
	_hold_at(bird, camp + Vector3(6, 0, 0), 14.0, scout)
	scout.scout_task = {"target": camp, "phase": CIRCLING, "lap": 20.0, "home": _roost().global_position}
	for i in range(600):
		_hold_at(bird, camp + Vector3(6, 0, 0), 14.0, scout)
		_pilot.fly(scout, bird, STEP)
		if bird.flight.forced() or bird.hp < 9.0:
			break
	sim.get_buildings(1).pop_back()
	_check(bird.flight.forced() and not bird.is_dead, "A volley can bring the bird down, and it does not die in the air")
	_discard(scout)
	_state.set_diplomatic_state(0, 1, GameData.DiplomaticState.NEUTRAL)
	await physics_frame


func _verify_rivals() -> void:
	var sim: RefCounted = _state.colony_simulation
	var groups: RefCounted = _state.travelling_groups
	_state.factions[2]["level"] = 13
	sim.finish_release(_state, 2) if sim.is_releasing(2) else null
	sim.release(_state, 2)
	sim.auto_hysteresis = false
	var camp: Vector3 = _state.factions[2]["camp_position"]
	var rival: Node = _state.faction_controllers[2]
	var roost: Node3D = rival.spawn_building("SKY_ROOST", _state.ground_for_overhaul(camp + Vector3(40, 0, 20)), 0.0, true)
	for i in range(3):
		var extra: CharacterBody3D = rival.spawn_colonist(_state.ground_for_overhaul(camp + Vector3(6 + i * 2, 0, 6)), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
		extra.set_role_and_class(GameData.Role.WARRIOR, GameData.WarriorClass.SPEARMAN)
	var scout: CharacterBody3D = rival.spawn_colonist(roost.global_position + Vector3(0, 0, 9), GameData.Lineage.CRAG_BORN, GameData.Gender.FEMALE, GameData.Role.WARRIOR)
	scout.set_role_and_class(GameData.Role.WARRIOR, GameData.WarriorClass.ARCHER)
	scout.ranged_rank = 2
	scout.riding_drill = Farming.RIDING_DRILL_TIME
	var bird: CharacterBody3D = _state.world_node._spawn_animal("TERATORN", roost.global_position + Vector3(0, 0, 5))
	bird.domesticate(2, roost.global_position)
	bird._pen = roost
	bird.training_feeds = Farming.MOUNT_TRAINING
	_riding.link(scout, bird)
	var uid: int = scout.unit_id
	var bird_id: int = bird.livestock_id
	var perch: Vector3 = roost.global_position
	# Abstract dispatch from a simplified colony.
	_check(sim.capture(_state, 2) and _member(sim, 2, uid).snapshot.get("mount", {}).get("livestock_id") == bird_id, "A simplified colony keeps the scout's bird in its record")
	_check(_animal(bird_id) == null and _records.bond_count(_state, 2, "TERATORN") == 1, "The recorded bird is not also live")
	_check(sim._launch_scout(_state, sim.colonies[2]), "The simplified colony sends a scout")
	var g := _air_group(groups, 2)
	if not _check(not g.is_empty() and g["state"] == "abstract" and int(g["members"][0]["unit_id"]) == uid, "It sends the bonded scout by air"):
		return
	_check(g["route"].size() == 2 and is_equal_approx(float(g["speed"]), 14.0) and _near(g["origin_pos"], perch, 1.0), "The air route is one straight line from the Roost at 14 m/s")
	_check((groups.build_ledger(_state)["dupes"] as Array).is_empty(), "The flying scout is counted once")
	# Point it somewhere known, then let it fly off camera.
	var far_target := _far_point(camp, 1500.0)
	_aim(g, far_target)
	groups.step(_state, 10.0)
	_check(is_equal_approx(float(g["progress_m"]), 140.0), "An off-camera scout covers 140 m in 10 s")
	var mount: Dictionary = g["members"][0]["mount"]
	_check(absf(float(mount["flight_stamina"]) - (1.0 - 10.0 / 240.0)) < 0.002, "It spends stamina at the scout rate")
	var elapsed := 10.0
	var rested := false
	var turned := false
	var flown_out := 0.0
	var limit := 60.0
	for i in range(20000):
		groups.step(_state, 0.25)
		elapsed += 0.25
		rested = rested or float(g["air_rest"]) > 0.0
		if g["leg"] == "back" and not turned:
			turned = true
			flown_out = elapsed
		if g["finished"] == true:
			break
	var distance: float = _flat(far_target - g["origin_pos"])
	var flying := distance * 2.0 / 14.0 + 20.0
	limit = flying + (1.0 if flying > 190.0 else 0.0) * 130.0
	print("AIR ROUTE %.0f m, out %.1f s, total %.1f s, rested %s" % [distance, flown_out, elapsed, rested])
	_check(absf(flown_out - distance / 14.0 - 20.0) < 1.0, "The off-camera scout flies out and circles for 20 s")
	_check(g["finished"] == true and elapsed >= flying - 1.0 and elapsed <= limit + 5.0 and rested == (flying > 192.0), "It rests when its stamina runs low and returns")
	var home := _member(sim, 2, uid)
	_check(home != null and home.snapshot.get("mount", {}).get("livestock_id") == bird_id, "The returning scout brings the bird back to the colony")
	# A longer trip needs a rest.
	home.snapshot["mount"]["flight_stamina"] = 0.3
	_check(sim._launch_scout(_state, sim.colonies[2]), "Send the scout again")
	g = _air_group(groups, 2)
	_aim(g, far_target)
	rested = false
	for i in range(240):
		groups.step(_state, 0.25)
		if float(g["air_rest"]) > 0.0:
			rested = true
			break
	_check(rested and float(g["progress_m"]) > 100.0, "A tired scout rests on the way")
	var at_rest := float(g["progress_m"])
	groups.step(_state, 20.0)
	_check(is_equal_approx(float(g["progress_m"]), at_rest) and float(g["members"][0]["mount"]["flight_stamina"]) > 0.25, "It stays put while it rests")
	# Materialise near the chieftain, in the air and at rest.
	_teleport(_leader(), groups.position_of(g) + Vector3(60, 0, 0))
	await _settle()
	groups.step(_state, 0.0)
	var live: CharacterBody3D = groups._unit(_state, uid)
	_check(g["state"] == "live" and live != null and live._mounted and not live.airborne and live.scout_task.get("phase") == RESTING, "A resting scout appears on the ground beside its bird")
	_check(_animal(bird_id) != null and _records.bond_count(_state, 2, "TERATORN") == 1, "The bird is live again")
	live._bonded_mount.flight_stamina = 0.8
	_teleport(_leader(), camp.lerp(_state.factions[0]["camp_position"], 0.9))
	groups.step(_state, 0.0)
	_check(g["state"] == "abstract" and float(g["air_rest"]) > 1.0 and g["members"][0].has("mount") and _animal(bird_id) == null, "Leaving it behind records the pair at rest")
	g["air_rest"] = 0.0
	g["members"][0]["mount"]["flight_stamina"] = 0.9
	g["progress_m"] = 100.0
	_teleport(_leader(), groups.position_of(g) + Vector3(60, 0, 0))
	await _settle()
	groups.step(_state, 0.0)
	live = groups._unit(_state, uid)
	_check(g["state"] == "live" and live.airborne and live.scout_task.get("phase") == OUTBOUND and absf(_flight.height(live.global_position) - 40.0) < 3.0, "A flying scout appears in the air")
	var along := float(g["progress_m"])
	for i in range(90):
		await _tick(live)
	groups.step(_state, 0.0)
	_check(float(g["progress_m"]) > along + 20.0, "The live flight moves the group along its line (%.0f m)" % (float(g["progress_m"]) - along))
	# A lost bird.
	var held := _state.save_game(PROBE) as bool
	_check(held, "Save with a rival scout in the air")
	var bird_live: CharacterBody3D = live._bonded_mount
	live.scout_task["lap"] = 0.0
	groups.step(_state, 0.0)
	_check(g["leg"] == "back" and _near(_route_start(g), live.global_position, 3.0), "A finished lap turns the group for home")
	bird_live.flight.settle(bird_live, live, _state.ground_for_overhaul(live.global_position))
	bird_live._die(null, -1)
	await physics_frame
	groups.step(_state, 0.0)
	_check(g["air_route"] == false and live.scout_task.is_empty() and live.bonded_mount_id == 0, "A scout who loses the bird walks home")
	groups.step(_state, 0.25)
	_check(g["finished"] != true and groups._unit(_state, uid) != null, "The walk home stays a travelling group")
	groups._disband(_state, g)
	# Live dispatch.
	_teleport(_leader(), camp + Vector3(70, 0, 0))
	sim.release(_state, 2)
	await _settle()
	_state.spatial_index.rebuild_from_world(_state.world_node)
	scout = _unit_by_id(uid)
	if not _check(scout != null, "The scout is live at the camp"):
		return
	for b in _state.get_faction_buildings(2, "SKY_ROOST", true):
		roost = b
	bird = _state.world_node._spawn_animal("TERATORN", roost.global_position + Vector3(0, 0, 5))
	bird.domesticate(2, roost.global_position)
	bird._pen = roost
	bird.training_feeds = Farming.MOUNT_TRAINING
	_riding.link(scout, bird)
	scout.riding_drill = Farming.RIDING_DRILL_TIME
	_teleport(scout, bird.global_position + Vector3(1.5, 0, 0))
	var warriors: Array = _state.get_faction_units(2, true).filter(func(u: Node) -> bool: return u.role == GameData.Role.WARRIOR and not u.is_leader)
	_check(rival._try_dispatch_rival_scout(warriors, camp), "A live rival colony sends a scout")
	g = _air_group(groups, 2)
	_check(not g.is_empty() and g["state"] == "live" and g["live_ids"] == [uid] and scout.scout_task.get("phase") == OUTBOUND, "It sends the bonded scout through the same order")
	for i in range(600):
		await physics_frame
		if scout.airborne:
			break
	_check(scout.airborne and scout.travel_group_id == int(g["id"]), "The rival scout takes off")
	sim.auto_hysteresis = true
	# A bird that is not ready leaves a foot scout to go.
	bird.flight.settle(bird, scout, _state.ground_for_overhaul(scout.global_position))
	groups._disband(_state, g)
	_check(scout.travel_group_id < 0 and scout.bonded_mount_id == bird.livestock_id, "A disbanded air group keeps the bond")
	scout.scout_task = {}
	bird.hp = bird.max_hp * 0.3
	_check(rival._try_dispatch_rival_scout(warriors, camp) and _air_group(groups, 2).is_empty(), "A hurt bird falls back to a foot scout")
	await physics_frame


func _verify_reload(field: Vector3) -> void:
	_teleport(_leader(), field)
	for other in _state.travelling_groups.groups.keys():
		_state.travelling_groups.groups.erase(other)
	await _settle()
	var target := _inland(field, 420.0)
	for phase: String in [OUTBOUND, CIRCLING, RESTING, RETURNING]:
		var scout := _scout(field + Vector3(4, 0, 4))
		var bird: CharacterBody3D = scout._bonded_mount
		scout.set_physics_process(false)
		_commands.issue_scout(target)
		if phase != RESTING:
			_aloft(bird, field.lerp(target, 0.4), 30.0, scout)
		scout.scout_task["phase"] = phase
		scout.scout_task["lap"] = {OUTBOUND: 20.0, CIRCLING: 7.5, RESTING: 4.0, RETURNING: 0.0}[phase]
		bird.flight_stamina = 0.6
		var uid: int = scout.unit_id
		var bid: int = bird.livestock_id
		_check(_state.save_game(PROBE) and _state.load_game(PROBE), "Warm reload while %s" % phase)
		for i in range(40):
			await process_frame
		_bind()
		_check_restored(uid, bid, phase, {OUTBOUND: 20.0, CIRCLING: 7.5, RESTING: 4.0, RETURNING: 0.0}[phase])
		_discard(_unit_by_id(uid))
		await physics_frame
	# Records: a travelling scout and a simplified colony.
	var sim: RefCounted = _state.colony_simulation
	var groups: RefCounted = _state.travelling_groups
	sim.step_hysteresis(_state)
	sim.finish_pending_releases(_state)
	sim.finish_capture(_state, 2) if sim.is_capturing(2) else null
	if not sim.is_simplified(2):
		sim.capture(_state, 2)
	var m: RefCounted = null
	for member: RefCounted in sim.get_members(2):
		if member.snapshot.has("mount"):
			m = member
	if _check(m != null, "The simplified rival colony records a bonded scout"):
		m.snapshot["mount"]["hp"] = 120.0
		var uid := int(m.unit_id)
		var bid := int(m.snapshot["bonded_mount_id"])
		_check(_state.save_game(PROBE) and _state.load_game(PROBE), "Reload with a recorded bird in a colony")
		for i in range(40):
			await process_frame
		_bind()
		sim = _state.colony_simulation
		groups = _state.travelling_groups
		m = _member(sim, 2, uid)
		_check(m != null and int(m.snapshot["mount"]["livestock_id"]) == bid and int(_state._next_livestock_id) > bid, "The colony record keeps its bird")
		_check(sim._launch_scout(_state, sim.colonies[2]), "Send it out")
		var g := _air_group(groups, 2)
		_aim(g, _far_point(_state.factions[2]["camp_position"], 1500.0))
		groups.step(_state, 12.0)
		var gid := int(g["id"])
		var along := float(g["progress_m"])
		var scout_mark := _scout(field + Vector3(4, 0, 4))
		scout_mark.set_physics_process(false)
		_commands.issue_scout(target)
		_aloft(scout_mark._bonded_mount, field.lerp(target, 0.4), 30.0, scout_mark)
		scout_mark.scout_task["phase"] = CIRCLING
		scout_mark.scout_task["lap"] = 9.0
		var mark_uid: int = scout_mark.unit_id
		var mark_bid: int = scout_mark._bonded_mount.livestock_id
		_check(_state.save_game(PROBE), "Save both scouts")
		_verify_rejections()
		_unmount_scene()
		for i in range(60):
			await process_frame
		_mount_scene()
		await process_frame
		_check(_state.load_game(PROBE), "Cold load of both scouts")
		await physics_frame
		_bind()
		groups = _state.travelling_groups
		g = groups.groups.get(gid, {})
		_check(not g.is_empty() and g.get("air_route") == true and g["state"] == "abstract" and absf(float(g["progress_m"]) - along) < 15.0
			and int(g["members"][0]["mount"]["livestock_id"]) == bid and g["route"].size() == 2, "The air route continues after a cold load")
		_check((groups.build_ledger(_state)["dupes"] as Array).is_empty(), "A cold load duplicates nobody")
		_check_restored(mark_uid, mark_bid, "circling after a cold load", 9.0)
		var resumed := _unit_by_id(mark_uid)
		resumed._bonded_mount.flight_stamina = 0.99
		for i in range(900):
			await physics_frame
			if resumed.airborne:
				break
		_check(resumed.airborne and resumed.scout_task["phase"] == OUTBOUND and absf(float(resumed.scout_task["lap"]) - 9.0) < 0.1, "A restored scout resumes the order after its rest")


func _check_restored(uid: int, bid: int, label: String, lap: float) -> void:
	var scout := _unit_by_id(uid)
	var animal := _animal(bid)
	if not _check(scout != null and animal != null, "Scout and bird restore while %s" % label):
		return
	_check(scout._mounted and not scout.airborne and animal.flight_state == "grounded" and scout._bonded_mount == animal, "The pair restore on the ground while %s" % label)
	_check(scout.scout_task.get("phase") == RESTING and absf(float(scout.scout_task.get("lap", -1.0)) - lap) < 0.1, "The order resumes from rest while %s" % label)
	_check(scout.scout_task["target"] is Vector3 and scout.scout_task["home"] is Vector3, "The order keeps its points while %s" % label)


## Broken scout data must not load.
func _verify_rejections() -> void:
	var saver: Script = load("res://scripts/core/campaign_save.gd")
	var text := FileAccess.get_file_as_string(PROBE)
	_check(not saver.unpack(JSON.parse_string(text)).is_empty(), "The saved campaign validates")
	var rows: Array = [
		["an unknown phase", func(s: Dictionary) -> void: _scout_row(s)["scout_task"]["phase"] = "lost"],
		["a lap over 20 s", func(s: Dictionary) -> void: _scout_row(s)["scout_task"]["lap"] = 21.0],
		["a missing target", func(s: Dictionary) -> void: _scout_row(s)["scout_task"].erase("target")],
		["an undrilled scout", func(s: Dictionary) -> void: _scout_row(s)["riding_drill"] = 10.0],
		["an air route without a bird", func(s: Dictionary) -> void:
			var member := _air_row(s)["members"][0] as Dictionary
			member.erase("mount")
			member["bonded_mount_id"] = 0],
		["an air route for a raid", func(s: Dictionary) -> void: _air_row(s)["kind"] = "raid"],
		["a recorded bird owned twice", func(s: Dictionary) -> void: _air_row(s)["members"][0]["mount"]["livestock_id"] = _scout_row(s)["bonded_mount_id"]],
		["a recorded bird with another rider", func(s: Dictionary) -> void: _air_row(s)["members"][0]["mount"]["bonded_rider_id"] = 1],
		["an air lap over 20 s", func(s: Dictionary) -> void: _air_row(s)["air_lap"] = 30.0]]
	for row: Array in rows:
		var broken: Dictionary = JSON.parse_string(text)
		(row[1] as Callable).call(broken)
		_check(saver.unpack(broken).is_empty(), "A save with %s is refused" % row[0])


func _scout_row(save: Dictionary) -> Dictionary:
	for unit: Dictionary in save["units"]:
		if unit.has("scout_task"):
			return unit
	return {}


func _air_row(save: Dictionary) -> Dictionary:
	for group: Dictionary in save["travelling_groups"]["groups"].values():
		if group.get("air_route") == true:
			return group
	return {}


# --- Helpers ---------------------------------------------------------------

## One autopilot tick in the air, or one physics frame on the ground.
func _tick(scout: CharacterBody3D) -> void:
	if not scout.airborne:
		await physics_frame
		return
	for i in range(1):
		_pilot.fly(scout, scout._bonded_mount, STEP) if _riding.available(scout) else null
	if scout.airborne and scout._mounted:
		scout._bonded_mount.sync_ridden_transform(scout, scout.velocity, STEP)
		_state.spatial_index.update_unit(scout)
	scout.set_physics_process(not scout.airborne or not _riding.available(scout))
	_ticks += 1
	if _ticks % 30 == 0 or not _riding.available(scout):
		await physics_frame


var _ticks := 0


func _settle() -> void:
	_state.world_node._ensure_terrain(_leader().global_position)
	for i in range(5):
		await physics_frame


func _roost() -> Node3D:
	return _state.get_faction_buildings(0, "SKY_ROOST", true)[0]


func _warrior(cls: int, rank: int, point: Vector3) -> CharacterBody3D:
	var rider: CharacterBody3D = _colony.spawn_colonist(_state.ground_for_overhaul(point), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	rider.set_role_and_class(GameData.Role.WARRIOR, cls)
	rider.ranged_rank = rank
	rider.melee_rank = rank
	return rider


## A drilled Archer in the saddle of a bird from the Roost.
func _scout(point: Vector3) -> CharacterBody3D:
	var rider := _warrior(GameData.WarriorClass.ARCHER, 2, point)
	var animal: CharacterBody3D = _state.world_node._spawn_animal("TERATORN", rider.global_position)
	animal.domesticate(0, _roost().global_position)
	animal.training_feeds = Farming.MOUNT_TRAINING
	animal._pen = _roost()
	_riding.link(rider, animal)
	rider.riding_drill = Farming.RIDING_DRILL_TIME
	_riding.mount(rider, animal)
	return rider


func _perched(species: String, roost: Node3D, offset: Vector3) -> CharacterBody3D:
	var animal: CharacterBody3D = _state.world_node._spawn_animal(species, _state.ground_for_overhaul(roost.global_position + offset))
	animal.domesticate(0, roost.global_position)
	animal._pen = roost
	animal.training_feeds = Farming.MOUNT_TRAINING
	return animal


func _discard(rider: Variant) -> void:
	if not is_instance_valid(rider):
		return
	var animal: Variant = rider._bonded_mount
	if is_instance_valid(animal):
		_riding.release(rider)
		animal.queue_free()
	rider.queue_free()


func _aloft(animal: CharacterBody3D, point: Vector3, high: float, rider: CharacterBody3D) -> void:
	if not rider.airborne:
		animal.flight.take_off(animal, rider)
	animal.flight.phase = CRUISE
	animal.flight.speed = Farming.FLIGHT_SPEED
	_hold_at(animal, point, high, rider)


func _hold_at(animal: CharacterBody3D, point: Vector3, high: float, rider: CharacterBody3D) -> void:
	rider.global_position = _state.ground_for_overhaul(point) + Vector3.UP * high
	animal.global_position = rider.global_position
	animal.velocity = Vector3.ZERO
	_state.spatial_index.update_unit(rider)
	_state.spatial_index.update_wildlife(animal)


func _member(sim: RefCounted, fid: int, uid: int) -> RefCounted:
	for m: RefCounted in sim.get_members(fid):
		if int(m.unit_id) == uid:
			return m
	return null


func _unit_by_id(uid: int) -> CharacterBody3D:
	for unit in _state.units_container.get_children():
		if unit.unit_id == uid and not unit.is_queued_for_deletion():
			return unit
	return null


func _animal(id: int) -> CharacterBody3D:
	for animal in _state.wildlife_container.get_children():
		if animal.livestock_id == id and not animal.is_queued_for_deletion():
			return animal
	return null


func _air_group(groups: RefCounted, fid: int) -> Dictionary:
	for g: Dictionary in groups.groups.values():
		if g.get("air_route") == true and g["finished"] != true and int(g["home_fid"]) == fid:
			return g
	return {}


func _aim(g: Dictionary, target: Vector3) -> void:
	var origin: Vector3 = g["origin_pos"]
	g["target_pos"] = target
	g["route"] = [[origin.x, origin.z], [target.x, target.z]]
	g["route_len"] = _flat(target - origin)
	g["progress_m"] = 0.0


func _route_start(g: Dictionary) -> Vector3:
	return Vector3(g["route"][0][0], 0.0, g["route"][0][1])


## A point this far from a camp and beyond detail range of every player unit along the way.
func _far_point(camp: Vector3, distance: float) -> Vector3:
	var best := Vector3.ZERO
	var best_score := -INF
	var limit: float = _state.valley_layout.unit_half_extent - 50.0
	for turn in range(24):
		var point: Vector3 = camp + Vector3.RIGHT.rotated(Vector3.UP, TAU * turn / 24.0) * distance
		if absf(point.x) > limit or absf(point.z) > limit:
			continue
		var score := INF
		for i in range(11):
			var at := camp.lerp(point, i / 10.0)
			for unit: Node3D in _state.get_faction_units(0, true):
				score = minf(score, _flat(unit.global_position - at))
		if score > best_score:
			best_score = score
			best = point
	return _state.ground_for_overhaul(best)


## A dry point inside the valley at a distance from the field, away from every rival camp.
func _inland(field: Vector3, distance: float) -> Vector3:
	var best := Vector3.INF
	var best_gap := -INF
	for turn in range(32):
		var point: Vector3 = _state.ground_for_overhaul(field + Vector3.RIGHT.rotated(Vector3.UP, TAU * turn / 32.0) * distance)
		if (_state.get_overhaul_navigation().contact_flags(point) & (4 | 8 | 16 | 32)) != 0:
			continue
		var gap := INF
		for fid in [1, 2, 3, 4]:
			gap = minf(gap, _flat(point - _state.factions[fid]["camp_position"]))
		if gap > best_gap:
			best_gap = gap
			best = point
	return best


func _near(a: Vector3, b: Vector3, reach: float) -> bool:
	return _flat(a - b) <= reach


func _hud_colony() -> void:
	_key(KEY_C)
	var drawer: Control = _hud._drawer_views["COLONY"]
	drawer.select_section("Fields & Herds")


func _mount_text(animal: Node) -> String:
	var found := ""
	var stack: Array = [_hud._drawer_views["COLONY"]]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children())
		if node is Label and (node as Label).text.begins_with(animal.animal_name):
			found += (node as Label).text + "\n"
	return found


func _inside_screen(control: Control) -> bool:
	return root.get_visible_rect().encloses(control.get_global_rect())


func _wait_for_map() -> void:
	for i in range(20):
		await process_frame
		if _map.visible:
			break
	for i in range(3):
		await process_frame


func _click_map(point: Vector3) -> void:
	_click(_map._map_area.get_global_rect().position + _map.world_to_map(point))


func _click(point: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		root.push_input(event, true)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)


func _teleport(unit: Node3D, point: Vector3) -> void:
	unit.global_position = _state.ground_for_overhaul(point)
	unit.velocity = Vector3.ZERO
	_state.spatial_index.update_unit(unit)


func _teleport_animal(animal: Node3D, point: Vector3) -> void:
	animal.global_position = _state.ground_for_overhaul(point)
	animal.velocity = Vector3.ZERO
	_state.spatial_index.update_wildlife(animal)


func _flat(offset: Vector3) -> float:
	return Vector2(offset.x, offset.z).length()


func _flat3(offset: Vector3) -> Vector3:
	return Vector3(offset.x, 0.0, offset.z)


func _open_field(origin: Vector3) -> Vector3:
	var nav: RefCounted = _state.get_overhaul_navigation()
	for ring in range(2, 24):
		for step in range(16):
			var at := origin + Vector3.RIGHT.rotated(Vector3.UP, TAU * step / 16.0) * 14.0 * ring
			var center: Vector3 = _state.ground_for_overhaul(at)
			if not _flight.ground_problem(center, 4.0).is_empty():
				continue
			var clear := true
			for i in range(16):
				var rim: Vector3 = _state.ground_for_overhaul(center + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16.0) * 36.0)
				if absf(rim.y - center.y) > 6.0 or not nav.can_traverse(center, rim):
					clear = false
					break
			if clear and _state.spatial_index.query_buildings_in_radius(center, 40.0).is_empty():
				return center
	return Vector3.INF


func _check(condition: bool, message: String) -> bool:
	_checks += 1
	if condition:
		print("PASS ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)
	return condition
