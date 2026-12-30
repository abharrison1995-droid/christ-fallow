extends "res://scripts/tools/verify_catalogue30.gd"
## Isolated geometry and motion review. Never mutate species or animation dispatch.
const Builder = preload("res://scripts/core/world_mesh_builder.gd")
const Regional = preload("res://scripts/core/regional_wildlife_catalog.gd")
const GROUPS := {"siltfen_marsh": 20, "embercrest_badlands": 20, "crown_peaks": 10, "core": 4, "apex": 6, "hollow": 2}
var poses := 0
var added_poses := 0
var additions := 0
var max_pose_distance := 0.0
var max_pose_axis := 0.0


func _route(group: String, key: String) -> String:
	if group == "regional":
		return Regional.glb_path_for(key)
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
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/tools/motion_review.json"))
	var groups := GROUPS.duplicate()
	groups["regional"] = 50
	for group: String in groups:
		var file := "regional30.json" if group == "regional" else "geometry62/" + group + ".json"
		var rows: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/tools/" + file))
		_check(rows.size() == groups[group], group + " size")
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
			_compare_motion(key, old, model, catalog[key])
			print("MODEL ", key, " triangles=", tris, " clips=", row.clips.size())
			model.free()
			old.free()
	print("MOTION REVIEW additions=", additions, " added_poses=", added_poses, " models=", seen.size() / 3, " clips=", clips, " poses=", poses, " max_position=", max_pose_distance, " max_axis=", max_pose_axis, " failures=", failures)
	quit(0 if failures == 0 and seen.size() == 336 and catalog.size() == 112 and additions == 446 and clips == 1147 else 1)


func _compare_motion(key: String, old: Node3D, model: Node3D, entry: Dictionary) -> void:
	var a := old.find_child("Skeleton3D", true, false) as Skeleton3D
	var b := model.find_child("Skeleton3D", true, false) as Skeleton3D
	var prior := old.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if not _check(a != null and b != null and prior != null and player != null, key + " clip set"):
		return
	_check(old.scene_file_path == entry.original and model.scene_file_path == entry.candidate and FileAccess.get_sha256(entry.candidate) == entry.candidate_sha256, key + " mapping")
	if not _matches(prior, entry.retained, key) or not _matches(player, entry.retained + entry.additional, key):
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
	_inspect_added(key, model, b, player, entry)
	root.remove_child(old)
	root.remove_child(model)


func _matches(player: AnimationPlayer, names: Array, key: String) -> bool:
	var expected := PackedStringArray()
	for clip: String in names:
		expected.append(clip.trim_suffix("-loop"))
	expected.sort()
	var actual := player.get_animation_list()
	actual.sort()
	return _check(expected == actual, key + " exact imported clip set")


func _inspect_added(key: String, actor: Node3D, rig: Skeleton3D, player: AnimationPlayer, entry: Dictionary) -> void:
	var mapping: Dictionary = entry.mapping
	var names := {}
	var start := actor.transform
	for spec: Dictionary in mapping.clips + mapping.get("pilot", []):
		var raw: String = spec.get("name", spec.get("clip"))
		var clip := raw.trim_suffix("-loop")
		if not _check(player.has_animation(clip) and not names.has(clip), key + " unique addition " + clip):
			continue
		names[clip] = true
		var anim := player.get_animation(clip)
		var seconds := float(spec.get("seconds", spec.get("duration", spec.get("duration_sec"))))
		_check(absf(seconds - anim.length) < 0.001 and (anim.loop_mode != Animation.LOOP_NONE) == bool(spec.loop), key + " " + clip + " timing %f vs %f" % [seconds, anim.length])
		for track in anim.get_track_count():
			_check(anim.track_get_type(track) in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D], key + " transform tracks only")
		player.stop()
		rig.reset_bone_poses()
		player.play(clip)
		var valid := true
		for frame in 13:
			player.seek(anim.length * frame / 12.0, true)
			valid = valid and actor.transform.is_equal_approx(start)
			for bone in rig.get_bone_count():
				valid = valid and rig.get_bone_global_pose(bone).is_finite()
			added_poses += 1
		_check(valid, key + " finite local pose, stationary actor " + clip)
		additions += 1
	for authored: String in entry.additional:
		_check(names.has(authored.trim_suffix("-loop")), key + " mapped " + authored)
	for route: Array in mapping.get("standard_roles", {}).values():
		_check(player.has_animation(route[0]) and player.has_animation(route[1]), key + " named alternative and fallback")
	for role: Dictionary in mapping.get("roles", {}).values():
		if role.status != "N/A":
			_check(player.has_animation(str(role.clip).trim_suffix("-loop")), key + " named motion")
