extends "res://scripts/tools/verify_physical_combat.gd"
## Follow the same six real grip lanes, adding rendered wrist/hand pose checks.
var grip_id := ""
var sample_tick := 0
var sample_count := 0
var max_gap := 0.0
var finite_pose := true
var visible_skin := true
var review_folder := ""
var pilot_requested := "--legacy-equipped-grip" not in OS.get_cmdline_user_args()


func _review_arms() -> void:
	if "--all-melee-grips" not in OS.get_cmdline_user_args():
		await super._review_arms()
		return
	for id: String in WeaponGeometry.PARTS:
		if WeaponGeometry.spec_for(id).get("frame") != "BARBED_JAVELIN":
			await _grip_take(id)


func _grip_take(id: String) -> void:
	grip_id = id
	sample_tick = 0
	sample_count = 0
	max_gap = 0.0
	finite_pose = true
	visible_skin = true
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			review_folder = arg.trim_prefix("--out-dir=")
	await super._grip_take(id)
	if pilot_requested:
		_check(sample_count > 20, id + " actual articulated hand visible across grip lane")
		_check(finite_pose and visible_skin and max_gap < 0.002, "%s high-detail grip centre follows live marker (%.5f m)" % [id, max_gap])
	print("EQUIPPED_GRIP ", id, " samples=", sample_count, " peak=", max_gap)
	grip_id = ""


func _steps(count: int) -> void:
	await super._steps(count)
	if grip_id.is_empty() or not is_instance_valid(pc) or not is_instance_valid(pc._fp_viewmodel):
		return
	var vm: Node3D = pc._fp_viewmodel
	if vm._built_weapon_id != grip_id or not vm.visible:
		return
	sample_tick += count
	var pilot: Node3D = vm.equipped_grip_pilot
	if is_instance_valid(pilot):
		for side: String in pilot.active_sides:
			var index: int = pilot.skeleton.find_bone("Hand" + side)
			var actual: Vector3 = pilot.skeleton.get_bone_global_pose(index) * (pilot.channel_offsets[side] as Vector3)
			var expected: Vector3 = pilot.active_sides[side]
			finite_pose = finite_pose and actual.is_finite()
			visible_skin = visible_skin and pilot.arms[side].is_visible_in_tree()
			max_gap = maxf(max_gap, actual.distance_to(expected))
			sample_count += 1
	if not review_folder.is_empty() and sample_tick in [12, 30, 46, 69, 98]:
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		image.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		image.save_png(review_folder.path_join("%s-%03d.png" % [grip_id.to_lower(), sample_tick]))
