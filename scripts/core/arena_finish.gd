extends RefCounted
## Hold the bout, loan and closed gates until the verdict is acknowledged.
const Result = preload("res://scripts/ui/arena_result.gd")
const DELAY := 2.4


static func begin(state, won: bool, fighters: Array) -> void:
	var bout: Dictionary = state.arena_bout
	bout.verdict = won
	bout.finish_time = 0.0
	var pc = state.player_controller
	if is_instance_valid(pc):
		bout.was_fp = pc.is_first_person
		bout.old_pitch = pc.cam_pitch
		bout.old_distance = pc.target_cam_distance
		pc.target_lock.clear(pc)
		pc.interrupt_leader_attack()
	for actor in fighters + bout.opponent_nodes:
		if not is_instance_valid(actor) or actor.is_queued_for_deletion():
			continue
		actor.set_meta("arena_finished", true)
		if actor.has_method("_update_hp_bar"):
			actor._update_hp_bar()
		var body = actor.get("_physical_body")
		if actor.is_dead:
			continue
		if actor.has_method("clear_combat_target"):
			actor.clear_combat_target()
		actor.velocity = Vector3.ZERO
		var down: bool = actor.hp <= 0 or (not won and actor in fighters)
		if down:
			# A newly engaged opponent may still be awaiting the next tier scan.
			# Choose its fall once, before the animation or body takes ownership.
			if not is_instance_valid(body) and actor.get("_skinned_trial") != null and not actor.is_player_controlled:
				state.physical_tiers.promote_now(state, actor)
				body = actor._physical_body
			actor.set_meta("arena_down", true)
			if is_instance_valid(body) and body.built:
				if body.recovery == null:
					body.go_limp(false)
			elif actor.get("_skinned_trial") != null:
				actor._death_anim_state = "DEATH_BACK"
				actor._start_death_clip()
	if is_instance_valid(state.projectiles_container):
		for shot in state.projectiles_container.get_children():
			if shot.get("is_arena_shot") == true:
				state.projectiles_container.remove_child(shot)
				shot.queue_free()


static func abort_gauntlet(state) -> void:
	var bout: Dictionary = state.arena_bout
	if bout.get("show_result", false):
		return
	# Keep first settled result if the arena/controller disappears during its fall. Otherwise void.
	if not bout.has("gauntlet_result"):
		bout.gauntlet_result = "void"
		bout.verdict = false
		bout.finish_time = 0.0
	bout.show_result = true
	var pc = bout.get("gauntlet_controller", state.player_controller)
	if is_instance_valid(pc):
		if not bout.has("was_fp"):
			bout.was_fp = pc.is_first_person
		# Detached/queued controllers already run their own _exit_tree teardown.
		if pc.is_inside_tree() and not pc.is_queued_for_deletion():
			pc.target_lock.clear(pc)
			pc.interrupt_leader_attack()
	for actor in [bout.get("gauntlet_hero")] + bout.get("opponent_nodes", []):
		if not is_instance_valid(actor) or actor.is_queued_for_deletion():
			continue
		actor.set_meta("arena_finished", true)
		if actor.is_inside_tree() and actor.has_method("clear_combat_target"):
			actor.clear_combat_target()
		actor.velocity = Vector3.ZERO
	if is_instance_valid(state.projectiles_container):
		for shot in state.projectiles_container.get_children():
			if shot.get("is_arena_shot") == true:
				state.projectiles_container.remove_child(shot)
				shot.queue_free()
	state.gauntlet_launch_hold = false
	state.set_manual_pause(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


static func tick(state, delta: float) -> void:
	var bout: Dictionary = state.arena_bout
	var pc = state.player_controller
	var before: float = bout.finish_time
	bout.finish_time = before + delta
	var stable_camera: bool = bout.get("card", {}).get("gauntlet", false) and bool(state.get_node("/root/Preferences").get_value("reduced_motion"))
	if not stable_camera and before < 0.32 and bout.finish_time >= 0.32 and is_instance_valid(pc) and not pc.is_spectating_arena:
		if pc.is_first_person:
			pc.set_first_person(false)
		pc.cam_pitch = 36.0
		pc.target_cam_distance = 5.5
	if not stable_camera and before < 0.52 and bout.finish_time >= 0.52 and is_instance_valid(pc) and not pc.is_spectating_arena:
		# Take one bearing after impact. Do not chase a rolling body with the camera.
		var hero = state.get_faction_leader(0)
		if is_instance_valid(hero) and hero.unit_id in bout.combatant_ids:
			for opponent in bout.opponent_nodes:
				if not is_instance_valid(opponent) or opponent.is_queued_for_deletion():
					continue
				var point: Vector3 = opponent.global_position
				var body = opponent.get("_physical_body")
				if is_instance_valid(body) and body.built:
					point = body.parts[body._i_chest].global_position
				var gap: Vector3 = point - hero.global_position
				if Vector2(gap.x, gap.z).length_squared() > 0.04:
					var side := atan2(-gap.x, -gap.z) + PI * 0.5
					bout.orbit = wrapf(side - deg_to_rad(pc.cam_yaw), -PI * 0.5, PI * 0.5)
				break
	if before >= DELAY or bout.finish_time < DELAY:
		return
	bout.show_result = true
	if is_instance_valid(pc):
		pc.sync_mouse_capture()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if state.is_custom_battle():
		if not bout.get("card", {}).get("gauntlet", false):
			state.custom_battle.sandbox_result = 0 if bout.verdict else 1
	else:
		var panel := Result.new()
		bout.arena.add_child(panel)
		bout.result_panel = panel
		var title := "Arena victory" if bout.verdict else "Knocked out"
		if bout.card.has("sandbox"):
			title = "Practice won" if bout.verdict else "Practice knockout"
		panel.show_verdict(title, {"Leave arena": state.forfeit_arena_bout})


static func release(state, bout: Dictionary) -> void:
	var panel: Node = bout.get("result_panel")
	if is_instance_valid(panel):
		panel.get_parent().remove_child(panel)
		panel.queue_free()
	var pc = state.player_controller
	if is_instance_valid(pc) and bout.has("old_pitch"):
		pc.cam_pitch = bout.old_pitch
		pc.target_cam_distance = bout.old_distance
		if bout.was_fp:
			pc.set_first_person(true)
		pc._refresh_look_hud()
