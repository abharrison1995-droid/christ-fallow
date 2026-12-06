extends RefCounted
## Connected floor cells for the Hollow Jaw playtest. A shared edge is an open portal.

const SPLITSTONE = preload("res://scripts/shaders/splitstone_cave.gdshader")

const ORIGIN := Vector3(12200.0, 0.0, 12000.0)
const ROCK_LAYER := 2
const PILOT_ORIGIN := Vector3(12000.0, 0.0, 12000.0)
const EXIT := Vector3(0.0, 1.595, 53.0)
const SPAWN := Vector3(0.0, 1.49, 51.0)
const FLINT := Vector3(6.1, 0.97, 40.0)
const EMBERS := Vector3(-3.0, 0.0, 10.0)
const FORD_X := -14.0
const FORD_BARRIER_Z := -26.5
const FLOOD_TABLE := Vector3(-10.0, 0.0, -11.0)
const SQUEEZE_NEAR := Vector3(-20.0, 0.04, -11.9)
const SQUEEZE_FAR := Vector3(-20.0, 0.04, -22.7)
const FORD_SOUTH := Vector3(FORD_X, 0.04, -12.0)
const FORD_NORTH := Vector3(FORD_X, 0.04, -32.3)
const SHELF_X := -5.5
const SHELF_SOUTH := Vector3(SHELF_X, 0.04, -12.3)
const SHELF_NORTH := Vector3(SHELF_X, 0.04, -32.3)
const SHELF_CREST := Vector3(SHELF_X, 1.84, -22.0)
const SHRINE := Vector3(41.0, 0.0, -62.0)
const SHORTCUT_GATE := Vector3(55.5, 0.0, -42.0)
const SHORTCUT := Vector3(59.1, 0.0, -39.2)
const BAT_PERCH := Vector3(-5.0, 7.4, 6.0)

# Sector, material tint, ceiling height and ordered XZ outline.
const SECTORS := [
	["Threshold", "78604e", 5.8, [Vector2(-4, 54), Vector2(4, 54), Vector2(4, 48), Vector2(-4, 48)]],
	["Entrance Bend", "755949", 5.8, [Vector2(-4, 48), Vector2(4, 48), Vector2(9, 40), Vector2(0, 40)]],
	["Lower Descent", "73594d", 6.3, [Vector2(0, 40), Vector2(9, 40), Vector2(4, 30), Vector2(-5, 30)]],
	["Hall Approach", "755b4d", 7.2, [Vector2(-5, 30), Vector2(4, 30), Vector2(4, 24), Vector2(-4, 24)]],
	["Bone Hall", "6e584b", 15.0, [Vector2(-22, 5), Vector2(-19, -3), Vector2(-17, -6), Vector2(-4, -6), Vector2(6, -9), Vector2(14, -5), Vector2(18, 2), Vector2(18, 8), Vector2(18, 15), Vector2(12, 22), Vector2(4, 24), Vector2(-4, 24), Vector2(-12, 23), Vector2(-20, 17)]],
	["Alcove Passage", "63554a", 6.8, [Vector2(18, 15), Vector2(18, 8), Vector2(23, 8), Vector2(28, 4), Vector2(32, 5), Vector2(31, 11), Vector2(28, 11), Vector2(24, 15)]],
	["Deep Dweller Alcove", "70624f", 9.5, [Vector2(31, 11), Vector2(32, 5), Vector2(36, 2), Vector2(46, 3), Vector2(51, 7), Vector2(53, 14), Vector2(49, 20), Vector2(39, 21), Vector2(33, 17)]],
	["South Bank", "58594f", 8.0, [Vector2(-20, -8), Vector2(-21, -13), Vector2(-19, -13), Vector2(-16, -13), Vector2(-12, -13), Vector2(-8, -13), Vector2(-3, -13), Vector2(-4, -6), Vector2(-17, -6)]],
	["Squeeze", "585349", 1.40, [Vector2(-21, -13), Vector2(-21, -21), Vector2(-19, -21), Vector2(-19, -13)]],
	["Squeeze Outlet", "57564c", 5.4, [Vector2(-21, -21), Vector2(-21, -25), Vector2(-16, -25), Vector2(-16, -21), Vector2(-19, -21)]],
	["Ford Inlet", "53615a", 7.0, [Vector2(-16, -13), Vector2(-16, -21), Vector2(-12, -21), Vector2(-12, -13)]],
	["Ford Pool", "4d5c57", 8.2, [Vector2(-16, -21), Vector2(-16, -25), Vector2(-12, -25), Vector2(-12, -21)]],
	["Ford Outlet", "495752", 8.0, [Vector2(-16, -25), Vector2(-16, -31), Vector2(-12, -31), Vector2(-12, -25)]],
	["Shelf Ascent", "6c6557", 7.5, [Vector2(-8, -13), Vector2(-8, -20), Vector2(-3, -20), Vector2(-3, -13)]],
	["Raised Shelf", "66635a", 8.5, [Vector2(-8, -20), Vector2(-8, -24), Vector2(-3, -24), Vector2(-3, -20)]],
	["Shelf Descent", "646157", 7.5, [Vector2(-8, -24), Vector2(-8, -31), Vector2(-3, -31), Vector2(-3, -24)]],
	["North Bank", "5b5a50", 8.5, [Vector2(-18, -34), Vector2(-17, -36), Vector2(-4, -36), Vector2(-2, -34), Vector2(-3, -31), Vector2(-8, -31), Vector2(-12, -31), Vector2(-16, -31)]],
	["Alpha Den", "655344", 12.5, [Vector2(-17, -36), Vector2(-23, -34), Vector2(-31, -37), Vector2(-33, -46), Vector2(-28, -54), Vector2(-17, -59), Vector2(-10, -57), Vector2(-4, -58), Vector2(0, -54), Vector2(0, -47), Vector2(-4, -40), Vector2(-4, -36)]],
	["Shrine Passage", "62534d", 7.8, [Vector2(0, -47), Vector2(0, -54), Vector2(4, -54), Vector2(8, -59), Vector2(13, -59), Vector2(13, -51), Vector2(10, -52), Vector2(6, -47)]],
	["Shrine Cavern", "6a574d", 17.5, [Vector2(13, -51), Vector2(13, -59), Vector2(22, -65), Vector2(33, -67), Vector2(43, -66), Vector2(51, -63), Vector2(57, -56), Vector2(58, -46), Vector2(57, -44), Vector2(54, -40), Vector2(53, -39), Vector2(45, -37), Vector2(36, -39), Vector2(26, -36), Vector2(17, -42)]],
	["Return Passage", "5e5d52", 6.1, [Vector2(57, -44), Vector2(63, -41), Vector2(60, -36), Vector2(54, -40)]],
]


static func floor_y(point: Vector2) -> float:
	if point.y >= 24.0:
		return (point.y - 24.0) * 0.055
	if point.x >= -8.0 and point.x <= -3.0 and point.y <= -13.0 and point.y >= -31.0:
		return 1.8 * clampf(minf((-13.0 - point.y) / 7.0, (point.y + 31.0) / 7.0), 0.0, 1.0)
	return 0.0


static func sector_at(point: Vector2) -> String:
	for row: Array in SECTORS:
		if Geometry2D.is_point_in_polygon(point, PackedVector2Array(row[3])):
			return row[0]
	return ""


static func build(host: Node3D) -> void:
	var edge_counts := {}
	var roof_heights := {}
	for row: Array in SECTORS:
		var outline := PackedVector2Array(row[3])
		for i in outline.size():
			var point := outline[i]
			var edge := _edge(point, outline[(i + 1) % outline.size()])
			edge_counts[edge] = int(edge_counts.get(edge, 0)) + 1
			roof_heights[point] = minf(float(row[2]), float(roof_heights.get(point, INF)))

	var blockout := _surface()
	var shrine_rock := _surface()
	var shrine_floor := _surface()
	for row: Array in SECTORS:
		var outline := PackedVector2Array(row[3])
		var ceiling: float = row[2]
		if row[0] in ["Shrine Cavern", "Return Passage"]:
			_add_sector(shrine_rock, outline, Color.WHITE, ceiling, edge_counts, roof_heights, shrine_floor)
		else:
			_add_sector(blockout, outline, Color(row[1]), ceiling, edge_counts, roof_heights)

	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.96
	_add_shell(host, "FracturedBlockout", blockout, material)
	_add_shell(host, "ShrineVault", shrine_rock, _splitstone_material(false))
	_add_shell(host, "ShrineFloor", shrine_floor, _splitstone_material(true))


static func _surface() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	return surface


static func _splitstone_material(for_floor: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SPLITSTONE
	material.set_shader_parameter("floor_surface", for_floor)
	return material


static func _add_shell(host: Node3D, label: String, surface: SurfaceTool, material: Material) -> void:
	surface.generate_normals()
	var mesh := surface.commit()
	var shell := MeshInstance3D.new()
	shell.name = label
	shell.mesh = mesh
	shell.material_override = material
	host.add_child(shell)
	var rock := StaticBody3D.new()
	rock.name = label + "Collision"
	rock.collision_layer = 1 | ROCK_LAYER
	rock.collision_mask = 0
	var hit_shape := CollisionShape3D.new()
	var concave := mesh.create_trimesh_shape()
	concave.backface_collision = true
	hit_shape.shape = concave
	rock.add_child(hit_shape)
	host.add_child(rock)


static func _add_sector(surface: SurfaceTool, outline: PackedVector2Array, tint: Color, ceiling: float,
		edge_counts: Dictionary, roof_heights: Dictionary, finished_floor: SurfaceTool = null) -> void:
	var floor_surface := finished_floor if finished_floor != null else surface
	var indices := Geometry2D.triangulate_polygon(outline)
	for i in range(0, indices.size(), 3):
		var a := outline[indices[i]]
		var b := outline[indices[i + 1]]
		var c := outline[indices[i + 2]]
		_add_triangle(floor_surface, _at(a, floor_y(a)), _at(b, floor_y(b)), _at(c, floor_y(c)), tint.lightened(0.09))
		if ceiling >= 12.0:
			continue
		var roof_a := _at(a, floor_y(a) + float(roof_heights[a]))
		var roof_b := _at(b, floor_y(b) + float(roof_heights[b]))
		var roof_c := _at(c, floor_y(c) + float(roof_heights[c]))
		var roof_center := (roof_a + roof_b + roof_c) / 3.0
		var crown := ceiling + floor_y(Vector2(roof_center.x, roof_center.z))
		if ceiling > 2.0:
			roof_center.y = minf(roof_center.y + 1.5, crown)
		_add_triangle(surface, roof_b, roof_a, roof_center, tint.darkened(0.2))
		_add_triangle(surface, roof_c, roof_b, roof_center, tint.darkened(0.2))
		_add_triangle(surface, roof_a, roof_c, roof_center, tint.darkened(0.2))

	var clockwise := Geometry2D.is_polygon_clockwise(outline)
	var center := Vector2.ZERO
	# The three large chamber outlines are visible from their center. A single high
	# vault keeps narrow portal roofs from cutting diagonally across the flight volume.
	if ceiling >= 12.0:
		for point: Vector2 in outline:
			center += point
		center /= float(outline.size())
	var vault := _at(center, ceiling + floor_y(center))
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		if ceiling >= 12.0:
			var roof_a := _at(a, floor_y(a) + float(roof_heights[a]))
			var roof_b := _at(b, floor_y(b) + float(roof_heights[b]))
			if finished_floor == null:
				_add_triangle(surface, roof_b, roof_a, vault, tint.darkened(0.2))
			else:
				_add_shrine_vault_face(surface, roof_b, roof_a, vault)
		if int(edge_counts[_edge(a, b)]) == 1:
			if finished_floor == null:
				_add_wall(surface, a, b, float(roof_heights[a]), float(roof_heights[b]), tint, clockwise)
			else:
				_add_shrine_wall(surface, a, b, float(roof_heights[a]), float(roof_heights[b]), clockwise)


static func _add_shrine_vault_face(surface: SurfaceTool, a: Vector3, b: Vector3, crown: Vector3) -> void:
	var break_point := a.lerp(b, 0.5).lerp(crown, 0.46)
	break_point.y -= 0.65 + absf(sin(a.x * 2.6 + b.z)) * 0.93
	var a_crease := a.lerp(crown, 0.57)
	var b_crease := b.lerp(crown, 0.57)
	_add_triangle(surface, a, b, break_point, Color.WHITE)
	_add_triangle(surface, b, b_crease, break_point, Color.WHITE)
	_add_triangle(surface, b_crease, crown, break_point, Color.WHITE)
	_add_triangle(surface, crown, a_crease, break_point, Color.WHITE)
	_add_triangle(surface, a_crease, a, break_point, Color.WHITE)


static func _add_shrine_wall(surface: SurfaceTool, a: Vector2, b: Vector2, height_a: float, height_b: float,
		clockwise: bool) -> void:
	var floor_a := _at(a, floor_y(a))
	var floor_b := _at(b, floor_y(b))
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
			var depth := taper * (0.23 + 0.86 * sin(seed * 1.21))
			rib.append(bottom + _at(outward * depth, height * level))
		rib.append(bottom + Vector3.UP * height)
		if not last.is_empty():
			for i in range(6):
				_add_triangle(surface, last[i], rib[i + 1], rib[i], Color.WHITE)
				_add_triangle(surface, last[i], last[i + 1], rib[i + 1], Color.WHITE)
		last = rib


static func _add_wall(surface: SurfaceTool, a: Vector2, b: Vector2, height_a: float, height_b: float,
		tint: Color, clockwise: bool) -> void:
	var bottom_a := _at(a, floor_y(a))
	var bottom_b := _at(b, floor_y(b))
	var roof_a := bottom_a + Vector3.UP * height_a
	var roof_b := bottom_b + Vector3.UP * height_b
	var slope := (b - a).normalized()
	var outward := Vector2(slope.y, -slope.x) * (-1.0 if clockwise else 1.0)
	var width := minf(a.distance_to(b) * 0.14, 1.6)
	var ledge := bottom_a.lerp(bottom_b, 0.41) + _at(outward * width, lerpf(height_a, height_b, 0.41) * 0.37)
	var shoulder := bottom_a.lerp(bottom_b, 0.63) + _at(outward * width * 0.7, lerpf(height_a, height_b, 0.63) * 0.70)
	_add_triangle(surface, bottom_a, ledge, bottom_b, tint)
	_add_triangle(surface, bottom_b, ledge, shoulder, tint)
	_add_triangle(surface, bottom_b, shoulder, roof_b, tint)
	_add_triangle(surface, roof_b, shoulder, roof_a, tint)
	_add_triangle(surface, roof_a, shoulder, ledge, tint)
	_add_triangle(surface, roof_a, ledge, bottom_a, tint)


static func _edge(a: Vector2, b: Vector2) -> Vector4:
	if a.x < b.x or (a.x == b.x and a.y < b.y):
		return Vector4(a.x, a.y, b.x, b.y)
	return Vector4(b.x, b.y, a.x, a.y)


static func _at(point: Vector2, height: float) -> Vector3:
	return Vector3(point.x, height, point.y)


static func _add_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	var variation := sin((a + b + c).dot(Vector3(1.83, 3.37, 1.13)))
	surface.set_color(tint.lightened(0.055 * maxf(variation, 0.0)).darkened(0.1 * maxf(-variation, 0.0)))
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)
