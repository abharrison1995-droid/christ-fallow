extends "res://scripts/tools/verify_personal_party_review.gd"
const Saddle=preload("res://scripts/core/deer_saddle_review.gd")
const Farming=preload("res://scripts/core/farming_rules.gd")
var Riding:Script

func _run()->void:
	if not Stroke.isolated_user_data() or not Saddle.enabled():
		quit(1)
		return
	var path:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source-save="):path=arg.trim_prefix("--source-save=")
	if not path.contains("m1deer-pilot-") or not FileAccess.file_exists(path):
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
	print("M1 EXTRA GATES ",_checks," checks, ",_failures," failures")
	quit(int(_failures!=0))

func _exercise()->void:
	await _steps(8)
	var deer:Node3D
	for a in _state.wildlife_container.get_children():
		if a.deer_saddle_fitted:
			deer=a
			break
	if not _check(is_instance_valid(deer) and is_instance_valid(deer._bonded_rider),"Native fitted deer and rider exist"):return
	var rider:Node3D=deer._bonded_rider
	var pen:Node3D=Riding.pen_for(deer)
	_leader=_state.commander(1)
	_state.factions[0].resources.food=160
	_check(_state.release_player_rider(deer),"Native release before gate tests")
	_place(_leader,pen.global_position+Vector3.BACK*2)
	_place(rider,pen.global_position+Vector3.RIGHT*2)
	rider.squad_order=Data.SquadOrder.HOLD
	rider.hold_position=rider.global_position
	for a in pen.get_herd():
		a.global_position=_state.ground_for_overhaul(pen.global_position+(Vector3.FORWARD*1.5 if a==deer else Vector3.LEFT*1.5))
		_state.spatial_index.update_wildlife(a)
	_check(Saddle.return_saddle(_state,deer) and Saddle.stock(_state)==1,"Local return yields one receipt")
	# Negative tests use explicit state fixtures, preserving already tested native saved identities.
	var stock:Dictionary=_state.factions[0].stockpile
	stock[Saddle.KEY]=0
	stock["boar_saddles"]=1
	_check(not _state.assign_player_rider(deer,rider) and stock["boar_saddles"]==1 and Saddle.stock(_state)==0,"Wrong-species stock cannot issue a deer saddle")
	stock.erase("boar_saddles")
	stock[Saddle.KEY]=1
	deer.maturity_remaining=Farming.MATURITY_TIME
	_check(not _state.assign_player_rider(deer,rider) and Saddle.stock(_state)==1,"Juvenile cannot convert to cavalry")
	deer.maturity_remaining=0.0
	var hp:float=deer.hp
	deer.hp=deer.max_hp*0.6
	_check(not _state.assign_player_rider(deer,rider) and Saddle.stock(_state)==1,"Injured mount refuses saddle")
	deer.hp=hp
	deer.missed_rations=Farming.MISSED_RATION_LIMIT
	_check(not _state.assign_player_rider(deer,rider) and Saddle.stock(_state)==1,"Starved mount refuses saddle")
	deer.missed_rations=0
	rider.melee_rank=2
	_check(not _state.assign_player_rider(deer,rider) and Saddle.stock(_state)==1,"Underqualified rank rejected")
	rider.melee_rank=3
	_place(rider,pen.global_position+Vector3.RIGHT*20)
	_check(not _state.assign_player_rider(deer,rider) and Saddle.stock(_state)==1,"Remote rider cannot take gear")
	_place(rider,pen.global_position+Vector3.RIGHT*2)
	rider.hold_position=rider.global_position
	var enemy:Node3D=_state.faction_controllers[1].spawn_colonist(_state.ground_for_overhaul(pen.global_position+Vector3.BACK*5),Data.Lineage.CRAG_BORN,0,Data.Role.WARRIOR)
	enemy.set_physics_process(false)
	_state.set_diplomatic_state(0,1,Data.DiplomaticState.AT_WAR)
	_state.spatial_index.update_unit(enemy)
	_check(Saddle.bond_refusal(_state,deer,rider).contains("Hostile") and not _state.assign_player_rider(deer,rider) and Saddle.stock(_state)==1,"Genuine indexed hostile near pen blocks issue")
	_place(enemy,pen.global_position+Vector3.LEFT*60)
	if not _check(_state.assign_player_rider(deer,rider) and Saddle.stock(_state)==0,"Cleared safe pen allows exact one saddle issue"):return
	var before:int=pen.get_herd().size()
	var resources:Dictionary=_state.factions[0].resources
	var food:float=resources.food
	pen._feed_and_breed()
	_check(pen.get_herd().size()==before+1 and resources.food<food,"Protected uncoupled adults produce a real paid native offspring")
	_check(deer.bonded_rider_id==rider.unit_id and deer.deer_saddle_fitted,"Breeding does not consume fitted mount or change custody")
	# A paid M1 item is handled by the existing smith payment/cancel ledger.
	var bench:Node3D=_state.get_faction_buildings(0,"WEAPON_BENCH",true)[0]
	_place(_leader,bench.global_position+Vector3.FORWARD*2.7)
	var snapshot:Dictionary=resources.duplicate(true)
	_check(_state.faction_controllers[0].queue_craft(Saddle.KEY,bench) and Smith.pending(_state),"Second saddle order uses existing paid smith")
	_check(resources.hide==snapshot.hide-3 and resources.wood==snapshot.wood-2 and resources.fiber==snapshot.fiber-2,"Reservation debits actual materials")
	_check(Smith.cancel(_state) and resources==snapshot and Saddle.stock(_state)==0 and not Smith.cancel(_state),"Pre-pickup cancellation refunds exact materials once and grants no saddle")
