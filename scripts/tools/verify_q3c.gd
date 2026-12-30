extends "res://scripts/tools/verify_custom_battles.gd"
## Real campaign slot, both sandbox launch routes, isolated title rematch and return.
var trial: Script


func run() -> void:
	if not check(preload("res://scripts/tools/gallery_fixture.gd").select(), "Select arena fitting"):
		quit(1)
		return
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("FAIL Sandbox verifier needs isolated application data")
		quit(1)
		return
	_game = root.get_node("GameState")
	_prefs = root.get_node("Preferences")
	_data = root.get_node("GameData")
	trial = load("res://scripts/core/combat_sandbox.gd")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out = arg.trim_prefix("--out-dir=")
	_screens = not _out.is_empty()
	if "--large-ui" in OS.get_cmdline_user_args():
		_prefs.set_value("ui_scale", 1.1)
	_prefs.set_value("reduced_motion", true)
	_shell = load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(_shell)
	await frames(4)
	await _exercise()
	if _game.game_active:
		_game.end_campaign()
	root.remove_child(_shell)
	_shell.queue_free()
	await frames(4)
	if not _failed:
		print("Q3C SANDBOX VERIFICATION PASSED (", _passes, " checks)")
	quit(int(_failed))


func _choose(page: Control, field: String, value: Variant, which := 0) -> void:
	var picks := page.find_children(field, "OptionButton", true, false)
	if not check(picks.size() > which, "Selector " + field):
		return
	var pick: OptionButton = picks[which]
	for i in pick.item_count:
		if pick.get_item_metadata(i) == value:
			pick.select(i)
			pick.item_selected.emit(i)
			return
	check(false, "Available choice " + str(value))


func _exercise() -> void:
	var path: String = _game.CAMPAIGN_SAVE_PATH
	if not check(not FileAccess.file_exists(path), "Empty isolated slot"):
		return
	var sample: Dictionary = trial.defaults()
	check(trial.valid(sample), "Valid practice defaults")
	for species in trial.TYPES:
		sample.foes[0].type = species
		check(trial.valid(sample), "Supported opponent " + species)
	sample.foes[0].level = 11
	check(not trial.valid(sample), "Reject out-of-range opponent")
	sample.foes.clear()
	check(not trial.valid(sample), "Reject empty lineup")
	press(_shell._title, "Start")
	await frames(12)
	await _start_valley_campaign("Practice QA")
	var leader: Node3D = _game.get_faction_leader(0)
	var site: Vector3 = _game.valley_layout.camp_position(0) + Vector3.FORWARD * 45.0
	var host: Node3D = _game.faction_controllers[0].spawn_building("GRAND_ARENA", site, 0.0, true)
	leader.global_position = host.arena_master.global_position + Vector3.BACK * 2
	_game.spatial_index.update_unit(leader)
	await frames(12)
	_game.gauntlet_stage = 7
	key(KEY_F9)
	await frames(4)
	var before := bytes_of(path)
	if not check(not before.is_empty(), "Real campaign save before practice"):
		return
	_check_retirement(before)
	var hp: float = leader.hp
	var old: String = leader.equipped_weapon_id
	var stock: Dictionary = _game.factions[0].stockpile.duplicate(true)
	key(KEY_E)
	await frames(3)
	if not check(_hud().dialogue() != null, "Interact opens the master"):
		return
	await screenshot("01-master")
	key(KEY_4)
	await frames(3)
	var page: Control = _hud().dialogue()
	if not check(is_instance_valid(page) and page.name == "SandboxBuilder", "Fourth reply opens practice"):
		return
	key(KEY_ESCAPE)
	await frames()
	check(_hud().dialogue() == null, "Escape releases campaign input")
	key(KEY_E)
	await frames()
	_hud().dialogue().reply_buttons[3].pressed.emit()
	await frames()
	page = _hud().dialogue()
	_choose(page, "Weapon", "OBSIDIAN_CLEAVER")
	_choose(page, "Mount", "BOAR")
	_choose(page, "Opponent", "WOLF")
	_choose(page, "Level", 6)
	await screenshot("02-loan")
	press(page, "Start practice")
	await frames(6)
	if not check(_game.is_testing_combat(), "Master route starts practice"):
		return
	var ride: Node = _game.player_controller._mounted_animal
	check(is_instance_valid(ride) and ride.animal_type == "BOAR", "Loaned boar is ridden")
	check(leader.equipped_weapon_id == "OBSIDIAN_CLEAVER", "Loaned weapon equipped")
	var wolf: Node = _game.arena_bout.opponent_nodes[0]
	check(wolf.animal_type == "WOLF" and wolf.unit_level == 6, "Selected wolf level")
	check(not _game.save_game() and not _game.load_game() and not _game.sleep_until_dawn().ok, "Campaign slot and sleep blocked during loan")
	check(not _game.equip_unit_weapon(leader, "UNARMED"), "Borrowed gear cannot enter stockpile")
	await screenshot("03-mounted")
	_game.forfeit_arena_bout()
	await frames(4)
	check(not is_instance_valid(ride) and not _game.player_controller.is_mounted(), "Mount removed on forfeit")
	check(leader.equipped_weapon_id == old and is_equal_approx(leader.hp, hp) and _game.gauntlet_stage == 7, "Gear, health and progress restored")
	check(_game.factions[0].stockpile == stock and bytes_of(path) == before, "Inventory and save unchanged")
	await _return_to_title("campaign")
	press(_shell._title, "Custom Battle")
	await frames(3)
	var builder: Control = _shell._page
	var previous: Dictionary = builder.setup.duplicate(true)
	click_at(button_in(builder, "Combat Test Sandbox").get_global_rect().get_center())
	await frames(3)
	key(KEY_ESCAPE)
	await frames(3)
	if not check(_shell._page != null and _shell._page.setup == previous, "Back retains both armies"):
		return
	press(_shell._page, "Combat Test Sandbox")
	await frames(3)
	page = _shell._page
	_choose(page, "Weapon", "HUNTING_BOW")
	check(page.find_children("Off-hand", "OptionButton", true, false)[0].disabled, "Two-handed weapon locks off-hand")
	_choose(page, "Weapon", "UNARMED")
	_choose(page, "Weapon", "STONE_SPEAR", 1)
	_choose(page, "Level", 8)
	_choose(page, "ChestArmor", "BONE_GUARD", 1)
	press(page, "+ Add")
	await frames()
	_choose(page, "Opponent", "TRICERATOPS")
	press(page, "+ Add")
	await frames()
	_choose(page, "Opponent", "BOAR")
	press(page, "Foe 1")
	await frames()
	await screenshot("04-builder")
	var chosen: Dictionary = page.config.duplicate(true)
	press(page, "Start practice")
	await wait_launch()
	if not check(_game.is_custom_battle() and _game.is_testing_combat(), "Title route uses isolated custom session"):
		return
	leader = _game.get_faction_leader(0)
	var enemies: Array = _game.arena_bout.opponent_nodes
	if not check(enemies.size() == 3, "Mixed 1v3"):
		return
	check(leader.get_equipped_weapon_id() == "UNARMED" and enemies[0].get_equipped_weapon_id() == "STONE_SPEAR" and enemies[0].unit_level == 8 and enemies[0].get_equipped_armor_id() == "BONE_GUARD", "Exact player and opponent kits")
	check(enemies[1].animal_type == "TRICERATOPS" and enemies[2].animal_type == "BOAR", "Chosen animals in order")
	key(KEY_F9)
	key(KEY_F10)
	await frames(3)
	check(bytes_of(path) == before and not _game.save_game() and not _game.load_game(), "Title hotkeys and API cannot alter campaign")
	await screenshot("05-ring")
	var first: Node = enemies[0]
	first.take_damage(99999.0, leader, 0)
	await frames(6)
	check(not is_instance_valid(first) and enemies.size() == 2 and _game.is_testing_combat(), "First knockout removes only the defeated fighter")
	for enemy in enemies:
		enemy.take_damage(99999.0, leader, 0)
	await frames(10)
	check(_game.arena_bout.get("verdict") == true and not _game.is_paused and _shell._battle_session._banner == null, "Winning hit remains live before verdict")
	await frames(155)
	var session: Node = _shell._battle_session
	if not check(is_instance_valid(session._banner), "Practice victory screen"):
		return
	await screenshot("06-result")
	press(session._banner, "Rematch")
	await frames(4)
	await wait_launch()
	check(_game.is_testing_combat() and _game.custom_battle.sandbox == chosen, "Rematch retains selections")
	var rival: Node = _game.arena_bout.opponent_nodes[0]
	_game.get_faction_leader(0).take_damage(99999.0, rival, 5)
	await frames(8)
	check(_game.arena_bout.get("verdict") == false and session._banner == null, "Knockout fall precedes results")
	await frames(155)
	check(session.results.get("winner") == 1 and not _game.is_paused and _game.get_faction_leader(0).has_meta("arena_down"), "Knockout ends rematch")
	press(session._banner, "Back to Builder")
	await frames(8)
	check(_shell._page != null and _shell._page.config == chosen, "Return to practice builder")
	press(_shell._page, "Back")
	await frames(3)
	press(_shell._page, "Back to Title")
	await frames(5)
	check(not _game.game_active and not _game.is_custom_battle() and bytes_of(path) == before, "Clean title teardown and unchanged bytes")
	press(_shell._title, "Continue")
	await wait_launch()
	check(_game.game_active and _game.gauntlet_stage == 7 and not _game.is_arena_bout_active(), "Continue restores original campaign")
	await _return_to_title("restored")


func _check_retirement(bytes: PackedByteArray) -> void:
	var save: Script = load("res://scripts/core/campaign_save.gd")
	var raw: Dictionary = JSON.parse_string(bytes.get_string_from_utf8())
	var legacy: Dictionary = raw.buildings.filter(func(b): return b.building_type == "GRAND_ARENA")[0].duplicate(true)
	legacy.building_type = "ARENA_PIT"
	var count: int = raw.buildings.size()
	raw.buildings.append(legacy)
	var stock: Dictionary = raw.factions["0"].resources.duplicate()
	var migrated: Dictionary = save.unpack(raw.duplicate(true))
	if not check(not migrated.is_empty() and migrated.buildings.size() == count, "Retire legacy plot and keep Grand Arena"):
		return
	var costs := {"wood": 24, "stone": 20, "bone": 8, "heartwood": 2}
	for key in costs:
		var paid: int = costs[key]
		check(is_equal_approx(migrated.factions[0].resources[key], float(stock.get(key, 0.0)) + paid), "Refund " + key)
	legacy.pos = [1, 2]
	check(save.unpack(raw).is_empty(), "Reject malformed retired plot before refund")
