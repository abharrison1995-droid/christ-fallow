extends "res://scripts/tools/verify_q5a.gd"
const Tool=preload("res://scripts/core/worker_tool_review.gd")
const Smith=preload("res://scripts/core/smith_order_review.gd")

func _run()->void:
	if not Stroke.isolated_user_data() or not Tool.enabled() or not Smith.enabled():
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out=arg.trim_prefix("--out-dir=")
	_state=root.get_node("GameState")
	_mount()
	await process_frame
	if await _start(false):
		await _exercise()
	_unmount()
	await process_frame
	if _failures==0:
		print("S3 WORKER TOOL PILOT PASSED (%d checks)"%_checks)
	quit(int(_failures!=0))

func _exercise()->void:
	for i in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():
			break
	if not _check(_state.valley_nav.is_ready(),"Native navigation ready"):
		return
	_state.skip_awakening_guide()
	_state.bandit_grace_remaining=10000
	_state.time_of_day=10.0
	_state.current_phase=_state.get_schedule_phase(10.0)
	_state.day_length_seconds=36000
	for key in _state.faction_controllers:
		if int(key)!=0:
			_state.faction_controllers[key].set_process(false)
	var tree:=_clear_seeded("TREE")
	if not _check(tree!=null,"Real native NPC tree found"):
		return
	_shoo_ferals(tree.global_position)
	var center:Vector3=_state.ground_for_overhaul(tree.global_position+Vector3.RIGHT*8)
	var fc:Node=_state.faction_controllers[0]
	var fire:Node3D=fc.spawn_building("CAMPFIRE",center)
	_state.factions[0].is_founded=true
	_state.factions[0].camp_position=center
	_place(_leader,center+Vector3.BACK*5)
	_pc.set_first_person(false)
	var worker:Node3D=fc.spawn_colonist(_state.ground_for_overhaul(tree.global_position+Vector3.RIGHT*2.1),Data.Lineage.CRAG_BORN,0,Data.Role.LUMBERJACK)
	await _steps(15)
	var r:=Tool.row(_state)
	if not _check(not r.is_empty() and int(r.worker)==int(worker.unit_id) and int(r.uses)==Tool.CAPACITY and int(r.serial)==1,"One actual worker has one starter tool instance"):
		return
	# Test fixture only: advance condition to two real extraction cycles remaining.
	r.uses=2
	var fallback_start:int=Engine.get_physics_frames()
	var enhanced:bool="--whole-day-tool-service-clarity-review" in OS.get_cmdline_user_args()
	var prior_cycles:int=int(r.cycles)
	var prior_uses:int=int(r.uses)
	for i in 3600:
		await physics_frame
		if int(r.cycles)>prior_cycles:
			print("TOOL CYCLE ",r.cycles," uses=",r.uses," cargo=",worker._carry_type,":",worker._carry_amount," at=",worker.global_position)
			_check(int(r.uses)==maxi(0,prior_uses-1),"Each real completed load consumes at most one tool use")
			prior_cycles=int(r.cycles)
			prior_uses=int(r.uses)
		if int(r.fallback_cycles)>0:
			break
	if not _check(int(r.uses)==0 and int(r.cycles)>=3 and int(r.fallback_cycles)>0 and int(r.service_id)==0,"Spent tool falls back to slow work with no smith or bench"):
		return
	_check(Tool.speed(_state,worker)==0.35 and worker._carry_amount>0 and worker._carry_amount<=2.0,"Fallback generated a real smaller load")
	for i in 600:
		await physics_frame
		if worker._carry_amount<=0:
			break
	_check(worker._carry_amount<=0,"Fallback cargo actually delivered before role reassignment")
	if enhanced:
		print("EMERGENCY HAND WORK native seconds=",(Engine.get_physics_frames()-fallback_start)/60.0," cycles=",r.cycles," fallback=",r.fallback_cycles)
		_check("Waiting for a smith and depot" in Tool.service_quote(_state),"Spent tool quote reports no smith/depot and no new fee")
	var count_before:int=int(r.cycles)
	var uses_before:int=int(r.uses)
	worker.set_role_and_class(Data.Role.FORAGER)
	await _steps(30)
	_check(int(r.serial)==1 and int(r.uses)==uses_before and int(r.cycles)==count_before,"Role change does not renew or wear the tool")
	worker.set_role_and_class(Data.Role.LUMBERJACK)
	var bench:Node3D=fc.spawn_building("WEAPON_BENCH",_state.ground_for_overhaul(center+Vector3.BACK*9))
	var smith:Node3D=fc.spawn_colonist(_state.ground_for_overhaul(center+Vector3.BACK*5),Data.Lineage.CRAG_BORN,1,Data.Role.BUILDER_CRAFTER)
	if enhanced:
		var resources:Dictionary=_state.factions[0].resources
		var original_fiber:float=float(resources.fiber)
		# Explicit QA-only depleted-input scenario, not simulated production.
		resources.fiber=0.0
		var quote:String=Tool.service_quote(_state)
		_check("1 Wood, 1 Stone, 1 Fiber" in quote and "Waiting for materials" in quote,"Actual native recipe and shortage visible")
		var hud:Control=_state.hud_controller;hud.activate_campaign()
		_shoo_ferals(bench.global_position)
		_place(_leader,bench.global_position+Vector3.FORWARD*2.7)
		_key(KEY_E);await _steps(8)
		var drawer:Control=hud._drawer_views.get("COLONY")
		_check(is_instance_valid(drawer) and drawer._weapon_bench==bench,"Actual weapon bench opens during shortage")
		if is_instance_valid(drawer):
			var labels:Array=drawer.find_children("*","Label",true,false)
			_check(labels.any(func(l):return "Waiting for materials; nothing charged." in l.text),"Actual bench renders exact service refusal and cost")
			await _shot("s5-tool-quote")
		hud.close_drawer()
		await _steps(120)
		_check(int(r.service_id)==0 and not Smith.pending(_state) and resources.fiber==0.0,"Native no-fiber case never reserves or spends")
		resources.fiber=original_fiber
	var service_start:int=Engine.get_physics_frames()
	var fiber_before:=_stock("fiber")
	var stone_before:=_stock("stone")
	var had_paid:=false
	var had_ready:=false
	for i in 2400:
		await physics_frame
		var so:=Smith.order(_state)
		if not had_paid and int(r.service_id)>0:
			had_paid=true
			_check(so.recipe=="review_tool_repair" and int(so.target)==int(worker.unit_id) and int(so.tool_serial)==1 and _stock("fiber")==fiber_before-1 and _stock("stone")==stone_before-1,"Auto repair paid once with exact owner/tool identity")
			if enhanced:
				var current:Dictionary=_state.factions[0].resources.duplicate(true)
				_check("Paid tool service occupies the smith slot" in Tool.service_quote(_state),"Actual service currently owns slot")
				_check(Smith.commission(_state,"hide_wraps",bench)==0 and _state.factions[0].resources==current,"Competing manual craft refused with zero second debit")
		if not r.ready.is_empty():
			had_ready=true
			_check(int(r.uses)==0 and int(r.services)==0,"Delivered repair waits for worker physical collection")
			await _shot("01-tool-service-ready")
			break
		if int(r.services)>0:
			break
	for i in 1800:
		await physics_frame
		if int(r.services)>0:
			break
	if not _check(had_paid and had_ready and int(r.services)==1 and int(r.serial)==1 and r.repaired and int(r.uses)==Tool.REPAIR and int(r.service_id)==0,"One repaired tool physically collected, same serial"):
		return
	if enhanced:print("EMERGENCY PAID REPAIR native seconds from resource availability=",(Engine.get_physics_frames()-service_start)/60.0)
	# Test fixture only: take the same repaired tool near end of its second life.
	r.uses=1
	var fiber2:=_stock("fiber")
	var stone2:=_stock("stone")
	var paid2:=false
	var ready2:=false
	for i in 2400:
		await physics_frame
		var so:=Smith.order(_state)
		if not paid2 and int(r.service_id)>0:
			paid2=true
			_check(so.recipe=="review_tool_replace" and int(so.target)==int(worker.unit_id) and int(so.tool_serial)==1 and _stock("fiber")==fiber2-1 and _stock("stone")==stone2-2,"Replacement commission pays distinct fictional game cost once")
		if not r.ready.is_empty():
			ready2=true
			_check(int(r.serial)==1 and int(r.services)==1,"No teleport reset before replacement pickup")
			_check(_state.save_game("user://tool_service_in_transit.json"),"Native save contains replacement receipt awaiting pickup")
			break
		if int(r.services)>1:
			break
	for i in 1800:
		await physics_frame
		if int(r.services)>1:
			break
	_check(paid2 and ready2 and int(r.services)==2 and int(r.serial)==2 and not r.repaired and int(r.uses)==Tool.CAPACITY,"Replacement collected once, fresh serial and capacity")
	_check(_state.save_game(),"Native tool state and smith orders save")
	_key(KEY_TAB)
	await _steps(5)
	await _shot("02-roster-tool-condition")
