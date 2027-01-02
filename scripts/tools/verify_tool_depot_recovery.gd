extends "res://scripts/tools/verify_worker_tool_review.gd"
const Party=preload("res://scripts/core/personal_party_review.gd")
func _find_worker(id:int)->Node3D:
	for u in _state.get_faction_units(0,true):
		if int(u.unit_id)==id:return u
	return null

func _exercise()->void:
	for i in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():break
	if not _check(_state.valley_nav.is_ready() and Tool.recovery_enabled(),"Native nav and recovery flags"):return
	_state.skip_awakening_guide()
	_state.bandit_grace_remaining=10000
	_state.time_of_day=10.0
	_state.current_phase=_state.get_schedule_phase(10.0)
	_state.day_length_seconds=36000
	for key in _state.faction_controllers:
		if int(key)!=0:_state.faction_controllers[key].set_process(false)
	var tree:=_clear_seeded("TREE")
	if not _check(tree!=null,"Real native tree found"):return
	_shoo_ferals(tree.global_position)
	var center:Vector3=_state.ground_for_overhaul(tree.global_position+Vector3.RIGHT*8)
	var fc:Node=_state.faction_controllers[0]
	var fire:Node3D=fc.spawn_building("CAMPFIRE",center)
	var bench:Node3D=fc.spawn_building("WEAPON_BENCH",_state.ground_for_overhaul(center+Vector3.BACK*9))
	_state.factions[0].is_founded=true
	_state.factions[0].camp_position=center
	_place(_leader,center+Vector3.BACK*5)
	var worker:Node3D=fc.spawn_colonist(_state.ground_for_overhaul(tree.global_position+Vector3.RIGHT*2.1),Data.Lineage.CRAG_BORN,0,Data.Role.LUMBERJACK)
	var smith:Node3D=fc.spawn_colonist(_state.ground_for_overhaul(center+Vector3.BACK*5),Data.Lineage.CRAG_BORN,1,Data.Role.BUILDER_CRAFTER)
	await _steps(15)
	var r:=Tool.row(_state)
	if not _check(not r.is_empty() and int(r.worker)==int(worker.unit_id),"Actual worker starter tool"):return
	var id:int=int(worker.unit_id)
	var serial:int=int(r.serial)
	r.uses=0 # Fixture near end of tool life, native smith order and service still paid and delivered.
	var fiber_before:=_stock("fiber")
	var stone_before:=_stock("stone")
	for i in 1800:
		await physics_frame
		if int(r.service_id)>0:break
	var service:int=int(r.service_id)
	if not _check(service>0 and _stock("fiber")==fiber_before-1 and _stock("stone")==stone_before-1,"One real service reserved and paid"):return
	# Prevent pickup until we can exercise depot destruction.
	worker.set_role_and_class(Data.Role.FORAGER)
	for i in 2400:
		await physics_frame
		if not r.ready.is_empty():break
	if not _check(not r.ready.is_empty() and int(r.ready.id)==service and int(r.ready.serial)==serial and int(r.uses)==0,"Native delivery waits for original worker and serial"):return
	var original:Vector3=Tool._receipt_point(r)
	_check(original.distance_to(fire.global_position)<0.15,"Receipt is at original physical depot")
	fire._destroy(1)
	await _steps(20)
	_check(_state.world_node.has_node(Tool.RECOVERY_PROP) and Tool._receipt_depot(_state,original)==null and int(r.uses)==0,"Lost depot leaves one surviving recoverable bundle")
	_check(not Tool.try_collect(_state,smith) and int(r.services)==0,"Wrong worker cannot collect")
	var wrong:=r.duplicate(true)
	wrong.serial=serial+1
	_check(not Tool.valid(wrong),"Mismatched serial receipt rejects during validation")
	var replacement:Node3D=fc.spawn_building("STORAGE_PIT",_state.ground_for_overhaul(center+Vector3.LEFT*15))
	_check(Tool._receipt_point(r).distance_to(original)<0.01 and replacement.global_position.distance_to(original)>10.0,"New storage cannot silently relocate the claim")
	_check(_state.save_game("user://tool_depot_lost.json"),"Save actual delivered service at lost depot")
	await _shot("s2-tool-bundle")
	_unmount();await process_frame;_mount();await process_frame
	if not _check(_state.load_game("user://tool_depot_lost.json"),"Cold reload surviving service"):return
	for i in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():break
	_state.bandit_grace_remaining=10000
	_leader=_state.get_faction_leader(0)
	worker=_find_worker(id)
	r=Tool.row(_state)
	await _steps(20)
	if not _check(is_instance_valid(worker) and int(r.worker)==id and int(r.serial)==serial and int(r.service_id)==service and Tool._receipt_point(r).distance_to(original)<0.01 and _state.world_node.has_node(Tool.RECOVERY_PROP),"Same identity and original world bundle after Continue"):return
	var pre_recovery_fiber:=_stock("fiber")
	var pre_recovery_stone:=_stock("stone")
	var pre_consumed:Dictionary=_state.daily_report._ensure_faction(0).consumed.duplicate()
	_place(worker,_state.ground_for_overhaul(original+Vector3.LEFT*10))
	worker.set_role_and_class(Data.Role.LUMBERJACK)
	var initial:Vector3=worker.global_position
	_check("recover at lost depot" in Tool.summary(_state,worker),"Worker status explains recoverable service")
	var walked:=false
	for i in 2400:
		await physics_frame
		walked=walked or worker.global_position.distance_to(initial)>4.0
		if int(r.services)>0:break
	_check(walked and worker.global_position.distance_to(original)<2.2 and int(r.uses)==Tool.REPAIR and int(r.serial)==serial and int(r.services)==1 and int(r.service_id)==0 and r.ready.is_empty(),"Original worker physically returns and collects exactly one service")
	await _steps(20)
	_check(not _state.world_node.has_node(Tool.RECOVERY_PROP),"Recovered bundle removed")
	_check(not Tool.try_collect(_state,worker) and int(r.services)==1 and int(Smith.order(_state).id)==service,"No second collection or new commission")
	print("TOOL RECOVERY stock before=",pre_recovery_fiber,"/",pre_recovery_stone," after=",_stock("fiber"),"/",_stock("stone")," initial=",fiber_before,"/",stone_before)
	_check(_stock("fiber")>=pre_recovery_fiber and _stock("stone")>=pre_recovery_stone,"Recovery does not spend more materials after cold restore")
	var post_consumed:Dictionary=_state.daily_report._ensure_faction(0).consumed
	_check(pre_consumed.wood==post_consumed.wood and pre_consumed.stone==post_consumed.stone and pre_consumed.fiber==post_consumed.fiber,"Native spending ledger confirms no second tool payment")
	for i in 600:
		await physics_frame
		if worker._carry_amount<=0 and not worker._is_working_this_frame:break
	worker.set_role_and_class(Data.Role.FORAGER)
	_place(_leader,worker.global_position+Vector3.BACK*2)
	await _steps(4)
	if Party.enabled():
		_check(not ("tool service" in Party.refusal(_state,worker).to_lower()),"Paid-service invitation block cleared")
