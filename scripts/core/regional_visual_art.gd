extends RefCounted
## Visual-only selection. New motion clips are not gameplay-dispatched by this pilot.
const PILOT := {
	"awakening_valley/jefferson_ground_sloth": "res://assets/models/review_or8/eden/jefferson_ground_sloth.glb",
	"awakening_valley/maiasaura": "res://assets/models/review_or8/eden/maiasaura.glb",
	"awakening_valley/glyptotherium": "res://assets/models/review_or8/eden/glyptotherium.glb",
	"awakening_valley/struthiomimus": "res://assets/models/review_or8/eden/struthiomimus.glb",
	"embercrest_badlands/pronghorn": "res://assets/models/geometry62/embercrest_badlands/pronghorn.glb",
	"siltfen_marsh/capybara": "res://assets/models/geometry62/siltfen_marsh/capybara.glb",
}
## Candidate-only qualified routes. Explicit legacy flag remains a rollback.
const QUALIFIED := ["awakening_valley/glyptotherium"]
const LEGACY := "--legacy-regional-visual-art"
const ENABLE := "--regional-visual-art-pilot"

static func candidate_for(key: String, args: PackedStringArray) -> String:
	if LEGACY in args or (ENABLE not in args and key not in QUALIFIED):
		return ""
	return PILOT.get(key, "")

## Import adds BS_ visual-study clips. Keep the original names and resource
## timing so the existing alphabetical attack selector cannot select a study.
## Never remove animations from a shared imported library.
static func preserve_source_motion(model: Node3D) -> bool:
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player == null or not player.has_animation_library(&""):
		return false
	var original := player.get_animation_library(&"")
	var filtered := AnimationLibrary.new()
	for clip: StringName in original.get_animation_list():
		if not String(clip).begins_with("BS_"):
			filtered.add_animation(clip, original.get_animation(clip))
	if not filtered.has_animation(&"Idle") or not filtered.has_animation(&"Hit") or not filtered.has_animation(&"Death"):
		return false
	player.remove_animation_library(&"")
	player.add_animation_library(&"", filtered)
	return true
