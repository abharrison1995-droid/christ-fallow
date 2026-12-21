extends SceneTree
## Matched helmet turnarounds on the live adult kit, plus walk and attack fit checks.
const IDS := ["HIDE_HOOD", "BONE_HELM", "OBSIDIAN_HELM"]
const ANGLES := {"front": 0.0, "profile": 90.0, "rear": 180.0}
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
	for variant in ["broad", "cropped", "braided", "twin_knots"]:
		await _wearers(variant)
	print("HELMET ART VERIFICATION ", "PASSED" if failures == 0 else "FAILED")
	quit(0 if failures == 0 else 1)


func _wearers(variant: String) -> void:
	var group := Node3D.new()
	root.add_child(group)
	var rigs := []
	var factory := root.get_node("MeshFactory")
	for id: String in IDS:
		var rig = load("res://scripts/entities/crag_born_trial.gd").new()
		group.add_child(rig)
		var ready: bool = rig.setup_kit(factory, Color("a85936"), variant, "SPEARMAN")
		_check(ready, variant + " adult rig")
		if not ready:
			continue
		rig.equip_gear(factory, "UNARMED", "NONE", 1, {"equipped_head_id":id})
		var slot: BoneAttachment3D = rig._skeleton.get_node_or_null("Headgear")
		_check(slot != null and slot.bone_name == "Head" and slot.get_child_count() == 1, id + " attachment")
		if slot == null:
			continue
		var tris := 0
		for mesh: MeshInstance3D in slot.find_children("*", "MeshInstance3D", true, false):
			tris += mesh.mesh.get_faces().size() / 3
		_check(tris > 0 and tris <= 1800, id + " worn budget")
		print("HELMET ", variant, " ", id, " triangles ", tris)
		rigs.append(rig)
	for pose in ["idle", "walk", "attack"]:
		for rig in rigs:
			var player: AnimationPlayer = rig._animation
			var clip: StringName = {"idle": &"Idle", "walk": &"Walk", "attack": rig._attack_clip}[pose]
			_check(player.has_animation(clip), variant + " " + pose)
			player.play(clip, 0.0)
			player.seek(player.current_animation_length * 0.42, true)
			player.advance(0.0)
		for angle: String in ANGLES:
			if pose != "idle" and angle == "rear":
				continue
			for i in rigs.size():
				rigs[i].rotation_degrees.y = ANGLES[angle]
				rigs[i].position.x = (1 - i) * 0.88
			camera.size = 1.55
			camera.position.y = 1.5
			await _photo(variant + "-" + pose + "-" + angle)
			if pose == "idle" and variant == "broad":
				camera.size = 3.8
				camera.position.y = 1.0
				for i in rigs.size():
					rigs[i].position.x = (1 - i) * 1.55
				await _photo("scale-" + angle)
	root.remove_child(group)
	group.queue_free()
