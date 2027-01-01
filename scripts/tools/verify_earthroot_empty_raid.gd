extends "res://scripts/tools/verify_earthroot_raid_camps.gd"
## R2 native two-camp empty expedition; opt-in and real contact only.
const Raid=preload("res://scripts/core/raid_review_rules.gd")
const Rival=preload("res://scripts/core/rival_colony_rules.gd")
var pair:Dictionary={}
var raw_source:Dictionary={}
var groups_at_load:Dictionary={}
var trace:Array=[]
var health_at_start:Dictionary={}
var home:int=-1
var target:int=-1
var evidence_flags:Dictionary={}
var seen_group:int=-1
var initial_food:Dictionary={}

func _run()->void:
	out=_arg("--out-dir","")
	var source:=_arg("--raid-cold-source","")
	if not _check(Harness.isolated_user_data() and Raid.FLAG in OS.get_cmdline_user_args() and source.is_absolute_path() and source.contains("earthrootraidcamps_") and FileAccess.file_exists(source),"Generated isolated R1/R2 source only"):quit(1);return
	state=root.get_node("GameState")
	housing=load("res://scripts/core/housing_system.gd")
	state.set_meta("household_review_enabled",true)
	raw_source=JSON.parse_string(FileAccess.get_file_as_string(source))
	for k in raw_source.factions:
		var f:Dictionary=raw_source.factions[k]
		if f.name=="Tribal Camp A":home=int(k)
		elif f.name=="Tribal Camp B":target=int(k)
	if _arg("--raid-reverse","")=="1":
		var original:int=home;home=target;target=original
	if not _check(home>=7 and target>=7 and home!=target,"Exact two existing native owners"):quit(1);return
	var osite:String="";var tsite:String=""
	for site in raw_source.settlement_registry.sites.values():
		if site.status!="ACTIVE":continue
		if int(site.owner_faction_id)==home:osite=str(site.id)
		if int(site.owner_faction_id)==target:tsite=str(site.id)
	pair={"attacker":home,"defender":target,"origin_site":osite,"target_site":tsite}
	state.set_meta("earthroot_raid_pair",pair)
	await _cold_two_camps(source)
	if failures>0:quit(1);return
	state.day_length_seconds=Data.DAY_LENGTH_SECONDS
	state.time_of_day=10.0;state.current_phase=state.get_schedule_phase(10.0)
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	board=Node3D.new();board.name="EmptyExpeditionReview";root.add_child(board)
	centre=state.factions[home].camp_position
	_setup_camera(board)
	var cold_mode:=_arg("--raid-native-cold","")=="1"
	if cold_mode:
		var saved_groups:Array=raw_source.travelling_groups.groups.values().filter(func(g):return g.get("review_empty_raid",false))
		if not _check(saved_groups.size()==1,"Original actual marked live expedition in source"):quit(1);return
		var saved:Dictionary=saved_groups[0]
		seen_group=int(saved.id)
		var captured:Dictionary=groups_at_load.get(seen_group,{})
		var saved_ids:Array=saved.live_ids.map(func(uid):return int(uid))
		var loaded_ids:Array=captured.get("live_ids",[]).map(func(uid):return int(uid))
		print("R2 COLD actual snapshot group=",captured.get("id",-1)," loaded=",loaded_ids," saved=",saved_ids," leg=",captured.get("leg","")," expected=",saved.leg)
		_check(not captured.is_empty() and int(captured.get("id",-1))==seen_group and loaded_ids==saved_ids and str(captured.get("leg",""))==str(saved.leg),"Exact native group identity, members and leg at cold load")
		_check(captured.get("cargo",{})=={} and captured.get("return_cargo",{})=={},"Cold remains empty without payout")
		await _watch_group(9000)
	else:
		if _arg("--raid-negative-only","")=="1":await _truce_negative()
		else:await _new_expedition()
	report={"checks":checks,"failures":failures,"pair":pair,"events":state.get_meta("earthroot_raid_review_events",[]),"trace":trace,"evidence":evidence_flags,"food_start":initial_food,"food_end":{home:state.factions[home].resources.food,target:state.factions[target].resources.food}}
	var f:=FileAccess.open(out.path_join("raid-expedition-results.json"),FileAccess.WRITE)
	if f!=null:f.store_string(JSON.stringify(report,"	"))
	print("EARTHROOT EMPTY RAID checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func _capture_loaded_camps()->void:
	super._capture_loaded_camps()
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	if state.travelling_groups!=null:
		for gid in state.travelling_groups.groups:
			groups_at_load[int(gid)]=state.travelling_groups.groups[gid].duplicate(true)

func _truce_negative()->void:
	var fc:Node=state.faction_controllers[home]
	state.bandit_grace_remaining=0.0;fc._raid_cooldown=0.0
	_check(state.set_diplomatic_state(home,target,Data.DiplomaticState.AT_WAR),"Native isolated war")
	state.begin_truce(home,target)
	_check(state.has_truce(home,target),"Native truce active")
	_check(not state.set_diplomatic_state(home,target,Data.DiplomaticState.AT_WAR),"Native treaty rejects new war during truce")
	var stock:float=state.factions[home].resources.food
	_check(state.spend_resources(home,{"food":stock}),"Native isolated shortage")
	_check(Raid.eligible(state,home,target).why=="peace_or_truce","Actual truce blocks shortage raid")
	fc._ai_timer=.01;fc.set_process(true)
	await _steps(320)
	_check(state.travelling_groups.groups.values().all(func(g):return not g.get("review_empty_raid",false)),"Native strategy did not launch opted expedition during truce")
	_check(state.has_truce(home,target),"Truce not overwritten")
	fc.set_process(false)

func _prepare_extra_fixture()->bool:return true

func _new_expedition()->void:
	var fc:Node=state.faction_controllers[home]
	state.bandit_grace_remaining=1000.0
	_check(state.set_diplomatic_state(home,target,Data.DiplomaticState.NEUTRAL),"Native neutral relation staged")
	_check(Raid.eligible(state,home,target).why=="peace_or_truce","Peace blocks review dispatch")
	_check(Raid.eligible(state,target,home).why=="scope","Reverse and unrelated dispatch not in pilot")
	_check(state.set_diplomatic_state(home,target,Data.DiplomaticState.ALLIED),"Native allied relation staged")
	_check(Raid.eligible(state,home,target).why=="peace_or_truce","Allied relation blocks dispatch")
	_check(state.set_diplomatic_state(home,target,Data.DiplomaticState.TRIBUTARY),"Native tributary relation staged for rejection only")
	_check(Raid.eligible(state,home,target).why=="peace_or_truce","Tributary relation blocks dispatch")
	_check(state.set_diplomatic_state(home,target,Data.DiplomaticState.AT_WAR),"Existing native war state explicitly established in fixture")
	state.modify_opinion(home,target,-100)
	_check(Raid.eligible(state,home,target).why=="grace","Normal native raid grace blocks")
	state.bandit_grace_remaining=0.0
	fc._raid_cooldown=120.0
	_check(Raid.eligible(state,home,target).why=="cooldown","Native cooldown blocks")
	fc._raid_cooldown=0.0
	_check(Raid.eligible(state,home,target).why=="no_shortfall","Adequate food blocks")
	var defenders:Array=state.get_faction_units(target,true).filter(func(u):return not u.is_leader and u.role==Data.Role.WARRIOR)
	if not defenders.is_empty():
		var guard:Node3D=defenders[0];var original:Vector3=guard.global_position
		var camp:Vector3=state.factions[home].camp_position
		Harness.place_unit(state,guard,camp+Vector3(6,0,0))
		_check(Raid.eligible(state,home,target).why=="home_threat","Actual hostile guard staged within native home danger radius blocks dispatch")
		Harness.place_unit(state,guard,original)
	if not await _prepare_extra_fixture():return
	var old:float=state.factions[home].resources.food
	_check(state.spend_resources(home,{"food":old}),"Native isolated food shortage staged using existing spend")
	var criterion:Dictionary=Raid.eligible(state,home,target)
	if not _check(str(criterion.why).is_empty(),"Actual eligible shortage and existing resident fighters: "+str(criterion)):return
	_check(Rival.pick_ai_target(state,home,int(state.factions[home].ai_personality),[target])==target,"Native target ranking picks exact scoped hostile neighbor")
	for fid in [home,target]:
		initial_food[fid]=state.factions[fid].resources.food
		for u in state.get_faction_units(fid,true):health_at_start[int(u.unit_id)]=float(u.hp)
	fc._ai_timer=.01
	fc.set_process(true)
	for i in 600:
		await physics_frame
		for g in state.travelling_groups.groups.values():
			if g.get("review_empty_raid",false) and not g.finished:seen_group=int(g.id);break
		if seen_group>=0:break
	if not _check(seen_group>=0,"Native rival strategy launches actual live expedition without direct launch call"):return
	var group:Dictionary=state.travelling_groups.groups[seen_group]
	_check(group.state=="live" and group.cargo.is_empty() and group.return_cargo.is_empty() and group.live_ids.size()>=2,"Native residents, live expedition, empty cargo")
	_check(state.get_faction_units(home,true).filter(func(u):return not u.is_leader and u.role!=Data.Role.WARRIOR and u.travel_group_id<0).size()>=2,"Native workers remain at home")
	_check(state.save_game(),"Actual generated in-flight native group snapshot")
	_check(state.read_campaign_save().has("data"),"Native parser accepts marked in-flight save")
	await _raid_capture(group,"depart")
	if _arg("--raid-checkpoint-only","")=="1":return
	if _arg("--raid-turnback","")=="1":await _watch_turnback(group)
	else:await _watch_group(12000)

func _watch_turnback(group:Dictionary)->void:
	var actual_departure:=false;var truce_started:=false;var actual_native_flip:=false
	var members:Array
	for tick in 6000:
		await physics_frame
		if tick%15!=0:continue
		members=state.travelling_groups.live_members(state,group)
		if not truce_started and members.any(func(u):return Design.xy(u.global_position).distance_to(Design.xy(group.origin_pos))>35.0):
			actual_departure=true;state.begin_truce(home,target);truce_started=state.has_truce(home,target);actual_native_flip=(group.leg=="back")
			print("R2 native truce leg after existing turn_back_raids_between: ",group.leg)
			await _raid_capture(group,"truce-on-road")
		if group.finished:break
	var events:Array=state.get_meta("earthroot_raid_review_events",[])
	_check(actual_departure and truce_started,"Native truce begins only after actual outward travel")
	_check(actual_native_flip and events.any(func(e):return e.kind=="raid_route_proven" and e.leg=="back"),"Existing native truce immediately turns group back and actual return path proves")
	_check(not events.any(func(e):return e.kind=="raid_engagement"),"No native engagement after approach truce")
	_check(events.filter(func(e):return e.kind=="raid_empty_actual_return").size()==1 and group.finished,"Exactly one actual empty return after withdrawal")
	_check(group.cargo.is_empty() and group.return_cargo.is_empty(),"No cargo or receipt on cancelled expedition")
	_check(state.save_game() and state.read_campaign_save().has("data"),"Native terminal post-truce snapshot accepted")
	await _raid_capture(group,"truce-home")
	evidence_flags={"actual_departure":actual_departure,"truce_started":truce_started,"finished":group.finished}

func _watch_group(max_ticks:int)->void:
	var group:Dictionary=state.travelling_groups.groups.get(seen_group,{})
	if not _check(not group.is_empty(),"Native candidate group exists for observation"):return
	var former:Array=group.live_ids.duplicate()
	var departed:=false;var engaged:=false;var returning:=false;var finished:=false;var losses:=false;var injury:=false
	var defender_injury:Dictionary={};var civilian_threat:Dictionary={}
	var threat_activity:int=int(load("res://scripts/entities/unit_ai_routines.gd").get_script_constant_map()["WorkActivity"]["THREAT"])
	for fid in [home,target]:
		if not initial_food.has(fid):initial_food[fid]=state.factions[fid].resources.food
		for u in state.get_faction_units(fid,true):
			if not health_at_start.has(int(u.unit_id)):health_at_start[int(u.unit_id)]=float(u.hp)
	for tick in max_ticks:
		await physics_frame
		if tick%15!=0:continue
		group=state.travelling_groups.groups.get(seen_group,group)
		var members:Array=state.travelling_groups.live_members(state,group)
		var positions:Array=members.map(func(u):return {"id":u.unit_id,"pos":str(u.global_position),"hp":u.hp,"from_home":Design.xy(u.global_position).distance_to(Design.xy(group.origin_pos)),"from_target":Design.xy(u.global_position).distance_to(Design.xy(group.target_pos))})
		if not departed and positions.any(func(r):return r.from_home>30.0):
			departed=true;await _raid_capture(group,"travel")
		if not engaged and group.raiding_engaged:
			engaged=true;await _raid_capture(group,"engagement")
		if not returning and group.leg=="back":
			returning=true;await _raid_capture(group,"return")
		if former.size()>group.live_ids.size():losses=true
		for fid in [home,target]:
			for u in state.get_faction_units(fid,true):
				if health_at_start.has(int(u.unit_id)) and float(u.hp)<float(health_at_start[int(u.unit_id)])-.1:
					injury=true
					if fid==target and defender_injury.is_empty():defender_injury={"id":u.unit_id,"before":health_at_start[int(u.unit_id)],"after":u.hp,"tick":tick}
				if fid==target and civilian_threat.is_empty() and not u.is_leader and u.role!=Data.Role.WARRIOR and int(u._work_activity)==threat_activity:
					var nearby:Array=members.filter(func(m):return state.is_hostile(fid,int(m.faction_id)) and m.global_position.distance_to(u.global_position)<=9.0)
					if not nearby.is_empty():civilian_threat={"id":u.unit_id,"threat":nearby[0].unit_id,"distance":nearby[0].global_position.distance_to(u.global_position),"tick":tick}
		if tick%120==0:trace.append({"tick":tick,"leg":group.leg,"state":group.state,"positions":positions,"engaged":group.raiding_engaged,"route_pending":group.route_req_id,"held":group.get("review_route_hold",false)})
		if group.finished:
			finished=true;await _raid_capture(group,"terminal");break
		if group.get("review_route_hold",false):break
	evidence_flags={"departed":departed,"engaged":engaged,"returning":returning,"finished":finished,"actual_hp_loss":injury,"members_lost":losses,"defender_injury":defender_injury,"civilian_threat":civilian_threat}
	print("EMPTY RAID OBSERVED ",evidence_flags)
	_check(departed,"Actual resident travelled beyond camp")
	_check(engaged,"Actual native arrival and engagement")
	_check(injury or losses,"Actual native fight injury or member loss")
	_check(not defender_injury.is_empty(),"Actual defender HP loss: "+str(defender_injury))
	_check(not civilian_threat.is_empty(),"Actual civilian native threat response: "+str(civilian_threat))
	_check(finished,"Actual expedition terminal, not a simulated arrival")
	var returns:Array=state.get_meta("earthroot_raid_review_events",[]).filter(func(e):return e.kind=="raid_empty_actual_return" and int(e.group)==seen_group)
	_check(returns.size()==1 and not returns[0].live.is_empty(),"Exactly one actual survivor arrival event")
	_check(state.travelling_groups.delivery_log.filter(func(e):return int(e.group_id)==seen_group).is_empty(),"No native generic delivery credited to review group")
	_check(group.cargo.is_empty() and group.return_cargo.is_empty(),"No cargo or generic trade credit")
	var cleared:=true
	for uid in former:
		var u:Node=state.travelling_groups._unit(state,int(uid))
		if u!=null and not u.is_dead and u.travel_group_id>=0:cleared=false
	_check(cleared,"Surviving original IDs no longer in completed expedition")
	_check(state.save_game(),"Actual native post-expedition save")
	_check(state.read_campaign_save().has("data"),"Native parser accepts terminal group save")

func _raid_capture(group:Dictionary,label:String)->void:
	if not is_instance_valid(camera):return
	var members:Array=state.travelling_groups.live_members(state,group)
	var point:Vector3=members[0].global_position if not members.is_empty() else state.factions[home].camp_position
	camera.global_position=point+Vector3(10,9,13);camera.look_at(point+Vector3.UP)
	view_label.text="EARTHROOT | EMPTY EXPEDITION | "+label.to_upper()
	if is_instance_valid(state.world_node._terrain):state.world_node._terrain.stream(point,point)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join("raid-"+label+".jpg"),.94)
