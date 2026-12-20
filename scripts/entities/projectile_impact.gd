extends RefCounted

const GameData = preload("res://scripts/core/game_data.gd")
const Geometry = preload("res://scripts/entities/weapon_geometry.gd")
## Swept contact helpers and the small set of embedded visuals carried by a target.

const LIMIT_PER_TARGET := 8
const MODELS := {
	"ARROW": "res://assets/models/gear/projectiles/stuck_arrow_snapped.glb",
	"JAVELIN": "res://assets/models/gear/projectiles/stuck_javelin_snapped.glb",
}

static var _stuck_models: Dictionary[String, PackedScene] = {}

var _visuals: Array[Node3D] = []


static func sphere_contact(from: Vector3, to: Vector3, center: Vector3, radius: float) -> Variant:
	var offset := from - center
	var outside := offset.length_squared() - radius * radius
	if outside <= 0.0:
		return from
	var step := to - from
	var span := step.length_squared()
	var projection := offset.dot(step)
	var discriminant := projection * projection - span * outside
	if span <= 0.000001 or discriminant < 0.0:
		return null
	var fraction := (-projection - sqrt(discriminant)) / span
	return from + step * fraction if fraction >= 0.0 and fraction <= 1.0 else null


static func mesh_contact(mesh: MeshInstance3D, from: Vector3, to: Vector3) -> Variant:
	var local_from := mesh.to_local(from)
	var bounds := mesh.get_aabb()
	if bounds.has_point(local_from):
		return from
	var contact: Variant = bounds.intersects_segment(local_from, mesh.to_local(to))
	return mesh.to_global(contact) if contact is Vector3 else null


static func bone_anchor(skeleton: Skeleton3D, bone: int) -> Node3D:
	var name := "ProjectileBone%d" % bone
	var anchor := skeleton.get_node_or_null(name) as BoneAttachment3D
	if anchor == null:
		anchor = BoneAttachment3D.new()
		anchor.name = name
		anchor.bone_idx = bone
		skeleton.add_child(anchor)
		anchor.transform = skeleton.get_bone_global_pose(bone)
	return anchor


func stick(attachment: Node3D, kind: String, tier: int, pose: Transform3D) -> void:
	for i in range(_visuals.size() - 1, -1, -1):
		if not is_instance_valid(_visuals[i]) or not _visuals[i].is_inside_tree():
			_visuals.remove_at(i)
	if _visuals.size() >= LIMIT_PER_TARGET:
		_remove(_visuals.pop_front())
	var root := Node3D.new()
	root.name = "StuckProjectile"
	root.add_to_group("stuck_projectile")
	root.add_child(_build_visual(attachment.get_node("/root/MeshFactory"), kind, tier))
	root.transform = attachment.global_transform.affine_inverse() * pose
	attachment.add_child(root, true)
	_visuals.append(root)


func clear() -> void:
	for visual in _visuals:
		# The old rig may already have freed its attachments. A freed
		# reference cannot cross the typed Node3D call boundary.
		if is_instance_valid(visual):
			_remove(visual)
	_visuals.clear()


static func _remove(visual: Node3D) -> void:
	var parent := visual.get_parent()
	if parent != null:
		parent.remove_child(visual)
	visual.queue_free()


static func _build_visual(mesh_factory: Node, kind: String, tier: int) -> Node3D:
	var path: String = MODELS.get(kind, "")
	var scene: PackedScene = _stuck_models.get(kind)
	if scene == null and not path.is_empty() and ResourceLoader.exists(path, "PackedScene"):
		scene = load(path) as PackedScene
		if scene != null:
			_stuck_models[kind] = scene
	if scene != null:
		return scene.instantiate() as Node3D
	var visual: Node3D = mesh_factory.build_projectile_mesh(kind, tier)
	# The flight model points along -Z. Shorten its shaft and leave its tip behind the entry.
	visual.scale.z = 0.38 if kind == "JAVELIN" else 0.34
	visual.position.z = 0.29 if kind == "JAVELIN" else 0.13
	return visual

## Match the rendered shield, even when it projects beyond the old broad sphere.
## Only the raised face stops the entire shot. An idle offhand keeps its old rules.
static func shield_contact(unit, pc, start: Vector3, finish: Vector3) -> Dictionary:
	var raised: bool = unit._npc_guard_remaining > 0.0
	if unit.is_player_controlled and is_instance_valid(pc) and pc.leader_unit == unit:
		var solid: RefCounted = pc._chieftain_combat.solid
		raised = solid != null and solid.is_arm_active(0) and not solid.two_handed
	if not raised or not Geometry.SHIELDS.has(unit.get_equipped_offhand_id()):
		return {}
	var shield: Node3D = unit._projectile_shield()
	if not is_instance_valid(shield):
		return {}
	var nearest := INF
	var hit := {}
	for mesh: MeshInstance3D in shield.find_children("*", "MeshInstance3D", true, false):
		if not mesh.is_visible_in_tree() or is_embedded(mesh, shield):
			continue
		var point: Variant = mesh_contact(mesh, start, finish)
		if point is Vector3 and start.distance_squared_to(point) < nearest:
			nearest = start.distance_squared_to(point)
			hit = {"point": point, "shield": shield, "stopped": true, "zone": GameData.HitZone.ARMS}
	return hit


static func is_embedded(mesh: Node, shield: Node) -> bool:
	var parent := mesh.get_parent()
	while parent != null and parent != shield:
		if parent.is_in_group("stuck_projectile"):
			return true
		parent = parent.get_parent()
	return false


static func physical_contact(unit, start: Vector3, finish: Vector3, kind: String) -> Dictionary:
	var body: Node3D = unit._physical_body
	if not is_instance_valid(body) or not body.built:
		return {}
	var radius := 0.012 if kind == "ARROW" else (0.024 if kind == "JAVELIN" else 0.046)
	return body.resolve_physical_contact(start, finish, radius, true)


static func momentum_weapon(source: Dictionary, kg: float, speed: float) -> Dictionary:
	var result := source.duplicate()
	var impulse := kg * speed
	result.physical_momentum = impulse
	result.strength_band = 3 if impulse >= 16.0 else (2 if impulse >= 7.0 else 1)
	result.physical_knockback_speed = minf(5.0, impulse * 0.15)
	result.physical_stagger = clampf((impulse - 4.0) * 0.018, 0.0, 0.46)
	result.projectile_impulse = true
	return result

## Deflect only on a swept intersection with a live shaft, never an aim cone.
static func interception(unit, pc, start: Vector3, finish: Vector3) -> Dictionary:
	var nearest := {}
	if unit.is_player_controlled and is_instance_valid(pc) and pc.leader_unit == unit:
		var solid: RefCounted = pc._chieftain_combat.solid
		if solid == null:
			return {}
		for side in 2:
			if not solid.is_arm_active(side) or not solid.world_ready[side] or (side == 0 and solid.two_handed):
				continue
			var id: String = solid.active_weapon_for_side(side)
			if id != "UNARMED" and not Geometry.SHIELDS.has(id):
				var hit := _shaft(start, finish, solid.world_butt[side], solid.world_tip[side], id)
				if not hit.is_empty() and (nearest.is_empty() or start.distance_squared_to(hit.point) < start.distance_squared_to(nearest.point)):
					nearest = hit
	elif unit._npc_melee_swing != null or unit._npc_guard_remaining > 0.0:
		var id: String = unit.get_equipped_weapon_id()
		if id != "UNARMED" and Geometry.is_melee(id) and is_instance_valid(unit._skinned_trial) and unit._skinned_trial.measure_melee_weapon():
			var segment: PackedVector3Array = unit._skinned_trial.weapon_segment()
			nearest = _shaft(start, finish, segment[0], segment[1], id)
	return nearest


static func _shaft(start: Vector3, finish: Vector3, butt: Vector3, tip: Vector3, id: String) -> Dictionary:
	var points := Geometry3D.get_closest_points_between_segments(start, finish, butt, tip)
	var spec := Geometry.spec_for(id)
	var radius := float(spec.head_radius if points[1].distance_to(tip) < 0.12 else spec.haft_radius) + 0.012
	if points[0].distance_squared_to(points[1]) > radius * radius:
		return {}
	var normal := (points[0] - points[1]).normalized()
	if not normal.is_normalized():
		normal = (tip - butt).cross(finish - start).normalized()
	if not normal.is_normalized():
		normal = (start - finish).normalized()
	return {"point": points[0], "parry_normal": normal}
