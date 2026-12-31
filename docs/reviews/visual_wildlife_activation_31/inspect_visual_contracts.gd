extends SceneTree
## Evidence only: collect actual imported clip names, lengths, loop modes and
## marker contract for every registered source and approved alternate.
func _initialize() -> void:
	run.call_deferred()

func inspect(path: String) -> Dictionary:
	var res := load(path) as PackedScene
	if res == null:
		return {}
	var model := res.instantiate()
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var skel := model.find_child("Skeleton3D", true, false) as Skeleton3D
	var clips := {}
	var markers := {}
	var bones: Array[String] = []
	if player != null:
		for clip: StringName in player.get_animation_list():
			var a := player.get_animation(clip)
			clips[str(clip)] = {"length":a.length, "loop":a.loop_mode}
	if skel != null:
		for i in skel.get_bone_count():
			bones.append(str(skel.get_bone_name(i)))
	for marker: MeshInstance3D in model.find_children("HitZone_*","MeshInstance3D",true,false):
		if marker.get_parent() is BoneAttachment3D:
			markers[str(marker.name)] = str(marker.get_parent().bone_name)
	model.free()
	return {"clips":clips,"markers":markers,"bones":bones}

func run() -> void:
	var manifest := ""
	var output := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--manifest="): manifest=arg.trim_prefix("--manifest=")
		if arg.begins_with("--out="): output=arg.trim_prefix("--out=")
	if manifest.is_empty() or output.is_empty():
		quit(1)
		return
	var routes: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(manifest))
	var result := {}
	var mismatches := 0
	for id: String in routes:
		var source := inspect(routes[id].original)
		var candidate := inspect(routes[id].candidate)
		var missing: Array[String] = []
		var timing: Array[String] = []
		var extra: Array[String] = []
		if source.is_empty() or candidate.is_empty():
			mismatches+=1
			print("UNREADABLE ",id)
			continue
		for name: String in source.clips:
			if not candidate.clips.has(name):
				missing.append(name)
			elif not is_equal_approx(source.clips[name].length,candidate.clips[name].length):
				timing.append(name)
		for name: String in candidate.clips:
			if not source.clips.has(name):
				extra.append(name)
		var marker_match: bool = source.markers==candidate.markers
		var bones_match: bool = source.bones==candidate.bones
		result[id]={"original":routes[id].original,"candidate":routes[id].candidate,"source":source,"candidate_contract":candidate,"missing":missing,"timing":timing,"extra":extra,"same_marker_names_and_bones":marker_match,"same_bone_names_and_order":bones_match}
		if not missing.is_empty() or not timing.is_empty() or not marker_match or not bones_match:
			mismatches+=1
		print("CONTRACT ",id," missing=",missing," timing=",timing," extra=",extra," markers=",marker_match," bones=",bones_match)
	var f:=FileAccess.open(output,FileAccess.WRITE)
	if f==null:
		quit(1)
		return
	f.store_string(JSON.stringify(result,"\t"))
	f.close()
	print("VISUAL CONTRACT routes=",result.size()," mismatched=",mismatches)
	# Mismatches are a triage result, not a gameplay pass.
	quit(0 if result.size()==routes.size() else 1)
