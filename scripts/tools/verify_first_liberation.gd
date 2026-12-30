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
	_click_button(map._camp_track)
	await _steps(6)
	_check(map.waypoint != null and map.waypoint.distance_to(point) < 0.5, "Map tracks the saved camp")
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
	var args := OS.get_cmdline_user_args()
	var expected_roster := "" if "--legacy-roster" in args else ("normal" if "--normal-roster" in args else "possessed")
	_check(life.chief.global_position.distance_to(leader_pos) > 1.0 and life.chief.roster_set == expected_roster and life.workers.all(func(actor): return actor.roster_set == expected_roster), "Chief patrols and all seven respect roster choice")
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
	if button:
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
		lesson.resume.grab_focus()
		preferences.set_value("reduced_motion", false)
	old_clock = camp.life.clock
	await _steps(90)
	_check(lesson.resume.has_focus() and lesson.video.loop and lesson.video.stream != null and lesson.video.volume_db <= -80, "Focused, muted camp lesson")
	_check(old_clock == camp.life.clock and rules.active.is_empty() and not rules.start(state, camp.ID, chief) and state.save_game(), "No advance or raid during lesson, save pending")
	if not await _cold_continue("during lesson"):
		return
	camp = rules.camp
	chief = state.get_faction_leader(0)
	life = camp.life
	lesson = state.hud_controller.dialogue()
	if not _check(camp.contact == "lesson" and lesson != null and rules.active.is_empty(), "Pending lesson without repeated challenge"):
		return
	if button:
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
	_check(opponents.all(func(actor): return actor._skinned_trial.roster_set == expected_roster), "Combat keeps resident identity")
	if expected_roster == "possessed":
		_check(opponents[0]._skinned_trial.get_child(0).scene_file_path.ends_with("possessed_crag_born_chief_male.scn"), "Combat chief retains his chief model")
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
	_check(state.factions[0].resources.food == food + rules.infestation.COST and state.opening_cavern().follower_unit() != null and state.opening_cavern().story.companion != null, "Reward and party persist")

	village = camp.village
	var film = state.opening_cavern().story
	if not _check(village != null and film.survivors == village and film.caption.text == "FUARK... shady horned man offers you dinolager you say no.. thank you kind sir.", "Saved survivor speech resumes with exact line"):
		return
	await _steps(330)
	_check(film.caption.text == "We'll rebuild this place in your name, you need any help at all, give me a UGH, ok?", "Exact survivor promise")
	if button:
		_press(KEY_ESCAPE)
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
	_check(state.save_game(), "Save rebuilt settlement")
	_press(KEY_F10)
	await _steps(32)
	camp = rules.camp
	village = camp.village
	camp.finish(state)
	_check(village.buildings.size() == 3 and village.completed == 3 and village.xp == 72 and village.residents.values().map(func(actor): return actor.get_meta("resident_id")) == ids, "No duplicate buildings or residents on reload")
	_check(not state.is_paused and state.factions[0].resources.food == stock.food and state.get_faction_units(0).size() == population, "No repeat speech, reward or reassignment")
