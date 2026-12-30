extends RefCounted
## Explicit approved visual routes for Hollow Jaw and Cave-Kin. No save or rule changes.
const KIN := {
	"res://assets/models/characters/lineages/caveman/caveman_braided.glb": "res://assets/models/final_four/kin/caveman_braided.glb",
	"res://assets/models/characters/lineages/caveman/caveman_broad.glb": "res://assets/models/final_four/kin/caveman_broad.glb",
	"res://assets/models/characters/lineages/caveman/caveman_cropped.glb": "res://assets/models/final_four/kin/caveman_cropped.glb",
	"res://assets/models/characters/lineages/caveman/caveman_twin_knots.glb": "res://assets/models/final_four/kin/caveman_twin_knots.glb",
	"res://assets/models/cave/deep_dwellers/deeproot_man.glb": "res://assets/models/final_four/kin/deeproot_man.glb",
	"res://assets/models/cave/deep_dwellers/deeproot_woman.glb": "res://assets/models/final_four/kin/deeproot_woman.glb",
	"res://assets/models/cave/deep_dwellers/gloomcap_man.glb": "res://assets/models/final_four/kin/gloomcap_man.glb",
	"res://assets/models/cave/deep_dwellers/gloomcap_woman.glb": "res://assets/models/final_four/kin/gloomcap_woman.glb",
	"res://assets/models/cave/deep_dwellers/deeproot_child.glb": "res://assets/models/final_four/kin/deeproot_child.glb",
	"res://assets/models/cave/deep_dwellers/gloomcap_child.glb": "res://assets/models/final_four/kin/gloomcap_child.glb",
	"res://assets/models/characters/lineages/caveman/caveman_boy.glb": "res://assets/models/final_four/kin/caveman_boy.glb",
	"res://assets/models/characters/lineages/caveman/caveman_child.glb": "res://assets/models/final_four/kin/caveman_child.glb",
}
const PROPS := {
	"res://assets/models/cave/cave_entry_and_light/cave_light_ember_pit.glb": "res://assets/models/review_or8/props/cave_light_ember_pit.glb",
	"res://assets/models/cave/cave_sound_and_lore/tipped_pot.glb": "res://assets/models/review_or8/props/tipped_pot.glb",
	"res://assets/models/cave/waking_hollow/hollow_sleeping_pelt.glb": "res://assets/models/review_or8/props/hollow_sleeping_pelt.glb",
	"res://assets/models/cave/waking_hollow/hollow_skull_totem.glb": "res://assets/models/review_or8/props/hollow_skull_totem.glb",
	"res://assets/models/cave/waking_hollow/hollow_flint_nodule.glb": "res://assets/models/review_or8/props/hollow_flint_nodule.glb",
	"res://assets/models/cave/waking_hollow/hollow_deadwood.glb": "res://assets/models/review_or8/props/hollow_deadwood.glb",
	"res://assets/models/cave/cave_sound_and_lore/shroom_inkcap.glb": "res://assets/models/review_or8/props/shroom_inkcap.glb",
	"res://assets/models/cave/waking_hollow/hollow_loot_bundle.glb": "res://assets/models/review_or8/props/hollow_loot_bundle.glb",
	"res://assets/models/cave/waking_hollow/hollow_hunter_remains.glb": "res://assets/models/review_or8/props/hollow_hunter_remains.glb",
	"res://assets/models/cave/waking_hollow/hollow_hide_target.glb": "res://assets/models/review_or8/props/hollow_hide_target.glb",
	"res://assets/models/cave/waking_hollow/hollow_captive_stake.glb": "res://assets/models/review_or8/props/hollow_captive_stake.glb",
	"res://assets/models/cave/waking_hollow/hollow_captive_bindings.glb": "res://assets/models/review_or8/props/hollow_captive_bindings.glb",
	"res://assets/models/cave/waking_hollow/hollow_gate_tusks.glb": "res://assets/models/review_or8/props/hollow_gate_tusks.glb",
	"res://assets/models/cave/waking_hollow/hollow_bone_fence.glb": "res://assets/models/review_or8/props/hollow_bone_fence.glb",
	"res://assets/models/cave/waking_hollow/hollow_bone_pile.glb": "res://assets/models/review_or8/props/hollow_bone_pile.glb",
	"res://assets/models/cave/traversal/rockfall_scatter.glb": "res://assets/models/review_or8/props/rockfall_scatter.glb",
	"res://assets/models/cave/cave_entry_and_light/cave_light_wall_sconce.glb": "res://assets/models/final_four/caves/cave_light_wall_sconce.glb",
	"res://assets/models/cave/cave_entry_and_light/cave_light_glow_fungus.glb": "res://assets/models/final_four/caves/cave_light_glow_fungus.glb",
	"res://assets/models/cave/cave_entry_and_light/cave_light_glow_worm_patch.glb": "res://assets/models/final_four/caves/cave_light_glow_worm_patch.glb",
	"res://assets/models/cave/cave_sound_and_lore/shroom_shelf_fungus.glb": "res://assets/models/final_four/caves/shroom_shelf_fungus.glb",
	"res://assets/models/cave/cave_sound_and_lore/cave_flint_vein.glb": "res://assets/models/final_four/caves/cave_flint_vein.glb",
	"res://assets/models/cave/cave_sound_and_lore/cave_ochre_vein.glb": "res://assets/models/final_four/caves/cave_ochre_vein.glb",
	"res://assets/models/cave/cave_sound_and_lore/shroom_ochre_bracket.glb": "res://assets/models/final_four/caves/shroom_ochre_bracket.glb",
	"res://assets/models/cave/shrine/shrine_wet_patch.glb": "res://assets/models/final_four/caves/shrine_wet_patch.glb",
	"res://assets/models/cave/shrine/shrine_altar.glb": "res://assets/models/final_four/caves/shrine_altar.glb",
	"res://assets/models/cave/shrine/shrine_return_gate.glb": "res://assets/models/final_four/caves/shrine_return_gate.glb",
	"res://assets/models/cave/shrine/shrine_wall_strata.glb": "res://assets/models/final_four/caves/shrine_wall_strata.glb",
	"res://assets/models/cave/shrine/shrine_painted_panel.glb": "res://assets/models/final_four/caves/shrine_painted_panel.glb",
	"res://assets/models/cave/shrine/shrine_splitstone_ledge.glb": "res://assets/models/final_four/caves/shrine_splitstone_ledge.glb",
	"res://assets/models/cave/cave_sound_and_lore/cave_stalagmite_small.glb": "res://assets/models/final_four/caves/cave_stalagmite_small.glb",
	"res://assets/models/cave/cave_sound_and_lore/cave_cavein_debris.glb": "res://assets/models/final_four/caves/cave_cavein_debris.glb",
}
const FAUNA := {
	"res://assets/models/cave/wildlife/hollow_jaw_cave_lion.glb": "res://assets/models/wildlife/review30/hollow_jaw_cave_lion.scn",
	"res://assets/models/cave/wildlife/hollow_jaw_cave_hyena.glb": "res://assets/models/wildlife/review30/hollow_jaw_cave_hyena.scn",
	"res://assets/models/cave/wildlife/hollow_jaw_brown_bear.glb": "res://assets/models/review_or8/bears/hollow_jaw_brown_bear.glb",
	"res://assets/models/cave/wildlife/hollow_jaw_giant_bat.glb": "res://assets/models/geometry62/hollow/hollow_jaw_giant_bat.glb",
	"res://assets/models/cave/wildlife/hollow_jaw_cave_salamander.glb": "res://assets/models/geometry62/hollow/hollow_jaw_cave_salamander.glb",
}

static func _resolve(path: String, mapping: Dictionary) -> String:
	if "--legacy-expedition-art" in OS.get_cmdline_user_args():
		return path
	var candidate: String = mapping.get(path, path)
	return candidate if ResourceLoader.exists(candidate, "PackedScene") else path

static func kin(path: String) -> String:
	return _resolve(path, KIN)

static func prop(path: String) -> String:
	return _resolve(path, PROPS)

static func fauna(path: String) -> String:
	return _resolve(path, FAUNA)

## Reuse the opening contact calibration for identical reviewed lion/hyena
## skins, including restore_snapshot's remount. Dimensions/probes unchanged.
static func fit_markers(model: Node3D) -> void:
	var lion := model.scene_file_path == "res://assets/models/wildlife/review30/hollow_jaw_cave_lion.scn"
	if not lion and model.scene_file_path != "res://assets/models/wildlife/review30/hollow_jaw_cave_hyena.scn":
		return
	for marker: MeshInstance3D in model.find_children("HitZone_*", "MeshInstance3D", true, false):
		if marker.name == "HitZone_Legs_HindL":
			marker.position = Vector3(0.007467, 0.076726, 0.144956) if lion else Vector3(0.007129, 0.031883, 0.079384)
		elif marker.name == "HitZone_Legs_HindR":
			marker.position = Vector3(0.006699, 0.083274, 0.149715) if lion else Vector3(0.004882, 0.033571, 0.079004)
