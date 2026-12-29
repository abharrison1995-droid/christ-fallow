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
	rules.active.enemies[1].take_damage(10000.0, chief, 0)
	await _steps(4)
	_check(camp.pending() and not rules.active.is_empty(), "Worker defeat alone cannot liberate")
	rules.active.enemies[0].take_damage(10000.0, chief, 0)
	await _steps(12)
	_check(camp.stage == "free" and camp.marker.text == "Camp liberated" and rules.active.is_empty(), "Possessed chief defeat changes the camp")
	rules._finish(state, true)
	camp.finish(state)
	_check(not rules.start(state, camp.ID, chief) and state.factions[0].resources.food == food + rules.infestation.COST and PerkSystem.get_xp(state.factions[0]) == xp, "One patrol ration reward and no duplicate XP")
	_check(old == rules.serialize() and rules.infestation.fronts[front] == 0 and rules.infestation.threatened(front), "Pressure eased without clearing either shrine")
	_check(state.save_game(), "Save liberated camp")
	if not await _cold_continue("after liberation"):
		return
	camp = rules.camp
	_check(camp.stage == "free" and camp.point.distance_to(point) < 0.1 and not rules.start(state, camp.ID, state.get_faction_leader(0)), "Cold Continue retains secured site")
	_check(state.factions[0].resources.food == food + rules.infestation.COST and state.opening_cavern().follower_unit() != null and state.opening_cavern().story.companion != null, "Reward and party persist")
