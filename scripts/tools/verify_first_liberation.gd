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
	await _stand(chief, point + Vector3.BACK * 3.0)
	await _steps(12)
	_check(camp.stage == "scouted" and not rules.start(state, camp.ID, null), "Scout at the fire without forced combat")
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
	if not await _choose("Prepare first"):
		return
	_check(rules.active.is_empty() and state.save_game(), "Withdraw the offer and save scouting")
	if not await _choose("Raid camp"):
		return
	if not _check(rules.active.get("id") == camp.ID and not rules.start(state, camp.ID, chief), "One raid through Interact and confirmation"):
		return
	_check(life.workers.is_empty() and not is_instance_valid(life.group), "Existing raid has no duplicate workers")
	var victim: Node3D = rules.active.victim
	_check(rules.active.enemies.size() == 2 and rules.active.enemies[1].unit_name == "Human worshipper" and not victim._index_registered and victim.collision_layer == 0, "Demon, human javelin guard and protected victim")
	_check(state.save_game(), "Save contested camp")
	await _stand(chief, camp.origin + Vector3.BACK * 4)
	await _steps(6)
	_check(not is_instance_valid(life.group), "Distant workers stream out")
	_check(rules.active.is_empty() and camp.pending() and not is_instance_valid(victim), "Withdrawal removes encounter actors without winning")
	_press(KEY_F10)
	await _steps(30)
	chief = state.get_faction_leader(0)
	camp = rules.camp
	_check(camp.life.workers.size() == 6 and not camp.warning_pending, "Reload restores work without repeating warning")
	_check(camp.stage == "scouted" and camp.point.distance_to(point) < 0.1 and rules.active.is_empty(), "Mid-raid F10 restores one retryable site")
	if not await _choose("Raid camp"):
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
	if not await _choose("Raid camp"):
		return
	rules.active.enemies[1].take_damage(10000.0, chief, 0)
	await _steps(4)
	_check(camp.pending() and not rules.active.is_empty(), "Worshipper defeat alone cannot liberate")
	rules.active.enemies[0].take_damage(10000.0, chief, 0)
	await _steps(12)
	_check(camp.stage == "free" and camp.marker.text == "Camp liberated" and rules.active.is_empty(), "Masked demon defeat changes the camp")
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


func _choose(label: String) -> bool:
	_press(preferences.get_keybind("interact"))
	await _steps(5)
	var button := _button_in(state.hud_controller, label)
	if not _check(button != null, "Offer " + label):
		return false
	_click_button(button)
	await _steps(4)
	return true
