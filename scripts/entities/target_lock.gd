extends RefCounted
## A camera focus only. The combat sweep always decides what actually gets hit.
const OverhaulMotion = preload("res://scripts/core/overhaul_ground_motion.gd")
const Arena = preload("res://scripts/core/arena_rules.gd")
const Sweep = preload("res://scripts/entities/player_combat_sweep.gd")
const RANGE := 24.0
var target: Node3D
var locked := false
var obscured := 0.0


func engaged() -> bool:
	return locked and is_instance_valid(target) and target.is_inside_tree() and not target.is_queued_for_deletion()


func clear(p) -> void:
	target = null
	locked = false
	obscured = 0.0
	p.sync_mouse_capture()


func _point(actor: Node3D) -> Vector3:
	if actor.get("animal_type") != null:
		return actor.projectile_hit_center()
	return actor.global_position + Vector3.UP * 1.45


func _eligible(p, actor: Node3D) -> bool:
	if actor == p.leader_unit or not Arena.allows_attack(p.leader_unit, actor) or actor.is_dead or actor.hp <= 0:
		return false
	if actor.global_position.distance_squared_to(p.leader_unit.global_position) > RANGE * RANGE:
		return false
	if actor.get("animal_type") != null:
		return not actor.is_protected_from(0) and (actor.is_arena_opponent or actor.is_aggro or actor.is_raiding or actor.is_boss)
	return not actor.is_child and not actor.is_wounded and (actor.is_arena_opponent or Sweep.can_target_human(p, actor))


func _visible(p, actor: Node3D) -> bool:
	var origin: Vector3 = p.leader_unit.global_position + Vector3.UP * 1.45
	var cave = p._cave_expedition()
	if is_instance_valid(cave) and cave.is_active() and not cave.rock_hit(origin, _point(actor)).is_empty():
		return false
	var ray := PhysicsRayQueryParameters3D.create(origin, _point(actor), 3 | 16 | OverhaulMotion.CAMERA_OCCLUDER_LAYER, [p.leader_unit.get_rid(), actor.get_rid()])
	return p.leader_unit.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func handle(p, event: InputEvent) -> bool:
	var direction := 0
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			# Preserve the existing draw/throw binding for projectile kits.
			if not p._has_live_leader() or p.can_throw_javelin() or p.leader_unit.projectile_type in ["SLING_STONE", "ARROW"]:
				return false
		elif engaged() and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			direction = 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
		else:
			return false
	elif not (event is InputEventKey and event.pressed and not event.echo and event.keycode == Preferences.get_keybind("target_lock")):
		return false
	if not p._can_use_melee() or p.is_mounted() or p.held_shot.active() or p._bow_drawing or p._is_pointer_over_ui():
		return false
	if direction == 0 and engaged():
		clear(p)
		return true
	var pos: Vector3 = p.leader_unit.global_position
	var index = GameState.spatial_index
	var choices: Array = []
	var best := INF
	var chosen: Node3D
	for actor in index.query_units_in_radius(pos, RANGE) + index.query_wildlife_in_radius(pos, RANGE):
		if not is_instance_valid(actor) or not _eligible(p, actor):
			continue
		var point := _point(actor)
		if not p.camera.is_position_in_frustum(point) and actor != target:
			continue
		var score: float = 1.0 - (-p.camera.global_basis.z).dot(p.camera.global_position.direction_to(point)) + pos.distance_to(point) * 0.004
		if direction == 0 and score >= best:
			continue
		if not _visible(p, actor):
			continue
		best = score
		chosen = actor
		choices.append(actor)
	if direction != 0 and choices.has(target):
		choices.sort_custom(func(a, b): return p.camera.unproject_position(_point(a)).x < p.camera.unproject_position(_point(b)).x)
		chosen = choices[posmod(choices.find(target) + direction, choices.size())]
	if chosen != null:
		target = chosen
		locked = true
		obscured = 0.0
		p._refresh_look_hud()
	else:
		GameState.push_log("No opponent in sight.", "info")
	return true


func advance(p, dt: float, active: bool) -> void:
	if not engaged() or not p._has_live_leader() or p.is_build_mode or p.is_spectating_arena or p.is_mounted() or not _eligible(p, target):
		clear(p)
		return
	if not active:
		return
	obscured = 0.0 if _visible(p, target) else obscured + dt
	if obscured > 0.45:
		clear(p)
		return
	# Hold the attack frame stable through each stroke. Reacquire smoothly on release.
	if p._chieftain_combat.active() or p.held_shot.active() or p._bow_drawing or p.leader_unit.knocked_down:
		return
	var offset: Vector3 = _point(target) - p.leader_unit.global_position
	var weight := 1.0 - exp(-13.0 * dt)
	var yaw := deg_to_rad(p.cam_yaw)
	var turn := angle_difference(yaw, atan2(-offset.x, -offset.z))
	p.cam_yaw = rad_to_deg(yaw + clampf(turn * weight, -dt * 5.0, dt * 5.0))
	if p.is_first_person:
		var eye: Vector3 = _point(target) - p.camera.global_position
		var pitch := rad_to_deg(atan2(eye.y, maxf(0.5, Vector2(eye.x, eye.z).length())))
		p.fp_pitch = lerpf(p.fp_pitch, clampf(pitch, -30, 24), weight)


func draw(canvas: Control, camera: Camera3D) -> void:
	var at := _point(target)
	if obscured > 0 or camera.is_position_behind(at):
		return
	var center := camera.unproject_position(at).round()
	for side in [-1, 1]:
		var path := PackedVector2Array([center + Vector2(8 * side, -6), center + Vector2(14 * side, 0), center + Vector2(8 * side, 6)])
		canvas.draw_polyline(path, Color("301514"), 5.0, true)
		canvas.draw_polyline(path, Color("ffda88"), 2.0, true)
