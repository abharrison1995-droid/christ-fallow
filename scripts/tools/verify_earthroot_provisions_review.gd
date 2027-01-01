extends "res://scripts/tools/verify_earthroot_husbandry_review.gd"
const Upkeep=preload("res://scripts/core/colony_upkeep.gd")
var observations:Array=[]
var restored_food:float=-1.0
var restored_mounts:Array=[]
var restored_ids:Array=[]

func _loaded()->void:
	restored_food=float(state.factions[0].resources.food)
	restored_mounts=Upkeep.trained_mounts(state,0).map(func(a):return int(a.livestock_id) if a is Node else int(a.get("livestock_id",0)))
	restored_ids=state.get_faction_units(0,true).map(func(u):return int(u.unit_id))

func _run()->void:
	out=_arg("--out-dir","")
	var source:=_arg("--source-save","")
	if not _check(Harness.isolated_user_data() and "--earthroot-provisions-review" in OS.get_cmdline_user_args() and (source.contains("earthroothunt_husbandry05") or source.contains("earthrootprovisions_")) and FileAccess.file_exists(source),"Opt-in generated native trained herd source only"):quit(1);return
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	state=root.get_node("GameState")
	state.set_meta("household_review_enabled",true);state.set_meta("earthroot_review_owners",[0,7,8])
	if not _check(not FileAccess.file_exists(state.CAMPAIGN_SAVE_PATH) and DirAccess.copy_absolute(source,ProjectSettings.globalize_path(state.CAMPAIGN_SAVE_PATH))==OK,"Fresh native generated campaign slot"):quit(1);return
	state.campaign_loaded.connect(_loaded,CONNECT_ONE_SHOT)
	var title:Node=load("res://scenes/ui/title_screen.tscn").instantiate();root.add_child(title)
	await _steps(10);title._start.grab_focus();_key(KEY_ENTER);await _steps(30);title._continue.grab_focus();_key(KEY_ENTER)
	if not _check(await Harness.wait_for_launch(self,title),"Actual title Continue"):quit(1);return
	for i in 1800:
		await process_frame
		if state.game_active and state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():break
	if not _check(state.game_active and state.valley_nav.is_ready(),"Native world/nav ready"):quit(1);return
	state.day_length_seconds=36000.0;state.bandit_grace_remaining=10000.0
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	state.time_of_day=10.0;state.current_phase=state.get_schedule_phase(10.0)
	_setup_view()
	if "--provisions-cold" in OS.get_cmdline_user_args():
		await _cold_provisions(raw)
	else:
		await _provisions()
	var f:=FileAccess.open(out.path_join("provisions-results.json"),FileAccess.WRITE)
	if f!=null:f.store_string(JSON.stringify({"checks":checks,"failures":failures,"observations":observations,"herd_events":herd.events if herd!=null else []},"\t"))
	print("EARTHROOT PROVISIONS checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func _stage_food(amount:float)->bool:
	var old:float=state.factions[0].resources.food
	if old>amount:return state.spend_resources(0,{"food":old-amount})
	if old<amount:state.add_resource(0,"food",amount-old,"QA_FIXTURE")
	return is_equal_approx(float(state.factions[0].resources.food),amount)

func _provisions()->void:
	var pens:Array=state.get_faction_buildings(0,"ANIMAL_PEN",true)
	if not _check(pens.size()==1,"Actual previous native pen"):return
	pen=pens[0]
	hunt=state.get_meta("earthroot_hunt_review") if state.has_meta("earthroot_hunt_review") else Hunt.new()
	hunt.setup(state);hunt.auto_mode=false;state.set_meta("earthroot_hunt_review",hunt)
	herd=HerdReview.new();herd.setup(state,hunt,pen);state.set_meta("earthroot_husbandry_review",herd)
	_check(Upkeep.trained_mounts(state,0).size()>=2,"Actual previously trained boars are counted by native forecast")
	state.set_manual_pause(true)
	var before_forecast:float=state.get_daily_food_cost(0)
	var worker:Node3D=null
	for u in state.get_faction_units(0,true):
		if not u.is_leader and not u.is_child and not u.is_wounded and not u.is_dead and not u._mounted and u.role==GameData.Role.WARRIOR:
			worker=u;break
	if not _check(is_instance_valid(worker),"One genuine existing resident available for scout group"):state.set_manual_pause(false);return
	var id:int=int(worker.unit_id)
	var origin:Vector3=state.factions[0].camp_position
	var destination:Vector3=state.factions[7].camp_position
	var gid:int=state.travelling_groups.launch_group(state,"scout",0,[worker],origin,destination,7,{})
	if not _check(gid>0,"Actual native travel group launch using existing unit"):state.set_manual_pause(false);return
	var group:Dictionary=state.travelling_groups.groups[gid]
	state.travelling_groups.dematerialize(state,group) # explicit fixture detail transition through native method
	_check(group.state=="abstract" and group.members.size()==1 and int(group.members[0].unit_id)==id,"Native abstract traveler preserves exact resident ID")
	var actual:float=state.get_daily_food_cost(0)
	var previous:float=Upkeep.food_required(state.factions[0],state.get_faction_units(0,true),Upkeep.trained_mounts(state,0))
	_check(is_equal_approx(actual,before_forecast) and actual>previous,"Forecast includes native traveler and mount exactly once: "+str(actual)+" vs old "+str(previous))
	var reserve:float=herd._reserve_food()
	_check(is_equal_approx(reserve,actual+float(pen.get_herd().size()+1)*Farm.FEED_COST+Farm.BREED_COST),"Actual native forecast plus original pen buffer")
	observations.append({"forecast":actual,"older_estimate":previous,"traveler":id,"trained_mounts":Upkeep.trained_mounts(state,0).size(),"reserve":reserve})
	# Actual native pen function called under paused diagnostic conditions to prove exact budget.
	# The mandatory feed/training loop must still execute; optional breeding is the only guard.
	var count:int=pen.get_herd().size()
	var mandatory:=0.0
	var trained_adults:=0
	for a in pen.get_herd():
		if a.rider_unit_id!=0 or a.global_position.distance_to(pen.global_position)>Farm.home_radius(a.animal_type):continue
		if a.is_trained_mount(0) and a.missed_rations<Farm.MISSED_RATION_LIMIT:
			if a.maturity_remaining<=0.0:trained_adults+=1
		else:mandatory+=Farm.FEED_COST
	var optional:float=Farm.BREED_COST+2.0*Farm.FEED_COST
	_check(trained_adults>=2,"Two real trained adults provide existing same-species breed candidate")
	_check(_stage_food(actual+mandatory+optional-1.0),"Fixture uses true native spend to stage one-unit short after feeds")
	var first:int=herd.events.size()
	pen._feed_and_breed()
	var events:Array=herd.events.slice(first)
	var denied:Array=events.filter(func(e):return e.kind=="provision_breed_check" and not e.allowed)
	var mandatory_paid:Array=events.filter(func(e):return e.kind=="native_pen_cost" and e.cost_kind=="feed")
	_check(denied.size()>0 and pen.get_herd().size()==count,"Native optional birth blocked after standard feeds")
	_check(is_equal_approx(mandatory_paid.reduce(func(total,e):return total+float(e.amount),0.0),mandatory),"Mandatory native feed remains unchanged")
	observations.append({"breed_denied":denied,"mandatory":mandatory_paid})
	await _capture_hunt(pen.global_position,"PROVISIONS | Ration protected, no optional birth","breed-denied")
	var forecast:float=state.get_daily_food_cost(0)
	_check(_stage_food(forecast+mandatory+optional+10.0),"Fixture funds native forecast and optional breed budget")
	first=herd.events.size()
	pen._feed_and_breed()
	events=herd.events.slice(first)
	var allowed:Array=events.filter(func(e):return e.kind=="provision_breed_check" and e.allowed)
	_check(not allowed.is_empty() and pen.get_herd().size()==count+1,"Existing native paid breeding makes one genuine young")
	_check(float(state.factions[0].resources.food)>=state.get_daily_food_cost(0),"Native reserve survives optional paid birth")
	observations.append({"breed_allowed":allowed,"herd":herd.herd_snapshot()})
	await _capture_hunt(pen.global_position,"PROVISIONS | Paid native new young, ration reserve intact","breed-allowed")
	state.set_manual_pause(false)
	# Separate actual empty review pen, keeping original trained animals and native stock.
	var old_pen:Node3D=pen
	var slot:=Vector3.INF
	for rad in [35.0,42.0,50.0,58.0]:
		for i in 32:
			var p:Vector3=state.ground_for_overhaul(origin+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/32.0)*rad)
			if not p.is_finite() or p.distance_to(old_pen.global_position)<22.0 or state.valley_nav.is_cell_blocked(state.valley_nav.world_to_cell(p)) or not state.world_node.footprint_obstruction(p,4.6).is_empty():continue
			slot=p;break
		if slot.is_finite():break
	if not _check(slot.is_finite(),"Actual clear review fixture for second empty pen"):return
	pen=state.faction_controllers[0].spawn_building("ANIMAL_PEN",slot,0.0,true)
	herd=HerdReview.new();herd.setup(state,hunt,pen);herd.species="BOAR";state.set_meta("earthroot_husbandry_review",herd)
	var spawn:=_dry_slot(pen.global_position,1.1,[9.0,12.0,15.0])
	if not _check(spawn.is_finite(),"Native dry selected wild candidate position"):return
	var animal:Node=state.world_node._spawn_animal("BOAR",spawn)
	if not _check(is_instance_valid(animal) and animal.owner_faction<0 and animal.review_nearest_husbandry_pen(0)==pen,"Actual unowned wild boar near selected empty pen"):return
	state.set_manual_pause(true)
	var need:float=Farm.TAME_COST+herd._reserve_food()
	_check(_stage_food(need-1.0),"Fixture is exactly one Food short of full native reserve/offer")
	herd.capture_enabled=true;herd._try_select()
	_check(not herd.can_fund_tame() and not is_instance_valid(herd.target),"Native selector refuses one unit short, no reserved prey")
	_check(_stage_food(need),"Exact forecast plus original buffer and native offer cost")
	herd._try_select()
	_check(herd.can_fund_tame() and is_instance_valid(herd.target),"Exactly funded native selector admits real target")
	# Spend during approach: an eventual valid offer must recheck native balance.
	_check(_stage_food(need-2.0),"Native spend after selection, before actual approach")
	_check(state.save_game(out.path_join("pre-offer.save")),"Native save during unspent selected approach")
	state.set_manual_pause(false)
	var refused:=false
	for i in 6500:
		await physics_frame
		if herd.events.any(func(e):return e.kind=="provision_tame_refused"):
			refused=true;break
		if herd.events.any(func(e):return e.kind=="native_tame"):break
	_check(refused and not herd.events.any(func(e):return e.kind=="native_tame"),"Live native approach blocks unspent offer when reserve falls")
	# Actual funded native reattempt; a genuine refused roll still pays exactly 8.
	state.set_manual_pause(true)
	_check(_stage_food(Farm.TAME_COST+herd._reserve_food()+80.0),"Fixture funds actual native attempt and reserve buffer")
	# After the genuine refusal the original unreserved boar may flee or be hunted normally. A fresh native subject is a separate fixture, not the original animal being restored.
	var fresh_at:Vector3=_dry_slot(pen.global_position,1.1,[12.0,15.0,18.0])
	var fresh:Node=state.world_node._spawn_animal("BOAR",fresh_at) if fresh_at.is_finite() else null
	if not _check(is_instance_valid(fresh) and fresh!=animal and fresh.owner_faction<0 and fresh.review_nearest_husbandry_pen(0)==pen,"Distinct native wild boar for independent paid roll"):state.set_manual_pause(false);return
	observations.append({"original_candidate":str(animal) if is_instance_valid(animal) else "gone","new_candidate":str(fresh.global_position)})
	state.set_manual_pause(false)
	var offers:Array=[]
	for i in 4800:
		await physics_frame
		if i==1600 and not is_instance_valid(herd.target):
			var another_at:Vector3=_dry_slot(pen.global_position,1.1,[9.0,11.0,16.0])
			if another_at.is_finite():
				var another:Node=state.world_node._spawn_animal("BOAR",another_at)
				print("QA distinct retry candidate: ",another_at," valid=",is_instance_valid(another))
		offers=herd.events.filter(func(e):return e.kind=="native_tame")
		if not offers.is_empty():break
	_check(not offers.is_empty() and is_equal_approx(float(offers[0].paid),Farm.TAME_COST),"Actual native tame roll pays exact eight once, success or rejection")
	if not offers.is_empty():
		_check(float(offers[0].after)>=state.get_daily_food_cost(0),"Actual offer leaves forecast protected")
		await _capture_hunt(pen.global_position,"PROVISIONS | Actual native offer, daily provision protected","native-offer")
	observations.append({"offers":offers,"guard_refused":refused})
	herd.capture_enabled=false
	_check(state.save_game(out.path_join("post-offer.save")),"Actual native campaign saved after optional purchase")
	# Real midnight existing native daily ration/cost; no extra debit added by guard.
	var today:int=state.day_count
	state.time_of_day=23.99;state.day_length_seconds=30.0
	for i in 180:
		await physics_frame
		if state.day_count>today:break
	state.day_length_seconds=36000.0
	var rations:Array=hunt.events.filter(func(e):return e.kind=="native_ration" and int(e.owner)==0 and int(e.day)==today)
	_check(state.day_count==today+1 and rations.size()==1,"Actual native single midnight ration, no new guard debit")
	observations.append({"native_midnight":rations,"after":state.factions[0].resources.food})
	_check(state.save_game(),"Actual native campaign saved across midnight")

func _cold_provisions(raw:Dictionary)->void:
	_check(is_equal_approx(restored_food,float(raw.factions["0"].resources.food)),"Actual credited saved Food retained at cold load")
	var prior:Array=raw.wildlife.filter(func(a):return int(a.get("owner_faction",-1))==0 and int(a.get("training_feeds",0))>=Farm.MOUNT_TRAINING)
	var ids:Array=prior.map(func(a):return int(a.livestock_id))
	ids.sort();restored_mounts.sort()
	_check(ids.size()>=2 and ids==restored_mounts,"Actual trained livestock identities retained exactly: "+str(ids))
	var expected:Array=raw.units.filter(func(u):return int(u.faction_id)==0 and not bool(u.get("is_dead",false))).map(func(u):return int(u.unit_id))
	var unique:Dictionary={}
	for id in restored_ids:unique[id]=true
	_check(expected.all(func(id):return id in restored_ids) and restored_ids.size()==unique.size(),"Native live member identities retained and unique")
	var before:float=state.factions[0].resources.food
	_check(not state.has_meta("earthroot_husbandry_review"),"Transient review coordinator does not replay a spent offer on Continue")
	await _steps(90)
	_check(float(state.factions[0].resources.food)>=0.0 and not state.has_meta("earthroot_husbandry_review"),"No second capture coordinator or negative stock after reload")
	observations.append({"cold_food":restored_food,"trained":restored_mounts,"actual_after":state.factions[0].resources.food,"before":before})
