extends RefCounted
## Stateless builder for connected cave floor cells. A shared edge between two sectors is an open
## portal; every other edge becomes a ribbed Splitstone wall. Each sector row is
## [name, tint hex, ceiling height, ordered XZ outline]. Floor height comes from a Callable that maps
## an XZ point to a local height. The visible shell and its collision use the same triangles.

const SPLITSTONE = preload("res://scripts/shaders/splitstone_cave.gdshader")
const DEFAULT_ROCK_LAYER := 2


## Counts each outline edge across all sectors and records the lowest ceiling meeting each vertex.
static func edge_data(sectors: Array) -> Dictionary:
	var edge_counts := {}
	var roof_heights := {}
	for row: Array in sectors:
		var outline := PackedVector2Array(row[3])
		for i in outline.size():
			var point := outline[i]
			var edge := edge_key(point, outline[(i + 1) % outline.size()])
			edge_counts[edge] = int(edge_counts.get(edge, 0)) + 1
			roof_heights[point] = minf(float(row[2]), float(roof_heights.get(point, INF)))
	return {"edge_counts": edge_counts, "roof_heights": roof_heights}


static func sector_at(sectors: Array, point: Vector2) -> String:
	for row: Array in sectors:
		if Geometry2D.is_point_in_polygon(point, PackedVector2Array(row[3])):
			return row[0]
	return ""


static func surface() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	return tool


static func splitstone_material(for_floor: bool, expedition: bool = false) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SPLITSTONE
	material.set_shader_parameter("floor_surface", for_floor)
	material.set_shader_parameter("expedition_surface", expedition)
	return material


static func add_shell(host: Node3D, label: String, tool: SurfaceTool, material: Material, rock_layer: int = DEFAULT_ROCK_LAYER) -> void:
	tool.generate_normals()
	var mesh := tool.commit()
	var shell := MeshInstance3D.new()
	shell.name = label
	shell.mesh = mesh
	shell.material_override = material
	host.add_child(shell)
	var rock := StaticBody3D.new()
	rock.name = label + "Collision"
	rock.collision_layer = 1 | rock_layer
	rock.collision_mask = 0
	var hit_shape := CollisionShape3D.new()
	var concave := mesh.create_trimesh_shape()
	concave.backface_collision = true
	hit_shape.shape = concave
	rock.add_child(hit_shape)
	host.add_child(rock)


static func add_sector(tool: SurfaceTool, floor_tool: SurfaceTool, outline: PackedVector2Array, tint: Color,
		ceiling: float, edges: Dictionary, relief: float, floor_y: Callable) -> void:
	var edge_counts: Dictionary = edges["edge_counts"]
	var roof_heights: Dictionary = edges["roof_heights"]
	var indices := Geometry2D.triangulate_polygon(outline)
	for i in range(0, indices.size(), 3):
		var a := outline[indices[i]]
		var b := outline[indices[i + 1]]
		var c := outline[indices[i + 2]]
		add_triangle(floor_tool, at(a, floor_y.call(a)), at(b, floor_y.call(b)), at(c, floor_y.call(c)), tint.lightened(0.09))
		if ceiling >= 12.0:
			continue
		var roof_a := at(a, float(floor_y.call(a)) + float(roof_heights[a]))
		var roof_b := at(b, float(floor_y.call(b)) + float(roof_heights[b]))
		var roof_c := at(c, float(floor_y.call(c)) + float(roof_heights[c]))
		var roof_center := (roof_a + roof_b + roof_c) / 3.0
		var crown := ceiling + float(floor_y.call(Vector2(roof_center.x, roof_center.z)))
		if ceiling > 2.0:
			roof_center.y = minf(roof_center.y + 1.5, crown)
		add_triangle(tool, roof_b, roof_a, roof_center, tint.darkened(0.2))
		add_triangle(tool, roof_c, roof_b, roof_center, tint.darkened(0.2))
		add_triangle(tool, roof_a, roof_c, roof_center, tint.darkened(0.2))

	var clockwise := Geometry2D.is_polygon_clockwise(outline)
	var center := Vector2.ZERO
	# Large chambers are visible from their center. A single high vault keeps narrow portal roofs
	# from cutting diagonally across the open volume.
	if ceiling >= 12.0:
		for point: Vector2 in outline:
			center += point
		center /= float(outline.size())
	var vault := at(center, ceiling + float(floor_y.call(center)))
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		if ceiling >= 12.0:
			var roof_a := at(a, float(floor_y.call(a)) + float(roof_heights[a]))
			var roof_b := at(b, float(floor_y.call(b)) + float(roof_heights[b]))
			add_vault_face(tool, roof_b, roof_a, vault, tint)
		if int(edge_counts[edge_key(a, b)]) == 1:
			add_wall(tool, a, b, float(roof_heights[a]), float(roof_heights[b]), clockwise, tint, relief, floor_y)


static func add_vault_face(tool: SurfaceTool, a: Vector3, b: Vector3, crown: Vector3, tint: Color) -> void:
	var break_point := a.lerp(b, 0.5).lerp(crown, 0.46)
	break_point.y -= 0.65 + absf(sin(a.x * 2.6 + b.z)) * 0.93
	var a_crease := a.lerp(crown, 0.57)
	var b_crease := b.lerp(crown, 0.57)
	add_triangle(tool, a, b, break_point, tint)
	add_triangle(tool, b, b_crease, break_point, tint)
	add_triangle(tool, b_crease, crown, break_point, tint)
	add_triangle(tool, crown, a_crease, break_point, tint)
	add_triangle(tool, a_crease, a, break_point, tint)


static func add_wall(tool: SurfaceTool, a: Vector2, b: Vector2, height_a: float, height_b: float,
		clockwise: bool, tint: Color, relief: float, floor_y: Callable) -> void:
	var floor_a := at(a, floor_y.call(a))
	var floor_b := at(b, floor_y.call(b))
	var direction := (b - a).normalized()
	var outward := Vector2(direction.y, -direction.x) * (-1.0 if clockwise else 1.0)
	var sections := maxi(2, ceili(a.distance_to(b) / 2.0))
	var last := PackedVector3Array()
	# The ends stay on the portal and corner edges. Interior ribs stagger in both axes.
	for column in range(sections + 1):
		var t := float(column) / float(sections)
		var bottom := floor_a.lerp(floor_b, t)
		var height := lerpf(height_a, height_b, t)
		var taper := sin(t * PI) * minf(1.0, a.distance_to(b) * 0.36)
		var rib := PackedVector3Array([bottom])
		for ledge in range(1, 6):
			var seed := bottom.x * 1.74 + bottom.z * 2.13 + float(ledge) * 7.11
			var level := float(ledge) / 6.0 + 0.052 * taper * sin(seed)
			var depth := relief * taper * (0.23 + 0.86 * sin(seed * 1.21))
			rib.append(bottom + at(outward * depth, height * level))
		rib.append(bottom + Vector3.UP * height)
		if not last.is_empty():
			for i in range(6):
				add_triangle(tool, last[i], rib[i + 1], rib[i], tint)
				add_triangle(tool, last[i], last[i + 1], rib[i + 1], tint)
		last = rib


static func edge_key(a: Vector2, b: Vector2) -> Vector4:
	if a.x < b.x or (a.x == b.x and a.y < b.y):
		return Vector4(a.x, a.y, b.x, b.y)
	return Vector4(b.x, b.y, a.x, a.y)


static func at(point: Vector2, height: float) -> Vector3:
	return Vector3(point.x, height, point.y)


static func add_triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	var variation := sin((a + b + c).dot(Vector3(1.83, 3.37, 1.13)))
	tool.set_color(tint.lightened(0.055 * maxf(variation, 0.0)).darkened(0.1 * maxf(-variation, 0.0)))
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)
