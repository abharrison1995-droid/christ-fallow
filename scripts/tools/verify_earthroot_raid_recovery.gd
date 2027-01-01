extends "res://scripts/tools/verify_earthroot_raid_camps.gd"
const Loot=preload("res://scripts/core/raid_loot_review.gd")
const Raid=preload("res://scripts/core/raid_review_rules.gd")
var at_load:Dictionary={}
var ground_at_load:=false
var health:Dictionary={}
var snapshot:Dictionary={}
var raid_home:int
var victim:int

func _run()->void:
	out=_arg("--out-dir","")
	var source:=_arg("--raid-cold-source","")
	if not _check(Harness.isolated_user_data() and Loot.recovery_enabled() and source.is_absolute_path() and (source.contains("earthrootraidcamps_r3_") or source.contains("earthrootraidcamps_r4_")) and FileAccess.file_exists(source),"Actual native R3 custody source only"):quit(1);return
	state=root.get_node("GameState");housing=load("res://scripts/core/housing_system.gd")
	state.set_meta("household_review_enabled",true)
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	var records:Dictionary=raw.earthroot_raid_loot.records
	if not _check(records.size()==1,"One original native five-Food custody receipt"):quit(1);return
	var expected:Dictionary=records.values()[0]
	var resumed:bool=expected.phase=="carried" and expected.has("recovery") and int(expected.recovery.recoveries)>0
	raid_home=int(expected.home);victim=int(expected.victim)
	if not _check(expected.phase in ["held","carried"] and float(expected.amount)==5.0,"Actual original held or carried amount, not constructed"):quit(1);return
	state.set_meta("earthroot_raid_pair",{"attacker":raid_home,"defender":victim,"origin_site":expected.origin_site,"target_site":expected.target_site})
	if expected.phase=="held":state.set_meta("earthroot_recovery_inspect",true)
	await _cold_two_camps(source)
	if failures:quit(1);return
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	var group:Dictionary=state.travelling_groups.groups.get(int(expected.group),{})
	if not _check(not group.is_empty(),"Actual original native group retained"):quit(1);return
	var r:Dictionary=Loot.record(state,group)
	_check(not at_load.is_empty() and at_load.phase==expected.phase and int(at_load.id)==int(expected.id) and float(at_load.amount)==5.0 and int(at_load.carrier)==int(expected.carrier),"Actual load signal retains exact original custody and actor")
	_check(group.leg=="back" and r.phase==expected.phase,"Actual native return leg and custody retained")
	board=Node3D.new();board.name="RaidRecoveryReview";root.add_child(board);centre=Loot.vec(r.position);_setup_camera(board)
	if expected.phase=="held":
		_check(ground_at_load,"Original visible ground bundle restored at exact saved position")
		await _capture_r(r,"ground-before")
		if _arg("--raid-recovery-truce","")=="1":
			state.begin_truce(raid_home,victim);state.remove_meta("earthroot_recovery_inspect")
			await _steps(180)
			_check(r.phase=="held" and float(r.amount)==5.0 and r.recovery.status=="stranded","Actual treaty blocks original held pickup; no refund")
			_check(state.save_game() and state.read_campaign_save().has("data"),"Native stranded treaty snapshot accepted")
			_finish_review(r);quit(0 if failures==0 else 1);return
		if _arg("--raid-recovery-midnight","")=="1":await _midnight(r)
		state.remove_meta("earthroot_recovery_inspect")
	else:
		var u:Node3D=Loot.member(state,group,int(r.carrier))
		_check(is_instance_valid(u) and u.has_meta("raid_review_carry"),"Actual carried prop restored before real interception")
		if _arg("--raid-recovery-carrier-wound","")=="1" and _arg("--raid-delayed-interceptor","")!="1" and is_instance_valid(u):
			var enemy:Node3D=state.get_faction_leader(victim)
			if _check(is_instance_valid(enemy) and state.is_hostile(victim,raid_home),"Actual existing hostile chief, not reinforcement"):
				var original:Vector3=enemy.global_position
				Harness.place_unit(state,enemy,u.global_position+Vector3(2.1,0,0))
				Raid.log_event(state,"recovery_fixture_native_interceptor",group,{"enemy":enemy.unit_id,"initial":str(original),"actual":str(enemy.global_position),"carrier":u.unit_id,"start_hp":u.hp})
	if _arg("--raid-recovery-loaded-midnight","")=="1" and r.phase=="carried":await _midnight(r)
	await _watch(r,group,_arg("--raid-recovery-carrier-wound","")=="1",resumed)
	_finish_review(r)
	quit(0 if failures==0 else 1)

func _capture_loaded_camps()->void:
	super._capture_loaded_camps()
	var p:Dictionary=Loot.packet(state)
	if p.is_empty():return
	var r:Dictionary=p.records.values()[0];at_load=r.duplicate(true)
	var prop:Variant=state.get_meta(Loot.PROPS,{}).get(str(int(r.id)))
	ground_at_load=r.phase=="held" and is_instance_valid(prop) and prop.global_position.distance_to(Loot.vec(r.position)+Vector3.UP*.13)<.06
	if r.phase=="held":print("R4 ground loaded prop keys ",state.get_meta(Loot.PROPS,{}).keys()," actual ",str(prop.global_position) if is_instance_valid(prop) else "missing"," expected ",str(Loot.vec(r.position)+Vector3.UP*.13))

func _midnight(r:Dictionary)->void:
	var day:int=state.day_count;var orig_phase:String=str(r.phase)
	var review:Variant=state.get_meta("earthroot_hunt_review",null)
	_check(review!=null,"Native ration observer retained, no second economic system")
	state.time_of_day=23.999;state.current_phase=state.get_schedule_phase(state.time_of_day)
	for i in 180:
		await physics_frame
		if state.day_count>day:break
	_check(state.day_count==day+1 and r.phase==orig_phase and r.phase in ["held","carried"] and float(r.amount)==5.0,"Actual native midnight while five stays nonspendable "+orig_phase)
	if review!=null:
		var events:Array=review.events.filter(func(e):return e.kind=="native_ration" and int(e.day)==day and int(e.owner) in [raid_home,victim])
		_check(events.size()==2 and events.all(func(e):return is_equal_approx(float(e.before)-float(e.after),float(e.paid))),"Both actual native faction rations exact, no phantom Food")
		snapshot.rations=events
	state.time_of_day=10.0;state.current_phase=state.get_schedule_phase(10.0)

func _watch(r:Dictionary,g:Dictionary,carrier_trial:bool,resumed:bool=false)->void:
	var dropped:bool=r.phase=="held" or resumed;var recovered:bool=resumed;var finished:=false;var first_ground:=false;var original_carrier:int=int(r.carrier);var damage_seen:=false
	var u0:Node3D=state.travelling_groups._unit(state,original_carrier)
	var hp0:float=float(u0.hp) if is_instance_valid(u0) else -1.0
	var staged_delayed:=false
	for tick in 10000:
		await physics_frame
		if tick%5!=0:continue
		var raw_u:Node3D=state.travelling_groups._unit(state,original_carrier)
		if is_instance_valid(raw_u) and hp0>=0 and raw_u.hp<hp0-.1:damage_seen=true
		if carrier_trial and _arg("--raid-delayed-interceptor","")=="1" and not staged_delayed and r.phase=="carried" and is_instance_valid(raw_u) and raw_u.global_position.distance_to(Loot.vec(r.victim_pit))>25.0:
			var others:Array=state.travelling_groups.live_members(state,g).filter(func(m):return m!=raw_u)
			if not others.is_empty() and others.all(func(m):return m.global_position.distance_to(raw_u.global_position)>6.0):
				var foe:Node3D=state.get_faction_leader(victim)
				if is_instance_valid(foe):
					var forward:Vector3=(Loot.vec(r.home_access)-raw_u.global_position);forward.y=0.0
					var old:Vector3=foe.global_position
					Harness.place_unit(state,foe,raw_u.global_position+forward.normalized()*1.7)
					staged_delayed=true
					Raid.log_event(state,"recovery_fixture_delayed_native_interceptor",g,{"enemy":foe.unit_id,"initial":str(old),"actual":str(foe.global_position),"carrier":raw_u.unit_id,"start_hp":raw_u.hp,"other_distances":others.map(func(m):return m.global_position.distance_to(raw_u.global_position))})
		if r.phase=="held" and not first_ground:
			dropped=true;first_ground=true;await _capture_r(r,"held-real")
			_check(float(r.amount)==5.0,"Held original load retains exact amount")
			_check(state.save_game() and state.read_campaign_save().has("data"),"Native held/recovery snapshot accepted")
			_check(DirAccess.copy_absolute(ProjectSettings.globalize_path(state.CAMPAIGN_SAVE_PATH),out.path_join("qa-held-save.json"))==OK,"Preserve actual held/recovery snapshot")
		if r.phase=="carried" and r.has("recovery") and int(r.recovery.recoveries)>0 and not recovered:
			recovered=true
			var u:Node3D=Loot.member(state,g,int(r.carrier))
			_check(is_instance_valid(u) and u.has_meta("raid_review_carry"),"Actual original survivor physically recovers same visible load")
			_check(state.save_game() and state.read_campaign_save().has("data"),"Native recovered carried snapshot accepted")
			_check(DirAccess.copy_absolute(ProjectSettings.globalize_path(state.CAMPAIGN_SAVE_PATH),out.path_join("qa-recovered-save.json"))==OK,"Preserve real recovered carry")
			await _capture_r(r,"recovered")
		if r.phase=="delivered":
			finished=true;await _capture_r(r,"delivered");break
		if r.phase=="held" and r.has("recovery") and r.recovery.status=="stranded":break
		if g.finished:break
	var events:Array=state.get_meta("earthroot_raid_review_events",[])
	var recoveries:Array=events.filter(func(e):return e.kind=="loot_recovered" and int(e.op)==int(r.id))
	var deliveries:Array=events.filter(func(e):return e.kind=="loot_delivered" and int(e.op)==int(r.id))
	_check(dropped,"Actual native original held or injury drop, not fabricated payout")
	if carrier_trial:
		if _arg("--raid-delayed-interceptor","")=="1":_check(staged_delayed,"Actual observed native separation then actual existing interceptor staged")
		_check(damage_seen,"Actual original carrier HP loss from native encounter")
		_check(events.any(func(e):return e.kind=="loot_recovery_drop" and str(e.cause).begins_with("carrier")),"Actual carrier low health/wound triggers drop, not escort-only")
	if resumed:
		_check(recoveries.is_empty() and int(r.recovery.recoveries)==int(at_load.recovery.recoveries),"Native recovered carried source preserves exact previous recovery with no replay")
	else:_check(recovered and recoveries.size()==1,"Exactly one physical recovery of existing nonspendable payload")
	if recoveries.size()==1:
		var e:Dictionary=recoveries[0]
		_check(is_equal_approx(float(e.home_before),float(e.home_after)) and is_equal_approx(float(e.victim_before),float(e.victim_after)) and float(e.carrier_distance)<=1.8 and float(e.escort_distance)<=4.0,"Actual physical recovery no new debit or credit")
	_check(finished and deliveries.size()==1,"Actual recovered load reaches native home pit and pays once")
	if deliveries.size()==1:
		var e:Dictionary=deliveries[0]
		_check(is_equal_approx(float(e.after)-float(e.before),5.0) and is_equal_approx(float(e.production_before),float(e.production_after)) and is_equal_approx(float(e.nonprod_after)-float(e.nonprod_before),5.0),"Exact native non-production recovery credit")
	var before:float=state.factions[raid_home].resources.food
	_check(not Loot.recover(state,g,r,null,null) and not Loot.deliver(state,g,r,null) and is_equal_approx(before,float(state.factions[raid_home].resources.food)),"Repeat wrong actor / terminal recovery and delivery refused")
	_check(state.save_game() and state.read_campaign_save().has("data"),"Actual native recovery terminal or stranded save accepted")
	snapshot.evidence={"dropped":dropped,"recovered":recovered,"delivered":finished,"damage_seen":damage_seen,"carrier_start_hp":hp0}

func _capture_r(r:Dictionary,label:String)->void:
	if not is_instance_valid(camera):return
	var p:Vector3=Loot.vec(r.position)
	var u:Node3D=state.travelling_groups._unit(state,int(r.carrier))
	if r.phase=="carried" and is_instance_valid(u):p=u.global_position
	camera.global_position=p+Vector3(6.0,7.0,5.5);camera.look_at(p+Vector3.UP*.65)
	view_label.text="EARTHROOT | RAID RECOVERY | "+label.to_upper()
	if is_instance_valid(state.world_node._terrain):state.world_node._terrain.stream(p,p)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join("recovery-"+label+".jpg"),.94)

func _finish_review(r:Dictionary)->void:
	snapshot.checks=checks;snapshot.failures=failures;snapshot.receipt=r.duplicate(true);snapshot.events=state.get_meta("earthroot_raid_review_events",[])
	var f:=FileAccess.open(out.path_join("raid-recovery-results.json"),FileAccess.WRITE)
	if f!=null:f.store_string(JSON.stringify(snapshot,"	"))
	print("EARTHROOT RAID RECOVERY checks=",checks," failures=",failures)
