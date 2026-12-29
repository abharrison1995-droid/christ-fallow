extends "res://scripts/tools/verify_opening_story.gd"

func _story() -> void:
	var old := CampaignSave._unpack_opening_cavern({"state": "pending", "active": true, "tribesman_taken": true, "boss_defeated": true})
	_check(not old.has("pen_stage") and old.captive_unit_id == 0, "Legacy missing ID keeps original fallback")
	for bad in [false, 1, "unknown", "party"]:
		var invalid := CampaignSave._unpack_opening_cavern({"state": "pending", "active": true, "story_beat": "joined", "boss_defeated": true, "pen_stage": bad})
		_check(not invalid.has("pen_stage"), "Invalid rescue state cannot create a party member")
	for i in 2:
		_press(KEY_ESCAPE)
		await _steps(6)
	var room: Node = state.opening_cavern()
	var chief: CharacterBody3D = state.get_faction_leader(0)
	var pc: Node = state.player_controller
	var hud: Control = state.hud_controller
	if hud.dialogue() != null:
		_press(KEY_ENTER)
		await _steps(4)
	room._teleport(chief, Layout.ORIGIN + Vector3(2.3,0.08,39.1),pc)
	await _steps(5)
	for i in 2:
		if hud.dialogue() != null:
			_press(KEY_ENTER)
			await _steps(4)
		_press(preferences.get_keybind("interact"))
		await _steps(6)
	if hud.dialogue() != null:
		_press(KEY_ENTER)
		await _steps(4)
	_check(room.cache_taken,"Gear through Interact")
	room._teleport(chief,Layout.ORIGIN + Layout.DEN_THRESHOLD + Vector3.UP * 0.08,pc,-PI/2)
	await _steps(10)
	_check(not room.shrine_awake and room.checkpoint == 4,"Dormant at threshold")
	_press(preferences.get_keybind("interact"))
	await _steps(6)
	var boss: CharacterBody3D = room._boss
	if not _check(is_instance_valid(boss) and boss.hp == 180 and room._gate.visible,"Masked 180 and closed gate"):
		return
	_check(not room.hire_captive() and not room.open_captive_dialogue(chief) and not room.emerge(chief, pc), "No pre-boss bypass")
	for i in 800:
		if not paused:
			break
		await process_frame
	room._teleport(chief,Layout.ORIGIN+Vector3(51.0,0.1,-30.0),pc,-PI/2)
	await _steps(145)
	Boss.BossMechanics.apply_hit(boss, chief, 500.0, Boss.BossMechanics.IMPACT_WEAPON, Vector3.LEFT)
	boss = room._boss
	_check(boss.hp == 180 and chief.hp == chief.max_hp and not room.tribesman_taken, "Lethal retry preserves rescue gate")
	Boss.engage(room, boss)
	boss.take_damage(500.0,chief,0)
	_check(Boss.phase(boss) == "RISING" and room._gate.visible and PerkSystem.get_level(state.factions[0]) == 1,"No first reward")
	for i in 200:
		await process_frame
		if room.ascended:
			break
	_check(room.ascended and boss.hp == 210 and _boss_nodes() == 1,"Ascendant 210")
	boss.take_damage(500.0,chief,0)
	_check(room.boss_defeated and not room._gate.visible and room._loot.visible and PerkSystem.get_level(state.factions[0]) == 2,"One final gate and level")
	var xp: float = PerkSystem.get_xp(state.factions[0])
	room.on_boss_downed(boss)
	_check(PerkSystem.get_xp(state.factions[0]) == xp, "No repeat XP")
	await _steps(85)
	var button := "--normal-roster" in OS.get_cmdline_user_args()
	state.factions[0].resources.food = 0.0
	room._teleport(chief, Layout.ORIGIN + Vector3(53, 0.05, -38), pc, 0)
	await _steps(14)
	if not _check(paused and state.is_paused and room.story.rescue.stage == "listening" and room.story.caption.text.contains("I hear something"), "Kou-ugh pauses at the cleared gate"):
		return
	_check(state.save_game() and _saved_block().pen_stage == "listening", "Pending scene saved")
	if not await _cold_continue("at the gate"):
		return
	room = state.opening_cavern()
	chief = state.get_faction_leader(0)
	pc = state.player_controller
	hud = state.hud_controller
	_check(paused and room.story.rescue.stage == "listening", "Restored the pending scene")
	if button:
		_check(_press_button(room.story.layer, "Skip scene"), "Skip by button")
	else:
		await _steps(218)
	await _steps(6)
	_check(not paused and not state.is_paused and hud.visible and room.story.rescue.stage == "heard", "Scene releases control")
	_prompt(hud, button)
	await _steps(6)
	_check((chief.global_position - Layout.ORIGIN).z < -40, "Pass the open gate")
	room._teleport(chief, Layout.ORIGIN + room.CAPTIVE_POINT + Vector3(1.6, 0.06, 0), pc, PI/2)
	await _steps(8)
	_prompt(hud, button)
	await _steps(4)
	var box: Control = hud.dialogue()
	if not _check(box != null and box.line_label.text.contains("healer") and box.line_label.text.contains("demon rule") and room._interior.get_node("CaptiveStake").visible, "Bound healer explains imprisonment"):
		return
	_press(KEY_ESCAPE)
	await _steps(3)
	_check(room.refused and not room.tribesman_taken and room.story.rescue.stage == "heard", "Refusal keeps bindings")
	_prompt(hud, not button)
	await _steps(4)
	if hud.dialogue() == null:
		_check(false, "Reopen after refusal")
		return
	_click_button(hud.dialogue().reply_buttons[0])
	await _steps(5)
	box = hud.dialogue()
	if not _check(box != null and box.line_label.text.contains("camp") and not room._interior.get_node("CaptiveStake").visible and not room.tribesman_taken, "Release precedes camp promise"):
		return
	_press(KEY_2)
	await _steps(4)
	_check(room.refused and room.story.rescue.stage == "free" and not room.emerge(chief, pc), "Promise may be deferred without leaving the healer")
	_check(state.save_game(), "Save freed, not recruited")
	if not await _cold_continue("before the promise"):
		return
	room = state.opening_cavern()
	chief = state.get_faction_leader(0)
	pc = state.player_controller
	hud = state.hud_controller
	_check(room.refused and not room._interior.get_node("CaptiveStake").visible and not room.story.filming, "Refusal, release and completed scene persist")
	var actor: Node3D = room._captive
	var id: int = actor.unit_id
	var units: int = state.units_container.get_child_count()
	_prompt(hud, button)
	await _steps(4)
	if not _check(hud.dialogue() != null and hud.dialogue().line_label.text.contains("camp") and not hud.dialogue().reply_buttons[0].disabled and room._food_held() == 0, "Zero food and no bundle permit acceptance"):
		return
	if button:
		_click_button(hud.dialogue().reply_buttons[0])
	else:
		_press(KEY_1)
	await _steps(6)
	if not _check(room.follower_unit() == actor and actor.unit_name == "Barrius of Ugh" and actor.get_meta("party_id", "") == "barrius_of_ugh", "Same actor joins by stable identity"):
		return
	_check(not room.hire_captive() and not room.open_captive_dialogue(chief) and not room.loot_taken and room._food_held() == 0 and PerkSystem.get_xp(state.factions[0]) == xp, "No repeated hire, XP, food or bundle change")
	state.rebuild_spatial_systems()
	_check(not state.spatial_index.query_units_in_radius(actor.global_position, 3.0).has(actor), "Rebuild excludes protected healer")
	_check(state.units_container.get_child_count() == units and not actor._index_registered and not state.get_faction_units(0, false).has(actor), "No workforce or squad duplicate")
	chief.combat_wounds["bleeding"] = true
	await _steps(5)
	_check(not chief.combat_wounds.has("bleeding"), "Nearby Barrius treats bleeding")
	state.order_for_slot(1, GameData.SquadOrder.HOLD)
	await _steps(5)
	_check(hud._order_strip_btn.text.contains("Party (2)") and hud._order_strip_btn.tooltip_text.contains("Barrius of Ugh"), "Two companions on order strip")
	var post := actor.global_position
	room._teleport(chief, Layout.ORIGIN + Layout.PEN + Vector3.UP * 0.05, pc)
	chief.combat_wounds["bleeding"] = true
	await _steps(10)
	_check(room.story.holding and actor.global_position.distance_to(post) < 0.1 and chief.combat_wounds.has("bleeding"), "Hold and care radius")
	_check(state.save_game() and _saved_block().captive_unit_id == id, "Hold saved")
	if not await _cold_continue("with the healer"):
		return
	room = state.opening_cavern()
	chief = state.get_faction_leader(0)
	pc = state.player_controller
	hud = state.hud_controller
	actor = room.follower_unit()
	if not _check(actor != null and actor.unit_id == id and actor.global_position.distance_to(post) < 0.2 and room.story.holding and not is_instance_valid(room._captive), "One persistent held healer"):
		return
	state.order_for_slot(1, GameData.SquadOrder.FOLLOW)
	await _steps(120)
	_check(actor.global_position.distance_to(chief.global_position) < 3.1 and not chief.combat_wounds.has("bleeding"), "Regroup and heal")
	actor.get_parent().remove_child(actor)
	actor.queue_free()
	await _steps(8)
	actor = room.follower_unit()
	_check(is_instance_valid(actor) and actor.unit_id == id and room.tribesman_taken, "Missing actor recovers with the same identity")
	room.return_to_checkpoint()
	await _steps(190)
	_check(room.story.recovery <= 0 and room.follower_unit() == actor and _boss_nodes() == 0, "Both recover without boss replay")
	room._teleport(chief, Layout.ORIGIN + Layout.EXIT, pc, 0)
	await _steps(6)
	_prompt(hud, button)
	await _steps(8)
	if not _check(room.left_cave and not room.active and room.story.companion.global_position.distance_to(chief.global_position) < 6 and actor.global_position.distance_to(chief.global_position) < 6, "Both followers cross the exit"):
		return
	if hud.dialogue() != null:
		_press(KEY_ENTER)
		await _steps(6)
	_press(KEY_F9)
	await _steps(6)
	_check(_saved_block().left_cave, "F9 after exit")
	_press(KEY_F10)
	await _steps(20)
	_check(state.opening_cavern().follower_unit().unit_id == id, "F10 restores party")
	for unit in state.get_faction_units(0):
		if not is_instance_valid(unit) or not unit.is_inside_tree() or unit.unit_id == id:
			_check(false, "Stale or duplicated party actor in restored world")
			return
	if await _cold_continue("outside"):
		room = state.opening_cavern()
		actor = room.follower_unit()
		_check(room.left_cave and actor != null and actor.unit_id == id and not room.is_cave_position(actor.global_position) and not room.hire_captive() and not room.story.filming, "Cold Continue outside with no replay or duplicate")
		_check(PerkSystem.get_xp(state.factions[0]) == xp and not state.is_paused, "XP and controls preserved")
