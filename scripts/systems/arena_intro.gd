extends Node3D
## Presentation only. The arena has already validated and spawned the real bout.
const Rules = preload("res://scripts/core/arena_rules.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const Banner = preload("res://scripts/ui/arena_banner.gd")
const RIDES := {6: "BOAR", 9: "TERATORN", 10: "AZHDARCHID"}
const FIRST := 0.75
const SECOND := 2.65
const APPROACH := 2.7
const STEP_OFF := 0.85

var elapsed := 0.0
var reveal := SECOND
var wide := 0.0
var stage := 0
var boss := false
var calm := false
var sides := [[], []]
var poses := {}
var gates := {}
var host: Node3D
var original: Camera3D
var camera: Camera3D
var banner: Control
var ride: Node3D
var animation: AnimationPlayer
var hidden := []
var wings := []
var folded := []
var first_person: Node
var was_paused := false
var mouse_mode: int
var last_side := -1
var finished := false


func start() -> void:
	var bout: Dictionary = GameState.arena_bout
	host = bout.arena
	original = get_viewport().get_camera_3d()
	for uid in bout.combatant_ids:
		sides[0].append(Rules._find_unit_by_id(GameState, uid))
	sides[1] = bout.opponent_nodes.duplicate()
	if original == null or sides[0].is_empty() or sides[1].is_empty() or not GameState.set_manual_pause(true):
		queue_free()
		return
	stage = bout.card.get("stage", 0)
	boss = Rules.Grand.BOSSES.has(stage)
	calm = Preferences.get_value("reduced_motion") == true
	process_mode = PROCESS_MODE_ALWAYS
	GameState.arena_intro = self
	was_paused = get_tree().paused
	get_tree().paused = true
	mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var hud: Control = GameState.hud_controller
	for item in [hud, hud.get_world_prompts_overlay(), GameState.player_controller._fp_viewmodel]:
		if is_instance_valid(item) and item.visible:
			hidden.append(item)
			item.hide()
	global_transform = host.global_transform.translated_local(Vector3.UP * 0.32)
	for team in sides:
		for actor in team:
			poses[actor] = actor.global_transform
			if actor.has_method("is_first_person_hidden") and actor.is_first_person_hidden():
				first_person = actor
				actor.set_first_person_view(false)
			for field in ["_hp_bg", "_hp_fill", "_selection_ring", "_leader_nameplate"]:
				var overlay: Variant = actor.get(field)
				if is_instance_valid(overlay) and overlay.visible:
					overlay.hide()
					hidden.append(overlay)
	for gate in host.ring._panels.values():
		gates[gate] = gate.position
	camera = Camera3D.new()
	camera.fov = 48
	camera.far = original.far
	add_child(camera)
	camera.make_current()
	var layer := CanvasLayer.new()
	layer.layer = 24
	add_child(layer)
	banner = Banner.new()
	layer.add_child(banner)
	if not calm and RIDES.has(stage):
		ride = MeshFactory.build_wildlife_mesh(RIDES[stage])
		add_child(ride)
		ride.rotation.y = PI
		for marker in ride.find_children("HitZone_*", "MeshInstance3D", true, false):
			marker.hide()
		wings = ride.find_children("FlightWing_*", "Node3D", true, false)
		folded = ride.find_children("FoldedWing_*", "Node3D", true, false)
		animation = ride.find_child("BiteAnimation", true, false) as AnimationPlayer
		if animation != null:
			animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		reveal += APPROACH + STEP_OFF
	elif not calm and stage == 3:
		reveal += 1.65
	wide = reveal + (2.8 if stage == 10 else 1.9)
	_frame(0.0)


func _input(event: InputEvent) -> void:
	if finished:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_SPACE]:
		finish()


func _process(delta: float) -> void:
	if finished:
		return
	if not is_instance_valid(host) or not host.is_inside_tree() or host.is_destroyed or host.damage_stage != 0 or not GameState.is_arena_bout_active():
		finish()
		return
	for actor in poses:
		if not is_instance_valid(actor) or not actor.is_inside_tree():
			finish()
			return
	elapsed += delta
	if elapsed >= (1.6 if calm else wide + 1.0):
		finish()
		return
	_frame(delta)


func _frame(delta: float) -> void:
	var side := -1 if elapsed < FIRST or elapsed >= wide else (0 if elapsed < SECOND else 1)
	if calm:
		side = 0 if elapsed < 0.8 else 1
	var ride_time := elapsed - SECOND
	var arrival := not calm and side == 1 and elapsed < reveal
	var close := 1.0 if calm else smoothstep(wide, wide + 0.72, elapsed)
	for panel in gates:
		panel.position = gates[panel] + Vector3.UP * (4.1 * (1.0 - close))
		panel.visible = close > 0.0
	for team in 2:
		var group: Array = sides[team]
		for i in group.size():
			var actor: Node3D = group[i]
			var pos := to_local(poses[actor].origin)
			var action := "IDLE"
			if not calm and team == 1 and stage > 0 and ride == null:
				var end := reveal if stage == 3 else SECOND
				var start_at := SECOND if stage == 3 else 0.15*i
				pos.z -= (10.0 if stage == 3 else 5.0) * (1.0 - smoothstep(start_at, end, elapsed))
				if elapsed >= start_at and elapsed < end:
					action = "RUN" if stage == 3 else "WALK"
			if team == side and not arrival and not calm:
				action = "WAR_CRY" if i == 0 else "RELAX_CHEER"
			if actor.get("animal_type") == null:
				var rig: Node = actor._skinned_trial
				if rig != null:
					rig.update_action(action, 4.0 if action == "WALK" else 0.0, delta, false)
				else:
					actor.play_festival_pose(action, elapsed)
			actor.global_position = to_global(pos)
			actor.look_at(global_position)
	if ride != null:
		_arrive(ride_time, delta)
	_camera(side, arrival)
	_announce(side, arrival)
	last_side = side


func _arrive(t: float, delta: float) -> void:
	var rider: Node3D = sides[1][0]
	var flying := stage >= 9
	var u := clampf(t / APPROACH, 0, 1)
	var step := smoothstep(APPROACH, APPROACH + STEP_OFF, t)
	ride.visible = t >= 0 and step < 1
	if step >= 1 or t < 0:
		return
	var profile: Dictionary = Farming.MOUNTS[RIDES[stage]]
	var arc := sin(PI * u)
	ride.position = Vector3(1.65 * smoothstep(0, 1, u) + (3.5*arc if stage == 10 else 0.0),
		(9.5 * (1.0 - smoothstep(0.0, 1.0, u))) if flying else 0.0,
		lerpf(-22 if flying else -18, -6, 1 - (1-u)*(1-u)))
	ride.rotation.z = -0.23 * arc if stage == 10 else 0.0
	var aloft := flying and u < 0.98
	for wing in wings:
		wing.visible = aloft
		wing.rotation_degrees.z = signf(wing.position.x) * (8 + 26*sin(6*t))
	for wing in folded:
		wing.visible = not aloft
	if animation != null:
		var clip := "Idle" if u >= 1 else ("Run" if not flying else ("Flap" if u < 0.75 else "Land"))
		if animation.has_animation(clip):
			if animation.assigned_animation != clip:
				animation.play(clip)
			animation.advance(delta)
	var rig: Node = rider._skinned_trial
	var hip: float = rig.riding_hip_height() if rig != null else 0.9
	var offset: Vector3 = profile.seat - Vector3.UP * hip
	var seat := ride.transform * offset
	var landing := Vector3(0, 0, -6)
	rider.global_position = to_global(seat.lerp(landing, step) + Vector3.UP * 0.46 * sin(PI * step))
	rider.global_basis = global_basis * Basis(Vector3.UP, PI)
	if rig != null and step < 0.52:
		rig.apply_riding_pose(profile.leg_spread)


func _camera(side: int, arrival: bool) -> void:
	var eye := Vector3(14.5, 8.2, 0)
	var focus := Vector3(0, 0.8, 0)
	if not calm and side >= 0:
		var actor: Node3D = sides[side][0]
		focus = to_local(actor.global_position) + Vector3.UP * 1.05
		var sign_z := -1 if side == 0 else 1
		var pan := smoothstep(FIRST if side == 0 else reveal, SECOND if side == 0 else wide, elapsed)
		eye = focus + Vector3(lerpf(-1.6, 1.6, pan), 0.3, sign_z * 4.8)
		if arrival:
			eye = focus + Vector3(5.4, 1.1, 6.8)
		if last_side != side or arrival or (side == 1 and elapsed - reveal <= get_process_delta_time()):
			camera.position = eye
		else:
			camera.position = camera.position.lerp(eye, 1.0-exp(-get_process_delta_time()*8))
	else:
		camera.position = eye
	camera.look_at(to_global(focus))


func _announce(side: int, arrival: bool) -> void:
	banner.side = 0 if side == 0 else (5 if side == 1 else -1)
	banner.above = Vector2.INF
	var title: String = GameState.arena_bout.card.name
	if side < 0:
		banner.heading = "Grand Arena"
		banner.fighter = title
	else:
		var lead: Node3D = sides[side][0]
		var animal: Variant = lead.get("animal_type")
		banner.heading = title + "   ·   " + ("Team A" if side == 0 else "Team B")
		banner.fighter = GameData.WILDLIFE_DATA[animal].name if animal != null else lead.unit_name
		if animal != null and last_side != side:
			SoundManager.play_sfx_3d("animal_roar", lead.global_position, 0.08, 0.0)
		if side == 1 and boss and not arrival:
			banner.above = camera.unproject_position(lead.global_position + Vector3.UP * 2.6)
			banner.heading = "Gauntlet   ·   Stage %d" % stage
	banner.queue_redraw()


func finish() -> void:
	if finished:
		return
	finished = true
	GameState.arena_intro = null
	for actor in poses:
		if is_instance_valid(actor) and actor.is_inside_tree():
			actor.global_transform = poses[actor]
			if actor.has_method("play_festival_pose"):
				actor.play_festival_pose("IDLE", 0.0)
	for panel in gates:
		if is_instance_valid(panel):
			panel.position = gates[panel]
			panel.visible = is_instance_valid(host) and host.gates_locked
	if is_instance_valid(first_person):
		first_person.set_first_person_view(true)
	if is_instance_valid(original) and original.is_inside_tree():
		original.make_current()
	for item in hidden:
		if is_instance_valid(item):
			item.show()
	Input.mouse_mode = mouse_mode
	GameState.set_manual_pause(false)
	get_tree().paused = was_paused
	queue_free()


func _exit_tree() -> void:
	if GameState.arena_intro == self:
		finish()
