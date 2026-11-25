extends RefCounted
## Prepares the campaign heightfield off the scene thread. Publish a cache generation only
## after the reader has checked all tile sizes and shared edges.

const Layout = preload("res://scripts/core/overhaul_world_layout.gd")
const Heightfield = preload("res://scripts/core/overhaul_heightfield.gd")
const Baker = preload("res://scripts/core/overhaul_height_baker.gd")
const CURRENT := "current.txt"

var heightfield: Heightfield
var error: Error = OK
var _thread: Thread


func begin(layout: Layout) -> void:
	if heightfield != null or _thread != null:
		return
	error = OK
	var override := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--height-dir="):
			override = arg.trim_prefix("--height-dir=").replace("\\", "/")
			break
	var fingerprint := FileAccess.get_sha256(layout.resource_path).left(12)
	var directory := ProjectSettings.globalize_path("user://terrain/%s-%d-%d-%s" % [
		layout.id, Heightfield.FORMAT_VERSION, Baker.CACHE_REVISION, fingerprint])
	_thread = Thread.new()
	error = _thread.start(_prepare.bind(layout, directory, override))
	if error != OK:
		_thread = null


func pending() -> bool:
	return _thread != null


func poll() -> void:
	if _thread != null and not _thread.is_alive():
		finish()


func finish() -> void:
	if _thread == null:
		return
	var result: Dictionary = _thread.wait_to_finish()
	_thread = null
	heightfield = result.get("heightfield")
	error = result["error"]


static func _prepare(layout: Layout, directory: String, override: String) -> Dictionary:
	if not override.is_empty():
		return _read(override, layout.id)
	var current := directory.path_join(CURRENT)
	if FileAccess.file_exists(current):
		var key := FileAccess.get_file_as_string(current).strip_edges()
		if key.begins_with("tiles-") and key.is_valid_filename():
			var cached := _read(directory.path_join(key), layout.id)
			if cached["error"] == OK:
				return cached

	var generation := "tiles-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var next := directory.path_join(generation)
	var result := Baker.new(layout).bake(next)
	if result != OK:
		return {"error": result}
	var verified := _read(next, layout.id)
	if verified["error"] == OK:
		_publish(current, generation)
	return verified


static func _read(directory: String, layout_id: String) -> Dictionary:
	var source := Heightfield.new()
	var status := source.load_tiles(directory, layout_id)
	return {"error": status, "heightfield": source if status == OK else null}


static func _publish(path: String, key: String) -> void:
	var staging := path + "." + key + ".tmp"
	var output := FileAccess.open(staging, FileAccess.WRITE)
	if output == null:
		return
	output.store_string(key + "\n")
	output.flush()
	var status := output.get_error()
	output.close()
	if status != OK or DirAccess.rename_absolute(staging, path) != OK:
		DirAccess.remove_absolute(staging)
