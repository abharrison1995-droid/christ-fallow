extends RefCounted
## Independent Splitstone scope and expected visual defaults.
const BATCHES := {
  "1": [
    "desert_bighorn_sheep",
    "macrauchenia",
    "coelophysis",
    "kentrosaurus"
  ],
  "2": [
    "therizinosaurus",
    "amargasaurus",
    "cougar",
    "cave_hyena"
  ],
  "3": [
    "golden_jackal",
    "daeodon",
    "arctodus",
    "dilophosaurus"
  ],
  "4": [
    "acrocanthosaurus",
    "megalania",
    "ringtail",
    "rock_hyrax"
  ],
  "5": [
    "leptictidium",
    "chuckwalla",
    "bearded_vulture",
    "canyon_wren"
  ]
}
const HEIGHTS := {
  "desert_bighorn_sheep": 1.2989025611380365,
  "macrauchenia": 1.941325216175305,
  "coelophysis": 0.9068003136840755,
  "kentrosaurus": 1.6910911728128228,
  "therizinosaurus": 2.5524110171013814,
  "amargasaurus": 2.6683229853518116,
  "cougar": 1.0544350147205552,
  "cave_hyena": 1.1097090158462524,
  "golden_jackal": 0.8939998836209739,
  "daeodon": 1.8936441258570202,
  "arctodus": 1.9566342787050615,
  "dilophosaurus": 1.5762537326726935,
  "acrocanthosaurus": 2.2076646574576815,
  "megalania": 0.7539845689160858,
  "ringtail": 0.4530000293141495,
  "rock_hyrax": 0.3607513609775797,
  "leptictidium": 0.48199991370790657,
  "chuckwalla": 0.20703016047709383,
  "bearded_vulture": 0.6884134776572268,
  "canyon_wren": 0.2660491926261592
}
const FISH := []
const BIRDS := ["bearded_vulture", "canyon_wren"]
const ADMITTED := ["acrocanthosaurus", "megalania", "ringtail", "rock_hyrax", "golden_jackal", "daeodon", "arctodus", "dilophosaurus", "therizinosaurus", "amargasaurus", "cougar", "cave_hyena", "desert_bighorn_sheep", "macrauchenia", "coelophysis", "kentrosaurus"]
const HELD := ["leptictidium", "chuckwalla", "bearded_vulture", "canyon_wren"]
static func key(id: String) -> String:
	return "splitstone_canyon/" + id
static func ids() -> Array:
	var batch := "all"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ss-batch="): batch = arg.trim_prefix("--ss-batch=")
	if batch == "all":
		var result := []
		for group in BATCHES.values(): result.append_array(group)
		return result
	return BATCHES.get(batch, [])
static func spec(id: String) -> Dictionary:
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/tools/regional30.json"))
	return manifest.get(key(id), {})
static func enabled(id: String) -> bool:
	if id in HELD: return false
	var args := OS.get_cmdline_user_args()
	return "--legacy-regional-visual-art" not in args and ("--regional-visual-art-pilot" in args or id in ADMITTED)
