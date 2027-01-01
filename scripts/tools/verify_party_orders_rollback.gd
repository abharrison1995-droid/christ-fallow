extends "res://scripts/tools/verify_q5a.gd"
const Harness=preload("res://scripts/tools/verify_harness.gd")
const Party=preload("res://scripts/core/personal_party_review.gd")
const Orders=preload("res://scripts/core/personal_party_orders.gd")

func _run() -> void:
	if not Harness.isolated_user_data():
		quit(1)
		return
	var source:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fixture-save="):
			source=arg.trim_prefix("--fixture-save=")
	if source.is_empty() or not FileAccess.file_exists(source) or FileAccess.file_exists("user://christ_fallow_save.json"):
		quit(1)
		return
	var bytes:=FileAccess.get_file_as_bytes(source)
	var raw:Dictionary=JSON.parse_string(bytes.get_string_from_utf8())
	var ids: Array=raw.units.filter(func(row):return row.get("party_combat_mode")=="DEFEND").map(func(row):return int(row.unit_id))
	var fp=FileAccess.open("user://christ_fallow_save.json",FileAccess.WRITE)
	fp.store_buffer(bytes)
	fp.close()
	_state=root.get_node("GameState")
	_mount()
	await process_frame
	if _check(_state.load_game(),"Native Continue accepts P3 saved modes when P3 off"):
		await _steps(6)
		var members:=Party.members(_state)
		_check(not Orders.enabled() and ids.size()==2 and members.map(func(u):return u.unit_id)==ids or (not Orders.enabled() and ids.size()==2 and members.size()==2 and members.all(func(u):return u.unit_id in ids)),"Original party identities remain when P3 is off")
		_check(members.all(func(u):return u.party_combat_mode=="PACIFIST" and u.party_tactical_order=="FOLLOW"),"P3-off safely drops tactical modes and commands")
		_check(_state.save_game(),"P3-off save can be written natively")
	_unmount()
	await process_frame
	print("P3 ROLLBACK ",_checks," checks, ",_failures," failures")
	quit(int(_failures!=0 or _checks<4))
