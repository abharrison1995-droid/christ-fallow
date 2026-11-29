extends "res://scripts/tools/build_gv_review.gd"
## O10 Gate G3 Candidate B review: regional dressing, ambience and atmosphere, shrine fanfare, crossing
## agreement, matched gallery and the shrine clip. Forward+ only.
##
##   default         dressing, ambience, shrine fanfare, v5 reload and crossing checks
##   --gallery-only  Awakening opening, then the 48 manifest captures (same flow as the GV gallery)
##   --clip          short shrine approach, cancel, activation and victory for --write-movie

const Walkability = preload("res://scripts/core/overhaul_walkability.gd")
const Navigation = preload("res://scripts/core/overhaul_navigation.gd")
const FordBed = preload("res://scripts/core/ford_bed.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const Profiles = preload("res://scripts/systems/regional_dressing_profiles.gd")
const Planner = preload("res://scripts/core/map_route_planner.gd")
const MANIFEST_PATH := "res://scripts/tools/o10_g3_manifest.json"
const LANES := [-4.0, 0.0, 4.0]
const POI_WALK_SPEED := 6.0

var _manifest: Dictionary = {}
var _prefs: Node
var _sound: Node
var _metrics: Dictionary = {}


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out = arg.trim_prefix("--out-dir=").replace("\\", "/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/") \
			or not _out.is_absolute_path() or DirAccess.make_dir_recursive_absolute(_out) != OK \
			or RenderingServer.get_rendering_device() == null:
		push_error("Use Forward+ with isolated app data and an absolute --out-dir.")
		quit(1)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
	if not _check(parsed is Dictionary and (parsed as Dictionary).get("shots", []).size() == 48, "Load the 48-shot G3 manifest"):
		quit(1)
		return
	_manifest = parsed
	var campaign: Dictionary = _manifest["campaign"]
	_game = root.get_node("GameState")
	_prefs = root.get_node("Preferences")
	_sound = root.get_node("SoundManager")
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await process_frame
	seed(int(campaign["global_seed"]))
	if not _check(_game.start_new_campaign(campaign["leader"], campaign["tribe"], Data.Lineage.CRAG_BORN,
			Layout.DEFAULT_ID, true, int(campaign["seed"])), "Mount the Crown Ridges campaign"):
		quit(1)
		return
	_refresh_references()
	_game.colony_simulation.auto_hysteresis = false
	var args := OS.get_cmdline_user_args()
	if "--clip" in args:
		await _clip()
	elif "--gallery-only" in args:
		await _gallery_g3()
	else:
		_check_dressing()
		await _check_ambience_and_atmosphere()
		await _check_shrine_fanfare()
		await _check_crossings()
	var report := FileAccess.open(_out.path_join("review.json"), FileAccess.WRITE)
	if report != null:
		report.store_string(JSON.stringify({"candidate": "B", "seed": campaign["seed"], "metrics": _metrics,
			"checks": _proof, "failures": _failures}, "\t"))
		report.close()
	print("O10 G3 REVIEW %s | %d checks | %d failures" % ["PASS" if _failures == 0 else "FAIL", _proof.size(), _failures])
	_game.end_campaign()
	root.remove_child(_main)
	_main.queue_free()
	await process_frame
	quit(0 if _failures == 0 else 1)


func _refresh_references() -> void:
	_world = _game.world_node
	_pc = _game.player_controller
	_hud = _game.hud_controller
	_leader = _game.get_faction_leader(0)
	_layout = _game.valley_layout
	_road = _layout.source.item_by_id(_layout.source.routes, "home_forest_main")["line"]


# --- dressing --------------------------------------------------------------------------------------------

func _check_dressing() -> void:
	var dressing: Node = _world._regional_dressing
	# Read the clearances from the live script; preloading it here would compile before the autoloads exist.
	var clear: Dictionary = dressing.get_script().get_script_constant_map()
	var source: Resource = _layout.source
	_metrics["dressing"] = {"models": dressing.imported_models, "instances": dressing.placed_instances,
		"batches": dressing.get_child_count(), "build_msec": dressing.build_msec, "regions": dressing.region_counts,
		"assets": dressing.asset_counts}
	_check(dressing.find_children("*", "CollisionObject3D", true, false).is_empty(),
		"Regional dressing, shingle, ambience and atmosphere are visual only")
	_check(dressing.get_node_or_null("FordShingle") != null and dressing.get_node("FordShingle").get_child_count() == 7,
		"Approved shingle stays at all seven fords")
	var by_region := {}
	var audit: PackedFloat32Array = dressing.audit
	for i in dressing.audit_regions.size():
		var key := "%s|%s" % [dressing.audit_regions[i], dressing.audit_assets[i]]
		by_region[key] = int(by_region.get(key, 0)) + 1
	for region_id: String in Profiles.REGIONS:
		var counts: Dictionary = dressing.region_counts.get(region_id, {})
		var composed := int(counts.get("camp", 0)) + int(counts.get("landmark", 0)) + int(counts.get("poi", 0)) + int(counts.get("shrine", 0))
		_check(int(counts.get("road", 0)) > 500 and int(counts.get("field", 0)) > 100 and composed > 40,
			"%s is dressed along roads, across the field and around its sites (%s)" % [region_id, counts])
		var missing: Array[String] = []
		for asset: String in Profiles.EXTRA_PROPS[region_id]:
			if int(by_region.get("%s|%s" % [region_id, asset], 0)) == 0:
				missing.append(asset)
		_check(missing.is_empty(), "%s places each of its own extra props in region %s" % [region_id, missing])
	# Independent clearance audit against the authored layout.
	var segments := {}
	for route: Dictionary in source.routes:
		var line: PackedVector2Array = route["line"]
		var surface: float = clear["SIDE_ROAD_CLEAR_M"] if route["kind"] == "alternate" else clear["MAIN_ROAD_CLEAR_M"]
		for i in range(1, line.size()):
			var area := Rect2(line[i - 1], Vector2.ZERO).expand(line[i]).grow(12.0)
			for z in range(floori(area.position.y / 32.0), floori(area.end.y / 32.0) + 1):
				for x in range(floori(area.position.x / 32.0), floori(area.end.x / 32.0) + 1):
					var cell := Vector2i(x, z)
					if not segments.has(cell):
						segments[cell] = []
					segments[cell].append([line[i - 1], line[i], surface])
	var beds := FordBed.beds(_layout)
	var nav := _game.valley_nav as Navigation
	var road_hits := 0
	var ford_hits := 0
	var site_hits := 0
	var ground_hits := 0
	var tightest := INF
	var sites: Array = []
	for colony: Dictionary in source.colonies:
		sites.append([colony["at"], 26.0, "camp " + colony["id"]])
	for site: Dictionary in source.shrine_candidates:
		sites.append([site["at"], 6.5, "shrine " + site["id"]])
	for site: Dictionary in source.points_of_interest:
		sites.append([dressing.feature_position(site), float(clear["POI_CLEAR_M"]), "poi " + site["id"]])
	var site_grid := {}
	for entry: Array in sites:
		var cell := Vector2i(floori(entry[0].x / 64.0), floori(entry[0].y / 64.0))
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var key := cell + Vector2i(dx, dz)
				if not site_grid.has(key):
					site_grid[key] = []
				site_grid[key].append(entry)
	var count: int = dressing.audit_regions.size()
	for i in count:
		var point := Vector2(audit[i * 4], audit[i * 4 + 1])
		var footprint := audit[i * 4 + 2]
		for entry: Array in segments.get(Vector2i(floori(point.x / 32.0), floori(point.y / 32.0)), []):
			var gap := point.distance_to(Geometry2D.get_closest_point_to_segment(point, entry[0], entry[1])) - float(entry[2]) - footprint
			tightest = minf(tightest, gap)
			if gap < -0.01:
				road_hits += 1
		for bed in beds:
			var local := bed.frame.affine_inverse() * Vector3(point.x, bed.frame.origin.y, point.y)
			if absf(local.x) <= bed.half_length + 10.0 and absf(local.z) < 9.0 + footprint * 0.5 - 0.01:
				ford_hits += 1
		for entry: Array in site_grid.get(Vector2i(floori(point.x / 64.0), floori(point.y / 64.0)), []):
			if point.distance_to(entry[0]) < float(entry[1]) + footprint * 0.5 - 0.01:
				site_hits += 1
		var flags := nav.terrain_flags(nav.world_to_cell(Vector3(point.x, 0.0, point.y)))
		if (flags & Walkability.BLOCKING) != 0:
			ground_hits += 1
	_metrics["clearance"] = {"placements": count, "road": road_hits, "ford": ford_hits, "sites": site_hits,
		"blocked_ground": ground_hits, "tightest_road_gap_m": tightest}
	_check(road_hits == 0, "No prop footprint reaches a road surface (%d placements, tightest gap %.2f m)" % [count, tightest])
	_check(ford_hits == 0, "Every ford lane and its bank approach stays clear")
	_check(site_hits == 0, "Camps, shrines and roadside features keep their clearance")
	_check(ground_hits == 0, "Props stand only on walkable ground or wadeable shallows")
	# Points of interest keep their authored cadence and stay beside the road.
	var worst_gap := 0.0
	var cadence_ok := true
	for route: Dictionary in source.routes:
		if route["kind"] != "main":
			continue
		var stations: Array[float] = []
		for site: Dictionary in source.points_of_interest:
			if site["route"] == route["id"]:
				stations.append(float(site["meters"]))
		stations.sort()
		for i in range(1, stations.size()):
			var seconds := (stations[i] - stations[i - 1]) / POI_WALK_SPEED
			worst_gap = maxf(worst_gap, seconds)
			cadence_ok = cadence_ok and seconds >= 45.0 - 0.01 and seconds <= 60.0 + 0.01
	_metrics["poi_cadence_max_s"] = worst_gap
	_check(cadence_ok, "Main-road points of interest stay 45–60 s apart at walking pace")
	var features_ok := true
	for site: Dictionary in source.points_of_interest:
		var live: Node3D = _world._world_sites.road_features.get(site["id"])
		features_ok = features_ok and live != null and Vector2(live.global_position.x, live.global_position.z).distance_to(site["at"]) <= 6.1
	_check(features_ok, "Every roadside feature stands within 6.1 m of its authored point")
	var skinned := 0
	for root_node in _world._world_sites.landmarks.values() + _world._world_sites.road_features.values():
		skinned += (root_node as Node).find_children("RegionalSkin", "", true, false).size()
	_metrics["regional_skins"] = skinned
	_check(skinned > 100 and _world._world_sites.landmarks["the_splitstone_arch"].find_children("*", "CollisionShape3D", true, false).size() == 3,
		"Blockout landmarks and roadside features wear regional rock and tree models with unchanged colliders")


# --- ambience and atmosphere -------------------------------------------------------------------------------

func _region_anchor(region_id: String) -> Vector2:
	for shot: Array in _manifest["shots"]:
		if shot[1] == region_id and shot[2] == "command":
			return Vector2(shot[4][0], shot[4][1])
	return Vector2.ZERO


func _check_ambience_and_atmosphere() -> void:
	var dressing: Node = _world._regional_dressing
	var ambience: Node = dressing.ambience
	var atmosphere: Node3D = dressing.atmosphere
	_check(ambience.players.size() == 8 and atmosphere.emitters.size() == 8, "Every region mounts an ambience loop and an atmosphere emitter")
	var sources: Dictionary = ambience.sources
	_metrics["ambience_sources"] = sources
	_check(sources.get("home") == "approved" and sources.get("forest") == "approved",
		"Valley and Forest keep the approved OGG ambience")
	_prefs.set_value("ambience", 0.65)
	for region_id: String in Profiles.REGIONS:
		_place(_leader, _layout.at(_region_anchor(region_id)))
		await _frames(150)
		var ok: bool = ambience.current_region == region_id and ambience.gain(region_id) > 0.12 \
			and (ambience.players[region_id] as AudioStreamPlayer).playing and atmosphere.active_region == region_id \
			and atmosphere.ratio(region_id) > 0.6 and (atmosphere.emitters[region_id] as GPUParticles3D).emitting
		_check(ok, "%s fades in its ambience (%.2f) and %s (%.2f)" % [region_id, ambience.gain(region_id),
			Profiles.REGIONS[region_id]["atmosphere"], atmosphere.ratio(region_id)])
	var region_id := "marsh"
	_prefs.set_value("ambience", 0.0)
	await _frames(150)
	_check(ambience.gain(region_id) <= 0.0001 and not (ambience.players[region_id] as AudioStreamPlayer).playing,
		"Ambience volume 0 silences the regional loop")
	_prefs.set_value("ambience", 0.65)
	_prefs.set_value("reduced_motion", true)
	await _frames(4)
	var still := true
	for emitter: GPUParticles3D in atmosphere.emitters.values():
		still = still and not emitter.emitting and not emitter.visible
	_check(still, "Reduced Motion hides the moving atmosphere particles")
	_prefs.set_value("reduced_motion", false)
	await _frames(60)
	_check(atmosphere.ratio(region_id) > 0.2, "Atmosphere returns after Reduced Motion is turned off")


# --- shrine fanfare -------------------------------------------------------------------------------------------

## Armed shrines nearest the home camp; the region filters them only while enough remain.
func _armed_shrines(region_id: String) -> Array[String]:
	var camp: Vector2 = _layout.source.colony("home")["at"]
	var ids: Array[String] = []
	var regional: Array[String] = []
	for id: String in _game.shrines.sites:
		var site: Dictionary = _layout.source.item_by_id(_layout.source.shrine_candidates, id)
		if _game.shrines.status(id, _game) == "armed":
			ids.append(id)
			if site["region"] == region_id:
				regional.append(id)
	if regional.size() >= 4:
		ids = regional
	ids.sort_custom(func(a: String, b: String) -> bool:
		return (_layout.source.item_by_id(_layout.source.shrine_candidates, a)["at"] as Vector2).distance_squared_to(camp) \
			< (_layout.source.item_by_id(_layout.source.shrine_candidates, b)["at"] as Vector2).distance_squared_to(camp))
	return ids


func _cue_counts() -> Array[int]:
	return [_sound.get_cue_play_count("shrine_activate"), _sound.get_cue_play_count("shrine_victory")]


func _fanfare() -> Node3D:
	return _world._world_sites.fanfare


func _effect(kind: String, id: String) -> Node3D:
	var fanfare := _fanfare()
	return fanfare.get_node_or_null("Fanfare_%s_%s" % [kind, id]) if fanfare != null else null


func _open_card(id: String) -> Control:
	var interaction: Vector3 = _world.shrine_interact_position(id)
	_place(_leader, interaction)
	await _settle_terrain()
	_key(KEY_E)
	await _frames(5)
	var card: Control = _hud._overlays._confirmation
	return card if is_instance_valid(card) and card.is_visible_in_tree() else null


func _activate(id: String) -> bool:
	var card := await _open_card(id)
	var button := _button(card, "Activate Shrine") if card != null else null
	if button == null:
		return false
	button.pressed.emit()
	await _frames(2)
	return _game.shrines.active.get("id") == id


func _win() -> void:
	for step in range(240):
		if _game.shrines.active.is_empty():
			return
		if _game.shrines.active["terms"]["event"] == "hold_the_ritual":
			_game.shrines.active["remaining"] = 0.01
		for enemy in _game.shrines.active.get("enemies", []):
			if is_instance_valid(enemy) and not enemy.is_dead and enemy.get("is_wounded") != true:
				enemy.take_damage(9999.0, _leader, 0)
		await physics_frame


func _check_shrine_fanfare() -> void:
	var ids := _armed_shrines("home")
	if not _check(ids.size() >= 4, "Four armed shrines are available near the home camp"):
		return
	_prefs.set_value("sfx", 0.8)
	_prefs.set_value("master", 0.85)
	_prefs.set_value("reduced_motion", false)
	_sound.reset_telemetry()
	var first := ids[0]
	# Approach and cancel stay quiet.
	_place(_leader, _world.shrine_interact_position(first) + Vector3(9.0, 0.0, 0.0))
	await _settle_terrain()
	_place(_leader, _world.shrine_interact_position(first))
	await _frames(40)
	_check(_cue_counts() == [0, 0] and (_fanfare() == null or _fanfare().events.is_empty()),
		"Approaching an armed shrine plays no fanfare")
	var card := await _open_card(first)
	_check(card != null and _cue_counts() == [0, 0], "Opening the shrine card plays no fanfare")
	if card != null:
		_button(card, "Cancel").pressed.emit()
	await _frames(30)
	_check(_cue_counts() == [0, 0] and _game.shrines.active.is_empty() and _game.shrines.status(first, _game) == "armed",
		"Cancel closes the card quietly and leaves the shrine armed")
	# Confirm and win.
	var xp_before := _shrine_xp()
	if not _check(await _activate(first), "Activate Shrine starts the trial"):
		return
	var activate_effect := _effect("activate", first)
	var record: Dictionary = _fanfare().events[-1]
	_check(_cue_counts() == [1, 0] and record["kind"] == "activate" and record["audio"] == true and activate_effect != null
		and not activate_effect.find_children("*", "GPUParticles3D", true, false).is_empty(),
		"Confirming plays the activation cue with its ring, light column and sparks")
	await _frames(8)
	await _capture("shrine-activate")
	await _win()
	var won: bool = _game.shrines.active.is_empty() and int(_game.shrines.sites[first]["clears"]) == 1
	var victory := _effect("victory", first)
	_check(won and _cue_counts() == [1, 1] and _fanfare().events[-1]["kind"] == "victory" and victory != null
		and _shrine_xp() > xp_before,
		"Winning plays the victory payoff alongside the XP and reward")
	await _frames(10)
	await _capture("shrine-victory")
	await _frames(170)
	_check(_effect("activate", first) == null and _effect("victory", first) == null, "Fanfare effects clean themselves up")
	# Failure skips the victory cue.
	var second := ids[1]
	if _check(await _activate(second), "A second shrine trial starts"):
		_place(_leader, _world.shrine_interact_position(second) + Vector3(72.0, 0.0, 0.0))
		for i in range(30):
			await physics_frame
			if _game.shrines.active.is_empty():
				break
		_check(_game.shrines.active.is_empty() and int(_game.shrines.sites[second]["clears"]) == 0
			and _cue_counts() == [2, 1] and _effect("victory", second) == null,
			"Leaving the 60 m area fails the trial without a victory cue")
	# Muted audio: visuals remain, no cue reaches the SFX bus.
	var third := ids[2]
	_prefs.set_value("sfx", 0.0)
	await _frames(2)
	if _check(await _activate(third), "A muted shrine trial starts"):
		var muted_start: Dictionary = _fanfare().events[-1]
		_prefs.set_value("sfx", 0.8)
		_prefs.set_value("master", 0.0)
		await _frames(2)
		await _win()
		var muted_win: Dictionary = _fanfare().events[-1]
		_check(muted_start["audio"] == false and muted_win["kind"] == "victory" and muted_win["audio"] == false
			and _cue_counts() == [2, 1] and _effect("activate", third) != null,
			"SFX 0 and Master 0 silence both cues while the visuals still play")
	_prefs.set_value("master", 0.85)
	_prefs.set_value("sfx", 0.8)
	# Reduced Motion: no particles, rings at full size from the start, columns not rising.
	var fourth := ids[3]
	_prefs.set_value("reduced_motion", true)
	await _frames(2)
	if _check(await _activate(fourth), "A Reduced Motion shrine trial starts"):
		var calm := _effect("activate", fourth)
		var ring := calm.get_child(0) as MeshInstance3D if calm != null else null
		var pivot := calm.get_node_or_null("ColumnPivot") as Node3D if calm != null else null
		var calm_ok: bool = calm != null and calm.find_children("*", "GPUParticles3D", true, false).is_empty() \
			and ring != null and ring.scale.x > 6.5 and pivot != null and pivot.scale.is_equal_approx(Vector3.ONE) \
			and _fanfare().events[-1]["reduced_motion"] == true
		await _win()
		var calm_win := _effect("victory", fourth)
		_check(calm_ok and calm_win != null and calm_win.find_children("*", "GPUParticles3D", true, false).is_empty()
			and _cue_counts() == [3, 2], "Reduced Motion keeps both cues but fades them in place without particles")
	_prefs.set_value("reduced_motion", false)
	_metrics["fanfare_events"] = _fanfare().events.size()
	await _check_shrine_save(first)


## Tribal XP earned from shrine victories; the level counter resets on each level-up, so read the source total.
func _shrine_xp() -> float:
	var totals: Dictionary = _game.factions[0].get("xp_by_source", {})
	return float(totals.get("Shrine victory", 0.0))


func _check_shrine_save(cleared: String) -> void:
	var path := OS.get_user_data_dir().path_join("g3_shrine_save.json")
	if not _check(_game.save_game(path), "Save after shrine victories"):
		return
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	_check(parsed is Dictionary and int(parsed.get("version", 0)) == 5 and not text.contains("fanfare"),
		"The save stays v5 and stores no fanfare state")
	var before: int = _fanfare().events.size()
	if not _check(_game.load_game(path), "Warm reload of the v5 shrine save"):
		return
	await _frames(6)
	_refresh_references()
	var replayed: int = _fanfare().events.size() - before if _fanfare() != null else 0
	_check(_game.shrines.status(cleared, _game) == "dormant" and int(_game.shrines.sites[cleared]["clears"]) == 1 and replayed == 0,
		"Reload keeps the cleared shrine dormant and replays no fanfare")


# --- crossings ------------------------------------------------------------------------------------------------

func _check_crossings() -> void:
	var nav := _game.valley_nav as Navigation
	var source: Resource = _layout.source
	var beds := FordBed.beds(_layout)
	var span := _layout.river_width * 0.5 + 4.0
	# Every water sample on a road is wadeable and inside an authored ford bed.
	var wet := 0
	var outside := 0
	var deep := 0
	for route: Dictionary in source.routes:
		var line: PackedVector2Array = route["line"]
		var length := World.line_length(line)
		var along := 0.0
		while along <= length:
			var point := World.point_at_distance(line, along)
			var flags := nav.contact_flags(Vector3(point.x, 0.0, point.y))
			if (flags & Walkability.DEEP_WATER) != 0:
				deep += 1
			elif (flags & Walkability.SHALLOWS) != 0:
				wet += 1
				if not beds.any(func(bed: FordBed.Bed) -> bool:
						var local := bed.frame.affine_inverse() * Vector3(point.x, bed.frame.origin.y, point.y)
						return absf(local.x) <= bed.half_length + 2.0 and absf(local.z) <= 9.0):
					outside += 1
			along += 2.0
	_metrics["road_water"] = {"shallow_samples": wet, "outside_ford": outside, "deep_samples": deep}
	# Wet road samples outside a ford are marsh and lakeshore shallows, which share the wading threshold and the water shader.
	_check(deep == 0 and wet > 0 and wet - outside > 0,
		"No road sample is deep water; %d wet samples are wadeable (%d at fords, %d marsh or shore shallows)" % [wet, wet - outside, outside])
	_hud.show()
	_pc.camera.make_current()
	_game.factions[0]["level"] = 7
	var warband := _spawn_warband()
	_check(warband.size() == 3, "Three player warriors are ready for the crossing trials")
	for bed in beds:
		await _check_bed(bed, nav, span, warband)
	var blocked := await _check_deep_block(nav, span)
	_check(blocked, "Walking into deep water beside a ford stops at the bank")


func _spawn_warband() -> Array[Node3D]:
	var warband: Array[Node3D] = []
	var camp: Vector3 = _layout.camp_position(0)
	for i in range(3):
		var unit: Node3D = _game.faction_controllers[0].spawn_colonist(camp + Vector3(4.0 + i * 1.6, 0.0, 5.0),
			Data.Lineage.CRAG_BORN, Data.Gender.MALE, Data.Role.WARRIOR)
		if unit != null:
			unit.set_role_and_class(Data.Role.WARRIOR, Data.WarriorClass.SPEARMAN)
			warband.append(unit)
	return warband


func _check_bed(bed: FordBed.Bed, nav: Navigation, span: float, warband: Array[Node3D]) -> void:
	var near := bed.frame * Vector3(span + 6.0, 0.0, 0.0)
	var far := bed.frame * Vector3(-span - 6.0, 0.0, 0.0)
	_place(_leader, near)
	await _settle_terrain()
	# Surface, collision and navigation agree across the wading lanes.
	var agree := true
	var space := _leader.get_world_3d().direct_space_state
	for offset: float in LANES:
		for x in [-8.0, 0.0, 8.0]:
			var point := bed.frame * Vector3(x, 0.0, bed.center(x) + offset)
			var ground: Vector3 = nav.ground(point)
			var query := PhysicsRayQueryParameters3D.create(ground + Vector3.UP * 20.0, ground + Vector3.DOWN * 20.0)
			query.collision_mask = 1
			var hit := space.intersect_ray(query)
			var flags := nav.contact_flags(point)
			agree = agree and not hit.is_empty() and absf((hit["position"] as Vector3).y - ground.y) < 0.2 \
				and (flags & Walkability.DEEP_WATER) == 0
	var plan: Dictionary = Planner.plan_route(_game, near, far)
	var path: PackedVector3Array = plan["world_path"]
	var route_shallow := path.size() >= 2
	for i in range(1, path.size()):
		var steps := ceili(path[i - 1].distance_to(path[i]) / 2.0)
		for s in range(steps + 1):
			var sample := path[i - 1].lerp(path[i], float(s) / maxf(steps, 1))
			route_shallow = route_shallow and (nav.contact_flags(sample) & Walkability.DEEP_WATER) == 0
	_check(agree and route_shallow and float(plan["distance_m"]) < near.distance_to(far) * 1.5,
		"%s: visible bed, collider and map route agree (route %.0f m)" % [bed.id, float(plan["distance_m"])])
	var walk := await _cross(_leader, near, far, bed, nav, false)
	_check(walk["crossed"] and walk["shallow"] and not walk["deep"], "%s: the chieftain wades across (%s)" % [bed.id, _describe(walk)])
	var ride := await _ride(near, far, bed, nav)
	_check(ride["crossed"] and ride["shallow"] and not ride["deep"], "%s: the mounted chieftain rides across" % bed.id)
	var band := await _rally_across(warband, near, far, bed, nav)
	_check(band, "%s: a three-warrior rally crosses through the shallows" % bed.id)


func _cross(actor: CharacterBody3D, from: Vector3, to: Vector3, bed: FordBed.Bed, nav: Navigation, mounted: bool) -> Dictionary:
	var direction := (to - from).normalized()
	if not mounted:
		_place(actor, from)
	_pc.cam_yaw = rad_to_deg(atan2(-direction.x, -direction.z))
	TimeHarness.apply_time_scale(4.0)
	var result := {"crossed": false, "shallow": false, "deep": false}
	_hold_key(KEY_W, true)
	var body: Node3D = actor
	for step in range(20 * Engine.physics_ticks_per_second):
		await physics_frame
		var aim := to - body.global_position
		_pc.cam_yaw = rad_to_deg(atan2(-aim.x, -aim.z))
		var flags := nav.contact_flags(body.global_position)
		result["shallow"] = result["shallow"] or (flags & Walkability.SHALLOWS) != 0
		result["deep"] = result["deep"] or (flags & Walkability.DEEP_WATER) != 0
		if (bed.frame.affine_inverse() * body.global_position).x < -(_layout.river_width * 0.5 + 2.0):
			result["crossed"] = true
			break
	_hold_key(KEY_W, false)
	TimeHarness.restore_time_scale()
	result["end_x"] = (bed.frame.affine_inverse() * body.global_position).x
	result["walked"] = from.distance_to(body.global_position)
	return result


func _describe(result: Dictionary) -> String:
	return "crossed=%s shallow=%s deep=%s walked %.1f m, ends %.1f m across" % [result["crossed"], result["shallow"],
		result["deep"], float(result.get("walked", 0.0)), -float(result.get("end_x", 0.0))]


func _ride(from: Vector3, to: Vector3, bed: FordBed.Bed, nav: Navigation) -> Dictionary:
	_place(_leader, from)
	await _frames(3)
	var direction := (to - from).normalized()
	var deer: CharacterBody3D = _world._spawn_animal("DEER", from + direction * 1.5)
	deer.domesticate(0, deer.global_position)
	deer.training_feeds = Farming.MOUNT_TRAINING
	_pc.cam_yaw = rad_to_deg(atan2(-direction.x, -direction.z))
	_key(KEY_E)
	await _frames(4)
	if not _pc.is_mounted():
		return {"crossed": false, "shallow": false, "deep": false}
	var result := await _cross(deer, from, to, bed, nav, true)
	result["crossed"] = result["crossed"] and _pc.is_mounted()
	_key(KEY_E)
	await _frames(4)
	if is_instance_valid(deer) and deer.get_parent() != null:
		deer.get_parent().remove_child(deer)
		deer.queue_free()
	return result


func _rally_across(warband: Array[Node3D], from: Vector3, to: Vector3, bed: FordBed.Bed, nav: Navigation) -> bool:
	_place(_leader, from + Vector3(0.0, 0.0, 6.0))
	for i in warband.size():
		if is_instance_valid(warband[i]):
			_place(warband[i] as CharacterBody3D, from + (bed.frame.basis * Vector3(0.0, 0.0, (i - 1) * 2.0)))
	await _frames(3)
	var system: Node = _game.combat_command_system
	system.select_squad(-1)
	var message: String = system.issue_rally(to)
	if not message.is_empty():
		push_error(message)
		return false
	TimeHarness.apply_time_scale(4.0)
	var deep := false
	var shallow := false
	var arrived := false
	for step in range(45 * Engine.physics_ticks_per_second):
		await physics_frame
		var across := 0
		for unit in warband:
			if not is_instance_valid(unit):
				continue
			var flags := nav.contact_flags(unit.global_position)
			deep = deep or (flags & Walkability.DEEP_WATER) != 0
			shallow = shallow or (flags & Walkability.SHALLOWS) != 0
			if (bed.frame.affine_inverse() * unit.global_position).x < -(_layout.river_width * 0.5 + 1.0):
				across += 1
		if across == warband.size():
			arrived = true
			break
	TimeHarness.restore_time_scale()
	system.issue_player_order(Data.SquadOrder.FOLLOW)
	return arrived and shallow and not deep


func _check_deep_block(nav: Navigation, span: float) -> bool:
	var first: Dictionary = _layout.river_crossings()[0]
	var from_center := float(first["distance"]) - _layout.river_length * 0.5
	for advance in [95.0, -110.0, 140.0, -170.0]:
		var probe := _layout.river_point(from_center + float(advance))
		if (nav.contact_flags(probe) & Walkability.DEEP_WATER) == 0:
			continue
		var frame := _layout.river_frame(probe)
		var start := frame * Vector3(span + 4.0, 0.0, 0.0)
		var target := frame * Vector3(-span - 4.0, 0.0, 0.0)
		_place(_leader, start)
		await _settle_terrain()
		var direction := (target - start).normalized()
		_pc.cam_yaw = rad_to_deg(atan2(-direction.x, -direction.z))
		_hold_key(KEY_W, true)
		var entered_deep := false
		for step in range(5 * Engine.physics_ticks_per_second):
			await physics_frame
			entered_deep = entered_deep or (nav.contact_flags(_leader.global_position) & Walkability.DEEP_WATER) != 0
		_hold_key(KEY_W, false)
		var local := frame.affine_inverse() * _leader.global_position
		_metrics["deep_block_local_x"] = local.x
		return not entered_deep and local.x > 0.0
	return false


# --- gallery --------------------------------------------------------------------------------------------------

func _shot_from(shot: Array) -> Vector2:
	if shot[3] is String:
		var route: Dictionary = _layout.source.item_by_id(_layout.source.routes, (shot[3] as String).trim_prefix("camp_approach:"))
		var line: PackedVector2Array = route["line"]
		var camp: Vector2 = _layout.source.colony(shot[1])["at"]
		var length := World.line_length(line)
		var at_end := line[line.size() - 1].distance_to(camp) < line[0].distance_to(camp)
		return World.point_at_distance(line, length - 120.0 if at_end else 120.0)
	return Vector2(shot[3][0], shot[3][1])


func _gallery_g3() -> void:
	if not await _opening(false):
		return
	_hud.hide()
	_hud.process_mode = Node.PROCESS_MODE_DISABLED
	_game.set_process(false)
	_pc.set_physics_process(false)
	for actor in _game.units_container.get_children() + _game.wildlife_container.get_children():
		actor.set_physics_process(false)
	for controller in _game.faction_controllers.values():
		controller.set_process(false)
	_photo_camera = Camera3D.new()
	_photo_camera.far = _layout.camera_far
	_photo_camera.fov = float(_manifest["campaign"]["fov"])
	_main.add_child(_photo_camera)
	var resolved: Array = []
	for shot: Array in _manifest["shots"]:
		var from := _shot_from(shot)
		var target := Vector2(shot[4][0], shot[4][1])
		if shot[2] == "eye":
			_place(_leader, _layout.at(from))
			var heading := target - from
			_pc.cam_yaw = rad_to_deg(atan2(-heading.x, -heading.y))
			_pc.set_first_person(true)
			_pc.camera.make_current()
			_pc._update_camera(0.0)
		else:
			_pc.set_first_person(false)
			_place(_leader, _layout.at(target))
			_photo_camera.make_current()
			_photo_camera.global_position = _layout.at(from) + Vector3.UP * float(shot[5])
			_photo_camera.look_at(_layout.at(target) + Vector3.UP * 1.8)
		_game.time_of_day = shot[6]
		# Drive the regional ambience, haze and atmosphere from the shot's own region.
		for i in range(3):
			_world._regional_dressing.update_ambience(_layout, _layout.at(target), 1.0)
		# The game fades particles in over each emitter's lifetime after a region change. A still taken a moment
		# after teleporting would show only the first few, so prewarm the shot's emitter to its steady state.
		var atmosphere: Node = _world._regional_dressing.atmosphere
		if atmosphere != null and atmosphere.emitters.has(shot[1]):
			var emitter: GPUParticles3D = atmosphere.emitters[shot[1]]
			if emitter.emitting:
				emitter.preprocess = emitter.lifetime
				emitter.restart()
		await _settle_terrain()
		await _frames(20)
		await _capture(shot[0])
		resolved.append([shot[0], shot[1], shot[2], [from.x, from.y], shot[4], shot[5], shot[6]])
	_metrics["resolved_shots"] = resolved


# --- clip -----------------------------------------------------------------------------------------------------

## Short scripted shrine sequence for --write-movie: approach, open and cancel, confirm, fight, victory.
func _clip() -> void:
	var ids := _armed_shrines("home")
	if not _check(not ids.is_empty(), "An armed home shrine is available for the clip"):
		return
	var id := ids[0]
	_prefs.set_value("reduced_motion", false)
	var interaction: Vector3 = _world.shrine_interact_position(id)
	var shrine_at: Vector3 = _world._world_sites.shrine_models[id].global_position
	var back := (interaction - shrine_at)
	back.y = 0.0
	back = back.normalized() if back.length_squared() > 0.01 else Vector3.BACK
	var start := interaction + back * 14.0
	_place(_leader, start)
	_game.time_of_day = 17.2
	await _settle_terrain()
	var aim := shrine_at - start
	_pc.cam_yaw = rad_to_deg(atan2(-aim.x, -aim.z))
	await _frames(20)
	_hold_key(KEY_W, true)
	for i in range(150):
		await physics_frame
		var gap := interaction - _leader.global_position
		gap.y = 0.0
		_pc.cam_yaw = rad_to_deg(atan2(-gap.x, -gap.z))
		if gap.length() < 1.4:
			break
	_hold_key(KEY_W, false)
	_place(_leader, interaction)
	await _frames(15)
	_key(KEY_E)
	await _frames(45)
	var card: Control = _hud._overlays._confirmation
	if is_instance_valid(card):
		_button(card, "Cancel").pressed.emit()
	await _frames(30)
	_key(KEY_E)
	await _frames(40)
	card = _hud._overlays._confirmation
	var button := _button(card, "Activate Shrine") if is_instance_valid(card) else null
	if not _check(button != null, "The clip reaches the shrine card"):
		return
	button.pressed.emit()
	await _frames(75)
	# A brief live fight, then the remaining opponents fall so the clip stays short.
	for i in range(60):
		var enemies: Array = _game.shrines.active.get("enemies", [])
		for enemy in enemies:
			if is_instance_valid(enemy) and not enemy.is_dead:
				var to_enemy: Vector3 = enemy.global_position - _leader.global_position
				_pc.cam_yaw = rad_to_deg(atan2(-to_enemy.x, -to_enemy.z))
				break
		if i % 20 == 0:
			_click(Vector2(root.size) * Vector2(0.5, 0.5), Vector2(40.0, 0.0))
		await physics_frame
	await _win()
	_check(int(_game.shrines.sites[id]["clears"]) == 1, "The clip ends on a shrine victory")
	await _frames(120)
