extends "res://scripts/tools/verify_player_gathering.gd"
const Army=preload("res://scripts/core/army_upkeep_review.gd")

func _run()->void:
	var source:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source-save="):
			source=arg.trim_prefix("--source-save=")
	if not _check(Stroke.isolated_user_data() and Army.enabled() and source.is_absolute_path() and source.contains("armyupkeepreview") and FileAccess.file_exists(source),"Actual prior upkeep save in isolated test"):
		quit(1)
		return
	_state=root.get_node("GameState")
	var original:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	var before:Dictionary=original.factions["0"].army_upkeep_review
	if not _check(Army.valid(before) and int(before.condition)<100 and int(before.contacts)==3 and int(before.services)==1,"Native save contains non-full stable shadow condition"):
		quit(1)
		return
	var invalid:=before.duplicate(true)
	invalid.condition=101
	_check(not Army.valid(invalid),"Reject out-of-range condition")
	invalid=before.duplicate(true)
	invalid.armor="NONE"
	_check(not Army.valid(invalid),"Reject invalid tracked armour")
	var saved_hut:Dictionary={}
	for b in original.buildings:
		if int(b.faction_id)==0 and b.building_type=="SLEEPING_HUT" and b.is_constructed and float(b.hp)>0 and float(b.hp)<240:
			saved_hut=b
			break
	if not _check(not saved_hut.is_empty(),"Native saved partially repaired hut found"):
		quit(1)
		return
	if not _check(not FileAccess.file_exists(_state.CAMPAIGN_SAVE_PATH),"Fresh isolated Continue slot"):
		quit(1)
		return
	var file:=FileAccess.open(_state.CAMPAIGN_SAVE_PATH,FileAccess.WRITE)
	file.store_buffer(FileAccess.get_file_as_bytes(source))
	file.close()
	var title:Node=load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await _steps(10)
	title._start.grab_focus()
	_key(KEY_ENTER)
	await _steps(30)
	if not _check(not title._continue.disabled and title._continue.is_visible_in_tree(),"Actual title recognizes upkeep save"):
		quit(1)
		return
	title._continue.grab_focus()
	_key(KEY_ENTER)
	if not _check(await Stroke.wait_for_launch(self,title),"Actual title Continue launches"):
		quit(1)
		return
	for i in 1800:
		await process_frame
		if _state.game_active and _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():
			break
	if not _check(_state.game_active and _state.valley_nav.is_ready(),"Campaign and navigation restored"):
		quit(1)
		return
	var r:=Army.row(_state)
	_check(r==before,"Exact shadow identity, condition, contacts and service count restored")
	var fighter:Node3D=null
	for u in _state.get_faction_units(0,true):
		if int(u.unit_id)==int(r.worker):
			fighter=u
			break
	if _check(fighter!=null and Army.applies(_state,fighter),"Actual owned warrior and native armour restored"):
		var ready:=Army.readiness(_state,fighter)
		_check(ready.armed and ready.armored and int(ready.condition)==int(before.condition),"Readiness derives from real restored gear and persisted condition")
	var point:=Vector3(saved_hut.pos[0],saved_hut.pos[1],saved_hut.pos[2])
	var hut:Node3D=null
	for b in _state.get_faction_buildings(0,"SLEEPING_HUT",true):
		if b.global_position.distance_to(point)<0.1:
			hut=b
			break
	_check(hut!=null and is_equal_approx(float(hut.hp),float(saved_hut.hp)),"Actual native building HP persists")
	if _failures==0:
		print("S4 ARMY UPKEEP CONTINUE PASSED (%d checks)"%_checks)
	quit(int(_failures!=0))
