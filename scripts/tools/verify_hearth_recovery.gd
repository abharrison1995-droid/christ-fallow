extends "res://scripts/tools/verify_earthroot_hunt_review.gd"
## Native real harvested station fixture; event/ledger proof and rendered cargo.
func _resume_saved_hunt(raw:Dictionary,mode:String)->void:
	if not _check(raw.has("earthroot_hunt_review") and state.has_meta("earthroot_hunt_review"),"Native cold real hunt coordinator"):return
	hunt=state.get_meta("earthroot_hunt_review")
	var original:Dictionary=JSON.parse_string(raw.earthroot_hunt_review.ledger).claims[0]
	var id:int=original.id
	var row:Dictionary=hunt.rows[id]
	var fid:int=row.owner
	if not _check(hunt.hearth_recovery_enabled() and original.state=="station" and row.phase=="station" and hunt.rows.size()==1,"Same actual raw station claim loaded"):return
	var at:Vector3=row.position
	var prop:Node3D=row.prop
	var fires:Array=state.get_faction_buildings(fid,"CAMPFIRE",true)
	if mode=="cold-missing":
		if not _check(fires.is_empty(),"Actual held save has no completed hearth"):return
	else:
		if not _check(fires.size()==1,"One actual original completed hearth"):return
	_setup_view()
	if mode!="cold-missing":fires[0]._destroy(1)
	for tick in 480:
		await physics_frame
		if not row.get("recovery_hold","").is_empty():break
	_check(row.get("recovery_hold","")=="Rebuild a nearby hearth" and row.phase=="station" and row.position==at and is_instance_valid(prop),"Original raw carcass stays physically where hearth was lost")
	_check(hunt.ledger.inspect_claim(id,row.site,fid).input==original.input and hunt.ledger.preview_deposit(id,row.site,fid).is_empty() and not hunt.events.any(func(e):return e.kind=="deposited"),"No material payable or duplicated without fire")
	await _capture_hunt(at,"Raw cargo held | rebuild a nearby hearth","held-no-hearth")
	_check(state.save_game() and state.read_campaign_save().has("data"),"Missing hearth and actual station claim can be saved")
	if mode=="hold":return
	var nav=state.get_overhaul_navigation()
	var position:=Vector3.INF
	for radius in [15.0,18.0,21.0]:
		for i in 20:
			var angle:float=TAU*float(i)/20.0
			var p:Vector3=state.ground_for_overhaul(at+Vector3(cos(angle),0,sin(angle))*radius)
			if p.is_finite() and state.world_node.footprint_obstruction(p,3.0).is_empty() and nav.can_traverse(at,p):
				position=p;break
		if position.is_finite():break
	if not _check(position.is_finite(),"Real safe distant same-site replacement location"):return
	var fire:Node3D=state.faction_controllers[fid].spawn_building("CAMPFIRE",position)
	for tick in 1800:
		await physics_frame
		if hunt.events.any(func(e):return e.kind=="raw_station_reopened"):break
	_check(hunt.events.any(func(e):return e.kind=="raw_station_reopened") and row.phase in ["pickup","carried"] and is_instance_valid(prop),"Replacement requires original claim re-pickup, no teleport")
	for tick in 4800:
		await physics_frame
		if row.phase=="station" and hunt.events.any(func(e):return e.kind=="raw_hearth"):break
	if not _check(row.phase=="station" and row.position.distance_to(fire.global_position)<8.5 and row.position.distance_to(at)>6.0,"Original carcass physically carried to replacement hearth"):return
	_check(hunt.events.filter(func(e):return e.kind=="picked_up").size()==1 and hunt.ledger.inspect_claim(id,row.site,fid).input==original.input,"Same source and exact original input through actual repickup")
	# Wait until native raw preparation reaches the cooking transition, then block the ring.
	for tick in 900:
		await physics_frame
		if int(row.get("cook_step",0))==1:break
	if not _check(row.phase=="station" and int(row.get("cook_step",0))==1,"Native raw prep completed before spit obstruction"):return
	# Actual native navigation footprint covers the replacement cooking ring.
	var closure:=Node3D.new()
	root.add_child(closure)
	var roast:Node3D=fire.get("_settlement_props").get_node_or_null("roast_spit") if is_instance_valid(fire.get("_settlement_props")) else null
	closure.global_position=roast.global_position if is_instance_valid(roast) else fire.global_position
	nav.register_building_obstacle(closure,"PALISADE_WALL",12.0)
	_check(nav.is_cell_blocked(nav.world_to_cell(closure.global_position)) and nav.is_cell_blocked(nav.world_to_cell(closure.global_position+Vector3.RIGHT*3.4)),"Actual native cooking ring cells blocked")
	for tick in 1800:
		await physics_frame
		if row.get("recovery_hold","")=="Clear a safe preparation or cooking spot" or row.phase=="delivered":break
	_check(row.phase=="station" and row.get("recovery_hold","")=="Clear a safe preparation or cooking spot" and hunt.ledger.preview_deposit(id,row.site,fid).is_empty(),"Blocked prep/spit remains uncredited; waiting reason")
	await _steps(120)
	nav.unregister_building_obstacle(closure);closure.queue_free()
	for tick in 12000:
		await physics_frame
		if row.phase=="delivered":break
		if tick%600==0:print("RECOVERY ",tick," phase=",row.phase," hold=",row.get("recovery_hold","")," pos=",row.position)
	var deposits:Array=hunt.events.filter(func(e):return e.kind=="deposited" and int(e.id)==id)
	_check(row.phase=="delivered" and deposits.size()==1 and deposits[0].payload==original.input and deposits[0].credited==original.input,"Restored visible work and actual store credited same claim exactly once")
	_check(hunt.ledger.claim_deposit(id,row.site,fid).is_empty() and hunt.rows.size()==1 and hunt.serial==int(raw.earthroot_hunt_review.next_source),"No duplicate claim or repeat payout")
	_check(not hunt.ledger.reopen_raw_station(id,row.site,fid),"Terminal claim cannot return to raw pickup")
	_check(state.save_game(),"Native final recovered cargo save")
