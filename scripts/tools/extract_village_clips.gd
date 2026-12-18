extends SceneTree
## Extracts the Job 12 ambient village clips from the generate_peaksmen.py --clips container, or with --set=living the
## Job 34 carry, hearth and bed clips from the A3 living_clips.glb container.
## godot --headless --path . --script res://scripts/tools/extract_village_clips.gd -- --source=<village_clips.glb>
## godot --headless --path . --script res://scripts/tools/extract_village_clips.gd -- --set=living --source=<living_clips.glb>

## --set=getup --source=<approved getup_clips.glb>
const GET_UP_CLIPS := {
	"GetUpFaceUp": ["GetUpFaceUp", false], "GetUpFaceDown": ["GetUpFaceDown", false],
}
const CLIPS := ["emote_gesticulate", "lounge_recline", "forage_squat", "scan_horizon"]
## Container clip name -> [saved clip id, loops]. The one-shots stay non-looping and hold their last frame.
const LIVING_CLIPS := {
	"CarryBundle": ["carry_bundle", true], "CarryBundleIdle": ["carry_bundle_idle", true],
	"SetBundleDown": ["set_bundle_down", false], "PickUpBundle": ["pick_up_bundle", false],
	"CampfireSit": ["campfire_sit", true], "CampfireSitTalk": ["campfire_sit_talk", true],
	"SleepLie": ["sleep_lie", true], "LieDown": ["lie_down", false],
}
const OUTPUT_DIR := "res://assets/models/characters/moves/village"


func _initialize() -> void:
	var source_path := ""
	var definitions := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source="):
			source_path = arg.trim_prefix("--source=")
		elif arg == "--set=living":
			definitions = LIVING_CLIPS
		elif arg == "--set=getup":
			definitions = GET_UP_CLIPS
	if source_path.is_empty():
		push_error("Pass the clip container with --source=<path-to-village_clips.glb>")
		quit(2)
		return
	quit(0 if _extract(source_path, definitions) == OK else 1)


## A container clip's name without the glTF "-loop" suffix or an importer library prefix.
static func _base_name(imported: String) -> String:
	var name := imported.get_slice("/", imported.get_slice_count("/") - 1)
	for suffix in ["-loop", "_loop"]:
		if name.ends_with(suffix):
			return name.trim_suffix(suffix)
	return name


func _extract(source_path: String, definitions: Dictionary) -> int:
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
	var wanted: Array = CLIPS if definitions.is_empty() else definitions.keys()
	for clip_name: String in wanted:
		var source: Animation = null
		for imported: StringName in player.get_animation_list():
			if _base_name(str(imported)) == clip_name:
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
		var saved_id := clip_name
		animation.loop_mode = Animation.LOOP_LINEAR
		if not definitions.is_empty():
			var entry: Array = definitions[clip_name]
			saved_id = str(entry[0])
			animation.loop_mode = Animation.LOOP_LINEAR if bool(entry[1]) else Animation.LOOP_NONE
		animation.resource_name = saved_id
		var path := OUTPUT_DIR.path_join(saved_id + ".res")
		var error := ResourceSaver.save(animation, path, ResourceSaver.FLAG_COMPRESS)
		if error == OK:
			print("VILLAGE_CLIP ", saved_id, " | length=", animation.length, " | tracks=", animation.get_track_count(),
				" | loop=", animation.loop_mode, " | ", path)
		else:
			push_error("Could not save village clip %s (%d)" % [saved_id, error])
			failure = ERR_CANT_CREATE
	scene.free()
	return failure
