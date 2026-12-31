extends "res://scripts/tools/verify_household_homes.gd"
## Native cold Continue of regional fixture only. No personal campaign slot.
const RegionalProbe=preload("res://scripts/tools/regional_household_probe.gd")
func _run()->void:
	out=_arg("--out-dir","")
	var source:=_arg("--source-save","")
	var expected_path:=_arg("--expected","")
	if not _check(Harness.isolated_user_data() and source.is_absolute_path() and (source.contains("capitalgrowth_nights_") or source.contains("capitalgrowth_polish_") or source.contains("capitalgrowth_final_")) and FileAccess.file_exists(source) and FileAccess.file_exists(expected_path),"Fresh regional QA save and expected record"):
		quit(1)
		return
	state=root.get_node("GameState")
	state.set_meta("household_review_enabled",true)
	var expected:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(expected_path))
	_check(expected.city.household_probe.saved,"Review source fixture is an actual regional save")
	var save_data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	bed_records={}
	for u in save_data.get("units",[]):
		if int(u.faction_id)!=0:continue
		var hp:Array=u.home_hut_pos
		bed_records[str(int(u.unit_id))]={"home":Vector3(hp[0],hp[1],hp[2]),"slot":int(u.bed_slot_index)}
	if not _check(not FileAccess.file_exists(state.CAMPAIGN_SAVE_PATH),"Fresh isolated Continue slot"):
		quit(1)
		return
	var file:=FileAccess.open(state.CAMPAIGN_SAVE_PATH,FileAccess.WRITE)
	file.store_buffer(FileAccess.get_file_as_bytes(source))
	file.close()
	var title:Node=load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await _steps(10)
	title._start.grab_focus()
	_key(KEY_ENTER)
	await _steps(30)
	if not _check(not title._continue.disabled and title._continue.is_visible_in_tree(),"Title recognizes regional fixture"):
		quit(1)
		return
	title._continue.grab_focus()
	_key(KEY_ENTER)
	if not _check(await Harness.wait_for_launch(self,title),"Actual title Continue enters campaign"):
		quit(1)
		return
	for i in 1800:
		await process_frame
		if state.game_active and state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():break
	if not _check(state.game_active and is_instance_valid(state.player_controller) and state.valley_nav.is_ready(),"Actual loaded player and native navigation"):
		quit(1)
		return
	var restored:Array=state.get_faction_units(0,true)
	var mismatches:Array=[]
	for u in restored:
		var uid:=str(int(u.unit_id))
		var prior:Dictionary=bed_records.get(uid,{})
		if prior.is_empty() or (prior.home as Vector3).distance_to(u.home_hut_pos)>=.001 or int(prior.slot)!=int(u.bed_slot_index):
			mismatches.append({"unit_id":uid,"expected":str(prior),"actual_home":str(u.home_hut_pos),"actual_slot":u.bed_slot_index})
	for uid in bed_records:
		if not restored.any(func(u):return str(int(u.unit_id))==uid):mismatches.append({"missing_id":uid})
	print("REGIONAL CONTINUE ID MISMATCHES ",mismatches," save=",bed_records.size()," loaded=",restored.size())
	_check(restored.size()==bed_records.size() and mismatches.is_empty(),"Every stable identity, house and slot restored")
	_check(restored.all(func(u):return not Houses.is_homeless(state,u)),"Every reservation physically usable")
	var usable:=0
	var vacant:=0
	for hut in state.get_faction_buildings(0,"SLEEPING_HUT",true):
		var count:=Houses.rest_slots(state,hut,0).filter(func(p):return p.is_finite()).size()
		usable+=count
		if count>0 and Houses.occupants_of_hut(state,0,hut).is_empty():vacant+=1
	_check(usable>=restored.size()+6,"Native reserve survives load: %d places / %d vacant homes"%[usable,vacant])
	state.bandit_grace_remaining=10000.0
	state.day_length_seconds=36000.0
	for key in state.faction_controllers:
		if int(key)!=0:state.faction_controllers[key].set_process(false)
	var night:Dictionary=await RegionalProbe._night(self,state,3)
	_check(night.arrived==night.eligible,"Third night native simultaneous arrivals %d/%d"%[night.arrived,night.eligible])
	var result:=FileAccess.open(out.path_join("regional-cold-continue.json"),FileAccess.WRITE)
	result.store_string(JSON.stringify({"checks":checks,"failures":failures,"restored":restored.size(),"usable":usable,"vacant_homes":vacant,"night":night,"identity_mismatches":mismatches}, "	"))
	print("REGIONAL COLD CONTINUE checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
