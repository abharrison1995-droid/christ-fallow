extends SceneTree
## Jobs 19–21 (B0–B5). Real title, builder, combat, spectator and campaign round trips.
## Forward+ with isolated APPDATA. Run through run-case.ps1; pass --out-dir for the captures.
##
## B0: a real campaign save and the Preferences file keep their bytes through two custom battles
## (entered by keyboard and by mouse); every refused action fails by hotkey and by API; every
## disabled system stays off; Return to Title cleans up; Continue loads the untouched campaign;
## and a fresh New Game after a battle starts like the first one.
## B1: table checks of gear, class, preset and Chieftain costs.
## B2: a property sweep of random fill against an independent reference and a brute force.
##
## Scripts that reference autoloads are loaded at run time so the autoloads exist first.

var _game: Node
var _data: Node
var _prefs: Node
var _shell: Node
var _BP: GDScript
var _Fill: GDScript
var _failed := false
var _passes := 0
var _screens := false
var _out := ""
var _logs: Array[String] = []


func _initialize() -> void:
	run.call_deferred()


func check(value: bool, caption: String) -> bool:
	if value:
		_passes += 1
		print("PASS ", caption)
	else:
		push_error("FAIL " + caption)
		_failed = true
	return value


func frames(count: int = 2) -> void:
	for frame in range(count):
		await process_frame


func screenshot(file_name: String) -> void:
	if not _screens:
		return
	await frames()
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	check(img.save_png(_out.path_join(file_name + ".png")) == OK, "capture " + file_name + " " + str(img.get_size()))


func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event, true)
	event = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	root.push_input(event, true)


func click_at(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	root.push_input(motion, true)
	var event := InputEventMouseButton.new()
	event.position = pos
	event.global_position = pos
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)
	event = InputEventMouseButton.new()
	event.position = pos
	event.global_position = pos
	event.button_index = MOUSE_BUTTON_LEFT
	root.push_input(event, true)


func button_in(scope: Node, label: String) -> Button:
	if scope == null:
		return null
	for node in scope.find_children("*", "Button", true, false):
		if node.text.to_lower() == label.to_lower() and node.is_visible_in_tree() and not node.disabled:
			return node
	return null


func press(scope: Node, label: String) -> void:
	var button := button_in(scope, label)
	check(button != null, "action " + label)
	if button != null:
		button.grab_focus()
		key(KEY_ENTER)


func wait_launch() -> void:
	var deadline := Time.get_ticks_msec() + 180000
	while _shell._launching and Time.get_ticks_msec() < deadline:
		await process_frame
	await frames(12)


func bytes_of(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()


func run() -> void:
	_game = root.get_node("GameState")
	_data = root.get_node("GameData")
	_prefs = root.get_node("Preferences")
	_BP = load("res://scripts/core/battle_points.gd")
	_Fill = load("res://scripts/core/battle_fill.gd")
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out-dir="):
			_out = argument.trim_prefix("--out-dir=")
	if not _out.is_empty() and (not _out.is_absolute_path() or DirAccess.make_dir_recursive_absolute(_out) != OK):
		push_error("Pass a writable absolute --out-dir.")
		quit(1)
		return
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Set APPDATA and CHRIST_FALLOW_QA_APPDATA to an isolated writable directory.")
		quit(1)
		return
	_screens = not _out.is_empty() and DisplayServer.get_name() != "headless"
	print("QA user directory: ", OS.get_user_data_dir())
	if FileAccess.file_exists(_game.CAMPAIGN_SAVE_PATH):
		push_error("The check needs an empty campaign slot.")
		quit(1)
		return
	_game.notification_pushed.connect(func(message: String, _severity: String) -> void: _logs.append(message))
	check(_game.session_kind == "campaign" and not _game.is_custom_battle() and _game.custom_battle.is_empty(),
		"GameState starts in the campaign session")

	_check_points()
	_check_fill_brute_force()
	_check_fill_sweep()
	await _check_session()

	print("Custom battles checks: %d passed" % _passes)
	if _failed:
		print("VERIFICATION FAILED")
		quit(1)
	else:
		print("VERIFICATION PASSED (%d checks)" % _passes)
		quit(0)


# --- B1: the points model ---------------------------------------------------------------------

const GEAR_EXPECTED := {
	"equipped_weapon_id": {"WOODEN_CLUB": 5, "STONE_SPEAR": 10, "FLINT_DIRK": 5, "HUNTING_BOW": 10, "WAR_CLUB": 10,
		"CRUDE_JAVELIN": 5, "FLINT_JAVELIN": 5, "ANIMAL_TOOTH_JAVELIN": 15,
		"DINO_TOOTH_JAVELIN": 30, "LEAF_SLING": 5, "REINFORCED_SLING": 15,
		"BARBED_JAVELIN": 10, "RAWHIDE_SLING": 5, "GREAT_SPEAR": 15, "OBSIDIAN_CLEAVER": 25,
		"CRUDE_SPEAR": 5, "ANIMAL_TOOTH_SPEAR": 15, "DINO_TOOTH_SPEAR": 30,
		"CRUDE_CLUB": 5, "STONE_CLUB": 10, "BARBED_BONE_CLUB": 30,
		"CRUDE_KNIFE": 5,
		"CRAFTED_FLINT_KNIFE": 15,
		"BONE_KNIFE": 15,
		"OBSIDIAN_KNIFE": 20,
		"CRUDE_CLEAVER": 5,
		"FLINT_CLEAVER": 10,
		"CRAFTED_FLINT_CLEAVER": 15,
		"BONE_CLEAVER": 15},
	"equipped_offhand_id": {"NONE": 0, "WOOD_SHIELD": 5, "HIDE_BUCKLER": 10, "BONE_SHIELD": 20},
	"equipped_head_id": {"NONE": 0, "HIDE_HOOD": 5, "BONE_HELM": 10, "OBSIDIAN_HELM": 25},
	"equipped_armor_id": {"NONE": 0, "HIDE_TUNIC": 5, "BONE_GUARD": 10, "PELT_MANTLE": 15, "OBSIDIAN_PLATE": 30},
	"equipped_legs_id": {"NONE": 0, "HIDE_LEGGINGS": 5, "BONE_GREAVES": 15, "OBSIDIAN_GREAVES": 25},
	"equipped_feet_id": {"NONE": 0, "HIDE_WRAPS": 5, "PELT_BOOTS": 10, "RIDGE_STRIDERS": 15},
}
## Preset costs T0-T3 by class: SPEARMAN, KNIFE_RAIDER, ARCHER, BRUTE, JAVELINEER, SLINGER.
const PRESET_EXPECTED := {
	"SPEARMAN": [50, 60, 100, 190],
	"KNIFE_RAIDER": [35, 50, 85, 160],
	"ARCHER": [45, 60, 100, 175],
	"BRUTE": [45, 55, 100, 190],
	"JAVELINEER": [50, 60, 100, 185],
	"SLINGER": [30, 45, 80, 150],
}
const CHIEFTAIN_EXPECTED := [0, 20, 55, 155]


## The tribesman upgrade kits as GameState.can_upgrade_tribesman_gear() built them before Job 19.
func _legacy_upgrade_kit(warrior_class: int, tier: int) -> Dictionary:
	var weapon_id: String = _data.resolve_default_weapon_id(_data.Role.WARRIOR, warrior_class, false, false)
	if warrior_class == _data.WarriorClass.BRUTE:
		weapon_id = ["WOODEN_CLUB", "WAR_CLUB", "OBSIDIAN_CLEAVER"][tier - 1]
	elif warrior_class == _data.WarriorClass.SPEARMAN and tier == 3:
		weapon_id = "GREAT_SPEAR"
	var shielded: bool = _data.resolve_offhand_id(weapon_id, "") == "HIDE_BUCKLER"
	return {
		"equipped_weapon_id": weapon_id,
		"equipped_offhand_id": ["WOOD_SHIELD", "HIDE_BUCKLER", "BONE_SHIELD"][tier - 1] if shielded else "NONE",
		"equipped_head_id": ["NONE", "BONE_HELM", "OBSIDIAN_HELM"][tier - 1],
		"equipped_armor_id": ["HIDE_TUNIC", "BONE_GUARD", "OBSIDIAN_PLATE"][tier - 1],
		"equipped_legs_id": ["NONE", "HIDE_LEGGINGS", "OBSIDIAN_GREAVES"][tier - 1],
		"equipped_feet_id": ["HIDE_WRAPS", "PELT_BOOTS", "RIDGE_STRIDERS"][tier - 1],
	}


func _check_points() -> void:
	var gear_ok := true
	var bad := PackedStringArray()
	for slot: String in GEAR_EXPECTED:
		var expected: Dictionary = GEAR_EXPECTED[slot]
		var legal: Array = _BP.legal_items(slot, -1, true)
		for item_id: String in expected:
			var cost: int = _BP.gear_cost(slot, item_id)
			if cost != int(expected[item_id]) or (item_id != "NONE" and cost % int(_BP.POINT_STEP) != 0):
				gear_ok = false
				bad.append("%s=%d" % [item_id, cost])
		for item_id: Variant in legal:
			if not expected.has(str(item_id)):
				gear_ok = false
				bad.append("unexpected legal %s" % str(item_id))
		if legal.size() != expected.size() - (0 if slot != "equipped_weapon_id" else 0):
			gear_ok = false
			bad.append("%s legal %d" % [slot, legal.size()])
	check(gear_ok, "B1 gear costs match the table for every legal item in the six slots %s" % ", ".join(bad))
	check(_BP.gear_cost("equipped_offhand_id", "TORCH") == -1 and _BP.gear_cost("equipped_weapon_id", "UNARMED") == -1
		and _BP.gear_cost("equipped_weapon_id", "DEEP_SHIV") == -1 and _BP.gear_cost("equipped_weapon_id", "NOT_AN_ITEM") == -1
		and _BP.gear_cost("equipped_tail_id", "NONE") == 0,
		"B1 the loaned torch, fists, uncraftable rival gear and unknown items are not for sale")
	var archer := ",".join(PackedStringArray(_BP.legal_items("equipped_weapon_id", _data.WarriorClass.ARCHER)))
	var brute := ",".join(PackedStringArray(_BP.legal_items("equipped_weapon_id", _data.WarriorClass.BRUTE)))
	var spearman := ",".join(PackedStringArray(_BP.legal_items("equipped_weapon_id", _data.WarriorClass.SPEARMAN)))
	check(archer == "WOODEN_CLUB,HUNTING_BOW" and brute == "WOODEN_CLUB,WAR_CLUB,OBSIDIAN_CLEAVER,CRUDE_CLUB,STONE_CLUB,BARBED_BONE_CLUB,CRUDE_CLEAVER,FLINT_CLEAVER,CRAFTED_FLINT_CLEAVER,BONE_CLEAVER"
		and spearman == "WOODEN_CLUB,GREAT_SPEAR,STONE_SPEAR,CRUDE_SPEAR,ANIMAL_TOOTH_SPEAR,DINO_TOOTH_SPEAR",
		"B1 a warrior's weapon must be his class's or the classless Wooden Club (%s | %s | %s)" % [archer, brute, spearman])
	check(_BP.level_factor_pct(1, 0) == 100 and _BP.level_factor_pct(2, 1) == 120 and _BP.level_factor_pct(4, 2) == 150
		and _BP.level_factor_pct(7, 4) == 200 and _BP.level_factor_pct(99, 99) == 240 and _BP.level_factor_pct(-3, -1) == 100,
		"B1 the level and rank factor is 100% + 10 per level above 1 + 10 per rank, clamped to level 1-10 and rank 0-5")
	check(_BP.class_cost(_data.WarriorClass.SPEARMAN) == 30 and _BP.class_cost(_data.WarriorClass.ARCHER, 4, 2) == 55
		and _BP.class_cost(_data.WarriorClass.SLINGER, 4, 2) == 40 and _BP.class_cost(_data.WarriorClass.SPEARMAN, 10, 5) == 70
		and _BP.class_cost(99) == -1,
		"B1 class base cost x factor rounds to the nearest 5 points")
	var presets_ok := true
	var kits_ok := true
	var preset_text := PackedStringArray()
	for warrior_class: int in _BP.CLASS_KEYS:
		var class_key: String = _BP.CLASS_KEYS[warrior_class]
		var costs := PackedStringArray()
		for tier in range(4):
			var entry: Dictionary = _BP.preset(warrior_class, tier)
			costs.append(str(entry["cost"]))
			if int(entry["cost"]) != int((PRESET_EXPECTED[class_key] as Array)[tier]) or entry["id"] != "%s_T%d" % [class_key, tier]:
				presets_ok = false
			if int(entry["cost"]) != _BP.class_cost(warrior_class, int(entry["level"]), int(entry["rank"])) + _BP.kit_cost(entry["kit"]):
				presets_ok = false
			if tier > 0 and JSON.stringify(entry["kit"], "", true) != JSON.stringify(_legacy_upgrade_kit(warrior_class, tier), "", true):
				kits_ok = false
			if int(entry["level"]) != [1, 2, 4, 7][tier] or int(entry["rank"]) != [0, 1, 2, 4][tier]:
				presets_ok = false
		preset_text.append("%s %s" % [class_key, "/".join(costs)])
	check(presets_ok, "B1 preset costs T0-T3: %s" % "; ".join(preset_text))
	check(kits_ok, "B1 presets T1-T3 are exactly the tribesman gear upgrade kits")
	var t0: Dictionary = _BP.preset(_data.WarriorClass.SPEARMAN, 0)
	check(t0["kit"]["equipped_weapon_id"] == "STONE_SPEAR" and t0["kit"]["equipped_offhand_id"] == "HIDE_BUCKLER"
		and t0["kit"]["equipped_armor_id"] == "NONE" and (_BP.preset(_data.WarriorClass.ARCHER, 0)["kit"] as Dictionary)["equipped_offhand_id"] == "NONE",
		"B1 T0 is a fresh warrior with the class's default weapon and its default off-hand")
	check(_BP.roster().size() == 24 and _BP.chieftain_presets().size() == 4, "B1 the roster has 6 classes x 4 tiers and 4 Chieftain presets")
	var chiefs_ok := true
	var chief_text := PackedStringArray()
	for tier in range(4):
		var chief: Dictionary = _BP.chieftain_preset(tier)
		chief_text.append(str(chief["cost"]))
		chiefs_ok = chiefs_ok and int(chief["cost"]) == int(CHIEFTAIN_EXPECTED[tier])
	check(chiefs_ok, "B1 Chieftain presets cost %s" % "/".join(chief_text))
	var basic: Dictionary = _BP.chieftain_basic_kit()
	check(_BP.chieftain_cost(1, 0, basic) == 0 and basic["equipped_weapon_id"] == "GREAT_SPEAR" and basic["equipped_offhand_id"] == "HIDE_BUCKLER",
		"B1 the basic Chieftain (level 1, Great-Spear and buckler) is free")
	var club_kit := basic.duplicate()
	club_kit["equipped_weapon_id"] = "WAR_CLUB"
	club_kit["equipped_offhand_id"] = "NONE"
	check(_BP.chieftain_cost(1, 0, club_kit) == 10 and _BP.chieftain_cost(2, 0, basic) == 5 and _BP.chieftain_cost(1, 1, basic) == 5,
		"B1 only Chieftain upgrades cost: a changed slot pays its gear cost and levels pay the factor")
	var bad_kit: Dictionary = _BP.tier_kit(_data.WarriorClass.KNIFE_RAIDER, 1)
	bad_kit["equipped_offhand_id"] = "HIDE_BUCKLER"
	var wrong_class: Dictionary = _BP.tier_kit(_data.WarriorClass.ARCHER, 0)
	wrong_class["equipped_weapon_id"] = "STONE_SPEAR"
	check(_BP.unit_cost(_data.WarriorClass.KNIFE_RAIDER, 2, 1, bad_kit) == -1 and _BP.unit_cost(_data.WarriorClass.ARCHER, 1, 0, wrong_class) == -1,
		"B1 illegal kits (a shield with twin dirks, a spear on an archer) have no cost")
	check(_BP.army_cost({"chieftain_tier": 1, "counts": {"SPEARMAN_T0": 2, "SLINGER_T3": 1}}) == 20 + 100 + 150
		and _BP.army_cost({"chieftain_tier": 0, "counts": {"NOT_A_UNIT": 1}}) == -1
		and _BP.army_cost({"chieftain_tier": 0, "counts": {"SLINGER_T0": 31}}) == -1,
		"B1 army cost sums the Chieftain and every warrior, refusing unknown presets and armies over 30")
	check(_BP.DEFAULT_CAP == 600 and _BP.MAX_CAP == 3000 and _BP.clamp_cap(5000) == 3000 and _BP.clamp_cap(-5) == 0
		and _BP.MAX_ARMY_UNITS == 30, "B1 provisional default cap 600, maximum cap 3000, 30 warriors a side")


# --- B2: random fill ------------------------------------------------------------------------

func _key(result: Dictionary) -> String:
	return "%s|%s" % [str(result.get("chieftain_id", "")), JSON.stringify(result.get("counts", {}), "", true)]


## Independent reference: the fewest warriors that spend exactly c steps, then the best Chieftain fit.
func _reference_best(cap: int, max_units: int, unit_costs: Array, chief_costs: Array, step: int) -> int:
	var width := cap / step + 1
	var fewest := PackedInt32Array()
	fewest.resize(width)
	fewest.fill(1 << 30)
	fewest[0] = 0
	for c in range(1, width):
		for cost: int in unit_costs:
			var w: int = cost / step
			if w <= c and fewest[c - w] + 1 < fewest[c]:
				fewest[c] = fewest[c - w] + 1
	var best := -1
	for chief_cost: int in chief_costs:
		var wc: int = chief_cost / step
		for c in range(width - 1, wc - 1, -1):
			if fewest[c - wc] <= max_units:
				best = maxi(best, c)
				break
	return -1 if best < 0 else best * step


## Every army of a small problem: returns {"best": spend, "armies": count of armies at that spend}.
func _brute_force(cap: int, max_units: int, units: Array, chiefs: Array) -> Dictionary:
	var spends: Array[int] = []
	_enumerate(units, 0, max_units, cap, 0, spends)
	var best := -1
	var count := 0
	for chief: Dictionary in chiefs:
		for spent: int in spends:
			var total: int = spent + int(chief["cost"])
			if total > cap:
				continue
			if total > best:
				best = total
				count = 0
			if total == best:
				count += 1
	return {"best": best, "armies": count}


func _enumerate(units: Array, index: int, units_left: int, budget: int, spent: int, out: Array[int]) -> void:
	if index == units.size():
		out.append(spent)
		return
	var cost: int = int((units[index] as Dictionary)["cost"])
	var count := 0
	while count <= units_left and count * cost <= budget:
		_enumerate(units, index + 1, units_left - count, budget - count * cost, spent + count * cost, out)
		count += 1


func _check_fill_brute_force() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 190019
	var trials := 220
	var optimal := 0
	var within := 0
	var reference_agrees := 0
	var alternatives_agree := 0
	var rerolls_differ := 0
	var alternative_cases := 0
	var deterministic := 0
	var sums := 0
	for trial in range(trials):
		var units: Array = []
		for i in range(rng.randi_range(0, 5)):
			units.append({"id": "U%d" % i, "cost": rng.randi_range(1, 12)})
		var chiefs: Array = []
		for t in range(rng.randi_range(1, 3)):
			chiefs.append({"id": "C%d" % t, "tier": t, "cost": rng.randi_range(0, 6)})
		var max_units := rng.randi_range(0, 5)
		var cap := rng.randi_range(0, 32)
		var options := {"roster": units, "chieftains": chiefs, "max_units": max_units, "step": 1}
		var truth := _brute_force(cap, max_units, units, chiefs)
		var unit_costs: Array = units.map(func(u: Dictionary) -> int: return int(u["cost"]))
		var chief_costs: Array = chiefs.map(func(c: Dictionary) -> int: return int(c["cost"]))
		if _reference_best(cap, max_units, unit_costs, chief_costs, 1) == int(truth["best"]):
			reference_agrees += 1
		var seed_value := rng.randi_range(1, 99999)
		var result: Dictionary = _Fill.random_fill(cap, seed_value, options)
		var again: Dictionary = _Fill.random_fill(cap, seed_value, options)
		var spent := int(result["spent"])
		if spent <= cap and int(result["remaining"]) == cap - spent and int(result["units"]) <= max_units:
			within += 1
		if result["ok"] == (int(truth["best"]) >= 0) and (not result["ok"] or spent == int(truth["best"])):
			optimal += 1
		var sum := 0
		var size := 0
		for id: String in result["counts"]:
			for u: Dictionary in units:
				if u["id"] == id:
					sum += int(u["cost"]) * int(result["counts"][id])
			size += int(result["counts"][id])
		for c: Dictionary in chiefs:
			if c["id"] == result["chieftain_id"]:
				sum += int(c["cost"])
		if not result["ok"] or (sum == spent and size == int(result["units"])):
			sums += 1
		if _key(result) == _key(again):
			deterministic += 1
		if bool(result["alternatives"]) == (int(truth["armies"]) >= 2):
			alternatives_agree += 1
		if int(truth["armies"]) >= 2:
			alternative_cases += 1
			var rerolled: Dictionary = _Fill.reroll(result, options)
			if _key(rerolled) != _key(result) and int(rerolled["spent"]) == spent and int(rerolled["seed"]) == seed_value + 1:
				rerolls_differ += 1
			else:
				print("Reroll miss: cap %d max %d units %s chiefs %s first %s reroll %s" % [cap, max_units, JSON.stringify(units),
					JSON.stringify(chiefs), _key(result), _key(rerolled)])
	check(reference_agrees == trials, "B2 the reference optimum agrees with brute force on %d/%d small problems" % [reference_agrees, trials])
	check(within == trials, "B2 brute force: never over the cap or the army size, remaining = cap - spent (%d/%d)" % [within, trials])
	check(optimal == trials, "B2 brute force: random fill always reaches the best possible spend (%d/%d)" % [optimal, trials])
	check(sums == trials, "B2 brute force: the reported spend is the army's own cost (%d/%d)" % [sums, trials])
	check(deterministic == trials, "B2 brute force: the same seed gives the same army (%d/%d)" % [deterministic, trials])
	check(alternatives_agree == trials, "B2 brute force: the alternatives flag matches the count of optimal armies (%d/%d)" % [alternatives_agree, trials])
	check(alternative_cases > 40 and rerolls_differ == alternative_cases,
		"B2 brute force: a reroll changes the seed and the army whenever another optimal army exists (%d/%d)" % [rerolls_differ, alternative_cases])


func _check_fill_sweep() -> void:
	var started := Time.get_ticks_msec()
	var roster: Array = _BP.roster()
	var unit_costs: Array = roster.map(func(u: Dictionary) -> int: return int(u["cost"]))
	var chief_costs: Array = _BP.chieftain_presets().map(func(c: Dictionary) -> int: return int(c["cost"]))
	var caps := [0, 1, 4, 5, 10, 19, 25, 29, 30, 31, 35, 44, 45, 49, 50, 99, 100, 137, 200, 250, 333, 450, 599, 600, 601, 777, 999, 1200, 1500, 2222, 3000]
	var cases := 0
	var within := 0
	var optimal := 0
	var priced := 0
	var deterministic := 0
	var reroll_ok := 0
	var reroll_cases := 0
	var changed := 0
	var with_alternatives := 0
	for army_size: int in [30, 3]:
		for cap: int in caps:
			if army_size == 3 and cap > 700:
				continue
			for seed_value: int in [1, 977]:
				cases += 1
				var options := {"max_units": army_size}
				var result: Dictionary = _Fill.random_fill(cap, seed_value, options)
				var spent := int(result["spent"])
				if result["ok"] == true and spent <= cap and int(result["remaining"]) == cap - spent and int(result["units"]) <= army_size:
					within += 1
				if spent == _reference_best(cap, army_size, unit_costs, chief_costs, int(_BP.POINT_STEP)):
					optimal += 1
				if _BP.army_cost(result) == spent:
					priced += 1
				if seed_value == 1:
					var again: Dictionary = _Fill.random_fill(cap, seed_value, options)
					if _key(again) == _key(result) and int(again["spent"]) == spent:
						deterministic += 1
				var rerolled: Dictionary = _Fill.reroll(result, options)
				reroll_cases += 1
				var differs := _key(rerolled) != _key(result)
				if int(rerolled["spent"]) == spent and int(rerolled["seed"]) == seed_value + 1 and differs == bool(result["alternatives"]) \
						and _key(_Fill.reroll(result, options)) == _key(rerolled):
					reroll_ok += 1
				if differs:
					changed += 1
				if result["alternatives"]:
					with_alternatives += 1
	var repeats := 0
	for army_size: int in [30, 3]:
		for cap: int in caps:
			if not (army_size == 3 and cap > 700):
				repeats += 1
	check(within == cases, "B2 sweep: %d/%d fills never go over the cap or 30 (or 3) warriors" % [within, cases])
	check(optimal == cases, "B2 sweep: %d/%d fills spend exactly the reference optimum" % [optimal, cases])
	check(priced == cases, "B2 sweep: %d/%d fills price to their reported spend through BattlePoints.army_cost()" % [priced, cases])
	check(deterministic == repeats, "B2 sweep: %d/%d repeated seeds give the same army" % [deterministic, repeats])
	check(reroll_ok == reroll_cases and changed == with_alternatives and with_alternatives > reroll_cases / 3,
		"B2 sweep: %d/%d rerolls keep the optimum, take the next seed, repeat for the same army and change it exactly when alternatives exist (%d changed)" % [reroll_ok, reroll_cases, changed])
	var default_fill: Dictionary = _Fill.random_fill(_BP.DEFAULT_CAP, 4242)
	print("Default-cap fill: %s, Chieftain T%d, %d warriors %s" % [_Fill.summary(default_fill), default_fill["chieftain_tier"], default_fill["units"], JSON.stringify(default_fill["counts"], "", true)])
	var timer := Time.get_ticks_usec()
	_Fill.random_fill(_BP.MAX_CAP, 4242)
	var max_cap_ms := float(Time.get_ticks_usec() - timer) / 1000.0
	check(int(default_fill["spent"]) == _BP.DEFAULT_CAP and _Fill.summary(default_fill) == "Spent 600 of 600 · 0 left",
		"B2 the default cap fills exactly and shows the amount spent and left")
	print("Random fill timing: sweep %d ms, one fill at the maximum cap %.1f ms" % [Time.get_ticks_msec() - started, max_cap_ms])


# --- B0: the session mode --------------------------------------------------------------------

func _hud() -> Control:
	return _game.hud_controller


func _return_to_title(label: String) -> void:
	var hud := _hud()
	if hud == null:
		check(false, label + ": a HUD to pause")
		return
	key(KEY_ESCAPE)
	await frames(3)
	press(hud._overlays._pause_screen, "Return to Title")
	await frames()
	press(hud._overlays._confirmation, "Return to Title")
	await frames(8)


func _start_valley_campaign(tribe: String) -> void:
	press(_shell._title, "New Game")
	await frames()
	var creator: Control = _shell._page
	creator._tribe.text = tribe
	press(creator, "Awaken in the Valley")
	await wait_launch()


## The values a freshly started campaign should show, compared before and after a custom battle.
func _fresh_signature() -> Dictionary:
	return {
		"session": _game.session_kind,
		"battle": _game.custom_battle.size(),
		"morning": _game.time_of_day >= 7.5 and _game.time_of_day < 7.9,
		"day": _game.day_count,
		"tutorial_step": _game.tutorial_step,
		"tutorial_skipped": _game.tutorial_skipped,
		"tutorial_panel": _hud()._tutorial_panel.visible if _hud() != null else false,
		"grace": _game.bandit_grace_remaining > _game.BANDIT_GRACE_DURATION - 15.0,
		"fog": _game.map_exploration.enabled,
		"cache_claimed": _game.obsidian_cache_claimed,
		"chronicle_suspended": _game.world_history.suspended,
		"report_suspended": _game.daily_report.suspended,
		"paused": _game.is_paused,
		"objective_bar": _hud()._objective_panel.visible if _hud() != null else false,
	}


func _check_session() -> void:
	var save_path: String = _game.CAMPAIGN_SAVE_PATH
	var prefs_path: String = _prefs.PATH
	_prefs.set_value("reduced_motion", true)
	_prefs.set_value("psx", false)
	if "--large-ui" in OS.get_cmdline_user_args():
		_prefs.set_value("ui_scale", 1.1)
	check(_prefs.save() and FileAccess.file_exists(prefs_path), "the Preferences file exists before the battles")
	var title: PackedScene = load("res://scenes/ui/title_screen.tscn")
	_shell = title.instantiate()
	root.add_child(_shell)
	await frames()
	press(_shell._title, "Start")
	await frames(14)
	var custom: Button = _shell._custom_battle
	var names := PackedStringArray()
	for button: Node in _shell._buttons.get_children():
		if button is Button:
			names.append((button as Button).text)
	check(custom != null and custom.is_visible_in_tree() and not custom.disabled
		and ", ".join(names).to_lower() == "continue, new game, load game, custom battle, settings, quit",
		"the title menu lists Custom Battle after Load Game (%s)" % ", ".join(names))
	await screenshot("01-title-custom-battle")

	# A real campaign and a real save first.
	await _start_valley_campaign("QA Untouched")
	check(_game.game_active and not _game.is_custom_battle() and _game.get_faction_leader(0) != null, "a fresh campaign starts in the campaign session")
	var first_fresh := _fresh_signature()
	await frames(30)
	key(KEY_F9)
	await frames(4)
	check(FileAccess.file_exists(save_path), "F9 writes a real campaign save")
	var saved_json: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	var saved_data: Dictionary = saved_json if saved_json is Dictionary else {}
	var saved_day: int = int(saved_data.get("day_count", -1))
	var saved_time: float = float(saved_data.get("time_of_day", -1.0))
	var saved_leader: String = str(_game.factions[0]["leader_name"])
	await _return_to_title("campaign")
	check(not _game.game_active and _game.world_node == null and not _shell._continue.disabled, "Return to Title leaves the save for Continue")
	var save_before := bytes_of(save_path)
	var prefs_before := bytes_of(prefs_path)
	var save_time_before := FileAccess.get_modified_time(save_path)
	var prefs_time_before := FileAccess.get_modified_time(prefs_path)
	var files_before := DirAccess.get_files_at("user://")
	check(save_before.size() > 0 and prefs_before.size() > 0, "the save (%d bytes) and Preferences (%d bytes) are recorded" % [save_before.size(), prefs_before.size()])

	# Battle 1 by keyboard: focus Load Game, move down to Custom Battle, accept.
	(button_in(_shell._title, "Load Game") as Button).grab_focus()
	await frames()
	key(KEY_DOWN)
	await frames(2)
	check(root.gui_get_focus_owner() == custom, "the Down key moves focus from Load Game to Custom Battle")
	key(KEY_ENTER)
	await frames()
	var builder: Control = _shell._page
	check(builder != null and builder.setup.cap == 600, "Enter opens the builder at 600")
	await screenshot("02-builder-large" if "--large-ui" in OS.get_cmdline_user_args() else "02-builder")
	var col: Dictionary = builder._columns.player
	var cpu_col: Dictionary = builder._columns.cpu
	press(cpu_col.tier.get_parent(), "Clear")
	cpu_col.tier.select(2)
	cpu_col.tier.item_selected.emit(2)
	cpu_col.rows.ARCHER_T1.plus.grab_focus()
	key(KEY_ENTER)
	check(builder.setup.cpu.chieftain_tier == 2 and builder.setup.cpu.counts.get("ARCHER_T1") == 1,
		"CPU accepts manual tier and archer picks")
	press(cpu_col.tier.get_parent(), "Clear")
	builder._cap.value = 5000
	for i in range(31):
		cpu_col.rows.SLINGER_T0.plus.pressed.emit()
	check(builder.setup.cap == 3000 and builder.setup.cpu.units == 30 and cpu_col.rows.SLINGER_T0.plus.disabled,
		"maximum cap and warrior limit enforced even on direct button signal")
	press(builder, "Clear")
	(col.rows.SPEARMAN_T0.plus as Button).grab_focus()
	key(KEY_ENTER)
	check(builder.setup.player.spent == 50, "keyboard adds one Spearman")
	col.rows.SPEARMAN_T0.minus.grab_focus()
	key(KEY_ENTER)
	check(builder.setup.player.spent == 0, "keyboard removes one Spearman")
	builder._cap.value = 49
	check(col.rows.SPEARMAN_T0.plus.disabled and builder.setup.cpu.spent == 0, "lower cap blocks overspend and clears expensive army")
	builder._cap.value = 600
	seed(20196)
	press(builder, "Random Fill")
	var first := _key(builder.setup.player)
	press(builder, "Reroll")
	press(cpu_col.tier.get_parent(), "Random Fill")
	check(first != _key(builder.setup.player) and builder.setup.player.remaining == 0, "reroll changes a full army")
	await frames(4)
	check(builder.get_global_rect().end.y <= root.get_visible_rect().end.y + 1.0 and builder.size.x <= root.get_visible_rect().size.x + 1.0,
		"builder fits viewport")
	await screenshot("03-filled")
	var initial: Dictionary = builder.setup.duplicate(true)
	press(builder, "Start")
	await wait_launch()
	await screenshot("04-field")
	var hud := _hud()
	if hud != null:
		key(KEY_ESCAPE)
		await frames(3)
		var save_button := hud._overlays._pause_save as Button
		var load_button := hud._overlays._pause_load as Button
		check(hud._overlays.is_pause_visible() and save_button.disabled and load_button.disabled and _game.is_paused,
			"the battle's pause menu shows Save and Load Campaign disabled")
		check(not hud._overlays._pause_settings.visible, "battle pause cannot persist Settings")
		await screenshot("03-battle-pause")
		key(KEY_ESCAPE)
		await frames(3)
		check(not _game.is_paused, "Escape resumes the battle")
	await _check_battle("keyboard", save_path, save_before, prefs_path, prefs_before)
	await _finish_fight(false)
	press(_shell._battle_session, "Back to Builder")
	await frames(6)
	check(_shell._page != null and not _game.game_active and _shell._page.setup == initial, "Back to Builder retains the armies")
	press(_shell._page, "Back to Title")
	await frames(4)
	_check_clean_return("battle 1", save_path, save_before, prefs_path, prefs_before)

	# Battle 2 by mouse.
	seed(20201)
	var rect := custom.get_global_rect()
	click_at(rect.get_center())
	await frames()
	builder = _shell._page
	check(builder != null, "a click opens the builder")
	builder._mode.grab_focus()
	key(KEY_ENTER)
	await frames(3)
	check(builder.setup.get("spectate") == true, "keyboard selects CPU vs CPU")
	initial = builder.setup.duplicate(true)
	click_at(button_in(builder, "Start").get_global_rect().get_center())
	await wait_launch()
	check(_game.is_custom_battle() and _game.game_active and not _shell._title.visible, "the clicked battle is live")
	check(int(_game.custom_battle.get("seed", 0)) > 0 and _game.custom_battle.has("player") and _game.custom_battle.has("cpu"),
		"the second battle has its own seeded setup")
	var fighters := _fighters()
	var pc: Node = _game.player_controller
	key(KEY_ESCAPE)
	await frames()
	check(_game.is_paused and pc.is_spectating_arena, "Escape pauses the spectator without leaving the camera")
	key(KEY_ESCAPE)
	await frames()
	check(pc.is_spectating_arena and not pc.leader_unit.is_player_controlled, "AI commands the first army under the spectator camera")
	key(KEY_Z)
	key(_prefs.get_keybind("world_map"))
	key(_prefs.get_keybind("orders"))
	await frames()
	check(pc.is_spectating_arena and not pc.is_first_person and not _hud()._world_map.visible and not _hud()._order_strip_open, "spectators cannot take control")
	await screenshot("09-spectator")
	await _finish_fight(true)
	var session: Node = _shell._battle_session
	var previous: WeakRef = weakref(session._battle)
	var snapshot: Dictionary = session.results.duplicate(true)
	check(session.outcome(true, true) == -1 and session.outcome(false, true) == 0 and session.outcome(true, false) == 1,
		"simultaneous falls draw and single falls name the opposing winner")
	check(root.gui_get_focus_owner() == button_in(session, "Rematch"), "Rematch has keyboard focus")
	key(KEY_ENTER)
	await frames(3)
	await wait_launch()
	check(previous.get_ref() == null and session.is_mounted() and session.results.is_empty() and session._casualties.is_empty(),
		"rematch replaces the field and clears prior losses")
	check(_fighters() == fighters, "rematch spawns identical fighters including ranks, stats and equipment")
	check(_game.custom_battle == initial and _game.player_controller.is_spectating_arena,
		"rematch keeps the exact seed, cap, rosters and spectator mode")
	check(bytes_of(save_path) == save_before and bytes_of(prefs_path) == prefs_before, "rematch leaves campaign and preferences untouched")
	await _finish_fight(true)
	check(snapshot.has("armies") and snapshot.armies.size() == 2, "previous result survives teardown as data")
	press(_shell._battle_session, "Back to Title")
	await frames(8)
	_check_clean_return("battle 2", save_path, save_before, prefs_path, prefs_before)
	check(FileAccess.get_modified_time(save_path) == save_time_before and FileAccess.get_modified_time(prefs_path) == prefs_time_before,
		"the save and Preferences modification times are unchanged")
	var files_after := DirAccess.get_files_at("user://")
	check(files_after == files_before, "no file appears in or leaves user:// across the battles (%s)" % ", ".join(files_after))

	# Continue loads the untouched campaign.
	press(_shell._title, "Continue")
	await wait_launch()
	print("Continue state: active %s battle %s day %d time %.3f (saved %.3f) tribe %s leader %s (saved %s) live leader %s" % [
		_game.game_active, _game.is_custom_battle(), _game.day_count, _game.time_of_day, saved_time,
		str(_game.factions[0].get("name", "?")) if not _game.factions.is_empty() else "-",
		str(_game.factions[0].get("leader_name", "?")) if not _game.factions.is_empty() else "-", saved_leader,
		_game.get_faction_leader(0) != null])
	check(_game.game_active and not _game.is_custom_battle() and _game.day_count == saved_day
		and absf(_game.time_of_day - saved_time) < 0.05 and str(_game.factions[0]["name"]) == "QA Untouched"
		and str(_game.factions[0]["leader_name"]) == saved_leader and _game.get_faction_leader(0) != null,
		"Continue loads the untouched campaign (QA Untouched, Day %d, %.2f h)" % [saved_day, saved_time])
	check(bytes_of(save_path) == save_before, "loading leaves the save's bytes alone")
	await _return_to_title("continued campaign")

	# A battle, then a fresh New Game must start exactly like the first one.
	press(_shell._title, "Custom Battle")
	await frames()
	press(_shell._page, "Start")
	await wait_launch()
	check(_game.is_custom_battle(), "a third battle starts from the title")
	await _return_to_title("battle 3")
	_check_clean_return("battle 3", save_path, save_before, prefs_path, prefs_before)
	await _start_valley_campaign("QA After Battle")
	var second_fresh := _fresh_signature()
	check(JSON.stringify(second_fresh, "", true) == JSON.stringify(first_fresh, "", true),
		"a New Game after a battle starts like the first fresh campaign %s" % JSON.stringify(second_fresh, "", true))
	var time_start: float = _game.time_of_day
	var grace_start: float = _game.bandit_grace_remaining
	await frames(120)
	check(_game.time_of_day > time_start and _game.bandit_grace_remaining < grace_start,
		"the fresh campaign's clock and Peace Buffer run again")
	var history_before: int = _game.world_history.entries.size()
	_game.world_history.record(_game.day_count, "qa", "QA chronicle entry")
	_game.daily_report.record_event("QA report event")
	check(_game.world_history.entries.size() == history_before + 1 and _game.daily_report._events.has("QA report event"),
		"the fresh campaign's Chronicle and daily report record again")
	check(_game.start_custom_battle({}) == false and not _game.is_custom_battle(), "GameState refuses a custom battle over a live campaign")
	key(KEY_F9)
	await frames(4)
	check(bytes_of(save_path) != save_before, "F9 saves the fresh campaign again")
	await _return_to_title("fresh campaign")
	check(not _game.game_active and _game.session_kind == "campaign", "the last Return to Title leaves the campaign session")


func _check_battle(route: String, save_path: String, save_before: PackedByteArray, prefs_path: String, prefs_before: PackedByteArray) -> void:
	var leader: Node = _game.get_faction_leader(0)
	var setup: Dictionary = _game.custom_battle
	check(_game.game_active and _game.session_kind == "custom_battle" and _game.is_custom_battle() and leader != null
		and _shell._battle_session.is_mounted() and not _shell._title.visible,
		"the %s route mounts a custom battle with the player's Chieftain" % route)
	var player_army: Dictionary = setup.get("player", {})
	var cpu_army: Dictionary = setup.get("cpu", {})
	check(int(setup.get("cap", -1)) == _BP.DEFAULT_CAP and int(player_army.get("spent", -1)) == _BP.DEFAULT_CAP
		and int(cpu_army.get("spent", -1)) == _BP.DEFAULT_CAP and int(cpu_army.get("seed", 0)) != int(player_army.get("seed", 0)),
		"the builder random-fills both sides to the default cap (%s / %s)" % [_Fill.summary(player_army), _Fill.summary(cpu_army)])
	for fid in [0, 1]:
		var army: Dictionary = player_army if fid == 0 else cpu_army
		var matches := true
		var expected: Array = [_BP.chieftain_preset(army.chieftain_tier)]
		for preset in _BP.roster():
			for i in range(army.counts.get(preset.id, 0)):
				expected.append(preset)
		for unit in _game.get_faction_units(fid):
			if expected.is_empty():
				matches = false
				break
			var preset: Dictionary = expected.pop_front()
			matches = matches and unit.warrior_class == preset.warrior_class and unit.unit_level == preset.level
			matches = matches and unit.melee_rank == preset.rank and unit.ranged_rank == preset.rank
			for slot in _BP.SLOTS:
				matches = matches and unit.get(slot) == preset.kit[slot]
		check(matches and expected.is_empty(), "army %d spawns preset class, level, ranks and six slots" % fid)
	var pc: Node = _game.player_controller
	var view := _hud()
	check(_game.get_faction_leader(1) != null and _game.is_hostile(0, 1) and pc.leader_unit == leader, "opposing Chieftains at war and player attached")
	check(_game.get_faction_units(0).size() == player_army.units + 1 and _game.get_faction_units(1).size() == cpu_army.units + 1
		and _game.wildlife_container.get_child_count() == 0 and _game.buildings_container.get_child_count() == 0, "only the two armies populate the clearing")
	for action in ["build_drawer", "colony_drawer", "perks_drawer", "faith_drawer", "diplomacy_drawer", "command_drawer"]:
		key(_prefs.get_keybind(action))
		check(not view._drawer_panel.visible, action + " blocked")
	view.inspect_unit(leader)
	check(not view._inspector_panel.visible, "campaign inspector cannot change battle equipment")
	view._drawer_links.BUILD.pressed.emit()
	pc.enter_build_mode("CAMPFIRE")
	check(not view._drawer_links.BUILD.is_visible_in_tree() and not view._stockpile_toggle_btn.is_visible_in_tree()
		and not pc.is_build_mode and not view._drawer_panel.visible, "Build button and direct build blocked, stockpile hidden")

	# Refused by API.
	_logs.clear()
	var refusal: String = _game.CUSTOM_BATTLE_REFUSAL
	var daily: GDScript = load("res://scripts/core/daily_cycle.gd")
	_game.is_exhausted = true
	check(not _game.save_game() and not _game.save_game("user://qa_battle_save.json") and not _game.load_game()
		and not bool(_game.sleep_until_dawn().get("ok", true)) and not bool(_game.sleep_until_dawn(save_path).get("ok", true))
		and daily.can_sleep_now(_game) == refusal
		and not _game.start_new_campaign("QA", "QA", 0) and _game.is_custom_battle(),
		"the API refuses save, load, sleep, the sleep autosave and a campaign start in a battle")
	check(not FileAccess.file_exists("user://qa_battle_save.json") and _logs.has(refusal), "the refusals write nothing and tell the player why")
	# Refused by hotkey.
	_logs.clear()
	key(KEY_F9)
	await frames(3)
	key(KEY_F10)
	await frames(6)
	check(_logs.count(refusal) >= 2 and _game.is_custom_battle() and _game.get_faction_leader(0) == leader and _game.game_active,
		"F9 and F10 are refused in a battle and the battle carries on")
	# Sleep by Interact at a bedroll while exhausted.
	var fc0: Node = _game.faction_controllers[0]
	var fire: Node3D = fc0.spawn_building("CAMPFIRE", (leader as Node3D).global_position + Vector3(2.0, 0.0, 0.0), 0.0, true) as Node3D
	await frames(2)
	_logs.clear()
	var hour: float = _game.time_of_day
	var day: int = _game.day_count
	_game.is_exhausted = true
	key(_prefs.get_keybind("interact"))
	await frames(4)
	check(fire != null and _logs.has(refusal) and is_equal_approx(_game.time_of_day, hour) and _game.day_count == day and _game.is_exhausted,
		"Interact at a Campfire bedroll while exhausted is refused: no sleep, no new day")
	if fire != null:
		_game.buildings_container.remove_child(fire)
		fire.queue_free()
	_game.is_exhausted = false
	check(bytes_of(save_path) == save_before and bytes_of(prefs_path) == prefs_before, "the save and Preferences bytes are unchanged mid-battle")

	# Disabled systems.
	var raids_before := JSON.stringify([_game.animal_raids.serialize(), _game.nomadic_raids.serialize()], "", true)
	var festival_before := JSON.stringify(_game.festival_state, "", true)
	var step_before: int = _game.tutorial_step
	_game.world_history.record(_game.day_count, "qa", "QA chronicle entry")
	_game.daily_report.record_event("QA report event")
	_game.daily_report.record_gain(0, "food", 5.0)
	_game.time_of_day = 23.95
	key(KEY_Z)
	await frames(3)
	check(pc.is_first_person, "Z enters first person")
	await screenshot("05-first")
	key(KEY_Z)
	key(_prefs.get_keybind("world_map"))
	await frames(4)
	view._radar_range_btn.pressed.emit()
	view._world_map._legend_toggle.button_pressed = not view._world_map._legend_toggle.button_pressed
	key(KEY_R)
	var map: Control = view._world_map
	check(map.visible and map._rally_button.button_pressed, "map enables Rally")
	click_at(map._map_area.get_global_rect().position + map.world_to_map(leader.global_position))
	await frames(3)
	check(_game.combat_command_system.get_rally_position() != null, "map click issues Rally")
	if map.visible:
		key(KEY_ESCAPE)
	# Check the live HUD before Charge. Either chief can fall during the
	# clock test, at which point the results card hides the entire HUD.
	var hud := _hud()
	if hud != null:
		var objective_hidden: bool = not hud._objective_panel.visible
		hud._set_hud_visible(false)
		await frames(2)
		hud._set_hud_visible(true)
		await frames(3)
		check(objective_hidden and not hud._objective_panel.visible and hud._top_bar.visible,
			"the campaign objective bar stays hidden, even after the HUD is toggled back on")
		var resources := hud._top_bar.find_child("ResourceStrip", true, false) as Control
		check(not hud._bone_clock.visible and resources != null and not resources.visible and hud._pause_btn.is_visible_in_tree(),
			"the campaign clock, stores, day and season stay hidden; Pause stays up")
	key(_prefs.get_keybind("orders"))
	key(KEY_3)
	check(_game.combat_command_system.last_issued_order == _data.SquadOrder.CHARGE, "orders strip issues Charge")
	var start_us := Time.get_ticks_usec()
	await frames(90)
	print("600 points/side, 90 process frames, ", DisplayServer.get_name(), " mean wall ms/frame ",
		(Time.get_ticks_usec() - start_us) / 90000.0)
	await screenshot("06-melee")
	key(KEY_Z)
	await frames()
	await screenshot("07-melee-first")
	key(KEY_Z)
	for tick in range(900):
		await physics_frame
	check(is_equal_approx(_game.time_of_day, 23.95) and _game.day_count == 1 and _game.last_settled_day == 0,
		"the clock stays still through 15 s of physics frames, even a minute before midnight")
	_game.time_of_day = _game.CUSTOM_BATTLE_HOUR
	check(JSON.stringify([_game.animal_raids.serialize(), _game.nomadic_raids.serialize()], "", true) == raids_before
		and not _game.is_raid_grace_active() and _game.get_faction_units(5).is_empty()
		and _game.travelling_groups.groups.is_empty() and _game.wildlife_container.get_child_count() == 0,
		"raids stay off: no raid timers move, no ferals, rival scouts or beasts arrive")
	check(_game.colony_simulation.colonies.is_empty(), "colony simulation stays off")
	check(_game.tutorial_skipped and _game.tutorial_step == step_before and hud != null and not hud._tutorial_panel.visible,
		"the guide stays off and hidden")
	check(_game.daily_report.suspended and _game.daily_report._events.is_empty() and _game.daily_report.latest_report.is_empty()
		and _game.daily_report.history.is_empty() and _game.daily_report.get_daily_production(0).get("food", 0.0) == 0.0,
		"daily reports stay off: no events, gains or reports are recorded")
	check(JSON.stringify(_game.festival_state, "", true) == festival_before and not _game.is_festival_day(), "festivals stay off")
	check(_game.world_history.suspended and _game.world_history.entries.is_empty(), "the Chronicle stays off")


func _fighters() -> Array:
	var fighters := []
	for fid in [0, 1]:
		for unit in _game.get_faction_units(fid, false):
			fighters.append([fid, unit.is_leader, unit.lineage, unit.warrior_class, unit.unit_level,
				unit.melee_rank, unit.ranged_rank, unit.base_hp_stat, unit.base_melee_stat, unit.base_ranged_stat,
				unit.equipped_weapon_id, unit.equipped_offhand_id, unit.equipped_head_id, unit.equipped_armor_id,
				unit.equipped_legs_id, unit.equipped_feet_id])
	return fighters


func _finish_fight(spectate: bool) -> void:
	var damaged := false
	for frame in range(10800):
		if frame % 1200 == 0:
			for fid in [0, 1]:
				var leader: Node = _game.get_faction_leader(fid)
				if leader != null:
					print("Battle frame ", frame, " army ", fid, " chief HP ", leader.hp, " at ", leader.global_position)
		for unit in _game.get_faction_units(0):
			if unit.hp < unit.max_hp:
				damaged = true
		if _game.custom_battle.has("winner"):
			break
		await physics_frame
	check(damaged or _game.custom_battle.get("winner") == 1, "CPU inflicted damage")
	check(_game.custom_battle.has("winner") and _game.is_paused and button_in(_shell._battle_session, "Back to Builder") != null,
		"natural Chieftain fall freezes " + ("CPU vs CPU" if spectate else "Player vs CPU"))
	var session: Node = _shell._battle_session
	var score: Dictionary = session.results
	if score.is_empty():
		check(false, "missing results")
		return
	check(score.winner == _game.custom_battle.winner and _game.get_faction_leader(1 - score.winner) == null,
		"result identifies the fallen side")
	for fid in [0, 1]:
		var army: Dictionary = _game.custom_battle["player" if fid == 0 else "cpu"]
		var row: Dictionary = score.armies[fid]
		var standing := 0
		for unit in _game.get_faction_units(fid, false):
			if not unit.is_dead and not unit.is_wounded:
				standing += 1
		check(row.survivors == standing and row.casualties == army.units + 1 - standing,
			"side %d casualties and survivors match the field including chief" % fid)
		check(row.kos == score.armies[1 - fid].casualties, "side %d credited with opposing losses in this fight" % fid)
	var card: Control = session._banner.get_child(0).get_child(0)
	await frames(3)
	check(root.get_visible_rect().encloses(card.get_global_rect()), "results fit the viewport")
	check(_game.hud_controller != null and not _game.hud_controller.visible, "the HUD drops away behind the results card")
	await screenshot("10-end" if spectate else "08-end")


func _check_clean_return(label: String, save_path: String, save_before: PackedByteArray, prefs_path: String, prefs_before: PackedByteArray) -> void:
	check(not _game.spatial_index.is_populated() and _game.valley_nav._obstacles.is_empty()
		and _shell._battle_session.get_child_count() == 0 and _shell._battle_session.results.is_empty() and _game.travelling_groups.groups.is_empty(), label + ": no battle nodes, timers, groups or obstacles")
	check(not _game.game_active and _game.world_node == null and _game.hud_controller == null and _game.player_controller == null
		and _game.session_kind == "campaign" and not _game.is_custom_battle() and _game.custom_battle.is_empty()
		and not _game.world_history.suspended and not _game.daily_report.suspended and not _game.tutorial_skipped
		and not _game.obsidian_cache_claimed and _game.factions.is_empty() and _game.faction_controllers.is_empty()
		and not _shell._battle_session.is_mounted() and _shell._battle_session.get_node_or_null("CustomBattleBanner") == null
		and _shell._title.visible and not _shell._continue.disabled,
		"%s: Return to Title tears the battle down and restores the campaign session" % label)
	check(bytes_of(save_path) == save_before and bytes_of(prefs_path) == prefs_before,
		"%s: the campaign save and Preferences keep their bytes" % label)
