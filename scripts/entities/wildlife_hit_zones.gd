extends RefCounted
## Animated wildlife markers and fallback bone anchors for earlier rigs.

const Impact = preload("res://scripts/entities/projectile_impact.gd")

enum Zone { HEAD, BODY, LEGS }

var _markers: Array[MeshInstance3D] = []
var _skeleton: Skeleton3D
var _body_bone := -1
var _head_bone := -1
var _legs: Array[int] = []


func bind(visual: Node3D) -> void:
	_markers.clear()
	_legs.clear()
	var skeletons := visual.find_children("*", "Skeleton3D", true, false)
	_skeleton = null if skeletons.is_empty() else skeletons[0] as Skeleton3D
	_body_bone = _skeleton.find_bone("Body") if _skeleton != null else -1
	_head_bone = _skeleton.find_bone("Head") if _skeleton != null else -1
	if _skeleton != null:
		for i in _skeleton.get_bone_count():
			var bone_name := _skeleton.get_bone_name(i)
			if bone_name.begins_with("Fore.") or bone_name.begins_with("Hind.") or bone_name.begins_with("LowerHind."):
				_legs.append(i)
	for child in visual.find_children("HitZone_*", "MeshInstance3D", true, false):
		var marker := child as MeshInstance3D
		if marker.mesh == null:
			continue
		marker.hide()
		if _marker_zone(marker) >= 0:
			_markers.append(marker)
			# Imported attachments sit at the origin until the skeleton's first update, which would stack every zone.
			var attachment := marker.get_parent() as BoneAttachment3D
			if attachment != null:
				attachment.on_skeleton_update()


## Forgets the markers and bones of a visual that is about to be freed, so queries fall back to the capsule.
func unbind() -> void:
	_markers.clear()
	_legs.clear()
	_skeleton = null
	_body_bone = -1
	_head_bone = -1


func has_markers() -> bool:
	return not _markers.is_empty()


func center(zone: Zone, fallback: Vector3) -> Vector3:
	for marker in _markers:
		if _marker_zone(marker) == zone:
			return marker.to_global(marker.get_aabb().get_center())
	return fallback


func posed_head(fallback: Vector3) -> Vector3:
	if _head_bone >= 0:
		return _bone_position(_head_bone)
	return fallback


func first_contact(from: Vector3, to: Vector3) -> Dictionary:
	var best := INF
	var hit := {}
	for marker in _markers:
		var contact: Variant = Impact.mesh_contact(marker, from, to)
		if contact is Vector3:
			var distance := from.distance_squared_to(contact)
			if distance < best:
				best = distance
				hit = {"zone": _marker_zone(marker), "point": contact, "marker": marker}
	return hit


func attachment_for(hit: Dictionary, visual: Node3D) -> Node3D:
	var marker: MeshInstance3D = hit.get("marker")
	if marker != null:
		var parent := marker.get_parent() as Node3D
		while parent != null and parent != visual:
			if parent is BoneAttachment3D:
				return parent
			parent = parent.get_parent() as Node3D
	var bone := hit_bone(hit)
	return Impact.bone_anchor(_skeleton, bone) if bone >= 0 else visual


func hit_bone(hit: Dictionary) -> int:
	var marker: MeshInstance3D = hit.get("marker")
	if marker != null:
		var parent := marker.get_parent()
		while parent != null and parent != _skeleton:
			if parent is BoneAttachment3D:
				return parent.bone_idx
			parent = parent.get_parent()
	var bone := -1
	match hit["zone"]:
		Zone.HEAD:
			bone = _head_bone
		Zone.BODY:
			bone = _body_bone
		Zone.LEGS:
			var closest := INF
			for leg in _legs:
				var distance := _bone_position(leg).distance_squared_to(hit["point"])
				if distance < closest:
					closest = distance
					bone = leg
	return bone


func _bone_position(bone: int) -> Vector3:
	return _skeleton.to_global(_skeleton.get_bone_global_pose(bone).origin)


static func _marker_zone(marker: MeshInstance3D) -> int:
	if marker.name.begins_with("HitZone_Head"):
		return Zone.HEAD
	if marker.name.begins_with("HitZone_Body"):
		return Zone.BODY
	if marker.name.begins_with("HitZone_Legs"):
		return Zone.LEGS
	return -1
