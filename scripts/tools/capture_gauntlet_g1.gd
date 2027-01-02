extends "res://scripts/tools/verify_q3c.gd"
## Diagnostic silent capture of actual native input and real result, no injected damage. Separate from timing qualification.
var mode: Script
var _f:=0
var _sample:=0
var _tag:=""

func _capture_frame(force:=false)->void:
	_sample+=1
	if not force and _sample%5!=0:return
	if _out.is_empty():return
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	var code:=im.save_png(_out.path_join("%s-%04d.png"%[_tag,_f]))
	if code!=OK:print("G1 capture write error ",code)
	_f+=1

func _exercise() -> void:
	mode = load("res://scripts/core/gauntlet_review.gd")
	press(_shell._title, "Start")
	await frames(6)
	var baseline := "--gauntlet-baseline-contact" in OS.get_cmdline_user_args()
	if baseline:
		# Same native title practice sandbox but no Gauntlet marker or adjudication.
		_shell._begin_custom_battle({"sandbox": mode.setup().sandbox, "seed": mode.SEED})
	else:
		press(_shell._title, "Gauntlet")
		await frames(3)
		press(_shell._page, "Enter the ring")
	await wait_launch()
	if not check(_game.is_testing_combat() and mode.active(_game) != baseline and _game.arena_bout.opponent_nodes.size() == 1, "Actual title practice route enters single duel; baseline=" + str(baseline)):
		return
	var hero: Node = _game.get_faction_leader(0)
	var rival: Node = _game.arena_bout.opponent_nodes[0]
	var pc: Node = _game.player_controller
	var combat: RefCounted = pc._chieftain_combat
	if not check(pc.physical_melee_enabled, "Native physical combat enabled"):
		return
	# Keep the target still for repeatable contact and misses. Actual hit shapes/damage remain native.
	rival.set_physics_process(false)
	# Matched relative local frame interval after loading. No capture or forced target input during sample.
	var intervals:Array[float]=[]
	for tick in range(120):
		var t0:=Time.get_ticks_usec()
		await process_frame
		intervals.append(float(Time.get_ticks_usec()-t0)/1000.0)
	intervals.sort()
	print("G1 LOCAL FRAME MS baseline=",baseline," median=",intervals[60]," p95=",intervals[113])
	var site: Vector3 = _game.arena_bout.arena_pos
	# All deliberate misses precede any accepted hit so transient hit feedback cannot contaminate them.
	for distance in [4.0, 0.74]:
		for fp in [true, false]:
			var tag := "FP" if fp else "TP"
			var desired_hit: bool = distance < 1.0
			_tag=tag+("-close" if desired_hit else "-miss")
			_f=0
			_sample=0
			Harness.arm(self, false)
			pc.reset_cooldowns()
			pc.set_first_person(fp)
			pc._fp_viewmodel.reset_pose()
			pc.third_person_combat_look = not fp
			pc._first_person_cursor = false
			pc._look_needs_resume = false
			pc.cam_distance = 4.2
			pc.target_cam_distance = 4.2
			pc.cam_pitch = 14.0
			pc.cam_yaw = 0.0
			pc.fp_pitch = -12.0 if fp else 0.0
			hero.global_position = site
			hero.velocity = Vector3.ZERO
			hero.rotation.y = 0.0
			_game.spatial_index.update_unit(hero)
			rival.hp = rival.max_hp
			rival.combat_wounds.clear()
			rival._knockback_vel = Vector3.ZERO
			rival._stagger_remaining = 0.0
			rival.velocity = Vector3.ZERO
			rival.global_position = site + Vector3.FORWARD * float(distance)
			rival.rotation.y = PI
			_game.spatial_index.update_unit(rival)
			pc.camera_pivot.global_position = site + Vector3.UP * 1.4
			pc._update_camera(0.0)
			pc._refresh_look_hud()
			pc.sync_mouse_capture()
			for i in range(16):
				await physics_frame
			print("G1 PLACEMENT ", tag, " hero=", hero.global_position, " rival=", rival.global_position, " camera=", pc.camera.global_position, " camera_forward=", -pc.camera.global_basis.z)
			var hp0: float = rival.hp
			Harness.arm(self, true)
			await physics_frame
			if not check(combat.solid != null and combat.solid.is_arm_active(1), tag + " actual native solid arm initialized"):
				return
			combat.solid.reset_metrics()
			combat.solid.reset_aim()
			for i in range(20):
				await physics_frame
				await _capture_frame()
			check(is_equal_approx(rival.hp, hp0) and combat.solid.hit_count == 0, tag + " still hold no damage")
			check(combat.solid.is_arm_active(1), tag + " actual RMB arm active")
			# Same hold, chamber and sweep used by existing K1b fists showcase.
			if not fp:
				for i in range(8):
					Harness.drag_arm(self, Vector2(14, 0))
					await physics_frame
					await _capture_frame()
			var peak := 0.0
			for i in range(12 if fp else 16):
				Harness.drag_arm(self, Vector2(-3, -14) if fp else Vector2(-24, -4))
				await physics_frame
				await _capture_frame()
				peak = maxf(peak, combat.solid.stroke_speed[1])
				if combat.solid.hit_count > 0:
					break
			await _capture_frame(true)
			var final_tip: Vector3 = combat.solid.world_tip[1]
			var dmg: float = hp0 - rival.hp
			var count: int = combat.solid.hit_count
			print("G1 CONTACT ", tag, " distance=", distance, " hp_delta=", dmg, " count=", count, " peak=", peak, " speed=", combat.solid.last_head_speed, " band=",combat.solid.last_band," stop=",combat.solid.last_stop_kind," gap=",hero.global_position.distance_to(rival.global_position)," tip=",final_tip)
			await screenshot("g1-contact-"+tag+ ("-hit" if desired_hit else "-miss"))
			Harness.arm(self, false)
			for i in range(20):
				await physics_frame
				await _capture_frame()
			check((dmg > 0.0 and count == 1) if desired_hit else (is_equal_approx(dmg, 0.0) and count == 0), tag + (" native physical registered contact once" if desired_hit else " matched deliberate miss no damage"))
			check(not combat.solid.any_active(), tag + " releases arm authority")
			check(is_equal_approx(hp0-rival.hp,dmg) and combat.solid.hit_count==count, tag + " receiver HP and hit count unchanged through release settlement")
	_shell._battle_session.return_to_title()
	await frames(10)
	check(not _game.game_active and not FileAccess.file_exists(_game.CAMPAIGN_SAVE_PATH), "Contact session leaves clean isolated campaign slot")
