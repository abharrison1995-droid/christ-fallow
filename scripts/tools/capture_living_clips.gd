extends SceneTree
## Job 34 review: the A3 living clips in game beside a standing adult Crag-Born tribesman at gameplay scale. Writes
## a carry row (standing with wood, walking with wood, setting it down, picking it up), the hearth ring (sit, talk,
## listen) and the bed (lying down, asleep), each close and at gameplay distance, to --out-dir. Runs unchanged on a
## checkout without the A3 clips, so the same arguments give the before view. Scratch output only.
##
## & "$env:TEMP\cfo10w30\run-case.ps1" -Id <id> -Project <checkout> -QuitFrames 60000 `
##   -Script res://scripts/tools/capture_living_clips.gd -CaseArgs @('--out-dir=<abs dir>')

const Harness = preload("res://scripts/tools/verify_harness.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const CarryLoad = preload("res://scripts/entities/carry_load.gd")

var _out_dir := ""
var _failed := false
var _state: Node
var _field
var _has_a3 := false
var _carry_script: Script


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out_dir = arg.trim_prefix("--out-dir=")
	_run.call_deferred()


func _run() -> void:
	if not Harness.isolated_user_data() or not _out_dir.is_absolute_path() \
			or DirAccess.make_dir_recursive_absolute(_out_dir) != OK:
		push_error("FAIL Use isolated application data and a writable --out-dir")
		quit(1)
		return
	root.size = Vector2i(1920, 1080)
	var data: Node = root.get_node("GameData")
	_state = root.get_node("GameState")
	root.add_child(load("res://scenes/main.tscn").instantiate())
	await process_frame
	if not _state.start_new_campaign("Ena", "Living", data.Lineage.CRAG_BORN, Layout.DEFAULT_ID, true, 3012):
		push_error("FAIL Start campaign")
		quit(1)
		return
	for frame in 30:
		await process_frame
	_state.time_of_day = 13.0
	_carry_script = load("res://scripts/entities/carry_load.gd")
	_has_a3 = _carry_script.get_script_constant_map().has("HANDLING")
	var leader: Node3D = _state.get_faction_leader(0)
	var faction: Node = _state.faction_controllers[0]
	var base: Vector3 = leader.global_position + Vector3(0.0, 0.0, 8.0)
	var units: Array[Node3D] = []
	for i in 9:
		units.append(faction.spawn_colonist(base + Vector3(i, 0, 0), data.Lineage.CRAG_BORN, data.Gender.MALE,
			data.Role.FORAGER, false, false, false, "Villager%d" % i, "", {"body_variant": "broad"}) as Node3D)
	for frame in 20:
		await process_frame
	paused = true
	_field = _state._terrain_cache.heightfield
	leader.visible = false
	for unit in units:
		for child in unit.get_children():
			if child is Node3D and child != unit._skinned_trial:
				(child as Node3D).visible = false
	for layer in root.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var camera := Camera3D.new()
	camera.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(camera)
	camera.make_current()

	# Carry row, facing the camera (+Z): reference, standing with wood, walking with wood, setting down, picking up.
	var row := [[units[0], "", "", 0.0, ""], [units[1], "", "wood", 0.0, ""], [units[2], "", "wood", 1.3, ""],
		[units[3], "", "", 0.0, "SET_BUNDLE_DOWN"], [units[4], "", "", 0.0, "PICK_UP_BUNDLE"]]
	for i in row.size():
		_place(row[i][0], base + Vector3(1.6 * (i - 2), 0.0, 0.0), PI)
		_pose(row[i][0], row[i][1], row[i][2], row[i][3], row[i][4])
	var carry_mid := _ground(base)
	camera.fov = 30.0
	await _shot(camera, carry_mid + Vector3(0.0, 1.0, 9.0), carry_mid + Vector3(0.0, 0.8, 0.0), "carry-front")
	await _shot(camera, carry_mid + Vector3(9.0, 1.0, 0.5), carry_mid + Vector3(0.0, 0.8, 0.0), "carry-side")
	await _shot(camera, carry_mid + Vector3(4.5, 6.0, 11.0), carry_mid + Vector3(0.0, 0.8, 0.0), "carry-gameplay")

	# Hearth ring of 3.1 m (the game's HEARTH_SEAT ring) around a fire point, with the reference standing behind.
	var fire := base + Vector3(0.0, 0.0, 14.0)
	var seats := [[units[5], "RELAX_SIT"], [units[6], "RELAX_TALK"], [units[7], "RELAX_LISTEN"]]
	for i in seats.size():
		var angle := PI * (0.15 + 0.35 * i)
		var at: Vector3 = fire + Vector3(cos(angle), 0.0, sin(angle)) * 3.1
		_place(seats[i][0], at, atan2(at.x - fire.x, at.z - fire.z))
		_pose(seats[i][0], seats[i][1], "", 0.0, "")
	_place(units[0], fire + Vector3(-3.2, 0.0, 1.6), PI * 0.5)
	_pose(units[0], "", "", 0.0, "")
	var fire_g := _ground(fire)
	await _shot(camera, fire_g + Vector3(0.0, 0.9, -6.5), fire_g + Vector3(0.0, 0.6, 1.5), "hearth-low")
	await _shot(camera, fire_g + Vector3(-5.0, 7.0, -8.0), fire_g + Vector3(0.0, 0.5, 1.5), "hearth-gameplay")

	# Bed: lying down part way, and asleep, beside the standing reference.
	var bed := base + Vector3(0.0, 0.0, 26.0)
	_place(units[8], bed, PI * 0.5)
	_pose(units[8], "RELAX_SLEEP", "", 0.0, "")
	_place(units[1], bed + Vector3(0.0, 0.0, 2.4), PI * 0.5)
	_pose(units[1], "", "", 0.0, "LIE_DOWN")
	_place(units[0], bed + Vector3(-2.2, 0.0, 1.2), PI)
	_pose(units[0], "", "", 0.0, "")
	var bed_g := _ground(bed + Vector3(0.0, 0.0, 1.2))
	await _shot(camera, bed_g + Vector3(0.0, 0.7, 7.5), bed_g + Vector3(0.0, 0.5, 0.0), "bed-low")
	await _shot(camera, bed_g + Vector3(4.0, 6.0, 8.0), bed_g + Vector3(0.0, 0.4, 0.0), "bed-gameplay")
	if not _failed:
		print("LIVING CLIPS CAPTURE COMPLETE (7 captures, A3 %s)" % _has_a3)
	quit(1 if _failed else 0)


func _ground(at: Vector3) -> Vector3:
	return Vector3(at.x, _field.height_at(Vector2(at.x, at.z)), at.z)


func _place(unit: Node3D, at: Vector3, yaw: float) -> void:
	unit.global_position = _ground(at)
	unit.rotation = Vector3(0.0, yaw, 0.0)
	# The visuals read speed from position changes too: a teleport must not look like a stride.
	unit._last_anim_pos = unit.global_position


## Poses one unit through the game's own animation path: a relax state, cargo, a walk speed or a handling emote. A
## one-shot is frozen part way: 0.55 s into SetBundleDown (wood still in the hands), 0.7 s into PickUpBundle (rising)
## and 0.75 s into LieDown.
func _pose(unit: Node3D, relax: String, cargo: String, speed: float, emote: String) -> void:
	unit.relax_activity = relax
	unit._carry_type = cargo
	unit._carry_amount = 4.0 if not cargo.is_empty() else 0.0
	unit.velocity = -unit.global_basis.z * speed
	unit.village_emote = ""
	unit.village_emote_seconds = 0.0
	var at := 0.0
	if not emote.is_empty():
		var lengths := {"SET_BUNDLE_DOWN": [1.2, 0.55], "PICK_UP_BUNDLE": [1.0, 0.7], "LIE_DOWN": [1.5, 0.75]}
		at = float(lengths[emote][1])
		unit.village_emote = emote
		unit.village_emote_seconds = float(lengths[emote][0]) - at
		if "_handled_load" in unit:
			unit._handled_load = "wood"
	var rig = unit._skinned_trial
	rig._current_clip = &""
	unit._update_procedural_animation(0.016)
	var player: AnimationPlayer = rig._animation
	player.advance(0.6)
	player.seek(at if not emote.is_empty() else 1.1, true)
	if _has_a3:
		_carry_script.call("follow_hands", unit, rig._skeleton, false, not relax.is_empty())
	print("POSE ", unit.unit_name, " relax=", relax, " cargo=", cargo, " emote=", emote, " clip=", rig._current_clip,
		" bundle=", unit.get_node_or_null(CarryLoad.NODE) != null)


func _shot(camera: Camera3D, from: Vector3, target: Vector3, name: String) -> void:
	camera.global_position = from
	camera.look_at(target, Vector3.UP)
	for frame in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(_out_dir.path_join(name + ".png")) != OK:
		push_error("FAIL Could not save " + name)
		_failed = true
