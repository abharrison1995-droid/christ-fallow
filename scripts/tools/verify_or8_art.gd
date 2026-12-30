extends "res://scripts/tools/verify_catalogue30.gd"
## Inspection only. No gameplay registry, spawn, or animation library changes.

func _run() -> void:
	var count := 0
	for group: String in ["eden", "sunbough", "reedwater", "bears", "legacy", "props", "buildings", "pine"]:
		if not ("--review-" + group) in OS.get_cmdline_user_args():
			continue
		var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/tools/review_or8/" + group + ".json"))
		var seen := {}
		for key: String in table:
			var row: Dictionary = table[key]
			var path: String = row.scene
			_check(not seen.has(path) and FileAccess.get_sha256(path) == row.sha256, key + " identity")
			seen[path] = true
			var model := Trial._instantiate_original(path)
			if not _check(model != null, key + " load"):
				continue
			var faces := 0
			var textures := 0
			for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
				faces += mesh.mesh.get_faces().size() / 3
				for i in mesh.mesh.get_surface_count():
					var mat := mesh.get_active_material(i) as BaseMaterial3D
					if mat != null and mat.albedo_texture != null:
						_check(mat.albedo_texture.get_width() > 0 and mat.albedo_texture.get_height() > 0, key + " texture")
						textures += 1
			_check(faces == int(row.triangles), key + " geometry " + str(faces))
			if key == "anzu":
				_check(textures >= 8, "Anzu eight embedded textures")
			if group == "buildings":
				for stage in ["Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble"]:
					var part := model.get_node_or_null(stage)
					if _check(part != null, key + " " + stage):
						var total := _visible_count(model, part)
						_check(total == int(row.states[stage]) and total <= 2000, key + " " + stage + " " + str(total))
			if row.has("original"):
				_check(FileAccess.get_sha256(row.original) == row.original_sha256, key + " original")
				var old := Trial._instantiate_original(row.original)
				if _check(old != null, key + " fallback"):
					if row.has("clips"):
						# Compare imported bind axes in absolute units near zero.
						_check_rig(key, row, old, model, 0.00003)
					old.free()
			print("ART ", key, " faces=", faces, " textures=", textures)
			model.free()
			count += 1
	print("OR8 ART models=", count, " clips=", clips, " failures=", failures, " max_rest_delta=", max_origin_error)
	quit(0 if failures == 0 and count > 0 else 1)


func _faces(node: Node) -> int:
	var count := 0
	if node is MeshInstance3D:
		count = node.mesh.get_faces().size() / 3
	for child in node.get_children():
		count += _faces(child)
	return count


func _visible_count(model: Node, part: Node) -> int:
	var count := 0
	var stock := 0
	var dress := {}
	for node in model.get_children():
		if node.name.begins_with("Stock_"):
			stock = maxi(stock, _faces(node))
		elif not node.name.begins_with("Stage_"):
			count += _faces(node)
	for node in part.get_children():
		if node.name.begins_with("Dress_"):
			var lineage := node.name.get_slice("_", 1)
			dress[lineage] = int(dress.get(lineage, 0)) + _faces(node)
		else:
			count += _faces(node)
	if not dress.is_empty():
		count += int(dress.values().max())
	return count + (0 if part.name == "Stage_Rubble" else stock)
