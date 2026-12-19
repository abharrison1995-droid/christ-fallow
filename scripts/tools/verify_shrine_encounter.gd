extends SceneTree
## Hollow Jaw Phase 4: the Shrine Cavern sample and the rebuilt guardian on the Phase 3 timing. Starts at the
## shrine approach through live title, mouth and Interact entry; walks the chamber lit and unlit; checks the strata,
## painted panels and seep pools against the measured wall and the colliders against the visible stone; then fights
## the brown bear through live keys: idle, grounded walk, windup, swipe contact, recovery, circling, dodging,
## guarding, a javelin flinch, the death pose, the offering and the lit return passage.

const Harness = preload("res://scripts/tools/verify_harness.gd")
const Layout = preload("res://scripts/systems/hollow_jaw_layout.gd")
const Bear = preload("res://scripts/systems/hollow_jaw_bear.gd")
const SAVE_PATH := "user://christ_fallow_save.json"
const APPROACH := Vector3(18.9, 0.04, -54.8)
const ARENA := Vector3(36.0, 0.038, -53.0)
const FEET := ["Foot_ForeR", "Foot_ForeL", "Foot_HindR", "Foot_HindL"]
const SHELLS := ["ShrineVaultCollision", "ShrineFloorCollision", "ExpeditionStoneCollision", "ExpeditionFloorCollision"]

var state: Node
var preferences: Node
var title: Node
var leader: CharacterBody3D
var pc: Node
var cave: Node
var bear: CharacterBody3D
var player: AnimationPlayer
var origin := Vector3.ZERO
var out_dir := ""
var checks := 0
var failures := 0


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
	leader = state.get_faction_leader(0)
	pc = state.player_controller
	cave = state.world_node.cave_expedition
	origin = cave.INTERIOR_ORIGIN
	leader.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id": "WOOD_SHIELD"})
	var arrival: Vector3 = cave.safe_exterior_arrival()
	leader.global_position = arrival + Vector3.UP * 0.05
	state.spatial_index.update_unit(leader)
	for frame in 250:
		await physics_frame
		if cave.can_enter(leader, pc) and state.world_node.landing_ready(arrival):
			break
	_press(preferences.get_keybind("interact"))
	await _steps(4)
	if not _check(cave.is_active() and cave.torch_lit, "Interact at the Hollow Jaw mouth enters the cave with the torch lit"):
		_finish()
		return
	bear = cave._find_cave_actor(cave.SHRINE_BOSS_ID)
	player = bear._bite_player if is_instance_valid(bear) else null
	if not _check(is_instance_valid(player) and bear.cave_visual_path.ends_with("hollow_jaw_brown_bear.glb"),
			"The rebuilt brown bear is the live shrine guardian"):
		_finish()
		return
	var clips := true
	for clip: StringName in [&"Idle", Bear.WALK, Bear.SWIPE, Bear.HIT, Bear.DEATH]:
		clips = clips and player.has_animation(clip)
	_check(clips and is_equal_approx(player.get_animation(Bear.SWIPE).length, Bear.SWIPE_SECONDS)
		and player.get_animation(Bear.DEATH).length <= 0.9,
		"The imported bear carries Idle, GroundedWalk, a %.2f s Swipe, Hit and a %.2f s Death" % [
			player.get_animation(Bear.SWIPE).length if clips else 0.0, player.get_animation(Bear.DEATH).length if clips else 0.0])

	# Playtest B starts here: the shrine approach with the guardian waiting and the torch lit.
	_place(APPROACH)
	cave.torch_fuel = cave.STARTER_FUEL
	pc.cam_yaw = -90.0
	await _steps(6)
	if not out_dir.is_empty():
		_check(state.save_game(out_dir.path_join("shrine-approach.json")), "Wrote an isolated playtest save at the shrine approach")
	_check_sample()
	_check_collision_fit()
	_check_lanes()
	await _walk_chamber()
	await _chamber_captures()
	await _check_clip_poses()
	await _pose_sheet()
	await _fight()
	_finish()


## Strata, painted panels and seep pools: present, fitted to the measured wall, above head height where they jut.
func _check_sample() -> void:
	var interior: Node3D = cave._interior
	var count := 0
	var buried := true
	var proud := true
	var lowest := INF
	for row: Array in cave.SHRINE_STRATA:
		count += 1
		var piece := interior.get_node_or_null("ShrineStrata%d" % count) as Node3D
		if piece == null:
			buried = false
			continue
		buried = buried and _buried(piece)
		proud = proud and _proud(piece)
		for course in ["Lower", "Upper"]:
			var body := interior.get_node("ShrineStrata%s%dCollision" % [course, count]) as Node3D
			var box := (body.get_child(0) as CollisionShape3D).shape as BoxShape3D
			lowest = minf(lowest, body.position.y - box.size.y * 0.5)
	for i in cave.SHRINE_PANELS.size():
		var panel := interior.get_node_or_null("ShrinePaintedPanel%d" % (i + 1)) as Node3D
		buried = buried and panel != null and _buried(panel)
		proud = proud and panel != null and _proud(panel)
	var pools := 0
	for i in cave.SHRINE_WET.size():
		var pool := interior.get_node_or_null("ShrineSeepPool%d" % (i + 1)) as Node3D
		if pool != null and absf(pool.position.y - Layout.floor_y(Vector2(pool.position.x, pool.position.z)) - 0.012) < 0.005:
			pools += 1
	_check(count == 6 and buried, "Six strata courses and both painted panels keep their backs buried behind the measured wall")
	_check(proud, "Every strata course and painted face stands proud of the most protruding wall point behind it")
	_check(lowest >= 2.4, "Strata colliders stay above head height so combat lanes are unchanged (lowest %.2f m)" % lowest)
	_check(pools == 3, "Three seep pools lie flat on the damp east floor")
	var glossy := false
	var pool_node := interior.get_node_or_null("ShrineSeepPool1")
	if pool_node != null:
		for mesh: Node in pool_node.find_children("*", "MeshInstance3D", true, false):
			var surface := (mesh as MeshInstance3D).mesh.surface_get_material(0) as BaseMaterial3D
			glossy = glossy or (surface != null and surface.roughness < 0.2)
	_check(glossy, "The seep pools keep a glossy water surface that catches the torch")


func _buried(piece: Node3D) -> bool:
	var relief: Vector2 = piece.get_meta("wall_relief")
	return float(piece.get_meta("wall_offset")) - float(piece.get_meta("wall_back")) <= relief.x - 0.1


func _proud(piece: Node3D) -> bool:
	var relief: Vector2 = piece.get_meta("wall_relief")
	return float(piece.get_meta("wall_offset")) + float(piece.get_meta("wall_front")) >= relief.y + 0.15


## Colliders against visible stone: a probe walking into each piece meets its collider within 0.3 m of its mesh.
func _check_collision_fit() -> void:
	var interior: Node3D = cave._interior
	var worst := {}
	var count := 0
	for row: Array in cave.SHRINE_STRATA:
		count += 1
		var piece := interior.get_node("ShrineStrata%d" % count) as Node3D
		var inward: Vector2 = cave.shrine_wall_inward(row[0], row[1])
		var along: Vector2 = ((row[1] as Vector2) - (row[0] as Vector2)).normalized()
		var width: float = piece.scale.x * cave.STRATA_LENGTH
		for course: Array in [["Lower", 0.3], ["Upper", 1.25]]:
			var body := interior.get_node("ShrineStrata%s%dCollision" % [course[0], count]) as Node3D
			for u: float in [-0.3, 0.0, 0.3]:
				var at := Vector2(piece.position.x, piece.position.z) + along * width * u
				_probe(worst, "strata", piece, body, Vector3(at.x + inward.x * 3.0, piece.position.y + float(course[1]), at.y + inward.y * 3.0),
					Vector3(at.x - inward.x * 1.0, piece.position.y + float(course[1]), at.y - inward.y * 1.0))
	for i in cave.SHRINE_PANELS.size():
		var row: Array = cave.SHRINE_PANELS[i]
		var piece := interior.get_node("ShrinePaintedPanel%d" % (i + 1)) as Node3D
		var body := interior.get_node("ShrinePaintedPanel%dCollision" % (i + 1)) as Node3D
		var inward: Vector2 = cave.shrine_wall_inward(row[0], row[1])
		var along: Vector2 = ((row[1] as Vector2) - (row[0] as Vector2)).normalized()
		for u: float in [-0.9, 0.0, 0.9]:
			for height: float in [1.0, 1.6]:
				var at := Vector2(piece.position.x, piece.position.z) + along * u
				_probe(worst, "painted panels", piece, body, Vector3(at.x + inward.x * 3.0, height, at.y + inward.y * 3.0),
					Vector3(at.x - inward.x * 1.0, height, at.y - inward.y * 1.0))
	var altar := interior.get_node("PaintedAltar") as Node3D
	for x: float in [-1.5, 0.0, 1.5]:
		for course: Array in [["PaintedOutcropCollision", 1.3], ["PaintedOutcropUpperCollision", 2.3]]:
			var height: float = course[1]
			_probe(worst, "painted outcrop", altar, interior.get_node(str(course[0])) as Node3D,
				altar.position + Vector3(x, height, 3.5), altar.position + Vector3(x, height, -1.0))
	var ledges: Array[Node3D] = []
	var ledge_bodies: Array[Node3D] = []
	for child: Node in interior.get_children():
		if str(child.name).contains("ShrineFallenStrata"):
			ledges.append(child as Node3D)
		elif str(child.name).contains("ShrineLedgeCollision"):
			ledge_bodies.append(child as Node3D)
	for i in mini(ledges.size(), ledge_bodies.size()):
		var toward := (ledges[i].position - ARENA) * Vector3(1, 0, 1)
		toward = toward.normalized()
		for height: float in [0.5, 1.1]:
			var aim := ledges[i].position + Vector3.UP * height
			_probe(worst, "fallen ledges", ledges[i], ledge_bodies[i], aim - toward * 3.5, aim + toward * 0.5)
	for label: String in ["strata", "painted panels", "painted outcrop", "fallen ledges"]:
		var error: float = worst.get(label, INF)
		_check(error <= 0.3, "The %s collision meets the visible stone (worst probe gap %.2f m)" % [label, error])


func _probe(worst: Dictionary, label: String, visual: Node3D, body: Node3D, from_local: Vector3, to_local: Vector3) -> void:
	var from := origin + from_local
	var to := origin + to_local
	var seen := INF
	for mesh: Node in visual.find_children("*", "MeshInstance3D", true, false):
		var instance := mesh as MeshInstance3D
		if instance.mesh == null or not instance.is_visible_in_tree():
			continue
		var faces := instance.mesh.get_faces()
		var xform := instance.global_transform
		for i in range(0, faces.size(), 3):
			var hit: Variant = Geometry3D.segment_intersects_triangle(from, to, xform * faces[i], xform * faces[i + 1], xform * faces[i + 2])
			if hit != null:
				seen = minf(seen, from.distance_to(hit as Vector3))
	var felt := INF
	for shape: Node in body.find_children("*", "CollisionShape3D", true, false):
		var box := (shape as CollisionShape3D).shape as BoxShape3D
		var xform := (shape as Node3D).global_transform
		var local := xform.affine_inverse()
		var hit: Variant = AABB(-box.size * 0.5, box.size).intersects_segment(local * from, local * to)
		if hit != null:
			felt = minf(felt, from.distance_to(xform * (hit as Vector3)))
	var gap := absf(seen - felt) if is_finite(seen) and is_finite(felt) else INF
	if gap > 0.3:
		print("  %s probe %s: mesh %.2f collider %.2f" % [label, from_local, seen, felt])
	worst[label] = maxf(float(worst.get(label, 0.0)), gap)


## The guardian's ground is open floor, and the approach, altar and return passage lanes are clear at chest height.
func _check_lanes() -> void:
	var space := leader.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 4.5
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, origin + ARENA + Vector3.UP * 1.2)
	query.collision_mask = 1
	var clutter: Array[String] = []
	for hit: Dictionary in space.intersect_shape(query, 32):
		var body: Object = hit.get("collider")
		if body is Node and not body is CharacterBody3D and not str((body as Node).name) in SHELLS:
			clutter.append(str((body as Node).name))
	_check(clutter.is_empty(), "The guardian's fighting ground is open floor within 4.5 m %s" % [clutter])
	var lanes := {"approach": [APPROACH, ARENA], "altar": [ARENA, Layout.SHRINE + Vector3(0.0, 0.0, 1.2)],
		"return passage": [ARENA, Layout.SHORTCUT_GATE + Vector3(-1.6, 0.0, -1.2)]}
	var blocked: Array[String] = []
	for lane: String in lanes:
		var ends: Array = lanes[lane]
		var ray := PhysicsRayQueryParameters3D.create(origin + (ends[0] as Vector3) + Vector3.UP * 1.0, origin + (ends[1] as Vector3) + Vector3.UP * 1.0, 1)
		ray.exclude = [leader.get_rid(), bear.get_rid()]
		var hit := space.intersect_ray(ray)
		if not hit.is_empty():
			blocked.append("%s (%s)" % [lane, (hit["collider"] as Node).name])
	_check(blocked.is_empty(), "The approach, altar and return passage lanes stay clear at chest height %s" % [blocked])


## The approach walked with live keys to the guardian's ground and back, with the torch lit and then out.
func _walk_chamber() -> void:
	_freeze_bear(true)
	_check(await _walk(Vector3(30.5, 0.0, -55.5), false), "The lit approach walks to the guardian's ground without a snag")
	_press(preferences.get_keybind("torch"))
	await _steps(2)
	_check(not cave.torch_lit, "The torch key puts the torch out in the shrine")
	_check(await _walk(APPROACH, false), "The unlit chamber walks back to the approach without a snag")
	pc.set_first_person(true)
	await _steps(4)
	_check(await _walk(Vector3(30.5, 0.0, -55.5), false), "The unlit approach walks forward in first person without a snag")
	_press(preferences.get_keybind("torch"))
	await _steps(2)
	_check(cave.torch_lit, "The torch key relights the torch")
	_check(await _walk(APPROACH, true), "The lit chamber backs down the approach in first person without a snag")
	pc.set_first_person(false)
	_freeze_bear(false)


func _chamber_captures() -> void:
	if out_dir.is_empty():
		return
	_freeze_bear(true)
	_pose(&"Idle", 0.2)
	bear.look_at(origin + Vector3(26.0, bear.position.y, -54.3), Vector3.UP)
	_place(Vector3(25.75, 0.04, -56.3))
	# The floor at the chieftain's feet and the floor several metres ahead, clear of the held spear, torch and HUD.
	var floor_near := Rect2i(500, 680, 400, 180)
	var floor_far := Rect2i(600, 500, 300, 100)
	var luma := {}
	for lit in [true, false]:
		if cave.torch_lit != lit:
			_press(preferences.get_keybind("torch"))
		var state_name := "lit" if lit else "unlit"
		for first in [false, true]:
			var label := "approach-%s-%s" % [state_name, "first-person" if first else "third-person"]
			await _view(label, Vector3(38.5, 2.6, -58.2), first)
			var image := Image.load_from_file(out_dir.path_join(label + ".png"))
			luma[label] = Vector2(_mean_luma(image, floor_near), _mean_luma(image, floor_far))
	for view in ["third-person", "first-person"]:
		var lit: Vector2 = luma["approach-lit-" + view]
		var unlit: Vector2 = luma["approach-unlit-" + view]
		var near := lit.x / maxf(1.0, unlit.x)
		_check(near >= 1.2, "In %s the lit torch lifts the floor at the chieftain's feet %.0f%% and %.0f%% several metres ahead"
			% [view, (near - 1.0) * 100.0, (lit.y / maxf(1.0, unlit.y) - 1.0) * 100.0])
	for lit in [true, false]:
		if cave.torch_lit != lit:
			_press(preferences.get_keybind("torch"))
		var state_name := "lit" if lit else "unlit"
		_place(Vector3(31.0, 0.04, -53.2))
		await _view("guardian-silhouette-%s" % state_name, ARENA + Vector3.UP * 1.1, true)
		_place(Vector3(43.0, 0.04, -50.0))
		await _view("strata-and-seep-%s" % state_name, Vector3(52.5, 1.2, -56.0), true)
	if not cave.torch_lit:
		_press(preferences.get_keybind("torch"))
	var panel := cave._interior.get_node("ShrinePaintedPanel1") as Node3D
	var facing := Vector3(sin(panel.rotation.y), 0.0, cos(panel.rotation.y))
	_place(panel.position + facing * 3.4 + Vector3(0.0, 0.04, 0.0))
	await _view("painted-panel-approach", panel.position + Vector3.UP * 1.1, true)
	var north := cave._interior.get_node("ShrinePaintedPanel2") as Node3D
	var north_facing := Vector3(sin(north.rotation.y), 0.0, cos(north.rotation.y))
	_place(north.position + north_facing * 3.8 + Vector3(0.0, 0.04, 0.0))
	await _view("painted-panel-north-and-strata", north.position + Vector3.UP * 2.0, true)
	pc.set_first_person(false)
	_freeze_bear(false)


## Authored clip poses: grounded idle and walk, a rearing windup with the paw raised, contact ahead of the chest,
## a recovery that comes back down, and a death on the flank.
func _check_clip_poses() -> void:
	_freeze_bear(true)
	bear.global_position = origin + ARENA
	bear.rotation.y = 0.0
	_pose(&"Idle", 0.0)
	var idle_paw := _paw_local()
	var idle_head := _bone_y("Head")
	var idle_body := _bone_y("Body")
	# The paw bones sit at the ankle, so the idle ankle height is the planted height.
	var idle_feet := _feet_y()
	_check(idle_feet.y - idle_feet.x <= 0.06 and idle_feet.x <= 0.32 and absf(bear.global_position.y - origin.y - ARENA.y) < 0.01,
		"Idle stands square on the shrine floor (ankles %.2f-%.2f m)" % [idle_feet.x, idle_feet.y])
	var walk_ok := true
	var walk_lift := 0.0
	var length := player.get_animation(Bear.WALK).length
	for i in 8:
		_pose(Bear.WALK, length * i / 8.0)
		var feet := _feet_y()
		walk_ok = walk_ok and feet.x <= idle_feet.x + 0.06
		walk_lift = maxf(walk_lift, feet.y - feet.x)
	_check(walk_ok and walk_lift >= 0.08, "GroundedWalk keeps a paw planted through its cycle while the others lift %.2f m" % walk_lift)
	_pose(Bear.SWIPE, Bear.WINDUP_END)
	var windup := _paw_local()
	var rear := _bone_y("Head") - idle_head
	_check(windup.y - idle_paw.y >= 0.4 and rear >= 0.12,
		"The windup rears %.2f m and raises the striking paw %.2f m" % [rear, windup.y - idle_paw.y])
	_pose(Bear.SWIPE, (Bear.CONTACT_BEGIN + Bear.CONTACT_END) * 0.5)
	var contact := _paw_local()
	_check(-contact.z >= 1.1 and contact.y >= 0.35 and contact.y <= 1.5,
		"Swipe contact carries the paw %.2f m ahead at %.2f m, chest height" % [-contact.z, contact.y])
	_pose(Bear.SWIPE, 28.0 / 24.0)
	var recovery := _paw_local()
	_pose(Bear.SWIPE, Bear.SWIPE_SECONDS)
	var settled := _paw_local()
	_check(recovery.y < contact.y and recovery.distance_to(idle_paw) < contact.distance_to(idle_paw)
		and settled.distance_to(idle_paw) <= 0.15, "The recovery brings the paw back down and the clip settles into the stance")
	_check(Bear.stage(0.3) == "WINDUP" and Bear.stage(0.69) == "COMMIT" and Bear.stage(0.8) == "CONTACT" and Bear.stage(1.2) == "RECOVERY",
		"The swipe stages run windup, commit, contact and recovery in clip order")
	_pose(Bear.HIT, player.get_animation(Bear.HIT).length * 0.45)
	_check(_paw_local().distance_to(idle_paw) > 0.03 or absf(_bone_y("Head") - idle_head) > 0.03, "The Hit clip flinches away from the stance")
	_pose(Bear.DEATH, player.get_animation(Bear.DEATH).length)
	var dead := _feet_y()
	_check(_bone_y("Body") <= idle_body - 0.2 and dead.y - dead.x >= 0.3,
		"The death pose lies on its flank: body down %.2f m, paws stacked %.2f m apart" % [idle_body - _bone_y("Body"), dead.y - dead.x])
	_pose(&"Idle", 0.0)
	_freeze_bear(false)


## A player-height wildlife pose sheet: first-person frames of each pose from the front quarter and the side.
func _pose_sheet() -> void:
	if out_dir.is_empty():
		return
	_freeze_bear(true)
	bear.global_position = origin + ARENA
	bear.rotation.y = 0.0
	var poses := [["idle", &"Idle", 0.2], ["walk", Bear.WALK, 0.25], ["windup", Bear.SWIPE, Bear.WINDUP_END],
		["contact", Bear.SWIPE, (Bear.CONTACT_BEGIN + Bear.CONTACT_END) * 0.5], ["recovery", Bear.SWIPE, 28.0 / 24.0],
		["hit", Bear.HIT, 0.18], ["death", Bear.DEATH, 0.9], ["settled", Bear.SWIPE, Bear.SWIPE_SECONDS]]
	var cell := Vector2i(480, 270)
	var sheet := Image.create(cell.x * 4, cell.y * 4, false, Image.FORMAT_RGB8)
	var index := 0
	pc.set_first_person(true)
	for angle: float in [35.0, 90.0]:
		var direction := Vector3(-sin(deg_to_rad(angle)), 0.0, -cos(deg_to_rad(angle)))
		_place(ARENA + direction * 4.6 + Vector3(0.0, 0.002, 0.0))
		for pose: Array in poses:
			_pose(pose[1], pose[2])
			var image := await _frame(ARENA + Vector3.UP * 0.85)
			image.save_png(out_dir.path_join("bear-pose-%s-%d.png" % [pose[0], int(angle)]))
			image.resize(cell.x, cell.y, Image.INTERPOLATE_BILINEAR)
			sheet.blit_rect(image, Rect2i(Vector2i.ZERO, cell), Vector2i((index % 4) * cell.x, (index / 4) * cell.y))
			index += 1
	_check(sheet.save_png(out_dir.path_join("bear-pose-sheet.png")) == OK, "Captured the player-height bear pose sheet")
	pc.set_first_person(false)
	_pose(&"Idle", 0.0)
	_freeze_bear(false)


func _fight() -> void:
	# Pursuit: the live gait walks the bear in and commits to a swipe.
	_reset_fight(Vector3(0.0, 0.0, -4.4))
	var walked := false
	for frame in 150:
		await physics_frame
		walked = walked or (player.current_animation == Bear.WALK and bear.velocity.length() > 1.0)
		if player.current_animation == Bear.SWIPE:
			break
	_check(walked and player.current_animation == Bear.SWIPE, "Live pursuit plays the grounded walk and commits to a swipe")

	# Standing in front: one hit inside the contact window, with a hit-stop.
	_reset_fight(Vector3(0.0, 0.0, -1.95))
	var unguarded := await _take_swipe()
	_check(unguarded["hits"] == 1 and unguarded["time"] >= Bear.CONTACT_BEGIN - 0.02 and unguarded["time"] <= Bear.CONTACT_END + 0.06
		and unguarded["hitstop"], "A swipe that connects damages once at %.2f s inside the contact window and holds a hit-stop" % unguarded["time"])

	# The torch occupies the shield hand. Bring the held spear across
	# the incoming paw in combat look. X now kicks.
	_reset_fight(Vector3(0.0, 0.0, -1.95))
	var toggle_look: bool = not pc.is_mouse_look_active()
	if toggle_look:
		_press(preferences.get_keybind("combat_look"))
	_key(preferences.get_keybind("arm_right"), true)
	for frame in 8:
		Harness.drag_arm(self, Vector2(-13, 8))
		await physics_frame
	var guarded := await _take_swipe()
	_key(preferences.get_keybind("arm_right"), false)
	if toggle_look:
		_press(preferences.get_keybind("combat_look"))
	_check(guarded["hits"] == 1 and pc._chieftain_combat.guard_impact_kind == "GUARD"
		and guarded["damage"] < unguarded["damage"] * 0.8,
		"A held guard takes the swipe for %.1f of %.1f damage" % [guarded["damage"], unguarded["damage"]])

	# Circling: the bear tracks through the windup, then the commit locks its line and the paw misses.
	for view in ["third-person", "first-person"]:
		pc.set_first_person(view == "first-person")
		_reset_fight(Vector3(0.0, 0.0, -1.95))
		var circle := await _circle_swipe()
		_check(circle["turned"] >= 8.0 and circle["damage"] == 0.0 and circle["off_line"] >= 35.0,
			"%s circling: the bear tracks %.0f degrees in the windup, commits, and the paw misses %.0f degrees off its line"
			% [view.capitalize(), circle["turned"], circle["off_line"]])

	# Dodging: turning away in third person, backing off in first person.
	for view in ["third-person", "first-person"]:
		pc.set_first_person(view == "first-person")
		_reset_fight(Vector3(0.0, 0.0, -1.95))
		var dodge := await _dodge_swipe(view == "first-person")
		_check(dodge["damage"] == 0.0 and dodge["distance"] > Bear.SWIPE_REACH,
			"%s dodge clears the paw: no damage, %.2f m from the bear" % [view.capitalize(), dodge["distance"]])
	pc.set_first_person(false)

	# Ranged contact: a javelin flinches the bear in place; a javelin during a swipe does not cancel it.
	_reset_fight(Vector3(0.0, 0.0, -6.5))
	pc.set_first_person(true)
	_aim(ARENA + Vector3.UP * 0.8)
	var before: float = bear.hp
	_press(preferences.get_keybind("javelin"))
	var flinched := false
	var still := true
	for frame in 40:
		await physics_frame
		if player.current_animation == Bear.HIT:
			flinched = true
			still = still and bear.velocity.length() < 0.05
	_check(bear.hp < before and flinched and still, "A live javelin hits the bear, which flinches in place")
	for frame in 120:
		if pc._javelin_cd <= 0.0 and pc._javelin_time <= 0.0:
			break
		await physics_frame
	_reset_fight(Vector3(0.0, 0.0, -1.95))
	pc.cam_yaw = 0.0
	for frame in 10:
		await physics_frame
		if player.current_animation == Bear.SWIPE:
			break
	_aim(ARENA + Vector3.UP * 0.8)
	before = bear.hp
	_press(preferences.get_keybind("javelin"))
	# The throw has its own draw before release, so wait for the hit rather than a fixed frame count.
	for frame in 40:
		await physics_frame
		if bear.hp < before:
			break
	print("  javelin in swipe: hp %.1f -> %.1f, clip %s at %.2f" % [before, bear.hp, player.current_animation, player.current_animation_position])
	_check(bear.hp < before and player.current_animation == Bear.SWIPE, "A javelin during the swipe lands without cancelling the committed strike")
	await _steps(60)
	pc.set_first_person(false)

	# The offering waits for victory.
	_freeze_bear(true)
	_place(Layout.SHRINE + Vector3.UP * 0.035)
	await _steps(3)
	var flint: float = state.factions[0]["resources"]["flint"]
	_press(preferences.get_keybind("interact"))
	await _steps(2)
	_check(not cave.shrine_claimed and state.factions[0]["resources"]["flint"] == flint, "The offering stays sealed while the guardian lives")
	_freeze_bear(false)

	# Victory: the death clip plays out and holds on the flank, and the return passage lights.
	_reset_fight(Vector3(0.0, 0.0, -4.0))
	bear.take_damage(bear.max_hp * 5.0, leader, 0)
	var died := false
	for frame in 70:
		await physics_frame
		died = died or player.current_animation == Bear.DEATH
	var dead := _feet_y()
	print("  death: played %s dead %s clip %s at %.2f paws %s" % [died, bear.is_dead, player.current_animation, player.current_animation_position, dead])
	_check(died and bear.is_dead and dead.y - dead.x >= 0.3, "The guardian plays its death clip and holds the pose on its flank")
	_check(cave.defeated_encounters.has(cave.SHRINE_BOSS_ID) and cave._interior.get_node("ShrineReturnLight").visible
		and not cave._interior.find_child("Seal", true, false).visible, "Victory unseals the return passage and lights its far end")
	_place(Layout.SHRINE + Vector3.UP * 0.035)
	await _steps(3)
	_press(preferences.get_keybind("interact"))
	await _steps(2)
	_press(preferences.get_keybind("interact"))
	await _steps(2)
	_check(cave.shrine_claimed and state.factions[0]["resources"]["flint"] == flint + cave.SHRINE_FLINT_REWARD
		and not cave._interior.find_child("OfferingFlint", true, false).visible, "The offering is taken from the plinth exactly once")

	# The lit return passage: walk through the open gate and leave by Interact.
	var through := (Layout.SHORTCUT - Layout.SHORTCUT_GATE) * Vector3(1, 0, 1)
	through = through.normalized()
	_place(Layout.SHORTCUT_GATE - through * 2.6 + Vector3.UP * 0.04)
	await _steps(4)
	_check(cave.torch_lit, "The torch is still lit for the return passage")
	await _capture_view("return-passage-lit", Layout.SHORTCUT + Vector3.UP * 1.2)
	_check(await _walk(Layout.SHORTCUT, false), "The lit return passage walks through the open gate")
	_press(preferences.get_keybind("interact"))
	await _steps(12)
	var arrival: Vector3 = cave.safe_exterior_arrival()
	_check(not cave.is_active() and leader.get_equipped_offhand_id() == "WOOD_SHIELD"
		and Vector2(leader.global_position.x - arrival.x, leader.global_position.z - arrival.z).length() < 0.8,
		"The shortcut returns to the Hollow Jaw mouth with the parked shield")


## Holds still in front of a swipe and records damage, the clip time of the hit and the hit-stop.
func _take_swipe() -> Dictionary:
	var started := false
	for frame in 20:
		await physics_frame
		if player.current_animation == Bear.SWIPE:
			started = true
			break
	var hp: float = leader.hp
	var result := {"hits": 0, "time": -1.0, "damage": 0.0, "hitstop": false}
	for frame in 100:
		_face_bear()
		await physics_frame
		if leader.hp < hp:
			result["hits"] += 1
			result["damage"] += hp - leader.hp
			result["time"] = player.current_animation_position if player.current_animation == Bear.SWIPE else -1.0
			result["hitstop"] = float(bear.get_meta("shrine_hitstop", 0.0)) > 0.0
			hp = leader.hp
	if not started:
		result["hits"] = -1
	return result


## Walks a tangent around the bear through live movement keys from the moment its swipe starts.
func _circle_swipe() -> Dictionary:
	for frame in 20:
		await physics_frame
		if player.current_animation == Bear.SWIPE:
			break
	var start_yaw := bear.rotation.y
	var committed_yaw := start_yaw
	var hp: float = leader.hp
	var off_line := 0.0
	_key(KEY_W, true)
	for frame in 70:
		var offset := leader.global_position - bear.global_position
		var tangent := Vector2(offset.x, offset.z).orthogonal().normalized()
		pc.cam_yaw = rad_to_deg(atan2(-tangent.x, -tangent.y))
		await physics_frame
		if player.current_animation != Bear.SWIPE:
			break
		var time := player.current_animation_position
		if time <= Bear.WINDUP_END:
			committed_yaw = bear.rotation.y
		if time >= Bear.CONTACT_BEGIN and time <= Bear.CONTACT_END:
			var to_leader := leader.global_position - bear.global_position
			var facing := -bear.global_basis.z
			off_line = maxf(off_line, absf(rad_to_deg(Vector2(facing.x, facing.z).angle_to(Vector2(to_leader.x, to_leader.z)))))
		if time > Bear.CONTACT_END + 0.05:
			break
	_key(KEY_W, false)
	await _steps(3)
	return {"turned": absf(rad_to_deg(angle_difference(start_yaw, committed_yaw))), "damage": hp - leader.hp, "off_line": off_line}


func _dodge_swipe(backpedal: bool) -> Dictionary:
	for frame in 20:
		await physics_frame
		if player.current_animation == Bear.SWIPE:
			break
	# React a beat into the windup, the way a player reads the rear-up.
	await _steps(12)
	var hp: float = leader.hp
	var away := leader.global_position - bear.global_position
	var heading := rad_to_deg(atan2(-away.x, -away.z))
	var key := KEY_S if backpedal else KEY_W
	_key(key, true)
	for frame in 50:
		pc.cam_yaw = heading + (180.0 if backpedal else 0.0)
		await physics_frame
	_key(key, false)
	await _steps(3)
	return {"damage": hp - leader.hp, "distance": Vector2(leader.global_position.x - bear.global_position.x,
		leader.global_position.z - bear.global_position.z).length()}


func _reset_fight(offset: Vector3) -> void:
	_freeze_bear(false)
	var boss: Script = load("res://scripts/core/boss_mechanics.gd")
	boss.stop(bear)
	bear.set_meta("shrine_swiped", false)
	bear.global_position = origin + ARENA
	bear.rotation.y = 0.0
	bear.velocity = Vector3.ZERO
	bear.set("_knockback_vel", Vector3.ZERO)
	bear.set_meta("cave_attack_cd", 0.0)
	bear.set_meta("cave_hit_anim_remaining", 0.0)
	bear.set_meta("shrine_hitstop", 0.0)
	player.speed_scale = 1.0
	player.play(&"Idle")
	state.spatial_index.update_wildlife(bear)
	leader.hp = leader.max_hp
	_place(ARENA + offset + Vector3(0.0, 0.002, 0.0))
	_face_bear()


func _face_bear() -> void:
	var offset := bear.global_position - leader.global_position
	pc.cam_yaw = rad_to_deg(atan2(-offset.x, -offset.z))
	leader.rotation.y = atan2(-offset.x, -offset.z)


## Freezes the guardian's behaviour while its animation player and skeleton keep drawing a held pose.
func _freeze_bear(frozen: bool) -> void:
	bear.process_mode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT
	var rig: Skeleton3D = bear.cave_skeleton
	var mode := Node.PROCESS_MODE_ALWAYS if frozen else Node.PROCESS_MODE_INHERIT
	player.process_mode = mode
	if is_instance_valid(rig):
		rig.process_mode = mode
	player.speed_scale = 0.0 if frozen else 1.0


func _pose(clip: StringName, time: float) -> void:
	player.play(clip, 0.0)
	player.seek(time, true)
	var rig: Skeleton3D = bear.cave_skeleton
	rig.force_update_all_bone_transforms()


func _paw_local() -> Vector3:
	return bear.global_transform.affine_inverse() * Bear._paw_tip(bear)


func _bone_y(bone: String) -> float:
	var rig: Skeleton3D = bear.cave_skeleton
	return rig.to_global(rig.get_bone_global_pose(rig.find_bone(bone)).origin).y - bear.global_position.y


## Lowest and highest paw above the bear's floor.
func _feet_y() -> Vector2:
	var span := Vector2(INF, -INF)
	for foot: String in FEET:
		var y := _bone_y(foot) + bear.global_position.y - origin.y - Layout.floor_y(Vector2(bear.global_position.x - origin.x, bear.global_position.z - origin.z))
		span = Vector2(minf(span.x, y), maxf(span.y, y))
	return span


func _aim(target_local: Vector3) -> void:
	var direction := origin + target_local - leader.global_position
	pc.cam_yaw = rad_to_deg(atan2(-direction.x, -direction.z))
	pc.fp_pitch = rad_to_deg(atan2(direction.y - leader.get_eye_height(), Vector2(direction.x, direction.z).length()))
	leader.rotation.y = atan2(-direction.x, -direction.z)


## Walks to a local target with the live movement keys. Rejects stalls and floor mismatches.
func _walk(target_local: Vector3, backpedal: bool) -> bool:
	var key := KEY_S if backpedal else KEY_W
	_key(key, true)
	var reached := false
	var history: Array[Vector2] = []
	var grounded := true
	for frame in 600:
		var at := leader.global_position - origin
		var offset := Vector2(target_local.x - at.x, target_local.z - at.z)
		pc.cam_yaw = rad_to_deg(atan2(-offset.x, -offset.y)) + (180.0 if backpedal else 0.0)
		await physics_frame
		at = leader.global_position - origin
		var xz := Vector2(at.x, at.z)
		history.append(xz)
		grounded = grounded and absf(at.y - Layout.floor_y(xz)) <= 0.12
		if xz.distance_to(Vector2(target_local.x, target_local.z)) <= 0.35:
			reached = true
			break
		if history.size() > 30 and history[history.size() - 31].distance_to(xz) < 0.2:
			break
	_key(key, false)
	leader.velocity = Vector3.ZERO
	await _steps(3)
	if not reached or not grounded:
		print("  walk to %s: reached=%s grounded=%s at=%s" % [target_local, reached, grounded, leader.global_position - origin])
	return reached and grounded


func _view(label: String, target_local: Vector3, first: bool) -> void:
	pc.set_first_person(first)
	_aim(target_local)
	pc.cam_pitch = 19.0
	pc.target_cam_distance = 6.5
	await _steps(2)
	var image := await _frame(target_local)
	var from: Vector3 = leader.global_position + Vector3.UP * 0.4 if first else pc.camera_pivot.global_position
	_check(cave.rock_hit(from, (pc.camera as Camera3D).global_position).is_empty(), label + " has clear camera space")
	_check(image.save_png(out_dir.path_join(label + ".png")) == OK, "Captured " + label)


func _capture_view(label: String, target_local: Vector3) -> void:
	if out_dir.is_empty():
		return
	await _view(label, target_local, true)
	pc.set_first_person(false)


func _frame(target_local: Vector3) -> Image:
	_aim(target_local)
	for frame in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _mean_luma(image: Image, rect: Rect2i) -> float:
	var total := 0.0
	for y in range(rect.position.y, rect.end.y, 4):
		for x in range(rect.position.x, rect.end.x, 4):
			total += image.get_pixel(x, y).get_luminance() * 255.0
	return total / float(ceili(rect.size.x / 4.0) * ceili(rect.size.y / 4.0))


func _wait_for_campaign() -> bool:
	var deadline := Time.get_ticks_msec() + 120000
	while title._launching and Time.get_ticks_msec() < deadline:
		await process_frame
	for frame in 8:
		await process_frame
	return not title._launching and state.game_active == true and is_instance_valid(state.get_faction_leader(0))


func _place(local: Vector3) -> void:
	cave._teleport(leader, origin + local, pc)


func _steps(count: int) -> void:
	for i in count:
		await physics_frame


func _press(key: Key) -> void:
	_key(key, true)
	_key(key, false)


func _key(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)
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
	if failures == 0:
		print("SHRINE ENCOUNTER VERIFICATION PASSED (%d checks)" % checks)
	else:
		push_error("SHRINE ENCOUNTER VERIFICATION FAILED (%d of %d failed)" % [failures, checks])
	quit(1 if failures else 0)
