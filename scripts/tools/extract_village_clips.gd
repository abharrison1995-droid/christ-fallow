extends SceneTree
## Extracts the Job 12 ambient village clips from the generate_peaksmen.py --clips container.
## godot --headless --path . --script res://scripts/tools/extract_village_clips.gd -- --source=<village_clips.glb>

const CLIPS := ["emote_gesticulate", "lounge_recline", "forage_squat", "scan_horizon"]
const OUTPUT_DIR := "res://assets/models/characters/moves/village"


func _initialize() -> void:
	var source_path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source="):
			source_path = arg.trim_prefix("--source=")
	if source_path.is_empty():
		push_error("Pass the clip container with --source=<path-to-village_clips.glb>")
		quit(2)
		return
	quit(0 if _extract(source_path) == OK else 1)


func _extract(source_path: String) -> int:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(source_path.replace("\\", "/"), state) != OK:
		push_error("Could not import village clip source " + source_path)
		return ERR_CANT_OPEN
	var scene := document.generate_scene(state, 30)
	var player := scene.find_child("AnimationPlayer", true, false) as AnimationPlayer if scene != null else null
	if player == null:
		push_error("The village clip container has no AnimationPlayer")
		if scene != null:
			scene.free()
		return ERR_FILE_CORRUPT
	var failure := OK
	for clip_name: String in CLIPS:
		var source: Animation = null
		for imported: StringName in player.get_animation_list():
			var name := str(imported)
			if name == clip_name or name.ends_with("/" + clip_name):
				source = player.get_animation(imported)
		if source == null:
			push_error("Village clip is missing: " + clip_name)
			failure = ERR_FILE_CORRUPT
			continue
		var animation := source.duplicate() as Animation
		# Keep the skeleton tracks only, in the same form as the other village clips.
		for track in range(animation.get_track_count() - 1, -1, -1):
			if not str(animation.track_get_path(track)).begins_with("TribesmanArmature/Skeleton3D:"):
				animation.remove_track(track)
		animation.loop_mode = Animation.LOOP_LINEAR
		animation.resource_name = clip_name
		var path := OUTPUT_DIR.path_join(clip_name + ".res")
		var error := ResourceSaver.save(animation, path, ResourceSaver.FLAG_COMPRESS)
		if error == OK:
			print("VILLAGE_CLIP ", clip_name, " | length=", animation.length, " | tracks=", animation.get_track_count(), " | ", path)
		else:
			push_error("Could not save village clip %s (%d)" % [clip_name, error])
			failure = ERR_CANT_CREATE
	scene.free()
	return failure
