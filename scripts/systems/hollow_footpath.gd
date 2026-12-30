extends RefCounted
## Visual-only. The saved campsite is authoritative. No path nodes, obstacles or harvests are registered.
const Solid = preload("res://scripts/systems/solid_props.gd")
const Props = preload("res://scripts/systems/settlement_props.gd")
const SECONDS := 60.0
const STEP := 1.4


static func trace(nav, start: Vector3, end: Vector3, restoring := false) -> PackedVector3Array:
	if not start.is_finite() or not end.is_finite() or start.distance_to(end) > 600.0:
		return PackedVector3Array()
	var span := (end - start) * Vector3(1, 0, 1)
	var side := span.normalized().cross(Vector3.UP)
	var n := ceili(span.length() / STEP)
	var path := PackedVector3Array([start])
	var drift := 0.0
	for i in range(1, n + 1):
		var t := float(i) / n
		var curve := (4.0 * sin(12.0 * t) + 1.6 * sin(27.0 * t)) * sin(PI * t)
		var centre := start + span * t + side * curve
		var placed := false
		for shift in [0, 1, -1, 2, -2, 3, -3, 4, -4]:
			var offset := move_toward(drift, 0, 0.48) + float(shift) * 0.65
			if i == n:
				offset = 0
			var at: Vector3 = nav.ground(centre + side * offset)
			if absf(offset) > 4.0 or (i < n - 6 and not nav.can_traverse(path[-1], at)):
				continue
			var mid := path[-1].lerp(at, 0.5)
			if i < n - 6 and (Solid.clearance(at, 1.15).distance_squared_to(at) > 0.0001 \
					or Solid.clearance(mid, 0.95).distance_squared_to(mid) > 0.0001):
				continue
			path.append(at)
			drift = offset
			placed = true
			break
		if not placed:
			if not restoring:
				return PackedVector3Array()
			# A later building may cover part of an old trail. It must never move the saved camp.
			path.append(nav.ground(centre))
			drift = 0.0
	return path


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	st.set_color(tint)
	for v in [a, b, c, a, c, d]:
		st.add_vertex(v)


static func mount(room, nav, trail: PackedVector3Array) -> void:
	var parent: Node3D = room._exterior
	if not is_instance_valid(parent):
		return
	var old := parent.get_node_or_null("Footpath")
	if old != null:
		parent.remove_child(old)
		old.queue_free()
	if trail.size() < 8:
		return
	var root := MeshInstance3D.new()
	root.name = "Footpath"
	parent.add_child(root)
	root.global_transform = Transform3D(Basis.IDENTITY, trail[0])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 907
	var last := PackedVector3Array()
	for i in trail.size() - 5:
		var p := trail[i]
		var forward := ((trail[i + 1] - trail[maxi(0, i - 1)]) * Vector3(1,0,1)).normalized()
		var side := forward.cross(Vector3.UP)
		var row := PackedVector3Array()
		for w in [-1.0, -0.45, 0.45, 1.0]:
			var at: Vector3 = nav.ground(p + side * float(w) * rng.randf_range(0.72, 1.10))
			row.append(at - trail[0] + Vector3.UP * 0.04)
		if i > 0:
			for band in 3:
				var color := Color("674933", rng.randf_range(0.36, 0.53) if band == 1 else rng.randf_range(0.09, 0.25))
				_quad(st, last[band], last[band+1], row[band+1], row[band], color)
		last = row
		if i % 9 < 4:
			for step in 2:
				var foot: Vector3 = nav.ground(p + side * (0.12 if step else -0.12) + forward * step * 0.62) - trail[0] + Vector3.UP * 0.055
				var toe := foot + forward * 0.14
				var heel := foot - forward * 0.1
				_quad(st, toe-side*0.06, toe+side*0.06, heel+side*0.035, heel-side*0.035, Color("482c20",0.6))
		if i % 4 == 0:
			var tuft: Vector3 = nav.ground(p + side * rng.randf_range(0.66,0.94)) - trail[0]
			for j in 5:
				var base := tuft + side * rng.randf_range(-0.16,0.16)
				var tip := base + forward * rng.randf_range(0.2,0.5) + Vector3.UP * rng.randf_range(0.07,0.19)
				_quad(st, base, base+side*0.04, tip+side*0.008, tip, Color("b59851",0.88))
		if i % 51 == 19:
			var slot: Vector3 = nav.ground(p + side * (1.65 if i%2 else -1.65))
			Props._instantiate_prop(root, "seed_hampers" if i%2 else "water_sling", slot - trail[0], 0.8)
	st.generate_normals()
	root.mesh = st.commit()
	root.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	root.material_override = mat
