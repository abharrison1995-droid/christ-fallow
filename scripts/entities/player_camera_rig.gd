extends RefCounted
## Command camera, first-person viewmodel, and Arena spectator view.

const FirstPersonViewmodel = preload("res://scripts/entities/first_person_viewmodel.gd")
const OverhaulMotion = preload("res://scripts/core/overhaul_ground_motion.gd")
const Mobility = preload("res://scripts/entities/combat_mobility.gd")
const PhysicalHaft = preload("res://scripts/entities/physical_haft.gd")
const WeaponGeometry = preload("res://scripts/entities/weapon_geometry.gd")
const COMBAT_SHOULDER_M := 0.85


static func set_arena_spectate(controller: Node, enabled: bool, center: Vector3 = Vector3.ZERO) -> void:
	if not enabled:
		controller.is_spectating_arena = false
		controller.arena_spectate_center = Vector3.ZERO
		controller._refresh_look_hud()
		return
	if not (GameState.is_arena_bout_active() or GameState.spectating_battle()) or not controller._has_live_leader() or controller.camera == null:
		return
	controller.is_spectating_arena = true
	controller.interrupt_leader_attack()
	controller.arena_spectate_center = center if center != Vector3.ZERO else GameState.arena_bout["arena_pos"]
	if controller.is_first_person:
		_apply_first_person(controller, false, false)
	controller.target_cam_distance = maxf(controller.target_cam_distance, 13.5)
	controller.camera_pivot.global_position = _get_third_person_pivot(controller)
	_update_camera(controller, 0.0)
	controller._refresh_look_hud()


static func can_toggle_first_person(controller: Node) -> bool:
	return (controller.camera != null and controller._has_live_leader() and GameState.game_active
		and not GameState.campaign_finished and not GameState.is_paused and not controller._world_input_blocked())


static func toggle_first_person(controller: Node) -> void:
	set_first_person(controller, not controller.is_first_person)


static func set_first_person(controller: Node, enabled: bool, from_scroll: bool = false) -> void:
	if controller.is_first_person == enabled or not can_toggle_first_person(controller):
		return
	if enabled:
		set_arena_spectate(controller, false)
	_apply_first_person(controller, enabled, from_scroll)


static func _apply_first_person(controller: Node, enabled: bool, from_scroll: bool) -> void:
	controller.is_first_person = enabled
	controller._first_person_cursor = false
	controller._look_needs_resume = false
	controller._fp_bob_time = 0.0
	controller.interrupt_leader_attack()
	cancel_camera_drag(controller)
	controller._fp_viewmodel.reset_pose()
	controller.leader_unit.set_first_person_view(enabled)
	if controller == GameState.player_controller:
		GameState.ammo.sync_rack(controller.leader_unit, enabled)
	if controller.is_mounted():
		controller._mounted_animal.refresh_health_bar()
	if controller.is_first_person:
		controller._saved_third_person_dist = clampf(controller.target_cam_distance, 5.5, 42.0)
		controller.fp_pitch = -6.0
		controller.camera.fov = Preferences.get_value("fp_fov")
		controller.camera.near = 0.08
		GameState.push_log("First-person mouse look active. Press [%s] for the cursor." % Preferences.keybind_text("combat_look"), "info")
	else:
		controller._fp_viewmodel.hide()
		controller.camera.fov = 58.0
		controller.camera.near = 0.05
		controller.target_cam_distance = 5.5 if from_scroll else maxf(5.5, controller._saved_third_person_dist)
		controller.cam_distance = controller.target_cam_distance
		if controller.is_mounted():
			var seat: Vector3 = controller._mounted_animal.mount_profile["seat"]
			controller.cam_distance = maxf(controller.cam_distance, seat.y * 3.7)
		controller.camera_pivot.global_position = _get_third_person_pivot(controller)
		GameState.push_log("Third-Person POV restored.", "info")
	_update_camera(controller, 0.0)
	controller._refresh_look_hud()


static func rotate_first_person_view(controller: Node, yaw_delta_deg: float, pitch_delta_deg: float) -> void:
	if not controller.is_first_person or not controller._has_live_leader():
		return
	var old_pitch: float = controller.fp_pitch
	controller.cam_yaw += yaw_delta_deg
	controller.fp_pitch = clampf(controller.fp_pitch + pitch_delta_deg, -65.0, 70.0)
	if yaw_delta_deg == 0.0 and controller.fp_pitch == old_pitch:
		return
	var reduced_motion: bool = Preferences.get_value("reduced_motion") == true
	controller._fp_viewmodel.notify_look_delta(yaw_delta_deg, controller.fp_pitch - old_pitch, reduced_motion)
	_update_camera(controller, 0.0)


static func cancel_camera_drag(controller: Node) -> void:
	controller._rmb_dragging = false
	controller._rmb_drag_dist = 0.0
	if GameState.is_paused or controller._world_input_blocked():
		controller._chieftain_combat.cancel()


static func _update_camera(controller: Node, delta: float) -> void:
	var camera: Camera3D = controller.camera
	var camera_pivot: Node3D = controller.camera_pivot
	var leader_unit: CharacterBody3D = controller.leader_unit
	var fp_viewmodel: FirstPersonViewmodel = controller._fp_viewmodel
	var nav := GameState.get_overhaul_navigation()
	var cave: Node = controller._cave_expedition() if controller.has_method("_cave_expedition") else null
	var in_cave: bool = is_instance_valid(cave) and cave.is_active()
	if controller.is_first_person:
		var fov: float = Preferences.get_value("fp_fov")
		if not is_equal_approx(camera.fov, fov):
			camera.fov = fov
		var yaw_r := deg_to_rad(controller.cam_yaw)
		var horiz_fwd := Vector3(-sin(yaw_r), 0.0, -cos(yaw_r))
		var airborne: bool = controller.is_airborne()
		if not airborne:
			leader_unit.rotation.y = yaw_r
		var reduced_motion: bool = (Preferences.get_value("reduced_motion") == true)
		var horiz_speed := Vector2(leader_unit.velocity.x, leader_unit.velocity.z).length()
		var speed_ratio := horiz_speed / maxf(leader_unit.move_speed, 1.0)
		var mounted: bool = controller.is_mounted()
		var bob_y := 0.0
		if not reduced_motion and not mounted and speed_ratio > 0.05:
			controller._fp_bob_time += delta * lerpf(6.5, 11.0, clampf(speed_ratio, 0.0, 1.5))
			bob_y = sin(controller._fp_bob_time) * 0.045 * minf(speed_ratio, 1.3)
		var roll: float = sin(PI * clampf(controller._dash_timer / Mobility.ROLL_DURATION, 0.0, 1.0))
		var eye_h: float = leader_unit.get_eye_height() - roll * (0.16 if reduced_motion else 0.55)
		var fwd_offset := -0.24 if mounted else 0.14
		# The K1j guard sits close to the face. Keep the eye over the
		# shoulders throughout play, including button transitions.
		if controller.k1j_enabled and not mounted:
			var id: String = leader_unit.get_equipped_weapon_id()
			if id == "UNARMED" or PhysicalHaft.accepts(WeaponGeometry.spec_for(id)):
				fwd_offset = -0.04
		if mounted:
			var eye: Vector3 = controller._mounted_animal.mount_profile.get("fp_eye", Vector3.ZERO)
			eye_h += eye.y
			fwd_offset -= eye.z
		var eye_pos: Vector3 = leader_unit.global_position + Vector3(0.0, eye_h + bob_y, 0.0) + horiz_fwd * fwd_offset
		if is_instance_valid(leader_unit._physical_body) and controller.physical_melee_enabled:
			eye_pos = controller._physical_chief.eye(leader_unit._physical_body, eye_pos - Vector3.UP * bob_y, delta, reduced_motion)
		# Shift the actual eye behind the close guard. Preserve world-space contact
		# and stop short of walls instead of pulling the fist onto the screen.
		if controller.k1j_enabled and not mounted and leader_unit.get_equipped_weapon_id() == "UNARMED":
			var rear := eye_pos - horiz_fwd * 0.32
			var ray := PhysicsRayQueryParameters3D.create(eye_pos, rear, 3 | 16 | OverhaulMotion.CAMERA_OCCLUDER_LAYER, [leader_unit.get_rid()])
			var hit: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(ray)
			if in_cave:
				var rock: Dictionary = cave.rock_hit(eye_pos, rear)
				if not rock.is_empty() and (hit.is_empty() or eye_pos.distance_to(rock.position) < eye_pos.distance_to(hit.position)):
					hit = rock
			eye_pos = rear if hit.is_empty() else eye_pos - horiz_fwd * maxf(0.0, eye_pos.distance_to(hit.position) - 0.13)
		if nav != null and not in_cave:
			eye_pos.y = maxf(eye_pos.y, nav.ground(eye_pos).y + 0.20)
		camera_pivot.global_position = eye_pos
		camera.position = Vector3.ZERO
		var pitch_r := deg_to_rad(clampf(controller.fp_pitch, -65.0, 70.0))
		var cp := cos(pitch_r)
		var look_dir := Vector3(-sin(yaw_r) * cp, sin(pitch_r), -cos(yaw_r) * cp).normalized()
		camera.look_at(eye_pos + look_dir, Vector3.UP)
		if airborne:
			camera.rotate_object_local(Vector3.BACK, controller._mounted_animal.flight.camera_roll())
		elif roll > 0.0 and not reduced_motion:
			camera.rotate_object_local(Vector3.BACK, roll * 0.13)
		if not reduced_motion and not airborne and controller._chieftain_combat != null:
			var punch: float = controller._chieftain_combat.impact_recoil()
			if punch > 0.0:
				var punch_scale := 0.70 if controller._chieftain_combat.impact_kind == "GLANCE" else 1.0
				var k := minf(punch * punch_scale, 1.35)
				camera.position = camera.basis.z * (k * 0.012)
				camera.rotate_object_local(Vector3.RIGHT, deg_to_rad(k * 1.15))
				camera.rotate_object_local(Vector3.BACK, deg_to_rad(-k * 0.95 * controller._chieftain_combat.impact_side))
		if fp_viewmodel.has_stale_gear(leader_unit):
			fp_viewmodel.setup_for_leader(leader_unit)
			fp_viewmodel.set_torch_lit(in_cave and cave.torch_lit == true)
		if leader_unit.knocked_down:
			fp_viewmodel.hide()
			return
		fp_viewmodel.show()
		fp_viewmodel.update_viewmodel(delta, 0.0 if airborne else speed_ratio, mounted, controller.is_javelin_held(), reduced_motion,
			controller._chieftain_combat, airborne, roll)
		if controller.physical_melee_enabled and is_instance_valid(leader_unit._physical_body):
			fp_viewmodel.pose_grabs(leader_unit._physical_body, controller._physical_chief)
		if in_cave and not mounted and not controller.held_shot.active():
			fp_viewmodel.clear_cave_wall(cave, controller._chieftain_combat.solid)
		if controller.held_shot.active():
			fp_viewmodel.pose_held_shot(controller.held_shot)
		fp_viewmodel.pose_hunting_bow(-1.0 if airborne else leader_unit.bow_draw_ratio,
			leader_unit.bow_recoil_time / FirstPersonViewmodel.BowPose.RECOIL_SECONDS)
		return

	var distance: float = controller.target_cam_distance
	var low_boom := false
	var immediate_limit := 0.0
	if in_cave:
		var cave_limit: float = cave.third_person_boom_limit(leader_unit.global_position) if cave.has_method("third_person_boom_limit") else 6.5
		distance = minf(distance, cave_limit)
		low_boom = cave_limit < 5.5
		if cave.has_method("opening_mouth_camera_limit"):
			immediate_limit = cave.opening_mouth_camera_limit(leader_unit.global_position)
	if controller.is_spectating_arena:
		distance = maxf(distance, 32.0)
	elif controller.is_mounted():
		var seat: Vector3 = controller._mounted_animal.mount_profile["seat"]
		# Keep the taller mount and its rider in frame at close zoom.
		distance = maxf(distance, seat.y * 3.7)
	controller.cam_distance = lerpf(controller.cam_distance, distance, 10.0 * delta)
	if immediate_limit > 0.0:
		# A previous outdoor zoom must not leave the camera inside/behind the story rockfall.
		controller.cam_distance = minf(controller.cam_distance, immediate_limit)
	var pivot_target := _get_third_person_pivot(controller)
	if in_cave and leader_unit.is_crouching:
		pivot_target.y -= 0.36
	camera_pivot.global_position = pivot_target if in_cave else camera_pivot.global_position.lerp(pivot_target, 14.0 * delta)
	if nav != null and not in_cave:
		var pivot_pos: Vector3 = camera_pivot.global_position
		pivot_pos.y = maxf(pivot_pos.y, nav.ground(pivot_pos).y + 0.65)
		camera_pivot.global_position = pivot_pos

	var zoom_t := clampf((controller.cam_distance - 5.5) / (42.0 - 5.5), 0.0, 1.0)
	var eff_pitch := lerpf(controller.cam_pitch, 64.0, zoom_t * 0.72)
	if low_boom:
		eff_pitch = minf(eff_pitch, 13.0)
	var yaw_r := deg_to_rad(controller.cam_yaw)
	var finish: Dictionary = GameState.arena_bout
	if finish.has("orbit") and not controller.is_spectating_arena:
		# A side view separates the fallen opponent from the winner without rotating movement input.
		yaw_r += float(finish.orbit) * smoothstep(0.52, 1.36, finish.finish_time)
	var pitch_r := deg_to_rad(eff_pitch)
	var orbit_offset := Vector3(
		sin(yaw_r) * cos(pitch_r) * controller.cam_distance,
		sin(pitch_r) * controller.cam_distance,
		cos(yaw_r) * cos(pitch_r) * controller.cam_distance
	)
	var wid: String = leader_unit.get_equipped_weapon_id()
	if wid.is_empty():
		wid = "UNARMED"
	var weapon_shoulder: bool = controller.physical_melee_enabled and WeaponGeometry.is_melee(wid)
	var combat_look: bool = (controller.third_person_combat_look or weapon_shoulder) and not controller.is_spectating_arena and not controller.is_build_mode and not controller.is_mounted()
	var shoulder := Vector3(cos(yaw_r), 0.0, -sin(yaw_r))
	var offset := orbit_offset + (shoulder * COMBAT_SHOULDER_M if combat_look else Vector3.ZERO)
	camera.position = offset
	if nav != null and not in_cave:
		var pivot_now: Vector3 = camera_pivot.global_position
		var desired_now: Vector3 = camera.global_position
		if pivot_now.distance_squared_to(controller._last_cam_pivot) > 0.000001 or desired_now.distance_squared_to(controller._last_cam_desired) > 0.000001:
			controller._last_cam_pivot = pivot_now
			controller._last_cam_desired = desired_now
			var clamped := OverhaulMotion.camera_position(nav, pivot_now, desired_now)
			controller._last_cam_pos = OverhaulMotion.camera_rock_clamp(camera.get_world_3d().direct_space_state, pivot_now, clamped)
		camera.global_position = controller._last_cam_pos
		if not combat_look:
			var line: Vector3 = camera_pivot.global_position - camera.global_position
			if line.length_squared() < 0.0001:
				return
			if Vector2(line.x, line.z).length_squared() < 0.0001:
				camera.look_at(camera_pivot.global_position, Vector3(-sin(yaw_r), 0.0, -cos(yaw_r)))
				return
	if in_cave:
		var hit: Dictionary = cave.rock_hit(camera_pivot.global_position, camera.global_position)
		if not hit.is_empty():
			var at: Vector3 = hit["position"]
			var clear_distance := maxf(0.08, at.distance_to(camera_pivot.global_position) - 0.22)
			camera.global_position = camera_pivot.global_position + offset.normalized() * clear_distance
			if combat_look:
				# Retain the lateral view when rock blocks the rear boom but leaves the shoulder clear.
				var lateral := (camera.global_position - camera_pivot.global_position).dot(shoulder)
				var shoulder_position := camera.global_position + shoulder * (COMBAT_SHOULDER_M - lateral)
				if cave.rock_hit(camera.global_position, shoulder_position).is_empty() \
						and cave.rock_hit(camera_pivot.global_position, shoulder_position).is_empty():
					camera.global_position = shoulder_position
	if in_cave or combat_look:
		# The shoulder shift changes camera position without changing the chosen look direction.
		camera.global_basis = Basis.looking_at(-orbit_offset.normalized(), Vector3.UP)
		return
	camera.look_at(camera_pivot.global_position, Vector3.UP)


static func _get_third_person_pivot(controller: Node) -> Vector3:
	if controller.is_spectating_arena:
		var center: Vector3 = controller.arena_spectate_center
		if center == Vector3.ZERO and GameState.arena_bout.has("arena_pos"):
			center = GameState.arena_bout["arena_pos"]
		return center + Vector3.UP * 1.4
	var pivot: Vector3 = controller.leader_unit.global_position + Vector3.UP * 1.4
	if controller.is_mounted():
		var seat: Vector3 = controller._mounted_animal.mount_profile["seat"]
		pivot.y += seat.y * 0.55
	return pivot


static func _get_ground_mouse_pos(controller: Node, screen_pos: Vector2 = Vector2.INF) -> Vector3:
	var camera: Camera3D = controller.camera
	var leader_unit: CharacterBody3D = controller.leader_unit
	if camera == null or leader_unit == null:
		return Vector3.ZERO
	var nav := GameState.get_overhaul_navigation()
	var cave: Node = controller._cave_expedition() if controller.has_method("_cave_expedition") else null
	var in_cave: bool = is_instance_valid(cave) and cave.is_active()
	if controller.is_first_person and not controller.is_build_mode:
		var center: Vector2 = controller.get_viewport().get_visible_rect().get_center()
		var c_orig: Vector3 = camera.project_ray_origin(center)
		var c_dir: Vector3 = camera.project_ray_normal(center)
		var yaw_r := deg_to_rad(controller.cam_yaw)
		var horiz_fwd := Vector3(-sin(yaw_r), 0.0, -cos(yaw_r))
		var raw: Vector3 = leader_unit.global_position + horiz_fwd * 4.5
		if in_cave:
			raw = cave.ground_aim_point(c_orig, c_dir)
		elif nav != null:
			var hit: Variant = nav.ground_ray(c_orig, c_dir, 18.0)
			if hit is Vector3:
				raw = hit
		elif c_dir.y < -0.02:
			var tc: float = -c_orig.y / c_dir.y
			if tc > 0.0 and tc < GameState.valley_layout.camera_ray_length:
				raw = c_orig + c_dir * tc
		raw.y = 0.0
		var offset_xz := Vector3(raw.x - leader_unit.global_position.x, 0.0, raw.z - leader_unit.global_position.z)
		var d_xz := offset_xz.length()
		if d_xz < 2.4:
			raw = leader_unit.global_position + horiz_fwd * 2.4
			raw.y = 0.0
		elif d_xz > 14.0:
			raw = leader_unit.global_position + offset_xz.normalized() * 14.0
			raw.y = 0.0
		return raw if in_cave else (nav.ground(raw) if nav != null else raw)
	var viewport: Viewport = controller.get_viewport()
	var m_pos := screen_pos
	if controller.is_mouse_look_active():
		m_pos = viewport.get_visible_rect().get_center()
	elif screen_pos == Vector2.INF:
		m_pos = viewport.get_mouse_position()
	var ray_orig: Vector3 = camera.project_ray_origin(m_pos)
	var ray_dir: Vector3 = camera.project_ray_normal(m_pos)
	if in_cave:
		return cave.ground_aim_point(ray_orig, ray_dir)
	if nav != null:
		var hit: Variant = nav.ground_ray(ray_orig, ray_dir, GameState.valley_layout.camera_ray_length)
		return hit if hit is Vector3 else nav.ground(leader_unit.global_position - leader_unit.global_basis.z * 4.0)
	if absf(ray_dir.y) > 0.001:
		var t := -ray_orig.y / ray_dir.y
		if t > 0.0 and t < GameState.valley_layout.camera_ray_length:
			var hit := ray_orig + ray_dir * t
			hit.y = 0.0
			return hit
	return leader_unit.global_position + (-leader_unit.global_transform.basis.z * 4.0)


static func initialize(controller: Node) -> void:
	if controller.camera_pivot == null:
		controller.camera_pivot = Node3D.new()
		controller.camera_pivot.name = "CameraPivot"
		controller.get_parent().add_child(controller.camera_pivot)

		controller.camera = Camera3D.new()
		controller.camera.name = "MainCamera"
		controller.camera.fov = 58.0
		controller.camera_pivot.add_child(controller.camera)
		controller.camera.current = true

		# Diablo-style warm Player Light Radius
		controller._leader_light = OmniLight3D.new()
		controller._leader_light.name = "PlayerLightRadius"
		controller._leader_light.light_color = Color(1.0, 0.72, 0.40)
		controller._leader_light.omni_range = 24.0
		controller._leader_light.light_energy = 2.20
		controller._leader_light.position = Vector3(0.0, 1.4, 0.0)
		controller._leader_light.visible = false
		controller.camera_pivot.add_child(controller._leader_light)

		controller._fp_viewmodel = FirstPersonViewmodel.new()
		controller._fp_viewmodel.name = "FirstPersonViewmodel"
		controller._fp_viewmodel.visible = false
		controller.camera.add_child(controller._fp_viewmodel)
	controller.camera.far = GameState.valley_layout.camera_far


static func reset_leader_view(controller: Node) -> void:
	controller._fp_bob_time = 0.0
	if controller._fp_viewmodel != null:
		controller._fp_viewmodel.reset_pose()
		controller._fp_viewmodel.hide()


static func update_leader_light(controller: Node) -> void:
	if controller._leader_light != null:
		var t_day := GameState.time_of_day
		var show_torch := t_day < 6.5 or t_day >= 17.5
		if controller._leader_light.visible != show_torch:
			controller._leader_light.visible = show_torch
		if show_torch:
			var t_sec := float(Time.get_ticks_msec()) * 0.001
			controller._leader_light.light_energy = 2.20 + sin(t_sec * 11.0) * 0.14 + cos(t_sec * 17.3) * 0.08


static func drag_camera(controller: Node, event: InputEvent) -> void:
	var mm := event as InputEventMouseMotion
	controller._rmb_drag_dist += mm.relative.length()
	look(controller, mm.relative)


static func look(controller: Node, relative: Vector2) -> void:
	if controller.is_first_person:
		rotate_first_person_view(controller, -relative.x * 0.24, -relative.y * 0.20)
	else:
		controller.cam_yaw -= relative.x * 0.28
		controller.cam_pitch = clampf(controller.cam_pitch + relative.y * 0.22, 12.0, 68.0)
		_update_camera(controller, 0.0)


static func scroll_zoom(controller: Node, zoom_in: bool) -> void:
	if controller._is_pointer_over_ui():
		return
	if zoom_in:
		if not controller.is_first_person and controller.target_cam_distance <= 5.55:
			set_first_person(controller, true, true)
		elif not controller.is_first_person:
			controller.target_cam_distance = clampf(controller.target_cam_distance - 2.2, 5.5, 42.0)
	elif controller.is_first_person:
		set_first_person(controller, false, true)
	else:
		controller.target_cam_distance = clampf(controller.target_cam_distance + 2.2, 5.5, 42.0)
