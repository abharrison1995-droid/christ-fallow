extends "res://scripts/tools/verify_personal_party_review.gd"
## Native resident duty, real lost buildings, no duplicate party membership.
func _exercise()->void:
	for i in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():break
	if not _check(Party.return_recovery_enabled() and _state.valley_nav.is_ready(),"Recall opt-in and navigation ready"):return
	_state.skip_awakening_guide()
	_state.bandit_grace_remaining=10000
	_state.time_of_day=10.0
	_state.current_phase=_state.get_schedule_phase(10.0)
	_state.day_length_seconds=36000
	for key in _state.faction_controllers:
		if int(key)!=0:_state.faction_controllers[key].set_process(false)
	var home:Vector3=_state.ground_for_overhaul(_state.valley_layout.camp_position(0))
	_shoo_ferals(home)
	var fc:Node=_state.faction_controllers[0]
	var fire:Node3D=fc.spawn_building("CAMPFIRE",home)
	var hut:Node3D=fc.spawn_building("SLEEPING_HUT",_state.ground_for_overhaul(home+Vector3.LEFT*10))
	_state.factions[0].is_founded=true
	_state.factions[0].camp_position=home
	_place(_leader,home+Vector3.BACK*26)
	_pc.set_first_person(false)
	var a:Node3D=fc.spawn_colonist(_state.ground_for_overhaul(home+Vector3.BACK*24+Vector3.LEFT*2),Data.Lineage.CRAG_BORN,0,Data.Role.FORAGER,false,false,false,"Recall QA")
	var b:Node3D=fc.spawn_colonist(_state.ground_for_overhaul(home+Vector3.BACK*24+Vector3.RIGHT*2),Data.Lineage.CRAG_BORN,1,Data.Role.FORAGER,false,false,false,"Return QA")
	await _steps(10)
	_check(Housing.assign_bed(_state,a) and Housing.assign_bed(_state,b),"Two real assigned bed claims")
	var a_id:int=a.unit_id
	var b_id:int=b.unit_id
	_check(Party.invite(_state,a) and Party.invite(_state,b),"Two original residents join")
	var order_a:int=a.personal_party_order
	var order_b:int=b.personal_party_order
	var before_a:Array=_identity(a)
	_check(Party.send_home(_state,a) and Party.send_home(_state,b),"Both leave party toward real homes")
	_check(not Party.recall(_state,a),"Recall unavailable while home is valid")
	await _steps(10)
	hut._destroy(1)
	fire._destroy(1)
	await _steps(20)
	_check(Party.blocked_return(_state,a) and Party.blocked_return(_state,b) and _ids()==[a_id,b_id],"Lost home and last fire block both returns, roster remains")
	_check(not _state.assign_player_role(a,Data.Role.HUNTER),"No job handoff while blocked")
	var id_before:=_identity(a)
	_check(_state.save_game("user://blocked_party_return.json"),"Save both blocked native return records")
	_unmount();await process_frame;_mount();await process_frame
	if not _check(_state.load_game("user://blocked_party_return.json"),"Cold load blocked party return"):return
	for i in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():break
	_state.bandit_grace_remaining=10000
	_leader=_state.get_faction_leader(0)
	a=_by_id(a_id)
	b=_by_id(b_id)
	if not _check(is_instance_valid(a) and is_instance_valid(b) and Party.blocked_return(_state,a) and Party.blocked_return(_state,b) and _identity(a)==id_before,"Same residents, possessions and blocked duty after reload"):return
	_place(_leader,a.global_position+Vector3.BACK*12)
	_state.hud_controller.inspect_unit(a)
	await _steps(15)
	var inspector:Node=_state.hud_controller._inspector_panel
	_check(inspector._insp_status.text.contains("No home available") and inspector._party_button.text=="Recall to party" and not inspector._party_button.disabled,"Inspector explains blocked return and presents recall")
	await _shot("p1-recall-blocked")
	_click(inspector._party_button)
	await _steps(10)
	_check(Party.assigned(a) and not a.personal_party_returning and a.personal_party_order==order_a and _ids()==[a_id,b_id],"Actual recall retains same actor and party slot")
	_state.hud_controller._close_inspector()
	var initial:Vector3=a.global_position
	for i in 900:
		await physics_frame
		if _flat(a.global_position,_leader.global_position)<7:break
	_check(_flat(a.global_position,initial)>3 and _flat(a.global_position,_leader.global_position)<8 and not _state.assign_player_role(a,Data.Role.HUNTER),"Recalled actor genuinely follows again and retains duty")
	fc=_state.faction_controllers[0]
	var new_fire:Node3D=fc.spawn_building("CAMPFIRE",_state.ground_for_overhaul(home+Vector3.RIGHT*10))
	_check(Party.home(_state,b)==new_fire and b.personal_party_order==order_b and b.personal_party_returning and not Party.blocked_return(_state,b),"Rebuilt hearth automatically unblocks the original returning resident")
	for i in 1500:
		await physics_frame
		if not Party.assigned(b):break
	_check(not Party.assigned(b) and _flat(b.global_position,new_fire.global_position)<5 and _state.can_assign_player_role(b),"Second resident reaches new hearth before work releases")
	_check(_state.assign_player_role(b,Data.Role.HUNTER) and _ids()==[a_id],"Ordinary role assignment only after physical return")
	_check(_state.save_game(),"Final roster state persists")
