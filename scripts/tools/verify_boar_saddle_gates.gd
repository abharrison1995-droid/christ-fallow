extends "res://scripts/tools/verify_personal_party_review.gd"
const Saddle=preload("res://scripts/core/deer_saddle_review.gd")
const Farming=preload("res://scripts/core/farming_rules.gd")
var Riding:Script

func _run()->void:
	if not Stroke.isolated_user_data() or not Saddle.enabled("BOAR"):
		quit(1)
		return
	var path:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source-save="):path=arg.trim_prefix("--source-save=")
	if not path.contains("m2boar-pilot-") or not FileAccess.file_exists(path):
		quit(1)
		return
	_state=root.get_node("GameState")
	Riding=load("res://scripts/entities/ground_riding.gd")
	_mount()
	await process_frame
	if _check(_state.load_game(path),"Real mounted QA snapshot loaded"):
		await _exercise()
	_unmount()
	await process_frame
	if _checks<15:_failures+=1
	print("M2 EXTRA GATES ",_checks," checks, ",_failures," failures")
	quit(int(_failures!=0))

func _exercise()->void:
	await _steps(8)
	var boar:Node3D
	for a in _state.wildlife_container.get_children():
		if a.boar_saddle_fitted:
			boar=a
			break
	if not _check(is_instance_valid(boar) and is_instance_valid(boar._bonded_rider),"Native fitted boar and rider exist"):return
	var rider:Node3D=boar._bonded_rider
	var pen:Node3D=Riding.pen_for(boar)
	_leader=_state.commander(1)
	_state.factions[0].resources.food=160
	_check(_state.release_player_rider(boar),"Native release before gate tests")
	_place(_leader,pen.global_position+Vector3.BACK*2)
	_place(rider,pen.global_position+Vector3.RIGHT*2)
	rider.squad_order=Data.SquadOrder.HOLD
	rider.hold_position=rider.global_position
	for a in pen.get_herd():
		a.global_position=_state.ground_for_overhaul(pen.global_position+(Vector3.FORWARD*1.5 if a==boar else Vector3.LEFT*1.5))
		_state.spatial_index.update_wildlife(a)
	_check(Saddle.return_saddle(_state,boar) and Saddle.stock(_state,"BOAR")==1,"Local return yields one receipt")
	# Negative tests use explicit state fixtures, preserving already tested native saved identities.
	var stock:Dictionary=_state.factions[0].stockpile
	stock[Saddle.BOAR_KEY]=0
	stock[Saddle.KEY]=1
	_check(not _state.assign_player_rider(boar,rider) and stock[Saddle.KEY]==1 and Saddle.stock(_state,"BOAR")==0,"Wrong-species stock cannot issue a boar saddle")
	stock[Saddle.KEY]=1
	stock[Saddle.BOAR_KEY]=1
	boar.maturity_remaining=Farming.MATURITY_TIME
	_check(not _state.assign_player_rider(boar,rider) and Saddle.stock(_state,"BOAR")==1,"Juvenile cannot convert to cavalry")
	boar.maturity_remaining=0.0
	var hp:float=boar.hp
	boar.hp=boar.max_hp*0.6
	_check(not _state.assign_player_rider(boar,rider) and Saddle.stock(_state,"BOAR")==1,"Injured mount refuses saddle")
	boar.hp=hp
	boar.missed_rations=Farming.MISSED_RATION_LIMIT
	_check(not _state.assign_player_rider(boar,rider) and Saddle.stock(_state,"BOAR")==1,"Starved mount refuses saddle")
	boar.missed_rations=0
	rider.melee_rank=2
	_check(not _state.assign_player_rider(boar,rider) and Saddle.stock(_state,"BOAR")==1,"Underqualified rank rejected")
	rider.melee_rank=3
	_place(rider,pen.global_position+Vector3.RIGHT*20)
	_check(not _state.assign_player_rider(boar,rider) and Saddle.stock(_state,"BOAR")==1,"Remote rider cannot take gear")
	_place(rider,pen.global_position+Vector3.RIGHT*2)
	rider.hold_position=rider.global_position
	var enemy:Node3D=_state.faction_controllers[1].spawn_colonist(_state.ground_for_overhaul(pen.global_position+Vector3.BACK*5),Data.Lineage.CRAG_BORN,0,Data.Role.WARRIOR)
	enemy.set_physics_process(false)
	_state.set_diplomatic_state(0,1,Data.DiplomaticState.AT_WAR)
	_state.spatial_index.update_unit(enemy)
	_check(Saddle.bond_refusal(_state,boar,rider).contains("Hostile") and not _state.assign_player_rider(boar,rider) and Saddle.stock(_state,"BOAR")==1,"Genuine indexed hostile near pen blocks issue")
	_place(enemy,pen.global_position+Vector3.LEFT*60)
	if not _check(_state.assign_player_rider(boar,rider) and Saddle.stock(_state,"BOAR")==0,"Cleared safe pen allows exact one saddle issue"):return
	var before:int=pen.get_herd().size()
	var resources:Dictionary=_state.factions[0].resources
	var food:float=resources.food
	pen._feed_and_breed()
	_check(pen.get_herd().size()==before+1 and resources.food<food,"Protected uncoupled adults produce a real paid native offspring")
	_check(boar.bonded_rider_id==rider.unit_id and boar.boar_saddle_fitted,"Breeding does not consume fitted mount or change custody")
	# A paid M2 item is handled by the existing smith payment/cancel ledger.
	var bench:Node3D=_state.get_faction_buildings(0,"WEAPON_BENCH",true)[0]
	_place(_leader,bench.global_position+Vector3.FORWARD*2.7)
	var snapshot:Dictionary=resources.duplicate(true)
	_check(_state.faction_controllers[0].queue_craft(Saddle.BOAR_KEY,bench) and Smith.pending(_state),"Second saddle order uses existing paid smith")
	_check(resources.hide==snapshot.hide-3 and resources.wood==snapshot.wood-2 and resources.fiber==snapshot.fiber-2,"Reservation debits actual materials")
	_check(Smith.cancel(_state) and resources==snapshot and Saddle.stock(_state,"BOAR")==0 and not Smith.cancel(_state),"Pre-pickup cancellation refunds exact materials once and grants no saddle")
