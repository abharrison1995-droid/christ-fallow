extends SceneTree
## Extracts the individually approved cave clips and a wing-only bat flight loop.

const PLAYER_CLIPS := [
	"Torch_Idle-loop", "Torch_Walk-loop", "Torch_Light", "Torch_Out",
	"Crouch_Walk-loop", "Squeeze_Sidestep-loop", "Climb_Ledge", "Startle", "Torch_Ward",
]
const BAT_SOURCE := "res://assets/models/cave/wildlife/giant_cave_bat.glb"
const BAT_FLIGHT_SOURCE_CLIP := "Swoop"


func _initialize() -> void:
	var source_path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source="):
			source_path = arg.trim_prefix("--source=")
	if source_path.is_empty():
		push_error("Pass the approved clip container with --source=<path-to-cave_clips.glb>")
		quit(2)
		return
	var output_dir := "res://assets/models/cave/clips"
	var absolute_output := ProjectSettings.globalize_path(output_dir)
	DirAccess.make_dir_recursive_absolute(absolute_output)
	var failure := _extract_player_clips(source_path, output_dir)
	if failure == OK:
		failure = _extract_bat_flight_loop()
	quit(1 if failure != OK else 0)


func _load_gltf_scene(source_path: String) -> Node:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(source_path.replace("\\", "/"), state)
	if error != OK:
		push_error("Could not import cave clip source %s (%d)" % [source_path, error])
		return null
	return document.generate_scene(state, 30)


func _find_animation(player: AnimationPlayer, clip_name: String) -> Animation:
	for imported: StringName in player.get_animation_list():
		var name := str(imported)
		if name == clip_name or name.ends_with("/" + clip_name):
			return player.get_animation(imported)
	return null


func _save_animation(animation: Animation, path: String, label: String) -> int:
	animation.resource_name = label
	var error := ResourceSaver.save(animation, path, ResourceSaver.FLAG_COMPRESS)
	if error == OK:
		print("CAVE_CLIP ", label, " | length=", animation.length, " | tracks=", animation.get_track_count(), " | ", path)
	else:
		push_error("Could not save cave clip %s (%d)" % [label, error])
	return error


func _extract_player_clips(source_path: String, output_dir: String) -> int:
	var scene := _load_gltf_scene(source_path)
	if scene == null:
		return ERR_CANT_OPEN
	var player := scene.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player == null:
		push_error("The approved cave clip container has no AnimationPlayer")
		scene.free()
		return ERR_FILE_CORRUPT
	var failure := OK
	for clip_name: String in PLAYER_CLIPS:
		var source := _find_animation(player, clip_name)
		if source == null:
			push_error("Approved cave clip is missing: " + clip_name)
			failure = ERR_FILE_CORRUPT
			continue
		var animation := source.duplicate() as Animation
		animation.loop_mode = Animation.LOOP_LINEAR if clip_name.ends_with("-loop") else Animation.LOOP_NONE
		var path := output_dir.path_join(clip_name + ".res")
		if _save_animation(animation, path, clip_name) != OK:
			failure = ERR_CANT_CREATE
		if animation != null:
			animation = null
	scene.free()
	return failure


func _extract_bat_flight_loop() -> int:
	var scene := _load_gltf_scene(ProjectSettings.globalize_path(BAT_SOURCE))
	if scene == null:
		return ERR_CANT_OPEN
	var player := scene.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var source := _find_animation(player, BAT_FLIGHT_SOURCE_CLIP) if player != null else null
	if source == null:
		push_error("The approved Giant Bat Swoop clip is missing")
		scene.free()
		return ERR_FILE_CORRUPT
	var flight := source.duplicate() as Animation
	for track in range(flight.get_track_count() - 1, -1, -1):
		var track_path := str(flight.track_get_path(track))
		var is_wing_rotation := (track_path.contains("WingL") or track_path.contains("WingR")) \
				and flight.track_get_type(track) == Animation.TYPE_ROTATION_3D
		if not is_wing_rotation:
			flight.remove_track(track)
		elif flight.track_get_key_count(track) > 1:
			flight.track_set_key_value(track, flight.track_get_key_count(track) - 1,
				flight.track_get_key_value(track, 0))
	if flight.get_track_count() < 2:
		push_error("Swoop did not expose both wing rotation tracks for the flight loop")
		scene.free()
		return ERR_FILE_CORRUPT
	flight.loop_mode = Animation.LOOP_LINEAR
	var result := _save_animation(flight, "res://assets/models/cave/clips/FlightLoop.res", "FlightLoop")
	scene.free()
	return result
