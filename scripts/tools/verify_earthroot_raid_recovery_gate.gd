extends SceneTree
const NativeSave=preload("res://scripts/core/campaign_save.gd")
const Harness=preload("res://scripts/tools/verify_harness.gd")
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("_run")
func _check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)
func _run()->void:
	var source:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--raid-cold-source="):source=arg.trim_prefix("--raid-cold-source=")
	_check(Harness.isolated_user_data() and source.is_absolute_path() and source.contains("earthrootraidcamps_r4_") and FileAccess.file_exists(source),"Actual native generated recovery save only")
	if failures:quit(1);return
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	var k:String=str(raw.earthroot_raid_loot.records.keys()[0])
	var r:Dictionary=raw.earthroot_raid_loot.records[k]
	_check(r.has("recovery") and float(r.amount)==5.0,"Actual original native recovery metadata and exact amount")
	if failures:quit(1);return
	if "--earthroot-raid-loot-recovery" not in OS.get_cmdline_user_args():
		_check(NativeSave.unpack(raw.duplicate(true)).is_empty(),"Recovery flag off rejects durable recovered/stranded authority")
	else:
		_check(not NativeSave.unpack(raw.duplicate(true)).is_empty(),"Actual native recovery source accepted")
		var cases:Array=[["drops",0],["recoveries",9999],["last_carrier",999999],["last_escort",r.recovery.last_carrier],["candidate",999999],["candidate_escort",999999],["actor",999999],["position",[0,"bad",0]],["elapsed",9999],["status","invented"],["cause","invented"]]
		for row in cases:
			var bad:Dictionary=raw.duplicate(true)
			bad.earthroot_raid_loot.records[k].recovery[row[0]]=row[1]
			_check(NativeSave.unpack(bad).is_empty(),"Reject malformed recovery "+str(row))
	print("R4 RECOVERY SAVE GATE checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
