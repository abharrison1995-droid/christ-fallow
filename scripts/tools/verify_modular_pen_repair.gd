extends "res://scripts/tools/verify_pen_mount_clearance.gd"
const Army=preload("res://scripts/core/army_upkeep_review.gd")

func _repair_button()->Button:
	var drawer:Node=_state.hud_controller._drawer_views.get("BUILD")
	if not is_instance_valid(drawer):return null
	for btn in drawer.find_children("*","Button",true,false):
		if btn.get_meta("drawer_focus","")=="army:repair" and btn.is_visible_in_tree():return btn
	return null

func _exercise()->void:
	for tick in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():break
	_state.skip_awakening_guide();_state.bandit_grace_remaining=10000;_state.time_of_day=10.0;_state.day_length_seconds=36000
	for key in _state.faction_controllers:
		if int(key)!=0:_state.faction_controllers[key].set_process(false)
	var center:=_site()
	if not _check(center.is_finite() and Army.enabled(),"Actual clear rotated site and native repair flag"):return
	var fc:Node=_state.faction_controllers[0]
	_state.factions[0].is_founded=true;_state.factions[0].camp_position=center+Vector3.LEFT*25;_state.factions[0].level=9
	var resources:Dictionary=_state.factions[0].resources
	resources.food=150;resources.wood=80;resources.stone=50
	var pen:Node3D=fc.spawn_building("ANIMAL_PEN",center,PI/5,true)
	await _steps(8)
	var opt:bool=Army.pen_repair_review_enabled()
	_check(Pen.applies(pen) and Pen.half_for(pen)==Vector2(6,6),"Actual rotated starter pen")
	await _position(pen,Vector3(7.2,0,0))
	_check(Army.building_quote(_state,pen,_leader).is_empty(),"Full HP pen not repairable")
	pen.take_damage(float(pen.max_hp)*.60,1)
	_check(pen.hp<pen.max_hp and Army.building_quote(_state,pen,_leader).is_empty(),"Actual damaged pen, recent combat blocks repair")
	await _steps(330)
	var starter:Dictionary=Army.building_quote(_state,pen,_leader)
	_check((not starter.is_empty() and "12x12" in str(starter.get("label",""))) if opt else starter.is_empty(),"Starter real rail reach matches switch")
	await _position(pen,Vector3(0,0,0))
	_check(Army.building_quote(_state,pen,_leader).is_empty() if opt else not Army.building_quote(_state,pen,_leader).is_empty(),"Center cannot magically repair distant rails when opted-in")
	_check(Pen.expand(_state,pen,"width") and Pen.expand(_state,pen,"length") and Pen.half_for(pen)==Vector2(8,8),"Actual paid full-size pen")
	for local in [Vector3(9.2,0,0),Vector3(-9.2,0,0),Vector3(0,0,9.2),Vector3(0,0,-9.2),Vector3(9.2,0,9.2)]:
		await _position(pen,local)
		var q:Dictionary=Army.building_quote(_state,pen,_leader)
		_check(not q.is_empty() and q.edge_distance<=2.0 and "16x16" in str(q.label) if opt else q.is_empty(),"Actual rotated perimeter reach "+str(local))
	await _position(pen,Vector3(13.0,0,0))
	var no_hp:float=pen.hp;var no_wood:float=resources.wood;var no_stone:float=resources.stone
	_check(Army.building_quote(_state,pen,_leader).is_empty() and not Army.repair_building(_state,pen) and pen.hp==no_hp and resources.wood==no_wood and resources.stone==no_stone,"Real remote refusal no material/HP effect")
	await _position(pen,Vector3(-9.2,0,0) if opt else Vector3.ZERO)
	var quote:Dictionary=Army.building_quote(_state,pen,_leader)
	if not _check(not quote.is_empty() and quote.can_pay and Army.nearby_repair(_state)==pen,"Actual local quote selects same pen"):return
	var before_hp:float=pen.hp;var before:Dictionary=resources.duplicate(true)
	_key(KEY_B);await _steps(6)
	var btn:=_repair_button()
	if not _check(is_instance_valid(btn) and not btn.disabled and ("16x16" in btn.text if opt else not "16x16" in btn.text),"Actual Build drawer includes correct named quote"):return
	_check(str(int(quote.amount)) in btn.text and "HP" in btn.text,"Actual quote displays HP restored")
	await _shot("s3-pen-repair-quote")
	btn.grab_focus();_key(KEY_ENTER);await _steps(4)
	_check(is_equal_approx(pen.hp,before_hp+float(quote.amount)),"Native repair applies quoted HP")
	for key in quote.costs:_check(is_equal_approx(float(resources[key]),float(before[key])-float(quote.costs[key])),"Native quote exact material "+key)
	_key(KEY_ESCAPE);await _steps(3)
	var wood:float=resources.wood;resources.wood=0
	var still:float=pen.hp;var stone:float=resources.stone
	_check(not Army.repair_building(_state,pen) and pen.hp==still and resources.wood==0 and resources.stone==stone,"Insufficient wood no partial payment or HP")
	resources.wood=wood
	_check(_state.save_game("user://pen-repair-review.json"),"Actual damaged/repaired full-size pen save")
	pen.take_damage(1.0,1)
	_check(Army.building_quote(_state,pen,_leader).is_empty() and not Army.repair_building(_state,pen),"Recently damaged cannot repair")
	pen.repair(pen.max_hp)
	_check(Army.building_quote(_state,pen,_leader).is_empty() and not Army.repair_building(_state,pen),"Full health still refused")
	pen._destroy(1)
	_check(pen.is_destroyed and Army.building_quote(_state,pen,_leader).is_empty() and not Army.repair_building(_state,pen),"Ruined own pen cannot be repaired or charged")
