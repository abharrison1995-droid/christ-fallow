extends RefCounted
## Pure worker-side geometry. RenderingServer and PhysicsServer3D are used by the streamer.

const Heightfield = preload("res://scripts/core/overhaul_heightfield.gd")
const QUADS := 32
const TOP_LEVEL := 4
const ROOT_QUADS := QUADS << TOP_LEVEL


static func span(origin: Vector2i, step: int) -> Vector2i:
	return (Vector2i.ONE * QUADS * step).min(Vector2i.ONE * Heightfield.WORLD_QUADS - origin)


static func render_arrays(source: Heightfield, origin: Vector2i, step: int) -> Array:
	var extent := span(origin, step)
	var columns := ceili(float(extent.x) / step) + 1
	var rows := ceili(float(extent.y) / step) + 1
	var surface_count := columns * rows
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	vertices.resize(surface_count + 2 * (columns + rows))
	normals.resize(vertices.size())

	for row in range(rows):
		var oz := mini(row * step, extent.y)
		var z := origin.y + oz
		for column in range(columns):
			var ox := mini(column * step, extent.x)
			var x := origin.x + ox
			var index := row * columns + column
			vertices[index] = Vector3(ox * Heightfield.TILE_SPACING, source.sample(x, z), oz * Heightfield.TILE_SPACING)
			var west := maxi(x - step, 0)
			var east := mini(x + step, Heightfield.WORLD_QUADS)
			var north := maxi(z - step, 0)
			var south := mini(z + step, Heightfield.WORLD_QUADS)
			var dx := (source.sample(east, z) - source.sample(west, z)) / ((east - west) * Heightfield.TILE_SPACING)
			var dz := (source.sample(x, south) - source.sample(x, north)) / ((south - north) * Heightfield.TILE_SPACING)
			normals[index] = Vector3(-dx, 1.0, -dz).normalized()

	var indices := PackedInt32Array()
	indices.resize(((columns - 1) * (rows - 1) + 2 * (columns + rows - 2)) * 6)
	var offset := 0
	for row in range(rows - 1):
		for column in range(columns - 1):
			var a := row * columns + column
			var b := a + 1
			var c := a + columns
			indices[offset] = a
			indices[offset + 1] = b
			indices[offset + 2] = c
			indices[offset + 3] = b
			indices[offset + 4] = c + 1
			indices[offset + 5] = c
			offset += 6

	# Skirts keep coarse and fine edges closed while the quadtree replaces chunks.
	var depth := float(step * Heightfield.TILE_SPACING * 3 + 2)
	var skirt := surface_count
	for edge in [[0, 1, columns, true], [(rows - 1) * columns, 1, columns, false],
			[0, columns, rows, false], [columns - 1, columns, rows, true]]:
		var first: int = edge[0]
		var stride: int = edge[1]
		var count: int = edge[2]
		var facing_out: bool = edge[3]
		for i in range(count):
			var top := first + i * stride
			vertices[skirt + i] = vertices[top] - Vector3.UP * depth
			normals[skirt + i] = normals[top]
			if i == count - 1:
				break
			var next := top + stride
			var bottom := skirt + i
			indices[offset] = top
			indices[offset + 1] = bottom if facing_out else next
			indices[offset + 2] = next if facing_out else bottom
			indices[offset + 3] = next
			indices[offset + 4] = bottom if facing_out else bottom + 1
			indices[offset + 5] = bottom + 1 if facing_out else bottom
			offset += 6
		skirt += count

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


static func collision_data(source: Heightfield, origin: Vector2i) -> Dictionary:
	var size := span(origin, 1) + Vector2i.ONE
	var center := Vector2(size - Vector2i.ONE) * 0.5
	var spacing := float(Heightfield.TILE_SPACING)
	var vertices := PackedVector3Array()
	vertices.resize(size.x * size.y)
	for z in range(size.y):
		for x in range(size.x):
			# Keep the original local coordinates and uniform collider scale.
			var height := source.sample(origin.x + x, origin.y + z) / spacing
			vertices[z * size.x + x] = Vector3(x - center.x, height, z - center.y)

	# Match the baked heightfield's diagonal and share exact vertices across chunks.
	var faces := PackedVector3Array()
	faces.resize((size.x - 1) * (size.y - 1) * 6)
	var offset := 0
	for z in range(size.y - 1):
		for x in range(size.x - 1):
			var index := z * size.x + x
			faces[offset] = vertices[index]
			faces[offset + 1] = vertices[index + 1]
			faces[offset + 2] = vertices[index + size.x]
			faces[offset + 3] = vertices[index + 1]
			faces[offset + 4] = vertices[index + size.x + 1]
			faces[offset + 5] = vertices[index + size.x]
			offset += 6
	return {"width": size.x, "depth": size.y, "faces": faces, "backface_collision": true}
