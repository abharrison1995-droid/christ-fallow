extends "res://scripts/tools/verify_opening_story.gd"

func _check_form(actor: Node, ascended: bool) -> void:
	var name := "AshHorn_Ascendant" if ascended else "AshHorn_Tribal_Demon"
	var path := "res://assets/models/demons/review30/" + name + ".scn"
	if "--legacy-ash-art" in OS.get_cmdline_user_args():
		path = "res://assets/models/cave/ash_horn/" + name + ".glb"
	var body: Node = actor.get_node("AshHornBody")
	_check(body.model.scene_file_path == path and body.skin.is_visible_in_tree(), "Live form " + path)
	_check(body.rig.get_bone_count() == (34 if ascended else 17), "Live form retains gameplay rig")
	for clip in (["Idle_Breathe","Ascendant_Roar","Flight_Flap"] if ascended else ["Idle_Breathe","Roar"]):
		_check(body.player.has_animation(clip), "Live form retains " + clip)
	print("ASH_FORM ",body.model.scene_file_path," ",FileAccess.get_sha256(path))


func _story() -> void:
	var invalid := CampaignSave._unpack_opening_cavern({"state": "pending", "active": true,
		"shrine_awake": true, "story_beat": "joined", "den_intro": "yes", "vow_at": [1, 2, INF]})
	_check(not invalid.has("den_intro") and not invalid.has("vow_at"), "Malformed optional den keys ignored")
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
	var alternate := "--normal-roster" in OS.get_cmdline_user_args()
	if alternate:
		preferences.set_value("reduced_motion", true)
		_press(KEY_Z)
		await _steps(10)
		_check(pc.is_first_person, "First person before scene")
	var physical: Node3D = chief._physical_body
	var tap: SkeletonModifier3D = physical.tap if is_instance_valid(physical) else null
	var writes_pose := is_instance_valid(tap) and tap.active
	var original := root.get_camera_3d()
	var hp: float = chief.hp
	_press(preferences.get_keybind("interact"))
	await _steps(6)
	var boss: CharacterBody3D = room._boss
	if is_instance_valid(boss):
		_check_form(boss, false)
		_check(not boss._skinned_trial.normal_pilot, "Ash Horn keeps the original hidden contact rig")
	if not _check(is_instance_valid(boss) and boss.hp == 180 and room._gate.visible,"Masked 180 and closed gate"):
		return
	if not _check(room.story.filming and paused and state.is_paused, "Den camera locked"):
		return
	_press(preferences.get_keybind("pause"))
	_check(room.story.calm == alternate, "Motion preference respected")
	var t: float = room.story.den_scene.elapsed
	await _steps(12)
	_check(room.story.den_scene.elapsed == t, "Pause holds the cinematic")
	_check(_press_button(room.story.layer, "Resume"), "Resume button")
	await _steps(162)
	_check(room.story.caption.text == "why we’re yet to take the vow?" and chief.hp == hp, "Exact question, no locked damage")
	_check(state.save_game() and _saved_block().get("den_intro") == true, "Pending introduction saved")
	await _steps(150)
	_check(not writes_pose or not tap.active, "Frozen combat pose cannot override the turn")
	var toward := chief.global_position.direction_to(room.story.companion.global_position)
	_check(-chief._skinned_trial.global_basis.z.normalized().dot(toward) > 0.95 and room.story.companion.global_basis.z.normalized().dot(toward) > 0.95, "Both turn toward each other")
	await _steps(90)
	_check(room.story.caption.text == "fool" and sound.get_active_music_state() == "BOSS", "Rebuke and approved boss music")
	await _steps(115)
	_check(not paused and not state.is_paused and root.get_camera_3d() == original and hud.visible, "Camera, HUD and control restored")
	_check(not writes_pose or tap.active, "Combat pose restored")
	_check(not alternate or (pc.is_first_person and chief.is_first_person_hidden()), "View preference restored")
	_check(Boss.BossMechanics.active_tell(boss) == "Shockwave", "Live HUD keeps the tell")
	_check(Boss.phase(boss) == "VOW" and Boss.state_of(boss).timer > 1.6 and chief.hp == hp, "Full live warning")
	await _steps(125)
	_check(chief.hp < hp and room.story.recovery > 0.0, "Stationary target hit and guide protected")
	if not await _cold_continue("during introduction"):
		return
	room = state.opening_cavern()
	chief = state.get_faction_leader(0)
	boss = room._boss
	pc = state.player_controller
	_check(paused and room.story.filming, "Pending introduction restored")
	if alternate:
		_check(_press_button(room.story.layer, "Skip scene"), "Skip button")
	else:
		_press(KEY_ESCAPE)
	await _steps(5)
	_check(not paused and Boss.phase(boss) == "VOW", "Skip still grants live warning")
	_check(state.save_game() and _saved_block().has("vow_at"), "Warning saved")
	if not await _cold_continue("during warning"):
		return
	room = state.opening_cavern()
	chief = state.get_faction_leader(0)
	boss = room._boss
	pc = state.player_controller
	_check(not paused and Boss.phase(boss) == "VOW", "Warning restored without replay")
	hp = chief.hp
	_key(KEY_W, true)
	await _steps(110)
	_key(KEY_W, false)
	await _steps(44)
	_check(Boss.phase(boss) != "VOW" and chief.hp == hp, "Walking clears marked ground")
	Boss.BossMechanics.apply_hit(boss, chief, 500.0, Boss.BossMechanics.IMPACT_WEAPON, Vector3.LEFT)
	boss = room._boss
	_check(chief.hp == chief.max_hp and boss.hp == 180 and _boss_nodes() == 1 and not paused, "Masked retry")
	Boss.engage(room, boss)
	# Drive the lethal hit through the unit here. Physical strokes are covered
	# separately in the rendered run and the opening cavern combat suite.
	boss.take_damage(500.0, chief, 0)
	await _steps(18)
	if not _check(paused and Boss.phase(boss) == "RISING" and room._gate.visible and PerkSystem.get_level(state.factions[0]) == 1, "Lethal hit breaks mask into cutscene without reward"):
		return
	boss.take_damage(500.0, chief, 0)
	_check(not room.boss_defeated and state.save_game() and _saved_block().rise_remaining > 0, "Transformation saved, second hit ignored")
	if not await _cold_continue("during transformation"):
		return
	room = state.opening_cavern()
	chief = state.get_faction_leader(0)
	boss = room._boss
	_check(paused and Boss.phase(boss) == "RISING", "Restored mid-transformation")
	if alternate:
		_press(KEY_ESCAPE)
	await _steps(155)
	_check_form(boss, true)
	_check(room.ascended and not paused and chief.visible and room.story.companion.visible and boss.hp == 210 and _boss_nodes() == 1 and room._gate.visible, "Ascendant 210, gate closed")
	Boss.BossMechanics.apply_hit(boss, chief, 500.0, Boss.BossMechanics.IMPACT_WEAPON, Vector3.LEFT)
	boss = room._boss
	_check(room.ascended and boss.hp == 210 and _boss_nodes() == 1, "Ascendant retry keeps form")
	_check_form(boss, true)
	boss.take_damage(500.0,chief,0)
	_check(room.boss_defeated and not room._gate.visible and room._loot.visible and PerkSystem.get_level(state.factions[0]) == 2,"One final gate and level")
	var xp: float = PerkSystem.get_xp(state.factions[0])
	room.on_boss_downed(boss)
	_check(PerkSystem.get_xp(state.factions[0]) == xp, "No repeat XP")
	await _steps(80)
	_check(not is_instance_valid(room._stones) and room._take_loot(chief) and not room._take_loot(chief), "Boulders cleared and one bundle")
	_check(state.save_game(), "Victory saved")
	if await _cold_continue("after victory"):
		room = state.opening_cavern()
		_check(room.boss_defeated and room.loot_taken and not room._gate.visible and not is_instance_valid(room._stones) and _boss_nodes() == 0 and PerkSystem.get_xp(state.factions[0]) == xp, "Cleared route and rewards persist")
