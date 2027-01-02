extends "res://scripts/tools/verify_earthroot_broken_haul.gd"
## Native injured cold cargo, staged real residents and navigation obstruction.
func _cold_pre(raw:Dictionary)->void:
	if not _check(raw.has("earthroot_hunt_review") and state.has_meta("earthroot_hunt_review"),"Actual previously injured native raw cargo restored"):return
	hunt=state.get_meta("earthroot_hunt_review");hunt.auto_mode=false
	var original:Dictionary=JSON.parse_string(raw.earthroot_hunt_review.ledger).claims[0]
	var row:Dictionary=hunt.rows.values()[0]
	var fid:int=row.owner
	var at:Vector3=row.position
	if not _check(original.state=="acquired" and row.phase=="pickup" and row.carriers.is_empty() and int(row.required)==2 and hunt.raw_approach_review_enabled(row),"Original acquired boar requires two carriers and route proof"):return
	var nav=state.get_overhaul_navigation()
	var native_ids:Array=row.party.duplicate()
	var others:Array=state.get_faction_units(fid,true).filter(func(u):return not u.is_leader and not u.is_child and not u.is_dead and not u.is_wounded and int(u.unit_id) not in native_ids and u.role==GameData.Role.FORAGER)
	if not _check(others.size()>=2,"Actual two ordinary resident alternatives"):return
	var near:Node3D=others[0]
	var chosen:Array=others.filter(func(u):return int(u.unit_id)==int(_arg("--alternate-worker","232")))
	if not _check(chosen.size()==1,"Exact second native alternate identity"):return
	var far:Node3D=chosen[0]
	state.set_manual_pause(true)
	for u in state.get_faction_units(fid,true):
		if not int(u.unit_id) in native_ids and u.role==GameData.Role.HUNTER:
			state.assign_colony_role(u,GameData.Role.FORAGER)
	var near_pos:Vector3=Vector3.INF
	for radius in [12.0,14.0,16.0]:
		for i in 24:
			var a:float=TAU*float(i)/24.0
			var candidate:Vector3=state.ground_for_overhaul(at+Vector3(cos(a),0,sin(a))*radius)
			if candidate.is_finite() and state.world_node.footprint_obstruction(candidate,1.0).is_empty() and nav.can_traverse(candidate,at):
				near_pos=candidate;break
		if near_pos.is_finite():break
	if not _check(near_pos.is_finite(),"Native nearer open fixture position exists"):state.set_manual_pause(false);return
	Harness.place_unit(state,near,near_pos)
	var closure:=Node3D.new();root.add_child(closure);closure.global_position=near_pos
	nav.register_building_obstacle(closure,"PALISADE_WALL",6.5)
	_check(not nav.can_traverse(near_pos,at),"Native blocker prevents near candidate direct approach")
	var far_pos:Vector3=Vector3.INF
	for radius in [19.0,22.0,25.0]:
		for i in 24:
			var a:float=TAU*float(i)/24.0
			var candidate:Vector3=state.ground_for_overhaul(at+Vector3(cos(a),0,sin(a))*radius)
			if candidate.is_finite() and candidate.distance_to(near_pos)>9 and state.world_node.footprint_obstruction(candidate,1.0).is_empty() and nav.can_traverse(candidate,at-Vector3.RIGHT*.55) and nav.can_traverse(candidate,at+Vector3.RIGHT*.55):
				far_pos=candidate;break
		if far_pos.is_finite():break
	if not _check(far_pos.is_finite() and far_pos.distance_to(at)>near_pos.distance_to(at),"Actual farther resident has open paired approach"):state.set_manual_pause(false);return
	Harness.place_unit(state,far,far_pos)
	_check(state.assign_colony_role(near,GameData.Role.HUNTER),"Native assignment of closer alternate")
	near.set_physics_process(false) # Keeps explicitly staged blocked resident at this position.
	state.set_manual_pause(false)
	await _steps(120)
	_check(row.phase=="pickup" and row.carriers.is_empty() and row.position.distance_to(at)<.15 and not hunt.events.any(func(e):return e.kind=="deposited"),"Blocked replacement cannot reserve/solo pickup or generate food")
	_check(not int(near.unit_id) in row.party and not hunt._local_raw_replacement(row,near) and hunt.events.any(func(e):return e.kind=="raw_haul_route_wait"),"Blocked candidate refused, wait reason emitted")
	_check(state.save_game() and state.read_campaign_save().has("data"),"Held paired route state still saves")
	# Enable the reachable second resident, retaining the nearer one as blocked.
	_check(state.assign_colony_role(far,GameData.Role.HUNTER),"Native assignment of farther reachable alternate")
	var cleared:=false
	for tick in 4800:
		await physics_frame
		if not cleared and row.phase=="carried":
			# The fixture blocks the alternate's pickup approach, not the rest of
			# the settlement. Remove it after native group has physically picked up.
			nav.unregister_building_obstacle(closure);closure.queue_free();cleared=true
		if row.phase=="delivered":break
		if tick%600==0: print("RAW APPROACH tick=",tick," phase=",row.phase," carriers=",row.carriers," party=",row.party)
	var picks:Array=hunt.events.filter(func(e):return e.kind=="picked_up")
	_check(picks.size()==1 and picks[0].group.size()==2 and int(far.unit_id) in picks[0].group and not int(near.unit_id) in picks[0].group,"Actual two-person pickup uses reachable alternate, not nearer blocked candidate")
	var deposits:Array=hunt.events.filter(func(e):return e.kind=="deposited")
	var terminal:bool=row.phase=="delivered" and deposits.size()==1 and deposits[0].payload==original.input and deposits[0].credited==original.input
	_check(terminal,"Exact original raw payload delivered once")
	if terminal:_check(hunt.ledger.claim_deposit(row.id,row.site,fid).is_empty(),"No repeat credit")
	else:_check(hunt.ledger.inspect_claim(row.id,row.site,fid).state!="claimed" and deposits.is_empty(),"Nonterminal cargo remains uncredited; no test deposit invoked")
	if not cleared:nav.unregister_building_obstacle(closure);closure.queue_free()
	near.set_physics_process(true)
	_check(state.save_game(),"Native save after actual paired recovery (terminal only if delivered)")
	print("RAW APPROACH CHECKS ",checks," failures=",failures)
