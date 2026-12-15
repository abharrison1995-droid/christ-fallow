extends SceneTree
## Forward+ regression for the Antler Beacon and Obsidian Cache on Crown Ridges.

const BEFORE_CLAIM := "user://before-wildcard-claim.json"
const INVALID_CLAIM := "user://invalid-wildcard-claim.json"
const CACHE_PATH := "Terrain/Landmarks/ObsidianCache"
const CampaignSave = preload("res://scripts/core/campaign_save.gd")

var _state: Node
var _title: Node
var _out_dir := ""
var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_state = root.get_node("GameState")
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if not _check(not scratch.is_empty() and OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/")
			and not FileAccess.file_exists(_state.CAMPAIGN_SAVE_PATH), "Use an isolated empty campaign slot"):
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out_dir = arg.trim_prefix("--out-dir=")
	if not _out_dir.is_empty() and not _check(_out_dir.is_absolute_path() and DirAccess.make_dir_recursive_absolute(_out_dir) == OK,
			"Use a writable capture directory"):
		quit(1)
		return
	seed(17394)
	_title = load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(_title)
	await _frames(3)
	if _press(_title, "Start") and _press(_title, "New Game") and _press(_title._page, "Awaken in the Valley"):
		var deadline := Time.get_ticks_msec() + 120000
		while _title._launching and Time.get_ticks_msec() < deadline:
			await process_frame
		await _frames(8)
		if _check(_state.game_active, "Title starts a new campaign"):
			await _verify_landmarks()
			await _verify_cache()
	_title.queue_free()
	await _frames(2)
	if _failed == 0:
		print("WILDCARD PROMOTIONS VERIFICATION PASSED (%d checks)" % _passed)
	quit(0 if _failed == 0 else 1)


func _verify_landmarks() -> void:
	var layout: RefCounted = _state.valley_layout
	var landmarks: Node = _state.world_node.get_node_or_null("Terrain/Landmarks")
	if not _check(landmarks != null, "Crown Ridges has a landmark container"):
		return
	var beacons := landmarks.get_children().filter(func(node): return node is StaticBody3D)
	if not _check(beacons.size() == 2 * layout.river_crossings().size(), "Each authored ford has two Antler Beacons"):
		return
	var nav: RefCounted = _state.valley_nav
	var ford: Vector3 = layout.river_crossings()[0]["pos"]
	var across: Vector3 = layout.river_frame(ford).basis.x
	var east: Vector3 = nav.ground(ford + across * 31.0)
	var path: PackedVector3Array = nav.find_path(ford - across * 31.0, east)
	_check(not path.is_empty() and path[-1].distance_to(east) < 3.0
		and not nav.is_cell_blocked(nav.world_to_cell(ford)), "The marked ford remains open between both banks")
	await physics_frame
	for beacon in beacons:
		var point: Vector3 = beacon.global_position
		var query := PhysicsRayQueryParameters3D.create(point + Vector3(2.0, 0.8, 0.0), point + Vector3(-2.0, 0.8, 0.0), 1)
		var hit: Dictionary = beacon.get_world_3d().direct_space_state.intersect_ray(query)
		_check(beacon.get_child(1).scene_file_path.ends_with("/antler_beacon.glb") and hit.get("collider") == beacon,
			"An imported Antler Beacon has a solid base")
		_check(nav.is_cell_blocked(nav.world_to_cell(point)), "Pathing avoids each beacon base")
	var pc: Node = _state.player_controller
	pc.enter_build_mode("CAMPFIRE")
	pc._blueprint_ghost.global_position = beacons[0].global_position
	_check("Antler Beacon" in pc.blueprint_placement_message(), "Blueprint placement keeps the beacon clear")
	pc.exit_build_mode()
	await _capture("antler-beacons", ford + Vector3(2.0, 1.0, -4.0), Vector3(16.0, 16.0, 23.0))


func _verify_cache() -> void:
	var cache: Node3D = _cache()
	if not _check(cache != null and cache.visible and cache.get_child(0).scene_file_path.ends_with("/obsidian_cache.glb"),
			"New campaigns show the imported Obsidian Cache"):
		return
	var base_flint := _flint()
	_key(KEY_E)
	_check(_flint() == base_flint and not _state.obsidian_cache_claimed, "E from camp cannot open the distant cache")
	var pc: Node = _state.player_controller
	var leader: Node3D = _state.get_faction_leader(0)
	leader.global_position = _state.ground_for_overhaul(cache.global_position + Vector3(0.0, 0.0, 2.6))
	_state.spatial_index.update_unit(leader)
	await _frames(3)
	var prompt: Label3D = cache.get_node("Prompt")
	_check(prompt.is_visible_in_tree() and prompt.text == "[E] Open Obsidian Cache", "Approaching the cache reveals the E prompt")
	await _capture("obsidian-cache", cache.global_position + Vector3(0.0, 0.55, 0.8), Vector3(4.5, 3.1, 5.4))
	pc.enter_build_mode("CAMPFIRE")
	pc._blueprint_ghost.global_position = cache.global_position
	_check("Obsidian Cache" in pc.blueprint_placement_message(), "Blueprint placement leaves the unclaimed cache accessible")
	pc.exit_build_mode()
	_key(KEY_M)
	await _frames(3)
	_key(KEY_E)
	_check(not prompt.is_visible_in_tree() and _flint() == base_flint, "The open World Map blocks the prompt and interaction")
	_key(KEY_M)
	await _frames(3)
	_check(_state.save_game(BEFORE_CLAIM), "Write a Crown Ridges v5 save without the claim flag")
	_check(_reject_invalid_claim() and _state.get_faction_leader(0) == leader and cache.visible,
		"An invalid claim flag cannot replace the live campaign")

	_key(KEY_E)
	var rewarded := base_flint + GameData.OBSIDIAN_CACHE_FLINT
	_check(_state.obsidian_cache_claimed and not cache.visible and _flint() == rewarded and _obsidian() == 1.0
		and not _state.tutorial_harvested, "E claims Flint and the Tier 3 Obsidian and removes the cache")
	_check(_state.hud_controller._resource_values["flint"].text == str(int(rewarded)), "The HUD displays the awarded Flint")
	_key(KEY_E)
	_check(_flint() == rewarded and _obsidian() == 1.0 and not prompt.is_visible_in_tree(), "Repeated E leaves both rewards paid once")
	pc.enter_build_mode("CAMPFIRE")
	pc._blueprint_ghost.global_position = cache.global_position
	_check("Obsidian Cache" not in pc.blueprint_placement_message(), "The collected cache releases its building footprint")
	pc.exit_build_mode()

	_key(KEY_F9)
	var save: Dictionary = _state.read_campaign_save()
	_check(save.get("data", {}).get("obsidian_cache_claimed") == true, "F9 records the claimed cache in v5")
	var older: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_state.CAMPAIGN_SAVE_PATH))
	older["factions"]["0"]["resources"].erase("obsidian")
	var migrated := CampaignSave.unpack(older)
	_check(float(migrated.get("factions", {}).get(0, {}).get("resources", {}).get("obsidian", 0.0)) == 1.0,
		"An older v5 claim credits Obsidian for the Tier 3 upgrade")
	_key(KEY_F10)
	await _frames(4)
	_check(_claimed_without_reward(rewarded), "F10 preserves the absent cache and the saved reward")
	_key(KEY_P)
	await _frames(3)
	var overlays: Node = _state.hud_controller._overlays
	if not _press(overlays._pause_screen, "Return to Title") or not _press(overlays._confirmation, "Return to Title"):
		return
	await _frames(5)
	_check(not _state.game_active and not _state.obsidian_cache_claimed, "Return to Title clears live claim state")
	if not _press(_title, "Continue"):
		return
	await _frames(8)
	_check(_claimed_without_reward(rewarded), "Continue keeps the cache collected after rebuilding the terrain")
	_check(_state.load_game(BEFORE_CLAIM) and _cache() != null and _cache().visible and not _state.obsidian_cache_claimed
		and _flint() == base_flint, "A v5 save without the field restores an available cache")


func _cache() -> Node3D:
	return _state.world_node.get_node_or_null(CACHE_PATH) if is_instance_valid(_state.world_node) else null


func _flint() -> float:
	return float(_state.factions[0]["resources"]["flint"])


func _obsidian() -> float:
	return float(_state.factions[0]["resources"].get("obsidian", 0.0))


func _claimed_without_reward(expected: float) -> bool:
	var cache := _cache()
	_key(KEY_E)
	return _state.obsidian_cache_claimed and cache != null and not cache.visible and _flint() == expected and _obsidian() == 1.0


func _reject_invalid_claim() -> bool:
	var payload: Variant = JSON.parse_string(FileAccess.get_file_as_string(BEFORE_CLAIM))
	if not payload is Dictionary or payload.has("obsidian_cache_claimed"):
		return false
	payload["obsidian_cache_claimed"] = "claimed"
	var file := FileAccess.open(INVALID_CLAIM, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload))
	file.close()
	return not _state.load_game(INVALID_CLAIM)


func _capture(label: String, focus: Vector3, offset: Vector3) -> void:
	if _out_dir.is_empty():
		return
	var review := Camera3D.new()
	root.add_child(review)
	review.position = focus + offset
	review.look_at(focus)
	review.make_current()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(_out_dir.path_join(label + ".png")) == OK, "Write the %s gameplay capture" % label)
	_state.player_controller.camera.make_current()
	review.queue_free()


func _press(scope: Node, label: String) -> bool:
	for button in scope.find_children("*", "Button", true, false):
		if button.text.to_lower() == label.to_lower() and button.is_visible_in_tree() and not button.disabled:
			button.pressed.emit()
			return true
	return _check(false, "Use the %s button" % label)


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	event = InputEventKey.new()
	event.keycode = code
	root.push_input(event, true)


func _frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _check(condition: bool, label: String) -> bool:
	if condition:
		_passed += 1
		print("PASS ", label)
	else:
		_failed += 1
		push_error("FAIL " + label)
	return condition
