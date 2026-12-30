extends "res://scripts/tools/verify_crag_born.gd"
## Process-local fitting and realtime comparison. No global weapon or species remaps.
const Builder = preload("res://scripts/core/world_mesh_builder.gd")
const Data = preload("res://scripts/core/game_data.gd")
const KITS_BY_ITEM := {"CAVEMAN_BONE_CLUB": "CAVEMAN", "BRUTE_FLINT_MAUL": "BRUTE", "FLINTMASK_HOOKED_CLUB": "FLINTMASK_SCOUT"}
var output := ""


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--out-dir="):
			output = arg.trim_prefix("--out-dir=")
	if not output.is_absolute_path() or OS.get_environment("CHRIST_FALLOW_QA_APPDATA").is_empty():
		quit(1)
		return
	_factory = root.get_node("MeshFactory")
	_setup_stage()
	var items: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/tools/review29.json"))
	var count := 0
	for key: String in items:
		var row: Dictionary = items[key]
		var animal := row.has("saddle")
		if not ("--review-eden" if animal else "--review-gear") in args:
			continue
		var prior := -1
		var old := load(row.original) as PackedScene
		var reference := old.instantiate() as Node3D
		var grip := Transform3D.IDENTITY
		for level in [-1, 0, 1, 2]:
			var path: String = row.original if level < 0 else row.lods[level].path
			if level >= 0:
				_check(FileAccess.get_sha256(path) == row.lods[level].sha256, key + " digest")
				var tris := int(row.lods[level].triangles)
				_check(tris > 0 and (level == 0 or tris < prior), key + " decreasing LOD")
				prior = tris
			var model: Node3D
			var scene := load(path) as PackedScene
			if scene == null:
				_check(false, path)
				continue
			if animal:
				model = scene.instantiate()
				_check_animal(key, model, reference)
				Builder._apply_psx_glb_materials(model)
				_stage.add_child(model)
				var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
				if player != null and player.has_animation("Idle"):
					player.play("Idle")
				var scale_m := 3.8 if key == "MAMMOTH" else 1.65
				_camera.position = Vector3(1.35, 0.67, 1.0) * scale_m
				_camera.look_at(Vector3.UP * 0.44 * scale_m)
			else:
				var rig := Trial.new()
				_stage.add_child(rig)
				model = rig
				var shield := Data.OFFHAND_DEFS.has(key)
				var kit: String = KITS_BY_ITEM.get(key, "FORAGER")
				var lineage := Data.Lineage.CAVEMAN if kit == "CAVEMAN" else Data.Lineage.CRAG_BORN
				Trial._scene_cache[row.original] = scene
				_check(rig.setup_kit(_factory, Color("a85936"), "broad", kit, lineage), key + " rig")
				if not KITS_BY_ITEM.has(key):
					rig.equip_gear(_factory, "WOODEN_CLUB" if shield else key, "NONE", 1, {"equipped_offhand_id": key if shield else "NONE"})
				Trial._scene_cache[row.original] = old
				var slot := rig._skeleton.get_node_or_null("Offhand" if shield else "Weapon") as BoneAttachment3D
				if _check(slot != null and slot.get_child_count() > 0, key + " attachment"):
					var gear := slot.get_child(0) as Node3D
					_check(gear.scene_file_path == path, key + " expected " + path + " got " + gear.scene_file_path)
					# Compare hand contact, not shield origin. Legacy Grip is shifted
					# by fit_shield_handle. The new integrated handles use -0.025.
					var contact := gear.transform
					if shield:
						var handle := gear.find_child("Grip", true, false) as MeshInstance3D
						contact.origin = gear.transform * (handle.position if handle != null else Vector3(0, 0, -0.025))
					if level < 0:
						grip = contact
					_check(contact.is_equal_approx(grip), key + " preserves bone-space grip")
				rig.set_rig_scale(rig._base_scale * Vector3(-1, 1, 1))
				rig.update_action("IDLE", 0.0, 0.016, false)
				_camera.position = Vector3(1.2 if shield else -1.2, 1.35, -2.0)
				_camera.look_at(Vector3.UP)
			if level <= 0:
				await _sample(key, level, model)
			model.free()
		reference.free()
		count += 1
	_check(count > 0, "Select --review-gear or --review-eden")
	if _issues.is_empty():
		print("ART FITTING PASSED items=", count)
	quit(int(not _issues.is_empty()))


func _check_animal(key: String, model: Node3D, reference: Node3D) -> void:
	var rigs := model.find_children("*", "Skeleton3D", true, false)
	var originals := reference.find_children("*", "Skeleton3D", true, false)
	if not _check(rigs.size() == 1 and originals.size() == 1, key + " imported skeleton"):
		return
	var a := rigs[0] as Skeleton3D
	var b := originals[0] as Skeleton3D
	if not _check(a != null and b != null and a.get_bone_count() == b.get_bone_count(), key + " rig"):
		return
	for i in b.get_bone_count():
		var j := a.find_bone(b.get_bone_name(i))
		if _check(j >= 0, key + " bone"):
			var pa := a.get_bone_parent(j)
			var pb := b.get_bone_parent(i)
			_check((pa == -1 and pb == -1) or (pa >= 0 and pb >= 0 and a.get_bone_name(pa) == b.get_bone_name(pb)), key + " parent " + b.get_bone_name(i))
			var first := a.get_bone_global_rest(j)
			var second := b.get_bone_global_rest(i)
			_check(first.origin.distance_to(second.origin) < 0.0001 and first.basis.get_rotation_quaternion().angle_to(second.basis.get_rotation_quaternion()) < 0.002, key + " rest " + b.get_bone_name(i))
	var anim := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var prior := reference.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _check(anim != null and prior != null and anim.get_animation_list() == prior.get_animation_list(), key + " clips"):
		for clip in prior.get_animation_list():
			_check(absf(anim.get_animation(clip).length - prior.get_animation(clip).length) < 0.05, key + " clip timing")
	for pattern in ["Seat", "HitZone_*"]:
		var markers := reference.find_children(pattern, "Node3D", true, false)
		_check(model.find_children(pattern, "Node3D", true, false).size() == markers.size(), key + " markers")
		for marker: Node3D in markers:
			var other := model.find_child(marker.name, true, false) as Node3D
			_check(other != null and other.transform.is_equal_approx(marker.transform), key + " " + marker.name)
			if other != null and pattern != "Seat":
				other.hide()


func _sample(key: String, level: int, model: Node3D) -> void:
	var label := key + ("-original" if level < 0 else "-new")
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(output.path_join(label + ".png")) == OK, label)
	var start := Time.get_ticks_usec()
	for i in 90:
		if model is Trial:
			model.update_action("IDLE", 0.0, 0.016, false)
		await process_frame
	var ms := float(Time.get_ticks_usec() - start) / 90000.0
	print("ART ", label, " ms=", ms, " fps=", 1000.0 / ms)
