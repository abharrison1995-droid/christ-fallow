extends SceneTree
## Forward+ verification for Tribal Level, Perks & Skills System.
## Run with isolated APPDATA and CHRIST_FALLOW_QA_APPDATA.

const PerkSystem = preload("res://scripts/core/perk_system.gd")

var _state: Node
var _data: Node
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, caption: String) -> bool:
	if condition:
		print("PASS ", caption)
	else:
		push_error("FAIL " + caption)
		_failures += 1
	return condition


func _frames(count: int = 2) -> void:
	for _i in range(count):
		await process_frame


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	event = InputEventKey.new()
	event.keycode = code
	root.push_input(event, true)


func _find_tagged_button(scope: Node, key_name: String) -> Button:
	for control in scope.find_children("*", "Button", true, false):
		if control.get_meta("drawer_focus", "") == key_name and control.is_visible_in_tree():
			return control as Button
	return null


func _mount_line(drawer: Control) -> String:
	for label in drawer.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and " mounts  ·  " in label.text:
			return label.text
	return ""


func _set_progress(level: int) -> void:
	_state.factions[0]["level"] = level
	_state.factions[0]["xp"] = 0.0


func _verify_top_levels() -> void:
	_check(is_equal_approx(PerkSystem.xp_to_reach(12), 4710.0) and is_equal_approx(PerkSystem.xp_to_reach(13), 5590.0)
		and is_equal_approx(PerkSystem.xp_to_reach(14), 6550.0) and PerkSystem.LEVEL_XP.size() == PerkSystem.MAX_LEVEL - 1,
		"Levels 12, 13 and 14 need 4,710, 5,590 and 6,550 XP in total")
	var hud: Control = _state.hud_controller
	var faction: Dictionary = _state.factions[0]
	for target in [[8, "Level 9 mounts  ·  %s" % GameData.WILDLIFE_DATA["BOAR"]["name"]],
			[10, "Level 11 mounts  ·  %s" % GameData.WILDLIFE_DATA["MAMMOTH"]["name"]],
			[11, "Level 12 mounts  ·  Triceratops"],
			[13, "Level 14 mounts  ·  Azhdarchid Pterosaur"], [12, "Level 13 mounts  ·  Teratorn"]]:
		_set_progress(target[0])
		_key(KEY_K)
		await _frames(2)
		_check(_mount_line(hud._drawer_views["PERKS"]) == target[1], "Perks mount line at Level %d: %s" % target)
		_key(KEY_ESCAPE)
		await _frames(2)
		if target[0] == 11:
			var button: Button = hud._drawer_links["PERKS"]
			button.pressed.emit()
			await _frames(2)
			_check(hud._active_tab == "PERKS" and _mount_line(hud._drawer_views["PERKS"]) == target[1],
				"The Perks button shows the Level 12 Triceratops unlock")
			_key(KEY_ESCAPE)
			await _frames(2)
	var points := PerkSystem.get_skill_points(faction)
	_state.award_xp(0, 879.0, "Cap probe")
	_check(PerkSystem.get_level(faction) == 12 and is_equal_approx(PerkSystem.get_xp(faction), 879.0)
		and PerkSystem.get_skill_points(faction) == points, "Level 12 keeps XP towards Level 13")
	_state.award_xp(0, 1.0, "Cap probe")
	_check(PerkSystem.get_level(faction) == 13 and PerkSystem.get_skill_points(faction) == points + 1,
		"880 XP reaches Level 13 for one Skill Point")
	_state.award_xp(0, 959.0, "Cap probe")
	_check(PerkSystem.get_level(faction) == 13 and is_equal_approx(PerkSystem.get_xp(faction), 959.0), "Level 13 keeps XP towards Level 14")
	var path := "user://perks_levels_%d.json" % Time.get_ticks_usec()
	if _check(_state.save_game(path) and _state.load_game(path), "A Level 13 tribe saves and reloads"):
		faction = _state.factions[0]
		_check(PerkSystem.get_level(faction) == 13 and is_equal_approx(PerkSystem.get_xp(faction), 959.0)
			and PerkSystem.get_skill_points(faction) == points + 1, "Reload restores Level 13 and its XP")
	DirAccess.remove_absolute(path)
	_state.award_xp(0, 500.0, "Cap probe")
	_state.award_xp(0, 500.0, "Cap probe")
	_check(PerkSystem.get_level(faction) == 14 and is_zero_approx(PerkSystem.get_xp(faction))
		and PerkSystem.get_skill_points(faction) == points + 2, "Level 14 is the cap and drops overflow XP")
	_key(KEY_K)
	await _frames(2)
	var capped := false
	for label in hud._drawer_views["PERKS"].find_children("*", "Label", true, false):
		capped = capped or label.text == "Tribal Level 14  ·  MAX LEVEL"
	_check(capped, "Perks shows Level 14 as the maximum")
	_key(KEY_ESCAPE)
	await _frames(2)
	_check(hud._pop_label.text.contains("Lv.14"), "The top bar shows Level 14")


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Set APPDATA and CHRIST_FALLOW_QA_APPDATA to an isolated writable directory.")
		quit(1)
		return

	_state = root.get_node("GameState")
	_data = root.get_node("GameData")
	var ui_scale := 1.1 if "--large-ui" in OS.get_cmdline_user_args() else 0.9
	root.get_node("Preferences").set_value("ui_scale", ui_scale)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(2)
	seed(17394)
	_state.start_new_campaign("Enoch", "Perk Tribe", GameData.Lineage.CRAG_BORN)
	await _frames(3)

	var hud: Control = _state.hud_controller
	var pc: Node = _state.player_controller
	var fc0: Node = _state.faction_controllers[0]
	var probe_path := "user://perks_probe_%d.json" % Time.get_ticks_usec()

	# 1. Initial level, XP, skill points, perks across player & rivals
	for fid in [0, 1, 2, 3, 4, 6]:
		var fdata: Dictionary = _state.factions[fid]
		_check(PerkSystem.get_level(fdata) == 1 and is_zero_approx(PerkSystem.get_xp(fdata)) \
			and PerkSystem.get_skill_points(fdata) == 0 and fdata["perks"].is_empty(),
			"Faction %d starts at Lv.1 with 0 XP, 0 Skill Points, and empty perks" % fid)
	var expected_levels := {"CROP_FIELD": 2, "RIVER_FISH_WEIR": 2, "SACRED_TOTEM": 3,
		"WEAPON_RACK": 4, "BARRACKS": 5, "ANIMAL_PEN": 5, "OUTPOST": 5, "WATCHTOWER": 6, "STANDING_STONE_GATE": 7, "GRAND_ARENA": 8, "SKY_ROOST": 13}
	for kind in expected_levels:
		var required: int = expected_levels[kind]
		_check(not PerkSystem.is_building_unlocked({"level": required - 1}, kind)
			and PerkSystem.is_building_unlocked({"level": required}, kind),
			"%s becomes available at Level %d" % [kind, required])

	# 2. BuildDrawer building unlock gating at Level 1
	var camp: Node = fc0.spawn_building("CAMPFIRE", _state.valley_layout.camp_position(0), 0.0, true)
	_state.factions[0]["is_founded"] = true
	_state.factions[0]["camp_position"] = camp.global_position
	var res0: Dictionary = _state.factions[0]["resources"]
	for rk in ["food", "wood", "stone", "flint", "hide", "bone", "faith"]:
		res0[rk] = 300.0

	_key(KEY_B)
	await _frames(2)
	_check(hud._active_tab == "BUILD", "B opens Build drawer")
	var build_drawer: Control = hud._drawer_views["BUILD"]
	var place_btn: Button = _find_tagged_button(build_drawer, "place")
	for starter in ["CAMPFIRE", "SLEEPING_HUT", "SHAMAN_SHACK", "FORAGER_LODGE", "STORAGE_PIT", "CRAFTING_PIT", "PALISADE_WALL"]:
		var s_btn: Button = _find_tagged_button(build_drawer, starter)
		if _check(s_btn != null, "BuildDrawer lists %s" % starter):
			s_btn.pressed.emit()
			await _frames(1)
			_check(place_btn != null and not place_btn.disabled, "%s is unlocked at Level 1" % starter)
	for gated in ["CROP_FIELD", "BARRACKS", "OUTPOST", "WATCHTOWER", "ANIMAL_PEN", "STANDING_STONE_GATE"]:
		var g_btn: Button = _find_tagged_button(build_drawer, gated)
		if _check(g_btn != null, "BuildDrawer lists gated %s" % gated):
			g_btn.pressed.emit()
			await _frames(1)
			_check(place_btn != null and place_btn.disabled and place_btn.text.begins_with("Requires"),
				"%s is gated at Level 1 (%s)" % [gated, place_btn.text])
	_key(KEY_ESCAPE)
	await _frames(2)

	# 3. XP award, Level-ups, HUD top bar & PerksDrawer via K
	var level_five_xp := 0.0
	for level in range(1, 5):
		level_five_xp += PerkSystem.xp_for_next_level(level)
	_state.award_xp(0, level_five_xp, "Test milestones")
	await _frames(2)
	_check(PerkSystem.get_level(_state.factions[0]) == 5 and PerkSystem.get_skill_points(_state.factions[0]) == 4,
		"Awarding XP advances player to Lv.5 with 4 Skill Points")
	_check(hud._pop_label.text.contains("Lv.5") and hud._drawer_links["PERKS"].text == "Perks (+4)  K",
		"HUD top bar displays Lv.5 and Perks (+4)  K indicator")

	_key(KEY_K)
	await _frames(2)
	_check(hud._active_tab == "PERKS", "K opens PerksDrawer")
	var perks_drawer: Control = hud._drawer_views["PERKS"]
	var next_building_visible := false
	for label in perks_drawer.find_children("*", "Label", true, false):
		if label.text.begins_with("Level 6 buildings") and "Watchtower" in label.text:
			next_building_visible = true
	_check(next_building_visible, "Perks shows the next building and its Tribal Level")
	_check(_mount_line(perks_drawer) == "Level 7 mounts  ·  %s" % GameData.WILDLIFE_DATA["DEER"]["name"],
		"Perks shows Deer as the next mount at Level 5")
	var mb_btn: Button = _find_tagged_button(perks_drawer, "perk:MASTER_BUILDERS")
	_check(mb_btn != null and not mb_btn.disabled and mb_btn.text == "Learn (1 Pt)",
		"PerksDrawer enables learning Master Builders")
	if mb_btn != null:
		mb_btn.pressed.emit()
	await _frames(2)
	_check(_state.get_perk_rank(0, "MASTER_BUILDERS") == 1 and PerkSystem.get_skill_points(_state.factions[0]) == 3,
		"Clicking Learn unlocks Master Builders Rank 1 and spends 1 Skill Point")
	_key(KEY_ESCAPE)
	await _frames(2)

	# 4. Masonry perks modify cost, HP, repair and housing.
	var hut: Node = fc0.spawn_building("SLEEPING_HUT", Vector3(8.0, 0.0, 52.0), 0.0, true)
	var base_hut_hp: float = float(_data.BUILDINGS["SLEEPING_HUT"]["max_hp"])
	var base_housing: int = _state.get_housing_capacity(0) # 2 (base) + 2 (Campfire) + 4 (Hut) = 8
	_state.award_xp(0, 2000.0, "Extra levels for testing all branches") # Advance up to higher level/points
	var lvl_now: int = PerkSystem.get_level(_state.factions[0])
	_check(lvl_now >= 8, "XP advances tribe to Lv.%d for tier-2/3 perks" % lvl_now)

	_check(_state.unlock_perk(0, "STONE_FOUNDATIONS") and _state.unlock_perk(0, "GREAT_LODGES") and _state.unlock_perk(0, "MASTERWORK_DEFENCES"),
		"Unlock Stone-Bound Foundations, Great Lodges, and Masterwork Defences")
	_check(is_equal_approx(float(hut.max_hp), base_hut_hp * 1.2),
		"Stone-Bound Foundations scales existing Sleeping Hut max_hp by 1.2x")
	_check(_state.get_housing_capacity(0) == base_housing + 2,
		"Great Lodges increases Campfire + Sleeping Hut housing capacity (+2 total)")
	_check(PerkSystem.get_pen_extra_capacity({"perks": {"GREAT_LODGES": 1}}) == 2,
		"Great Lodges adds livestock space")
	hut.hp = hut.max_hp * 0.5
	hut._combat_timer = 0.0
	hut._physics_process(2.0)
	_check(float(hut.hp) > hut.max_hp * 0.5,
		"Stone-Bound Foundations passively repairs damaged out-of-combat building")

	# Cost reduction check: MASTER_BUILDERS Rank 1 gives -10% wood/stone
	res0["wood"] = 18.0
	res0["stone"] = 9.0
	_check(_state.can_afford(0, {"wood": 20, "stone": 10}, true) and not _state.can_afford(0, {"wood": 20, "stone": 10}, false),
		"Master Builders discounts building Wood/Stone cost (-10%) without discounting non-buildings")
	for rk2 in ["food", "wood", "stone", "flint", "hide", "bone", "faith"]:
		res0[rk2] = 300.0
	for sr in GameData.SIGNATURE_RESOURCES:
		res0[sr] = 5.0

	_key(KEY_B)
	await _frames(2)
	place_btn = _find_tagged_button(build_drawer, "place")
	for unlocked_b in ["CROP_FIELD", "STORAGE_PIT", "STANDING_STONE_GATE", "SHAMAN_SHACK", "ANIMAL_PEN", "WATCHTOWER"]:
		var ub_btn: Button = _find_tagged_button(build_drawer, unlocked_b)
		if _check(ub_btn != null, "BuildDrawer lists %s" % unlocked_b):
			ub_btn.pressed.emit()
			await _frames(1)
			_check(place_btn != null and not place_btn.disabled, "%s is available in BuildDrawer at the current level" % unlocked_b)
	_key(KEY_ESCAPE)
	await _frames(2)

	# 5. Might perks: Leader & Warrior HP, armor, damage, speed & cooldown reduction
	var leader: Node = _state.get_faction_leader(0)
	var warrior: Node = fc0.spawn_colonist(Vector3(-4.0, 0.0, 52.0), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	var l_hp_before: float = float(leader.max_hp)
	var l_dmg_before: float = float(leader.attack_damage)
	var l_spd_before: float = float(leader.move_speed)
	var w_hp_before: float = float(warrior.max_hp)
	var w_dmg_before: float = float(warrior.attack_damage)
	var w_arm_before: float = float(warrior.armor)

	_state.factions[0]["skill_points"] = int(_state.factions[0]["skill_points"]) + 4
	_check(_state.unlock_perk(0, "PRIMAL_VIGOR") and _state.unlock_perk(0, "WARLORDS_EDGE") \
		and _state.unlock_perk(0, "SWIFT_STRIDE") and _state.unlock_perk(0, "DIVINE_CONDUIT"),
		"Unlock all Might branch perks (Primal Vigor, Warlord's Edge, Swift Stride, Divine Conduit)")
	_check(leader.max_hp > l_hp_before * 1.19 and warrior.max_hp > w_hp_before * 1.09,
		"Primal Vigor scales Leader (+20%) and Warrior (+10%) Max HP")
	_check(leader.attack_damage > l_dmg_before * 1.19 and warrior.attack_damage > w_dmg_before * 1.09 \
		and warrior.armor >= w_arm_before + 2.0,
		"Warlord's Edge scales Leader/Warrior damage and armor")
	_check(leader.move_speed > l_spd_before * 1.09,
		"Swift Stride boosts tribe movement speed (+10%)")

	pc._try_dash()
	var dash_cd_after: float = float(pc._dash_cd)
	var atk_cd_after: float = 0.48 * load("res://scripts/core/perk_system.gd").get_leader_attack_cd_mult(_state.factions[0])
	pc._try_god_blessing()
	var bless_cd_after: float = float(pc._blessing_cd)
	_check(dash_cd_after < 1.5 and atk_cd_after < 0.43
		and is_equal_approx(bless_cd_after, 16.0 * GameData.DAILY_INTERVAL_MULT * 0.65),
		"Might perks reduce Leader Dash, attack, and Blessing cooldowns")

	# 6. Kinship, warrior rank gates, and training from both Barracks and combat.
	_state.factions[0]["skill_points"] = int(_state.factions[0]["skill_points"]) + 6
	_check(_state.unlock_perk(0, "CALL_OF_THE_HEARTH") \
		and _state.unlock_perk(0, "SEASONED_BLOODLINES") \
		and _state.unlock_perk(0, "SEASONED_BLOODLINES") \
		and _state.unlock_perk(0, "BARRACKS_DRILLMASTERS") \
		and _state.unlock_perk(0, "BARRACKS_DRILLMASTERS") \
		and _state.unlock_perk(0, "BATTLE_VETERANS"),
		"Unlock Kinship perks (Call of the Hearth R1, Seasoned Bloodlines R2, Barracks Drillmasters R2, Battle-Hardened Veterans)")

	_key(KEY_C)
	await _frames(2)
	var colony_drawer: Control = hud._drawer_views["COLONY"]
	var hire_btn: Button = _find_tagged_button(colony_drawer, "hire-nomad")
	_check(hire_btn != null and not hire_btn.disabled, "Hire Nomad Villager button is enabled in ColonyDrawer")
	var pop_before: int = _state.get_faction_units(0, true).size()
	if hire_btn != null:
		hire_btn.pressed.emit()
	await _frames(2)
	var pop_after: int = _state.get_faction_units(0, true).size()
	_check(pop_after == pop_before + 1, "Hiring nomad villager spawns a new colonist")
	var hired: Node = null
	for u in _state.get_faction_units(0, true):
		if u != leader and u != warrior and int(u.melee_rank) >= 1 and float(u._recruit_perks_mult) >= 1.29:
			hired = u
			break
	_check(hired != null, "Hired nomad arrives with Seasoned Bloodlines stat boost (1.30x) and starting Rank I")
	_key(KEY_ESCAPE)
	await _frames(2)

	_key(KEY_B)
	await _frames(2)
	place_btn = _find_tagged_button(build_drawer, "place")
	var barracks_btn: Button = _find_tagged_button(build_drawer, "BARRACKS")
	if _check(barracks_btn != null, "BuildDrawer lists BARRACKS"):
		barracks_btn.pressed.emit()
		await _frames(1)
		_check(place_btn != null and not place_btn.disabled, "BARRACKS is available in BuildDrawer at the current level")
	_key(KEY_ESCAPE)
	await _frames(2)

	_check(PerkSystem.get_training_max_rank({"level": 5}) == 3 and PerkSystem.get_training_max_rank({"level": 6}) == 4,
		"Rank IV becomes available at Tribal Level 6")
	warrior.melee_rank = 3
	warrior.ranged_rank = 3
	warrior.training_xp = 0.0
	warrior._gain_training_xp(80.0)
	warrior._gain_training_xp(100.0)
	_check(int(warrior.melee_rank) == 4, "An uncapped warrior reaches Rank IV and waits for Warrior Lords")
	_state.factions[0]["skill_points"] += 1
	_check(_state.unlock_perk(0, "WARRIOR_LORDS"), "Warrior Lords can be learned at Level 9")
	warrior._gain_training_xp(100.0)
	warrior._gain_training_xp(200.0)
	_check(int(warrior.melee_rank) == 5, "Warrior Lords opens Rank V as the final rank")

	# Signing on draws gear. Battle-Hardened Veterans improves training from a live hit.
	_state.factions[0]["stockpile"]["spears"] = 2
	_state.factions[0]["stockpile"]["armor"] = 2
	_state.factions[0]["tech_tier"] = 2
	hired.has_armor = false
	hired.weapon_tier = 1
	_state.assign_player_role(hired, GameData.Role.WARRIOR, GameData.WarriorClass.SPEARMAN)
	_check(int(hired.weapon_tier) == 2 and bool(hired.has_armor),
		"Battle-Hardened Veterans auto-equips stockpile tier-2 spear and armor on assignment")
	var dummy_enemy: Node = _state.faction_controllers[1].spawn_colonist(hired.global_position + Vector3(1.0, 0.0, 0.0), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.FORAGER)
	dummy_enemy.set_physics_process(false)
	var txp_before: float = float(hired.training_xp)
	var expected_training := 7.5 * PerkSystem.BARRACKS_XP_PER_SECOND * float(hired.attack_cooldown_max)
	hired._execute_attack_on(dummy_enemy)
	for i in 40:
		if hired._npc_melee_swing == null:
			break
		await physics_frame
	_check(is_equal_approx(float(hired.training_xp) - txp_before, expected_training),
		"Battle-Hardened Veterans increases Training XP from a live strike by 50%")
	dummy_enemy.queue_free()
	var training_barracks: Node = fc0.spawn_building("BARRACKS", hired.global_position + Vector3.RIGHT * 2.0, 0.0, true)
	hired.melee_rank = 0
	hired.training_xp = 0.0
	hired._train_at_barracks(300.0)
	_check(int(hired.melee_rank) == 1, "Rank I takes 600 daylight training seconds at the base rate")
	hired._train_at_barracks(600.0)
	_check(int(hired.melee_rank) == 2, "Rank II needs twice the Daylight training of Rank I")
	hired._train_at_barracks(900.0)
	_check(int(hired.melee_rank) == 3, "Rank III needs three times the daylight training of Rank I")
	training_barracks.queue_free()
	await _frames(2)

	# 7. Rival tribes scale up in level and perks automatically
	_state.award_xp(1, 250.0, "Rival XP check")
	_check(PerkSystem.get_level(_state.factions[1]) >= 3 and PerkSystem.get_total_perk_ranks(_state.factions[1]) >= 2,
		"Rival tribe levels up and automatically unlocks personality perks")

	# 8. Save / Load persistence across reload
	var saved_lvl: int = PerkSystem.get_level(_state.factions[0])
	var saved_sp: int = PerkSystem.get_skill_points(_state.factions[0])
	var saved_hut_max: float = float(hut.max_hp)
	_check(_state.save_game(probe_path) and _state.load_game(probe_path), "Save and reload campaign with perks and levels")
	await _frames(3)
	_check(PerkSystem.get_level(_state.factions[0]) == saved_lvl \
		and PerkSystem.get_skill_points(_state.factions[0]) == saved_sp \
		and _state.get_perk_rank(0, "BARRACKS_DRILLMASTERS") == 2 \
		and _state.get_perk_rank(1, "PRIMAL_VIGOR") >= 1,
		"Reload restores player & rival levels, skill points, and perks")
	var reloaded_huts: Array = _state.get_faction_buildings(0, "SLEEPING_HUT", true)
	_check(reloaded_huts.size() == 1 and is_equal_approx(float(reloaded_huts[0].max_hp), saved_hut_max),
		"Reload preserves Stone-Bound Foundations scaled building max_hp")
	var found_rank5 := false
	for u in _state.get_faction_units(0, true):
		if int(u.melee_rank) == 5:
			found_rank5 = true
			break
	_check(found_rank5, "Reload preserves the warrior's Rank V")

	# 9. Regression checks: Watchtower vs unarmed civilian, and RETREAT + Barracks Drillmasters
	_state.current_phase = GameData.SchedulePhase.DAY_WORK
	_state.set_diplomatic_state(0, 1, GameData.DiplomaticState.AT_WAR)
	var fc1: Node = _state.faction_controllers[1]
	var tower_pos := Vector3(-42.0, 0.0, 52.0)
	var enemy_tower: Node = fc1.spawn_building("WATCHTOWER", tower_pos, 0.0, true)
	enemy_tower._watchtower_cd = 0.0
	enemy_tower._scan_cd = 0.0
	var civ: Node = _state.faction_controllers[0].spawn_colonist(
		tower_pos + Vector3(2.8, 0.0, 0.0), GameData.Lineage.CRAG_BORN, GameData.Gender.FEMALE, GameData.Role.FORAGER
	)
	var civ_hp_before: float = float(civ.hp)
	for _tick in range(45):
		await physics_frame
		if float(civ.hp) < civ_hp_before:
			break
	for _tick in range(10):
		await physics_frame
	_check(float(civ.hp) < civ_hp_before, "Hostile Watchtower shoots unarmed civilian within 4 m")
	_check(civ._self_defense_target == null and is_instance_valid(enemy_tower) and not enemy_tower.is_destroyed,
		"Unarmed civilian shot by Watchtower does not target building for self-defense")
	civ.queue_free()
	enemy_tower.queue_free()
	await _frames(2)

	var camp_pos: Vector3 = _state.factions[0].get("camp_position", _state.valley_layout.camp_position(0))
	var test_barracks: Node = _state.faction_controllers[0].spawn_building("BARRACKS", camp_pos + Vector3(0.0, 0.0, 10.0), 0.0, true)
	var retreat_warrior: Node = _state.faction_controllers[0].spawn_colonist(
		camp_pos + Vector3(0.0, 0.0, 2.0), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR
	)
	retreat_warrior.squad_order = GameData.SquadOrder.RETREAT
	var reached_barracks := false
	for _tick in range(180):
		await physics_frame
		if (retreat_warrior as Node3D).global_position.distance_to((test_barracks as Node3D).global_position) <= 3.6:
			reached_barracks = true
			break
	for _tick in range(30):
		await physics_frame
	var dist_to_barracks: float = (retreat_warrior as Node3D).global_position.distance_to((test_barracks as Node3D).global_position)
	var dist_to_camp: float = (retreat_warrior as Node3D).global_position.distance_to(camp_pos)
	_check(reached_barracks and dist_to_barracks <= 3.8 and dist_to_camp > 5.0,
		"RETREAT warrior reaches and stays at Barracks 10 m from camp without oscillating")
	retreat_warrior.queue_free()
	test_barracks.queue_free()
	await _frames(2)

	# 10. Levels 13 and 14, and the mount line
	await _verify_top_levels()

	_state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	if FileAccess.file_exists(probe_path):
		DirAccess.remove_absolute(probe_path)
	await _frames(2)

	if _failures == 0:
		print("PERKS AND LEVELING VERIFICATION PASSED")
		quit(0)
	else:
		print("PERKS AND LEVELING VERIFICATION FAILED (%d)" % _failures)
		quit(1)
