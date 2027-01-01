extends SceneTree
const NativeSave=preload("res://scripts/core/campaign_save.gd")
const Harness=preload("res://scripts/tools/verify_harness.gd")
var checks:int=0
var failures:int=0
func _initialize()->void:call_deferred("_run")
func _check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)
func _run()->void:
	var path:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--raid-cold-source="):path=arg.trim_prefix("--raid-cold-source=")
	_check(Harness.isolated_user_data() and path.is_absolute_path() and path.contains("earthrootraidcamps_r2_") and FileAccess.file_exists(path),"Generated isolated native checkpoint only")
	if failures:quit(1);return
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
	var gkeys:Array=raw.travelling_groups.groups.keys().filter(func(k):return raw.travelling_groups.groups[k].get("review_empty_raid",false))
	_check(gkeys.size()==1,"Actual marked expedition in original native save")
	if failures:quit(1);return
	var gid:String=str(gkeys[0])
	var enabled:bool="--earthroot-empty-raid-review" in OS.get_cmdline_user_args()
	if enabled:
		_check(not NativeSave.unpack(raw.duplicate(true)).is_empty(),"Actual marked native checkpoint accepted with exact flag")
		var cases:Array=[
			["review_origin_site","not_a_site"],
			["review_target_site",raw.travelling_groups.groups[gid].review_origin_site],
			["state","abstract"],
			["review_empty_raid",false],
			["review_route_hold","true"],
			["cargo",{"food":1.0}],
			["live_ids",[raw.travelling_groups.groups[gid].live_ids[0],raw.travelling_groups.groups[gid].live_ids[0]]],
			["live_ids",[999999]],
			["home_fid",0]]
		for row in cases:
			var bad:Dictionary=raw.duplicate(true)
			bad.travelling_groups.groups[gid][row[0]]=row[1]
			_check(NativeSave.unpack(bad).is_empty(),"Reject actual source mutation "+str(row))
	else:_check(NativeSave.unpack(raw.duplicate(true)).is_empty(),"Flag off rejects active review group rather than applying legacy abstract behavior")
	print("EARTHROOT RAID SAVE GATE checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
