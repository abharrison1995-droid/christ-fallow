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
	_check(Harness.isolated_user_data() and source.is_absolute_path() and source.contains("earthrootraidcamps_r3_") and FileAccess.file_exists(source),"Actual generated R3 save only")
	if failures:quit(1);return
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	var keys:Array=raw.earthroot_raid_loot.records.keys()
	_check(keys.size()==1,"One original native review custody record")
	if failures:quit(1);return
	var key:String=str(keys[0]);var row:Dictionary=raw.earthroot_raid_loot.records[key]
	var phase:String=str(row.phase)
	_check(phase in ["carried","delivered"] and float(row.amount)==5.0,"Actual five-Food carried or delivered source")
	if "--earthroot-raid-loot-review" not in OS.get_cmdline_user_args():
		_check(NativeSave.unpack(raw.duplicate(true)).is_empty(),"Native flag-off cannot discard original held or terminal authority")
	else:
		_check(not NativeSave.unpack(raw.duplicate(true)).is_empty(),"Actual native receipt accepted")
		for variant in [["amount",6.0],["home",0],["victim",row.home],["carrier",row.escort],["origin_site","unknown"],["position",[0,"bad",0]],["phase","foreign"],["id",99999]]:
			var bad:Dictionary=raw.duplicate(true);bad.earthroot_raid_loot.records[key][variant[0]]=variant[1]
			_check(NativeSave.unpack(bad).is_empty(),"Reject native mutation "+str(variant))
		var bad:Dictionary=raw.duplicate(true);bad.erase("earthroot_raid_loot")
		_check(NativeSave.unpack(bad).is_empty(),"Cannot erase durable receipt leaving pit/group identity markers")
		if phase=="carried":
			var wrong:Dictionary=raw.duplicate(true)
			wrong.earthroot_raid_loot.records[key].home_token="raid_pit_missing"
			_check(NativeSave.unpack(wrong).is_empty(),"Reject missing native home pit token")
			wrong=raw.duplicate(true);wrong.settlement_registry.sites[row.origin_site].review_raid_revision+=1
			_check(NativeSave.unpack(wrong).is_empty(),"Reject stale ownership revision on active receipt")
	print("EARTHROOT RAID LOOT SAVE GATE checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
