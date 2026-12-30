extends "res://scripts/tools/verify_catalogue30.gd"
## Isolated geometry-only review. Never mutate species or animation dispatch.
const Builder = preload("res://scripts/core/world_mesh_builder.gd")
const Regional = preload("res://scripts/core/regional_wildlife_catalog.gd")
const GROUPS := {"siltfen_marsh": 20, "embercrest_badlands": 20, "crown_peaks": 10, "core": 4, "apex": 6, "hollow": 2}
var poses := 0
var max_pose_distance := 0.0
var max_pose_axis := 0.0


func _route(group: String, key: String) -> String:
	if group == "hollow":
		var cave := load("res://scripts/systems/cave_expedition.gd")
		var id := "giant_bat" if key == "hollow_jaw_giant_bat" else "salamander"
		var actor: Dictionary = cave.CAVE_ACTOR_CATALOG.get(id, {})
		return actor.get("path", "")
	if group == "core":
		for paths: Dictionary in [Builder.WILDLIFE_MODELS, Builder.WINTER_WILDLIFE]:
			for path: String in paths.values():
				if path.get_file() == key:
					return "res://assets/models/wildlife/" + path + ".glb"
	if group == "apex" and Builder.APEX_BLOCKOUTS.has(key.trim_prefix("apex_").to_upper()):
		return "res://assets/models/wildlife/" + key + ".glb"
	return Regional.glb_path_for(key) if key.begins_with(group + "/") else ""


func _run() -> void:
	var seen := {}
	for group: String in GROUPS:
		var rows: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/tools/geometry62/" + group + ".json"))
		_check(rows.size() == GROUPS[group], group + " size")
		for key: String in rows:
			var row: Dictionary = rows[key]
			_check(_route(group, key) == row.original, key + " original route")
			for value: String in [row.scene, row.original, row.sha256]:
				_check(not seen.has(value), key + " duplicate " + value)
				seen[value] = true
			_check(FileAccess.get_sha256(row.scene) == row.sha256 and FileAccess.get_sha256(row.original) == row.original_sha256, key + " hashes")
			var old := Trial._instantiate_original(row.original)
			var model := Trial._instantiate_original(row.scene)
			if not _check(model != null and old != null, key + " load"):
				continue
			var tris := 0
			for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
				tris += mesh.mesh.get_faces().size() / 3
			_check(tris == int(row.triangles), key + " geometry " + str(tris))
			_check_rig(key, row, old, model, 0.00003)
			_compare_motion(key, old, model)
			print("MODEL ", key, " triangles=", tris, " clips=", row.clips.size())
			model.free()
			old.free()
	print("GEOMETRY62 models=", seen.size() / 3, " clips=", clips, " poses=", poses, " max_position=", max_pose_distance, " max_axis=", max_pose_axis, " failures=", failures)
	quit(0 if failures == 0 and seen.size() == 186 else 1)


func _compare_motion(key: String, old: Node3D, model: Node3D) -> void:
	var a := old.find_child("Skeleton3D", true, false) as Skeleton3D
	var b := model.find_child("Skeleton3D", true, false) as Skeleton3D
	var prior := old.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if not _check(a != null and b != null and prior != null and player != null and prior.get_animation_list() == player.get_animation_list(), key + " clip set"):
		return
	root.add_child(old)
	root.add_child(model)
	for clip in prior.get_animation_list():
		var ref := prior.get_animation(clip)
		var candidate := player.get_animation(clip)
		_check(ref.loop_mode == candidate.loop_mode and is_equal_approx(ref.length, candidate.length), key + " timing " + clip)
		var distance := 0.0
		var axis_delta := 0.0
		for anim: AnimationPlayer in [prior, player]:
			anim.stop()
			anim.play(clip)
		for i in 13:
			var time := ref.length * i / 12.0
			prior.seek(time, true)
			player.seek(time, true)
			for bone in a.get_bone_count():
				var other := b.find_bone(a.get_bone_name(bone))
				if other < 0:
					continue
				var x := a.get_bone_global_pose(bone)
				var y := b.get_bone_global_pose(other)
				distance = maxf(distance, x.origin.distance_to(y.origin))
				for axis in 3:
					axis_delta = maxf(axis_delta, x.basis[axis].distance_to(y.basis[axis]))
			poses += 1
		max_pose_distance = maxf(max_pose_distance, distance)
		max_pose_axis = maxf(max_pose_axis, axis_delta)
		_check(distance < 0.001 and axis_delta < 0.001, "%s %s position=%f axis=%f" % [key, clip, distance, axis_delta])
	root.remove_child(old)
	root.remove_child(model)
