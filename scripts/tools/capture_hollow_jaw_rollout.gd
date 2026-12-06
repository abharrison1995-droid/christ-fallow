extends SceneTree
## Matched Phase 4 and Phase 5 frames. This script also runs from the Phase 4 checkout.

const Layout = preload("res://scripts/systems/hollow_jaw_layout.gd")
const MOUTHS := ["hollow_bark_cave", "stonehand_cave", "hollow_jaw_bone_cave", "high_throat_bone_cave"]
const ROOMS := [
	["interior-threshold", Vector2(0, 51), Vector3(3, 2.25, 43)],
	["entrance-descent", Vector2(3, 43), Vector3(2, 1.45, 31)],
	["hall-approach", Vector2(0, 26.5), Vector3(-4, 1.2, 13)],
	["bone-hall", Vector2(-3, 19), Vector3(-7, 1.1, 4)],
	["alcove-passage", Vector2(22, 11.6), Vector3(30, 1.1, 9.6)],
	["deep-dweller-alcove", Vector2(34, 11), Vector3(42, 1.1, 11)],
	["south-bank", Vector2(-12.2, -9.2), Vector3(-12.4, 1, -21)],
	["flood-ford", Vector2(-14, -19), Vector3(-14, 1, -28)],
	["raised-shelf", Vector2(-5.5, -19), Vector3(-5.5, 2, -29)],
	["north-bank", Vector2(-12.9, -32.6), Vector3(-13.8, 1.1, -21)],
	["optional-squeeze", Vector2(-19.9, -11.1), Vector3(-20, 0.8, -19)],
	["alpha-den", Vector2(-11, -39.5), Vector3(-19, 1.1, -48)],
	["shrine-passage", Vector2(3.8, -51.2), Vector3(16.5, 1.3, -55)],
	["shrine-cavern", Vector2(20, -52), Vector3(40, 1.2, -59)],
	["return-passage", Vector2(59.1, -39.2), Vector3(55.5, 1.1, -42)],
]
# Actor, camera floor point, clip, and labeled Blender frames (one held frame precedes them on import).
const POSES := [
	["hall_hyena", Vector2(-7.8, 14.5), &"Snap", [["tell", 11], ["contact", 15], ["recovery", 23]]],
	["cave_lion_alpha", Vector2(-19, -43.8), &"Pounce", [["tell", 14], ["contact", 20], ["recovery", 30]]],
	["giant_bat", Vector2(-4, 9.4), &"Swoop", [["tell", 8], ["contact", 17], ["recovery", 25]]],
	["giant_bat", Vector2(-4, 9.4), &"TorchRecoil", [["torch-ward", 9]]],
	["salamander", Vector2(-14, -17.7), &"Crawl", [["stride-start", 0], ["stride-mid", 14]]],
]

var _state: Node
var _preferences: Node
var _leader: CharacterBody3D
var _controller: Node
var _cave: Node
var _out_dir := ""
var _captures := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out-dir="):
			_out_dir = argument.trim_prefix("--out-dir=")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/") \
			or FileAccess.file_exists("user://christ_fallow_save.json") or _out_dir.is_empty() \
			or not "--capture-review" in OS.get_cmdline_user_args():
		_fail("Use run-case.ps1 with --capture-review and an isolated empty save slot.")
		return
	_state = root.get_node("GameState")
	_preferences = root.get_node("Preferences")
	var title: Node = (load("res://scenes/ui/title_screen.tscn") as PackedScene).instantiate()
	root.add_child(title)
	await process_frame
	title._begin_campaign(false, "Ira", "Low Stone", GameData.Lineage.CRAG_BORN)
	var deadline := Time.get_ticks_msec() + 120000
	while title._launching and Time.get_ticks_msec() < deadline:
		await process_frame
	if not _state.game_active or not is_instance_valid(_state.get_faction_leader(0)):
		_fail("Campaign failed to load.")
		return
	_state.skip_awakening_guide()
	_leader = _state.get_faction_leader(0)
	_controller = _state.player_controller
	_cave = _state.world_node.cave_expedition
	_leader.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id": "WOOD_SHIELD"})
	await _capture_exteriors()
	if not await _enter_cave():
		_fail("Hollow Jaw refused Interact from its grounded return point.")
		return
	await _capture_rooms()
	if "--verify-material-fit" in OS.get_cmdline_user_args():
		_verify_material_fit()
	if "--encounter-poses" in OS.get_cmdline_user_args():
		await _capture_poses()
	if _failures == 0:
		print("HOLLOW JAW ROLLOUT CAPTURE VERIFICATION PASSED (%d frames)" % _captures)
	quit(0 if _failures == 0 else 1)


func _capture_exteriors() -> void:
	var nav: RefCounted = _state.get_overhaul_navigation()
	for id: String in MOUTHS:
		var mouth := _state.resources_container.get_node_or_null(id) as Node3D
		if mouth == null:
			print("FAIL Missing exterior " + id)
			_failures += 1
			continue
		var at := mouth.global_position
		_place(nav.ground(at + Vector3(0.5, 0, 13.5)) + Vector3.UP * 0.04)
		await _terrain_ready(at)
		for light: String in ["day", "night"]:
			_state.time_of_day = 13.0 if light == "day" else 1.0
			var aim: Vector3 = nav.ground(at + Vector3(0, 0, -1.5)) + Vector3.UP * 3.1
			await _capture_views(id + "-" + light, aim, 8.0)
	_state.time_of_day = 13.0


func _enter_cave() -> bool:
	_controller.set_first_person(false)
	var exterior: Vector3 = _cave.safe_exterior_arrival()
	_place(exterior + Vector3.UP * 0.04)
	await _terrain_ready(exterior)
	for frame in 250:
		await physics_frame
		if _cave.can_enter(_leader, _controller):
			break
	_press(_preferences.get_keybind("interact"))
	return _cave.is_active()


func _capture_rooms() -> void:
	for actor: Node in _state.wildlife_container.get_children():
		if actor.has_meta("cave_actor_id"):
			actor.set_physics_process(false)
	for room: Array in ROOMS:
		if room[0] == "flood-ford":
			_cave._room_state_visual("PUDDLED")
		var point: Vector2 = room[1]
		_place(Layout.ORIGIN + Vector3(point.x, Layout.floor_y(point) + 0.04, point.y))
		for light: String in ["lit", "unlit"]:
			if _cave.torch_lit != (light == "lit"):
				_press(_preferences.get_keybind("torch"))
			if _cave.torch_lit != (light == "lit"):
				print("FAIL Torch state before capturing " + str(room[0]))
				_failures += 1
			var aim: Vector3 = room[2]
			await _capture_views(str(room[0]) + "-" + light, Layout.ORIGIN + aim, 4.6)
		if room[0] == "flood-ford":
			_cave._room_state_visual("DRY")


func _capture_views(label: String, aim: Vector3, distance: float) -> void:
	for first: bool in [false, true]:
		var filename := label + ("-first-person" if first else "-third-person") + ".png"
		await _capture(filename, aim, first, distance)


func _verify_material_fit() -> void:
	var host: Node3D = _cave.get("_interior")
	var dressing: Script = load("res://scripts/systems/hollow_jaw_dressing.gd")
	var names: Array[String] = ["ExpeditionStone", "ExpeditionFloor", "HallStalagmites", "HallBoneCairn", "DenBones",
		"DenFallenStrata", "CaveInDebris", "FordBlockerVisual"]
	for row: Array in dressing.STRATA:
		names.append(str(row[0]))
	for row: Array in dressing.MURALS:
		names.append(str(row[0]).to_pascal_case() + "Mural")
	var stage: String = _cave.room_state
	_cave._room_state_visual("FLOODED")
	var worst := 0.0
	for visual: String in names:
		var collider := visual.trim_suffix("Visual") + "Collision"
		var gap := _stone_gap(host.get_node_or_null(visual), host.get_node_or_null(collider))
		if gap > 0.3:
			print("FAIL %s rock collider and visible stone differ by %.3f m" % [visual, gap])
			_failures += 1
		worst = maxf(worst, gap)
	_cave._room_state_visual(stage)
	print("Matched %d interior rock colliders to visible triangles (worst %.3f m)" % [names.size(), worst])


func _stone_gap(visual: Node3D, body: StaticBody3D) -> float:
	if visual == null or body == null or body.collision_layer & Layout.ROCK_LAYER == 0:
		return INF
	var collider := body.get_child(0) as CollisionShape3D
	var shape := collider.shape as ConcavePolygonShape3D
	if shape == null:
		return INF
	var visible_faces := PackedVector3Array()
	var meshes := visual.find_children("*", "MeshInstance3D", true, false)
	if visual is MeshInstance3D:
		meshes.append(visual)
	for mesh: MeshInstance3D in meshes:
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var to_collider := collider.global_transform.affine_inverse() * mesh.global_transform
		for vertex: Vector3 in mesh.mesh.get_faces():
			visible_faces.append(to_collider * vertex)
	var solid_faces := shape.get_faces()
	if visible_faces.is_empty() or visible_faces.size() != solid_faces.size():
		return INF
	var gap := 0.0
	for index in visible_faces.size():
		gap = maxf(gap, visible_faces[index].distance_to(solid_faces[index]))
	return gap


func _capture_poses() -> void:
	if DirAccess.make_dir_recursive_absolute(_out_dir.path_join("encounters")) != OK:
		print("FAIL Could not create the encounter capture folder")
		_failures += 1
		return
	if not _cave.torch_lit:
		_press(_preferences.get_keybind("torch"))
	var host: Node3D = _cave.get("_interior")
	for label: Label3D in host.find_children("*", "Label3D", true, false):
		label.hide()
	for entry: Array in POSES:
		var actor_id: String = entry[0]
		var actor: Node3D = _cave._find_cave_actor(actor_id)
		var clip: StringName = entry[2]
		var player: AnimationPlayer = actor.get("_bite_player") if is_instance_valid(actor) else null
		if player == null or not player.has_animation(clip):
			print("FAIL Missing pose animation %s for %s" % [clip, actor_id])
			_failures += 1
			continue
		var point: Vector2 = entry[1]
		_place(Layout.ORIGIN + Vector3(point.x, Layout.floor_y(point) + 0.04, point.y))
		var home: Vector3 = actor.get("home_pos")
		actor.global_position = home
		var offset := _leader.global_position - home
		actor.rotation.y = atan2(-offset.x, -offset.z) + deg_to_rad(36.0)
		_state.spatial_index.update_wildlife(actor)
		for pose: Array in entry[3]:
			if actor_id == "giant_bat":
				actor.global_position.y = Layout.ORIGIN.y + float({"tell": 4.9, "contact": 1.45, "recovery": 3.4, "torch-ward": 3.8}[pose[0]])
			if actor_id == "salamander":
				_cave._room_state_visual("PUDDLED")
			player.play(clip)
			player.seek((float(pose[1]) + 1.0) / 24.0, true)
			player.pause()
			var focus := 0.24 if actor_id == "salamander" else (0.0 if actor_id == "giant_bat" else 0.85)
			await _capture("encounters/%s-%02d-%s.png" % [actor_id, int(pose[1]), pose[0]],
				actor.global_position + Vector3.UP * focus, true, 0.0)


func _capture(filename: String, aim: Vector3, first: bool, distance: float) -> void:
	_controller.set_first_person(first)
	_controller.camera_pivot.global_position = _leader.global_position + Vector3.UP * 1.4
	var direction := aim - _leader.global_position
	_controller.cam_yaw = rad_to_deg(atan2(-direction.x, -direction.z))
	_controller.cam_pitch = 12.0
	_controller.target_cam_distance = distance
	_controller.cam_distance = distance
	_controller.fp_pitch = rad_to_deg(atan2(direction.y - _leader.get_eye_height(), Vector2(direction.x, direction.z).length()))
	for frame in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(_out_dir.path_join(filename)) != OK:
		print("FAIL Could not save " + filename)
		_failures += 1
	else:
		_captures += 1


func _terrain_ready(at: Vector3) -> void:
	for frame in 250:
		await physics_frame
		if _state.world_node.landing_ready(at):
			return
	print("FAIL World terrain did not stream for " + str(at))
	_failures += 1


func _place(at: Vector3) -> void:
	_cave._teleport(_leader, at, _controller)


func _press(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func _fail(message: String) -> void:
	print("FAIL " + message)
	quit(1)
