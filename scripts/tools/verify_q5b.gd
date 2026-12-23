extends "res://scripts/tools/verify_q5a.gd"

const Inventory = preload("res://scripts/core/chieftain_inventory.gd")
var drawer: Control
var hud: Control


func _run() -> void:
	if not Stroke.isolated_user_data():
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out = arg.trim_prefix("--out-dir=")
	_state = root.get_node("GameState")
	_mount()
	await process_frame
	if await _start(false):
		await _exercise()
	_unmount()
	await process_frame
	if _failures == 0:
		print("Q5B PACK VERIFICATION PASSED (%d checks)" % _checks)
	quit(int(_failures != 0))


func _button(key: String) -> Button:
	for b in drawer.find_children("*", "Button", true, false):
		if b.get_meta("drawer_focus", "") == "pack:" + key:
			return b
	return null


func _press(key: String) -> void:
	var button := _button(key)
	if _check(button != null and not button.disabled and button.is_visible_in_tree(), "Press " + key):
		button.pressed.emit()
	await _steps(3)


func _exercise() -> void:
	var pack: RefCounted = _state.chieftain_inventory
	hud = _state.hud_controller
	_pc.set_first_person(false)
	await _steps(4)
	_key(KEY_TAB)
	await _steps(3)
	hud._tribe_nav_links.PACK.pressed.emit()
	await _steps(4)
	drawer = hud._drawer_views.PACK
	_check(hud._active_tab == "PACK" and hud.blocks_world_input() and pack.stacks.is_empty(), "Hub opens empty pack")
	await _shot("01-empty")
	await _press("keep")
	_key(KEY_ESCAPE)
	await _steps(3)
	_check(not hud.blocks_world_input() and pack.keep_finds, "Escape releases controls and keeps preference")
	var plant := _node("pn:24")
	_shoo_ferals(plant.global_position)
	_place(_leader, plant.global_position)
	var fiber := _stock("fiber")
	_key(KEY_E)
	await _steps(4)
	_check(pack.stacks.size() == 1 and pack.stacks[0].amount == 4 and _stock("fiber") == fiber, "Personal flax has a single owner")
	var shared := _stock("food")
	var equipment: Dictionary = _state.factions[0].stockpile
	equipment.wooden_clubs = 1
	equipment.hide_tunic = 1
	_leader.hp = _leader.max_hp - 15
	_key(KEY_K)
	await _steps(4)
	await _press("take-food")
	await _press("take-food")
	_check(pack.stacks.size() == 2 and pack.stacks.back().amount == 10 and _stock("food") == shared - 10, "Stack two withdrawals")
	await _press("split")
	_check(pack.stacks.size() == 3 and pack.stacks.back().amount == 5, "Split keeps both halves")
	var health: float = _leader.hp
	await _press("eat")
	_check(_leader.hp >= health + 8 and pack.stacks[1].amount == 4, "Consume one ration")
	for key in ["wood", "stone", "flint", "hide", "bone", "wooden_clubs", "hide_tunic"]:
		await _press("take-" + key)
	await _press("slot1")
	var prefs := root.get_node("Preferences")
	for scale in [1.0, 1.1]:
		prefs.set_value("ui_scale", scale)
		for size in [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]:
			root.size = size
			await _steps(10)
			var bounds := root.get_visible_rect()
			_check(is_equal_approx(root.content_scale_factor, scale) and root.size == size and bounds.encloses(hud._drawer_panel.get_global_rect().grow(-1))
				and hud._drawer_scroll.get_global_rect().encloses(_button("all").get_global_rect().grow(-1)),
				"Panel and primary actions fit %s at %s" % [size, scale])
			await _shot("02-pack-%d-%d" % [size.x, roundi(scale * 100)])
	root.size = Vector2i(1600, 900)
	prefs.set_value("ui_scale", 1.0)
	await _press("slot9")
	await _shot("03-gear")
	await _press("equip")
	_check(_leader.get_equipped_armor_id() == "HIDE_TUNIC" and equipment.hide_tunic == 0, "Equip pack armour once")
	await _press("slot8")
	await _press("equip")
	_check(_leader.get_equipped_weapon_id() == "WOODEN_CLUB" and equipment.wooden_clubs == 0, "Equip pack weapon once")
	await _press("slot0")
	await _press("drop")
	_check(pack.drops.size() == 1 and _stock("fiber") == fiber, "Dropping creates a bundle without depositing")
	_key(KEY_K)
	await _steps(5)
	_place(_leader, pack.drops[0].node.global_position + Vector3.LEFT * 2.4)
	await _steps(12)
	await _shot("04-ground")
	var path := "user://pack.json"
	_check(_state.save_game(path), "Save pack with dropped bundle")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var legacy := raw.duplicate(true)
	legacy.erase("chieftain_inventory")
	_check(not Save.unpack(legacy).is_empty(), "Legacy v5 remains valid")
	var excessive := []
	excessive.resize(25)
	excessive.fill({"key": "wood", "amount": 1})
	for invalid in [null, [], {}, {"stacks": excessive}, {"stacks": [], "keep_finds": 1},
			{"stacks": [{"key": "faith", "amount": 1}]}, {"stacks": [{"key": "hide_tunic", "amount": 1.5}]},
			{"stacks": [{"key": "food", "amount": -1}]}, {"stacks": [{"key": "fake", "amount": 1}]},
			{"stacks": [], "drops": [{"key": "food", "amount": 1, "pos": [0, "bad", 0]}]}]:
		var broken := raw.duplicate(true)
		broken.chieftain_inventory = invalid
		_check(Save.unpack(broken).is_empty(), "Malformed pack rejected")
	_check(_state.load_game(path) and pack.keep_finds and pack.drops.size() == 1 and pack.stacks.size() == 7, "Warm load replaces pack")
	_unmount()
	await process_frame
	_mount()
	await process_frame
	_check(_state.load_game(path) and pack.keep_finds and pack.drops.size() == 1 and pack.stacks.size() == 7, "Cold load restores one bundle")
	_leader = _state.get_faction_leader(0)
	_shoo_ferals(_leader.global_position)
	await _steps(5)
	_key(KEY_E)
	await _steps(4)
	_check(pack.drops.is_empty() and pack.stacks.size() == 8 and not pack.recover(_state, _leader), "E recovers once")
	_state.faction_controllers[0].spawn_building("STORAGE_PIT", _leader.global_position + Vector3.RIGHT * 4)
	_key(KEY_K)
	await _steps(5)
	drawer = _state.hud_controller._drawer_views.PACK
	_check("Storage Mound" in _button("all").text, "Mound shares the tribal destination")
	await _shot("05-mound")
	await _press("all")
	_check(pack.stacks.is_empty() and _stock("fiber") == fiber + 4 and _stock("food") == shared - 1, "Deposit conserves stock")
	_key(KEY_ESCAPE)
	await _steps(3)
	_check(not _state.hud_controller.blocks_world_input(), "World control resumes after deposit")
	var flint := _stock("flint")
	var cave: Node = _state.world_node.cave_expedition
	cave._collect_flint(_leader)
	cave._collect_flint(_leader)
	_check(pack.stacks.size() == 1 and pack.stacks.front().amount == 8 and _stock("flint") == flint, "Hollow Jaw seam pays once into pack")
	_check(pack.act(_state, 0, "deposit") and _stock("flint") == flint + 8, "Single stack transfer")
	var stock: Dictionary = _state.factions[0].stockpile
	stock.bone_helms = 1
	_check(pack.withdraw(_state, "bone_helms", 1) and not pack.act(_state, 0, "equip")
		and stock.bone_helms == 0 and pack.stacks[0].amount == 1, "Tier refusal rolls back equipment exchange")
	_check(pack.deposit_all(_state) and stock.bone_helms == 1, "Deposit returns unequipped gear")
	var food := _stock("food")
	for animal in _state.wildlife_container.get_children():
		if not animal.is_dead and animal.owner_faction < 0 and not animal.is_boss:
			animal._die(_leader, 0)
			break
	_check(not pack.stacks.is_empty() and _stock("food") == food, "Hunter keeps personal wildlife yields")
	pack.deposit_all(_state)
	var raider := CharacterBody3D.new()
	raider.set_script(load("res://scripts/entities/human_unit.gd"))
	_state.units_container.add_child(raider)
	raider.setup({"faction_id": 5, "pos": _leader.global_position + Vector3.RIGHT * 3,
		"lineage": Data.Lineage.CAVEMAN, "role": Data.Role.WARRIOR, "is_caveman": true,
		"is_raiding": true, "warrior_class": Data.WarriorClass.BRUTE})
	var captured: int = _state.factions[0].captured_cavemen
	food = _stock("food")
	raider._die(_leader, 0)
	_check(pack.stacks.size() == 2 and pack.stacks[0].amount == 5 and pack.stacks[1].amount == 2
		and _stock("food") == food and _state.factions[0].captured_cavemen == captured + 1, "Raid loot goes to pack and captive stays with tribe")
	pack.deposit_all(_state)
	for i in Inventory.SLOTS:
		pack._store("stone", Inventory.STACK)
	var wood := _stock("wood")
	_check(not pack.withdraw(_state, "wood", 1) and not pack.act(_state, 0, "split") and _stock("wood") == wood,
		"Full pack refuses withdrawal and split")
	pack.receive(_state, _leader, "wood", 1.25)
	_check(_stock("wood") == wood + 1.25 and pack.stacks.size() == Inventory.SLOTS, "Overflow credits tribe once")
	_check(not pack.withdraw(_state, "wood", -1) and not pack.withdraw(_state, "food", 0), "Reject negative and zero withdrawals")
	_check(not Inventory.valid({"stacks": [], "drops": [{"key": "food", "amount": 1, "pos": [3050, 0, 0]}]})
		and not Inventory.valid({"stacks": [{"key": "wood", "amount": INF}]}), "Reject out of world and nonfinite values")
