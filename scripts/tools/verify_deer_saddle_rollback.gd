extends "res://scripts/tools/verify_personal_party_review.gd"
const Saddle=preload("res://scripts/core/deer_saddle_review.gd")

func _run()->void:
	if not Stroke.isolated_user_data() or Saddle.enabled():
		quit(1)
		return
	var path:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source-save="):path=arg.trim_prefix("--source-save=")
	if not path.contains("m1deer-pilot-") or not FileAccess.file_exists(path):
		quit(1)
		return
	_state=root.get_node("GameState")
	_mount()
	await process_frame
	if _check(_state.load_game(path),"Flag-off native Continue accepts prior mounted review save"):
		await _exercise()
	_unmount()
	await process_frame
	if _checks<7:_failures+=1
	print("M1 ROLLBACK ",_checks," checks, ",_failures," failures")
	quit(int(_failures!=0))

func _exercise()->void:
	await _steps(8)
	var deer:Node3D
	for animal in _state.wildlife_container.get_children():
		if animal.deer_saddle_fitted:
			deer=animal
			break
	if not _check(is_instance_valid(deer) and deer.animal_type=="DEER","Only existing fitted receipt survives"):
		return
	var rider:Node3D=deer._bonded_rider
	_check(is_instance_valid(rider) and rider._mounted and rider.bonded_mount_id==deer.livestock_id and deer.rider_unit_id==rider.unit_id and Saddle.stock(_state)==0,"No extra gear or separate rider, bond and native mount retained")
	var pen:Node3D=load("res://scripts/entities/ground_riding.gd").pen_for(deer)
	_check(_state.release_player_rider(deer) and deer.deer_saddle_fitted and not rider._mounted,"Flag-off native release preserves receipt")
	_place(_state.commander(1),pen.global_position+Vector3.BACK*2)
	deer.global_position=_state.ground_for_overhaul(pen.global_position+Vector3.FORWARD*1.5)
	_state.spatial_index.update_wildlife(deer)
	_check(not Saddle.return_saddle(_state,deer) and Saddle.stock(_state)==0,"Flag off hides review-only return authority")
	_check(not _state.faction_controllers[0].queue_craft(Saddle.KEY,null),"Flag off rejects new paid saddle order")
	_check(_state.save_game("user://m1-off-roundtrip.json"),"Flag-off roundtrip saves unchanged optional receipt")
	var save:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("user://m1-off-roundtrip.json"))
	_check(save.wildlife.filter(func(row):return row.get("deer_saddle_fitted",false)==true and int(row.get("livestock_id",0))==deer.livestock_id).size()==1,"Round-trip preserves exactly same fitted identity")
	_check(int(save.factions["0"].stockpile.get(Saddle.KEY,0))==0,"No stock minted during flag-off round trip")
