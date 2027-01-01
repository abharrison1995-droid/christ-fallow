extends "res://scripts/tools/verify_q5a.gd"
const Harness = preload("res://scripts/tools/verify_harness.gd")
const Party = preload("res://scripts/core/personal_party_review.gd")

func _run() -> void:
	if not Harness.isolated_user_data():
		quit(1)
		return
	var source := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fixture-save="):
			source=arg.trim_prefix("--fixture-save=")
	if source.is_empty() or not FileAccess.file_exists(source) or FileAccess.file_exists("user://christ_fallow_save.json"):
		quit(1)
		return
	var bytes := FileAccess.get_file_as_bytes(source)
	var raw: Dictionary=JSON.parse_string(bytes.get_string_from_utf8())
	var guide_id: int=int(raw.opening_cavern.guide_unit_id)
	var healer_id: int=int(raw.opening_cavern.captive_unit_id)
	var fp=FileAccess.open("user://christ_fallow_save.json",FileAccess.WRITE)
	fp.store_buffer(bytes)
	fp.close()
	_state=root.get_node("GameState")
	_mount()
	await process_frame
	if _check(_state.load_game(),"Real native Continue parser accepts released P2 fixture"):
		await _steps(10)
		var room = _state.opening_cavern()
		_check(room.guide_released and room.healer_released and is_instance_valid(room.story.companion) and is_instance_valid(room.follower_unit()),"Flag-off load retains original named actors")
		var found: Array = _state.units_container.get_children().filter(func(u):return u.unit_id in [guide_id,healer_id])
		_check(found.size()==2 and room.story.companion.unit_id==guide_id and room.follower_unit().unit_id==healer_id,"Exactly two original native identities, no protected actor duplicate")
		_check(Party.members(_state).size()==(2 if Party.enabled() else 0),"Party duty follows P1 flag, identity independent")
		if "--p2-wounded-review" in OS.get_cmdline_user_args():
			var named = room.story.companion
			named._die(null,-3)
			await _steps(8)
			_check(named.is_wounded and not named.is_dead and named.unit_id==guide_id and Party.assigned(named),"Named lethal result enters native wounded state rather than irreversibly losing story identity")
			_check(not Party.send_home(_state,named),"Incapacitated companion cannot receive return command")
			_check(_state.save_game(),"Native named wounded state saves")
			_unmount()
			await process_frame
			_mount()
			await process_frame
			_check(_state.load_game(),"Cold Continue with wounded named companion")
			room=_state.opening_cavern()
			_check(is_instance_valid(room.story.companion) and room.story.companion.unit_id==guide_id and room.story.companion.is_wounded and not room.story.companion.is_dead,"Wounded original guide retained without respawn")
		else:
			_check(_state.save_game(),"Flag-off state writes native snapshot")
	_unmount()
	await process_frame
	print("P2 ROLLBACK CHECKS ",_checks," failures ",_failures)
	quit(int(_failures!=0))
