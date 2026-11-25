extends RefCounted

const CampaignSave = preload("res://scripts/core/campaign_save.gd")


## The copy kept when a new save replaces an incompatible one, such as christ_fallow_save.v4.json.
static func preserved_copy_path(path: String, version: int, retired_layout: String = "") -> String:
	if not retired_layout.is_empty():
		return "%s.v%d-%s.%s" % [path.get_basename(), version, retired_layout, path.get_extension()]
	return "%s.v%d.%s" % [path.get_basename(), version, path.get_extension()]


static func write_snapshot(path: String, snapshot: Dictionary) -> bool:
	# Never lose a save this build cannot load: keep a copy before the first overwrite (W11).
	if FileAccess.file_exists(path):
		var existing := FileAccess.open(path, FileAccess.READ)
		if existing == null:
			return false
		var saved_text := existing.get_as_text()
		existing.close()
		var decoded := JSON.new()
		var keep := _incompatible_copy_path(path, decoded.data) if decoded.parse(saved_text) == OK else ""
		if not keep.is_empty():
			var base := keep.get_basename()
			var extension := keep.get_extension()
			var copy := 2
			while FileAccess.file_exists(keep) and FileAccess.get_file_as_string(keep) != saved_text:
				keep = "%s.%d.%s" % [base, copy, extension]
				copy += 1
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
	var keep := _incompatible_copy_path(path, json.data) if parse_error == OK else ""
	if not keep.is_empty():
		var version := CampaignSave.saved_version(json.data)
		var reason := "save version %d" % version
		if CampaignSave.has_retired_layout(json.data):
			reason += ", retired valley layout"
		return {
			"error": "This Christ Fallow save is incompatible (%s). Saving a new campaign keeps a copy under %s." % [reason, keep.get_file()],
			"incompatible": true,
			"version": version,
		}
	var parsed := CampaignSave.unpack(json.data) if parse_error == OK else {}
	if parsed.is_empty():
		return {"error": "The campaign save is damaged or invalid and cannot be loaded."}
	return {"data": parsed, "modified": FileAccess.get_modified_time(path)}


static func _incompatible_copy_path(path: String, data: Variant) -> String:
	var version := CampaignSave.saved_version(data)
	if version > 0 and not CampaignSave.is_loadable_version(version):
		return preserved_copy_path(path, version)
	if CampaignSave.has_retired_layout(data):
		return preserved_copy_path(path, version, data["valley_layout_id"])
	return ""
