extends SceneTree
## Crown Ridges resource placement, live harvesting, and version 5 persistence.

const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const Data = preload("res://scripts/core/game_data.gd")
const SAVE_PATH := "user://world-economy-probe.json"
var _state: Node
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, title: String) -> bool:
	if ok:
		print("PASS ", title)
	else:
		_failures += 1
		push_error("FAIL " + title)
	return ok


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if not _check(not scratch.is_empty() and OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"),
			"Use isolated campaign data"):
		quit(1)
		return
	_state = root.get_node("GameState")
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main := scene.instantiate()
	root.add_child(main)
	await process_frame
	if not _check(_state.start_new_campaign("Ena", "Regional Stock Probe", Data.Lineage.CRAG_BORN), "Start Crown Ridges"):
		quit(1)
		return
	_state.skip_awakening_guide()
	await _verify_samples()
	_state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await process_frame
	main = scene.instantiate()
	root.add_child(main)
	await process_frame
	_check(_state.load_game(SAVE_PATH) and _state.signature_samples == {"heartwood": true}
		and _state.factions[0]["resources"].get("heartwood", 0.0) == 2.0, "Cold load preserves the forest stock and spent sample")
	_state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await process_frame
	if _failures == 0:
		print("WORLD ECONOMY VERIFICATION PASSED")
	quit(0 if _failures == 0 else 1)


func _verify_samples() -> void:
	var deposits: Dictionary = _state.world_node._signature_deposits
	var layout: RefCounted = _state.valley_layout.source
	_check(deposits.size() == 8, "All eight authored regions have a stock deposit")
	for resource: String in deposits:
		var node: Node3D = deposits[resource]
		var point := Vector2(node.global_position.x, node.global_position.z)
		_check(layout.region_at(point) == Data.SIGNATURE_RESOURCES[resource]["region"]
			and _state.get_overhaul_navigation().ground(node.global_position).is_equal_approx(node.global_position),
			"%s lies on its regional terrain" % Data.resource_label(resource))
	if not _check(deposits.has("heartwood"), "Sunbough Forest exposes an authored Heartwood sample"):
		return
	var tree: Node3D = deposits["heartwood"]
	var leader: Node3D = _state.get_faction_leader(0)
	_check(not _state.collect_signature_sample(leader, tree), "The chieftain must reach the resource")
	leader.global_position = _state.ground_for_overhaul(tree.global_position + Vector3.RIGHT * 0.8)
	_state.spatial_index.update_unit(leader)
	_state.world_node.update_signature_prompts(leader)
	var prompt: Label3D = tree.get_node("Prompt")
	_check(prompt.visible and prompt.text == "[E] Collect Heartwood", "Approaching the site reveals the sample prompt")
	var stock: Dictionary = _state.factions[0]["resources"]
	_check(not _state.can_afford(0, {"heartwood": 2}), "Building costs read the regional stock")
	_tap(KEY_E)
	_check(stock.get("heartwood", 0.0) == 2.0 and _state.can_afford(0, {"heartwood": 2}), "E collects the sample into the colony stock")
	_state.player_controller._harvest_cd = 0.0
	_tap(KEY_E)
	_check(stock["heartwood"] == 2.0, "The regional sample pays once")
	_tap(KEY_C)
	var colony: Control = _state.hud_controller._drawer_views["COLONY"]
	colony.select_section("Crafting")
	var shows_stock := colony.find_children("*", "Label", true, false).any(func(label: Label):
		return "Regional stock" in label.text and "2 Heartwood" in label.text)
	_check(shows_stock, "Colony Crafting shows the gathered Heartwood")
	_tap(KEY_ESCAPE)
	if not _check(_state.save_game(SAVE_PATH) and _state.load_game(SAVE_PATH), "Warm load round-trips regional stock"):
		return
	var restored_stock: Dictionary = _state.factions[0]["resources"]
	_check(restored_stock.get("heartwood", 0.0) == 2.0 and _state.signature_samples.has("heartwood"),
		"The spent site and its resource balance both restore")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	var invalid := raw.duplicate(true)
	invalid["signature_samples"]["unknown_resource"] = true
	_check(CampaignSave.unpack(invalid).is_empty(), "Unknown saved sample IDs are rejected")
	invalid = raw.duplicate(true)
	invalid["factions"]["0"]["resources"]["heartwood"] = -2.0
	_check(CampaignSave.unpack(invalid).is_empty(), "Negative regional stock is rejected")
	raw.erase("signature_samples")
	raw["factions"]["0"]["resources"].erase("heartwood")
	_check(not CampaignSave.unpack(raw).is_empty(), "Earlier Crown Ridges v5 saves read without regional fields")


func _tap(code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	root.push_input(key, true)
	key.pressed = false
	root.push_input(key, true)
