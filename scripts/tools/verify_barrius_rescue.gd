extends "res://scripts/tools/verify_opening_story.gd"

func _story() -> void:
	var old := CampaignSave._unpack_opening_cavern({"state": "pending", "active": true, "tribesman_taken": true, "boss_defeated": true})
	_check(not old.has("pen_stage") and old.captive_unit_id == 0, "Legacy missing ID keeps original fallback")
	for bad in [false, 1, "unknown", "party"]:
		var invalid := CampaignSave._unpack_opening_cavern({"state": "pending", "active": true, "story_beat": "joined", "boss_defeated": true, "pen_stage": bad})
		_check(not invalid.has("pen_stage"), "Invalid rescue state cannot create a party member")
	for i in 2:
		_skip_story_scene()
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
	if transition_review:
		await _pause_story_sample(room.story, "Den intro")
		_click_button(room.story.film_next_button)
		await _steps(3)
		_check(room.story.den_scene.stopped and room.story.caption.text == "why we’re yet to take the vow?", "Next den question with world held")
		_click_button(room.story.film_next_button)
		await _steps(3)
		_check(room.story.den_scene.stopped and room.story.den_scene.revealed and room.story.caption.text == "fool", "Next line retains native reveal and cue")
		_check(room.story.film_next_button.disabled, "Final den cue remains visible")
		if DisplayServer.get_name() != "headless":
			await _dialogue_shot("den-paused-reveal")
		_click_button(room.story.film_pause_button)
		await _steps(3)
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
	if transition_review:
		await _pause_story_sample(room.story, "Rescue listening")
		_click_button(room.story.film_next_button)
		await _steps(3)
		_check(room.story.film_paused and room.story.caption.text == "Kou-ugh\nBy the exit.", "Rescue Next retains exact second line")
		_click_button(room.story.film_pause_button)
		await _steps(3)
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
	if "--named-party-companions-review" in OS.get_cmdline_user_args():
		var party := preload("res://scripts/core/personal_party_review.gd")
		_check(party.members(state).size()==2 and party.assigned(actor) and party.assigned(room.story.companion) and room.story.companion.get("unit_id")>0 and room.story.companion.has_meta("story_party_locked"),"Both named protected native identities are in the party at acceptance")
		_check(not party.send_home(state,actor) and not party.send_home(state,room.story.companion),"Neither named member can be sent home before required story gates")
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
	var p2_profile: Array = [actor.unit_id,actor.base_hp_stat,actor.base_melee_stat,actor.base_ranged_stat,actor.appearance_seed,actor.body_variant,actor.face_preset,actor.skin_tone]
	var p2_guide_id: int = room.guide_unit_id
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
	if "--named-party-companions-review" in OS.get_cmdline_user_args():
		var restored_profile: Array = [actor.unit_id,actor.base_hp_stat,actor.base_melee_stat,actor.base_ranged_stat,actor.appearance_seed,actor.body_variant,actor.face_preset,actor.skin_tone]
		print("P2 protected profile before=",p2_profile," after=",restored_profile," guide=",p2_guide_id,"/",room.guide_unit_id)
		_check(p2_profile[0]==restored_profile[0] and is_equal_approx(p2_profile[1],restored_profile[1]) and is_equal_approx(p2_profile[2],restored_profile[2]) and is_equal_approx(p2_profile[3],restored_profile[3]) and p2_profile.slice(4)==restored_profile.slice(4) and room.guide_unit_id==p2_guide_id,"Protected appearance, stats and both original IDs survive cold save (JSON float tolerance)")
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
	box = hud.dialogue()
	if not _check(room.founding_pending and box != null and state.is_paused and not paused and box.resume.has_focus(), "Barrius owns focus on manual pause"):
		return
	var clock: float = state.time_of_day
	var at := chief.global_position
	_press(preferences.get_keybind("build_drawer"))
	await _steps(20)
	_check(state.time_of_day == clock and chief.global_position == at and not pc.is_build_mode, "World, clock and build input held")
	_check(box.video != null and box.video.loop and box.video.audio_track == -1 and box.still.texture != null, "Muted founding loop and still loaded")
	_check(state.save_game() and _saved_block().get("founding_pending") == true, "Save during the lesson")
	var malformed := _saved_block()
	malformed["founding_pending"] = 1
	_check(not CampaignSave._unpack_opening_cavern(malformed).has("founding_pending"), "Reject non-boolean lesson progress")
	preferences.set_value("reduced_motion", true)
	if not await _cold_continue("during founding lesson"):
		return
	room = state.opening_cavern()
	hud = state.hud_controller
	box = hud.dialogue()
	if not _check(room.founding_pending and box != null and not box.video.visible and box.still.is_visible_in_tree(), "Cold Continue restores reduced-motion still"):
		return
	_click_button(box.toggle)
	await _steps(4)
	_check(box.video.visible and state.is_paused, "Optional playback during pause")
	preferences.set_value("reduced_motion", false)
	if button:
		_click_button(box.resume)
	else:
		_press(KEY_ESCAPE)
	await _steps(6)
	_check(not room.founding_pending and not state.is_paused and hud.dialogue() == null, "Continue or Escape releases focus")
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
		await _verify_founding(button)


func _verify_founding(button: bool) -> void:
	var room: Node = state.opening_cavern()
	var chief: CharacterBody3D = state.get_faction_leader(0)
	var pc: Node = state.player_controller
	var guide := preload("res://scripts/core/awakening_guide.gd")
	_check(not room.founding_pending and state.hud_controller.dialogue() == null, "Dismissal survives warm and cold restore")
	for member in [room.story.companion, room.follower_unit()]:
		_check(not state.assign_player_role(member, GameData.Role.BUILDER_CRAFTER), "Party cannot take worker jobs")
	_check(guide.recruit_count(state) == 0 and guide.recruit_goal(state) == 1, "First settler excludes both party members")
	var stock: Dictionary = state.factions[0].resources
	var wood: float = stock.wood
	var stone: float = stock.stone
	pc.enter_build_mode("CAMPFIRE")
	pc._blueprint_ghost.global_position = state.valley_layout.antler_beacon_positions[0]
	_check(pc.blueprint_placement_message().contains("Beacon"), "Landmark stays accessible")
	pc._try_place_blueprint()
	stock.wood = 0
	_check(pc.blueprint_placement_message().contains("resources"), "Insufficient wood blocks placement")
	pc._try_place_blueprint()
	_check(stock.wood == 0 and stock.stone == stone and not state.factions[0].is_founded and state.shrines.infestation.fronts.is_empty(), "Rejected sites cost nothing and activate nothing")
	stock.wood = wood
	pc.exit_build_mode()
	await _found_campfire(button)
	if not state.factions[0].is_founded:
		return
	_check(stock.wood == wood - 8 and stock.stone == stone - 6, "First fire charges exactly 8 wood and 6 stone")
	var first_person_trial := transition_review and "--o2-first-person-check" in OS.get_cmdline_user_args()
	for frame in 360:
		if room.story.warning_camp != null:
			break
		await process_frame
	if not _check(room.story.warning_camp != null and paused and state.is_paused and not state.hud_controller.visible, "Kou-ugh interrupts once after a valid first fire"):
		return
	if first_person_trial:
		_check(pc.is_first_person and room.story.first_person and not chief.is_first_person_hidden(), "Warning captures real first-person intent while staging visible chief")
	var clock: float = state.time_of_day
	var saved_camera: Camera3D = room.story.original
	var at := chief.global_position
	_key(KEY_W, true)
	await _steps(10)
	_key(KEY_W, false)
	_check(clock == state.time_of_day and chief.global_position == at and room.story.caption.text.contains("Kou-ugh"), "Player, HUD and clock held for warning")
	_check(state.save_game() and _saved_block().first_camp.warning_pending, "Pending warning saved")
	if button:
		_skip_story_scene()
		await _steps(5)
		_check(not paused and not state.is_paused and root.get_camera_3d() == saved_camera, "Escape restores the gameplay camera")
		preferences.set_value("reduced_motion", true)
		if not await _cold_continue("during Kou-ugh warning"):
			return
		room = state.opening_cavern()
		pc = state.player_controller
		stock = state.factions[0].resources
		saved_camera = room.story.original
		if not _check(room.story.warning_camp != null and room.story.calm, "Cold Continue resumes warning with reduced motion"):
			return
	if transition_review:
		var old_pause_key: int = preferences.get_keybind("pause")
		if first_person_trial:
			preferences.set_keybind("pause",KEY_F6)
		await _pause_story_sample(room.story, "Camp warning")
		if first_person_trial:
			_check(room.story.film_pause_button.tooltip_text.contains(preferences.keybind_text("pause")), "Cinematic pause follows remapped key")
			preferences.set_keybind("pause",old_pause_key)
		_click_button(room.story.film_next_button)
		await _steps(3)
		_check(room.story.film_paused and room.story.caption.text == "Six workers. One possessed chieftain.", "Warning Next preserves the authored reveal")
		_click_button(room.story.film_pause_button)
		await _steps(3)
	for frame in 300:
		if room.story.elapsed > 3.1 or not room.story.filming:
			break
		await process_frame
	var life = state.shrines.camp.life
	if not _check(room.story.filming and life.workers.size() == 6 and is_instance_valid(life.chief), "Report reveals six workers and their possessed chief"):
		return
	var shot: Transform3D = room.story.camera.global_transform
	await _steps(24)
	_check(shot.is_equal_approx(room.story.camera.global_transform) == button, "Still or moving cutaway follows reduced motion")
	if button:
		_click_button(_button_in(room.story, "Skip scene"))
		preferences.set_value("reduced_motion", false)
	for frame in 280:
		if not room.story.filming:
			break
		await process_frame
	_check(not paused and not state.is_paused and state.hud_controller.visible and root.get_camera_3d() == saved_camera and not state.shrines.camp.warning_pending, "Report returns camera, controls and HUD")
	if first_person_trial:
		_check(pc.is_first_person and chief.is_first_person_hidden() and root.get_camera_3d() == saved_camera, "Warning restores actual first-person camera and view model")
		if DisplayServer.get_name() != "headless":
			await _dialogue_shot("first-person-warning-return")
	await _steps(4)
	var home: Vector3 = state.factions[0].camp_position
	var xp: float = PerkSystem.get_xp(state.factions[0])
	pc.enter_build_mode("CAMPFIRE")
	pc._blueprint_ghost.global_position = home
	pc._try_place_blueprint()
	pc.exit_build_mode()
	_check(state.get_faction_buildings(0, "CAMPFIRE", false).size() == 1 and stock.wood == wood - 8 and PerkSystem.get_xp(state.factions[0]) == xp, "Repeat placement cannot charge or reward twice")
	if "--named-party-companions-review" in OS.get_cmdline_user_args():
		var party := preload("res://scripts/core/personal_party_review.gd")
		print("P2 before founded save: members=",party.members(state).map(func(u):return [u.unit_name,u.unit_id,u.personal_party_order])," releases=",room.guide_released,"/",room.healer_released)
		_check(room.guide_released and room.healer_released and party.members(state).size()==2,"Both actual named actors switch to ordinary party after warning")
	_check(state.save_game() and not _saved_block().has("founding_pending"), "Save founded settlement")
	if not await _cold_continue("after founding"):
		return
	room = state.opening_cavern()
	chief = state.get_faction_leader(0)
	_check(state.factions[0].camp_position.distance_to(home) < 0.1 and state.get_faction_buildings(0, "CAMPFIRE", true).size() == 1 and state.shrines.infestation.fronts.size() == 2, "Chosen home and both reports persist")
	if "--named-party-companions-review" in OS.get_cmdline_user_args():
		var party := preload("res://scripts/core/personal_party_review.gd")
		print("P2 founded restore members=",party.members(state).map(func(u):return [u.unit_name,u.unit_id,u.personal_party_order]))
		_check(party.members(state).size()==2 and party.assigned(room.story.companion) and party.assigned(room.follower_unit()),"Named members remain in ordinary roster after cold Continue")
	_check(room.state == "completed" and room.follower_unit() != null and room.story.companion != null and not state.is_paused and PerkSystem.get_xp(state.factions[0]) == xp, "Party intact without repeat lesson or XP")
	var worker: Node = state.faction_controllers[0].spawn_colonist(chief.global_position, 0, 0, GameData.Role.FORAGER)
	_check(state.assign_player_role(worker, GameData.Role.BUILDER_CRAFTER) and worker.role == GameData.Role.BUILDER_CRAFTER and guide.recruit_count(state) == 1, "A settlement recruit can take the builder job")
