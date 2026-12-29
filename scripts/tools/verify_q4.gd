extends "res://scripts/tools/verify_q3b.gd"
## Exercise the actual Master, paused actors, presentation and cleanup.
var host: Node3D
var leader: Node3D
var original: Camera3D
var prefs: Node
var clip := ""
var frame_index := 0


func _run() -> void:
	if not check(preload("res://scripts/tools/gallery_fixture.gd").select(), "Select arena fitting"):
		quit(1)
		return
	prefs = root.get_node("Preferences")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			output = arg.trim_prefix("--out-dir=")
		if arg == "--large-ui":
			prefs.set_value("ui_scale", 1.1)
	if output.is_empty() or OS.get_environment("CHRIST_FALLOW_QA_APPDATA").is_empty():
		quit(1)
		return
	_state = root.get_node("GameState")
	prefs.set_value("reduced_motion", false)
	_mount()
	await frames(3)
	seed(48219)
	_state.start_new_campaign("Kaelen", "High Ridge", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID)
	await frames(6)
	_state.skip_awakening_guide()
	_state.time_of_day = 12.0
	_state.bandit_grace_remaining = 300.0
	await _exercise()
	_unmount()
	await frames(4)
	check(not paused and _state.arena_intro == null, "Campaign exit releases the presentation")
	if not _failed:
		print("Q4 ARENA INTRO PASSED (", _pass_count, " checks)")
	quit(int(_failed))


func _open(stage: int, by_button := false) -> Node:
	_state.arena_cooldown = 0
	_state.gauntlet_stage = maxi(1, stage)
	leader.global_position = host.arena_master.global_position + host.global_basis.z * 2
	_state.spatial_index.update_unit(leader)
	await frames(4)
	key_press(KEY_E)
	await frames(2)
	var dialogue: Node = _state.hud_controller.dialogue()
	if not check(is_instance_valid(dialogue), "Interact at the Master"):
		return null
	if stage == 0:
		key_press(KEY_3)
		await frames(2)
		await capture("00-squad-selection")
		key_press(KEY_3)
	elif by_button:
		dialogue.reply_buttons[0].pressed.emit()
	else:
		key_press(KEY_1)
	if "--film" in OS.get_cmdline_user_args() and stage in [0, 6, 10] and not prefs.get_value("reduced_motion"):
		clip = "stage%d" % stage
		frame_index = 0
		RenderingServer.frame_post_draw.connect(_record)
	await frames(2)
	var intro: Node = _state.arena_intro
	if not check(is_instance_valid(intro) and paused and _state.is_paused and _state.hud_controller.blocks_world_input(),
			"Hold simulation and controls for stage %d" % stage):
		return null
	check(root.get_camera_3d() == intro.camera and not _state.hud_controller.visible, "Camera takes over and hides HUD")
	return intro


func _record() -> void:
	if _state.arena_intro == null:
		RenderingServer.frame_post_draw.disconnect(_record)
		return
	if frame_index % 2 == 0:
		var path := output.path_join("%s-%04d.jpg" % [clip, frame_index / 2])
		if root.get_texture().get_image().save_jpg(path, 0.94) != OK:
			check(false, "Write review clip")
			RenderingServer.frame_post_draw.disconnect(_record)
	frame_index += 1


func _until(intro: Node, seconds: float) -> void:
	while is_instance_valid(intro) and intro.elapsed < seconds:
		await process_frame


func _ready_to_fight() -> void:
	check(not paused and not _state.is_paused and _state.arena_intro == null, "Released pause and cinematic input")
	check(root.get_camera_3d() == original and _state.hud_controller.visible, "HUD and gameplay camera restored")
	check(_state.is_arena_bout_active() and host.gates_locked, "Combatants inside locked gates")
	_state.forfeit_arena_bout()
	await frames(4)
	check(not host.gates_locked and not _state.player_controller.is_spectating_arena, "Forfeit and release gates")


func _gallery() -> void:
	await frames(3)
	var pc: Node = _state.player_controller
	if not check(pc.gallery != null, "Master exhibition hands over to the gallery after the intro"):
		return
	var origin: Vector3 = pc.gallery.home.origin
	var approach: Vector3 = pc.gallery.approach.global_position
	var seat: Vector3 = pc.gallery.seat.global_position
	var space := host.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(approach + Vector3.UP * 0.25, approach - Vector3.UP * 0.55, 1)
	var hit := space.intersect_ray(ray)
	check(hit.get("collider") == host.ring_body and hit.position.distance_to(approach) < 0.02, "Gallery landing supports the Chieftain")
	check(leader.global_position.distance_to(approach) < 0.02, "Rotated landing reached")
	key_press(KEY_E)
	await frames(5)
	check(pc.gallery.seated and pc.gallery.hip_position().distance_to(pc.gallery.hip_target()) < 0.02, "Interact sits at throne")
	check(leader._skinned_trial.last_living_pose == "RELAX_SIT", "Chieftain sitting pose")
	check(-pc.camera.global_basis.z.dot((host.global_position + Vector3.UP * 1.32 - pc.camera.global_position).normalized()) > 0.99, "Throne overlooks the ring")
	await capture("throne")
	var side := Camera3D.new()
	root.add_child(side)
	side.global_position = seat + host.global_basis * Vector3(-2.1, 0.7, 1.8)
	side.look_at(seat + Vector3.UP * 0.25)
	side.make_current()
	await capture("seated-profile")
	pc.camera.make_current()
	side.free()
	var path := "user://gallery.json"
	if check(_state.save_game(path), "Save during exhibition"):
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		for u in raw.units:
			if int(u.get("unit_id", -1)) == leader.unit_id:
				var point: Array = u.pos
				check(Vector3(point[0], point[1], point[2]).distance_to(origin) < 0.05, "Save uses pre-gallery position")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_X
	pad.pressed = true
	root.push_input(pad, true)
	pad = pad.duplicate()
	pad.pressed = false
	root.push_input(pad, true)
	await frames(2)
	check(not pc.gallery.seated and leader.global_position.distance_to(approach) < 0.02, "Stand on landing")
	key_press(KEY_E)
	await frames(2)
	key_press(KEY_ESCAPE)
	await frames(2)
	check(pc.gallery == null and not leader.has_meta("gallery_spectator") and leader.global_position.distance_to(origin) < 1.0, "Esc returns to the Master")
	pc.set_arena_spectate(true, host.global_position)
	await frames(3)


func _exercise() -> void:
	var fc: Node = _state.faction_controllers[0]
	leader = _state.get_faction_leader(0)
	var camp: Vector3 = _state.valley_layout.camp_position(0)
	var site: Vector3 = _state.ground_for_overhaul(camp + Vector3.FORWARD * 45)
	host = fc.spawn_building("GRAND_ARENA", site, PI/4, true)
	for i in 6:
		fc.spawn_colonist(camp + Vector3.RIGHT * i, GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	await frames(12)
	original = root.get_camera_3d()
	var intro: Node = await _open(0)
	if intro == null:
		return
	for team in intro.sides:
		check(team.size() == 3 and absf(intro.to_local(team[0].global_position).z) < absf(intro.to_local(team[1].global_position).z), "Lead ahead of two supporters")
	await capture("01-lineup")
	await _until(intro, 1.28)
	await capture("02-team-a")
	check(intro.sides[0][0]._skinned_trial._current_clip == &"v2/Emote_WarCry", "Team A war cry")
	check(not _state.save_game("user://mid_intro.json"), "No save from presentation poses")
	await _until(intro, 3.14)
	await capture("03-team-b")
	check(intro.sides[1][0]._skinned_trial._current_clip == &"v2/Emote_WarCry", "Team B war cry")
	check(_state.arena_bout.elapsed == 0, "Bout clock frozen")
	while _state.arena_intro != null:
		await process_frame
	check(_state.player_controller.is_spectating_arena, "Normal finish hands control to spectate")
	if "--gallery-1" in OS.get_cmdline_user_args() or "--gallery-2" in OS.get_cmdline_user_args():
		await _gallery()
	var rival: Node = _state.arena_bout.opponent_nodes[0]
	var lead := _find_unit_by_id(_state.arena_bout.combatant_ids[0])
	rival.take_damage(99999.0, lead, 0)
	await frames(4)
	check(not is_instance_valid(rival) and _state.arena_bout.opponent_nodes.size() == 2,
		"A defeated double leaves the squad while its partners continue")
	var last: Node
	for uid in _state.arena_bout.combatant_ids:
		last = _find_unit_by_id(uid)
		last.take_damage(99999.0, _state.arena_bout.opponent_nodes[0], 5)
	await frames(5)
	check(_state.arena_bout.get("verdict") == false and last.has_meta("arena_down")
		and last.global_position.distance_to(host.global_position) < 16.0, "Final squad knockout stays in the ring")
	check(not lead.has_meta("arena_down") and lead.global_position.distance_to(host.global_position) > 16.0,
		"Earlier squad eliminations remain outside")
	await _ready_to_fight()
	for stage in [3, 6, 9, 10]:
		intro = await _open(stage, stage == 3)
		if intro == null:
			return
		await _until(intro, 3.65)
		await capture("stage-%02d-arrival" % stage)
		if stage != 3:
			check(intro.ride.visible, "Ride appears during entry")
			await _until(intro, 5.46)
			await capture("stage-%02d-landing" % stage)
			for marker in intro.ride.find_children("HitZone_*", "MeshInstance3D", true, false):
				check(not marker.visible, "No visible combat marker on mount")
			await _until(intro, 5.75)
			await capture("stage-%02d-dismount" % stage)
		if stage == 9:
			key_press(KEY_ESCAPE)
		else:
			await _until(intro, intro.reveal + 0.48)
			check(intro.banner.above.is_finite() and intro.banner.fighter == ArenaRules.Grand.BOSSES[stage], "Overhead boss name")
			await capture("stage-%02d-salute" % stage)
			if stage == 10:
				while _state.arena_intro != null:
					await process_frame
			else:
				key_press(KEY_SPACE)
		await frames(2)
		check(not is_instance_valid(intro) and _state.gauntlet_stage == stage, "Handoff disposes of mount without reward")
		await _ready_to_fight()
	prefs.set_value("reduced_motion", true)
	intro = await _open(10)
	if intro == null:
		return
	var still: Transform3D = intro.camera.global_transform
	await _until(intro, 1.0)
	check(intro.ride == null and still.is_equal_approx(intro.camera.global_transform), "Reduced motion has fixed camera and no flight")
	await capture("reduced")
	await _ready_after_skip()
	intro = await _open(1)
	if intro != null:
		_state.forfeit_arena_bout()
		await frames(2)
		check(not paused and _state.arena_intro == null and not host.gates_locked, "Forfeit during opening")
		await _open(1)


func _ready_after_skip() -> void:
	key_press(KEY_SPACE)
	await frames(2)
	await _ready_to_fight()
