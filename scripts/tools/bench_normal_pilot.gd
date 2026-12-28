extends SceneTree
## Render-only load test for animated, equipped rigs. Run with -Realtime.
var folder := ""
var failures := 0
var camera: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL " + label)


func _photo(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	if not folder.is_empty():
		_check(root.get_texture().get_image().save_png(folder.path_join(label + ".png")) == OK, label)


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			folder = arg.trim_prefix("--out-dir=")
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("b4afa1")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffeed8")
	env.ambient_light_energy = 0.62
	world.environment = env
	root.add_child(world)
	for angle in [Vector3(-38, 145, 0), Vector3(-24, -40, 0)]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = angle
		sun.light_energy = 1.45 if angle.y > 0 else 0.78
		root.add_child(sun)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(0, 1, -5)
	root.add_child(camera)
	camera.look_at(Vector3.UP)
	var factory := root.get_node("MeshFactory")
	var rigs := []
	var pilot := "--normal-chief" in OS.get_cmdline_user_args()
	for count in [60,1500]:
		var cols := 10 if count==60 else 50
		var rows: int = count/cols
		camera.size = cols * 1.96
		camera.position = Vector3(0,80,-66)
		camera.look_at(Vector3.UP)
		for i in count:
			var rig = load("res://scripts/entities/crag_born_trial.gd").new()
			root.add_child(rig)
			rig.position = Vector3((i%cols-(cols-1)*0.5)*1.9,0,(i/cols-(rows-1)*0.5)*1.85)
			rig.rotation.y = PI if i < count/2 else 0.0
			if not rig.setup_kit(factory, Color("a85936") if i<count/2 else Color("3659a8"), "broad","LEADER",preload("res://scripts/core/game_data.gd").Lineage.CRAG_BORN):
				quit(1)
				return
			rig.equip_gear(factory,"STONE_SPEAR","OBSIDIAN_PLATE",3,{"equipped_head_id":"BONE_HELM","equipped_legs_id":"OBSIDIAN_GREAVES","equipped_feet_id":"RIDGE_STRIDERS"})
			rig.set_rig_scale(rig._base_scale*Vector3(-1,1,1))
			if i==0:
				var body: MeshInstance3D = rig.find_child("TribesmanMesh",true,false)
				print("BASE ",body.mesh.get_faces().size()/3," pilot=",pilot)
				if pilot:
					_check(rig._normal_source.get_faces().size()==8492*3 and body.mesh.get_faces().size()<=8492*3,"base")
				else:
					_check(body.mesh.get_faces().size()==1894*3,"base")
			rigs.append(rig)
			if i%100==99:
				await process_frame
		var samples := []
		var last := Time.get_ticks_usec()
		for f in 225:
			for rig in rigs:
				rig.update_action("WALK",2.0,1.0/60,false)
			await process_frame
			var now := Time.get_ticks_usec()
			if f>=45:
				samples.append((now-last)/1000.0)
			last=now
		samples.sort()
		print("CROWD ",count," median_ms=",samples[90]," p95_ms=",samples[170]," prims=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," objects=",Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		await _photo(str(count))
		for rig in rigs:
			root.remove_child(rig)
			rig.queue_free()
		rigs.clear()
		await process_frame
	print("CROWD VERIFICATION ", "PASSED" if failures==0 else "FAILED")
	quit(0 if failures==0 else 1)
