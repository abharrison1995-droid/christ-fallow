extends "res://scripts/tools/verify_player_gathering.gd"

const Inventory = preload("res://scripts/core/chieftain_inventory.gd")

func _run() -> void:
	var source := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source-save="):
			source = arg.trim_prefix("--source-save=")
	if not _check(Stroke.isolated_user_data() and Inventory.physical_review() and source.is_absolute_path() and source.contains("physicalinventoryreview") and FileAccess.file_exists(source), "Isolated prior field pack save"):
		quit(1)
		return
	_state = root.get_node("GameState")
	if not _check(not FileAccess.file_exists(_state.CAMPAIGN_SAVE_PATH), "Fresh Continue slot"):
		quit(1)
		return
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(source))
	var file := FileAccess.open(_state.CAMPAIGN_SAVE_PATH,FileAccess.WRITE)
	file.store_buffer(FileAccess.get_file_as_bytes(source))
	file.close()
	var title: Node = load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await _steps(10)
	title._start.grab_focus()
	_key(KEY_ENTER)
	await _steps(30)
	if not _check(not title._continue.disabled and title._continue.is_visible_in_tree(), "Actual title recognizes captured save"):
		quit(1)
		return
	title._continue.grab_focus()
	_key(KEY_ENTER)
	if not _check(await Stroke.wait_for_launch(self,title), "Actual Continue launches game"):
		quit(1)
		return
	for i in 1800:
		await process_frame
		if _state.game_active and _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():
			break
	if not _check(_state.game_active and is_instance_valid(_state.player_controller) and _state.valley_nav.is_ready(), "Native campaign and navigation ready"):
		quit(1)
		return
	var pack: RefCounted = _state.chieftain_inventory
	_leader = _state.get_faction_leader(0)
	_pc = _state.player_controller
	_check(pack.stacks == expected.chieftain_inventory.stacks and pack.drops.is_empty(), "Exact field quantities and provenance survive cold title Continue")
	var stone := _stock("stone")
	var delivered:float = pack.material_load()
	_check(delivered > 0 and not pack.deposit_all(_state), "Remote cold load refuses deposit")
	var mound:Node3D = null
	for candidate in _state.get_faction_buildings(0,"STORAGE_PIT",true):
		if not candidate.is_destroyed:
			mound = candidate
			break
	if _check(mound != null, "Actual saved completed storage mound restored"):
		_place(_leader,mound.global_position+Vector3.RIGHT*3)
		await _steps(5)
		_check(pack.nearby_depot(_state)==mound and pack.deposit_all(_state) and _stock("stone")==stone+delivered, "Restored inventory physically delivered once")
		_check(not pack.deposit_all(_state) and _stock("stone")==stone+delivered, "Repeated restored delivery refused")
	if _failures == 0:
		print("S1 PHYSICAL INVENTORY CONTINUE PASSED (%d checks)" % _checks)
	quit(int(_failures != 0))
