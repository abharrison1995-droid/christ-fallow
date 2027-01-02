extends "res://scripts/tools/verify_modular_pen_review.gd"
## Independent sized pen / herd test, explicit native fixtures for initial occupants only.
func _site()->Vector3:
	var start:Vector3=_state.valley_layout.camp_position(0)
	var nav=_state.get_overhaul_navigation()
	for r in [35.0,45.0,55.0,70.0,85.0,110.0]:
		for i in 24:
			var pos:Vector3=_state.ground_for_overhaul(start+Vector3(cos(i*TAU/24.0),0,sin(i*TAU/24.0))*r)
			if not load("res://scripts/core/overhaul_ground_motion.gd").placement_message(nav,pos,Pen.half_size(2,2).length(),0.0).is_empty():continue
			if not _state.world_node.footprint_obstruction(pos,Pen.half_size(2,2).length()).is_empty():continue
			var occupied:=false
			for container in [_state.units_container,_state.wildlife_container]:
				for actor in container.get_children():
					if actor is Node3D and actor.global_position.distance_to(pos)<18.0:occupied=true;break
				if occupied:break
			if not occupied:return pos
	return Vector3.INF

func _pen_button(pen:Node3D,axis:String)->Button:
	var drawer:Node=_state.hud_controller._drawer_views.get("COLONY")
	if not is_instance_valid(drawer):
		return null
	for btn in drawer.find_children("*","Button",true,false):
		if btn.get_meta("drawer_focus","") == "pen-expand-%s:%d"%[axis,pen.get_instance_id()]:
			return btn
	return null

func _press_pen(pen:Node3D,axis:String)->bool:
	var btn:=_pen_button(pen,axis)
	if not is_instance_valid(btn) or btn.disabled:
		return false
	_state.hud_controller._drawer_scroll.ensure_control_visible(btn)
	await _steps(3)
	btn=_pen_button(pen,axis)
	if not is_instance_valid(btn) or btn.disabled:
		return false
	_click(btn)
	await _steps(4)
	return true

func _pen_status(pen:Node3D,axis:String)->String:
	var btn:=_pen_button(pen,axis)
	if not is_instance_valid(btn):
		return ""
	var status:=btn.get_parent().get_node_or_null("PenPreview"+axis.capitalize()) as Label
	return status.text if status!=null else ""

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
	for container in [_state.units_container,_state.wildlife_container]:
		for actor in container.get_children():
			if actor is Node3D and actor.global_position.distance_to(center)<15:print("M3 SIZE actor=",actor.name," pos=",pen.to_local(actor.global_position)," dead=",actor.get("is_dead"))
	if "--whole-day-interaction-review" in OS.get_cmdline_user_args():
		_state.hud_controller._open_colony_section("Fields & Herds")
		await _steps(12)
		resources.wood=9
		_state.resources_changed.emit(0)
		_check(await _press_pen(pen,"width") and "10 Wood" in _pen_status(pen,"width") and resources.wood==9,"Preview states insufficient timber without payment")
		resources.wood=initial_w
		_state.resources_changed.emit(0)
		_check(await _press_pen(pen,"width") and _pen_button(pen,"width").text=="Expand width" and resources.wood==initial_w,"Clear preview still does not pay")
		await _shot("q4-preview-clear")
		resources.wood=9
		_state.resources_changed.emit(0)
		_check(await _press_pen(pen,"width") and "10 Wood" in _pen_status(pen,"width") and pen.pen_review_columns==1 and resources.wood==9,"Changed stock rechecked at confirmation; no debit")
		await _shot("q4-preview-no-wood")
		resources.wood=initial_w
		_state.resources_changed.emit(0)
		_check(await _press_pen(pen,"width") and await _press_pen(pen,"width"),"Actual preview and confirmation buttons")
		if not _check(pen.pen_review_columns==2,"Paid width expansion using actual drawer with herd resident"):return
		_state.hud_controller.close_drawer()
	else:
		if not _check(Pen.expand(_state,pen,"width"),"Paid width expansion with herd resident"):return
	_check(Pen.half_for(pen)==Vector2(8,6) and Pen.capacity(pen,0)==cap+3,"Native width/capacity")
	_check(resources.wood==initial_w-10 and resources.stone==initial_s-2,"Exact width payment")
	await _shot("m3-expanded")
	var blocker:Node3D=fc.spawn_building("STORAGE_PIT",pen.to_global(Vector3(0,0,-10)),0.0,true)
	_check(not Pen.expand(_state,pen,"length"),"Obstruction prevents length expansion")
	if "--whole-day-interaction-review" in OS.get_cmdline_user_args():
		_state.hud_controller._open_colony_section("Fields & Herds")
		await _steps(12)
		_check(await _press_pen(pen,"length") and "overlap" in _pen_status(pen,"length").to_lower(),"Live drawer explains obstruction with no debit")
		await _shot("q4-preview-blocked")
		_state.hud_controller.close_drawer()
	_check(Pen.half_for(pen)==Vector2(8,6) and resources.wood==initial_w-10 and resources.stone==initial_s-2,"Denied expansion no charge or mutation")
	blocker._destroy(0);await _steps(5)
	print("M3 SIZE length ",Pen.expansion_refusal(_state,pen,"length"))
	if "--whole-day-interaction-review" in OS.get_cmdline_user_args():
		root.size=Vector2i(1280,720)
		root.get_node("Preferences").set_value("ui_scale",1.1)
		_state.hud_controller._open_colony_section("Fields & Herds")
		await _steps(16)
		_check(await _press_pen(pen,"length") and _pen_button(pen,"length").text=="Expand length","Recovered obstruction permits explicit length preview")
		_check(root.get_visible_rect().encloses(_pen_button(pen,"length").get_global_rect()),"Length confirmation fits 1280x720 large UI")
		await _shot("q4-preview-large")
		_check(await _press_pen(pen,"length"),"Actual length confirmation button")
		if not _check(pen.pen_review_rows==2,"Paid second axis using actual drawer"):return
		_state.hud_controller.close_drawer()
	else:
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
