extends "res://scripts/tools/verify_personal_party_review.gd"
const Gear=preload("res://scripts/core/party_gear_review.gd")

func _exercise()->void:
	for i in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():break
	_state.skip_awakening_guide();_state.bandit_grace_remaining=10000;_state.time_of_day=10.0;_state.day_length_seconds=36000
	for key in _state.faction_controllers:
		if int(key)!=0:_state.faction_controllers[key].set_process(false)
	var home:Vector3=_state.ground_for_overhaul(_state.valley_layout.camp_position(0))
	var fc:Node=_state.faction_controllers[0]
	fc.spawn_building("CAMPFIRE",home)
	fc.spawn_building("SLEEPING_HUT",_state.ground_for_overhaul(home+Vector3.LEFT*10))
	_state.factions[0].is_founded=true;_state.factions[0].camp_position=home
	_place(_leader,home+Vector3.BACK*3)
	var hud:Control=_state.hud_controller;hud.activate_campaign();_pc.set_first_person(false)
	var enabled:bool="--whole-day-accessible-return-review" in OS.get_cmdline_user_args()
	var prefs:Node=root.get_node("Preferences")
	_key(int(prefs.get_keybind("world_map")));await _steps(8)
	var map:Control=hud._world_map
	if not _check(map.visible,"Actual world map opened from normal binding"):return
	_check(is_instance_valid(map._map_radar_range)==enabled,"Map-only focusable radar control gated")
	if enabled:
		var btn:Button=map._map_radar_range
		var original:float=float(prefs.get_value("radar_range_m"))
		var route:Variant=hud.get_world_waypoint()
		# Traverse standard keyboard focus; no directly grabbing the target button.
		for i in 40:
			if root.gui_get_focus_owner()==btn:break
			_key(KEY_TAB);await _steps(2)
		_check(map.visible and root.gui_get_focus_owner()==btn,"Tab reaches map radar control without exiting map")
		_key(KEY_ENTER);await _steps(4)
		_check(float(prefs.get_value("radar_range_m"))!=original and hud.get_world_waypoint()==route,"Keyboard changes radar range only")
		_check(root.gui_get_focus_owner()==btn,"Range remains keyboard focused")
		root.size=Vector2i(1280,720);prefs.set_value("ui_scale",1.1);await _steps(10)
		_check(root.get_visible_rect().encloses(btn.get_global_rect()),"Large UI range button fits viewport")
		await _shot("q7-map-range")
	_key(KEY_ESCAPE);await _steps(4)
	_check(not map.visible,"Escape exits map without world action")
	root.size=Vector2i(1600,900);prefs.set_value("ui_scale",1.0)
	var members:Array=[]
	for i in 3:
		var u:Node=fc.spawn_colonist(_state.ground_for_overhaul(home+Vector3.BACK*4+Vector3.RIGHT*float(i-1)*2),Data.Lineage.CRAG_BORN,i%2,Data.Role.FORAGER,false,false,false,"Focus QA %d"%i)
		members.append(u);await _steps(2);_check(Party.invite(_state,u),"Actual member invited "+str(i))
	await create_timer(0.5).timeout
	hud.toggle_drawer("PARTY");await _steps(6)
	var drawer:Control=hud._drawer_views.get("PARTY")
	if not _check(is_instance_valid(drawer) and drawer._ids.size()==3,"Actual three-member drawer"):return
	var uid:int=int(members[2].unit_id)
	var action:Button=drawer._rows[uid].action
	action.grab_focus();_key(KEY_ENTER);await _steps(5)
	var inspector:Control=hud._inspector_panel
	_check(inspector._inspected_unit==members[2],"Third member inspected by keyboard")
	if enabled:
		_check(inspector._header_close.text=="Back" and "Back to personal party" in inspector._header_close.tooltip_text and root.gui_get_focus_owner()==inspector._header_close,"Explicit accessible return control")
		await _shot("q7-back-to-party")
		_key(KEY_ENTER);await _steps(8)
		_check(hud._active_tab=="PARTY" and root.gui_get_focus_owner()==drawer._rows[uid].action,"Back returns exact stable member focus")
		_key(KEY_ENTER);await _steps(5)
		_check(inspector._inspected_unit==members[2],"Repeated keyboard inspect exact member")
		_key(KEY_ESCAPE);await _steps(8)
		_check(hud._active_tab=="PARTY" and root.gui_get_focus_owner()==drawer._rows[uid].action,"Escape returns to same member")
		_key(KEY_ESCAPE);await _steps(5)
		_check(hud._active_tab=="" and not inspector.visible,"Second Escape closes roster")
		# Test explicitly removed member through native home return (not kill).
		hud.toggle_drawer("PARTY");await _steps(5)
		drawer._rows[uid].action.grab_focus();_key(KEY_ENTER);await _steps(5)
		_check(Party.send_home(_state,members[2]),"Native member begins home return while inspected")
		for i in 1800:
			await physics_frame
			if not uid in _ids():break
		_check(not uid in _ids(),"Returning resident actually removed from party")
		_key(KEY_ESCAPE);await _steps(10)
		_check(hud._active_tab=="PARTY" and not drawer._rows.has(uid) and root.gui_get_focus_owner()==hud._drawer_close,"Missing member falls back to Close, no wrong person")
		var dead_id:int=int(members[1].unit_id)
		drawer._rows[dead_id].action.grab_focus();_key(KEY_ENTER);await _steps(5)
		_check(inspector._inspected_unit==members[1],"Second actual resident inspected")
		members[1]._die(null,-3)
		await create_timer(1.0).timeout
		_check(not dead_id in _ids() and not inspector.visible and hud._active_tab=="PARTY","Native permanent death closes inspector and returns surviving roster")
		_check(root.gui_get_focus_owner()==hud._drawer_close and not drawer._rows.has(dead_id),"Death restores safe Close focus, not a different member")
	else:
		_check(inspector._header_close.text=="Close","Legacy inspector remains unchanged")
		_key(KEY_ESCAPE);await _steps(5)
		_check(hud._active_tab=="" and not inspector.visible,"Legacy close returns to world")
