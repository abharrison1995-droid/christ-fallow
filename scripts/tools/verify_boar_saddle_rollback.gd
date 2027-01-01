extends "res://scripts/tools/verify_personal_party_review.gd"
const Saddle=preload("res://scripts/core/deer_saddle_review.gd")

func _run()->void:
	if not Stroke.isolated_user_data() or Saddle.enabled("BOAR"):
		quit(1)
		return
	var path:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source-save="):path=arg.trim_prefix("--source-save=")
	if not path.contains("m2boar-pilot-") or not FileAccess.file_exists(path):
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
	print("M2 ROLLBACK ",_checks," checks, ",_failures," failures")
	quit(int(_failures!=0))

func _exercise()->void:
	await _steps(8)
	var boar:Node3D
	for animal in _state.wildlife_container.get_children():
		if animal.boar_saddle_fitted:
			boar=animal
			break
	if not _check(is_instance_valid(boar) and boar.animal_type=="BOAR","Only existing fitted receipt survives"):
		return
	var rider:Node3D=boar._bonded_rider
	_check(is_instance_valid(rider) and rider._mounted and rider.bonded_mount_id==boar.livestock_id and boar.rider_unit_id==rider.unit_id and Saddle.stock(_state,"BOAR")==0,"No extra gear or separate rider, bond and native mount retained")
	var pen:Node3D=load("res://scripts/entities/ground_riding.gd").pen_for(boar)
	_check(_state.release_player_rider(boar) and boar.boar_saddle_fitted and not rider._mounted,"Flag-off native release preserves receipt")
	_place(_state.commander(1),pen.global_position+Vector3.BACK*2)
	boar.global_position=_state.ground_for_overhaul(pen.global_position+Vector3.FORWARD*1.5)
	_state.spatial_index.update_wildlife(boar)
	_check(not Saddle.return_saddle(_state,boar) and Saddle.stock(_state,"BOAR")==0,"Flag off hides review-only return authority")
	_check(not _state.faction_controllers[0].queue_craft(Saddle.BOAR_KEY,null),"Flag off rejects new paid saddle order")
	_check(_state.save_game("user://m2-off-roundtrip.json"),"Flag-off roundtrip saves unchanged optional receipt")
	var save:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("user://m2-off-roundtrip.json"))
	_check(save.wildlife.filter(func(row):return row.get("boar_saddle_fitted",false)==true and int(row.get("livestock_id",0))==boar.livestock_id).size()==1,"Round-trip preserves exactly same fitted identity")
	_check(int(save.factions["0"].stockpile.get(Saddle.BOAR_KEY,0))==0,"No stock minted during flag-off round trip")
