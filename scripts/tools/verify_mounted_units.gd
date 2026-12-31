extends SceneTree
## O11 live cavalry and husbandry through the Colony drawer, squad AI, midnight and v5.

const Farming = preload("res://scripts/core/farming_rules.gd")
const Harness = preload("res://scripts/tools/verify_harness.gd")
const Upkeep = preload("res://scripts/core/colony_upkeep.gd")
const Save = preload("res://scripts/core/campaign_save.gd")
const MountedSteering = preload("res://scripts/entities/mounted_steering.gd")
const Gate = preload("res://scripts/core/standing_stone_gate.gd")
const HitZones = preload("res://scripts/entities/wildlife_hit_zones.gd")
const PROBE := "user://riding-drill-v5.json"

## Loaded at run time, because it compiles against the GameState autoload.
var _riding: Script
var _combat: Script
var _state: Node
var _main: Node
var _colony: Node
var _failures := 0
var _checks := 0
## Keys the run is holding. Godot releases held keys when its window loses desktop focus, so they are pressed again.
var _held: Dictionary = {}


func _initialize() -> void:
	physics_frame.connect(_keep_held_keys)
	_run.call_deferred()


func _run() -> void:
	if not _check(Harness.isolated_user_data() and RenderingServer.get_rendering_device() != null,
			"Isolated campaign data and Forward+"):
		quit(1)
		return
	_state = root.get_node("GameState")
	_riding = load("res://scripts/entities/ground_riding.gd")
	_combat = load("res://scripts/entities/mounted_combat.gd")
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
	_verify_saddle(elder, "saddle_deer")
	_verify_saddle(boar, "saddle_boar")
	var flyer: Node3D = _state.world_node._spawn_animal("TERATORN", pen.global_position + Vector3(0, 0, 8))
	_check(not flyer._animal_pivot.has_node("Saddle"), "Wild flyers have no tack")
	flyer.domesticate(0, pen.global_position)
	_verify_saddle(flyer, "saddle_flyer")
	flyer.get_parent().remove_child(flyer)
	flyer.queue_free()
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
	_key(root.get_node("Preferences").get_keybind("command_drawer"))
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
	_key(root.get_node("Preferences").get_keybind("command_drawer"))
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
	_verify_saddle(animal, "saddle_triceratops")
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
	_verify_saddle(animal, "saddle_triceratops", rider)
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
	_verify_saddle(animal, "saddle_triceratops")
	hud = _state.hud_controller
	var colony_button: Button = hud._drawer_links["TRIBE"]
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
	_verify_saddle(animal, "saddle_triceratops", rider)


func _verify_saddle(animal: Node3D, id: String, rider: Node3D = null) -> void:
	var saddle := animal._animal_pivot.get_node_or_null("Saddle") as Node3D
	var expected := "res://assets/models/gear/mounts/" + id + ".glb"
	var slug := str(animal._visual_root.get_meta("mount_fit_slug", ""))
	var profile: Dictionary = preload("res://scripts/entities/mount_rider_fit.gd").profile(slug)
	expected = profile.get("saddle", expected)
	if not _check(saddle != null and saddle.is_visible_in_tree() and saddle.scene_file_path == expected,
			"The current animal pose carries " + id):
		return
	if rider != null:
		var seat: Vector3 = animal._animal_pivot.to_global(animal._seat_offset)
		if animal._seat_bone >= 0:
			seat = animal._seat_skeleton.to_global(animal._seat_skeleton.get_bone_global_pose(animal._seat_bone) * animal._seat_offset)
		_check(saddle.global_position.distance_to(seat) < 0.18 and rider.global_position.distance_to(seat) < 4.0,
			"Rider and saddle follow the same seat anchor")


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
		_key(root.get_node("Preferences").get_keybind("command_drawer"))
		await process_frame
	_check(not hud.blocks_world_input(), "The campaign accepts squad keys")
	_state.time_of_day = 10.0
	_state.current_phase = GameData.SchedulePhase.DAY_WORK
	var field := _open_field(leader.global_position)
	if not _check(field != Vector3.INF, "An open field has room for the mounted squad"):
		return
	_clear_wildlife(field)
	await physics_frame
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
	var faces_heading := func(u: Node) -> bool: return u._mount_steering.forward().dot(commands.follow_heading) > 0.95
	for i in range(240):
		if squad.all(faces_heading):
			break
		await physics_frame
	_check(squad.all(faces_heading), "Waiting riders face the chieftain's heading")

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
	await _verify_momentum_and_gallop(field)
	await _verify_mount_zones(field)
	await _verify_mount_death(field)
	await _verify_impacts(field)
	await _verify_saddle_combat(field)


func _verify_large_rider(field: Vector3) -> void:
	# The gate detour isolates navigation from roaming wildlife and their combat targets.
	_clear_wildlife(field)
	await physics_frame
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
	var lowest := 1.0
	var near := false
	var landed := 0
	var last_hp: float = target.hp
	for i in range(1500):
		await physics_frame
		var offset: Vector3 = rider.global_position - target.global_position
		var distance := _flat(offset)
		peak = maxf(peak, Vector2(rider.velocity.x, rider.velocity.z).length())
		lowest = minf(lowest, rider._bonded_mount.mount_stamina)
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
	_check(peak > rider.move_speed * 1.58 * 1.1 and lowest < 0.9, "Charge gallops and drains the mount's pool")
	target.queue_free()
	for i in range(3):
		await physics_frame
	_check(is_instance_valid(rider) and not rider.is_dead and not is_instance_valid(rider._mount_steering.charge_target),
		"The rider drops a charge target that is gone")


func _foe(point: Vector3, frozen := true) -> CharacterBody3D:
	var foe: CharacterBody3D = _state.faction_controllers[1].spawn_colonist(_state.ground_for_overhaul(point),
		GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	foe.set_role_and_class(GameData.Role.WARRIOR, GameData.WarriorClass.SPEARMAN)
	foe.max_hp = 4000.0
	foe.hp = 4000.0
	foe.set_physics_process(not frozen)
	return foe


## A rival rider for the routing checks. Rivals bond through their own rules in a later step.
func _rival_rider(species: String, point: Vector3) -> CharacterBody3D:
	var rider := _foe(point)
	var animal: Node3D = _state.world_node._spawn_animal(species, rider.global_position)
	animal.domesticate(1, rider.global_position)
	animal.training_feeds = Farming.MOUNT_TRAINING
	animal.max_hp = 4000.0
	animal.hp = 4000.0
	_riding.link(rider, animal)
	_riding.mount(rider, animal)
	return rider


func _discard(rider: CharacterBody3D) -> void:
	var animal: Node3D = rider._bonded_mount
	if is_instance_valid(animal):
		_riding.release(rider)
		animal.queue_free()
	rider.queue_free()


func _verify_momentum_and_gallop(field: Vector3) -> void:
	var rider := _mounted_warrior("DEER", field + Vector3(20, 0, 0))
	rider.set_physics_process(false)
	var animal: Node3D = rider._bonded_mount
	var ride: RefCounted = rider._mount_steering
	var gallop: float = _combat.gallop_speed(rider, animal)
	_check(is_equal_approx(gallop, rider.move_speed * 1.58 * 1.40), "A Deer gallop is 1.40 times its riding speed")
	var gains := {GameData.DamageType.STAB: 1.6, GameData.DamageType.BLUNT: 1.48, GameData.DamageType.SLASH: 1.36}
	rider.velocity = Vector3(0, 0, -gallop)
	for type: int in gains:
		_check(is_equal_approx(_combat.momentum(rider, Vector3(0, 0.4, -1), {"damage_type": type}), gains[type]),
			"Damage type %d gains %.2f at a full gallop" % [type, gains[type]])
	var stab := {"damage_type": GameData.DamageType.STAB, "knockback_force": 6.5}
	_check(is_equal_approx(_combat.momentum(rider, Vector3(0, 0, 1), stab), 1.0)
		and is_equal_approx(_combat.momentum(rider, Vector3(1, 0, 0), stab), 1.0), "A strike against or across the run gains nothing")
	rider.velocity = Vector3(0, 0, -gallop * 0.5)
	_check(is_equal_approx(_combat.momentum(rider, Vector3(0, 0, -1), stab), 1.3)
		and is_equal_approx(_combat.with_knockback(stab, 1.3)["knockback_force"], 8.45) and stab["knockback_force"] == 6.5,
		"Half speed gives half the gain to damage and knockback")
	var target := _foe(rider.global_position + Vector3(0, 0, -2))
	var spear: Dictionary = GameData.WEAPON_DEFS["STONE_SPEAR"]
	var ai: Script = load("res://scripts/entities/unit_combat_ai.gd")
	rider.velocity = Vector3.ZERO
	ai.apply_melee_damage(rider, target, 40.0, 0, spear, false, -2.0)
	var standing: float = 4000.0 - target.hp
	rider.velocity = Vector3(0, 0, -gallop)
	var before: float = target.hp
	ai.apply_melee_damage(rider, target, 40.0, 0, spear, false, -2.0)
	_check(before - target.hp > standing * 1.35, "A galloping thrust deals more (%.1f against %.1f)" % [before - target.hp, standing])
	rider.velocity = Vector3(0, 0, -gallop)
	var shot: Node3D = load("res://scripts/entities/projectile_3d.gd").spawn(rider, 0, rider.global_position + Vector3.UP * 2.0,
		rider.global_position + Vector3(0, 1, -12), 10.0, 29.0, "JAVELIN")
	_check(is_equal_approx(shot.damage, 16.0), "A javelin thrown along the gallop carries its speed")
	shot.free()

	for species: String in Farming.GALLOP_SECONDS:
		animal.animal_type = species
		animal.mount_stamina = 1.0
		ride.galloping = false
		var ticks := 0
		while _combat.advance_gallop(rider, animal, true, 0.1) and ticks < 400:
			ticks += 1
		_check(absf(ticks * 0.1 - float(Farming.GALLOP_SECONDS[species])) <= 0.2, "A %s gallops for %.0f s" % [species, Farming.GALLOP_SECONDS[species]])
	for i in range(44):
		_combat.advance_gallop(rider, animal, false, 0.1)
	_check(animal.mount_stamina < 0.15 and not _combat.advance_gallop(rider, animal, true, 0.1), "Below 15% the mount refuses a new gallop")
	for i in range(10):
		_combat.advance_gallop(rider, animal, false, 0.1)
	_check(_combat.advance_gallop(rider, animal, true, 0.1), "At 15% it gallops again")
	animal.mount_stamina = 0.0
	ride.galloping = false
	for i in range(300):
		_combat.advance_gallop(rider, animal, false, 0.1)
	_check(is_equal_approx(animal.mount_stamina, 1.0), "An empty pool refills in 30 s")
	animal.animal_type = "DEER"
	target.queue_free()
	_discard(rider)
	await physics_frame


func _verify_mount_zones(field: Vector3) -> void:
	# The tribe's own Javelineers would throw at the target rider.
	var throwers: Array = _state.get_faction_units(0).filter(func(unit: Node) -> bool: return not unit.is_leader and unit.is_physics_processing())
	for thrower: Node in throwers:
		thrower.set_physics_process(false)
	for shot: Node in _state.projectiles_container.get_children():
		shot.queue_free()
	for species: String in ["DEER", "TRICERATOPS"]:
		var rider := _rival_rider(species, field + Vector3(0, 0, 4))
		var animal: Node3D = rider._bonded_mount
		for i in range(3):
			await physics_frame
		animal.sync_ridden_transform(rider, Vector3.ZERO, 0.016)
		_check(rider.projectile_aim_point().y > rider.global_position.y + 1.3, "Shots aim at the %s rider in the saddle" % species)
		var flank: Vector3 = animal.projectile_hit_center() + animal.global_basis.z * 0.6
		_shoot(flank + Vector3(5, 0, 0), flank)
		for i in range(30):
			await physics_frame
		print("BODY SHOT %s: mount lost %.1f, rider lost %.1f" % [species, 4000.0 - animal.hp, 4000.0 - rider.hp])
		_check(animal.hp < 4000.0 and rider.hp == 4000.0, "A shot at the body hits the %s" % species)
		var mount_hp: float = animal.hp
		var head: Vector3 = rider.global_position + Vector3.UP * (rider.get_eye_height() + 0.05)
		if rider._skinned_trial != null:
			var bones: Skeleton3D = rider._skinned_trial._skeleton
			head = bones.to_global(bones.get_bone_global_pose(bones.find_bone("Head")).origin)
		_shoot(head + Vector3(0.0, 4.0, 1.2), head)
		for i in range(30):
			await physics_frame
		print("RIDER SHOT %s: mount lost %.1f, rider lost %.1f" % [species, mount_hp - animal.hp, 4000.0 - rider.hp])
		_check(rider.hp < 4000.0 and animal.hp == mount_hp, "A shot from above hits the %s rider" % species)
		_check(animal.is_protected_from(1) and not animal.is_protected_from(0), "Only hostile tribes can strike the ridden %s" % species)

		rider.hp = 4000.0
		rider.combat_wounds.clear()
		mount_hp = animal.hp
		var leader: Node3D = _state.get_faction_leader(0)
		_teleport(leader, rider.global_position + Vector3(14, 0, 0))
		var spearman := _warrior(GameData.WarriorClass.SPEARMAN, 3, rider.global_position + Vector3(0, 0, 2.6))
		spearman.squad_order = GameData.SquadOrder.CHARGE
		spearman.max_hp = 4000.0
		spearman.hp = 4000.0
		var contact := false
		for i in range(480):
			await physics_frame
			contact = contact or spearman._npc_melee_swing != null
			if animal.hp < mount_hp and (species == "TRICERATOPS" or rider.hp < 4000.0):
				break
		print("FOOT MELEE %s: mount lost %.1f, rider lost %.1f, swept %s" % [species, mount_hp - animal.hp, 4000.0 - rider.hp, contact])
		_check(contact and animal.hp + rider.hp < mount_hp + 4000.0, "A foot spearman's sweep reaches the %s or its rider" % species)
		if species == "TRICERATOPS":
			_check(animal.hp < mount_hp, "A sweep from the ground meets the Triceratops body")
		spearman.queue_free()
		await physics_frame

		var wolf: Node3D = _state.world_node._spawn_animal("WOLF", rider.global_position + Vector3(1.6, 0, 0))
		mount_hp = animal.hp
		var rider_hp: float = rider.hp
		for i in range(12):
			wolf._perform_attack(rider)
			wolf._bite_remaining = 0.0
			if wolf._bite_target != null:
				wolf._land_bite()
		_check(animal.hp < mount_hp and (species == "DEER") == (rider.hp < rider_hp), "Wolf bites reach the ridden %s" % species)
		wolf.queue_free()
		_discard(rider)
		await physics_frame
	for thrower: Node in throwers:
		if is_instance_valid(thrower):
			thrower.set_physics_process(true)


func _shoot(from: Vector3, at: Vector3) -> void:
	load("res://scripts/entities/projectile_3d.gd").spawn(_state.get_faction_leader(0), 0, from, at, 30.0, 32.0, "JAVELIN")


func _verify_mount_death(field: Vector3) -> void:
	var leader: CharacterBody3D = _state.get_faction_leader(0)
	var rider := _mounted_warrior("BOAR", field + Vector3(-12, 0, -8))
	rider.set_physics_process(false)
	rider.hp = rider.max_hp
	var animal: Node3D = rider._bonded_mount
	var commands: Node = _state.combat_command_system
	commands.select_squad(GameData.WarriorClass.SPEARMAN)
	_check(not rider in commands._selected_squad(), "The rider starts in Riders")
	animal.take_damage(5000.0, null, -1)
	_check(animal.is_dead and not rider._mounted and rider.bonded_mount_id == 0 and rider._bonded_mount == null and rider.riding_drill == 0.0,
		"A dying mount clears the bond")
	_check(is_equal_approx(rider.hp, rider.max_hp * 0.92) and rider._stagger_remaining >= 1.5 and rider.is_staggered(),
		"The fall costs 8% of maximum HP and staggers for 1.5 s")
	_check(rider in commands._selected_squad(), "The thrown rider rejoins the Spearmen")
	commands.select_squad(-1)
	await physics_frame
	_check(rider.can_stand_at(rider.global_position + Vector3.UP * 0.25, animal.get_rid()), "The rider lands on clear ground")

	_teleport(leader, field + Vector3(-12, 0, 4))
	leader.velocity = Vector3.ZERO
	leader.hp = leader.max_hp
	var player: Node = _state.player_controller
	animal = _chieftain_mount("DEER", leader)
	_check(player.is_mounted(), "The chieftain rides a Deer")
	animal.take_damage(5000.0, null, -1)
	_check(not player.is_mounted() and not leader._mounted and is_equal_approx(leader.hp, leader.max_hp * 0.92) and leader.is_staggered(),
		"The chieftain is thrown under the same rule")
	_check(_flat(leader.global_position - animal.global_position) > 1.0, "The chieftain lands beside the mount")
	for i in range(100):
		await physics_frame
	_check(not leader.is_staggered() and not leader.is_dead, "The chieftain recovers after the fall")
	leader.hp = leader.max_hp
	rider.queue_free()
	await physics_frame


func _chieftain_mount(species: String, leader: CharacterBody3D) -> Node3D:
	var animal: Node3D = _state.world_node._spawn_animal(species, leader.global_position + Vector3(1.2, 0, 0))
	animal.domesticate(0, leader.global_position)
	animal.training_feeds = Farming.MOUNT_TRAINING
	_state.player_controller._mount_livestock(animal, true)
	return animal


func _verify_impacts(field: Vector3) -> void:
	var leader: Node3D = _state.get_faction_leader(0)
	var rider := _mounted_warrior("TRICERATOPS", field)
	rider.set_physics_process(false)
	_teleport(leader, field + Vector3(12, 0, 6))
	for i in range(3):
		await physics_frame
	var animal: Node3D = rider._bonded_mount
	var ride: RefCounted = rider._mount_steering
	ride.heading = 0.0
	var gallop: float = _combat.gallop_speed(rider, animal)
	var front := _foe(field + Vector3(0.2, 0, -1.4))
	var side := _foe(field + Vector3(1.45, 0, -0.3))
	var far := _foe(field + Vector3(0, 0, -2.4))
	var chief := _foe(field + Vector3(-0.3, 0, -1.3))
	chief.is_leader = true
	rider.velocity = Vector3(0, 0, -gallop * 0.5)
	_combat.advance_impacts(rider, animal)
	_check(front.hp == 4000.0, "Half speed does not trample")
	rider.velocity = Vector3(0, 0, -gallop)
	_combat.advance_impacts(rider, animal)
	var lost: float = 4000.0 - front.hp
	_check(lost > 0.0 and lost <= 10.0 and side.hp == 4000.0 and far.hp == 4000.0 and chief.hp == 4000.0,
		"A full gallop tramples people in the front cone, not leaders (%.1f)" % lost)
	_check(front._knockback_vel.length() > 0.5 or front.is_staggered(), "Trampling throws the victim back")
	_combat.advance_impacts(rider, animal)
	_check(is_equal_approx(4000.0 - front.hp, lost), "The same victim is not trampled again at once")
	for i in range(31):
		await physics_frame
	_teleport(front, field + Vector3(0.2, 0, -1.4))
	rider.velocity = Vector3(0, 0, -gallop)
	_combat.advance_impacts(rider, animal)
	_check(4000.0 - front.hp > lost, "The victim can be trampled again after 0.5 s")
	var fallow: Node3D = _state.world_node._spawn_animal("DEER", field + Vector3(0.3, 0, -1.4))
	fallow.set_physics_process(false)
	_combat.advance_impacts(rider, animal)
	_check(fallow.hp < fallow.max_hp, "Small wildlife is trampled")
	fallow.queue_free()
	_teleport(leader, field + Vector3(60, 0, 6))
	var camera: Camera3D = _state.player_controller.camera
	for i in range(90):
		await physics_frame
	if camera.global_position.distance_to(rider.global_position) > 30.0:
		front.hp = 4000.0
		_teleport(front, field + Vector3(0.2, 0, -1.4))
		_combat.advance_impacts(rider, animal)
		_check(front.hp == 4000.0, "Trample stops outside the detail radius")
	_teleport(leader, field + Vector3(12, 0, 6))

	ride.galloping = true
	_teleport(far, field + Vector3(0, 0, -2.4))
	far.hp = 4000.0
	for foe: CharacterBody3D in [front, side, chief]:
		_teleport(foe, field + Vector3(0, 0, 30))
	rider.velocity = Vector3(0, 0, -gallop)
	_combat.advance_impacts(rider, animal)
	var gored: float = 4000.0 - far.hp
	_check(gored > 20.0 and gored <= 40.0 and (animal._attack_anim_timer > 0.0 or animal._bite_player != null),
		"A galloping Triceratops gores a hostile within 3 m (%.1f)" % gored)
	_teleport(far, field + Vector3(0, 0, -2.4))
	_combat.advance_impacts(rider, animal)
	_check(is_equal_approx(4000.0 - far.hp, gored), "The horn charge waits out its 6 s cooldown")
	ride.horn_ready = 0
	_teleport(far, field + Vector3(1.8, 0, -1.6))
	_combat.advance_impacts(rider, animal)
	_check(is_equal_approx(4000.0 - far.hp, gored), "The horns need a target within the 40 degree cone")
	ride.galloping = false
	_teleport(far, field + Vector3(0, 0, -2.4))
	_combat.advance_impacts(rider, animal)
	_check(is_equal_approx(4000.0 - far.hp, gored), "The horns need a gallop")

	# A live charge runs over a line of enemies.
	var line: Array[CharacterBody3D] = []
	for i in range(3):
		line.append(_foe(field + Vector3(0.2, 0, -14.0 - 2.5 * i)))
	for foe: CharacterBody3D in [front, side, chief, far]:
		foe.queue_free()
	_teleport(rider, field + Vector3(0, 0, 14))
	rider.velocity = Vector3.ZERO
	ride.horn_ready = 0
	rider.squad_order = GameData.SquadOrder.CHARGE
	rider.set_physics_process(true)
	var hurt := 0
	for i in range(900):
		await physics_frame
		hurt = line.filter(func(foe: CharacterBody3D) -> bool: return foe.hp < 4000.0).size()
		if hurt == 3:
			break
	print("LIVE TRAMPLE %d hurt, horn ready %d" % [hurt, ride.horn_ready])
	_check(hurt >= 2 and ride.horn_ready > 0, "A live Triceratops charge gores and tramples a line")
	for foe: CharacterBody3D in line:
		foe.queue_free()
	_discard(rider)
	for i in range(3):
		await physics_frame


func _verify_saddle_combat(field: Vector3) -> void:
	var leader: CharacterBody3D = _state.get_faction_leader(0)
	var player: Node = _state.player_controller
	var hud: Node = _state.hud_controller
	var sound: Node = root.get_node("SoundManager")
	_check(not player.is_first_person, "Saddle checks start in third person")
	# Phase 3 campaigns start unarmed. Load a real spear for clearance and swing checks.
	leader.equip_loadout("GREAT_SPEAR")
	# Followers would crowd the gallop.
	var followers: Array = _state.get_faction_units(0).filter(func(unit: Node) -> bool: return unit != leader and not unit._mounted)
	for i in range(followers.size()):
		followers[i].set_physics_process(false)
		_teleport(followers[i], field + Vector3(26, 0, -12 + i * 1.5))
	for species: String in ["DEER", "BOAR", "MAMMOTH", "TRICERATOPS"]:
		# So would a wild herd.
		_clear_wildlife(field)
		_teleport(leader, field)
		leader.velocity = Vector3.ZERO
		var animal := _chieftain_mount(species, leader)
		_check(hud._mount_stamina_row.visible and hud._mount_stamina_label.text == "100% Gallop"
			and "[Shift] Gallop  ·  [E] Dismount" in hud._blessing_label.text,
			"Mounting the %s immediately shows the pool and active bindings" % species)
		for i in range(90):
			await physics_frame
		var yaw := deg_to_rad(player.cam_yaw)
		var ahead := Vector3(-sin(yaw), 0.0, -cos(yaw))
		var target := _foe(leader.global_position + ahead * (animal.get_mount_shape().radius + 0.65))
		for i in range(2):
			await physics_frame
		_verify_weapon_clearance(leader, animal)
		if species != "MAMMOTH":
			_verify_saddle(animal, "saddle_" + species.to_lower(), leader)
		var original: String = leader.get_equipped_weapon_id()
		leader.equip_loadout("HUNTING_BOW")
		for i in range(3):
			await physics_frame
		if species == "TRICERATOPS":
			_verify_weapon_clearance(leader, animal)
		_verify_mounted_bow_clearance(leader, animal)
		if species == "TRICERATOPS":
			for weapon: String in ["BARBED_JAVELIN", "WAR_CLUB", "STONE_SPEAR", "FLINT_DIRK", "OBSIDIAN_CLEAVER"]:
				leader.equip_loadout(weapon)
				for i in range(3):
					await physics_frame
				_verify_weapon_clearance(leader, animal)
		leader.equip_loadout(original)
		var heading: float = leader.rotation.y
		var aim: Vector2 = player.camera.unproject_position(target.global_position)
		player._attack_cd = 0.0
		player._begin_directional_attack(aim)
		_check(player._chieftain_combat.windup and is_equal_approx(leader.rotation.y, heading), "A saddle swing winds up without turning the %s" % species)
		# Make this a sweeping strike. A stationary cursor defaults to a narrow thrust.
		player._chieftain_combat.move_mouse(Vector2(55.0, 0.0))
		for i in range(110):
			await physics_frame
			if target.hp < 4000.0:
				break
		_check(target.hp < 4000.0, "The chieftain strikes a foot soldier from the %s" % species)
		player._chieftain_combat.cancel()
		player._javelin_cd = 0.0
		var shots: int = _state.projectiles_container.get_child_count()
		player._try_throw_javelin()
		for frame in 20:
			if not player.is_javelin_held():
				break
			await physics_frame
		_check(_state.projectiles_container.get_child_count() == shots + 1 and player._javelin_cd > 0.0, "The chieftain throws from the %s" % species)
		_check(not player.has_solid_melee_weapon_out() and player._can_use_melee(), "Saddle combat owns the weapon on the %s" % species)
		player._chieftain_combat.cancel()
		target.queue_free()
		var start: float = animal.mount_stamina
		player.cam_yaw = 0.0
		_teleport(leader, field + Vector3(0, 0, 14))
		sound.reset_telemetry()
		_hold(KEY_W, true)
		var ridden := 0.0
		for i in range(90):
			await physics_frame
			ridden = maxf(ridden, Vector2(leader.velocity.x, leader.velocity.z).length())
		var resting: float = animal.mount_stamina
		var heavy := Farming.is_large_mount(species)
		var travel_cue := "mount_stomp_heavy" if heavy else "mount_hoof_light"
		_check(sound.get_cue_play_count(travel_cue) > 0, "Normal riding plays the %s travel cue" % species)
		_hold(KEY_SHIFT, true)
		var fastest := 0.0
		for i in range(90):
			await physics_frame
			fastest = maxf(fastest, Vector2(leader.velocity.x, leader.velocity.z).length())
		_check("Galloping" in hud._mount_stamina_label.text, "The %s dock shows an active gallop" % species)
		var gallop_cue := "mount_gallop_heavy" if heavy else "mount_gallop_light"
		_check(sound.get_cue_play_count(gallop_cue) > 0, "Galloping plays the faster %s cue" % species)
		_hold(KEY_SHIFT, false)
		_hold(KEY_W, false)
		print("GALLOP %s %.1f to %.1f m/s, pool %.2f" % [species, ridden, fastest, animal.mount_stamina])
		_check(start == 1.0 and resting == 1.0 and fastest > ridden * 1.25 and animal.mount_stamina < 0.95, "Shift gallops the %s and spends its pool" % species)
		if species == "DEER":
			await _verify_player_mount_recovery(player, leader, animal, hud, field)
		player._try_god_blessing()
		_check(player._blessing_cd == 0.0, "The blessing stays blocked on the %s" % species)
		player.dismount_from(animal)
		animal.queue_free()
		_check(not hud._mount_stamina_row.visible, "The gallop pool leaves the dock on foot")
		for i in range(3):
			await physics_frame
	for unit: CharacterBody3D in followers:
		if is_instance_valid(unit):
			unit.set_physics_process(true)


func _verify_mounted_bow_clearance(leader: CharacterBody3D, animal: Node3D) -> void:
	var trial: Node3D = leader._skinned_trial
	var front := -animal.global_basis.z
	var aim := animal.global_position + front * 14.0 + Vector3.UP * 2.1
	var bow: Node3D = trial._held_bow
	var arrow: Node3D = trial._held_arrow
	var pose: GDScript = trial.BowPose
	for pull: float in [0.0, 0.5, 1.0]:
		trial.pose_hunting_bow(aim, pull, -1.0, true)
		var upper := bow.to_global(pose.LIMB_TIP)
		var lower := bow.to_global(pose.LIMB_TIP * Vector3(1, -1, 1))
		var head: Vector3 = animal.projectile_head_center()
		var clip := Geometry3D.get_closest_point_to_segment(head, lower, upper)
		var nock := arrow.to_global(pose.ARROW_NOCK)
		var tip := arrow.to_global(pose.ARROW_TIP)
		var arrow_contact: Dictionary = animal.projectile_contact(nock, tip)
		var clear: bool = int(arrow_contact.get("zone", -1)) != HitZones.Zone.HEAD
		_check(clip.distance_to(head) > 0.40 and clear,
			"%s draw %.0f%% clears the mount head (bow %.2f m, shaft %s to %s)" % [
				animal.animal_name, pull * 100.0, clip.distance_to(head), animal.to_local(nock), animal.to_local(tip)])
	trial.pose_hunting_bow(aim, -1.0, -1.0, true)


func _verify_weapon_clearance(leader: CharacterBody3D, animal: Node3D) -> void:
	var trial: Node3D = leader._skinned_trial
	var weapon: String = leader.get_equipped_weapon_id()
	if not _check(trial != null and trial.measure_melee_weapon(), "The mounted %s rider has measurable %s geometry" % [animal.animal_name, weapon]):
		return
	var segment: PackedVector3Array = trial.weapon_segment()
	var head: Vector3 = animal.projectile_head_center()
	var head_local := animal.to_local(head)
	var nearest := Geometry3D.get_closest_point_to_segment(head, segment[0], segment[1])
	var shaft := (segment[1] - segment[0]).normalized()
	var upper := segment[1] if segment[1].y > segment[0].y else segment[0]
	var tip := animal.to_local(upper)
	var contact: Dictionary = animal.projectile_contact(segment[0], segment[1])
	_check(absf(shaft.dot(Vector3.UP)) > 0.9 and nearest.distance_to(head) > 0.4
		and (tip.z > head_local.z or absf(tip.x - head_local.x) > 0.5)
		and int(contact.get("zone", -1)) != HitZones.Zone.HEAD,
		"%s cants upright and clears the %s head (%.2f m from head center)" % [
			weapon, animal.animal_name, nearest.distance_to(head)])


func _verify_player_mount_recovery(player: Node, leader: CharacterBody3D, animal: Node3D, hud: Node, field: Vector3) -> void:
	_teleport(leader, field + Vector3(0, 0, 12))
	var drained: float = animal.mount_stamina
	var start := leader.global_position
	_hold(KEY_W, true)
	for i in range(42):
		await physics_frame
	_hold(KEY_W, false)
	_check(_flat(leader.global_position - start) > 1.0 and animal.mount_stamina > drained + 0.015
		and "Recovering" in hud._mount_stamina_label.text, "Normal riding moves and refills the gallop pool")

	var pool: float = animal.mount_stamina
	var colony_button: Button = hud._drawer_links["TRIBE"]
	colony_button.pressed.emit()
	for i in range(24):
		await physics_frame
	_check(hud._drawer_panel.visible and hud.blocks_world_input() and animal.mount_stamina > pool + 0.01,
		"Opening the Colony drawer with its button keeps mounted recovery active")
	_key(root.get_node("Preferences").get_keybind("command_drawer"))
	await process_frame
	pool = animal.mount_stamina
	_key(KEY_M)
	for i in range(24):
		await physics_frame
	_check(hud._world_map.visible and hud.blocks_world_input() and animal.mount_stamina > pool + 0.01,
		"The World Map hotkey opens the map and recovery keeps running")
	_key(KEY_M)
	await process_frame

	_teleport(leader, field)
	leader.velocity = Vector3.ZERO
	leader._mount_steering.heading = 0.0
	var wall := StaticBody3D.new()
	wall.collision_layer = leader.collision_mask
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(12.0, 7.0, 0.6)
	collider.shape = box
	wall.add_child(collider)
	_main.add_child(wall)
	wall.global_position = leader.global_position + Vector3(0, 2, -2.2)
	await physics_frame
	_hold(KEY_W, true)
	_hold(KEY_SHIFT, true)
	for i in range(60):
		await physics_frame
	start = leader.global_position
	animal.mount_stamina = 0.60
	for i in range(36):
		await physics_frame
	_hold(KEY_SHIFT, false)
	_hold(KEY_W, false)
	_check(_flat(leader.global_position - start) < 0.05 and leader.get_slide_collision_count() > 0
		and animal.mount_stamina > 0.61 and not player.is_mount_galloping(),
		"Holding Shift against a solid wall refills stamina without a gallop")
	_main.remove_child(wall)
	wall.queue_free()

	var prefs: Node = root.get_node("Preferences")
	prefs.set_keybind("sprint_gallop", KEY_U)
	prefs.set_keybind("interact", KEY_Y)
	_check("[U] Gallop  ·  [Y] Dismount" in hud._blessing_label.text,
		"The mounted hint updates to the rebound keys immediately")
	animal.mount_stamina = 0.08
	_hold(KEY_W, true)
	_hold(KEY_U, true)
	for i in range(20):
		await physics_frame
	_check("Tired" in hud._mount_stamina_label.text and not player.is_mount_galloping() and animal.mount_stamina > 0.08,
		"A tired mount recovers while holding the rebound gallop key")
	_hold(KEY_U, false)
	animal.mount_stamina = 0.60
	_hold(KEY_SHIFT, true)
	for i in range(24):
		await physics_frame
	_hold(KEY_SHIFT, false)
	_check(animal.mount_stamina > 0.61, "Shift no longer gallops after rebinding")
	pool = animal.mount_stamina
	_hold(KEY_U, true)
	for i in range(24):
		await physics_frame
	_check(animal.mount_stamina < pool and player.is_mount_galloping(), "The rebound key gallops while riding")
	_hold(KEY_U, false)
	_hold(KEY_W, false)
	prefs.reset_keybinds()


func _hold(code: Key, pressed: bool) -> void:
	Harness.hold_key(_held, code, pressed)


func _keep_held_keys() -> void:
	Harness.keep_held_keys(_held)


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


func _clear_wildlife(field: Vector3) -> void:
	for wild: Node3D in _state.spatial_index.query_wildlife_in_radius(field, 60.0):
		if wild.owner_faction < 0:
			wild.queue_free()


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
