extends "res://scripts/tools/capital_city_sandbox.gd"
## Only a development SceneTree. The ordinary campaign never invokes this.
const Regional = preload("res://scripts/tools/regional_capital_layout.gd")
const Style = preload("res://scripts/core/building_dressing.gd")
const Paving = preload("res://scripts/tools/capital_connected_paving.gd")
const Defence = preload("res://scripts/tools/capital_fortification_review.gd")
const District = preload("res://scripts/tools/regional_home_district.gd")
const Families = preload("res://scripts/core/generations_system.gd")
var region_id: String
var profile: Dictionary
var anchor_data: Dictionary
var yaw := 0.0
var camera_variant := ""
var defence_nodes: Dictionary = {}


func _run() -> void:
	out=_arg("--out-dir","")
	region_id=_arg("--region","home")
	mode="regional preview"
	camera_variant=_arg("--camera-variant","default")
	population=30
	if not _check(not out.is_empty() and Harness.isolated_user_data() and Regional.PROFILES.has(region_id),"Isolated regional preview options"):
		quit(1)
		return
	profile=Regional.PROFILES[region_id]
	seed(SEED)
	state=root.get_node("GameState")
	if _arg("--review-labels","0")=="1":state.set_meta("capital_review_labels",true)
	housing=load("res://scripts/core/housing_system.gd")
	routines=load("res://scripts/entities/unit_ai_routines.gd")
	carry=load("res://scripts/entities/carry_load.gd")
	root.add_child(load("res://scenes/main.tscn").instantiate())
	await process_frame
	if not _check(state.start_new_campaign("Preview Chief", "Regional Review", int(profile.lineage),"crown_ridges",true,SEED),"Actual seeded campaign, selected native lineage"):
		quit(1)
		return
	for i in 1600:
		await process_frame
		if state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():
			break
	if not _check(state.valley_nav.is_ready(),"Actual terrain navigation ready"):
		quit(1)
		return
	state.skip_awakening_guide()
	state.bandit_grace_remaining=10000.0
	for key in state.faction_controllers:
		if int(key)!=0:
			state.faction_controllers[key].set_process(false)
	var wild:Script=load("res://scripts/core/wild_bands.gd")
	_check(wild.native_lineage(region_id,Data.Lineage.CRAG_BORN)==int(profile.lineage),"Native regional lineage from WildBands; home uses chosen example")
	anchor_data=Regional.anchor(state,region_id,camera_variant=="shore",_arg("--defence-anchor","0")=="1",_arg("--household-flat-anchor","0")=="1")
	centre=anchor_data.centre
	yaw=anchor_data.yaw
	if not _check(centre!=Vector3.INF and state.valley_layout.source.region_at(Design.xy(centre))==region_id,"Dry provisional anchor is inside correct region"):
		print("ANCHOR ",anchor_data)
		quit(1)
		return
	print("REGIONAL ANCHOR ",region_id," ",centre," yaw=",yaw," candidates=",anchor_data.candidates," score=",anchor_data.score)
	var leader:Node3D=state.get_faction_leader(0)
	leader.global_position=state.ground_for_overhaul(centre+Regional.rot(Vector2(4,4),yaw))
	state.spatial_index.update_unit(leader)
	# Stream actual terrain in new region before building.
	for i in 180:
		await process_frame
		if i%15==0 and is_instance_valid(state.world_node._terrain):
			state.world_node._terrain.stream(leader.global_position,leader.global_position)
	city=Regional.build(state,region_id,centre,yaw,camera_variant=="shore")
	city.region=region_id
	city.camera_variant=camera_variant
	city.profile=profile.duplicate(true)
	city.anchor=centre
	city.anchor_candidates=anchor_data.candidates
	city.anchor_score=anchor_data.score
	city.defence_anchor_estimated_gaps=anchor_data.get("defence_anchor_estimated_gaps",-1)
	city.defensible_anchor=anchor_data.get("defensible",false)
	city.actual_lineage_key=Style.lineage_key(int(profile.lineage))
	state.factions[0]["camp_position"]=centre
	for row in city.buildings:
		if row.id=="hearth":state.factions[0]["camp_position"]=row.pos
	state.factions[0]["is_founded"]=true
	state.factions[0]["level"]=3
	state.factions[0]["tech_tier"]=1
	for k in ["food","wood","stone","flint","hide","bone","fiber"]:
		state.add_resource(0,k,500.0 if k=="food" else 20.0 if k in ["stone","flint"] else 100.0)
	var preview:=Node3D.new()
	preview.name="RegionalCapitalReview"
	root.add_child(preview)
	city.art=Regional.review_art(state,region_id,centre,yaw,city,preview)
	var home_review:bool=housing.review_enabled(state)
	if home_review:
		var extra_houses:=clampi(int(_arg("--growth-extra-homes","0")),0,8)
		city.homes=District.extend_homes(state,city,region_id,centre,yaw,population,extra_houses)
		_check(city.homes.actual>=city.homes.target,"Native family dwelling extension "+str(city.homes))
	_spawn_residents()
	if _arg("--fortify","0")=="1":
		defence_nodes=Defence.fit_ring(state,region_id,centre,yaw,city,clampi(int(_arg("--defence-tier","2")),1,3))
		city.defence=defence_nodes.result
		print("DEFENCE gates=",city.defence.gate_count," towers=",city.defence.tower_count," pieces=",city.defence.records.size()," gaps=",city.defence.gaps)
		_check(city.defence.gate_count==2 and city.defence.tower_count==2,"Two native gates and two tower posts")
		_check(city.defence.gaps.is_empty(),"Terrain-fitted closed wall perimeter")
		_check(city.defence.records.all(func(rec):return rec.art.ok) and city.defence.existing_towers.all(func(rec):return rec.art.ok and rec.ladder_pad_ok),"Exact approved staged art and tier-local HP; original tower access")
		_check(city.defence.gate_checks.all(func(g):return g.walkable),"Native gate spans traverse")
		_check(city.defence.wall_checks.all(func(w):return w.blocked),"Native wall midpoints block traversal")
		_check(city.defence.seams.failed.is_empty(),"Native perimeter seams block traversal: "+str(city.defence.seams.failed))
	city["capital_civic_polish"]=_arg("--capital-civic-polish","0")=="1"
	city.paving=Paving.build(state,region_id,centre,yaw,city,preview)
	if city.capital_civic_polish:
		var reserve:Script=load("res://scripts/tools/capital_growth_plots.gd")
		city.growth_plots=reserve.find_plots(state,city,region_id,centre,yaw)
		_check(city.growth_plots.size()>=2,"Two or more real dry reserve housing plots: "+str(city.growth_plots))
		_check(city.paving.get("civic_polish_cells",0)>0,"Connected capital civic surface enlarged")
	if city.capital_civic_polish and _arg("--capital-civic-landmarks","0")=="1":
		var landmarks:Script=load("res://scripts/tools/capital_civic_landmarks.gd")
		city.civic_landmarks=landmarks.build(state,region_id,centre,yaw,city,preview)
		_check(city.civic_landmarks.placed.size()>=2,"Two or more safe regional civic landmarks: "+str(city.civic_landmarks))
	var segments:int=city.paving.connected_cells
	city.through_lane={"length":0.0,"points":[],"validated":city.paving.failed.is_empty()}
	print("PAVING cells=",segments," approaches=",city.paving.approaches.size()," failed=",city.paving.failed," edges=",city.paving.native_edges)
	_check(city.art.failures.is_empty() and city.art.placed.size()==city.art.expected,"Exact approved capital review art placed, markers validated: "+str(city.art.failures))
	_check(city.through_lane.validated,"Connected native-checked paving approaches: "+str(city.paving.failed))
	_check(city.missed.is_empty(),"All regional programme buildings fitted: "+str(city.missed))
	_check(city.buildings.all(func(b):return state.valley_layout.source.region_at(Design.xy(b.pos))==region_id),"Every building is inside its authored region")
	if home_review:
		await _steps(30)
		var usable:=District.usable_capacity(state)
		city.homes["usable_places"]=usable
		_check(usable>=population+6,"Physically usable beds with six spare growth places: %d"%usable)
		if city.capital_civic_polish:
			_check(usable>=54,"45 future residents plus nine usable spare places: %d"%usable)
		var people:Array=state.get_faction_units(0,true).filter(func(u):return not u.is_leader and not u.is_child)
		people.sort_custom(func(a,b):return int(a.unit_id)<int(b.unit_id))
		for i in range(0,mini(12,people.size()-1),2):
			Families.bond_partners(state,people[i],people[i+1])
			_check(people[i].home_hut_pos!=Vector3.ZERO and people[i].home_hut_pos==people[i+1].home_hut_pos,"Pair shares native dwelling")
	else:
		_check(state.get_faction_buildings(0,"SLEEPING_HUT",true).size()==8,"Eight sleeping huts / 32 beds")
	var types:Dictionary={}
	for node in city.fixtures:types[node.type]=true
	_check(types.size()==4 and city.fixtures.size()>=6,"Actual food, lumber, stone and flint facilities")
	_check(segments>=50,"Continuous regional paving cells")
	_check(state.get_faction_units(0,true).size()==30,"30 starting residents")
	_check(state.get_faction_units(0,true).all(func(u):return u.lineage==int(profile.lineage)),"Resident lineage and adopted style retained")
	var slots:Dictionary={}
	for u in state.get_faction_units(0,true):
		if housing.assign_bed(state,u):
			slots[str(u.home_hut_pos)+":"+str(u.bed_slot_index)]=true
	_check(slots.size()==30,"30 unique native bed assignments")
	_check(city.rally!=Vector3.INF,"Clear native rally point")
	craft_ok=state.faction_controllers[0].queue_craft("spears")
	_check(craft_ok,"Actual crafting-pit order queued")
	before_stock=state.factions[0]["resources"].duplicate(true)
	state.time_of_day=10.0
	state.current_phase=state.get_schedule_phase(state.time_of_day)
	state.day_length_seconds=Data.DAY_LENGTH_SECONDS
	_setup_camera(preview)
	if is_instance_valid(camera):
		camera.global_position=centre+Regional.rot(Vector2(-37,22) if camera_variant=="shore" else Vector2(28,-30) if camera_variant=="clear" else Vector2(30,34),yaw)+Vector3.UP*(35 if camera_variant=="clear" else 28)
		camera.look_at(centre+Vector3.UP)
		camera.fov=55.0
	for i in 1500:
		await process_frame
		if i==180:_rally()
		if i==900:state.combat_command_system.issue_player_order(Data.SquadOrder.GUARD_BASE)
		if i%30==0:samples.append(_observe())
		if i>=1260 and i%2==0 and is_instance_valid(camera):
			await RenderingServer.frame_post_draw
			_capture("city")
	_check(participants.gather.size()>0 and participants.haul.size()>0 and participants.delivery.size()>0,"Observed native gather, haul and set-down")
	_check(participants.train.size()>0 and rally_sent and rally_result.is_empty() and participants.rally.size()>0,"Native training and rally participation")
	if not state.factions[0]["craft_queue"].is_empty():
		var pit:Node3D=state.get_faction_buildings(0,"CRAFTING_PIT",true)[0]
		for u in state.get_faction_units(0,true):
			if u.role==Data.Role.BUILDER_CRAFTER:
				print("CRAFT diagnostic distance=",u.global_position.distance_to(pit.global_position)," worktimer=",u._work_timer," at=",u.global_position," pit=",pit.global_position)
	_check(state.factions[0]["craft_queue"].is_empty(),"Crafting queue completed")
	if is_instance_valid(camera) and city.has("defence"):
		var size:Vector2=city.defence.size
		var span:=maxf(size.x,size.y)
		camera.global_position=centre+Regional.rot(Vector2(span*.8,span*1.15),yaw)+Vector3.UP*(span*1.85)
		camera.look_at(centre)
		camera.fov=62.0
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("overview.jpg"),.94)
	state.time_of_day=19.2
	state.current_phase=state.get_schedule_phase(state.time_of_day)
	if is_instance_valid(camera):
		camera.global_position=centre+Regional.rot(Vector2(-22,-14) if camera_variant=="shore" else Vector2(17,-20) if camera_variant=="clear" else Vector2(-17,23),yaw)+Vector3.UP*(24 if camera_variant=="clear" else 15 if camera_variant=="shore" else 13)
		camera.look_at(centre+Vector3.UP)
		camera.fov=55.0
	for i in 1020:
		await process_frame
		if i%30==0:samples.append(_observe())
		if i>=900 and i%2==0 and is_instance_valid(camera):
			await RenderingServer.frame_post_draw
			_capture("city")
	_check(participants.social.size()>0,"Staged evening produced actual seat/talk/eat routine")
	_check(state.get_faction_units(0,true).size()==30,"No lost or changed residents in preview")
	_check(camera==null or capture_index==180,"Matched 180-frame rendered review")
	if _arg("--guard-probe","0")=="1" and not defence_nodes.is_empty() and defence_nodes.towers.size()>0:
		var probe:Script=load("res://scripts/tools/capital_watchtower_probe.gd")
		if probe!=null:
			city.guard_probe=await probe.run(self,state,defence_nodes.towers[0],camera,out)
			if city.guard_probe.is_empty():_check(false,"Guard probe returned no result")
			for check in city.guard_probe.get("checks",[]):_check(bool(check[1]),str(check[0]))
			print("GUARD PROBE ",city.guard_probe)
		else:
			_check(false,"Guard probe could not load")
	if _arg("--civic-probe","0")=="1" and not defence_nodes.is_empty() and defence_nodes.gates.size()>0:
		var civic:Script=load("res://scripts/tools/capital_civic_probe.gd")
		if civic!=null:
			city.civic_probe=await civic.run(self,state,city,defence_nodes,camera,out)
			if city.civic_probe.is_empty():_check(false,"Civic probe returned no result")
			for check in city.civic_probe.get("checks",[]):_check(bool(check[1]),str(check[0]))
			print("CIVIC PROBE ",city.civic_probe)
		else:
			_check(false,"Civic probe could not load")
	if region_id=="home" and _arg("--civic-probe","0")=="1" and not defence_nodes.is_empty():
		city.tier_probe=await Defence.verify_tiers(self,state,city,camera,out)
		for check in city.tier_probe.get("checks",[]):_check(bool(check[1]),str(check[0]))
		print("TIER PROBE ",city.tier_probe)
	if home_review and _arg("--household-night-probe","0")=="1":
		var household_probe:Script=load("res://scripts/tools/regional_household_probe.gd")
		city.household_probe=await household_probe.run(self,state,city,region_id,camera,out)
		for check in city.household_probe.checks:_check(bool(check[1]),str(check[0]))
	_write_results(segments)
	print("REGIONAL CAPITAL ",region_id," checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)


func _spawn_residents()->void:
	var fc:Node=state.faction_controllers[0]
	var positions:Array[Vector3]=[]
	for row in range(19):
		for col in range(17):
			var desired:=centre+Regional.rot(Vector2((col-8)*1.65,(row-9)*1.65),yaw)
			var at:Vector3=state.ground_for_overhaul(desired)
			if not at.is_finite() or state.valley_layout.source.region_at(Design.xy(at))!=region_id or not Regional.Placement.is_dry(state.valley_nav,at):
				continue
			if not city.occupied.any(func(x):return Design.xy(x.pos).distance_to(Design.xy(at)) < float(x.radius)+.8) and state.world_node.footprint_obstruction(at,.55).is_empty():
				positions.append(at)
	if positions.size()<29:
		_check(false,"Insufficient dry worker spawn slots")
		return
	for i in range(29):
		var role:int=ROLE_CYCLE[i%ROLE_CYCLE.size()]
		var u:Node=fc.spawn_colonist(positions[i],int(profile.lineage),i%2,role)
		if role==Data.Role.WARRIOR:
			u.set_role_and_class(role,int(profile.role))
			u.squad_order=Data.SquadOrder.GUARD_BASE
