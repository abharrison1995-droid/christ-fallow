extends "res://scripts/tools/verify_crag_born.gd"
## Run in Forward+ with --out-dir=<absolute directory>.

const LINEAGE_SNAPSHOT := Vector2i(288, 224)


func _run() -> void:
	_data = root.get_node("GameData")
	_state = root.get_node("GameState")
	_factory = root.get_node("MeshFactory")
	var out_dir := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			out_dir = arg.trim_prefix("--out-dir=")
	var qa_appdata := OS.get_environment("CHRIST_FALLOW_QA_APPDATA")
	if not _check(qa_appdata.is_absolute_path() and OS.get_environment("APPDATA") == qa_appdata,
			"Set APPDATA and CHRIST_FALLOW_QA_APPDATA to the same isolated directory"):
		quit(1)
		return
	var lineages: Array[int] = [
		_data.Lineage.GOLIATH, _data.Lineage.CRAG_BORN, _data.Lineage.SWIFT_KIN,
		_data.Lineage.STALKER, _data.Lineage.ASH_WALKER, _data.Lineage.FEN_TIDAL, _data.Lineage.CAVEMAN,
		_data.Lineage.PEAKSMEN,
	]
	await _verify_lineage_gameplay(lineages)
	if _check(out_dir.is_absolute_path() and DirAccess.make_dir_recursive_absolute(out_dir) == OK,
			"Pass a writable absolute --out-dir for the lineage review"):
		await _verify_camera_return_during_blend()
		await _review_lineages(lineages, out_dir)
	if _issues.is_empty():
		print("SKINNED LINEAGES VERIFICATION PASSED")
	quit(0 if _issues.is_empty() else 1)


func _verify_lineage_gameplay(lineages: Array[int]) -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	_state.start_new_campaign("Enoch", "Fallow Chosen", _data.Lineage.GOLIATH)
	var faction: Node = _state.faction_controllers[0]
	var leader: Node3D = _state.get_faction_leader(0)
	var use_lineage_leader := Trial.LAUNCH_FLAG not in OS.get_cmdline_user_args()
	_check((leader._skinned_trial is Trial) == use_lineage_leader, "The leader follows the requested roster mode")
	var spawn_pos := leader.global_position + Vector3(6, 0, 8)
	var saved_bodies := {}
	for lineage in lineages:
		saved_bodies.merge(_spawn_body_variants(faction, spawn_pos + Vector3(8, 0, 0), lineage))
		var guard: Node = faction.spawn_colonist(spawn_pos, lineage, _data.Gender.MALE, _data.Role.WARRIOR)
		var forager: Node = faction.spawn_colonist(spawn_pos + Vector3(2, 0, 0), lineage,
			_data.Gender.FEMALE, _data.Role.FORAGER)
		var child: Node = faction.spawn_colonist(spawn_pos + Vector3(4, 0, 0), lineage,
			_data.Gender.FEMALE, _data.Role.FORAGER, false, true)
		spawn_pos.z += 5.0
		for unit in [guard, forager, child]:
			unit.set_physics_process(false)
			_check(unit._skinned_trial is Trial and unit._visual_root == null,
				"Lineage %d spawns the skinned body without procedural fallback" % lineage)
		if guard._skinned_trial == null or forager._skinned_trial == null or child._skinned_trial == null:
			continue
		var guard_rig: Trial = guard._skinned_trial
		var worker_rig: Trial = forager._skinned_trial
		var child_rig: Trial = child._skinned_trial
		# Lineage child bodies share adult proportions and are scaled down; curated child bodies are modelled at
		# child size. Both share the lineage's width and height profile.
		var lineage_child := _body_file(child).begins_with(str(Trial.LINEAGE_KEYS[lineage]) + "_")
		_check(child_rig.scale.is_equal_approx(worker_rig.scale * (Trial.CHILD_SCALE if lineage_child else 1.0)),
			"Lineage %d child has its own body and age scale" % lineage)
		guard.velocity = Vector3(4.3, 0, 0)
		guard._update_procedural_animation(0.1)
		_check_action(guard, guard_rig, &"GuardWalk")
		guard.play_attack_animation("SPEAR_THRUST", 0.5)
		guard._update_procedural_animation(0.15)
		_check_action(guard, guard_rig, &"Attack")
		forager._is_working_this_frame = true
		forager._update_procedural_animation(0.1)
		_check_action(forager, worker_rig, &"Work")
		forager.take_damage(15.0, null, 5)
		forager._update_procedural_animation(0.1)
		_check_action(forager, worker_rig, &"Hit")
		_check(float(worker_rig._body_materials[0].get_shader_parameter("emission_energy")) > 0.0,
			"Taking damage flashes the imported rig")
		forager._die(null, 5)
		forager._process_dead_corpse(1.0)
		_check_action(forager, worker_rig, &"village/death_fall_back")
		var alive_scale := worker_rig.scale
		forager._death_timer = 1.0
		forager._process_dead_corpse(0.25)
		_check(worker_rig.scale.is_equal_approx(alive_scale * Vector3(1.0, 0.75, 1.0)),
			"Corpse squash retains the original lineage proportions")
		child.enter_wounded_state()
		child._update_wounded_animation(0.1)
		_check(child._skinned_trial != null, "Wounding keeps the child on a skinned rig")
		if child._skinned_trial != null:
			# An unrescued casualty crawls; WOUNDED plays only while carried or in the Healing Shack.
			_check_action(child, child._skinned_trial, &"village/downed_crawl")
		saved_bodies[guard.unit_id] = _body_file(guard)
	var saved_raiders := _verify_cave_captives(faction, leader, saved_bodies)
	_verify_body_reload(saved_bodies, _roster_children)
	for raider in _state.get_faction_units(5):
		if saved_raiders.has(raider.unit_id):
			_check(_body_file(raider) == saved_raiders[raider.unit_id] and _wears_cave_kit(raider),
				"Reload restores the nomad's body and kit")
			saved_raiders.erase(raider.unit_id)
	_check(saved_raiders.is_empty(), "All surviving nomads were restored")
	main.free()
	await process_frame


func _check_action(unit: Node, rig: Trial, clip: StringName) -> void:
	_check(unit._skinned_trial == rig and rig.visible and unit._visual_root == null
		and rig._animation.current_animation == clip, "Lineage %d plays %s on the skinned body" % [unit.lineage, clip])


func _verify_camera_return_during_blend() -> void:
	var candidate := Trial.new()
	var reference := Trial.new()
	if not _check(candidate.setup_kit(_factory, Color.WHITE, "broad", "SPEARMAN")
			and reference.setup_kit(_factory, Color.WHITE, "broad", "SPEARMAN"), "Load two matching Spearman rigs"):
		candidate.free()
		reference.free()
		return
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(0, 2, 10)
	camera.look_at(Vector3.ZERO)
	camera.make_current()
	for rig in [candidate, reference]:
		root.add_child(rig)
		rig.position = Vector3(75, 0, 0)
	reference.hide()
	_check(candidate._outside_distant_pose_view(), "The Spearman starts outside the padded camera view")

	var step := 1.0 / 60.0
	candidate.update_action("IDLE", 0.0, 0.3, true)
	reference.update_action("IDLE", 0.0, 0.3, true)
	await physics_frame
	# The next two updates would qualify for deferral in an unblended loop.
	var npc_id := Engine.get_physics_frames() % Trial.DISTANT_POSE_TICKS
	for speed in [3.4, 5.0]:
		candidate.update_action("WALK", speed, step, true, 0.0, npc_id)
		reference.update_action("WALK", speed, step, true)
		await physics_frame
	camera.look_at(candidate.global_position + Vector3.UP)
	candidate.update_action("WALK", 4.3, step, true, 0.0, npc_id)
	reference.update_action("WALK", 4.3, step, true)
	_check(is_equal_approx(candidate._animation.current_animation_position, reference._animation.current_animation_position),
		"Camera return during a blend preserves walking clip time")
	var same_pose := true
	for bone in candidate._skeleton.get_bone_count():
		var rotation := candidate._skeleton.get_bone_pose_rotation(bone).normalized()
		var expected := reference._skeleton.get_bone_pose_rotation(bone).normalized()
		var position := candidate._skeleton.get_bone_pose_position(bone)
		if not is_equal_approx(absf(rotation.dot(expected)), 1.0) \
				or not position.is_equal_approx(reference._skeleton.get_bone_pose_position(bone)):
			same_pose = false
			break
	_check(same_pose, "Camera return during a blend matches the full-rate skeleton pose")
	candidate.free()
	reference.free()
	camera.free()


func _wears_cave_kit(unit: Node) -> bool:
	var rig := unit._skinned_trial as Trial
	if rig == null:
		return false
	var weapon := rig.find_child("Weapon", true, false)
	var pelt := rig.find_child("Chestwear", true, false)
	return weapon != null and weapon.get_child(0).scene_file_path.ends_with("/caveman/bone_club.glb") \
		and pelt != null and pelt.get_child(0).scene_file_path.ends_with("/caveman/trophy_pelt.glb")


func _verify_cave_captives(faction: Node, leader: Node3D, saved_bodies: Dictionary) -> Dictionary:
	_state.bandit_grace_remaining = 0.0
	# Packs of one are always male below Level 3, so spawn this pack at Level 3.
	var tribe: Dictionary = _state.factions[0]
	var level: Variant = tribe.get("level", 1)
	tribe["level"] = 3
	for _try_spawn in range(4):
		if _state.get_faction_units(5).size() >= 2:
			break
		_state.faction_controllers[5]._caveman_spawn_timer = 0.0
		_state.faction_controllers[5]._process_caveman_faction(60.0)
	tribe["level"] = level
	var pack: Array = _state.get_faction_units(5)
	var raiders := {}
	var genders := {}
	for raider in pack:
		genders[raider.gender] = true
		if raider.archetype.is_empty():
			_check(_wears_cave_kit(raider), "Nomadic spawn uses the skinned cave kit")
			raiders[raider.unit_id] = _body_file(raider)
	if not _check(pack.size() >= 2 and genders.size() == 2, "Both adults spawn in the nomadic pack"):
		return raiders
	var captive: Node = pack[0]
	if captive._skinned_trial is Trial:
		captive.play_attack_animation("HEAVY_SMASH", 0.5)
		captive._update_procedural_animation(0.15)
		_check_action(captive, captive._skinned_trial, &"Attack")
	raiders.erase(captive.unit_id)
	captive._die(leader, 0)
	var player: Dictionary = _state.factions[0]
	_check(int(player["captured_cavemen"]) == 1, "Defeating a nomad records a captive")
	faction.spawn_building("CAMPFIRE", leader.global_position + Vector3(5, 0, 0))
	_state.add_resource(0, "food", 8.0)
	_state.add_resource(0, "faith", 5.0)
	var count: int = _state.get_faction_units(0).size()
	if _check(_state.combat_command_system.enlighten_captured_caveman(), "Enlighten the captive through the campaign command"):
		var units: Array = _state.get_faction_units(0)
		if _check(units.size() == count + 1, "The captive joins the settlement"):
			var recruit: Node = units.back()
			_check(not recruit.is_caveman and recruit.lineage == _data.Lineage.CAVEMAN and recruit.role == _data.Role.FORAGER,
				"The converted Forager retains Cave-Kin ancestry")
			var body := _body_file(recruit)
			_check(body.begins_with("caveman_") and not _wears_cave_kit(recruit), "Converted Cave-Kin uses Forager gear")
			saved_bodies[recruit.unit_id] = body
	return raiders


func _review_lineages(lineages: Array[int], out_dir: String) -> void:
	_setup_stage()
	var reference: Node3D = load(Trial.MODEL_PATH).instantiate()
	var shared_rig := reference.find_child("Skeleton3D", true, false) as Skeleton3D
	var sheet := Image.create(LINEAGE_SNAPSHOT.x * lineages.size(), LINEAGE_SNAPSHOT.y * VARIANTS.size(),
		false, Image.FORMAT_RGB8)
	var body_sizes := {}
	for i in range(lineages.size()):
		var gallery := Image.create(LINEAGE_SNAPSHOT.x * 3, LINEAGE_SNAPSHOT.y * 2, false, Image.FORMAT_RGB8)
		for j in range(SIX_VARIANTS.size()):
			var variant: String = SIX_VARIANTS[j]
			for kit in KITS:
				var model := Trial.new()
				var tint: Color = _data.FACTION_COLORS[0 if kit == "SPEARMAN" else 4]
				if not _check(model.setup_kit(_factory, tint, variant, kit, lineages[i]),
						"Lineage %d imports %s %s" % [lineages[i], variant, kit]):
					model.free()
					continue
				_stage.add_child(model)
				await process_frame
				_verify_rig(model, tint, shared_rig)
				if lineages[i] == _data.Lineage.ASH_WALKER:
					_verify_ember_material(model)
				await _verify_motion(model, kit)
				if kit == "FORAGER" or variant == "broad":
					var portrait := await _capture_model(model, true, 0.15, -30.0, LINEAGE_SNAPSHOT)
					portrait.convert(Image.FORMAT_RGB8)
					if kit == "FORAGER":
						gallery.blit_rect(portrait, Rect2i(Vector2i.ZERO, LINEAGE_SNAPSHOT),
							Vector2i((j % 3) * LINEAGE_SNAPSHOT.x, (1 if j >= 3 else 0) * LINEAGE_SNAPSHOT.y))
					var comparison_kit := "SPEARMAN" if variant == "broad" else "FORAGER"
					if kit == comparison_kit and variant in VARIANTS:
						sheet.blit_rect(portrait, Rect2i(Vector2i.ZERO, LINEAGE_SNAPSHOT),
							Vector2i(i * LINEAGE_SNAPSHOT.x, VARIANTS.find(variant) * LINEAGE_SNAPSHOT.y))
				if variant == "broad" and kit == "SPEARMAN":
					for mesh_node in model.find_children("*", "MeshInstance3D", true, false):
						if mesh_node.skin != null:
							body_sizes[lineages[i]] = mesh_node.get_aabb().size * model.scale
				model.free()
		var lineage_key: String = Trial.LINEAGE_KEYS[lineages[i]]
		var path := out_dir.path_join("%s-six-variants.png" % lineage_key.replace("_", "-"))
		_check(gallery.save_png(path) == OK, "Save the %s six-body comparison PNG" % lineage_key)
	var goliath: Vector3 = body_sizes.get(_data.Lineage.GOLIATH, Vector3.ZERO)
	var crag: Vector3 = body_sizes.get(_data.Lineage.CRAG_BORN, Vector3.ZERO)
	var swift: Vector3 = body_sizes.get(_data.Lineage.SWIFT_KIN, Vector3.ZERO)
	var stalker: Vector3 = body_sizes.get(_data.Lineage.STALKER, Vector3.ZERO)
	_check(goliath.y > crag.y * 1.3 and swift.y > 0.0 and swift.y < crag.y * 0.85
		and goliath.x > crag.x and swift.x < crag.x,
		"Goliath and Swift-Kin bracket Crag-Born in rendered height and width")
	_check(stalker.y > crag.y and stalker.x < crag.x, "Stalkers retain a tall, narrow silhouette")
	_check(sheet.save_png(out_dir.path_join("skinned-lineages.png")) == OK, "Save the lineage comparison PNG")
	var nomad := Trial.new()
	if _check(nomad.setup_kit(_factory, _data.FACTION_COLORS[5], "broad", "CAVEMAN", _data.Lineage.CAVEMAN),
			"Cave-Kin club and pelt fit the shared skeleton"):
		_stage.add_child(nomad)
		var portrait := await _capture_model(nomad, true, 0.15, -30.0, LINEAGE_SNAPSHOT)
		_check(portrait.save_png(out_dir.path_join("cave-kin-kit.png")) == OK, "Save a nomad kit preview")
	nomad.free()
	reference.free()


func _verify_ember_material(model: Trial) -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		for slot in range(mesh_node.mesh.get_surface_count()):
			var source := mesh_node.mesh.surface_get_material(slot)
			if source.resource_name == "Mat_EmberSkinPaint":
				var shader := mesh_node.get_surface_override_material(slot) as ShaderMaterial
				_check(shader != null and float(shader.get_shader_parameter("emission_energy")) > 0.0,
					"Ash-Walker ember marks glow through the gameplay shader")
				return
	_check(false, "Ash-Walker body has its imported ember marks")
