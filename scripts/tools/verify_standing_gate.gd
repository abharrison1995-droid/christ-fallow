extends "res://scripts/tools/verify_crag_born.gd"

const Gate = preload("res://scripts/core/standing_stone_gate.gd")
const TravelTime = preload("res://scripts/tools/travel_time.gd")


func _run() -> void:
	_state = root.get_node("GameState")
	_factory = root.get_node("MeshFactory")
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if not _check(not scratch.is_empty() and OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"),
			"Set isolated APPDATA and CHRIST_FALLOW_QA_APPDATA"):
		quit(1)
		return
	var out_dir := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			out_dir = arg.trim_prefix("--out-dir=")
	if _check(out_dir.is_absolute_path() and DirAccess.make_dir_recursive_absolute(out_dir) == OK, "Set the gate review output"):
		await _capture_gate(out_dir)
		root.remove_child(_stage)
		_stage.queue_free()
		await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	_state.start_new_campaign("Ena", "Gate Review", GameData.Lineage.CRAG_BORN)
	_state.add_resource(0, "stone", 30.0)
	_state.add_resource(0, "wood", 30.0)
	_state.add_resource(0, "highland_stone", 1.0)
	var player: Node = _state.player_controller
	player.enter_build_mode(Gate.TYPE)
	var ghost: Node3D = player._blueprint_ghost
	_check(ghost.get_node_or_null("Stage_Intact") != null, "Gate placement uses the imported intact stage")
	ghost.global_position = _state.ground_for_overhaul(_state.valley_layout.camp_position(0) + Vector3(20, 0, 6))
	player._try_place_blueprint()
	var gates: Array = _state.get_faction_buildings(0, Gate.TYPE)
	if _check(gates.size() == 1, "Gate is available in normal blueprint placement"):
		var gate: Node = gates.front()
		_check(not gate.is_constructed, "Gate begins as a blueprint")
		gate.advance_construction(gate.build_time + 0.01)
		if "--legacy-settlement-art" not in OS.get_cmdline_user_args():
			_check(gate._visual_root.scene_file_path == "res://assets/models/buildings/approved/building_standing_stone_gate_tier1_o9_stages.glb", "Exact approved Gate scene")
		await _check_rotations(gate)
		await _walk_unit_through_gate(gate)
		await _check_damage_and_restore(gate)
	while _state.is_pipeline_warmup_pending():
		await process_frame
	_state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await process_frame
	if _issues.is_empty():
		print("STANDING STONE GATE VERIFICATION PASSED")
	quit(0 if _issues.is_empty() else 1)


func _check_rotations(gate: Node) -> void:
	var leader: CharacterBody3D = _state.get_faction_leader(0)
	# Only the gate's own piers matter here. Seeded trees and rocks beside camp sit on the solid prop layer, and
	# villagers and wildlife wander through the opening.
	var mask := leader.collision_mask
	leader.collision_mask = 1
	var passers := _passers_by(leader)
	for passer in passers:
		leader.add_collision_exception_with(passer)
	for turn in range(8):
		gate.rotation.y = deg_to_rad(45.0 * turn)
		await physics_frame
		await physics_frame
		# The controller restores the solid prop layer on the leader every physics frame.
		leader.collision_mask = 1
		var start: Vector3 = gate.to_global(Vector3(0, 0, -4))
		var end: Vector3 = gate.to_global(Vector3(0, 0, 4))
		var probe := Transform3D(Basis.IDENTITY, start + Vector3.UP * 0.04)
		_check(not leader.test_move(probe, end - start), "Leader capsule passes the opening at %d degrees" % (turn * 45))
		_check(_state.valley_nav.find_path(start, end).size() == 1, "AI can route directly through the rotated opening")
		for side in [-1.0, 1.0]:
			var lateral: Vector3 = gate.global_basis.x * (side * Gate.PIER_OFFSET)
			probe.origin = start + lateral + Vector3.UP * 0.04
			_check(leader.test_move(probe, end - start), "The pier blocks actual movement")
			var reply := await TravelTime.path_reply(self, _state.valley_nav, start + lateral, end + lateral)
			var path: PackedVector3Array = reply["path"]
			var previous := start + lateral
			_check(path.size() > 1, "AI detours around the pier")
			for waypoint in path:
				_check(_state.valley_nav.has_gate_clearance(previous, waypoint), "Detour segment clears both piers")
				previous = waypoint
	leader.collision_mask = mask
	for passer in passers:
		if is_instance_valid(passer):
			leader.remove_collision_exception_with(passer)


func _walk_unit_through_gate(gate: Node) -> void:
	var start: Vector3 = gate.to_global(Vector3(0, 0.04, -4))
	var end: Vector3 = gate.to_global(Vector3(0, 0.04, 4))
	var unit: CharacterBody3D = _state.faction_controllers[0].spawn_colonist(start, GameData.Lineage.CRAG_BORN,
		GameData.Gender.MALE, GameData.Role.FORAGER)
	unit.set_physics_process(false)
	for passer in _passers_by(unit):
		unit.add_collision_exception_with(passer)
	await physics_frame
	for step in range(35):
		unit._steer_toward(end, 3.5)
		unit.move_and_collide(unit.velocity * 0.1)
	_check(unit.global_position.distance_to(end) < 0.4, "A live colonist walks all the way through")
	_state.spatial_index.update_unit(unit)


## Villagers and animals that could be standing in the opening, apart from the body under test.
func _passers_by(mover: Node) -> Array[PhysicsBody3D]:
	var bodies: Array[PhysicsBody3D] = []
	for group in ["Units", "Wildlife"]:
		var holder: Node = root.get_node_or_null("Main/WorldManager/" + group)
		if holder == null:
			continue
		for child in holder.get_children():
			if child is PhysicsBody3D and child != mover:
				bodies.append(child)
	return bodies


func _check_damage_and_restore(gate: Node) -> void:
	gate.take_damage(gate.max_hp * 0.39, 5)
	_check(gate.damage_stage == 1, "Damage changes to the fractured lintel")
	gate.take_damage(gate.max_hp * 0.36, 5)
	_check(gate.damage_stage == 2, "Critical damage removes the lintel")
	var save_path := OS.get_user_data_dir().path_join("gate-review.json")
	if not _check(_state.save_game(save_path) and _state.load_game(save_path), "Save and reload the critical gate"):
		return
	DirAccess.remove_absolute(save_path)
	var restored: Node = _state.get_faction_buildings(0, Gate.TYPE).front()
	_check(restored.damage_stage == 2 and is_equal_approx(wrapf(restored.rotation.y, -PI, PI), deg_to_rad(-45.0)),
		"Reload restores damage and orientation")
	var a: Vector3 = restored.to_global(Vector3(Gate.PIER_OFFSET, 0, -4))
	var b: Vector3 = restored.to_global(Vector3(Gate.PIER_OFFSET, 0, 4))
	_check(not _state.valley_nav.has_gate_clearance(a, b), "Reload registers both pier obstacles")
	restored.take_damage(restored.max_hp, 5)
	await physics_frame
	await physics_frame
	_check(restored.damage_stage == 3 and restored._col_shape.disabled and restored._other_pier.disabled,
		"Rubble disables both physical piers")
	_check(_state.valley_nav.has_gate_clearance(a, b), "Rubble opens the AI route")


func _capture_gate(out_dir: String) -> void:
	_setup_stage()
	var sheet := Image.create(1200, 210, false, Image.FORMAT_RGB8)
	for i in range(4):
		var visual: Node3D = _factory.build_building_mesh(Gate.TYPE, Color(0.84, 0.61, 0.28), false, i)
		_stage.add_child(visual)
		_camera.position = Vector3(7.0, 7.5, 12.4)
		_camera.look_at(Vector3(0, 1.1, 0))
		await process_frame
		await RenderingServer.frame_post_draw
		var center := Vector2i(_camera.unproject_position(Vector3(0, 1.1, 0)))
		var shot := root.get_texture().get_image().get_region(Rect2i(center - Vector2i(150, 105), Vector2i(300, 210)))
		shot.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(shot, Rect2i(0, 0, 300, 210), Vector2i(i * 300, 0))
		visual.free()
	_check(sheet.save_png(out_dir.path_join("standing-stone-gate.png")) == OK, "Capture all four gate stages")
