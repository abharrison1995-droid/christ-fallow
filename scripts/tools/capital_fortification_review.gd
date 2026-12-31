extends RefCounted
## Isolated capital defence geometry + native buildings. No campaign tables
## edited. Preview HP multipliers are hypotheses, not economy/balance choices.
const Regional = preload("res://scripts/tools/regional_capital_layout.gd")
const Capital = preload("res://scripts/tools/capital_layout.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const Data = preload("res://scripts/core/game_data.gd")
const Dressing = preload("res://scripts/core/building_dressing.gd")
const ROOT := "res://assets/models/buildings/approved/"
const BASE_DURABILITY := [0.65,1.0,1.45]
const WIDTH := 3.2

static func path_for(kind:String,tier:int)->String:
	var slug:=kind.to_lower()
	var suffix:=""
	if kind in ["PALISADE_WALL","WATCHTOWER"]:
		if tier!=2:suffix="_tier%d"%tier
	elif kind=="STANDING_STONE_GATE":
		if tier!=3:suffix="_tier%d"%tier
	return ROOT+"building_"+slug+suffix+"_o9_stages.glb"

static func apply_review_tier(b:Node,tier:int)->Dictionary:
	# Retain native building identity, navigation, collider and damage stage.
	# Replace only the review instance visual with exact approved art.
	var path:=path_for(b.building_type,tier)
	var model:PackedScene=load(path)
	if model==null:return {"ok":false,"reason":"asset missing","path":path}
	var instance:=model.instantiate() as Node3D
	for stage in ["Stage_Intact","Stage_Damaged","Stage_Critical","Stage_Rubble"]:
		if instance.get_node_or_null(stage)==null:
			instance.free()
			return {"ok":false,"reason":"stage missing","path":path}
	# These approved GLBs intentionally include named Collider-convcolonly
	# authoring geometry. Native BuildingEntity owns collision instead.
	var embedded:=instance.find_children("*","CollisionObject3D",true,false)
	for body in embedded:
		if body.get_parent()!=instance or not str(body.name).begins_with("Collider"):
			instance.free()
			return {"ok":false,"reason":"unexpected nested collider in art","path":path}
	for body in embedded:
		instance.remove_child(body)
		body.free()
	# Native stage switching and destruction debris remain in BuildingEntity.
	var state:Node=b.get_tree().root.get_node("GameState")
	var lineage:int=state.factions[b.faction_id].get("primary_lineage",Data.Lineage.CRAG_BORN)
	var region:String=Dressing.region_at(state.valley_layout,b.global_position)
	for stage in ["Stage_Intact","Stage_Damaged","Stage_Critical","Stage_Rubble"]:
		Dressing.select_kit(instance.get_node(stage),lineage)
	for mesh in instance.find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var material:Material=mesh.get_active_material(i)
			if material is StandardMaterial3D:
				var tint:StandardMaterial3D=material.duplicate()
				tint.albedo_color=state.faction_color(b.faction_id) if str(material.resource_name)=="FactionTrim" else Dressing.material_color(region,str(material.resource_name),tint.albedo_color)
				mesh.set_surface_override_material(i,tint)
	var old:Node3D=b._visual_root
	b.remove_child(old)
	old.queue_free()
	b._visual_root=instance
	b.add_child(instance)
	if state.valley_layout.heightfield!=null:b._add_terrain_foundation(state.valley_layout.heightfield.height_at,region)
	b.set_meta("capital_review_tier",tier)
	b.max_hp=float(Data.BUILDINGS[b.building_type].max_hp)*BASE_DURABILITY[tier-1]
	b.hp=b.max_hp
	b._apply_damage_stage()
	b._update_status_bar()
	return {"ok":true,"path":path,"sha256":FileAccess.get_sha256(path),"hp":b.max_hp,"tier":tier,"authored_colliders_stripped":embedded.size()}

static func _fit(state:Node,id:String,at:Vector3,occupied:Array,rad:float)->bool:
	var nav:RefCounted=state.valley_nav
	if not at.is_finite() or not Placement.is_dry(nav,at) or state.valley_layout.source.region_at(Capital.xy(at))!=id:
		return false
	if not state.world_node.footprint_obstruction(at,rad+.15).is_empty():
		return false
	if occupied.any(func(o):return Capital.xy(o.pos).distance_to(Capital.xy(at))<float(o.radius)+rad+.2):return false
	for d in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]:
		var edge:Vector3=nav.ground(at+d*rad)
		if not edge.is_finite() or not Placement.is_dry(nav,edge) or absf(edge.y-at.y)>.7:
			return false
	return true

static func _fit_wall(state:Node,id:String,at:Vector3,occupied:Array,angle:float)->bool:
	# Wall body is a narrow 3.2 x 0.5m collider, not a 3.3m disc.
	# For marginal footprints sample the actual wall line plus margin, rather
	# than unnecessarily blocking it on distant trees at either side.
	if _fit(state,id,at,occupied,1.65):return true
	if not at.is_finite():return false
	var axis:=Vector3(cos(angle),0,-sin(angle))
	for ix in range(-4,5):
		var p:Vector3=state.valley_nav.ground(at+axis*(ix*.4))
		if not p.is_finite() or not Placement.is_dry(state.valley_nav,p) or absf(p.y-at.y)>.7 or state.valley_layout.source.region_at(Capital.xy(p))!=id:return false
		if not state.world_node.footprint_obstruction(p,.52).is_empty():return false
		if occupied.any(func(o):return Capital.xy(o.pos).distance_to(Capital.xy(p))<float(o.radius)+.35):return false
	return true
static func _gate_slot(state:Node,id:String,centre:Vector3,yaw:float,hx:float,z:float,occupied:Array)->float:
	for trial_offset in [0.0,-8.0,8.0,-16.0,16.0,-24.0,24.0]:
		var offset:float=trial_offset
		# Marsh's anchor falls near an edge of the native 4m navigation
		# cell. A 3.2m wall beside the gate can claim that cell despite a
		# visually open gap. Align the gate tangent with its cell centre.
		if id=="marsh":
			var raw:Vector3=centre+Regional.rot(Vector2(offset,z),yaw)
			var snapped:Vector3=state.valley_nav.cell_to_world(state.valley_nav.world_to_cell(raw))
			var tangent:=Regional.rot(Vector2.RIGHT,yaw)
			offset+=(snapped-raw).dot(tangent)
		if absf(offset)>hx-6.0:continue
		var at:Vector3=state.valley_nav.ground(centre+Regional.rot(Vector2(offset,z),yaw))
		if not _fit(state,id,at,occupied,2.0):continue
		var a:Vector3=state.valley_nav.ground(centre+Regional.rot(Vector2(offset,z-3.0),yaw))
		var b:Vector3=state.valley_nav.ground(centre+Regional.rot(Vector2(offset,z+3.0),yaw))
		if not a.is_finite() or not b.is_finite() or not state.valley_nav.can_traverse(a,b):continue
		return offset
	return INF

static func _plan(half_x:float,half_z:float,gate_offsets:Array=[0.0,0.0])->Array:
	# Gates can move along either side where the terrain permits a real crossing.
	var items:Array=[]
	for side in [-1.0,1.0]:
		var gate_x:float=gate_offsets[0 if side<0 else 1]
		var z:float=side*half_z
		items.append({"kind":"STANDING_STONE_GATE","offset":Vector2(gate_x,z),"angle":0.0,"side":"north" if side<0 else "south"})
		for bounds in [[-half_x,gate_x-1.85],[gate_x+1.85,half_x]]:
			var length:float=bounds[1]-bounds[0]
			var n:=ceili(length/WIDTH)
			var spacing:=length/float(n)
			for i in n:
				items.append({"kind":"PALISADE_WALL","offset":Vector2(float(bounds[0])+spacing*(i+.5),z),"angle":0.0,"side":"north" if side<0 else "south"})
		var n:=ceili(half_z*2.0/WIDTH)
		var spacing:=half_z*2.0/float(n)
		for i in n:
			items.append({"kind":"PALISADE_WALL","offset":Vector2(side*half_x,-half_z+spacing*(i+.5)),"angle":PI/2.0,"side":"west" if side<0 else "east"})
	return items

static func _seams(nav:RefCounted,records:Array,centre:Vector3)->Dictionary:
	# Match each physical end to the adjacent wall collision segment or gate
	# pier. A dogleg can legitimately overlap at a corner; endpoint-to-endpoint
	# distance alone would call that overlap a gap. The actual segment join and
	# the native cross-wall traversal test must BOTH pass.
	var segments:Array=[]
	for i in records.size():
		var row:Dictionary=records[i]
		if row.kind not in ["PALISADE_WALL","STANDING_STONE_GATE"]:continue
		var axis:=Vector3(cos(float(row.angle)),0,-sin(float(row.angle)))
		var width:float=1.6 if row.kind=="PALISADE_WALL" else 1.77
		segments.append({"piece":i,"at":row.at,"kind":row.kind,"axis":axis,"width":width,"a":row.at-axis*width,"b":row.at+axis*width})
	var checked:=0
	var max_gap:=0.0
	var max_step:=0.0
	var overlaps:=0
	var failed:Array=[]
	for row in segments:
		for sign_value in [-1.0,1.0]:
			var point:Vector3=row.at+row.axis*row.width*sign_value
			var nearest:Dictionary={}
			var distance:=INF
			for other in segments:
				if other.piece==row.piece:continue
				# The gate opening itself is not wall. For a gate check only
				# the two actual solid piers (inner edge .73m, outer 1.77m).
				var candidates:Array=[[other.a,other.b]]
				if other.kind=="STANDING_STONE_GATE":
					candidates=[[other.a,other.at-other.axis*.73],[other.at+other.axis*.73,other.b]]
				for pair in candidates:
					var from:Vector3=pair[0]
					var to:Vector3=pair[1]
					var nearest2:=Geometry2D.get_closest_point_to_segment(Capital.xy(point),Capital.xy(from),Capital.xy(to))
					var d:=Capital.xy(point).distance_to(nearest2)
					var join:=Vector3(nearest2.x,other.at.y,nearest2.y)
					var own_join:Vector3=point
					var is_overlap:=false
					# Only a join on this end's half of the wall counts.
					# Test the real line intersection at a mitred dogleg even
					# if the meshes extend a little past the meeting point.
					if row.kind=="PALISADE_WALL":
						var intersection:Variant=Geometry2D.segment_intersects_segment(Capital.xy(row.at),Capital.xy(point),Capital.xy(from),Capital.xy(to))
						if intersection!=null and Capital.xy(row.at).distance_to(intersection)>.18:
							var ip:Vector2=intersection
							join=Vector3(ip.x,other.at.y,ip.y)
							own_join=Vector3(ip.x,row.at.y,ip.y)
							d=0.0
							is_overlap=true
					if d<distance:
						distance=d
						nearest={"point":join,"own":own_join,"overlap":is_overlap,"piece":other.piece}
			if nearest.is_empty():
				failed.append({"point":point,"gap_m":INF})
				continue
			max_gap=maxf(max_gap,distance)
			max_step=maxf(max_step,absf(nearest.own.y-nearest.point.y))
			if nearest.overlap:overlaps+=1
			var midpoint:Vector3=(nearest.own+nearest.point)*.5
			var outward:Vector3=midpoint-centre
			outward.y=0.0
			outward=outward.normalized()
			var a:Vector3=nav.ground(midpoint-outward*3.0)
			var b:Vector3=nav.ground(midpoint+outward*3.0)
			checked+=1
			if distance>.42 or nav.can_traverse(a,b):
				failed.append({"point":midpoint,"gap_m":distance,"piece":row.piece,"adjacent":nearest.piece,"native_crossing":nav.can_traverse(a,b)})
	return {"endpoints_checked":checked,"max_horizontal_gap_m":max_gap,"max_base_step_m":max_step,"actual_overlapping_joins":overlaps,"failed":failed}

static func _tower_angle(state:Node,id:String,at:Vector3,preferred:float,occupied:Array)->float:
	# Keep a ladder on its original side if feasible. Rotate only a blocked
	# post to a clear, dry, walkable landing rather than displace the city.
	for offset in [0.0,PI/2.0,-PI/2.0,PI]:
		var angle:float=preferred+offset
		var front:=Vector3(sin(angle),0,cos(angle))
		var clear:=true
		for distance in [2.64,3.25,4.25]:
			var p:Vector3=state.valley_nav.ground(at+front*distance)
			if not p.is_finite() or not Placement.is_dry(state.valley_nav,p) or state.valley_layout.source.region_at(Capital.xy(p))!=id or not state.world_node.footprint_obstruction(p,.48).is_empty():
				clear=false
				break
			if occupied.any(func(o):return Capital.xy(o.pos).distance_to(Capital.xy(at))>.8 and Capital.xy(o.pos).distance_to(Capital.xy(p))<float(o.radius)+.4):
				clear=false
				break
			if distance>4.0 and state.valley_nav.is_cell_blocked(state.valley_nav.world_to_cell(p)):
				clear=false
				break
		if clear:return angle
	return INF

static func fit_ring(state:Node,id:String,centre:Vector3,yaw:float,city:Dictionary,tier:int)->Dictionary:
	state.set_meta("capital_review_cover_enabled",true)
	# The native navigation cells are axis-aligned squares. Keep the actual
	# regional settlement on its contour but orient the outer wall cardinally
	# where diagonal gates were pinched by adjacent wall cell footprints.
	if id in ["ridge","canyon","peaks"]:yaw=0.0
	var original:Array=city.occupied.duplicate()
	var nav:RefCounted=state.valley_nav
	var fc:Node=state.faction_controllers[0]
	var selected:Array=[]
	var best_gaps:=9999
	var best_size:=Vector2.ZERO
	var best_offsets:Array=[0.0,0.0]
	for hx in [38.0,40.0,42.0,44.0,46.0,48.0,50.0,52.0,56.0,60.0]:
		for hz in ([44.0,46.0,48.0,50.0,52.0,56.0,60.0] if id=="shore" and "--shore-household-fit" in OS.get_cmdline_user_args() else [38.0,40.0,42.0,44.0,46.0,48.0,50.0,52.0,56.0,60.0]):
			var gx1:=_gate_slot(state,id,centre,yaw,hx,-hz,original)
			var gx2:=_gate_slot(state,id,centre,yaw,hx,hz,original)
			if not is_finite(gx1) or not is_finite(gx2):continue
			var scored:Array=[]
			var gaps:=0
			var gate_failed:=false
			for item in _plan(hx,hz,[gx1,gx2]):
				var at:Vector3=nav.ground(centre+Regional.rot(item.offset,yaw))
				var radius:float=1.65 if item.kind=="PALISADE_WALL" else 2.0
				var ok:=_fit_wall(state,id,at,original,-yaw+float(item.angle)) if item.kind=="PALISADE_WALL" else _fit(state,id,at,original,radius)
				if not ok:
					gaps+=1
					if item.kind=="STANDING_STONE_GATE":gate_failed=true
				scored.append({"spec":item,"at":at,"ok":ok})
			if not gate_failed and gaps<best_gaps:
				selected=scored
				best_gaps=gaps
				best_size=Vector2(hx,hz)
				best_offsets=[gx1,gx2]
			if best_gaps==0:break
		if best_gaps==0:break
	# Keep the same city positions; move the entire defensive envelope a few
	# metres if an isolated tree/rock/grade prevents an otherwise closed ring.
	var ring_shift:=Vector2.ZERO
	if best_gaps>0 and best_size!=Vector2.ZERO:
		for shift in [Vector2(2,0),Vector2(-2,0),Vector2(0,2),Vector2(0,-2),Vector2(4,0),Vector2(-4,0),Vector2(0,4),Vector2(0,-4),Vector2(2,2),Vector2(-2,-2)]:
			var scored:Array=[]
			var gaps:=0
			var gate_failed:=false
			for item in _plan(best_size.x,best_size.y,best_offsets):
				item.offset+=shift
				var at:Vector3=nav.ground(centre+Regional.rot(item.offset,yaw))
				var radius:float=1.65 if item.kind=="PALISADE_WALL" else 2.0
				var ok:=_fit_wall(state,id,at,original,-yaw+float(item.angle)) if item.kind=="PALISADE_WALL" else _fit(state,id,at,original,radius)
				if not ok:
					gaps+=1
					if item.kind=="STANDING_STONE_GATE":gate_failed=true
				scored.append({"spec":item,"at":at,"ok":ok})
			if not gate_failed and gaps<best_gaps:
				selected=scored
				best_gaps=gaps
				ring_shift=shift
			if best_gaps==0:break
	# Route around contiguous rejected segments as a proper wall chain. Two
	# or three adjacent blocked footprints need a dogleg around the whole
	# obstruction, not disconnected two-segment fixes for individual gaps.
	var repairs:=0
	var repaired:Array=[]
	var cursor:=0
	while cursor<selected.size():
		var row:Dictionary=selected[cursor]
		if row.ok or row.spec.kind!="PALISADE_WALL":
			repaired.append(row)
			cursor+=1
			continue
		var group:Array=[row]
		var k:=cursor+1
		while k<selected.size():
			var next_row:Dictionary=selected[k]
			if next_row.ok or next_row.spec.kind!="PALISADE_WALL" or next_row.spec.side!=row.spec.side or next_row.spec.offset.distance_to(group[-1].spec.offset)>3.3:break
			group.append(next_row)
			k+=1
		var spec:Dictionary=row.spec
		var along:=Vector2.RIGHT if absf(float(spec.angle))<.1 else Vector2.DOWN
		if group.size()>1:along=(group[-1].spec.offset-spec.offset).normalized()
		var perp:=along.rotated(PI/2.0)
		var first:Vector2=spec.offset-along*1.6
		var last:Vector2=group[-1].spec.offset+along*1.6
		var replacement:Array=[]
		for detour in [2.0,-2.0,3.2,-3.2,4.4,-4.4,5.6,-5.6,7.0,-7.0]:
			var span:float=first.distance_to(last)
			var lead:=minf(span*.28,1.8)
			var knots:Array=[first,first+along*lead+perp*detour,last-along*lead+perp*detour,last]
			var trial:Array=[]
			var ok:=true
			for ci in knots.size()-1:
				var p:Vector2=knots[ci]
				var q:Vector2=knots[ci+1]
				var delta:=q-p
				var count:=maxi(1,ceili(delta.length()/WIDTH))
				for i in count:
					var off:Vector2=p.lerp(q,(float(i)+.5)/float(count))
					var at:Vector3=nav.ground(centre+Regional.rot(off,yaw))
					if not _fit_wall(state,id,at,original,-yaw-delta.angle()):
						ok=false
						break
					trial.append({"spec":{"kind":"PALISADE_WALL","offset":off,"angle":-delta.angle(),"side":spec.side+" dogleg"},"at":at,"ok":true})
				if not ok:break
			if ok:
				replacement=trial
				break
		if replacement.is_empty():
			repaired.append_array(group)
		else:
			repairs+=group.size()
			repaired.append_array(replacement)
		cursor=k
	selected=repaired

	var wall_checks:Array=[]
	var records:Array=[]
	var rejected:Array=[]
	var gates:Array=[]
	var towers:Array=[]
	var existing_towers:Array=[]
	# The earlier regional concept may already contain a watchtower. Keep
	# that post distinct from the two gate posts but use the very same contract.
	for old in state.get_faction_buildings(0,"WATCHTOWER",true):
		var angle:=_tower_angle(state,id,old.global_position,old.rotation.y,city.occupied)
		var pad_ok:=is_finite(angle)
		if pad_ok:old.rotation.y=angle
		var art:=apply_review_tier(old,tier)
		existing_towers.append({"kind":"WATCHTOWER","at":old.global_position,"angle":old.rotation.y,"art":art,"ladder_pad_ok":pad_ok})
	for row in selected:
		if not row.ok:
			rejected.append(row.spec.offset)
			continue
		var spec:Dictionary=row.spec
		var b:Node=fc.spawn_building(spec.kind,row.at,-yaw+float(spec.angle),true)
		if not is_instance_valid(b):
			rejected.append(spec.offset)
			continue
		var art:=apply_review_tier(b,tier)
		records.append({"kind":spec.kind,"at":b.global_position,"side":spec.side,"angle":b.rotation.y,"art":art})
		if spec.kind=="STANDING_STONE_GATE":
			gates.append(b)
		else:
			city.occupied.append({"pos":b.global_position,"radius":1.65})
			var a:Vector3=nav.ground(b.to_global(Vector3(0,0,-2.8)))
			var z:Vector3=nav.ground(b.to_global(Vector3(0,0,2.8)))
			wall_checks.append({"at":b.global_position,"blocked":not nav.can_traverse(a,z)})
	for side in [-1,1]:
		var local:=Vector2(side*(best_size.x-5),-best_size.y+5)+ring_shift
		var at:=Vector3.INF
		var angle:=INF
		for offset in [Vector2.ZERO,Vector2(-side*4,0),Vector2(0,4),Vector2(-side*4,4),Vector2(-side*8,3)]:
			var desired:=centre+Regional.rot(local+offset,yaw)
			var candidate:=Capital.find_site(state,desired,2.0,city.occupied,5.0)
			if candidate==Vector3.INF or state.valley_layout.source.region_at(Capital.xy(candidate))!=id:continue
			var inside:Vector2=Capital.xy(candidate-centre).rotated(-yaw)-ring_shift
			if absf(inside.x)>best_size.x-2.6 or absf(inside.y)>best_size.y-2.6:continue
			var test_angle:=_tower_angle(state,id,candidate,-yaw,city.occupied)
			if not is_finite(test_angle):continue
			at=candidate
			angle=test_angle
			break
		if at==Vector3.INF:continue
		var tower:Node=fc.spawn_building("WATCHTOWER",at,angle,true)
		var art:=apply_review_tier(tower,tier)
		records.append({"kind":"WATCHTOWER","at":tower.global_position,"side":"gate flanking","angle":tower.rotation.y,"art":art})
		city.occupied.append({"pos":tower.global_position,"radius":2.0})
		towers.append(tower)
	var gate_checks:Array=[]
	for gate in gates:
		var a:Vector3=nav.ground(gate.to_global(Vector3(0,0,-3.0)))
		var b:Vector3=nav.ground(gate.to_global(Vector3(0,0,3.0)))
		gate_checks.append({"at":gate.global_position,"walkable":nav.can_traverse(a,b),"a":a,"b":b})
	if selected.is_empty():rejected.append("no fitted ring")
	var seams:=_seams(nav,records,centre)
	var result:Dictionary={"existing_towers":existing_towers,"seams":seams,"tier":tier,"records":records,"gaps":rejected,"size":best_size,"ring_yaw":yaw,"gate_offsets":best_offsets,"shift":ring_shift,"dogleg_repairs":repairs,"wall_checks":wall_checks,"gate_checks":gate_checks,"tower_count":towers.size(),"gate_count":gates.size()}
	return {"result":result,"towers":towers,"gates":gates}

## Sacrificial model-city sample, after all ordinary and civic observations.
## No persistent placements or damage changes. Show all tier/stage assets
## and verify the same native building stage transition consumes their HP.
static func verify_tiers(scene:SceneTree,state:Node,city:Dictionary,camera:Camera3D,folder:String)->Dictionary:
	var result:Dictionary={"checks":[],"samples":[]}
	var site:Vector3=Capital.find_site(state,city.anchor+Vector3(-25,0,25),2.5,city.occupied,18.0)
	if not site.is_finite():
		result.checks.append(["clear tier review station",false])
		return result
	result.checks.append(["clear tier review station",true])
	var fc:Node=state.faction_controllers[0]
	for kind in ["PALISADE_WALL","STANDING_STONE_GATE","WATCHTOWER"]:
		var previous_hp:=0.0
		for tier in [1,2,3]:
			var b:Node=fc.spawn_building(kind,site,0.0,true)
			if not is_instance_valid(b):
				result.checks.append([kind+" tier "+str(tier)+" native spawn",false])
				continue
			var art:=apply_review_tier(b,tier)
			var hp:float=b.max_hp
			result.checks.append([kind+" tier "+str(tier)+" stronger native HP and exact staged art",art.ok and hp>previous_hp])
			previous_hp=hp
			var stages:Array=[]
			for stage in range(4):
				if stage==1:b.take_damage(hp*.40,1)
				if stage==2:b.take_damage(hp*.40,1)
				if stage==3:b.take_damage(hp*.21,1)
				var active_node:Node3D=b._get_active_stage_node()
				var tris:=0
				if is_instance_valid(active_node):
					for mesh_node in active_node.find_children("*","MeshInstance3D",true,false):
						var mn:MeshInstance3D=mesh_node
						if mn.mesh==null or not mn.is_visible_in_tree():continue
						for surface in mn.mesh.get_surface_count():
							var arrays:Array=mn.mesh.surface_get_arrays(surface)
							var idx:Variant=arrays[Mesh.ARRAY_INDEX]
							var vertices:Variant=arrays[Mesh.ARRAY_VERTEX]
							if idx!=null and idx.size()>0:tris+=int(idx.size()/3)
							elif vertices!=null:tris+=int(vertices.size()/3)
				var passed:bool=is_instance_valid(active_node) and active_node.visible and b.damage_stage==stage and (stage!=3 or b.is_destroyed and not b._obstacle_registered)
				result.checks.append([kind+" tier "+str(tier)+" native stage "+str(stage),passed])
				stages.append({"stage":stage,"hp":b.hp,"triangles_visible":tris,"budget_1430":tris<=1430,"passed":passed})
				if is_instance_valid(camera):
					camera.global_position=site+Vector3(6,4.7,8)
					camera.look_at(site+Vector3.UP*1.35)
					await scene.process_frame
					await RenderingServer.frame_post_draw
					scene.root.get_texture().get_image().save_jpg(folder.path_join("tier-%s-%d-%d.jpg"%[kind.to_lower(),tier,stage]),.91)
			result.samples.append({"kind":kind,"tier":tier,"max_hp":hp,"art":art,"stages":stages})
			b.queue_free()
			await scene.process_frame
	return result
