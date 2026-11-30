extends SceneTree
## O11 live cavalry and husbandry through the Colony drawer, squad AI, midnight and v5.

const Farming = preload("res://scripts/core/farming_rules.gd")
const Upkeep = preload("res://scripts/core/colony_upkeep.gd")
const Save = preload("res://scripts/core/campaign_save.gd")
const PROBE := "user://riding-drill-v5.json"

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
