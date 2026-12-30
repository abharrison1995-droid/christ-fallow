extends RefCounted
## Exact approved, rear-grip-corrected shield visuals. Never change equipment
## IDs, stats, attack/guard geometry or the physical combat solver.
const PATHS := {
	"res://assets/models/gear/wood_shield.glb": "res://assets/models/gear/activation_shields/wood_shield_gripfit.glb",
	"res://assets/models/gear/bone_shield.glb": "res://assets/models/gear/activation_shields/bone_shield_gripfit.glb",
	"res://assets/models/gear/spearman/hide_buckler.glb": "res://assets/models/gear/activation_shields/hide_buckler_gripfit.glb",
}

static func resolve(path: String) -> String:
	if not PATHS.has(path) or "--legacy-shield-art" in OS.get_cmdline_user_args():
		return path
	var candidate: String = PATHS.get(path, path)
	return candidate if ResourceLoader.exists(candidate, "PackedScene") else path

static func is_source(path: String) -> bool:
	return PATHS.has(path)

static func is_refit(path: String) -> bool:
	return path in PATHS.values()
