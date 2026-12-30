extends RefCounted
## Visual selection only. All gameplay and save keys remain the source paths.
const Shields = preload("res://scripts/entities/shield_art.gd")
static var _paths: Dictionary = {}
static var _ready := false


static func resolve(source: String) -> String:
	if Shields.is_source(source):
		return Shields.resolve(source)
	if not source.begins_with("res://assets/models/gear/") and not source.begins_with("res://assets/models/characters/uniform/") and source not in ["res://scenes/gear/cave_torch.tscn", "res://assets/models/cave/cave_entry_and_light/torch_bone_handle.glb"]:
		return source
	if not _ready:
		_ready = true
		var args := OS.get_cmdline_user_args()
		for group: String in ["weapons30", "wearables30"]:
			if "--legacy-" + group in args:
				continue
			var file := "res://scripts/entities/" + group + ".json"
			if not FileAccess.file_exists(file):
				continue
			var table: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
			if table is Dictionary:
				for key: String in table:
					if not Shields.is_source(key):
						_paths[key] = table[key].path
		if "--legacy-weapons30" not in args and ResourceLoader.exists("res://assets/models/gear/review30/cave_torch_bone.glb", "PackedScene"):
			_paths["res://scenes/gear/cave_torch.tscn"] = "res://scenes/gear/cave_torch_approved.tscn"
		if "--legacy-wearables30" not in args:
			for sex: String in ["man", "woman"]:
				var garment := "tribal_tunic_" + sex + ".glb"
				_paths["res://assets/models/characters/uniform/" + garment] = "res://assets/models/final_four/uniform/" + garment
	var chosen: String = _paths.get(source, source)
	return chosen if chosen != source and ResourceLoader.exists(chosen, "PackedScene") else source


static func scene(source: String) -> PackedScene:
	var chosen := resolve(source)
	var result := load(chosen) as PackedScene
	if result == null and chosen != source:
		return load(source) as PackedScene
	return result
