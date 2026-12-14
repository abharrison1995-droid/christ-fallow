extends SceneTree
## Job 30: the first Crown Ridges route. Waking Hollow exit -> camp 0 -> wildlife stop -> east raider lane.
## Run with -- --out-dir=<absolute directory> for the beat captures in both views.

const Harness = preload("res://scripts/tools/verify_harness.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const SEEDS := [3012, 147, 793, 2041]
const EYE := 1.65
## Each beat must see the next one over the terrain, within this range.
const SIGHT_RANGE := 60.0

var _issues: Array[String] = []
var _checks := 0
var _state: Node
var _out := ""
## Loaded once the autoloads exist: settlement_props.gd reads GameState.
var _route_dressing: Array = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out = arg.trim_prefix("--out-dir=")
	if not _check(Harness.isolated_user_data() and (_out.is_empty() or (_out.is_absolute_path()
			and DirAccess.make_dir_recursive_absolute(_out) == OK)), "Isolated saves and a writable --out-dir"):
		quit(1)
		return
	_state = root.get_node("GameState")
	_route_dressing = load("res://scripts/systems/settlement_props.gd").ROUTE_DRESSING
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for campaign_seed: int in SEEDS:
		await _verify_seed(campaign_seed)
	if not _out.is_empty():
		await _capture_beats()
	if _issues.is_empty():
		print("FIRST ROUTE VERIFICATION PASSED (%d checks)" % _checks)
	quit(0 if _issues.is_empty() else 1)


func _verify_seed(campaign_seed: int) -> void:
	if not _check(_state.start_new_campaign("Ena", "Route", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID, true,
			campaign_seed), "Start Crown Ridges with seed %d" % campaign_seed):
		return
	for i in range(4):
		await process_frame
	var layout: RefCounted = _state.valley_layout
	var beats := [Layout.ROUTE_EXIT, Layout.ROUTE_CAMP, Layout.ROUTE_WILDLIFE_VIEW, Layout.ROUTE_RAIDER_LANE]
	for i in range(beats.size() - 1):
		var a: Vector3 = layout.at(beats[i])
		var b: Vector3 = layout.at(beats[i + 1])
		_check(a.distance_to(b) <= SIGHT_RANGE and _clear_sight(a, b),
			"Seed %d: beat %d sees beat %d over the terrain (%.1f m)" % [campaign_seed, i + 1, i + 2, a.distance_to(b)])
		_check(_state.get_overhaul_navigation().can_traverse(a, b) or not _state.get_overhaul_navigation().find_path(a, b).is_empty(),
			"Seed %d: beat %d walks to beat %d" % [campaign_seed, i + 1, i + 2])
	_verify_dressing(campaign_seed, beats)
	# Beat 3: the camp boar herd grazes in the meadow, in view of the wildlife stop.
	var meadow: Vector3 = layout.at(Layout.ROUTE_MEADOW)
	var view: Vector3 = layout.at(Layout.ROUTE_WILDLIFE_VIEW)
	var boars := 0
	var seen := 0
	for animal in _state.wildlife_container.get_children():
		if animal.animal_type != "BOAR" or animal.global_position.distance_to(meadow) > Layout.ROUTE_MEADOW_REACH + 13.0:
			continue
		boars += 1
		if animal.global_position.distance_to(view) <= 30.0 and _clear_sight(view, animal.global_position):
			seen += 1
	_check(boars == 3 and seen >= 2, "Seed %d: the meadow herd has 3 boars, %d in view of the wildlife stop" % [campaign_seed, seen])
	# Beat 4: the first raid on camp 0 comes up the east lane; later raids and other camps keep the seeded sweep.
	var camp: Vector3 = layout.at(Layout.ROUTE_CAMP)
	_state.factions[0]["camp_position"] = camp
	_state.bandit_grace_remaining = 0.0
	var raids: RefCounted = _state.nomadic_raids
	raids.reset()
	var launched: bool = raids.launch(_state)
	var bearing: Vector3 = layout.route_raid_bearing(camp)
	var raiders: Array = raids.members.map(func(id: int) -> Node: return Harness.find_unit(_state, id))
	if _check(launched and not raiders.is_empty() and raiders.all(func(unit: Node) -> bool: return unit != null),
			"Seed %d: the first nomadic raid launches" % campaign_seed):
		var lead: Node3D = raiders[0]
		var heading := (lead.global_position - camp) * Vector3(1, 0, 1)
		var lane: Vector3 = layout.at(Layout.ROUTE_RAIDER_LANE)
		_check(rad_to_deg(heading.angle_to(bearing)) <= 37.0 and heading.length() >= 60.0,
			"Seed %d: the first raid spawns %.0f m out on the east lane (%.0f degrees off)" % [campaign_seed,
				heading.length(), rad_to_deg(heading.angle_to(bearing))])
		var target: Vector3 = lead.get("raid_target_pos")
		_check(target.distance_to(camp) <= 10.0 and _clear_sight(lane, camp),
			"Seed %d: raiders close on the hearth in view from the lane" % campaign_seed)
		for unit: Node in raiders:
			unit.queue_free()
		raids.members.clear()
	_check(layout.route_raid_bearing(camp + Vector3(80, 0, 0)) == Vector3.ZERO, "Camps founded away from camp 0 keep the seeded approach")
	raids.reset()
	await process_frame


## Job 33: low cover along the legs, clear of every walking line and sightline, and under knee height.
func _verify_dressing(campaign_seed: int, beats: Array) -> void:
	var camp_root: Node3D = _state.world_node.get("_first_camp")
	var dressing: Array = camp_root.get_children().filter(func(n: Node) -> bool: return n.has_meta("route_dressing")) \
		if is_instance_valid(camp_root) else []
	_check(dressing.size() == _route_dressing.size(), "Seed %d: all %d route dressing props mount" % [
		campaign_seed, _route_dressing.size()])
	var layout: RefCounted = _state.valley_layout
	var lines := [[beats[0], beats[1]], [beats[1], beats[2]], [beats[2], beats[3]], [beats[2], Layout.ROUTE_MEADOW],
		[beats[3], beats[1]], [Vector2(105.83, -79.82), beats[0]]]
	var shown := 0
	for prop: Node3D in dressing:
		var at := Vector2(prop.global_position.x, prop.global_position.z)
		var radius: float = prop.get_meta("dressing_radius")
		var gap := INF
		for line: Array in lines:
			gap = minf(gap, at.distance_to(Geometry2D.get_closest_point_to_segment(at, line[0], line[1])) - radius)
		var top := 0.0
		for mesh: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
			var box: AABB = mesh.global_transform * mesh.get_aabb()
			top = maxf(top, box.end.y - prop.global_position.y)
		_check(gap >= 2.4 and top <= 1.0 and at.distance_to(Layout.ROUTE_CAMP) >= 8.0,
			"Seed %d: %s keeps %.1f m from the route and stands %.2f m" % [campaign_seed, prop.name, gap, top])
		shown += 1 if prop.visible else 0
	_check(shown >= dressing.size() - 2, "Seed %d: %d of %d route props show beside the seeded pickups" % [
		campaign_seed, shown, dressing.size()])
	var near := 0
	for prop: Node3D in dressing:
		var at := Vector2(prop.global_position.x, prop.global_position.z)
		near += 1 if Geometry2D.get_closest_point_to_segment(at, beats[2], beats[3]).distance_to(at) <= 8.0 else 0
	_check(near >= 4, "Seed %d: the long third leg has %d props framing it" % [campaign_seed, near])


## Eye-height sight line clear of the heightfield every metre.
func _clear_sight(a: Vector3, b: Vector3) -> bool:
	var from := a + Vector3.UP * EYE
	var to := b + Vector3.UP * 1.0
	var steps := maxi(2, ceili(from.distance_to(to)))
	for i in range(1, steps):
		var p := from.lerp(to, float(i) / steps)
		if _state.ground_for_overhaul(p).y > p.y:
			return false
	return true


func _capture_beats() -> void:
	if not _state.start_new_campaign("Ena", "Route", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID, true, SEEDS[0]):
		return
	for i in range(30):
		await process_frame
	for layer in root.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	var leader: CharacterBody3D = _state.get_faction_leader(0)
	var layout: RefCounted = _state.valley_layout
	var beats := [Layout.ROUTE_EXIT, Layout.ROUTE_CAMP, Layout.ROUTE_WILDLIFE_VIEW, Layout.ROUTE_RAIDER_LANE, Layout.ROUTE_CAMP]
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 70.0
	for i in range(beats.size() - 1):
		var here: Vector3 = layout.at(beats[i])
		var next: Vector3 = layout.at(beats[i + 1]) if i != 2 else layout.at(Layout.ROUTE_MEADOW)
		Harness.place_unit(_state, leader, here)
		leader.look_at(Vector3(next.x, leader.global_position.y, next.z))
		for view in ["first", "chase"]:
			var forward := (next - here) * Vector3(1, 0, 1)
			forward = forward.normalized()
			if view == "first":
				cam.global_position = here + Vector3.UP * EYE + forward * 0.3
			else:
				cam.global_position = here - forward * 4.2 + Vector3.UP * 2.6
			cam.look_at(next + Vector3.UP * 1.2)
			cam.make_current()
			for f in range(6):
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(_out.path_join("beat%d-%s.png" % [i + 1, view]))
	cam.queue_free()


func _check(condition: bool, message: String) -> bool:
	_checks += 1
	if not condition:
		_issues.append(message)
		push_error("FAIL " + message)
	else:
		print("PASS " + message)
	return condition
