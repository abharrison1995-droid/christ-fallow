extends SceneTree
## W0–W4 placement, streaming, encounters, band life and live/dormant v5 restore.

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
const Life = preload("res://scripts/core/wild_band_life.gd")
const Rings = preload("res://scripts/core/distance_ring_rules.gd")
const Rig = preload("res://scripts/entities/crag_born_trial.gd")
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
	await _check_band_life()
	await _check_saves()
	if not out_dir.is_empty() and DisplayServer.get_name() != "headless":
		await _capture_camps()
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
	_check(GameData.SHOW_PEAKSMEN_IN_CREATOR and GameData.PLAYABLE_LINEAGES.has(GameData.Lineage.PEAKSMEN)
		and Rig.LINEAGE_KEYS[GameData.Lineage.PEAKSMEN] == "peaksmen",
		"Peaksmen are playable in the creator and wear their own lineage bodies (W5)")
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
	# Fixed-step frames can outpace the first threaded rig load after a teleport.
	# Only allow extra time for a requested rig. Never spawn the actor from the test.
	if not state.wild_band_units.has(id) and state.wild_band_rig_requests.has(id):
		for frame in 120:
			if state.wild_band_units.has(id):
				break
			await process_frame
		print("Peaksmen rig ready after asynchronous wait: ", state.wild_band_units.has(id))
	var member: Node = state.wild_band_units.get(id)
	if not _check(is_instance_valid(member), "A nearby Peaksmen band materialises"):
		return
	var expected := Rings.shrine_tier(Rings.ring_at_pos(state, home))
	_check(int(member.unit_level) == expected and int(band.level) == expected, "Peaksmen start at their ring level")
	_check(int(member.lineage) == GameData.Lineage.PEAKSMEN and not member.is_caveman and member._skinned_trial != null
		and Portraits.get_portrait(member) != null, "A Peaksman uses an adult rig, portrait and wanderer AI")
	_check(member in state.spatial_index.query_units_in_radius(member.global_position, 3.0),
		"A materialised member registers in the live spatial index")
	await _steps(20)
	_check_camp(band)
	_check_village_clips(member)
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
	await _steps(20)
	_check(_camp_node(band) == null, "The band camp is freed when the band leaves range")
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


## W3 band life: relevel, refill, takeovers by rivals and stronger bands, re-forming and the Chronicle.
## The checks leave peaks:1 alone, because the save checks below revisit it.
func _check_band_life() -> void:
	var day: int = state.day_count
	var start_total := _population()
	var ledger_start: Dictionary = state.wild_band_ledger.duplicate()
	var entries_start := _band_entries()
	await _check_peaksman_join()
	start_total = _population()
	ledger_start = state.wild_band_ledger.duplicate()

	var by_ring := {}
	for band: Dictionary in state.wild_bands.values():
		var ring := Rings.ring_at_pos(state, band["home"])
		if band["id"] != "peaks:1" and not by_ring.has(ring) and not band["members"].is_empty():
			by_ring[ring] = band
	var caps_ok := by_ring.size() == 3
	for ring: String in by_ring:
		var band: Dictionary = by_ring[ring]
		var target: int = band["target_size"]
		Life.relevel(state, band, 61)
		caps_ok = caps_ok and int(band["level"]) == int(Life.LEVEL_CAPS[ring]) \
			and int(band["target_size"]) == mini(Life.MAX_TARGET_SIZE, target + int(band["level"]) - 1)
	_check(caps_ok, "Bands relevel with the day up to their ring caps (home 3, middle 6, outer 10) and grow toward 5 members")

	var outer: Dictionary = by_ring.get("outer", {})
	var climbed := 0
	var held := 0
	if not outer.is_empty():
		var before := {}
		for member: Dictionary in outer["members"]:
			before[int(member["unit_id"])] = int(member["unit_level"])
		Life.relevel(state, outer, 62)
		for member: Dictionary in outer["members"]:
			var uid := int(member["unit_id"])
			var due := posmod(62 + uid, Life.MEMBER_CATCH_UP_DAYS) == 0 and int(before[uid]) < int(outer["level"])
			if int(member["unit_level"]) == int(before[uid]) + (1 if due else 0):
				if due:
					climbed += 1
				else:
					held += 1
	_check(climbed + held == outer.get("members", []).size() and climbed + held > 0,
		"Members climb one level toward their band on their catch-up day only (%d climbed, %d held)" % [climbed, held])

	var refill_band := _band_where(func(band: Dictionary) -> bool:
		return band["id"] != "peaks:1" and not band["members"].is_empty() and band["members"].size() < int(band["target_size"]))
	if _check(not refill_band.is_empty(), "A band below its target size is available to refill"):
		var size: int = refill_band["members"].size()
		var rng := Placement.seeded_rng(SEED, "verify refill")
		var added := Life.refill(state, refill_band, day, rng, GameData.Lineage.CRAG_BORN)
		var newest: Dictionary = refill_band["members"][-1]
		var lineage := WildBands.native_lineage(refill_band["region"], GameData.Lineage.CRAG_BORN)
		_check(added and refill_band["members"].size() == size + 1 and int(newest["lineage"]) == lineage
			and int(newest["unit_level"]) == maxi(1, int(refill_band["level"]) - 1)
			and int(refill_band["next_refill_day"]) in [day + 2, day + 3],
			"Refill adds one native a level below the band and waits 2 to 3 days")
		_check(not Life.refill(state, refill_band, day, rng, GameData.Lineage.CRAG_BORN), "A band refills at most once per wait")

	await _check_band_takeover(day)
	await _check_rival_takeovers(day)
	await _check_reform(day)

	var ledger: Dictionary = state.wild_band_ledger
	var joined := 0
	var left := 0
	for key: String in ["refilled", "reformed"]:
		joined += int(ledger.get(key, 0)) - int(ledger_start.get(key, 0))
	left = int(ledger.get("left", 0)) - int(ledger_start.get("left", 0))
	_check(_population() == start_total + joined - left,
		"The ledger accounts for every member: %d + %d joined - %d left = %d" % [start_total, joined, left, _population()])
	_check(_band_entries() >= entries_start + 4, "Takeovers and re-forming write Chronicle entries (%d new)" % (_band_entries() - entries_start))
	state.day_count = day


func _check_peaksman_join() -> void:
	var band := _band_where(func(candidate: Dictionary) -> bool:
		return candidate["region"] == "peaks" and candidate["id"] != "peaks:1" and not candidate["members"].is_empty() and WildBands.band_disposition(candidate) != "hostile")
	if not _check(not band.is_empty(), "A second Peaksmen band is available to recruit from"):
		return
	await _visit(band["home"])
	await _steps(30)
	var record: Dictionary = band["members"][0]
	var level := int(record["unit_level"])
	var member: Node = state.wild_band_units.get(int(record["unit_id"]))
	if not _check(is_instance_valid(member), "The Peaksmen band materialises for the join"):
		return
	state.bandit_grace_remaining = 100.0
	state.factions[0]["resources"]["food"] = 25.0
	member.food_offer_count = Feral.FOOD_OFFER_GUARANTEE_OFFERS
	var result := Feral.offer_food(state, member, 0.0)
	await _steps(4)
	_check(result.get("joined") == true and int(member.faction_id) == 0 and int(member.lineage) == GameData.Lineage.PEAKSMEN
		and member._skinned_trial != null and int(member.unit_level) == level and str(member.band_id).is_empty(),
		"A Peaksman joins the tribe, keeps level %d and still renders on the adult rig" % level)
	_check(str(member.curated_outfit_id).is_empty() and not member.has_meta("use_regional_outfit")
		and member._skinned_trial._attire == state.tribal_attire(),
		"The joined Peaksman drops the band's outfit and wears the tribal uniform")
	_check(_rig_file(member._skinned_trial).begins_with("peaksmen_"), "The joined Peaksman wears a Peaksmen lineage body (%s)" % _rig_file(member._skinned_trial))
	if not out_dir.is_empty() and DisplayServer.get_name() != "headless":
		await _capture_joined(member)


func _check_band_takeover(day: int) -> void:
	var pair := _neighbour_pair()
	if not _check(not pair.is_empty(), "Two bands in one region lie within 400 m for a takeover"):
		return
	var strong: Dictionary = pair["strong"]
	var weak: Dictionary = pair["weak"]
	# Stand outside the wary and greeting radii so the members run their band schedule.
	await _visit(weak["home"] + Vector3(30.0, 0.0, 0.0))
	await _steps(40)
	var actor: Node = state.wild_band_units.get(int(weak["members"][0]["unit_id"]))
	if not _check(is_instance_valid(actor), "The weaker band is live for a takeover in sight"):
		return
	var total := _population()
	var expected := mini(weak["members"].size(), WildBands.MAX_MEMBERS - strong["members"].size())
	var strong_size: int = strong["members"].size()
	var start_gap: float = actor.global_position.distance_to(strong["home"])
	var moved := Life.absorb_band(state, strong, weak, day)
	await _steps(3)
	_check(moved == expected and strong["members"].size() == strong_size + moved and _population() == total
		and actor.band_id == strong["id"] and actor.hold_position == strong["home"],
		"A stronger band takes in %d members up to the cap of 6 and keeps the population" % moved)
	_check(actor.relax_activity == "RELAX_TALK", "Members talk over a takeover in sight before they leave")
	if weak["members"].is_empty():
		_check(int(weak["reform_day"]) == day + Life.REFORM_DAYS, "An emptied band schedules its re-forming 7 days out")
	var until := Time.get_ticks_msec() + Life.TALK_MSEC + 4000
	while Time.get_ticks_msec() < until:
		await physics_frame
	_check(is_instance_valid(actor) and state.wild_band_units.get(int(actor.unit_id)) == actor
		and actor.global_position.distance_to(strong["home"]) < start_gap - 2.0,
		"The joined member stays pinned and walks toward its new band (%.1f m from %.1f m)" % [
			actor.global_position.distance_to(strong["home"]) if is_instance_valid(actor) else -1.0, start_gap])


func _check_rival_takeovers(day: int) -> void:
	var pairs := _rival_pairs()
	if not _check(pairs.size() >= 2, "At least two bands lie within a rival's reach (%d)" % pairs.size()):
		return
	var live_pair: Dictionary = pairs[0]
	var fid: int = live_pair["fid"]
	var band: Dictionary = live_pair["band"]
	var camp: Vector3 = state.factions[fid]["camp_position"]
	await _visit(camp.lerp(band["home"], 0.5))
	if state.colony_simulation.is_simplified(fid):
		state.colony_simulation.release(state, fid)
	await _steps(60)
	var ids: Array = band["members"].map(func(member: Dictionary) -> int: return int(member["unit_id"]))
	var actors: Array = ids.map(func(id: int) -> Node: return state.wild_band_units.get(id))
	var live := actors.filter(func(unit: Variant) -> bool: return is_instance_valid(unit))
	if _check(not state.colony_simulation.is_simplified(fid) and not live.is_empty(),
			"A live rival and a live band meet for a takeover in sight (%d of %d members live)" % [live.size(), ids.size()]):
		var rival_before: int = state.get_faction_units(fid, true).size()
		var joined := Life.absorb_into_rival(state, band, fid, day)
		var converted := live.all(func(unit: Node) -> bool:
			return int(unit.faction_id) == fid and str(unit.band_id).is_empty() and unit.hold_position == camp)
		var kept_ids := 0
		for id: int in ids:
			var unit: Node = Harness.find_unit(state, id)
			if unit != null and int(unit.faction_id) == fid:
				kept_ids += 1
		_check(joined > 0 and converted and state.get_faction_units(fid, true).size() == rival_before + joined
			and kept_ids == joined,
			"%s takes in %d band members through the live join path, keeping their IDs" % [state.factions[fid]["name"], joined])
	var far_pair: Dictionary = pairs[1]
	var far_fid: int = far_pair["fid"]
	var far_band: Dictionary = far_pair["band"]
	await _visit(state.valley_layout.camp_position(0))
	await _steps(20)
	if not state.colony_simulation.is_simplified(far_fid):
		state.colony_simulation.capture(state, far_fid)
	if not _check(state.colony_simulation.is_simplified(far_fid), "A distant rival runs on its colony record"):
		return
	var record_ids: Array = far_band["members"].map(func(member: Dictionary) -> int: return int(member["unit_id"]))
	var members_before: int = state.colony_simulation.get_members(far_fid).size()
	var taken := Life.absorb_into_rival(state, far_band, far_fid, day)
	var adopted: Array = state.colony_simulation.get_members(far_fid).map(func(member: RefCounted) -> int: return int(member.unit_id))
	_check(taken > 0 and adopted.size() == members_before + taken
		and record_ids.filter(func(id: int) -> bool: return adopted.has(id)).size() == taken,
		"A distant rival adds %d band records to its colony counts with the same IDs" % taken)


func _check_reform(day: int) -> void:
	var band := _band_where(func(candidate: Dictionary) -> bool:
		return candidate["id"] != "peaks:1" and candidate["members"].is_empty())
	if band.is_empty():
		band = _band_where(_dormant_outer_band)
		for member: Dictionary in band["members"].duplicate():
			Life._remove_record(state, band, member, "verifier")
	band["reform_day"] = 0
	var old_home: Vector3 = band["home"]
	var reserves: Array = state.wild_band_reserves[band["region"]]
	var spare_homes := reserves.duplicate()
	state.day_count = day + 1
	Life.on_new_day(state)
	_check(band["members"].is_empty() and int(band["reform_day"]) == day + 1 + Life.REFORM_DAYS,
		"Midnight schedules an empty band to re-form 7 days later")
	state.day_count = int(band["reform_day"])
	Life.on_new_day(state)
	var home: Vector3 = band["home"]
	var separated := true
	for other: Dictionary in state.wild_bands.values():
		if other != band:
			separated = separated and Sites.flat(other["home"]).distance_to(Sites.flat(home)) >= Sites.SEPARATION
	var lineage := WildBands.native_lineage(band["region"], GameData.Lineage.CRAG_BORN)
	_check(not band["members"].is_empty() and int(band["reform_day"]) == 0 and spare_homes.has(home)
		and reserves.has(old_home) and reserves.size() == Sites.SPARE_SITES and separated
		and band["members"].all(func(member: Dictionary) -> bool: return int(member["lineage"]) == lineage),
		"%s re-forms with %d natives at a spare site, 150 m clear, and frees its old home as a spare" % [band["id"], band["members"].size()])
	var forage := false
	for bush: Node in state.resources_container.get_children():
		if bush.get_meta("wild_band_forage", "") == band["id"] and (bush as Node3D).global_position.distance_to(home) < 10.0:
			forage = true
	_check(forage, "The re-formed band gets its NPC foraging patch at the new home")


func _dormant_outer_band(candidate: Dictionary) -> bool:
	if candidate["id"] == "peaks:1" or candidate["region"] == "home" or candidate["members"].is_empty():
		return false
	for member: Dictionary in candidate["members"]:
		if state.wild_band_units.has(int(member["unit_id"])):
			return false
	return true


func _neighbour_pair() -> Dictionary:
	var best := {}
	for weak: Dictionary in state.wild_bands.values():
		for strong: Dictionary in state.wild_bands.values():
			if weak == strong or weak["region"] != strong["region"] or "peaks:1" in [weak["id"], strong["id"]] \
					or weak["members"].is_empty() or strong["members"].is_empty() \
					or strong["members"].size() >= WildBands.MAX_MEMBERS \
					or Sites.flat(weak["home"]).distance_to(Sites.flat(strong["home"])) > Life.NEIGHBOUR_REACH:
				continue
			var fits: bool = weak["members"].size() + strong["members"].size() <= WildBands.MAX_MEMBERS
			if best.is_empty() or (fits and not best["fits"]):
				best = {"strong": strong, "weak": weak, "fits": fits}
	return best


func _rival_pairs() -> Array:
	var pairs := []
	for fid: int in state.get_settled_faction_ids(false, true):
		if not fid in state.colony_simulation.SIMPLIFIABLE_FACTIONS:
			continue
		var camp: Vector3 = state.factions[fid]["camp_position"]
		for band: Dictionary in state.wild_bands.values():
			if band["id"] != "peaks:1" and not band["members"].is_empty() \
					and Sites.flat(camp).distance_to(Sites.flat(band["home"])) <= Life.RIVAL_REACH:
				pairs.append({"fid": fid, "band": band, "gap": Sites.flat(camp).distance_to(Sites.flat(band["home"]))})
	pairs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["gap"]) < float(b["gap"]))
	# The second pair needs a different rival and band, so it can stay distant while the first is live.
	for i in range(1, pairs.size()):
		if pairs[i]["fid"] != pairs[0]["fid"] and pairs[i]["band"] != pairs[0]["band"]:
			return [pairs[0], pairs[i]]
	return pairs.slice(0, 1)


func _band_where(test: Callable) -> Dictionary:
	var ids: Array = state.wild_bands.keys()
	ids.sort()
	for id: String in ids:
		if test.call(state.wild_bands[id]):
			return state.wild_bands[id]
	return {}


func _population() -> int:
	var total := 0
	for band: Dictionary in state.wild_bands.values():
		total += band["members"].size()
	return total


func _band_entries() -> int:
	return state.world_history.entries.filter(func(entry: Dictionary) -> bool: return entry["kind"] == "band").size()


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
	var bad_refill := snapshot.duplicate(true)
	bad_refill["wild_bands"]["bands"]["peaks:1"]["next_refill_day"] = -3
	_check(CampaignSave.unpack(bad_refill).is_empty(), "A negative band refill day is rejected")
	var expected := _member_ids()
	var life := _life_fields()
	_press(KEY_F10)
	await _steps(25)
	_check(_member_ids() == expected and Harness.find_unit(state, peak_id) != null,
		"Warm F10 keeps all records, IDs and the nearby Peaksmen actor")
	_check(_life_fields() == life, "Warm F10 keeps band levels, sizes, homes and refill and re-forming days")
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
		_check(_life_fields() == life, "Cold Continue keeps the band-life fields and spare sites")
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


func _camp_node(band: Dictionary) -> Node3D:
	var holder: Node = state.world_node.get_node_or_null(WildBands.CAMP_HOLDER)
	if holder == null:
		return null
	for camp: Node in holder.get_children():
		if camp.get_meta("band_id", "") == band["id"] and not camp.is_queued_for_deletion():
			return camp as Node3D
	return null


func _check_camp(band: Dictionary) -> void:
	var camp := _camp_node(band)
	if not _check(camp != null, "A band camp mounts at the home of a band in range"):
		return
	var home: Vector3 = band["home"]
	var pieces: Array = ["band_hearth", "shelter_leanto", "hide_tanning_frame"].filter(func(id: String) -> bool:
		return camp.get_node_or_null(id) != null)
	_check(pieces.size() == 3 and camp.global_position.distance_to(state.valley_nav.ground(home)) < 0.05,
		"The camp has a fire at the home with a hide lean-to and a drying frame (%s)" % str(pieces))
	var walkable: bool = camp.find_children("*", "CollisionObject3D", true, false).is_empty() \
		and camp.find_children("*", "NavigationObstacle3D", true, false).is_empty()
	for id: String in pieces:
		var piece := camp.get_node(id) as Node3D
		walkable = walkable and not state.valley_nav.is_cell_blocked(state.valley_nav.world_to_cell(piece.global_position)) \
			and state.valley_nav.can_traverse(home, piece.global_position)
	_check(walkable, "The band camp has no colliders or navigation obstacles and stays walkable")
	_check(camp.get_node_or_null("FireLight") is OmniLight3D, "The band fire carries a small warm light")


func _check_village_clips(member: Node) -> void:
	var rig: Node = member.get("_skinned_trial")
	var resolved := []
	for anim_state: String in ["RELAX_GESTURE", "RELAX_LOUNGE", "WORK_FORAGE_SQUAT", "RELAX_SCAN"]:
		resolved.append(str(rig._resolve_clip(anim_state)))
	_check(resolved == ["village/emote_gesticulate", "village/lounge_recline", "village/forage_squat", "village/scan_horizon"],
		"The four Job 12 ambient clips resolve on a band member's rig (%s)" % str(resolved))


func _rig_file(rig: Node) -> String:
	if rig == null:
		return ""
	for child: Node in rig.get_children():
		if child.scene_file_path.contains("/characters/lineages/"):
			return child.scene_file_path.get_file()
	return ""


func _capture_joined(member: Node3D) -> void:
	var focus: Vector3 = state.valley_nav.ground(member.global_position)
	var beside: Vector3 = state.valley_nav.ground(focus + Vector3(1.3, 0.0, 0.0))
	var center := focus.lerp(beside, 0.5)
	# Shoot side-on to the pair from the lower side so the slope never hides them.
	var eye := center
	var lowest := INF
	for side: float in [-1.0, 1.0]:
		var spot: Vector3 = state.valley_nav.ground(center + Vector3(0.0, 0.0, side * 5.6))
		if spot.y < lowest:
			lowest = spot.y
			eye = Vector3(spot.x, maxf(spot.y, center.y) + 1.35, spot.z)
	var review_camera := Camera3D.new()
	root.add_child(review_camera)
	review_camera.fov = 44.0
	review_camera.global_position = eye
	review_camera.look_at(center + Vector3.UP * 0.95)
	review_camera.make_current()
	for frame in 40:
		state.time_of_day = 13.0
		Harness.place_unit(state, member, focus)
		Harness.place_unit(state, _leader(), beside)
		member._face_point(eye)
		_leader()._face_point(eye)
		await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(out_dir.path_join("peaksman-joined-uniform.png")) == OK,
		"Captures a joined Peaksman in uniform beside the Crag-Born Chieftain for scale")
	state.player_controller.camera.make_current()
	root.remove_child(review_camera)
	review_camera.queue_free()


## Every region's first band camp by day, evening and night, with the Chieftain beside the fire for scale.
func _capture_camps() -> void:
	var regions := {}
	for band: Dictionary in state.wild_bands.values():
		if not band["members"].is_empty() and not regions.has(band["region"]):
			regions[band["region"]] = band
	var names: Array = regions.keys()
	names.sort()
	var captured := 0
	for region: String in names:
		var band: Dictionary = regions[region]
		var home: Vector3 = state.valley_nav.ground(band["home"])
		await _visit(home + Vector3(2.4, 0.0, 1.2))
		for frame in 240:
			await process_frame
			if _camp_node(band) != null and state.world_node.landing_ready(home) and frame > 90:
				break
		var review_camera := Camera3D.new()
		root.add_child(review_camera)
		review_camera.fov = 52.0
		review_camera.global_position = state.valley_nav.ground(home + Vector3(6.5, 0.0, 6.5)) + Vector3.UP * 2.6
		review_camera.look_at(home + Vector3.UP * 0.8)
		review_camera.make_current()
		for shot: Array in [["day", 13.0], ["evening", 19.0], ["night", 23.0]]:
			for frame in 30:
				state.time_of_day = float(shot[1])
				await process_frame
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(out_dir.path_join("camp-%s-%s.png" % [region, shot[0]])) == OK:
				captured += 1
		state.player_controller.camera.make_current()
		root.remove_child(review_camera)
		review_camera.queue_free()
	_check(captured == names.size() * 3 and names.size() == 8,
		"Captures every region's band camp by day, evening and night (%d images, %d regions)" % [captured, names.size()])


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


func _life_fields() -> Dictionary:
	var regions: Array = state.wild_band_reserves.keys()
	regions.sort()
	var result := {"reserves": str(regions.map(func(region: String) -> String: return str(state.wild_band_reserves[region])))}
	for band: Dictionary in state.wild_bands.values():
		result[band["id"]] = [int(band["level"]), int(band["target_size"]), int(band.get("next_refill_day", 0)),
			int(band["reform_day"]), str(band["home"]), band["members"].map(func(member: Dictionary) -> int:
				return int(member["unit_level"]))]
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
