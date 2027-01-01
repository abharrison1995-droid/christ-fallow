extends "res://scripts/tools/verify_earthroot_hunt_review.gd"
const Upkeep=preload("res://scripts/core/colony_upkeep.gd")
var loaded_units:Dictionary={}
var owned:bool=false

func _run()->void:
	out=_arg("--out-dir","")
	var source:=_arg("--source-save","")
	owned="--owned-dusk" in OS.get_cmdline_user_args()
	if not _check(Harness.isolated_user_data() and ("--liberated-supper-review" in OS.get_cmdline_user_args() or "--supper-off-control" in OS.get_cmdline_user_args()) and source.is_absolute_path() and (source.contains("earthrootcorrupt_04native") or source.contains("earthrootnet_01") or source.contains("liberatedsupper_")) and FileAccess.file_exists(source),"Opt-in generated real campaign fixture only"):quit(1);return
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	state=root.get_node("GameState")
	if owned:
		state.set_meta("household_review_enabled",true);state.set_meta("earthroot_review_owners",[0,7,8])
	if not _check(not FileAccess.file_exists(state.CAMPAIGN_SAVE_PATH) and DirAccess.copy_absolute(source,ProjectSettings.globalize_path(state.CAMPAIGN_SAVE_PATH))==OK,"Clean isolated save"):quit(1);return
	var title:Node=load("res://scenes/ui/title_screen.tscn").instantiate();root.add_child(title)
	await _steps(10);title._start.grab_focus();_key(KEY_ENTER);await _steps(30);title._continue.grab_focus();_key(KEY_ENTER)
	if not _check(await Harness.wait_for_launch(self,title),"Actual title Continue"):quit(1);return
	for i in 1800:
		await process_frame
		if state.game_active and state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():break
	if not _check(state.game_active and state.valley_nav.is_ready(),"Native world ready"):quit(1);return
	state.day_length_seconds=36000.0;state.bandit_grace_remaining=10000.0
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	_setup_view()
	if "--supper-off-control" in OS.get_cmdline_user_args():await _off_control()
	elif owned:await _owned()
	else:await _authored(raw)
	print("LIBERATED SUPPER checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func _authored(raw:Dictionary)->void:
	var camp=state.shrines.camp
	if not _check(camp.stage=="free" and camp.village!=null and camp.village.completed==3 and not camp.village.pending,"Native authored win and rebuilt camp from genuine previous verifier"):return
	var village=camp.village
	var expected:Array=[]
	for lane in 6:
		if int(camp.living)&(1<<lane):expected.append("first_liberation:%d"%lane)
	var chief:Node3D=state.get_faction_leader(0)
	_check(chief.global_position.distance_to(camp.point)<64.0,"Player actually saved near recovered camp")
	for i in 180:
		await physics_frame
		if village.residents.size()==expected.size() and village.buildings.size()==3:break
	if not _check(village.residents.size()==expected.size() and village.buildings.size()==3,"Existing stable survivors and built native fire/store/lodge mounted"):return
	var ids:Array=village.residents.values().map(func(a):return str(a.get_meta("resident_id")))
	ids.sort();expected.sort()
	_check(ids==expected,"Same survivor lanes as genuine liberation")
	var stock:Dictionary=village.pack().duplicate(true)
	var native_history:int=state.world_history.entries.filter(func(e):return str(e.get("summary","")).begins_with("Camp liberated")).size()
	var at:Vector3=camp.point
	if "--supper-cold" not in OS.get_cmdline_user_args():
		state.time_of_day=17.995;state.current_phase=state.get_schedule_phase(state.time_of_day)
		state.day_length_seconds=600.0
		await _capture_hunt(at,"AUTHORED CAMP | Before dusk","neutral-before")
		for i in 120:
			await physics_frame
			if state.current_phase==GameData.SchedulePhase.DUSK_HEARTH:break
		state.day_length_seconds=36000.0
	else:
		_check(state.current_phase==GameData.SchedulePhase.DUSK_HEARTH,"Cold Continue retains native evening phase")
	_check(state.current_phase==GameData.SchedulePhase.DUSK_HEARTH,"Native schedule reached dusk")
	for i in 900:
		await physics_frame
		if village.supper_arrivals.size()==expected.size():break
	var arrived:Array=village.supper_arrivals.keys()
	_check(arrived.size()==expected.size(),"Every actual surviving lane approaches original hearth")
	var distances:=[]
	for actor in village.residents.values():
		distances.append(actor.global_position.distance_to(village.buildings[0].global_position))
	_check(distances.all(func(d):return float(d)>=2.6 and float(d)<=3.8),"All visible survivors stand/relax around native fire "+str(distances))
	_check(village.supper_arrivals.values().has("RELAX_EAT") and village.supper_arrivals.values().has("RELAX_TALK"),"Existing eat/chat animation states used")
	_check(village.pack()==stock and not village.stock.has("food"),"Presentation does not invent neutral food or change recovery stock")
	var same:Array=village.residents.values().map(func(a):return str(a.get_meta("resident_id")))
	same.sort()
	_check(same==expected and state.shrines.active.is_empty() and camp.stage=="free","No duplicate residents, reward or reactivated encounter")
	_check(state.world_history.entries.filter(func(e):return str(e.get("summary","")).begins_with("Camp liberated")).size()==native_history,"No repeated liberation history event during dusk")
	await _capture_hunt(at,"AUTHORED CAMP | First observed dusk (visual only)","neutral-supper")
	_check(state.save_game(),"Actual save after ordinary dusk")
	if "--supper-cold" not in OS.get_cmdline_user_args():
		state.time_of_day=8.0;state.current_phase=state.get_schedule_phase(state.time_of_day)
		for i in 60:await physics_frame
		_check(village.supper_arrivals.is_empty(),"Dawn returns to original routine")
	var file:=FileAccess.open(out.path_join("supper-results.json"),FileAccess.WRITE)
	if file!=null:file.store_string(JSON.stringify({"ids":ids,"distances":distances,"arrived":arrived,"checks":checks,"failures":failures,"scope":"neutral authored survivor animation; no neutral food simulation"},"\t"))

func _owned()->void:
	# Real native ordinary independent owner dusk, then actual native midnight.
	hunt=Hunt.new()
	hunt.setup(state);hunt.auto_mode=false;state.set_meta("earthroot_hunt_review",hunt)
	var fid:=8
	var units:Array=state.get_faction_units(fid,true).filter(func(u):return not u.is_leader and not u.is_child and not u.is_wounded and not u.is_dead)
	if not _check(not units.is_empty(),"Actual local independent adult workers"):return
	var at:Vector3=state.factions[fid].camp_position
	var old_day:int=state.day_count
	state.time_of_day=17.995;state.current_phase=state.get_schedule_phase(state.time_of_day);state.day_length_seconds=600.0
	for i in 120:
		await physics_frame
		if state.current_phase==GameData.SchedulePhase.DUSK_HEARTH:break
	state.day_length_seconds=36000.0
	_check(state.current_phase==GameData.SchedulePhase.DUSK_HEARTH,"Real ordinary settlement native dusk")
	var meal:Node=null
	for i in 5400:
		await physics_frame
		for u in units:
			if is_instance_valid(u) and u.relax_activity=="RELAX_EAT" and u._dusk_eaten_today==old_day and u.global_position.distance_to(at)<6.5 and Vector2(u.velocity.x,u.velocity.z).length()<.2:
				meal=u;break
		if is_instance_valid(meal):break
	var fed:Array=units.filter(func(u):return is_instance_valid(u) and u._dusk_eaten_today==old_day)
	_check(is_instance_valid(meal),"Actual independent native resident eats at own hearth")
	_check(not fed.is_empty(),"Native once-per-day dusk marker on arrived workers")
	_check(state.day_count==old_day and not hunt.events.any(func(e):return e.kind=="native_ration"),"No extra day/ration during dusk presentation")
	await _capture_hunt(at,"NATIVE TRIBAL HEARTH | actual ordinary dusk","owned-supper")
	_check(state.save_game(),"Actual pre-midnight ordinary dusk save")
	# Existing timekeeping settles the real day rather than direct duplicate charge.
	state.time_of_day=23.99;state.day_length_seconds=30.0
	for i in 180:
		await physics_frame
		if state.day_count>old_day:break
	state.day_length_seconds=36000.0
	_check(state.day_count==old_day+1 and state.last_settled_day==old_day,"Actual native midnight settled exactly one day")
	var rations:Array=hunt.events.filter(func(e):return e.kind=="native_ration" and int(e.owner)==fid and int(e.day)==old_day)
	_check(rations.size()==1 and is_equal_approx(float(rations[0].before)-float(rations[0].after),float(rations[0].paid)) and is_equal_approx(float(rations[0].paid),float(rations[0].required)),"Actual exact single local native daily ration")
	await _steps(180)
	_check(hunt.events.filter(func(e):return e.kind=="native_ration" and int(e.owner)==fid and int(e.day)==old_day).size()==rations.size(),"No duplicate local ration")
	var file:=FileAccess.open(out.path_join("supper-results.json"),FileAccess.WRITE)
	if file!=null:file.store_string(JSON.stringify({"eligible":units.size(),"fed":fed.size(),"meal_id":meal.unit_id if is_instance_valid(meal) else -1,"ration":rations,"checks":checks,"failures":failures},"	"))

func _off_control()->void:
	var camp=state.shrines.camp
	if not _check(not "--liberated-supper-review" in OS.get_cmdline_user_args() and camp.stage=="free" and camp.village!=null and camp.village.completed==3,"Native recovered camp, new feature flag absent"):return
	var village=camp.village
	state.time_of_day=17.995;state.current_phase=state.get_schedule_phase(state.time_of_day);state.day_length_seconds=600.0
	for i in 120:
		await physics_frame
		if state.current_phase==GameData.SchedulePhase.DUSK_HEARTH:break
	state.day_length_seconds=36000.0
	var prior:Dictionary=village.pack()
	await _steps(240)
	_check(state.current_phase==GameData.SchedulePhase.DUSK_HEARTH and village.residents.size()==3,"Original native dusk and three survivors")
	_check(village.supper_arrivals.is_empty() and village.supper_targets.is_empty(),"Opt-in supper adapter absent in default")
	_check(village.pack()==prior,"No changed neutral recovery stock in default path")