extends RefCounted
## Isolated capital-city layout authoring. Only the test harness calls this.
## Stock gameplay buildings, resources and visual-only paths. No campaign map hook.
const Placement = preload("res://scripts/core/world_placement.gd")
const Data = preload("res://scripts/core/game_data.gd")

static func plan() -> Array[Dictionary]:
	var rows: Array[Dictionary] = [
		{"id":"hearth", "type":"CAMPFIRE", "zone":"social hearth / tavern proxy", "offset":Vector2(0,0)},
		{"id":"chief_house", "type":"SLEEPING_HUT", "zone":"chief residence proxy", "offset":Vector2(0,-11)},
		{"id":"clinic", "type":"SHAMAN_SHACK", "zone":"healing", "offset":Vector2(-10,0)},
		{"id":"hall", "type":"BARRACKS", "zone":"training", "offset":Vector2(-20,10)},
		{"id":"rack", "type":"WEAPON_RACK", "zone":"training", "offset":Vector2(-20,3)},
		{"id":"craft", "type":"CRAFTING_PIT", "zone":"industry", "offset":Vector2(12,0)},
		{"id":"bench", "type":"WEAPON_BENCH", "zone":"industry", "offset":Vector2(18,6)},
		{"id":"store_e", "type":"STORAGE_PIT", "zone":"industry depot", "offset":Vector2(22,-5)},
		{"id":"food_lodge", "type":"FORAGER_LODGE", "zone":"food", "offset":Vector2(-11,16)},
		{"id":"store_s", "type":"STORAGE_PIT", "zone":"food depot", "offset":Vector2(8,20)},
		{"id":"field_a", "type":"CROP_FIELD", "zone":"food", "offset":Vector2(-2,25)},
		{"id":"field_b", "type":"CROP_FIELD", "zone":"food", "offset":Vector2(7,29)},
		{"id":"field_c", "type":"CROP_FIELD", "zone":"food", "offset":Vector2(16,25)},
		{"id":"totem", "type":"SACRED_TOTEM", "zone":"ritual landmark", "offset":Vector2(0,11)},
	]
	# Fixed 15-hut capacity across populations so housing geometry is matched.
	for i in 14:
		var row := i / 7
		var column := i % 7
		rows.append({"id":"hut_%02d" % (i+1), "type":"SLEEPING_HUT", "zone":"housing",
			"offset":Vector2((column-3)*8.0, -20.0-row*9.0)})
	return rows


static func xy(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


static func find_site(state: Node, desired: Vector3, radius: float, occupied: Array, limit: float = 12.0) -> Vector3:
	var nav: RefCounted = state.valley_nav
	for ring in range(0, ceili(limit / 2.0)+1):
		var count := 1 if ring == 0 else ring*8
		for index in count:
			var a := TAU*float(index)/count
			var at: Vector3 = nav.ground(desired+Vector3(cos(a),0,sin(a))*ring*2.0)
			if not at.is_finite() or not Placement.is_dry(nav, at):
				continue
			if not state.world_node.footprint_obstruction(at, radius + .35).is_empty():
				continue
			if occupied.any(func(other): return xy(other.pos).distance_to(xy(at)) < radius + float(other.radius) + 1.5):
				continue
			var safe := true
			for dir in [Vector3.FORWARD,Vector3.BACK,Vector3.LEFT,Vector3.RIGHT]:
				var edge: Vector3 = nav.ground(at+dir*radius)
				if not edge.is_finite() or absf(edge.y-at.y) > 1.2 or not Placement.is_dry(nav,edge):
					safe = false
					break
			if safe:
				return at
	return Vector3.INF


static func build(state: Node, centre: Vector3) -> Dictionary:
	var fc: Node = state.faction_controllers[0]
	var occupied: Array = []
	var records: Array = []
	var missed: Array = []
	for row in plan():
		var btype: String = row.type
		var radius: float = Data.BUILDINGS[btype].radius
		var desired: Vector3 = centre + Vector3(row.offset.x,0,row.offset.y)
		var at := find_site(state, desired, radius, occupied)
		if at == Vector3.INF:
			missed.append(row.id)
			continue
		var built: Node3D = fc.spawn_building(btype, at, 0.0 if row.offset.y < 0 else PI, true)
		if not is_instance_valid(built):
			missed.append(row.id)
			continue
		at = built.global_position
		occupied.append({"pos":at, "radius":radius})
		records.append({"id":row.id, "type":btype, "zone":row.zone, "x":at.x-centre.x,"y":at.y-centre.y,"z":at.z-centre.z, "radius":radius, "pos":at})
	# Worksites use the real seeded NPC resource-node constructor. Their presence
	# is a documented sandbox fixture, not a campaign spawn change.
	var fixtures: Array = []
	for spec in [["TREE",Vector2(-33,12)],["TREE",Vector2(-32,18)],["TREE",Vector2(-30,24)],
			["STONE",Vector2(33,9)],["STONE",Vector2(35,15)],["FLINT",Vector2(30,15)],["FLINT",Vector2(34,22)],
			["BERRY_BUSH",Vector2(-17,34)],["BERRY_BUSH",Vector2(-11,34)],["BERRY_BUSH",Vector2(-5,35)]]:
		var at := find_site(state,centre+Vector3(spec[1].x,0,spec[1].y),1.6,occupied,8.0)
		if at == Vector3.INF:
			continue
		state.world_node._spawn_resource_node(str(spec[0]),at)
		occupied.append({"pos":at,"radius":1.6})
		fixtures.append({"type":spec[0],"x":at.x-centre.x,"z":at.z-centre.z,"pos":at})
	var rally := find_site(state,centre+Vector3(-8,0,10),4.0,occupied,14.0)
	return {"buildings":records,"missed":missed,"fixtures":fixtures,"occupied":occupied,"rally":rally}


## Visible paths follow actual terrain, remain outside structure footprints.
## This creates no collision, nav obstacle, gameplay road or save object.
static func paths(state: Node, centre: Vector3, occupied: Array, parent: Node3D) -> int:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for axis in [0,1]:
		for step in range(-35,35):
			var from := centre+(Vector3(step,0,0) if axis==0 else Vector3(0,0,step))
			var to := from+(Vector3.RIGHT if axis==0 else Vector3.BACK)
			var side := Vector3.BACK*.9 if axis==0 else Vector3.RIGHT*.9
			var mid := from.lerp(to,.5)
			if occupied.any(func(other): return xy(other.pos).distance_to(xy(mid)) < float(other.radius)+1.15):
				continue
			var verts := [state.ground_for_overhaul(from-side),state.ground_for_overhaul(from+side),
				state.ground_for_overhaul(to+side),state.ground_for_overhaul(to-side)]
			if not verts.all(func(v): return v.is_finite() and Placement.is_dry(state.valley_nav,v)):
				continue
			for i in [0,1,2,0,2,3]:
				st.add_vertex(verts[i]+Vector3.UP*.05)
			count+=1
	if count>0:
		st.generate_normals()
		var path := MeshInstance3D.new()
		path.name="CapitalPreviewPaths"
		path.mesh=st.commit()
		var material:=StandardMaterial3D.new()
		material.albedo_color=Color("#77543b")
		material.roughness=1.0
		material.cull_mode=BaseMaterial3D.CULL_DISABLED
		path.material_override=material
		path.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(path)
	return count
