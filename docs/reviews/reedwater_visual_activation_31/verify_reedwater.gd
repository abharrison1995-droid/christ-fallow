extends "res://docs/reviews/visual_wildlife_activation_31/verify_visual_pilot.gd"
## Independent six-route live campaign qualification. The visual is the base
## rig, so the contact-overlay flag stays false in both modes.

const ROUTES := [
	"reedwater_shore/oryctodromeus",
	"reedwater_shore/anzu",
	"reedwater_shore/parasaurolophus_reedbank",
	"reedwater_shore/scelidosaurus",
	"reedwater_shore/giant_beaver",
	"reedwater_shore/stupendemys",
]
const QUALIFIED_REEDWATER := [
	"reedwater_shore/oryctodromeus",
	"reedwater_shore/anzu",
	"reedwater_shore/parasaurolophus_reedbank",
	"reedwater_shore/scelidosaurus",
	"reedwater_shore/giant_beaver",
	"reedwater_shore/stupendemys",
]
const HEIGHTS := [1.0, 1.8, 3.0, 1.2, 0.9, 1.4]

func _run() -> void:
	if not Harness.isolated_user_data() or FileAccess.file_exists("user://christ_fallow_save.json"):
		quit(1)
		return
	var args: Array = Array(OS.get_cmdline_user_args())
	for arg in args:
		if arg.begins_with("--out-dir="): out_dir = arg.trim_prefix("--out-dir=")
	Spawns = load("res://scripts/systems/world_spawners.gd")
	Shot = load("res://scripts/entities/projectile_3d.gd")
	Sweep = load("res://scripts/entities/player_combat_sweep.gd")
	game = root.get_node("GameState")
	prefs = root.get_node("Preferences")
	game._placement_seed_rng.seed = 3719
	seed(3719)
	title = load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await process_frame
	if not await _new_game("Awaken in the Valley"):
		quit(1)
		return
	nav = game.get_overhaul_navigation()
	hero = game.get_faction_leader(0)
	station = _open_ground(hero.global_position)
	for i in ROUTES.size():
		profiles[ROUTES[i]] = {"body_height_ref": HEIGHTS[i]}
	cam = Camera3D.new()
	game.world_node.add_child(cam)
	cam.make_current()
	game.hud_controller.hide()
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/tools/review_or8/reedwater.json"))
	for key: String in ROUTES:
		if "--reedwater-only=" + key.get_file() not in args and args.any(func(arg): return arg.begins_with("--reedwater-only=")):
			continue
		var spec: Dictionary = manifest[key.get_file()]
		_check(Catalog.glb_path_for(key) == spec.original, key + " original catalog path")
		_check(Art.PILOT[key] == spec.scene, key + " reviewed scene path")
		_check(FileAccess.get_sha256(spec.original) == spec.original_sha256, key + " original SHA256")
		_check(FileAccess.get_sha256(spec.scene) == spec.sha256, key + " reviewed SHA256")
		var enabled: bool = Art.LEGACY not in args and (Art.ENABLE in args or key in QUALIFIED_REEDWATER)
		await visual_trial(key, enabled)
	print("REEDWATER VISUAL checks=", checks, " failures=", failures)
	quit(0 if failures == 0 else 1)

func visual_trial(key: String, enabled: bool) -> void:
	var a = spawn(key, station)
	await _frames(18)
	var model: Node3D = a._animal_pivot.get_child(0)
	var tris := 0
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.skin == null or not mesh.is_visible_in_tree(): continue
		for surface in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(surface)
			var indices: Variant = arrays[Mesh.ARRAY_INDEX]
			var vertices: Variant = arrays[Mesh.ARRAY_VERTEX]
			tris += (indices.size() if indices != null and indices.size() > 0 else vertices.size()) / 3
	var clip: StringName = a._attack_clip
	var seconds: float = a._bite_player.get_animation(clip).length if a._bite_player.has_animation(clip) else 0.0
	print("REEDWATER MODEL ", key, " path=", model.scene_file_path, " visible_skinned_triangles=", tris, " attack=", clip, " seconds=", seconds, " contact_overlay=", a._contact != null)
	_check(a._contact == null, key + " base rig without contact overlay")
	a.queue_free()
	await _frames(3)
	await super(key, enabled)

var chase_samples := 0

func sample(a, _key: String, _stage: String, _tick: int) -> bool:
	var moving: bool = a._bite_player != null and a._bite_player.current_animation in [&"Walk", &"Run"]
	if moving and a._animal_pivot.get_child(0).is_visible_in_tree():
		chase_samples += 1
		return true
	return false

func attacks(key: String) -> void:
	chase_samples = 0
	await super(key)
	_check(chase_samples > 0, key + " chase uses visible locomotion before contact")
