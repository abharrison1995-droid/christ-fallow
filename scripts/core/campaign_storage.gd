extends RefCounted

const CampaignSave = preload("res://scripts/core/campaign_save.gd")


## The copy kept when a new save replaces an incompatible one, such as christ_fallow_save.v4.json.
static func preserved_copy_path(path: String, version: int) -> String:
	return "%s.v%d.%s" % [path.get_basename(), version, path.get_extension()]


static func write_snapshot(path: String, snapshot: Dictionary) -> bool:
	# Never lose a save this build cannot load: keep a copy before the first overwrite (W11).
	var existing := _read_file_version(path)
	if existing > 0 and not CampaignSave.is_loadable_version(existing):
		var keep := preserved_copy_path(path, existing)
		if not FileAccess.file_exists(keep) and DirAccess.copy_absolute(path, keep) != OK:
			return false
	var staging_path := "%s.%d.%d.tmp" % [path, OS.get_process_id(), Time.get_ticks_usec()]
	var file := FileAccess.open(staging_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(snapshot, "	"))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK or DirAccess.rename_absolute(staging_path, path) != OK:
		DirAccess.remove_absolute(staging_path)
		return false
	return true


## Reads and validates a save without changing the file. An incompatible result carries
## incompatible = true, the saved version, and the name its copy would be kept under.
static func read_snapshot(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"error": "No saved campaign found.", "missing": true}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"error": "Could not read the campaign save."}
	var json := JSON.new()
	var parse_error := json.parse(f.get_as_text())
	f.close()
	var version := CampaignSave.saved_version(json.data) if parse_error == OK else -1
	if version > 0 and not CampaignSave.is_loadable_version(version):
		var keep := preserved_copy_path(path, version).get_file()
		return {
			"error": "This save is from an incompatible version of Christ Fallow (save version %d) and cannot be loaded. The file is left untouched. Saving a new campaign keeps it as %s." % [version, keep],
			"incompatible": true,
			"version": version,
		}
	var parsed := CampaignSave.unpack(json.data) if parse_error == OK else {}
	if parsed.is_empty():
		return {"error": "The campaign save is damaged or invalid and cannot be loaded."}
	return {"data": parsed, "modified": FileAccess.get_modified_time(path)}


static func _read_file_version(path: String) -> int:
	if not FileAccess.file_exists(path):
		return -1
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return -1
	return CampaignSave.saved_version(json.data)
