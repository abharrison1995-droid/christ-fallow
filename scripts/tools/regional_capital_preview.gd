extends "res://scripts/tools/capital_city_sandbox.gd"
## Only a development SceneTree. The ordinary campaign never invokes this.
const Regional = preload("res://scripts/tools/regional_capital_layout.gd")
const Style = preload("res://scripts/core/building_dressing.gd")
var region_id: String
var profile: Dictionary
var anchor_data: Dictionary
var yaw := 0.0
var camera_variant := ""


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
	anchor_data=Regional.anchor(state,region_id,camera_variant=="shore")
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
	_spawn_residents()
	var segments:int=Regional.paths(state,region_id,centre,yaw,city.occupied,preview)
	city.through_lane=Regional.through_lane(state,region_id,centre,yaw,city.occupied,preview)
	_check(city.art.failures.is_empty() and city.art.placed.size()==city.art.expected,"Exact approved capital review art placed, markers validated: "+str(city.art.failures))
	_check(city.through_lane.validated,"Continuous dry nav-tested preview lane: "+str(city.through_lane.length))
	_check(city.missed.is_empty(),"All regional programme buildings fitted: "+str(city.missed))
	_check(city.buildings.all(func(b):return state.valley_layout.source.region_at(Design.xy(b.pos))==region_id),"Every building is inside its authored region")
	_check(state.get_faction_buildings(0,"SLEEPING_HUT",true).size()==8,"Eight sleeping huts / 32 beds")
	var types:Dictionary={}
	for node in city.fixtures:types[node.type]=true
	_check(types.size()==4 and city.fixtures.size()>=6,"Actual food, lumber, stone and flint facilities")
	_check(segments>=50,"Region-specific visual lanes have clear terrain segments")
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
