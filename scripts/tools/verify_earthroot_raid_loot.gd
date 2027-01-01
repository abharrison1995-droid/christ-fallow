extends "res://scripts/tools/verify_earthroot_empty_raid.gd"
## Real two-camp storage contact trial. Never stage a debit, delivery, hit or receipt.
const Loot=preload("res://scripts/core/raid_loot_review.gd")
var loot_guard:Dictionary={}
var loot_trace:Array=[]

func _prepare_extra_fixture()->bool:
	if _arg("--raid-loot-favourable","")!="1":return true
	var defenders:Array=state.get_faction_units(target,true).filter(func(u):return not u.is_leader and not u.is_child and not u.is_wounded and u.role==Data.Role.WARRIOR and int(u.travel_group_id)<0)
	if not _check(defenders.size()==2,"Controlled favorable fixture uses two original B guards, no replacement spawn"):return false
	var origin:Vector3=state.factions[target].camp_position
	var away:Vector3=(origin-state.factions[home].camp_position);away.y=0;away=away.normalized()
	var nav:RefCounted=state.get_overhaul_navigation()
	var goal:=Vector3.INF
	for angle in [0.0,.5,-.5,1.0,-1.0]:
		var candidate:Vector3=nav.ground(origin+away.rotated(Vector3.UP,angle)*400.0)
		if candidate.is_finite() and not nav.is_cell_blocked(nav.world_to_cell(candidate)) and Regional.Placement.is_dry(nav,candidate) and nav.can_traverse(origin+away*7.0,candidate):
			goal=candidate;break
	if not goal.is_finite():
		goal=nav.ground(origin+away*360.0)
	if not _check(goal.is_finite() and Regional.Placement.is_dry(nav,goal) and Design.xy(goal).distance_to(Design.xy(origin))>300.0,"Actual distant scout destination, not teleport"):return false
	var gid:int=state.travelling_groups.launch_group(state,"scout",target,defenders,origin,goal)
	if not _check(gid>0,"Controlled native scout assignment for two existing defenders"):return false
	var scout:Dictionary=state.travelling_groups.groups[gid]
	for tick in 1800:
		await physics_frame
		if tick%15!=0:continue
		if defenders.all(func(u):return is_instance_valid(u) and Design.xy(u.global_position).distance_to(Design.xy(origin))>65.0):
			var ds:Array=defenders.map(func(u):return {"id":u.unit_id,"distance":Design.xy(u.global_position).distance_to(Design.xy(origin))})
			Raid.log_event(state,"loot_fixture_guards_actual_scout",{},{"group":gid,"defenders":ds,"destination":str(goal)})
			_check(scout.state=="live","Both original guards physically depart on actual native scout duty")
			return scout.state=="live"
	_check(false,"Actual guard departure not proven; no favorable raid dispatch")
	return false

func _watch_group(max_ticks:int)->void:
	if not Loot.enabled():
		await super._watch_group(max_ticks)
		_check(Loot.packet(state).is_empty(),"Matching favorable native R2 without loot flag: no receipt created")
		return
	var group:Dictionary=state.travelling_groups.groups.get(seen_group,{})
	if not _check(not group.is_empty() and group.has("review_loot_op"),"Actual native raid has one bound loot operation"):return
	var r:Dictionary=Loot.record(state,group)
	if not _check(not r.is_empty() and r.phase in ["planned","approach","carried"],"Actual native receipt exists before transfer"):return
	var actual_pickup:=false;var actual_delivery:=false;var seen_approach:=false;var checked_remote:=false;var checked_duplicate:=false
	var started_carried:bool=r.phase=="carried";var captured_transport:=false
	if started_carried:
		actual_pickup=true
		var actor:Node3D=Loot.member(state,group,int(r.carrier))
		_check(is_instance_valid(actor) and actor.has_meta("raid_review_carry") and actor.get_node_or_null("RaidLootBundle_%d"%int(r.id))!=null,"Actual cold carrier retains original visible receipt")
		await _raid_capture(group,"loot-cold-carrier")
	for tick in max_ticks:
		await physics_frame
		if tick%5!=0:continue
		var a:Node3D=Loot.authority(state,r,true)
		var b:Node3D=Loot.authority(state,r,false)
		var carrier:Node3D=Loot.member(state,group,int(r.carrier))
		var escort:Node3D=Loot.member(state,group,int(r.escort))
		if r.phase=="approach":
			if not seen_approach:seen_approach=true;await _raid_capture(group,"loot-approach")
			if not checked_remote and is_instance_valid(carrier) and is_instance_valid(b) and carrier.global_position.distance_to(b.global_position)>Loot.REACH:
				var old_a:float=state.factions[home].resources.food;var old_b:float=state.factions[target].resources.food
				_check(not Loot.seize(state,group,r,carrier) and is_equal_approx(old_a,float(state.factions[home].resources.food)) and is_equal_approx(old_b,float(state.factions[target].resources.food)),"Remote actual carrier cannot debit")
				checked_remote=true
		if r.phase=="carried" and not actual_pickup:
			actual_pickup=true
			_check(is_instance_valid(carrier) and carrier.has_meta("raid_review_carry") and carrier.get_node_or_null("RaidLootBundle_%d"%int(r.id))!=null,"Actual physical carrier displays one separate bundle")
			_check(float(r.amount)==Loot.AMOUNT and group.cargo.is_empty() and group.return_cargo.is_empty(),"One pending nonspendable exact receipt; native generic cargo empty")
			var old_a:float=state.factions[home].resources.food;var old_b:float=state.factions[target].resources.food
			_check(not Loot.seize(state,group,r,carrier) and not Loot.deliver(state,group,r,escort) and is_equal_approx(old_a,float(state.factions[home].resources.food)) and is_equal_approx(old_b,float(state.factions[target].resources.food)),"Duplicate debit and wrong carrier delivery rejected")
			checked_duplicate=true
			_check(state.save_game() and state.read_campaign_save().has("data"),"Actual carried receipt native snapshot accepted")
			_check(DirAccess.copy_absolute(ProjectSettings.globalize_path(state.CAMPAIGN_SAVE_PATH),out.path_join("qa-carried-save.json"))==OK,"Preserve actual isolated carried snapshot before terminal overwrite")
			await _raid_capture(group,"loot-picked-up")
			if _arg("--raid-loot-checkpoint-only","")=="1":break
		if r.phase=="carried" and not captured_transport and is_instance_valid(carrier) and carrier.global_position.distance_to(Loot.vec(r.victim_pit))>25.0:
			captured_transport=true;await _raid_capture(group,"loot-carried-home")
		if r.phase=="delivered" and not actual_delivery:
			actual_delivery=true;await _raid_capture(group,"loot-delivered")
			var old:float=state.factions[home].resources.food
			_check(not Loot.deliver(state,group,r,carrier) and is_equal_approx(float(state.factions[home].resources.food),old),"Repeat terminal credit rejected")
		if tick%60==0:
			var cpos:String=str(carrier.global_position) if is_instance_valid(carrier) else ""
			var epos:String=str(escort.global_position) if is_instance_valid(escort) else ""
			var distance:float=carrier.global_position.distance_to(b.global_position) if is_instance_valid(carrier) and is_instance_valid(b) else -1.0
			loot_trace.append({"tick":tick,"phase":r.phase,"leg":group.leg,"members":group.live_ids.duplicate(),"carrier":r.carrier,"escort":r.escort,"carrier_pos":cpos,"escort_pos":epos,"carrier_hp":float(carrier.hp) if is_instance_valid(carrier) else -1.0,"escort_hp":float(escort.hp) if is_instance_valid(escort) else -1.0,"escort_distance":carrier.global_position.distance_to(escort.global_position) if is_instance_valid(carrier) and is_instance_valid(escort) else -1.0,"target_distance":distance,"reason":Loot.seizure_reason(state,group,r,carrier) if r.phase=="approach" else "","amount":r.amount})
		if r.phase=="held":await _raid_capture(group,"loot-held");break
		if group.finished or group.get("review_route_hold",false):break
	var events:Array=state.get_meta("earthroot_raid_review_events",[])
	var picked:Array=events.filter(func(e):return e.kind=="loot_seized" and int(e.op)==int(r.id))
	var deposited:Array=events.filter(func(e):return e.kind=="loot_delivered" and int(e.op)==int(r.id))
	if not started_carried:
		_check(actual_pickup and picked.size()==1,"Actual one physical victim debit, never assumed")
		if picked.size()==1:
			var e:Dictionary=picked[0]
			_check(is_equal_approx(float(e.before)-float(e.after),Loot.AMOUNT) and is_equal_approx(float(e.home_before),float(e.home_after)) and float(e.distance)<=Loot.REACH,"Exact native victim debit at actual pit; no remote home credit")
		_check(checked_remote and checked_duplicate,"Physical remote and duplicate negative tests")
	if _arg("--raid-loot-checkpoint-only","")!="1":
		_check(actual_delivery and deposited.size()==1 and r.phase=="delivered","One actual home pit delivery")
		if deposited.size()==1:
			var e:Dictionary=deposited[0]
			_check(is_equal_approx(float(e.after)-float(e.before),Loot.AMOUNT) and is_equal_approx(float(e.production_before),float(e.production_after)) and is_equal_approx(float(e.nonprod_after)-float(e.nonprod_before),Loot.AMOUNT) and float(e.distance)<=Loot.REACH,"Exact non-production native home credit at actual contact")
		_check(group.finished,"Native raid completes after physical delivery")
		_check(state.save_game() and state.read_campaign_save().has("data"),"Actual terminal native receipt save")
	evidence_flags={"receipt":r.duplicate(true),"actual_pickup":actual_pickup,"actual_delivery":actual_delivery,"started_carried":started_carried,"trace":loot_trace}
	print("LOOT REVIEW OBSERVED ",r.phase," carrier ",r.carrier," escort ",r.escort," pickup ",actual_pickup," delivered ",actual_delivery)

func _raid_capture(group:Dictionary,label:String)->void:
	if not is_instance_valid(camera):return
	var r:Dictionary=Loot.record(state,group)
	var actor:Node3D=Loot.member(state,group,int(r.get("carrier",0))) if not r.is_empty() else null
	var members:Array=state.travelling_groups.live_members(state,group)
	var point:Vector3=actor.global_position if is_instance_valid(actor) else (Loot.vec(r.position) if r.get("phase","")=="held" else (members[0].global_position if not members.is_empty() else state.factions[home].camp_position))
	var offset:Vector3=Vector3(4.0,3.7,5.0) if label in ["loot-picked-up","loot-delivered","loot-held","loot-cold-carrier","loot-carried-home"] else Vector3(10,9,13)
	camera.global_position=point+offset;camera.look_at(point+Vector3.UP)
	view_label.text="EARTHROOT | PHYSICAL RAID LOOT | "+label.to_upper()
	if is_instance_valid(state.world_node._terrain):state.world_node._terrain.stream(point,point)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join("raid-"+label+".jpg"),.94)