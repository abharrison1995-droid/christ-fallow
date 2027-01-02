extends "res://scripts/tools/verify_smith_order_ui.gd"

func _exercise()->void:
	for tick in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():break
	_state.skip_awakening_guide();_state.bandit_grace_remaining=10000;_state.time_of_day=10.0;_state.day_length_seconds=36000
	for key in _state.faction_controllers:
		if int(key)!=0:_state.faction_controllers[key].set_process(false)
	var fc:Node=_state.faction_controllers[0]
	var center:Vector3=_state.ground_for_overhaul(_state.valley_layout.camp_position(0)+Vector3.RIGHT*15)
	_shoo_ferals(center)
	fc.spawn_building("CAMPFIRE",center)
	var bench:Node3D=fc.spawn_building("WEAPON_BENCH",_state.ground_for_overhaul(center+Vector3.RIGHT*9))
	var pit:Node3D=fc.spawn_building("CRAFTING_PIT",_state.ground_for_overhaul(center+Vector3.LEFT*8))
	_state.factions[0].is_founded=true;_state.factions[0].camp_position=center
	var f:Dictionary=_state.factions[0]
	f.resources.hide=20
	_place(_leader,bench.global_position+Vector3.FORWARD*2.7)
	_pc.set_first_person(false)
	var smith:Node3D=fc.spawn_colonist(_state.ground_for_overhaul(center+Vector3.BACK*5),Data.Lineage.CRAG_BORN,0,Data.Role.BUILDER_CRAFTER)
	await _steps(5)
	var item:="hide_wraps"
	var opt:bool=fc.craft_quote_review_enabled()
	_check(fc.craft_delivery_route(item,bench)=="smith" and fc.craft_delivery_route(item)=="pit","Native commission and pit delivery routes distinguished")
	_key(KEY_E);await _steps(5)
	var drawer:Node=_state.hud_controller._drawer_views.get("COLONY")
	if not _check(is_instance_valid(drawer) and drawer._weapon_bench==bench,"Actual bench drawer opens"):return
	if not await _press(drawer,"family:Gear"):return
	if not await _press(drawer,"recipe:hide_wraps"):return
	var craft:=_button(drawer,"craft:"+item)
	if not _check(craft!=null and craft.text=="COMMISSION SMITH" and not craft.disabled,"Actual displayed commission route"):return
	await _shot("s4-commission")
	var starting:int=int(f.stockpile.get(item,0))
	var before:float=float(f.resources.hide)
	_check(_state.assign_colony_role(smith,Data.Role.FORAGER) and fc.craft_delivery_route(item,bench)=="hand","Native smith departs before acceptance")
	if opt:
		_check(not fc.queue_craft(item,bench,"smith") and f.resources.hide==before and int(f.stockpile.get(item,0))==starting and not Smith.pending(_state),"Stale commission route rejects before any payment/result")
		if is_instance_valid(craft) and craft.is_inside_tree() and craft.text=="COMMISSION SMITH":craft.pressed.emit()
		_check(f.resources.hide==before and int(f.stockpile.get(item,0))==starting and not Smith.pending(_state),"Actual stale drawer action cannot silently hand craft")
	drawer.refresh();await _steps(3)
	craft=_button(drawer,"craft:"+item)
	if not _check(craft!=null and craft.text==("HAND CRAFT NOW" if opt else "CRAFT GEAR") and not craft.disabled,"Refreshed actual hand craft promise"):return
	await _shot("s4-hand")
	if not await _press(drawer,"craft:"+item):return
	_check(f.resources.hide==before-2 and int(f.stockpile.get(item,0))==starting+1 and not Smith.pending(_state),"Explicit hand craft pays once and returns immediate native equipment stock")
	_check(_state.assign_colony_role(smith,Data.Role.BUILDER_CRAFTER),"Native smith returns to crafting role")
	drawer.refresh();await _steps(3)
	craft=_button(drawer,"craft:"+item)
	if not _check(craft!=null and craft.text=="COMMISSION SMITH" and not craft.disabled,"Fresh commission after role returns"):return
	var before2:float=float(f.resources.hide)
	if not await _press(drawer,"craft:"+item):return
	var row:=Smith.order(_state)
	_check(Smith.pending(_state) and f.resources.hide==before2-2 and int(f.stockpile.get(item,0))==starting+1,"One paid commission and no instant stock")
	_key(KEY_ESCAPE);await _steps(3)
	for tick in 2800:
		await physics_frame
		if row.phase=="delivered":break
	if not _check(row.phase=="delivered" and int(f.stockpile.get(item,0))==starting+2,"Actual smith physically delivers one result"):return
	var before_pit:float=float(f.resources.hide);var prior:int=f.craft_queue.size()
	if opt:_check(not fc.queue_craft(item,null,"hand") and f.resources.hide==before_pit and f.craft_queue.size()==prior,"Stale bench hand promise cannot become a pit queue")
	_place(_leader,pit.global_position+Vector3.RIGHT*3)
	_state.hud_controller._open_colony_section("Crafting")
	await _steps(6)
	drawer=_state.hud_controller._drawer_views.get("COLONY")
	var queue_btn:=_button(drawer,"craft:"+item)
	if not _check(queue_btn!=null and ("Queue at pit" in queue_btn.text if opt else "Craft" in queue_btn.text),"Actual pit action labels queue separately"):return
	await _shot("s4-pit")
	queue_btn.pressed.emit()
	_check(f.craft_queue.size()==prior+1 and int(f.stockpile.get(item,0))==starting+2 and f.resources.hide==before_pit-2,"Native pit click queues paid work without instant gear")
	var balance:float=float(f.resources.hide)
	f.resources.hide=0
	_check(not fc.queue_craft(item,null,"pit" if opt else "") and f.resources.hide==0 and f.craft_queue.size()==prior+1,"Depleted inputs cannot queue or debit")
	f.resources.hide=balance
	_check(_state.save_game(),"Native delivery and queued order save accepted")
