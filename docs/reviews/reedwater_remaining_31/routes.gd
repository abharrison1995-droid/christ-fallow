extends RefCounted
## Independent scope and expected defaults for the remaining Reedwater review.
const BATCHES := {
	"2": ["baryonyx", "champsosaurus", "north_american_river_otter", "painted_turtle"],
	"3": ["common_kingfisher", "common_loon", "great_crested_grebe", "osprey"],
	"4": ["archaeopteryx", "pterodaustro", "rhamphorhynchus"],
	"5": ["lake_sturgeon", "northern_pike", "knightia"],
}
const HEIGHTS := {
	"baryonyx": 2.0, "champsosaurus": 0.9, "north_american_river_otter": 0.9, "painted_turtle": 0.8,
	"common_kingfisher": 0.8, "common_loon": 0.9, "great_crested_grebe": 0.9, "osprey": 1.1,
	"archaeopteryx": 1.1, "pterodaustro": 1.1, "rhamphorhynchus": 0.9,
	"lake_sturgeon": 0.9, "northern_pike": 0.9, "knightia": 0.7,
}
const FISH := ["lake_sturgeon", "northern_pike", "knightia"]
const BIRDS := ["common_kingfisher", "common_loon", "great_crested_grebe", "osprey", "archaeopteryx", "pterodaustro", "rhamphorhynchus"]
# Update only after the batch passes its live gates. Independent of the selector.
const ADMITTED := ["baryonyx", "champsosaurus", "archaeopteryx"]
const HELD := ["north_american_river_otter", "painted_turtle", "common_kingfisher", "common_loon", "great_crested_grebe", "osprey", "pterodaustro", "rhamphorhynchus", "lake_sturgeon", "northern_pike", "knightia"]
static func key(id: String) -> String:
	return "reedwater_shore/" + id
static func ids() -> Array:
	var batch := "all"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--rw-batch="): batch = arg.trim_prefix("--rw-batch=")
	if batch == "all":
		var result := []
		for group in BATCHES.values(): result.append_array(group)
		return result
	return BATCHES.get(batch, [])
static func spec(id: String) -> Dictionary:
	for path in ["res://scripts/tools/review_or8/reedwater.json", "res://scripts/tools/final_four/shore.json"]:
		var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		if manifest.has(id): return manifest[id]
	return {}
static func enabled(id: String) -> bool:
	if id in HELD: return false
	var args := OS.get_cmdline_user_args()
	return "--legacy-regional-visual-art" not in args and ("--regional-visual-art-pilot" in args or id in ADMITTED)
