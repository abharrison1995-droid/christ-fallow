extends SceneTree
## Matched real campaign mount/dismount and live visual pipeline. Test travel
## animation via controlled speed samples; flight phase samples are staged,
## not evidence of manual controller flight.
const Fit = preload("res://scripts/entities/mount_rider_fit.gd")
const Harness = preload("res://scripts/tools/verify_harness.gd")
var checks := 0
var failures := 0
var state: Node
var main: Node
var pilot := false

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> bool:
	checks += 1
	if ok:
		print("PASS ", label)
	else:
		failures += 1
		print("FAIL ", label)
	return ok

func _region_point(kind: String, near: Vector3) -> Vector3:
	var extent: float = state.valley_layout.unit_half_extent
	var src: RefCounted = state.valley_layout.source
	var nav: RefCounted = state.get_overhaul_navigation()
	if kind == "local":
		return near
	for z in range(-int(extent)+80, int(extent)-80, 80):
		for x in range(-int(extent)+80, int(extent)-80, 80):
			var at := Vector3(x, 0.0, z)
			var region: String = src.region_at(Vector2(x,z))
			if (kind == "iron" and region in ["ridge","peaks"]) or (kind == "red" and region in ["badlands","canyon"]):
				at = state.ground_for_overhaul(at)
				if not nav.is_cell_blocked(nav.world_to_cell(at)):
					return at
	return Vector3.INF

func _run() -> void:
	pilot = Fit.LEGACY_FLAG not in OS.get_cmdline_user_args()
	if not check(Harness.isolated_user_data() and RenderingServer.get_rendering_device() != null, "Isolated Forward+ sandbox"):
		quit(1)
		return
	state = root.get_node("GameState")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	state.start_new_campaign("Fit", "Mounted QA", GameData.Lineage.CRAG_BORN)
	await physics_frame
	state.factions[0]["level"] = 30
	var leader: CharacterBody3D = state.get_faction_leader(0)
	var controller: Node = state.player_controller
	if not check(is_instance_valid(leader) and is_instance_valid(controller), "Real campaign leader and player controller"):
		quit(1)
		return
	var start: Vector3 = leader.global_position
	var rows := [
		["DEER", "deer","local"],["BOAR","tusked_boar","local"],
		["MAMMOTH","mammoth","local"],["AZHDARCHID","azhdarchid","local"],["TERATORN","teratorn","local"],
		["TRICERATOPS","triceratops_ochrefrill","local"],["TRICERATOPS","triceratops_ironfrill","iron"],["TRICERATOPS","triceratops_redshield","red"]]
	for row: Array in rows:
		var kind: String = row[0]
		var slug: String = row[1]
		var at := _region_point(row[2], start)
		if not check(at != Vector3.INF, slug + " region point"):
			continue
		var animal: CharacterBody3D = state.world_node._spawn_animal(kind, at)
		animal.domesticate(0, at)
		animal.training_feeds = 100
		animal.set_physics_process(false)
		leader.set_physics_process(false)
		controller.set_physics_process(false)
		controller._mount_livestock(animal, true)
		await process_frame
		check(leader._mounted and animal.rider_unit_id == leader.unit_id, slug + " real mount entry")
		var profile: Dictionary = animal.get_meta("mount_rider_fit", {})
		check((not profile.is_empty()) == pilot, slug + " exact pilot selection")
		if pilot:
			check(str(animal._visual_root.get_meta("mount_fit_slug","")) == slug and animal._seat_bone >= 0, slug + " matched source and animated Body seat")
		var saddle: Node3D = animal._animal_pivot.get_node_or_null("Saddle")
		if kind != "MAMMOTH":
			check(saddle != null and saddle.is_visible_in_tree(), slug + " saddle present")
			if saddle != null and pilot:
				check(saddle.scene_file_path == profile.get("saddle", ""), slug + " reviewed tack path")
		var peak_seat := 0.0
		var peak_hip := 0.0
		var valid := true
		var legs := true
		var rig: Node = leader._skinned_trial
		for speed: float in [0.0, animal.move_speed * 0.5, animal.move_speed]:
			for tick in range(12):
				animal.sync_ridden_transform(leader, Vector3(0,0,speed), 1.0/60.0)
				leader._update_procedural_animation(1.0/60.0)
				if rig != null and rig._skeleton != null:
					var sk: Skeleton3D = rig._skeleton
					sk.force_update_all_bone_transforms()
					var hip := sk.find_bone("Hips")
					var hp := sk.to_global(sk.get_bone_global_pose(hip).origin)
					var seat: Vector3 = leader.to_global(leader._rider_seat)
					peak_hip = maxf(peak_hip, hp.distance_to(seat))
					for name in ["UpperLeg.L","UpperLeg.R","LowerLeg.L","LowerLeg.R","Foot.L","Foot.R"]:
						var b := sk.find_bone(name)
						legs = legs and b >= 0 and sk.get_bone_global_pose(b).origin.is_finite()
				if saddle != null:
					var seat: Vector3 = leader.to_global(leader._rider_seat)
					peak_seat = maxf(peak_seat, saddle.global_position.distance_to(seat))
					valid = valid and saddle.global_transform.is_finite()
		check(legs and rig != null, slug + " finite six leg joints through live pose")
		check(valid and peak_seat < 0.18 and peak_hip < 0.25, "%s shared seat and hip (%.4f / %.4f m)" % [slug,peak_seat,peak_hip])
		if animal.flight != null:
			animal.flight.phase = 2
			animal.sync_ridden_transform(leader, Vector3(0,0,5), 1.0/60.0)
			leader._update_procedural_animation(1.0/60.0)
			if pilot:
				check(leader.get_meta("rider_fit_pose",[]) == profile.air_pose, slug + " staged airborne tuck")
			animal.flight.phase = 0
			animal.sync_ridden_transform(leader, Vector3.ZERO,0.0)
		controller.dismount_from(animal)
		check(not leader._mounted and not leader.has_meta("rider_fit_pose") and animal.rider_unit_id == 0, slug + " dismount clears pose")
		animal.queue_free()
		await process_frame
	leader.set_physics_process(true)
	controller.set_physics_process(true)
	state.end_campaign()
	main.queue_free()
	await process_frame
	print("MOUNT RIDER FIT VERIFICATION %s (%d/%d checks)" % ["PASSED" if failures == 0 else "FAILED", checks-failures,checks])
	quit(0 if failures == 0 else 1)
