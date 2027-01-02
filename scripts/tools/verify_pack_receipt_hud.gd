extends "res://scripts/tools/verify_personal_party_review.gd"

func _gather(id:String)->bool:
	var node:Node3D=_node(id)
	if not _check(is_instance_valid(node),"Actual authored pickup "+id):return false
	_shoo_ferals(node.global_position)
	_place(_leader,node.global_position+Vector3.BACK*1.5)
	await _steps(5)
	var target:Dictionary=_pc.PlayerInteraction.get_active_interact_target(_pc)
	if not _check(target.get("target")==node and target.get("kind")=="gather","Exact native Gather target "+id):return false
	var pack=_state.chieftain_inventory
	var before:float=pack.material_load()
	_key(KEY_E);await _steps(4)
	return _check(pack.material_load()>before,"Actual pickup credited to personal Pack "+id)

func _exercise()->void:
	for i in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():break
	_state.skip_awakening_guide();_state.bandit_grace_remaining=10000;_state.time_of_day=10.0;_state.day_length_seconds=36000
	for key in _state.faction_controllers:
		if int(key)!=0:_state.faction_controllers[key].set_process(false)
	var hud:Control=_state.hud_controller;hud.activate_campaign();_pc.set_first_person(false)
	var enabled:bool="--whole-day-pack-receipt-review" in OS.get_cmdline_user_args()
	# Initial placement/staging only; actual gifts use native Interact.
	var stock:Dictionary=_state.factions[0].resources.duplicate(true)
	if not await _gather("pn:2"):return
	_check(hud._latest_event.text.begins_with("Pack: ")==enabled,"Real routine receipt opt-in only")
	await _steps(32)
	if not await _gather("pn:5"):return
	_check(_state.chieftain_inventory.material_load()==8.0 and _state.factions[0].resources==stock,"Two genuine native pickups remain exact 8 Pack, no direct stores")
	if enabled:
		_check(hud._pack_receipt_totals.get("wood",0)==4.0 and hud._pack_receipt_totals.get("stone",0)==4.0 and "+4 Wood" in hud._latest_event.text and "+4 Stone" in hud._latest_event.text,"One grouped quiet line, correct exact resources")
		_check(not hud._prev_event.visible,"Collapsed grouped receipt has no duplicate previous line")
	else:_check(hud._pack_receipt_totals.is_empty(),"Flag-off receipts unchanged")
	await _shot("q9-pack-third")
	await _steps(38)
	_state.push_log("QA danger: keep your guard up.","danger")
	if not await _gather("pn:26"):return
	_check(_state.chieftain_inventory.material_load()==12.0,"Third actual native pickup remains credited")
	if enabled:_check("QA danger" in hud._latest_event.text and hud._pack_receipt_totals.is_empty(),"Urgent danger retains display over routine gain")
	_check("QA danger" in hud._log_box.get_parsed_text() and "Gathered" in hud._log_box.get_parsed_text(),"Full original event history retained")
	await _steps(240)
	_pc.set_first_person(true)
	root.size=Vector2i(1280,720);root.get_node("Preferences").set_value("ui_scale",1.1)
	await _steps(10)
	_check(_pc.is_first_person,"Actual first-person viewpoint")
	_check(root.get_visible_rect().encloses(hud._event_panel.get_global_rect()),"Compact event panel fits large small UI")
	# Use a separate uncollected real resource declared by native source.
	var fourth:String=""
	for n:Node3D in _state.world_node.player_nodes():
		var id:String=str(n.get_meta("player_node_id",""))
		if id in ["pn:2","pn:5","pn:26"]:continue
		if _pc.PlayerInteraction.can_harvest_node(_pc,n):
			fourth=id;break
	if not _check(not fourth.is_empty(),"Fourth eligible native pickup"):return
	if not await _gather(fourth):return
	_check(hud._latest_event.text.begins_with("Pack: ")==enabled,"First-person actual receipt obeys flag")
	await _shot("q9-pack-first-1280")
	_check(_state.save_game(),"Actual native saved Pack; visual receipt is ephemeral")
