extends RefCounted
## Swept contact helpers and the small set of embedded visuals carried by a target.

const LIMIT_PER_TARGET := 8
const MODELS := {
	"ARROW": "res://assets/models/gear/projectiles/stuck_arrow_snapped.glb",
	"JAVELIN": "res://assets/models/gear/projectiles/stuck_javelin_snapped.glb",
}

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
		_remove(visual)
	_visuals.clear()


static func _remove(visual: Node3D) -> void:
	if not is_instance_valid(visual):
		return
	var parent := visual.get_parent()
	if parent != null:
		parent.remove_child(visual)
	visual.queue_free()


static func _build_visual(mesh_factory: Node, kind: String, tier: int) -> Node3D:
	var path: String = MODELS.get(kind, "")
	if not path.is_empty() and ResourceLoader.exists(path, "PackedScene"):
		var scene := load(path) as PackedScene
		if scene != null:
			return scene.instantiate() as Node3D
	var visual: Node3D = mesh_factory.build_projectile_mesh(kind, tier)
	# The flight model points along -Z. Shorten its shaft and leave its tip behind the entry.
	visual.scale.z = 0.38 if kind == "JAVELIN" else 0.34
	visual.position.z = 0.29 if kind == "JAVELIN" else 0.13
	return visual
