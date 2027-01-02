extends "res://scripts/tools/verify_earthroot_hunt_review.gd"
const Travel=preload("res://scripts/tools/travel_time.gd")
const Gate=preload("res://scripts/core/standing_stone_gate.gd")
var ground_results:Array=[]
var overlay:Node3D
var native_unit:Node3D

func _run()->void:
	out=_arg("--out-dir","")
	var source:=_arg("--source-save","")
	var ring_source:=_arg("--ring-source","")
	if not _check(Harness.isolated_user_data() and "--earthroot-fighting-grounds-review" in OS.get_cmdline_user_args() and (source.contains("earthrootnet_01") or source.contains("earthrootgrounds_03final")) and ring_source.contains("capitalgrowth_final_ridge_04") and FileAccess.file_exists(source) and FileAccess.file_exists(ring_source),"Generated approved layout source fixtures only"):quit(1);return
	var cold:bool="--grounds-cold" in OS.get_cmdline_user_args()
	var source_snapshot:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	state=root.get_node("GameState")
	state.set_meta("household_review_enabled",true);state.set_meta("earthroot_review_owners",[0,7,8])
	if not _check(not FileAccess.file_exists(state.CAMPAIGN_SAVE_PATH) and DirAccess.copy_absolute(source,ProjectSettings.globalize_path(state.CAMPAIGN_SAVE_PATH))==OK,"Fresh isolated native three-site save"):quit(1);return
	var title:Node=load("res://scenes/ui/title_screen.tscn").instantiate();root.add_child(title)
	await _steps(10);title._start.grab_focus();_key(KEY_ENTER);await _steps(30);title._continue.grab_focus();_key(KEY_ENTER)
	if not _check(await Harness.wait_for_launch(self,title),"Native title Continue"):quit(1);return
	for i in 1800:
		await process_frame
		if state.game_active and state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():break
	if not _check(state.game_active and state.valley_nav.is_ready(),"Native terrain/nav ready"):quit(1);return
	state.day_length_seconds=36000.0;state.bandit_grace_remaining=10000.0
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	state.time_of_day=12.0
	state.current_phase=state.get_schedule_phase(12.0)
	_setup_view()
	native_unit=state.get_faction_leader(0)
	overlay=Node3D.new();root.add_child(overlay);overlay.name="ReviewGroundRoutes"
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ring_source))
	if not _check(int(raw.campaign_seed)==int(state.campaign_seed),"Same actual approved terrain seed"):quit(1);return
	if cold:
		_check(_cold_layout(source_snapshot),"Exact saved native building positions/yaw, site identities and resident IDs restored")
		_check(state.get_faction_buildings(0,"PALISADE_WALL",true).size()==114,"Cold exact 114 original walls; no new ring spawn")
	else:
		var orig:=_site_signature()
		var placed:=_mount_approved_ring(raw)
		_check(placed.held.is_empty(),"Exact approved defence geometry fitted; held "+str(placed.held))
		_check(placed.native_hp,"Only native default HP, not previous tier review multipliers")
		for i in 90:await physics_frame
		_check(_original_unchanged(orig),"Original three sites, inhabitants and buildings unchanged")
		ground_results.append({"capital_recreated":placed})
	await _gated(0,"Capital")
	if not cold:await _fit_town_gate()
	await _gated(7,"Town")
	await _open_tribe()
	if not cold:_check(state.save_game(),"Actual isolated native fighting-ground layout save")
	var f:=FileAccess.open(out.path_join("fighting-grounds-results.json"),FileAccess.WRITE)
	if f!=null:f.store_string(JSON.stringify({"checks":checks,"failures":failures,"evidence":ground_results,"scope":"Native nav and staged static shape probe, not live combat balance qualification"},"\t"))
	print("EARTHROOT FIGHTING GROUNDS checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func _cold_layout(raw:Dictionary)->bool:
	for fid in [0,7,8]:
		var bs:Array=raw.buildings.filter(func(b):return int(b.faction_id)==fid and bool(b.is_constructed))
		var actual:Array=state.get_faction_buildings(fid,"",true)
		if bs.size()!=actual.size():return false
		for b in bs:
			var at:=Vector3(float(b.pos[0]),float(b.pos[1]),float(b.pos[2]))
			if not actual.any(func(n):return n.building_type==str(b.building_type) and n.global_position.distance_to(at)<.06 and absf(angle_difference(float(b.rot_y),n.rotation.y))<.015):return false
		var sid:String=state.settlement_registry.site_for_faction(fid)
		if not raw.settlement_registry.sites.has(sid) or int(raw.settlement_registry.sites[sid].owner_faction_id)!=fid:return false
		var ids:Array=raw.units.filter(func(u):return int(u.faction_id)==fid).map(func(u):return int(u.unit_id))
		var actual_ids:Array=state.get_faction_units(fid,true).map(func(u):return int(u.unit_id))
		if ids.size()!=actual_ids.size() or not ids.all(func(id):return id in actual_ids):return false
	return true

func _site_signature()->Dictionary:
	var records:Dictionary={}
	for fid in [0,7,8]:
		records[fid]={"site":state.settlement_registry.site_for_faction(fid),"units":state.get_faction_units(fid,true).map(func(u):return int(u.unit_id)),"buildings":state.get_faction_buildings(fid,"",true).map(func(b):return [b.get_instance_id(),b.global_transform,b.collision_layer,b.collision_mask])}
	return records

func _original_unchanged(prior:Dictionary)->bool:
	for fid in prior:
		if state.settlement_registry.site_for_faction(fid)!=prior[fid].site:return false
		if not prior[fid].units.all(func(id):return state.get_faction_units(fid,true).any(func(u):return int(u.unit_id)==id)):return false
		for row in prior[fid].buildings:
			var b:=instance_from_id(row[0]) as Node3D
			if not is_instance_valid(b) or b.global_transform!=row[1] or b.collision_layer!=row[2] or b.collision_mask!=row[3]:return false
	return true

func _mount_approved_ring(raw:Dictionary)->Dictionary:
	var records:Array=raw.buildings.filter(func(b):return int(b.faction_id)==0 and b.building_type in ["PALISADE_WALL","STANDING_STONE_GATE","WATCHTOWER"])
	var existing:Array=state.get_faction_buildings(0,"",true)
	var held:Array=[];var installed:=0;var reuse:=0;var native_hp:=true
	for row in records:
		var at:=Vector3(float(row.pos[0]),float(row.pos[1]),float(row.pos[2]))
		var kind:String=row.building_type
		if existing.any(func(b):return b.building_type==kind and b.global_position.distance_to(at)<.25):
			reuse+=1;continue
		var grounded:Vector3=state.ground_for_overhaul(at)
		if not grounded.is_finite() or absf(grounded.y-at.y)>.5:
			held.append({"kind":kind,"pos":row.pos,"reason":"terrain mismatch"});continue
		if existing.any(func(b):return b.building_type not in ["PALISADE_WALL","STANDING_STONE_GATE","WATCHTOWER"] and Vector2(b.global_position.x-at.x,b.global_position.z-at.z).length()<2.2):
			held.append({"kind":kind,"pos":row.pos,"reason":"original building footprint"});continue
		var b:Node3D=state.faction_controllers[0].spawn_building(kind,grounded,float(row.rot_y),true)
		if not is_instance_valid(b):held.append({"kind":kind,"pos":row.pos,"reason":"native placement"});continue
		installed+=1
		native_hp=native_hp and is_equal_approx(float(b.max_hp),float(GameData.BUILDINGS[kind].max_hp))
	return {"source_count":records.size(),"installed":installed,"reused":reuse,"native_hp":native_hp,"held":held}

func _clear_routes()->void:
	for child in overlay.get_children():
		overlay.remove_child(child);child.queue_free()

func _fit_town_gate()->void:
	var gates:Array=state.get_faction_buildings(7,"STANDING_STONE_GATE",true)
	if not _check(gates.size()==1,"One existing native town gate to fit"):return
	var gate:Node3D=gates[0]
	var center:Vector3=state.factions[7].camp_position
	await _prepare_site(gate.global_position)
	var origin:Vector3=gate.global_position
	var old_yaw:float=gate.rotation.y
	var nav=state.valley_nav
	var a:Vector3=nav.ground(gate.to_global(Vector3(0,0,-3.0)))
	var b:Vector3=nav.ground(gate.to_global(Vector3(0,0,3.0)))
	var original_open:bool=nav.can_traverse(a,b)
	print("TOWN BASE gate ",origin," yaw ",old_yaw," endpoint cells ",nav.is_cell_blocked(nav.world_to_cell(a))," ",nav.is_cell_blocked(nav.world_to_cell(b))," flags ",nav.terrain_flags(nav.world_to_cell(a))," ",nav.terrain_flags(nav.world_to_cell(b))," gateclear ",nav.has_gate_clearance(a,b))
	var keep:Dictionary=_site_signature()
	var original_shape:Array=[gate._col_shape.shape,gate._other_pier.shape,gate._col_shape.position,gate._other_pier.position,gate.max_hp,gate.hp]
	var found:=false
	var candidates:=0
	var yaw0:=atan2(-(center-origin).x,-(center-origin).z)
	for radius in [0.0,1.8,3.5,5.2,6.8]:
		for i in (1 if radius==0.0 else 12):
			var target:Vector3=nav.ground(origin+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12.0)*radius)
			if not target.is_finite() or absf(target.y-origin.y)>2.5 or nav.is_cell_blocked(nav.world_to_cell(target)):continue
			var others:Array=state.get_faction_buildings(7,"",true).filter(func(n):return n!=gate)
			if others.any(func(n):return Vector2(n.global_position.x-target.x,n.global_position.z-target.z).length()<float(GameData.BUILDINGS[n.building_type].radius)+2.4):continue
			for rotation in [old_yaw,yaw0,yaw0+.35,yaw0-.35,yaw0+.7,yaw0-.7,old_yaw+PI*.5]:
				candidates+=1
				_move_review_gate(gate,target,rotation)
				a=nav.ground(gate.to_global(Vector3(0,0,-3.0)))
				b=nav.ground(gate.to_global(Vector3(0,0,3.0)))
				if not nav.can_traverse(a,b):continue
				var inside:Vector3=a if a.distance_to(center)<b.distance_to(center) else b
				await physics_frame
				if not _shape_span(a,b):continue
				var path:PackedVector3Array=await _route_to_hearth(inside,center)
				if path.is_empty():continue
				found=true;break
			if found:break
		if found:break
	if not found:_move_review_gate(gate,origin,old_yaw)
	else:state.world_node.refresh_settlement_props_around(gate)
	_check(found,"Town native gate orientation/placement fit opens actual path")
	_check([gate._col_shape.shape,gate._other_pier.shape,gate._col_shape.position,gate._other_pier.position,gate.max_hp,gate.hp]==original_shape,"Exact original native gate shapes, offsets and HP retained")
	var moved:=gate.global_position.distance_to(origin)
	_check(moved<=7.25,"Town gate small local positional adjustment "+str(moved))
	for row in keep[7].buildings:
		if row[0]==gate.get_instance_id():row[1]=gate.global_transform
	_check(_original_unchanged(keep),"All other native buildings, resident and site identities unchanged")
	ground_results.append({"town_fit":{"original":str(origin),"original_yaw":old_yaw,"original_native_span_open":original_open,"final":str(gate.global_position),"final_yaw":gate.rotation.y,"move_m":moved,"attempts":candidates,"found":found}})

func _move_review_gate(gate:Node3D,at:Vector3,yaw:float)->void:
	var nav=state.valley_nav
	nav.unregister_building_obstacle(gate)
	state.spatial_index.unregister_building(gate)
	gate.global_position=at
	gate.rotation.y=yaw
	state.spatial_index.register_building(gate)
	nav.register_building_obstacle(gate,gate.building_type,gate._nav_footprint_radius())

func _gated(fid:int,tier:String)->void:
	_clear_routes()
	var center:Vector3=state.factions[fid].camp_position
	await _prepare_site(center)
	var gates:Array=state.get_faction_buildings(fid,"STANDING_STONE_GATE",true)
	if fid==0:gates=gates.filter(func(g):return g.global_position.distance_to(center)>38.0)
	_check(gates.size()>=(2 if fid==0 else 1),tier+" intended native gate(s)")
	var reports:=[]
	for gate in gates:
		var a:Vector3=state.valley_nav.ground(gate.to_global(Vector3(0,0,-3.0)))
		var b:Vector3=state.valley_nav.ground(gate.to_global(Vector3(0,0,3.0)))
		var inside:Vector3=a if a.distance_to(center)<b.distance_to(center) else b
		var outside:Vector3=b if inside==a else a
		_check(state.valley_nav.can_traverse(outside,inside),tier+" native gate span open")
		var path:PackedVector3Array=await _route_to_hearth(inside,center)
		_check(not path.is_empty(),tier+" actual route from gate to open hearth area")
		var through:=PackedVector3Array([outside,inside]);through.append_array(path)
		_mark_path(through,Color("80603b"))
		var clear:=_shape_span(outside,inside)
		_check(clear,tier+" actual chieftain collider clears gate centre")
		if "--whole-day-native-gate-review" in OS.get_cmdline_user_args():
			var inbound:Dictionary=await _walk_gate_native(outside,inside)
			var outbound:Dictionary=await _walk_gate_native(inside,outside)
			_check(inbound.crossed and outbound.crossed,tier+" actual W-input gate crossing in both directions "+str(inbound)+" "+str(outbound))
			reports.append({"gate_native_walk":str(gate.global_position),"in":inbound,"out":outbound})
		var pa:Vector3=state.valley_nav.ground(gate.to_global(Vector3(Gate.PIER_OFFSET,0,-2.8)))
		var pb:Vector3=state.valley_nav.ground(gate.to_global(Vector3(Gate.PIER_OFFSET,0,2.8)))
		_check(not state.valley_nav.can_traverse(pa,pb) and not _shape_span(pa,pb),tier+" actual stone pier blocks nav and shape")
		var checked_segments:=0
		var clear_segments:=0
		for i in range(1,through.size()):
			checked_segments+=1
			if _shape_span(through[i-1],through[i]):clear_segments+=1
		_check(clear_segments==checked_segments,tier+" native capsule clearance along whole approved route "+str(clear_segments)+"/"+str(checked_segments))
		reports.append({"gate":str(gate.global_position),"path_length":_length(through),"gate_clear":clear,"shape_segments":checked_segments,"clear_segments":clear_segments})
		await _capture_ground(gate.global_position,tier+" | native gate approach",tier.to_lower()+"-gate"+str(reports.size()),11.0)
	if fid==0:
		var walls:Array=state.get_faction_buildings(fid,"PALISADE_WALL",true)
		var tested:=0;var blocked:=0
		for wall_index in range(0,walls.size(),maxi(1,floori(float(walls.size())/12.0))):
			if tested>=12:break
			var wall:Node3D=walls[wall_index]
			var a:Vector3=state.valley_nav.ground(wall.to_global(Vector3(0,0,-2.8)))
			var b:Vector3=state.valley_nav.ground(wall.to_global(Vector3(0,0,2.8)))
			tested+=1
			if not state.valley_nav.can_traverse(a,b) and not _shape_span(a,b):blocked+=1
		_check(tested>=10 and blocked==tested,"Capital native sampled walls block path and shape "+str(blocked)+"/"+str(tested))
		reports.append({"wall_samples":tested,"blocked":blocked})
	ground_results.append({"tier":tier,"gates":reports})
	await _capture_ground(center,tier+" | real approach routes",tier.to_lower()+"-overview",80.0 if fid==0 else 35.0)

func _open_tribe()->void:
	_clear_routes()
	var center:Vector3=state.factions[8].camp_position
	await _prepare_site(center)
	_check(state.get_faction_buildings(8,"STANDING_STONE_GATE",true).is_empty(),"Tribal camp retains open unfortified approach")
	var routes:=[]
	for i in 8:
		var axis:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8.0)
		var start:Vector3=state.valley_nav.ground(center+axis*24.0)
		var target:Vector3=state.valley_nav.ground(center+axis*5.5)
		if not start.is_finite() or not target.is_finite() or not state.valley_nav.can_traverse(start,target):continue
		if not _shape_span(start,target):continue
		var path:=PackedVector3Array([start,target]);_mark_path(path,Color("586f41"))
		routes.append({"start":str(start),"end":str(target),"length":_length(path)})
		if routes.size()>=3:break
	_check(routes.size()>=2,"Tribal camp native clearance from at least two directions")
	ground_results.append({"tier":"Tribal camp","routes":routes})
	await _capture_ground(center,"Tribal camp | open hearth and approach spokes","tribal-overview",24.0)
	await _capture_ground(center,"Tribal camp | native open fighting area","tribal-close",10.0)

## Initial staging only; actual movement uses existing player W input and physics.
func _walk_gate_native(start:Vector3,target:Vector3)->Dictionary:
	var pc:Node=state.player_controller
	var original:Vector3=native_unit.global_position
	pc.set_auto_travel(false)
	pc.set_first_person(false)
	native_unit.global_position=start
	native_unit.velocity=Vector3.ZERO
	state.spatial_index.update_unit(native_unit)
	var axis:=Vector2(target.x-start.x,target.z-start.z).normalized()
	var path:=0.0
	var last:Vector3=start
	var max_step:=0.0
	var down:=InputEventKey.new();down.keycode=KEY_W;down.physical_keycode=KEY_W;down.pressed=true
	var up:=InputEventKey.new();up.keycode=KEY_W;up.physical_keycode=KEY_W;up.pressed=false
	for i in 4:await physics_frame
	Input.parse_input_event(down);Input.flush_buffered_events()
	for i in 240:
		var heading:Vector3=target-native_unit.global_position
		pc.cam_yaw=rad_to_deg(atan2(-heading.x,-heading.z))
		await physics_frame
		var step:float=last.distance_to(native_unit.global_position)
		path+=step;max_step=maxf(max_step,step);last=native_unit.global_position
		if Vector2(heading.x,heading.z).length()<.65:break
	Input.parse_input_event(up);Input.flush_buffered_events()
	for i in 10:await physics_frame
	var end:Vector3=native_unit.global_position
	var progress:float=Vector2(end.x-start.x,end.z-start.z).dot(axis)
	var remaining:float=Vector2(end.x-target.x,end.z-target.z).length()
	var crossed:bool=progress>=4.5 and remaining<=1.5 and max_step<=1.0
	native_unit.global_position=original
	native_unit.velocity=Vector3.ZERO
	state.spatial_index.update_unit(native_unit)
	return {"crossed":crossed,"progress":progress,"remaining":remaining,"sampled_m":path,"max_step":max_step}

func _route_to_hearth(start:Vector3,center:Vector3)->PackedVector3Array:
	for i in 8:
		var p:Vector3=state.valley_nav.ground(center+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8.0)*5.5)
		if not p.is_finite() or state.valley_nav.is_cell_blocked(state.valley_nav.world_to_cell(p)):continue
		var reply:Dictionary=await Travel.path_reply(self,state.valley_nav,start,p)
		var path:PackedVector3Array=reply.get("path",PackedVector3Array())
		if not path.is_empty() and Travel.route(state.valley_nav,path,start,p).reachable:return path
	return PackedVector3Array()

func _shape_span(a:Vector3,b:Vector3)->bool:
	# Real static-space query using actual native Chieftain shape, not a new collider.
	var shape:Shape3D=native_unit._collider.shape
	var exclude:Array[RID]=[]
	for container in [state.units_container,state.wildlife_container]:
		if not is_instance_valid(container):continue
		for u in container.get_children():
			if u is CollisionObject3D:exclude.append(u.get_rid())
	var space=root.world_3d.direct_space_state
	var previous:Vector3=state.valley_nav.ground(a)
	var steps:=maxi(1,ceili(a.distance_to(b)/.45))
	for i in range(1,steps+1):
		var next:Vector3=state.valley_nav.ground(a.lerp(b,float(i)/steps))
		var query:=PhysicsShapeQueryParameters3D.new()
		query.shape=shape;query.collision_mask=native_unit.collision_mask
		query.exclude=exclude;query.margin=.005
		query.transform=Transform3D(Basis.IDENTITY,previous+native_unit._collider.position+Vector3.UP*.10)
		query.motion=next-previous
		var cast:PackedFloat32Array=space.cast_motion(query)
		if cast.size()<2 or cast[0]<.98:return false
		previous=next
	return true

func _length(path:PackedVector3Array)->float:
	var total:=0.0
	for i in range(1,path.size()):total+=path[i-1].distance_to(path[i])
	return total

func _mark_path(path:PackedVector3Array,color:Color)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,path.size()):
		var a:=path[i-1];var b:=path[i]
		var steps:=maxi(1,ceili(a.distance_to(b)/.8))
		var side:Vector3=(b-a).slide(Vector3.UP).normalized().cross(Vector3.UP)*.28
		for i2 in steps:
			var p:Vector3=a.lerp(b,float(i2)/steps);var q:=a.lerp(b,minf(1.0,(float(i2)+.62)/steps))
			var v1:Vector3=state.valley_nav.ground(p-side)+Vector3.UP*.065
			var v2:Vector3=state.valley_nav.ground(p+side)+Vector3.UP*.065
			var v3:Vector3=state.valley_nav.ground(q-side)+Vector3.UP*.065
			var v4:Vector3=state.valley_nav.ground(q+side)+Vector3.UP*.065
			for v in [v1,v2,v4,v1,v4,v3]:st.add_vertex(v)
	st.generate_normals();var node:=MeshInstance3D.new();node.mesh=st.commit();var material:=StandardMaterial3D.new();material.albedo_color=color;material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;material.cull_mode=BaseMaterial3D.CULL_DISABLED;node.material_override=material;overlay.add_child(node)

func _prepare_site(at:Vector3)->void:
	if is_instance_valid(review_camera):
		review_camera.global_position=at+Vector3(15,13,18)
		review_camera.look_at(at)
	for i in 120:
		await process_frame
		if i%15==0 and is_instance_valid(state.world_node._terrain):state.world_node._terrain.stream(at,at)
	await physics_frame

func _capture_ground(at:Vector3,label:String,name:String,distance:float)->void:
	if not is_instance_valid(review_camera):return
	review_camera.global_position=at+Vector3(distance,distance*.8,distance*1.1)
	review_camera.look_at(at+Vector3.UP*.7)
	review_caption.text=label
	for i in 75:
		await process_frame
		if i%15==0 and is_instance_valid(state.world_node._terrain):state.world_node._terrain.stream(at,at)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name+".jpg"),.93)
