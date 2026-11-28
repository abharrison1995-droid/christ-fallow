extends RefCounted
## A terrain-sampled visual skirt under the building's existing solid footprint.

const MIN_DROP := 0.20
const MAX_DEPTH := 2.4
const TOP := 0.03
const GROUND_OVERLAP := 0.08


static func build(world: Transform3D, shape: Shape3D, height_at: Callable, material: Material) -> MeshInstance3D:
	var outline := _outline(shape)
	var bottoms := PackedFloat32Array()
	for point in outline:
		var world_point := world * Vector3(point.x, 0.0, point.y)
		var height: float = height_at.call(Vector2(world_point.x, world_point.z))
		bottoms.append(clampf(height - world_point.y - GROUND_OVERLAP, -MAX_DEPTH, TOP))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := 0
	for i in range(outline.size()):
		var next := (i + 1) % outline.size()
		if minf(bottoms[i], bottoms[next]) > -MIN_DROP:
			continue
		var a := Vector3(outline[i].x, TOP, outline[i].y)
		var b := Vector3(outline[next].x, TOP, outline[next].y)
		var a_low := Vector3(a.x, bottoms[i], a.z)
		var b_low := Vector3(b.x, bottoms[next], b.z)
		# Clockwise faces look out of the footprint. Skip a triangle at a buried endpoint.
		if bottoms[i] < TOP:
			_face(surface, a, a_low, b)
			faces += 1
		if bottoms[next] < TOP:
			_face(surface, b, a_low, b_low)
			faces += 1
	if faces == 0:
		return null
	surface.generate_normals()
	var skirt := MeshInstance3D.new()
	skirt.name = "TerrainFoundation"
	skirt.mesh = surface.commit()
	skirt.material_override = material
	return skirt


static func _outline(shape: Shape3D) -> PackedVector2Array:
	var points := PackedVector2Array()
	if shape is CylinderShape3D:
		for i in range(12):
			points.append(Vector2.from_angle(TAU * float(i) / 12.0) * shape.radius * 0.94)
	elif shape is BoxShape3D:
		var half := Vector2(shape.size.x, shape.size.z) * 0.47
		var corners := [Vector2(-half.x, -half.y), Vector2(half.x, -half.y),
			Vector2(half.x, half.y), Vector2(-half.x, half.y)]
		for i in range(corners.size()):
			for part in range(3):
				points.append(corners[i].lerp(corners[(i + 1) % 4], float(part) / 3.0))
	return points


static func _face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	surface.set_smooth_group(-1)
	for vertex: Vector3 in [a, b, c]:
		var along := vertex.x + vertex.z
		surface.set_uv(Vector2(along, vertex.y) * 0.6)
		surface.add_vertex(vertex)
