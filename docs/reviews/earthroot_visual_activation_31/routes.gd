extends RefCounted
## Independent Earthroot scope and expected visual defaults.
const BATCHES := {
	"1": ["irish_elk", "saiga", "plains_zebra", "european_mouflon"],
	"2": ["steppe_bison", "wild_yak", "toxodon", "titanohyrax"],
	"3": ["iguanodon", "pachycephalosaurus", "ankylosaurus", "styracosaurus"],
	"4": ["paraceratherium", "diplodocus", "homotherium", "albertosaurus"],
	"5": ["corsac_fox", "common_kestrel", "great_bustard", "european_ground_squirrel"],
}
const HEIGHTS := {
	"irish_elk": 2.8916799856313244,
	"saiga": 1.5716799718644396,
	"plains_zebra": 1.9077762601773651,
	"european_mouflon": 1.389157154669832,
	"steppe_bison": 2.223983259928146,
	"wild_yak": 2.044977033627428,
	"toxodon": 1.6628270179491866,
	"titanohyrax": 0.8843428966942044,
	"iguanodon": 1.8042883900231281,
	"pachycephalosaurus": 1.6431557171807496,
	"ankylosaurus": 1.245929479598999,
	"styracosaurus": 2.22199995924257,
	"paraceratherium": 3.510808800214976,
	"diplodocus": 2.2720980717311607,
	"homotherium": 1.4711432572656795,
	"albertosaurus": 2.058975116324891,
	"corsac_fox": 0.6783341304766599,
	"common_kestrel": 0.4372023077009618,
	"great_bustard": 0.7018056786503782,
	"european_ground_squirrel": 0.29136278887190026,
}
const FISH := []
const BIRDS := ["common_kestrel", "great_bustard"]
const ADMITTED := ["toxodon", "titanohyrax", "iguanodon", "pachycephalosaurus", "ankylosaurus", "styracosaurus", "paraceratherium", "diplodocus", "homotherium", "albertosaurus", "corsac_fox", "european_ground_squirrel"]
const HELD := ["irish_elk", "plains_zebra", "wild_yak", "european_mouflon", "steppe_bison", "saiga", "common_kestrel", "great_bustard"]
static func key(id: String) -> String:
	return "earthroot_highlands/" + id
static func ids() -> Array:
	var batch := "all"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--er-batch="): batch = arg.trim_prefix("--er-batch=")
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
