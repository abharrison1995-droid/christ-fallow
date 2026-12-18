extends RefCounted
## Pure helpers shared by the cave interiors, CaveExpedition (Hollow Jaw) and OpeningCavern (the Waking Hollow):
## the Chieftain teleport with its spatial-index and camera sync, the safe exterior search, rock rays and ground aim,
## and positional cues. Stateless. Each interior keeps its own state, room logic, torch handling and save fields, and
## the private wrappers that callers and verifiers use.

const Walkability = preload("res://scripts/core/overhaul_walkability.gd")

const BLOCKED_FLAGS := Walkability.OUTSIDE | Walkability.SLOPE | Walkability.DEEP_WATER | Walkability.CLIFF | Walkability.LAVA
const SAFE_OFFSETS := [Vector3.ZERO, Vector3(0, 0, 2.5), Vector3(3.5, 0, 0), Vector3(-3.5, 0, 0),
	Vector3(0, 0, 5.0), Vector3(5.0, 0, 4.0), Vector3(-5.0, 0, 4.0), Vector3(0, 0, -3.0),
	Vector3(7.0, 0, 0), Vector3(-7.0, 0, 0)]


## Moves the Chieftain to `at`, stops travel, attacks and foot mobility, and snaps the camera after it. A finite `face_yaw`
## turns the leader and the camera to that yaw.
static func teleport(leader: Node3D, at: Vector3, controller: Node, face_yaw: float = INF) -> void:
	# Never reset another actor's view or attack on an interior transition.
	if controller != null and is_instance_valid(controller.leader_unit) and controller.leader_unit != leader:
		controller = null
	if controller != null:
		controller._stop_auto_travel("cave transition")
		controller.interrupt_leader_attack()
		controller.clear_foot_mobility()
	leader.velocity = Vector3.ZERO
	if is_instance_valid(leader.get("_physical_body")) and leader.is_player_controlled:
		GameState.physical_tiers.demote_unit(leader)
	leader.global_position = at
	if is_finite(face_yaw):
		leader.rotation.y = face_yaw
		if controller != null:
			# Units and the camera both look along -Z of their yaw.
			controller.cam_yaw = rad_to_deg(face_yaw)
	if leader.has_method("set_first_person_view"):
		leader.set_first_person_view(controller != null and controller.is_first_person)
	if GameState.spatial_index != null:
		GameState.spatial_index.update_unit(leader)
	if controller != null:
		if is_instance_valid(controller.camera_pivot):
			controller.camera_pivot.global_position = at + Vector3(0.0, 1.4, 0.0)
		controller._last_cam_pivot = Vector3.INF
		controller._last_cam_desired = Vector3.INF
		controller._last_cam_pos = Vector3.INF
		controller._update_camera(0.0)


## The first hit against the interior's rock on `layer` between two points, back faces included, or {}.
static func rock_hit(world_node: Node3D, from: Vector3, to: Vector3, layer: int) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, layer)
	query.hit_back_faces = true
	return world_node.get_world_3d().direct_space_state.intersect_ray(query)


## Where a ray from `origin` meets the rock within 80 m, or a point 24 m along it.
static func ground_aim_point(world_node: Node3D, origin: Vector3, direction: Vector3, layer: int) -> Vector3:
	var hit := rock_hit(world_node, origin, origin + direction * 80.0, layer)
	return hit.get("position", origin + direction * 24.0)


## True when the overworld cell and contact at `point` are walkable and unblocked. With `require_ground_contact`
## the point must also sit within 0.42 m of the ground.
static func world_position_is_safe(point: Vector3, require_ground_contact: bool = false) -> bool:
	var nav: RefCounted = GameState.get_overhaul_navigation()
	if nav == null or not point.is_finite():
		return false
	var cell: Vector2i = nav.world_to_cell(point)
	if (nav.terrain_flags(cell) & BLOCKED_FLAGS) != 0 or (nav.contact_flags(point) & BLOCKED_FLAGS) != 0 or nav.is_cell_blocked(cell):
		return false
	if require_ground_contact:
		return absf(nav.ground(point).y - point.y) <= 0.42
	return true


## A safe grounded point near `origin`. Failing that, rings around camp 0 when `search_camp_rings` is set, and
## finally camp 0 itself.
static func find_safe_world_position(origin: Vector3, search_camp_rings: bool) -> Vector3:
	var nav: RefCounted = GameState.get_overhaul_navigation()
	if nav == null:
		return GameState.valley_layout.camp_position(0)
	for offset: Vector3 in SAFE_OFFSETS:
		var candidate: Vector3 = nav.ground(origin + offset)
		if world_position_is_safe(candidate):
			return candidate
	var camp: Vector3 = GameState.valley_layout.camp_position(0)
	if search_camp_rings:
		for ring in range(1, 9):
			for index in 16:
				var angle := TAU * float(index) / 16.0
				var candidate: Vector3 = nav.ground(camp + Vector3(cos(angle), 0.0, sin(angle)) * float(ring) * 2.0)
				if world_position_is_safe(candidate):
					return candidate
	return nav.ground(camp)


## Check the floor path and the rock ray before a fighter commits to a move.
static func mobility_leg_is_clear(interior: Node, from: Vector3, to: Vector3) -> bool:
	var steps := maxi(1, ceili(from.distance_to(to) / 0.25))
	for step in range(1, steps + 1):
		if not interior.is_valid_saved_actor_position(from.lerp(to, float(step) / steps)):
			return false
	return from.is_equal_approx(to) or interior.rock_hit(from + Vector3.UP * 0.55, to + Vector3.UP * 0.55).is_empty()


## Plays a positional cue through the SoundManager autoload when it is present.
static func play_sfx(from: Node, cue: String, at: Vector3, jitter: float = 0.07, volume_db: float = -2.0) -> void:
	var manager := from.get_node_or_null("/root/SoundManager")
	if manager != null and manager.has_method("play_sfx_3d"):
		manager.play_sfx_3d(cue, at, jitter, volume_db)
