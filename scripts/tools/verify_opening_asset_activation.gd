extends "res://scripts/tools/verify_hollow_route.gd"
## Real title/creator and opening route; inspect the actual loaded art after
## initial wake and restored save, not just the import or staged catalog.
const EXPECTED := {"waking_whelp": {"health":98.0, "scale":0.92}, "waking_gallery_a": {"health":44.0, "scale":0.8}, "waking_gallery_b": {"health":44.0, "scale":0.8}}
var audited := 0

func _bind_world() -> void:
	super._bind_world()
	if not host.is_active():
		return
	var legacy := "--legacy-opening-art" in OS.get_cmdline_user_args()
	for key: String in EXPECTED:
		var actor := _foe(host,key)
		if not _check(actor != null, key + " real actor present"):
			continue
		var lion := key == "waking_whelp"
		var want := ("res://assets/models/cave/wildlife/hollow_jaw_cave_" if legacy else "res://assets/models/wildlife/review30/hollow_jaw_cave_") + ("lion" if lion else "hyena") + (".glb" if legacy else ".scn")
		var pivot := actor.get("_animal_pivot") as Node3D
		var rig := actor.get("cave_skeleton") as Skeleton3D
		var ap := actor.get("_bite_player") as AnimationPlayer
		var model := pivot.get_child(0) as Node3D if pivot != null and pivot.get_child_count() > 0 else null
		_check(actor.get("cave_visual_path") == want and model != null and model.scene_file_path == want and model.is_visible_in_tree(), key + " selected exact visible scene")
		_check(actor.get("cave_actor_id") == key and is_equal_approx(float(actor.get("max_hp")),float(EXPECTED[key].health)), key + " original identity and HP")
		_check(pivot != null and pivot.scale.is_equal_approx(Vector3.ONE * float(EXPECTED[key].scale)), key + " original scale")
		_check(rig != null and rig.get_bone_count() == 26 and rig.find_bone("CaveProbe_StrikeTip") >= 0 and actor.get("_hit_zones")._markers.size() == 6, key + " original probe and six hit markers")
		var strike := &"Pounce" if lion else &"Snap"
		_check(ap != null and ap.has_animation(strike) and ap.has_animation(&"GroundedRun") and ap.has_animation(&"GroundedWalk") and ap.has_animation(&"Hit") and ap.has_animation(&"Death") and ap.has_animation(&"Idle"), key + " original attack and locomotion clips")
		print("ACTIVATION ",key," ",want," ",FileAccess.get_sha256(want))
		audited += 1

func _story() -> void:
	await super._story()
	_check(audited >= 6, "Both initial and F10 opening actors audited")
