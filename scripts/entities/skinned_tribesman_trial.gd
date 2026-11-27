extends Node3D

const LAUNCH_FLAG := "--skinned-tribesman-trial"
const MODEL_PATH := "res://assets/models/characters/tribesman_base.glb"
const SHADER := preload("res://scripts/shaders/psx_unit_skinned.gdshader")
const WoundVisuals = preload("res://scripts/entities/wound_visuals.gd")
# Fine snapping matches psx_diablo_post.gdshader and keeps thin tools/braids intact at 12 m.
const DEFAULT_SNAP_RESOLUTION := Vector2(560.0, 315.0)
const DEFAULT_JITTER_INTENSITY := 0.13
const DISTANT_POSE_DISTANCE_SQUARED := 48.0 * 48.0
const POSE_VIEWPORT_MARGIN := 96.0
const DISTANT_POSE_TICKS := 3
const LOOP_BLEND_DURATION := 0.14
# Zone, centre along the bone, and radii in the shared rig's rest metres.
const PROJECTILE_ZONE_VOLUMES := {
	"Head": [GameData.HitZone.HEAD, 0.12, Vector3(0.15, 0.18, 0.15)],
	"Neck": [GameData.HitZone.HEAD, 0.05, Vector3(0.09, 0.10, 0.10)],
	"Chest": [GameData.HitZone.TORSO, 0.06, Vector3(0.24, 0.20, 0.16)],
	"Spine": [GameData.HitZone.TORSO, 0.08, Vector3(0.19, 0.15, 0.14)],
	"Hips": [GameData.HitZone.TORSO, 0.03, Vector3(0.20, 0.14, 0.14)],
	"UpperArm": [GameData.HitZone.ARMS, 0.13, Vector3(0.09, 0.19, 0.09)],
	"LowerArm": [GameData.HitZone.ARMS, 0.13, Vector3(0.08, 0.18, 0.08)],
	"Hand": [GameData.HitZone.ARMS, 0.05, Vector3(0.08, 0.10, 0.07)],
	"UpperLeg": [GameData.HitZone.LEGS, 0.21, Vector3(0.11, 0.27, 0.11)],
	"LowerLeg": [GameData.HitZone.LEGS, 0.19, Vector3(0.09, 0.24, 0.09)],
	"Foot": [GameData.HitZone.LEGS, 0.08, Vector3(0.09, 0.14, 0.07)],
}

var _animation: AnimationPlayer
var _skeleton: Skeleton3D
var _body_materials: Array[ShaderMaterial] = []
var _base_emissions: Array[Dictionary] = []
var _jitter_enabled := true
var _idle_clip: StringName = &"Idle"
var _walk_clip: StringName = &"Walk"
var _attack_clip: StringName = &"Attack"
var _current_clip: StringName = &""
var _pending_restart_clip: StringName = &""
var _oneshot_elapsed := 0.0
var _loop_blend_remaining := 0.0
var _deferred_pose_time := 0.0
var _deferred_clip_time := 0.0
var _last_hit_flash := -1.0
var _base_scale := Vector3.ONE
var _projectile_zone_bones: Dictionary = {}
var wound_visuals: WoundVisuals
var _melee_mount: Node3D
var _melee_shaft := PackedVector3Array()
var _melee_hand := -1
var _melee_shoulder := -1
var _melee_reference_clip: StringName
var _melee_reference := Vector3.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		clear_surface_overrides(self)


static func clear_surface_overrides(root: Node) -> void:
	# Clear render-side overrides before the mesh nodes release their material references.
	# Godot 4.3 can otherwise read a freed RID when the imported mesh is still cached.
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for surface in range(mesh.get_surface_override_material_count()):
			if mesh.get_surface_override_material(surface) != null:
				mesh.set_surface_override_material(surface, null)


func set_rig_scale(rig_scale: Vector3) -> void:
	_base_scale = rig_scale
	scale = rig_scale


func squash_corpse(height_ratio: float) -> void:
	scale = _base_scale * Vector3(1.0, height_ratio, 1.0)


func apply_riding_pose(leg_spread: float) -> void:
	if _skeleton == null:
		return
	for side in ["L", "R"]:
		for joint in ["UpperLeg", "LowerLeg"]:
			var index := _skeleton.find_bone("%s.%s" % [joint, side])
			if index < 0:
				continue
			var to_bone := _skeleton.get_bone_global_rest(index).basis.inverse()
			var rest := _skeleton.get_bone_rest(index).basis.get_rotation_quaternion()
			var angle := deg_to_rad(67.0 if joint == "UpperLeg" else -84.0)
			var pose := Quaternion((to_bone * Vector3.RIGHT).normalized(), angle)
			if joint == "UpperLeg":
				var spread := deg_to_rad(-leg_spread if side == "L" else leg_spread)
				pose = Quaternion((to_bone * Vector3.UP).normalized(), spread) * pose
			_skeleton.set_bone_pose_rotation(index, rest * pose)


func resolve_body_contact(world_from: Vector3, world_to: Vector3, padding: float = 0.0) -> Dictionary:
	if _skeleton == null:
		return {}
	# Cache the rest volumes only when a broad-phase projectile hit needs them.
	if _projectile_zone_bones.is_empty():
		for bone in _skeleton.get_bone_count():
			var bone_key := _skeleton.get_bone_name(bone).get_slice(".", 0)
			if PROJECTILE_ZONE_VOLUMES.has(bone_key):
				_projectile_zone_bones[bone] = PROJECTILE_ZONE_VOLUMES[bone_key]

	var start := _skeleton.to_local(world_from)
	var end := _skeleton.to_local(world_to)
	var hit := {}
	var first_fraction := INF
	for bone in _projectile_zone_bones:
		var volume: Array = _projectile_zone_bones[bone]
		var centre := Vector3.UP * float(volume[1])
		var radii: Vector3 = volume[2] + Vector3.ONE * padding
		var to_bone := _skeleton.get_bone_global_pose(bone).affine_inverse()
		# Scaling the ray in bone space turns the posed ellipsoid into a unit sphere.
		var from := (to_bone * start - centre) / radii
		var to := (to_bone * end - centre) / radii
		if from.length_squared() <= 1.0:
			return {"zone": volume[0], "bone": bone, "point": world_from}
		var contacts := Geometry3D.segment_intersects_sphere(from, to, Vector3.ZERO, 1.0)
		if not contacts.is_empty():
			var fraction := from.distance_to(contacts[0]) / from.distance_to(to)
			if fraction < first_fraction:
				first_fraction = fraction
				hit = {"zone": volume[0], "bone": bone, "point": world_from.lerp(world_to, fraction)}
	return hit


func melee_clip_length(action: String) -> float:
	return _animation.get_animation(_resolve_clip(action)).length


func measure_melee_weapon() -> bool:
	var mount := _skeleton.get_node_or_null("Weapon") as Node3D
	if is_instance_valid(mount) and mount == _melee_mount:
		return _melee_shaft.size() == 2
	_melee_mount = mount
	_melee_shaft.clear()
	_melee_reference_clip = &""
	if mount == null:
		return false
	_melee_hand = _skeleton.find_bone("Hand.R")
	_melee_shoulder = _skeleton.find_bone("UpperArm.R")
	if _melee_hand < 0 or _melee_shoulder < 0:
		return false
	var longest := 0.0
	var to_mount := mount.global_transform.affine_inverse()
	for node in mount.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var bounds := mesh.get_aabb()
		var axis := bounds.get_longest_axis_index()
		var half := Vector3.ZERO
		half[axis] = bounds.size[axis] * 0.5
		var relative := to_mount * mesh.global_transform
		var length := (relative.basis * half).length_squared()
		if length > longest:
			longest = length
			_melee_shaft = PackedVector3Array([relative * (bounds.get_center() - half), relative * (bounds.get_center() + half)])
	return _melee_shaft.size() == 2


func weapon_segment() -> PackedVector3Array:
	var hand := _skeleton.global_transform * _skeleton.get_bone_global_pose(_melee_hand)
	return PackedVector3Array([hand * _melee_shaft[0], hand * _melee_shaft[1]])


func melee_weapon_is_current() -> bool:
	return is_instance_valid(_melee_mount) and _melee_mount.get_parent() == _skeleton


func melee_aim_reference(action: String, strike_phase: float) -> Vector3:
	var clip := _resolve_clip(action)
	if clip == _melee_reference_clip:
		return _melee_reference
	# Sample the authored strike once per loadout before its windup starts.
	_animation.stop(true)
	_animation.play(clip)
	_animation.seek(_animation.get_animation(clip).length * strike_phase, true)
	var hand := _skeleton.get_bone_global_pose(_melee_hand)
	var shoulder := _skeleton.get_bone_global_pose(_melee_shoulder).origin
	var a := hand * _melee_shaft[0]
	var b := hand * _melee_shaft[1]
	var body_forward := _skeleton.global_basis.inverse() * -global_basis.z
	var leading := a if a.dot(body_forward) > b.dot(body_forward) else b
	_melee_reference = (leading - shoulder).normalized()
	_melee_reference_clip = clip
	return _melee_reference


func aim_melee_weapon(reference: Vector3, world_aim: Vector3, weight: float, max_angle: float) -> void:
	if weight <= 0.0:
		return
	var shoulder := _skeleton.get_bone_global_pose(_melee_shoulder)
	var aim := _skeleton.to_local(world_aim) - shoulder.origin
	if aim.length_squared() < 0.0001:
		return
	var correction := Quaternion(reference, aim.normalized())
	var angle := correction.get_angle()
	if angle < 0.0001:
		return
	var rotation := Quaternion.IDENTITY.slerp(correction, weight * minf(1.0, max_angle / angle))
	_skeleton.set_bone_global_pose(_melee_shoulder, Transform3D(Basis(rotation) * shoulder.basis, shoulder.origin))


func pose_chieftain_weapon(world_axis: Vector3, weight: float) -> void:
	if weight <= 0.0 or not measure_melee_weapon():
		return
	var shoulder := _skeleton.get_bone_global_pose(_melee_shoulder)
	var hand := _skeleton.get_bone_global_pose(_melee_hand)
	var shaft := (hand.basis * (_melee_shaft[1] - _melee_shaft[0])).normalized()
	var aim := (_skeleton.global_basis.inverse() * world_axis).normalized()
	if shaft.dot(aim) < 0.0:
		aim = -aim
	var correction := Quaternion(shaft, aim)
	var rotation := Quaternion.IDENTITY.slerp(correction, weight)
	_skeleton.set_bone_global_pose(_melee_shoulder, Transform3D(Basis(rotation) * shoulder.basis, shoulder.origin))


func melee_zone_aim(bone_name: String) -> Vector3:
	var bone := _skeleton.find_bone(bone_name)
	if bone < 0:
		return global_position + Vector3.UP
	var volume: Array = PROJECTILE_ZONE_VOLUMES[bone_name.get_slice(".", 0)]
	return _skeleton.to_global(_skeleton.get_bone_global_pose(bone) * (Vector3.UP * float(volume[1])))


func enable_wound_visuals() -> void:
	if wound_visuals == null and _skeleton != null:
		wound_visuals = WoundVisuals.new()
		wound_visuals.bind(self, _skeleton)


func paint_wound(damage_type: int, zone: int, contact: Dictionary, direction: Vector3, ratio: float, now: float) -> Vector3:
	enable_wound_visuals()
	var bone_name: String = ["Head", "Chest", "UpperArm.R", "UpperLeg.R"][zone]
	var bone: int = int(contact.get("bone", _skeleton.find_bone(bone_name)))
	var point: Vector3 = contact.get("point", Vector3.INF)
	if not point.is_finite():
		point = melee_zone_aim(bone_name) - direction * (0.15 if zone == GameData.HitZone.TORSO else 0.08)
	elif bone >= 0:
		var joint := _skeleton.to_global(_skeleton.get_bone_global_pose(bone).origin)
		point = point.lerp(joint, 0.10)
	if wound_visuals != null:
		wound_visuals.add_hit(point, direction, bone, damage_type, ratio, now)
	return point


func riding_hip_height() -> float:
	var hips := _skeleton.find_bone("Hips") if _skeleton != null else -1
	if hips < 0:
		return 0.0
	return _skeleton.get_bone_global_rest(hips).origin.y * _base_scale.y


func setup(mesh_factory: Node, faction_color: Color, spear_template: Node3D) -> bool:
	if spear_template == null or not ResourceLoader.exists(MODEL_PATH, "PackedScene"):
		return false
	var scene := load(MODEL_PATH) as PackedScene
	if scene == null:
		return false
	var model := scene.instantiate()
	add_child(model)
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if skeletons.is_empty() or players.is_empty():
		return false
	var skeleton := skeletons[0] as Skeleton3D
	_skeleton = skeleton
	_animation = players[0] as AnimationPlayer
	var hand_idx := skeleton.find_bone("Hand.R")
	if hand_idx < 0 or not _animation.has_animation("Idle") or not _animation.has_animation("Walk"):
		return false

	var hand := BoneAttachment3D.new()
	hand.name = "TrialWeaponHand"
	hand.bone_name = "Hand.R"
	skeleton.add_child(hand)
	var spear := spear_template.duplicate() as Node3D
	spear.name = "TrialSpear"
	hand.add_child(spear)
	spear.position = Vector3(0.0, 0.057, 0.0)
	var hand_rest := skeleton.get_bone_global_rest(hand_idx)
	var carry_direction := hand_rest.basis.inverse() * Vector3(0.0, 0.96, -0.28)
	spear.quaternion = Quaternion(Vector3.BACK, carry_direction.normalized())
	spear.show()

	_body_materials = apply_materials(mesh_factory, model, faction_color)
	if _body_materials.is_empty():
		return false
	_capture_base_emissions()

	_animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	return true


func _capture_base_emissions() -> void:
	_base_emissions.clear()
	for material in _body_materials:
		var col_v: Variant = material.get_shader_parameter("emission_color")
		var energy_v: Variant = material.get_shader_parameter("emission_energy")
		var col: Color = col_v if col_v is Color else Color(0.0, 0.0, 0.0, 1.0)
		var energy: float = float(energy_v) if energy_v != null else 0.0
		_base_emissions.append({"color": col, "energy": energy})


func restart_clip(clip_name: StringName) -> void:
	_pending_restart_clip = _attack_clip if clip_name == &"Attack" else clip_name
	_oneshot_elapsed = 0.0


func set_hit_flash(hit_flash: float) -> void:
	var clamped := maxf(0.0, hit_flash)
	if is_equal_approx(_last_hit_flash, clamped):
		return
	_last_hit_flash = clamped
	for i in range(_body_materials.size()):
		var material: ShaderMaterial = _body_materials[i]
		if clamped > 0.0:
			material.set_shader_parameter("emission_color", Color(1.0, 0.25, 0.2))
			material.set_shader_parameter("emission_energy", clamped * 1.4)
		else:
			var base_col := Color(0.0, 0.0, 0.0, 1.0)
			var base_energy := 0.0
			if i < _base_emissions.size():
				var entry: Dictionary = _base_emissions[i]
				base_col = entry["color"]
				base_energy = float(entry["energy"])
			material.set_shader_parameter("emission_color", base_col)
			material.set_shader_parameter("emission_energy", base_energy)


func set_hand_mounts_visible(vis: bool) -> void:
	for slot_name in ["Weapon", "Offhand", "TrialWeaponHand"]:
		var slot := find_child(slot_name, true, false) as Node3D
		if slot != null:
			slot.visible = vis


func _resolve_clip(anim_state: String) -> StringName:
	if anim_state == "NPC_GUARD" and _animation.has_animation(&"GuardIdle"):
		return &"GuardIdle"
	if anim_state == "WALK" or anim_state == "KITE":
		return _walk_clip
	if anim_state == "TOOL_SWING" or anim_state.begins_with("WORK_"):
		return &"Work"
	if anim_state in [
		"SPEAR_THRUST", "DUAL_SLASH", "BOW_SHOT", "HEAVY_SMASH",
		"JAVELIN_THROW", "LEADER_CLEAVE", "SHAMAN_CAST", "UNARMED_PUNCH"
	]:
		return _attack_clip
	if anim_state.begins_with("DAMAGE_"):
		return &"Hit"
	if anim_state.begins_with("DEATH_"):
		return &"Death"
	if anim_state == "WOUNDED":
		return &"Wounded"
	return _idle_clip


func _is_oneshot_clip(clip: StringName) -> bool:
	return clip == _attack_clip or clip == &"Hit" or clip == &"Death"


func update_action(anim_state: String, speed: float, delta: float, jitter_enabled: bool, hit_flash: float = 0.0,
		npc_id: int = -1) -> void:
	if wound_visuals != null and wound_visuals.count > 0:
		wound_visuals.expire(GameState.wound_visual_time)
	if _jitter_enabled != jitter_enabled:
		_jitter_enabled = jitter_enabled
		for material in _body_materials:
			material.set_shader_parameter("enable_jitter", jitter_enabled)
	set_hit_flash(hit_flash)
	if _animation == null:
		return

	var target_clip := _resolve_clip(anim_state)
	if not _animation.has_animation(target_clip):
		target_clip = _idle_clip

	var is_oneshot := _is_oneshot_clip(target_clip)
	var need_start := (_current_clip != target_clip) or (_pending_restart_clip == target_clip)
	if need_start:
		# Finish the outgoing clip before its pose contributes to a blend.
		if _deferred_pose_time > 0.0:
			_advance_loop_pose(0.0, 1.0)
		_current_clip = target_clip
		if _pending_restart_clip == target_clip:
			_pending_restart_clip = &""
		_oneshot_elapsed = 0.0
		if is_oneshot:
			_loop_blend_remaining = 0.0
			_animation.stop(true)
			_animation.play(target_clip, 0.06)
			_animation.seek(0.0, true)

	var dt := maxf(0.0, delta)
	if is_oneshot:
		var clip_res: Animation = _animation.get_animation(target_clip)
		var clip_len := clip_res.length if clip_res != null else 0.5
		var hold_pos := maxf(0.0, clip_len - 0.001)
		_oneshot_elapsed = minf(_oneshot_elapsed + dt, hold_pos)
		if _oneshot_elapsed >= hold_pos:
			if _animation.current_animation != target_clip:
				_animation.play(target_clip, 0.0)
			_animation.speed_scale = 0.0
			_animation.seek(hold_pos, true)
		else:
			_animation.speed_scale = 1.0
			if _animation.current_animation != target_clip:
				_animation.play(target_clip, 0.0)
				_animation.seek(_oneshot_elapsed, true)
			else:
				_animation.advance(dt)
	else:
		var pose_speed := clampf(speed / 4.3, 0.45, 1.85) if target_clip == _walk_clip else 1.0
		if need_start or _animation.current_animation != target_clip:
			_loop_blend_remaining = LOOP_BLEND_DURATION if _animation.is_playing() else 0.0
			_animation.play(target_clip, LOOP_BLEND_DURATION)
		elif _loop_blend_remaining <= 0.0 and npc_id >= 0 and (anim_state == "IDLE" or anim_state == "WALK") \
				and dt > 0.0 and Engine.get_physics_frames() % DISTANT_POSE_TICKS != npc_id % DISTANT_POSE_TICKS \
				and _outside_distant_pose_view():
			_deferred_pose_time += dt
			_deferred_clip_time += dt * pose_speed
			return
		_advance_loop_pose(dt, pose_speed)


func _outside_distant_pose_view() -> bool:
	var viewport := get_viewport()
	var camera := viewport.get_camera_3d()
	if camera == null:
		return false
	var center := global_position + Vector3.UP
	if camera.global_position.distance_squared_to(center) < DISTANT_POSE_DISTANCE_SQUARED:
		return false
	return camera.is_position_behind(center) or not viewport.get_visible_rect().grow(POSE_VIEWPORT_MARGIN).has_point(
		camera.unproject_position(center))


func _advance_loop_pose(delta: float, pose_speed: float) -> void:
	if _deferred_pose_time > 0.0:
		# Preserve clip time across variable walking speeds and keep real time for blends.
		var elapsed := delta + _deferred_pose_time
		pose_speed = (delta * pose_speed + _deferred_clip_time) / elapsed
		delta = elapsed
		_deferred_pose_time = 0.0
		_deferred_clip_time = 0.0
	# AnimationPlayer weights the incoming and outgoing clips on each advance.
	if _loop_blend_remaining > 0.0:
		_loop_blend_remaining = maxf(0.0, _loop_blend_remaining - delta * pose_speed)
	_animation.speed_scale = pose_speed
	_animation.advance(delta)


func update_locomotion(speed: float, delta: float, jitter_enabled: bool) -> void:
	update_action("WALK" if speed > 0.25 else "IDLE", speed, delta, jitter_enabled, 0.0)


static func _resolve_texture_kind(mat_name: String) -> String:
	var key := mat_name.to_lower()
	if "skin" in key:
		return "skin"
	if "bone" in key or "ivory" in key or "horn" in key:
		return "bone"
	if "wood" in key or "reed" in key or "straw" in key or "bark" in key or "oak" in key:
		return "wood"
	if "flint" in key or "stone" in key or "edge" in key or "slate" in key or "obsidian" in key:
		return "stone"
	if "hair" in key or "auburn" in key:
		return "wood"
	if "cloth" in key or "trim" in key or "leather" in key or "hide" in key or "fur" in key:
		return "hide"
	return "hide"


static func _make_skinned_shader_material(mesh_factory: Node, source: StandardMaterial3D, faction_color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	var mat_name: String = source.resource_name
	var is_trim := mat_name == "FactionTrim" or mat_name == "Mat_Trim"
	var tint := faction_color if is_trim else source.albedo_color
	var tex: Texture2D = source.albedo_texture
	if tex == null:
		tex = mesh_factory.get_gritty_texture(_resolve_texture_kind(mat_name))
	material.set_shader_parameter("base_color", tint)
	material.set_shader_parameter("roughness", source.roughness)
	material.set_shader_parameter("albedo_texture", tex)
	material.set_shader_parameter("snap_resolution", DEFAULT_SNAP_RESOLUTION)
	material.set_shader_parameter("jitter_intensity", DEFAULT_JITTER_INTENSITY)
	material.set_shader_parameter("enable_jitter", true)
	if source.emission_enabled and source.emission_energy_multiplier > 0.0:
		material.set_shader_parameter("emission_color", source.emission)
		material.set_shader_parameter("emission_energy", source.emission_energy_multiplier)
	return material


static func apply_materials(mesh_factory: Node, model: Node, faction_color: Color) -> Array[ShaderMaterial]:
	var materials: Array[ShaderMaterial] = []
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		if instance.mesh == null:
			continue
		if instance.material_override is StandardMaterial3D:
			var override_mat := _make_skinned_shader_material(mesh_factory, instance.material_override as StandardMaterial3D, faction_color)
			instance.material_override = override_mat
			materials.append(override_mat)
			continue
		for surface in range(instance.mesh.get_surface_count()):
			var imported := instance.get_surface_override_material(surface) as StandardMaterial3D
			if imported == null:
				imported = instance.mesh.surface_get_material(surface) as StandardMaterial3D
			if imported == null:
				continue
			var material := _make_skinned_shader_material(mesh_factory, imported, faction_color)
			instance.set_surface_override_material(surface, material)
			materials.append(material)
	return materials
