extends "res://scripts/tools/verify_player_gathering.gd"
const Tool=preload("res://scripts/core/worker_tool_review.gd")
const Smith=preload("res://scripts/core/smith_order_review.gd")

func _run()->void:
	var source:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source-save="):
			source=arg.trim_prefix("--source-save=")
	if not _check(Stroke.isolated_user_data() and Tool.enabled() and Smith.enabled() and source.is_absolute_path() and source.contains("workertoolreview") and FileAccess.file_exists(source),"Actual prior replacement receipt in isolated test"):
		quit(1)
		return
	_state=root.get_node("GameState")
	var original:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	var before:Dictionary=original.factions["0"].worker_tool_review
	var order_before:Dictionary=original.factions["0"].smith_order_review
	if not _check(Tool.valid(before) and Smith.valid(order_before) and before.ready.kind=="review_tool_replace" and int(before.service_id)==int(order_before.id) and int(before.serial)==1,"Saved one delivered unclaimed replacement, exact receipt"):
		quit(1)
		return
	var broken:=before.duplicate(true)
	broken.uses=73
	_check(not Tool.valid(broken),"Reject condition above maximum")
	broken=before.duplicate(true)
	broken.ready.id=int(before.service_id)+1
	_check(not Tool.valid(broken),"Reject mismatched ready receipt identity")
	broken=before.duplicate(true)
	broken.ready.depot=[0,INF,0]
	_check(not Tool.valid(broken),"Reject invalid depot coordinates")
	if not _check(not FileAccess.file_exists(_state.CAMPAIGN_SAVE_PATH),"Fresh Continue slot"):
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
	if not _check(not title._continue.disabled and title._continue.is_visible_in_tree(),"Actual title recognizes tool review save"):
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
	var r:=Tool.row(_state)
	var so:=Smith.order(_state)
	_check(int(r.worker)==int(before.worker) and int(so.id)==int(order_before.id) and so.phase=="delivered","Exact worker and smith order reload")
	_check((int(r.services)==int(before.services) and int(r.serial)==1 and int(r.service_id)==int(before.service_id)) or (int(r.services)==int(before.services)+1 and int(r.serial)==2 and int(r.service_id)==0),"Continue preserves pending receipt or actual completed pickup only")
	_state.bandit_grace_remaining=10000
	for i in 1800:
		await physics_frame
		if int(r.services)==int(before.services)+1:
			break
	_check(int(r.services)==int(before.services)+1 and int(r.serial)==2 and int(r.service_id)==0 and r.ready.is_empty() and not r.repaired and int(r.uses)>0,"Physical collection after reload gives one new tool")
	await _steps(30)
	_check(int(r.serial)==2 and int(r.services)==int(before.services)+1,"No repeated reset or receipt credit")
	if _failures==0:
		print("S3 WORKER TOOL CONTINUE PASSED (%d checks)"%_checks)
	quit(int(_failures!=0))
