extends "res://scripts/tools/verify_normal_roster.gd"

func _run() -> void:
	var factory := root.get_node("MeshFactory")
	var totals := {}
	for entry in LINEAGE_ORDER:
		for role in ROLES:
			for identity in ["normal", "possessed", "worshipper"]:
				if identity == "worshipper" and role[2] == "LEADER":
					continue
				var slot: String = role[0]
				var key: String = entry[0]
				var held := "--legacy-roster-fit" in OS.get_cmdline_user_args() and ((key == "peaksmen" and slot == "twin_knots") or (key == "goliath" and slot in ["chief_female","braided","twin_knots"]))
				var rig := Trial.new()
				root.add_child(rig)
				var path := "res://assets/models/characters/normal/%s_%s.glb" % [key,slot]
				if identity != "normal":
					path = "res://assets/models/characters/variants/%s_%s_%s.scn" % [identity,key,slot]
				if held:
					path = "res://assets/models/characters/lineages/%s/%s_%s.glb" % [key,key,role[1]]
				var ok := rig.setup_kit(factory, Color.RED, role[1], role[2], entry[1], "", false, "hearth_ochre", "deep", "ochre_mask", "", identity)
				_check(ok, path)
				if ok:
					_check(rig.get_child(0).scene_file_path == path, path + " actual " + rig.get_child(0).scene_file_path)
					_check(rig._skeleton.get_bone_count() == 17 and rig._attire == "hearth_ochre", path + " skin")
					for clip in ["GuardWalk","GuardIdle","Walk","Idle"]:
						_check(rig._animation.has_animation(clip), path + " " + clip)
					var cloth := rig._skeleton.get_node_or_null(Trial.UNIFORM_NODE) as MeshInstance3D
					_check(cloth != null and cloth.mesh.get_faces().size() > 0, "Empty tunic " + path)
					_check(rig.look_key == "deep/ochre_mask", "look " + path)
					var label: String = "held" if held else identity
					totals[label] = totals.get(label, 0) + 1
					print("SELECT ", path, " ", FileAccess.get_sha256(path), " ", rig.look_key)
				root.remove_child(rig)
				rig.free()
	var expected := 11 if "--legacy-roster-fit" in OS.get_cmdline_user_args() else 0
	_check(int(totals.get("held", 0)) == expected, "Matched number of explicitly held routes")
	print("ROSTER FIT ACTIVATION %s " % ("VERIFICATION PASSED" if failures == 0 else "VERIFICATION FAILED"), " totals=", totals, " checks=", checks, " failures=", failures)
	quit(int(failures != 0))
