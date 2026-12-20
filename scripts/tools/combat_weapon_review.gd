extends RefCounted
## Imported model and rendered-sweep checks for the physical combat range.
const Geometry = preload("res://scripts/entities/weapon_geometry.gd")
const Data = preload("res://scripts/core/game_data.gd")

var directory := ""
var camera: Camera3D


func run(t) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			directory = arg.trim_prefix("--out-dir=")
	t.pc.k1j_enabled = true
	t.hud.hide()
	t.legend.hide()
	camera = Camera3D.new()
	t.root.add_child(camera)
	await _models(t)
	for id in ["DINO_TOOTH_SPEAR", "GREAT_SPEAR", "STONE_SPEAR", "OBSIDIAN_CLEAVER", "OBSIDIAN_KNIFE", "FLINT_DIRK"]:
		var pair: bool = Geometry.spec_for(id).frame == "FLINT_DIRK"
		for side in ([0, 1] if pair else [1]):
			for view in (["front", "side", "fp"] if pair else ["side", "fp"]):
				await _take(t, id, side, view)
	# Replay the original K1h cut on the normal launch path too.
	t.pc.k1j_enabled = false
	var check := {"gap": INF, "tip": 0.0, "samples": 0}
	var observe := _observe_bone_cut.bind(t, check)
	RenderingServer.frame_post_draw.connect(observe)
	await t._k1h_strike(camera, "BONE_KNIFE", "SLASH")
	await t._steps(10)
	RenderingServer.frame_post_draw.disconnect(observe)
	print("K1H BONE ", check)
	t._check(check.samples > 20 and check.gap > 0 and check.tip < 0.01, "original K1h left cut and return clear the body")
	t.pc.camera.current = true
	t.root.remove_child(camera)
	camera.queue_free()


func _observe_bone_cut(t, check: Dictionary) -> void:
	var rig: Skeleton3D = t.leader._skinned_trial._skeleton
	var mount := rig.get_node_or_null("Offhand") as Node3D
	if mount == null or not mount.get_child_count():
		return
	var point: Vector3 = mount.get_child(0).to_global(Geometry.spec_for("BONE_KNIFE").model_point)
	check.gap = minf(check.gap, _clearance(t.leader._physical_body, point))
	var solid: RefCounted = t.combat.solid
	if solid != null and solid.is_arm_active(0) and solid.world_ready[0]:
		check.samples += 1
		check.tip = maxf(check.tip, point.distance_to(solid.world_tip[0]))
		if solid.hit_count and not check.has("hit"):
			_photo(t, "BONE_KNIFE-K1h-hit")
			check.hit = true


func _photo(t, name: String) -> void:
	if not directory.is_empty():
		var image: Image = t.root.get_texture().get_image()
		if image.save_jpg(directory.path_join(name + ".jpg"), 0.96) != OK:
			t._check(false, "save " + name)


func _models(t) -> void:
	var paths := {}
	t._reset_lane("UNARMED", false, 6.0)
	camera.current = true
	camera.fov = 40
	camera.global_position = t.site + Vector3(-1.0, 1.35, -4.1)
	camera.look_at(t.site + Vector3(-1.0, 1.29, 0))
	for group in ["SPEAR", "CLUB", "KNIFE", "CLEAVER", "JAVELIN"]:
		var items: Array[Node3D] = []
		for id: String in Geometry.PARTS:
			if group not in id and not (group == "KNIFE" and id in ["FLINT_DIRK", "DEEP_SHIV"]):
				continue
			var spec := Geometry.spec_for(id)
			var path: String = Data.WEAPON_DEFS[id].glb_path
			var packed := load(path) as PackedScene
			t._check(packed != null and not paths.has(path), id + " distinct scene")
			if packed == null:
				continue
			paths[path] = true
			var model := packed.instantiate() as Node3D
			t.root.add_child(model)
			var count := 0
			var bounds := AABB()
			for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
				bounds = bounds.merge(mi.global_transform * mi.get_aabb())
				count += mi.mesh.get_faces().size() / 3
			print("MODEL ", id, " ", count, " ", bounds)
			t._check(count > 0 and count <= 250 and absf(bounds.end.y - spec.tip_ahead_m) < 0.001 and absf(bounds.position.y + spec.butt_behind_m) < 0.001, id + " grip, point and triangle budget")
			model.global_position = t.site + Vector3(-0.64 - items.size() * 0.36, 1.27 - bounds.get_center().y, 0)
			model.rotation.y = 0.35
			items.append(model)
		await t._steps(6)
		await RenderingServer.frame_post_draw
		_photo(t, group)
		for item in items:
			t.root.remove_child(item)
			item.queue_free()
	t._check(paths.size() == Geometry.PARTS.size(), "whole ladder")


func _clearance(body, point: Vector3) -> float:
	var gap := INF
	for i in body.parts.size():
		var xf: Transform3D = body.parts[i].global_transform
		var a: Vector3 = xf * body.anchor_child[i]
		var b: Vector3 = xf * body.tail_local[i]
		gap = minf(gap, point.distance_to(Geometry3D.get_closest_point_to_segment(point, a, b)) - body.part_radius[i])
	return gap


func _take(t, id: String, side: int, view: String) -> void:
	var spec := Geometry.spec_for(id)
	var fp := view == "fp"
	var front := view == "front"
	var name := "%s-%d-%s" % [id, side, view]
	t._reset_lane(id, fp, 5.0 if front else t._haft_gap(id))
	if fp:
		t.pc.camera.current = true
	else:
		camera.current = true
		camera.fov = 42
		var centre: Vector3 = t.site + Vector3(0, 1.05, -0.44)
		camera.global_position = centre + (Vector3(0, 0.22, -3.15) if front else Vector3(3.55 if side else -3.55, 0.46, -0.4))
		camera.look_at(centre)
	await t._steps(18)
	var rig: Skeleton3D = t.leader._skinned_trial._skeleton
	var mount: Node3D = rig.get_node("Weapon" if side else "Offhand").get_child(0)
	if fp:
		mount = t.pc._fp_viewmodel._spear_mount if side else t.pc._fp_viewmodel._offhand_mount
	var support_marker := BoneAttachment3D.new()
	support_marker.bone_name = "Hand.L"
	rig.add_child(support_marker)
	var button := MOUSE_BUTTON_RIGHT if side else MOUSE_BUTTON_LEFT
	var sign_x := 1 if side else -1
	var gap := INF
	var error := 0.0
	var grip_error := 0.0
	var edge_error := 0.0
	var scale_error := 0.0
	var hits := 0
	var samples := 0
	var hp: float = t.target.hp
	for frame in 78:
		if frame == 2:
			t._mouse_btn(button, true)
			if spec.requires_two_hand:
				t._mouse_btn(MOUSE_BUTTON_LEFT, true)
		if frame == 10:
			t._mouse_move(55 * sign_x, 0)
		if frame in [31,32]:
			t._mouse_move(-103 * sign_x, 12)
		if frame == 56:
			t._release_inputs()
		await t.physics_frame
		await RenderingServer.frame_post_draw
		var tip: Vector3 = mount.to_global(spec.model_point)
		scale_error = maxf(scale_error, absf(mount.global_basis.y.length() - 1.0))
		var solid: RefCounted = t.combat.solid
		if spec.frame == "FLINT_DIRK":
			var distance := _clearance(t.leader._physical_body, tip)
			if distance < 0.03:
				print("CLOSE ", name, " ", frame, " ", distance, " ", tip - t.site, " ", mount.global_basis.y)
			gap = minf(gap, distance)
		if frame in [0, 26, 35, 40, 49, 62, 77]:
			_photo(t, name + "-%02d" % frame)
		if frame < 56 and solid != null and solid.is_arm_active(side) and solid.world_ready[side]:
			samples += 1
			error = maxf(error, tip.distance_to(solid.world_tip[side]))
			grip_error = maxf(grip_error, mount.to_global(Vector3.UP * solid.grip_slide).distance_to(solid.world_grip[side]))
			var drive: RefCounted = solid.drive_for(side)
			if drive.blade:
				edge_error = maxf(edge_error, mount.global_basis.x.distance_to(drive.edge_basis.x))
			if drive.spacing > 0.0 and solid.shared_haft():
				var support: Vector3
				if fp:
					support = t.pc._fp_viewmodel._left_pivot.global_position
				else:
					var index := rig.find_bone("Hand.L")
					var local: Vector3 = rig.get_bone_global_rest(index).basis.inverse() * t.leader._skinned_trial.GRIP_L
					support = support_marker.to_global(local)
				grip_error = maxf(grip_error, support.distance_to(solid.world_grip[side] + drive.weapon.global_basis.y * drive.spacing))
			if solid.hit_count > hits:
				_photo(t, name + "-hit")
				hits = solid.hit_count
	rig.remove_child(support_marker)
	support_marker.queue_free()
	print("TAKE ", name, " samples ", samples, " error ", error, " grip ", grip_error, " gap ", gap, " hits ", hits, " damage ", hp-t.target.hp)
	t._check(edge_error < 0.01 and scale_error < 0.01, name + " rigid model and edge " + str(Vector2(scale_error, edge_error)))
	t._check(samples > 30 and error < 0.01 and grip_error < 0.01, name + " rendered grip and point")
	if spec.frame == "FLINT_DIRK":
		t._check(gap > 0.0, name + " knife tip outside own body")
	if not front:
		t._check(hits == 1 and hp > t.target.hp, name + " single damaging contact")
