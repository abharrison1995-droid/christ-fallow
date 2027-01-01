extends "res://scripts/tools/verify_player_gathering.gd"

const Smith = preload("res://scripts/core/smith_order_review.gd")

func _run() -> void:
	var source := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source-save="):
			source = arg.trim_prefix("--source-save=")
	if not _check(Stroke.isolated_user_data() and Smith.enabled() and source.is_absolute_path() and source.contains("smithorderreview") and FileAccess.file_exists(source), "Isolated actual production save"):
		quit(1)
		return
	_state=root.get_node("GameState")
	var expected:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	var old:Dictionary=expected.factions["0"].smith_order_review
	var item:String=old.recipe
	var count:int=int(expected.factions["0"].stockpile.get(item,0))
	if not _check(old.phase=="carrying" and int(old.worker)>0 and Smith.valid(old),"Saved single finished item remains in transit"):
		quit(1)
		return
	var malformed:=old.duplicate(true)
	malformed.worker=0
	_check(not Smith.valid(malformed),"Reject carrierless carrying save")
	malformed=old.duplicate(true)
	malformed.recipe="no_such_recipe"
	_check(not Smith.valid(malformed),"Reject unknown recipe")
	malformed=old.duplicate(true)
	malformed.last=[0.0,INF,0.0]
	_check(not Smith.valid(malformed),"Reject non-finite custody position")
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
	if not _check(not title._continue.disabled and title._continue.is_visible_in_tree(),"Actual title recognizes in-transit save"):
		quit(1)
		return
	title._continue.grab_focus()
	_key(KEY_ENTER)
	if not _check(await Stroke.wait_for_launch(self,title),"Actual title Continue loads"):
		quit(1)
		return
	for i in 1800:
		await process_frame
		if _state.game_active and _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():
			break
	if not _check(_state.game_active and _state.valley_nav.is_ready(),"Native campaign navigation restored"):
		quit(1)
		return
	var row:=Smith.order(_state)
	_check(int(row.id)==int(old.id) and row.recipe==item and row.phase in ["carrying","delivered"],"Same exact order and recipe restored")
	_check((row.phase=="carrying" and int(row.worker)==int(old.worker) and int(_state.factions[0].stockpile.get(item,0))==count) or (row.phase=="delivered" and int(_state.factions[0].stockpile.get(item,0))==count+1),"No duplicate or new charge during Continue")
	_state.bandit_grace_remaining=10000.0
	for i in 1800:
		await physics_frame
		if row.phase=="delivered":
			break
	_check(row.phase=="delivered" and int(_state.factions[0].stockpile.get(item,0))==count+1,"Restored output reaches owned depot once")
	await _steps(30)
	_check(int(_state.factions[0].stockpile.get(item,0))==count+1 and not Smith.cancel(_state),"Terminal reload cannot be credited or refunded twice")
	if _failures==0:
		print("S2 SMITH ORDER CONTINUE PASSED (%d checks)"%_checks)
	quit(int(_failures!=0))
