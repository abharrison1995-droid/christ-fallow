extends "res://scripts/tools/verify_q3c.gd"
## Fresh process, explicitly copies only the prior isolated QA campaign fixture, then native Continue.
func _exercise() -> void:
	var source:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source-save="):source=arg.trim_prefix("--source-save=")
	var path:String=_game.CAMPAIGN_SAVE_PATH
	if not check(source.contains("g1r-lifecycle-") and FileAccess.file_exists(source) and not FileAccess.file_exists(path),"Only isolated previous QA save permitted"):return
	var bytes:=bytes_of(source)
	var dest:=FileAccess.open(path,FileAccess.WRITE)
	dest.store_buffer(bytes)
	dest.close()
	var raw:Dictionary=JSON.parse_string(bytes.get_string_from_utf8())
	var expected_stock:Dictionary=raw.factions["0"].stockpile.duplicate(true)
	for field in load("res://scripts/core/campaign_save.gd").OPTIONAL_STOCKPILE_FIELDS:
		if not expected_stock.has(field):expected_stock[field]=0
	var timestamp:=FileAccess.get_modified_time(path)
	press(_shell._title,"Start")
	await frames(4)
	press(_shell._title,"Continue")
	await wait_launch()
	check(_game.game_active and not _game.is_custom_battle() and _game.gauntlet_stage==int(raw.gauntlet_stage),"Cold native Continue campaign stage")
	check(_game.factions[0].stockpile==expected_stock and is_equal_approx(float(_game.factions[0].xp),float(raw.factions["0"].xp)),"Cold Continue exact saved stock and campaign XP")
	check(bytes_of(path)==bytes and FileAccess.get_modified_time(path)==timestamp, "Cold native Continue does not change QA save bytes/time")
	await _return_to_title("cold Continue")
