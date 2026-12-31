extends "res://scripts/tools/verify_household_homes.gd"
## Cold title Continue of a previous isolated probe save. Never uses a normal save slot.
func _run()->void:
	out=_arg("--out-dir","")
	var source:=_arg("--source-save","")
	var expected_path:=_arg("--expected","")
	if not _check(Harness.isolated_user_data() and source.is_absolute_path() and source.contains("household_native_30_02") and FileAccess.file_exists(source) and FileAccess.file_exists(expected_path),"Isolated prior QA save and receipt"):
		quit(1)
		return
	state=root.get_node("GameState")
	state.set_meta("household_review_enabled",true)
	var expected:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(expected_path))
	bed_records=expected.beds
	if not _check(not FileAccess.file_exists(state.CAMPAIGN_SAVE_PATH),"Fresh candidate Continue slot"):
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
	if not _check(not title._continue.disabled and title._continue.is_visible_in_tree(),"Real title Continue recognizes native save"):
		quit(1)
		return
	title._continue.grab_focus()
	_key(KEY_ENTER)
	if not _check(await Harness.wait_for_launch(self,title),"Native title Continue finishes loading"):
		quit(1)
		return
	for i in 1800:
		await process_frame
		if state.game_active and state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():
			break
	if not _check(state.game_active and is_instance_valid(state.player_controller) and state.valley_nav.is_ready(),"Cold campaign world, native navigation and player loaded"):
		quit(1)
		return
	var restored:Array=state.get_faction_units(0,true)
	_check(restored.size()==bed_records.size() and restored.all(func(u):return bed_records.has(str(u.unit_id)) and bed_records[str(u.unit_id)].home==str(u.home_hut_pos) and bed_records[str(u.unit_id)].slot==u.bed_slot_index),"Cold Continue preserves every stable ID/home/slot")
	_check(restored.all(func(u):return not Houses.is_homeless(state,u)),"All restored reservations are physically usable")
	var usable:=0
	var vacant_homes:=0
	for h in state.get_faction_buildings(0,"SLEEPING_HUT",true):
		var count:=Houses.rest_slots(state,h,0).filter(func(p):return p.is_finite()).size()
		usable+=count
		if count>0 and Houses.occupants_of_hut(state,0,h).is_empty():
			vacant_homes+=1
	_check(usable>=restored.size()+6 and vacant_homes>0,"Actual reserve capacity: %d usable places, %d vacant usable homes for %d people"%[usable,vacant_homes,restored.size()])
	state.bandit_grace_remaining=10000.0
	state.day_length_seconds=36000.0
	for key in state.faction_controllers:
		if int(key)!=0:
			state.faction_controllers[key].set_process(false)
	if _arg("--lifecycle","0")=="1":
		await _lifecycle(restored,usable)
		return
	movie_mode=true
	var rest_camera:=Camera3D.new()
	root.add_child(rest_camera)
	var chosen:Node3D=null
	for u in restored:
		if not u.is_leader and not u.is_child and u.role!=Data.Role.WARRIOR:
			chosen=Houses.find_hut_at(state,0,u.home_hut_pos)
			if is_instance_valid(chosen):
				break
	if is_instance_valid(chosen):
		rest_camera.global_position=chosen.global_position+Vector3(10,8,12)
		rest_camera.look_at(chosen.global_position+Vector3.UP)
		rest_camera.make_current()
		state.hud_controller.hide()
	await _night(3)
	rest_camera.queue_free()
	state.hud_controller.show()
	# Capture the actual resting pose near a native dwelling, not a staged fake.
	var sleeping:Array=restored.filter(func(u):return is_instance_valid(u) and u.relax_activity=="RELAX_SLEEP")
	if not sleeping.is_empty():
		var sitter:Node3D=sleeping[0]
		var home:=Houses.find_hut_at(state,0,sitter.home_hut_pos)
		if is_instance_valid(home):
			var target:Vector3=sitter.global_position
			var outward:=Vector3(target.x-home.global_position.x,0,target.z-home.global_position.z).normalized()
			var shot:=Camera3D.new()
			root.add_child(shot)
			shot.global_position=target+outward*4.5+Vector3.UP*2.8
			shot.look_at(target.lerp(home.global_position,.45)+Vector3.UP*.65)
			shot.make_current()
			state.hud_controller.hide()
			await _steps(5)
			await _screen("actual-rest-home-closeup")
			shot.queue_free()
			state.hud_controller.show()
	await _ui_probe()
	var result:=FileAccess.open(out.path_join("household-cold-continue.json"),FileAccess.WRITE)
	result.store_string(JSON.stringify({"checks":checks,"failures":failures,"restored":restored.size(),"usable_places":usable,"vacant_homes":vacant_homes,"nights":night_records},"\t"))
	print("HOUSEHOLD COLD CONTINUE checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
## The existing live world supplies the wanderer and native faction conversion.
## Death is invoked through the existing native death routine, not a combat test.
func _lifecycle(restored:Array,usable:int)->void:
	var wanderers:Array=state.get_faction_units(-1,true).filter(func(u):return not u.is_dead and not u.is_child)
	if not _check(not wanderers.is_empty(),"Actual living wanderer exists in restored campaign"):
		quit(1)
		return
	var recruited:Node=wanderers[0]
	var recruit_id:int=recruited.unit_id
	var original_count:=restored.size()
	_check(state.recruit_wanderer(recruited) and recruited.faction_id==0,"Native wanderer recruitment conversion")
	_check(Houses.assign_bed(state,recruited) and not Houses.is_homeless(state,recruited),"New resident receives an actual usable slot")
	var hut:=Houses.find_hut_at(state,0,recruited.home_hut_pos)
	var slot:int=recruited.bed_slot_index
	var claim_count:=Houses.occupants_of_hut(state,0,hut).size()
	_check(state.get_faction_units(0,true).size()==original_count+1 and Houses.occupants_of_hut(state,0,hut).has(recruited),"New owner is present in the actual household directory")
	_check(restored.all(func(u):return bed_records[str(u.unit_id)].home==str(u.home_hut_pos) and bed_records[str(u.unit_id)].slot==u.bed_slot_index),"Recruitment preserves all existing assignments")
	recruited._die(null, -1)
	await _steps(30)
	_check(state.get_faction_units(0,true).size()==original_count and not Houses.occupants_of_hut(state,0,hut).has(recruited),"Native death removes deceased resident from live home")
	_check(Houses.occupants_of_hut(state,0,hut).size()==claim_count-1 and slot in Houses._free_slots(state,hut,0),"Exactly the deceased resident's slot becomes available")
	_check(restored.all(func(u):return bed_records[str(u.unit_id)].home==str(u.home_hut_pos) and bed_records[str(u.unit_id)].slot==u.bed_slot_index),"Death preserves other residents' reservations")
	var f:=FileAccess.open(out.path_join("household-lifecycle.json"),FileAccess.WRITE)
	f.store_string(JSON.stringify({"checks":checks,"failures":failures,"prior":original_count,"recruit_id":recruit_id,"slot":slot,"usable_places":usable},"	"))
	print("HOUSEHOLD LIFECYCLE checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
