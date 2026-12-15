extends SceneTree
## Job 32 review: the EmberChief and the Brine recruit in game, in the Creator look (dark skin, ochre mask) and the
## ash-grey uniform, beside an adult Crag-Born Broad tribesman at gameplay scale. Writes a front lineup, a gameplay-
## distance view and two face crops to --out-dir. Run it before and after a pilot swap with the same arguments.
## Scratch output only.
##
## & "$env:TEMP\cfo10w30\run-case.ps1" -Id <id> -Project <checkout> -QuitFrames 60000 `
##   -Script res://scripts/tools/capture_ember_brine.gd -CaseArgs @('--ember-brine', '--brine-id=32001', '--out-dir=<abs dir>')

const Harness = preload("res://scripts/tools/verify_harness.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const PROFILE := {"body_variant": "broad", "skin_tone": "dark", "face_preset": "ochre_mask", "tribal_attire": "ash_grey"}
const RECRUIT := 32001
const SPACING := 2.0

var _out_dir := ""
var _failed := false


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
	var state: Node = root.get_node("GameState")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	if not state.start_new_campaign("Ena", "Ember", data.Lineage.CRAG_BORN, Layout.DEFAULT_ID, true, 0, false, PROFILE):
		push_error("FAIL Start campaign")
		quit(1)
		return
	for frame in 30:
		await process_frame
	state.time_of_day = 13.0
	var leader: Node3D = state.get_faction_leader(0)
	var faction: Node = state.faction_controllers[0]
	var base: Vector3 = leader.global_position
	var recruit: Node3D = faction.spawn_colonist(base, data.Lineage.FEN_TIDAL, data.Gender.FEMALE, data.Role.FORAGER,
		false, false, false, "Brine", "", {"body_variant": "twin_knots", "unit_id": RECRUIT})
	var reference: Node3D = faction.spawn_colonist(base, data.Lineage.CRAG_BORN, data.Gender.MALE, data.Role.FORAGER,
		false, false, false, "Reference", "", {"body_variant": "broad"})
	for frame in 20:
		await process_frame
	# Freeze the world first so the AI cannot turn or walk anyone, then pose each unit by hand: facing the camera
	# (+Z, since units face -Z), the idle clip at a fixed time, and only the body rig showing (no ring or bar).
	paused = true
	var field = state._terrain_cache.heightfield
	var row := [leader, recruit, reference]
	for i in row.size():
		var unit: Node3D = row[i]
		var x := base.x + SPACING * (i - 1)
		unit.global_position = Vector3(x, field.height_at(Vector2(x, base.z)), base.z)
		unit.rotation = Vector3(0.0, PI, 0.0)
		var rig = unit._skinned_trial
		for child in unit.get_children():
			if child is Node3D and child != rig:
				(child as Node3D).visible = false
		var player: AnimationPlayer = rig._animation
		player.play(rig._idle_clip)
		player.seek(0.4, true)
		var body := (rig.get_child(0) as Node).find_child("TribesmanMesh", true, false) as MeshInstance3D
		print(unit.name, " pilot=", body.get_meta("pilot_body", ""), " look=", rig.look_key, " attire=", rig._attire,
			" paint=", body.mesh.get_meta("face_paint_triangles", 0), " vertices=",
			body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size())
	for layer in root.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var camera := Camera3D.new()
	camera.fov = 30.0
	root.add_child(camera)
	camera.process_mode = Node.PROCESS_MODE_ALWAYS
	var ground_y: float = field.height_at(Vector2(base.x, base.z))
	var mid := Vector3(base.x, ground_y, base.z)
	camera.make_current()
	await _shot(camera, mid + Vector3(0.0, 1.1, 8.5), mid + Vector3(0.0, 0.95, 0.0), "lineup-front")
	await _shot(camera, mid + Vector3(4.5, 5.5, 10.0), mid + Vector3(0.0, 0.9, 0.0), "lineup-gameplay")
	camera.fov = 22.0
	for pair in [[leader, "face-emberchief"], [recruit, "face-brine"]]:
		var at: Vector3 = (pair[0] as Node3D).global_position
		await _shot(camera, at + Vector3(0.0, 1.62, 2.2), at + Vector3(0.0, 1.62, 0.0), pair[1])
	if not _failed:
		print("EMBER BRINE CAPTURE COMPLETE (4 captures)")
	quit(1 if _failed else 0)


func _shot(camera: Camera3D, from: Vector3, target: Vector3, name: String) -> void:
	camera.global_position = from
	camera.look_at(target, Vector3.UP)
	for frame in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(_out_dir.path_join(name + ".png")) != OK:
		push_error("FAIL Could not save " + name)
		_failed = true
