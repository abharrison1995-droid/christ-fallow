extends "res://scripts/tools/verify_earthroot_hunt_review.gd"
const Travel=preload("res://scripts/tools/travel_time.gd")
var shelter_results:Dictionary={}
func _run()->void:
	out=_arg("--out-dir","")
	var source:=_arg("--source-save","")
	if not _check(Harness.isolated_user_data() and ("--earthroot-civilian-shelter-review" in OS.get_cmdline_user_args() or "--shelter-off" in OS.get_cmdline_user_args()) and (source.contains("earthroothunt_food06ready") or source.contains("earthrootshelter_")) and FileAccess.file_exists(source),"Generated native prepared-food fixture only"):quit(1);return
	state=root.get_node("GameState")
	state.set_meta("household_review_enabled",true);state.set_meta("earthroot_review_owners",[0,7,8])
	if not _check(not FileAccess.file_exists(state.CAMPAIGN_SAVE_PATH) and DirAccess.copy_absolute(source,ProjectSettings.globalize_path(state.CAMPAIGN_SAVE_PATH))==OK,"Clean isolated generated campaign slot"):quit(1);return
	var title:Node=load("res://scenes/ui/title_screen.tscn").instantiate();root.add_child(title)
	await _steps(10);title._start.grab_focus();_key(KEY_ENTER);await _steps(30);title._continue.grab_focus();_key(KEY_ENTER)
	if not _check(await Harness.wait_for_launch(self,title),"Actual title Continue"):quit(1);return
	for i in 1800:
		await process_frame
		if state.game_active and state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():break
	if not _check(state.game_active and state.valley_nav.is_ready() and state.has_meta("earthroot_hunt_review"),"Native world and actual cargo coordinator ready"):quit(1);return
	state.day_length_seconds=36000.0;state.bandit_grace_remaining=10000.0
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	hunt=state.get_meta("earthroot_hunt_review")
	_setup_view()
	if "--shelter-off" in OS.get_cmdline_user_args():await _off()
	elif "--shelter-cold" in OS.get_cmdline_user_args():await _cold()
	else:await _threat()
	var f:=FileAccess.open(out.path_join("shelter-results.json"),FileAccess.WRITE)
	if f!=null:f.store_string(JSON.stringify({"checks":checks,"failures":failures,"result":shelter_results,"events":hunt.events},"\t"))
	print("EARTHROOT SHELTER checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func _carrier(row:Dictionary)->Node3D:
	var id:int=int(row.get("ready_carrier",0))
	for u in state.get_faction_units(row.owner,true):
		if int(u.unit_id)==id:return u
	return null

func _threat()->void:
	if not _check(hunt.rows.size()==1,"One actual existing prepared payload"):return
	var row:Dictionary=hunt.rows.values()[0]
	if not _check(row.phase=="ready","Original prepared cargo, not yet credited"):return
	for i in 500:
		await physics_frame
		if row.get("ready_held",false):break
	var u:=_carrier(row)
	if not _check(is_instance_valid(u) and row.get("ready_held",false),"One actual native prepared carrier"):return
	var original:Dictionary=hunt.ledger.inspect_claim(row.id,row.site,row.owner)
	var at:Vector3=u.global_position
	var chosen:=Vector3.INF
	var housing:Script=load("res://scripts/core/housing_system.gd")
	# Stage only enemy positioning on verified terrain. Native hostility/AI/contact are unchanged.
	var best:=INF
	var targets:Array=[]
	state.set_manual_pause(true)
	for i in 24:
		var point:Vector3=state.ground_for_overhaul(at+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/24.0)*6.4)
		if not point.is_finite() or state.valley_nav.is_cell_blocked(state.valley_nav.world_to_cell(point)) or not state.world_node.footprint_obstruction(point,.7).is_empty():continue
		for hut in state.get_faction_buildings(0,"SLEEPING_HUT",true):
			for rest:Vector3 in housing.rest_slots(state,hut,0):
				if not rest.is_finite() or rest.distance_to(point)<at.distance_to(point)+.6 or state.valley_nav.is_cell_blocked(state.valley_nav.world_to_cell(rest)):continue
				var away:Vector3=(rest-hut.global_position).slide(Vector3.UP).normalized()
				var towards:Vector3=(point-hut.global_position).slide(Vector3.UP).normalized()
				if away.dot(towards)>-.3:continue
				var d:=at.distance_to(rest)
				if d<35.0:targets.append({"distance":d,"enemy":point,"rest":rest})
	targets.sort_custom(func(a,b):return float(a.distance)<float(b.distance))
	for candidate in targets.slice(0,16):
		var reply:Dictionary=await Travel.path_reply(self,state.valley_nav,at,candidate.rest)
		var path:PackedVector3Array=reply.get("path",PackedVector3Array())
		if not path.is_empty():
			chosen=candidate.enemy;best=float(candidate.distance);break
	state.set_manual_pause(false)
	print("SHELTER PREFLIGHT candidates=",targets.size()," range=",best," chosen=",chosen)
	if not _check(chosen.is_finite(),"Dry staged hostile approach allowing a reachable exterior shelter"):return
	var enemy:Node3D=state.faction_controllers[5].spawn_colonist(chosen,GameData.Lineage.CAVEMAN,GameData.Gender.MALE,GameData.Role.WARRIOR,false,false,true,"Shelter review aggressor")
	if not _check(is_instance_valid(enemy) and state.is_hostile(u.faction_id,enemy.faction_id),"Actual hostile native warrior, no forced attack/damage"):return
	var first:int=hunt.events.size()
	var start_food:float=state.factions[0].resources.food
	var carrier_id:int=int(u.unit_id)
	var hp:float=u.hp
	var dropped:=false;var arrived:=false
	for tick in 1800:
		await physics_frame
		if not dropped and hunt.events.slice(first).any(func(e):return e.kind=="prepared_threat_drop"):
			dropped=true
			var mid:Dictionary=hunt.ledger.inspect_claim(row.id,row.site,row.owner)
			_check(mid.state=="ready" and mid.input==original.input and not row.ready_held,"Native threat put down same uncredited prepared payload")
			_check(is_instance_valid(row.prop),"Actual ground bundle retained")
			_check(state.save_game(),"Genuine save during dropped cargo threat")
			DirAccess.copy_absolute(ProjectSettings.globalize_path(state.CAMPAIGN_SAVE_PATH),out.path_join("shelter-mid.json"))
			await _capture_hunt(row.position,"SHELTER | Native danger, prepared bundle laid down","shelter-drop")
			await _capture_hunt(row.position,"SHELTER | Same actual bundle on ground","shelter-drop-close")
		if hunt.events.slice(first).any(func(e):return e.kind=="prepared_shelter_arrived"):
			arrived=true
			await _capture_hunt(u.global_position,"SHELTER | Native reachable hut exterior","shelter-arrived")
			await _capture_hunt(u.global_position,"SHELTER | Reachable exterior beside original hut","shelter-arrived-close")
			break
		if row.phase=="delivered" or not is_instance_valid(u) or u.is_dead or u.is_wounded:break
	_check(dropped,"Actual native civilian threat was observed")
	_check(arrived,"Original carrier reached an actual reachable exterior shelter")
	# If the native enemy still exists, this QA fixture stages its departure.
	# No damage, attack timing, immunity or reward is injected.
	var departed:bool=is_instance_valid(enemy)
	if departed:enemy.queue_free()
	for tick in 12000:
		await physics_frame
		if row.phase=="delivered":break
	var events:Array=hunt.events.slice(first)
	var deposits:Array=events.filter(func(e):return e.kind=="deposited" and int(e.id)==int(row.id))
	_check(events.any(func(e):return e.kind=="prepared_shelter_resume"),"Native threat subsided and original cargo route resumes")
	_check(row.phase=="delivered" and deposits.size()==1 and deposits[0].payload==original.input and deposits[0].credited==original.input,"Exact original payload credited once after interruption")
	_check(hunt.ledger.claim_deposit(row.id,row.site,row.owner).is_empty(),"Duplicate payout rejected")
	if row.phase=="delivered":await _capture_hunt(row.position,"SHELTER | Original prepared payload safely delivered","shelter-delivered")
	_check(state.save_game(),"Native terminal campaign save")
	shelter_results={"carrier":carrier_id,"hp_before":hp,"hp_after":u.hp if is_instance_valid(u) else 0,"initial_food":start_food,"actual_no_damage_injection":true,"enemy_departure_staged":departed,"events":events}

func _cold()->void:
	if not _check(hunt.rows.size()==1,"Original one restored cargo"):return
	var row:Dictionary=hunt.rows.values()[0]
	var original:Dictionary=hunt.ledger.inspect_claim(row.id,row.site,row.owner)
	_check(original.state in ["ready","claimed"],"Actual saved cargo identity/phase restored")
	for enemy in state.get_faction_units(5,true):
		if str(enemy.unit_name)=="Shelter review aggressor":enemy.queue_free()
	for i in 12000:
		await physics_frame
		if row.phase=="delivered":break
	var ds:Array=hunt.events.filter(func(e):return e.kind=="deposited" and int(e.id)==int(row.id))
	_check(row.phase=="delivered","Native restored bundle reaches store")
	_check(ds.size()==(0 if original.state=="claimed" else 1),"Actual restored cargo exact once, no replay")
	if not ds.is_empty():_check(ds[0].payload==original.input and ds[0].credited==original.input,"Original exact materials retained")
	_check(hunt.ledger.claim_deposit(row.id,row.site,row.owner).is_empty(),"Terminal duplicate denied")
	await _capture_hunt(row.position,"SHELTER | Cold Continue actual cargo","shelter-cold")

func _off()->void:
	if not _check(not "--earthroot-civilian-shelter-review" in OS.get_cmdline_user_args() and hunt.rows.size()==1,"Original prepared cargo, shelter flag absent"):return
	var row:Dictionary=hunt.rows.values()[0]
	var original:Dictionary=hunt.ledger.inspect_claim(row.id,row.site,row.owner)
	for i in 12000:
		await physics_frame
		if row.phase=="delivered":break
	var deposits:Array=hunt.events.filter(func(e):return e.kind=="deposited" and int(e.id)==int(row.id))
	_check(row.phase=="delivered" and deposits.size()==1 and deposits[0].credited==original.input,"Original native prepared delivery unchanged")
	_check(not hunt.events.any(func(e):return str(e.kind).begins_with("prepared_shelter") or e.kind=="prepared_threat_drop"),"No opt-in shelter behavior in original path")
