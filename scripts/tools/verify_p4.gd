extends "res://scripts/tools/verify_custom_battles.gd"
## Real campaign, release, recovery, save, borrowed bouts and six HUD sizes.
var trial: Script


func run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("FAIL Ammunition verifier needs isolated application data")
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
		print("P4 AMMUNITION VERIFICATION PASSED (", _passes, " checks)")
	quit(int(_failed))


func _exercise() -> void:
	press(_shell._title, "Start")
	await frames(12)
	await _start_valley_campaign("Shafts")
	var leader: Node3D = _game.get_faction_leader(0)
	var pc: Node = _game.player_controller
	pc.follow_window_focus = false
	leader.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id": "WOOD_SHIELD"})
	var supply: RefCounted = _game.ammo
	await frames(12)
	check(supply.spears == 4 and supply.stones == 12, "Starting bundle")
	await _matrix()
	await _closeup(leader, "four-close")
	# The close-up completes on frame_post_draw. Restore the gameplay camera
	# and return to normal input processing before dispatching a real key.
	await frames(2)
	key(_prefs.get_keybind("pov_toggle"))
	check(pc.is_first_person and not supply.rack.visible, "First person hides reserves on the same input")
	await frames(4)
	key(_prefs.get_keybind("pov_toggle"))
	check(not pc.is_first_person and supply.rack.visible, "Third person restores the rack immediately")
	await frames(5)
	_check_reserve(3)
	var button: Button = _hud()._pov_btn
	click_at(button.get_global_rect().get_center())
	await frames(3)
	check(pc.is_first_person and not supply.rack.visible, "POV button hides the same rack")
	key(_prefs.get_keybind("pov_toggle"))
	await frames(3)
	check(not pc.is_first_person, "POV key returns to third person")
	_check_reserve(3)
	key(KEY_F)
	check(pc.is_javelin_held() and supply.spears == 4, "Quick windup is free")
	leader.equip_loadout("WAR_CLUB")
	await frames(35)
	check(supply.spears == 4 and not pc.is_javelin_held(), "Swap cancels windup")
	leader.equip_loadout("STONE_SPEAR")
	for i in 4:
		pc._javelin_cd = 0.0
		key(KEY_F)
		for tick in 36:
			await physics_frame
		_check_reserve(maxi(0, 2 - i))
		check(supply.spears == 3 - i, "Quick throw %d" % (i + 1))
		var saved: Dictionary = supply.snapshot(_game.projectiles_container)
		check(saved.fallen.size() + saved.spears == 4, "Save accounts for airborne and landed shafts")
		if i == 0:
			await _card("three", "×3")
			await _closeup(leader, "three-close")
	check(leader.get_equipped_weapon_id() == "UNARMED", "Last spear leaves fists")
	await _card("empty", "×0")
	var stock: Dictionary = _game.factions[0].stockpile.duplicate(true)
	check(leader.get_equipment_id("equipped_weapon_id") == "STONE_SPEAR", "Armory retains depleted selection")
	check(_game.equip_unit_weapon(leader, "STONE_SPEAR") and supply.spears == 0 and stock == _game.factions[0].stockpile, "Reselecting empty gear neither charges nor refills")
	pc._javelin_cd = 0.0
	key(KEY_F)
	key(KEY_Y)
	await frames(6)
	check(not pc.held_shot.active() and not pc.is_javelin_held() and pc._javelin_cd == 0.0 and supply.stones == 12, "Empty refuses F and held without pebble fallback")
	leader.equip_loadout("WAR_CLUB")
	await _card("club", "")
	leader.equip_loadout("FLINT_JAVELIN")
	check(leader.empty_bundle(), "Javelins share depleted reserve")
	for tick in 360:
		if supply.drops.size() == 4:
			break
		await physics_frame
	if not check(supply.drops.size() == 4, "Four recoverable landings"):
		return
	if not check(_game.save_game(), "Save empty bundle with four drops"):
		return
	var save: Script = load("res://scripts/core/campaign_save.gd")
	var raw: Dictionary = JSON.parse_string(bytes_of(_game.CAMPAIGN_SAVE_PATH).get_string_from_utf8())
	var legacy := raw.duplicate(true)
	legacy.erase("ammunition")
	check(not save.unpack(legacy).is_empty(), "Legacy v5 lacks ammunition")
	for bad in [null, [], {}, {"spears": 5, "stones": 12, "fallen": []}, {"spears": 0.5, "stones": 12, "fallen": []},
			{"spears": 0, "stones": -1, "fallen": []}, {"spears": 1, "stones": true, "fallen": []},
			{"spears": 1, "stones": 3, "fallen": [[0, INF, 0]]}, {"spears": 1, "stones": 3, "fallen": [[0, 1]]}]:
		var damaged := raw.duplicate(true)
		damaged.ammunition = bad
		check(save.unpack(damaged).is_empty(), "Reject corrupt ammunition " + str(bad))
	if not check(_game.load_game(), "Reload P4 slot"):
		return
	await frames(8)
	supply = _game.ammo
	leader = _game.get_faction_leader(0)
	check(leader.empty_bundle() and supply.drops.size() == 4, "Restored selected weapon, empty reserve and drops")
	var spear: Node3D = supply.drops[0]
	Harness.place_unit(_game, leader, spear.global_position + Vector3.BACK)
	await frames(5)
	await screenshot("recover")
	spear = supply.nearest(_game, leader)
	if not check(is_instance_valid(spear), "Nearest landing in reach"):
		return
	key(KEY_E)
	check(supply.spears == 1 and supply.drops.size() == 3 and not spear.is_inside_tree(), "Interact recovers exactly one")
	check(leader.get_equipped_weapon_id() == "FLINT_JAVELIN", "Auto-ready selected javelin")
	await _card("recovered", "×1")
	leader.equip_loadout("RAWHIDE_SLING")
	for i in 12:
		pc._javelin_cd = 0.0
		key(KEY_F)
	await _card("sling", "×0")
	check(supply.stones == 0, "Quick pebbles consume the sling pouch")
	pc._javelin_cd = 0.0
	pc._begin_held_shot(Vector2.ZERO)
	key(KEY_F)
	check(not pc.held_shot.active() and pc._javelin_cd == 0.0, "Empty sling blocks held and quick")
	for id in ["pn:4", "pn:2"]:
		var pickup: Node3D = _game.world_node.player_node(id)
		Harness.place_unit(_game, leader, pickup.global_position)
		check(_game.harvest_player_node(id, leader, "HAND").ok, "Gather " + id)
	check(supply.stones == 4 and supply.spears == 2, "Replenished from loose stones and sticks")
	await _card("refill", "×4")
	leader.equip_loadout("STONE_SPEAR")
	await _bouts(leader)
	_check_drop_order(leader.global_position)


func _check_drop_order(origin: Vector3) -> void:
	var bundle = _game.Ammo.new()
	for i in bundle.MAX_DROPS:
		bundle._place(_game, origin + Vector3.RIGHT * i)
	var shot := Node3D.new()
	shot.set_script(load("res://scripts/entities/projectile_3d.gd"))
	_game.projectiles_container.add_child(shot)
	shot.set("recovery", bundle)
	shot.set("launch_site", origin + Vector3.RIGHT * 20)
	var saved: Dictionary = bundle.snapshot(_game.projectiles_container)
	_game.projectiles_container.remove_child(shot)
	shot.free()
	bundle.clear()
	var restored = _game.Ammo.new()
	restored.restore(_game, JSON.parse_string(JSON.stringify(saved)))
	check(restored.drops.size() == 16 and restored.drops.front().global_position.distance_to(origin + Vector3.RIGHT) < 0.01
		and restored.drops[14].global_position.distance_to(origin + Vector3.RIGHT * 15) < 0.01
		and restored.drops.back().global_position.distance_to(origin + Vector3.RIGHT * 20) < 0.01,
		"At capacity a saved flight replaces the oldest landing and restores last")
	restored._place(_game, origin + Vector3.RIGHT * 21)
	check(restored.drops.front().global_position.distance_to(origin + Vector3.RIGHT * 2) < 0.01
		and restored.drops[14].global_position.distance_to(origin + Vector3.RIGHT * 20) < 0.01,
		"The next landing preserves the paid flight")
	restored.clear()


func _check_reserve(expected: int) -> void:
	var rack: Node3D = _game.ammo.rack
	var visible := 0
	if is_instance_valid(rack):
		for shaft in rack.get_child(0).get_children():
			if shaft.is_visible_in_tree():
				visible += 1
	var old: Node3D = _game.player_controller.leader_unit._skinned_trial._skeleton.get_node_or_null("Back")
	check(visible == expected and (old == null or not old.is_visible_in_tree()), "Exactly %d visible reserves" % expected)


func _closeup(leader: Node3D, label: String) -> void:
	var observer := Camera3D.new()
	root.add_child(observer)
	observer.global_position = leader.global_position + leader.global_basis * Vector3(1.15, 1.6, 2.9)
	observer.look_at(leader.global_position + Vector3.UP * 1.1)
	observer.fov = 46.0
	observer.current = true
	await screenshot(label)
	_game.player_controller.camera.current = true
	root.remove_child(observer)
	observer.queue_free()


func _card(label: String, amount: String) -> void:
	var hud := _hud()
	await frames(5)
	var rect: Rect2 = hud._weapon_card.get_global_rect()
	var slab: Rect2 = hud._squad_bar.get_global_rect()
	check(hud._weapon_card.is_visible_in_tree() and rect.end.y <= slab.position.y and rect.position.y > 0 and absf(rect.end.x - slab.end.x) < 2, label + " above command strip")
	check(hud._ammo_label.text == amount and hud._ammo_label.visible == (amount != ""), label + " display " + amount)
	await screenshot(label)


func _matrix() -> void:
	for scale in [1.0, 1.1]:
		_prefs.set_value("ui_scale", scale)
		for size in [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]:
			root.size = size
			await frames(6)
			await _card("bundle-%d-%d" % [size.y, roundi(100 * scale)], "×4")
			check(root.get_texture().get_image().get_size() == size, "Rendered " + str(size))
			_check_reserve(3)
	root.size = Vector2i(1600, 900)
	_prefs.set_value("ui_scale", 1.0)
	await frames(5)


func _bouts(leader: Node3D) -> void:
	var rules: Script = load("res://scripts/core/arena_rules.gd")
	var site: Vector3 = _game.valley_layout.camp_position(0) + Vector3.FORWARD * 45.0
	var host: Node3D = _game.faction_controllers[0].spawn_building("GRAND_ARENA", site, 0.0, true)
	var saved: Dictionary = _game.ammo.snapshot()
	for mode in ["practice", "arena"]:
		_game.arena_cooldown = 0
		leader.global_position = host.arena_master.global_position + Vector3.BACK * 2
		_game.spatial_index.update_unit(leader)
		await frames(6)
		var config: Dictionary = trial.defaults()
		config.kit.equipped_weapon_id = "STONE_SPEAR"
		var ok: bool = rules.start_sandbox(_game, host, config) if mode == "practice" else rules.start_grand(_game, host, leader)
		if not check(ok, mode + " starts"):
			return
		if is_instance_valid(_game.arena_intro):
			_game.arena_intro.finish()
		await frames(6)
		await _card(mode, "×4")
		check(_game.ammo.drops.is_empty(), mode + " isolated")
		if mode == "arena":
			check(_game.save_game(), "Saving during the bout")
			var slot: Dictionary = JSON.parse_string(bytes_of(_game.CAMPAIGN_SAVE_PATH).get_string_from_utf8())
			check(slot.ammunition.spears == saved.spears and slot.ammunition.stones == saved.stones, "Save excludes loan")
		_game.ammo.spears = 2
		_game.ammo.stones = 1
		_game.forfeit_arena_bout()
		await frames(6)
		check(_game.ammo.snapshot() == saved, mode + " restores campaign ammunition")
