extends SceneTree
## Loads each original GLB and its quantized copy through Godot's glTF importer and compares every
## mesh surface (vertices, normals, UVs, bones, weights, indices), skeleton and animation.
## Prototype for docs/design/ASSET_SPACE_REDUCTION.md; not part of the verification gate.
## Run from an empty scratch project:
##   & $godot --headless --path <scratch-project> -s compare_glb_import.gd -- <original-models-dir> <quantized-copy-dir>

var worst := {"vertex": 0.0, "normal": 0.0, "uv": 0.0, "weight": 0.0}
var failures := 0
var files := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var a_root: String = args[0]
	var b_root: String = args[1]
	var list: Array[String] = []
	_collect(b_root, list)
	for b_path: String in list:
		var a_path := a_root + b_path.substr(b_root.length())
		_compare(a_path, b_path)
		files += 1
	print("worst: ", worst)
	print("COMPARE %s | %d files | %d failures" % ["PASS" if failures == 0 else "FAIL", files, failures])
	quit(1 if failures else 0)


func _collect(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".glb"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_collect(dir.path_join(d), out)


func _scene(path: String) -> Node:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		return null
	return doc.generate_scene(state)


func _meshes(node: Node, out: Array) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		out.append(node)
	if node is AnimationPlayer:
		out.append(node)
	for c in node.get_children():
		_meshes(c, out)


func _fail(path: String, why: String) -> void:
	failures += 1
	if failures <= 20:
		printerr("FAIL %s: %s" % [path, why])


func _max_diff(x, y, key: String) -> bool:
	if x == null and y == null:
		return true
	if x == null or y == null or x.size() != y.size():
		return false
	var d := 0.0
	for i in x.size():
		var a = x[i]
		var b = y[i]
		if a is Vector3 or a is Vector2:
			d = maxf(d, (a - b).length())
		else:
			d = maxf(d, absf(float(a) - float(b)))
	worst[key] = maxf(worst[key], d)
	return true


func _compare(a_path: String, b_path: String) -> void:
	var a := _scene(a_path)
	var b := _scene(b_path)
	if a == null or b == null:
		_fail(b_path, "did not load")
		return
	var am: Array = []
	var bm: Array = []
	_meshes(a, am)
	_meshes(b, bm)
	if am.size() != bm.size():
		_fail(b_path, "node count differs")
	for i in mini(am.size(), bm.size()):
		if am[i] is AnimationPlayer:
			if (am[i] as AnimationPlayer).get_animation_list() != (bm[i] as AnimationPlayer).get_animation_list():
				_fail(b_path, "animations differ")
			continue
		var ma: Mesh = am[i].mesh
		var mb: Mesh = bm[i].mesh
		if ma.get_surface_count() != mb.get_surface_count():
			_fail(b_path, "surface count differs")
			continue
		if str(am[i].skeleton) != str(bm[i].skeleton) or (am[i].skin == null) != (bm[i].skin == null):
			_fail(b_path, "skin binding differs")
		for s in ma.get_surface_count():
			var xa := ma.surface_get_arrays(s)
			var xb := mb.surface_get_arrays(s)
			if xa[Mesh.ARRAY_INDEX] != xb[Mesh.ARRAY_INDEX] or xa[Mesh.ARRAY_BONES] != xb[Mesh.ARRAY_BONES]:
				_fail(b_path, "indices or bones differ on surface %d" % s)
			if not _max_diff(xa[Mesh.ARRAY_VERTEX], xb[Mesh.ARRAY_VERTEX], "vertex") \
					or not _max_diff(xa[Mesh.ARRAY_NORMAL], xb[Mesh.ARRAY_NORMAL], "normal") \
					or not _max_diff(xa[Mesh.ARRAY_TEX_UV], xb[Mesh.ARRAY_TEX_UV], "uv") \
					or not _max_diff(xa[Mesh.ARRAY_WEIGHTS], xb[Mesh.ARRAY_WEIGHTS], "weight"):
				_fail(b_path, "array layout differs on surface %d" % s)
			if ma.surface_get_material(s) != null and mb.surface_get_material(s) != null:
				var ca: Color = ma.surface_get_material(s).get("albedo_color") if ma.surface_get_material(s).get("albedo_color") != null else Color()
				var cb: Color = mb.surface_get_material(s).get("albedo_color") if mb.surface_get_material(s).get("albedo_color") != null else Color()
				if not ca.is_equal_approx(cb):
					_fail(b_path, "material differs on surface %d" % s)
	a.free()
	b.free()
