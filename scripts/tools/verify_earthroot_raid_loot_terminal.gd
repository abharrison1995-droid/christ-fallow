extends "res://scripts/tools/verify_earthroot_raid_camps.gd"
const Loot=preload("res://scripts/core/raid_loot_review.gd")
var receipt_at_load:Dictionary={}

func _run()->void:
	out=_arg("--out-dir","")
	var source:=_arg("--raid-cold-source","")
	if not _check(Harness.isolated_user_data() and Loot.enabled() and source.is_absolute_path() and (source.contains("earthrootraidcamps_r3_") or source.contains("earthrootraidcamps_r4_")) and FileAccess.file_exists(source),"Actual isolated R3 terminal native source"):quit(1);return
	state=root.get_node("GameState");housing=load("res://scripts/core/housing_system.gd")
	state.set_meta("household_review_enabled",true)
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	var records:Dictionary=raw.earthroot_raid_loot.records
	var expected:Dictionary=records.values()[0]
	if not _check(records.size()==1 and expected.phase=="delivered" and float(expected.amount)==5.0,"Original native terminal five-Food receipt"):quit(1);return
	state.set_meta("earthroot_raid_pair",{"attacker":int(expected.home),"defender":int(expected.victim),"origin_site":expected.origin_site,"target_site":expected.target_site})
	await _cold_two_camps(source)
	if failures:quit(1);return
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	var packet:Dictionary=Loot.packet(state)
	var r:Dictionary=packet.get("records",{}).get(str(int(expected.id)),{})
	_check(not r.is_empty() and r.phase=="delivered" and float(r.amount)==5.0 and int(r.carrier)==int(expected.carrier) and int(r.group)==int(expected.group) and int(r.delivered_day)==int(expected.delivered_day),"Native exact terminal identity preserved")
	_check(not receipt_at_load.is_empty() and receipt_at_load.records[str(int(expected.id))].phase=="delivered","Native load signal retains already settled receipt")
	if expected.has("recovery"):
		_check(r.has("recovery") and int(r.recovery.drops)==int(expected.recovery.drops) and int(r.recovery.recoveries)==int(expected.recovery.recoveries) and r.recovery.status=="terminal","Actual native terminal recovery history retained")
	var before:float=state.factions[int(r.home)].resources.food
	var production:float=state.daily_report.get_daily_production(int(r.home)).food
	var nonprod:float=state.daily_report._ensure_faction(int(r.home)).non_prod_in.food
	_check(not Loot.deliver(state,{},r,null) and not Loot.deliver(state,{},r,null) and is_equal_approx(before,float(state.factions[int(r.home)].resources.food)),"Two attempted repeated terminal credits rejected")
	await _steps(120)
	_check(is_equal_approx(nonprod,float(state.daily_report._ensure_faction(int(r.home)).non_prod_in.food)),"No replay of native nonproduction receipt after cold Continue")
	var props:Dictionary=state.get_meta(Loot.PROPS,{})
	_check(props.is_empty() or not is_instance_valid(props.get(str(int(r.id)))),"No terminal physical bundle recreated")
	_check(state.save_game() and state.read_campaign_save().has("data"),"Re-saved actual terminal native receipt accepted")
	print("EARTHROOT RAID LOOT COLD TERMINAL checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func _capture_loaded_camps()->void:
	super._capture_loaded_camps()
	receipt_at_load=Loot.snapshot(state)
