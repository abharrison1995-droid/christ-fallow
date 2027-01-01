extends "res://scripts/tools/verify_earthroot_raid_camps.gd"
const Loot=preload("res://scripts/core/raid_loot_review.gd")
func _run()->void:
	out=_arg("--out-dir","")
	var source:=_arg("--raid-cold-source","")
	if not _check(Harness.isolated_user_data() and Loot.recovery_enabled() and source.is_absolute_path() and source.contains("earthrootraidcamps_r4_") and FileAccess.file_exists(source),"Actual native planned expedition source"):quit(1);return
	state=root.get_node("GameState");housing=load("res://scripts/core/housing_system.gd")
	state.set_meta("household_review_enabled",true)
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	var expected:Dictionary=raw.earthroot_raid_loot.records.values()[0]
	if not _check(expected.phase=="planned" and float(expected.amount)==0.0,"Actual native pre-debit planned group, not a generated supply"):quit(1);return
	state.set_meta("earthroot_raid_pair",{"attacker":int(expected.home),"defender":int(expected.victim),"origin_site":expected.origin_site,"target_site":expected.target_site})
	await _cold_two_camps(source)
	if failures:quit(1);return
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	var g:Dictionary=state.travelling_groups.groups.get(int(expected.group),{})
	var r:Dictionary=Loot.record(state,g)
	_check(not g.is_empty() and g.leg=="out" and r.phase=="planned","Native actual outward route active before midnight")
	var observer=state.get_meta("earthroot_hunt_review",null)
	var day:int=state.day_count
	state.time_of_day=23.999;state.current_phase=state.get_schedule_phase(state.time_of_day)
	for i in 180:
		await physics_frame
		if state.day_count>day:break
	_check(state.day_count==day+1 and float(r.amount)==0.0 and r.phase=="planned" and g.leg=="out","Actual native midnight on outbound pre-debit journey")
	var events:Array=observer.events.filter(func(e):return e.kind=="native_ration" and int(e.day)==day and int(e.owner) in [int(r.home),int(r.victim)]) if observer!=null else []
	_check(events.size()==2 and events.all(func(e):return is_equal_approx(float(e.before)-float(e.after),float(e.paid))),"Both native actual faction rations exact, no raid payout")
	_check(state.save_game() and state.read_campaign_save().has("data"),"Actual native outbound after-midnight snapshot valid")
	print("R4 OUTBOUND MIDNIGHT checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
