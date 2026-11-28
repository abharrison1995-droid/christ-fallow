extends "res://scripts/tools/build_gv_review.gd"
## Sample the live Crown Ridges water, shingle dressing, and road crossing in Forward+.

const Walkability = preload("res://scripts/core/overhaul_walkability.gd")
const Navigation = preload("res://scripts/core/overhaul_navigation.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const FordBed = preload("res://scripts/core/ford_bed.gd")
const WaterShader = preload("res://scripts/shaders/overhaul_shallow_water.gdshader")
const LANES := [-4.0, 0.0, 4.0]


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out = arg.trim_prefix("--out-dir=").replace("\\", "/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/") \
			or not _out.is_absolute_path() or not DirAccess.dir_exists_absolute(_out) \
			or RenderingServer.get_rendering_device() == null:
		push_error("Use Forward+ with isolated app data and a pre-created capture directory.")
		quit(1)
		return
	_game = root.get_node("GameState")
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await process_frame
	seed(17394)
	if not _check(_game.start_new_campaign("Edda", "Roadkeepers", Data.Lineage.CRAG_BORN,
			Layout.DEFAULT_ID, true, CAMPAIGN_SEED), "Mount the Crown Ridges campaign"):
		quit(1)
		return
	_world = _game.world_node
	_pc = _game.player_controller
	_hud = _game.hud_controller
	_leader = _game.get_faction_leader(0)
	_layout = _game.valley_layout
	_road = _layout.source.item_by_id(_layout.source.routes, "home_forest_main")["line"]
	_game.colony_simulation.auto_hysteresis = false
	var geography := _world.get_node("Terrain") as Node3D
	var river := geography.get_node_or_null("fallow_river") as MeshInstance3D
	var lake := geography.get_node_or_null("lake") as MeshInstance3D
	var shallow_shader := river.material_override as ShaderMaterial if river != null else null
	if _check(shallow_shader != null and shallow_shader.shader == WaterShader
			and lake != null and lake.material_override == shallow_shader
			and is_equal_approx(float(shallow_shader.get_shader_parameter("wading_limit")), Walkability.MAX_WADE_DEPTH),
			"River and lake render depth using the same threshold as wading"):
		_check_fords(geography)
		await _capture_crossings(geography, river, shallow_shader)
	if _failures == 0 and not OS.get_cmdline_user_args().has("--views-only"):
		_hud.show()
		_pc.camera.make_current()
		_place(_leader, _layout.at(_road[0]))
		await _settle_terrain()
		await _walk_main_road()
		await _ride_antler_ford()
	print("O10 CROSSINGS %s | %d checks | %d failures" % ["PASS" if _failures == 0 else "FAIL", _proof.size(), _failures])
	_game.end_campaign()
	root.remove_child(_main)
	_main.queue_free()
	await process_frame
	quit(0 if _failures == 0 else 1)


func _check_fords(geography: Node3D) -> void:
	var dressing: Node = _world._regional_dressing
	var shingle := dressing.get_node_or_null("FordShingle") as Node3D
	var terrain_material: ShaderMaterial = _world._terrain._material
	var texture := terrain_material.get_shader_parameter("ford_gravel") as Texture2D
	_check(shingle != null and shingle.find_children("*", "CollisionObject3D", true, false).is_empty()
		and shingle.get_child_count() == 7 and texture != null,
		"Terrain uses gravel paint and visual-only shingle at all seven fords")
	var nav := _game.valley_nav as Navigation
	if not _check(nav != null and nav.is_ready(), "The live portal navigator is ready") or texture == null or shingle == null:
		return
	var gravel_image := texture.get_image()
	var gravel_origin: Vector2 = terrain_material.get_shader_parameter("gravel_origin")
	var gravel_extent: Vector2 = terrain_material.get_shader_parameter("gravel_extent")
	# End on dry ground inside the approach landmarks that sit 8 m beyond the bank.
	var span := _layout.river_width * 0.5 + 4.0
	for bed in FordBed.beds(_layout):
		var open_lanes := 0
		for offset in LANES:
			if nav.can_traverse(bed.frame * Vector3(-span, 0.0, offset), bed.frame * Vector3(span, 0.0, offset)):
				open_lanes += 1
		var is_shallow := (nav.contact_flags(bed.frame.origin) & Walkability.SHALLOWS) != 0
		_check(open_lanes == LANES.size() and is_shallow, "%s has %d/%d open wading lanes" % [bed.id, open_lanes, LANES.size()])
		var continuous := true
		for i in range(-28, 29):
			var point := bed.frame * Vector3(i, 0.0, bed.center(i))
			var uv := (Vector2(point.x, point.z) - gravel_origin) / gravel_extent
			var pixel := Vector2i(uv * Vector2(gravel_image.get_size()))
			continuous = continuous and gravel_image.get_pixelv(pixel).r > 0.72
		_check(continuous, "%s has continuous gravel across the bed" % bed.id)
		_check_shingle(shingle.get_node_or_null(bed.id), bed, nav)
	var deep := _deep_sample()
	_check(deep != Vector3.INF and nav.is_cell_blocked(nav.world_to_cell(deep)), "River outside a ford still blocks travel")
	_check(geography.get_node_or_null("lake") is MeshInstance3D, "Lake Reedwater still covers its authored shoreline")


func _check_shingle(ford: Node, bed: FordBed.Bed, nav: Navigation) -> void:
	if not _check(ford != null and ford.get_child_count() == 3, "%s has three pebble shapes" % bed.id):
		return
	var pieces := 0
	var grounded := true
	var wet_intervals := {}
	for batch: MultiMeshInstance3D in ford.get_children():
		for i in batch.multimesh.instance_count:
			var local := batch.multimesh.get_instance_transform(i).origin
			var point := batch.to_global(local)
			var flags := nav.contact_flags(point)
			grounded = grounded and absf(nav.ground(point).y - point.y) < 0.06 and (flags & Walkability.DEEP_WATER) == 0
			if (flags & Walkability.SHALLOWS) != 0:
				wet_intervals[floori(local.x / 4.0)] = true
			pieces += 1
	_check(grounded and pieces >= 200 and wet_intervals.size() >= 13,
		"%s has %d embedded stones across %d shallow intervals" % [bed.id, pieces, wet_intervals.size()])


func _deep_sample() -> Vector3:
	var first: Dictionary = _layout.river_crossings()[0]
	var from_center := float(first["distance"]) - _layout.river_length * 0.5
	for advance in [95.0, -110.0, 140.0, -170.0, 210.0, -220.0]:
		var probe := _layout.river_point(from_center + advance)
		if (_game.valley_nav.contact_flags(probe) & Walkability.DEEP_WATER) != 0:
			return probe
	return Vector3.INF


func _capture_crossings(geography: Node3D, river: MeshInstance3D, shader: ShaderMaterial) -> void:
	_hud.hide()
	_leader.hide()
	_world.freeze_daylight = true
	_photo_camera = Camera3D.new()
	_photo_camera.far = _layout.camera_far
	_photo_camera.fov = 64.0
	_main.add_child(_photo_camera)
	_photo_camera.make_current()
	var shingle := geography.get_node_or_null("RegionalDressing/FordShingle") as Node3D
	var old_water := StandardMaterial3D.new()
	old_water.albedo_color = Color("527f86")
	old_water.roughness = 0.43
	old_water.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	old_water.cull_mode = BaseMaterial3D.CULL_DISABLED
	for ford in _layout.river_crossings():
		var center: Vector3 = ford["pos"]
		var label: String = ford["id"]
		var frame := _layout.river_frame(center)
		await _aim(frame * Vector3(42.0, 0.0, -12.0), center, 24.0)
		if label == "ford_01":
			river.material_override = old_water
			if shingle != null:
				shingle.hide()
			await _capture("antler-command-before")
			river.material_override = shader
			if shingle != null:
				shingle.show()
			await _frames(2)
		await _capture(label + "-command")
		if label == "ford_01":
			await _aim(frame * Vector3(24.0, 0.0, -1.8), frame * Vector3(-12.0, 0.0, 1.5), 1.7)
			await _capture("antler-eye")
			await _aim(frame * Vector3(30.0, 0.0, -3.8), frame * Vector3(18.0, 0.0, 0.0), 5.2)
			await _capture("antler-bank-detail")
	await _aim(Vector3(1954.0, 0.0, 327.0), Vector3(2470.0, 45.0, 360.0), 12.0)
	await _capture("reedwater-shore")
	var deep := _deep_sample()
	if deep != Vector3.INF:
		var frame := _layout.river_frame(deep)
		await _aim(frame * Vector3(42.0, 0.0, -8.0), deep, 17.0)
		await _capture("deep-river")
	_leader.show()
	_world.freeze_daylight = false


func _aim(raw_eye: Vector3, target: Vector3, eye_height: float) -> void:
	var eye := _layout.at(Vector2(raw_eye.x, raw_eye.z))
	_place(_leader, eye)
	_photo_camera.make_current()
	_photo_camera.global_position = eye + Vector3.UP * eye_height
	_photo_camera.look_at(target + Vector3.UP * 0.4)
	await _settle_terrain()


func _ride_antler_ford() -> void:
	var center: Vector3 = _layout.river_crossings()[0]["pos"]
	var frame := _layout.river_frame(center)
	var start := frame * Vector3(38.0, 0.0, -2.0)
	var finish := frame * Vector3(-38.0, 0.0, -2.0)
	var direction := (finish - start).normalized()
	_game.factions[0]["level"] = 7
	_place(_leader, start)
	await _settle_terrain()
	var deer: CharacterBody3D = _world._spawn_animal("DEER", start + direction * 1.5)
	deer.domesticate(0, deer.global_position)
	deer.training_feeds = Farming.MOUNT_TRAINING
	_pc.cam_yaw = rad_to_deg(atan2(-direction.x, -direction.z))
	_key(KEY_E)
	await _frames(4)
	if not _check(_pc.is_mounted(), "E mounts a trained deer at the Antler Ford approach"):
		return
	var nav := _game.valley_nav as Navigation
	var visited_shallows := false
	var touched_deep_water := false
	var opposite_bank := false
	_hold_key(KEY_W, true)
	for _step in range(12 * Engine.physics_ticks_per_second):
		await physics_frame
		var flags := nav.contact_flags(deer.global_position)
		visited_shallows = visited_shallows or (flags & Walkability.SHALLOWS) != 0
		touched_deep_water = touched_deep_water or (flags & Walkability.DEEP_WATER) != 0
		if (frame.affine_inverse() * deer.global_position).x < -32.0:
			opposite_bank = true
			break
	_hold_key(KEY_W, false)
	_check(opposite_bank and visited_shallows and not touched_deep_water and _pc.is_mounted()
		and _leader.global_position.distance_to(deer.global_position) < 0.12,
		"A mounted chieftain crosses Antler Ford along the shallow bed")
	_key(KEY_E)
	await _frames(4)
	_check(not _pc.is_mounted(), "E dismounts on the opposite bank")
