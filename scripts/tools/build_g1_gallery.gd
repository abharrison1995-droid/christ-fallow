extends SceneTree
## Use --check-only for headless validation or --out-dir to render Gate G1 on Forward+.

const Drafts = preload("res://scripts/tools/overhaul_layout_drafts.gd")
const Verify = preload("res://scripts/tools/verify_overhaul_layout.gd")
const TravelTime = preload("res://scripts/tools/travel_time.gd")
const Cartography = preload("res://scripts/ui/hide_map_renderer.gd")
const ApprovedLayout = preload("res://data/world/crown_ridges.tres")
const APPROVED_ID := "crown_ridges"
const GALLERY_TEMPLATE := "res://tools/world_layout/g1_gallery.html"
const MAP_SIZE := Vector2i(1180, 1180)

var _output: String
var _viewport: SubViewport
var _renderer: Control
var _art: Dictionary


func _initialize() -> void:
	_run.call_deferred()


func _option(prefix: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix)
	return ""


func _run() -> void:
	if ApprovedLayout.id != APPROVED_ID or not Drafts.DRAFTS.has(APPROVED_ID):
		push_error("The approved Gate G1 resource must have the Crown Ridges layout ID.")
		quit(1)
		return
	var check_only := "--check-only" in OS.get_cmdline_user_args()
	_output = _option("--out-dir=").replace("\\", "/")
	if not check_only:
		if not _output.is_absolute_path() or DisplayServer.get_name() == "headless":
			push_error("Use --check-only or supply an absolute --out-dir on Forward+.")
			quit(1)
			return
		if DirAccess.make_dir_recursive_absolute(_output) != OK or not _write_file(_output.path_join(".gdignore"), ""):
			push_error("Cannot write the G1 gallery directory.")
			quit(1)
			return
		var art_path := _option("--map-art=")
		_art = _load_map_art(art_path)
		if not art_path.is_empty() and _art.is_empty():
			push_error("Cannot load the supplied map hide and pictogram pack.")
			quit(1)
			return
		_create_viewport()
	var comparison: Array[Dictionary] = []
	for id in Drafts.DRAFTS:
		var layout: Resource = ApprovedLayout if id == APPROVED_ID else Drafts.build(id)
		var report := Verify.inspect(layout)
		if not report["passed"]:
			for issue in report["issues"]:
				push_error("%s — %s" % [id, issue])
			quit(1)
			return
		_log_report(layout, report)
		if id == APPROVED_ID:
			print("PASS approved Crown Ridges resource at %s" % layout.resource_path)
		if not check_only:
			var entry := await _capture_layout(layout, report)
			if entry.is_empty():
				quit(1)
				return
			comparison.append(entry)
	if not _negative_checks():
		quit(1)
		return
	if not check_only and not _publish_gallery(comparison):
		quit(1)
		return
	print("G1 WORLD LAYOUT VERIFICATION PASSED")
	quit()


func _log_report(layout, report: Dictionary) -> void:
	var sites: Dictionary = report["named_sites"]
	print("PASS %s — %d regions, %d named landmarks, %d road stops, %d shrine candidates (nearest %.0f m), %d colony pairs"
		% [layout.title, report["region_count"], sites["landmarks"], sites["road_pois"], report["shrine_count"],
			sites["nearest_shrine_m"], report["pairs"].size()])
	for pair in report["pairs"]:
		print("  %s → %s: walk %.2f min, fallback %.2f min / %.0f m, %.0f%% clear of the primary corridor" % [
			layout.colony(pair["from"])["name"], layout.colony(pair["to"])["name"],
			pair["primary"]["times"]["walk"] / 60.0, pair["secondary"]["times"]["walk"] / 60.0,
			pair["secondary"]["length_m"], pair["separation"] * 100.0])


func _negative_checks() -> bool:
	var single_route := Drafts.build("river_gates")
	for route in single_route.routes.duplicate():
		if route["from"] == "home" and route["id"] != "home_forest_main":
			single_route.routes.erase(route)
	if not _contains_issue(Verify.inspect(single_route), "lacks a fallback"):
		push_error("The checker accepted a single-route colony.")
		return false
	var without_fords := Drafts.build("river_gates")
	for crossing in without_fords.crossings.duplicate():
		if crossing["kind"] == "ford":
			without_fords.crossings.erase(crossing)
	if not _contains_issue(Verify.inspect(without_fords), "hits fallow_river"):
		push_error("The checker accepted a road through deep water.")
		return false
	var shrine_at_home := Drafts.build("river_gates")
	shrine_at_home.shrine_candidates[0]["at"] = shrine_at_home.colony("home")["at"]
	if not _contains_issue(Verify.inspect(shrine_at_home), "0 m from Awakening Camp"):
		push_error("The checker accepted a shrine inside the colony exclusion radius.")
		return false
	print("PASS checker rejects a missing fallback, a deep-water road, and a shrine at a colony")
	return true


func _contains_issue(report: Dictionary, fragment: String) -> bool:
	for issue in report["issues"]:
		if issue.contains(fragment):
			return true
	return false


func _create_viewport() -> void:
	_viewport = SubViewport.new()
	_viewport.size = MAP_SIZE
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(_viewport)
	_renderer = Cartography.new()
	_renderer.size = Vector2(MAP_SIZE)
	_viewport.add_child(_renderer)


func _load_map_art(directory: String) -> Dictionary:
	if directory.is_empty():
		return {}
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(directory.path_join("a4_atlas_manifest.json")))
	if not manifest is Dictionary:
		return {}
	var pictograms: Dictionary = manifest["pictograms"]
	var paper := Image.load_from_file(directory.path_join(manifest["map_base"]))
	var atlas := Image.load_from_file(directory.path_join(pictograms["atlas"]))
	if paper == null or atlas == null:
		return {}
	return {"paper": ImageTexture.create_from_image(paper), "atlas": ImageTexture.create_from_image(atlas),
		"entries": pictograms["entries"]}


func _capture_layout(layout, report: Dictionary) -> Dictionary:
	var base: String = layout.id
	var folder := _output.path_join(base)
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		push_error("Cannot create the folder for %s." % layout.title)
		return {}
	var resource_file := folder.path_join("world_layout.tres")
	if ResourceSaver.save(layout, resource_file) != OK:
		push_error("Cannot save the draft resource for %s." % layout.title)
		return {}
	var restored := ResourceLoader.load(resource_file, "", ResourceLoader.CACHE_MODE_IGNORE)
	if restored == null or not Verify.inspect(restored)["passed"]:
		push_error("The round-tripped layout resource did not pass validation.")
		return {}
	var image_file := base.path_join("overview.png")
	if not await _capture(layout, layout.bounds(), report["pairs"], image_file):
		return {}

	var regions: Array[Dictionary] = []
	for region in layout.regions:
		var region_file: String = base.path_join("region_%s.png" % region["id"])
		var outline: PackedVector2Array = region["outline"]
		var view := _region_view(outline, layout.bounds())
		if not await _capture(layout, view, report["pairs"], region_file, region["id"]):
			return {}
		var points: Array[String] = []
		var signature := ""
		for site in layout.landmarks:
			if site["region"] == region["id"]:
				if site["signature"]:
					signature = site["name"]
				else:
					points.append(site["name"])
		regions.append({"id": region["id"], "name": region["name"], "map": region_file, "biome": region["biome"],
			"resource": region["resource"], "signature": signature, "landmarks": points})

	var pairs: Array[Dictionary] = []
	for pair in report["pairs"]:
		var file: String = base.path_join("route_%s_%s.png" % [pair["from"], pair["to"]])
		if not await _capture(layout, layout.bounds(), report["pairs"], file, "", pair):
			return {}
		var bounds_min: Vector2 = pair["target_min"]
		pairs.append({"from": layout.colony(pair["from"])["name"], "to": layout.colony(pair["to"])["name"],
			"target_min": [snappedf(bounds_min.x, 0.1), snappedf(bounds_min.y, 0.1)], "map": file,
			"primary": _route_details(layout, pair["primary"]), "secondary": _route_details(layout, pair["secondary"])})
	print("  Captured %d region maps, %d pair maps and an overview for %s." % [regions.size(), pairs.size(), layout.title])
	return {"id": layout.id, "title": layout.title, "summary": layout.summary, "map": image_file,
		"resource_file": base.path_join("world_layout.tres"), "regions": regions, "pairs": pairs,
		"site_counts": report["named_sites"], "shrine_count": report["shrine_count"],
		"crossings": layout.crossings.size(), "height_tile_bytes": report["tile_bytes"]}


func _route_details(layout, path: Dictionary) -> Dictionary:
	var names: Array[String] = []
	for crossing in layout.crossings:
		if crossing["id"] in path["passages"]:
			names.append(crossing["name"])
	var stops: Array[String] = []
	for colony_id in path["stops"]:
		stops.append(layout.colony(colony_id)["name"])
	return {"length_m": path["length_m"], "seconds": path["times"], "passages": names, "stops": stops}


func _region_view(outline: PackedVector2Array, world: Rect2) -> Rect2:
	var local := Rect2(outline[0], Vector2.ZERO)
	for point in outline:
		local = local.expand(point)
	var side := minf(world.size.x, maxf(local.size.x, local.size.y) + 410.0)
	var half := Vector2.ONE * side * 0.5
	var center := local.get_center().clamp(world.position + half, world.end - half)
	return Rect2(center - half, half * 2.0)


func _capture(layout: Resource, view: Rect2, overview: Array, file: String, region: String = "", pair: Dictionary = {}) -> bool:
	_renderer.show_layout(layout, view, _art, overview, region, pair)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await process_frame
	await RenderingServer.frame_post_draw
	var image := _viewport.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(_output.path_join(file)) != OK:
		push_error("Cannot capture %s." % file)
		return false
	return true


func _publish_gallery(entries: Array[Dictionary]) -> bool:
	var template := FileAccess.get_file_as_string(GALLERY_TEMPLATE)
	if not template.contains("/* G1_DATA */"):
		push_error("The gallery template needs a data insertion point.")
		return false
	var report := {"layouts": entries, "speed_mps": TravelTime.speeds(TravelTime.REFERENCE_WALK_SPEED)}
	var data := JSON.stringify(report, "\t")
	var html := template.replace("/* G1_DATA */", data.replace("</", "<\\/"))
	if not _write_file(_output.path_join("report.json"), data + "\n") or not _write_file(_output.path_join("index.html"), html):
		return false
	print("G1 GALLERY " + _output.path_join("index.html"))
	return true


func _write_file(path: String, content: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write %s." % path)
		return false
	file.store_string(content)
	return file.get_error() == OK
