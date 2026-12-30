extends "res://scripts/tools/verify_tribal_uniform.gd"
## Session-only uniform review. Leave live registries and original scenes alone.

func _run() -> void:
	if not Harness.isolated_user_data():
		quit(1)
		return
	var uniforms: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/tools/final_four/uniform.json"))
	for row: Dictionary in uniforms.values():
		if FileAccess.get_sha256(row.scene) != row.sha256 or FileAccess.get_sha256(row.original) != row.original_sha256:
			quit(1)
			return
		Trial._review_gear[row.original] = {"path": row.scene}
		var garment := Trial._instantiate_model(row.original)
		if not _check(garment != null and garment.scene_file_path == row.scene, "Mounted " + row.scene):
			quit(1)
			return
		garment.free()
	await super._run()


func _wears(mesh_node: MeshInstance3D, source_path: String, material: String, srgb: Variant) -> bool:
	if Trial._review_gear.has(source_path):
		source_path = Trial._review_gear[source_path].path
	return super._wears(mesh_node, source_path, material, srgb)


func _report_triangles(unit: Node, approach: String) -> void:
	if approach != "B":
		super._report_triangles(unit, approach)
		return
	var rig := unit._skinned_trial as Trial
	var garment := rig._skeleton.get_node_or_null(Trial.UNIFORM_NODE)
	var overlay := _triangles(garment) if garment != null else 0
	var gear := 0
	for child in rig._skeleton.get_children():
		if child is BoneAttachment3D:
			gear += _triangles(child, true)
	_check(overlay == 1080 and gear > 0, "Approved Batch 08 overlay and equipped role")
	print("BATCH08 ", unit._get_class_key(), " overlay=", overlay, " equipment=", gear,
		" combined=", overlay + gear, " legacy_budget_excess=", maxi(0, overlay + gear - 1300))
	# Art approval does not waive the original combined equipment gate.
	_check(overlay + gear <= 1300, "%s combined uniform and gear %d exceeds 1300" % [unit._get_class_key(), overlay + gear])
