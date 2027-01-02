extends "res://scripts/tools/verify_earthroot_hunt_review.gd"
const Pen=preload("res://scripts/core/modular_pen_review.gd")
## Actual M3 closed-pen route with a debug-staged hearth inside, not a build permission test.
func _resume_saved_hunt(raw:Dictionary,mode:String)->void:
	if not _check(state.has_meta("earthroot_hunt_review") and raw.has("earthroot_hunt_review"),"Actual native raw station loaded"):return
	hunt=state.get_meta("earthroot_hunt_review")
	var original:Dictionary=JSON.parse_string(raw.earthroot_hunt_review.ledger).claims[0]
	var row:Dictionary=hunt.rows[int(original.id)]
	var at:Vector3=row.position
	var fid:int=row.owner
	if not _check(hunt.hearth_route_review_enabled() and Pen.enabled() and row.phase=="station","Opt-in same original raw claim and native modular pens"):return
	var fc:Node=state.faction_controllers[fid]
	var nav=state.get_overhaul_navigation()
	var pen:Node3D
	var near:Node3D
	_setup_view()
	if mode=="two-hearth-cold":
		var pens:Array=state.get_faction_buildings(fid,"ANIMAL_PEN",true)
		var fires:Array=state.get_faction_buildings(fid,"CAMPFIRE",true)
		for p in pens:
			for fire in fires:
				if Pen.contains(p,fire.global_position) and Pen.applies(p):pen=p;near=fire;break
			if is_instance_valid(pen):break
		if not _check(is_instance_valid(pen) and is_instance_valid(near),"Actual native cold Continue restored closed pen and blocked hearth"):return
	else:
		var center:=Vector3.INF
		for radius in [18.0,22.0,26.0,30.0]:
			for i in 24:
				var angle:float=TAU*float(i)/24.0
				var pos:Vector3=state.ground_for_overhaul(at+Vector3(cos(angle),0,sin(angle))*radius)
				if pos.is_finite() and state.world_node.footprint_obstruction(pos,9.0).is_empty() and nav.can_traverse(at,pos):
					center=pos;break
			if center.is_finite():break
		if not _check(center.is_finite(),"Actual local pen enclosure site available"):return
		state.set_manual_pause(true)
		for fire in state.get_faction_buildings(fid,"CAMPFIRE",true):fire._destroy(1)
		var dir:Vector3=(at-center).normalized()
		pen=fc.spawn_building("ANIMAL_PEN",center,atan2(dir.x,dir.z),true)
		near=fc.spawn_building("CAMPFIRE",center)
		state.set_manual_pause(false)
	if not _check(Pen.applies(pen) and not pen.pen_review_gate_open and Pen.crosses(pen,at,near.global_position) and not nav.can_traverse(at,near.global_position),"Actual closed native pen blocks direct ground access to nearer hearth"):return
	for tick in 480:
		await physics_frame
		if row.get("recovery_hold","")=="Clear a reachable hearth route":break
	_check(row.phase=="station" and row.position.distance_to(at)<.15 and row.get("recovery_hold","")=="Clear a reachable hearth route" and hunt.ledger.preview_deposit(row.id,row.site,fid).is_empty(),"Closed only hearth holds original raw carcass without credit")
	await _capture_hunt(at,"Closed pen | original raw cargo held","closed-pen-raw")
	_check(state.save_game() and state.read_campaign_save().has("data"),"Native held cargo and closed pen save accepted")
	if mode=="hold":return
	var far:Node3D=null
	var far_pos:=Vector3.INF
	var tries:int=0
	state.set_manual_pause(true)
	for radius in [near.global_position.distance_to(at)+5.0,near.global_position.distance_to(at)+9.0,near.global_position.distance_to(at)+13.0,42.0,48.0]:
		if radius>=54.0:continue
		for i in 32:
			var angle:float=TAU*float(i)/32.0
			var pos:Vector3=state.ground_for_overhaul(at+Vector3(cos(angle),0,sin(angle))*radius)
			if not pos.is_finite() or Pen.contains(pen,pos,8.5) or not state.world_node.footprint_obstruction(pos,8.5).is_empty() or not nav.can_traverse(at,pos):continue
			var candidate:Node3D=fc.spawn_building("CAMPFIRE",pos)
			tries+=1
			var prep:Vector3=hunt._prep_site(candidate,at)
			var cook:Dictionary=hunt._cook_site(candidate,prep,prep) if prep.is_finite() else {"position":Vector3.INF}
			print("HEARTH FIXTURE preflight candidate=",pos," prep=",prep," cook=",cook.position)
			if prep.is_finite() and (cook.position as Vector3).is_finite():
				far=candidate;far_pos=pos;break
			candidate._destroy(1)
			if tries>=6:break
		if is_instance_valid(far) or tries>=6:break
	state.set_manual_pause(false)
	if not _check(is_instance_valid(far) and far_pos.distance_to(at)>near.global_position.distance_to(at),"Farther same-site hearth has proven actual prep and spit approach, not just center"):return
	for tick in 1800:
		await physics_frame
		if hunt.events.any(func(e):return e.kind=="raw_station_reopened"):break
	_check(hunt.events.any(func(e):return e.kind=="raw_hearth_route_proven" and str(e.hearth)==str(far.global_position)) and not pen.pen_review_gate_open,"Route selector deliberately chooses farther usable fire, near gate remains closed")
	for tick in 4200:
		await physics_frame
		if row.phase=="delivered":break
		if tick%600==0:print("HEARTH ROUTE ",tick," ",row.phase," hold=",row.get("recovery_hold",""))
	var deposits:Array=hunt.events.filter(func(e):return e.kind=="deposited" and int(e.id)==int(row.id))
	var terminal:bool=row.phase=="delivered" and deposits.size()==1 and deposits[0].payload==original.input and deposits[0].credited==original.input
	_check(terminal,"Actual carriage to farther fire, native processing and one store credit")
	if terminal:_check(hunt.ledger.claim_deposit(row.id,row.site,fid).is_empty(),"No repeat deposit")
	_check(state.save_game(),"Native final save, terminal only if real delivery")
