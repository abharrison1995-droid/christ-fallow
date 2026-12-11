extends SceneTree
## Phase 6R R0: the same-seed overworld audit. Every station is captured in first and third person in all four
## seasons, at noon, on a fixed seed. Each capture logs the footstep surface under the chieftain, the regional
## ambience bed and its weight, the seasonal bed and its weight, the weather and the frame times held at that pose.
## Output goes to the run's scratch capture folder only: PNGs, audit_log.csv and matrix_evidence.md.
##
## & "$env:TEMP\cfo10w30\run-case.ps1" -Id <id> -Project <checkout> -QuitFrames 60000 -TimeoutSec 1800 `
##   -Script res://scripts/tools/capture_overworld_audit.gd -CaseArgs @('--capture-review')
## Optional: --seasons=0,3 limits the seasons, --hold-frames=<n> changes the timed sample (default 90).
## --stations-file=<path> replays the station poses from an earlier run's stations.json, so a before and an after
## run frame the same ground. A planned station that has moved more than 3 m is also kept under "<id>-moved".

const Layout = preload("res://scripts/core/world_layout.gd")
const World = preload("res://scripts/core/overhaul_world_layout.gd")
const Footsteps = preload("res://scripts/core/terrain_footsteps.gd")
const Appearance = preload("res://scripts/core/overhaul_terrain_appearance.gd")
const Seasonal = preload("res://scripts/systems/seasonal_surface.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const Calendar = preload("res://scripts/core/daily_cycle.gd")

const SEED := 17394
const SEASON_DAYS := [1, 5, 9, 13]
const SEASON_NAMES := ["spring", "summer", "autumn", "winter"]
const NOON := 13.0
const WARMUP_FRAMES := 30
## Third person swings the boom this far off the aim line, so the chieftain and nameplate stand beside the subject.
const THIRD_PERSON_YAW_OFFSET := 22.0
## The camp 0 to ridge outpost road. Its region change and the far end are the mounted stations.
const MOUNTED_ROUTE := "home_ridge_main"
const MOUNT := "DEER"
const FLYER := "AZHDARCHID"
## Snow covers only the highlands and mountain biomes (Earthroot ridge and Crown Peaks). Each gets its elevation
## snowline and the hard stop where the biome mask meets a neighbouring region.
const SNOW_REGIONS := {"ridge": "earthroot", "peaks": "crown-peaks"}
## Splitstone and Embercrest have no snow biome. Their winter captures record that bare ground for the matrix.
const BARE_REGIONS := {"canyon": "splitstone", "badlands": "embercrest"}
const SNOW_GRID := 40.0
const SETTLEMENT := [
	["CAMPFIRE", 0.0, 0.0], ["STORAGE_PIT", 11.0, 0.4], ["FORAGER_LODGE", 13.0, 1.4], ["CRAFTING_PIT", 12.0, 2.5],
	["SLEEPING_HUT", 15.0, 3.4], ["SLEEPING_HUT", 15.0, 4.2], ["CROP_FIELD", 18.0, 5.2],
]
const WORK_ROLES := [
	GameData.Role.FORAGER, GameData.Role.LUMBERJACK, GameData.Role.STONEKNAPPER, GameData.Role.BUILDER_CRAFTER,
	GameData.Role.FARMER, GameData.Role.HUNTER, GameData.Role.WARRIOR, GameData.Role.TRAINEE,
]

var _state: Node
var _leader: CharacterBody3D
var _controller: Node
var _nav: RefCounted
var _out_dir := ""
var _hold_frames := 90
var _seasons: Array[int] = [0, 1, 2, 3]
var _captures := 0
var _failures := 0
var _rows: PackedStringArray = []
## Audit findings about the world itself, such as a region with no snow, rather than capture failures.
var _findings: PackedStringArray = []
## station id -> {"stand": Vector3, "aim": Vector3, "distance": float, "mounted": String, "note": String}
var _stations: Dictionary = {}
var _station_order: Array[String] = []
## station id -> {"stand": Vector3, "aim": Vector3} read from --stations-file.
var _pinned: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out-dir="):
			_out_dir = argument.trim_prefix("--out-dir=")
		elif argument.begins_with("--hold-frames="):
			_hold_frames = maxi(10, int(argument.trim_prefix("--hold-frames=")))
		elif argument.begins_with("--stations-file="):
			_load_pinned(argument.trim_prefix("--stations-file="))
		elif argument.begins_with("--seasons="):
			_seasons.clear()
			for part: String in argument.trim_prefix("--seasons=").split(","):
				if part.is_valid_int() and int(part) >= 0 and int(part) <= 3 and not _seasons.has(int(part)):
					_seasons.append(int(part))
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/") \
			or FileAccess.file_exists("user://christ_fallow_save.json") or _out_dir.is_empty() \
			or not "--capture-review" in OS.get_cmdline_user_args() or _seasons.is_empty():
		_fail("Use run-case.ps1 with --capture-review, an isolated empty save slot and valid --seasons.")
		return
	if DisplayServer.get_name() == "headless":
		_fail("The audit captures need the Forward+ renderer.")
		return
	_state = root.get_node("GameState")
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	seed(SEED)
	if not _state.start_new_campaign("Audit Leader", "Audit Tribe", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID, false, SEED):
		_fail("Campaign failed to start.")
		return
	for frame in 30:
		await process_frame
	_leader = _state.get_faction_leader(0)
	_controller = _state.player_controller
	_nav = _state.get_overhaul_navigation()
	if not is_instance_valid(_leader) or _nav == null:
		_fail("The leader or navigation did not populate.")
		return
	_state.skip_awakening_guide()
	_leader.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id": "WOOD_SHIELD"})
	_state.factions[0]["level"] = 14
	_setup_settlement()
	_plan_stations()
	_rows.append("capture,season,view,station,region,footstep,ambience_bed,ambience_weight,seasonal_bed,seasonal_weight,weather,mounted,frame_median_ms,frame_p95_ms,frame_max_ms")
	for season: int in _seasons:
		await _capture_season(season)
	if _seasons.has(0):
		await _capture_flyer()
	_write_outputs()
	if _failures == 0:
		print("OVERWORLD AUDIT CAPTURE COMPLETE (%d frames, %d stations)" % [_captures, _station_order.size()])
	quit(0 if _failures == 0 else 1)


## A small working camp: the founding buildings and a colonist for each work role, so dressing, role gear and
## the settlement props are on screen.
func _setup_settlement() -> void:
	var camp: Vector3 = _state.factions[0]["camp_position"]
	var faction: Node = _state.faction_controllers[0]
	for entry: Array in SETTLEMENT:
		var offset := Vector3(cos(float(entry[2])), 0.0, sin(float(entry[2]))) * float(entry[1])
		faction.spawn_building(str(entry[0]), _state.ground_for_overhaul(camp + offset), float(entry[2]), true)
	_state.factions[0]["is_founded"] = true
	for i in 16:
		var at: Vector3 = _state.ground_for_overhaul(camp + Vector3((i % 4 - 1.5) * 2.6, 0.0, (i / 4 - 1.5) * 2.6 + 6.0))
		faction.spawn_colonist(at + Vector3.UP * 0.1, i % 6, i % 2, WORK_ROLES[i % WORK_ROLES.size()])
	_state.world_node.refresh_all_settlement_props()


func _plan_stations() -> void:
	var camp: Vector3 = _state.factions[0]["camp_position"]
	_add_station("settlement-camp0", _state.ground_for_overhaul(camp + Vector3(-16.0, 0.0, 22.0)), camp + Vector3.UP * 2.0, 9.0,
		"Camp 0 with the founding buildings and one colonist per work role")
	var tree: Node3D = _state.world_node.player_node("pn:0")
	var rock: Node3D = _state.world_node.player_node("pn:1")
	if tree == null or rock == null:
		_fail_soft("The camp 0 player tree or rock is missing")
	else:
		var middle := (tree.global_position + rock.global_position) * 0.5
		var across := (rock.global_position - tree.global_position) * Vector3(1, 0, 1)
		var side := across.normalized().rotated(Vector3.UP, PI * 0.5) if across.length_squared() > 0.01 else Vector3.BACK
		# Stand on the side away from camp, so the huts do not fill the frame.
		if (middle + side * 8.0).distance_squared_to(camp) < (middle - side * 8.0).distance_squared_to(camp):
			side = -side
		_add_station("gather-tree-rock", _state.ground_for_overhaul(middle + side * 8.0), middle + Vector3.UP * 1.6, 6.0,
			"The camp 0 player tree and rock")
	for region: String in SNOW_REGIONS:
		for border: bool in [false, true]:
			var edge := _snow_edge(region, border)
			var kind := "snow-border-" if border else "snow-line-"
			if edge.is_empty():
				_finding("No %s in %s (%s): %s" % [kind.trim_suffix("-"), SNOW_REGIONS[region], region,
					"its snow never meets a neighbouring region" if border else "no gentle ground crosses the visible snowline"])
				continue
			_add_station(kind + str(SNOW_REGIONS[region]), edge["stand"], edge["aim"], 7.0,
				"%s in %s toward %s: coverage %.2f to %.2f across %.0f m" % ["Biome border" if border else "Elevation snowline",
				SNOW_REGIONS[region], edge["beyond"], edge["low"], edge["high"], edge["span"]])
			# The reverse view stands on the snow, so its footstep row shows the winter snow cue.
			var snow_stand: Vector3 = edge["aim"] - Vector3.UP * 1.2
			var bare_aim: Vector3 = edge["stand"] + Vector3.UP * 1.2
			_add_station(kind.replace("snow-", "snowfield-") + str(SNOW_REGIONS[region]), snow_stand, bare_aim, 7.0,
				"Standing on the snow side of the %s, looking back across it" % ("border" if border else "snowline"))
	for region: String in BARE_REGIONS:
		var ground := _region_ground(region)
		if ground.is_empty():
			_fail_soft("No gentle ground found in " + str(BARE_REGIONS[region]))
			continue
		_add_station("bare-" + str(BARE_REGIONS[region]), ground["stand"], ground["aim"], 7.0,
			"%s interior; the region has no snow biome" % BARE_REGIONS[region])
	var source: Resource = _state.valley_layout.source
	var route: Dictionary = source.item_by_id(source.routes, MOUNTED_ROUTE)
	if route.is_empty():
		_fail_soft("Missing route " + MOUNTED_ROUTE)
		return
	var line: PackedVector2Array = route["line"]
	var length := World.line_length(line)
	var home: String = source.region_at(line[0])
	var change := 0.0
	while change < length and source.region_at(World.point_at_distance(line, change)) == home:
		change += 10.0
	for stop: Array in [["route-camp-road", minf(120.0, length * 0.1)], ["route-region-change", change],
			["route-ridge-end", maxf(0.0, length - 60.0)]]:
		var meters: float = stop[1]
		var point := World.point_at_distance(line, meters)
		var ahead := World.point_at_distance(line, minf(length, meters + 14.0))
		var stand: Vector3 = _state.ground_for_overhaul(Vector3(point.x, 0.0, point.y))
		var aim: Vector3 = _state.ground_for_overhaul(Vector3(ahead.x, 0.0, ahead.y)) + Vector3.UP * 1.8
		var station := _add_station(str(stop[0]), stand, aim, 7.5, "%s at %.0f m of %.0f m (%s)" % [
			MOUNTED_ROUTE, meters, length, source.region_at(point)])
		station["mounted"] = MOUNT
	_add_unplanned_pins()


func _add_station(id: String, stand: Vector3, aim: Vector3, distance: float, note: String) -> Dictionary:
	var station := {"stand": stand + Vector3.UP * 0.04, "aim": aim, "distance": distance, "mounted": "", "note": note}
	if _pinned.has(id) and not id.begins_with("winter-"):
		var pin: Dictionary = _pinned[id]
		if (pin["stand"] as Vector3).distance_to(station["stand"]) > 3.0:
			_add_station(id + "-moved", stand, aim, distance, note + " (planned on this build)")
		station["stand"] = pin["stand"]
		station["aim"] = pin["aim"]
		station["note"] = note + " (pose replayed)"
	_stations[id] = station
	_station_order.append(id)
	return station


func _load_pinned(path: String) -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		_fail_soft("Could not read stations file " + path)
		return
	for id: String in parsed:
		var entry: Dictionary = parsed[id]
		var stand: Array = entry.get("stand", [])
		var aim: Array = entry.get("aim", [])
		if stand.size() == 3 and aim.size() == 3:
			_pinned[id] = {"stand": Vector3(stand[0], stand[1], stand[2]), "aim": Vector3(aim[0], aim[1], aim[2]),
				"distance": float(entry.get("distance", 7.0)), "mounted": str(entry.get("mounted", "")),
				"note": str(entry.get("note", ""))}


## Replayed stations the current build did not plan (a snowline that no longer exists, say) keep their old pose.
func _add_unplanned_pins() -> void:
	for id: String in _pinned:
		if _stations.has(id) or id.begins_with("winter-") or id == "flyer-fit":
			continue
		var pin: Dictionary = _pinned[id]
		var station := _add_station(id, pin["stand"] - Vector3.UP * 0.04, pin["aim"], pin["distance"], str(pin["note"]))
		station["mounted"] = pin["mounted"]


## The pair of grid samples nearest the region's centre where the visible snow threshold is crossed on gentle
## ground, refined to a metre. A snowline pair stays inside the region; a border pair has its bare sample in a
## neighbouring region, where the snow biome mask stops. The station stands on the bare side and looks across.
func _snow_edge(region: String, border: bool) -> Dictionary:
	var appearance: Variant = _state.world_node.get("_appearance")
	if not appearance is Appearance:
		return {}
	var source: Resource = _state.valley_layout.source
	var bounds: Rect2 = source.bounds()
	var anchor := Vector2.INF
	var item: Dictionary = source.item_by_id(source.regions, region)
	if item.has("outline"):
		var outline: PackedVector2Array = item["outline"]
		var total := Vector2.ZERO
		for corner: Vector2 in outline:
			total += corner
		anchor = total / maxf(1.0, float(outline.size()))
	var best := {}
	var best_score := INF
	var x := bounds.position.x + SNOW_GRID * 0.5
	while x < bounds.end.x:
		var z := bounds.position.y + SNOW_GRID * 0.5
		while z < bounds.end.y:
			var a := Vector2(x, z)
			if source.region_at(a) == region:
				for step: Vector2 in [Vector2(SNOW_GRID, 0.0), Vector2(0.0, SNOW_GRID), Vector2(-SNOW_GRID, 0.0), Vector2(0.0, -SNOW_GRID)]:
					var b := a + step
					var region_b: String = source.region_at(b)
					if (region_b != region) != border or region_b.is_empty():
						continue
					var ground_a: Vector3 = _nav.ground(Vector3(a.x, 0.0, a.y))
					var ground_b: Vector3 = _nav.ground(Vector3(b.x, 0.0, b.y))
					if absf(ground_a.y - ground_b.y) > SNOW_GRID * 0.45:
						continue
					var cover_a: float = appearance.snow_coverage_at(a, ground_a.y)
					var cover_b: float = appearance.snow_coverage_at(b, ground_b.y)
					if cover_a < Appearance.SNOW_VISIBLE_THRESHOLD or cover_b >= Appearance.SNOW_VISIBLE_THRESHOLD \
							or (not border and cover_b <= 0.0 and cover_a >= Appearance.SNOW_VISIBLE_FULL):
						continue
					var score := a.distance_to(anchor) if anchor.is_finite() else a.x + a.y * 0.001
					if score < best_score:
						best_score = score
						best = {"bare": b, "snow": a, "beyond": region_b}
			z += SNOW_GRID
		x += SNOW_GRID
	if best.is_empty():
		return {}
	var bare: Vector2 = best["bare"]
	var snow: Vector2 = best["snow"]
	for i in (0 if border else 6):
		var mid := (bare + snow) * 0.5
		var ground: Vector3 = _nav.ground(Vector3(mid.x, 0.0, mid.y))
		if appearance.snow_coverage_at(mid, ground.y) >= Appearance.SNOW_VISIBLE_THRESHOLD:
			snow = mid
		else:
			bare = mid
	var across := (snow - bare).normalized()
	var stand_xz := bare - across * 9.0
	var aim_xz := snow + across * 6.0
	var low: float = appearance.snow_coverage_at(stand_xz, _nav.ground(Vector3(stand_xz.x, 0.0, stand_xz.y)).y)
	var high: float = appearance.snow_coverage_at(aim_xz, _nav.ground(Vector3(aim_xz.x, 0.0, aim_xz.y)).y)
	return {"stand": _state.ground_for_overhaul(Vector3(stand_xz.x, 0.0, stand_xz.y)),
		"aim": _state.ground_for_overhaul(Vector3(aim_xz.x, 0.0, aim_xz.y)) + Vector3.UP * 1.2,
		"low": low, "high": high, "span": stand_xz.distance_to(aim_xz), "beyond": best["beyond"]}


## The gentle in-region sample nearest the region's centre, looking along the gentler grid axis.
func _region_ground(region: String) -> Dictionary:
	var source: Resource = _state.valley_layout.source
	var item: Dictionary = source.item_by_id(source.regions, region)
	if not item.has("outline"):
		return {}
	var outline: PackedVector2Array = item["outline"]
	var anchor := Vector2.ZERO
	for corner: Vector2 in outline:
		anchor += corner
	anchor /= maxf(1.0, float(outline.size()))
	var bounds: Rect2 = source.bounds()
	var best := Vector2.INF
	var x := bounds.position.x + SNOW_GRID * 0.5
	while x < bounds.end.x:
		var z := bounds.position.y + SNOW_GRID * 0.5
		while z < bounds.end.y:
			var a := Vector2(x, z)
			var b := a + Vector2(SNOW_GRID, 0.0)
			if source.region_at(a) == region and source.region_at(b) == region \
					and absf(_nav.ground(Vector3(a.x, 0.0, a.y)).y - _nav.ground(Vector3(b.x, 0.0, b.y)).y) < 6.0 \
					and a.distance_squared_to(anchor) < best.distance_squared_to(anchor):
				best = a
			z += SNOW_GRID
		x += SNOW_GRID
	if not best.is_finite():
		return {}
	var aim := best + Vector2(SNOW_GRID, 0.0)
	return {"stand": _state.ground_for_overhaul(Vector3(best.x, 0.0, best.y)),
		"aim": _state.ground_for_overhaul(Vector3(aim.x, 0.0, aim.y)) + Vector3.UP * 1.6}


func _capture_season(season: int) -> void:
	_state.day_count = SEASON_DAYS[season]
	_state.world_node._refresh_season()
	var folder: String = SEASON_NAMES[season]
	if DirAccess.make_dir_recursive_absolute(_out_dir.path_join(folder)) != OK:
		_fail_soft("Could not create the %s capture folder" % folder)
		return
	for id: String in _station_order:
		var station: Dictionary = _stations[id]
		await _set_mounted(str(station["mounted"]))
		await _station_views(season, id, station["stand"], station["aim"], float(station["distance"]))
	await _set_mounted("")
	if season == 3:
		await _capture_winter_animals()


## The winter mammoth and rhino spawn once per year when the calendar turns to winter. Each is held still for
## its capture and logged with the outpost distance the generator used.
func _capture_winter_animals() -> void:
	for species: String in Seasonal.WINTER_TYPES:
		var animal: Node3D = null
		for candidate: Node in _state.wildlife_container.get_children():
			if candidate.get("animal_type") == species and candidate.get("is_dead") != true:
				animal = candidate as Node3D
				break
		if animal == null:
			_fail_soft("Winter did not spawn " + species)
			continue
		animal.set_physics_process(false)
		# Of eight approaches, the flattest one keeps the slope from hiding the animal in first person.
		var stand := Vector3.INF
		for step in 8:
			var heading := Vector3(0.0, 0.0, 1.0).rotated(Vector3.UP, TAU * step / 8.0 + deg_to_rad(20.0))
			var candidate: Vector3 = _state.ground_for_overhaul(animal.global_position + heading * 11.0)
			if not stand.is_finite() or absf(candidate.y - animal.global_position.y) < absf(stand.y - animal.global_position.y):
				stand = candidate
		var id := "winter-" + species.to_lower().replace("_", "-")
		if not _stations.has(id):
			_add_station(id, stand, animal.global_position + Vector3.UP * 2.2, 8.0, species + " at its winter spawn")
		await _station_views(3, id, stand + Vector3.UP * 0.04, animal.global_position + Vector3.UP * 2.2, 8.0)
		animal.set_physics_process(true)


## The flyer fit is the same in every season, so one mounted pose at the camp road covers it.
func _capture_flyer() -> void:
	if not _stations.has("route-camp-road"):
		return
	var station: Dictionary = _stations["route-camp-road"]
	_state.day_count = SEASON_DAYS[0]
	_state.world_node._refresh_season()
	await _set_mounted(FLYER)
	var id := "flyer-fit"
	if not _stations.has(id):
		_add_station(id, station["stand"], station["aim"], 9.0, FLYER + " grounded on the camp road")
	await _station_views(0, id, station["stand"], station["aim"], 9.0)
	await _set_mounted("")


func _station_views(season: int, id: String, stand: Vector3, aim: Vector3, distance: float) -> void:
	_place(stand)
	await _terrain_ready(stand)
	for first: bool in [false, true]:
		var view := "first-person" if first else "third-person"
		var filename := "%s/%s-%s.png" % [SEASON_NAMES[season], id, view]
		var timing := await _capture(filename, aim, first, distance)
		_log_row(filename, season, view, id, timing)


func _capture(filename: String, aim: Vector3, first: bool, distance: float) -> Array:
	_controller.set_first_person(first)
	var direction := aim - _leader.global_position
	_controller.camera_pivot.global_position = _leader.global_position + Vector3.UP * 1.4
	_controller.cam_yaw = rad_to_deg(atan2(-direction.x, -direction.z)) + (0.0 if first else THIRD_PERSON_YAW_OFFSET)
	_controller.cam_pitch = 14.0
	_controller.target_cam_distance = distance
	_controller.cam_distance = distance
	_controller.fp_pitch = rad_to_deg(atan2(direction.y - _leader.get_eye_height(), Vector2(direction.x, direction.z).length()))
	_leader.rotation.y = atan2(-direction.x, -direction.z)
	var samples: Array[float] = []
	var last := Time.get_ticks_usec()
	for frame in WARMUP_FRAMES + _hold_frames:
		_state.time_of_day = NOON
		_leader.heal(_leader.max_hp)
		await process_frame
		var now := Time.get_ticks_usec()
		if frame >= WARMUP_FRAMES:
			samples.append(float(now - last) / 1000.0)
		last = now
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(_out_dir.path_join(filename)) != OK:
		_fail_soft("Could not save " + filename)
	else:
		_captures += 1
	samples.sort()
	var middle := samples.size() / 2
	var median: float = samples[middle] if samples.size() % 2 else (samples[middle - 1] + samples[middle]) * 0.5
	return [median, samples[ceili(samples.size() * 0.95) - 1], samples[-1]]


func _log_row(filename: String, season: int, view: String, id: String, timing: Array) -> void:
	var point := Vector2(_leader.global_position.x, _leader.global_position.z)
	var region: String = _state.valley_layout.source.region_at(point)
	var cue := Footsteps.cue_at(_state, _leader)
	var mixer: Node = _state.world_node._regional_dressing.ambience
	var bed: String = mixer.current_region
	var bed_source: String = str(mixer.sources.get(bed, ""))
	var year := floori(float(_state.day_count - 1) / Calendar.DAYS_PER_YEAR)
	# Read from the live mixer: preloading its script would compile it before the Preferences autoload exists.
	var variants: Array = (mixer.get_script() as Script).get_script_constant_map()["SEASONAL"][season]
	var seasonal_key: String = variants[posmod(year, variants.size())]
	var mounted := ""
	if is_instance_valid(_controller._mounted_animal):
		mounted = str(_controller._mounted_animal.animal_type)
	var row := "%s,%s,%s,%s,%s,%s,%s,%.3f,%s,%.3f,%s,%s,%.2f,%.2f,%.2f" % [filename, SEASON_NAMES[season], view, id, region,
		cue, "%s:%s" % [bed, bed_source], mixer.gain(bed), seasonal_key, mixer.gain(seasonal_key) if mixer.seasonal_players.has(seasonal_key) else -1.0,
		_state.get_weather_name(), mounted, timing[0], timing[1], timing[2]]
	_rows.append(row)
	print("AUDIT " + row)


func _set_mounted(species: String) -> void:
	var current: Node3D = _controller._mounted_animal if is_instance_valid(_controller._mounted_animal) else null
	if current != null and (species.is_empty() or current.animal_type != species):
		_controller.dismount_from(current)
		await process_frame
		current.queue_free()
		await process_frame
		current = null
	if species.is_empty() or current != null:
		return
	var animal: CharacterBody3D = _state.world_node._spawn_animal(species, _leader.global_position)
	animal.domesticate(0, _leader.global_position)
	animal.training_feeds = Farming.MOUNT_TRAINING
	_controller._mount_livestock(animal, true)
	await process_frame
	if not is_instance_valid(_controller._mounted_animal):
		_fail_soft("Could not seat the chieftain on " + species)


func _write_outputs() -> void:
	var poses := {}
	for id: String in _station_order:
		var station: Dictionary = _stations[id]
		var stand: Vector3 = station["stand"]
		var aim: Vector3 = station["aim"]
		poses[id] = {"stand": [stand.x, stand.y, stand.z], "aim": [aim.x, aim.y, aim.z], "distance": station["distance"],
			"mounted": station["mounted"], "note": station["note"]}
	var pose_file := FileAccess.open(_out_dir.path_join("stations.json"), FileAccess.WRITE)
	if pose_file != null:
		pose_file.store_string(JSON.stringify(poses, "\t") + "\n")
		pose_file.close()
	var log := FileAccess.open(_out_dir.path_join("audit_log.csv"), FileAccess.WRITE)
	if log == null:
		_fail_soft("Could not write audit_log.csv")
	else:
		log.store_string("\n".join(_rows) + "\n")
		log.close()
	var lines: PackedStringArray = ["# 6R R0 audit evidence", "",
		"Seed %d, noon, seasons %s, %d warm-up and %d timed frames per view." % [SEED, str(_seasons), WARMUP_FRAMES, _hold_frames], "",
		"## Stations", ""]
	for id: String in _station_order:
		var station: Dictionary = _stations[id]
		var stand: Vector3 = station["stand"]
		lines.append("- `%s` at (%.1f, %.1f, %.1f)%s: %s" % [id, stand.x, stand.y, stand.z,
			" mounted on " + str(station["mounted"]) if not str(station["mounted"]).is_empty() else "", station["note"]])
	if not _findings.is_empty():
		lines.append_array(["", "## Findings", ""])
		for finding: String in _findings:
			lines.append("- " + finding)
	lines.append_array(["", "## Matrix rows to judge", "",
		"| Area | Evidence | Keep / rework / remove |", "| --- | --- | --- |",
		"| Foliage | settlement, gather and route captures across seasons | |",
		"| Snow placement | snow-line and snow-border captures in winter and other seasons; bare Splitstone and Embercrest | |",
		"| Footsteps | `footstep` column against the visible ground, including the snowfield rows in winter | |",
		"| Ambience | `ambience_bed`, `seasonal_bed` and their weights | |",
		"| Winter mammoth | winter-winter-mammoth-alpha captures | |",
		"| Woolly rhino | winter-woolly-rhinoceros captures | |",
		"| Dressing | settlement and route captures | |",
		"| Saddles | route captures (mounted on %s) | |" % MOUNT,
		"| Flyer fit | flyer-fit captures | |",
		"| Role-gear layering | settlement captures | |"])
	var matrix := FileAccess.open(_out_dir.path_join("matrix_evidence.md"), FileAccess.WRITE)
	if matrix == null:
		_fail_soft("Could not write matrix_evidence.md")
	else:
		matrix.store_string("\n".join(lines) + "\n")
		matrix.close()


func _terrain_ready(at: Vector3) -> void:
	for frame in 400:
		await physics_frame
		if _state.world_node.landing_ready(at):
			return
	_fail_soft("World terrain did not stream for " + str(at))


func _place(at: Vector3) -> void:
	_state.world_node.cave_expedition._teleport(_leader, at, _controller)


func _finding(message: String) -> void:
	print("FINDING " + message)
	_findings.append(message)


func _fail_soft(message: String) -> void:
	print("FAIL " + message)
	_failures += 1


func _fail(message: String) -> void:
	print("FAIL " + message)
	quit(1)
