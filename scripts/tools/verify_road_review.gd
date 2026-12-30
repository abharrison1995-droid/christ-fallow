extends SceneTree
## Visual-only road kit. Inspect imported meshes, cardinal markers and mating edges.
var failed := 0
var seams := 0
var profiles := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> bool:
	if not ok:
		push_error(label)
		failed += 1
	return ok


func _run() -> void:
	var rows: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/tools/roads30.json"))
	var faces := 0
	var pieces := {}
	for key: String in rows:
		var row: Dictionary = rows[key]
		_check(FileAccess.get_sha256(row.scene) == row.sha256, key + " digest")
		var model := (load(row.scene) as PackedScene).instantiate() as Node3D
		root.add_child(model)
		var meshes := model.find_children("*", "MeshInstance3D", true, false)
		_check(model.find_children("*", "CollisionObject3D", true, false).is_empty() and model.find_children("*", "NavigationRegion3D", true, false).is_empty(), key + " visual only")
		_check(model.find_children("RoadSocket_*", "Node3D", true, false).size() == row.sockets.size(), key + " socket count")
		if not _check(meshes.size() == 1, key + " mesh"):
			model.free()
			continue
		var road := meshes[0] as MeshInstance3D
		var vertices := road.mesh.get_faces()
		_check(vertices.size() == int(row.triangles) * 3, key + " triangles")
		faces += vertices.size() / 3
		var edges := {}
		for side: String in row.sockets:
			var xyz: Array = row.sockets[side]
			var center := Vector3(xyz[0], xyz[1], xyz[2])
			var socket := model.find_child("RoadSocket_" + side, true, false) as Node3D
			_check(socket != null and socket.global_position.distance_to(center) < 0.0001, key + " socket " + side)
			var normal := Vector3(center.x, 0, center.z).normalized()
			var across := Vector3.RIGHT if side in ["N", "S"] else Vector3.BACK
			var points: Array[Vector3] = []
			for vertex in vertices:
				var point := road.to_global(vertex)
				if absf(point.dot(normal) - 2.0) < 0.0001 and not points.has(point):
					points.append(point)
			points.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.dot(across) < b.dot(across))
			if _check(points.size() == 4, key + " connector " + side):
				for i in 4:
					var expected := center + across * (-1.4 + i * 2.8 / 3.0) + Vector3.UP * (0.006 if i in [0, 3] else 0.024)
					_check(points[i].distance_to(expected) < 0.00015, key + " profile " + side)
					profiles += 1
				edges[side] = points
		pieces[key] = edges
		model.free()
	# Mate every edge to every material's straight piece, including elevated ramp exits.
	for key: String in pieces:
		for side: String in pieces[key]:
			var edge: Array = pieces[key][side]
			var xyz: Array = rows[key].sockets[side]
			var pos := Vector3(xyz[0] * 2.0, xyz[1], xyz[2] * 2.0)
			for other: String in pieces:
				if rows[other].form != "straight":
					continue
				var rotated := side in ["E", "W"]
				var mate := "S" if side in ["N", "W"] else "N"
				if not pieces[other].has(mate):
					continue
				for i in 4:
					var point: Vector3 = pieces[other][mate][3 - i if rotated else i]
					if rotated:
						point = point.rotated(Vector3.UP, PI / 2.0)
					_check(edge[i].distance_to(pos + point) < 0.00025, key + " seam " + other + " " + side)
					seams += 1
	_check(rows.size() == 18 and faces == 1502 and profiles == 168 and seams == 504, "complete kit")
	print("ROAD REVIEW models=", rows.size(), " tris=", faces, " profiles=", profiles, " seams=", seams, " failures=", failed)
	quit(0 if failed == 0 else 1)
