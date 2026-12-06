extends RefCounted
## Hollow Jaw's fitted wall stone, murals, seeps and light sources.

const Layout = preload("res://scripts/systems/hollow_jaw_layout.gd")
const SPLITSTONE = preload("res://scripts/shaders/splitstone_cave.gdshader")
const STONE_MODELS := "res://assets/models/cave/shrine/"
const LIGHT_MODELS := "res://assets/models/cave/cave_entry_and_light/"
const LORE_MODELS := "res://assets/models/cave/cave_sound_and_lore/"

# [name, wall start, wall end, fraction along the edge, height above floor]
const STRATA := [
	["ThresholdStrata", Vector2(-4, 48), Vector2(-4, 54), 0.52, 2.58],
	["EntranceBendStrata", Vector2(-4, 48), Vector2(0, 40), 0.57, 2.72],
	["DescentStrata", Vector2(9, 40), Vector2(4, 30), 0.46, 2.71],
	["HallApproachStrata", Vector2(-5, 30), Vector2(-4, 24), 0.5, 2.82],
	["BoneHallWestStrata", Vector2(-20, 17), Vector2(-22, 5), 0.55, 3.6],
	["BoneHallEastStrata", Vector2(18, 2), Vector2(18, 8), 0.47, 3.8],
	["AlcovePassageStrata", Vector2(23, 8), Vector2(28, 4), 0.5, 2.7],
	["DwellerHearthStrata", Vector2(36, 2), Vector2(46, 3), 0.62, 3.1],
	["SouthBankStrata", Vector2(-3, -13), Vector2(-4, -6), 0.5, 2.65],
	["FordStrata", Vector2(-12, -25), Vector2(-12, -31), 0.54, 2.8],
	["ShelfStrata", Vector2(-3, -20), Vector2(-3, -24), 0.50, 2.6],
	["NorthBankStrata", Vector2(-4, -36), Vector2(-2, -34), 0.50, 2.65],
	["AlphaDenWestStrata", Vector2(-31, -37), Vector2(-33, -46), 0.65, 3.45],
	["AlphaDenDeepStrata", Vector2(-28, -54), Vector2(-17, -59), 0.53, 3.2],
	["ShrinePassageStrata", Vector2(4, -54), Vector2(8, -59), 0.52, 2.72],
]

# [lore asset, wall start, wall end, fraction along the edge, width, interaction point, Chronicle text]
const MURALS := [
	["handprints_wall", Vector2(4, 48), Vector2(9, 40), 0.53, 2.7, Vector3(4.4, 1.04, 43.4),
		"Ochre handprints point back to the entrance."],
	["founding_hearth", Vector2(-4, 24), Vector2(-12, 23), 0.56, 3.4, Vector3(-8.8, 0.0, 21.5),
		"Ash marks a hearth kept warm across many winters."],
	["great_flood", Vector2(-20, -8), Vector2(-21, -13), 0.43, 2.65, Vector3(-18.5, 0.0, -10.4),
		"A flood line cuts across the old wall paintings."],
	["deep_dwellers", Vector2(36, 2), Vector2(46, 3), 0.58, 3.1, Vector3(40.0, 0.0, 5.4),
		"Two tall figures stand beside a smaller one."],
]

# These seeps lie outside the walked centerlines. Flood height still controls the ford itself.
const SEEPS := [
	["DescentSeep", Vector2(0.0, 37.2), 0.55, -0.38],
	["BoneHallSeep", Vector2(-16.5, 17.2), 0.88, -0.25],
	["AlcoveSeep", Vector2(49.4, 15.8), 0.75, 0.8],
	["SouthBankSeep", Vector2(-5.9, -9.5), 0.75, 0.32],
	["NorthBankSeep", Vector2(-16.7, -33.9), 0.60, -0.8],
	["AlphaDenSeep", Vector2(-27.1, -51.5), 1.1, 0.58],
]


static func build(expedition, host: Node3D) -> void:
	var shell := host.get_node("ExpeditionStone") as MeshInstance3D
	var faces := shell.mesh.get_faces()
	for row: Array in STRATA:
		var a: Vector2 = row[1]
		var b: Vector2 = row[2]
		var along: float = row[3]
		var lift := Layout.floor_y(a.lerp(b, along)) + float(row[4])
		var width := minf(8.0, a.distance_to(b) * 0.73)
		var piece := _wall_piece(expedition, faces, "shrine_wall_strata", row[0], a, b, along,
			Vector2(width, 8.0), lift, [lift + 0.3, lift + 1.25], 0.62)
		if piece != null:
			_add_solid_collision(host, piece, piece.name)
	for row: Array in MURALS:
		var a: Vector2 = row[1]
		var b: Vector2 = row[2]
		var along: float = row[3]
		var floor := Layout.floor_y(a.lerp(b, along)) - 0.08
		var width: float = row[4]
		var piece := _wall_piece(expedition, faces, "shrine_painted_panel", str(row[0]).to_pascal_case() + "Mural",
			a, b, along, Vector2(width, 3.2), floor, [floor + 0.4, floor + 1.0, floor + 1.8], 0.42)
		if piece != null:
			_paint_panel(piece, row[0])
			_add_solid_collision(host, piece, piece.name)
	for row: Array in SEEPS:
		var point: Vector2 = row[1]
		var yaw: float = row[3]
		var size: float = row[2]
		var floor := Layout.floor_y(point)
		var pool: Node3D = expedition._add_asset(STONE_MODELS + "shrine_wet_patch.glb", row[0],
			_at(point, floor + 0.012), size, yaw)
		if pool != null:
			var rise := Layout.floor_y(point + Vector2.DOWN * 0.5) - Layout.floor_y(point + Vector2.UP * 0.5)
			pool.basis = (Basis(Vector3.RIGHT, -atan(rise)) * Basis(Vector3.UP, yaw)).scaled(Vector3.ONE * size)

	_add_floor_dressing(expedition, host)
	_add_room_lights(expedition, faces)


static func _wall_piece(expedition, faces: PackedVector3Array, asset: String, label: String, a: Vector2,
		b: Vector2, along: float, widths: Vector2, lift: float, heights: Array, front: float) -> Node3D:
	var inward := _wall_inward(a, b)
	var relief := wall_relief(faces, a, b, inward, along, widths.x, heights)
	if not is_finite(relief.y):
		return null
	var point := a.lerp(b, along) + inward * (relief.y + 0.22 - front)
	var piece: Node3D = expedition._add_asset(STONE_MODELS + asset + ".glb", label, _at(point, lift), 1.0,
		atan2(inward.x, inward.y))
	if piece != null:
		piece.scale.x = widths.x / widths.y
	return piece


static func _paint_panel(piece: Node3D, lore: String) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = SPLITSTONE
	paint.set_shader_parameter("painted_panel", true)
	paint.set_shader_parameter("pigments", load(LORE_MODELS + "lore_%s_%s.png" % [lore, lore]))
	for instance: MeshInstance3D in _meshes(piece):
		var mesh_name := str(instance.name).to_lower().replace(" ", "_")
		if mesh_name.begins_with("panel_foot"):
			continue
		if not mesh_name.begins_with("painted_panel_face"):
			# The Shrine's stencils stay on its own panels.
			instance.hide()
			continue
		for surface in instance.mesh.get_surface_count():
			var rock := instance.mesh.surface_get_material(surface)
			if rock != null and rock.resource_name.begins_with("Pale strata"):
				instance.set_surface_override_material(surface, paint)


static func _add_floor_dressing(expedition, host: Node3D) -> void:
	for row: Array in [
		[LORE_MODELS + "cave_stalagmite_small.glb", "HallStalagmites", Vector2(-17.5, 14), 2.4, 0.3],
		["res://assets/models/props/festivals/bones.glb", "HallBoneCairn", Vector2(-12.2, 21.1), 0.78, 0.9],
		["res://assets/models/props/festivals/bones.glb", "DenBones", Vector2(-25.6, -53.4), 0.56, 2.3],
		[STONE_MODELS + "shrine_splitstone_ledge.glb", "DenFallenStrata", Vector2(-28.1, -42.8), 0.98, -0.92],
		[LORE_MODELS + "cave_cavein_debris.glb", "CaveInDebris", Vector2(-27.8, -39.2), 0.62, 0.66],
	]:
		var point: Vector2 = row[2]
		var piece: Node3D = expedition._add_asset(row[0], row[1], _at(point, Layout.floor_y(point)), row[3], row[4])
		if piece != null:
			_add_solid_collision(host, piece, piece.name)

	for row: Array in [
		["cave_light_ember_pit", "EmberPit", Layout.EMBERS, 0.83],
		["cave_light_ember_pit", "DwellerEmberPit", Vector3(44.1, 0.0, 7.5), 1.07],
		["cave_light_glow_worm_patch", "WormTrail", Vector3(-2.6, 1.49, 51.0), 0.90],
		["cave_light_glow_fungus", "BankFungus", Vector3(-7.7, 0.0, -10.5), 1.4],
		["cave_light_glow_fungus", "SqueezeNearFungus", Vector3(-20.6, 0.0, -12.2), 0.87],
		["cave_light_glow_fungus", "SqueezeOutletFungus", Vector3(-20.55, 0.0, -23.7), 1.02],
		["cave_light_glow_fungus", "NorthBankFungus", Vector3(-16.4, 0.0, -34.2), 1.27],
	]:
		expedition._add_asset(LIGHT_MODELS + str(row[0]) + ".glb", row[1], row[2], row[3])


static func _add_room_lights(expedition, faces: PackedVector3Array) -> void:
	_add_sconce(expedition, faces, "EntrySconce", Vector2(-4, 48), Vector2(-4, 54), 0.51, 1.94)
	_add_sconce(expedition, faces, "DescentSconce", Vector2(4, 30), Vector2(9, 40), 0.28, 2.23)
	_add_sconce(expedition, faces, "AlcovePathSconce", Vector2(23, 8), Vector2(28, 4), 0.65, 2.1)
	for row: Array in [
		["Entrance", Vector3(0, 4.25, 52), "f5c491", 1.62, 11.5],
		["Entrance Bend", Vector3(5.1, 3.4, 41), "e6a877", 1.45, 12.8],
		["Hall Approach", Vector3(-1.0, 3.7, 28), "ebba87", 1.19, 13.0],
		["Bone Hall", Vector3(-5, 7.3, 7), "c5b3a0", 1.65, 24.0],
		["Bone Hall Rim", Vector3(10, 8, 0.5), "b4c8c8", 1.62, 18.0],
		["EmberLight", Layout.EMBERS + Vector3.UP * 1.25, "f2a56f", 2.06, 12.0],
		["Alcove Path", Vector3(23.2, 3.0, 10), "dbb786", 1.15, 12.0],
		["Alcove Hearth", Vector3(43.5, 2.3, 8.6), "e9b17d", 2.34, 15.5],
		["Alcove Rim", Vector3(38.1, 5.2, 14.8), "a4b8a8", 1.18, 12.0],
		["South Bank", Vector3(-12.5, 3.7, -10), "a2c6b6", 1.56, 13.0],
		["Ford", Vector3(-14, 2.7, -24), "86aeb5", 1.24, 10.5],
		["Shelf Crest", Layout.SHELF_CREST + Vector3.UP * 2.8, "bdd6aa", 1.58, 13.0],
		["North Bank", Vector3(-8.5, 3.5, -33), "afd1bf", 1.50, 13.0],
		["Alpha Den", Vector3(-16, 6.6, -47), "d09e77", 1.84, 20.0],
		["AlphaDenRim", Vector3(-24.0, 4.0, -50.8), "b1b8c5", 1.43, 13.5],
		["Shrine Approach", Vector3(7.5, 4, -53.5), "d69c72", 1.30, 12.0],
	]:
		expedition._add_fixed_light(row[0], row[1], Color(row[2]), row[3], row[4])


static func _add_sconce(expedition, faces: PackedVector3Array, label: String, a: Vector2, b: Vector2,
		along: float, lift: float) -> void:
	var inward := _wall_inward(a, b)
	var point := a.lerp(b, along)
	var height := Layout.floor_y(point) + lift
	var relief := wall_relief(faces, a, b, inward, along, 0.24, [height + 0.13])
	if not is_finite(relief.y):
		return
	point += inward * (relief.y - 0.06)
	expedition._add_asset(LIGHT_MODELS + "cave_light_wall_sconce.glb", label, _at(point, height), 1.05,
		atan2(-inward.x, -inward.y))
	var lamp := _at(point + inward * 0.58, height + 0.46)
	expedition._add_fixed_light(label + "Light", lamp, Color("ffb46f"), 1.4, 5.7)


static func add_ford_barrier(host: Node3D) -> StaticBody3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var edges := PackedVector3Array([
		Vector3(-2.35, -0.12, 0.40), Vector3(-2.37, 2.36, 0.21), Vector3(-1.48, 2.67, 0.44),
		Vector3(-0.74, 2.39, 0.32), Vector3(0.72, 2.71, 0.24), Vector3(1.62, 2.39, 0.42),
		Vector3(2.36, 2.48, 0.28), Vector3(2.35, -0.12, 0.40),
	])
	var crest := Vector3(-0.21, 1.09, 0.56)
	var reverse := Vector3(0.24, 1.34, -0.60)
	for i in edges.size():
		var a := edges[i]
		var b := edges[(i + 1) % edges.size()]
		var c := Vector3(a.x, a.y, -a.z)
		var d := Vector3(b.x, b.y, -b.z)
		var shade := Color("646454").darkened(float(i % 3) * 0.09)
		_triangle(surface, a, b, crest, shade)
		_triangle(surface, d, c, reverse, shade)
		_triangle(surface, a, c, d, shade)
		_triangle(surface, a, d, b, shade)
	surface.generate_normals()
	var stone := MeshInstance3D.new()
	stone.name = "FordBlockerVisual"
	stone.position = Vector3(Layout.FORD_X, 0.0, Layout.FORD_BARRIER_Z)
	stone.mesh = surface.commit()
	var material := ShaderMaterial.new()
	material.shader = SPLITSTONE
	material.set_shader_parameter("expedition_surface", true)
	stone.material_override = material
	host.add_child(stone)
	return _add_solid_collision(host, stone, "FordBlocker")


static func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	surface.set_color(color)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)


static func _add_solid_collision(host: Node3D, piece: Node3D, label: String) -> StaticBody3D:
	var faces := PackedVector3Array()
	var to_local := host.global_transform.affine_inverse()
	to_local.origin -= piece.position
	for instance: MeshInstance3D in _meshes(piece):
		if instance.mesh == null or not instance.visible:
			continue
		var transform := to_local * instance.global_transform
		for vertex: Vector3 in instance.mesh.get_faces():
			faces.append(transform * vertex)
	var rock := ConcavePolygonShape3D.new()
	rock.set_faces(faces)
	rock.backface_collision = true
	var collider := CollisionShape3D.new()
	collider.shape = rock
	var body := StaticBody3D.new()
	body.name = label + "Collision"
	body.position = piece.position
	body.collision_layer = 1 | Layout.ROCK_LAYER
	body.collision_mask = 0
	body.add_child(collider)
	host.add_child(body)
	return body


static func _meshes(piece: Node3D) -> Array[Node]:
	var instances := piece.find_children("*", "MeshInstance3D", true, false)
	if piece is MeshInstance3D:
		instances.append(piece)
	return instances


static func _wall_inward(a: Vector2, b: Vector2) -> Vector2:
	var direction := (b - a).normalized()
	var left := Vector2(-direction.y, direction.x)
	return left if not Layout.sector_at(a.lerp(b, 0.5) + left * 0.1).is_empty() else -left


## Sample the rock surface behind a mounted piece, with negative depth indicating a recess.
static func wall_relief(faces: PackedVector3Array, a: Vector2, b: Vector2, inward: Vector2, along: float,
		width: float, heights: Array) -> Vector2:
	var direction := (b - a).normalized()
	var line := a.lerp(b, along)
	var near := PackedVector3Array()
	var reach := width * 0.5 + 4.0
	for i in range(0, faces.size(), 3):
		var centroid := (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
		if Vector2(centroid.x, centroid.z).distance_to(line) <= reach:
			near.append_array([faces[i], faces[i + 1], faces[i + 2]])
	var relief := Vector2(INF, -INF)
	for u: float in [-0.45, 0.0, 0.45]:
		var at := line + direction * width * u
		for height: float in heights:
			var from := _at(at + inward * 3.0, height)
			var to := _at(at - inward * 3.0, height)
			var nearest := INF
			for i in range(0, near.size(), 3):
				var hit: Variant = Geometry3D.segment_intersects_triangle(from, to, near[i], near[i + 1], near[i + 2])
				if hit != null:
					nearest = minf(nearest, from.distance_to(hit as Vector3))
			if is_finite(nearest):
				relief = Vector2(minf(relief.x, 3.0 - nearest), maxf(relief.y, 3.0 - nearest))
	return relief


static func _at(point: Vector2, height: float) -> Vector3:
	return Vector3(point.x, height, point.y)
