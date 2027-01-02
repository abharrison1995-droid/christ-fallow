extends "res://scripts/tools/verify_smith_order_ui.gd"
## Fixture setup positions only; paid orders, NPC carry/work, recovery and delivery are native.
func _wait_phase(phase:String,minimum_work:=0.0)->bool:
	for i in 2400:
		var row:=Smith.order(_state)
		if row.phase==phase and float(row.work)>=minimum_work:
			return true
		await physics_frame
	return false

func _build_bench(center:Vector3,offset:Vector3)->Node3D:
	return _state.faction_controllers[0].spawn_building("WEAPON_BENCH",_state.ground_for_overhaul(center+offset))

func _visit(bench:Node3D)->void:
	_place(_leader,bench.global_position+Vector3.FORWARD*2.7)
	await _steps(5)

func _exercise()->void:
	for i in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():
			break
	if not _check(Smith.recovery_enabled() and _state.valley_nav.is_ready(),"Recovery opt-in and native nav ready"):return
	_state.skip_awakening_guide()
	_state.bandit_grace_remaining=10000.0
	_state.time_of_day=10.0
	_state.current_phase=_state.get_schedule_phase(10.0)
	_state.day_length_seconds=36000.0
	for key in _state.faction_controllers:
		if int(key)!=0:_state.faction_controllers[key].set_process(false)
	var fc:Node=_state.faction_controllers[0]
	var center:Vector3=_state.ground_for_overhaul(_state.valley_layout.camp_position(0)+Vector3.RIGHT*15)
	_shoo_ferals(center)
	fc.spawn_building("CAMPFIRE",center)
	_state.factions[0].is_founded=true
	_state.factions[0].camp_position=center
	var bench:=_build_bench(center,Vector3.RIGHT*9)
	_pc.set_first_person(false)
	await _visit(bench)
	fc.spawn_colonist(_state.ground_for_overhaul(center+Vector3.BACK*5),Data.Lineage.CRAG_BORN,0,Data.Role.BUILDER_CRAFTER)
	await _steps(10)
	var item:="hide_wraps"
	var before:float=_stock("hide")
	var starting:int=int(_state.factions[0].stockpile.get(item,0))
	_check(fc.queue_craft(item,bench),"First order pays before pickup")
	bench._destroy(1)
	await _steps(20)
	var row:=Smith.order(_state)
	_check(row.phase=="fetching" and Smith.needs_replacement(_state) and _stock("hide")==before-2,"Destroyed pre-pickup bench preserves paid fetching order")
	_check(Smith.cancel(_state) and not Smith.cancel(_state) and _stock("hide")==before,"Only pre-pickup order refunds once")
	bench=_build_bench(center,Vector3.RIGHT*9+Vector3.BACK*5)
	await _visit(bench)
	if not _check(fc.queue_craft(item,bench),"Second actual paid order"):return
	row=Smith.order(_state)
	var id:int=int(row.id)
	if not _check(await _wait_phase("to_bench"),"Actual smith has collected paid materials"):return
	bench._destroy(1)
	if not _check(await _wait_phase("inputs_stranded"),"Lost bench physically strands collected material"):return
	await _steps(18)
	_check(_state.world_node.has_node(Smith.PROP) and id==int(row.id) and _stock("hide")==before-2 and int(_state.factions[0].stockpile.get(item,0))==starting,"Same paid order, visible bundle, no output or refund")
	_check(not Smith.cancel(_state) and not Smith.rebind_station(_state,bench),"Post-pickup cancel and ruined bench rejected")
	await _shot("s1-bench-lost-bundle")
	bench=_build_bench(center,Vector3.LEFT*9)
	_check(not Smith.rebind_station(_state,bench),"Remote replacement is refused")
	await _visit(bench)
	_key(KEY_E)
	await _steps(8)
	var drawer:Control=_state.hud_controller._drawer_views.get("COLONY")
	if not _check(is_instance_valid(drawer) and drawer._weapon_bench==bench,"Actual replacement bench opens crafting"):return
	if not await _press(drawer,"family:Gear"):return
	if not await _press(drawer,"recipe:hide_wraps"):return
	var redirect:=_button(drawer,"smith:redirect")
	_check(redirect!=null and not redirect.disabled,"Explicit resume paid order button available")
	await _shot("s1-rebind-ui")
	if not await _press(drawer,"smith:redirect"):return
	_key(KEY_ESCAPE)
	await _steps(4)
	_check(int(row.id)==id and Smith._station(_state,row)==bench and _stock("hide")==before-2,"Rebind changes only station, no new charge")
	if not _check(await _wait_phase("delivered"),"Same inputs recovered, worked, delivered at replacement"):return
	_check(int(_state.factions[0].stockpile.get(item,0))==starting+1,"First recovered output credited exactly once")
	await _visit(bench)
	if not _check(fc.queue_craft(item,bench),"Third paid order begins"):return
	row=Smith.order(_state)
	id=int(row.id)
	if not _check(await _wait_phase("working",0.15),"Actual partial native work"):return
	var work:float=row.work
	bench._destroy(1)
	if not _check(await _wait_phase("inputs_stranded"),"Working materials become physically stranded on bench loss"):return
	await _steps(20)
	_check(float(row.work)>=work and float(row.work)<float(Smith.recipe_for(item).craft_time) and int(row.id)==id and _stock("hide")==before-4 and int(_state.factions[0].stockpile.get(item,0))==starting+1,"Partial work and one paid input charge retained")
	var held_work:float=row.work
	_check(_state.save_game("user://smith_station_recovery.json"),"Save interrupted paid order")
	_unmount()
	await process_frame
	_mount()
	await process_frame
	if not _check(_state.load_game("user://smith_station_recovery.json"),"Cold reload interrupted smith order"):return
	for i in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():break
	_leader=_state.get_faction_leader(0)
	_state.bandit_grace_remaining=10000.0
	row=Smith.order(_state)
	_check(int(row.id)==id and row.phase=="inputs_stranded" and is_equal_approx(float(row.work),held_work) and _stock("hide")==before-4 and int(_state.factions[0].stockpile.get(item,0))==starting+1,"Cold restore preserves exact work and custody")
	bench=_build_bench(center,Vector3.BACK*10)
	await _visit(bench)
	_check(Smith.rebind_station(_state,bench) and not Smith.rebind_station(_state,bench),"One explicit station reassignment after reload")
	if not _check(await _wait_phase("delivered"),"Restored paid partial work completes at real replacement bench"):return
	await _steps(30)
	_check(int(_state.factions[0].stockpile.get(item,0))==starting+2 and _stock("hide")==before-4 and not Smith.cancel(_state) and not _state.world_node.has_node(Smith.PROP),"Exact two total delivered, no duplicate material, no terminal refund")
