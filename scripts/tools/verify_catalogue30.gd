extends SceneTree
## Isolated inspection of approved art. Never registers actors or starts encounters.
const Trial = preload("res://scripts/entities/crag_born_trial.gd")
var failures := 0
var clips := 0
var max_axis_error := 0.0
var max_origin_error := 0.0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> bool:
	if not ok:
		push_error(label)
		failures += 1
	return ok


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var group := "weapons"
	for option in ["demons", "wearables", "eden", "reedwater", "cave"]:
		if "--" + option + "30" in args:
			group = option
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/entities/" + group + "30.json"))
	var seen := {}
	for key: String in table:
		var row: Dictionary = table[key]
		var source: String = row.get("original", key)
		var target: String = row.get("scene", row.get("path"))
		var label: String = row.get("id", key)
		_check(not seen.has(target), label + " duplicate")
		seen[target] = true
		_check(FileAccess.get_sha256(target) == row.sha256, label + " digest")
		var old := Trial._instantiate_original(source)
		var model := Trial._instantiate_model(source) if row.has("path") else Trial._instantiate_original(target)
		if not _check(model != null and old != null, label + " load"):
			continue
		_check(model.scene_file_path == target, label + " routing")
		var triangles := 0
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			triangles += mesh.mesh.get_faces().size() / 3
		_check(triangles == int(row.triangles), label + " geometry " + str(triangles))
		if row.has("clips"):
			_check_rig(label, row, old, model)
		model.free()
		old.free()
	print("CATALOGUE ", group, " models=", seen.size(), " clips=", clips, " failures=", failures, " axis_delta=", max_axis_error, " origin_delta=", max_origin_error)
	quit(0 if failures == 0 and not seen.is_empty() else 1)


func _check_rig(label: String, row: Dictionary, old: Node3D, model: Node3D) -> void:
	var a := old.find_child("Skeleton3D", true, false) as Skeleton3D
	var b := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if not _check(a != null and b != null and a.get_bone_count() == b.get_bone_count() and b.get_bone_count() == int(row.joints), label + " skeleton"):
		return
	for i in a.get_bone_count():
		var j := b.find_bone(a.get_bone_name(i))
		if not _check(j >= 0, label + " missing bone"):
			continue
		var pa := a.get_bone_parent(i)
		var pb := b.get_bone_parent(j)
		_check((pa == -1 and pb == -1) or (pa >= 0 and pb >= 0 and a.get_bone_name(pa) == b.get_bone_name(pb)), label + " hierarchy")
		var x := a.get_bone_global_rest(i)
		var y := b.get_bone_global_rest(j)
		# Compare each rest axis including scale, using absolute error near zero.
		var error := 0.0
		for axis in 3:
			error = maxf(error, x.basis[axis].distance_to(y.basis[axis]))
		max_axis_error = maxf(error, max_axis_error)
		max_origin_error = maxf(max_origin_error, x.origin.distance_to(y.origin))
		_check(x.origin.distance_to(y.origin) < 0.0001 and error < 0.0001, label + " rest " + a.get_bone_name(i))
	var old_mesh := old.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var new_mesh := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var original := old_mesh.skin
	var skin := new_mesh.skin
	if _check(original != null and skin != null and original.get_bind_count() == skin.get_bind_count(), label + " bind count"):
		var binds := {}
		for i in original.get_bind_count():
			binds[original.get_bind_name(i)] = original.get_bind_pose(i)
		for i in skin.get_bind_count():
			var bone := skin.get_bind_name(i)
			if _check(binds.has(bone), label + " bind " + bone):
				var x: Transform3D = binds[bone]
				var y := skin.get_bind_pose(i)
				_check(x.origin.distance_to(y.origin) < 0.0001 and x.basis.is_equal_approx(y.basis), label + " bind pose " + bone)
	root.add_child(model)
	var prior := old.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if not _check(player != null and prior != null, label + " player"):
		return
	for clip in prior.get_animation_list():
		_check(player.has_animation(clip) and absf(player.get_animation(clip).length - prior.get_animation(clip).length) < 0.05, label + " timing " + clip)
	for clip: String in row.clips:
		if _check(player.has_animation(clip), label + " clip " + clip):
			player.play(clip)
			player.advance(player.current_animation_length * 0.5)
			clips += 1
	root.remove_child(model)
