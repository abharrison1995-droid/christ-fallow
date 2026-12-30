extends "res://scripts/tools/verify_geometry62.gd"
## Review only. Keep every candidate outside the gameplay scene and save routes.


func _faces(node: Node) -> int:
	var result := 0
	if node is MeshInstance3D:
		result += node.mesh.get_faces().size() / 3
	for child in node.get_children():
		result += _faces(child)
	return result


func _run() -> void:
	var rows: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/tools/capital_review.json"))
	var markers := 0
	var stages := 0
	for key: String in rows:
		var row: Dictionary = rows[key]
		var path := "res://" + str(row.path)
		_check(FileAccess.get_sha256(path) == row.sha256, key + " approved bytes")
		var scene := load(path) as PackedScene
		if not _check(scene != null, key + " load"):
			continue
		var model := scene.instantiate() as Node3D
		if row.has("original"):
			_check(FileAccess.get_sha256(row.original) == row.original_sha256, key + " fallback")
			var old := (load(row.original) as PackedScene).instantiate() as Node3D
			_compare_motion(key, old, model, row)
			old.free()
		root.add_child(model)
		_check(model.find_children("*", "CollisionObject3D", true, false).is_empty() and model.find_children("*", "NavigationRegion3D", true, false).is_empty(), key + " visual only")
		var textured := false
		var binds := 0
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if mesh.skin != null:
				binds = maxi(binds, mesh.skin.get_bind_count())
			for i in mesh.mesh.get_surface_count():
				var mat := mesh.get_active_material(i) as BaseMaterial3D
				if mat != null and mat.albedo_texture != null and mat.albedo_texture.get_width() > 0:
					textured = true
		_check(textured == row.textured and binds == int(row.binds), key + " textures and skin")
		if row.has("triangles"):
			_check(_faces(model) == int(row.triangles), key + " triangles")
		for label: String in row.get("markers", {}):
			var marker := model.find_child(label, true, false) as Node3D
			var p: Array = row.markers[label]
			_check(marker != null and marker.global_position.distance_to(Vector3(p[0], p[1], p[2])) < 0.0001, key + " " + label)
			markers += 1
		if key.contains("rally"):
			_check(model.find_children("Muster_*", "Node3D", true, false).size() == 24 and model.find_children("Exit_*", "Node3D", true, false).size() == 2, "V2 muster and exits")
		if key.ends_with("_stages.glb"):
			for label in ["Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble"]:
				var stage := model.find_child(label, true, false)
				_check(stage != null and _faces(stage) == int(row.stages[label]) and _faces(stage) <= 2000, key + " " + label)
				stages += 1
		root.remove_child(model)
		model.free()
	print("CAPITAL models=", rows.size(), " markers=", markers, " stages=", stages, " original poses=", poses, " additional poses=", added_poses, " failures=", failures)
	quit(0 if failures == 0 and rows.size() == 21 and stages == 16 and additions == 8 else 1)
