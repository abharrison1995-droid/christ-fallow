extends "res://scripts/tools/verify_q3c.gd"
## G1 native title/session/terminal lifecycle. Terminal damage fixtures are not proof of contact feel.
var mode: Script

func _exercise() -> void:
	mode = load("res://scripts/core/gauntlet_review.gd")
	var path: String = _game.CAMPAIGN_SAVE_PATH
	if not check(not FileAccess.file_exists(path), "Empty isolated campaign slot"):
		return
	press(_shell._title, "Start")
	await frames(10)
	if not mode.enabled():
		check(button_in(_shell._title, "Gauntlet") == null, "Flag-off title unchanged")
		check(not await _shell._battle_session.launch(mode.setup()), "Flag-off route refuses entry")
		return
	check(mode.valid(mode.setup()), "Exact one-duel G1 setup accepted")
	var invalid: Dictionary = mode.setup()
	invalid.sandbox.kit.equipped_weapon_id = "WAR_CLUB"
	check(not mode.valid(invalid) and not await _shell._battle_session.launch(invalid), "Armed setup refused")
	await _start_valley_campaign("Ochre Ring QA")
	_game.gauntlet_stage = 7
	# Explicit nonzero campaign stock fixture; title practice must not mutate it.
	_game.factions[0].stockpile.wooden_clubs = 3
	_game.factions[0].stockpile.deer_saddles = 1
	key(KEY_F9)
	await frames(8)
	var before := bytes_of(path)
	if not check(not before.is_empty(), "Real campaign save present"):
		return
	var modified := FileAccess.get_modified_time(path)
	var saved_stock: Dictionary = _game.factions[0].stockpile.duplicate(true)
	# Native campaign load adds missing OPTIONAL_STOCKPILE_FIELDS as zero.
	for field in load("res://scripts/core/campaign_save.gd").OPTIONAL_STOCKPILE_FIELDS:
		if not saved_stock.has(field):
			saved_stock[field] = 0
	await _return_to_title("campaign")
	await screenshot("g1-01-title")
	press(_shell._title, "Gauntlet")
	await frames(6)
	if not check(is_instance_valid(_shell._page) and button_in(_shell._page, "Enter the ring") != null, "Native title opens Ochre Ring"):
		return
	await screenshot("g1-02-entry")
	key(KEY_ESCAPE)
	await frames(4)
	check(_shell._page == null and button_in(_shell._title, "Gauntlet").has_focus(), "Escape back restores Gauntlet focus")
	press(_shell._title, "Gauntlet")
	await frames(3)
	press(_shell._page, "Enter the ring")
	await wait_launch()
	if not check(mode.active(_game) and not _game.is_paused and _game.is_testing_combat(), "One native duel launched and warmup released"):
		return
	var session: Node = _shell._battle_session
	var first := _snapshot_duel()
	if not check(not first.is_empty(), "Exact one fighter per side, both unarmed"):
		return
	check(_game.custom_battle.gauntlet_attempt == 1, "Attempt starts at one")
	var hero: Node = _game.get_faction_leader(0)
	var rival: Node = _game.arena_bout.opponent_nodes[0]
	var pc: Node = _game.player_controller
	key(KEY_F9)
	key(KEY_F10)
	await frames(2)
	check(not _game.save_game() and not _game.load_game() and bytes_of(path) == before, "Campaign reads/writes refused in separate run")
	pc.set_first_person(true)
	await frames(4)
	await screenshot("g1-03-fp")
	pc.set_first_person(false)
	await frames(4)
	await screenshot("g1-04-tp")
	# Lifecycle-only explicit terminal damage; baseline contact tests separately below.
	rival.take_damage(99999.0, hero, 0)
	await frames(8)
	check(_game.arena_bout.get("gauntlet_result", "") == "win" and session._banner == null, "Live victory fall before verdict")
	await frames(155)
	if not check(session.results.get("gauntlet_result", "") == "win" and is_instance_valid(session._banner), "Win presents exclusive result"):
		return
	await screenshot("g1-05-win")
	check(_game.is_paused and not pc.is_first_person, "Result freezes disposable game and keeps reduced motion view")
	var retry := button_in(session._banner, "Retry")
	var leave := button_in(session._banner, "Leave")
	check(retry != null and leave != null and retry.has_focus(), "Retry focused, Retry and Leave only")
	retry.pressed.emit()
	leave.pressed.emit()
	await frames(4)
	await wait_launch()
	if not check(mode.active(_game) and _game.custom_battle.gauntlet_attempt == 2, "Double action cannot also leave new attempt"):
		return
	check(_snapshot_duel() == first, "Retry matches player/rival base stats and kit")
	hero = _game.get_faction_leader(0)
	rival = _game.arena_bout.opponent_nodes[0]
	pc = _game.player_controller
	pc.set_first_person(true)
	await frames(3)
	hero.take_damage(99999.0, rival, 5)
	await frames(8)
	check(_game.arena_bout.get("gauntlet_result", "") == "loss" and session._banner == null, "Loss remains live before verdict")
	await frames(155)
	if not check(session.results.get("gauntlet_result", "") == "loss", "Loss not scored as win"):
		return
	check(pc.is_first_person, "Reduced motion avoids forced camera change")
	await screenshot("g1-06-loss")
	press(session._banner, "Retry")
	await frames(4)
	await wait_launch()
	if not check(mode.active(_game) and _game.player_controller.is_first_person, "Retry restores chosen POV"):
		return
	hero = _game.get_faction_leader(0)
	rival = _game.arena_bout.opponent_nodes[0]
	# Same-tick actual native down-state fixture: controls the ordering, no outcome mutation.
	rival.take_damage(99999.0, hero, 0)
	hero.take_damage(99999.0, rival, 5)
	# Native damage may exclude a just-downed attacker; require the fixture to actually set both.
	if hero.is_arena_combatant:
		hero.hp = 1.0
		hero.arena_recovery_remaining = 1.0
	await frames(8)
	check(_game.arena_bout.get("gauntlet_result", "") == "draw", "Same-tick two terminal states draw")
	await frames(155)
	if not check(session.results.get("gauntlet_result", "") == "draw", "Draw has distinct result"):
		return
	await screenshot("g1-07-draw")
	press(session._banner, "Retry")
	await frames(4)
	await wait_launch()
	if not check(mode.active(_game), "Draw retry clean"):
		return
	rival = _game.arena_bout.opponent_nodes[0]
	rival.queue_free()
	await frames(8)
	if not check(session.results.get("gauntlet_result", "") == "void", "Missing opponent void, never free win"):
		return
	await screenshot("g1-08-void")
	press(session._banner, "Leave")
	await frames(12)
	check(not _game.game_active and not _game.is_custom_battle() and not session.is_mounted() and _game.arena_bout.is_empty(), "Return disposes isolated arena and actors")
	check(bytes_of(path) == before and FileAccess.get_modified_time(path) == modified, "Save bytes and timestamp unchanged")
	press(_shell._title, "Gauntlet")
	await frames(3)
	press(_shell._page, "Enter the ring")
	await wait_launch()
	if not check(mode.active(_game) and _game.custom_battle.gauntlet_attempt==1, "Fresh run resets attempt history"):
		return
	await _return_to_title("Live uncompleted duel")
	check(not _game.game_active and not session.is_mounted() and bytes_of(path)==before and FileAccess.get_modified_time(path)==modified, "Early native pause-to-title exit leaves campaign bytes and timestamp intact")
	press(_shell._title, "Continue")
	await wait_launch()
	check(_game.game_active and _game.gauntlet_stage == 7 and not _game.is_arena_bout_active(), "Campaign progression continues unchanged")
	print("G1 saved stock ", saved_stock, " resumed ", _game.factions[0].stockpile)
	check(_game.factions[0].stockpile == saved_stock, "Campaign gear stock unchanged after native optional-zero migration")
	await _return_to_title("restored")

func _snapshot_duel() -> Dictionary:
	var c: Array = _game.arena_bout.get("combatant_ids", [])
	var opponents: Array = _game.arena_bout.get("opponent_nodes", [])
	if c.size() != 1 or opponents.size() != 1:
		return {}
	var hero: Node = _game.get_faction_leader(0)
	var rival: Node = opponents[0]
	var snapshot := {}
	for actor in [hero, rival]:
		if not is_instance_valid(actor) or actor.unit_level != 1:
			return {}
		var current := {}
		for field in mode.kit():
			if actor.get(field) != mode.kit()[field]:
				return {}
			current[field] = actor.get(field)
		for field in ["base_hp_stat", "base_melee_stat", "base_ranged_stat", "max_hp", "melee_rank", "ranged_rank"]:
			current[field] = actor.get(field)
		snapshot["hero" if actor == hero else "rival"] = current
	return snapshot
