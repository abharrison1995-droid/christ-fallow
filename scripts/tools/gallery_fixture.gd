extends RefCounted
## Select only inside a verifier process, before any scene or template is cached.


static func select() -> bool:
	var args := OS.get_cmdline_user_args()
	if not ("--gallery-1" in args or "--gallery-2" in args):
		return true
	var name := "grand_arena_tier2_stages.glb" if "--gallery-2" in args else "grand_arena_stages.glb"
	var path := "res://assets/models/buildings/approved/" + name
	if not ResourceLoader.exists(path, "PackedScene"):
		return false
	var builder: Script = load("res://scripts/core/world_mesh_builder.gd")
	builder._building_paths["GRAND_ARENA"] = path
	print("Gallery fixture ", path)
	return builder.building_scene_path("GRAND_ARENA") == path
