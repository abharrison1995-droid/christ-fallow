extends RefCounted
## Exhibition-only transfer from the Master. The bout owns the safe save position.
const Transit = preload("res://scripts/systems/cave_interior_common.gd")

var host: Node3D
var actor: CharacterBody3D
var seat: Node3D
var approach: Node3D
var home: Transform3D
var seated := false
var elapsed := 0.0
var ring_visible := false
var old_fov := 70.0


func begin(pc, arena: Node3D) -> bool:
	if not is_instance_valid(arena) or arena.building_type != "GRAND_ARENA" or arena.damage_stage != 0:
		return false
	if pc.is_mounted() or pc.is_airborne() or not pc._has_live_leader() or pc.leader_unit.is_arena_combatant:
		return false
	var intact: Node3D = arena._visual_root.get_node("Stage_Intact")
	seat = intact.find_child("ChieftainSeat_0", true, false) as Node3D
	if seat == null:
		return false
	var side := "North" if arena.to_local(pc.leader_unit.global_position).z >= 0.0 else "South"
	approach = intact.find_child("GalleryApproach" + side + "_0", true, false) as Node3D
	if approach == null:
		return false
	host = arena
	actor = pc.leader_unit
	home = actor.global_transform
	old_fov = pc.camera.fov
	if is_instance_valid(actor._selection_ring):
		ring_visible = actor._selection_ring.visible
		actor._selection_ring.hide()
	# Keep the temporary gallery coordinates out of v5 and the fighter list.
	GameState.arena_bout.return_points[actor.unit_id] = home.origin
	pc.cancel_camera_drag()
	actor.set_meta("gallery_spectator", true)
	_place(pc)
	return true


func valid(pc) -> bool:
	return is_instance_valid(host) and host.is_inside_tree() and not host.is_destroyed and host.damage_stage == 0 \
		and is_instance_valid(actor) and actor == pc.leader_unit and not actor.is_out_of_commission() \
		and is_instance_valid(seat) and is_instance_valid(approach) and seat.is_inside_tree() \
		and GameState.is_arena_bout_active() and GameState.arena_bout.get("arena") == host


func _place(pc) -> void:
	var target := seat if seated else approach
	var yaw := host.global_rotation.y + PI / 2.0
	var point := target.global_position
	Transit.teleport(actor, point, pc, yaw)
	var action := "Stand" if seated else "Sit on the Chieftain’s throne"
	GameState.push_log("%s / X · %s   Esc · Leave gallery" % [OS.get_keycode_string(Preferences.get_keybind("interact")), action], "info")
	update(pc, 0.0)


func input(pc, event: InputEvent) -> bool:
	if GameState.is_paused or GameState.arena_bout.has("verdict") or pc._world_input_blocked():
		return false
	var interact: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == Preferences.get_keybind("interact")
	if interact or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_X):
		if valid(pc):
			seated = not seated
			_place(pc)
		return true
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B:
		pc.set_arena_spectate(false)
		return true
	return event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventJoypadMotion


func hip_target() -> Vector3:
	return seat.global_position + Vector3.UP * 0.14 - host.global_basis.x * 0.22


func hip_position() -> Vector3:
	if actor._skinned_trial != null:
		var skeleton: Skeleton3D = actor._skinned_trial._skeleton
		var hip := skeleton.find_bone("Hips")
		if hip >= 0:
			return skeleton.to_global(skeleton.get_bone_global_pose(hip).origin)
	return actor.global_position + Vector3.UP * 0.35


func update(pc, delta: float) -> void:
	elapsed += delta
	actor.play_festival_pose("RELAX_SIT" if seated else "IDLE", elapsed)
	var eye := approach.global_position + Vector3.UP * 1.6 - host.global_basis.x * 0.45
	if seated:
		# Align the live pelvis, including the clip's root offset, without rescaling the actor.
		actor.global_position += hip_target() - hip_position()
		GameState.spatial_index.update_unit(actor)
		eye = hip_target() + Vector3.UP * 0.72 - host.global_basis.x * 0.48
	pc.camera.fov = 70.0
	pc.camera.global_position = eye
	pc.camera.look_at(host.global_position + Vector3.UP * 1.32)


func leave(pc) -> void:
	if is_instance_valid(pc.camera):
		pc.camera.fov = old_fov
	if not is_instance_valid(actor):
		return
	actor.remove_meta("gallery_spectator")
	if is_instance_valid(actor._selection_ring):
		actor._selection_ring.visible = ring_visible
	if actor != pc.leader_unit or not actor.is_inside_tree() or not GameState.game_active:
		return
	var point := home.origin
	if not Transit.world_position_is_safe(point, true):
		point = Transit.find_safe_world_position(point, true)
	Transit.teleport(actor, point, pc, home.basis.get_euler().y)
	actor.play_festival_pose("IDLE", 0.0)
	if GameState.arena_bout.has("return_points"):
		GameState.arena_bout.return_points.erase(actor.unit_id)
