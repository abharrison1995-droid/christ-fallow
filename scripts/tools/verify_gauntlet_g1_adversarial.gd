extends "res://scripts/tools/verify_q3c.gd"
## G1R: adversarial native route/lifecycle regression, no new combat system.
var mode: Script
var session: Node

func _enter() -> bool:
	press(_shell._title, "Gauntlet")
	await frames(3)
	press(_shell._page, "Enter the ring")
	await wait_launch()
	return check(mode.active(_game) and not _game.is_paused and _game.is_arena_bout_active(), "Fresh actual duel ready")

func _retry() -> bool:
	press(session._banner, "Retry")
	await frames(5)
	await wait_launch()
	return check(mode.active(_game) and not _game.is_paused and _game.is_arena_bout_active(), "Retry remounts actual duel")

func _result(expected: String) -> bool:
	for i in range(180):
		await process_frame
		if is_instance_valid(session._banner):break
	return check(is_instance_valid(session._banner) and session.results.get("gauntlet_result") == expected and _game.is_paused, "Single terminal result " + expected)

func _exercise() -> void:
	mode = load("res://scripts/core/gauntlet_review.gd")
	session = _shell._battle_session
	press(_shell._title, "Start")
	await frames(6)
	for extra in [{"gauntlet_result":"win"},{"gauntlet_fp":"bad"},{"gauntlet_attempt":9},{"seed":13},{"spectate":true}]:
		var invalid: Dictionary = mode.setup()
		invalid.merge(extra,true)
		check(not mode.valid(invalid) and not await session.launch(invalid), "Reject noncanonical G1 launch " + str(extra))
	check(not _game.game_active, "Rejected payloads never mount")
	# Gallery fixture can complete pipeline warmup synchronously. Exercise the real session's
	# explicitly owned hold before title release, not a synthetic pause variable.
	_shell._launching = true
	if not check(await session.launch(mode.setup()), "Native session launched before title release"):
		return
	check(_game.gauntlet_launch_hold and _game.is_paused, "Actual native launch hold observed")
	key(KEY_ESCAPE)
	key(_prefs.get_keybind("pause"))
	check(not _game.set_manual_pause(false), "Shared pause authority cannot release owned warmup hold")
	check(not _game.hud_controller._overlays.is_pause_visible(), "Warmup Escape and Pause cannot open pause overlay")
	var owner: int = session.generation()
	session.begin_gauntlet_play(owner-1)
	check(_game.gauntlet_launch_hold and _game.is_paused, "Stale launch continuation cannot release hold")
	while _game.is_pipeline_warmup_pending():
		await process_frame
	_shell._title.hide()
	_shell._launching = false
	session.begin_gauntlet_play(owner)
	await frames(4)
	if not check(mode.active(_game) and not _game.gauntlet_launch_hold and not _game.is_paused, "Only mounted launch owner releases hold"):
		return
	var hero: Node = _game.get_faction_leader(0)
	var rival: Node = _game.arena_bout.opponent_nodes[0]
	var pc: Node = _game.player_controller
	var hp: float = rival.hp
	var stones: int = _game.ammo.stones
	var thrown: bool = _game.tutorial_thrown
	var projectile_count: int = _game.projectiles_container.get_child_count()
	var start_key: int = _prefs.get_keybind("javelin")
	key(start_key)
	await frames(4)
	_prefs.set_keybind("javelin", KEY_F4)
	key(KEY_F4)
	_prefs.set_keybind("javelin", start_key)
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_DPAD_UP
	pad.pressed = true
	root.push_input(pad,true)
	pad = InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_DPAD_UP
	pad.pressed = false
	root.push_input(pad,true)
	_game.actor_attack(pc,"throw")
	pc._try_throw_javelin()
	check(not pc._spawn_throw(hero.global_position, rival.global_position, 1.0, 1.0, "PEBBLE"), "Last projectile authority rejects G1 ranged action")
	await frames(20)
	check(_game.ammo.stones == stones and rival.hp == hp and _game.projectiles_container.get_child_count() == projectile_count and _game.tutorial_thrown == thrown, "Native bound/rebound/pad/authority throw attempts consume nothing and damage nothing")
	key(_prefs.get_keybind("warhorn"))
	check(not _game.warhorn_active, "Irrelevant warhorn shortcut has no effect")
	check(not _game.hud_controller._javelin_label.text.contains("Throw Rock"), "Ranged prompt absent")
	await screenshot("g1r-melee-only")
	# Mere temporary fall at positive HP cannot end the duel.
	hero.knocked_down = true
	await frames(3)
	check(not _game.arena_bout.has("verdict"), "Soft knockdown alone not terminal")
	hero.knocked_down = false
	# Injected result into live launch dictionary is not arena authority.
	_game.custom_battle.gauntlet_result = "win"
	await frames(3)
	check(not is_instance_valid(session._banner), "Live custom setup dictionary cannot publish a verdict")
	_game.custom_battle.erase("gauntlet_result")
	hero.is_arena_combatant = false
	if not await _result("void"):return
	check(hero.has_meta("arena_finished") and rival.has_meta("arena_finished"), "Void closes actor damage authority")
	if not await _retry():return
	rival = _game.arena_bout.opponent_nodes[0]
	rival.get_parent().remove_child(rival)
	if not await _result("void"):return
	if not await _retry():return
	check(not is_instance_valid(rival), "Detached old rival disposed with owned session")
	# Explicit forfeit is an abandon, not a fabricated knockout.
	_game.forfeit_arena_bout()
	if not await _result("void"):return
	if not await _retry():return
	# Loss of controller during live bout must still offer functional Leave/Retry.
	pc = _game.player_controller
	pc.process_mode = Node.PROCESS_MODE_DISABLED
	if not await _result("void"):return
	if not await _retry():return
	# Detached and queued controller variants are different from merely disabled input.
	pc = _game.player_controller
	pc.get_parent().remove_child(pc)
	if not await _result("void"):return
	if not await _retry():return
	check(not is_instance_valid(pc), "Detached controller disposed with its native session")
	pc = _game.player_controller
	pc.queue_free()
	if not await _result("void"):return
	if not await _retry():return
	# A legitimate winner already latched cannot be rewritten by arena removal.
	hero = _game.get_faction_leader(0)
	rival = _game.arena_bout.opponent_nodes[0]
	rival.take_damage(99999.0,hero,0)
	await frames(4)
	check(_game.arena_bout.get("gauntlet_result") == "win", "Native win latched before abnormal fall interruption")
	var arena: Node = _game.arena_bout.arena
	arena.queue_free()
	if not await _result("win"):return
	press(session._banner,"Leave")
	await frames(10)
	check(not _game.game_active and not session.is_mounted() and not FileAccess.file_exists(_game.CAMPAIGN_SAVE_PATH), "Abnormal sequence disposes without campaign write")
