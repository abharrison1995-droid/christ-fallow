extends "res://scripts/tools/verify_modular_pen_review.gd"
## Rotated native pen, actual mounted envelope with staged starting poses.
func _site()->Vector3:
	var start:Vector3=_state.valley_layout.camp_position(0)
	var nav=_state.get_overhaul_navigation()
	for r in [35.0,45.0,55.0,70.0,85.0,110.0]:
		for i in 24:
			var pos:Vector3=_state.ground_for_overhaul(start+Vector3(cos(i*TAU/24.0),0,sin(i*TAU/24.0))*r)
			if not load("res://scripts/core/overhaul_ground_motion.gd").placement_message(nav,pos,Pen.half_size(2,2).length(),PI/5).is_empty():continue
			if not _state.world_node.footprint_obstruction(pos,Pen.half_size(2,2).length()).is_empty():continue
			var occupied:bool=false
			for container in [_state.units_container,_state.wildlife_container,_state.buildings_container]:
				for actor in container.get_children():
					if actor is Node3D and actor.global_position.distance_to(pos)<22.0:occupied=true;break
				if occupied:break
			if not occupied:return pos
	return Vector3.INF

func _mounted_at(pen:Node3D,boar:Node3D,local:Vector3)->void:
	await _position(pen,local)
	boar.sync_ridden_transform(_leader,Vector3.ZERO,pen.rotation.y)
	await _steps(3)

func _exercise()->void:
	for i in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():break
	_state.skip_awakening_guide();_state.bandit_grace_remaining=10000;_state.time_of_day=10.0;_state.day_length_seconds=36000
	for key in _state.faction_controllers:
		if int(key)!=0:_state.faction_controllers[key].set_process(false)
	var center:=_site()
	if not _check(center.is_finite(),"Actual clear pen site"):return
	var fc:Node=_state.faction_controllers[0]
	_state.factions[0].is_founded=true;_state.factions[0].camp_position=center+Vector3.LEFT*25;_state.factions[0].level=9
	var resources:Dictionary=_state.factions[0].resources
	resources.food=150;resources.wood=60;resources.stone=35
	var pen:Node3D=fc.spawn_building("ANIMAL_PEN",center,PI/5,true)
	await _steps(8)
	_check(Pen.applies(pen) and absf(pen.rotation.y-PI/5)<.01 and not pen.pen_review_gate_open,"Rotated actual closed starter pen")
	var boar:Node3D=_state.world_node._spawn_animal("BOAR",_state.ground_for_overhaul(pen.to_global(Vector3(0,0,0))))
	boar.domesticate(0,pen.global_position)
	_state.spatial_index.update_wildlife(boar)
	var id:int=boar.livestock_id
	for i in range(Farming.MOUNT_TRAINING):pen._feed_and_breed()
	if not _check(boar.can_mount(0),"Native trained adult fixture mount"):return
	await _position(pen,pen.to_local(boar.global_position)+Vector3.RIGHT*.7)
	_pc._mount_livestock(boar)
	await _steps(6)
	if not _check(_pc.is_mounted() and boar.rider_unit_id==_leader.unit_id,"Actual native mounted rider and animal identity"):return
	var opt:bool=Pen.clearance_review_enabled()
	var bounds:float=Pen.mounted_clearance(boar.get_mount_shape().radius)
	_check(bounds>=1.45,"Actual motion envelope reused for placement")
	var wood:float=resources.wood;var stone:float=resources.stone
	# Near new open leaf; explicitly not inside old threshold rejection.
	await _mounted_at(pen,boar,Vector3(2.8,0,3.2))
	var local:Vector3=pen.to_local(boar.global_position)
	_check(absf(local.x-2.8)<.2 and not Pen.occupied_gate(_state,pen),"Mounted fixture outside legacy gate occupancy, within new leaf envelope")
	var why:String=Pen.gate_refusal(_state,pen)
	_check(("Mounted animal" in why) if opt else why.is_empty(),"Prospective leaf check matches opt-in vs legacy")
	if opt:_check(not Pen.toggle_gate(_state,pen) and not pen.pen_review_gate_open,"Unsafe opening refused before geometry change")
	else:_check(not pen.pen_review_gate_open,"Unsafe legacy gate action intentionally not executed")
	_pc.cam_yaw=pen.rotation.y
	_pc._update_camera(0.0)
	await _walk(KEY_A,38)
	var after:Vector3=pen.to_local(_leader.global_position)
	print("M1 actual away from prospective leaf ",local," -> ",after)
	_check(after.x<local.x-.4 and _leader.global_position.distance_to(boar.global_position)<.15,"Native mounted motion away remains available; rider aligned")
	# Separate safe staging point so gate success is not inferred from travel.
	await _mounted_at(pen,boar,Vector3(0,0,0))
	_check(Pen.toggle_gate(_state,pen) and pen.pen_review_gate_open,"Safe native open gate")
	# Prospective width rail at x=8. Gap 1.2m, not legacy 1m threshold.
	await _mounted_at(pen,boar,Vector3(6.8,0,0))
	why=Pen.expansion_refusal(_state,pen,"width")
	_check(("Mounted animal" in why) if opt else why.is_empty(),"Near new width rail reason, correct flag behavior")
	if opt:_check(not Pen.expand(_state,pen,"width") and pen.pen_review_columns==1 and resources.wood==wood and resources.stone==stone,"Unsafe width refused before payment")
	else:_check(pen.pen_review_columns==1 and resources.wood==wood and resources.stone==stone,"Unsafe legacy width action not executed")
	await _mounted_at(pen,boar,Vector3(0,0,0))
	_check(Pen.expand(_state,pen,"width") and Pen.half_for(pen)==Vector2(8,6),"Native paid width expansion from safe pose")
	_check(resources.wood==wood-10 and resources.stone==stone-2,"Exactly one width debit")
	await _mounted_at(pen,boar,Vector3(0,0,-6.8))
	why=Pen.expansion_refusal(_state,pen,"length")
	_check(("Mounted animal" in why) if opt else why.is_empty(),"Near new back rail reason, rotated pen")
	if opt:_check(not Pen.expand(_state,pen,"length") and resources.wood==wood-10 and resources.stone==stone-2,"Unsafe length no second charge")
	else:_check(pen.pen_review_rows==1,"Unsafe legacy length action not executed")
	await _mounted_at(pen,boar,Vector3(0,0,0))
	var safe_reason:String=Pen.expansion_refusal(_state,pen,"length")
	print("M1 SAFE LENGTH reason=",safe_reason," player=",pen.to_local(_leader.global_position)," boar=",pen.to_local(boar.global_position))
	if not _check(Pen.expand(_state,pen,"length") and Pen.half_for(pen)==Vector2(8,8),"Native paid length expansion from safe pose"):return
	_check(resources.wood==wood-20 and resources.stone==stone-4,"Exactly one payment each axis")
	await _mounted_at(pen,boar,Vector3(0,0,6.58))
	_check(not Pen.occupied_gate(_state,pen),"Near proposed closing rail but outside older gate threshold")
	why=Pen.gate_refusal(_state,pen)
	_check(("Mounted animal" in why) if opt else why.is_empty(),"Closing rail uses same actual mounted envelope")
	if opt:_check(not Pen.toggle_gate(_state,pen) and pen.pen_review_gate_open,"Unsafe closing refused")
	else:_check(pen.pen_review_gate_open,"Unsafe legacy close not executed")
	await _mounted_at(pen,boar,Vector3(0,0,0))
	_check(Pen.toggle_gate(_state,pen) and not pen.pen_review_gate_open,"Safe close after clearing actual mount")
	_pc.dismount_from(boar)
	_check(boar.rider_unit_id==0 and boar.livestock_id==id and Pen.capacity(pen,0)>=12,"Original mount, capacity and native dismount preserved")
	await _shot("m1-rotated-full")
	_check(_state.save_game("user://m3-clearance.json"),"Native expanded rotated pen save")
	_unmount();await process_frame;_mount();await process_frame
	if not _check(_state.load_game("user://m3-clearance.json"),"Native reload expanded pen"):return
	await _steps(12)
	var restored:Array=_state.get_faction_buildings(0,"ANIMAL_PEN",true)
	_check(restored.size()==1 and Pen.half_for(restored[0])==Vector2(8,8) and not restored[0].pen_review_gate_open and restored[0].get_herd().filter(func(a):return a.livestock_id==id).size()==1,"Exact pen geometry, gate and animal identity after reload")
