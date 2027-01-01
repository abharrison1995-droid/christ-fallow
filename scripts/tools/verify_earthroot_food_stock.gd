extends "res://scripts/tools/verify_earthroot_hunt_review.gd"
const Stock=preload("res://scripts/tools/food_stock_review.gd")
var Props:Script
var store:Node3D
var prop:Node3D
var observed:Array=[]
func _run()->void:
	out=_arg("--out-dir","")
	var source:=_arg("--source-save","")
	if not _check(Harness.isolated_user_data() and Stock.DISPLAY_FLAG in OS.get_cmdline_user_args() and (source.contains("earthroothunt_food06ready") or source.contains("earthrootstocks_")) and FileAccess.file_exists(source),"Generated real ready cargo/save only"):quit(1);return
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	state=root.get_node("GameState")
	state.set_meta("household_review_enabled",true);state.set_meta("earthroot_review_owners",[0,7,8])
	if not _check(not FileAccess.file_exists(state.CAMPAIGN_SAVE_PATH) and DirAccess.copy_absolute(source,ProjectSettings.globalize_path(state.CAMPAIGN_SAVE_PATH))==OK,"Clean isolated campaign source"):quit(1);return
	var title:Node=load("res://scenes/ui/title_screen.tscn").instantiate();root.add_child(title)
	await _steps(10);title._start.grab_focus();_key(KEY_ENTER);await _steps(30);title._continue.grab_focus();_key(KEY_ENTER)
	if not _check(await Harness.wait_for_launch(self,title),"Actual title Continue"):quit(1);return
	for i in 1800:
		await process_frame
		if state.game_active and state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():break
	if not _check(state.game_active and state.valley_nav.is_ready() and state.has_meta("earthroot_hunt_review"),"Native world and original EN3 cargo coordinator ready"):quit(1);return
	state.day_length_seconds=36000.0;state.bandit_grace_remaining=10000.0
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	Props=load("res://scripts/systems/settlement_props.gd")
	hunt=state.get_meta("earthroot_hunt_review")
	store=hunt._station(0)
	if not _check(is_instance_valid(store),"Actual native owned delivery storage"):quit(1);return
	_setup_view()
	# Native placement allocated a safe dressing slot. Explicit refresh handles loaded geometry.
	store.refresh_settlement_props()
	if is_instance_valid(store._settlement_props):prop=store._settlement_props.get_node_or_null(Stock.KEY)
	if not _check(is_instance_valid(prop),"Real local rack allocated by native dressing slot search"):quit(1);return
	_check(prop.find_children("*","CollisionShape3D",true,false).is_empty() and _triangles(prop)<=1300,"Visual rack budget and no collision "+str(_triangles(prop)))
	if "--stocks-cold" in OS.get_cmdline_user_args():
		await _steps(90)
		_check(_valid_visual(),"Cold native stock recomputed from actual saved owner Food")
		_check(hunt.rows.values().all(func(row):return row.phase=="delivered"),"Cold terminal cargo stayed delivered")
		_check(not hunt.events.any(func(e):return e.kind=="deposited"),"No repeat native cargo payout")
		await _capture_hunt(prop.global_position,"FOOD STOCK | Actual cold Continue","stock-cold-close")
		var day:int=state.day_count
		state.time_of_day=23.99;state.day_length_seconds=30.0
		for i in 180:
			await physics_frame
			if state.day_count>day:break
		state.day_length_seconds=36000.0
		var ration:Array=hunt.events.filter(func(e):return e.kind=="native_ration" and int(e.owner)==0 and int(e.day)==day)
		_check(state.day_count==day+1 and state.last_settled_day==day and ration.size()==1,"Actual native midnight and one owner ration")
		if not ration.is_empty():
			_check(is_equal_approx(float(ration[0].before)-float(ration[0].after),float(ration[0].paid)) and is_equal_approx(float(ration[0].paid),minf(float(ration[0].before),float(ration[0].required))),"Real native food depletion exact")
		await _steps(45)
		_check(_valid_visual(),"Native rack follows actual post-midnight balance")
		observed.append({"event":"native_midnight","ration":ration,"snapshot":prop.get_meta("stock_snapshot")})
		await _capture_hunt(prop.global_position,"FOOD STOCK | After genuine native ration","stock-ration-close")
	else:
		await _test_delivery()
	var f:=FileAccess.open(out.path_join("stock-results.json"),FileAccess.WRITE)
	if f!=null:f.store_string(JSON.stringify({"checks":checks,"failures":failures,"observations":observed},"\t"))
	print("EARTHROOT FOOD STOCK checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func _triangles(node:Node)->int:
	var triangles:=0
	if node is MeshInstance3D and node.mesh!=null:
		for i in node.mesh.get_surface_count():
			var arr:Array=node.mesh.surface_get_arrays(i)
			triangles+=int((arr[Mesh.ARRAY_INDEX].size() if arr[Mesh.ARRAY_INDEX]!=null else arr[Mesh.ARRAY_VERTEX].size())/3)
	for child in node.get_children():triangles+=_triangles(child)
	return triangles

func _valid_visual()->bool:
	var expected:=Stock.snapshot(state,0)
	var actual:Dictionary=prop.get_meta("stock_snapshot",{})
	var visible_count:=0
	for b in prop.get_node("Contents").get_children():
		if b.visible:visible_count+=1
	return actual==expected and prop.visible==expected.valid and visible_count==([0,1,3,6][int(expected.band)] if expected.valid else 0)

func _test_delivery()->void:
	if not _check(hunt.rows.size()==1,"Actual previous native prepared cargo"):
		return
	var row:Dictionary=hunt.rows.values()[0]
	if not _check(row.phase=="ready" and hunt.ledger.inspect_claim(row.id,row.site,row.owner).state=="ready","Original prepared payload present, not credited"):return
	state.set_manual_pause(true)
	var initial:float=state.factions[0].resources.food
	var due:float=state.get_daily_food_cost(0)
	_check(initial>=due*2.0 and due>0.0,"Actual initial plentiful credited inventory")
	Props.sync(store,store._settlement_props,state.factions[0])
	_check(_valid_visual() and int(prop.get_meta("stock_snapshot").band)==3,"Real full stock band")
	await _capture_hunt(prop.global_position,"FOOD STOCK | Plentiful (actual credited Food)","stock-full-close")
	var local_others:Dictionary={}
	for fid in [7,8]:
		var depots:Array=state.get_faction_buildings(fid,"STORAGE_PIT",true)
		if not _check(not depots.is_empty(),"Other owner actual local depot "+str(fid)):continue
		var depot:Node3D=depots[0]
		depot.refresh_settlement_props()
		var local:Node3D=depot._settlement_props.get_node_or_null(Stock.KEY) if is_instance_valid(depot._settlement_props) else null
		if _check(is_instance_valid(local) and local.visible,"Other owner allocated real rack "+str(fid)):
			Props.sync(depot,depot._settlement_props,state.factions[fid])
			local_others[fid]={"node":local,"snapshot":Stock.snapshot(state,fid)}
			_check(local.get_meta("stock_snapshot")==local_others[fid].snapshot,"Other owner exact local credited stock "+str(fid))
	var medium:float=due*1.25
	_check(state.spend_resources(0,{"food":maxf(0.0,initial-medium)}),"Fixture spends down to one-day native balance")
	Props.sync(store,store._settlement_props,state.factions[0])
	_check(_valid_visual() and int(prop.get_meta("stock_snapshot").band)==2,"Sufficient stock intermediate band")
	await _capture_hunt(prop.global_position,"FOOD STOCK | Sufficient for one day","stock-sufficient-close")
	var low:float=due*.25
	_check(state.spend_resources(0,{"food":maxf(0.0,float(state.factions[0].resources.food)-low)}),"QA fixture spends from actual native Food balance")
	Props.sync(store,store._settlement_props,state.factions[0])
	_check(_valid_visual() and int(prop.get_meta("stock_snapshot").band)==1,"Low food rack reflects actual balance")
	await _capture_hunt(prop.global_position,"FOOD STOCK | Low (actual native spend)","stock-low-close")
	_check(state.spend_resources(0,{"food":float(state.factions[0].resources.food)}),"QA fixture depletes through native spend")
	Props.sync(store,store._settlement_props,state.factions[0])
	_check(_valid_visual() and int(prop.get_meta("stock_snapshot").band)==0,"Empty rack, prepared cargo not counted")
	await _capture_hunt(prop.global_position,"FOOD STOCK | Empty; prepared cargo still in transit","stock-empty-close")
	for fid in local_others:
		_check(Stock.snapshot(state,fid)==local_others[fid].snapshot and local_others[fid].node.get_meta("stock_snapshot")==local_others[fid].snapshot,"Other site unaffected by own depletion "+str(fid))
	# Negative only, never saved: two existing owner sites would make this shared inventory.
	var sites:Dictionary=state.settlement_registry.sites
	var sid:String=state.settlement_registry.site_for_faction(0)
	var extra:Dictionary=sites[sid].duplicate(true);extra.id="review_shared_only";sites[extra.id]=extra
	Props.sync(store,store._settlement_props,state.factions[0])
	_check(not prop.visible and not Stock.snapshot(state,0).valid,"Shared-faction inventory not mislabelled as a local site")
	sites.erase("review_shared_only");Props.sync(store,store._settlement_props,state.factions[0])
	state.set_manual_pause(false)
	var first:int=hunt.events.size()
	var saw_held:=false
	for tick in 14400:
		await physics_frame
		if row.phase=="delivered":break
		if row.get("ready_held",false) and not saw_held:
			saw_held=true
			var actual_stock:=Stock.snapshot(state,0)
			observed.append({"event":"in_transit","actual_food":actual_stock.food,"band":actual_stock.band,"ledger_state":hunt.ledger.inspect_claim(row.id,row.site,row.owner).state})
			await _capture_hunt(row.position,"FOOD STOCK | Actual prepared bundle still travelling","stock-incoming")
	_check(saw_held,"Actual physical prepared cargo observed in transit")
	_check(row.phase=="delivered","Genuine existing native deposit")
	var deposits:Array=hunt.events.slice(first).filter(func(e):return e.kind=="deposited" and int(e.id)==int(row.id))
	_check(deposits.size()==1 and deposits[0].payload==deposits[0].credited,"One exact native material credit")
	await _steps(45)
	_check(_valid_visual() and int(prop.get_meta("stock_snapshot").band)>0,"Native periodic update shows credited food, not transit")
	observed.append({"event":"deposited","snapshot":prop.get_meta("stock_snapshot"),"deposits":deposits})
	await _capture_hunt(prop.global_position,"FOOD STOCK | Real delivery now credited","stock-delivered-close")
	_check(hunt.ledger.claim_deposit(row.id,row.site,row.owner).is_empty(),"Exactly-once original deposit preserved")
	_check(state.save_game(),"Actual terminal native stock save")
