extends SceneTree
## Pass --height-dir and optionally --data-only, --out-dir, --walk or --travel.

const Layout = preload("res://scripts/core/overhaul_world_layout.gd")
const APPROVED_PATH := "res://data/world/crown_ridges.tres"
const Heightfield = preload("res://scripts/core/overhaul_heightfield.gd")
const Terrain = preload("res://scripts/core/overhaul_chunked_terrain.gd")
const Appearance = preload("res://scripts/core/overhaul_terrain_appearance.gd")
const TravelTime = preload("res://scripts/tools/travel_time.gd")
const WALK_SPEED := TravelTime.REFERENCE_WALK_SPEED
const TRAVEL_SWEEP_SPEED := 60.0
const VANTAGE_RAYS := 36

var _heightfield := Heightfield.new()
var _layout: Layout
var _appearance: Appearance
var _terrain: Terrain
var _world: Node3D
var _camera: Camera3D
var _environment: Environment
var _output := ""
var _failures := 0
var _ray_count := 0
var _max_ray_error := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _option(prefix: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix).replace("\\", "/")
	return ""


func _run() -> void:
	_layout = load(APPROVED_PATH) as Layout
	if _layout == null:
		push_error("Cannot load the approved Crown Ridges layout.")
		quit(1)
		return
	var height_dir := _option("--height-dir=")
	var error := _heightfield.load_tiles(height_dir, _layout.id)
	if error != OK:
		push_error("Cannot load the Crown Ridges heightfield from %s: %s" % [height_dir, error_string(error)])
		quit(1)
		return
	_check_baked_geography()
	_check_authored_roads()
	if "--data-only" in OS.get_cmdline_user_args():
		_finish("CROWN RIDGES TERRAIN DATA PASSED")
		return
	if DisplayServer.get_name() == "headless":
		push_error("Use --data-only for a headless terrain check.")
		quit(1)
		return
	_output = _option("--out-dir=")
	if not _output.is_empty() and DirAccess.make_dir_recursive_absolute(_output) != OK:
		push_error("Cannot create the capture directory.")
		quit(1)
		return
	_create_scene()

	var camp: Vector2 = _layout.colony("home")["at"]
	var peak: Vector2 = _by_id(_layout.regions, "peaks")["at"]
	var vista := peak.move_toward(camp, 1500.0)
	await _vantage("crown_vista", vista, peak, 12.0)
	_expect(_terrain.visible_spacing_at(vista + (peak - vista).normalized() * 150.0) == 2,
		"2 m detail is visible at the 150 m near-detail target")
	_expect(_terrain.visible_spacing_at(peak) >= 8, "the 1.5 km ridgeline is drawn at a coarser LOD")
	var ford := _crossing("ford_01")
	await _vantage("antler_ford", ford + Vector2(82.0, -28.0), ford + Vector2(-60.0, 26.0), 7.0)
	var pass_center := _crossing("pass_01")
	await _vantage("crown_pass", pass_center + Vector2(32.0, 145.0), pass_center, 8.0)
	await _vantage("reedwater_shore", Vector2(1954.0, 327.0), Vector2(2470.0, 360.0), 12.0)
	await _vantage("tile_corner", Vector2(-1500.0, -1500.0), peak, 14.0)
	await _vantage("southeast_edge", Vector2(2986.25, 2984.75), Vector2(2510.0, 2560.0), 23.0)
	_expect(_max_ray_error <= 0.04 and _ray_count == 6 * VANTAGE_RAYS,
		"%d rays across tile, collider and outer edges hit within %.3f m of the sampled surface"
		% [_ray_count, _max_ray_error])

	if "--walk" in OS.get_cmdline_user_args():
		await _walk_crossing("home_forest_main", ford, 54.0)
		await _walk_crossing("home_ridge_main", pass_center, 96.0)
	if "--travel" in OS.get_cmdline_user_args():
		await _travel_sweep()
	print("TERRAIN STREAM ", JSON.stringify(_terrain.metrics()))
	_world.free()
	_finish("CROWN RIDGES FORWARD+ TERRAIN PASSED")


func _finish(marker: String) -> void:
	if _failures == 0:
		print(marker)
	quit(0 if _failures == 0 else 1)


func _expect(ok: bool, description: String) -> void:
	if ok:
		print("PASS ", description)
	else:
		_failures += 1
		push_error(description)


static func _by_id(sites: Array[Dictionary], id: String) -> Dictionary:
	for site in sites:
		if site["id"] == id:
			return site
	return {}


func _crossing(id: String) -> Vector2:
	return _by_id(_layout.crossings, id)["at"]


func _road(id: String) -> PackedVector2Array:
	return _by_id(_layout.routes, id)["line"]


func _check_baked_geography() -> void:
	for colony in _layout.colonies:
		var camp: Vector2 = colony["at"]
		var floor := _heightfield.height_at(camp)
		var level := true
		for i in range(8):
			level = level and is_equal_approx(floor, _heightfield.height_at(camp + Vector2.from_angle(TAU * i / 8.0) * 22.0))
		_expect(level, "%s has a level 44 m building pad" % colony["name"])
	var peak: Vector2 = _by_id(_layout.regions, "peaks")["at"]
	var camp_height := _heightfield.height_at(_layout.colony("home")["at"])
	_expect(_heightfield.height_at(peak) - camp_height > 300.0, "Crown Peaks rise more than 300 m above the Awakening pad")
	var river_feature := _by_id(_layout.barriers, "fallow_river")
	var river: PackedVector2Array = river_feature["line"]
	var deep_point := river[5].lerp(river[6], 0.5)
	_expect(_heightfield.height_at(deep_point) < river_feature["surface_y_m"] - 3.0,
		"the channel is more than 3 m beneath the river surface")
	var ford := _crossing("ford_01")
	var ford_depth: float = river_feature["surface_y_m"] - _heightfield.height_at(ford)
	_expect(ford_depth > 0.05 and ford_depth < 0.8, "Antler Ford has a wadeable %.2f m bed" % ford_depth)
	_expect(_heightfield.height_at(Vector2(2480.0, 80.0)) < 34.0, "Lake Reedwater has a deep interior basin")


func _check_authored_roads() -> void:
	for road in _layout.routes:
		var line: PackedVector2Array = road["line"]
		var ascent := 0.0
		var walked := 0.0
		var grade := 0.0
		var steep_point := Vector2.ZERO
		for i in range(1, line.size()):
			var a := line[i - 1]
			var b := line[i]
			var steps := maxi(1, ceili(a.distance_to(b) / 2.0))
			var previous := _heightfield.ground(Vector3(a.x, 0.0, a.y))
			for j in range(1, steps + 1):
				var point := a.lerp(b, float(j) / steps)
				var current := _heightfield.ground(Vector3(point.x, 0.0, point.y))
				var segment_grade := absf(current.y - previous.y) / (a.distance_to(b) / steps)
				if segment_grade > grade:
					grade = segment_grade
					steep_point = point
				ascent += maxf(current.y - previous.y, 0.0)
				walked += previous.distance_to(current)
				previous = current
		var sketch := Layout.line_length(line)
		_expect(grade <= tan(deg_to_rad(40.0)) and walked <= sketch * 1.1,
			"%s has %.1f° max grade at (%.0f, %.0f), %.0f m ascent, %.2f vs %.2f min at 6 m/s" % [
				road["id"], rad_to_deg(atan(grade)), steep_point.x, steep_point.y, ascent,
				walked / WALK_SPEED / 60.0, sketch / WALK_SPEED / 60.0])


func _create_scene() -> void:
	_appearance = Appearance.new(_layout)
	_world = Node3D.new()
	root.add_child(_world)
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_COLOR
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = Color("#c5c2b3")
	_environment.ambient_light_energy = 0.62
	var world_environment := WorldEnvironment.new()
	world_environment.environment = _environment
	_world.add_child(world_environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35.0, -48.0, 0.0)
	sun.light_energy = 1.3
	sun.light_color = Color("#ffe5bf")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 150.0
	_world.add_child(sun)
	_camera = Camera3D.new()
	_camera.fov = 65.0
	_camera.near = 0.12
	_camera.far = 4000.0
	_world.add_child(_camera)
	_camera.make_current()
	_terrain = Terrain.new()
	_world.add_child(_terrain)
	var meshes := root.get_node("MeshFactory")
	_terrain.start(_heightfield, _appearance.surface(meshes.get_gritty_texture("ground")))
	_appearance.add_water(_world)
	var layer := CanvasLayer.new()
	var overlay := ColorRect.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var post := ShaderMaterial.new()
	post.shader = preload("res://scripts/shaders/psx_diablo_post.gdshader")
	post.set_shader_parameter("brightness_boost", 1.25)
	overlay.material = post
	layer.add_child(overlay)
	_world.add_child(layer)


func _set_camera(point: Vector2, look: Vector2, eye: float, delta: float) -> void:
	var ahead := _heightfield.ground(Vector3(look.x, 0.0, look.y))
	_camera.global_position = _heightfield.ground(Vector3(point.x, 0.0, point.y)) + Vector3.UP * eye
	_camera.look_at(ahead + Vector3.UP * (eye * 0.48), Vector3.UP)
	_appearance.apply_haze(_environment, point, delta)


func _settle(point: Vector2, look: Vector2, eye: float) -> bool:
	_set_camera(point, look, eye, 5.0)
	for frame in range(650):
		_terrain.stream(_camera.global_position, _camera.global_position)
		await process_frame
		if _terrain.pending() == 0 and _terrain.collision_covers(_camera.global_position, 2):
			await physics_frame
			return true
	return false


func _vantage(id: String, point: Vector2, look: Vector2, eye: float) -> void:
	var ready := await _settle(point, look, eye)
	_expect(ready, "%s terrain and local colliders settle" % id)
	if not ready:
		return
	var space := _world.get_world_3d().direct_space_state
	for z in range(-3, 3):
		for x in range(-3, 3):
			var probe := (point + Vector2(float(x) * 10.73 + 0.31, float(z) * 11.27 + 0.49)).clamp(
				_layout.bounds().position + Vector2.ONE * 0.37, _layout.bounds().end - Vector2.ONE * 0.61)
			var expected := _heightfield.height_at(probe)
			var ray := PhysicsRayQueryParameters3D.create(Vector3(probe.x, 810.0, probe.y),
				Vector3(probe.x, -10.0, probe.y), 1)
			var hit := space.intersect_ray(ray)
			if hit.is_empty():
				continue
			_ray_count += 1
			_max_ray_error = maxf(_max_ray_error, absf(hit["position"].y - expected))
	if not _output.is_empty():
		await RenderingServer.frame_post_draw
		var path := _output.path_join(id + ".png")
		_expect(root.get_texture().get_image().save_png(path) == OK, "captured %s" % id)


static func _road_distance_to(line: PackedVector2Array, point: Vector2) -> float:
	var best := INF
	var result := 0.0
	var along := 0.0
	for i in range(1, line.size()):
		var nearest := Geometry2D.get_closest_point_to_segment(point, line[i - 1], line[i])
		var distance := point.distance_squared_to(nearest)
		if distance < best:
			best = distance
			result = along + line[i - 1].distance_to(nearest)
		along += line[i - 1].distance_to(line[i])
	return result


func _walk_crossing(id: String, at: Vector2, approach_m: float) -> void:
	var line := _road(id)
	var center := _road_distance_to(line, at)
	var from_m := center - approach_m
	var end_m := center + approach_m
	var start := Layout.point_at_distance(line, from_m)
	var end := Layout.point_at_distance(line, end_m)
	if not await _settle(start, end, 6.0):
		_expect(false, "%s physics walk could not load its approach" % id)
		return
	var walker := CharacterBody3D.new()
	walker.collision_layer = 0
	walker.collision_mask = 1
	walker.floor_snap_length = 0.48
	walker.floor_max_angle = deg_to_rad(40.0)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.29
	capsule.height = 1.65
	var shape := CollisionShape3D.new()
	shape.position.y = capsule.height * 0.5
	shape.shape = capsule
	walker.add_child(shape)
	_world.add_child(walker)
	walker.global_position = _heightfield.ground(Vector3(start.x, 0.0, start.y)) + Vector3.UP * 0.03
	var goal_distance := from_m + 3.0
	var ticks := 0
	var off_floor := 0
	var dt := 1.0 / Engine.physics_ticks_per_second
	while ticks * dt <= (end_m - from_m) / WALK_SPEED * 1.10:
		await physics_frame
		var point := Vector2(walker.position.x, walker.position.z)
		var goal := Layout.point_at_distance(line, goal_distance)
		if point.distance_to(goal) < 0.12:
			if goal_distance >= end_m:
				break
			goal_distance = minf(goal_distance + 3.0, end_m)
			goal = Layout.point_at_distance(line, goal_distance)
		var direction := point.direction_to(goal)
		var vertical := 0.0 if walker.is_on_floor() else walker.velocity.y - 24.0 * dt
		walker.velocity = Vector3(direction.x * WALK_SPEED, vertical, direction.y * WALK_SPEED)
		walker.move_and_slide()
		ticks += 1
		if not walker.is_on_floor():
			off_floor += 1
		_set_camera(point - direction * 6.0, point + direction * 8.0, 4.0, dt)
		_terrain.stream(_camera.global_position, walker.global_position)
	var remains := Vector2(walker.position.x, walker.position.z).distance_to(end)
	_expect(remains <= 0.2 and off_floor <= 8, "%s physics walk covered %.0f m in %.2f s with %d off-floor ticks (%.2f m remaining)"
		% [id, end_m - from_m, ticks * dt, off_floor, remains])
	walker.free()


func _travel_sweep() -> void:
	var route := _road("home_forest_main")
	for id in ["forest_ridge_rim", "ridge_shore_rim"]:
		var leg := _road(id)
		route.append_array(leg.slice(1))
	if not await _settle(route[0], route[1], 9.0):
		_expect(false, "the travel sweep could not load its start")
		return
	for frame in range(35):
		await process_frame
	var total := Layout.line_length(route)
	var times := PackedFloat32Array()
	var along := 0.0
	var last := Time.get_ticks_usec()
	var uncovered_frames := 0
	while along < total:
		await process_frame
		var now := Time.get_ticks_usec()
		var delta := (now - last) / 1000000.0
		last = now
		times.append(delta * 1000.0)
		along = minf(along + minf(delta, 0.1) * TRAVEL_SWEEP_SPEED, total)
		var at := Layout.point_at_distance(route, along)
		var look := Layout.point_at_distance(route, along + 32.0)
		if not at.is_equal_approx(look):
			_set_camera(at, look, 8.0, delta)
		_terrain.stream(_camera.global_position, _camera.global_position)
		if not _terrain.collision_covers(_camera.global_position) or _terrain.visible_spacing_at(at) == 0:
			uncovered_frames += 1
	times.sort()
	var max_ms := times[-1]
	var median := times[times.size() / 2]
	var p95 := times[clampi(floori(times.size() * 0.95), 0, times.size() - 1)]
	var hitches := 0
	for ms in times:
		hitches += int(ms > 50.0)
	_expect(median <= 1000.0 / 60.0 and hitches == 0,
		"%.0f m travel sweep at %.0f m/s, %d frames, median %.2f ms, p95 %.2f ms, max %.2f ms, %d hitches >50 ms" % [
			total, TRAVEL_SWEEP_SPEED, times.size(), median, p95, max_ms, hitches])
	_expect(uncovered_frames == 0, "%d travel frames without terrain or streaming collision" % uncovered_frames)
