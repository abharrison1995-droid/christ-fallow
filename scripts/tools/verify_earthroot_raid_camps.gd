extends "res://scripts/tools/earthroot_settlement_network.gd"
## R1 isolated two native tribal camps, actual residents and economies.
const HuntReview=preload("res://scripts/core/hunt_review_coordinator.gd")
const FoodStock=preload("res://scripts/tools/food_stock_review.gd")
var hunt_review:HuntReview
var initial_ids:Dictionary={}
var initial_balances:Dictionary={}
var cold_observed:Dictionary={}
var work_trace:Array=[]

func _run()->void:
	out=_arg("--out-dir","")
	if not _check(Harness.isolated_user_data() and "--earthroot-two-camps-review" in OS.get_cmdline_user_args() and "--earthroot-settlement-network" in OS.get_cmdline_user_args(),"Opt-in isolated native two-camp review"):quit(1);return
	state=root.get_node("GameState")
	housing=load("res://scripts/core/housing_system.gd")
	state.set_meta("household_review_enabled",true)
	if not _arg("--raid-cold-source","").is_empty():
		await _cold_two_camps(_arg("--raid-cold-source",""));quit(0 if failures==0 else 1);return
	seed(SEED)
	var profile:Dictionary=Regional.PROFILES.ridge
	root.add_child(load("res://scenes/main.tscn").instantiate())
	await process_frame
	if not _check(state.start_new_campaign("Preview Chief","Spectator Tribe",int(profile.lineage),"crown_ridges",true,SEED),"Native seeded Earthroot valley"):quit(1);return
	for i in 1800:
		await process_frame
		if state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():break
	if not _check(state.valley_nav.is_ready(),"Native terrain/navigation ready"):quit(1);return
	state.skip_awakening_guide()
	# Baseline strategy freeze ONLY, actual work and ration still run.
	state.bandit_grace_remaining=10000.0
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	state.time_of_day=10.0;state.current_phase=state.get_schedule_phase(10.0);state.day_length_seconds=36000.0
	centre=state.ground_for_overhaul(Vector3(209.1345,367.1646,-2775.922))
	# Move the player observer only in this fresh debug fixture, no campaign placement.
	var player:Node3D=state.get_faction_leader(0)
	if is_instance_valid(player):player.global_position=centre;state.spatial_index.update_unit(player)
	var avoid:Array=[centre]
	for fid in state.factions:
		if int(fid)!=0 and state.factions[fid].get("is_founded",false):avoid.append(state.factions[fid].camp_position)
	var a:Dictionary=Town.anchor(state,"ridge","tribal",avoid,centre)
	avoid.append(a.centre)
	var b:Dictionary=Town.anchor(state,"ridge","tribal",avoid,centre)
	if not _check(a.centre.is_finite() and b.centre.is_finite() and a.centre.distance_to(b.centre)>=145.0,"Actual two separated Earthroot provisional tribal sites"):quit(1);return
	var fa:int=state.faction_registry.create_emergent_faction(state,a.centre,int(profile.lineage),"Camp A Chief",1)
	var fb:int=state.faction_registry.create_emergent_faction(state,b.centre,int(profile.lineage),"Camp B Chief",2)
	if not _check(fa>=7 and fb>=7 and fa!=fb,"Actual independent dynamic native owner IDs"):quit(1);return
	owners=[fa,fb];state.set_meta("earthroot_review_owners",owners)
	hunt_review=HuntReview.new();hunt_review.setup(state);hunt_review.auto_mode=false;state.set_meta("earthroot_hunt_review",hunt_review)
	board=Node3D.new();board.name="TwoTribalCampsReview";root.add_child(board)
	var anchors:Array=[a,b]
	for i in owners.size():
		var fid:int=owners[i];var point:Vector3=anchors[i].centre;var yaw:float=anchors[i].yaw+(PI if i==0 else 0.0)
		var faction:Dictionary=state.factions[fid]
		faction.name="Tribal Camp A" if i==0 else "Tribal Camp B"
		faction.level=1;faction.tech_tier=1;faction.is_founded=true;faction.camp_position=point
		var stock:float=70.0 if i==0 else 130.0
		var current:float=faction.resources.food
		if current>stock:state.spend_resources(fid,{"food":current-stock})
		elif current<stock:state.add_resource(fid,"food",stock-current,"QA_FIXTURE")
		var chief:Node3D=state.get_faction_leader(fid)
		var at:Vector3=state.ground_for_overhaul(point+Regional.rot(Vector2(4,4),yaw))
		if not is_instance_valid(chief):chief=state.faction_controllers[fid].spawn_colonist(at,int(profile.lineage),0,Data.Role.WARRIOR,true,false,false,str(faction.leader_name))
		else:chief.global_position=at;state.spatial_index.update_unit(chief)
		state.faction_controllers[fid].set_process(false)
		for tick in 120:
			await process_frame
			if tick%15==0 and is_instance_valid(state.world_node._terrain):state.world_node._terrain.stream(point,point)
		var layout:Dictionary=Town.build(state,"ridge","tribal",point,yaw,fid)
		_check(layout.missed.is_empty(),"Native required tribal buildings for "+faction.name)
		for row in layout.buildings:
			if row.id=="hearth":faction.camp_position=row.pos
		_spawn_tribal_fighters(fid,point,yaw,layout,int(profile.lineage),int(profile.role))
		var sid:String=state.settlement_registry.ensure_site_for_faction(state,fid)
		var site:Dictionary={"fid":fid,"id":sid,"tier":faction.name,"centre":point,"yaw":yaw,"expected_pop":6,"layout":layout}
		sites.append(site)
		observations[fid]={"gather":{},"haul":{},"delivery":{},"social":{},"cargo":{}}
		for unit in state.get_faction_units(fid,true):housing.assign_bed(state,unit)
		_check(state.get_faction_units(fid,true).size()==6,"Chief and five actual native residents")
		_check(_claims_valid(fid),"Unique actual resident bed claims")
		_check(state.get_faction_buildings(fid,"STORAGE_PIT",true).size()==1,"Unique actual intact owner pit")
		_check(state.get_faction_buildings(fid,"SLEEPING_HUT",true).size()>=2 and state.get_faction_buildings(fid,"CAMPFIRE",true).size()==1,"Two huts and native hearth")
		_check(state.get_faction_units(fid,true).filter(func(u):return not u.is_leader and u.role==Data.Role.WARRIOR).size()==2,"Two actual resident fighters, not raid reinforcement")
		_check(FoodStock.snapshot(state,fid).valid and FoodStock.snapshot(state,fid).site==sid,"Single active owner site stock authority")
		initial_ids[fid]=state.get_faction_units(fid,true).map(func(u):return int(u.unit_id))
		initial_balances[fid]=faction.resources.duplicate(true)
	_check(sites[0].id!=sites[1].id,"Distinct stable native registry IDs")
	_setup_camera(board)
	for site in sites:await _capture_site(site,"initial")
	for tick in 6000:
		await physics_frame
		if tick%5==0:_observe_sites()
		if tick%240==0:
			for fid in owners:
				var row:Array=[]
				for u in state.get_faction_units(fid,true):
					if not u.is_leader and u.role!=Data.Role.WARRIOR:
						row.append({"id":u.unit_id,"pos":str(u.global_position),"carry":u._carry_amount,"type":u._carry_type})
				work_trace.append({"tick":tick,"owner":fid,"workers":row,"resources":state.factions[fid].resources.duplicate(true)})
		if owners.all(func(fid):return not observations[fid].delivery.is_empty()):break
	for fid in owners:
		_check(not observations[fid].haul.is_empty() and not observations[fid].delivery.is_empty(),"Actual native local worker haul/delivery owner "+str(fid))
		_check(state.factions[fid].resources!=initial_balances[fid],"Actual authority credited native production owner "+str(fid))
	var day:int=state.day_count
	state.time_of_day=23.99;state.day_length_seconds=30.0
	for i in 180:
		await physics_frame
		if state.day_count>day:break
	state.day_length_seconds=36000.0
	_check(state.day_count==day+1,"Actual native midnight, no direct charge callback")
	for fid in owners:
		var r:Array=hunt_review.events.filter(func(e):return e.kind=="native_ration" and int(e.owner)==fid and int(e.day)==day)
		_check(r.size()==1 and is_equal_approx(float(r[0].before)-float(r[0].after),float(r[0].paid)),"Actual distinct owner exact ration once")
	state.day_length_seconds=Data.DAY_LENGTH_SECONDS
	_check(state.save_game(),"Native isolated two-camp save for cold and raid follow-up")
	var valid_snapshot:Dictionary=state.read_campaign_save()
	_check(valid_snapshot.has("data"),"Native save parser accepts actual two-camp snapshot: "+str(valid_snapshot.get("error","")))
	report={"checks":checks,"failures":failures,"owners":owners,"sites":sites,"initial_ids":initial_ids,"initial_balances":initial_balances,"observations":observations,"ration_events":hunt_review.events,"work_trace":work_trace}
	for site in sites:await _capture_site(site,"after")
	var f:=FileAccess.open(out.path_join("raid-camps-results.json"),FileAccess.WRITE)
	if f!=null:f.store_string(JSON.stringify(report,"\t"))
	print("EARTHROOT RAID CAMPS checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func _spawn_tribal_fighters(fid:int,p:Vector3,yaw:float,layout:Dictionary,lineage:int,warrior_class:int)->void:
	var positions:Array[Vector3]=[]
	for z in range(-9,10):
		for x in range(-9,10):
			var at:Vector3=state.ground_for_overhaul(p+Regional.rot(Vector2(x*1.65,z*1.65),yaw))
			if not at.is_finite() or not Regional.Placement.is_dry(state.valley_nav,at) or state.valley_layout.source.region_at(Design.xy(at))!="ridge":continue
			if layout.occupied.any(func(q):return Design.xy(q.pos).distance_to(Design.xy(at))<float(q.radius)+.8):continue
			if not state.world_node.footprint_obstruction(at,.55).is_empty():continue
			positions.append(at)
	if not _check(positions.size()>=5,"Five actual dry resident placement points"):return
	var roles:Array=[Data.Role.FORAGER,Data.Role.HUNTER,Data.Role.LUMBERJACK,Data.Role.WARRIOR,Data.Role.WARRIOR]
	for i in roles.size():
		var u:Node=state.faction_controllers[fid].spawn_colonist(positions[i],lineage,i%2,roles[i])
		if roles[i]==Data.Role.WARRIOR:
			u.set_role_and_class(Data.Role.WARRIOR,warrior_class);u.squad_order=Data.SquadOrder.GUARD_BASE

func _cold_two_camps(source:String)->void:
	# Draft: actual native cold load, determine exact two dynamic owners from
	# prior generated save and set old review owner metadata before load.
	if not _check(source.contains("earthrootraidcamps_") and FileAccess.file_exists(source),"Actual generated two-camp source"):return
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	var ids:Array=[]
	for key in raw.factions:
		var fid:int=int(key)
		if fid>=7 and str(raw.factions[key].name).begins_with("Tribal Camp "):ids.append(fid)
	if not _check(ids.size()==2,"Two exact native owner IDs in source"):return
	owners=ids;state.set_meta("earthroot_review_owners",owners)
	if not _check(not FileAccess.file_exists(state.CAMPAIGN_SAVE_PATH) and DirAccess.copy_absolute(source,ProjectSettings.globalize_path(state.CAMPAIGN_SAVE_PATH))==OK,"Fresh native isolated slot"):return
	state.notification_pushed.connect(func(msg,severity):print("R1 COLD native notification ",severity," ",msg))
	state.campaign_loaded.connect(_capture_loaded_camps,CONNECT_ONE_SHOT)
	var title:Node=load("res://scenes/ui/title_screen.tscn").instantiate();root.add_child(title)
	await _steps(10);title._start.grab_focus();_review_key(KEY_ENTER);await _steps(30);
	if not _check(not title._continue.disabled and title._continue.is_visible_in_tree(),"Native title recognizes fixture"):return
	title._continue.grab_focus();_review_key(KEY_ENTER)
	if not _check(await Harness.wait_for_launch(self,title),"Actual title Continue"):return
	for i in 1800:
		await process_frame
		if state.game_active and state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():break
	if not _check(state.game_active and state.valley_nav!=null and state.valley_nav.is_ready() and not cold_observed.is_empty(),"Actual campaign active and native load signal"):return
	for fid in owners:
		var expected:Array=raw.units.filter(func(u):return int(u.faction_id)==fid).map(func(u):return int(u.unit_id))
		var actual:Array=state.get_faction_units(fid,true).map(func(u):return int(u.unit_id))
		expected.sort();actual.sort()
		_check(expected==actual,"Exact native resident identities retained owner "+str(fid))
		_check(_claims_valid(fid) and state.get_faction_buildings(fid,"STORAGE_PIT",true).size()==1 and FoodStock.snapshot(state,fid).valid,"Native homes/pit and unique site authority retained")
		var saved_site:Array=raw.settlement_registry.sites.values().filter(func(site):return int(site.owner_faction_id)==fid and site.status=="ACTIVE")
		var snapshot:Dictionary=cold_observed.get(fid,{})
		_check(saved_site.size()==1 and snapshot.get("site","")==saved_site[0].id and is_equal_approx(float(snapshot.get("food",-1)),float(raw.factions[str(fid)].resources.food)),"Exact native active site and saved credited Food at load")
	print("EARTHROOT RAID CAMPS COLD checks=",checks," failures=",failures)

func _review_key(code:int)->void:
	var e:=InputEventKey.new();e.keycode=code;e.pressed=true;root.push_input(e,true)
	var release:=InputEventKey.new();release.keycode=code;release.pressed=false;root.push_input(release,true)
func _capture_loaded_camps()->void:
	for fid in owners:
		cold_observed[fid]={"site":state.settlement_registry.site_for_faction(fid),"food":float(state.factions[fid].resources.food)}