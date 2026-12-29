extends SceneTree
## Isolated fitting review. Never replace a live campaign building with the staged GLB.
const Data = preload("res://scripts/core/game_data.gd")
const Arena = preload("res://scripts/systems/grand_arena.gd")
# Only the two owner-approved external assemblies use the revised authored cap.
const GALLERY_TIERS := {
	"56b9df8277558b0c63e3c25da0af287f5a65e71a0fb1493c6840969bc36a0380": 1,
	"6b0c073322bbec7c79348e9b346ba11470d5c8f0879ee857fcf0cbfc7a0fc146": 2,
}
const FIT_LAYER := 1 << 30
const STATES := ["Intact", "Damaged", "Critical", "Rubble"]
var failed := false
var cam: Camera3D
var center := Vector3.ZERO
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error("FAIL " + label)
	else:
		print("PASS ", label)


func _run() -> void:
	var path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			out = arg.trim_prefix("--out-dir=")
		if arg.begins_with("--arena="):
			path = arg.trim_prefix("--arena=")
	var doc := GLTFDocument.new()
	var gltf := GLTFState.new()
	if out.is_empty() or doc.append_from_file(path, gltf) != OK:
		push_error("FAIL Supply --arena=<staged GLB> and --out-dir=<captures>")
		quit(1)
		return
	var tier := int(GALLERY_TIERS.get(FileAccess.get_sha256(path), 0))
	var authored_cap := 2000 if tier > 0 else 1300
	var model := doc.generate_scene(gltf) as Node3D
	for stage in STATES:
		var part := model.get_node_or_null("Stage_" + stage) as Node3D
		if part == null:
			push_error("FAIL missing " + stage)
			quit(1)
			return
		var count := 0
		for mesh: MeshInstance3D in part.find_children("*", "MeshInstance3D", true, false):
			count += mesh.mesh.get_faces().size() / 3
		check(count > 0 and count <= authored_cap, "%s %d triangles" % [stage, count])
		if tier > 0:
			var index := STATES.find(stage)
			var seats := part.find_children("SpectatorSeat_*", "Node3D", true, false)
			var expected := [16, 16, 0, 0] if tier == 1 else [44, 36, 0, 0]
			check(seats.size() == expected[index], "%s gallery markers %d" % [stage, seats.size()])
			for marker in ["ChieftainSeat", "GalleryApproachNorth", "GalleryApproachSouth"]:
				var anchors := part.find_children(marker + "_*", "Node3D", true, false)
				check(anchors.size() == int(index < 2), stage + " " + marker)
		part.visible = stage == "Intact"
	var state := root.get_node("GameState")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	seed(48219)
	state.start_new_campaign("Kaelen", "Grand Arena Review", Data.Lineage.CRAG_BORN)
	state.skip_awakening_guide()
	state.time_of_day = 13.0
	for tick in 18:
		await physics_frame
	var camp: Vector3 = state.valley_layout.camp_position(0)
	var nav: RefCounted = state.get_overhaul_navigation()
	var best := INF
	for i in 48:
		var at := camp + Vector3.RIGHT.rotated(Vector3.UP, TAU*i/48) * 45
		var low := INF
		var high := -INF
		for x in range(-20, 21, 4):
			for z in range(-20, 21, 4):
				var ground: Vector3 = nav.ground(at + Vector3(x,0,z))
				low = minf(low, ground.y)
				high = maxf(high, ground.y)
		if high-low < best:
			center = Vector3(at.x, high + 0.48, at.z)
			best = high-low
	print("Site ", center, " relief ", best, " camp ", camp)
	var actors: Array[Node3D] = []
	for team in 2:
		for i in 7:
			var actor: Node3D = state.faction_controllers[team].spawn_colonist(center, Data.Lineage.CRAG_BORN,
				Data.Gender.MALE, Data.Role.WARRIOR, false, false, false, "Warrior", "", {})
			actor.equip_loadout("WAR_CLUB" if i == 0 else "STONE_SPEAR", "NONE")
			actors.append(actor)
	var guests: Array[Node3D] = []
	for i in 25:
		var guest: Node3D = state.faction_controllers[0].spawn_colonist(center, Data.Lineage.CRAG_BORN,
			i % 2, Data.Role.SHAMAN if i == 0 else Data.Role.FORAGER, false, false, false, "Guest", "", {})
		guests.append(guest)
	var mount: Node3D = state.world_node._spawn_animal("AZHDARCHID", center)
	for tick in 3:
		await physics_frame
	paused = true
	state.hud_controller.hide()
	state.hud_controller.get_world_prompts_overlay().hide()
	cam = Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	for actor in actors + guests:
		actor.hide()
	mount.hide()
	var adult := actors[0]
	adult.show()
	adult.global_position = center + Vector3(0,0,4.3)
	adult.rotation.y = PI
	check(not adult.is_child, "Adult scale reference")
	root.add_child(model)
	model.global_position = center
	var intact := model.get_node("Stage_Intact") as Node3D
	var arena := Arena.new()
	var shell := arena.mount(intact)
	# Hidden actors retain physics bodies during the paused fitting session.
	shell.collision_layer = FIT_LAYER
	await physics_frame
	await check_shell(arena, shell)
	if tier > 0:
		var space := shell.get_world_3d().direct_space_state
		for marker in ["ChieftainSeat_0", "GalleryApproachNorth_0", "GalleryApproachSouth_0"]:
			var anchor := intact.find_child(marker, true, false) as Node3D
			if anchor == null:
				continue
			var at := anchor.global_position
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2, at + Vector3.DOWN * 6, FIT_LAYER))
			print("SUPPORT ", marker, " marker=", at - center, " shell=", hit.position - center if not hit.is_empty() else "none")
	shell.collision_layer = 1
	await shot("03-after", Vector3(28,26,36), Vector3.UP, 52)
	await shot("04-pit", Vector3(-9,2,8), Vector3(2,2,-6), 68)
	adult.global_position = center + Vector3(0,0,14)
	arena.set_open("South", true)
	await shot("05-entrance", Vector3(3,3.4,28), Vector3(0,2.6,15), 51)
	arena.set_open("South", false)
	for i in guests.size():
		var guest := guests[i]
		var angle := (i % 2 * PI) + 1.0 + 0.103 * floori(i / 2.0)
		guest.global_position = center + Vector3.BACK.rotated(Vector3.UP, angle)*18 + Vector3.UP*2.62
		if i == 0:
			guest.global_position = center + Vector3(17.3,3.45,0)
		elif guest.global_position.x > center.x + 16 and absf(guest.global_position.z - center.z)<4:
			continue
		guest.rotation.y = angle if i != 0 else PI/2
		guest.show()
	for i in actors.size():
		var member := actors[i]
		var rank := i % 7
		var side := 1 if i < 7 else -1
		member.global_position = center + Vector3(0 if rank == 0 else (rank-3.5)*1.9,0,side*(6 if rank==0 else 9))
		member.rotation.y = 0 if side == 1 else PI
		member.show()
	if tier > 0:
		var throne := intact.find_child("ChieftainSeat_0", true, false) as Node3D
		if throne != null:
			var eye := throne.global_position - center + Vector3.UP * 0.85
			await shot("06-throne-obstructed", eye, Vector3.UP, 70)
			# Guest zero is the historical standing gallery reference.
			guests[0].hide()
			await shot("06-throne-view", eye, Vector3.UP, 70)
			guests[0].show()
	await shot("06-squads", Vector3(-31,23,3), Vector3.UP, 59)
	await shot("07-lead", Vector3(1.75,1.38,-2), Vector3(0,1.7,8), 52)
	await shot("07-rivals", Vector3(-1.75,1.38,2), Vector3(0,1.7,-8), 52)
	await shot("07-gallery", Vector3(7,3,3), Vector3(17.3,4.1,0), 47)
	for member in actors:
		member.hide()
	adult.show()
	adult.global_position = center + Vector3(2,0,1)
	adult.rotation.y = PI
	mount.global_position = center
	mount.rotation.y = PI
	mount.show()
	await shot("08-landing", Vector3(7,3.7,11), Vector3.UP*2, 55)
	mount.hide()
	for guest in guests:
		guest.hide()
	for stage in STATES:
		for part in model.get_children():
			part.visible = part.name == "Stage_" + stage
		await shot(stage, Vector3(-30,29,30), Vector3.UP, 52)
	paused = false
	for child in [cam, model]:
		root.remove_child(child)
		child.queue_free()
	state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await process_frame
	if not failed:
		print("Q3A FITTING VERIFICATION PASSED")
	quit(int(failed))


func shot(label: String, offset: Vector3, aim: Vector3, lens: float) -> void:
	cam.fov = lens
	cam.global_position = center + offset
	cam.look_at(center + aim)
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	check(frame.get_size() == Vector2i(1600,900) and frame.save_png(out.path_join(label+".png")) == OK, label)


func check_shell(arena: RefCounted, shell: StaticBody3D) -> void:
	var space := shell.get_world_3d().direct_space_state
	var origin := center + Vector3.UP
	var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, center + Vector3.DOWN, FIT_LAYER))
	check(floor_hit.get("collider") == shell and floor_hit.position.distance_to(center) < 0.01, "Floor at actor height")
	var sealed := true
	for i in Arena.SECTORS * 4:
		var end := origin + Vector3.BACK.rotated(Vector3.UP, i * Arena.STEP / 4) * 22
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, end, FIT_LAYER))
		if hit.get("collider") != shell or origin.distance_to(hit.position) < 15.95:
			sealed = false
			print("Boundary ", i, " ", hit)
	check(sealed, "96 solid wall and seam probes with both gates shut")
	for side in ["South", "North"]:
		arena.set_open(side, true)
		await physics_frame
		var dir := Vector3.BACK if side == "South" else Vector3.FORWARD
		var open := space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, origin + dir*22, FIT_LAYER))
		var closed := space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, origin - dir*22, FIT_LAYER))
		check(open.is_empty() and closed.get("collider") == shell, side + " gate opens independently")
		arena.set_open(side, false)
		await physics_frame
	var sky := space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, origin + Vector3.UP*30, FIT_LAYER))
	check(sky.is_empty(), "Open landing axis")
