extends SceneTree
## W0–W2 placement, streaming, encounters and live/dormant v5 restore.

const WildBands = preload("res://scripts/core/wild_bands.gd")
const Sites = preload("res://scripts/core/wild_band_placement.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const World = preload("res://scripts/core/overhaul_world_layout.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const CampaignStorage = preload("res://scripts/core/campaign_storage.gd")
const Feral = preload("res://scripts/core/feral_recruitment.gd")
const Gathering = preload("res://scripts/core/gathering_rules.gd")
const Harness = preload("res://scripts/tools/verify_harness.gd")
const Portraits = preload("res://scripts/ui/villager_portraits.gd")
const SEED := 17394
const SAVE_PATH := "user://christ_fallow_save.json"
const LEGACY_PATH := "user://legacy-wild-bands.json"

var state: Node
var main: Node
var Activity: Script
var checks := 0
var failures := 0
var out_dir := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not Harness.isolated_user_data() or FileAccess.file_exists(SAVE_PATH):
		push_error("Use the campaign verifier runner with fresh application data.")
		quit(1)
		return
	if "--capture-review" in OS.get_cmdline_user_args():
		for argument: String in OS.get_cmdline_user_args():
			if argument.begins_with("--out-dir="):
				out_dir = argument.trim_prefix("--out-dir=")
	state = root.get_node("GameState")
	Activity = load("res://scripts/entities/wild_band_activity.gd")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	if not _check(state.start_new_campaign("Enoch", "Wild Bands Probe", GameData.Lineage.CRAG_BORN,
			"crown_ridges", true, SEED, true), "Seeded Waking Hollow campaign starts"):
		_finish()
		return
	if not _check(state.wild_bands.size() == 48, "All 48 homes have records"):
		_finish()
		return
	_check_placement()
	await _check_opening_hold()
	await _check_streaming()
	await _check_disposition()
	await _check_saves()
	_finish()


func _check_placement() -> void:
	var source: Resource = state.valley_layout.source
	var rerolled := Sites.choose(state, Placement.seeded_rng(SEED, "wild_bands"))
	var band_homes: Array[Vector2] = []
	var all_separated := true
	var protected_foraging := 0
	var mouth: Vector3 = state.opening_cavern().mouth_position
	for region: Dictionary in source.regions:
		var id: String = region["id"]
		var seen := {}
		var positions_valid := true
		var roster_valid := true
		var expected: Dictionary = rerolled[id]
		for index in range(1, Sites.SECTORS + 1):
			var band: Dictionary = state.wild_bands["%s:%d" % [id, index]]
			var home: Vector3 = band["home"]
			var point := Sites.flat(home)
			seen[Sites.sector_at(point, expected["center"], expected["edges"])] = true
			positions_valid = positions_valid and expected["homes"][index - 1] == home and source.region_at(point) == id \
				and Placement.is_dry(state.valley_nav, home) and point.distance_to(Sites.flat(mouth)) >= 150.0
			for old in band_homes:
				all_separated = all_separated and point.distance_to(old) >= Sites.SEPARATION
			band_homes.append(point)
			for road: Dictionary in source.routes:
				positions_valid = positions_valid and World.distance_to_line(point, road["line"]) >= Sites.SITE_CLEARANCE
			for faction: Dictionary in state.factions.values():
				positions_valid = positions_valid and point.distance_to(Sites.flat(faction["camp_position"])) >= Sites.CAMP_CLEARANCE
			for group: Array in [source.landmarks, source.outposts, source.shrine_candidates, source.points_of_interest]:
				for site: Dictionary in group:
					positions_valid = positions_valid and point.distance_to(site["at"]) >= Sites.SITE_CLEARANCE
			var lineage := WildBands.native_lineage(id, GameData.Lineage.CRAG_BORN)
			var size: int = band["members"].size()
			roster_valid = roster_valid and size >= 2 and size <= (3 if id == "home" else 5) \
				and (id != "home" or band["disposition"] != "hostile")
			for member: Dictionary in band["members"]:
				roster_valid = roster_valid and member["lineage"] == lineage and member["outfit_kit"] in WildBands.kit_pool(id, lineage)
		_check(seen.size() == Sites.SECTORS and positions_valid and state.wild_band_reserves[id].size() == Sites.SPARE_SITES,
			"%s has one dry seeded home per sector, clear of sites and roads, plus four reserves" % id)
		_check(roster_valid, "%s rosters use local lineages, kit pools and starting sizes" % id)
	_check(all_separated, "Every pair of band homes has 150 m of horizontal clearance")
	for bush: Node in state.resources_container.get_children():
		if bush.has_meta("wild_band_forage") and bush.get_meta("npc_only", false) == true \
				and not Gathering.can_hand_collect(bush, state):
			protected_foraging += 1
	_check(protected_foraging == 48, "All bands have nearby foraging patches reserved for NPCs")
	_check(not GameData.SHOW_PEAKSMEN_IN_CREATOR and GameData.PLAYABLE_LINEAGES.has(GameData.Lineage.PEAKSMEN),
		"Peaksmen retain a playable appended lineage ID while the creator keeps it hidden")
	if not out_dir.is_empty():
		var file := FileAccess.open(out_dir.path_join("wild-band-sites.json"), FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(WildBands.pack(state)))


func _check_opening_hold() -> void:
	var hostile := _band_with("hostile")
	var opening_pos: Vector3 = _leader().global_position
	var hour: float = state.time_of_day
	var grace: float = state.bandit_grace_remaining
	Harness.place_unit(state, _leader(), hostile["home"])
	await _steps(8)
	_check(state.is_world_held() and state.wild_band_units.is_empty() and state.get_faction_units(-1).is_empty(),
		"Waking Hollow hold keeps band units and Day 1 wanderers out of the live world")
	_check(is_equal_approx(hour, float(state.time_of_day)) and is_equal_approx(grace, float(state.bandit_grace_remaining)),
		"The pre-emergence hold freezes the clock and the Peace Buffer")
	_check(Feral.opening_blocks_recruiting(state), "The existing recruitment hold remains active in the Waking Hollow")
	Harness.place_unit(state, _leader(), opening_pos)
	state.opening_cavern().skip_opening()
	_check(not state.is_world_held(), "Leaving the opening releases the wild-band stream")


func _check_streaming() -> void:
	var band: Dictionary = state.wild_bands["peaks:1"]
	var home: Vector3 = band["home"]
	await _visit(home)
	var id := int(band["members"][0]["unit_id"])
	var member: Node = state.wild_band_units.get(id)
	if not _check(is_instance_valid(member), "A nearby Peaksmen band materialises"):
		return
	_check(int(member.lineage) == GameData.Lineage.PEAKSMEN and not member.is_caveman and member._skinned_trial != null
		and Portraits.get_portrait(member) != null, "A Peaksman uses an adult rig, portrait and wanderer AI")
	_check(member in state.spatial_index.query_units_in_radius(member.global_position, 3.0),
		"A materialised member registers in the live spatial index")
	var level: int = member.unit_level
	var hp: float = member.hp * 0.73
	var point: Vector3 = member.global_position
	member.hp = hp
	member.food_offer_cd = 2.0
	await _visit(state.valley_layout.camp_position(0))
	_check(state.wild_band_units.get(id) == member, "A pending food offer pins the unit outside the unload radius")
	member.food_offer_cd = 0.0
	await _steps(8)
	_check(not state.wild_band_units.has(id) and not is_instance_valid(Harness.find_unit(state, id)),
		"A quiet distant member despawns with its stable ID in the record")
	_check(state.spatial_index.query_units_in_radius(point, 3.0).all(func(unit: Node) -> bool: return unit.unit_id != id),
		"Dematerialisation removes the member from the spatial index")
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.global_position = home + Vector3.UP * 4.0
	camera.make_current()
	await _steps(12)
	member = state.wild_band_units.get(id)
	_check(is_instance_valid(member) and is_equal_approx(float(member.hp), hp) and int(member.unit_level) == level,
		"Camera approach restores the same ID, health and level with the Chieftain still far away")
	state.player_controller.camera.make_current()
	root.remove_child(camera)
	camera.queue_free()
	if not out_dir.is_empty() and is_instance_valid(member) and DisplayServer.get_name() != "headless":
		await _capture_band(member)


func _check_disposition() -> void:
	var wary := _band_with("wary")
	await _visit(wary["home"])
	var member: Node3D = _member(wary)
	if not _check(is_instance_valid(member), "Wary band is present for the meeting"):
		return
	Harness.place_unit(state, _leader(), member.global_position + Vector3.RIGHT * 6.0)
	await _steps(4)
	_check(member.feral_state == "wary" and Vector2(member.velocity.x, member.velocity.z).length() < 0.1,
		"A wary member stops and faces the chieftain within 8.5 m")
	Harness.place_unit(state, _leader(), member.global_position + Vector3.RIGHT * 28.0)
	var activities := {}
	for hour: float in [6.5, 8.5, 10.5, 13.5, 16.5, 18.5, 20.5, 23.5, 2.5]:
		state.time_of_day = hour
		await _steps(240)
		for record: Dictionary in wary["members"]:
			var actor: Node = state.wild_band_units.get(int(record["unit_id"]))
			if is_instance_valid(actor) and not str(actor.relax_activity).is_empty():
				activities[actor.relax_activity] = true
	_check(activities.size() >= 3 and activities.has("RELAX_SLEEP"), "The daily schedule uses at least three states including sleep (%s)" % str(activities.keys()))
	var friendly := _band_with("friendly")
	await _visit(friendly["home"])
	member = _member(friendly)
	if not _check(is_instance_valid(member), "Friendly band is present for recruitment"):
		return
	Harness.place_unit(state, _leader(), member.global_position + Vector3.RIGHT * 6.0)
	await _steps(4)
	_check(member._wild_greeted and float(member._wild_greeting_remaining) > 0.0,
		"A friendly member greets at 8.5 m")
	state.factions[0]["is_founded"] = true
	state.factions[0]["level"] = 2
	state.factions[0]["resources"]["food"] = 25.0
	var previous_count: int = friendly["members"].size()
	var result := Feral.offer_food(state, member, 0.42)
	_check(result.get("joined") == true and int(member.faction_id) == 0 and str(member.band_id).is_empty()
		and friendly["members"].size() == previous_count - 1, "Friendly first-offer bonus recruits through the existing food path and detaches the record")
	member = _member(friendly)
	if is_instance_valid(member):
		member.food_offer_count = Feral.FOOD_OFFER_GUARANTEE_OFFERS
		Harness.place_unit(state, _leader(), member.global_position + Vector3.RIGHT * 2.1)
		_press(KEY_E)
		await _steps(4)
		_check(int(member.faction_id) == 0 and str(member.band_id).is_empty(), "Interact offers food and adds the band member to the tribe")
	var hostile := _band_with("hostile")
	await _visit(hostile["home"])
	member = _member(hostile)
	if not _check(is_instance_valid(member), "Hostile band is present for the Peace Buffer test"):
		return
	state.bandit_grace_remaining = 100.0
	_check(Activity.hostile_target(state, member, _leader()) == null, "Peace Buffer blocks seeded hostile band attacks")
	state.bandit_grace_remaining = 0.0
	_check(Activity.hostile_target(state, member, _leader()) == _leader(), "Hostile band can engage the chieftain in its home territory after the buffer")
	Feral.provoke_feral(state, member, _leader())
	_check(hostile["provoked"] == true and hostile["members"].all(func(record: Dictionary) -> bool:
		var actor: Node = state.wild_band_units.get(int(record["unit_id"]))
		return is_instance_valid(actor) and actor.feral_state == "hostile"), "Provoking one member alerts the whole band")
	Feral.subdue_feral(state, member, 0)
	var id: int = member.unit_id
	await _visit(state.valley_layout.camp_position(0))
	_check(state.wild_band_units.get(id) == member and Feral.is_subdued_feral(member), "Subdued members remain available beyond the unload radius")


func _check_saves() -> void:
	await _visit((state.wild_bands["peaks:1"] as Dictionary)["home"])
	var peak_band: Dictionary = state.wild_bands["peaks:1"]
	var peak_id := int(peak_band["members"][0]["unit_id"])
	_press(KEY_F9)
	await _steps(12)
	if not _check(FileAccess.file_exists(SAVE_PATH), "F9 writes the normal campaign slot near a live band"):
		return
	var snapshot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	_check(snapshot.has("wild_bands") and not CampaignSave.unpack(snapshot.duplicate(true)).is_empty(),
		"The optional v5 block and band-linked live snapshots validate together")
	var malformed := snapshot.duplicate(true)
	malformed["wild_bands"]["bands"]["peaks:1"]["members"][0]["gender"] = 99
	_check(CampaignSave.unpack(malformed).is_empty(), "Malformed member attributes are rejected before restoring the campaign")
	var expected := _member_ids()
	_press(KEY_F10)
	await _steps(25)
	_check(_member_ids() == expected and Harness.find_unit(state, peak_id) != null,
		"Warm F10 keeps all records, IDs and the nearby Peaksmen actor")
	await _visit(state.valley_layout.camp_position(0))
	_press(KEY_F9)
	await _steps(12)
	var legacy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	legacy.erase("wild_bands")
	# Legacy saves predate both keys. Strip the synthetic band-linked actors from the legacy fixture.
	legacy["units"] = legacy["units"].filter(func(unit: Dictionary) -> bool: return not unit.has("band_id"))
	_check(CampaignStorage.write_snapshot(LEGACY_PATH, legacy), "Writes a legacy v5 fixture with both band fields absent")
	state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	var title: Node = load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await process_frame
	if _check(not title._continue.disabled, "Title Continue detects the cold v5 slot"):
		title._continue.pressed.emit()
		var until := Time.get_ticks_msec() + 150000
		while bool(title._launching) and Time.get_ticks_msec() < until:
			await process_frame
		await _steps(12)
		_check(state.game_active and _member_ids() == expected and Harness.find_unit(state, peak_id) == null,
			"Cold Continue from afar keeps the same dormant Peaksmen IDs")
		if _check(state.load_game(LEGACY_PATH) and state.wild_bands.size() == 48, "Legacy v5 load seeds the bands once"):
			var seeded := _member_ids()
			_check(state.save_game(LEGACY_PATH) and state.load_game(LEGACY_PATH) and _member_ids() == seeded,
				"Saving and reopening the migrated slot never duplicates bands or members")


func _capture_band(member: Node3D) -> void:
	var focus := member.global_position
	await _visit(focus + Vector3(4.0, 0.0, 7.0))
	state.player_controller.cam_yaw = rad_to_deg(atan2(4.0, 7.0))
	for frame in 180:
		await process_frame
		if state.world_node.landing_ready(focus) and frame > 45:
			break
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image.save_png(out_dir.path_join("peaksmen-band.png")) == OK, "Captures Peaksmen and the Chieftain in gameplay")
	var adjacent := focus + Vector3(2.5, 0.0, -2.5)
	Harness.place_unit(state, _leader(), adjacent)
	var center := focus.lerp(_leader().global_position, 0.5)
	var review_camera := Camera3D.new()
	root.add_child(review_camera)
	review_camera.fov = 48.0
	review_camera.global_position = center + Vector3(-3.0, 2.2, -6.0)
	review_camera.look_at(center + Vector3.UP * 0.9)
	review_camera.make_current()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	image = root.get_texture().get_image()
	_check(image.save_png(out_dir.path_join("peaksmen-eye-level.png")) == OK, "Captures the same adults at eye level")
	state.player_controller.camera.make_current()
	root.remove_child(review_camera)
	review_camera.queue_free()


func _band_with(disposition: String) -> Dictionary:
	for band: Dictionary in state.wild_bands.values():
		if band["disposition"] == disposition:
			return band
	return {}


func _member(band: Dictionary) -> Node3D:
	return state.wild_band_units.get(int(band["members"][0]["unit_id"])) as Node3D


func _member_ids() -> Dictionary:
	var result := {}
	for band: Dictionary in state.wild_bands.values():
		result[band["id"]] = band["members"].map(func(member: Dictionary) -> int: return int(member["unit_id"]))
	return result


func _leader() -> Node3D:
	return state.get_faction_leader(0) as Node3D


func _visit(point: Vector3) -> void:
	Harness.place_unit(state, _leader(), point)
	await _steps(14)


func _steps(count: int) -> void:
	for frame in count:
		await physics_frame


func _press(code: Key) -> void:
	var held := {}
	Harness.hold_key(held, code, true)
	Harness.hold_key(held, code, false)
	Input.flush_buffered_events()


func _check(ok: bool, label: String) -> bool:
	checks += 1
	if ok:
		print("PASS " + label)
	else:
		failures += 1
		push_error("FAIL " + label)
	return ok


func _finish() -> void:
	print("WILD BANDS VERIFICATION %s (%d checks)" % ["PASSED" if failures == 0 else "FAILED", checks])
	quit(0 if failures == 0 else 1)
