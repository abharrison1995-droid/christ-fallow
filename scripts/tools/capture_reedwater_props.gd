extends SceneTree
## Reedwater Shore review (14 Dec): the eight pack 08 props in a row on flat ground, viewed from their +Z working
## faces, each with the adult Crag-Born Broad at its 1.00 lineage scale as the reference. Writes one lineup PNG and
## one top view to --out-dir. Scratch output only.
##
## & "$env:TEMP\cfo10w30\run-case.ps1" -Id <id> -Project <checkout> -QuitFrames 60000 `
##   -Script res://scripts/tools/capture_reedwater_props.gd -CaseArgs @('--out-dir=<abs dir>')

const PROPS := ["rush_loom", "pounding_block", "herb_shelves", "seed_hampers", "water_sling", "coil_bench", "fuel_bay",
	"dugout_cradle"]
const ROOT := "res://assets/models/environment/settlement/"
const REFERENCE := "res://assets/models/characters/lineages/crag_born/crag_born_broad.glb"
const SPACING := 4.2

var _out_dir := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out_dir = arg.trim_prefix("--out-dir=")
	_run.call_deferred()


func _run() -> void:
	if not _out_dir.is_absolute_path() or DirAccess.make_dir_recursive_absolute(_out_dir) != OK:
		push_error("FAIL Set a writable --out-dir")
		quit(1)
		return
	root.size = Vector2i(1920, 1080)
	var stage := Node3D.new()
	root.add_child(stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("cfc3a8")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.82, 0.76)
	env.environment.ambient_light_energy = 0.55
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	stage.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60.0, 30.0)
	ground.mesh = plane
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color("b9a477")
	ground.material_override = ground_mat
	stage.add_child(ground)
	var start := -SPACING * (PROPS.size() - 1) * 0.5
	var placed := 0
	for i in PROPS.size():
		var x := start + SPACING * i
		var scene := load(ROOT + PROPS[i] + ".glb") as PackedScene
		if scene == null:
			push_error("FAIL %s loads" % PROPS[i])
			continue
		var prop := scene.instantiate() as Node3D
		prop.position = Vector3(x, 0.0, 0.0)
		stage.add_child(prop)
		var person := (load(REFERENCE) as PackedScene).instantiate() as Node3D
		person.position = Vector3(x + 1.6, 0.0, 0.9)
		person.rotation_degrees.y = 180.0
		stage.add_child(person)
		var label := Label3D.new()
		label.text = PROPS[i].replace("_", " ")
		label.font_size = 48
		label.pixel_size = 0.006
		label.modulate = Color("2b241e")
		label.outline_size = 0
		label.position = Vector3(x, 0.02, 2.4)
		label.rotation_degrees.x = -90.0
		stage.add_child(label)
		placed += 1
	var camera := Camera3D.new()
	camera.fov = 30.0
	stage.add_child(camera)
	camera.position = Vector3(0.0, 11.0, 34.0)
	camera.look_at(Vector3(0.0, 0.6, 0.0), Vector3.UP)
	camera.make_current()
	await _shot("reedwater-lineup")
	camera.position = Vector3(0.0, 40.0, 4.0)
	camera.look_at(Vector3(0.0, 0.0, 0.5), Vector3.UP)
	await _shot("reedwater-top")
	if placed == PROPS.size():
		print("REEDWATER CAPTURE COMPLETE (%d props, 2 captures)" % placed)
	quit(0 if placed == PROPS.size() else 1)


func _shot(name: String) -> void:
	for frame in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(_out_dir.path_join(name + ".png")) != OK:
		push_error("FAIL Could not save " + name)
