extends "res://scripts/tools/verify_modular_pen_review.gd"
## Independent sized pen / herd test, explicit native fixtures for initial occupants only.
func _exercise()->void:
	for i in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():break
	_state.skip_awakening_guide();_state.bandit_grace_remaining=10000;_state.time_of_day=10.0;_state.day_length_seconds=36000
	for key in _state.faction_controllers:
		if int(key)!=0:_state.faction_controllers[key].set_process(false)
	var center:=_site()
	if not _check(center.is_finite(),"Independent dry expansion site"):return
	var fc:Node=_state.faction_controllers[0]
	_state.factions[0].is_founded=true;_state.factions[0].camp_position=center+Vector3.LEFT*25;_state.factions[0].level=9
	var resources:Dictionary=_state.factions[0].resources
	resources.food=150;resources.wood=60;resources.stone=35
	var pen:Node3D=fc.spawn_building("ANIMAL_PEN",center,0.0,true)
	await _steps(10)
	await _position(pen,Vector3(-2.5,0,-2.5))
	var cap:=Pen.capacity(pen,0)
	_check(Pen.applies(pen) and Pen.half_for(pen)==Vector2(6,6),"Native starter layout")
	var ids:Array[int]=[]
	for kind in ["DEER","BOAR"]:
		var animal:Node3D=_state.world_node._spawn_animal(kind,_state.ground_for_overhaul(pen.to_global(Vector3(ids.size()*1.4,0,0))))
		animal.domesticate(0,pen.global_position)
		ids.append(animal.livestock_id)
		_state.spatial_index.update_wildlife(animal)
	await _steps(15)
	_check(pen.get_herd().size()==2,"Two native fixture livestock, unique IDs")
	var initial_w:float=resources.wood;var initial_s:float=resources.stone
	print("M3 SIZE initial ",Pen.expansion_refusal(_state,pen,"width"))
	if not _check(Pen.expand(_state,pen,"width"),"Paid width expansion with herd resident"):return
	_check(Pen.half_for(pen)==Vector2(8,6) and Pen.capacity(pen,0)==cap+3,"Native width/capacity")
	_check(resources.wood==initial_w-10 and resources.stone==initial_s-2,"Exact width payment")
	await _shot("m3-expanded")
	var blocker:Node3D=fc.spawn_building("STORAGE_PIT",pen.to_global(Vector3(0,0,-10)),0.0,true)
	_check(not Pen.expand(_state,pen,"length"),"Obstruction prevents length expansion")
	_check(Pen.half_for(pen)==Vector2(8,6) and resources.wood==initial_w-10 and resources.stone==initial_s-2,"Denied expansion no charge or mutation")
	blocker._destroy(0);await _steps(5)
	print("M3 SIZE length ",Pen.expansion_refusal(_state,pen,"length"))
	if not _check(Pen.expand(_state,pen,"length"),"Paid second axis with resident herd"):return
	_check(Pen.half_for(pen)==Vector2(8,8) and Pen.capacity(pen,0)==cap+6,"Native full 16x16 capacity")
	_check(resources.wood==initial_w-20 and resources.stone==initial_s-4,"Exact second payment")
	_check(not Pen.expand(_state,pen,"length"),"Maximum module refuses")
	_check(resources.wood==initial_w-20 and resources.stone==initial_s-4,"Maximum refusal no charge")
	_check(Pen.toggle_gate(_state,pen),"Open gate before save")
	await _shot("m3-full")
	_check(pen.get_herd().map(func(a):return a.livestock_id).size()==2,"No extra livestock after expansion")
	_check(_state.save_game("user://m3-pen.json"),"Native save with full pen")
	_unmount();await process_frame;_mount();await process_frame
	if not _check(_state.load_game("user://m3-pen.json"),"Native reload expanded pen"):return
	await _steps(12)
	var restored:Array=_state.get_faction_buildings(0,"ANIMAL_PEN",true)
	if not _check(restored.size()==1 and Pen.applies(restored[0]),"One restored modular pen"):return
	_check(Pen.half_for(restored[0])==Vector2(8,8) and restored[0].pen_review_gate_open,"Size, gate survive reload")
	_check(Pen.capacity(restored[0],0)==cap+6,"Capacity survives reload")
	var re:Array=restored[0].get_herd().map(func(a):return a.livestock_id)
	_check(re.size()==2 and ids.all(func(id):return id in re),"Exact herd IDs survive reload")
