extends RefCounted
## Debug-only continuous surface network. All cells connect on shared full edges,
## all centreline edges pass the real walkability system, each tile is sampled
## on terrain at 0.5m spacing. No detached strips or nav/collision modifications.
const Regional = preload("res://scripts/tools/regional_capital_layout.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const Capital = preload("res://scripts/tools/capital_layout.gd")
const WORK_REACH := {"CAMPFIRE":3.5,"STORAGE_PIT":3.2,"FORAGER_LODGE":3.2,"CRAFTING_PIT":3.0,"BARRACKS":3.4,"OUTPOST":4.0}
const STEP := 2.0
const PAVING_SHADER=preload("res://scripts/tools/capital_paving_surface.gdshader")
const GRID := 59
const HALF := 29
const DIRECTIONS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

static func _index(q:Vector2i,grid:int)->int:
	return q.y*grid+q.x

static func _offset(q:Vector2i,half:int,step:float)->Vector2:
	return Vector2(q-Vector2i(half,half))*step

static func _inside(q:Vector2i,grid:int)->bool:
	return q.x>=0 and q.y>=0 and q.x<grid and q.y<grid

static func _clear(state:Node,p:Vector3,id:String,occupied:Array)->bool:
	if not p.is_finite() or not Placement.is_dry(state.valley_nav,p) or state.valley_layout.source.region_at(Capital.xy(p))!=id:
		return false
	for ob in occupied:
		if Capital.xy(p).distance_to(Capital.xy(ob.pos))<float(ob.radius)+.30:
			return false
	return state.world_node.footprint_obstruction(p,.28).is_empty()

static func _grid(state:Node,id:String,centre:Vector3,yaw:float,occupied:Array,step:float,grid:int,half:int)->Dictionary:
	var graph:=AStar2D.new()
	var points:Dictionary={}
	var nav:RefCounted=state.valley_nav
	for z in grid:
		for x in grid:
			var q:=Vector2i(x,z)
			var local:=_offset(q,half,step)
			var p:Vector3=nav.ground(centre+Regional.rot(local,yaw))
			if not _clear(state,p,id,occupied) or nav.is_cell_blocked(nav.world_to_cell(p)):
				continue
			var fits:=true
			for corner in [Vector2(-.45,-.45),Vector2(.45,-.45),Vector2(.45,.45),Vector2(-.45,.45)]:
				var sample:Vector3=nav.ground(centre+Regional.rot(local+corner*step,yaw))
				if not _clear(state,sample,id,occupied) or absf(sample.y-p.y)>.75:
					fits=false
					break
			if fits:
				points[_index(q,grid)]=p
				graph.add_point(_index(q,grid),local)
	for idx in points:
		var q:=Vector2i(int(idx)%grid,int(idx)/grid)
		for direction in [Vector2i.RIGHT,Vector2i.DOWN]:
			var next:Vector2i=q+direction
			if _inside(next,grid) and points.has(_index(next,grid)) and nav.can_traverse(points[idx],points[_index(next,grid)]):
				graph.connect_points(idx,_index(next,grid))
	return {"graph":graph,"points":points}

static func _near(points:Dictionary,at:Vector3,max_reach:float=INF)->Array:
	var options:Array=[]
	for idx in points:
		var d:=Capital.xy(at).distance_squared_to(Capital.xy(points[idx]))
		if d<=max_reach*max_reach:
			options.append([d,idx])
	options.sort_custom(func(a,b):return a[0]<b[0])
	return options

static func _mark_path(graph:AStar2D, network:Dictionary, ends:Array)->PackedInt64Array:
	for option in ends:
		var target:int=option[1]
		if network.has(target):
			return PackedInt64Array([target])
		# Find the shortest candidate link to the nearest existing network nodes.
		var links:Array=[]
		for idx in network:
			links.append([graph.get_point_position(idx).distance_squared_to(graph.get_point_position(target)),idx])
		links.sort_custom(func(a,b):return a[0]<b[0])
		var best:=PackedInt64Array()
		for i in mini(links.size(),8):
			var route:=graph.get_id_path(int(links[i][1]),target)
			if not route.is_empty() and (best.is_empty() or route.size()<best.size()):
				best=route
		if not best.is_empty():
			for idx in best:network[idx]=true
			return best
	return PackedInt64Array()

static func _local(p:Vector3,centre:Vector3,yaw:float)->Vector2:
	return Capital.xy(p-centre).rotated(-yaw)

static func _gate_links(state:Node,id:String,centre:Vector3,yaw:float,city:Dictionary,graph:AStar2D,points:Dictionary,grid:int)->Dictionary:
	var edge_rows:Array=[]
	var nodes:Dictionary={}
	if not city.has("defence"):return {"edges":edge_rows,"nodes":nodes}
	var nav:RefCounted=state.valley_nav
	for i in city.defence.gate_checks.size():
		var gate:Dictionary=city.defence.gate_checks[i]
		if not gate.walkable:continue
		var inner:Vector3=gate.a if gate.a.distance_to(centre)<gate.b.distance_to(centre) else gate.b
		var outer:Vector3=gate.b if inner==gate.a else gate.a
		var inner_id:int=grid*grid+i*2
		var outer_id:int=inner_id+1
		for item in [[inner_id,inner],[outer_id,outer]]:
			var endpoint:Vector3=item[1]
			var near:=_near(points,endpoint,4.0)
			graph.add_point(int(item[0]),_local(endpoint,centre,yaw))
			var count:=0
			for option in near:
				var other:int=option[1]
				if other>=grid*grid or not nav.can_traverse(endpoint,points[other]):continue
				# The spur must also avoid decorative footprints, not simply
				# pass an engine path check. The gate threshold itself is narrow.
				var ok:=true
				for t in [0.0,.25,.5,.75,1.0]:
					var sample:Vector3=nav.ground(endpoint.lerp(points[other],t))
					if not _clear(state,sample,id,city.occupied):
						ok=false
						break
				if not ok:continue
				graph.connect_points(int(item[0]),other)
				edge_rows.append([int(item[0]),other])
				count+=1
				if count>=4:break
			points[int(item[0])]=endpoint
		graph.connect_points(inner_id,outer_id)
		edge_rows.append([inner_id,outer_id])
		nodes["gate_%d_inside"%i]=inner_id
		nodes["gate_%d_outside"%i]=outer_id
	return {"edges":edge_rows,"nodes":nodes}

static func _emit_gate_strip(st:SurfaceTool,state:Node,centre:Vector3,yaw:float,a:Vector3,b:Vector3,color:Color,result:Dictionary)->void:
	# Exact native centreline link through the narrow gate aperture. Follow
	# terrain at <=0.5m intervals, including the vertex strip ends.
	var axis:=Vector3(b.x-a.x,0.0,b.z-a.z).normalized()
	if axis.length_squared()<.001:return
	var across:=axis.cross(Vector3.UP)*.27
	var n:=maxi(1,ceili(a.distance_to(b)/.5))
	var nav:RefCounted=state.valley_nav
	for i in n:
		var p:=a.lerp(b,float(i)/n)
		var q:=a.lerp(b,float(i+1)/n)
		var corners:Array=[p-across,q-across,q+across,p+across]
		var v:Array[Vector3]=[]
		for x in corners:
			var ground:Vector3=nav.ground(x)
			v.append(ground+Vector3.UP*.036)
			result.terrain_samples+=1
		for tri in [[0,1,2],[0,2,3]]:
			var mid:Vector3=(v[tri[0]]+v[tri[1]]+v[tri[2]])/3.0
			var gap:float=mid.y-nav.ground(mid).y
			result.max_centroid_ground_gap_m=maxf(result.max_centroid_ground_gap_m,gap)
			result.min_centroid_ground_gap_m=minf(result.min_centroid_ground_gap_m,gap)
			for j in tri:
				st.set_color(color)
				st.set_uv(_local(v[j],centre,yaw))
				st.add_vertex(v[j])

static func build(state:Node,id:String,centre:Vector3,yaw:float,city:Dictionary,parent:Node3D,step:float=STEP)->Dictionary:
	var extent:=58.0
	if city.has("defence"):
		for gate in city.defence.gate_checks:
			for at in [gate.a,gate.b]:
				var loc:=_local(at,centre,yaw)
				extent=maxf(extent,maxf(absf(loc.x),absf(loc.y))+5.0)
	var half:=ceili(extent/step)
	var grid:=half*2+1
	var g:=_grid(state,id,centre,yaw,city.occupied,step,grid,half)
	var graph:AStar2D=g.graph
	var points:Dictionary=g.points
	var bridge:=_gate_links(state,id,centre,yaw,city,graph,points,grid)
	var result:Dictionary={"grid_cells":points.size(),"grid_step_m":step,"connected_cells":0,"approaches":[],"failed":[],"native_edges":0,"terrain_samples":0,"max_centroid_ground_gap_m":0.0,"min_centroid_ground_gap_m":INF,"surface":"connected terrain sampled paving","cells":[]}
	if points.is_empty():
		result.failed.append("no walkable grid")
		return result
	var starts:=_near(points,centre,8.0)
	if starts.is_empty():
		result.failed.append("no civic root")
		return result
	var root:int=starts[0][1]
	var network:Dictionary={root:true}
	var nav:RefCounted=state.valley_nav
	var targets:Array=[]
	for row in city.buildings:
		# The native dressing contract uses local +Z as its front lane.
		var front:=Regional.rot(Vector2(0,1),yaw)*(1.0 if row.intended.y<0 else -1.0)
		var reach:=maxf(float(row.radius)+1.5,float(WORK_REACH.get(row.type,0.0))+1.2)
		if row.type=="WATCHTOWER" and city.has("defence"):
			for old in city.defence.get("existing_towers",[]):
				if old.at.distance_to(row.pos)>.1:continue
				front=Vector3(sin(float(old.angle)),0,cos(float(old.angle)))
				reach=4.25
				break
		targets.append({"id":row.id,"at":row.pos+front*reach,"building":row.pos,"reach":reach,"front":front})
	for row in city.fixtures:
		targets.append({"id":row.type+"_"+str(targets.size()),"at":row.pos,"building":row.pos,"reach":3.0,"front":Vector3.ZERO})
	if city.rally!=Vector3.INF:
		targets.append({"id":"rally","at":city.rally,"building":city.rally,"reach":6.0,"front":Vector3.ZERO})
	if city.has("defence"):
		for i in city.defence.gate_checks.size():
			var gate:Dictionary=city.defence.gate_checks[i]
			var inner:Vector3=gate.a if gate.a.distance_to(centre)<gate.b.distance_to(centre) else gate.b
			var outer:Vector3=gate.b if inner==gate.a else gate.a
			targets.append({"id":"gate_%d_inside"%i,"at":inner,"building":inner,"reach":1.5,"front":Vector3.ZERO})
			targets.append({"id":"gate_%d_outside"%i,"at":outer,"building":outer,"reach":1.5,"front":Vector3.ZERO})
		var tower_index:=0
		for row in city.defence.records:
			if row.kind!="WATCHTOWER":continue
			var forward:=Vector3(sin(float(row.angle)),0,cos(float(row.angle)))
			var pad:Vector3=row.at+forward*4.25
			targets.append({"id":"tower_%d_ladder"%tower_index,"at":pad,"building":pad,"reach":1.5,"front":Vector3.ZERO})
			tower_index+=1
	# Keep the civic art doorway on the same network, not only the native hut
	# proxy. Extend beyond the large decorative exclusion radius.
	if city.has("art"):
		for row in city.art.placed:
			if row.asset not in ["chief_residence_stages.glb","tribal_tavern_stages.glb","tribal_forge_workshop_stages.glb"]:continue
			var marker:Array=row.markers.get("Approach_0",[])
			if marker.size()!=3:continue
			var at:=centre+Vector3(float(row.x),float(row.y),float(row.z))
			var approach:=centre+Vector3(float(marker[0]),float(marker[1]),float(marker[2]))
			var direction:=approach-at
			direction.y=0.0
			direction=direction.normalized()
			targets.append({"id":"art_"+str(row.asset),"at":at+direction*(float(row.radius)+1.65),"building":at,"reach":float(row.radius)+1.65,"front":direction})
	targets.sort_custom(func(a,b):return a.at.distance_squared_to(centre)<b.at.distance_squared_to(centre))
	for target in targets:
		var nearby:=_near(points,target.at,8.0 if target.id=="rally" or step<STEP else 5.0)
		if bridge.nodes.has(target.id):
			nearby=[[0.0,bridge.nodes[target.id]]]
		var candidates:Array=[]
		for op in nearby:
			var p:Vector3=points[op[1]]
			if p.distance_to(target.building)>target.reach+4.0:continue
			if target.front!=Vector3.ZERO and (p-target.building).dot(target.front)<0.0:continue
			candidates.append(op)
		var path:=_mark_path(graph,network,candidates)
		if path.is_empty():
			result.failed.append(target.id)
		else:
			var end:Vector3=points[path[-1]]
			result.approaches.append({"id":target.id,"point":end,"distance_to_target":end.distance_to(target.building),"path_cells":path.size()})
			result.native_edges+=maxi(0,path.size()-1)
	# Tight wooded/rocky settlements can have a legal narrow native route
	# between two obstacles that the coarse 2m visual grid cannot represent.
	# Rebuild at 1m only if a required approach cannot join the original.
	if not result.failed.is_empty() and step>1.0:
		var fine:=build(state,id,centre,yaw,city,parent,1.0)
		fine.coarse_failed=result.failed
		return fine
	# Include a small connected civic apron, never any disconnected cells.
	for idx in network.keys():
		if points[idx].distance_to(centre)>9.0 and step>=STEP:continue
		for other in graph.get_point_connections(idx):
			if points[other].distance_to(centre)<=9.0 or step<STEP:network[other]=true
	var before_polish:=network.size()
	if city.get("capital_civic_polish",false):
		for pass_index in 3:
			for idx in network.keys():
				if idx>=grid*grid:continue
				var loc:=graph.get_point_position(idx)
				var radius:=Vector2(14.0,14.0)
				match id:
					"shore","canyon":radius=Vector2(9.0,22.0)
					"ridge","peaks":radius=Vector2(18.0,11.0)
					"forest","marsh":radius=Vector2(13.0,13.0)
				for other in graph.get_point_connections(idx):
					if other>=grid*grid:continue
					var at:=graph.get_point_position(other)
					var civic:=Vector2(at.x/radius.x,at.y/radius.y).length_squared()<=1.0
					# A second connected public court near the rally point.
					var rally_local:=_local(city.rally,centre,yaw)
					var court:bool=city.rally.is_finite() and at.distance_to(rally_local)<7.0
					# Broaden the existing route a single native cell near the central axis.
					var spine:=pass_index==0 and (absf(loc.x)<4.0 or absf(loc.y)<4.0) and loc.length()<32.0
					if civic or court or spine:network[other]=true
	result["civic_polish_cells"]=network.size()-before_polish
	result.connected_cells=network.size()
	result.exact_gate_links=0
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var region_color:=Color(Regional.PROFILES[id].road)
	var stone:bool=id in ["ridge","badlands","canyon","peaks"]
	var subdivisions:=roundi(step/.5)
	var rng:=RandomNumberGenerator.new()
	rng.seed=3049
	for idx in network:
		if idx>=grid*grid:continue
		var local:=graph.get_point_position(idx)
		result.cells.append([local.x,local.y])
		# Shared tile boundaries; fine triangulation follows heightfield, not a
		# flat slab. Slightly mottled regional stone / packed earth.
		for z in subdivisions:
			for x in subdivisions:
				var a:=local+Vector2(-step*.5+x*.5,-step*.5+z*.5)
				var corners: Array=[a,a+Vector2(.5,0),a+Vector2(.5,.5),a+Vector2(0,.5)]
				var verts:Array[Vector3]=[]
				for corner in corners:
					var p:Vector3=nav.ground(centre+Regional.rot(corner,yaw))
					verts.append(p+Vector3.UP*.035)
					result.terrain_samples+=1
				var c:=region_color.lightened(rng.randf_range(0.03,.15) if stone else rng.randf_range(0.0,.07))
				if city.get("capital_civic_polish",false):
					var rel:=a+Vector2(.25,.25)
					var accent:=Color(Regional.PROFILES[id].accent)
					var r:=rel.length()
					var band:=absf(r-7.0)<.55 or (absf(rel.x)<.55 and absf(rel.y)<20.0)
					if id in ["ridge","peaks"]:band=absf(absf(rel.y)-5.5)<.4 and absf(rel.x)<18.0
					elif id in ["shore","canyon"]:band=absf(absf(rel.x)-4.5)<.45 and absf(rel.y)<22.0
					elif id in ["forest","marsh"]:band=absf(r-6.5)<.45 or absf(r-10.5)<.4
					if band:c=c.lerp(accent,.36)
				if stone and (z==0 or x==0):
					c=c.darkened(.12)
				# Bevel exposed exterior corners, never cut a shared edge.
				var indices:Array=[0,1,2,0,2,3]
				var q:=Vector2i(int(idx)%grid,int(idx)/grid)
				var west:=q.x>0 and network.has(idx-1)
				var east:=q.x<grid-1 and network.has(idx+1)
				var north:=q.y>0 and network.has(idx-grid)
				var south:=q.y<grid-1 and network.has(idx+grid)
				if x==0 and z==0 and not west and not north:indices=[1,2,3]
				elif x==subdivisions-1 and z==0 and not east and not north:indices=[0,2,3]
				elif x==subdivisions-1 and z==subdivisions-1 and not east and not south:indices=[0,1,3]
				elif x==0 and z==subdivisions-1 and not west and not south:indices=[0,1,2]
				for i in range(0,indices.size(),3):
					var mid:Vector3=(verts[indices[i]]+verts[indices[i+1]]+verts[indices[i+2]])/3.0
					var floor_y:float=nav.ground(mid).y
					result.max_centroid_ground_gap_m=maxf(result.max_centroid_ground_gap_m,mid.y-floor_y)
					result.min_centroid_ground_gap_m=minf(result.min_centroid_ground_gap_m,mid.y-floor_y)
				for j in indices:
					st.set_color(c)
					st.set_uv(corners[j])
					st.add_vertex(verts[j])
	for edge in bridge.edges:
		if network.has(edge[0]) and network.has(edge[1]):
			_emit_gate_strip(st,state,centre,yaw,points[edge[0]],points[edge[1]],region_color,result)
			result.exact_gate_links+=1
	st.generate_normals()
	var mesh:=MeshInstance3D.new()
	mesh.name="ContinuousRegionalPaving"
	mesh.mesh=st.commit()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.albedo_color=Color(0.72,0.67,0.60)
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=1.0
	mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
	if id in ["ridge","badlands","canyon","peaks","shore","marsh"]:
		var decorative:=ShaderMaterial.new()
		decorative.shader=PAVING_SHADER
		decorative.set_shader_parameter("surface_kind",1 if stone else 2)
		decorative.set_shader_parameter("block_size",Vector2(.82,.52) if id=="ridge" else Vector2(.66,.48) if id=="badlands" else Vector2(.90,.50) if id=="canyon" else Vector2(.58,.43) if id=="peaks" else Vector2(1.1,.32))
		mesh.material_override=decorative
		result.surface="staggered weathered flagstones" if stone else "ground-hugging packed reeds / timber mat"
	else:
		mesh.material_override=mat
		result.surface="connected weathered packed-earth paving"
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return result
