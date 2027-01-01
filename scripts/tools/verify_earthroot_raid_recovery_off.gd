extends "res://scripts/tools/verify_earthroot_raid_camps.gd"
const Loot=preload("res://scripts/core/raid_loot_review.gd")
func _run()->void:
	out=_arg("--out-dir","")
	var source:=_arg("--raid-cold-source","")
	if not _check(Harness.isolated_user_data() and Loot.enabled() and not Loot.recovery_enabled() and source.is_absolute_path() and source.contains("earthrootraidcamps_r3_") and FileAccess.file_exists(source),"Same actual R3 held fixture with recovery off"):quit(1);return
	state=root.get_node("GameState");housing=load("res://scripts/core/housing_system.gd")
	state.set_meta("household_review_enabled",true)
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	var row:Dictionary=raw.earthroot_raid_loot.records.values()[0]
	_check(row.phase=="held" and not row.has("recovery"),"Original native held load before R4")
	state.set_meta("earthroot_raid_pair",{"attacker":int(row.home),"defender":int(row.victim),"origin_site":row.origin_site,"target_site":row.target_site})
	await _cold_two_camps(source)
	if failures:quit(1);return
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	var actual:Dictionary=Loot.packet(state).records[str(int(row.id))]
	var before:float=state.daily_report._ensure_faction(int(actual.home)).non_prod_in.food
	await _steps(300)
	_check(actual.phase=="held" and float(actual.amount)==5.0 and not actual.has("recovery"),"R3 off unchanged, no automatic recovery")
	_check(is_equal_approx(before,float(state.daily_report._ensure_faction(int(actual.home)).non_prod_in.food)),"No payout in old held branch")
	_check(state.save_game() and state.read_campaign_save().has("data"),"Native old held save still accepted")
	print("EARTHROOT RAID RECOVERY OFF checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
