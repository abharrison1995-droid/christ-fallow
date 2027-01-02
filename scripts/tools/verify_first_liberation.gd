extends "res://scripts/tools/verify_barrius_rescue.gd"

func _verify_founding(button: bool) -> void:
	_check(state.shrines.camp.stage == "", "No first camp before founding")
	await super._verify_founding(button)
	var rules = state.shrines
	var camp = rules.camp
	for i in 360:
		if camp.pending():
			break
		await physics_frame
	if not _check(camp.stage == "reported" and is_instance_valid(camp.model), "One report from the first completed fire"):
		return
	var point: Vector3 = camp.point
	var chief: Node3D = state.get_faction_leader(0)
	var hud: Control = state.hud_controller
	var fire: Node3D = state.get_faction_buildings(0, "CAMPFIRE", true)[0]
	_check(camp.suitable(state, point) and not camp.suitable(state, camp.origin) and not camp.suitable(state, Vector3.INF), "Reachable buffered site, invalid and home sites rejected")
	var original: Node3D = camp.model
	camp.begin(state, fire)
	_check(camp.model == original and camp.point == point and not rules.start(state, camp.ID, chief), "Repeated founding and distant raid refused")
	var invalid := _saved_block()
	invalid.first_camp = {"stage": "free", "point": [1, 2, "bad"], "origin": [1, 2, 3]}
	_check(not CampaignSave._unpack_opening_cavern(invalid).has("first_camp"), "Malformed optional location cannot fake liberation")
	_press(preferences.get_keybind("world_map"))
	await _steps(12)
	var map: Control = hud._world_map
	if not _check(map.visible and map._camp_track.is_visible_in_tree(), "Map offers Track camp"):
		return
	var wayfinding: bool = camp.wayfinding_review()
	if wayfinding:
		_check(map._home_guide.is_visible_in_tree() and not camp.track_selected and map.waypoint == null and camp.origin.distance_to(fire.global_position) < 0.5, "Home guide defaults to actual founded site")
		_check(map._home_guide.text.contains("active") and rules.active.is_empty(), "Report does not automatically start a route or fight")
		if DisplayServer.get_name() != "headless":
			await _dialogue_shot("o4-home-map")
	_click_button(map._camp_track)
	await _steps(6)
	_check(map.waypoint != null and map.waypoint.distance_to(point) < 0.5, "Map tracks the saved camp")
	if wayfinding:
		_check(camp.track_selected and map.camp_waypoint_owned and map.opening_waypoint_overrides_guide() and not state.player_controller.is_auto_travel_active(), "Track camp selects exactly one waypoint without automatic travel")
		if "--whole-day-interaction-review" in OS.get_cmdline_user_args():
			map.focus_camp(0)
			map._clear_camp_card()
			map._handle_left_click(map.world_to_map(state.factions[0].camp_position))
			await _steps(6)
			_check(map._pinned_camp_fid == 0 and camp.track_selected and map.camp_waypoint_owned and map.waypoint.distance_to(point) < 0.5, "Inspecting home does not clear the tracked liberation route")
			_check(map._camp_route_btn.is_visible_in_tree(), "Separate route action is available")
			map._clear_camp_card()
			map.center_on_world(point)
			_click_button(map._camp_track)
			await _steps(6)
		_check(map._inside_map(map.world_to_map(chief.global_position), 8.0) and map._inside_map(map.world_to_map(point), 8.0), "Camp map focus keeps chief and destination in view")
		if DisplayServer.get_name() != "headless":
			await _dialogue_shot("o4-track-map")
			var old_size := root.size
			var old_scale = preferences.get_value("ui_scale")
			root.size = Vector2i(1280, 720)
			preferences.set_value("ui_scale", 1.10)
			await _steps(15)
			_check(map._camp_track.is_visible_in_tree() and map._home_guide.is_visible_in_tree() and root.get_visible_rect().encloses(map._home_guide.get_global_rect()), "Route controls fit 1280x720 large UI")
			await _dialogue_shot("o4-track-map-1280-large")
			root.size = old_size
			preferences.set_value("ui_scale", old_scale)
			await _steps(12)
		_press(KEY_ESCAPE)
		await _steps(15)
		_check(hud.get_waypoint_beacon().visible and not state.player_controller.get_tutorial_beacon().visible and hud._waypoint_dist_label.text.begins_with("Tainted camp:"), "One native waypoint beacon and distance, no competing guide beacon")
		if DisplayServer.get_name() != "headless":
			await _dialogue_shot("o4-track-hud")
		_check(state.save_game() and _saved_block().first_camp.get("track_selected") == true, "Track selection saved in native opening record")
		var invalid_route := _saved_block()
		invalid_route.first_camp.track_selected = "true"
		_check(not CampaignSave._unpack_opening_cavern(invalid_route).first_camp.has("track_selected"), "Malformed route choice falls back to home")
		if not await _cold_continue("with camp route selected"):
			return
		camp = rules.camp
		chief = state.get_faction_leader(0)
		hud = state.hud_controller
		map = hud._world_map
		_check(camp.track_selected and map.camp_waypoint_owned and map.waypoint is Vector3 and map.waypoint.distance_to(point) < 0.5, "Cold Continue restores the same actual camp waypoint")
		if "--whole-day-interaction-review" in OS.get_cmdline_user_args():
			_press(preferences.get_keybind("world_map"))
			await _steps(8)
			map.focus_camp(0)
			await _steps(6)
			_click_button(map._camp_route_btn)
			await _steps(6)
			_check(not camp.track_selected and not map.camp_waypoint_owned and map.waypoint.distance_to(state.factions[0].camp_position) < 0.5, "Explicit camp route replaces the tracked route once")
			map._clear_camp_card()
			_click_button(map._camp_track)
			await _steps(6)
			_press(KEY_ESCAPE)
			await _steps(6)
		_press(preferences.get_keybind("world_map"))
		await _steps(12)
		_click_button(map._home_guide)
		await _steps(6)
		_check(not camp.track_selected and not map.camp_waypoint_owned and map.waypoint == null and not map.opening_waypoint_overrides_guide(), "Home clears only the camp waypoint")
		var custom_point: Vector3 = state.valley_nav.ground(camp.origin + Vector3.RIGHT * 10.0)
		map.set_waypoint(custom_point)
		await _steps(3)
		_click_button(map._home_guide)
		_check(not camp.track_selected and map.waypoint is Vector3 and map.waypoint.distance_to(custom_point) < 0.5 and map.opening_waypoint_overrides_guide(), "Home does not erase a manually selected waypoint")
		map.clear_waypoint()
		_check(not map.opening_waypoint_overrides_guide(), "Explicit clear restores the home guide")
		_press(KEY_ESCAPE)
		await _steps(6)
		_check(state.save_game() and not _saved_block().first_camp.has("track_selected"), "Home choice saves without fabricated route")
		if not await _cold_continue("with home guide"):
			return
		camp = rules.camp
		chief = state.get_faction_leader(0)
		hud = state.hud_controller
		map = hud._world_map
		_check(not camp.track_selected and map.waypoint == null, "Cold Continue retains home choice")
		_press(preferences.get_keybind("world_map"))
		await _steps(10)
		_press(KEY_T)
		await _steps(8)
		_check(camp.track_selected and map.camp_waypoint_owned and map.waypoint is Vector3 and map.waypoint.distance_to(point) < 0.5, "Map T uses the same native camp tracking action")
	_press(KEY_ESCAPE)
	await _steps(6)
	await _stand(chief, state.valley_nav.ground(point + Vector3.BACK * 18.0))
	await _steps(12)
	_check(camp.stage == "scouted" and not rules.start(state, camp.ID, null), "Scout from outside contact without forced combat")
	var life = camp.life
	if not _check(life.workers.size() == 6 and life.chief != null and not camp.warning_pending, "One streaming camp roster without warning replay"):
		return
	var roster: Array = state.get_faction_units(0)
	var positions: Array = life.workers.map(func(worker): return worker.global_position)
	var moved := {}
	var carried := {}
	var unloaded := {}
	var leader_pos: Vector3 = life.chief.global_position
	for interval in 39:
		await _steps(30)
		for i in life.workers.size():
			var actor: Node3D = life.workers[i]
			if actor.global_position.distance_to(positions[i]) > 1.0:
				moved[i] = true
			if actor.has_node("CarryLoad"):
				carried[i] = true
			elif carried.has(i) and life.stocks[i].visible:
				unloaded[i] = true
	_check(moved.size() == 6 and carried.size() == 6 and unloaded.size() == 6, "All six walk, carry and deliver to the hearth")
	_check(life.chief.global_position.distance_to(leader_pos) > 1.0 and life.chief.normal_pilot == button and life.workers.all(func(actor): return actor.normal_pilot == button), "Chief patrols and all seven respect roster choice")
	_check(roster == state.get_faction_units(0) and not roster.has(life.chief), "Work routines do not add settlers or squad units")
	var old_clock: float = life.clock
	state.set_manual_pause(true)
	await _steps(10)
	_check(old_clock == life.clock, "Campaign pause freezes the work cycle")
	state.set_manual_pause(false)
	_check(camp.contact == "" and rules.active.is_empty() and not rules.start(state, camp.ID, chief), "Working camp cannot attack or be started manually")
	var legacy := _saved_block()
	legacy.first_camp = camp.pack()
	legacy.first_camp.contact = "invalid"
	_check(not CampaignSave._unpack_opening_cavern(legacy).first_camp.has("contact"), "Malformed step cannot unlock combat")
	if button:
		preferences.set_value("reduced_motion", true)
	await _stand(chief, state.valley_nav.ground(point + Vector3.BACK * 11.5))
	var story = state.opening_cavern().story
	if not _check(camp.contact == "meeting" and story.filming and state.is_paused and paused and rules.active.is_empty(), "Proximity pauses before attack"):
		return
	_check(story.caption.text == "UGH!" and state.save_game(), "First challenge and mid-shot save")
	if not await _cold_continue("during challenge"):
		return
	camp = rules.camp
	story = state.opening_cavern().story
	hud = state.hud_controller
	chief = state.get_faction_leader(0)
	_check(story.filming and camp.contact == "meeting", "Interrupted challenge restarts")
	if transition_review:
		await _pause_story_sample(story, "First meeting")
		_click_button(story.film_next_button)
		await _steps(3)
		_check(story.caption.text == "..." and story.film_paused and rules.active.is_empty(), "Next meeting line is the silent reply")
		_click_button(story.film_next_button)
		await _steps(3)
		_check(story.caption.text == "WE CAN SMELL OUR OWN" and story.film_paused and rules.active.is_empty(), "Next final challenge cannot arm attack")
		_skip_story_scene()
	elif button:
		_press(KEY_ESCAPE)
	else:
		await _steps(90)
		_check(story.caption.text == "...", "Chieftain's silent reply")
		await _steps(96)
		_check(story.caption.text == "WE CAN SMELL OUR OWN", "Last challenge")
		await _steps(130)
	await _steps(8)
	var lesson = hud.dialogue()
	if not _check(camp.contact == "lesson" and lesson != null and not paused and state.is_paused and not story.filming, "Finish or skip hands off to manual pause"):
		return
	if button:
		_check(lesson.still.texture != null and not lesson.video.visible, "Reduced motion starts on still")
		_click_button(lesson.toggle)
		await _steps(3)
		_check(lesson.video.is_playing(), "Play on request")
		if transition_review:
			lesson.back_button.grab_focus()
		else:
			lesson.resume.grab_focus()
		preferences.set_value("reduced_motion", false)
	old_clock = camp.life.clock
	await _steps(90)
	_check((lesson.back_button.has_focus() if transition_review else lesson.resume.has_focus()) and lesson.video.loop and lesson.video.stream != null and lesson.video.volume_db <= -80, "Focused, muted camp lesson")
	_check(old_clock == camp.life.clock and rules.active.is_empty() and not rules.start(state, camp.ID, chief) and state.save_game(), "No advance or raid during lesson, save pending")
	if not await _cold_continue("during lesson"):
		return
	camp = rules.camp
	chief = state.get_faction_leader(0)
	life = camp.life
	lesson = state.hud_controller.dialogue()
	if not _check(camp.contact == "lesson" and lesson != null and rules.active.is_empty(), "Pending lesson without repeated challenge"):
		return
	if transition_review:
		var before_food: float = state.factions[0].resources.food
		var before_xp: float = PerkSystem.get_xp(state.factions[0])
		_check(lesson.back_button.has_focus() and lesson.resume.text == "Begin fight", "Positive consent is not default focus")
		if DisplayServer.get_name() != "headless":
			await _dialogue_shot("first-camp-explicit-consent")
			var old_size := root.size
			var old_scale: float = preferences.get_value("ui_scale")
			root.size = Vector2i(1280,720)
			preferences.set_value("ui_scale",1.1)
			await _steps(12)
			_check(lesson.get_global_rect().encloses(lesson.frame.get_global_rect()) and lesson.frame.get_global_rect().encloses(lesson.resume.get_global_rect()), "Consent controls fit small large UI")
			await _dialogue_shot("first-camp-consent-1280-large")
			root.size = old_size
			preferences.set_value("ui_scale",old_scale)
			await _steps(8)
		_press(KEY_ESCAPE)
		await _steps(30)
		_check(camp.contact == "deferred" and rules.active.is_empty() and state.hud_controller.dialogue() == null, "Escape backs away without reopening or attacking")
		if DisplayServer.get_name() != "headless":
			await _dialogue_shot("first-camp-deferred-safe")
		_check(state.save_game() and _saved_block().first_camp.contact == "deferred", "Deferred choice is saved")
		if not await _cold_continue("after declining first fight"):
			return
		camp = rules.camp
		life = camp.life
		chief = state.get_faction_leader(0)
		hud = state.hud_controller
		_check(camp.contact == "deferred" and rules.active.is_empty() and hud.dialogue() == null, "Cold Continue remembers no fight near camp")
		for action: String in ["back", "replace", "enter"]:
			await _stand(chief, state.valley_nav.ground(point + Vector3.BACK * 18.0))
			await _steps(6)
			_check(camp.contact == "lesson" and rules.active.is_empty(), "Retreat rearms offer only: " + action)
			await _stand(chief, state.valley_nav.ground(point + Vector3.BACK * 11.5))
			await _steps(6)
			lesson = hud.dialogue()
			if not _check(lesson != null and camp.contact == "lesson" and lesson.back_button.has_focus(), "Return to explicit offer: " + action):
				return
			if action == "back":
				_click_button(lesson.back_button)
			elif action == "replace":
				hud.open_dialogue({"lesson": "travel"})
				await _steps(3)
				_press(KEY_ESCAPE)
			else:
				_press(KEY_ENTER)
			await _steps(12)
			_check(camp.contact == "deferred" and rules.active.is_empty(), "No combat after non-consent: " + action)
		_check(state.factions[0].resources.food == before_food and PerkSystem.get_xp(state.factions[0]) == before_xp, "Declining never grants reward")
		await _stand(chief, state.valley_nav.ground(point + Vector3.BACK * 18.0))
		await _steps(6)
		await _stand(chief, state.valley_nav.ground(point + Vector3.BACK * 11.5))
		await _steps(6)
		lesson = hud.dialogue()
		if not _check(lesson != null and lesson.back_button.has_focus(), "Final offer requires deliberate choice"):
			return
		if button:
			_click_button(lesson.resume)
		else:
			lesson.resume.grab_focus()
			_press(KEY_ENTER)
	elif button:
		_click_button(lesson.resume)
	else:
		_press(KEY_ENTER)
	await _steps(8)
	if not _check(camp.contact == "hostile" and not state.is_paused and rules.active.get("id") == camp.ID and not rules.start(state, camp.ID, chief), "One attack after dismissal"):
		return
	_check(life.workers.is_empty() and not is_instance_valid(life.group), "No duplicate workers")
	var opponents: Array = rules.active.enemies
	_check(opponents.size() == 7 and opponents[0].unit_name == "Possessed chieftain" and opponents.all(func(actor): return rules.is_opponent(actor)), "Seven live opponents")
	_check(state.save_game(), "Save contested camp")
	await _stand(chief, camp.origin + Vector3.BACK * 4)
	await _steps(6)
	_check(not is_instance_valid(life.group), "Distant workers stream out")
	_check(rules.active.is_empty() and camp.pending() and opponents.all(func(actor): return not is_instance_valid(actor)), "Withdrawal removes encounter actors without winning")
	_press(KEY_F10)
	await _steps(30)
	chief = state.get_faction_leader(0)
	camp = rules.camp
	if not _check(camp.stage == "scouted" and camp.point.distance_to(point) < 0.1 and camp.contact == "hostile" and rules.active.get("enemies", []).size() == 7, "Mid-raid F10 restores one attack without repeating warning or card"):
		return
	var attacker: Node = rules.active.enemies[0]
	chief._die(attacker, attacker.faction_id)
	await _steps(18)
	_check(rules.active.is_empty() and camp.pending() and state.get_faction_leader(0) != chief and state.opening_cavern().story.chief == state.get_faction_leader(0), "Leader death resets raid and party follows successor")
	if not await _cold_continue("before retry"):
		return
	camp = rules.camp
	chief = state.get_faction_leader(0)
	var old: Dictionary = rules.serialize()
	var front: String = rules.infestation.target()
	rules.infestation.fronts[front] = 1
	var food: float = state.factions[0].resources.food
	var xp: float = PerkSystem.get_xp(state.factions[0])
	if not _check(rules.active.get("enemies", []).size() == 7, "Cold retry without duplicate attack"):
		return
	var expected := 32 if button else 56
	for i in range(1, 7 if button else 4):
		rules.active.enemies[i].take_damage(10000.0, chief, 0)
	await _steps(4)
	_check(camp.living == expected and camp.sheltered == button, "Dynamic worker losses and last worker protected before death")
	if button:
		var last: Node3D = rules.active.enemies[6]
		_check(not last.is_dead and last.is_wounded and not last.visible and camp.model.has_node("Sheltered"), "Protected survivor stops fighting without a death")
	_check(state.save_game(), "Save worker casualties during combat")
	_press(KEY_F10)
	await _steps(32)
	camp = rules.camp
	chief = state.get_faction_leader(0)
	if not _check(camp.living == expected and rules.active.get("enemies", []).size() == (1 if button else 4), "Casualties stay gone on retry"):
		return
	_check(camp.pending() and not rules.active.is_empty(), "Worker defeat alone cannot liberate")
	rules.active.enemies[0].take_damage(10000.0, chief, 0)
	await _steps(12)
	_check(camp.stage == "free" and camp.marker.text == "Camp liberated" and rules.active.is_empty(), "Possessed chief defeat changes the camp")
	rules._finish(state, true)
	camp.finish(state)
	_check(not rules.start(state, camp.ID, chief) and state.factions[0].resources.food == food + rules.infestation.COST and PerkSystem.get_xp(state.factions[0]) == xp, "One patrol ration reward and no duplicate XP")
	_check(old == rules.serialize() and rules.infestation.fronts[front] == 0 and rules.infestation.threatened(front), "Pressure eased without clearing either shrine")
	var village = camp.village
	if not _check(village != null and village.pending and state.opening_cavern().story.survivors == village and state.is_paused and paused, "Paused floor speech before rebuilding"):
		return
	_check(village.residents.size() == (1 if button else 3) and village.buildings.is_empty(), "Only survivors start from scratch")
	_check(state.save_game(), "Save liberated camp")
	var block := _saved_block()
	block.first_camp.erase("living")
	block.first_camp.erase("rebuild")
	var legacy_free: Dictionary = CampaignSave._unpack_opening_cavern(block).first_camp
	_check(legacy_free.stage == "free" and not legacy_free.has("rebuild"), "Legacy liberated camp does not replay speech")
	block.first_camp.living = expected
	block.first_camp.rebuild = {"completed": 999, "progress": "bad", "cycle": -1, "pending": 1, "stock": {"wood": -5}}
	var safe: Dictionary = CampaignSave._unpack_opening_cavern(block).first_camp.rebuild
	_check(not safe.pending and safe.completed == 0 and safe.progress == 0 and safe.stock.wood == 0 and safe.cycle == 0, "Invalid rebuilding data cannot buy structures or force the scene")
	if not await _cold_continue("after liberation"):
		return
	camp = rules.camp
	_check(camp.stage == "free" and camp.point.distance_to(point) < 0.1 and not rules.start(state, camp.ID, state.get_faction_leader(0)), "Cold Continue retains secured site")
	if wayfinding:
		_check(not camp.track_selected and state.hud_controller.get_world_waypoint() == null and not state.hud_controller._world_map.camp_waypoint_owned, "Liberated camp cannot restore an obsolete hostile waypoint")
	_check(state.factions[0].resources.food == food + rules.infestation.COST and state.opening_cavern().follower_unit() != null and state.opening_cavern().story.companion != null, "Reward and party persist")

	village = camp.village
	var film = state.opening_cavern().story
	if not _check(village != null and film.survivors == village and film.caption.text == "FUARK... shady horned man offers you dinolager you say no.. thank you kind sir.", "Saved survivor speech resumes with exact line"):
		return
	if transition_review:
		await _pause_story_sample(film, "Survivor")
		_click_button(film.film_next_button)
		await _steps(3)
		_check(film.film_paused and film.film_next_button.disabled, "Final survivor line stays paused")
		_click_button(film.film_pause_button)
		await _steps(3)
	else:
		await _steps(330)
	_check(film.caption.text == "We'll rebuild this place in your name, you need any help at all, give me a UGH, ok?", "Exact survivor promise")
	if button:
		_skip_story_scene()
	else:
		await _steps(410)
	await _steps(8)
	_check(not paused and not state.is_paused and not village.pending and state.hud_controller.visible, "Natural end or skip restores play")
	for civilian in village.residents.values():
		_check(not state.assign_player_role(civilian, GameData.Role.WARRIOR) and not state.assign_colony_role(civilian, GameData.Role.FORAGER), "No reassignment of other camp's survivors")
	var population: int = state.get_faction_units(0).size()
	var stock: Dictionary = state.factions[0].resources.duplicate()
	var ids: Array = village.residents.values().map(func(actor): return actor.get_meta("resident_id"))
	_check(camp.living == expected and ids == (["first_liberation:5"] if button else ["first_liberation:3", "first_liberation:4", "first_liberation:5"]), "Stable surviving identities")
	state.set_manual_pause(true)
	var frozen: Dictionary = village.pack()
	await _steps(15)
	_check(village.pack() == frozen, "Rebuilding respects campaign pause")
	state.set_manual_pause(false)
	for i in 300:
		village.tick(camp, state, 0.25)
		if village.progress > 0:
			break
	if not _check(village.progress > 0 and village.buildings.size() == 1 and not village.buildings[0].is_constructed and state.save_game(), "Independent gathering pays for blueprint and saves construction"):
		return
	if not await _cold_continue("while rebuilding"):
		return
	camp = rules.camp
	village = camp.village
	_check(not village.pending and village.buildings.size() == 1 and not state.is_paused, "Blueprint resumes once without speech")
	for i in 1100:
		village.tick(camp, state, 0.25)
		if village.completed == 3:
			break
	_check(village.completed == 3 and village.buildings.all(func(b): return b.is_constructed and b.faction_id != 0) and village.xp == 72, "Independent fire, storage and lodge milestones")
	_check(state.get_faction_units(0).size() == population and stock == state.factions[0].resources and PerkSystem.get_xp(state.factions[0]) == xp, "No settlement, resource or XP transfer")
	await _stand(state.get_faction_leader(0), camp.origin + Vector3.BACK * 3)
	await _steps(8)
	_check(village.residents.is_empty() and village.buildings.size() == 3, "Distant civilians stream out without losing the settlement")
	await _stand(state.get_faction_leader(0), state.valley_nav.ground(camp.point + Vector3.BACK * 11.5))
	await _steps(8)
	_check(village.residents.size() == ids.size() and rules.active.is_empty(), "Return restores civilians without restarting combat")
	# The earlier assertion already proves independent rebuilding transfers no resources.
	# Workers can legitimately deliver during the subsequent travel/streaming test.
	var pre_reload_food: float = state.factions[0].resources.food
	if "--p1-cross-diagnostic" in OS.get_cmdline_user_args():
		print("P2 pre F10 food=",state.factions[0].resources.food," units: ",state.get_faction_units(0).map(func(u):return [u.unit_id,u.unit_name,u._carry_type,u._carry_amount,u.role]))
	_check(state.save_game(), "Save rebuilt settlement")
	_press(KEY_F10)
	await _steps(32)
	camp = rules.camp
	village = camp.village
	camp.finish(state)
	_check(village.buildings.size() == 3 and village.completed == 3 and village.xp == 72 and village.residents.values().map(func(actor): return actor.get_meta("resident_id")) == ids, "No duplicate buildings or residents on reload")
	if "--p1-cross-diagnostic" in OS.get_cmdline_user_args():
		print("P1 cross final: paused=",state.is_paused," food=",state.factions[0].resources.food," expected_food=",pre_reload_food," population=",state.get_faction_units(0).size()," expected_population=",population," day=",state.day_count," hour=",state.time_of_day," party=",state.units_container.get_children().filter(func(u):return u.has_meta("personal_party_duty")).size()," units=",state.get_faction_units(0).map(func(u):return [u.unit_id,u.unit_name,u._carry_type,u._carry_amount,u.role]))
	_check(not state.is_paused and state.factions[0].resources.food == pre_reload_food and state.get_faction_units(0).size() == population, "No repeat speech, reward or reassignment on reload")


	if "--named-party-companions-review" in OS.get_cmdline_user_args():
		await _verify_named_residents()


func _named_identity(u) -> Array:
	return [u.unit_id,u.unit_name,u.named_companion_key,u.appearance_seed,u.body_variant,u.skin_tone,u.face_preset,u.equipped_weapon_id,u.equipped_armor_id]


func _verify_named_residents() -> void:
	var party := preload("res://scripts/core/personal_party_review.gd")
	var room = state.opening_cavern()
	var guide = room.story.companion
	var healer = room.follower_unit()
	if not _check(is_instance_valid(guide) and is_instance_valid(healer) and party.members(state).size()==2,"Named party contains only two native companions"):
		return
	var gi := _named_identity(guide)
	var hi := _named_identity(healer)
	var chief: CharacterBody3D = state.get_faction_leader(0)
	var fire = state.get_faction_buildings(0,"CAMPFIRE",true)[0]
	var home: Vector3 = fire.global_position
	# QA fixture placement only; the actual followers must walk home through normal navigation.
	await _stand(chief,state.valley_nav.ground(home+Vector3.BACK*18.0))
	await _stand(guide,state.valley_nav.ground(home+Vector3.BACK*14.0+Vector3.RIGHT*1.5))
	await _stand(healer,state.valley_nav.ground(home+Vector3.BACK*14.0+Vector3.LEFT*1.5))
	_check(guide.get_parent()==state.units_container and healer.get_parent()==state.units_container and healer.role==GameData.Role.SHAMAN,"Both story actors now native, healer retains shaman job")
	_check(party.send_home(state,guide) and party.send_home(state,healer),"Send each named companion home")
	_check(not state.assign_player_role(guide,GameData.Role.FORAGER) and not state.assign_player_role(healer,GameData.Role.FORAGER),"No job reassignment during return journey")
	_check(state.save_game(),"Save both named return orders")
	if not await _cold_continue("named party returning"):
		return
	room=state.opening_cavern()
	guide=room.story.companion
	healer=room.follower_unit()
	_check(_named_identity(guide)==gi and _named_identity(healer)==hi and guide.personal_party_returning and healer.personal_party_returning,"Cold Continue preserves both native identities and return duties")
	for i in 1000:
		await physics_frame
		if not party.assigned(guide) and not party.assigned(healer):
			break
	_check(not party.assigned(guide) and not party.assigned(healer) and state.can_assign_player_role(guide) and state.can_assign_player_role(healer),"Both walk home and become available for ordinary jobs")
	_check(state.assign_player_role(guide,GameData.Role.FORAGER) and state.assign_player_role(healer,GameData.Role.FORAGER),"Guide and healer can both be ordinary foragers")
	_check(state.assign_player_role(healer,GameData.Role.SHAMAN),"Barrius can resume ordinary shaman work")
	chief=state.get_faction_leader(0)
	await _stand(chief,guide.global_position+Vector3.RIGHT*2.0)
	_check(party.invite(state,guide),"Reinvite original guide")
	await _stand(chief,healer.global_position+Vector3.RIGHT*2.0)
	_check(party.invite(state,healer),"Reinvite original healer")
	# Near native shaman outside the campfire radius: actual treatment through the normal wound check.
	var care_spot: Vector3 = state.valley_nav.ground(home+Vector3.FORWARD*28.0)
	await _stand(chief,care_spot)
	await _stand(healer,care_spot+Vector3.RIGHT*1.0)
	chief.combat_wounds["bleeding"]=true
	chief._refresh_wound_care()
	_check(not chief.combat_wounds.has("bleeding"),"Released Barrius provides native nearby shaman care")
	_check(_named_identity(guide)==gi and _named_identity(healer)==hi and party.members(state).size()==2,"No identity or equipment replacement on rejoin")
	if DisplayServer.get_name()!="headless":
		state.hud_controller.inspect_unit(guide)
		await _steps(8)
		await _dialogue_shot("p2-kou-inspector")
		state.hud_controller.inspect_unit(healer)
		await _steps(8)
		await _dialogue_shot("p2-barrius-inspector")
		state.hud_controller._close_inspector()
		await _dialogue_shot("p2-named-rejoined")
	_check(state.save_game(),"Save rejoined named party")
	if not await _cold_continue("named party rejoined"):
		return
	room=state.opening_cavern()
	_check(_named_identity(room.story.companion)==gi and _named_identity(room.follower_unit())==hi and party.members(state).size()==2,"Rejoined native party survives cold Continue")
	if "--personal-party-equipment-review" in OS.get_cmdline_user_args():
		await _verify_named_equipment()


func _verify_named_equipment() -> void:
	var party:=preload("res://scripts/core/personal_party_review.gd")
	var gear:=preload("res://scripts/core/party_gear_review.gd")
	var orders:=preload("res://scripts/core/personal_party_orders.gd")
	var room=state.opening_cavern()
	var guide=room.story.companion
	var healer=room.follower_unit()
	var gi:int=guide.unit_id
	var hi:int=healer.unit_id
	var looks:Array=[guide.appearance_seed,guide.body_variant,guide.face_preset,guide.skin_tone,healer.appearance_seed,healer.body_variant,healer.face_preset,healer.skin_tone]
	var chief:CharacterBody3D=state.get_faction_leader(0)
	var home:Vector3=state.factions[0].camp_position
	var fc:Node=state.faction_controllers[0]
	# QA fixture adds a real constructed depot at this already-founded site; actual issue uses native stock.
	var site:Vector3=state.ground_for_overhaul(home+Vector3.RIGHT*8.0)
	var bench:Node3D=fc.spawn_building("WEAPON_BENCH",site)
	var stock:Dictionary=state.factions[0].stockpile
	stock.spears=int(stock.get("spears",0))+1
	stock.hide_tunic=int(stock.get("hide_tunic",0))+1
	var spears:int=stock.spears
	var tunics:int=stock.hide_tunic
	await _stand(chief,site+Vector3.FORWARD*3.0)
	await _stand(guide,site+Vector3.BACK*2.5)
	await _stand(healer,site+Vector3.RIGHT*2.5)
	for i in 120:
		await physics_frame
		if orders.ready(state,guide) and orders.ready(state,healer):
			break
	_check(orders.command(state,[guide,healer],"HOLD"),"Both rejoined named companions can hold at a local equipment depot")
	_check(is_instance_valid(bench) and gear.refusal(state,guide).is_empty() and gear.refusal(state,healer).is_empty(),"Real named members and Chieftain qualify at same owned bench")
	_check(state.equip_unit_weapon(guide,"STONE_SPEAR") and guide.get_equipped_weapon_id()=="STONE_SPEAR" and int(stock.spears)==spears-1,"Kou-ugh receives real spear from shared stock")
	_check(state.equip_unit_armor(healer,"HIDE_TUNIC") and healer.get_equipped_armor_id()=="HIDE_TUNIC" and int(stock.hide_tunic)==tunics-1 and healer.role==GameData.Role.SHAMAN,"Barrius receives real armour and keeps healing role")
	var old_hp:float=healer.hp
	healer.hp=healer.max_hp*0.2
	await _steps(30)
	var hud:Control=state.hud_controller
	_check(hud._party_strip_btn.text.contains("Barrius") and hud._party_strip_btn.text.contains("low HP"),"Compact party strip names injured Barrius")
	healer.hp=old_hp
	_click_button(hud._party_strip_btn)
	await _steps(8)
	var drawer:Control=hud._drawer_views.get("PARTY")
	_check(hud._active_tab=="PARTY" and is_instance_valid(drawer) and drawer._ids.size()==2 and gi in drawer._ids and hi in drawer._ids,"Named party drawer opens the original native IDs")
	if is_instance_valid(drawer):
		_check(drawer._rows[gi].details.text.contains("Spear") and drawer._rows[hi].details.text.contains("Tunic"),"Named roster shows actual equipped items")
	if DisplayServer.get_name()!="headless":
		await _dialogue_shot("p4-named-drawer")
	hud.close_drawer()
	_check(state.save_game(),"Save equipped named party")
	if not await _cold_continue("equipped named party"):
		return
	room=state.opening_cavern()
	guide=room.story.companion
	healer=room.follower_unit()
	_check(guide.unit_id==gi and healer.unit_id==hi and guide.get_equipped_weapon_id()=="STONE_SPEAR" and healer.get_equipped_armor_id()=="HIDE_TUNIC" and healer.role==GameData.Role.SHAMAN and party.members(state).size()==2,"Equipped named identities and role survive actual Continue")
	_check([guide.appearance_seed,guide.body_variant,guide.face_preset,guide.skin_tone,healer.appearance_seed,healer.body_variant,healer.face_preset,healer.skin_tone]==looks and int(state.factions[0].stockpile.spears)==spears-1 and int(state.factions[0].stockpile.hide_tunic)==tunics-1,"Named appearance and exact issued stock preserved without duplicates")
