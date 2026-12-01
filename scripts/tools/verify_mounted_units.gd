extends SceneTree
## O11 live cavalry and husbandry through the Colony drawer, squad AI, midnight and v5.

const Farming = preload("res://scripts/core/farming_rules.gd")
const Upkeep = preload("res://scripts/core/colony_upkeep.gd")
const Save = preload("res://scripts/core/campaign_save.gd")
const MountedSteering = preload("res://scripts/entities/mounted_steering.gd")
const Gate = preload("res://scripts/core/standing_stone_gate.gd")
const PROBE := "user://riding-drill-v5.json"

## Loaded at run time, because it compiles against the GameState autoload.
var _riding: Script
var _state: Node
var _main: Node
var _colony: Node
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
	_riding = load("res://scripts/entities/ground_riding.gd")
	var ui_scale := 1.1 if "--large-ui" in OS.get_cmdline_user_args() else 0.9
	root.get_node("Preferences").set_value("ui_scale", ui_scale)
	_mount_scene()
	await process_frame
	_state.start_new_campaign("Enoch", "Riders", GameData.Lineage.CRAG_BORN)
	_colony = _state.faction_controllers[0]
	_state.factions[0]["level"] = 12
	await physics_frame
	_verify_midnight()
	await _verify_bond_and_drill()
	_unmount_scene()
	await process_frame
	DirAccess.remove_absolute(PROBE)
	if _failures == 0:
		print("MOUNTED UNITS VERIFICATION PASSED (%d checks)" % _checks)
	quit(0 if _failures == 0 else 1)


func _mount_scene() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _unmount_scene() -> void:
	_state.end_campaign()
	root.remove_child(_main)
	_main.queue_free()


func _livestock(species: String, pen: Node, offset: Vector3) -> Node3D:
	var animal: Node3D = _state.world_node._spawn_animal(species, pen.global_position + offset)
	animal.domesticate(0, pen.global_position)
	animal.training_feeds = Farming.MOUNT_TRAINING
	return animal


func _warrior(cls: int, rank: int, point: Vector3) -> CharacterBody3D:
	var unit: CharacterBody3D = _colony.spawn_colonist(point, GameData.Lineage.CRAG_BORN,
		GameData.Gender.MALE, GameData.Role.WARRIOR)
	unit.set_role_and_class(GameData.Role.WARRIOR, cls)
	unit.melee_rank = rank if cls == GameData.WarriorClass.SPEARMAN else 0
	unit.ranged_rank = rank if cls == GameData.WarriorClass.JAVELINEER else 0
	unit.equip_loadout("STONE_SPEAR" if cls == GameData.WarriorClass.SPEARMAN else "BARBED_JAVELIN")
	return unit


func _food(amount: float) -> void:
	_state.factions[0]["resources"]["food"] = amount


func _stock() -> float:
	return float(_state.factions[0]["resources"]["food"])


func _verify_midnight() -> void:
	var pen: Node3D = _colony.spawn_building("ANIMAL_PEN", Vector3(97, 0, 73), 0.0, true)
	var elder := _livestock("DEER", pen, Vector3(1.0, 0, 0))
	var boar := _livestock("BOAR", pen, Vector3(-1.4, 0, 0))
	var younger := _livestock("DEER", pen, Vector3(0, 0, 1.8))
	var people: float = _state.get_daily_food_cost(0) - 7.0
	_check(is_equal_approx(Upkeep.mount_food_required(Upkeep.trained_mounts(_state, 0)), 7.0),
		"Daily Food includes two Deer and one Boar")
	_food(people + 3.0)
	_state._on_new_day()
	_check(elder.missed_rations == 0 and boar.missed_rations == 1 and younger.missed_rations == 1 and is_equal_approx(_stock(), 1.0),
		"Scarce Food goes to the oldest mount after people are fed")
	_food(people + 4.0)
	_state._on_new_day()
	_check(elder.missed_rations == 0 and boar.missed_rations == 2 and younger.missed_rations == 0 and is_zero_approx(_stock()),
		"An unaffordable Boar ration is skipped and the next Deer is fed")
	_check(not boar.can_mount(0) and boar.is_trained_mount(0), "Two missed rations stop riding and retain the Boar's training")
	_food(people + 7.0)
	_state._on_new_day()
	_check(not boar.can_mount(0), "Paying midnight Food still leaves the refused Boar in need of a pen feeding")
	_food(Farming.FEED_COST)
	pen._feed_and_breed()
	_check(boar.can_mount(0) and boar.missed_rations == 0 and _stock() == 0.0, "One pen feeding restores the trained Boar")
	_food(Farming.FEED_COST)
	pen._feed_and_breed()
	_check(_stock() == Farming.FEED_COST and pen.get_herd().size() == 3,
		"Healthy trained adults are exempt from routine pen feeding")
	_food(Farming.BREED_COST + 2.0 * Farming.FEED_COST)
	pen._feed_and_breed()
	_check(_stock() == 0.0 and pen.get_herd().size() == 4, "A breeding pair pays for both feeds and the birth")


func _verify_bond_and_drill() -> void:
	var pen: Node3D = _colony.spawn_building("ANIMAL_PEN", Vector3(107, 0, 104), 0.0, true)
	var barracks: Node3D = _colony.spawn_building("BARRACKS", Vector3(123, 0, 104), 0.0, true)
	var animal := _livestock("TRICERATOPS", pen, Vector3(1.0, 0, 0))
	var rider := _warrior(GameData.WarriorClass.SPEARMAN, 3, pen.global_position + Vector3(3.0, 0, 0))
	var beginner := _warrior(GameData.WarriorClass.JAVELINEER, 2, pen.global_position + Vector3(0, 0, 4))
	beginner.set_physics_process(false)
	var id: int = animal.livestock_id
	var uid: int = rider.unit_id
	_state.factions[0]["level"] = 11
	_check(not _state.assign_player_rider(animal, rider), "A Level 11 tribe cannot bond Triceratops")
	_state.factions[0]["level"] = 12
	_check(not _state.assign_player_rider(animal, beginner), "A Rank II Javelineer cannot bond Triceratops")
	_key(KEY_C)
	await process_frame
	var hud: Node = _state.hud_controller
	var drawer: Control = hud._drawer_views["COLONY"]
	drawer.select_section("Fields & Herds")
	var picker := _button(drawer, "assign-rider:%d" % id) as OptionButton
	if not _check(picker != null and picker.item_count == 2 and not picker.disabled, "Fields & Herds offers the eligible Spearman"):
		return
	picker.item_selected.emit(1)
	await process_frame
	_check(animal.bonded_rider_id == uid and rider.bonded_mount_id == id and not animal.can_mount(0),
		"Assign Rider creates a reciprocal bond and reserves the animal")
	_check("Mount rations" in drawer._farm_label.text, "Fields & Herds includes midnight mount upkeep")
	_key(KEY_C)
	await process_frame
	rider.squad_order = GameData.SquadOrder.FOLLOW
	rider._process_player_warrior(1.0, null)
	_check(rider.riding_drill == 0.0 and animal._drill_handler == null, "Follow keeps control of the warrior")
	_teleport(rider, animal.global_position + Vector3(2, 0, 0))
	rider.squad_order = GameData.SquadOrder.GUARD_BASE
	for i in range(650):
		if rider.riding_drill > 0.0:
			break
		await physics_frame
	_check(rider.riding_drill > 0.0 and not rider._mounted and rider.global_position.distance_to(barracks.global_position) < 4.0,
		"Guard Base leads Triceratops from its pen to the Barracks and drills on foot")
	var spent: float = rider.riding_drill
	rider.squad_order = GameData.SquadOrder.HOLD
	rider.hold_position = rider.global_position
	for i in range(4):
		await physics_frame
	_check(is_equal_approx(rider.riding_drill, spent) and animal._drill_handler == null, "Hold interrupts drill and preserves progress")
	if not _check(_state.save_game(PROBE) and _state.load_game(PROBE), "An in-progress bond survives warm v5 reload"):
		return
	rider = _rider(uid)
	animal = rider._bonded_mount
	_check(is_equal_approx(rider.riding_drill, spent) and animal.livestock_id == id and animal._bonded_rider == rider,
		"Warm reload restores the exact progress and live pairing")
	# Advance only the final drill interval to keep the live movement probe short.
	rider.riding_drill = Farming.RIDING_DRILL_TIME - 0.01
	rider.squad_order = GameData.SquadOrder.RETREAT
	for i in range(650):
		if rider._mounted:
			break
		await physics_frame
	if not _check(rider._mounted and animal.rider_unit_id == uid and rider._rider_lift > 0.0,
			"Retreat finishes the final drill interval and mounts the warrior"):
		return
	_check(rider.global_position.is_equal_approx(animal.global_position) and rider._collider.shape == animal.get_mount_shape(),
		"Mounted warrior and Triceratops share motion and the mount capsule")
	var skinned: Node3D = rider._skinned_trial
	var weapon_slot := (skinned.find_child("Weapon", true, false) if skinned != null
		else rider._visual_root.find_child("WeaponMount", true, false)) as Node3D
	_check(weapon_slot != null and weapon_slot.is_visible_in_tree(), "The mounted warrior keeps a visible weapon")
	if not _check(_state.save_game(PROBE), "Save a mounted NPC"):
		return
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PROBE))
	for unit: Dictionary in fixture["units"]:
		if int(unit["unit_id"]) == uid:
			unit["riding_drill"] = Farming.RIDING_DRILL_TIME - 1.0
			break
	_check(Save.unpack(fixture).is_empty(), "v5 validation rejects a mounted warrior with unfinished drill")
	_state.time_of_day = 19.4
	_state.current_phase = GameData.SchedulePhase.DUSK_HEARTH
	var steps := 0
	while rider._mounted and steps < 650:
		await physics_frame
		steps += 1
	_check(not rider._mounted and animal.rider_unit_id == 0 and rider.bonded_mount_id == id,
		"At dusk Retreat returns the animal to the pen and dismounts with the bond intact")
	hud = _state.hud_controller
	var colony_button: Button = hud._drawer_links["COLONY"]
	colony_button.pressed.emit()
	await process_frame
	drawer = hud._drawer_views["COLONY"]
	drawer.select_section("Fields & Herds")
	var release := _button(drawer, "release-rider:%d" % id)
	if _check(release != null, "The Colony button opens a visible Release Rider action"):
		release.pressed.emit()
	_check(rider.bonded_mount_id == 0 and rider.riding_drill == 0.0 and animal.bonded_rider_id == 0,
		"Release Rider clears both sides and resets drill")
	_colony = _state.faction_controllers[0]
	await _verify_bond_cap()
	await _verify_riders()
	_unmount_scene()
	for i in range(4):
		await process_frame
	_mount_scene()
	await process_frame
	if not _check(_state.load_game(PROBE), "Cold load restores a mounted NPC"):
		return
	rider = _rider(uid)
	animal = rider._bonded_mount
	_check(rider._mounted and animal.rider_unit_id == uid and animal.livestock_id == id, "Cold load restores the live rider and animal")


func _verify_bond_cap() -> void:
	var pen: Node3D = _colony.spawn_building("ANIMAL_PEN", Vector3(100, 0, 118), 0.0, true)
	var herd: Array[Node3D] = []
	var warriors: Array[CharacterBody3D] = []
	for i in range(5):
		var offset := Vector3(3.0 * cos(TAU * i / 5.0), 0, 3.0 * sin(TAU * i / 5.0))
		var animal := _livestock("TRICERATOPS", pen, offset)
		var rider := _warrior(GameData.WarriorClass.JAVELINEER, 3, pen.global_position + offset * 1.5)
		herd.append(animal)
		warriors.append(rider)
		var accepted: bool = _state.assign_player_rider(animal, rider)
		_check(accepted == (i < 4), "Live Triceratops cap at bond %d" % (i + 1))
	_check(herd[4].can_mount(0), "The chieftain can use a fifth Triceratops")
	warriors[0].set_role_and_class(GameData.Role.FORAGER)
	_check(herd[0].bonded_rider_id == 0 and warriors[0].bonded_mount_id == 0,
		"A role change cancels the warrior's bond")
	warriors[1].enter_wounded_state()
	_check(warriors[1].bonded_mount_id == herd[1].livestock_id, "A wounded warrior keeps their bond")
	warriors[1].is_healing_in_shack = true
	warriors[1].hp = warriors[1].max_hp
	for i in range(3):
		await physics_frame
	_check(not warriors[1].is_wounded and warriors[1].faction_id == 0
		and warriors[1].bonded_mount_id == herd[1].livestock_id and herd[1].bonded_rider_id == warriors[1].unit_id,
		"Healing in the shack returns the warrior to the same bond")
	_check(_state.assign_player_rider(herd[4], warriors[4]), "Releasing a bond makes room below the cap")
	# Armour absorbs part of the blow.
	herd[4].take_damage(herd[4].hp * 2.0 + 50.0, null, -1)
	_check(herd[4].is_dead and warriors[4].bonded_mount_id == 0, "Mount death releases the warrior's bond")


func _verify_riders() -> void:
	var commands: Node = _state.combat_command_system
	var hud: Node = _state.hud_controller
	var leader: CharacterBody3D = _state.get_faction_leader(0)
	if hud.blocks_world_input():
		_key(KEY_C)
		await process_frame
	_check(not hud.blocks_world_input(), "The campaign accepts squad keys")
	_state.time_of_day = 10.0
	_state.current_phase = GameData.SchedulePhase.DAY_WORK
	var field := _open_field(leader.global_position)
	if not _check(field != Vector3.INF, "An open field has room for the mounted squad"):
		return
	_teleport(leader, field)
	leader.velocity = Vector3.ZERO
	leader.rotation.y = 0.0
	var squad: Array[CharacterBody3D] = []
	var species := ["DEER", "BOAR", "DEER"]
	for i in range(3):
		squad.append(_mounted_warrior(species[i], field + Vector3(5.0 * (i - 1), 0, 20)))
	var walker := _warrior(GameData.WarriorClass.SPEARMAN, 1, field + Vector3(-9, 0, 4))
	walker.set_physics_process(false)
	await physics_frame

	_key(KEY_2)
	_check(commands.selected_warrior_class == GameData.WarriorClass.SPEARMAN and walker in commands._selected_squad()
		and not squad[0] in commands._selected_squad(), "Key 2 leaves bonded Spearmen out of the Spearmen")
	_key(KEY_7)
	var selected: Array = commands._selected_squad()
	var bonded: Array = _state.get_faction_units(0, true).filter(func(u: Node) -> bool: return u.bonded_mount_id > 0)
	_check(commands.selected_warrior_class == GameData.RIDERS_SQUAD and selected.size() >= squad.size()
		and selected.all(func(u: Node) -> bool: return u in bonded)
		and squad.all(func(u: Node) -> bool: return u in selected), "Key 7 selects the bonded riders")
	_key(KEY_1)
	_check(commands._selected_squad().has(squad[0]) and commands._selected_squad().has(walker), "Key 1 includes Riders and warriors on foot")
	_key(KEY_G)
	await process_frame
	await process_frame
	_key(KEY_7)
	_check(commands.selected_warrior_class == -1, "7 cannot change the selection while Orders is open")
	var button: Button = hud._squad_btns[GameData.RIDERS_SQUAD]
	var screen := Rect2(Vector2.ZERO, hud.get_viewport_rect().size)
	_check(button.is_visible_in_tree() and screen.encloses(button.get_global_rect())
		and screen.encloses(hud._squad_bar.get_global_rect()) and button.text == "Riders %d" % selected.size(),
		"The open order strip shows the Riders count inside the viewport (%s)" % button.text)
	button.pressed.emit()
	_check(commands.selected_warrior_class == GameData.RIDERS_SQUAD, "The Riders button selects the squad")
	_key(KEY_G)
	await process_frame
	_key(KEY_1)
	_key(KEY_M)
	await process_frame
	await process_frame
	_key(KEY_7)
	_check(hud._world_map.visible and commands.selected_warrior_class == GameData.RIDERS_SQUAD, "7 selects Riders on the open World Map")
	_key(KEY_M)
	await process_frame

	for rider in bonded:
		if not rider in squad:
			_riding.release(rider)
	commands.issue_player_order(GameData.SquadOrder.FOLLOW)
	var turned := 0.0
	var heading: float = squad[0]._mount_steering.heading
	for i in range(700):
		await physics_frame
		turned = maxf(turned, absf(angle_difference(heading, squad[0]._mount_steering.heading)))
		heading = squad[0]._mount_steering.heading
		if _in_wedge(squad, leader, commands):
			break
	_check(_in_wedge(squad, leader, commands), "Follow trails the chieftain 8 m back in wedge slots")
	_check(turned <= deg_to_rad(240.0) / Engine.physics_ticks_per_second * 1.01, "The Deer never exceeds its turn rate")
	for i in range(90):
		await physics_frame
	_check(squad.all(func(u: Node) -> bool: return u._mount_steering.forward().dot(commands.follow_heading) > 0.95),
		"Waiting riders face the chieftain's heading")

	commands.issue_player_order(GameData.SquadOrder.HOLD)
	var slots: Array = squad.map(func(u: Node) -> Vector3: return u.hold_position)
	var apex: Vector3 = leader.global_position
	_check(slots.any(func(p: Vector3) -> bool: return _flat(p - apex) < 0.1)
		and slots.filter(func(p: Vector3) -> bool: return absf(_flat(p - apex) - MountedSteering.WEDGE_SPACING) < 0.1).size() == 2,
		"Hold forms a wedge with 3.5 m spacing on the chieftain")
	var heavy := _mounted_warrior("TRICERATOPS", field + Vector3(10, 0, 20))
	var radius: float = heavy._bonded_mount.get_mount_shape().radius
	_check(is_equal_approx(MountedSteering.wedge_spacing([squad[0], heavy]), maxf(3.5, 2.0 * radius + 1.5)),
		"A Triceratops widens the wedge to its capsule")
	heavy.set_physics_process(false)
	_teleport(heavy, field + Vector3(26, 0, 26))

	var goal: Vector3 = _state.ground_for_overhaul(field + Vector3(0, 0, -16))
	_riding.release(heavy)
	_check(commands.issue_rally(goal) == "" and squad.all(func(u: Node) -> bool: return commands.is_reforming(u)), "Rally sends the Riders")
	for i in range(900):
		await physics_frame
		if _rallied(squad, commands):
			break
	_check(_rallied(squad, commands), "Riders arrive at their Rally wedge")
	for i in range(120):
		await physics_frame
	_check(squad.all(func(u: Node) -> bool: return u._mount_steering.forward().dot(u._hold_heading) > 0.95),
		"Rallied riders face the direction of the order")

	for rider: CharacterBody3D in squad.slice(1):
		rider.set_physics_process(false)
		_teleport(rider, field + Vector3(30, 0, 24))
	await _verify_charge(squad[0], leader, field)
	for rider: CharacterBody3D in squad:
		var animal: Node3D = rider._bonded_mount
		_riding.release(rider)
		animal.queue_free()
		rider.queue_free()
	heavy.queue_free()
	walker.queue_free()
	await _verify_large_rider(field)


func _verify_large_rider(field: Vector3) -> void:
	var foot: RefCounted = _state.get_overhaul_navigation()
	var rider := _mounted_warrior("TRICERATOPS", field + Vector3(0, 0, 14))
	for i in range(3600):
		if rider.agent_navigation() != foot:
			break
		await process_frame
	var large: RefCounted = rider.agent_navigation()
	if not _check(large != foot and large.is_large_layer(), "A Triceratops rider gets the large-mount routes"):
		return
	var line: Array[Node3D] = [_colony.spawn_building("STANDING_STONE_GATE", _state.ground_for_overhaul(field))]
	for step in [-3, -2, -1, 1, 2, 3]:
		line.append(_colony.spawn_building("PALISADE_WALL", _state.ground_for_overhaul(field + Vector3(4.0 * step, 0, 0))))
	for i in range(4):
		await physics_frame
	for i in range(600):
		if foot.idle() and large.idle():
			break
		await process_frame
	var goal: Vector3 = _state.ground_for_overhaul(field + Vector3(0, 0, -14))
	_check(not large.can_traverse(rider.global_position, goal), "A live gate blocks the large-mount line")
	rider.squad_order = GameData.SquadOrder.HOLD
	rider.hold_position = goal
	rider._nav_revision = -1
	var crossed := false
	var furthest := 0.0
	var last: Vector3 = rider.global_position
	for i in range(2400):
		await physics_frame
		furthest = maxf(furthest, absf(rider.global_position.x - field.x))
		crossed = crossed or Gate.crosses_span(line[0], last, rider.global_position)
		last = rider.global_position
		if _flat(rider.global_position - goal) < 2.5:
			break
	print("LARGE RIDER detour %.1f m, %.1f m from the goal" % [furthest, _flat(rider.global_position - goal)])
	_check(_flat(rider.global_position - goal) < 2.5 and not crossed and furthest > 10.0,
		"A Triceratops rider goes around the gate and its walls")
	var planner: Script = load("res://scripts/core/map_route_planner.gd")
	_check(planner._rides_large_mount(_state) == false, "World Map routes stay on foot rules while the chieftain walks")
	var animal: Node3D = rider._bonded_mount
	_riding.release(rider)
	animal.queue_free()
	rider.queue_free()
	for building in line:
		building.queue_free()
	for i in range(3):
		await physics_frame


func _verify_charge(rider: CharacterBody3D, leader: Node3D, field: Vector3) -> void:
	_teleport(leader, field + Vector3(-14, 0, 10))
	_teleport(rider, field + Vector3(0, 0, 18))
	_state.set_diplomatic_state(0, 1, GameData.DiplomaticState.AT_WAR)
	var target: CharacterBody3D = _state.faction_controllers[1].spawn_colonist(field + Vector3(0, 0, -2),
		GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	target.max_hp = 4000.0
	target.hp = 4000.0
	target.set_physics_process(false)
	rider.squad_order = GameData.SquadOrder.CHARGE
	var passes := 0
	var beyond := 0.0
	var peak := 0.0
	var near := false
	var landed := 0
	var last_hp: float = target.hp
	for i in range(1500):
		await physics_frame
		var offset: Vector3 = rider.global_position - target.global_position
		var distance := _flat(offset)
		peak = maxf(peak, Vector2(rider.velocity.x, rider.velocity.z).length())
		if distance < 3.5 and not near:
			near = true
			passes += 1
		elif distance > 8.0:
			near = false
		if passes == 1:
			beyond = maxf(beyond, -offset.z)
		if target.hp < last_hp:
			landed += 1
			last_hp = target.hp
		if passes >= 3:
			break
	print("CHARGE passes %d beyond %.1f m peak %.1f m/s hits %d" % [passes, beyond, peak, landed])
	_check(beyond > 9.0 and beyond < 18.0, "Charge runs about 12 m past the target")
	_check(passes >= 3, "The rider wheels and charges again")
	_check(landed >= 1 and peak > rider.move_speed * 1.2, "A charging rider strikes at mounted speed")
	target.queue_free()
	for i in range(3):
		await physics_frame
	_check(is_instance_valid(rider) and not rider.is_dead and not is_instance_valid(rider._mount_steering.charge_target),
		"The rider drops a charge target that is gone")


func _mounted_warrior(species: String, point: Vector3) -> CharacterBody3D:
	var rider := _warrior(GameData.WarriorClass.SPEARMAN, 3, _state.ground_for_overhaul(point))
	var animal: Node3D = _state.world_node._spawn_animal(species, rider.global_position)
	animal.domesticate(0, rider.global_position)
	animal.training_feeds = Farming.MOUNT_TRAINING
	_riding.link(rider, animal)
	rider.riding_drill = Farming.RIDING_DRILL_TIME
	_riding.mount(rider, animal)
	rider.squad_order = GameData.SquadOrder.HOLD
	rider.hold_position = rider.global_position
	return rider


func _in_wedge(squad: Array[CharacterBody3D], leader: Node3D, commands: Node) -> bool:
	var apexes := 0
	for rider in squad:
		var slot: Vector3 = commands.rider_follow_slot(rider, leader)
		if slot == Vector3.INF or _flat(rider.global_position - slot) > MountedSteering.FOLLOW_ARRIVAL + 0.4:
			return false
		apexes += int(absf(_flat(slot - leader.global_position) - MountedSteering.FOLLOW_TRAIL) < 0.2)
	return apexes == 1


func _rallied(squad: Array[CharacterBody3D], commands: Node) -> bool:
	return squad.all(func(u: Node) -> bool:
		return not commands.is_reforming(u) and _flat(u.global_position - u.hold_position) < 1.5)


func _open_field(origin: Vector3) -> Vector3:
	var nav: RefCounted = _state.get_overhaul_navigation()
	for ring in range(2, 24):
		for step in range(16):
			var at := origin + Vector3.RIGHT.rotated(Vector3.UP, TAU * step / 16.0) * 14.0 * ring
			var center: Vector3 = _state.ground_for_overhaul(at)
			var clear := true
			for i in range(16):
				var rim: Vector3 = _state.ground_for_overhaul(center + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16.0) * 36.0)
				if absf(rim.y - center.y) > 6.0 or not nav.can_traverse(center, rim):
					clear = false
					break
			if clear and _state.spatial_index.query_buildings_in_radius(center, 40.0).is_empty():
				return center
	return Vector3.INF


static func _flat(offset: Vector3) -> float:
	return Vector2(offset.x, offset.z).length()


func _rider(id: int) -> CharacterBody3D:
	for unit in _state.get_faction_units(0):
		if unit.unit_id == id:
			return unit
	return null


func _teleport(unit: Node3D, point: Vector3) -> void:
	unit.global_position = _state.ground_for_overhaul(point)
	_state.spatial_index.update_unit(unit)


func _button(drawer: Control, focus_id: String) -> BaseButton:
	for button in drawer.find_children("*", "BaseButton", true, false):
		if button.get_meta("drawer_focus", "") == focus_id and button.is_visible_in_tree():
			return button as BaseButton
	return null


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)


func _check(condition: bool, message: String) -> bool:
	_checks += 1
	if condition:
		print("PASS ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)
	return condition
