extends SceneTree
## Bake the approved resource to a fresh absolute --out-dir, then read the raw tiles back.

const APPROVED = preload("res://data/world/crown_ridges.tres")
const Heightfield = preload("res://scripts/core/overhaul_heightfield.gd")
const Baker = preload("res://scripts/tools/overhaul_height_baker.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var directory := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			directory = arg.trim_prefix("--out-dir=").replace("\\", "/")
	if not directory.is_absolute_path():
		push_error("Pass an absolute --out-dir for the Crown Ridges heightfield.")
		quit(1)
		return
	var started := Time.get_ticks_msec()
	var error := Baker.new(APPROVED).bake(directory)
	if error == OK:
		error = Heightfield.new().load_tiles(directory, APPROVED.id)
	if error != OK:
		push_error("Crown Ridges heightfield failed at %s: %s" % [directory, error_string(error)])
		quit(1)
		return
	print("CROWN RIDGES HEIGHTFIELD PASSED — %d tiles, %d bytes each, every shared edge matches, %.2f s" % [
		Heightfield.TILES_ACROSS ** 2, Heightfield.TILE_BYTES, (Time.get_ticks_msec() - started) / 1000.0])
	quit()
