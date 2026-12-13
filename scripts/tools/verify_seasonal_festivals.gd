extends SceneTree
## Forward+ Track D regression. Exercises the live campaign, profile controls, E and HUD entry points.

const Data = preload("res://scripts/core/game_data.gd")
const Festivals = preload("res://scripts/core/festival_system.gd")
const Dressing = preload("res://scripts/systems/festival_dressing.gd")
const Save = preload("res://scripts/core/campaign_save.gd")
const Calendar = preload("res://scripts/core/daily_cycle.gd")
const Generations = preload("res://scripts/core/generations_system.gd")

var Work
var _state: Node
var _hud: Control
var _preferences: Node
var _main: Node
var _checks := 0
var _failures := 0
var _home: Vector3


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, detail: String) -> bool:
	_checks += 1
	print("%s %s" % ["PASS" if condition else "FAIL", detail])
	if not condition:
		_failures += 1
	return condition


func _frames(count: int) -> void:
	for i in range(count):
		await process_frame


func _press(key: int) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)


func _place(unit: Node3D, at: Vector3) -> void:
	unit.global_position = _state.ground_for_overhaul(at)
	_state.spatial_index.update_unit(unit)


func _member(uid: int) -> Node3D:
	for unit: Node3D in _state.get_faction_units(0, true):
		if unit.unit_id == uid:
			return unit
	return null


func _matches_text(parent: Node, snippet: String) -> bool:
	for label: Label in parent.find_children("*", "Label", true, false):
		if snippet in label.text:
			return true
	return false


func _button(parent: Node, tag: String) -> Button:
	for button: Button in parent.find_children("*", "Button", true, false):
		if button.get_meta("drawer_focus", "") == tag:
			return button
	return null


func _recorded(kind: String, phrase: String) -> bool:
	for entry: Dictionary in _state.world_history.entries:
		if entry["kind"] == kind and phrase in str(entry["summary"]):
			return true
	return false


func _wake_on(day: int) -> bool:
	_state.day_count = day - 1
	_state.time_of_day = 21.0
	return _state.sleep_until_dawn().get("ok") == true


func _run() -> void:
	_state = root.get_node("GameState")
	Work = load("res://scripts/entities/unit_ai_routines.gd")
	_preferences = root.get_node("Preferences")
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if not _check(not scratch.is_empty() and OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/")
			and DisplayServer.get_name() != "headless" and RenderingServer.get_rendering_device() != null,
			"Isolated Forward+ campaign"):
		quit(1)
		return
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(2)
	if not _check(_state.start_new_campaign("Enoch", "Awakening Valley", GameData.Lineage.CRAG_BORN, "crown_ridges", false, 17394), "Crown Ridges campaign starts"):
		quit(1)
		return
	_state.skip_awakening_guide()
	_hud = _state.hud_controller
	_preferences.set_value("auto_daily_report", true)
	_home = _state.valley_layout.camp_position(0)
	_state.factions[0]["is_founded"] = true
	_state.factions[0]["camp_position"] = _home
	_state.add_resource(0, "food", 300.0)
	var colony: Node = _state.faction_controllers[0]
	var fire: Node3D = colony.spawn_building("CAMPFIRE", _home, 0.0, true)
	var worker: Node3D = colony.spawn_colonist(_home + Vector3(2, 0, 2), GameData.Lineage.CRAG_BORN, GameData.Gender.FEMALE, GameData.Role.FARMER)
	var elder: Node3D = colony.spawn_colonist(_home - Vector3(2, 0, 2), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.FORAGER, false, false, false, "Orin")
	var guard: Node3D = colony.spawn_colonist(_home + Vector3(0, 0, 5), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	elder.age_years = 50
	elder.life_stage = Generations.LifeStage.ELDER
	worker.age_years = 52
	worker.life_stage = Generations.LifeStage.ELDER
	var elder_id: int = elder.unit_id
	var worker_id: int = worker.unit_id
	_check(not _state.can_consecrate_shaman(elder) and "Sacred Totem" in _state.consecration_reason(elder), "An unprepared tribe cannot consecrate an Elder")
	_check(not _state.can_consecrate_shaman(guard), "Adults cannot be consecrated")
	_check([Festivals.festival_for(4), Festivals.festival_for(12), Festivals.festival_for(16)] == ["bones", "harvest", "winter"]
		and Festivals.festival_for(8).is_empty() and Festivals.festival_for(20) == "bones"
		and Festivals.festival_for(28) == "harvest" and Festivals.festival_for(32) == "winter", "Three annual dates recur on a 16-day calendar")

	# Cross midnight and dawn with the natural clock, then use physical interaction.
	_state.day_count = 3
	_state.time_of_day = 23.99995
	await _frames(4)
	_check(_state.day_count == 4 and not _state.is_festival_day(), "Midnight closes accounting before spring celebrations")
	var revision: int = _state.valley_nav.revision
	_state.time_of_day = 5.99995
	await _frames(4)
	_check(_state.festival_name() == "Gathering of the Bones" and _state.day_count == 4, "Gathering of the Bones starts at Spring Day 4 dawn")
	_verify_props("bones", revision)
	_check(_matches_text(_hud._overlays._daily_report_box, "Consecrate an Elder Shaman"), "Morning Report includes the early-game hosting hint")
	_check(_hud._overlays._daily_report_panel.visible and "Spring Day 4" in _hud._weather_pill_btn.text, "Natural dawn opens the festive Morning Report and updates the HUD")
	_hud._overlays.close_daily_report()
	await _frames(8)
	_check(worker._festival_attending and worker._work_activity == Work.WorkActivity.IDLE, "Farmers suspend the work shift")
	_check(guard._festival_attending, "Guard Base warriors join festival leisure")
	var leader: Node3D = _state.get_faction_leader(0)
	_place(leader, fire.global_position + Vector3(2, 0, 1))
	var leader_transform := leader.global_transform
	var gameplay_camera := root.get_camera_3d()
	_press(_preferences.get_keybind("interact"))
	await _frames(3)
	var ceremony: Node = _state.festival_cutscene
	if _check(is_instance_valid(ceremony), "Interact at the hearth starts the fallback ceremony"):
		_check(ceremony._host == leader and root.get_camera_3d() != gameplay_camera, "The Chieftain hosts without an Elder Shaman")
		_check(paused and _state.is_paused and _hud.blocks_world_input(), "The cinematic pauses hazards and captures world input")
		var caption_layer := ceremony.find_children("*", "CanvasLayer", false, false)
		_check(not caption_layer.is_empty() and (caption_layer[0].get_child(0) as Control).theme != null, "Cutscene caption bar inherits the Bone Ledger theme")
		var hour: float = _state.time_of_day
		await _frames(180)
		_check(ceremony._last_beat == 1 and leader._skinned_trial.last_living_pose == "RITUAL_CHANT"
			and leader._skinned_trial._current_clip == &"village/shaman_chant", "The cinematic reaches the authored ritual chant on the shared rig")
		_check(is_equal_approx(_state.time_of_day, hour), "The world clock remains frozen throughout the rite")
		await _frames(160)
		_check(ceremony._last_beat == 2 and ceremony.get_node_or_null("FestivalEmbers") is GPUParticles3D,
			"The ceremony reaches its ancestor-ember climax")
		await _frames(235)
	_check(not paused and not _state.is_paused and not _hud.blocks_world_input() and root.get_camera_3d() == gameplay_camera
		and leader.global_position.distance_to(leader_transform.origin) < 0.45, "Playback restores the camera, world input and host position")
	_check(_recorded("festival", "Chieftain Enoch led the Gathering of the Bones")
		and _state.festival_buff("bones", 0.2, 0.35) == 0.2, "Fallback ceremony grants standard Ancestor Favor and records its host")
	_check(not _hud._festival_ceremony_btn.visible and not _hud.begin_festival_ceremony(), "Each ceremony awards its boon once")
	var dressing: Node3D = _state.festival_dressing
	_state.time_of_day = 23.99995
	await _frames(4)
	_check(_state.day_count == 5 and _state.festival_dressing == dressing, "Props and leisure remain through the festival night")
	revision = _state.valley_nav.revision
	_state.time_of_day = 5.99995
	await _frames(10)
	_check(not _state.is_festival_day() and not is_instance_valid(_state.festival_dressing) and not is_instance_valid(dressing), "Next dawn removes festival dressing")
	_check(not worker._festival_attending, "Next dawn restores worker schedules")
	_check(_state.valley_nav.revision == revision, "Teardown does not change navigation")

	# Consecration is available in both profiles and applies the Elder-only regalia and aura.
	var totem: Node3D = colony.spawn_building("SACRED_TOTEM", _home + Vector3(9, 0, 0), 0.0, true)
	_hud.inspect_unit(elder)
	var inspector: Control = _hud._inspector_panel
	var consecrate: Button = inspector._insp_consecrate_btn
	if Data.FAITH_ENABLED:
		_check(consecrate.visible and consecrate.disabled and "Level 7" in consecrate.tooltip_text and "60 Faith" in consecrate.tooltip_text,
			"Inspector explains late-game level and Faith requirements")
	else:
		_check(consecrate.visible and consecrate.disabled and "Level 7" in consecrate.tooltip_text and not ("Faith" in consecrate.tooltip_text),
			"Inspector explains the late-game level requirement, with no Faith while it is deferred")
	_state.factions[0]["level"] = Festivals.CONSECRATION_LEVEL
	_state.add_resource(0, "faith", Festivals.CONSECRATION_FAITH)
	_hud._open_colony_section("Households")
	var drawer: Control = _hud._drawer_views["COLONY"]
	var member := _button(drawer, "profile_member:%d" % elder_id)
	if _check(member != null, "Households exposes the Elder profile"):
		member.pressed.emit()
		var action := _button(drawer, "consecrate_shaman")
		if _check(action != null and not action.disabled and _state.can_consecrate_shaman(elder), "Households offers eligible Elder consecration"):
			action.pressed.emit()
	_check(elder.is_shaman and elder.role == GameData.Role.SHAMAN and _recorded("consecration", "Orin")
		and "consecrated" in str(_state.daily_report.serialize()["events"]), "Households promotes the Elder and logs both ledgers")
	_hud.close_drawer()
	_hud.inspect_unit(worker)
	_check(consecrate.disabled and "already has" in consecrate.tooltip_text and not _state.consecrate_shaman(worker), "A second living Elder cannot take the office")
	_hud.inspect_unit(elder)
	_state.assign_player_role(elder, GameData.Role.FORAGER)
	inspector.update_live_values()
	_check(not elder.is_shaman and not consecrate.disabled, "Role reassignment releases the office")
	consecrate.pressed.emit()
	_check(elder.is_shaman and "Consecrated Shaman" in inspector._insp_stats_lbl.text, "Unit Inspector can bestow the same office")
	inspector.close()
	if elder._skinned_trial != null:
		var staff: Node = elder._skinned_trial._skeleton.get_node_or_null("Weapon")
		_check(staff != null and staff.get_child(0).scene_file_path == GameData.CONSECRATED_STAFF_SCENE
			and elder._skinned_trial._skeleton.get_bone_count() == 17, "The antler staff mounts on the 17-bone rig")
	else:
		_check(false, "The antler staff mounts on the 17-bone rig")

	_place(elder, totem.global_position + Vector3(3.2, 0, 0))
	_place(guard, elder.global_position + Vector3(0, 0, 2.0))
	guard.hp -= 12.0
	guard.energy = 30.0
	guard.morale = 50.0
	var before_hp: float = guard.hp
	var faith := _faith()
	_state._shaman_blessing_remaining = 0.0
	await _frames(3)
	if Data.FAITH_ENABLED:
		_check(_faith() >= faith + 0.79 and guard.hp >= before_hp + 1.99 and guard.morale > 51.0 and guard.energy > 33.0,
			"The hearth blessing grants Faith, morale, healing and recovery to nearby allies")
	else:
		_check(is_equal_approx(_faith(), faith) and guard.hp >= before_hp + 1.99 and guard.morale > 51.0 and guard.energy > 33.0,
			"The hearth blessing grants morale, healing and recovery to nearby allies, and no Faith while it is deferred")

	# Harvest: verify a saved holiday before and after a reduced-motion ceremony.
	_preferences.set_value("auto_daily_report", false)
	_check(_wake_on(12) and _state.festival_name() == "Harvest Festival", "Sleeping to Autumn Day 4 starts Harvest Festival")
	_verify_props("harvest", _state.valley_nav.revision)
	_state.combat_command_system.issue_order(GameData.SquadOrder.GUARD_BASE, _home)
	var raider: Node3D = _state.faction_controllers[5].spawn_colonist(_home + Vector3(0, 0, 17),
		GameData.Lineage.CAVEMAN, GameData.Gender.MALE, GameData.Role.WARRIOR, false, false, true)
	raider.set_physics_process(false)
	await _frames(24)
	_check(_state.festival_threat == raider and guard._work_activity == Work.WorkActivity.THREAT and guard.relax_activity.is_empty(),
		"An invading raider interrupts Guard Base leisure immediately")
	_check("Defend" in _state.festival_ceremony_reason(), "A ceremony waits until the settlement is safe")
	raider.get_parent().remove_child(raider)
	raider.queue_free()
	await _frames(20)
	_check(not is_instance_valid(_state.festival_threat) and guard._work_activity == Work.WorkActivity.IDLE and guard._festival_attending,
		"Defenders return to leisure when the raid leaves")
	var midpoint := "user://track-d-midpoint.json"
	var old_dressing: Node3D = _state.festival_dressing
	if not _check(_state.save_game(midpoint) and _state.load_game(midpoint), "Save v5 reloads a pending festival"):
		quit(1)
		return
	_hud = _state.hud_controller
	await _frames(25)
	elder = _member(elder_id)
	worker = _member(worker_id)
	_check(_state.festival_dressing != old_dressing and _state.is_festival_day() and worker._festival_attending
		and _state.festival_state["ceremony_completed"] == false and elder.is_shaman, "Reload rebuilds props and leisure and keeps the festival pending")
	_preferences.set_value("reduced_motion", true)
	worker.energy = 14.0
	_state.is_exhausted = true
	_state.hours_awake = 21.0
	var normal_food_cost: float = _state.get_daily_food_cost(0)
	faith = _faith()
	gameplay_camera = root.get_camera_3d()
	_check(_hud._festival_ceremony_btn.visible and not _hud._festival_ceremony_btn.disabled, "HUD exposes Begin Ceremony when the camp is safe")
	_hud._festival_ceremony_btn.pressed.emit()
	ceremony = _state.festival_cutscene
	if _check(is_instance_valid(ceremony) and ceremony._host == elder and ceremony._reduced_motion, "HUD starts an Elder Shaman ceremony with reduced motion"):
		var fixed_position: Vector3 = root.get_camera_3d().global_position
		await _frames(25)
		_check(root.get_camera_3d().global_position.is_equal_approx(fixed_position), "Reduced motion holds a stationary camera between cuts")
		_press(KEY_ESCAPE)
		await _frames(3)
	_check(not paused and root.get_camera_3d() == gameplay_camera and not _hud.blocks_world_input(), "Esc skips and restores camera and input")
	_check(_recorded("festival", "Shaman Orin led the Harvest Festival")
		and (_faith() >= faith + 7.49 if Data.FAITH_ENABLED else is_equal_approx(_faith(), faith))
		and _state.festival_buff("harvest", 0.20, 0.30) == 0.30 and _state.get_daily_food_cost(0) < normal_food_cost
		and worker.energy >= 99.0 and not _state.is_exhausted, "Shaman-Blessed feast restores exhaustion and grants upkeep benefits (and stronger Faith when Faith is on)")
	var completed := "user://track-d-completed.json"
	_check(_state.save_game(completed) and _state.load_game(completed) and _state.festival_state["ceremony_completed"] == true
		and _state.festival_buff("harvest", 0.20, 0.30) == 0.30 and not _hud._festival_ceremony_btn.visible,
		"Completed festival and its boon survive v5 reload without offering repeat rewards")
	_verify_old_and_invalid_saves(midpoint)

	_state.end_campaign()
	root.remove_child(_main)
	_main.queue_free()
	await _frames(2)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_hud = _state.hud_controller
	_check(_state.load_game(completed) and _state.is_festival_day() and _state.festival_state["ceremony_completed"] == true
		and is_instance_valid(_state.festival_dressing) and not _hud._festival_ceremony_btn.visible,
		"Cold load restores the completed holiday, dressing, and HUD together")

	_check(_wake_on(16) and _state.festival_name() == "Winter Mass", "Winter Mass begins on Winter Day 4")
	_verify_props("winter", _state.valley_nav.revision)
	_hud._festival_ceremony_btn.pressed.emit()
	_press(KEY_SPACE)
	await _frames(4)
	var hours_before: float = _state.hours_awake
	Calendar.advance_awake_clock(_state, 1.0)
	_check(_recorded("festival", "led the Winter Mass") and _state.festival_buff("winter", 0.20, 0.30) > 0.0
		and _state.hours_awake < hours_before + 0.95, "Space completes the winter rite and Solstice Warmth slows fatigue")
	_check(_wake_on(17) and not _state.is_festival_day() and _state.festival_buff("winter", 0.20, 0.30) > 0.0,
		"Solstice Warmth persists through the year boundary")
	_check(_wake_on(22) and _state.festival_state["active_buffs"].is_empty(), "Multi-day boons expire at dawn")
	_check(_wake_on(28) and _state.festival_name() == "Harvest Festival" and _state.festival_state["ceremony_completed"] == false,
		"An anniversary offers a fresh ceremony")
	_hud._festival_ceremony_btn.pressed.emit()
	_check(paused, "Teardown test begins with a running cutscene")
	_state.end_campaign()
	_check(not paused and _state.festival_dressing == null and _state.festival_cutscene == null, "Campaign teardown cancels the camera and clears dressing")
	if _failures == 0:
		print("SEASONAL FESTIVALS VERIFICATION PASSED (%d checks)" % _checks)
	quit(0 if _failures == 0 else 1)


func _faith() -> float:
	return float(_state.factions[0]["resources"]["faith"])


func _verify_props(id: String, revision: int) -> void:
	var dressing: Node3D = _state.festival_dressing
	if not _check(is_instance_valid(dressing) and dressing.get_meta("festival_id") == id and dressing.get_child_count() > 2,
			"Festival %s places its ring of props" % id):
		return
	_check(not dressing.find_children("*", "MeshInstance3D", true, false).is_empty()
		and dressing.find_children("*", "CollisionObject3D", true, false).is_empty()
		and _state.valley_nav.revision == revision, "Imported festival pieces draw without collision or navigation changes")
	for child: Node3D in dressing.get_children():
		_check(Dressing.open_point(_state, child.global_position), "%s stays on unobstructed ground" % child.name)
		if child.name.begins_with("HearthBrazier") or child.name.begins_with("IncenseBowl") or child.name.begins_with("VigilCandles"):
			_check(not child.find_children("*", "GPUParticles3D", false, false).is_empty(), "%s emits festival embers" % child.name)


func _verify_old_and_invalid_saves(midpoint: String) -> void:
	var legacy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(midpoint))
	var invalid := legacy.duplicate(true)
	invalid["festival_state"]["active_festival_id"] = "winter"
	_check(Save.unpack(invalid).is_empty(), "Save validation rejects a festival on the wrong date")
	invalid = legacy.duplicate(true)
	invalid["festival_state"]["ceremony_completed"] = true
	_check(Save.unpack(invalid).is_empty(), "Save validation rejects completion without a recorded ceremony")
	invalid = legacy.duplicate(true)
	invalid["festival_state"]["active_buffs"]["bones"] = {"until_day": 900, "blessed": true}
	_check(Save.unpack(invalid).is_empty(), "Save validation rejects unsupported boon durations")
	invalid = legacy.duplicate(true)
	for record: Dictionary in invalid["units"]:
		if record.get("is_shaman") == true:
			record["role"] = GameData.Role.FORAGER
	_check(Save.unpack(invalid).is_empty(), "Save validation rejects an Elder office with a mismatched role")
	legacy.erase("festival_state")
	for record: Dictionary in legacy["units"]:
		record.erase("is_shaman")
	var path := "user://track-d-legacy.json"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	_check(_state.load_game(path) and Festivals.consecrated_shaman(_state) == null and _state.festival_name() == "Harvest Festival"
		and _state.festival_state["active_buffs"].is_empty(), "Old v5 defaults to no Elder office or rewards while deriving the current date")
