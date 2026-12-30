extends "res://scripts/tools/verify_normal_roster.gd"
## Diagnostic/qualification of the held adult candidate routes, using actual
## runtime mesh, tunic builder, bow pose and existing attachment geometry.
## Run with --normal-roster, --possessed-roster, --worshipper-roster separately.
var largest_gap := 0.0


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var group := "possessed" if "--possessed-roster" in args else ("worshipper" if "--worshipper-roster" in args else "normal")
	for arg: String in args:
		if arg.begins_with("--out-dir="):
			folder = arg.trim_prefix("--out-dir=")
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("8a8176")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.66
	env_node.environment = env
	root.add_child(env_node)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, 150, 0)
	light.light_energy = 1.2
	root.add_child(light)
	camera = Camera3D.new()
	camera.position = Vector3(0, 1.26, -4.2)
	root.add_child(camera)
	camera.look_at(Vector3(0, 1.18, 0))
	var factory := root.get_node("MeshFactory")
	var rows := [
		["goliath", Data.Lineage.GOLIATH, "chief_male", "broad", "LEADER"],
		["goliath", Data.Lineage.GOLIATH, "chief_female", "braided", "LEADER"],
		["goliath", Data.Lineage.GOLIATH, "broad", "broad", "SPEARMAN"],
		["goliath", Data.Lineage.GOLIATH, "cropped", "cropped", "FORAGER"],
		["goliath", Data.Lineage.GOLIATH, "braided", "braided", "SPEARMAN"],
		["goliath", Data.Lineage.GOLIATH, "twin_knots", "twin_knots", "FORAGER"],
		["peaksmen", Data.Lineage.PEAKSMEN, "twin_knots", "twin_knots", "FORAGER"]
	]
	for row in rows:
		if group == "worshipper" and row[4] == "LEADER":
			continue
		var actor := Node3D.new()
		root.add_child(actor)
		var rig := Trial.new()
		actor.add_child(rig)
		var tag: String = "%s_%s_%s" % [group, row[0], row[2]]
		var ok: bool = rig.setup_kit(factory, Color("a85936"), row[3], row[4], row[1], "", false, "hearth_ochre", "deep", "ochre_mask", "", group if group != "normal" else "")
		_check(ok and rig.normal_pilot, tag + " actual reviewed rig")
		if not ok or not rig.normal_pilot:
			actor.queue_free()
			continue
		var tunic: MeshInstance3D = rig._skeleton.get_node_or_null(Trial.UNIFORM_NODE) as MeshInstance3D
		var tris: int = tunic.mesh.get_faces().size() / 3 if is_instance_valid(tunic) and tunic.mesh != null else 0
		print("HELD_TUNIC ", tag, " faces=", tris)
		_check(tris >= 100, tag + " fitted torso faces >=100")
		if not folder.is_empty():
			await _photo(tag + "_tunic")
		if row[0] == "goliath":
			rig.equip_gear(factory, "HUNTING_BOW", "NONE", 1, {})
			_check(is_instance_valid(rig._held_bow) and is_instance_valid(rig._held_arrow), tag + " actual equipped bow and arrow")
			if is_instance_valid(rig._held_bow) and is_instance_valid(rig._held_arrow):
				var worst_edges := 0
				var body := rig.find_child("TribesmanMesh", true, false) as MeshInstance3D
				rig._animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
				for action in ["BOW_DRAW", "BOW_SHOT", "WORK_CHOP", "WALK"]:
					var clip: StringName = rig._resolve_clip(action)
					if not rig._animation.has_animation(clip):
						continue
					for t in [0.15, 0.42, 0.65, 0.9]:
						rig._animation.stop(true)
						rig._animation.play(clip, 0.0)
						rig._animation.seek(rig._animation.get_animation(clip).length * t, true)
						rig._animation.advance(0.0)
						rig._skeleton.force_update_all_bone_transforms()
						var spikes := _chest_spikes(body, rig._skeleton)
						worst_edges = maxi(worst_edges, spikes)
						print("HELD_BODY ", tag, " ", action, " phase=", t, " stretched chest edges=", spikes)
						if not folder.is_empty() and t == 0.42 and action == "BOW_DRAW":
							camera.position = Vector3(-1.65, 1.8, -4.2)
							camera.look_at(Vector3(0, 1.18, 0))
							await _photo(tag + "_native_bow_draw")
				_check(worst_edges == 0, tag + " zero stretched chest edges through native clips")
				var max_left := 0.0
				var max_right := 0.0
				var valid := true
				var bones: Skeleton3D = rig._skeleton
				for mounted in [false, true]:
					for aim in [Vector3(0, 1.4, -12), Vector3(5, 3.0, -12), Vector3(-5, 0.5, -12)]:
						for pull in [0.0, 0.5, 1.0]:
							rig._animation.play("Idle")
							rig._animation.seek(0.0, true)
							bones.force_update_all_bone_transforms()
							var release: Vector3 = rig.pose_hunting_bow(aim, pull, -1.0, mounted)
							var left := bones.to_global(bones.get_bone_global_pose(bones.find_bone("Hand.L")).origin)
							var right := bones.to_global(bones.get_bone_global_pose(bones.find_bone("Hand.R")).origin)
							var lgap := left.distance_to(rig._held_bow.global_position)
							var rgap := right.distance_to(rig._held_arrow.to_global(rig.BowPose.ARROW_NOCK))
							valid = valid and release.is_finite() and lgap < INF and rgap < INF
							max_left = maxf(max_left, lgap)
							max_right = maxf(max_right, rgap)
							print("HELD_BOW ", tag, " mounted=", mounted, " pull=", pull, " left=", lgap, " right=", rgap)
							if not folder.is_empty() and not mounted and pull == 1.0 and aim.x == 0.0:
								await _photo(tag + "_bow")
				largest_gap = maxf(largest_gap, maxf(max_left, max_right))
				_check(valid and max_left < 0.015 and max_right < 0.015, "%s bow hand position max %.4f/%.4f m" % [tag,max_left,max_right])
		root.remove_child(actor)
		actor.free()
		await process_frame
	print("HELD ROSTER FIT %s (%d checks, %d failures) max_gap=%.5f" % ["VERIFICATION PASSED" if failures == 0 else "VERIFICATION FAILED",checks,failures,largest_gap])
	quit(0 if failures == 0 else 1)


## Compare renderer-authoritative skin bind transforms on the chest region
## with the same triangle in rest. This catches the two hand-bound chest
## vertices which caused the long bow-draw spikes, without relying on a
## screenshot or global hand position alone.
func _chest_spikes(body: MeshInstance3D, skeleton: Skeleton3D) -> int:
	var skin: Skin = body.skin
	if skin == null:
		return 999999
	var transforms: Array[Transform3D] = []
	for bind in skin.get_bind_count():
		var bone := skin.get_bind_bone(bind)
		if bone < 0:
			bone = skeleton.find_bone(skin.get_bind_name(bind))
		if bone < 0:
			return 999999
		transforms.append(skeleton.get_bone_global_pose(bone) * skin.get_bind_pose(bind))
	var bad := 0
	for s in body.mesh.get_surface_count():
		var arrays := body.mesh.surface_get_arrays(s)
		var rest: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES] if arrays[Mesh.ARRAY_BONES] is PackedInt32Array else PackedInt32Array()
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS] if arrays[Mesh.ARRAY_WEIGHTS] is PackedFloat32Array else PackedFloat32Array()
		var stride := weights.size() / maxi(1, rest.size())
		if stride < 4:
			continue
		var posed := PackedVector3Array()
		for i in rest.size():
			var point := Vector3.ZERO
			for j in stride:
				point += (transforms[joints[i*stride+j]] * rest[i]) * weights[i*stride+j]
			posed.append(point)
		for i in range(0, indices.size(), 3):
			for j in 3:
				var a := indices[i+j]
				var b := indices[i+(j+1)%3]
				var ra := rest[a]
				var rb := rest[b]
				var chest := (absf(ra.x) < 0.20 and ra.y > 1.20 and ra.y < 1.55) or (absf(rb.x) < 0.20 and rb.y > 1.20 and rb.y < 1.55)
				if not chest:
					continue
				var new_length := posed[a].distance_to(posed[b])
				var old_length := maxf(ra.distance_to(rb), 0.00001)
				if not is_finite(new_length) or new_length > 0.30 and new_length / old_length > 3.5:
					bad += 1
	return bad
