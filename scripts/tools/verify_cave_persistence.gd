extends SceneTree
## Hollow Jaw Phase 6 sign-off: the expedition's progress survives warm (F10) and cold (title Continue) v5 loads,
## both inside the cave after victory and outside after retreating by the shortcut. Drives the live title, mouth
## Interact, the mural, the guardian's defeat, the offering, the shortcut exit, F9 and F10. Checks the defeat,
## offering, Chronicle and shortcut flags each time, and that a reload neither repeats a reward nor respawns the
## guardian. With --capture-review it also writes the two Owner playtest C checkpoints.

const Layout = preload("res://scripts/systems/hollow_jaw_layout.gd")
const Dressing = preload("res://scripts/systems/hollow_jaw_dressing.gd")
const SAVE_PATH := "user://christ_fallow_save.json"
const APPROACH := Vector3(18.9, 0.04, -54.8)
const BONE_HALL := Vector3(1.0, 0.04, 16.0)

var state: Node
var preferences: Node
var title: Node
var out_dir := ""
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/") or FileAccess.file_exists(SAVE_PATH):
		push_error("Use run-case.ps1 with an isolated empty save slot.")
		quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out-dir=") and "--capture-review" in OS.get_cmdline_user_args():
			out_dir = argument.trim_prefix("--out-dir=")
	state = root.get_node("GameState")
	preferences = root.get_node("Preferences")
	title = (load("res://scenes/ui/title_screen.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await process_frame
	title._begin_campaign(false, "Ira", "Low Stone", GameData.Lineage.CRAG_BORN)
	if not _check(await _wait_for_campaign(), "Title starts the campaign and finishes loading"):
		_finish()
		return
	state.skip_awakening_guide()
	var leader: CharacterBody3D = state.get_faction_leader(0)
	var cave: Node = state.world_node.cave_expedition
	leader.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id": "WOOD_SHIELD"})
	var exterior: Vector3 = cave.safe_exterior_arrival()
	await _stand_at_mouth(leader, cave, exterior)
	if not out_dir.is_empty():
		# Owner playtest C, checkpoint 1: the original mouth with the outdoor spear and shield.
		_check(state.save_game(out_dir.path_join("hollow-jaw-mouth.json")), "Wrote the playtest checkpoint at the original mouth")
	_press(preferences.get_keybind("interact"))
	await _steps(4)
	if not _check(cave.is_active() and cave.torch_lit, "Interact at the mouth enters Hollow Jaw with the torch lit"):
		_finish()
		return
	if not out_dir.is_empty():
		# Checkpoint 2: the shrine approach, guardian alive, torch lit.
		cave._teleport(leader, cave.INTERIOR_ORIGIN + APPROACH, state.player_controller)
		await _steps(6)
		_check(state.save_game(out_dir.path_join("shrine-approach.json")), "Wrote the playtest checkpoint at the shrine approach")

	# Progress: the entrance mural's Chronicle discovery, the guardian's defeat, the offering and the open shortcut.
	var mural: Array = Dressing.MURALS[0]
	cave._teleport(leader, cave.INTERIOR_ORIGIN + _floor(mural[5]), state.player_controller)
	await _steps(3)
	_press(preferences.get_keybind("interact"))
	await _steps(2)
	_check(cave.discovery_claimed and _chronicle("cave_discovery") == 1, "Reading the entrance mural adds one Chronicle discovery")
	var bear: Node = cave._find_cave_actor(cave.SHRINE_BOSS_ID)
	if not _check(is_instance_valid(bear), "The guardian waits in the Shrine Cavern"):
		_finish()
		return
	bear.take_damage(bear.max_hp * 5.0, leader, 0)
	await _steps(4)
	cave._teleport(leader, cave.INTERIOR_ORIGIN + Layout.SHRINE + Vector3.UP * 0.035, state.player_controller)
	await _steps(3)
	var flint: float = state.factions[0]["resources"]["flint"]
	_press(preferences.get_keybind("interact"))
	await _steps(2)
	_press(preferences.get_keybind("interact"))
	await _steps(2)
	var rewarded: float = state.factions[0]["resources"]["flint"]
	_check(cave.shrine_claimed and is_equal_approx(rewarded, flint + cave.SHRINE_FLINT_REWARD) and _chronicle("cave_shrine") == 1,
		"Victory and the offering grant the flint once and add one Chronicle entry")
	_check_progress("Live run", true, rewarded)

	# Warm load inside: save beside the shrine, scramble the live progress, and F10 restores it.
	cave._teleport(leader, cave.INTERIOR_ORIGIN + APPROACH, state.player_controller)
	await _steps(3)
	var saved_inside := leader.global_position
	_press(KEY_F9)
	await _steps(2)
	var saved: Dictionary = _saved_cave()
	_check(saved.get("active") == true and saved.get("shrine_claimed") == true and saved.get("discovery_claimed") == true
		and cave.SHRINE_BOSS_ID in saved.get("defeated_encounters", []), "F9 inside writes the defeat, offering and discovery flags")
	_scramble(cave, leader, BONE_HALL)
	_press(KEY_F10)
	await _steps(6)
	_check_inside(saved_inside, rewarded, "Warm F10 inside")

	# Cold load inside: tear down to the title and Continue.
	if not await _cold_continue("inside"):
		_finish()
		return
	_check_inside(saved_inside, rewarded, "Cold Continue inside")
	await _no_repeat_rewards(rewarded, "after the cold load inside")

	# Retreat by the shortcut, save outside, and reload both ways.
	leader = state.get_faction_leader(0)
	cave = state.world_node.cave_expedition
	var through := ((Layout.SHORTCUT - Layout.SHORTCUT_GATE) * Vector3(1, 0, 1)).normalized()
	cave._teleport(leader, cave.INTERIOR_ORIGIN + Layout.SHORTCUT - through * 0.4 + Vector3.UP * 0.04, state.player_controller)
	await _steps(4)
	_press(preferences.get_keybind("interact"))
	await _steps(12)
	_check(not cave.is_active() and _near(leader.global_position, exterior, 1.5) and leader.get_equipped_offhand_id() == "WOOD_SHIELD",
		"The shortcut returns to the mouth with the shield back in hand")
	var saved_outside := leader.global_position
	_press(KEY_F9)
	await _steps(2)
	saved = _saved_cave()
	_check(saved.get("active") == false and saved.get("shrine_claimed") == true and cave.SHRINE_BOSS_ID in saved.get("defeated_encounters", []),
		"F9 after the retreat writes an inactive expedition that keeps its flags")
	_scramble(cave, leader, Vector3.INF)
	leader.global_position = saved_outside + Vector3(6.0, 0.0, 6.0)
	state.spatial_index.update_unit(leader)
	_press(KEY_F10)
	await _steps(6)
	_check_outside(saved_outside, rewarded, "Warm F10 outside")
	if not await _cold_continue("outside"):
		_finish()
		return
	_check_outside(saved_outside, rewarded, "Cold Continue outside")

	# Re-entering after the cold load finds the cave as it was left.
	leader = state.get_faction_leader(0)
	cave = state.world_node.cave_expedition
	await _stand_at_mouth(leader, cave, exterior)
	_press(preferences.get_keybind("interact"))
	await _steps(4)
	_check(cave.is_active() and not _guardian_alive(cave), "Re-entry after the cold load keeps the guardian defeated")
	_check_progress("Re-entry", true, rewarded)
	await _no_repeat_rewards(rewarded, "after re-entry")
	_finish()


func _stand_at_mouth(leader: CharacterBody3D, cave: Node, exterior: Vector3) -> void:
	leader.global_position = exterior + Vector3.UP * 0.05
	leader.velocity = Vector3.ZERO
	state.spatial_index.update_unit(leader)
	for frame in 250:
		await physics_frame
		if cave.can_enter(leader, state.player_controller) and state.world_node.landing_ready(exterior):
			break


## Clears the live expedition flags, the Chronicle and the flint, and moves the chieftain, so a load must bring them back.
func _scramble(cave: Node, leader: CharacterBody3D, inside: Vector3) -> void:
	cave.shrine_claimed = false
	cave.discovery_claimed = false
	cave.defeated_encounters.clear()
	state.world_history.entries.clear()
	state.factions[0]["resources"]["flint"] = 0.0
	if inside.is_finite():
		cave._teleport(leader, cave.INTERIOR_ORIGIN + inside, state.player_controller)


func _cold_continue(where: String) -> bool:
	state.title_requested.emit()
	for frame in 240:
		await process_frame
		if not state.game_active and not title._continue.disabled and not title._launching:
			break
	_check(not state.game_active and not title._continue.disabled, "The title offers Continue after leaving the campaign %s" % where)
	title._continue.pressed.emit()
	if not _check(await _wait_for_campaign(), "Continue mounts the saved campaign %s" % where):
		return false
	for frame in 30:
		await physics_frame
	return true


func _check_inside(at: Vector3, flint: float, path: String) -> void:
	var leader: Node3D = state.get_faction_leader(0)
	var cave: Node = state.world_node.cave_expedition
	_check(cave.is_active() and cave.torch_lit and _near(leader.global_position, at, 1.0) and leader.get_equipped_offhand_id() == "TORCH",
		"%s resumes beside the shrine with the torch lit" % path)
	_check(not _guardian_alive(cave), "%s keeps the guardian defeated" % path)
	_check_progress(path, true, flint)


func _check_outside(at: Vector3, flint: float, path: String) -> void:
	var leader: Node3D = state.get_faction_leader(0)
	var cave: Node = state.world_node.cave_expedition
	_check(not cave.is_active() and _near(leader.global_position, at, 1.0) and leader.get_equipped_offhand_id() == "WOOD_SHIELD"
		and not cave.is_cave_position(leader.global_position), "%s resumes at the mouth with the shield" % path)
	_check_progress(path, false, flint)


## The defeat, offering, discovery and Chronicle flags, the flint total, and, when the interior is built, the shortcut.
func _check_progress(path: String, inside: bool, flint: float) -> void:
	var cave: Node = state.world_node.cave_expedition
	_check(cave.defeated_encounters.has(cave.SHRINE_BOSS_ID) and cave.shrine_claimed and cave.discovery_claimed,
		"%s keeps the defeat, offering and discovery flags" % path)
	var shrine_entry := false
	for entry: Dictionary in state.world_history.recent(20):
		shrine_entry = shrine_entry or str(entry.get("summary", entry.get("text", ""))).contains("painted shrine")
	_check(_chronicle("cave_discovery") == 1 and _chronicle("cave_shrine") == 1 and shrine_entry,
		"%s keeps exactly one Chronicle discovery and one shrine entry" % path)
	_check(is_equal_approx(float(state.factions[0]["resources"]["flint"]), flint), "%s keeps the flint total (%.0f)" % [path, flint])
	if inside:
		var interior: Node3D = cave._interior
		var gate := interior.get_node("ShortcutStoneCollision") as StaticBody3D
		var seal := interior.find_child("Seal", true, false) as Node3D
		var offering := interior.find_child("OfferingFlint", true, false) as Node3D
		_check(gate.collision_layer == 0 and (seal == null or not seal.visible) and interior.get_node("ShrineReturnLight").visible
			and (offering == null or not offering.visible), "%s keeps the shortcut open, lit and the plinth empty" % path)


## Interact at the shrine and the mural again: no second offering, flint or Chronicle entry.
func _no_repeat_rewards(flint: float, path: String) -> void:
	var leader: CharacterBody3D = state.get_faction_leader(0)
	var cave: Node = state.world_node.cave_expedition
	cave._teleport(leader, cave.INTERIOR_ORIGIN + Layout.SHRINE + Vector3.UP * 0.035, state.player_controller)
	await _steps(3)
	_press(preferences.get_keybind("interact"))
	await _steps(2)
	var mural: Array = Dressing.MURALS[0]
	cave._teleport(leader, cave.INTERIOR_ORIGIN + _floor(mural[5]), state.player_controller)
	await _steps(3)
	_press(preferences.get_keybind("interact"))
	await _steps(2)
	_check(is_equal_approx(float(state.factions[0]["resources"]["flint"]), flint) and _chronicle("cave_shrine") == 1
		and _chronicle("cave_discovery") == 1, "Interacting again %s repeats no reward or Chronicle entry" % path)


func _guardian_alive(cave: Node) -> bool:
	var bear: Node = cave._find_cave_actor(cave.SHRINE_BOSS_ID)
	return is_instance_valid(bear) and bear.get("is_dead") != true


func _chronicle(kind: String) -> int:
	var count := 0
	for entry: Dictionary in state.world_history.entries:
		if str(entry.get("kind", "")) == kind:
			count += 1
	return count


func _saved_cave() -> Dictionary:
	var json: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	return (json as Dictionary).get("cave_expedition", {}) if json is Dictionary else {}


func _floor(at: Vector3) -> Vector3:
	return Vector3(at.x, Layout.floor_y(Vector2(at.x, at.z)) + 0.04, at.z)


func _near(a: Vector3, b: Vector3, reach: float) -> bool:
	return Vector2(a.x - b.x, a.z - b.z).length() <= reach


func _wait_for_campaign() -> bool:
	var deadline := Time.get_ticks_msec() + 120000
	while title._launching and Time.get_ticks_msec() < deadline:
		await process_frame
	for frame in 8:
		await process_frame
	return not title._launching and state.game_active == true and is_instance_valid(state.get_faction_leader(0))


func _steps(count: int) -> void:
	for i in count:
		await physics_frame


func _press(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func _check(ok: bool, label: String) -> bool:
	checks += 1
	if ok:
		print("PASS " + label)
	else:
		failures += 1
		push_error("FAIL " + label)
	return ok


func _finish() -> void:
	if is_instance_valid(title):
		root.remove_child(title)
		title.queue_free()
	if failures == 0:
		print("CAVE PERSISTENCE VERIFICATION PASSED (%d checks)" % checks)
	else:
		push_error("CAVE PERSISTENCE VERIFICATION FAILED (%d of %d failed)" % [failures, checks])
	quit(1 if failures else 0)
