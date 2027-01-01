extends "res://scripts/tools/verify_personal_party_review.gd"
const Saddle=preload("res://scripts/core/deer_saddle_review.gd")
const Farming=preload("res://scripts/core/farming_rules.gd")
var Riding:Script

func _run()->void:
	if not Stroke.isolated_user_data() or not Saddle.enabled("BOAR"):
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out=arg.trim_prefix("--out-dir=")
	_state=root.get_node("GameState")
	Riding=load("res://scripts/entities/ground_riding.gd")
	_mount()
	await process_frame
	if await _start(false):
		await _exercise()
	_unmount()
	await process_frame
	if _checks<25:
		_failures+=1
	print("M2 BOAR CUSTODY ",_checks," checks, ",_failures," failures")
	quit(int(_failures!=0))

func _place_animal(animal:Node3D,at:Vector3)->void:
	animal.global_position=_state.ground_for_overhaul(at)
	_state.spatial_index.update_wildlife(animal)

func _button(drawer:Control,key:String)->BaseButton:
	for button in drawer.find_children("*","BaseButton",true,false):
		if button.get_meta("drawer_focus","")==key and button.is_visible_in_tree():return button
	return null

func _animal(id:int)->Node:
	for a in _state.wildlife_container.get_children():
		if a.get("livestock_id")==id and not a.is_dead:
			return a
	return null

func _exercise()->void:
	for i in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():break
	_state.skip_awakening_guide()
	_state.bandit_grace_remaining=10000
	_state.time_of_day=10.0
	_state.current_phase=_state.get_schedule_phase(10.0)
	_state.day_length_seconds=36000
	for key in _state.faction_controllers:
		if int(key)!=0:_state.faction_controllers[key].set_process(false)
	var center:Vector3=_state.ground_for_overhaul(_state.valley_layout.camp_position(0)+Vector3.RIGHT*15)
	var fc:Node=_state.faction_controllers[0]
	var fire:Node3D=fc.spawn_building("CAMPFIRE",center)
	var bench:Node3D=fc.spawn_building("WEAPON_BENCH",_state.ground_for_overhaul(center+Vector3.RIGHT*9))
	var store:Node3D=fc.spawn_building("STORAGE_PIT",_state.ground_for_overhaul(center+Vector3.FORWARD*7))
	var pen:Node3D=fc.spawn_building("ANIMAL_PEN",_state.ground_for_overhaul(center+Vector3.LEFT*9))
	var hut:Node3D=fc.spawn_building("SLEEPING_HUT",_state.ground_for_overhaul(center+Vector3.BACK*10))
	_state.factions[0].is_founded=true
	_state.factions[0].camp_position=center
	_state.factions[0].level=9
	var resources:Dictionary=_state.factions[0].resources
	resources.food=120
	resources.hide=30
	resources.fiber=30
	resources.wood=30
	_place(_leader,pen.global_position+Vector3.BACK*2)
	_pc.set_first_person(false)
	var smith:Node3D=fc.spawn_colonist(_state.ground_for_overhaul(center+Vector3.BACK*5),Data.Lineage.CRAG_BORN,0,Data.Role.BUILDER_CRAFTER)
	var rider:Node3D=fc.spawn_colonist(_state.ground_for_overhaul(pen.global_position+Vector3.RIGHT*2),Data.Lineage.CRAG_BORN,0,Data.Role.WARRIOR)
	rider.set_role_and_class(Data.Role.WARRIOR,Data.WarriorClass.SPEARMAN)
	rider.melee_rank=3
	rider.equip_loadout("STONE_SPEAR")
	Housing.assign_bed(_state,rider)
	rider.squad_order=Data.SquadOrder.HOLD
	rider.hold_position=rider.global_position
	var boar:Node3D=_state.world_node._spawn_animal("BOAR",_state.ground_for_overhaul(pen.global_position+Vector3.FORWARD*1.5))
	seed(1)
	# Native attempted capture; repeated attempts retain their actual food cost.
	var start_food:float=resources.food
	var tries:=0
	for i in 5:
		tries+=1
		if boar.attempt_tame(_leader):break
		for j in 365:await physics_frame
		_place_animal(boar,pen.global_position+Vector3.FORWARD*1.5)
	if not _check(boar.owner_faction==0 and resources.food==start_food-tries*Farming.TAME_COST,"Native tame and paid food, no free capture"):
		return
	var boar_id:int=boar.livestock_id
	var rider_id:int=rider.unit_id
	# Real native pen training and debit with only one boar.
	_place_animal(boar,pen.global_position+Vector3.FORWARD*1.5)
	var food:float=resources.food
	for i in Farming.MOUNT_TRAINING:pen._feed_and_breed()
	_check(boar.is_trained_mount(0) and resources.food==food-Farming.MOUNT_TRAINING*Farming.FEED_COST,"Native paid pen feeds train captured boar")
	_check(not boar._animal_pivot.has_node("Saddle") or not boar._animal_pivot.get_node("Saddle").visible,"Unfitted adult no longer displays free saddle")
	_check(Saddle.bond_refusal(_state,boar,rider).contains("two healthy"),"Protect two breeding adults")
	# Two healthy reserve adults are explicit fixture stock, not additional claimed captures.
	var a:Node3D=_state.world_node._spawn_animal("BOAR",_state.ground_for_overhaul(pen.global_position+Vector3.LEFT*1.5))
	a.domesticate(0,pen.global_position)
	var b:Node3D=_state.world_node._spawn_animal("BOAR",_state.ground_for_overhaul(pen.global_position+Vector3.RIGHT*1.5))
	b.domesticate(0,pen.global_position)
	await _steps(8)
	_place(_leader,pen.global_position+Vector3.BACK*2)
	_place(rider,pen.global_position+Vector3.RIGHT*2)
	_place_animal(boar,pen.global_position+Vector3.FORWARD*1.5)
	_place_animal(a,pen.global_position+Vector3.LEFT*1.5)
	_place_animal(b,pen.global_position+Vector3.RIGHT*1.5)
	_state.factions[0].stockpile[Saddle.KEY]=1 # Explicit wrong-species stock fixture.
	var refusal:=Saddle.bond_refusal(_state,boar,rider)
	print("REFUSAL ",refusal)
	_check(refusal.contains("No compatible") and not _state.assign_player_rider(boar,rider),"No compatible saddle, no bond despite one deer saddle")
	_check(Saddle.stock(_state)==1,"Wrong-species saddle stays in stock")
	food=resources.food
	resources.food=0
	_check(Saddle.bond_refusal(_state,boar,rider).contains("reserve") and not _state.assign_player_rider(boar,rider),"Food reserve blocks optional cavalry")
	resources.food=food
	_place(_leader,bench.global_position+Vector3.FORWARD*2.7)
	await _steps(8)
	var initial:Dictionary=resources.duplicate(true)
	_state.hud_controller.toggle_drawer("COLONY")
	await _steps(8)
	var drawer:Control=_state.hud_controller._drawer_views["COLONY"]
	drawer.select_section("Fields & Herds")
	await _steps(8)
	var order_btn:=_button(drawer,"order-boar-saddle")
	if not _check(order_btn!=null and not order_btn.disabled,"Native herd drawer offers local paid saddle order"):
		return
	await _shot("m2-herd-order")
	order_btn.pressed.emit()
	await _steps(4)
	_state.hud_controller.toggle_drawer("COLONY")
	await _steps(4)
	if not _check(Smith.pending(_state) and Smith.order(_state).recipe==Saddle.BOAR_KEY,"Native Weapon Bench queues paid saddle via drawer"):
		print("ORDER REFUSAL ",Saddle.order_refusal(_state,bench,"BOAR"))
		return
	_check(Saddle.stock(_state,"BOAR")==0 and resources.hide==initial.hide-3 and resources.fiber==initial.fiber-2 and resources.wood==initial.wood-2,"Paid order debits exact resources, not immediate stock")
	_check(not fc.queue_craft(Saddle.BOAR_KEY,bench) and Saddle.stock(_state,"BOAR")==0,"Duplicate pending order refused")
	var row:=Smith.order(_state)
	var seen:Dictionary={}
	for i in 1800:
		await physics_frame
		if not seen.has(row.phase):
			seen[row.phase]=true
			print("SMITH ",row.phase)
			if row.phase=="working":await _shot("m2-smith")
		if row.phase=="delivered":break
	if not _check(seen.has("working") and seen.has("carrying") and row.phase=="delivered" and Saddle.stock(_state,"BOAR")==1,"Actual smith work and physical delivery of one saddle"):
		return
	_place(_leader,pen.global_position+Vector3.BACK*2)
	_place(rider,pen.global_position+Vector3.RIGHT*2)
	_place_animal(boar,pen.global_position+Vector3.FORWARD*1.5)
	_place_animal(a,pen.global_position+Vector3.LEFT*1.5)
	_place_animal(b,pen.global_position+Vector3.RIGHT*1.5)
	_check(Party.invite(_state,rider),"Eligible warrior temporarily joins party")
	_check(not _state.assign_player_rider(boar,rider) and Saddle.stock(_state,"BOAR")==1,"Party member cannot double as cavalry")
	_check(Party.send_home(_state,rider),"Party warrior begins native return home")
	_check(not _state.assign_player_rider(boar,rider) and Saddle.stock(_state,"BOAR")==1,"Returning party duty still reserves rider")
	for i in 900:
		if not Party.assigned(rider):break
		await physics_frame
	if not _check(not Party.assigned(rider),"Actual resident walks home and clears party duty"):
		return
	_place(rider,pen.global_position+Vector3.RIGHT*2)
	_place(_leader,pen.global_position+Vector3.BACK*2)
	_place_animal(boar,pen.global_position+Vector3.FORWARD*1.5)
	_place_animal(a,pen.global_position+Vector3.LEFT*1.5)
	_place_animal(b,pen.global_position+Vector3.RIGHT*1.5)
	rider.squad_order=Data.SquadOrder.HOLD
	rider.hold_position=rider.global_position
	print("BOND REFUSAL ",Saddle.bond_refusal(_state,boar,rider))
	_state.hud_controller.toggle_drawer("COLONY")
	await _steps(8)
	drawer=_state.hud_controller._drawer_views["COLONY"]
	drawer.select_section("Fields & Herds")
	await _steps(8)
	var picker:=_button(drawer,"assign-rider:%d"%boar_id) as OptionButton
	if not _check(picker!=null and not picker.disabled and picker.item_count==2,"Native herd drawer lists only eligible rider"):
		return
	await _shot("m2-herd-assign")
	picker.item_selected.emit(1)
	await _steps(4)
	_state.hud_controller.toggle_drawer("COLONY")
	await _steps(4)
	if not _check(boar.bonded_rider_id==rider_id,"Actual eligible warrior bonds trained captured boar via drawer"):
		return
	_check(Saddle.stock(_state,"BOAR")==0 and boar.boar_saddle_fitted and rider.bonded_mount_id==boar_id and boar.bonded_rider_id==rider_id,"One receipt consumed, reciprocal native IDs")
	_check(Saddle.stock(_state)==1 and not boar.deer_saddle_fitted,"Boar fit never spends or claims deer custody")
	_check(not Party.invite(_state,rider),"Bonded rider cannot enter party")
	_check(not Saddle.return_saddle(_state,boar) and Saddle.stock(_state,"BOAR")==0,"Bond must release before saddle return")
	_check(not pen.harvest_surplus_livestock(),"Fitted animal not eligible surplus with two breeding adults")
	_check(boar._animal_pivot.get_node_or_null("Saddle")!=null and boar._animal_pivot.get_node("Saddle").visible,"Native fitted saddle is visible")
	await _shot("m2-fitted-boar")
	# Fixture completes drill only; movement/mount transitions must be native.
	rider.riding_drill=Farming.RIDING_DRILL_TIME
	rider.squad_order=Data.SquadOrder.RETREAT
	for i in 600:
		if rider._mounted:break
		await physics_frame
	_check(rider._mounted and boar.rider_unit_id==rider_id,"Native retreat duty mounts the fitted boar after completed drill fixture")
	await _shot("m2-mounted")
	_check(rider.global_position.distance_to(boar.global_position)<0.15 and rider._collider.shape==boar.get_mount_shape(),"Native mounted rider shares animal motion and collider")
	rider.squad_order=Data.SquadOrder.FOLLOW
	var before_move:Vector3=boar.global_position
	_place(_leader,center+Vector3.BACK*22)
	for i in 360:
		await physics_frame
		if boar.global_position.distance_to(before_move)>3.0:break
	_check(boar.global_position.distance_to(before_move)>3.0 and rider.global_position.distance_to(boar.global_position)<0.15,"Native mounted Follow travels without duplicated movement")
	_check(_state.save_game("user://m2-boar.json"),"Native mounted save")
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("user://m2-boar.json"))
	var bad:Dictionary=raw.duplicate(true)
	for bad_row in bad.wildlife:
		if int(bad_row.get("livestock_id",0))==boar_id:bad_row.boar_saddle_fitted="true"
	bad.factions["0"].stockpile[Saddle.BOAR_KEY]=-2
	var normalized:Dictionary=Save.unpack(bad)
	_check(not normalized.is_empty() and int(normalized.factions[0].stockpile.get(Saddle.BOAR_KEY,0))==0 and normalized.wildlife.filter(func(row):return int(row.get("livestock_id",0))==boar_id and not row.has("boar_saddle_fitted")).size()==1,"Invalid negative stock/string receipt normalized without granting saddle")
	_check(_state.load_game("user://m2-boar.json"),"Native warm load")
	await _steps(10)
	boar=_animal(boar_id)
	rider=_by_id(rider_id)
	if not _check(is_instance_valid(boar) and is_instance_valid(rider),"Stable IDs survive"):
		return
	_check(boar.boar_saddle_fitted and Saddle.stock(_state,"BOAR")==0 and boar.bonded_rider_id==rider_id and rider.bonded_mount_id==boar_id and boar.rider_unit_id==rider_id and rider._mounted,"Mounted receipt and reciprocal bond survive without free stock")
	_unmount()
	await process_frame
	_mount()
	await process_frame
	if not _check(_state.load_game("user://m2-boar.json"),"Native cold Continue of mounted save"):return
	await _steps(8)
	boar=_animal(boar_id)
	rider=_by_id(rider_id)
	_leader=_state.commander(1)
	if not _check(is_instance_valid(boar) and is_instance_valid(rider) and rider._mounted and boar.boar_saddle_fitted and Saddle.stock(_state,"BOAR")==0,"Cold Continue restores same mounted rider, animal and exact saddle receipt"):return
	_check(_state.release_player_rider(boar) and not rider._mounted and boar.boar_saddle_fitted,"Native release/dismount retains saddle on animal")
	pen=Riding.pen_for(boar)
	_place(_state.commander(1),pen.global_position+Vector3.LEFT*20)
	_check(not Saddle.return_saddle(_state,boar) and Saddle.stock(_state,"BOAR")==0,"No remote saddle recovery")
	_place(_state.commander(1),pen.global_position+Vector3.BACK*2)
	_place_animal(boar,pen.global_position+Vector3.FORWARD*1.5)
	_check(Saddle.return_saddle(_state,boar) and Saddle.stock(_state,"BOAR")==1 and not boar.boar_saddle_fitted,"Return at actual pen credits exact one saddle")
	_check(not Saddle.return_saddle(_state,boar) and Saddle.stock(_state,"BOAR")==1,"Repeated return cannot duplicate stock")

	# Return/reassignment and both death paths use the same native identity/records.
	_place(_leader,pen.global_position+Vector3.BACK*2)
	_place(rider,pen.global_position+Vector3.RIGHT*2)
	rider.squad_order=Data.SquadOrder.HOLD
	rider.hold_position=rider.global_position
	for other in pen.get_herd():
		if other!=boar:_place_animal(other,pen.global_position+Vector3.LEFT*1.5)
	_state.factions[0].resources.food=120
	_check(_state.assign_player_rider(boar,rider) and Saddle.stock(_state,"BOAR")==0,"Returned saddle can be issued once again")
	_check(_state.release_player_rider(boar) and boar.boar_saddle_fitted,"Unbonded animal retains fitted receipt")
	_place(rider,pen.global_position+Vector3.RIGHT*2)
	_check(_state.assign_player_rider(boar,rider) and Saddle.stock(_state,"BOAR")==0,"Already fitted boar re-bonds without needing or consuming another saddle")
	rider._die(null,-3)
	_check(boar.bonded_rider_id==0 and boar.rider_unit_id==0 and boar.boar_saddle_fitted and Saddle.stock(_state,"BOAR")==0,"Native ordinary rider death leaves same fitted boar and no duplicate saddle")
	var replacement:Node3D=_state.faction_controllers[0].spawn_colonist(_state.ground_for_overhaul(pen.global_position+Vector3.RIGHT*2),Data.Lineage.CRAG_BORN,0,Data.Role.WARRIOR)
	replacement.set_role_and_class(Data.Role.WARRIOR,Data.WarriorClass.SPEARMAN)
	replacement.melee_rank=3
	replacement.squad_order=Data.SquadOrder.HOLD
	replacement.hold_position=replacement.global_position
	_check(_state.assign_player_rider(boar,replacement) and Saddle.stock(_state,"BOAR")==0,"Replacement resident inherits same fitted mount without duplicating saddle")
	boar._die(null,-3)
	_check(replacement.bonded_mount_id==0 and boar.is_dead and Saddle.stock(_state,"BOAR")==0,"Native animal death releases rider, loses fitted saddle and cannot credit stock")
	_check(not Saddle.return_saddle(_state,boar),"Dead mount cannot return a saddle")