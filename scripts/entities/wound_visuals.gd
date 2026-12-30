extends RefCounted
## Surface marks use mesh rest space so animation carries the affected patch.

const SHADER := preload("res://scripts/shaders/psx_unit_skinned.gdshader")
const LIMIT := 8
const LIFETIME := 60.0
const REST_MESH := &"wound_rest_mesh"

enum Surface { SKIN, FUR, SCALE, HIDE }

static var _mesh_cache: Dictionary = {}

var _root: Node3D
var _skeleton: Skeleton3D
var _parts: Array[Dictionary] = []
var _materials: Array[ShaderMaterial] = []
var _points := PackedVector4Array()
var _directions := PackedVector4Array()
var _next := 0
var _rendered_at := 0.0
var count := 0


func bind(visual: Node3D, skeleton: Skeleton3D, wildlife_surface: int = -1, preserve_vertex_color: bool = false) -> void:
	_root = skeleton if skeleton != null else visual
	_skeleton = skeleton
	_points.resize(LIMIT)
	_directions.resize(LIMIT)
	for node in visual.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null or part.name.begins_with("HitZone_") or not part.is_visible_in_tree():
			continue
		var rest_transform := _root.global_transform.affine_inverse() * part.global_transform
		var source := part.mesh
		var overrides := {}
		var wounded := false
		var needs_custom0 := false
		for i in source.get_surface_count():
			var previous: Material = part.material_override
			if previous == null:
				previous = part.get_surface_override_material(i)
			if previous == null:
				previous = source.surface_get_material(i)
			overrides[i] = previous
			var merged_wound: bool = previous is ShaderMaterial and previous.get_meta("merged_wound_surface", false) == true
			var authored: Material = source.surface_get_material(i) if previous is ShaderMaterial else previous
			var response := 0 if merged_wound else (wildlife_surface if wildlife_surface >= 0 else _surface_response(authored))
			if response < 0:
				continue
			var material := previous as ShaderMaterial
			if material == null and previous is StandardMaterial3D:
				material = _wildlife_material(previous, preserve_vertex_color)
			if material == null or material.shader != SHADER:
				continue
			overrides[i] = material
			wounded = true
			if not source is ArrayMesh or (source.surface_get_format(i) & Mesh.ARRAY_FORMAT_CUSTOM0) == 0:
				needs_custom0 = true
			material.set_shader_parameter("wound_mesh_to_rest", Projection(rest_transform))
			if not merged_wound:
				material.set_shader_parameter("wound_surface", response)
			_materials.append(material)
		if not wounded:
			continue
		if needs_custom0:
			part.mesh = _with_rest_positions(source)
		part.material_override = null
		for surface: int in overrides:
			part.set_surface_override_material(surface, overrides[surface])
		_parts.append({"node": part, "rest": rest_transform, "binds": _bone_binds(part.skin)})


static func _with_rest_positions(source: Mesh) -> Mesh:
	var cacheable := not source.resource_path.is_empty()
	if cacheable and _mesh_cache.has(source):
		return _mesh_cache[source]
	# Units of a lineage share merged meshes without a path. The copy lives as long as its source.
	if source.has_meta(REST_MESH):
		return source.get_meta(REST_MESH)
	var result := ArrayMesh.new()
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		# Vertices are three packed floats, which is the CUSTOM0 layout.
		arrays[Mesh.ARRAY_CUSTOM0] = vertices.to_byte_array().to_float32_array()
		var flags := Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		var bones: Variant = arrays[Mesh.ARRAY_BONES]
		if bones != null and bones.size() == vertices.size() * 8:
			flags |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		result.surface_set_material(surface, source.surface_get_material(surface))
	if cacheable:
		_mesh_cache[source] = result
	elif source is ArrayMesh:
		source.set_meta(REST_MESH, result)
	return result


func _bone_binds(skin: Skin) -> Dictionary:
	var binds := {}
	if skin != null and _skeleton != null:
		for i in skin.get_bind_count():
			var bone := skin.get_bind_bone(i)
			if bone < 0:
				bone = _skeleton.find_bone(skin.get_bind_name(i))
			if bone >= 0:
				binds[bone] = skin.get_bind_pose(i)
	return binds


static func _surface_response(source: Material) -> int:
	var name := source.resource_name.to_lower() if source != null else ""
	if "skin" in name:
		return Surface.SKIN
	if "fin" in name or "scale" in name:
		return Surface.SCALE
	if "fur" in name:
		return Surface.FUR
	if "hide" in name or "leather" in name or "trim" in name:
		return Surface.HIDE
	return -1


static func _wildlife_material(source: StandardMaterial3D, preserve_vertex_color: bool = false) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("base_color", source.albedo_color)
	# Imported wildlife colour is authored RGB; unlike merged humanoids its
	# alpha does not encode the wound surface type.
	if preserve_vertex_color and source.vertex_color_use_as_albedo:
		material.set_shader_parameter("use_vertex_color", true)
		material.set_shader_parameter("vertex_color_surface_code", false)
	if source.albedo_texture != null:
		material.set_shader_parameter("albedo_texture", source.albedo_texture)
	material.set_shader_parameter("roughness", source.roughness)
	material.set_shader_parameter("enable_jitter", false)
	return material


func add_hit(point: Vector3, direction: Vector3, bone: int, damage_type: int, ratio: float, now: float) -> void:
	if _materials.is_empty():
		return
	var world_to_rest := _rest_transform(point, bone)
	var center := world_to_rest * point
	var tangent := world_to_rest.basis * direction
	# The hit direction often points through the surface. Use its sideways axis
	# for the mark, keeping a slight fall across the body.
	tangent = Vector3.UP.cross(tangent.normalized()) + Vector3.UP * 0.30
	_points[_next] = Vector4(center.x, center.y, center.z, float(damage_type + 1) + clampf(ratio * 2.5, 0.05, 0.99))
	tangent = tangent.normalized()
	_directions[_next] = Vector4(tangent.x, tangent.y, tangent.z, now)
	_next = (_next + 1) % LIMIT
	count = mini(count + 1, LIMIT)
	var prefs := _preferences()
	if count == 1 and prefs != null and not prefs.changed.is_connected(_apply_preferences):
		prefs.changed.connect(_apply_preferences)
		_apply_preferences()
	_rendered_at = now
	for material in _materials:
		material.set_shader_parameter("wound_count", count)
		material.set_shader_parameter("wound_points", _points)
		material.set_shader_parameter("wound_tangents", _directions)
		material.set_shader_parameter("wound_time", now)


static func _preferences() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("Preferences") if tree != null else null


func _apply_preferences() -> void:
	var prefs := _preferences()
	if prefs == null:
		return
	for material in _materials:
		material.set_shader_parameter("wound_gore", prefs.get_value("gore"))
		material.set_shader_parameter("static_wounds", prefs.get_value("reduced_motion"))


func _rest_transform(point: Vector3, bone: int) -> Transform3D:
	if _skeleton != null and bone >= 0:
		for part in _parts:
			if part["binds"].has(bone):
				var bind: Transform3D = part["binds"][bone]
				var pose := _skeleton.get_bone_global_pose(bone)
				return (_skeleton.global_transform * pose * bind).affine_inverse()
	var best := INF
	var result := _root.global_transform.affine_inverse()
	for part in _parts:
		var mesh: MeshInstance3D = part["node"]
		var bounds := mesh.get_aabb()
		var local := mesh.to_local(point)
		var closest := local.clamp(bounds.position, bounds.end)
		var distance := point.distance_squared_to(mesh.to_global(closest))
		if distance < best:
			best = distance
			result = part["rest"] * mesh.global_transform.affine_inverse()
	return result


func clear() -> void:
	if count == 0:
		return
	count = 0
	_next = 0
	var prefs := _preferences()
	if prefs != null and prefs.changed.is_connected(_apply_preferences):
		prefs.changed.disconnect(_apply_preferences)
	for material in _materials:
		material.set_shader_parameter("wound_count", 0)


func expire(now: float) -> void:
	if count == 0:
		return
	if now - _directions[(_next + LIMIT - 1) % LIMIT].w >= LIFETIME:
		clear()
	elif now - _rendered_at >= 0.15:
		_rendered_at = now
		for material in _materials:
			material.set_shader_parameter("wound_time", now)
