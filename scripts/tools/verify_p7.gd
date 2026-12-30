extends "res://scripts/tools/verify_world_systems.gd"


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out_dir = arg.trim_prefix("--out-dir=")
	_state = root.get_node("GameState")
	await _mount()
	if _check(_state.start_new_campaign("Edda", "Roadkeepers", Data.Lineage.CRAG_BORN, Layout.DEFAULT_ID, true, 147), "Start valley"):
		await _frames(6)
		_check(_state.shrines.infestation.fronts.is_empty(), "No pressure before founding")
		var leader: Node3D = _state.get_faction_leader(0)
		var home: Vector3 = leader.global_position + Vector3.RIGHT * 6.0
		_state.faction_controllers[0].spawn_building("CAMPFIRE", home, 0.0, true)
		var worker: Node3D = _state.faction_controllers[0].spawn_colonist(home + Vector3.BACK * 4, Data.Lineage.CRAG_BORN, Data.Gender.MALE, Data.Role.WARRIOR)
		await _frames(12)
		await _campaign(worker)
	_unmount()
	await process_frame
	if _failures == 0:
		print("P7 INFESTATION PASSED (%d checks)" % _passes)
	quit(0 if _failures == 0 else 1)


func _campaign(worker: Node3D) -> void:
	var rules = _state.shrines
	var threat = rules.infestation
	threat.scan(_state, 3.0)
	if not _check(threat.fronts.size() == 2, "Scouts report two regions"):
		return
	var ordered: Array = threat.fronts.keys()
	ordered.sort()
	var tied = threat.get_script().new()
	tied.fronts[ordered[1]] = 1
	tied.fronts[ordered[0]] = 1
	var selected: String = tied.target()
	tied.restore(JSON.parse_string(JSON.stringify(tied.serialize())))
	_check(tied.target() == selected, "Sorting save keys preserves the equal-pressure waypoint")
	tied.fronts[ordered[1]] = 3
	_check(tied.target() == ordered[1], "Higher pressure overrides the tie break")
	var id: String = threat.target()
	var ward: Node3D = _world._world_sites.shrine_models[id]
	_world.update_shrine_prompt(_state.get_faction_leader(0))
	_check(ward.has_node("ShrineSign") and ward.get_node("ShrineSign").get_child(0).mesh is CylinderMesh, "Visible horn crown")
	var at_camp := worker.global_position
	_place(worker, _world.shrine_interact_position(id))
	_check(not threat.provision(_state), "An adult on expedition cannot staff the watch")
	_place(worker, at_camp)
	var old: Dictionary = rules.serialize()
	var map: Control = _state.hud_controller._world_map
	_key(KEY_M)
	await _frames(12)
	_check(map.visible and map._watch.visible, "Open world map and scout report")
	await _capture("map")
	await _map_sizes(map)
	_key(KEY_T)
	await _frames(5)
	_check(map.waypoint is Vector3 and map.waypoint.distance_to(_world.shrine_interact_position(id)) < 3, "Track sets a waypoint")
	var resources: Dictionary = _state.factions[0].resources
	resources.food = 9.0
	_check(not threat.provision(_state) and resources.food == 9.0, "Keep the reserve")
	resources.food = 40.0
	map._refresh_watch()
	_key(KEY_H)
	await _frames(3)
	_check(threat.patrol == 3 and resources.food == 36.0 and map._patrol.disabled, "H provisions three nights once")
	await _capture("patrol")
	_key(KEY_ESCAPE)
	var pending: Dictionary = threat.serialize()
	_state.is_paused = true
	threat.midnight(_state)
	_state.is_paused = false
	_check(pending == threat.serialize(), "Pause freezes pressure and patrol")
	var mode: String = _state.session_kind
	_state.session_kind = _state.SESSION_CUSTOM_BATTLE
	threat.midnight(_state)
	_state.session_kind = mode
	var bout: Dictionary = _state.arena_bout
	_state.arena_bout = {"active": true}
	threat.midnight(_state)
	_state.arena_bout = {"card": {"sandbox": true}}
	threat.midnight(_state)
	_state.arena_bout = bout
	var opening = _state.opening_cavern()
	var previous: String = opening.state
	var left: bool = opening.left_cave
	opening.state = "pending"
	opening.left_cave = false
	threat.midnight(_state)
	opening.left_cave = left
	opening.state = previous
	_check(pending == threat.serialize(), "No spread in Custom Battle, Arena, practice or opening hold")
	for night in 3:
		threat.midnight(_state)
	_check(threat.patrol == 0 and threat.fronts[id] == 0 and resources.food == 36.0, "Patrol protects both regions")
	for night in 4:
		threat.midnight(_state)
	_check(threat.fronts[id] == 3 and resources.food == 32.0, "Unchecked pressure costs two Food per region after a grace period")
	resources.food = 7.0
	threat.midnight(_state)
	_check(resources.food == 7.0, "Raids leave the protected reserve alone")
	resources.food = 32.0
	_key(KEY_M)
	await _frames(5)
	map._track.pressed.emit()
	map._patrol.pressed.emit()
	_check(resources.food == 28.0 and threat.patrol == 3, "Track and patrol buttons")
	_key(KEY_ESCAPE)
	var look = _state.player_controller
	_place(_state.get_faction_leader(0), _world.shrine_interact_position(id))
	look.cam_yaw = 0.0
	look.cam_pitch = 30.0
	look.target_cam_distance = 11.0
	look.cam_distance = 11.0
	look.camera_pivot.global_position = look._get_third_person_pivot()
	await _frames(16)
	await _capture("shrine")
	if not await _activate(id):
		return
	await _frames(5)
	var pc = _state.player_controller
	var gap: Vector3 = rules.active.enemies[0].global_position - _state.get_faction_leader(0).global_position
	pc.cam_yaw = rad_to_deg(atan2(-gap.x, -gap.z))
	pc.cam_pitch = 29.0
	pc.target_cam_distance = 6.5
	pc.cam_distance = 6.5
	await _frames(88)
	_check(rules.active.terms.event == "possession" and rules.active.enemies.size() == 2 and is_instance_valid(rules.active.victim), "Demon, worshipper and noncombatant")
	await _capture("encounter")
	pc.set_first_person(true)
	pc.cam_yaw = rad_to_deg(atan2(-gap.x, -gap.z))
	pc.fp_pitch = 0.0
	await _frames(13)
	await _capture("masked")
	pc.set_first_person(false)
	_check(_state.save_game(MID_EVENT), "Save while contested")
	var retreat: Node3D = _state.get_faction_leader(0)
	_place(retreat, at_camp)
	await _frames(4)
	_check(threat.threatened(id) and rules.active.is_empty() and _transients() == 0, "Withdrawal leaves the shrine contested")
	if not await _activate(id):
		return
	if not "--legacy-roster" in OS.get_cmdline_user_args() and not "--normal-roster" in OS.get_cmdline_user_args():
		print("SHRINE ", rules.active.victim._skinned_trial.get_child(0).scene_file_path, " ", rules.active.enemies[1]._skinned_trial.get_child(0).scene_file_path)
		_check(rules.active.victim._skinned_trial.roster_set == "possessed" and rules.active.enemies[1]._skinned_trial.roster_set == "worshipper", "Distinct victim and willing guard bodies")
	var first_victim = rules.active.victim
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MID_EVENT))
	for bad in [null, [], {}, {"fronts": {id: 4}, "patrol": 1}, {"fronts": {"unknown": 1}, "patrol": 0}, {"fronts": {id: -1}, "patrol": 1}, {"fronts": {id: 1.5}, "patrol": 1}, {"fronts": {id: 1}, "patrol": -1}]:
		var invalid := raw.duplicate(true)
		invalid.infestation = bad
		_check(Save.unpack(invalid).is_empty(), "Malformed infestation rejected")
	raw.erase("infestation")
	_check(not Save.unpack(raw).is_empty(), "Legacy v5 remains valid")
	_check(_state.load_game(MID_EVENT), "Warm load")
	await _frames(10)
	threat = rules.infestation
	_check(not is_instance_valid(first_victim), "Warm load removes the previous possessed villager")
	_check(threat.patrol == 3 and threat.fronts[id] == 3 and rules.active.is_empty() and _transients() == 0, "Rearm with no duplicate opponents")
	if not await _activate(id):
		return
	var leader: Node3D = _state.get_faction_leader(0)
	pc = _state.player_controller
	pc.cam_yaw = 0.0
	pc.cam_pitch = 33.0
	pc.target_cam_distance = 10.0
	pc.cam_distance = 10.0
	rules.active.enemies[0].take_damage(10000.0, leader, 0)
	await _frames(162)
	_check(not threat.threatened(id) and not threat.target().is_empty() and _transients() == 0, "Demon defeat frees the captive and leaves the other front")
	_check(_unchanged(old) and rules.offer(_state,id).event == old[id].event, "Original trial and rewards intact")
	await _capture("liberated")
	_key(KEY_M)
	await _frames(12)
	map = _state.hud_controller._world_map
	map._zoom_at(map._map_area.size * 0.5, 5.0)
	await _frames(4)
	await _capture("conquest")
	_key(KEY_ESCAPE)
	var report: Dictionary = _state.daily_report.finalize_day(_state, _state.day_count)
	_check(str(report.events).contains("freed villager"), "The next report records rescue")
	var model: Node3D = _world._world_sites.shrine_models[id]
	_world.update_shrine_prompt(leader)
	_check(model.get_node("ShrineSign").get_child(0).mesh is BoxMesh, "The ring replaces the horns")
	_check(_state.save_game(PROGRESS), "Save after liberation")
	_unmount()
	await _mount()
	_check(_state.load_game(PROGRESS), "Cold load")
	threat = _state.shrines.infestation
	_check(threat.fronts.get(id) == -1 and not threat.target().is_empty() and _unchanged(old), "Liberation survives cold load")
	var other: String = threat.target()
	if not await _activate(other):
		return
	leader = _state.get_faction_leader(0)
	var second = _state.shrines.active
	second.enemies[1].take_damage(10000.0, leader, 0)
	await _frames(3)
	_check(threat.threatened(other) and not second.is_empty(), "Worshipper alone cannot liberate a shrine")
	second.enemies[0].take_damage(10000.0, leader, 0)
	await _frames(6)
	_check(threat.target().is_empty() and threat.patrol == 0 and _unchanged(old), "Both fronts secured without consuming a trial")
	_check(_state.save_game(PROGRESS) and _state.load_game(PROGRESS), "Reload the secured regions")
	threat = _state.shrines.infestation
	threat.scan(_state, 5.0)
	_check(threat.target().is_empty() and threat.fronts.size() == 2, "No replacement shrines after conquest")


func _unchanged(before: Dictionary) -> bool:
	var now: Dictionary = _state.shrines.serialize()
	if now.size() != before.size():
		return false
	for id in before:
		if not now.has(id) or before[id].event != now[id].event or before[id].clears != now[id].clears or before[id].ready_at != now[id].ready_at:
			return false
	return true


func _map_sizes(map: Control) -> void:
	var prefs := root.get_node("Preferences")
	var old_size := root.size
	var old_scale: float = prefs.get_value("ui_scale")
	for scale in [1.0, 1.1]:
		prefs.set_value("ui_scale", scale)
		map._sync_ui_scale()
		for width: int in [1280, 1600, 1920]:
			var pixels := Vector2i(width, width * 9 / 16)
			var shot: Image
			for attempt in 4:
				root.size = pixels
				await _frames(10)
				await RenderingServer.frame_post_draw
				shot = root.get_texture().get_image()
				if shot.get_size() == pixels:
					break
			var label := "scout-%d-%d" % [width, roundi(scale * 100)]
			_check(map.get_global_rect().encloses(map._watch.get_global_rect()) and not map._watch_label.get_global_rect().intersects(map._track.get_global_rect()), "Scout controls fit " + label)
			_check(shot.get_size() == pixels and shot.save_png(_out_dir.path_join(label + ".png")) == OK, "Rendered " + label)
	root.size = old_size
	prefs.set_value("ui_scale", old_scale)
	map._sync_ui_scale()
	await _frames(8)
