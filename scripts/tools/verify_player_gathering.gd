extends SceneTree
## Physical gathering, Job 1 slice (G0+G1): the player node layer, the harvest authority and swing contact.
## Drives real left-click swings with fists and a spear at the camp 0 tree and rock, then checks yields, one credit
## per stroke, exhaustion, the last-yield claim, respawn, NPC-only exclusions, the optional v5 key with legacy and
## malformed files, warm and cold reloads, and placement clear of the Waking Hollow approach.

const Data = preload("res://scripts/core/game_data.gd")
const Save = preload("res://scripts/core/campaign_save.gd")
const PlayerGathering = preload("res://scripts/core/player_gathering.gd")
const Gathering = preload("res://scripts/core/gathering_rules.gd")
const AwakeningGuide = preload("res://scripts/core/awakening_guide.gd")
const Ecology = preload("res://scripts/entities/wildlife_ecology.gd")
const SLOT := "user://verify_player_gathering.json"
const SEED := 424242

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
	await _check_fist_tree()
	await _check_spear_rock()
	await _check_gates()
	await _check_respawn()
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
	var good: Variant = PlayerGathering.unpack_save({"pn:0": {"hits_left": 3.0, "respawn_at_hour": 0.0},
		"pn:1": {"hits_left": 0, "respawn_at_hour": 61.5}})
	_check(good is Dictionary and (good as Dictionary)["pn:0"]["hits_left"] == 3 and typeof((good as Dictionary)["pn:0"]["hits_left"]) == TYPE_INT,
		"A valid player node block loads with integer hits")
	var bad_blocks: Array = [
		"nodes", {"pn:9": {"hits_left": 1, "respawn_at_hour": 0.0}}, {"tree": {"hits_left": 1, "respawn_at_hour": 0.0}},
		{"pn:0": {"hits_left": -1, "respawn_at_hour": 0.0}}, {"pn:0": {"hits_left": 1.5, "respawn_at_hour": 0.0}},
		{"pn:0": {"hits_left": 13, "respawn_at_hour": 0.0}}, {"pn:0": {"hits_left": 1, "respawn_at_hour": -2.0}},
		{"pn:0": {"hits_left": 1, "respawn_at_hour": INF}}, {"pn:0": {"hits_left": 1}}, {"pn:0": {"hits_left": "1", "respawn_at_hour": 0.0}},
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
	ids.sort()
	_check(ids == ["pn:0", "pn:1"] and _node("pn:0").get_meta("node_type") == "PLAYER_TREE"
		and _node("pn:1").get_meta("node_type") == "PLAYER_STONE", "Camp 0 has exactly one player tree and one player rock")
	var near := true
	for node in nodes:
		var flat := Vector2(node.global_position.x - camp.x, node.global_position.z - camp.z).length()
		near = near and flat >= PlayerGathering.PLACE_MIN - 0.1 and flat <= PlayerGathering.PLACE_MAX + 0.1
	_check(near, "Both player nodes stand 12 to 20 m from camp 0")
	var spots: Dictionary = PlayerGathering.positions(_state)
	_check(_near(spots.get("pn:0", Vector3.INF), _node("pn:0").global_position, 0.01)
		and _near(spots.get("pn:1", Vector3.INF), _node("pn:1").global_position, 0.01), "Placement comes from the dedicated player_nodes stream")
	var marked := true
	var seeded := 0
	for child: Node in _state.resources_container.get_children():
		var kind := str(child.get_meta("node_type", ""))
		if kind in ["TREE", "STONE", "FLINT"]:
			seeded += 1
			marked = marked and child.get_meta("npc_only", false) == true
	_check(seeded > 100 and marked, "Every seeded tree, rock and flint node is marked NPC-only (%d)" % seeded)
	var excluded := true
	for node in nodes:
		excluded = excluded and not Gathering.can_harvest(node, _state)
	var guide_target: Node3D = AwakeningGuide._find_nearest_resource(_state, _node("pn:0").global_position)
	var worker_target: Node = load("res://scripts/entities/unit_ai_routines.gd").find_nearest_resource_node(["TREE", "STONE", "FLINT", "BERRY_BUSH"],
		_node("pn:0").global_position, 400.0)
	_check(excluded and guide_target != null and not PlayerGathering.is_player_node(guide_target)
		and worker_target != null and not PlayerGathering.is_player_node(worker_target),
		"Interact, the guide and tribe workers never pick a player node")


# ---- Campaign: swings ------------------------------------------------------------------------------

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
	_check(shaved, "Each real punch at the tree removes exactly one strike, one credit per stroke")
	_check(PlayerGathering.hits_left(_state, "pn:0") == 1 and is_equal_approx(_stock("wood") - wood, 15.0)
		and _state.tutorial_harvest_count == count + 3, "Eleven punches pay three yields of wood and three tutorial credits")
	var hour := PlayerGathering.absolute_hour(_state)
	await _swing_at(tree, 1.0)
	var entry: Dictionary = _state.player_resource_nodes.get("pn:0", {})
	_check(entry.get("hits_left", -1) == 0 and is_equal_approx(_stock("wood") - wood, 20.0)
		and absf(float(entry.get("respawn_at_hour", 0.0)) - (hour + 36.0)) < 0.1 and _log_has("The tree comes down."),
		"The twelfth punch fells the tree for 20 wood and sets a 36-hour respawn")
	await _steps(110)
	_check((tree.get_node("Remains") as Node3D).visible and not (tree.get_node("Pivot") as Node3D).visible,
		"The tree topples and leaves a stump")
	_check(not Ecology.is_in_cover(_state, tree.global_position + Vector3(0.6, 0.0, 0.0))
		or _seeded_cover_near(tree.global_position), "A felled player tree no longer counts as stealth cover")
	var stamp: float = entry["respawn_at_hour"]
	await _swing_at(tree, 1.0)
	_check(is_equal_approx(_stock("wood") - wood, 20.0) and is_equal_approx(_state.player_resource_nodes["pn:0"]["respawn_at_hour"], stamp),
		"Punching the stump yields nothing and keeps its respawn time")


func _check_spear_rock() -> void:
	var rock := _node("pn:1")
	_leader.equip_loadout("STONE_SPEAR", "NONE")
	await _steps(2)
	var stone := _stock("stone")
	var shrank := true
	var last_scale := 1.0
	for swing in 4:
		await _swing_at(rock, 2.0)
		var scale := float(rock.get_meta("wear_scale", 1.0))
		shrank = shrank and scale < last_scale
		last_scale = scale
	_check(PlayerGathering.hits_left(_state, "pn:1") == 3 and is_equal_approx(_stock("stone") - stone, 20.0) and shrank,
		"Four spear swings each pay five stone and visibly wear the rock down")
	await _swing_at(rock, 2.0)
	_check(PlayerGathering.is_felled(_state, "pn:1") and is_equal_approx(_stock("stone") - stone, 25.0)
		and (rock.get_node("Remains") as Node3D).visible and not (rock.get_node("Pivot") as Node3D).visible
		and _log_has("The rock breaks apart."), "The fifth swing breaks the rock into rubble for 25 stone in all")


func _check_gates() -> void:
	_reset_nodes()
	var tree := _node("pn:0")
	_state.is_exhausted = true
	_log.clear()
	await _swing_at(tree, 1.0)
	_check(PlayerGathering.hits_left(_state, "pn:0") == 12 and _log_has("Exhausted"),
		"An exhausted Chieftain's swing lands but harvests nothing and says why")
	_state.is_exhausted = false
	_place(_leader, tree.global_position + Vector3(0.0, 0.0, 9.0))
	var far: Dictionary = _state.harvest_player_node("pn:0", _leader, "STONE_SPEAR")
	_check(far.get("ok") == false and far.get("reason") == "distance", "The authority refuses a claim from beyond reach")
	_place(_leader, tree.global_position + Vector3(0.0, 0.0, 1.5))
	_state.player_resource_nodes["pn:0"] = {"hits_left": 1, "respawn_at_hour": 0.0}
	var first: Dictionary = _state.harvest_player_node("pn:0", _leader, "UNARMED")
	var second: Dictionary = _state.harvest_player_node("pn:0", _leader, "STONE_SPEAR")
	_check(first.get("ok") == true and first.get("felled") == true and first.get("granted") == true
		and second.get("ok") == false and second.get("reason") == "felled", "A second claim on the last yield gets nothing")
	_check(_state.harvest_player_node("pn:7", _leader, "UNARMED").get("ok") == false
		and _state.harvest_player_node("pn:1", null, "UNARMED").get("ok") == false, "Unknown nodes and missing harvesters are refused")


func _check_respawn() -> void:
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
		and not (_node("pn:0").get_node("Remains") as Node3D).visible, "Once 36 game hours pass the tree stands full again")


func _check_saves() -> void:
	_reset_nodes()
	_state.player_resource_nodes["pn:0"] = {"hits_left": 7, "respawn_at_hour": 0.0}
	_state.player_resource_nodes["pn:1"] = {"hits_left": 0, "respawn_at_hour": PlayerGathering.absolute_hour(_state) + 30.0}
	_state.world_node.sync_player_node("pn:0")
	_state.world_node.sync_player_node("pn:1")
	var tree_at: Vector3 = _node("pn:0").global_position
	var saved: Dictionary = _state.player_resource_nodes.duplicate(true)
	_check(_state.save_game(SLOT), "Save a v5 snapshot with a worked tree and a broken rock")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SLOT))
	_check(raw.has("player_resource_nodes") and not Save.unpack(raw.duplicate(true)).is_empty(), "The save carries player_resource_nodes and validates")
	var legacy := raw.duplicate(true)
	legacy.erase("player_resource_nodes")
	_check(not Save.unpack(legacy.duplicate(true)).is_empty(), "A v5 file without the key still loads")
	for broken: Variant in [{"pn:5": {"hits_left": 1, "respawn_at_hour": 0.0}}, {"pn:0": {"hits_left": -3, "respawn_at_hour": 0.0}}, []]:
		var bad := raw.duplicate(true)
		bad["player_resource_nodes"] = broken
		_check(Save.unpack(bad).is_empty(), "A malformed player_resource_nodes block refuses the file: %s" % JSON.stringify(broken))
	_state.player_resource_nodes.clear()
	var warm: bool = _state.load_game(SLOT)
	_check(warm and _same_nodes(saved) and _near(_node("pn:0").global_position, tree_at, 0.01)
		and (_node("pn:1").get_node("Remains") as Node3D).visible and absf(float(_node("pn:1").get_meta("wear_scale")) - PlayerGathering.ROCK_MIN_SCALE) < 0.01,
		"Warm load restores the worked tree, the broken rock and their places")
	if not warm or not _same_nodes(saved):
		print("  warm=", warm, " nodes=", _state.player_resource_nodes, " saved=", saved, " tree=", _node("pn:0").global_position, " was=", tree_at)
	_unmount()
	await process_frame
	_mount()
	await process_frame
	var cold: bool = _state.load_game(SLOT)
	_check(cold and _same_nodes(saved) and _near(_node("pn:0").global_position, tree_at, 0.01)
		and (_node("pn:1").get_node("Remains") as Node3D).visible, "Cold load restores the same nodes from disk")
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
	_check(plain and _state.player_resource_nodes.is_empty()
		and PlayerGathering.hits_left(_state, "pn:0") == 12 and (_node("pn:1").get_node("Pivot") as Node3D).visible,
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
	_check(_player_nodes().size() == 2 and clear, "Both player nodes stand clear of the Waking Hollow approach")
	var spots := {"pn:0": _node("pn:0").global_position, "pn:1": _node("pn:1").global_position}
	_check(_state.save_game(SLOT), "Save at the cave mouth")
	_unmount()
	await process_frame
	_mount()
	await process_frame
	_check(_state.load_game(SLOT) and _near(_node("pn:0").global_position, spots["pn:0"], 0.01)
		and _near(_node("pn:1").global_position, spots["pn:1"], 0.01), "A cold load puts the nodes back in the same places")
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
	return _check(_player_nodes().size() == 2, "The %s start builds the player nodes" % ("Waking Hollow" if cave else "valley"))


func _swing_at(node: Node3D, distance: float) -> void:
	_pc.reset_cooldowns()
	_leader._stagger_remaining = 0.0
	_place(_leader, node.global_position + Vector3(0.0, 0.0, distance))
	_pc.cam_yaw = 0.0
	_pc.fp_pitch = 0.0
	_pc._update_camera(0.0)
	await _steps(2)
	_mouse(MOUSE_BUTTON_LEFT, true)
	_mouse(MOUSE_BUTTON_LEFT, false)
	for frame in 50:
		await physics_frame
		if not _pc._chieftain_combat.active() and not _pc._chieftain_combat.windup:
			break
	await _steps(4)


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


func _reset_nodes() -> void:
	_state.player_resource_nodes.clear()
	for id in ["pn:0", "pn:1"]:
		_state.world_node.sync_player_node(id)


func _seeded_cover_near(at: Vector3) -> bool:
	for child: Node in _state.resources_container.get_children():
		if str(child.get_meta("node_type", "")) in ["TREE", "BERRY_BUSH"] \
				and (child as Node3D).global_position.distance_to(at) < Ecology.COVER_NODE_RADIUS + 1.0:
			return true
	return false


func _player_nodes() -> Array[Node3D]:
	return _state.world_node.player_nodes() if is_instance_valid(_state.world_node) else ([] as Array[Node3D])


func _node(id: String) -> Node3D:
	return _state.world_node.player_node(id)


func _stock(resource: String) -> float:
	return float(_state.factions[0]["resources"].get(resource, 0.0))


func _log_has(text: String) -> bool:
	for line in _log:
		if line.contains(text):
			return true
	return false


func _place(unit: Node3D, at: Vector3) -> void:
	unit.global_position = _state.ground_for_overhaul(at)
	_state.spatial_index.update_unit(unit)


func _near(a: Vector3, b: Vector3, reach: float) -> bool:
	return a.is_finite() and b.is_finite() and a.distance_to(b) <= reach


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
