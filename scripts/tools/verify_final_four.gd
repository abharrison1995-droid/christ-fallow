extends "res://scripts/tools/verify_catalogue30.gd"
## Isolated inspection of only the four approved reviews.

func _run() -> void:
	var count := 0
	var families := {}
	var originals := {}
	for group: String in ["caves", "fords", "kin", "eden", "shore", "uniform"]:
		var rows: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/tools/final_four/" + group + ".json"))
		for key: String in rows:
			var row: Dictionary = rows[key]
			_check(FileAccess.get_sha256(row.scene) == row.sha256, key + " digest")
			var model := Trial._instantiate_original(row.scene)
			if not _check(model != null, key + " import"):
				continue
			var tris := 0
			for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
				tris += mesh.mesh.get_faces().size() / 3
			_check(tris == int(row.triangles), key + " geometry " + str(tris))
			if group == "eden":
				families[row.family] = true
				var alternate := "eden_b" if row.variant == "eden_a" else "eden_a"
				_check(rows[row.state + "__" + alternate].reference == row.reference, key + " state pair")
			if row.has("original"):
				_check(FileAccess.get_sha256(row.original) == row.original_sha256, key + " source")
				var old := Trial._instantiate_original(row.original)
				if _check(old != null, key + " fallback"):
					if row.has("clips"):
						_check_rig(key, row, old, model, 0.00003)
					elif group == "uniform":
						var garment := _skinned(model)
						_check(garment != null and garment.name == "TribalUniform" and garment.skin.get_bind_count() == 17, key + " shared skin")
					elif group == "eden":
						_check(old.find_children("*", "CollisionShape3D", true, false).size() == model.find_children("*", "CollisionShape3D", true, false).size(), key + " collision count")
					old.free()
			if group == "fords":
				_check(row.scene.begins_with("res://assets/models/cave/traversal/"), key + " retained")
			_check(not originals.has(row.scene), key + " unique")
			originals[row.scene] = true
			print("CHECK ", group, " ", key, " triangles=", tris)
			model.free()
			count += 1
	_check(count == 125 and families.size() == 15, "117 staged, eight retained, 15 Eden families")
	print("FINAL FOUR models=", count, " clips=", clips, " failures=", failures, " max_rest_delta=", max_origin_error)
	quit(0 if failures == 0 else 1)
