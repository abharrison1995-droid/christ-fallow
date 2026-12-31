extends "res://scripts/tools/verify_household_homes.gd"
## Cold load of real mid-build/completed review fixtures, never a personal save.
const Probe=preload("res://scripts/tools/regional_household_probe.gd")
const Policy=preload("res://scripts/tools/town_growth_policy.gd")
var loaded_resources:Dictionary={}
var loaded_buildings:Array=[]
var loaded_units:Array=[]

func _sample_loaded()->void:
	loaded_resources=state.factions[0].resources.duplicate(true)
	for b in state.get_faction_buildings(0,"SLEEPING_HUT",false):loaded_buildings.append(b.serialize())
	for u in state.get_faction_units(0,true):loaded_units.append(u.serialize())

func _run()->void:
	out=_arg("--out-dir","")
	var source:=_arg("--source-save","")
	var phase:=_arg("--phase","after")
	if not _check(Harness.isolated_user_data() and source.is_absolute_path() and source.contains("towngrowth_") and FileAccess.file_exists(source) and phase in ["mid","after"],"Isolated native town fixture only"):
		quit(1);return
	state=root.get_node("GameState")
	state.set_meta("household_review_enabled",true)
	state.set_meta("regional_town_growth_review",true)
	var saved:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	if not _check(not FileAccess.file_exists(state.CAMPAIGN_SAVE_PATH) and DirAccess.copy_absolute(source,ProjectSettings.globalize_path(state.CAMPAIGN_SAVE_PATH))==OK,"Fresh title Continue slot copied from fixture only"):
		quit(1);return
	state.campaign_loaded.connect(_sample_loaded,CONNECT_ONE_SHOT)
	var title:Node=load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await _steps(10)
	title._start.grab_focus();_key(KEY_ENTER)
	await _steps(30)
	if not _check(not title._continue.disabled and title._continue.is_visible_in_tree(),"Native title recognizes saved town"):
		quit(1);return
	title._continue.grab_focus();_key(KEY_ENTER)
	if not _check(await Harness.wait_for_launch(self,title),"Real title Continue loads campaign"):
		quit(1);return
	for i in 1800:
		await process_frame
		if state.game_active and state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():break
	if not _check(state.game_active and state.valley_nav.is_ready(),"Loaded campaign navigation"):
		quit(1);return
	var expected_resources:Dictionary=saved.factions["0"].resources
	var resource_match:=not loaded_resources.is_empty()
	for k in expected_resources:
		if not is_equal_approx(float(expected_resources[k]),float(loaded_resources.get(k,-9999))):resource_match=false
	_check(resource_match,"Exact balances at load event, no duplicate construction payment")
	var expected:Array=saved.units.filter(func(u):return int(u.faction_id)==0)
	var errors:Array=[]
	for u in expected:
		var prior:Dictionary=u
		var record:Array=loaded_units.filter(func(m):return int(m.unit_id)==int(prior.unit_id))
		if record.size()!=1 or str(record[0].unit_name)!=str(prior.unit_name) or int(record[0].bed_slot_index)!=int(prior.bed_slot_index) or not _vec(record[0].home_hut_pos).is_equal_approx(_vec(prior.home_hut_pos)):errors.append(prior.unit_id)
	_check(expected.size()==loaded_units.size() and errors.is_empty(),"Exact saved identity, name and home/slot for each resident")
	var old_houses:Array=saved.buildings.filter(func(b):return int(b.faction_id)==0 and str(b.building_type)=="SLEEPING_HUT")
	var wrong:=0
	var pending:=0
	for b in old_houses:
		var prior:Dictionary=b
		if not bool(prior.is_constructed):pending+=1
		var record:Array=loaded_buildings.filter(func(m):return _vec(m.pos).distance_to(_vec(prior.pos))<.01)
		if record.size()!=1 or not is_equal_approx(float(record[0].build_progress),float(prior.build_progress)) or bool(record[0].is_constructed)!=bool(prior.is_constructed):wrong+=1
	_check(old_houses.size()==loaded_buildings.size() and wrong==0,"Exact number, position, progress and completion of all homes")
	_check(pending==(1 if phase=="mid" else 0),"Expected blueprint state in source and restored load")
	_check(state.get_faction_units(0,true).all(func(u):return not Houses.is_homeless(state,u)),"Every live resident retains usable claim")
	state.day_length_seconds=36000.0
	state.time_of_day=10.0;state.current_phase=state.get_schedule_phase(10.0)
	state.bandit_grace_remaining=10000.0
	for key in state.faction_controllers:
		if int(key)!=0:state.faction_controllers[key].set_process(false)
	if phase=="mid":
		for tick in 7200:
			await physics_frame
			if state.get_faction_buildings(0,"SLEEPING_HUT",false).all(func(b):return b.is_constructed):break
		_check(state.get_faction_buildings(0,"SLEEPING_HUT",false).all(func(b):return b.is_constructed),"Builder resumes unfinished home after cold Continue")
		_check(state.get_faction_buildings(0,"SLEEPING_HUT",false).size()==old_houses.size(),"No duplicate home created by Continue")
	else:
		var night:=await Probe._night(self,state,3)
		_check(night.arrived==night.eligible,"Third night actual assigned-bed arrivals %d/%d"%[night.arrived,night.eligible])
	print("TOWN CONTINUE ",phase," checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func _vec(v:Variant)->Vector3:
	if v is Vector3:return v
	return Vector3(float(v[0]),float(v[1]),float(v[2]))
