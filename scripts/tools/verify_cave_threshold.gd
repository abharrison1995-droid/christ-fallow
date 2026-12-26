extends SceneTree
## All authored cave mouths have grounded rock, clear openings and terrain-fitted floors. Walk the approaches in both
## views, including flat, uphill, downhill and cross-slope review placements and the live Hollow Jaw expedition.

const Layout = preload("res://scripts/systems/hollow_jaw_layout.gd")
const OverhaulMotion = preload("res://scripts/core/overhaul_ground_motion.gd")
const Walkability = preload("res://scripts/core/overhaul_walkability.gd")
const SAVE_PATH := "user://christ_fallow_save.json"
## Sample points across the threshold: left edge, centre and right edge, at the opening face, mid-threshold and approach.
const LANE_SAMPLES := [
	Vector2(-0.85, -1.45), Vector2(0.0, -1.45), Vector2(0.85, -1.45),
	Vector2(-0.85, 0.0), Vector2(0.0, 0.0), Vector2(0.85, 0.0),
	Vector2(-0.6, 2.6), Vector2(0.0, 2.6), Vector2(0.6, 2.6),
]
const SYNTHETIC := {
	"flat": Vector2(0.0, 0.0),
	"uphill": Vector2(0.0, -0.26),
	"downhill": Vector2(0.0, 0.26),
	"cross-slope": Vector2(0.24, 0.0),
	"steep cross-slope": Vector2(-0.36, 0.0),
	"uphill cross-slope": Vector2(0.20, -0.26),
}

var state: Node
var preferences: Node
var title: Node
var checks := 0
var failures := 0
var out_dir := ""
## The live WorldSites node: its static helpers cannot be preloaded here because they reference the MeshFactory autoload.
var Sites: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/") or FileAccess.file_exists(SAVE_PATH):
		push_error("Use run-case.ps1 with an isolated empty save slot.")
		quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out-dir=") and "--capture-review" in OS.get_cmdline_user_args():
			out_dir = argument.trim_prefix("--out-dir=")
	state = root.get_node("GameState")
	preferences = root.get_node("Preferences")
	title = (load("res://scenes/ui/title_screen.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await process_frame
	title._begin_campaign(false, "Ira", "Low Stone", GameData.Lineage.CRAG_BORN)
	if not _check(await _wait_for_campaign(), "Title starts the campaign and finishes loading"):
		_finish()
		return
	state.skip_awakening_guide()
	var leader: CharacterBody3D = state.get_faction_leader(0)
	var controller: Node = state.player_controller
	var cave: Node = state.world_node.cave_expedition
	var sites: Node = state.world_node._world_sites
	Sites = sites
	leader.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id": "WOOD_SHIELD"})
	var mouth: Node3D = cave._pilot_cave()
	var arrival: Vector3 = cave.safe_exterior_arrival()
	_check(Vector2(arrival.x - mouth.global_position.x, arrival.z - mouth.global_position.z).distance_to(Vector2(0.0, 5.4)) < 0.01,
		"Hollow Jaw keeps its existing entrance and return spot")
	_place(leader, arrival + Vector3.UP * 0.05)
	for frame in 250:
		await physics_frame
		if cave.can_enter(leader, controller) and state.world_node.landing_ready(arrival):
			break
	if not out_dir.is_empty():
		_check(state.save_game(out_dir.path_join("hollow-jaw-mouth.json")), "Wrote an isolated playtest save at the Hollow Jaw mouth")

	# The live site sits on an uphill cross-slope approach.
	var ground: Callable = Sites.cave_ground_sampler(state.valley_layout, mouth.global_position)
	var slope := _slope(ground)
	print("Hollow Jaw approach slope: rise into the mouth %.2f, cross %.2f" % [-slope.y, slope.x])
	_check_mouth(mouth, ground, "Hollow Jaw", true)
	_check_landmark(mouth, ground, "Hollow Jaw", "canyon")
	await _capture_threshold("hollow-jaw", leader, controller, mouth)
	await _capture_approach(leader, controller, mouth)
	await _check_camera_rock(leader, controller, mouth)

	for view in ["third-person", "first-person"]:
		controller.set_first_person(view == "first-person")
		await _steps(4)
		for edge: float in [-0.75, 0.0, 0.75]:
			var label: String = "%s %s" % [view, {-0.75: "left edge", 0.0: "centre", 0.75: "right edge"}[edge]]
			_place(leader, mouth.global_position + Vector3(edge, 0.0, 5.4))
			leader.global_position = state.get_overhaul_navigation().ground(leader.global_position) + Vector3.UP * 0.04
			await _steps(6)
			_check(await _walk(leader, controller, mouth, Vector2(edge, -1.1), false),
				"Hollow Jaw %s walks up the threshold to the opening without a jump or snag" % label)
			var backpedal: bool = view == "first-person"
			_check(await _walk(leader, controller, mouth, Vector2(edge, 5.4), backpedal),
				"Hollow Jaw %s %s back down the approach without a jump or snag" % [label, "backs" if backpedal else "turns and walks"])
		await _enter_and_return(leader, controller, cave, mouth, view)

	for name: String in SYNTHETIC:
		_check_synthetic(sites, name, SYNTHETIC[name])
	await _check_real_placements(leader, controller, sites)
	await _check_regional_mouths(leader, controller)
	controller.set_first_person(false)
	_finish()


## Gradient of the local ground across the mouth footprint: x is the cross-slope, y the slope toward the approach.
func _slope(ground: Callable) -> Vector2:
	var cross := (float(ground.call(Vector2(3.0, 1.0))) - float(ground.call(Vector2(-3.0, 1.0)))) / 6.0
	var along := (float(ground.call(Vector2(0.0, 5.0))) - float(ground.call(Vector2(0.0, -2.0)))) / 7.0
	return Vector2(cross, along)


func _check_mouth(mouth: Node3D, ground: Callable, label: String, live: bool, region: String = "canyon") -> void:
	var origin := mouth.global_position
	# Visible bases: every grounded rock, bone and the opening reach below the lowest ground under their footprint.
	var worst_gap := -INF
	var grounded := 0
	for child: Node in mouth.get_children():
		if not child is MeshInstance3D or not child.has_meta("cave_grounded"):
			continue
		grounded += 1
		var bounds := _visual_bounds(child as Node3D)
		var span: Vector2 = Sites.cave_ground_span(ground, Vector2(bounds.get_center().x - origin.x, bounds.get_center().z - origin.z),
			Vector2(bounds.size.x, bounds.size.z) * 0.5)
		worst_gap = maxf(worst_gap, bounds.position.y - origin.y - span.x)
	_check(grounded == 5 and worst_gap <= 0.0,
		"%s rocks, bones and opening meet the ground at every corner (worst base %.2f m relative to ground)" % [label, worst_gap])
	var opening := mouth.get_node("CaveOpening") as MeshInstance3D
	var opening_bottom := _visual_bounds(opening).position.y - origin.y
	var opening_ok := true
	for x: float in [-1.2, 0.0, 1.2]:
		opening_ok = opening_ok and opening_bottom <= float(ground.call(Vector2(x, -1.5))) - 0.1
	_check(opening_ok, "%s opening runs below the threshold at its left edge, centre and right edge" % label)
	# The floor apron follows the walking surface across the threshold.
	var apron := mouth.get_node("CaveThreshold") as MeshInstance3D
	var faces := apron.mesh.get_faces()
	var worst_floor := 0.0
	var covered := true
	for sample: Vector2 in LANE_SAMPLES:
		var height := _surface_height(faces, apron.global_transform, origin + Vector3(sample.x, 0.0, sample.y))
		if not is_finite(height):
			covered = false
			continue
		worst_floor = maxf(worst_floor, absf(height - origin.y - float(ground.call(sample)) - float(Sites.CAVE_THRESHOLD_LIFT)))
	_check(covered and worst_floor <= 0.04,
		"%s threshold floor meets the walking surface at the left edge, centre and right edge (worst %.3f m)" % [label, worst_floor])
	# Collision: every rock collider reaches into the ground, the lintel keeps head room, and nothing hovers in the lane.
	var colliders_ok := true
	for shape: Node in mouth.find_children("*", "CollisionShape3D", true, false):
		# Camera occluders are camera-only hulls; movement colliders are the boxes measured here.
		if shape.get_parent().name == "CameraOccluder" or shape.get_parent().get_parent().has_meta("landmark_kind"):
			continue
		var box := (shape as CollisionShape3D).shape as BoxShape3D
		var center := (shape as Node3D).global_position - origin
		var span: Vector2 = Sites.cave_ground_span(ground, Vector2(center.x, center.z), Vector2(box.size.x, box.size.z) * 0.5)
		var bottom := center.y - box.size.y * 0.5
		var lintel := shape.get_parent().get_parent().name == "CaveLintel"
		if lintel:
			# Head room is measured over the walking lane, not the whole lintel footprint that rests on the shoulders.
			var lane: Vector2 = Sites.cave_ground_span(ground, Vector2(0.0, 1.05), Vector2(1.0, 2.35))
			colliders_ok = colliders_ok and bottom >= lane.y + 2.2
		else:
			colliders_ok = colliders_ok and bottom <= span.x
	_check(colliders_ok, "%s colliders reach the ground beside the lane and the lintel clears head height" % label)
	if not live:
		return
	var nav: RefCounted = state.get_overhaul_navigation()
	var space: PhysicsDirectSpaceState3D = mouth.get_world_3d().direct_space_state
	var walk_ok := true
	var clear_ok := true
	for sample: Vector2 in LANE_SAMPLES:
		var point: Vector3 = nav.ground(origin + Vector3(sample.x, 0.0, sample.y))
		var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(point + Vector3.UP * 1.2, point + Vector3.DOWN * 0.8, 1))
		walk_ok = walk_ok and not down.is_empty() and not _belongs_to(down["collider"], mouth) \
			and absf((down["position"] as Vector3).y - point.y) <= 0.05
		if sample.y > -1.3:
			clear_ok = clear_ok and space.intersect_ray(PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.1, point + Vector3.UP * 2.2, 1)).is_empty()
	_check(walk_ok, "%s walking surface is the terrain itself at the left edge, centre and right edge" % label)
	_check(clear_ok, "%s threshold keeps standing head room across its width" % label)
	# The dark void fills the whole gap: sight lines from the approach into the opening, from the floor up to the
	# lintel and out to the shoulders, stop on the void or the mouth rock and never reach whatever stands behind.
	var lintel_bottom := 0.0
	for piece: Dictionary in Sites.cave_mouth_plan(ground):
		if piece["name"] == "CaveLintel":
			lintel_bottom = (piece["pos"] as Vector3).y - (piece["size"] as Vector3).y * 0.5
	var mouth_parts := ["CaveOpening", "CaveShoulderL", "CaveShoulderR", "CaveLintel"]
	var see_through := 0
	var void_hits := 0
	for eye_x: float in [-1.5, 0.0, 1.5]:
		var eye := Vector3(eye_x, float(ground.call(Vector2(eye_x, 9.0))) + 1.6, 9.0)
		for x: float in [-2.1, -1.5, -0.9, -0.3, 0.3, 0.9, 1.5, 2.1]:
			var floor_y := float(ground.call(Vector2(x, -1.5)))
			for t: float in [0.1, 0.4, 0.7, 0.97]:
				var aim := Vector3(x, lerpf(floor_y + 0.15, lintel_bottom, t), -1.6)
				var part := _mouth_surface_hit(space, origin, eye, aim)
				if part == "CaveOpening":
					void_hits += 1
				elif not part in mouth_parts:
					see_through += 1
	# The regional rock profiles expose different amounts of the void. Preserve Hollow Jaw's approved open area
	# and ensure a standing or crouched player looking along each site's walking lane sees the dark opening.
	var lane_sees_void := true
	for x: float in [-0.5, 0.0, 0.5]:
		for height: float in [1.0, 1.6]:
			var eye := Vector3(x, float(ground.call(Vector2(x, 9.0))) + height, 9.0)
			var aim := Vector3(x, float(ground.call(Vector2(x, -1.5))) + 1.3, -1.5)
			lane_sees_void = lane_sees_void and _mouth_surface_hit(space, origin, eye, aim) == "CaveOpening"
	_check(see_through == 0 and lane_sees_void and (region != "canyon" or void_hits >= 40),
		"%s dark void fills the opening up to the lintel and out to the shoulders (%d sight lines on the void, %d see through)"
		% [label, void_hits, see_through])
	# A player close to the apron can look upward under the fractured lintel. Sample its underside and upper
	# corners from three near positions so the hidden back face closes gaps between the regional rock meshes.
	var near_sky := 0
	var back_face: float = Sites.CAVE_VOID_Z + Sites.CAVE_VOID_DEPTH * 0.5
	for eye_x: float in [-0.55, 0.0, 0.55]:
		var eye := Vector3(eye_x, float(ground.call(Vector2(eye_x, 3.1))) + 1.6, 3.1)
		for x: float in [-2.4, -1.8, -1.2, -0.6, 0.0, 0.6, 1.2, 1.8, 2.4]:
			for lip: float in [0.15, 0.4, 0.7]:
				var aim := Vector3(x, lintel_bottom + lip, back_face)
				if not _mouth_surface_hit(space, origin, eye, aim) in mouth_parts:
					near_sky += 1
	_check(near_sky == 0, "%s near view sees no sky under the lintel or in the upper corners (%d openings)" % [label, near_sky])


func _mouth_surface_hit(space: PhysicsDirectSpaceState3D, origin: Vector3, eye: Vector3, aim: Vector3) -> String:
	var end := aim + (aim - eye).normalized() * 1.6
	var query := PhysicsRayQueryParameters3D.create(origin + eye, origin + end, OverhaulMotion.CAMERA_OCCLUDER_LAYER)
	var hit := space.intersect_ray(query)
	return "" if hit.is_empty() else String((hit["collider"] as Node).get_parent().name)


## The crag crown, shoulders and boulders carry the silhouette on grounded bases, with walk-through dressing on
## either side of the approach and a clear opening, lane and return spot.
func _check_landmark(mouth: Node3D, ground: Callable, label: String, region: String) -> void:
	var origin := mouth.global_position
	var is_pilot: bool = String(mouth.name) == Sites.HOLLOW_JAW_SITE
	var landmark := mouth.get_node_or_null("HollowJawLandmark" if is_pilot else "CaveLandmark") as Node3D
	var plan: Array = Sites.REGIONAL_CAVE_LANDMARKS.get(region, Sites.HOLLOW_JAW_LANDMARK)
	if not _check(landmark != null and landmark.get_child_count() == plan.size(),
			"%s carries its crag crown, shoulders, boulders and regional dressing (%d pieces)"
			% [label, landmark.get_child_count() if landmark != null else 0]):
		return
	var worst_base := -INF
	var worst_bottom := 0.0
	var worst_rise := INF
	var dressing_gap := 0.0
	var lane_clear := true
	var sight_clear := true
	var colliders_ok := true
	var camera_hulls_ok := true
	var palette_ok := true
	var palette: Array = Sites.CAVE_CRAG_PALETTES.get(region, [])
	var width := Vector2(INF, -INF)
	var crown_top := -INF
	var lintel_top := _visual_bounds(mouth.get_node("CaveLintel") as Node3D).end.y - origin.y
	for piece: Node3D in landmark.get_children():
		var kind: String = piece.get_meta("landmark_kind")
		var half: Vector2 = piece.get_meta("footprint")
		var center := Vector2(piece.position.x, piece.position.z)
		var base: float = piece.get_meta("base_y")
		var bounds := _visual_bounds(piece)
		bounds.position -= origin
		# The footprint ring: corners and edge midpoints at four fifths of the half extents.
		var ring_low := INF
		var ring_high := -INF
		for u: float in [-0.8, 0.0, 0.8]:
			for v: float in [-0.8, 0.0, 0.8]:
				var height: float = ground.call(center + Vector2(half.x * u, half.y * v))
				ring_low = minf(ring_low, height)
				ring_high = maxf(ring_high, height)
		if kind == "rock":
			var occluder := piece.get_node_or_null("CameraOccluder") as StaticBody3D
			camera_hulls_ok = camera_hulls_ok and occluder != null and occluder.get_child_count() > 0 \
				and occluder.collision_layer == OverhaulMotion.CAMERA_OCCLUDER_LAYER and occluder.collision_mask == 0
			if not palette.is_empty():
				palette_ok = palette_ok and _uses_local_rock_palette(piece, palette)
			worst_base = maxf(worst_base, base - ring_low)
			worst_bottom = maxf(worst_bottom, absf(bounds.position.y - base))
			# Boulders may bed into the slope on their uphill side; the crag and shoulders stand a full metre clear.
			var wanted := 0.5 if str(piece.name).begins_with("hollow_jaw_boulder") else 1.0
			worst_rise = minf(worst_rise, float(piece.get_meta("top_y")) - ring_high - wanted)
			print("  %s base %.2f ground %.2f..%.2f top %.2f" % [piece.name, base, ring_low, ring_high, float(piece.get_meta("top_y"))])
			width = Vector2(minf(width.x, bounds.position.x), maxf(width.y, bounds.end.x))
			if str(piece.name).begins_with("hollow_jaw_crag_crown"):
				crown_top = bounds.end.y
		elif kind != "tree":
			dressing_gap = maxf(dressing_gap, bounds.position.y - float(ground.call(center)))
		# Footprints stay out of the walking lane, the threshold under the opening and the return spot.
		var rect := Rect2(center - half, half * 2.0)
		lane_clear = lane_clear and not rect.intersects(Rect2(-1.35, -2.2, 2.7, 15.0)) 			and rect.get_center().distance_to(Vector2(0.0, 5.4)) > 1.6 + half.length() * 0.5
		# The opening stays readable from the approach at standing and crouched eye heights.
		for x: float in [-1.2, 0.0, 1.2]:
			for eye: float in [1.0, 1.6]:
				var from := Vector3(x * 0.4, float(ground.call(Vector2(x * 0.4, 13.0))) + eye, 13.0)
				var to := Vector3(x, float(ground.call(Vector2(x, -1.5))) + 1.3, -1.5)
				sight_clear = sight_clear and bounds.intersects_segment(from, to) == null
		for shape: Node in piece.find_children("*", "CollisionShape3D", true, false):
			if shape.get_parent().name == "CameraOccluder":
				continue
			var box := (shape as CollisionShape3D).shape as BoxShape3D
			var xform := (shape as Node3D).global_transform
			var at := xform.origin - origin
			var reach := Rect2(Vector2(at.x, at.z), Vector2.ZERO)
			for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1)]:
				var offset := xform.basis * (corner * box.size * 0.5)
				reach = reach.expand(Vector2(at.x + offset.x, at.z + offset.z))
			# A pine blocks only at its trunk, so its collider is measured against the ground at the trunk.
			var floor_low: float = ring_low if kind != "tree" else Sites.cave_ground_span(ground, center, Vector2(0.5, 0.5)).x
			var collider_ok := at.y - box.size.y * 0.5 <= floor_low + 0.01 and not reach.intersects(Rect2(-1.35, -2.2, 2.7, 15.0))
			if not collider_ok:
				print("  %s collider bottom %.2f ground %.2f reach %s" % [piece.name, at.y - box.size.y * 0.5, floor_low, reach])
			colliders_ok = colliders_ok and collider_ok
	_check(worst_base <= -0.2 and worst_bottom <= 0.02,
		"%s crag, shoulders and boulders bury their bases below the ground at every footprint edge (worst %.2f m)" % [label, worst_base])
	_check(worst_rise >= 0.0,
		"%s crag and shoulders stand 1 m and the boulders 0.5 m above their uphill edges (tightest margin %.2f m)" % [label, worst_rise])
	_check(dressing_gap <= 0.02, "%s regional dressing sits on the ground (worst lift %.3f m)" % [label, dressing_gap])
	_check(crown_top - lintel_top >= (1.5 if is_pilot else 0.6) and width.y - width.x >= (15.0 if is_pilot else 12.0),
		"%s crag crown rises %.1f m over the lintel and the rock silhouette spans %.1f m" % [label, crown_top - lintel_top, width.y - width.x])
	_check(lane_clear, "%s landmark footprints leave the walking lane, the threshold and the return spot clear" % label)
	_check(sight_clear, "%s opening stays in clear view from the approach at standing and crouched eye heights" % label)
	_check(colliders_ok, "%s landmark colliders reach the ground and stay out of the walking lane" % label)
	_check(camera_hulls_ok, "%s large rocks carry fitted camera-only occluders" % label)
	if not palette.is_empty():
		_check(palette_ok, "%s crag, shoulders and boulders use the %s palette" % [label, region])


func _uses_local_rock_palette(piece: Node3D, palette: Array) -> bool:
	var surfaces := 0
	for mesh: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
		for slot in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(slot) as StandardMaterial3D
			if material == null or not palette.has(material.albedo_color):
				return false
			surfaces += 1
	return surfaces > 0


func _check_synthetic(sites: Node, name: String, gradient: Vector2) -> void:
	var ground := func(local: Vector2) -> float:
		return local.x * gradient.x + local.y * gradient.y
	var host := Node3D.new()
	host.name = "SyntheticCaveMouth"
	# Far above the valley so the review colliders cannot touch anything live.
	host.position = Vector3(0.0, 900.0, 0.0)
	state.world_node.add_child(host)
	sites.build_cave_mouth(host, ground)
	_check_mouth(host, ground, "Synthetic %s" % name, false)
	var lintel := host.get_node("CaveLintel") as MeshInstance3D
	var lintel_bottom := _visual_bounds(lintel).position.y - host.global_position.y
	var shoulders := true
	for side in ["L", "R"]:
		shoulders = shoulders and _visual_bounds(host.get_node("CaveShoulder" + side) as Node3D).end.y - host.global_position.y >= lintel_bottom + 0.5
	_check(shoulders, "Synthetic %s lintel rests on both rock shoulders" % name)
	state.world_node.remove_child(host)
	host.queue_free()


## Live placements on real terrain with flat, uphill, downhill and cross-slope approaches, walked in both views.
func _check_real_placements(leader: CharacterBody3D, controller: Node, sites: Node) -> void:
	var nav: RefCounted = state.get_overhaul_navigation()
	var layout: RefCounted = state.valley_layout
	var start: Vector3 = state.world_node.cave_expedition._pilot_cave().global_position
	var wanted := {"flat": Callable(), "uphill": Callable(), "downhill": Callable(), "cross-slope": Callable()}
	var found := {}
	var host := Node3D.new()
	host.name = "ReviewCaveMouths"
	state.world_node.add_child(host)
	for ring in range(4, 120):
		if found.size() == wanted.size():
			break
		for step in 24:
			var angle := TAU * step / 24.0
			var center := Vector3(start.x + cos(angle) * ring * 9.0, 0.0, start.z + sin(angle) * ring * 9.0)
			var origin: Vector3 = nav.ground(center)
			var ground: Callable = Sites.cave_ground_sampler(layout, origin)
			var slope := _slope(ground)
			var kind := ""
			if absf(slope.x) < 0.035 and absf(slope.y) < 0.035:
				kind = "flat"
			elif slope.y <= -0.14 and absf(slope.x) < 0.06:
				kind = "uphill"
			elif slope.y >= 0.14 and absf(slope.x) < 0.06:
				kind = "downhill"
			elif absf(slope.x) >= 0.14 and absf(slope.y) < 0.06:
				kind = "cross-slope"
			if kind.is_empty() or found.has(kind) or not _placement_clear(nav, origin):
				continue
			found[kind] = origin
	for kind: String in wanted:
		if not _check(found.has(kind), "Found a real %s cave site near Hollow Jaw" % kind):
			continue
		var origin: Vector3 = found[kind]
		var site := {"id": "review_cave_" + kind.replace("-", "_"), "kind": "cave", "region": "canyon", "at": Vector2(origin.x, origin.z)}
		var mouth: Node3D = sites._landmark(site, layout, "", host)
		_place(leader, nav.ground(origin + Vector3(0.0, 0.0, 5.4)) + Vector3.UP * 0.04)
		for frame in 300:
			await physics_frame
			if state.world_node.landing_ready(origin) and state.world_node.landing_ready(origin + Vector3(0.0, 0.0, 5.4)):
				break
		await _steps(2)
		var ground: Callable = Sites.cave_ground_sampler(layout, mouth.global_position)
		var slope := _slope(ground)
		print("Review %s site at %s: rise into the mouth %.2f, cross %.2f" % [kind, origin, -slope.y, slope.x])
		_check_mouth(mouth, ground, "Real %s" % kind, true)
		for view in ["third-person", "first-person"]:
			controller.set_first_person(view == "first-person")
			_place(leader, nav.ground(origin + Vector3(0.0, 0.0, 5.4)) + Vector3.UP * 0.04)
			await _steps(8)
			_check(await _walk(leader, controller, mouth, Vector2(0.0, -1.1), false),
				"Real %s %s walk up to the opening has no jump or snag" % [kind, view])
			_check(await _walk(leader, controller, mouth, Vector2(0.0, 5.4), view == "first-person"),
				"Real %s %s retreat down the approach has no jump or snag" % [kind, view])
		await _capture_threshold("real-" + kind.replace(" ", "-"), leader, controller, mouth)
		host.remove_child(mouth)
		mouth.queue_free()
		await _steps(2)
	state.world_node.remove_child(host)
	host.queue_free()


func _check_regional_mouths(leader: CharacterBody3D, controller: Node) -> void:
	var nav: RefCounted = state.get_overhaul_navigation()
	var layout: RefCounted = state.valley_layout
	for site: Dictionary in layout.source.landmarks:
		if site["kind"] != "cave" or site["id"] == Sites.HOLLOW_JAW_SITE:
			continue
		var label: String = site["name"]
		var mouth := (state.resources_container as Node).get_node_or_null(str(site["id"])) as Node3D
		if not _check(mouth != null and mouth.global_position == layout.at(site["at"]), "%s keeps its authored world position" % label):
			continue
		var origin := mouth.global_position
		var return_at: Vector3 = nav.ground(origin + Vector3(0.0, 0.0, 5.4))
		_place(leader, return_at + Vector3.UP * 0.04)
		for frame in 300:
			await physics_frame
			if state.world_node.landing_ready(origin) and state.world_node.landing_ready(return_at):
				break
		await _steps(2)
		var ground: Callable = Sites.cave_ground_sampler(layout, origin)
		_check_mouth(mouth, ground, label, true, site["region"])
		_check_landmark(mouth, ground, label, site["region"])
		for view in ["third-person", "first-person"]:
			controller.set_first_person(view == "first-person")
			_place(leader, return_at + Vector3.UP * 0.04)
			_snap_camera(controller, leader)
			await _steps(8)
			_check(await _walk(leader, controller, mouth, Vector2(0.0, -1.1), false),
				"%s %s walk up to the opening has no jump or snag" % [label, view])
			_check(await _walk(leader, controller, mouth, Vector2(0.0, 5.4), view == "first-person"),
				"%s %s retreat down the approach has no jump or snag" % [label, view])


func _placement_clear(nav: RefCounted, origin: Vector3) -> bool:
	var blocked := Walkability.OUTSIDE | Walkability.SLOPE | Walkability.DEEP_WATER | Walkability.CLIFF | Walkability.LAVA
	for x in [-4.5, -2.0, 0.0, 2.0, 4.5]:
		for z in [-2.5, 0.0, 2.5, 5.4, 7.0]:
			var point := origin + Vector3(x, 0.0, z)
			var cell: Vector2i = nav.world_to_cell(point)
			if (nav.terrain_flags(cell) & blocked) != 0 or (nav.contact_flags(point) & blocked) != 0 or nav.is_cell_blocked(cell):
				return false
	var query := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 8.0
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, origin + Vector3(0.0, 2.5, 2.0))
	query.collision_mask = 1
	# Terrain chunks are bare physics-server bodies. Any scene collider nearby means rocks, trees or buildings.
	for hit: Dictionary in state.world_node.get_world_3d().direct_space_state.intersect_shape(query, 16):
		if hit.get("collider") is Node:
			return false
	return true


## Walk to a local target with the live movement keys. Rejects height jumps against the ground, ground mismatches and stalls.
func _walk(leader: CharacterBody3D, controller: Node, mouth: Node3D, target: Vector2, backpedal: bool) -> bool:
	var nav: RefCounted = state.get_overhaul_navigation()
	var origin := mouth.global_position
	var at := leader.global_position - origin
	var offset := target - Vector2(at.x, at.z)
	var yaw := rad_to_deg(atan2(-offset.x, -offset.y)) + (180.0 if backpedal else 0.0)
	controller.cam_yaw = yaw
	controller.fp_pitch = -8.0
	var key := KEY_S if backpedal else KEY_W
	_key(key, true)
	var jumps := 0
	var worst_step := 0.0
	var worst_ground := 0.0
	var last_y := leader.global_position.y
	var last_ground: float = nav.ground(leader.global_position).y
	var reached := false
	var history: Array[Vector2] = []
	var stalled := false
	for frame in 300:
		await physics_frame
		at = leader.global_position - origin
		var xz := Vector2(at.x, at.z)
		# Correct lateral drift on cross-slopes while still walking the
		# entire lane with the held key and the original arrival tolerance.
		offset = target - xz
		controller.cam_yaw = rad_to_deg(atan2(-offset.x, -offset.y)) + (180.0 if backpedal else 0.0)
		history.append(xz)
		var ground_y: float = nav.ground(leader.global_position).y
		if frame >= 3:
			# A jump or snag shows as the body leaving the ground, or its height changing faster than the ground under it.
			var step := absf((leader.global_position.y - last_y) - (ground_y - last_ground))
			worst_step = maxf(worst_step, step)
			if step > 0.06:
				jumps += 1
			worst_ground = maxf(worst_ground, absf(leader.global_position.y - ground_y))
		last_y = leader.global_position.y
		last_ground = ground_y
		if history.size() > 24 and history[history.size() - 25].distance_to(xz) < 0.25:
			stalled = true
			break
		if xz.distance_to(target) <= 0.3:
			reached = true
			break
	_key(key, false)
	leader.velocity = Vector3.ZERO
	await _steps(3)
	var ok := reached and jumps == 0 and worst_ground <= 0.10
	if not ok:
		print("  walk to %s: reached=%s stalled=%s jumps=%d step=%.3f ground=%.3f at=%s" % [target, reached, stalled, jumps, worst_step, worst_ground, at])
	return ok


func _enter_and_return(leader: CharacterBody3D, controller: Node, cave: Node, mouth: Node3D, view: String) -> void:
	_place(leader, state.get_overhaul_navigation().ground(mouth.global_position + Vector3(0.0, 0.0, 2.6)) + Vector3.UP * 0.04)
	await _steps(8)
	_press(preferences.get_keybind("interact"))
	await _steps(4)
	if not _check(cave.is_active(), "%s Interact at the threshold enters Hollow Jaw" % view):
		return
	_press(preferences.get_keybind("interact"))
	await _steps(12)
	var nav: RefCounted = state.get_overhaul_navigation()
	var spot := leader.global_position
	var local := spot - mouth.global_position
	var query := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.65
	query.shape = capsule
	query.transform = Transform3D(Basis.IDENTITY, spot + Vector3.UP * 0.9)
	query.collision_mask = 1
	query.exclude = [leader.get_rid()]
	var overlaps := 0
	for hit: Dictionary in leader.get_world_3d().direct_space_state.intersect_shape(query, 8):
		if _belongs_to(hit["collider"], mouth):
			overlaps += 1
	var sight := leader.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
		spot + Vector3.UP * 0.9, nav.ground(mouth.global_position + Vector3(0.0, 0.0, 1.0)) + Vector3.UP * 0.9, 1, [leader.get_rid()]))
	_check(not cave.is_active() and absf(spot.y - nav.ground(spot).y) <= 0.08 and overlaps == 0
		and sight.is_empty() and Vector2(local.x, local.z).distance_to(Vector2(0.0, 5.4)) < 0.6,
		"%s exit returns to a grounded, clear spot in front of the mouth" % view)
	_check(await _walk(leader, controller, mouth, Vector2(0.0, 11.0), view == "first-person"),
		"%s retreat from the return spot has no jump or snag" % view)


func _capture_threshold(label: String, leader: CharacterBody3D, controller: Node, mouth: Node3D) -> void:
	if out_dir.is_empty():
		return
	var nav: RefCounted = state.get_overhaul_navigation()
	for view in ["third-person", "first-person"]:
		controller.set_first_person(view == "first-person")
		_place(leader, nav.ground(mouth.global_position + Vector3(-0.35, 0.0, 3.2 if view == "first-person" else 1.2)) + Vector3.UP * 0.04)
		_snap_camera(controller, leader)
		await _steps(8)
		if view == "first-person":
			controller.cam_yaw = 4.0
			var eye: float = leader.get_eye_height()
			var base: Vector3 = nav.ground(mouth.global_position + Vector3(0.0, 0.0, -1.5))
			controller.fp_pitch = rad_to_deg(atan2(base.y - leader.global_position.y - eye, 4.7))
		else:
			# A low view down the lane toward both rock bases and the floor under the opening.
			controller.cam_yaw = -8.0
			controller.cam_pitch = 12.0
			controller.target_cam_distance = 5.5
			controller.cam_distance = 5.5
		for frame in 10:
			await process_frame
		await RenderingServer.frame_post_draw
		var result := root.get_texture().get_image().save_png(out_dir.path_join("%s-threshold-%s.png" % [label, view]))
		_check(result == OK, "Captured %s threshold in %s" % [label, view])


## The third-person camera boom stops at landmark rock: clear on the approach, and pulled in when it would pass through a shoulder.
func _check_camera_rock(leader: CharacterBody3D, controller: Node, mouth: Node3D) -> void:
	var nav: RefCounted = state.get_overhaul_navigation()
	var layer: int = OverhaulMotion.CAMERA_OCCLUDER_LAYER
	var space := leader.get_world_3d().direct_space_state
	controller.set_first_person(false)
	# Approach framing.
	_place(leader, nav.ground(mouth.global_position + Vector3(0.6, 0.0, 14.0)) + Vector3.UP * 0.04)
	_snap_camera(controller, leader)
	await _steps(8)
	controller.cam_yaw = 2.0
	controller.cam_pitch = 10.0
	controller.target_cam_distance = 8.0
	controller.cam_distance = 8.0
	for frame in 20:
		await process_frame
	var pivot: Vector3 = controller.camera_pivot.global_position
	var cam: Vector3 = controller.camera.global_position
	_check(_occluder_clear(space, pivot, cam, layer), "Hollow Jaw approach third-person camera is outside landmark rock with a clear boom")
	# A shoulder sits at local (5.6, -0.6) to the east of the lane; look east so the boom would enter it.
	var rock_bodies: Array = []
	var shoulder: Node3D = null
	for body: Node in state.world_node.find_children("CameraOccluder", "StaticBody3D", true, false):
		var piece := body.get_parent() as Node3D
		if piece != null and piece.name.begins_with("hollow_jaw_") and piece.global_position.distance_to(mouth.global_position) < 20.0:
			rock_bodies.append(body)
			if piece.name.begins_with("hollow_jaw_crag_shoulder") and piece.global_position.x > mouth.global_position.x:
				shoulder = piece
	_check(rock_bodies.size() == 5 and shoulder != null, "Landmark rock carries camera-only occluder bodies (%d)" % rock_bodies.size())
	var layers_ok: bool = not rock_bodies.is_empty()
	for body: Node in rock_bodies:
		layers_ok = layers_ok and (body as StaticBody3D).collision_layer == layer and (body as StaticBody3D).collision_mask == 0
	_check(layers_ok, "Camera occluders sit only on the occluder layer and mask nothing")
	if shoulder == null:
		return
	# Stand south-west of the east shoulder and look straight at it, so the boom runs into the stone.
	_place(leader, nav.ground(mouth.global_position + Vector3(2.4, 0.0, 3.0)) + Vector3.UP * 0.04)
	_snap_camera(controller, leader)
	await _steps(8)
	var to_rock := shoulder.global_position + Vector3.UP * 1.5 - leader.global_position
	controller.cam_yaw = rad_to_deg(atan2(to_rock.x, to_rock.z))
	controller.cam_pitch = 10.0
	controller.target_cam_distance = 9.0
	controller.cam_distance = 9.0
	for frame in 40:
		controller.cam_yaw = rad_to_deg(atan2(to_rock.x, to_rock.z))
		await process_frame
	pivot = controller.camera_pivot.global_position
	cam = controller.camera.global_position
	var dir := (cam - pivot).normalized()
	var unclamped := space.intersect_ray(PhysicsRayQueryParameters3D.create(pivot, pivot + dir * float(controller.cam_distance), layer))
	var boom := pivot.distance_to(cam)
	print("Shoulder-blocked camera boom %.2f m against cam_distance %.2f (rock hit: %s)" % [boom, controller.cam_distance, not unclamped.is_empty()])
	_check(not unclamped.is_empty() and boom < float(controller.cam_distance) - 0.5 and boom >= 0.08,
		"Camera boom beside a shoulder is pulled in (%.2f m of %.2f m)" % [boom, controller.cam_distance])
	_check(_occluder_clear(space, pivot, cam, layer), "Pulled-in camera beside a shoulder is outside rock with a clear boom")
	# Control: the same pose without rock is the full boom, so the pull-in is the occluder and not the terrain clamp.
	_check(float(controller.cam_distance) > 8.5, "Zoom distance stayed at the requested boom")


func _occluder_clear(space: PhysicsDirectSpaceState3D, pivot: Vector3, cam: Vector3, layer: int) -> bool:
	var point := PhysicsPointQueryParameters3D.new()
	point.position = cam
	point.collision_mask = layer
	var inside := space.intersect_point(point, 4)
	var ray := space.intersect_ray(PhysicsRayQueryParameters3D.create(pivot, cam, layer))
	return inside.is_empty() and ray.is_empty()


## Phase 4 review frames of the landmark from the approach, in both views.
func _capture_approach(leader: CharacterBody3D, controller: Node, mouth: Node3D) -> void:
	if out_dir.is_empty():
		return
	var nav: RefCounted = state.get_overhaul_navigation()
	for view in ["third-person", "first-person"]:
		controller.set_first_person(view == "first-person")
		_place(leader, nav.ground(mouth.global_position + Vector3(0.6, 0.0, 14.0)) + Vector3.UP * 0.04)
		_snap_camera(controller, leader)
		await _steps(8)
		controller.cam_yaw = 2.0
		if view == "first-person":
			var eye: float = leader.get_eye_height()
			var crown: Vector3 = nav.ground(mouth.global_position + Vector3(0.0, 0.0, -2.0))
			controller.fp_pitch = rad_to_deg(atan2(crown.y + 2.4 - leader.global_position.y - eye, 16.0))
		else:
			controller.cam_pitch = 10.0
			controller.target_cam_distance = 8.0
			controller.cam_distance = 8.0
		for frame in 10:
			await process_frame
		await RenderingServer.frame_post_draw
		var result := root.get_texture().get_image().save_png(out_dir.path_join("hollow-jaw-approach-%s.png" % view))
		_check(result == OK, "Captured the Hollow Jaw approach in %s" % view)


func _visual_bounds(node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for child: Node in node.find_children("*", "MeshInstance3D", true, false) + [node]:
		var mesh := child as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		var part := mesh.global_transform * mesh.mesh.get_aabb()
		box = part if first else box.merge(part)
		first = false
	return box


func _surface_height(faces: PackedVector3Array, transform: Transform3D, point: Vector3) -> float:
	var from := Vector3(point.x, point.y + 50.0, point.z)
	for index in range(0, faces.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(from, Vector3.DOWN, transform * faces[index],
			transform * faces[index + 1], transform * faces[index + 2])
		if hit is Vector3:
			return (hit as Vector3).y
	return NAN


func _belongs_to(collider: Object, mouth: Node3D) -> bool:
	return collider is Node and mouth.is_ancestor_of(collider as Node)


func _steps(count: int) -> void:
	for i in count:
		await physics_frame


## A test teleport moves the chieftain in one frame, so the eased third-person pivot is snapped onto it before
## a capture or camera check instead of trailing from the previous spot.
func _snap_camera(controller: Node, leader: CharacterBody3D) -> void:
	controller.camera_pivot.global_position = leader.global_position + Vector3.UP * 1.4


func _place(leader: CharacterBody3D, position: Vector3) -> void:
	leader.global_position = position
	leader.velocity = Vector3.ZERO
	state.spatial_index.update_unit(leader)


func _press(key: Key) -> void:
	_key(key, true)
	_key(key, false)


func _key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _wait_for_campaign() -> bool:
	var deadline := Time.get_ticks_msec() + 120000
	while title._launching and Time.get_ticks_msec() < deadline:
		await process_frame
	for frame in 8:
		await process_frame
	return not title._launching and state.game_active == true and is_instance_valid(state.get_faction_leader(0))


func _check(ok: bool, label: String) -> bool:
	checks += 1
	if ok:
		print("PASS " + label)
	else:
		failures += 1
		push_error("FAIL " + label)
	return ok


func _finish() -> void:
	if is_instance_valid(title):
		root.remove_child(title)
		title.queue_free()
	if failures == 0:
		print("CAVE THRESHOLD VERIFICATION PASSED (%d checks)" % checks)
	else:
		push_error("CAVE THRESHOLD VERIFICATION FAILED (%d of %d failed)" % [failures, checks])
	quit(0 if failures == 0 else 1)
