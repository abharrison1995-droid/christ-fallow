extends RefCounted
## Presentation only. The caller must supply an authorised site state.
## No ownership, collision, resource, combat, or save authority.
const NORMAL := 0
const TAINTED := 1
const POSSESSED := 2
var saved: Array[Dictionary] = []
var ornaments: Array[Node3D] = []
var palette_cache: Dictionary = {}

func restore() -> void:
	for row in saved:
		var mesh: MeshInstance3D = row.node
		if not is_instance_valid(mesh): continue
		if row.slot == -1: mesh.material_override = row.original
		else: mesh.set_surface_override_material(row.slot, row.original)
	saved.clear()
	palette_cache.clear()
	for ornament in ornaments:
		if is_instance_valid(ornament):
			ornament.get_parent().remove_child(ornament)
			ornament.queue_free()
	ornaments.clear()

func apply(buildings: Array, state: int, tier: String) -> int:
	restore()
	if state == NORMAL: return 0
	if state not in [TAINTED, POSSESSED]: return 0
	var home_count := 0
	var amount := 0.28 if state == TAINTED else 0.50
	for b in buildings:
		if not is_instance_valid(b) or not b.is_constructed or b.is_destroyed: continue
		_tint(b._visual_root, amount, state)
		if b.building_type == "CAMPFIRE" or (tier == "Town" and b.building_type == "STANDING_STONE_GATE") or (tier == "Capital" and b.building_type in ["WATCHTOWER", "SACRED_TOTEM"]):
			_standard(b, state, tier)
		elif b.building_type == "SLEEPING_HUT" and home_count < (4 if tier == "Capital" else 2):
			_standard(b, state, tier)
			home_count += 1
	return saved.size()

func _tint(node: Node, amount: float, state: int) -> void:
	if not is_instance_valid(node): return
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		# Avoid fire/flame emissive, particles and dynamic stock/preview materials.
		if mesh.material_override is StandardMaterial3D:
			var mat := mesh.material_override as StandardMaterial3D
			var copy := _tinted(mat, amount, state)
			if copy != null:
				saved.append({"node":mesh,"slot":-1,"original":mat})
				mesh.material_override = copy
		elif mesh.material_override == null and mesh.mesh != null:
			for i in mesh.mesh.get_surface_count():
				var source := mesh.get_active_material(i)
				if source is StandardMaterial3D:
					var copy := _tinted(source, amount, state)
					if copy != null:
						saved.append({"node":mesh,"slot":i,"original":mesh.get_surface_override_material(i)})
						mesh.set_surface_override_material(i, copy)
	for child in node.get_children(): _tint(child,amount,state)

func _tinted(source: StandardMaterial3D, amount: float, state: int) -> StandardMaterial3D:
	if source.emission_enabled or source.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED: return null
	var key := source.get_instance_id()
	if palette_cache.has(key):return palette_cache[key]
	var copy := source.duplicate() as StandardMaterial3D
	var c := source.albedo_color
	var ash := Color(c.v*0.72, c.v*0.72, c.v*0.59, c.a) if state == TAINTED else Color(c.v*0.57, c.v*0.30, c.v*0.35, c.a)
	copy.albedo_color = c.lerp(ash,amount)
	palette_cache[key] = copy
	return copy

func _standard(building: Node3D, state: int, tier: String) -> void:
	var mount := Node3D.new()
	mount.name = "ReviewCorruptionStandard"
	building.add_child(mount)
	ornaments.append(mount)
	# Fixed to the existing hearth, stone pier or house; presentation only.
	mount.position = Vector3(1.44,0.02,0.8)
	var h := 2.5
	if building.building_type == "SLEEPING_HUT":
		mount.position = Vector3(1.55,0.12,1.25)
		h = 2.25
	elif building.building_type == "WATCHTOWER":
		mount.position = Vector3(0.8,2.6,0.98)
		h = 1.5
	elif building.building_type == "STANDING_STONE_GATE":
		mount.position = Vector3(1.6,1.2,.65)
		h = 1.5
	elif building.building_type == "SACRED_TOTEM":
		mount.position = Vector3(.9,.9,.72)
		h = 1.7
	mount.rotation.y = .28
	var width := .88 if tier == "Tribal camp" else 1.03
	var drop := .94 if state == TAINTED else 1.12
	_box(mount,Vector3(.085,h,.085),Vector3(0,h*.5,0),Color("493b31"))
	_box(mount,Vector3(width+.15,.075,.08),Vector3(0,h-.12,0),Color("493b31"))
	var cloth := Color("77745a") if state == TAINTED else Color("512c38")
	_pennant(mount,width,drop,h-.15,cloth,state)
	# Pale contrasting straps distinguish states in greyscale. Thin, tied, not painted.
	var centre := h-.15-drop*.45
	var first := _box(mount,Vector3(.07,drop*.86,.045),Vector3(0,centre,.075),Color("c4b29a"))
	first.rotation.z = 0.60
	var reverse := _box(mount,Vector3(.07,drop*.86,.045),Vector3(0,centre,-.035),Color("c4b29a"))
	reverse.rotation.z = 0.60
	if state == POSSESSED:
		var second := _box(mount,Vector3(.07,drop*.86,.045),Vector3(0,centre,.085),Color("c4b29a"))
		second.rotation.z = -0.60
		var reverse_cross := _box(mount,Vector3(.07,drop*.86,.045),Vector3(0,centre,-.045),Color("c4b29a"))
		reverse_cross.rotation.z = -0.60
		for x in [-width*.31,width*.31]:
			_box(mount,Vector3(.065,.24,.055),Vector3(x,h-.15-drop,.02),Color("c0ab91"))

func _pennant(parent:Node3D,width:float,drop:float,top:float,color:Color,state:int)->void:
	# Low-poly draped hide, two panels and an irregular cut edge.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(-width*.5,top,0)
	var b := Vector3(0,top,.055)
	var c := Vector3(width*.5,top,0)
	var d := Vector3(-width*.44,top-drop*.80,.035)
	var e := Vector3(0,top-drop*(.75 if state==POSSESSED else 1.0),.06)
	var f := Vector3(width*.42,top-drop*(1.0 if state==POSSESSED else .84),.01)
	for v in [a,d,b,b,d,e,b,e,c,c,e,f]:st.add_vertex(v)
	st.generate_normals()
	var item := MeshInstance3D.new()
	item.mesh=st.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color=color
	material.roughness=1.0
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	item.material_override=material
	parent.add_child(item)

func _box(parent: Node3D, size:Vector3, pos:Vector3, color:Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	var item := MeshInstance3D.new()
	item.mesh = box
	item.material_override = material
	parent.add_child(item)
	item.position = pos
	return item
