extends SceneTree
## Checks military assignment, upkeep, Warhorn tools and save/load through the live campaign.

const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")

var _state: Node
var _failures := 0
var _completed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, caption: String) -> bool:
	if condition:
		print("PASS ", caption)
	else:
		_failures += 1
		push_error("FAIL " + caption)
	return condition


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Set APPDATA and CHRIST_FALLOW_QA_APPDATA to the same isolated directory.")
		quit(1)
		return
	_state = root.get_node("GameState")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	seed(30151)
	if _check(_state.start_new_campaign("Enoch", "Upkeep Probe", GameData.Lineage.CRAG_BORN), "Open Crown Ridges"):
		_state.skip_awakening_guide()
		_verify_upkeep()
	_state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await process_frame
	if _failures == 0 and _completed:
		print("COLONY UPKEEP VERIFICATION PASSED")
	quit(0 if _failures == 0 and _completed else 1)


func _verify_upkeep() -> void:
	var home: Vector3 = _state.valley_layout.camp_position(0)
	var colony: Node = _state.faction_controllers[0]
	var warrior: Node = colony.spawn_colonist(home + Vector3.RIGHT * 2.0, GameData.Lineage.CRAG_BORN,
		GameData.Gender.MALE, GameData.Role.FORAGER)
	var shaman: Node = colony.spawn_colonist(home + Vector3.BACK * 2.0, GameData.Lineage.CRAG_BORN,
		GameData.Gender.FEMALE, GameData.Role.SHAMAN)
	var player: Dictionary = _state.factions[0]
	var stockpile: Dictionary = player["stockpile"]
	stockpile["spears"] = 1
	_check(not _state.assign_player_role(warrior, GameData.Role.WARRIOR, GameData.WarriorClass.SPEARMAN)
		and stockpile["spears"] == 1, "An overcrowded tribe keeps its spear in stock")
	colony.spawn_building("CAMPFIRE", home)
	player["is_founded"] = true
	stockpile["spears"] = 0
	_check(not _state.assign_player_role(warrior, GameData.Role.WARRIOR, GameData.WarriorClass.SPEARMAN)
		and warrior.role == GameData.Role.FORAGER, "Housing alone leaves an unarmed Forager at work")
	stockpile["spears"] = 1
	_check(_state.assign_player_role(warrior, GameData.Role.WARRIOR, GameData.WarriorClass.SPEARMAN)
		and stockpile["spears"] == 0 and warrior.equipped_weapon_id == "STONE_SPEAR",
		"Creating a Spearman consumes one stockpiled spear")
	_check(is_equal_approx(float(_state.get_daily_food_cost(0)), 4.0)
		and _state.get_max_population_cap(0) == 80, "Two civil rations and a warrior ration cost four Food")
	player["perks"]["CALL_OF_THE_HEARTH"] = 1
	_check(is_equal_approx(float(_state.get_daily_food_cost(0)), 3.8), "Kinship lowers the warrior ration by 10%")

	var before_horn := int(stockpile["spears"])
	var hotkey := InputEventKey.new()
	hotkey.keycode = KEY_H
	hotkey.pressed = true
	root.push_input(hotkey, true)
	hotkey.pressed = false
	root.push_input(hotkey, true)
	_check(_state.warhorn_active and shaman._is_warhorn_militia() and shaman._get_class_key() == "SHAMAN"
		and stockpile["spears"] == before_horn, "H mobilises a Shaman with a work kit and no stockpile withdrawal")
	var enemy: Node = _state.faction_controllers[5].spawn_colonist(shaman.global_position + Vector3.RIGHT,
		GameData.Lineage.CAVEMAN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	var previous_hp: float = enemy.hp
	shaman._execute_attack_on(enemy)
	_check(enemy.hp < previous_hp and not shaman.is_ranged_weapon and is_equal_approx(float(shaman.attack_range), 1.9),
		"Militia strike with melee tool reach")
	_state.time_of_day = 9.0
	_state._process(300.0)
	_state.hud_controller._warhorn_btn.pressed.emit()
	_check(not _state.warhorn_active and not shaman._is_warhorn_militia()
		and is_equal_approx(float(_state.get_daily_food_cost(0)), 4.0),
		"The HUD button stands down the Warhorn and keeps its quarter-day ration charge")

	var path := "user://upkeep-probe.json"
	var shaman_id: int = shaman.unit_id
	if not _check(_state.save_game(path) and _state.load_game(path), "Save and reload before paying accrued rations"):
		return
	shaman = _find_unit(shaman_id)
	player = _state.factions[0]
	var resources: Dictionary = player["resources"]
	resources["food"] = 10.0
	_next_day()
	_check(is_equal_approx(float(resources["food"]), 6.0) and is_equal_approx(float(_state.get_daily_food_cost(0)), 3.8),
		"Midnight charges the saved militia ration once")
	resources["food"] = 0.0
	var morale: float = shaman.morale
	var health: float = shaman.hp
	_next_day()
	_check(shaman.hungry_days == 1 and shaman.morale < morale and shaman.hp == health,
		"The first shortage lowers morale")
	_next_day()
	_check(shaman.hungry_days == 2 and shaman.hp < health, "A second shortage costs health")
	shaman.hp = 2.0
	_next_day()
	_check(shaman.hp == 1.0 and not shaman.is_dead, "Starvation leaves a living tribesperson at one HP")
	var faith: float = resources["faith"]
	shaman._day_work_routine(28.0)
	_check(is_equal_approx(float(resources["faith"]), faith), "Prolonged hunger delays prayer work")
	if _check(_state.save_game(path) and _state.load_game(path), "Save and reload during a shortage"):
		shaman = _find_unit(shaman_id)
		_check(shaman.hungry_days == 2 and shaman.hp == 1.0, "Hunger and health survive the reload")
		_state.factions[0]["resources"]["food"] = 10.0
		_next_day()
		_check(shaman.hungry_days == 0, "A full ration restores the normal work rate")
		_verify_growth(home)
		_verify_nomad_allowance(home)
	DirAccess.remove_absolute(path)
	_completed = true


func _verify_growth(home: Vector3) -> void:
	var faction: Dictionary = _state.factions[0]
	var stock: Dictionary = faction["resources"]
	var colony: Node = _state.faction_controllers[0]
	var hut: Node = colony.spawn_building("SLEEPING_HUT", home + Vector3.LEFT * 8.0)
	stock["food"] = 50.0
	faction["level"] = 2
	_check(_state.hire_nomad_villager() == null and stock["food"] == 50.0,
		"Level 2 refuses hiring even with Call of the Hearth")
	faction["level"] = 3
	faction["perks"].erase("CALL_OF_THE_HEARTH")
	var villager: Node = _state.hire_nomad_villager()
	_check(villager != null and stock["food"] == 36.0, "Level 3 hires a Nomad for 14 Food with no perks")
	var population: int = _state.get_faction_units(0).size()
	var daily_food: float = _state.get_daily_food_cost(0)
	_state.current_phase = GameData.SchedulePhase.NIGHT_SLEEP
	stock["food"] = daily_food + 10.0
	seed(30151)
	for _trial in range(16):
		hut._physics_process(hut.BIRTH_CHECK_INTERVAL)
	_check(_state.get_faction_units(0).size() == population and stock["food"] == daily_food + 10.0,
		"The hut waits when Food covers the birth and current tribe but leaves no ration for a newborn")
	stock["food"] += 1.0
	seed(30151)
	for _trial in range(16):
		hut._physics_process(hut.BIRTH_CHECK_INTERVAL)
		if _state.get_faction_units(0).size() > population:
			break
	var members: Array = _state.get_faction_units(0)
	_check(members.size() == population + 1 and members.any(func(u: Node): return u.is_child)
		and is_equal_approx(float(stock["food"]), _state.get_daily_food_cost(0)),
		"A free bed and Food surplus fund a birth and leave the whole tribe fed")
	_next_day()
	_check(stock["food"] == 0.0 and members.all(func(u: Node): return u.hungry_days == 0),
		"The next midnight feeds the newborn and every other tribe member")


func _verify_nomad_allowance(home: Vector3) -> void:
	var colony: Node = _state.faction_controllers[0]
	for i in range(4):
		colony.spawn_building("SLEEPING_HUT", home + Vector3(12.0 + float(i) * 6.0, 0.0, 12.0))
	var stock: Dictionary = _state.factions[0]["resources"]
	stock["food"] = 250.0
	var before_xp: float = _state.factions[0]["xp_by_source"].get("Nomad hire", 0.0)
	var hud: Node = _state.hud_controller
	hud._open_colony_section("Roster")
	var hired := 0
	for i in range(PerkSystem.NOMAD_HIRES_PER_DAY):
		var hire_button := _hire_button(hud)
		if hire_button == null or hire_button.disabled:
			break
		var before: int = _state.get_faction_units(0).size()
		hire_button.pressed.emit()
		hired += _state.get_faction_units(0).size() - before
	_check(hired == 8 and stock["food"] == 138.0
		and _state.factions[0]["xp_by_source"]["Nomad hire"] == before_xp + 40.0,
		"The Colony button hires eight nomads, spending 112 Food and earning 40 XP")
	var blocked := _hire_button(hud)
	_check(blocked != null and blocked.disabled and "Midnight" in blocked.text
		and _state.hire_nomad_villager() == null and stock["food"] == 138.0,
		"The next hire is blocked in the roster and in the campaign action without a Food charge")

	const PATH := "user://nomad-allowance-probe.json"
	if not _check(_state.save_game(PATH) and _state.load_game(PATH)
		and _state.get_nomad_hires_remaining() == 0, "Reload preserves the exhausted allowance"):
		return
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	raw["factions"]["0"].erase("nomad_hires_today")
	var legacy := CampaignSave.unpack(raw.duplicate(true))
	_check(not legacy.is_empty() and legacy["factions"][0]["nomad_hires_today"] == 0,
		"Earlier v5 saves default to a fresh allowance")
	raw["factions"]["0"]["nomad_hires_today"] = 9
	_check(CampaignSave.unpack(raw).is_empty(), "Invalid saved daily hire counts are rejected")
	hud._open_colony_section("Roster")
	_next_day()
	var roster: Node = hud._drawer_views["COLONY"]
	roster.update_live_values()
	var available := _hire_button(hud)
	_check(_state.get_nomad_hires_remaining() == 8 and available != null and not available.disabled
		and "8 left today" in available.text, "Midnight resets the allowance and refreshes the open roster")
	DirAccess.remove_absolute(PATH)


func _hire_button(hud: Node) -> Button:
	for button: Button in hud._drawer_content.find_children("*", "Button", true, false):
		if button.get_meta("drawer_focus", "") == "hire-nomad":
			return button
	return null


func _next_day() -> void:
	_state.time_of_day = 23.95
	_state._process(3.0)


func _find_unit(id: int) -> Node:
	for unit in _state.get_faction_units(0, true):
		if unit.unit_id == id:
			return unit
	return null
