extends RefCounted
## One shared surface. Dark fractured cores emerge through a band of weathered cortex.

static var _mass: ArrayMesh


static func model() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = "FlintSeam"
	if _mass == null:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7129
		_lobe(surface, rng, Vector3.ZERO, Vector3(0.86, 0.43, 0.81), 0.02, true)
		_lobe(surface, rng, Vector3(-0.09, 0, -0.08), Vector3(0.65, 1.36, 0.58), -0.16)
		for i in 6:
			var angle := i * TAU / 6.0
			var at := Vector3(cos(angle), 0, sin(angle)) * 0.53
			_lobe(surface, rng, at, Vector3(0.36, rng.randf_range(0.52, 1.05), 0.35), at.x * 0.26)
		for i in 12:
			var angle := i * TAU / 12.0
			var at := Vector3(cos(angle), 0, sin(angle)) * rng.randf_range(0.73, 0.94)
			_lobe(surface, rng, at, Vector3(0.15, rng.randf_range(0.11, 0.32), 0.14), 0.02, i % 3 == 0)
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 0.52
		surface.set_material(material)
		_mass = surface.commit()
	node.mesh = _mass
	return node


static func _lobe(surface: SurfaceTool, rng: RandomNumberGenerator, at: Vector3, size: Vector3, lean: float, chalk := false) -> void:
	var previous := PackedVector3Array()
	var phase := rng.randf_range(0, TAU)
	var count := 7
	var tilt := rng.randf_range(-0.16, 0.16)
	for level in 5:
		var ring := PackedVector3Array()
		var h: float = [-0.22, 0.42, 0.5, 0.82, 1.0][level]
		var radius: float = [0.88, 1.0, 0.96, 0.79, 0.43][level]
		for i in count:
			var a := phase + i * TAU / count + rng.randf_range(-0.12, 0.12)
			var r := radius * rng.randf_range(0.85, 1.08)
			var y := h + tilt * cos(a) + rng.randf_range(-0.025, 0.025)
			ring.append(at + Vector3(cos(a) * r * size.x + lean * h, size.y * y, sin(a) * r * size.z))
		if level > 0:
			for i in count:
				var j := (i + 1) % count
				var color := Color("ad9678") if chalk else Color("303949")
				if not chalk and level == 2:
					color = Color("c9bda1") if i % 3 else Color("838a89")
				elif not chalk and level >= 3:
					color = Color("53647a") if i % 3 else Color("273343")
				_face(surface, previous[i], previous[j], ring[i], color.darkened(rng.randf_range(0, 0.26)))
				_face(surface, ring[i], previous[j], ring[j], color.lightened(rng.randf_range(0, 0.13)))
		previous = ring
	for i in range(1, count - 1):
		_face(surface, previous[0], previous[i], previous[i + 1], Color("dac7a3") if chalk else Color("78899a"))


static func _face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	surface.set_normal((c - a).cross(b - a).normalized())
	surface.set_color(color)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)
