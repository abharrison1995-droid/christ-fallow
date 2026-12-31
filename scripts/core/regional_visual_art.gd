extends RefCounted
## Visual-only selection. New motion clips are not gameplay-dispatched by this pilot.
const PILOT := {
	"splitstone_canyon/acrocanthosaurus": "res://assets/models/regional_review/splitstone_canyon/acrocanthosaurus.glb",
	"splitstone_canyon/megalania": "res://assets/models/regional_review/splitstone_canyon/megalania.glb",
	"splitstone_canyon/ringtail": "res://assets/models/regional_review/splitstone_canyon/ringtail.glb",
	"splitstone_canyon/rock_hyrax": "res://assets/models/regional_review/splitstone_canyon/rock_hyrax.glb",
	"splitstone_canyon/golden_jackal": "res://assets/models/regional_review/splitstone_canyon/golden_jackal.glb",
	"splitstone_canyon/daeodon": "res://assets/models/regional_review/splitstone_canyon/daeodon.glb",
	"splitstone_canyon/arctodus": "res://assets/models/regional_review/splitstone_canyon/arctodus.glb",
	"splitstone_canyon/dilophosaurus": "res://assets/models/regional_review/splitstone_canyon/dilophosaurus.glb",
	"splitstone_canyon/therizinosaurus": "res://assets/models/regional_review/splitstone_canyon/therizinosaurus.glb",
	"splitstone_canyon/amargasaurus": "res://assets/models/regional_review/splitstone_canyon/amargasaurus.glb",
	"splitstone_canyon/cougar": "res://assets/models/regional_review/splitstone_canyon/cougar.glb",
	"splitstone_canyon/cave_hyena": "res://assets/models/regional_review/splitstone_canyon/cave_hyena.glb",
	"splitstone_canyon/desert_bighorn_sheep": "res://assets/models/regional_review/splitstone_canyon/desert_bighorn_sheep.glb",
	"splitstone_canyon/macrauchenia": "res://assets/models/regional_review/splitstone_canyon/macrauchenia.glb",
	"splitstone_canyon/coelophysis": "res://assets/models/regional_review/splitstone_canyon/coelophysis.glb",
	"splitstone_canyon/kentrosaurus": "res://assets/models/regional_review/splitstone_canyon/kentrosaurus.glb",
	"earthroot_highlands/corsac_fox": "res://assets/models/regional_review/earthroot_highlands/corsac_fox.glb",
	"earthroot_highlands/european_ground_squirrel": "res://assets/models/regional_review/earthroot_highlands/european_ground_squirrel.glb",
	"earthroot_highlands/paraceratherium": "res://assets/models/regional_review/earthroot_highlands/paraceratherium.glb",
	"earthroot_highlands/diplodocus": "res://assets/models/regional_review/earthroot_highlands/diplodocus.glb",
	"earthroot_highlands/homotherium": "res://assets/models/regional_review/earthroot_highlands/homotherium.glb",
	"earthroot_highlands/albertosaurus": "res://assets/models/regional_review/earthroot_highlands/albertosaurus.glb",
	"earthroot_highlands/iguanodon": "res://assets/models/regional_review/earthroot_highlands/iguanodon.glb",
	"earthroot_highlands/pachycephalosaurus": "res://assets/models/regional_review/earthroot_highlands/pachycephalosaurus.glb",
	"earthroot_highlands/ankylosaurus": "res://assets/models/regional_review/earthroot_highlands/ankylosaurus.glb",
	"earthroot_highlands/styracosaurus": "res://assets/models/regional_review/earthroot_highlands/styracosaurus.glb",
	"earthroot_highlands/toxodon": "res://assets/models/regional_review/earthroot_highlands/toxodon.glb",
	"earthroot_highlands/titanohyrax": "res://assets/models/regional_review/earthroot_highlands/titanohyrax.glb",
	"crown_peaks/harrington_goat": "res://assets/models/regional_review/crown_peaks/harrington_goat.glb",
	"crown_peaks/broad_fronted_moose": "res://assets/models/regional_review/crown_peaks/broad_fronted_moose.glb",
	"crown_peaks/bootherium": "res://assets/models/regional_review/crown_peaks/bootherium.glb",
	"crown_peaks/edmontosaurus": "res://assets/models/regional_review/crown_peaks/edmontosaurus.glb",
	"crown_peaks/snow_leopard": "res://assets/models/geometry62/crown_peaks/snow_leopard.glb",
	"crown_peaks/cave_lion": "res://assets/models/regional_review/crown_peaks/cave_lion.glb",
	"crown_peaks/wolverine": "res://assets/models/geometry62/crown_peaks/wolverine.glb",
	"crown_peaks/cryolophosaurus": "res://assets/models/regional_review/crown_peaks/cryolophosaurus.glb",
	"crown_peaks/nanuqsaurus": "res://assets/models/geometry62/crown_peaks/nanuqsaurus.glb",
	"crown_peaks/giant_pika": "res://assets/models/regional_review/crown_peaks/giant_pika.glb",
	"crown_peaks/himalayan_marmot": "res://assets/models/regional_review/crown_peaks/himalayan_marmot.glb",
	"embercrest_badlands/camelops": "res://assets/models/geometry62/embercrest_badlands/camelops.glb",
	"embercrest_badlands/oviraptor": "res://assets/models/geometry62/embercrest_badlands/oviraptor.glb",
	"embercrest_badlands/collared_peccary": "res://assets/models/geometry62/embercrest_badlands/collared_peccary.glb",
	"embercrest_badlands/protoceratops": "res://assets/models/geometry62/embercrest_badlands/protoceratops.glb",
	"embercrest_badlands/doedicurus": "res://assets/models/geometry62/embercrest_badlands/doedicurus.glb",
	"embercrest_badlands/uintatherium": "res://assets/models/geometry62/embercrest_badlands/uintatherium.glb",
	"siltfen_marsh/corythosaurus": "res://assets/models/geometry62/siltfen_marsh/corythosaurus.glb",
	"siltfen_marsh/ouranosaurus": "res://assets/models/geometry62/siltfen_marsh/ouranosaurus.glb",
	"siltfen_marsh/moeritherium": "res://assets/models/geometry62/siltfen_marsh/moeritherium.glb",
	"siltfen_marsh/diprotodon": "res://assets/models/geometry62/siltfen_marsh/diprotodon.glb",
	"siltfen_marsh/nigersaurus": "res://assets/models/geometry62/siltfen_marsh/nigersaurus.glb",
	"reedwater_shore/archaeopteryx": "res://assets/models/final_four/shore/archaeopteryx.glb",
	"reedwater_shore/champsosaurus": "res://assets/models/review_or8/reedwater/champsosaurus.glb",
	"reedwater_shore/baryonyx": "res://assets/models/review_or8/reedwater/baryonyx.glb",
	"crown_peaks/scolosaurus": "res://assets/models/geometry62/crown_peaks/scolosaurus.glb",
	"crown_peaks/pachyrhinosaurus": "res://assets/models/geometry62/crown_peaks/pachyrhinosaurus.glb",
	"crown_peaks/woolly_rhinoceros": "res://assets/models/geometry62/crown_peaks/woolly_rhinoceros.glb",
	"crown_peaks/leaellynasaura": "res://assets/models/geometry62/crown_peaks/leaellynasaura.glb",
	"crown_peaks/himalayan_tahr": "res://assets/models/geometry62/crown_peaks/himalayan_tahr.glb",
	"crown_peaks/siberian_ibex": "res://assets/models/geometry62/crown_peaks/siberian_ibex.glb",
	"reedwater_shore/oryctodromeus": "res://assets/models/review_or8/reedwater/oryctodromeus.glb",
	"reedwater_shore/anzu": "res://assets/models/review_or8/reedwater/anzu.glb",
	"reedwater_shore/parasaurolophus_reedbank": "res://assets/models/review_or8/reedwater/parasaurolophus_reedbank.glb",
	"reedwater_shore/scelidosaurus": "res://assets/models/review_or8/reedwater/scelidosaurus.glb",
	"reedwater_shore/giant_beaver": "res://assets/models/review_or8/reedwater/giant_beaver.glb",
	"reedwater_shore/stupendemys": "res://assets/models/review_or8/reedwater/stupendemys.glb",
	"awakening_valley/elk_wapiti": "res://assets/models/wildlife/review30/elk_wapiti.scn",
	"awakening_valley/western_horse": "res://assets/models/wildlife/review30/western_horse.scn",
	"awakening_valley/psittacosaurus": "res://assets/models/review_or8/eden/psittacosaurus.glb",
	"awakening_valley/orodromeus": "res://assets/models/wildlife/review30/orodromeus.scn",
	"awakening_valley/hypsilophodon": "res://assets/models/wildlife/review30/hypsilophodon.scn",
	"awakening_valley/dryosaurus": "res://assets/models/wildlife/review30/dryosaurus.scn",
	"awakening_valley/stockoceros": "res://assets/models/wildlife/review30/stockoceros.scn",
	"awakening_valley/jefferson_ground_sloth": "res://assets/models/review_or8/eden/jefferson_ground_sloth.glb",
	"awakening_valley/maiasaura": "res://assets/models/review_or8/eden/maiasaura.glb",
	"awakening_valley/glyptotherium": "res://assets/models/review_or8/eden/glyptotherium.glb",
	"awakening_valley/struthiomimus": "res://assets/models/review_or8/eden/struthiomimus.glb",
	"embercrest_badlands/pronghorn": "res://assets/models/geometry62/embercrest_badlands/pronghorn.glb",
	"siltfen_marsh/capybara": "res://assets/models/geometry62/siltfen_marsh/capybara.glb",
}
## Candidate-only qualified routes. Explicit legacy flag remains a rollback.
const QUALIFIED := [
	"splitstone_canyon/acrocanthosaurus",
	"splitstone_canyon/megalania",
	"splitstone_canyon/ringtail",
	"splitstone_canyon/rock_hyrax",
	"splitstone_canyon/golden_jackal",
	"splitstone_canyon/daeodon",
	"splitstone_canyon/arctodus",
	"splitstone_canyon/dilophosaurus",
	"splitstone_canyon/therizinosaurus",
	"splitstone_canyon/amargasaurus",
	"splitstone_canyon/cougar",
	"splitstone_canyon/cave_hyena",
	"splitstone_canyon/desert_bighorn_sheep",
	"splitstone_canyon/macrauchenia",
	"splitstone_canyon/coelophysis",
	"splitstone_canyon/kentrosaurus",
	"earthroot_highlands/corsac_fox",
	"earthroot_highlands/european_ground_squirrel",
	"earthroot_highlands/paraceratherium",
	"earthroot_highlands/diplodocus",
	"earthroot_highlands/homotherium",
	"earthroot_highlands/albertosaurus",
	"earthroot_highlands/iguanodon",
	"earthroot_highlands/pachycephalosaurus",
	"earthroot_highlands/ankylosaurus",
	"earthroot_highlands/styracosaurus",
	"earthroot_highlands/toxodon",
	"earthroot_highlands/titanohyrax",
	"embercrest_badlands/camelops",
	"embercrest_badlands/oviraptor",
	"embercrest_badlands/collared_peccary",
	"siltfen_marsh/corythosaurus",
	"siltfen_marsh/ouranosaurus",
	"embercrest_badlands/protoceratops",
	"embercrest_badlands/doedicurus",
	"embercrest_badlands/uintatherium",
	"siltfen_marsh/moeritherium",
	"siltfen_marsh/diprotodon",
	"siltfen_marsh/nigersaurus",
	"crown_peaks/siberian_ibex",
	"crown_peaks/himalayan_tahr",
	"crown_peaks/leaellynasaura",
	"reedwater_shore/archaeopteryx",
	"reedwater_shore/baryonyx",
	"reedwater_shore/champsosaurus",
	"awakening_valley/elk_wapiti",
	"awakening_valley/western_horse",
	"crown_peaks/scolosaurus",
	"crown_peaks/pachyrhinosaurus",
	"crown_peaks/woolly_rhinoceros",
	"reedwater_shore/oryctodromeus",
	"reedwater_shore/anzu",
	"reedwater_shore/parasaurolophus_reedbank",
	"reedwater_shore/scelidosaurus",
	"reedwater_shore/giant_beaver",
	"reedwater_shore/stupendemys",
	"awakening_valley/stockoceros",
	"awakening_valley/orodromeus",
	"awakening_valley/hypsilophodon",
	"awakening_valley/dryosaurus",
	"awakening_valley/glyptotherium",
	"awakening_valley/maiasaura",
	"awakening_valley/jefferson_ground_sloth",
	"awakening_valley/struthiomimus",
	"embercrest_badlands/pronghorn",
	"siltfen_marsh/capybara",
]
const LEGACY := "--legacy-regional-visual-art"
const ENABLE := "--regional-visual-art-pilot"

static func candidate_for(key: String, args: PackedStringArray) -> String:
	if LEGACY in args or (ENABLE not in args and key not in QUALIFIED):
		return ""
	return PILOT.get(key, "")

## Import adds BS_ visual-study clips. Keep the original names and resource
## timing so the existing alphabetical attack selector cannot select a study.
## Never remove animations from a shared imported library.
static var _source_contracts: Dictionary

static func preserve_source_motion(model: Node3D, key: String) -> bool:
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player == null or not player.has_animation_library(&""):
		return false
	var original := player.get_animation_library(&"")
	if _source_contracts.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/core/regional_visual_contracts.json"))
		if not data is Dictionary:
			return false
		_source_contracts = data
	var contract: Dictionary = _source_contracts.get(key, {})
	if contract.get("scene", "") != model.scene_file_path:
		return false
	var expected: Dictionary = contract.get("clips", {})
	var filtered := AnimationLibrary.new()
	for clip: String in expected:
		if not original.has_animation(clip):
			return false
		var anim := original.get_animation(clip)
		var length: float = float(expected[clip])
		if not is_equal_approx(anim.length, length):
			anim = _matched_visual_duration(key, clip, anim, length)
			if anim == null:
				return false
		filtered.add_animation(clip, anim)
	if not filtered.has_animation(&"Idle") or not filtered.has_animation(&"Hit") or not filtered.has_animation(&"Death"):
		return false
	player.remove_animation_library(&"")
	player.add_animation_library(&"", filtered)
	return true

## Instance-local translations selected by actual posed-skin rays in three
## poses. Keep original bone attachments, zone shape and damage semantics.
## This is a diagnostic fit for opt-in routes until live hit gates pass.
const MARKER_OFFSETS := {
	"splitstone_canyon/acrocanthosaurus": {
		"HitZone_Legs_HL": Vector3(0.000000000, 0.000000000, -0.132459879),
		"HitZone_Legs_HR": Vector3(0.000000000, -0.132459879, 0.000000000),
	},
	"splitstone_canyon/ringtail": {
		"HitZone_Legs_HL": Vector3(0.000000000, 0.000000000, -0.027180001),
		"HitZone_Legs_HR": Vector3(0.000000000, 0.000000000, -0.027180001),
	},
	"splitstone_canyon/daeodon": {
		"HitZone_Legs_HL": Vector3(0.000000000, 0.000000000, -0.113618642),
	},
	"splitstone_canyon/dilophosaurus": {
		"HitZone_Legs_HL": Vector3(0.000000000, 0.000000000, -0.094575226),
		"HitZone_Legs_HR": Vector3(0.000000000, -0.094575226, 0.000000000),
	},
	"splitstone_canyon/golden_jackal": {
		"HitZone_Legs_HL": Vector3(0.000000000, 0.000000000, -0.053639993),
		"HitZone_Legs_HR": Vector3(0.000000000, 0.000000000, -0.053639993),
	},
	"splitstone_canyon/cave_hyena": {
		"HitZone_Head": Vector3(0.000000000, -0.066582538, 0.000000000),
		"HitZone_Legs_Fore_L": Vector3(0.000000000, 0.066582538, 0.066582538),
		"HitZone_Legs_Fore_R": Vector3(0.000000000, 0.066582538, 0.066582538),
		"HitZone_Legs_Hind_L": Vector3(0.000000000, -0.066582538, -0.066582538),
		"HitZone_Legs_Hind_R": Vector3(0.000000000, 0.066582538, -0.066582538),
	},
	"splitstone_canyon/cougar": {
		"HitZone_Legs_HL": Vector3(0.000000000, 0.000000000, -0.063266098),
		"HitZone_Legs_HR": Vector3(0.000000000, -0.063266098, 0.000000000),
	},
	"splitstone_canyon/desert_bighorn_sheep": {
		"HitZone_Legs_HL": Vector3(0.0, 0.0, -0.077934146),
		"HitZone_Legs_HR": Vector3(0.0, -0.077934146, 0.0),
	},
	"splitstone_canyon/macrauchenia": {
		"HitZone_Legs_HL": Vector3(0.0, 0.0, -0.116479509),
		"HitZone_Legs_HR": Vector3(0.0, -0.116479509, 0.0),
	},
	"splitstone_canyon/coelophysis": {
		"HitZone_Body": Vector3(0.0, 0.054408018, 0.0),
		"HitZone_Legs_HL": Vector3(0.0, 0.0, -0.054408018),
		"HitZone_Legs_HR": Vector3(0.0, 0.0, -0.054408018),
	},
	"crown_peaks/harrington_goat": {
		"HitZone_Legs_HL": Vector3(0.000000, 0.000000, -0.082020),
		"HitZone_Legs_HR": Vector3(0.000000, -0.082020, 0.000000),
	},
	"crown_peaks/broad_fronted_moose": {
		"HitZone_Legs_HL": Vector3(0.000000, 0.000000, -0.153960),
		"HitZone_Legs_HR": Vector3(0.000000, 0.000000, -0.153960),
	},
	"crown_peaks/edmontosaurus": {
		"HitZone_Legs_HL": Vector3(0.000000, 0.000000, -0.118380),
		"HitZone_Legs_HR": Vector3(0.000000, 0.000000, -0.118380),
	},
	"crown_peaks/snow_leopard": {
		"HitZone_Legs_HL": Vector3(0.000000, 0.000000, -0.060000),
		"HitZone_Legs_HR": Vector3(0.000000, -0.060000, 0.000000),
	},
	"crown_peaks/cave_lion": {
		"HitZone_Legs_HL": Vector3(0.000000, 0.000000, -0.086640),
		"HitZone_Legs_HR": Vector3(0.000000, -0.086640, 0.000000),
	},
	"crown_peaks/wolverine": {
		"HitZone_Legs_HL": Vector3(0.000000, 0.000000, -0.039000),
		"HitZone_Legs_HR": Vector3(0.000000, 0.039000, 0.000000),
	},
	"crown_peaks/cryolophosaurus": {
		"HitZone_Legs_HL": Vector3(0.000000, 0.000000, -0.111960),
		"HitZone_Legs_HR": Vector3(0.000000, 0.000000, -0.111960),
	},
	"crown_peaks/nanuqsaurus": {
		"HitZone_Legs_HL": Vector3(0.000000, 0.000000, -0.126000),
		"HitZone_Legs_HR": Vector3(0.000000, 0.000000, -0.126000),
	},
	"earthroot_highlands/corsac_fox": {
		"HitZone_Legs_HL": Vector3(0.000000, 0.000000, -0.040700),
		"HitZone_Legs_HR": Vector3(0.000000, 0.000000, -0.040700),
	},
	"earthroot_highlands/european_ground_squirrel": {
		"HitZone_Legs_FR": Vector3(-0.007100, 0.027700, 0.003000),
	},
	"earthroot_highlands/diplodocus": {
	},
	"earthroot_highlands/paraceratherium": {
	},
	"earthroot_highlands/homotherium": {
		"HitZone_Legs_HL": Vector3(0.023500, 0.198100, 0.028400),
		"HitZone_Legs_HR": Vector3(-0.023100, 0.165800, 0.005400),
	},
	"earthroot_highlands/albertosaurus": {
		"HitZone_Legs_HR": Vector3(-0.099400, 0.287600, -0.004800),
		"HitZone_Legs_HL": Vector3(0.075600, 0.308300, 0.040200),
		"HitZone_Body": Vector3(0.000000, 0.370616, 0.000000),
		"HitZone_Head": Vector3(0.000000, -0.123539, 0.000000),
	},
	"earthroot_highlands/styracosaurus": {
	},
	"earthroot_highlands/iguanodon": {
		"HitZone_Legs_HL": Vector3(0.103500, 0.259000, 0.015700),
		"HitZone_Legs_HR": Vector3(-0.123600, 0.210700, 0.013100),
		"HitZone_Legs_FL": Vector3(0.072172, 0.108257, 0.000000),
	},
	"earthroot_highlands/pachycephalosaurus": {
		"HitZone_Legs_HL": Vector3(0.064200, 0.203700, -0.006900),
		"HitZone_Legs_HR": Vector3(-0.064400, 0.202300, 0.016300),
		"HitZone_Body": Vector3(0.000000, 0.197179, 0.000000),
	},
	"earthroot_highlands/ankylosaurus": {
		"HitZone_Body": Vector3(0.000000, -0.149512, 0.000000),
	},
	"earthroot_highlands/titanohyrax": {
		"HitZone_Legs_HL": Vector3(0.000000, 0.000000, -0.053061),
		"HitZone_Legs_HR": Vector3(-0.035374, 0.000000, 0.000000),
	},
	"earthroot_highlands/toxodon": {
	},
	"embercrest_badlands/camelops": {
		"HitZone_Legs_HL": Vector3(0.0, 0.0, -0.1332),
		"HitZone_Legs_HR": Vector3(0.0, -0.1332, 0.0),
	},
	"embercrest_badlands/oviraptor": {
		"HitZone_Legs_HL": Vector3(0.0, 0.0, -0.0756),
		"HitZone_Legs_HR": Vector3(0.0, 0.0, -0.0756),
	},
	"embercrest_badlands/collared_peccary": {
		"HitZone_Legs_HL": Vector3(0.0, 0.0, -0.0486),
		"HitZone_Legs_HR": Vector3(0.0, -0.0486, 0.0),
	},
	"siltfen_marsh/corythosaurus": {
		"HitZone_Legs_HL": Vector3(0.0, 0.0, -0.1248),
		"HitZone_Legs_HR": Vector3(0.0, 0.0, -0.1248),
	},
	"siltfen_marsh/ouranosaurus": {
		"HitZone_Legs_HL": Vector3(0.0, 0.0, -0.1392),
		"HitZone_Legs_HR": Vector3(0.0, -0.1392, 0.0),
	},
	"crown_peaks/leaellynasaura": {
		"HitZone_Legs_FR": Vector3(-0.044, 0.0, 0.0),
		"HitZone_Legs_HL": Vector3(0.0, -0.066, 0.0),
		"HitZone_Legs_HR": Vector3(0.0, -0.066, 0.0),
	},
	"crown_peaks/himalayan_tahr": {
		"HitZone_Legs_HL": Vector3(0.0, 0.0, -0.084),
		"HitZone_Legs_HR": Vector3(0.0, 0.0, -0.084),
	},
	"crown_peaks/siberian_ibex": {
		"HitZone_Legs_HL": Vector3(0.0, 0.0, -0.09),
		"HitZone_Legs_HR": Vector3(0.0, -0.09, 0.0),
	},
	"reedwater_shore/archaeopteryx": {
		"HitZone_Head": Vector3(0.0, -0.066, 0.0),
		"HitZone_Legs_FL": Vector3(0.023335, 0.089335, 0.066),
		"HitZone_Legs_FR": Vector3(0.0, 0.066, 0.066),
		"HitZone_Legs_HL": Vector3(0.0, 0.0, -0.066),
		"HitZone_Legs_HR": Vector3(0.0, -0.066, 0.0),
	},
	"reedwater_shore/baryonyx": {
		"HitZone_Legs_HL": Vector3(0.0, 0.0, -0.12),
		"HitZone_Legs_HR": Vector3(0.0, -0.12, 0.0),
	},
	"reedwater_shore/champsosaurus": {
		"HitZone_Legs_FL": Vector3(0, 0.054, 0),
		"HitZone_Legs_HL": Vector3(0, 0.054, 0),
		"HitZone_Legs_FR": Vector3(0.0, 0.054, 0.0),
	},
	"awakening_valley/elk_wapiti": {
		"HitZone_Legs_HL": Vector3(0, 0, -0.12),
	},
	"awakening_valley/western_horse": {
		"HitZone_Head": Vector3(0, 0, 0.102),
		"HitZone_Legs_HL": Vector3(0, 0, -0.102),
	},
	"reedwater_shore/oryctodromeus": {
		"HitZone_Head": Vector3(0, -0.06, 0),
		"HitZone_Legs_FL": Vector3(0.04, 0, -0.06),
		"HitZone_Legs_FR": Vector3(-0.04, 0, -0.06),
		"HitZone_Legs_HR": Vector3(0.04, 0, 0),
	},
	"reedwater_shore/anzu": {
		"HitZone_Legs_FL": Vector3(0, 0.054, 0),
		"HitZone_Legs_FR": Vector3(-0.144, 0, 0),
		"HitZone_Body": Vector3(0, 0.108, 0),
	},
	"reedwater_shore/parasaurolophus_reedbank": {
		"HitZone_Body": Vector3(0, 0.18, 0),
		"HitZone_Legs_HL": Vector3(0, 0, -0.18),
		"HitZone_Legs_HR": Vector3(0, 0, -0.18),
	},
	"reedwater_shore/scelidosaurus": {
		"HitZone_Legs_HL": Vector3(0, 0, -0.072),
		"HitZone_Legs_HR": Vector3(0, 0, -0.072),
	},
	"reedwater_shore/giant_beaver": {
		"HitZone_Legs_HL": Vector3(-0.063, 0.027, 0),
	},
	"reedwater_shore/stupendemys": {
		"HitZone_Legs_HR": Vector3(-0.056, 0, 0),
		"HitZone_Legs_FL": Vector3(0.056, 0, 0),
		"HitZone_Legs_HL": Vector3(0.056, 0, 0),
	},
	"awakening_valley/stockoceros": {
		"HitZone_Legs_HL": Vector3(0, 0, -0.072),
	},
	"awakening_valley/orodromeus": {
		"HitZone_Head": Vector3(0, -0.054, 0),
		"HitZone_Legs_FL": Vector3(0, -0.054, 0),
		"HitZone_Legs_FR": Vector3(0, -0.054, 0),
		"HitZone_Legs_HR": Vector3(0, -0.054, 0),
	},
	"awakening_valley/hypsilophodon": {
		"HitZone_Legs_FL": Vector3(0, 0, 0.06),
		"HitZone_Legs_FR": Vector3(0, 0, 0.06),
		"HitZone_Legs_HL": Vector3(0, 0, -0.06),
		"HitZone_Legs_HR": Vector3(0, 0, -0.06),
	},
	"awakening_valley/dryosaurus": {
		"HitZone_Head": Vector3(0, -0.078, 0),
		"HitZone_Legs_FL": Vector3(0, -0.078, 0),
		"HitZone_Legs_FR": Vector3(0, -0.078, 0),
		"HitZone_Legs_HL": Vector3(0, 0, -0.078),
		"HitZone_Legs_HR": Vector3(0, 0, -0.078),
	},
	"awakening_valley/jefferson_ground_sloth": {
		"HitZone_Legs_Fore_L": Vector3(0, 0, 0.138),
		"HitZone_Legs_Fore_R": Vector3(0, 0, 0.138),
	},
	"awakening_valley/maiasaura": {
		"HitZone_Legs_HL": Vector3(0.12, -0.18, 0),
		"HitZone_Legs_HR": Vector3(0, -0.18, 0),
	},
	"awakening_valley/struthiomimus": {
		"HitZone_Legs_FL": Vector3(0, -0.108, 0),
		"HitZone_Legs_FR": Vector3(0, -0.108, 0),
		"HitZone_Legs_HL": Vector3(0, -0.108, 0),
		"HitZone_Legs_HR": Vector3(0, -0.108, 0),
	},
	"embercrest_badlands/pronghorn": {
		"HitZone_Legs_HL": Vector3(0, 0, -0.078),
		"HitZone_Legs_HR": Vector3(0, 0, -0.078),
	},
	"siltfen_marsh/capybara": {
		"HitZone_Legs_HL": Vector3(-0.036, 0, 0),
	},
}

static func fit_markers(model: Node3D, key: String, args: PackedStringArray) -> bool:
	if "--no-regional-visual-marker-fit" in args:
		return true
	var offsets: Dictionary = MARKER_OFFSETS.get(key, {})
	for name: String in offsets:
		var matches := model.find_children(name, "MeshInstance3D", true, false)
		if matches.size() != 1 or not matches[0].get_parent() is BoneAttachment3D:
			return false
		var marker := matches[0] as MeshInstance3D
		marker.position += offsets[name] as Vector3
	return true

## Two review30 scenes were packed at a slightly different import cadence.
## Preserve source animation clock by scaling the local copy's existing keys,
## not changing the gameplay dispatch clock or imported shared resource.
static func _matched_visual_duration(key: String, clip: String, anim: Animation, target_length: float) -> Animation:
	if key not in ["awakening_valley/elk_wapiti", "awakening_valley/western_horse"] or clip not in ["Idle", "Walk", "Run", "Hit"]:
		return null
	if anim.length <= 0.0 or target_length <= 0.0 or absf(target_length - anim.length) > 0.04:
		return null
	var scale := target_length / anim.length
	var copy := anim.duplicate(true) as Animation
	copy.length = target_length
	for track in copy.get_track_count():
		# Scale backward for a longer clock so each new key retains order.
		var indices := range(copy.track_get_key_count(track) - 1, -1, -1) if scale > 1.0 else range(copy.track_get_key_count(track))
		for i in indices:
			copy.track_set_key_time(track, i, copy.track_get_key_time(track, i) * scale)
	return copy
