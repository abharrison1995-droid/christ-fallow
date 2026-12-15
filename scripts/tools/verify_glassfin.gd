extends SceneTree
## Job 33: the Glassfin (A5r) as a territorial Siltfen Marsh creature, with its route encounter.
## Run with -- --glassfin-route. Add --out-dir=<absolute directory> for captures, and --benchmark for the route
## frame-time benchmark (with and without the Glassfin in view).

const Harness = preload("res://scripts/tools/verify_harness.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const SEEDS := [3012, 147, 793]
const MODEL := "res://assets/models/wildlife/glassfin.glb"
const TRIANGLE_BUDGET := 3000
const CLIPS := ["Death", "Hit", "Idle", "Run", "Stomp", "TailSweep", "Threat", "Walk"]
const BENCH_FRAMES := 600
## One physics step of slack on each side of an authored window.
const STEP := 1.0 / 60.0

var _issues: Array[String] = []
var _checks := 0
var _state: Node
var _out := ""
var _benchmark := false
## Loaded once the autoloads exist: glassfin_strikes.gd reads GameState.
var Glassfin: GDScript


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out = arg.trim_prefix("--out-dir=")
		elif arg == "--benchmark":
			_benchmark = true
	if not _check(Harness.isolated_user_data() and OS.get_cmdline_user_args().has("--glassfin-route")
			and (_out.is_empty() or (_out.is_absolute_path() and DirAccess.make_dir_recursive_absolute(_out) == OK)),
			"Isolated saves, the route argument and a writable --out-dir"):
		quit(1)
		return
	_state = root.get_node("GameState")
	Glassfin = load("res://scripts/entities/glassfin_strikes.gd")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	_verify_model()
	var first_lair := Vector3.INF
	for campaign_seed: int in SEEDS:
		var lair: Vector3 = await _verify_placement(campaign_seed)
		if campaign_seed == SEEDS[0]:
			first_lair = lair
	var again: Vector3 = await _verify_placement(SEEDS[0])
	_check(first_lair != Vector3.INF and again.distance_to(first_lair) < 0.01,
		"Seed %d places the marsh Glassfin at the same lair on a second start" % SEEDS[0])
	await _verify_encounter()
	await _verify_save_round_trip()
	await _verify_death()
	if not _out.is_empty():
		await _capture()
	if _benchmark:
		await _run_benchmark()
	if _issues.is_empty():
		print("GLASSFIN VERIFICATION PASSED (%d checks)" % _checks)
	quit(0 if _issues.is_empty() else 1)


func _verify_model() -> void:
	var packed := load(MODEL) as PackedScene
	if not _check(packed != null, "The Glassfin GLB imports"):
		return
	var model := packed.instantiate() as Node3D
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var clips: Array = Array(player.get_animation_list()) if player != null else []
	clips.sort()
	_check(clips.map(func(c: StringName) -> String: return str(c)) == CLIPS, "Glassfin carries its eight named clips: %s" % [clips])
	for loop: StringName in [&"Idle", &"Walk", &"Run"]:
		_check(player != null and player.has_animation(loop) and player.get_animation(loop).loop_mode == Animation.LOOP_LINEAR,
			"%s imports as a loop" % loop)
	var triangles := 0
	var bounds := AABB()
	var first := true
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.name.begins_with("HitZone_") or mesh.mesh == null:
			continue
		for surface in range(mesh.mesh.get_surface_count()):
			var arrays := mesh.mesh.surface_get_arrays(surface)
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			triangles += (indices.size() if not indices.is_empty() else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		var box: AABB = mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	_check(triangles > 0 and triangles <= TRIANGLE_BUDGET, "Glassfin has %d triangles, within the %d budget" % [triangles, TRIANGLE_BUDGET])
	_check(absf(bounds.size.z - 6.53) < 0.25 and absf(bounds.size.y - 3.48) < 0.25,
		"Glassfin keeps its A5r size: %.2f m long, %.2f m tall" % [bounds.size.z, bounds.size.y])
	_check(model.find_children("HitZone_*", "MeshInstance3D", true, false).size() == 6, "The model carries six HitZone markers")
	model.free()


## Starts a campaign and checks both Glassfins. Returns the marsh lair.
func _verify_placement(campaign_seed: int) -> Vector3:
	if not _check(_state.start_new_campaign("Ena", "Marsh", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID, true,
			campaign_seed), "Start Crown Ridges with seed %d" % campaign_seed):
		return Vector3.INF
	for i in range(4):
		await process_frame
	var layout: RefCounted = _state.valley_layout
	var meadow: Vector3 = layout.at(Layout.ROUTE_MEADOW)
	var snapper: Vector3 = layout.at(Placement.APEXES[Glassfin.REGION][1])
	var marsh: Array = []
	var route: Array = []
	for animal: Node3D in _glassfins():
		var at := Vector2(animal.global_position.x, animal.global_position.z)
		if Vector2(meadow.x, meadow.z).distance_to(at) <= 16.5:
			route.append(animal)
		elif str(layout.source.region_at(at)) == Glassfin.REGION:
			marsh.append(animal)
	_check(marsh.size() == 1 and route.size() == 1 and _glassfins().size() == 2,
		"Seed %d: one Glassfin holds the marsh and one waits by the route meadow" % campaign_seed)
	if marsh.is_empty():
		return Vector3.INF
	var lair: Vector3 = marsh[0].global_position
	_check(Vector2(lair.x - snapper.x, lair.z - snapper.z).length() >= 120.0,
		"Seed %d: the Glassfin lair keeps %.0f m from the Bog Snapper" % [campaign_seed, Vector2(lair.x - snapper.x, lair.z - snapper.z).length()])
	var g: Node3D = marsh[0]
	_check(g.animal_name == "Glassfin" and g.is_aggro and not g.flees_when_hit and g.is_boss and g.regional_species.is_empty()
		and g._territory_radius == 30.0, "Seed %d: the Glassfin is its own territorial species" % campaign_seed)
	return lair


func _verify_encounter() -> void:
	await _verify_placement(SEEDS[0])
	var g: Node3D = _route_glassfin()
	var leader: CharacterBody3D = _state.get_faction_leader(0)
	if not _check(g != null and leader != null, "The route Glassfin and the Chieftain are live"):
		return
	_calm(g)
	leader.max_hp = 100000.0
	leader.hp = leader.max_hp
	# Solid trunk and bone-following hurt volumes.
	_check(g._collider.shape is BoxShape3D and (g._collider.shape as BoxShape3D).size == Glassfin.BODY_SIZE,
		"The Glassfin's solid trunk is the audit's body box")
	var space := g.get_world_3d().direct_space_state
	var side := g.global_basis.x * 4.0
	var trunk := g.global_position + Vector3.UP * 0.8
	var body_ray := space.intersect_ray(PhysicsRayQueryParameters3D.create(trunk + side, trunk - side))
	_check(body_ray.get("collider") == g, "A ray across the trunk meets the Glassfin's body")
	await physics_frame
	var skeleton := g._visual_root.find_child("Skeleton3D", true, false) as Skeleton3D
	_check(g._hit_zones._markers.size() == 10, "Glassfin binds %d hurt markers (six from the model, neck and three tail)" % g._hit_zones._markers.size())
	for probe: Array in [["Head", 0, "HitZone_Head"], ["Neck", 1, "HitZone_Body_Neck"], ["Tail0", 1, "HitZone_Body"],
			["Tail2", 1, "HitZone_Body_MidTail"], ["Tail4", 1, "HitZone_Body_TailEnd"], ["LowerFore.L", 2, "HitZone_Legs"]]:
		var bone: int = Glassfin._bone(skeleton, probe[0])
		var at: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
		# Aim at the marker's centre: each box sits a little off its bone.
		for marker: MeshInstance3D in g._hit_zones._markers:
			if str(marker.name).begins_with(probe[2]):
				at = marker.to_global(marker.get_aabb().get_center())
				break
		var hit: Dictionary = g.projectile_contact(at + side, at - side)
		var marker_name := str((hit.get("marker") as Node).name) if hit.get("marker") != null else ""
		_check(not hit.is_empty() and int(hit["zone"]) == int(probe[1]) and marker_name.begins_with(probe[2]),
			"A strike across the %s meets %s (zone %s)" % [probe[0], marker_name, hit.get("zone")])
	# Territory: targets and roaming stay within 30 m of home.
	_check(g._in_home_range(g.home_pos + Vector3(20.0, 0.0, 0.0)) and not g._in_home_range(g.home_pos + Vector3(31.0, 0.0, 0.0)),
		"The Glassfin's territory ends 30 m from home")
	# Stomp: the planted forefeet reach a target pressed against the forequarters.
	var forward := -g.global_basis.z
	var hit_at: float = await _strike(g, leader, g.global_position + forward * 1.5, Glassfin.STOMP)
	var stomp: Vector2 = Glassfin.STRIKES[Glassfin.STOMP]["window"]
	_check(hit_at >= stomp.x - STEP and hit_at <= stomp.y + STEP,
		"Stomp lands inside its window, at %.3f s (window %.3f to %.3f)" % [hit_at, stomp.x, stomp.y])
	# A target out of the forefeet's reach is never struck, whatever the clip.
	_calm(g)
	var miss_at: float = await _strike(g, leader, g.global_position - g.global_basis.z * 3.0, Glassfin.STOMP)
	_check(miss_at < 0.0, "A Stomp leaves a target 3 m ahead untouched")
	# TailSweep: the actor turns to put a target behind it mid-arc, and the tail fan lands inside its window.
	_calm(g)
	var behind := g.global_position + g.global_basis.z * 3.2 - g.global_basis.x * 0.6
	hit_at = await _strike(g, leader, behind, Glassfin.TAIL_SWEEP)
	var sweep: Vector2 = Glassfin.STRIKES[Glassfin.TAIL_SWEEP]["window"]
	_check(hit_at >= sweep.x - STEP and hit_at <= sweep.y + STEP,
		"TailSweep lands inside its window, at %.3f s (window %.3f to %.3f)" % [hit_at, sweep.x, sweep.y])
	# The fan follows the tail bone once the pose is evaluated.
	_calm(g)
	Harness.place_unit(_state, leader, g.global_position + g.global_basis.z * 3.2)
	g._perform_attack(leader)
	var start_box := Vector3.INF
	var end_box := Vector3.INF
	var synced := true
	for step in range(240):
		if g.glassfin_strike == &"":
			break
		await physics_frame
		var boxes: Array = Glassfin.contact_boxes(g, Glassfin.TAIL_SWEEP)
		if boxes.is_empty():
			continue
		var bone: int = Glassfin._bone(skeleton, "Tail5")
		var expected := (skeleton.global_transform * skeleton.get_bone_global_pose(bone)).translated_local(
			Glassfin.STRIKES[Glassfin.TAIL_SWEEP]["boxes"][0][1]).origin
		synced = synced and (boxes[0][0] as Transform3D).origin.distance_to(expected) < 0.01
		if g.glassfin_strike_time >= sweep.x and start_box == Vector3.INF:
			start_box = (boxes[0][0] as Transform3D).origin
		if g.glassfin_strike_time <= sweep.y:
			end_box = (boxes[0][0] as Transform3D).origin
	_check(synced and start_box != Vector3.INF and start_box.distance_to(end_box) > 1.5,
		"The TailSweep fan follows Tail5 through its window (%.2f m of travel)" % (start_box.distance_to(end_box) if start_box != Vector3.INF else 0.0))
	# Left alone, the Glassfin picks a named strike for a Chieftain in its territory and only those two clips.
	_calm(g)
	Harness.place_unit(_state, leader, g.global_position + g.global_basis.z * 3.0)
	g.is_aggro = true
	g._attack_cd = 0.0
	var used := {}
	for i in range(360):
		await physics_frame
		if g.glassfin_strike != &"":
			used[g.glassfin_strike] = true
	_check(not used.is_empty() and used.keys().all(func(c: StringName) -> bool: return c in [Glassfin.TAIL_SWEEP, Glassfin.STOMP]),
		"The Glassfin AI strikes the Chieftain with %s only" % [used.keys()])
	_calm(g)
	Harness.place_unit(_state, leader, g.home_pos + Vector3(45.0, 0.0, 0.0))
	g.is_aggro = true
	for i in range(60):
		await physics_frame
	_check(g._target_unit == null, "The Glassfin ignores a Chieftain outside its territory")
	_calm(g)


## Places the Chieftain and starts the strike. Returns the strike clock at the first damage, or -1.
func _strike(g: Node3D, leader: CharacterBody3D, at: Vector3, expected: StringName) -> float:
	Harness.place_unit(_state, leader, at)
	leader.hp = leader.max_hp
	g._perform_attack(leader)
	_check(g.glassfin_strike == expected and g._bite_player.current_animation == expected,
		"A Chieftain %.1f m away draws %s (playing %s)" % [g.global_position.distance_to(at), expected, g._bite_player.current_animation])
	var hit_at := -1.0
	for step in range(240):
		if g.glassfin_strike == &"":
			break
		await physics_frame
		if hit_at < 0.0 and leader.hp < leader.max_hp:
			hit_at = g.glassfin_strike_time
	return hit_at


func _verify_save_round_trip() -> void:
	var before: Dictionary = {}
	for g: Node3D in _glassfins():
		before[g.global_position.snapped(Vector3.ONE * 0.5)] = g.max_hp
	var path := "user://qa_glassfin.json"
	_check(_state.save_game(path), "Save with both Glassfins")
	_check(_state.load_game(path), "Load the Glassfin save")
	for i in range(4):
		await process_frame
	var after := _glassfins()
	var kept := after.size() == before.size()
	for g: Node3D in after:
		kept = kept and g.get("_hit_zones")._markers.size() == 10 and g._collider.shape is BoxShape3D \
			and before.keys().any(func(at: Vector3) -> bool: return at.distance_to(g.global_position) < 1.0)
	_check(kept, "Load restores %d Glassfins at their lairs with the trunk and ten hurt markers" % after.size())


func _verify_death() -> void:
	var g: Node3D = _route_glassfin()
	var leader: CharacterBody3D = _state.get_faction_leader(0)
	if g == null:
		return
	g.take_damage(g.max_hp * 20.0, leader, 0)
	for i in range(90):
		await physics_frame
	_check(g.is_dead and g._bite_player.assigned_animation == &"Death" and g._bite_player.current_animation_position > 1.0,
		"A slain Glassfin plays its authored Death clip")


func _capture() -> void:
	await _verify_placement(SEEDS[0])
	for layer in root.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	var g: Node3D = _route_glassfin()
	var leader: CharacterBody3D = _state.get_faction_leader(0)
	_calm(g)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 60.0
	cam.make_current()
	# The adult Chieftain stands beside the forequarters for scale.
	Harness.place_unit(_state, leader, g.global_position - g.global_basis.z * 1.6 + g.global_basis.x * 2.2)
	leader.look_at(Vector3(g.global_position.x, leader.global_position.y, g.global_position.z))
	var centre := g.global_position + Vector3.UP * 1.3
	cam.global_position = centre + g.global_basis.x * 10.0 + Vector3.UP * 1.6
	cam.look_at(centre)
	await _shot("glassfin-side-idle.png")
	# The route view: the wildlife stop looking over the meadow, with and without the Glassfin.
	var view: Vector3 = _state.valley_layout.at(Layout.ROUTE_WILDLIFE_VIEW)
	var meadow: Vector3 = _state.valley_layout.at(Layout.ROUTE_MEADOW)
	var flat := ((meadow - view) * Vector3(1, 0, 1)).normalized()
	Harness.place_unit(_state, leader, view + flat * 2.0)
	leader.look_at(Vector3(meadow.x, leader.global_position.y, meadow.z))
	cam.global_position = view - flat * 4.2 + Vector3.UP * 2.6
	cam.look_at(meadow + Vector3.UP * 1.2)
	await _shot("route-with-glassfin.png")
	g.visible = false
	await _shot("route-before.png")
	g.visible = true
	# Each strike at its active window, beside the Chieftain.
	for clip: StringName in [Glassfin.TAIL_SWEEP, Glassfin.STOMP]:
		_calm(g)
		var at: Vector3 = g.global_position + (g.global_basis.z * 3.2 if clip == Glassfin.TAIL_SWEEP else -g.global_basis.z * 1.5)
		Harness.place_unit(_state, leader, at)
		leader.max_hp = 100000.0
		leader.hp = leader.max_hp
		g._perform_attack(leader)
		var window: Vector2 = Glassfin.STRIKES[clip]["window"]
		for step in range(120):
			if g.glassfin_strike_time >= (window.x + window.y) * 0.5:
				break
			await physics_frame
		# Campaign pause holds the pose: wildlife skip their physics step while it is on.
		_state.is_paused = true
		var mid := g.global_position + Vector3.UP * 1.3
		cam.global_position = mid + g.global_basis.x * 9.0 + Vector3.UP * 3.0 + g.global_basis.z * 1.5
		cam.look_at(mid + g.global_basis.z * 0.8)
		await _shot("glassfin-%s.png" % str(clip).to_lower())
		_state.is_paused = false
		for step in range(240):
			if g.glassfin_strike == &"":
				break
			await physics_frame
	cam.queue_free()
	for layer in root.find_children("*", "CanvasLayer", true, false):
		layer.visible = true


func _shot(file: String) -> void:
	for f in range(6):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(file))


## Rendered frames at the route's wildlife stop: the Glassfin idle in view, engaging the Chieftain, and absent.
func _run_benchmark() -> void:
	await _verify_placement(SEEDS[0])
	for i in range(60):
		await process_frame
	var viewport := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	var g: Node3D = _route_glassfin()
	var leader: CharacterBody3D = _state.get_faction_leader(0)
	leader.max_hp = 1000000.0
	leader.hp = leader.max_hp
	var view: Vector3 = _state.valley_layout.at(Layout.ROUTE_WILDLIFE_VIEW)
	var meadow: Vector3 = _state.valley_layout.at(Layout.ROUTE_MEADOW)
	for phase in ["glassfin-idle", "glassfin-engaged", "no-glassfin"]:
		match phase:
			"glassfin-idle":
				_calm(g)
				Harness.place_unit(_state, leader, view)
			"glassfin-engaged":
				Harness.place_unit(_state, leader, g.global_position + g.global_basis.z * 3.0)
				g.is_aggro = true
				g._attack_cd = 0.0
			"no-glassfin":
				for each: Node3D in _glassfins():
					each.queue_free()
				Harness.place_unit(_state, leader, view)
		leader.look_at(Vector3(meadow.x, leader.global_position.y, meadow.z))
		for i in range(30):
			await process_frame
		var wall: Array[float] = []
		var process: Array[float] = []
		var gpu: Array[float] = []
		var draws: Array[float] = []
		var strikes := 0
		var last := Time.get_ticks_usec()
		for i in range(BENCH_FRAMES):
			await process_frame
			var now := Time.get_ticks_usec()
			wall.append((now - last) / 1000.0)
			last = now
			process.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
			draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			if is_instance_valid(g) and g.glassfin_strike != &"" and g.glassfin_strike_time < 0.02:
				strikes += 1
		print("GLASSFIN ROUTE BENCHMARK %s frames=%d strikes=%d wall %s | process %s | gpu %s | draws %s" % [
			phase, BENCH_FRAMES, strikes, _stats(wall), _stats(process), _stats(gpu), _stats(draws)])
	print("GLASSFIN ROUTE BENCHMARK COMPLETE")


func _stats(values: Array[float]) -> String:
	var sorted := values.duplicate()
	sorted.sort()
	return "median %.2f p95 %.2f max %.2f" % [sorted[sorted.size() / 2], sorted[int(sorted.size() * 0.95)], sorted[-1]]


## Holds the Glassfin still and out of the fight between scripted checks.
func _calm(g: Node3D) -> void:
	g.is_aggro = false
	g._set_aggro_target(null)
	g._attack_cd = 999.0
	g.glassfin_strike = &""
	g._bite_remaining = 0.0
	g._roam_target = g.global_position
	g._roam_wait = 999.0
	g.velocity = Vector3.ZERO


func _glassfins() -> Array:
	return _state.wildlife_container.get_children().filter(func(n: Node) -> bool:
		return is_instance_valid(n) and not n.is_queued_for_deletion() and n.get("animal_type") == Glassfin.TYPE and not n.is_dead)


func _route_glassfin() -> Node3D:
	var meadow: Vector3 = _state.valley_layout.at(Layout.ROUTE_MEADOW)
	for g: Node3D in _glassfins():
		if Vector2(g.global_position.x - meadow.x, g.global_position.z - meadow.z).length() <= 40.0:
			return g
	return null


func _check(condition: bool, message: String) -> bool:
	_checks += 1
	if not condition:
		_issues.append(message)
		push_error("FAIL " + message)
	else:
		print("PASS " + message)
	return condition
