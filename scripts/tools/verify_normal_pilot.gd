extends SceneTree
## Compare the default and --normal-chief rigs through identical poses and gear.
const IDS := ["HIDE_HOOD", "BONE_HELM", "OBSIDIAN_HELM"]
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
	camera.size = 5.1
	var rigs := []
	var pilot := "--normal-chief" in OS.get_cmdline_user_args()
	var factory := root.get_node("MeshFactory")
	for i in 5:
		var rig = load("res://scripts/entities/crag_born_trial.gd").new()
		root.add_child(rig)
		rig.position.x = (2-i)*1.02
		var ready: bool = rig.setup_kit(factory, Color("a85936"), "broad", "LEADER", preload("res://scripts/core/game_data.gd").Lineage.CRAG_BORN, "", false, "" if i == 0 else "hearth_ochre", ["pale","light","natural","deep","dark"][i], ["bare","ochre_mask","ash_brow","charcoal_jaw","clay_split"][i])
		_check(ready,"rig")
		if not ready:
			continue
		rig.set_rig_scale(rig._base_scale * Vector3(-1,1,1))
		if i >= 2:
			rig.equip_gear(factory,"STONE_SPEAR","OBSIDIAN_PLATE",3,{"equipped_head_id":IDS[i-2],"equipped_legs_id":"OBSIDIAN_GREAVES","equipped_feet_id":"RIDGE_STRIDERS"})
		else:
			rig.equip_gear(factory,"UNARMED","NONE",1,{})
		var body: MeshInstance3D = rig.find_child("TribesmanMesh",true,false)
		var total := 0
		for mesh: MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
			if mesh.is_visible_in_tree():
				total += mesh.mesh.get_faces().size()/3
		print("FIT ",i," base ",body.mesh.get_faces().size()/3," visible ",total," paint ",body.mesh.get_meta("face_paint_triangles")," bounds ",body.mesh.get_aabb())
		if pilot:
			_check(rig._normal_source.get_faces().size() == 8492 * 3, "pilot source")
			var active_tris := body.mesh.get_faces().size() / 3
			if i == 0:
				_check(active_tris == 8492, "pilot bare")
			elif i == 1:
				_check(active_tris < 8492 and active_tris > 7800, "pilot chest mask")
			else:
				_check(active_tris < 8200 and active_tris > 7000, "pilot head+chest mask")
		else:
			_check(body.mesh.get_faces().size() == 1894 * 3, "pilot")
		_check(i==0 or body.mesh.get_meta("face_paint_triangles")>0,"paint")
		rigs.append(rig)
	for clip in ["Idle","GuardIdle","GuardWalk","Walk","Work","Attack","ga/Work_Harvest","ga/Work_Woodchop"]:
		for rig in rigs:
			var anim: AnimationPlayer = rig._animation
			_check(anim.has_animation(clip),clip)
			anim.play(clip,0)
			anim.seek(anim.current_animation_length*0.42,true)
			anim.advance(0)
		await _photo(clip.replace("/","_"))
		if clip=="Idle":
			for rig in rigs:
				rig.rotation.y=PI/2
			await _photo("profile")
			for rig in rigs:
				rig.rotation.y=PI
			await _photo("rear")
			for rig in rigs:
				rig.rotation.y=0
	camera.size = 3.1
	camera.position = Vector3(-1.02,1.75,-5)
	camera.look_at(Vector3(-1.02,1.75,0))
	for angle in [0,45,110,180]:
		for rig in rigs:
			rig.rotation_degrees.y = angle
			rig._animation.play("Idle",0)
			rig._animation.advance(0)
		await _photo("head_%03d" % angle)
	camera.position = Vector3(0,1,-5)
	camera.look_at(Vector3.UP)
	for i in rigs.size():
		var rig = rigs[i]
		rig.rotation.y = 0
		var body: MeshInstance3D = rig.find_child("TribesmanMesh", true, false)
		var shader := body.get_surface_override_material(0)
		if i >= 2:
			_check(rig._resolve_clip("IDLE") == &"GuardIdle" and rig._resolve_clip("WALK") == &"GuardWalk", "guard routing")
			var armored_faces := body.mesh.get_faces().size()
			if pilot:
				_check(not rig._skeleton.get_node("Crown").visible, "crown off")
			rig.equip_gear(factory, "UNARMED", "NONE", 1, {})
			_check(rig._skeleton.get_node("Crown").visible and not rig._skeleton.has_node("Headgear"), "crown restored")
			if pilot:
				_check(body.mesh.get_faces().size() > armored_faces, "hair restored")
		var near_mesh := body.mesh
		var near_faces := near_mesh.get_faces().size()
		for span in [40.0, 30.0, 5.1]:
			camera.size = span
			rig.update_action("IDLE",0.0,0.016,false)
			_check(body.mesh.get_faces().size()==(1894*3 if span>=30 or not pilot else near_faces), "LOD transition")
			_check(body.get_surface_override_material(0)==shader,"wound shader retained")
		_check(body.mesh==near_mesh,"near restored")
	await _photo("restored")
	print("PILOT STRUCTURAL VERIFICATION ", "PASSED" if failures==0 else "FAILED")
	quit(0 if failures==0 else 1)
