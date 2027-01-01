extends "res://scripts/tools/verify_boar_saddle_review.gd"
## Actual mounted boar save from M2 pilot, controlled mixed-herd stock/rider fixture, then native dual custody.
func _run()->void:
	if not Stroke.isolated_user_data() or not Saddle.enabled("DEER") or not Saddle.enabled("BOAR"):
		quit(1)
		return
	var path:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source-save="):path=arg.trim_prefix("--source-save=")
	if not path.contains("m2boar-pilot-") or not FileAccess.file_exists(path):quit(1);return
	_state=root.get_node("GameState")
	Riding=load("res://scripts/entities/ground_riding.gd")
	_mount()
	await process_frame
	if _check(_state.load_game(path),"Actual mounted M2 snapshot loaded"):
		await _exercise()
	_unmount()
	await process_frame
	if _checks<12:_failures+=1
	print("M2 MIXED CUSTODY ",_checks," checks, ",_failures," failures")
	quit(int(_failures!=0))

func _exercise()->void:
	await _steps(10)
	var boar:Node3D
	for a in _state.wildlife_container.get_children():
		if a.boar_saddle_fitted:boar=a;break
	if not _check(is_instance_valid(boar) and is_instance_valid(boar._bonded_rider) and boar._bonded_rider._mounted,"Native mounted boar and rider retained"):return
	var first_rider:Node3D=boar._bonded_rider
	var pen:Node3D=Riding.pen_for(boar)
	_leader=_state.commander(1)
	_state.factions[0].resources.food=160
	var deer:Node3D
	for i in range(3):
		var animal:Node3D=_state.world_node._spawn_animal("DEER",_state.ground_for_overhaul(pen.global_position+Vector3(1.0+i*.5,0,-1.0)))
		animal.domesticate(0,pen.global_position)
		if i==0:
			deer=animal
			# Explicit fixture trained deer; M1 native capture and feed already separately qualified.
			deer.training_feeds=Farming.MOUNT_TRAINING
	var fc:Node=_state.faction_controllers[0]
	var rider:Node3D=fc.spawn_colonist(_state.ground_for_overhaul(pen.global_position+Vector3.RIGHT*2),Data.Lineage.CRAG_BORN,0,Data.Role.WARRIOR)
	rider.set_role_and_class(Data.Role.WARRIOR,Data.WarriorClass.SPEARMAN)
	rider.melee_rank=3
	rider.squad_order=Data.SquadOrder.HOLD
	rider.hold_position=rider.global_position
	_place(_leader,pen.global_position+Vector3.BACK*2)
	_place_animal(deer,pen.global_position+Vector3.FORWARD*1.5)
	await _steps(4)
	_check(pen.get_herd().size()==6,"Mixed pen has three boar and three deer")
	_check(Saddle.stock(_state)==1 and Saddle.stock(_state,"BOAR")==0,"Restored correct-species independent stock")
	_check(Saddle.available_breeders(pen,deer)==2,"Only deer reserves counted for deer")
	_check(Saddle.available_breeders(pen,boar)==2,"Only boar reserves counted for boar")
	_check(not _state.assign_player_rider(deer,first_rider),"Already bonded rider cannot acquire second animal")
	if not _check(_state.assign_player_rider(deer,rider) and deer.deer_saddle_fitted and not deer.boar_saddle_fitted,"Actual native deer custody can coexist with boar"):
		print("MIXED REFUSAL ",Saddle.bond_refusal(_state,deer,rider))
		return
	_check(Saddle.stock(_state)==0 and Saddle.stock(_state,"BOAR")==0 and boar.boar_saddle_fitted and not boar.deer_saddle_fitted,"Both exact receipts; no cross debit")
	_check(not pen.harvest_surplus_livestock(),"Both fitted mounts protected from harvest with two breeders each")
	var d_id:int=deer.livestock_id
	var b_id:int=boar.livestock_id
	var dr_id:int=rider.unit_id
	var br_id:int=first_rider.unit_id
	_check(_state.save_game("user://m2-mixed.json"),"Native two-species custody save")
	_unmount()
	await process_frame
	_mount()
	await process_frame
	if not _check(_state.load_game("user://m2-mixed.json"),"Cold Continue mixed custody"):return
	await _steps(8)
	deer=_animal(d_id)
	boar=_animal(b_id)
	if not _check(is_instance_valid(deer) and is_instance_valid(boar) and deer.deer_saddle_fitted and boar.boar_saddle_fitted and deer.bonded_rider_id==dr_id and boar.bonded_rider_id==br_id,"Both native rider/animal IDs and receipts survived"):return
	_check(Saddle.stock(_state)==0 and Saddle.stock(_state,"BOAR")==0,"No free stock after mixed Continue")
	_check(_state.release_player_rider(deer) and _state.release_player_rider(boar),"Native release of both riders")
	pen=Riding.pen_for(deer)
	_place(_state.commander(1),pen.global_position+Vector3.BACK*2)
	_place_animal(deer,pen.global_position+Vector3.FORWARD*1.5)
	_place_animal(boar,pen.global_position+Vector3.LEFT*1.5)
	_check(Saddle.return_saddle(_state,deer) and Saddle.stock(_state)==1 and Saddle.stock(_state,"BOAR")==0,"Deer return only credits deer stock")
	_check(Saddle.return_saddle(_state,boar) and Saddle.stock(_state)==1 and Saddle.stock(_state,"BOAR")==1,"Boar return only credits boar stock")
	_check(not Saddle.return_saddle(_state,boar) and not Saddle.return_saddle(_state,deer),"No repeated mixed return")
