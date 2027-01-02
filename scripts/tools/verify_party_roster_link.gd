extends "res://scripts/tools/verify_personal_party_review.gd"
const Gear=preload("res://scripts/core/party_gear_review.gd")
const Orders=preload("res://scripts/core/personal_party_orders.gd")

func _exercise()->void:
	for tick in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():break
	_state.skip_awakening_guide();_state.bandit_grace_remaining=10000;_state.time_of_day=10.0;_state.day_length_seconds=36000
	for key in _state.faction_controllers:
		if int(key)!=0:_state.faction_controllers[key].set_process(false)
	var home:Vector3=_state.ground_for_overhaul(_state.valley_layout.camp_position(0))
	var fc:Node=_state.faction_controllers[0]
	fc.spawn_building("CAMPFIRE",home)
	fc.spawn_building("STORAGE_PIT",_state.ground_for_overhaul(home+Vector3.RIGHT*10))
	var hut:Node3D=fc.spawn_building("SLEEPING_HUT",_state.ground_for_overhaul(home+Vector3.LEFT*10))
	_state.factions[0].is_founded=true;_state.factions[0].camp_position=home
	_place(_leader,home+Vector3.BACK*3)
	_pc.set_first_person(false)
	var hud:Control=_state.hud_controller
	hud.activate_campaign()
	var opt:bool=Party.roster_link_enabled()
	await _steps(20)
	_check(not hud._party_strip_btn.visible,"Empty roster has no strip footprint")
	var members:Array=[]
	for i in 3:
		var u:Node=fc.spawn_colonist(_state.ground_for_overhaul(home+Vector3.BACK*4+Vector3.RIGHT*float(i-1)*2),Data.Lineage.CRAG_BORN,i%2,Data.Role.FORAGER,false,false,false,"Roster QA %d"%i)
		members.append(u)
		await _steps(2)
		_check(Party.invite(_state,u),"Native actual member joins "+str(i))
	var ids:Array=members.map(func(u):return int(u.unit_id))
	await _steps(30)
	_check(_ids()==ids,"Exact original native party IDs")
	var expected:bool=opt or Gear.enabled()
	_check(hud._party_strip_btn.visible==expected,"Strip independently available when roster switch or P4 is enabled")
	if not expected:
		hud.toggle_drawer("PARTY")
		_check(hud._active_tab!="PARTY","Legacy without P4 retains hidden roster")
		return
	_check("Party 3/4" in hud._party_strip_btn.text,"Actual strip member count")
	_click(hud._party_strip_btn);await _steps(8)
	var drawer:Control=hud._drawer_views.get("PARTY")
	if not _check(is_instance_valid(drawer) and hud._active_tab=="PARTY" and drawer._ids==ids,"Actual roster opens with same stable members"):return
	var chosen:Node=members[2]
	var row:Dictionary=drawer._rows[int(chosen.unit_id)]
	_check(row.action.text==("Inspect / equip" if Gear.enabled() else "Inspect member"),"Roster action matches actual gear feature")
	_check("Party equipment issue unavailable" in row.details.text if opt and not Gear.enabled() else not "Party equipment issue unavailable" in row.details.text,"Roster gear state is honest")
	await _shot("q5-roster")
	row.action.grab_focus();_key(KEY_ENTER);await _steps(6)
	var inspector:Control=hud._inspector_panel
	_check(inspector._inspected_unit==chosen and inspector._party_gear_open==Gear.enabled(),"Keyboard inspect selects exact third member; no automatic gear pane without P4")
	_check(inspector._party_tabs.visible==Gear.enabled(),"Special gear tabs individually gated")
	if Gear.enabled():
		_click(inspector._party_orders_tab);await _steps(4)
	_check(inspector._tactic_panel.visible==Orders.enabled(),"Tactical orders separately gated")
	hud._close_inspector();await _steps(3)
	_click(hud._party_strip_btn);await _steps(8)
	drawer=hud._drawer_views.get("PARTY")
	_check(drawer._ids==ids and drawer._rows.has(int(chosen.unit_id)),"Reopen keeps original stable member ordering")
	hud.close_drawer();await _steps(4)
	_pc.set_first_person(true);await _steps(8)
	_check(_pc.is_first_person,"Actual POV switched after closing the modal")
	_check(hud._party_strip_btn.is_visible_in_tree(),"First person retains compact strip")
	root.size=Vector2i(1280,720);root.get_node("Preferences").set_value("ui_scale",1.1);await _steps(10)
	_check(root.get_visible_rect().encloses(hud._party_strip_btn.get_global_rect()),"Compact roster fits 1280x720 large UI")
	hud.close_drawer();await _steps(4)
	# Isolated session predicate probe only, not a live arena load.
	var panels=load("res://scripts/ui/hud_panels.gd")
	var session:String=_state.session_kind
	_state.session_kind=_state.SESSION_CUSTOM_BATTLE
	panels.sync_personal_party_strip(hud)
	hud.toggle_drawer("PARTY")
	_check(not hud._party_strip_btn.visible and hud._active_tab!="PARTY","Custom battle predicate hides and blocks party strip")
	_state.session_kind=session
	panels.sync_personal_party_strip(hud)
	_check(hud._party_strip_btn.visible and _ids()==ids,"Campaign predicate restores same roster, no state loss")
	for u in members:_check(Party.send_home(_state,u),"Actual member begins normal home return")
	for tick in 1800:
		await physics_frame
		if _ids().is_empty():break
	_check(_ids().is_empty(),"Native party returned within bounded travel time")
	# HUD refreshes every 0.35 seconds independently of physics.
	await create_timer(0.8).timeout
	for u in Party.members(_state):print("RETURN HOLD id=",u.unit_id," pos=",u.global_position," home=",u.home_hut_pos," role=",u.role," meta=",u.get_meta("personal_party_duty",null))
	_check(_ids().is_empty() and not hud._party_strip_btn.visible,"Native home returns empty roster and hide strip")
	_check(_state.save_game(),"Native party continuity save")
