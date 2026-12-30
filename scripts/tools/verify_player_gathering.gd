extends SceneTree

const Stroke = preload("res://scripts/tools/verify_harness.gd")
## Physical gathering, Jobs 1 and 5 (G0–G4): the player node layer, the harvest authority, swing contact, the Interact
## split, loose starter pickups, felling and respawn presentation, and the saves.
## Drives real left-click swings with fists and a spear at the camp 0 tree and rock, and real Interact presses at the
## loose pickups, ferals and deposits, then checks yields, one credit per stroke and across hit-stop, misses and an
## obstructed swing, exhaustion, same-frame contention, depletion, felling and season swaps, respawn on the clock, at
## midnight and across sleep, NPC-only exclusions, the optional v5 key with legacy and malformed files, warm F9/F10 and
## cold Continue loads, and placement clear of the Waking Hollow approach.

const Data = preload("res://scripts/core/game_data.gd")
const Save = preload("res://scripts/core/campaign_save.gd")
const PlayerGathering = preload("res://scripts/core/player_gathering.gd")
const Gathering = preload("res://scripts/core/gathering_rules.gd")
const AwakeningGuide = preload("res://scripts/core/awakening_guide.gd")
const Ecology = preload("res://scripts/entities/wildlife_ecology.gd")
const SolidProps = preload("res://scripts/systems/solid_props.gd")
const Seasonal = preload("res://scripts/systems/seasonal_surface.gd")
const DailyCycle = preload("res://scripts/core/daily_cycle.gd")
const SLOT := "user://verify_player_gathering.json"
const SEED := 424242
const LOOSE_IDS := ["pn:2", "pn:3", "pn:4", "pn:5", "pn:6"]
## Long enough for the fall, the bounce, the pause and the sink (about 2.8 s at 60 fps).
const TOPPLE_FRAMES := 190

var _state: Node
var _scene: Node
var _pc: Node
var _leader: Node3D
var _checks := 0
var _failures := 0
var _log: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Set APPDATA and CHRIST_FALLOW_QA_APPDATA to isolated campaign data.")
		quit(1)
		return
	_state = root.get_node("GameState")
	_state.notification_pushed.connect(func(message: String, _severity: String) -> void: _log.append(message))
	_check_rules()
	_mount()
	await process_frame
	if not await _start(false):
		_finish()
		return
	_check_layer()
	await _check_interact_split()
	await _check_loose_pickups()
	await _check_deposits()
	await _check_miss_and_obstruction()
	await _check_one_credit()
	await _check_fist_tree()
	await _check_season_persistence()
	await _check_spear_rock()
	await _check_flax_and_flint()
	await _check_gates()
	await _check_respawn()
	await _check_npc_claims()
	await _check_saves()
	if await _start(true):
		await _check_cave_start()
	_unmount()
	await process_frame
	_finish()


# ---- Rules --------------------------------------------------------------------------------------

func _check_rules() -> void:
	_check(PlayerGathering.harvest_power("UNARMED") == 1 and PlayerGathering.harvest_power("STONE_SPEAR") == 3
		and PlayerGathering.harvest_power("WOODEN_CLUB") == 3, "Fists strike at one third of a tool's harvest power")
	var tree := PlayerGathering.strength("pn:0")
	var rock := PlayerGathering.strength("pn:1")
	_check(tree == 12 and rock == 15, "A tree takes 12 punches or 4 tool swings and a rock 15 punches or 5 swings")
	var punches := 0
	for hits in range(tree, 0, -1):
		punches += PlayerGathering.yields_between(tree, hits, hits - 1)
	var swings := 0
	for hits in range(tree, 0, -3):
		swings += PlayerGathering.yields_between(tree, hits, maxi(0, hits - 3))
	_check(punches == 4 and swings == 4 and PlayerGathering.yields_between(tree, 12, 11) == 0
		and PlayerGathering.yields_between(tree, 10, 9) == 1, "Every tool swing pays, every third punch pays, and a fell pays the same either way")
	var rock_punches := 0
	for hits in range(rock, 0, -1):
		rock_punches += PlayerGathering.yields_between(rock, hits, hits - 1)
	_check(rock_punches == 5, "Fifteen punches pay a rock's five yields, the same as five spear swings")
	var ids: Array[String] = []
	for spec: Dictionary in PlayerGathering.NODES:
		ids.append(str(spec["id"]))
	_check(ids.slice(0, 7) == ["pn:0", "pn:1", "pn:2", "pn:3", "pn:4", "pn:5", "pn:6"] and PlayerGathering.node_class("pn:0") == "TREE"
		and PlayerGathering.node_class("pn:1") == "STONE", "Stable ids pn:0–pn:6 keep the Job 1 tree and rock first")
	var classes := LOOSE_IDS.map(func(id: String) -> String: return PlayerGathering.node_class(id))
	_check(classes == ["LOOSE_STICKS", "LOOSE_STICKS", "LOOSE_STONES", "LOOSE_STONES", "FLINT_NODULE"]
		and LOOSE_IDS.all(func(id: String) -> bool: return PlayerGathering.is_hand_id(id) and PlayerGathering.strength(id) == 1)
		and not PlayerGathering.is_hand_id("pn:0") and not PlayerGathering.is_hand_id("pn:1"),
		"Two stick piles, two stone piles and a flint nodule are hand pickups of strength 1")
	_check(PlayerGathering.class_data("LOOSE_STICKS")["respawn_hours"] == 36.0 and PlayerGathering.class_data("LOOSE_STONES")["respawn_hours"] == 36.0
		and PlayerGathering.class_data("FLINT_NODULE")["respawn_hours"] == 72.0, "Common pickups respawn after 36 game hours and flint after 72")
	_check(PlayerGathering.strike_power("pn:2", PlayerGathering.HAND_TOOL) == 1 and PlayerGathering.strike_power("pn:2", "UNARMED") == 0
		and PlayerGathering.strike_power("pn:6", "STONE_SPEAR") == 0 and PlayerGathering.strike_power("pn:0", PlayerGathering.HAND_TOOL) == 0
		and PlayerGathering.strike_power("pn:0", "UNARMED") == 1, "Hands take pickups whole, swings take trees and rocks, and neither takes the other")
	var good: Variant = PlayerGathering.unpack_save({"pn:0": {"hits_left": 3.0, "respawn_at_hour": 0.0},
		"pn:1": {"hits_left": 0, "respawn_at_hour": 61.5}, "pn:6": {"hits_left": 0, "respawn_at_hour": 80.0}})
	_check(good is Dictionary and (good as Dictionary)["pn:0"]["hits_left"] == 3 and typeof((good as Dictionary)["pn:0"]["hits_left"]) == TYPE_INT
		and (good as Dictionary).has("pn:6"), "A valid player node block, with a collected pickup, loads with integer hits")
	var bad_blocks: Array = [
		"nodes", {"pn:999": {"hits_left": 1, "respawn_at_hour": 0.0}}, {"tree": {"hits_left": 1, "respawn_at_hour": 0.0}},
		{"pn:0": {"hits_left": -1, "respawn_at_hour": 0.0}}, {"pn:0": {"hits_left": 1.5, "respawn_at_hour": 0.0}},
		{"pn:0": {"hits_left": 13, "respawn_at_hour": 0.0}}, {"pn:0": {"hits_left": 1, "respawn_at_hour": -2.0}},
		{"pn:0": {"hits_left": 1, "respawn_at_hour": INF}}, {"pn:0": {"hits_left": 1}}, {"pn:0": {"hits_left": "1", "respawn_at_hour": 0.0}},
		{"pn:3": {"hits_left": 2, "respawn_at_hour": 0.0}},
	]
	var refused := 0
	for block: Variant in bad_blocks:
		if PlayerGathering.unpack_save(block) == null:
			refused += 1
	_check(refused == bad_blocks.size(), "Unknown ids, negative, fractional, oversized, infinite or missing values are refused (%d/%d)" % [refused, bad_blocks.size()])


# ---- Campaign: the layer --------------------------------------------------------------------------

func _check_layer() -> void:
	var nodes := _player_nodes()
	var camp: Vector3 = _state.valley_layout.camp_position(0)
	var ids := nodes.map(func(node: Node3D) -> String: return str(node.get_meta("player_node_id")))
	var route_nodes := 0
	for spec: Dictionary in PlayerGathering.NODES:
		if not spec.has("site"):
			continue
		var site: Dictionary = _state.valley_layout.source.item_by_id(_state.valley_layout.source.points_of_interest, spec["site"])
		var node := _node(spec["id"])
		if node != null and _flat(node.global_position, _state.valley_layout.at(site["at"])) <= 20.1 \
				and _flat(node.global_position, camp) > 200.0 and _state.world_node.roadside_gathering_clear(node.global_position, 2.5):
			route_nodes += 1
	_check(route_nodes == 19, "Nineteen player nodes stand at eight resource sites along the four roads from camp")
	if "--legacy-pine-art" not in OS.get_cmdline_user_args():
		var pine := _node("pn:0")
		_check(pine.has_meta("player_pine_v2") and not _node("pn:7").has_meta("player_pine_v2")
			and is_equal_approx((pine.get_node("Pivot") as Node3D).position.y, 0.45)
			and (pine.get_node("Remains") as Node3D).visible, "Only the selected player pine pivots above a rooted base")
	_check(ids.size() == 30 and _node("pn:0").get_meta("node_type") == "PLAYER_TREE"
		and _node("pn:1").get_meta("node_type") == "PLAYER_STONE" and _node("pn:2").get_meta("node_type") == "LOOSE_STICKS"
		and _node("pn:4").get_meta("node_type") == "LOOSE_STONES" and _node("pn:6").get_meta("node_type") == "FLINT_NODULE",
		"Original camp ids retained alongside the new flax and flint")
	var near := true
	for id in ["pn:0", "pn:1"]:
		var flat := _flat(_node(id).global_position, camp)
		near = near and flat >= PlayerGathering.PLACE_MIN - 0.1 and flat <= PlayerGathering.PLACE_MAX + 0.1
	_check(near, "The tree and rock stand 12 to 20 m from camp 0")
	var loose_near := true
	for id in LOOSE_IDS:
		var flat := _flat(_node(id).global_position, camp)
		loose_near = loose_near and flat >= 5.9 and flat <= 18.1
	_check(loose_near, "The loose pickups lie 6 to 18 m from camp 0")
	var spots: Dictionary = PlayerGathering.positions(_state)
	var streamed := true
	for node in nodes:
		streamed = streamed and _near(spots.get(str(node.get_meta("player_node_id")), Vector3.INF), node.global_position, 0.01)
	_check(streamed, "Placement comes from the dedicated player_nodes stream")
	var walkable := true
	for id in LOOSE_IDS:
		walkable = walkable and SolidProps.body_of(_node(id)) == null and not PlayerGathering.blocks_movement(_node(id)) \
			and not SolidProps.NODE_PLACEMENT_RADIUS.has(str(_node(id).get_meta("node_type")))
	_check(walkable and PlayerGathering.blocks_movement(_node("pn:0")) and PlayerGathering.blocks_movement(_node("pn:1")),
		"Loose pickups have no body and never block a footprint; the standing tree and rock are solid")
	var marked := true
	var seeded := 0
	for child: Node in _state.resources_container.get_children():
		var kind := str(child.get_meta("node_type", ""))
		if kind in ["TREE", "STONE", "FLINT"]:
			seeded += 1
			marked = marked and child.get_meta("npc_only", false) == true
	_check(seeded > 100 and marked, "Every seeded tree, rock and flint node is marked NPC-only (%d)" % seeded)
	# The split: Interact collects by hand, a swing fells. Seeded trees, rocks and flint allow neither.
	var seeded_tree := _first_seeded("TREE")
	var seeded_stone := _first_seeded("STONE")
	var seeded_flint := _first_seeded("FLINT")
	var berry := _first_seeded("BERRY_BUSH")
	_check(Gathering.can_swing_harvest(_node("pn:0"), _state) and Gathering.can_swing_harvest(_node("pn:1"), _state)
		and not Gathering.can_hand_collect(_node("pn:0"), _state) and not Gathering.can_hand_collect(_node("pn:1"), _state),
		"The player tree and rock are swing-only")
	_check(LOOSE_IDS.all(func(id: String) -> bool: return Gathering.can_hand_collect(_node(id), _state) and not Gathering.can_swing_harvest(_node(id), _state)),
		"Loose pickups are hand-collect only")
	var npc_only := true
	for node: Node in [seeded_tree, seeded_stone, seeded_flint]:
		npc_only = npc_only and node != null and not Gathering.can_hand_collect(node, _state) and not Gathering.can_swing_harvest(node, _state) \
			and not Gathering.can_harvest(node, _state)
	_check(npc_only and berry != null and Gathering.can_hand_collect(berry, _state) and Gathering.can_harvest(berry, _state)
		and not Gathering.can_swing_harvest(berry, _state), "Seeded trees, rocks and flint are neither; berries stay on Interact, and can_harvest follows hand collection")
	var guide_target: Node3D = AwakeningGuide._find_nearest_resource(_state, _node("pn:0").global_position)
	var gather: Dictionary = AwakeningGuide.find_gather_target(_state, _node("pn:0").global_position)
	var worker_target: Node = load("res://scripts/entities/unit_ai_routines.gd").find_nearest_resource_node(["TREE", "STONE", "FLINT", "BERRY_BUSH"],
		_node("pn:0").global_position, 400.0)
	_check(guide_target != null and Gathering.can_hand_collect(guide_target, _state) and not PlayerGathering.is_swing_node(guide_target)
		and gather.get("mode") in ["hand", "swing"] and worker_target != null and not PlayerGathering.is_player_node(worker_target),
		"The guide sends Interact only to hand pickups, and tribe workers never pick a player node")


# ---- Campaign: Interact ----------------------------------------------------------------------------

func _check_interact_split() -> void:
	_leader.equip_loadout("UNARMED", "NONE")
	await _steps(2)
	# A feral beside a seeded tree, with the tree and a berry bush both closer than the feral: Interact reaches the feral.
	var feral := _wild_feral()
	if not _check(feral != null, "A roaming feral is available beside camp"):
		return
	var tree := _clear_seeded("TREE")
	_check(tree != null, "Find a seeded tree clear of pickups and other ferals")
	if tree == null:
		return
	var probe_berry := Node3D.new()
	probe_berry.set_meta("node_type", "BERRY_BUSH")
	_state.resources_container.add_child(probe_berry)
	probe_berry.global_position = tree.global_position + Vector3(0.9, 0.0, 1.4)
	_place(_leader, tree.global_position + Vector3(0.0, 0.0, 1.2))
	_place(feral, tree.global_position + Vector3(0.0, 0.0, 4.4))
	var stock := _stocks()
	var count: int = _state.tutorial_harvest_count
	_log.clear()
	_interact()
	_check(_log_has("before offering food to roaming ferals") and _stocks() == stock and _state.tutorial_harvest_count == count,
		"With a seeded tree and a berry bush closer than the feral, Interact still reaches the feral (no closer-resource steal)")
	if not _log_has("before offering food"):
		print("  log=", _log)
	_state.resources_container.remove_child(probe_berry)
	probe_berry.queue_free()
	_place(feral, tree.global_position + Vector3(60.0, 0.0, 60.0))
	await _steps(1)
	# Interact beside each kind of seeded node grants nothing.
	var untouched := true
	for kind in ["TREE", "STONE", "FLINT"]:
		var node := _clear_seeded(kind)
		if node == null:
			untouched = false
			print("  no clear seeded ", kind)
			continue
		_place(_leader, node.global_position + Vector3(0.0, 0.0, 1.4))
		var before := _stocks()
		var harvested: int = _state.tutorial_harvest_count
		_interact()
		untouched = untouched and _stocks() == before and _state.tutorial_harvest_count == harvested
	_check(untouched, "Interact no longer harvests a seeded tree, rock or flint node")
	var berry := _clear_seeded("BERRY_BUSH")
	if berry != null:
		_place(_leader, berry.global_position + Vector3(0.0, 0.0, 1.2))
		var food := _stock("food")
		var foraged: int = _state.tutorial_harvest_count
		_interact()
		_check(is_equal_approx(_stock("food") - food, 5.0) and _state.tutorial_harvest_count == foraged + 1,
			"Interact still forages a berry bush for 5 Food and a guide credit")


func _check_loose_pickups() -> void:
	_reset_nodes()
	var all_paid := true
	for id: String in LOOSE_IDS:
		var node := _node(id)
		var data := PlayerGathering.class_data(PlayerGathering.node_class(id))
		var resource := str(data["resource"])
		_place(_leader, node.global_position + Vector3(0.0, 0.0, 1.1))
		var before := _stock(resource)
		var count: int = _state.tutorial_harvest_count
		var hour := PlayerGathering.absolute_hour(_state)
		_shoo_ferals(_leader.global_position)
		_log.clear()
		_interact()
		var entry: Dictionary = _state.player_resource_nodes.get(id, {})
		var paid: bool = is_equal_approx(_stock(resource) - before, float(data["yield"])) and _state.tutorial_harvest_count == count + 1 \
			and entry.get("hits_left", -1) == 0 and absf(float(entry.get("respawn_at_hour", 0.0)) - (hour + float(data["respawn_hours"]))) < 0.1
		if not paid:
			print("  ", id, " paid=", _stock(resource) - before, " entry=", entry, " count=", _state.tutorial_harvest_count - count, " log=", _log)
		all_paid = all_paid and paid
	_check(all_paid, "Interact picks up each loose pile once: +4 wood, +4 stone or +3 flint, a guide credit, and a respawn time")
	await _steps(14)
	var hidden := LOOSE_IDS.all(func(id: String) -> bool: return not (_node(id).get_node("Pivot") as Node3D).visible)
	_check(hidden and LOOSE_IDS.all(func(id: String) -> bool: return not Gathering.can_hand_collect(_node(id), _state)),
		"Picked-up piles disappear and can no longer be collected")
	_place(_leader, _node("pn:2").global_position + Vector3(0.0, 0.0, 1.1))
	var again: Dictionary = _state.harvest_player_node("pn:2", _leader, PlayerGathering.HAND_TOOL)
	_check(again.get("ok") == false and again.get("reason") == "felled", "A second claim on a picked-up pile gets nothing")
	_reset_nodes()
	_place(_leader, _node("pn:4").global_position + Vector3(0.0, 0.0, 1.0))
	var stone := _stock("stone")
	var swung: Dictionary = _state.harvest_player_node("pn:4", _leader, "STONE_SPEAR")
	var handed: Dictionary = _state.harvest_player_node("pn:0", _leader, PlayerGathering.HAND_TOOL) if _leader.global_position.distance_to(_node("pn:0").global_position) <= PlayerGathering.MAX_HARVEST_DISTANCE else {"ok": false, "reason": "method"}
	_check(swung.get("ok") == false and swung.get("reason") == "method" and handed.get("ok") == false and handed.get("reason") in ["method", "distance"]
		and _stock("stone") == stone and not _state.player_resource_nodes.has("pn:4"), "The authority refuses a swing at a pickup and a hand on a tree")
	# Two claims on the same pile in one frame: exactly one pays.
	var helper := _spawn_helper(_node("pn:4").global_position + Vector3(1.0, 0.0, 0.0))
	var first: Dictionary = _state.harvest_player_node("pn:4", _leader, PlayerGathering.HAND_TOOL)
	var second: Dictionary = _state.harvest_player_node("pn:4", helper, PlayerGathering.HAND_TOOL)
	_check(first.get("granted") == true and second.get("ok") == false and second.get("reason") == "felled"
		and is_equal_approx(_stock("stone") - stone, 4.0), "Two same-frame claims on one pile pay exactly once")
	_despawn(helper)
	_reset_nodes()


func _check_deposits() -> void:
	# Signature sample: collected once by hand.
	var deposits: Dictionary = _state.world_node._signature_deposits
	var resource := ""
	for key: String in deposits:
		resource = key
		break
	if _check(not resource.is_empty(), "The world has signature deposits"):
		var deposit: Node3D = deposits[resource]
		_check(Gathering.can_hand_collect(deposit, _state) and not Gathering.can_hand_collect(deposit, _state, false)
			and not Gathering.can_swing_harvest(deposit, _state), "A signature deposit is a hand collect, kept off the guide")
		_place(_leader, deposit.global_position + Vector3(0.8, 0.0, 0.0))
		var before := _stock(resource)
		_interact()
		var once := _stock(resource) - before
		_interact()
		_check(is_equal_approx(once, float(Data.SIGNATURE_SAMPLE_AMOUNT)) and is_equal_approx(_stock(resource) - before, once),
			"Interact collects the %s sample once" % resource)
	# Seasonal deposit in season: collected once by hand.
	var seasonal: Node3D = null
	for child: Node in _state.resources_container.get_children():
		if str(child.get_meta("node_type", "")) == "SEASONAL_DEPOSIT" and Gathering.can_hand_collect(child, _state) \
				and Seasonal.DEPOSITS[str(child.get_meta("deposit_id"))][1] in ["stone", "flint", "food"]:
			seasonal = child as Node3D
			break
	if _check(seasonal != null, "An in-season deposit stands in the world"):
		var id := str(seasonal.get_meta("deposit_id"))
		var paid := str(Seasonal.DEPOSITS[id][1])
		_place(_leader, seasonal.global_position + Vector3(0.8, 0.0, 0.0))
		var before := _stock(paid)
		_interact()
		_check(_state.seasonal_deposits_collected.has(id) and is_equal_approx(_stock(paid) - before, 5.0)
			and not Gathering.can_hand_collect(seasonal, _state), "Interact claims the %s deposit once for 5 %s" % [id, paid])
	# The obsidian cache opens on Interact as before.
	var cache: Variant = _state.valley_layout.obsidian_cache_position
	if _check(cache is Vector3, "The valley has an Obsidian Cache"):
		_place(_leader, (cache as Vector3) + Vector3(0.6, 0.0, 0.0))
		var flint := _stock("flint")
		var obsidian := _stock("obsidian")
		_interact()
		_check(_state.obsidian_cache_claimed and is_equal_approx(_stock("flint") - flint, float(Data.OBSIDIAN_CACHE_FLINT))
			and is_equal_approx(_stock("obsidian") - obsidian, float(Data.OBSIDIAN_CACHE_STONE)), "Interact opens the Obsidian Cache once")


# ---- Campaign: swings ------------------------------------------------------------------------------

func _check_miss_and_obstruction() -> void:
	_reset_nodes()
	var tree := _node("pn:0")
	_leader.equip_loadout("UNARMED", "NONE")
	await _steps(2)
	var wood := _stock("wood")
	await _swing_at(tree, 3.6)
	await _swing_at(tree, 1.0, 180.0)
	_check(PlayerGathering.hits_left(_state, "pn:0") == 12 and _stock("wood") == wood,
		"A punch that falls short and a punch facing away both credit nothing")
	_leader.equip_loadout("STONE_SPEAR", "NONE")
	await _steps(2)
	var face := StaticBody3D.new()
	face.name = "TestRockFace"
	face.collision_layer = 1
	face.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 3.0, 0.16)
	shape.shape = box
	face.add_child(shape)
	_scene.add_child(face)
	face.global_position = tree.global_position + Vector3(0.0, 1.2, 1.0)
	await _steps(2)
	await _swing_at(tree, 1.62)
	_check(PlayerGathering.hits_left(_state, "pn:0") == 12 and _stock("wood") == wood,
		"A spear swing with a rock face between the Chieftain and the tree credits nothing")
	_scene.remove_child(face)
	face.queue_free()
	await _steps(2)
	await _swing_at(tree, 1.62)
	_check(PlayerGathering.hits_left(_state, "pn:0") == 9, "With the rock face gone the same swing lands")
	_reset_nodes()


## One stroke, one credit, even when the sweep runs again on the stopped blade during hit-stop.
func _check_one_credit() -> void:
	_reset_nodes()
	var tree := _node("pn:0")
	_leader.equip_loadout("UNARMED", "NONE")
	await _steps(2)
	var result: Dictionary = await _swing_at(tree, 1.0, 0.0, true)
	_check(result.get("resweeps", 0) == 3 and result.get("contact_valid") == true and result.get("hitstop") == true,
		"The stopped blade still touches the trunk during hit-stop, and the sweep runs on it three more times")
	_check(PlayerGathering.hits_left(_state, "pn:0") == 11, "The hit-stop frames add no second credit to the punch (%d left)" % PlayerGathering.hits_left(_state, "pn:0"))
	_reset_nodes()


func _check_fist_tree() -> void:
	var tree := _node("pn:0")
	_leader.equip_loadout("UNARMED", "NONE")
	await _steps(2)
	var wood := _stock("wood")
	var count: int = _state.tutorial_harvest_count
	var shaved := true
	for punch in 11:
		var before := PlayerGathering.hits_left(_state, "pn:0")
		await _swing_at(tree, 1.0)
		shaved = shaved and PlayerGathering.hits_left(_state, "pn:0") == before - 1
	_check(_state.harvest_pieces.pieces.size() == 3 and _stock("wood") == wood
		and _state.tutorial_harvest_count == count, "Loose logs do not pay stock or milestones")
	await _hold_interact()
	_check(shaved, "Each real punch at the tree removes exactly one strike, one credit per stroke")
	_check(PlayerGathering.hits_left(_state, "pn:0") == 1 and is_equal_approx(_stock("wood") - wood, 15.0)
		and _state.tutorial_harvest_count == count + 3, "Eleven punches pay three yields of wood and three tutorial credits")
	_check((tree.get_node("Pivot/Visual/ChopNotch") as Node3D).visible, "The chop notch shows in the worked trunk")
	var hour := PlayerGathering.absolute_hour(_state)
	await _swing_at(tree, 1.0)
	_key(KEY_E)
	var entry: Dictionary = _state.player_resource_nodes.get("pn:0", {})
	_check(entry.get("hits_left", -1) == 0 and is_equal_approx(_stock("wood") - wood, 20.0)
		and absf(float(entry.get("respawn_at_hour", 0.0)) - (hour + 36.0)) < 0.1 and _log_has("The tree comes down."),
		"The twelfth punch fells the tree for 20 wood, the same as four tool swings, and sets a 36-hour respawn")
	await _steps(30)
	_check((tree.get_node("Pivot") as Node3D).visible and (tree.get_node("Remains") as Node3D).visible
		and absf((tree.get_node("Pivot") as Node3D).basis.get_euler().length()) > 0.2, "The trunk topples over the new stump")
	await _steps(TOPPLE_FRAMES)
	_check((tree.get_node("Remains") as Node3D).visible and not (tree.get_node("Pivot") as Node3D).visible
		and not PlayerGathering.blocks_movement(tree), "The tree settles into a walkable stump")
	_check(not Ecology.is_in_cover(_state, tree.global_position + Vector3(0.6, 0.0, 0.0))
		or _seeded_cover_near(tree.global_position), "A felled player tree no longer counts as stealth cover")
	var stamp: float = entry["respawn_at_hour"]
	await _swing_at(tree, 1.0)
	_check(is_equal_approx(_stock("wood") - wood, 20.0) and is_equal_approx(_state.player_resource_nodes["pn:0"]["respawn_at_hour"], stamp),
		"Punching the stump yields nothing and keeps its respawn time")


## The felled tree from the fist check stays a stump through every season, and its art comes back only when it regrows.
func _check_season_persistence() -> void:
	var tree := _node("pn:0")
	var visual := tree.get_node("Pivot/Visual") as Node3D
	var stays: bool = visual.get_meta(Seasonal.FELLED_META, false) == true and _art_hidden(visual)
	for season in [1, 2, 3, 0]:
		PlayerGathering.sync_season(tree, season)
		stays = stays and _art_hidden(visual) and not (tree.get_node("Pivot") as Node3D).visible \
			and (tree.get_node("Remains") as Node3D).visible
	var day: int = _state.day_count
	_state.day_count = day + DailyCycle.DAYS_PER_SEASON
	_state.world_node._refresh_season()
	stays = stays and _art_hidden(visual)
	_state.day_count = day
	_state.world_node._refresh_season()
	stays = stays and _art_hidden(visual) and visual.get_node_or_null("WorkedMark") != null
	_check(stays, "Season swaps never show a felled tree's art: it stays a stump through summer, autumn, winter and spring")
	_state.player_resource_nodes.erase("pn:0")
	_state.world_node.sync_player_node("pn:0", false, Vector3.ZERO, true)
	PlayerGathering.sync_season(tree, _state.get_season_index())
	var layer := visual.get_node_or_null("SeasonVisual") as Node3D
	_check((tree.get_node("Pivot") as Node3D).visible and (tree.get_node("Remains") as Node3D).visible == tree.has_meta("player_pine_v2")
		and visual.get_meta(Seasonal.FELLED_META, true) == false and (layer == null or layer.visible)
		and (visual.get_node("WorkedMark") as Node3D).visible and PlayerGathering.blocks_movement(tree)
		and not (visual.get_node("ChopNotch") as Node3D).visible, "A regrown tree wears its season's art, its blaze and its body again")
	await _steps(70)
	_check((tree.get_node("Pivot") as Node3D).scale.is_equal_approx(Vector3.ONE), "The regrown tree grows in to full size")


func _check_spear_rock() -> void:
	_reset_nodes()
	var rock := _node("pn:1")
	_leader.equip_loadout("STONE_SPEAR", "NONE")
	await _steps(2)
	var stone := _stock("stone")
	var shrank := true
	var staged := true
	var last_scale := 1.0
	for swing in 4:
		await _swing_at(rock, 1.45)
		var scale := float(rock.get_meta("wear_scale", 1.0))
		shrank = shrank and scale < last_scale
		staged = staged and _visible_chips(rock) == swing + 1
		last_scale = scale
	_shoo_ferals(_leader.global_position)
	var target: Dictionary = _pc.PlayerInteraction.get_active_interact_target(_pc)
	_check(str(target.get("id", "")).begins_with("piece:"), "The nearest stone owns Interact: " + str(target.get("verb")))
	await _hold_interact()
	if _stock("stone") != stone + 20:
		print("Stone delta=", _stock("stone") - stone, " unclaimed=", _state.harvest_pieces.snapshot(), " leader=", _leader.global_position)
	_check(PlayerGathering.hits_left(_state, "pn:1") == 3 and is_equal_approx(_stock("stone") - stone, 20.0) and shrank,
		"Four spear swings each pay five stone and visibly wear the rock down")
	_check(staged, "Each yield drops one more stone chip at the rock's foot")
	await _swing_at(rock, 1.45)
	_key(KEY_E)
	_check(PlayerGathering.is_felled(_state, "pn:1") and is_equal_approx(_stock("stone") - stone, 25.0)
		and (rock.get_node("Remains") as Node3D).visible and not (rock.get_node("Pivot") as Node3D).visible
		and _visible_chips(rock) == 0 and not PlayerGathering.blocks_movement(rock)
		and _log_has("The rock breaks apart."), "The fifth swing breaks the rock into walkable rubble for 25 stone in all")


func _check_flax_and_flint() -> void:
	_reset_nodes()
	var plant := _node("pn:24")
	_place(_leader, plant.global_position)
	var fiber := _stock("fiber")
	_pc._harvest_cd = 0.0
	_key(KEY_E)
	_check(_stock("fiber") == fiber + 4 and PlayerGathering.is_felled(_state, "pn:24"), "Interact harvests flax once")
	var vein := _node("pn:23")
	var flint := _stock("flint")
	for i in 3:
		await _swing_at(vein, 1.45)
	_check(_state.harvest_pieces.pieces.size() == 3 and _stock("flint") == flint
		and PlayerGathering.is_felled(_state, "pn:23"), "Three physical strokes release three flint pieces without credit")
	_key(KEY_E)
	await _steps(23)
	_check(_stock("flint") == flint + 3 and _state.harvest_pieces.pieces.size() == 2, "Tap takes one and release cancels sweep")
	await _hold_interact()
	_check(_stock("flint") == flint + 9 and _state.harvest_pieces.pieces.is_empty(), "Hold sweeps remaining nearby flint")
	_reset_nodes()


func _hold_interact() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_E
	event.physical_keycode = KEY_E
	event.pressed = true
	root.push_input(event, true)
	await _steps(23)
	event.pressed = false
	root.push_input(event, true)


func _check_gates() -> void:
	_reset_nodes()
	var tree := _node("pn:0")
	_leader.equip_loadout("UNARMED", "NONE")
	await _steps(2)
	_state.is_exhausted = true
	_log.clear()
	await _swing_at(tree, 1.0)
	_check(PlayerGathering.hits_left(_state, "pn:0") < 12 and _log_has("half yield"),
		"An exhausted Chieftain's swing still harvests, at half yield, and says why")
	_state.is_exhausted = false
	_place(_leader, tree.global_position + Vector3(0.0, 0.0, 9.0))
	var far: Dictionary = _state.harvest_player_node("pn:0", _leader, "STONE_SPEAR")
	_check(far.get("ok") == false and far.get("reason") == "distance", "The authority refuses a claim from beyond reach")
	# Two harvesters in the same frame on the last yield: exactly one wins.
	_place(_leader, tree.global_position + Vector3(0.0, 0.0, 1.5))
	var helper := _spawn_helper(tree.global_position + Vector3(1.5, 0.0, 0.0))
	_state.player_resource_nodes["pn:0"] = {"hits_left": 1, "respawn_at_hour": 0.0}
	var wood := _stock("wood")
	var first: Dictionary = _state.harvest_player_node("pn:0", _leader, "UNARMED")
	var second: Dictionary = _state.harvest_player_node("pn:0", helper, "STONE_SPEAR")
	_check(first.get("ok") == true and first.get("felled") == true and first.get("granted") == true
		and second.get("ok") == false and second.get("reason") == "felled" and _stock("wood") == wood and _state.harvest_pieces.pieces.size() == 1,
		"Two harvesters claiming the last yield in one frame: exactly one is paid")
	_despawn(helper)
	_check(_state.harvest_player_node("pn:999", _leader, "UNARMED").get("ok") == false
		and _state.harvest_player_node("pn:1", null, "UNARMED").get("ok") == false, "Unknown nodes and missing harvesters are refused")


func _check_respawn() -> void:
	# The clock tick.
	_reset_nodes()
	_state.player_resource_nodes["pn:0"] = {"hits_left": 0, "respawn_at_hour": PlayerGathering.absolute_hour(_state) + 36.0}
	_state.world_node.sync_player_node("pn:0")
	_state.world_node._refresh_player_nodes(2.0)
	_check(PlayerGathering.is_felled(_state, "pn:0"), "A felled tree stays down before its respawn hour")
	var due: float = _state.player_resource_nodes["pn:0"]["respawn_at_hour"]
	_state.day_count += 1
	_state.world_node._refresh_player_nodes(2.0)
	_check(PlayerGathering.is_felled(_state, "pn:0") and PlayerGathering.absolute_hour(_state) < due,
		"After 24 game hours the tree is still a stump")
	_state.day_count += 1
	_state.world_node._refresh_player_nodes(2.0)
	_check(not _state.player_resource_nodes.has("pn:0") and (_node("pn:0").get_node("Pivot") as Node3D).visible
		and (_node("pn:0").get_node("Remains") as Node3D).visible == _node("pn:0").has_meta("player_pine_v2") and PlayerGathering.blocks_movement(_node("pn:0")),
		"Once 36 game hours pass the tree stands full and solid again")
	# Flint takes 72 hours.
	_state.player_resource_nodes["pn:6"] = {"hits_left": 0, "respawn_at_hour": PlayerGathering.absolute_hour(_state) + 72.0}
	_state.world_node.sync_player_node("pn:6")
	_state.day_count += 2
	_state.world_node._refresh_player_nodes(2.0)
	var flint_waits := PlayerGathering.is_felled(_state, "pn:6")
	_state.day_count += 1
	_state.world_node._refresh_player_nodes(2.0)
	_check(flint_waits and not PlayerGathering.is_felled(_state, "pn:6") and (_node("pn:6").get_node("Pivot") as Node3D).visible,
		"A picked flint nodule is still gone after 48 hours and back after 72")
	# Midnight: GameState's day rollover restores a node due at 00:00 without waiting for the clock tick.
	_reset_nodes()
	var day: int = _state.day_count
	_state.player_resource_nodes["pn:1"] = {"hits_left": 0, "respawn_at_hour": float(day) * 24.0}
	_state.player_resource_nodes["pn:2"] = {"hits_left": 0, "respawn_at_hour": float(day) * 24.0 + 30.0}
	_state.world_node.sync_player_node("pn:1")
	_state.world_node.sync_player_node("pn:2")
	_state.time_of_day = 23.99
	_state._process(1.0)
	_check(_state.day_count == day + 1 and not PlayerGathering.is_felled(_state, "pn:1") and (_node("pn:1").get_node("Pivot") as Node3D).visible
		and PlayerGathering.blocks_movement(_node("pn:1")) and PlayerGathering.is_felled(_state, "pn:2"),
		"Midnight restores the rock due at 00:00, solid again, and keeps a pile that is not yet due")
	# Sleeping from 02:00 to dawn restores a node due at 05:00.
	_reset_nodes()
	_state.time_of_day = 2.0
	var at_two := PlayerGathering.absolute_hour(_state)
	_state.player_resource_nodes["pn:0"] = {"hits_left": 0, "respawn_at_hour": at_two + 3.0}
	_state.player_resource_nodes["pn:3"] = {"hits_left": 0, "respawn_at_hour": at_two + 30.0}
	_state.world_node.sync_player_node("pn:0")
	_state.world_node.sync_player_node("pn:3")
	var slept: Dictionary = _state.sleep_until_dawn()
	if is_instance_valid(_state.hud_controller) and _state.hud_controller.get("_overlays") != null:
		_state.hud_controller._overlays.close_daily_report()
	_check(slept.get("ok") == true and is_equal_approx(float(_state.time_of_day), DailyCycle.WAKE_HOUR)
		and not PlayerGathering.is_felled(_state, "pn:0") and (_node("pn:0").get_node("Pivot") as Node3D).visible
		and PlayerGathering.blocks_movement(_node("pn:0")) and PlayerGathering.is_felled(_state, "pn:3"),
		"Sleeping until dawn restores the tree due at 05:00 and keeps a pile that is not yet due")
	_state.time_of_day = 9.0
	_reset_nodes()


func _check_npc_claims() -> void:
	_reset_nodes()
	var routines: Script = load("res://scripts/entities/unit_ai_routines.gd")
	var tree := _node("pn:0")
	var workers: Array[Node] = []
	for role: int in [Data.Role.LUMBERJACK, Data.Role.STONEKNAPPER, Data.Role.FORAGER]:
		workers.append(_spawn_helper(tree.global_position + Vector3(1.2, 0.0, 0.0), role))
	var never := true
	for step in 6:
		for worker: Node in workers:
			worker._day_work_routine(0.5)
			var target: Variant = worker.get("_target_node")
			never = never and not (target is Node and PlayerGathering.is_player_node(target as Node))
	var claims := 0
	for node in _player_nodes():
		claims += int(node.get_meta(routines.GATHER_CLAIMS, 0))
	_check(never, "Woodcutters, stoneknappers and foragers working beside the player nodes never target one")
	_check(claims == 0, "Player nodes carry no NPC gather claims (%d)" % claims)
	for worker: Node in workers:
		_despawn(worker)


func _appearance_paths() -> Dictionary:
	var paths := {}
	if "--legacy-eden-art" in OS.get_cmdline_user_args():
		return paths
	for id in ["pn:0", "pn:2", "pn:4", "pn:6", "pn:23", "pn:24"]:
		var node := _node(id)
		var visual := node.get_node("Pivot/Visual")
		var key := str(node.get_meta("player_node_class"))
		if key == "TREE":
			if "--legacy-pine-art" in OS.get_cmdline_user_args():
				continue
			visual = visual.get_child(0)
			key = "windbent_pine_v2"
		var path := visual.scene_file_path
		var prefix := "res://assets/models/final_four/eden/"
		_check(path in [prefix + key + "__eden_a.glb", prefix + key + "__eden_b.glb"], "Exact player resource family " + id)
		paths[id] = path
		if id in ["pn:0", "pn:23"]:
			var stump := "windbent_pine_stump" if id == "pn:0" else "FLINT_depleted"
			_check(node.get_node("Remains").get_child(0).scene_file_path == path.replace(key + "__", stump + "__"), "Matching depleted state " + id)
	return paths


func _check_saves() -> void:
	var appearances := _appearance_paths()
	print("RESOURCE SCENES ", appearances)
	_reset_nodes()
	_state.player_resource_nodes["pn:0"] = {"hits_left": 7, "respawn_at_hour": 0.0}
	_state.player_resource_nodes["pn:1"] = {"hits_left": 0, "respawn_at_hour": PlayerGathering.absolute_hour(_state) + 30.0}
	_state.player_resource_nodes["pn:5"] = {"hits_left": 0, "respawn_at_hour": PlayerGathering.absolute_hour(_state) + 20.0}
	for id in ["pn:0", "pn:1", "pn:5"]:
		_state.world_node.sync_player_node(id)
	var flint := _node("pn:22")
	var flint_at := flint.global_position
	_place(_leader, flint_at + Vector3.RIGHT)
	var stock := _stock("flint")
	_interact()
	var flint_state: Dictionary = _state.player_resource_nodes.get("pn:22", {})
	_check(is_equal_approx(_stock("flint") - stock, 3.0) and flint_state.get("hits_left") == 0
		and is_equal_approx(float(flint_state.get("respawn_at_hour", 0.0)), PlayerGathering.absolute_hour(_state) + 72.0),
		"Interact collects roadside flint and starts its 72-hour respawn")
	var tree_at: Vector3 = _node("pn:0").global_position
	var saved: Dictionary = _state.player_resource_nodes.duplicate(true)
	_state.harvest_pieces.drop(_state, "wood", 2.5, flint_at, _leader.global_position)
	_check(_state.save_game(SLOT), "Save a v5 snapshot with a worked tree, a broken rock and a picked-up pile")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SLOT))
	_check(raw.has("player_resource_nodes") and not Save.unpack(raw.duplicate(true)).is_empty(), "The save carries player_resource_nodes and validates")
	var legacy := raw.duplicate(true)
	legacy.erase("player_resource_nodes")
	legacy.erase("harvest_pieces")
	_check(not Save.unpack(legacy.duplicate(true)).is_empty(), "A v5 file without the key still loads")
	for broken: Variant in [{"pn:5": {"hits_left": 2, "respawn_at_hour": 0.0}}, {"pn:0": {"hits_left": -3, "respawn_at_hour": 0.0}}, [],
			{"pn:999": {"hits_left": 0, "respawn_at_hour": 0.0}}]:
		var bad := raw.duplicate(true)
		bad["player_resource_nodes"] = broken
		_check(Save.unpack(bad).is_empty(), "A malformed player_resource_nodes block refuses the file: %s" % JSON.stringify(broken))
	_state.player_resource_nodes.clear()
	var warm: bool = _state.load_game(SLOT)
	_check(warm and appearances == _appearance_paths(), "Warm reload retains resource variants")
	_check(warm and _state.harvest_pieces.pieces.size() == 1 and _state.harvest_pieces.pieces[0].amount == 2.5,
		"Warm reload replaces loose stock without duplication")
	_check(warm and _same_nodes(saved) and _near(_node("pn:0").global_position, tree_at, 0.01) and _shows_saved_state(),
		"Warm load restores the worked tree, the broken rock, the picked pile and their places")
	if not warm or not _same_nodes(saved):
		print("  warm=", warm, " nodes=", _state.player_resource_nodes, " saved=", saved, " tree=", _node("pn:0").global_position, " was=", tree_at)
	# F9 saves to the campaign slot and F10 loads it back, through the HUD.
	_leader = _state.get_faction_leader(0)
	_state.player_resource_nodes = saved.duplicate(true)
	await _steps(2)
	_key(KEY_F9)
	await _steps(2)
	_state.player_resource_nodes.clear()
	for id in ["pn:0", "pn:1", "pn:5"]:
		_state.world_node.sync_player_node(id)
	_key(KEY_F10)
	await _steps(3)
	_check(_same_nodes(saved) and _shows_saved_state() and _near(_node("pn:0").global_position, tree_at, 0.01),
		"F9 then F10 restores the partly worked tree, the broken rock and the picked pile")
	if not _same_nodes(saved):
		print("  f10 nodes=", _state.player_resource_nodes, " saved=", saved)
	# Cold Continue: a freshly mounted campaign loads the same slot the way Continue does.
	_unmount()
	await process_frame
	_mount()
	await process_frame
	var cold: bool = _state.load_game()
	_check(cold and appearances == _appearance_paths(), "Continue retains resource variants")
	_check(cold and _near(_node("pn:22").global_position, flint_at, 0.01) and not _node("pn:22").get_node("Pivot").visible and _same_nodes(saved) and _near(_node("pn:0").global_position, tree_at, 0.01) and _shows_saved_state(),
		"Cold Continue restores the same nodes from disk")
	if not cold or not _same_nodes(saved):
		print("  cold=", cold, " nodes=", _state.player_resource_nodes, " saved=", saved, " tree=", _node("pn:0").global_position, " was=", tree_at)
	_leader = _state.get_faction_leader(0)
	await _steps(3)
	_place(_leader, _node("pn:0").global_position + Vector3(0.0, 0.0, 1.0))
	_leader.equip_loadout("STONE_SPEAR", "NONE")
	_pc.set_first_person(true)
	await _steps(2)
	await _swing_at(_node("pn:0"), 1.0)
	_check(PlayerGathering.hits_left(_state, "pn:0") == 4, "After a cold load the same tree keeps taking swings")
	var legacy_path := "user://verify_player_gathering_legacy.json"
	var file := FileAccess.open(legacy_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	var plain: bool = _state.load_game(legacy_path)
	_check(plain and _state.player_resource_nodes.is_empty() and PlayerGathering.hits_left(_state, "pn:0") == 12
		and (_node("pn:1").get_node("Pivot") as Node3D).visible and (_node("pn:5").get_node("Pivot") as Node3D).visible,
		"Loading a file without the key leaves every player node full")
	if not plain or not _state.player_resource_nodes.is_empty():
		print("  plain=", plain, " nodes=", _state.player_resource_nodes, " log=", _log.slice(-4))
	var malformed := raw.duplicate(true)
	malformed["player_resource_nodes"] = {"pn:0": {"hits_left": 2.5, "respawn_at_hour": 0.0}}
	file = FileAccess.open(legacy_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(malformed))
	file.close()
	_check(not _state.load_game(legacy_path) and _state.game_active, "Loading a malformed key is refused and the running campaign continues")
	DirAccess.remove_absolute(legacy_path)
	DirAccess.remove_absolute(SLOT)


func _check_cave_start() -> void:
	var cavern: Node = _state.opening_cavern()
	_check(cavern != null and cavern.is_pending() and cavern.mouth_position.is_finite(), "The Waking Hollow start places its mouth")
	var clear := true
	for node in _player_nodes():
		clear = clear and not PlayerGathering.in_mouth_lane(node.global_position, cavern.mouth_position, cavern.mouth_yaw)
	_check(_player_nodes().size() >= 2 and _node("pn:0") != null and _node("pn:1") != null and clear,
		"The player nodes (%d) stand clear of the Waking Hollow approach" % _player_nodes().size())
	var spots := {}
	for node in _player_nodes():
		spots[str(node.get_meta("player_node_id"))] = node.global_position
	_check(_state.save_game(SLOT), "Save at the cave mouth")
	_unmount()
	await process_frame
	_mount()
	await process_frame
	var same: bool = _state.load_game(SLOT) and _player_nodes().size() == spots.size()
	for id: String in spots:
		same = same and _node(id) != null and _near(_node(id).global_position, spots[id], 0.01)
	_check(same, "A cold load puts the nodes back in the same places")
	var held: Dictionary = _state.harvest_player_node("pn:0", _state.get_faction_leader(0), "STONE_SPEAR")
	_check(held.get("ok") == false, "Nothing harvests while the Waking Hollow holds the world")
	DirAccess.remove_absolute(SLOT)


# ---- Helpers ------------------------------------------------------------------------------------

func _start(cave: bool) -> bool:
	if _state.game_active:
		_unmount()
		await process_frame
		_mount()
		await process_frame
	if not _state.start_new_campaign("Ada", "Gathering QA", Data.Lineage.CRAG_BORN, "crown_ridges", true, SEED, cave):
		_check(false, "Start a seeded Crown Ridges campaign")
		return false
	_leader = _state.get_faction_leader(0)
	_state.colony_simulation.auto_hysteresis = false
	_pc.set_first_person(true)
	await _steps(3)
	return _check(_player_nodes().size() == PlayerGathering.NODES.size() or (cave and _player_nodes().size() >= 2),
		"The %s start builds the player nodes (%d)" % ["Waking Hollow" if cave else "valley", _player_nodes().size()])


## Drive the held weapon through the resource and keep pushing during hit-stop.
## yaw is the camera yaw in degrees, as PlayerController.cam_yaw keeps it; 0 faces the node from its +Z side.
func _swing_at(node: Node3D, distance: float, yaw: float = 0.0, resweep: bool = false) -> Dictionary:
	_pc.reset_cooldowns()
	_leader._stagger_remaining = 0.0
	_place(_leader, node.global_position + Vector3(0.0, 0.0, distance))
	_pc.cam_yaw = yaw
	_pc.fp_pitch = 0.0
	_pc._update_camera(0.0)
	await _steps(2)
	var id := str(node.get_meta("player_node_id", ""))
	var start_hits := PlayerGathering.hits_left(_state, id)
	var report := {"resweeps": 0, "contact_valid": false, "hitstop": false}
	var combat: RefCounted = _pc._chieftain_combat
	if combat.solid != null:
		combat.solid.reset_aim()
	_pc.fp_pitch = -25.0 if id in ["pn:1", "pn:23"] else -8.0
	_pc._update_camera(0.0)
	Stroke.arm(self, true)
	Stroke.thrust_key(self, true)
	for frame in 26:
		Stroke.drag_arm(self, Vector2(0.0, 14.0 if frame < 6 else -34.0))
		await physics_frame
		if PlayerGathering.hits_left(_state, id) == start_hits:
			continue
		if resweep:
			var blade: PackedVector3Array = combat.blade
			report["hitstop"] = float(combat.hitstop_remaining) > 0.0
			report["contact_valid"] = blade.size() == 2 and PlayerGathering.strike_contact(node, blade[0], blade[1]) != Vector3.INF
			for i in 3:
				Stroke.drag_arm(self, Vector2(0.0, -10.0))
				await physics_frame
				report["resweeps"] += 1
		break
	Stroke.arm(self, false)
	Stroke.thrust_key(self, false)
	await _steps(4)
	return report


## Same ids and hits, and respawn hours within the precision a JSON round trip keeps.
func _same_nodes(expected: Dictionary) -> bool:
	if _state.player_resource_nodes.size() != expected.size():
		return false
	for id: String in expected:
		var got: Dictionary = _state.player_resource_nodes.get(id, {})
		if got.get("hits_left", -1) != expected[id]["hits_left"] \
				or absf(float(got.get("respawn_at_hour", -1.0)) - float(expected[id]["respawn_at_hour"])) > 0.01:
			return false
	return true


## The visuals of the saved state: the tree standing and notched, the rock in rubble and worn down, pn:5 gone.
func _shows_saved_state() -> bool:
	var tree := _node("pn:0")
	var rock := _node("pn:1")
	var pile := _node("pn:5")
	if tree == null or rock == null or pile == null:
		return false
	return (tree.get_node("Pivot") as Node3D).visible and (tree.get_node("Pivot/Visual/ChopNotch") as Node3D).visible \
		and (rock.get_node("Remains") as Node3D).visible and not (rock.get_node("Pivot") as Node3D).visible \
		and absf(float(rock.get_meta("wear_scale")) - PlayerGathering.ROCK_MIN_SCALE) < 0.01 and not PlayerGathering.blocks_movement(rock) \
		and not (pile.get_node("Pivot") as Node3D).visible


func _reset_nodes() -> void:
	_state.harvest_pieces.clear()
	_state.player_resource_nodes.clear()
	for spec: Dictionary in PlayerGathering.NODES:
		_state.world_node.sync_player_node(str(spec["id"]))


## True when none of the visual's own art shows: the season layer and the base model are hidden.
func _art_hidden(visual: Node3D) -> bool:
	for child: Node in visual.get_children():
		if child is Node3D and not child.has_meta("season_keep") and not child.is_queued_for_deletion() and (child as Node3D).visible:
			return false
	return true


func _visible_chips(rock: Node3D) -> int:
	var chips := rock.get_node_or_null("WearChips")
	var count := 0
	if chips != null:
		for chip: Node in chips.get_children():
			count += 1 if (chip as Node3D).visible else 0
	return count


func _seeded_cover_near(at: Vector3) -> bool:
	for child: Node in _state.resources_container.get_children():
		if str(child.get_meta("node_type", "")) in ["TREE", "BERRY_BUSH"] \
				and (child as Node3D).global_position.distance_to(at) < Ecology.COVER_NODE_RADIUS + 1.0:
			return true
	return false


func _first_seeded(kind: String) -> Node3D:
	for child: Node in _state.resources_container.get_children():
		if str(child.get_meta("node_type", "")) == kind and not PlayerGathering.is_player_node(child):
			return child as Node3D
	return null


## A seeded node of `kind` with nothing to hand-collect and no feral within reach, so Interact beside it has no
## other target.
func _clear_seeded(kind: String) -> Node3D:
	var camp: Vector3 = _state.valley_layout.camp_position(0)
	var best: Node3D = null
	var best_d := INF
	for child: Node in _state.resources_container.get_children():
		if str(child.get_meta("node_type", "")) != kind or PlayerGathering.is_player_node(child):
			continue
		var at := (child as Node3D).global_position
		var d := _flat(at, camp)
		if d >= best_d or d > 400.0:
			continue
		var crowded := false
		for other: Node in _state.resources_container.get_children():
			if other != child and other is Node3D and Gathering.can_hand_collect(other, _state) \
					and (other as Node3D).global_position.distance_to(at) < 7.0:
				crowded = true
				break
		if not crowded:
			for unit: Node in _state.spatial_index.query_units_in_radius(at, 7.0):
				if int(unit.get("faction_id")) != 0:
					crowded = true
					break
		if not crowded:
			best = child as Node3D
			best_d = d
	return best


func _wild_feral() -> Node3D:
	for unit: Node in _state.get_faction_units(-1, true):
		if unit.get("is_dead") != true and str(unit.get("feral_state")) in ["", "roaming", "wary"]:
			return unit as Node3D
	return null


## A roaming feral in reach takes Interact first, as in play; move any near the Chieftain well away.
func _shoo_ferals(from: Vector3) -> void:
	for unit: Node in _state.get_faction_units(-1, true):
		var body := unit as Node3D
		if body != null and body.global_position.distance_to(from) < 12.0:
			_place(body, from + (body.global_position - from).normalized() * 60.0 + Vector3(60.0, 0.0, 0.0))


func _spawn_helper(at: Vector3, role: int = Data.Role.FORAGER) -> Node3D:
	var colony: Node = _state.faction_controllers[0]
	var unit: Node3D = colony.spawn_colonist(_state.ground_for_overhaul(at), Data.Lineage.CRAG_BORN, Data.Gender.MALE, role)
	_state.spatial_index.update_unit(unit)
	return unit


func _despawn(unit: Node) -> void:
	if not is_instance_valid(unit):
		return
	_state.spatial_index.unregister_unit(unit as Node3D)
	if unit.get_parent() != null:
		unit.get_parent().remove_child(unit)
	unit.queue_free()


func _player_nodes() -> Array[Node3D]:
	return _state.world_node.player_nodes() if is_instance_valid(_state.world_node) else ([] as Array[Node3D])


func _node(id: String) -> Node3D:
	return _state.world_node.player_node(id)


func _stock(resource: String) -> float:
	return float(_state.factions[0]["resources"].get(resource, 0.0))


func _stocks() -> Dictionary:
	return (_state.factions[0]["resources"] as Dictionary).duplicate()


func _log_has(text: String) -> bool:
	for line in _log:
		if line.contains(text):
			return true
	return false


func _place(unit: Node3D, at: Vector3) -> void:
	unit.global_position = _state.ground_for_overhaul(at)
	_state.spatial_index.update_unit(unit)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _near(a: Vector3, b: Vector3, reach: float) -> bool:
	return a.is_finite() and b.is_finite() and a.distance_to(b) <= reach


func _interact() -> void:
	_pc._harvest_cd = 0.0
	_pc._try_interact_or_harvest()


func _mount() -> void:
	_scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(_scene)
	_pc = _state.player_controller


func _unmount() -> void:
	_state.end_campaign()
	root.remove_child(_scene)
	_scene.queue_free()


func _mouse(which: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = which
	event.position = root.get_visible_rect().size * 0.5
	event.pressed = pressed
	root.push_input(event, true)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		root.push_input(event, true)


func _steps(count: int) -> void:
	for i in count:
		await physics_frame


func _check(condition: bool, message: String) -> bool:
	_checks += 1
	if condition:
		print("PASS ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)
	return condition


func _finish() -> void:
	if _failures == 0:
		print("PLAYER GATHERING VERIFICATION PASSED (%d checks)" % _checks)
	else:
		push_error("PLAYER GATHERING VERIFICATION FAILED (%d of %d failed)" % [_failures, _checks])
	quit(0 if _failures == 0 else 1)
