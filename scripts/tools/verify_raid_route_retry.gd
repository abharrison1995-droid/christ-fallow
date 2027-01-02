extends "res://scripts/tools/verify_earthroot_empty_raid.gd"
## Real native path obstruction and recovery; debug footprint is a nav fixture,
## not a claim of rendered wall/collision qualification.

func _watch_group(_max_ticks:int)->void:
	var tg=state.travelling_groups
	var g:Dictionary=tg.groups[seen_group]
	var nav=state.get_overhaul_navigation()
	var opt:bool=tg.review_route_retry_enabled()
	if _arg("--raid-native-cold","")=="1":
		await _cold_held(g)
		return
	var ids:Array=g.live_ids.duplicate()
	for tick in 2400:
		await physics_frame
		if g.finished:break
		if tg.live_members(state,g).any(func(u):return Design.xy(u.global_position).distance_to(Design.xy(g.origin_pos))>28.0):break
	if not _check(not g.finished and g.leg=="out" and not g.raiding_engaged and tg.live_members(state,g).any(func(u):return Design.xy(u.global_position).distance_to(Design.xy(g.origin_pos))>28.0),"Actual outward expedition has left home"):return
	var closure:=Node3D.new()
	board.add_child(closure)
	closure.global_position=g.target_pos
	var revision:int=nav.revision
	nav.register_building_obstacle(closure,"PALISADE_WALL",70.0)
	for tick in 600:
		await physics_frame
		if nav.revision!=revision and nav.idle():break
	if not _check(nav.revision!=revision and not nav.can_traverse(tg.live_members(state,g)[0].global_position,g.target_pos),"Real registered destination obstruction invalidates native route"):return
	# Explicitly request reproof after departure to isolate the failed reply.
	if int(g.route_req_id)>=0:nav.cancel_path(int(g.route_req_id))
	tg._route_trade_from_carrier(state,g)
	_check(int(g.route_req_id)>=0,"Native asynchronous route request begins")
	for tick in 2400:
		await physics_frame
		if g.get("review_route_hold",false) or g.finished:break
	if not _check(g.get("review_route_hold",false) and not g.finished and int(g.route_req_id)<0,"Actual failed native route puts departed group on hold"):return
	var before:float=float(state.daily_report._ensure_faction(home).non_prod_in.food)
	var events:Array=state.get_meta("earthroot_raid_review_events",[])
	var retry_count:int=events.filter(func(e):return e.kind=="raid_route_retry").size()
	var start:Vector3=tg.live_members(state,g)[0].global_position
	await _steps(120)
	_check(events.filter(func(e):return e.kind=="raid_route_retry").size()==retry_count and tg.live_members(state,g)[0].global_position.distance_to(start)<2.5,"No request flood or forward travel during held backoff")
	await _steps(250)
	_check(events.filter(func(e):return e.kind=="raid_route_retry").size()-retry_count in ([1,2] if opt else [0]),"Bounded retry while obstruction persists (legacy remains held)")
	_check(g.get("review_route_hold",false) and g.live_ids==ids and g.cargo.is_empty() and g.return_cargo.is_empty(),"Crew and empty cargo preserved")
	_check(state.save_game() and state.read_campaign_save().has("data"),"Native held-save accepts unchanged group contract")
	var saved:Dictionary=state.read_campaign_save().data.travelling_groups.groups[str(seen_group)]
	_check(saved.get("review_route_hold",false) and not saved.has("review_route_retry_left") and int(saved.route_req_id)==-1,"Held state persisted without transient retry or request ID")
	nav.unregister_building_obstacle(closure);closure.queue_free()
	if not opt:return
	if _arg("--raid-held-truce","")=="1":
		state.begin_truce(home,target)
		_check(g.leg=="back" and not g.get("review_route_hold",false),"Native truce releases held outward leg to return")
	else:
		for tick in 1800:
			await physics_frame
			if not g.get("review_route_hold",false) and int(g.route_req_id)<0:break
		_check(not g.get("review_route_hold",false) and int(g.route_req_id)<0 and events.any(func(e):return e.kind=="raid_route_retry"),"Native reproof after obstruction removed")
		state.begin_truce(home,target)
	for tick in 9000:
		await physics_frame
		if g.finished:break
	_check(g.finished and g.leg=="back","Actual survivors return after withdrawal")
	_check(events.filter(func(e):return e.kind=="raid_empty_actual_return" and int(e.group)==seen_group).size()==1,"Exactly one genuine native return")
	_check(g.cargo.is_empty() and g.return_cargo.is_empty() and is_equal_approx(before,float(state.daily_report._ensure_faction(home).non_prod_in.food)),"No invented returning loot or non-production receipt")
	_check(state.save_game(),"Native final returned group save")

func _cold_held(g:Dictionary)->void:
	var raw:Dictionary=raw_source.travelling_groups.groups[str(seen_group)]
	var loaded:Dictionary=groups_at_load.get(seen_group,{})
	if not _check(raw.get("review_route_hold",false) and loaded.get("review_route_hold",false),"Native cold Continue restores actual held group"):return
	var before:float=float(state.daily_report._ensure_faction(home).non_prod_in.food)
	for tick in 1800:
		await physics_frame
		if not g.get("review_route_hold",false) and int(g.route_req_id)<0:break
	_check(not g.get("review_route_hold",false) and int(g.route_req_id)<0 and state.get_meta("earthroot_raid_review_events",[]).any(func(e):return e.kind=="raid_route_retry"),"Cold held route re-proven using actual loaded navigation")
	state.begin_truce(home,target)
	for tick in 9000:
		await physics_frame
		if g.finished:break
	_check(g.finished and g.leg=="back" and state.get_meta("earthroot_raid_review_events",[]).filter(func(e):return e.kind=="raid_empty_actual_return" and int(e.group)==seen_group).size()==1,"Cold original group physically returns once")
	_check(g.cargo.is_empty() and g.return_cargo.is_empty() and is_equal_approx(before,float(state.daily_report._ensure_faction(home).non_prod_in.food)),"No cold refund or phantom return credit")
	_check(state.save_game(),"Native cold recovery terminal save")
