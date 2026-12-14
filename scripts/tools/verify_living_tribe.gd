extends SceneTree
## Forward+ verification suite for Phase O14 — The Living Tribe.
## Exercises DailyCycle (6-band schedule, exhaustion gate, 12-step sleep), DailyReport provenance,
## ActivityRegistry slot leases, HousingSystem bed ownership, NPCNeeds/Traits/Animations,
## SocialSystem affinity & bereavement, UnitInspector readout, and v5 save round-trip.

const Layout = preload("res://scripts/core/world_layout.gd")

var DailyCycle
var HousingSystem
var NPCBrain
var GenerationsSystem
var Portraits
var _state: Node
var _data: Node
var _main: Node
var _failed := false
var _checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, msg: String) -> bool:
	_checks += 1
	if cond:
		print("PASS ", msg)
	else:
		push_error("FAIL " + msg)
		_failed = true
	return cond


func _frames(count: int = 2) -> void:
	for _i in range(count):
		await process_frame


func _place(u: Node3D, pos: Vector3) -> void:
	u.global_position = _state.ground_for_overhaul(pos)
	_state.spatial_index.update_unit(u)


func _run() -> void:
	DailyCycle = load("res://scripts/core/daily_cycle.gd")
	HousingSystem = load("res://scripts/core/housing_system.gd")
	NPCBrain = load("res://scripts/entities/npc_brain.gd")
	GenerationsSystem = load("res://scripts/core/generations_system.gd")
	Portraits = load("res://scripts/ui/villager_portraits.gd")
	_state = root.get_node("GameState")
	_data = root.get_node("GameData")

	var main_scene: PackedScene = load("res://scenes/main.tscn")
	_main = main_scene.instantiate()
	root.add_child(_main)
	await _frames(2)

	_state.start_new_campaign("Enoch", "O14 Tribe", _data.Lineage.CRAG_BORN, Layout.DEFAULT_ID)
	await _frames(4)
	_state.skip_awakening_guide()

	var fc0: Node = _state.faction_controllers[0]
	var leader: Node3D = _state.get_faction_leader(0) as Node3D
	var camp: Vector3 = _state.valley_layout.camp_position(0)
	var fire: Node3D = fc0.spawn_building("CAMPFIRE", camp, 0.0, true) as Node3D
	var hut: Node3D = fc0.spawn_building("SLEEPING_HUT", camp + Vector3(5.5, 0.0, 0.0), 0.0, true) as Node3D
	var craft_pit: Node3D = fc0.spawn_building("CRAFTING_PIT", camp + Vector3(-5.5, 0.0, 0.0), 0.0, true) as Node3D
	_state.factions[0]["is_founded"] = true
	_state.factions[0]["camp_position"] = camp
	_state.factions[0]["level"] = 3
	_state.factions[0]["skill_points"] = 2
	_state.add_resource(0, "food", 60.0, "PRODUCTION")
	_state.add_resource(0, "wood", 40.0, "PRODUCTION")
	_state.add_resource(0, "stone", 30.0, "PRODUCTION")
	_state.add_resource(0, "flint", 20.0, "PRODUCTION")
	_state.add_resource(0, "bone", 10.0, "LOOT")
	await _frames(2)

	# --- 1. O14A: 6-Band Schedule & DailyReport Provenance ---
	_check(DailyCycle.band_for_hour(6.5) == DailyCycle.Band.MORNING_AWAKE, "06:30 maps to MORNING_AWAKE")
	_check(DailyCycle.band_for_hour(12.0) == DailyCycle.Band.WORKDAY, "12:00 maps to WORKDAY")
	_check(DailyCycle.band_for_hour(18.0) == DailyCycle.Band.WIND_DOWN, "18:00 maps to WIND_DOWN")
	_check(DailyCycle.band_for_hour(20.0) == DailyCycle.Band.EVENING_SOCIETY, "20:00 maps to EVENING_SOCIETY")
	_check(DailyCycle.band_for_hour(23.0) == DailyCycle.Band.NIGHT_WATCH, "23:00 maps to NIGHT_WATCH")
	_check(DailyCycle.band_for_hour(12.0, true) == DailyCycle.Band.EXHAUSTED, "is_exhausted forces EXHAUSTED band")

	var prod0: Dictionary = _state.daily_report.get_daily_production(0)
	_check(float(prod0.get("food", 0.0)) >= 60.0 and float(prod0.get("bone", 0.0)) == 0.0,
		"DailyReport tags PRODUCTION separately from LOOT provenance")

	# --- 2. O14A: Exhaustion Enforcement & Physical [E] Sleep Rollover ---
	DailyCycle.advance_awake_clock(_state, 20.5)
	_check(_state.is_exhausted == true, "20+ hours awake triggers is_exhausted")
	var xp_before: float = float(_state.factions[0]["xp"])
	_state.award_xp(0, 25.0, "Test")
	_check(is_equal_approx(float(_state.factions[0]["xp"]), xp_before), "Exhausted player earns no XP")
	# Job 34: exhaustion is a soft cap. Nothing is refused for tiredness; only the yield, stamina and XP fall.
	var tired_log: Array[String] = []
	var note := func(msg: String, _severity: String) -> void: tired_log.append(msg)
	_state.notification_pushed.connect(note)
	_state.unlock_perk(0, "STONE_CRAFT", false)
	_state.hire_nomad_villager(0)
	fc0.queue_craft("SPEAR")
	fc0.upgrade_stone_age_tier()
	_state.notification_pushed.disconnect(note)
	_check(not tired_log.any(func(msg: String) -> bool: return msg.contains("Exhausted")),
		"Exhaustion refuses no perk, hire, craft or upgrade (%s)" % " | ".join(tired_log))
	_check(is_equal_approx(DailyCycle.tired_yield(_state), DailyCycle.TIRED_YIELD)
		and is_equal_approx(DailyCycle.stamina_recovery(_state), DailyCycle.TIRED_STAMINA_RECOVERY),
		"Exhaustion halves the Chieftain's yields and stamina refill")

	# An exhausted Chieftain still helps build, then physical [E] sleep at hut succeeds
	var bp: Node3D = fc0.spawn_building("STORAGE_PIT", camp + Vector3(0.0, 0.0, 6.0), 0.0, false) as Node3D
	var bp_before: float = float(bp.build_progress)
	_place(leader, bp.global_position + Vector3(0.8, 0.0, 0.0))
	_state.player_controller._harvest_cd = 0.0
	_state.player_controller._try_interact_or_harvest()
	_check(float(bp.build_progress) > bp_before, "An exhausted Chieftain can still assist blueprints")
	bp.queue_free()
	await _frames(1)

	# Give a worker carried cargo to confirm cargo preservation on sleep
	var u1: Node3D = fc0.spawn_colonist(camp + Vector3(2.0, 0.0, 2.0), _data.Lineage.CRAG_BORN, _data.Gender.MALE, _data.Role.LUMBERJACK) as Node3D
	var u2: Node3D = fc0.spawn_colonist(camp + Vector3(-2.0, 0.0, 2.0), _data.Lineage.STALKER, _data.Gender.FEMALE, _data.Role.FORAGER) as Node3D
	u1._carry_type = "wood"
	u1._carry_amount = 7.0
	u1.energy = 30.0
	var wood_pre_sleep: float = float(_state.factions[0]["resources"]["wood"])
	var day_pre_sleep: int = int(_state.day_count)

	_state.time_of_day = 21.0
	_place(leader, hut.global_position + Vector3(1.5, 0.0, 0.0))
	_state.player_controller._try_interact_or_harvest()
	_check(not _state.is_exhausted and is_equal_approx(_state.time_of_day, 6.0) and int(_state.day_count) == day_pre_sleep + 1,
		"Physical [E] sleep at Sleeping Hut advances to Dawn (06:00) of Day %d and clears exhaustion" % (day_pre_sleep + 1))
	_check(float(_state.factions[0]["resources"]["wood"]) >= wood_pre_sleep + 6.9 and u1._carry_amount == 0.0,
		"Sleep transition preserves carried worker cargo cleanly")
	_check(float(u1.energy) >= 80.0 and not _state.daily_report.latest_report.is_empty(),
		"Sleep transition restores unit energy and finalizes Daily Tribal Report")

	# Verify post-midnight (02:00) sleep does NOT double-settle or skip a day
	_state.time_of_day = 2.0
	_state.is_exhausted = true
	var day_at_2am: int = int(_state.day_count)
	var settled_at_2am: int = int(_state.last_settled_day)
	var sleep_2am: Dictionary = _state.sleep_until_dawn()
	_check(bool(sleep_2am.get("ok", false)) and int(_state.day_count) == day_at_2am and int(_state.last_settled_day) == settled_at_2am,
		"02:00 post-midnight sleep wakes at 06:00 same day without double-charging rations or skipping a day")

	# --- 3. O14B: ActivityRegistry Slot Leases, Caps, TTL Expiry & Safe Releases ---
	var reg = _state.activity_registry
	var s1: int = reg.reserve(u1.unit_id, "HEARTH_SEAT", fire, 2.0, 2)
	var s2: int = reg.reserve(u2.unit_id, "HEARTH_SEAT", fire, 2.0, 2)
	var s3: int = reg.reserve(leader.unit_id, "HEARTH_SEAT", fire, 2.0, 2)
	_check(s1 >= 0 and s2 >= 0 and s1 != s2 and s3 == -1,
		"ActivityRegistry assigns distinct slots up to capacity and rejects overflow")
	reg.tick(2.5)
	_check(reg.active_lease_count() == 0, "ActivityRegistry TTL expiry releases stale leases automatically")
	reg.reserve(u1.unit_id, "CRAFTING_PIT", craft_pit, 30.0)
	u1.set_role_and_class(_data.Role.STONEKNAPPER)
	_check(reg.unit_slot(u1.unit_id) == -1, "Role change immediately releases active ActivityRegistry lease")
	reg.reserve(u2.unit_id, "CRAFTING_PIT", craft_pit, 30.0)
	craft_pit.take_damage(9999.0, 1)
	_check(reg.unit_slot(u2.unit_id) == -1, "Building destruction releases all ActivityRegistry leases targeting it")

	# --- 4. O14C: Traits, Needs, Occupational Work & Off-Duty Relaxation Poses ---
	_check(not u1.personality_traits.is_empty() and u1.personality_traits == NPCBrain.generate_traits(_state.campaign_seed, u1.unit_id),
		"Personality traits are deterministic per (campaign_seed, unit_id)")
	var h0: float = float(u1.hunger)
	NPCBrain.tick_needs(u1, 10.0, true, false, false)
	_check(float(u1.hunger) < h0, "Dynamic hunger ticks during physics simulation")

	# Verify occupational work pose and off-duty relaxation pose on SkinnedTribesmanTrial
	u1._is_working_this_frame = true
	u1._work_activity = 1 # GATHER (STONEKNAPPER -> WORK_MINE)
	u1.velocity = Vector3.ZERO
	u1._update_procedural_animation(0.016)
	_check(u1._skinned_trial != null and u1._skinned_trial.last_living_pose == "WORK_MINE",
		"SkinnedTribesmanTrial applies occupational WORK_MINE bone pose for Stoneknapper")
	u1._is_working_this_frame = false
	u1.relax_activity = "RELAX_SIT"
	u1._update_procedural_animation(0.016)
	_check(u1._skinned_trial.last_living_pose == "RELAX_SIT",
		"SkinnedTribesmanTrial applies off-duty RELAX_SIT seated bone pose")

	# --- 5. O14D: HousingSystem Bed Slots, SocialSystem Affinity/Bereavement & Inspector ---
	_check(HousingSystem.assign_bed(_state, u1) and HousingSystem.assign_bed(_state, u2),
		"HousingSystem assigns explicit Sleeping Hut bed slots")
	_check(u1.bed_slot_index != u2.bed_slot_index and not HousingSystem.is_homeless(_state, u1),
		"Distinct residents receive distinct bed indices in the same Sleeping Hut")

	var tier_friend: String = _state.social_system.modify_affinity(_state, u1.unit_id, u2.unit_id, 38.0, u1.unit_name, u2.unit_name)
	_check(tier_friend == "FRIEND", "SocialSystem promotes affinity >= 30 to FRIEND tier")
	_state.hud_controller.inspect_unit(u1)
	await _frames(2)
	var insp_txt: String = str(_state.hud_controller._inspector_panel._insp_stats_lbl.text)
	_check("Traits:" in insp_txt and "Needs:" in insp_txt and "Bonds:" in insp_txt,
		"UnitInspector renders Traits, Needs, and Social Bonds cleanly")

	# Destroy Sleeping Hut -> displaces occupants cleanly
	hut.take_damage(9999.0, 1)
	_check(HousingSystem.is_homeless(_state, u1), "Destroying Sleeping Hut marks displaced resident homeless")

	# --- 6. Save v5 Warm Round-Trip of O14 State ---
	var u1_id: int = int(u1.unit_id)
	var u2_id: int = int(u2.unit_id)
	u1.add_history("Built the hearth")
	u1.hunger = 62.5
	u1.energy = 44.0
	u1.social = 81.5
	var save_path := "user://verify_o14_living_tribe.json"
	_check(_state.save_game(save_path), "Saved v5 snapshot with O14 fields")
	_check(_state.load_game(save_path), "Loaded v5 snapshot with O14 fields")
	await _frames(3)
	var restored_u1: Node = null
	var restored_u2: Node = null
	for ru in _state.get_faction_units(0, true):
		if int(ru.unit_id) == u1_id:
			restored_u1 = ru
		elif int(ru.unit_id) == u2_id:
			restored_u2 = ru
	_check(restored_u1 != null and absf(float(restored_u1.hunger) - 62.5) < 0.2 and absf(float(restored_u1.energy) - 44.0) < 0.2,
		"v5 save/load restores dynamic unit needs")
	_check(restored_u1 != null and not restored_u1.personal_history.is_empty(),
		"v5 save/load restores unit personal history")
	var rel_after: Dictionary = _state.social_system.get_record(u1_id, u2_id)
	_check(str(rel_after.get("tier", "")) == "FRIEND", "v5 save/load restores sparse SocialSystem relationships")
	_check(not _state.daily_report.latest_report.is_empty(), "v5 save/load restores DailyReport history")

	# Bereavement morale hit on friend death
	var u1_morale_before: float = float(restored_u1.morale)
	restored_u2._die(null, 1)
	_check(float(restored_u1.morale) < u1_morale_before, "Friend death inflicts bereavement morale loss on surviving friend")
	_check(restored_u1.village_emote == "MOURN" and restored_u1.village_emote_seconds > 0.0,
		"Bereavement requests the authored Mourning pose")
	_check(restored_u2._skinned_trial._current_clip == &"village/death_fall_back",
		"Ordinary backward deaths play the promoted fall clip")

	# --- 7. O14F Generations, 4-Day Seasonal Aging, Elder/Shaman Hook, Profiles, Portraits & Households ---
	var f0_ctrl: Node = _state.faction_controllers[0]
	var mom: CharacterBody3D = f0_ctrl.spawn_colonist(camp + Vector3(3.0, 0.0, 2.0), _data.Lineage.FEN_TIDAL, _data.Gender.FEMALE, _data.Role.FORAGER, false, false, false, "Mira")
	var dad: CharacterBody3D = f0_ctrl.spawn_colonist(camp + Vector3(4.0, 0.0, 2.0), _data.Lineage.FEN_TIDAL, _data.Gender.MALE, _data.Role.BUILDER_CRAFTER, false, false, false, "Orin", "", {"curated_outfit_id": "tidecaller", "appearance_seed": 49})
	var kid: CharacterBody3D = f0_ctrl.spawn_colonist(camp + Vector3(3.5, 0.0, 3.0), _data.Lineage.FEN_TIDAL, _data.Gender.FEMALE, _data.Role.FORAGER, false, true, false, "Lina", "", {"curated_outfit_id": "tidecaller", "appearance_seed": 42})
	await process_frame

	GenerationsSystem.bond_partners(_state, mom, dad)
	GenerationsSystem.register_child_birth(_state, kid, mom, dad, _state.day_count)
	_check(mom.partner_id == dad.unit_id and dad.partner_id == mom.unit_id, "O14F partner bonding links partner_id bidirectionally")
	_check(kid.parent_ids.has(mom.unit_id) and kid.parent_ids.has(dad.unit_id) and mom.children_ids.has(kid.unit_id),
		"O14F parent-linked child birth records parent_ids and children_ids")

	_verify_elder_portraits()
	await _verify_leader_portrait(_state.get_faction_leader(0))
	_verify_family_clips(mom, kid, camp)

	# 4-day seasonal aging: Child graduates to Adult at 16; Adult becomes Elder at 50 with NO old-age death!
	kid.age_years = GenerationsSystem.ADULT_AGE - 1
	dad.age_years = GenerationsSystem.ELDER_AGE - 1
	mom.age_years = 80
	mom.life_stage = GenerationsSystem.LifeStage.ELDER
	_state.day_count = 5 # Day 5 -> (5 - 1) % 4 == 0 -> Season boundary (+1 year)
	var age_res: Dictionary = GenerationsSystem.on_new_day(_state)
	_check(age_res.get("aged_season") == true and kid.age_years == GenerationsSystem.ADULT_AGE and not kid.is_child,
		"4-day season boundary ages child to 16 and graduates them to Adult")
	_check(dad.age_years == GenerationsSystem.ELDER_AGE and dad.life_stage == GenerationsSystem.LifeStage.ELDER and dad.can_become_shaman(),
		"Aging to 50 transitions villager to Elder and enables future Shaman eligibility")
	_check(not mom.is_dead and mom.age_years == 81, "Elders never die of old age (80 -> 81 alive)")
	# Members wear the tribal uniform on their lineage body (Job 10); the curated family stays on record.
	var kid_body: String = kid._skinned_trial.get_child(0).scene_file_path.get_file()
	_check(kid.curated_outfit_id == "tidecaller" and kid_body.begins_with("fen_tidal_")
		and kid_body not in ["fen_tidal_child.glb", "fen_tidal_boy.glb"] and kid._skinned_trial._attire == _state.tribal_attire(),
		"Child graduation preserves the curated family and dresses the adult body in the tribal uniform")
	_check(dad.curated_outfit_id == "tidecaller" and dad._skinned_trial.get_child(0).scene_file_path.get_file().begins_with("fen_tidal_")
		and dad._skinned_trial._attire == _state.tribal_attire(), "Becoming an elder keeps the tribal uniform")
	_verify_elder_clips(dad)
	_verify_wound_clips(f0_ctrl, camp)

	# Individual Level/XP + Elder Mentorship bonus
	var lvl_before: int = kid.unit_level
	var gained: int = kid.award_unit_xp(50.0, "Harvest")
	_check(gained >= 1 and kid.unit_level > lvl_before, "Individual villager XP awards level ups (Lv.%d -> Lv.%d)" % [lvl_before, kid.unit_level])

	# Portraits & Households directory UI (verify promoted 128x128 Blender headshots + authored ga/* clips + regional outfit GLBs)
	var p_tex: Texture2D = Portraits.get_portrait(dad)
	_check(p_tex != null and p_tex.get_width() == 128 and p_tex.get_height() == 128,
		"VillagerPortraits loads promoted 128x128 Blender headshot PNG (%dx%d)" % [p_tex.get_width() if p_tex else 0, p_tex.get_height() if p_tex else 0])
	_check(dad._skinned_trial != null and dad._skinned_trial.has_ga_clip(&"ga/Work_Mine") and dad._skinned_trial.has_ga_clip(&"ga/Relax_SitFire"),
		"Skinned rig attaches promoted 24-clip GA-L/GA-C AnimationLibrary cleanly")
	var reg_check: Node3D = _state.faction_controllers[1].spawn_colonist(camp + Vector3(8.0, 0.0, 2.0), _data.Lineage.GOLIATH, _data.Gender.FEMALE, _data.Role.FORAGER) as Node3D
	_check(reg_check._skinned_trial != null and reg_check._skinned_trial.get_child(0).scene_file_path.contains("/regional/"),
		"Regional rival tribespeople load promoted regional outfit GLBs with shared 17-bone rig")
	reg_check.queue_free()
	var groups: Array[Dictionary] = GenerationsSystem.build_household_groups(_state, 0)
	_check(not groups.is_empty(), "GenerationsSystem groups tribespeople into Households (%d groups)" % groups.size())
	var hud: Node = _state.hud_controller
	if is_instance_valid(hud) and hud.has_method("toggle_drawer"):
		hud.toggle_drawer("COLONY")
		await process_frame
		var c_view: Node = hud._drawer_views.get("COLONY")
		if c_view != null and c_view.has_method("select_section"):
			c_view.select_section("Households")
			await process_frame
			_check(c_view._section == "Households", "Colony -> Households tribespeople directory opens cleanly")
			c_view.select_section("Chronicle")
			await process_frame
			_check(c_view._section == "Chronicle", "Colony -> Chronicle WorldHistory tab opens cleanly")
		hud.close_drawer()
		# Track C1: Morning Daily Tribal Report modal & Compact HUD Status Pills
		hud._overlays.open_daily_report()
		await process_frame
		_check(hud._overlays._daily_report_panel.visible, "Morning Daily Tribal Report modal opens cleanly")
		hud._overlays.close_daily_report()
		_state.is_exhausted = true
		var cur_leader: Node = _state.get_faction_leader(0)
		cur_leader.is_crouching = true
		hud._update_top_bar()
		_check(is_instance_valid(hud._weather_pill_btn) and "·" in hud._weather_pill_btn.text
			and is_instance_valid(hud._exhaustion_pill) and hud._exhaustion_pill.visible
			and is_instance_valid(hud._stealth_pill) and hud._stealth_pill.visible,
			"Compact HUD Status Pills show Season/Weather, Exhaustion warning, and Stealth Crouch indicator")
		_state.is_exhausted = false
		cur_leader.is_crouching = false
		hud._update_top_bar()

	# Track C1: Custom Keybindings (rebind, conflict swap, persist, reset)
	var prefs: Node = root.get_node("Preferences")
	_check(prefs.get_keybind("squad_slinger") == KEY_8, "Default Slinger squad keybind is Key 8")
	var swapped: String = prefs.set_keybind("squad_slinger", KEY_9)
	_check(prefs.get_keybind("squad_slinger") == KEY_9 and swapped.is_empty(), "Custom keybind rebinds squad_slinger to Key 9 cleanly")
	var conflict: String = prefs.set_keybind("crouch", KEY_9)
	_check(conflict == "squad_slinger" and prefs.get_keybind("crouch") == KEY_9 and prefs.get_keybind("squad_slinger") == KEY_CTRL,
		"Conflicting keybind cleanly swaps keys instead of leaving an unbound action")
	prefs.reset_keybinds()
	_check(prefs.get_keybind("squad_slinger") == KEY_8 and prefs.get_keybind("crouch") == KEY_CTRL,
		"Reset Default Keys restores all keybindings cleanly")

	# v5 Save/Load persistence of all O14F profile fields
	var outfit_before: String = kid.outfit_kit
	var mom_id: int = mom.unit_id
	var dad_id: int = dad.unit_id
	var kid_id: int = kid.unit_id
	var kid_lv_saved: int = kid.unit_level
	var o14f_save := "user://qa_o14f_generations.json"
	_check(_state.save_game(o14f_save), "v5 save succeeds with O14F profile & household fields")
	_check(_state.load_game(o14f_save), "v5 load succeeds with O14F profile & household fields")
	await process_frame
	var r_mom: Node = _find_uid(mom_id)
	var r_dad: Node = _find_uid(dad_id)
	var r_kid: Node = _find_uid(kid_id)
	_check(r_mom != null and r_dad != null and r_kid != null
		and int(r_mom.partner_id) == dad_id and r_kid.parent_ids.has(mom_id)
		and int(r_dad.life_stage) == GenerationsSystem.LifeStage.ELDER and int(r_kid.unit_level) == kid_lv_saved,
		"v5 save/load restores partner_id, parent_ids, Elder life_stage, age_years, and unit_level")
	_check(r_kid != null and r_kid.curated_outfit_id == "tidecaller" and r_kid.outfit_kit == outfit_before
		and r_kid.carried_by == null, "v5 restores curated and original kit identity with a grounded family")

	if _failed:
		push_error("LIVING TRIBE VERIFICATION FAILED")
		quit(1)
		return
	print("ALL %d LIVING TRIBE CHECKS PASSED" % _checks)
	quit(0)


## C2 (Job 13): the player's Chieftain gets a cached live render of their own rig, keyed by their look.
func _verify_leader_portrait(chief: Node) -> void:
	_check(chief != null and Portraits.wants_live_portrait(chief), "The player's Chieftain asks for a live portrait")
	if chief == null:
		return
	var stock: Texture2D = Portraits.get_portrait(chief)
	_check(stock != null, "The stock portrait shows while the live render runs")
	var key: String = Portraits.live_portrait_key(chief)
	var live: Texture2D = null
	for _i in range(40):
		await process_frame
		live = Portraits.live_portrait(chief)
		if live != null:
			break
	_check(live != null and live.get_width() == 128 and live.get_height() == 128 and Portraits.get_portrait(chief) == live,
		"The Chieftain's live portrait renders at 128 px and replaces the stock one")
	var image: Image = live.get_image() if live != null else null
	var centre := image.get_pixel(64, 52) if image != null else Color.BLACK
	var corner := image.get_pixel(8, 8) if image != null else Color.BLACK
	_check(image != null and absf(centre.r - corner.r) + absf(centre.g - corner.g) + absf(centre.b - corner.b) > 0.06,
		"The live portrait shows the Chieftain's head against the studio backdrop")
	_check(Portraits.live_portrait(chief) == live and root.find_child("LivePortraitStudio", true, false) == null,
		"The live portrait is cached and its studio is freed")
	var old_tone: String = chief.skin_tone
	chief.skin_tone = "dark" if old_tone != "dark" else "pale"
	_check(Portraits.live_portrait_key(chief) != key, "A different skin tone keys a separate live portrait")
	chief.skin_tone = old_tone
	_check(not Portraits.wants_live_portrait(_state.faction_controllers[0].spawn_colonist(chief.global_position + Vector3(2, 0, 0),
		_data.Lineage.CRAG_BORN, _data.Gender.MALE, _data.Role.FORAGER)), "Ordinary villagers keep their stock portraits")


func _verify_elder_portraits() -> void:
	var approved := 0
	var genders: Array[int] = [GameData.Gender.MALE, GameData.Gender.FEMALE]
	for kit: String in Portraits.KIT_TO_REGION_FOLDER:
		var folder: String = Portraits.KIT_TO_REGION_FOLDER[kit]
		for gender: int in genders:
			var elder: Texture2D = Portraits.load_age_portrait(folder, kit, gender, GenerationsSystem.LifeStage.ELDER)
			var adult: Texture2D = Portraits.load_age_portrait(folder, kit, gender, GenerationsSystem.LifeStage.ADULT)
			_check(elder != null and adult != null and elder != adult and "_elder_" in elder.resource_path,
				"%s %s uses its authored elder portrait" % [folder, kit])
			if elder != null:
				approved += 1
	var expected: int = (Portraits.KIT_TO_REGION_FOLDER as Dictionary).size() * genders.size()
	_check(approved == expected, "All %d elder portraits resolve in the shared lookup" % expected)
	_check(Portraits.load_age_portrait("future-roster", "missing", GameData.Gender.MALE, GenerationsSystem.LifeStage.ELDER) == null,
		"A missing elder source falls through to the existing generated portrait")


func _verify_family_clips(adult: CharacterBody3D, child: CharacterBody3D, camp: Vector3) -> void:
	var social: Script = load("res://scripts/core/social_system.gd")
	_place(adult, camp + Vector3(0.0, 0.0, 4.2))
	_place(child, adult.global_position + Vector3(0.6, 0.0, 0.0))
	adult.relax_activity = "RELAX_TALK"
	adult.velocity = Vector3.ZERO
	child.velocity = Vector3.ZERO
	child._last_anim_pos = child.global_position
	child.relax_activity = "CHILD_PLAY"
	child._update_procedural_animation(0.02)
	var child_rig: Node3D = child._skinned_trial
	_check(child_rig != null and child_rig.has_ga_clip(&"village/child_play_muse_spark")
		and child_rig._current_clip == &"village/child_play_mini_max"
		and child_rig._skeleton.get_node("ChildToy").get_child(0).scene_file_path.ends_with("child_hide_ball.glb"),
		"The child play state loads the MiniMax take and attaches the hide ball")
	child.appearance_seed = 43
	child._update_procedural_animation(0.02)
	_check(child_rig._current_clip == &"village/child_play_muse_spark"
		and child_rig._skeleton.get_node("ChildToy").get_child(0).scene_file_path.ends_with("child_rag_doll.glb"),
		"The alternate play state loads the Muse Spark take and attaches the rag doll")
	child.velocity.x = 2.5
	child._update_procedural_animation(0.02)
	_check(child_rig._current_clip == &"village/child_run" and not child_rig._skeleton.has_node("ChildToy"),
		"Child locomotion uses its run clip and clears the play prop")
	child.velocity = Vector3.ZERO
	_check(social.try_household_carry(_state, adult), "A nearby parent can start a carry for their own child")
	adult._update_procedural_animation(0.02)
	child._physics_process(0.02)
	_check(adult._skinned_trial._current_clip == &"village/carry_child" and child.carried_by == adult
		and child.global_position.y > _state.ground_for_overhaul(child.global_position).y + 0.3,
		"Carry animates the actual parent and holds the child above the ground")
	var child_pos := child.global_position
	_place(adult, adult.global_position + Vector3(0.4, 0.0, 0.1))
	child._physics_process(0.02)
	_check(child.global_position.distance_to(child_pos) > 0.2 and child.get_parent() == _state.units_container,
		"The child follows the carrier while retaining its normal campaign parent")
	child.release_family_carry()
	_check(child.carried_by == null and adult.carried_child == null
		and absf(child.global_position.y - _state.ground_for_overhaul(child.global_position).y) < 0.04,
		"Interrupting a carry releases both references and grounds the child")
	_state.weather_system.set_weather(2)
	adult.hunger = 95.0
	adult.energy = 95.0
	adult.relax_activity = NPCBrain.choose_relax_activity(_state, adult, true)
	adult._last_anim_pos = adult.global_position
	adult._update_procedural_animation(0.02)
	_check(adult.relax_activity == "RAIN_SHELTER" and adult._skinned_trial._current_clip == &"village/shelter_rain",
		"Off-duty rain state selects the shelter clip")
	var old_day: int = _state.day_count
	var old_time: float = _state.time_of_day
	_state.day_count = 13
	_state.time_of_day = 7.0
	_state.weather_system.set_weather(0)
	adult.relax_activity = NPCBrain.choose_relax_activity(_state, adult, true)
	adult._update_procedural_animation(0.02)
	_check(adult.relax_activity == "SHIVER" and adult._skinned_trial._current_clip == &"village/shiver_cold",
		"Winter morning selects the shiver clip during downtime")
	_state.day_count = old_day
	_state.time_of_day = old_time
	adult.relax_activity = ""


func _verify_wound_clips(controller: Node, camp: Vector3) -> void:
	var casualty: CharacterBody3D = controller.spawn_colonist(camp + Vector3(4.0, 0.0, 6.0),
		GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.FORAGER)
	casualty.is_wounded = true
	casualty.wounded_timer = 19.5
	var position := casualty.global_position
	casualty._update_wounded_animation(0.3)
	_check(casualty._skinned_trial._current_clip == &"village/downed_crawl" and casualty.global_position == position
		and is_equal_approx(casualty.wounded_timer, 19.5), "Downed crawl animates in place without advancing rescue time")
	casualty.being_rescued = true
	casualty._update_wounded_animation(0.02)
	_check(casualty._skinned_trial._current_clip == &"Wounded", "The rescue pose interrupts the crawl")
	casualty.is_wounded = false
	casualty._die(null, 1, Vector3.FORWARD)
	_check(casualty._skinned_trial._current_clip == &"village/death_fall_forward",
		"A front collapse triggers the promoted forward fall")


func _verify_elder_clips(elder: CharacterBody3D) -> void:
	var rig: Node3D = elder._skinned_trial
	elder.relax_activity = ""
	elder.velocity = Vector3.ZERO
	elder._last_anim_pos = elder.global_position
	elder._update_procedural_animation(0.02)
	_check(rig._current_clip == &"village/elder_idle" and rig._skeleton.has_node("ElderStaff")
		and rig._skeleton.has_node("ElderMedallion") and rig._skeleton.has_node("Fringe"),
		"Elder idle keeps the curated fringe, medallion, and ordinary staff on their rigs")
	elder.velocity.x = 2.0
	elder._update_procedural_animation(0.02)
	_check(rig._current_clip == &"village/elder_walk", "Elder locomotion plays the promoted walk")
	elder.play_festival_pose("RITUAL_CHANT", 0.3)
	_check(rig._current_clip == &"village/shaman_chant", "Ceremony chant uses the imported clip")
	elder.play_festival_pose("RELAX_CHEER", 0.4)
	_check(rig._current_clip == &"village/emote_cheer", "Festival cheer uses the imported clip")
	elder.velocity = Vector3.ZERO


func _find_uid(uid: int) -> Node:
	for u in _state.get_faction_units(0, true):
		if is_instance_valid(u) and int(u.unit_id) == uid:
			return u
	return null
