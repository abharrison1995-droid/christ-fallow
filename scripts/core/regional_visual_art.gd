extends RefCounted
## Visual-only selection. New motion clips are not gameplay-dispatched by this pilot.
const PILOT := {
	"reedwater_shore/oryctodromeus": "res://assets/models/review_or8/reedwater/oryctodromeus.glb",
	"reedwater_shore/anzu": "res://assets/models/review_or8/reedwater/anzu.glb",
	"reedwater_shore/parasaurolophus_reedbank": "res://assets/models/review_or8/reedwater/parasaurolophus_reedbank.glb",
	"reedwater_shore/scelidosaurus": "res://assets/models/review_or8/reedwater/scelidosaurus.glb",
	"reedwater_shore/giant_beaver": "res://assets/models/review_or8/reedwater/giant_beaver.glb",
	"reedwater_shore/stupendemys": "res://assets/models/review_or8/reedwater/stupendemys.glb",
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
	"reedwater_shore/oryctodromeus",
	"reedwater_shore/anzu",
	"reedwater_shore/parasaurolophus_reedbank",
	"reedwater_shore/scelidosaurus",
	"reedwater_shore/giant_beaver",
	"reedwater_shore/stupendemys",
	"awakening_valley/psittacosaurus",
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
		if not is_equal_approx(anim.length, float(expected[clip])):
			return false
		filtered.add_animation(clip, anim)
	if not filtered.has_animation(&"Idle") or not filtered.has_animation(&"Hit") or not filtered.has_animation(&"Death"):
		return false
	player.remove_animation_library(&"")
	player.add_animation_library(&"", filtered)
	return true

## Instance-local translations selected by actual posed-skin rays in three
## poses. Keep original bone attachments, zone shape and damage semantics.
## Qualified routes and opt-in diagnostics share the same instance-local fit.
const MARKER_OFFSETS := {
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
