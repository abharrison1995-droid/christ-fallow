extends RefCounted
## Local visual skins. Shell collision and the mouth's camera occluders remain on their original owners.
const Shell = preload("res://scripts/systems/cave_shell.gd")


static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	st.set_color(tint)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


static func _mass(st: SurfaceTool, rng: RandomNumberGenerator, centre: Vector3, size: Vector3,
		angle: float, tone: Color, spike := false, dip := 0.0) -> void:
	var basis := Basis(Vector3.UP, angle) * Basis(Vector3.BACK, dip)
	var last := PackedVector3Array()
	var tilt := rng.randf_range(-0.12, 0.12)
	var rings := [[-0.50,0.03],[-0.04,0.48],[0.28,0.78],[0.50,1.0]] if spike else [
		[-0.50,0.67],[-0.27,1.0],[0.12,0.90],[0.32,1.0],[0.5,0.64]]
	for ring: Array in rings:
		var row := PackedVector3Array()
		for j in 7:
			var a := TAU * j / 7.0
			var r := float(ring[1]) * rng.randf_range(0.44,0.56)
			var local := Vector3(cos(a)*r, float(ring[0])+tilt*cos(a), sin(a)*r)
			row.append(centre + basis * (local * size))
		for j in 7:
			var k := (j+1)%7
			if last.is_empty():
				if j == 0 or k == 0:
					continue
				_face(st, row[0], row[k], row[j], tone.darkened(0.35))
			else:
				var shade := tone.darkened(rng.randf_range(0.01,0.16) + (0.24 if ring[0] == 0.32 else 0.0))
				_face(st, last[j], last[k], row[j], shade)
				_face(st, row[j], last[k], row[k], shade)
		last = row
	for j in range(1,6):
		_face(st,last[0],last[j],last[j+1],tone.lightened(0.11))


static func _start() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	return st


static func _finish(st: SurfaceTool, node: MeshInstance3D) -> void:
	st.generate_normals()
	node.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.91
	node.material_override = mat


static func weather_mouth(root: Node3D, plan: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 419
	for piece in plan:
		var id: String = piece.name
		if id not in ["CaveShoulderL","CaveShoulderR","CaveLintel"]:
			continue
		var rock := root.get_node_or_null(id) as MeshInstance3D
		if rock == null:
			continue
		# WorldSites has already fitted this skin and baked its camera hull.
		var skin := rock.get_node_or_null("RegionalSkin") as Node3D
		if skin != null:
			skin.hide()
		var size: Vector3 = piece.size
		var st := _start()
		var lintel: bool = id == "CaveLintel"
		var side := -1 if id == "CaveShoulderL" else 1
		# Offset the weathered crown to the uphill shoulder, then break the
		# bedding with tilted buttresses and fallen fragments outside the lane.
		if lintel:
			_mass(st,rng,Vector3(0,0.23,0),size*Vector3(1.18,1.04,1.15),0.06,Color("a48d70"),false,-0.06)
			_mass(st,rng,Vector3(-0.74,1.03,-0.46),Vector3(5.75,1.52,3.9),-0.18,Color("90816d"),false,-0.19)
			_mass(st,rng,Vector3(-1.7,1.63,-0.26),Vector3(3.04,0.61,2.95),0.16,Color("807a4a"),false,-0.18)
		else:
			var high := side < 0
			var layers := 4 if high else 3
			for j in layers:
				var t := (j+0.5)/layers
				var at := Vector3(side * (0.46 - 0.30*t),size.y*(t-0.5),rng.randf_range(-0.27,0.11))
				var extent := Vector3(size.x*(1.17-0.20*t),size.y/layers*1.74,size.z*1.13)
				_mass(st,rng,at,extent,rng.randf_range(-0.35,0.24),Color("a1927b").darkened(0.16*(j%2)),false,-0.14)
			var rise := 2.6 if high else 0.7
			_mass(st,rng,Vector3(side*0.92,size.y*0.34+rise*0.32,-0.9),Vector3(3.55,2.9+rise,3.8),-0.22,Color("968775"),false,-0.28)
			for j in 4:
				var x := 0.42 + j*0.62
				var h := (4.3 if high else 3.5) - 0.62*j
				var heel := Vector3(side*x,-size.y*0.43+h*0.5,1.05-j*0.22)
				_mass(st,rng,heel,Vector3(1.65,h,1.85),0.36,Color("968270").lightened(rng.randf_range(0.0,0.12)),false,side*0.32)
			for j in 8:
				var stone := Vector3(side*rng.randf_range(-0.22,1.52),-size.y*0.36,rng.randf_range(1.26,1.85))
				_mass(st,rng,stone,Vector3(1.2,1.04,0.84)*rng.randf_range(0.55,1.22),j,Color("9c8768"),false,rng.randf_range(-0.48,0.48))
		_finish(st, rock)


static func vault(host: Node3D, sectors: Array, edges: Dictionary, floor_y: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1449
	var st := _start()
	for row: Array in sectors:
		var outline := PackedVector2Array(row[3])
		var height: float = row[2]
		if height < 2.8 or str(row[0]).begins_with("Chasm"):
			continue
		var clockwise := Geometry2D.is_polygon_clockwise(outline)
		var den: bool = row[0] == "Ash Horn's Den"
		var tone := Color("784539") if den else (Color("72634f") if height>5 else Color("535953"))
		for i in outline.size():
			var a := outline[i]
			var b := outline[(i+1)%outline.size()]
			if edges.edge_counts[Shell.edge_key(a,b)] != 1:
				continue
			var along := (b-a).normalized()
			var inward := Vector2(-along.y,along.x) * (-1.0 if clockwise else 1.0)
			var yaw := -along.angle()
			var n := maxi(1,roundi(a.distance_to(b)/2.9))
			for j in n:
				var q := a.lerp(b, (j+0.5)/n)
				var foot := Vector3(q.x, float(floor_y.call(q)), q.y)
				var normal := Vector3(inward.x,0,inward.y)
				for k in range(1,ceili(height/1.15)):
					var y := 1.15*k + 0.25*sin(q.x+q.y)
					var depth := rng.randf_range(1.05,2.45) if y>3.0 else 0.64
					_mass(st,rng,foot+Vector3.UP*y-normal*0.14,Vector3(a.distance_to(b)/n*1.17, rng.randf_range(0.56,1.34), depth),yaw,tone)
				if height < 4.0:
					continue
				for k in rng.randi_range(2,5):
					var length := rng.randf_range(1.4,height*0.54)
					var radius := length * rng.randf_range(0.18,0.41)
					var base := foot + normal*rng.randf_range(0.38,1.85) + Vector3(along.x,0,along.y)*rng.randf_range(-0.9,0.9)
					_mass(st,rng,base+Vector3.UP*(height+0.35-length*0.5),Vector3(radius,length,radius),yaw,tone.lightened(0.12),true)
	var mesh := MeshInstance3D.new()
	mesh.name = "HollowStrata"
	host.add_child(mesh)
	_finish(st,mesh)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func light_chambers(host: Node3D) -> void:
	# Reuse the dressing fills. Keep all nine flickering sources and one
	# additional shadowless glow in the arena within the 20-light budget.
	for row in [["HollowFill", Vector3(-2,4.2,40), Color("add3eb"), 2.6],
			["CrawlGlow", Vector3(8.5,1.65,33.5), Color("8ed6bd"), 1.95],
			["GalleryFill", Vector3(26,6,-23), Color("a0c7e4"), 2.1]]:
		var fill := host.get_node_or_null(row[0]) as OmniLight3D
		if fill != null:
			fill.position = row[1]
			fill.light_color = row[2]
			fill.light_energy = row[3]
	var glow := OmniLight3D.new()
	glow.name = "DenIronGlow"
	glow.position = Vector3(58,4,-31)
	glow.light_color = Color("ff602b")
	glow.omni_range = 12.0
	glow.light_energy = 3.7
	host.add_child(glow)
