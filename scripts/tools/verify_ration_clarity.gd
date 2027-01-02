extends "res://scripts/tools/verify_personal_party_review.gd"
const Forecast=preload("res://scripts/core/food_forecast_review.gd")
const Farming=preload("res://scripts/core/farming_rules.gd")
const Saddle=preload("res://scripts/core/deer_saddle_review.gd")
const Upkeep=preload("res://scripts/core/colony_upkeep.gd")

func _exercise()->void:
	for i in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():break
	_state.skip_awakening_guide();_state.bandit_grace_remaining=10000;_state.time_of_day=10.0;_state.day_length_seconds=36000
	for key in _state.faction_controllers:
		if int(key)!=0:_state.faction_controllers[key].set_process(false)
	var center:Vector3=_state.ground_for_overhaul(_state.valley_layout.camp_position(0))
	var fc:Node=_state.faction_controllers[0]
	fc.spawn_building("CAMPFIRE",center)
	fc.spawn_building("STORAGE_PIT",_state.ground_for_overhaul(center+Vector3.RIGHT*9))
	var pen:Node3D=fc.spawn_building("ANIMAL_PEN",_state.ground_for_overhaul(center+Vector3.LEFT*15))
	_state.factions[0].is_founded=true;_state.factions[0].camp_position=center
	var resources:Dictionary=_state.factions[0].resources
	var no_herd:Dictionary=Forecast.snapshot(_state,0)
	_check(no_herd.mounts==0.0 and is_equal_approx(no_herd.daily,_state.get_daily_food_cost(0)),"Native no-herd forecast")
	# Two staged native herd states, not proof of capture or saddle acquisition.
	var deer:Node3D=_state.world_node._spawn_animal("DEER",_state.ground_for_overhaul(pen.global_position+Vector3.FORWARD*2))
	var boar:Node3D=_state.world_node._spawn_animal("BOAR",_state.ground_for_overhaul(pen.global_position+Vector3.BACK*2))
	deer.domesticate(0,pen.global_position);boar.domesticate(0,pen.global_position)
	deer.training_feeds=Farming.MOUNT_TRAINING;deer.deer_saddle_fitted=true
	boar.training_feeds=0
	_check(deer.is_trained_mount(0) and not boar.is_trained_mount(0) and pen.get_herd().size()==2,"Mixed live herd and fitted trained deer")
	resources.food=80.0
	var mixed:Dictionary=Forecast.snapshot(_state,0)
	_check(is_equal_approx(mixed.daily,no_herd.daily+Farming.mount_ration("DEER")) and is_equal_approx(mixed.mounts,Farming.mount_ration("DEER")),"Native forecast includes trained mount exactly once")
	_check(is_equal_approx(mixed.people+mixed.mounts,mixed.daily),"Breakdown reconciles authoritative total")
	_check(is_equal_approx(Forecast.pen_feed_estimate(pen),Farming.FEED_COST),"Next regular feed excludes already-fed fitted mount")
	var before:float=resources.food
	var text:String=Forecast.summary(_state,0)
	_check("credited only" in text and "do not prove rations were paid" in text and "breeding" in text,"Explicit credited stock versus atmosphere")
	_check(("Optional riding reserve" in Forecast.pen_summary(_state,pen))==(Saddle.enabled("DEER") or Saddle.enabled("BOAR")),"Optional reserve appears only with relevant pilot")
	_check(resources.food==before,"All forecast reads leave exact stock unchanged")
	var hud:Control=_state.hud_controller;hud.activate_campaign()
	_place(_leader,center+Vector3.BACK*3);_pc.set_first_person(false);await _steps(12)
	hud._update_top_bar()
	_check(("credited only" in hud._resource_values["food"].tooltip_text)==Forecast.enabled(),"Actual HUD Food tooltip gates correctly")
	hud.toggle_drawer("COLONY");await _steps(3)
	var drawer:Control=hud._drawer_views.get("COLONY")
	if not _check(is_instance_valid(drawer),"Actual native colony drawer"):return
	drawer.select_section("Fields & Herds");await _steps(5)
	_check(("Next regular feed estimate" in drawer._farm_label.text)==Forecast.enabled(),"Real Fields and Herds label gates correctly")
	_check(("Tribal stores: 80.0" in drawer._farm_label.text)==Forecast.enabled(),"Credited Food display, not herd value")
	await _shot("e4-ration-clarity")
	hud.close_drawer()
	before=float(resources.food);pen._feed_and_breed()
	_check(is_equal_approx(before-float(resources.food),Farming.FEED_COST),"Actual native regular pen debit matches estimate")
	# No optional birth can occur with one adult of either species.
	_check(pen.get_herd().size()==2,"No extra animal or food grant from display")
	var due:float=_state.get_daily_food_cost(0);before=float(resources.food)
	Upkeep.charge_day(_state,_state._militia_food)
	_check(is_equal_approx(before-float(resources.food),due),"Native daily debit equals forecast when stocked and no captives")
	resources.food=0.0
	var empty:Dictionary=Forecast.snapshot(_state,0)
	_check(empty.stored==0.0 and empty.daily>0.0 and "0.0 Food (credited only)" in Forecast.summary(_state,0),"Empty store distinct from ration need")
	var missed:int=deer.missed_rations
	Upkeep.charge_day(_state,_state._militia_food)
	_check(resources.food==0.0 and deer.missed_rations==missed+1,"Native shortage no false paid mount ration")
	_check(Forecast.snapshot(_state,0).stored==0.0,"No forecast credit after shortage")
	_check(_state.save_game(),"Native save accepts unchanged accounting")
