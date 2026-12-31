extends "res://scripts/tools/capital_city_sandbox.gd"
## Real engine, isolated preview only. --population=30|45|60, --household-homes.
const Houses = preload("res://scripts/core/housing_system.gd")
const Generations = preload("res://scripts/core/generations_system.gd")
var Interaction: Script
var Portraits: Script
var bed_records := {}
var night_records: Array = []
var preview_root: Node3D
var family_pairs: Array = []
var movie_mode:=false


func _run() -> void:
	out=_arg("--out-dir","")
	population=int(_arg("--population","30"))
	if not _check(Harness.isolated_user_data() and POPS.has(population) and not out.is_empty(),"Isolated actual game and valid fixture"):
		quit(1)
		return
	seed(SEED)
	state=root.get_node("GameState")
	state.set_meta("household_review_enabled",true)
	root.add_child(load("res://scenes/main.tscn").instantiate())
	await process_frame
	if not _check(state.start_new_campaign("Preview Chief","Household Sandbox",Data.Lineage.CRAG_BORN,"crown_ridges",true,SEED),"Seeded campaign"):
		quit(1)
		return
	for i in 1600:
		await process_frame
		if state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():
			break
	if not _check(state.valley_nav!=null and state.valley_nav.is_ready(),"Native navigation ready"):
		quit(1)
		return
	state.skip_awakening_guide()
	state.bandit_grace_remaining=10000.0
	for key in state.faction_controllers:
		if int(key)!=0:
			state.faction_controllers[key].set_process(false)
	centre=state.ground_for_overhaul(state.valley_layout.camp_position(0))
	city=Design.build(state,centre)
	state.factions[0]["is_founded"]=true
	state.factions[0]["camp_position"]=centre
	state.factions[0]["level"]=3
	state.factions[0]["tech_tier"]=1
	for k in ["food","wood","stone","flint","hide","bone","fiber"]:
		state.add_resource(0,k,500.0)
	var fc: Node=state.faction_controllers[0]
	# Real additional huts, more room between homes for paths and sleep mats.
	var desired_homes:=ceili(population/2.0)+5
	var extra:=0
	for i in 35:
		if state.get_faction_buildings(0,"SLEEPING_HUT",true).size()>=desired_homes:
			break
		var offset:=Vector3((i%7-3)*12.0,0,-49.0-float(i/7)*12.0)
		var at:=Design.find_site(state,centre+offset,4.8,city.occupied,12.0)
		if at==Vector3.INF:
			continue
		var hut:Node3D=fc.spawn_building("SLEEPING_HUT",at,0.0,true)
		if is_instance_valid(hut):
			city.occupied.append({"pos":hut.global_position,"radius":4.8})
			extra+=1
	_check(state.get_faction_buildings(0,"SLEEPING_HUT",true).size()>=desired_homes,"Actual extra family homes: %d (+%d)"%[state.get_faction_buildings(0,"SLEEPING_HUT",true).size(),extra])
	_spawn_residents()
	await _steps(120)
	var units:Array=state.get_faction_units(0,true)
	_check(units.size()==population,"Actual starting population")
	var adults: Array=units.filter(func(u):return not u.is_leader and not u.is_child)
	adults.sort_custom(func(a,b):return int(a.unit_id)<int(b.unit_id))
	for i in range(0,mini(12,adults.size()-1),2):
		var a:Node=adults[i]
		var b:Node=adults[i+1]
		Generations.bond_partners(state,a,b)
		family_pairs.append([a.unit_id,b.unit_id])
		_check(a.home_hut_pos!=Vector3.ZERO and a.home_hut_pos==b.home_hut_pos,"Actual partners share home: %s & %s"%[a.unit_name,b.unit_name])
	for u in units:
		Houses.assign_bed(state,u)
	if population==30 and not family_pairs.is_empty():
		var parents:Array=family_pairs[0]
		var a:=Harness.find_unit(state,parents[0])
		var b:=Harness.find_unit(state,parents[1])
		var at:=Houses.bed_world_position(state,a)
		var child:Node=fc.spawn_colonist(at+Vector3(0,0,1.0),Data.Lineage.CRAG_BORN,Data.Gender.FEMALE,Data.Role.FORAGER,false,true)
		Generations.register_child_birth(state,child,a,b,state.day_count)
		_check(child.home_hut_pos==a.home_hut_pos and child.home_hut_pos==b.home_hut_pos and child.bed_slot_index!=a.bed_slot_index and child.bed_slot_index!=b.bed_slot_index,"Native child birth receives its own slot beside both parents")
		units=state.get_faction_units(0,true)
	_record_beds(units)
	_check(bed_records.size()==units.size(),"Assigned every resident")
	var occupied:={}
	var anchors:Array[Vector3]=[]
	for u in units:
		var key:=str(u.home_hut_pos)+":"+str(u.bed_slot_index)
		occupied[key]=true
		if not Houses.is_homeless(state,u):
			anchors.append(Houses.bed_world_position(state,u))
	_check(occupied.size()==units.size() and anchors.size()==units.size(),"Every resident owns unique usable reservation")
	var minimum:=INF
	for i in anchors.size():
		for j in range(i+1,anchors.size()):
			minimum=minf(minimum,anchors[i].distance_to(anchors[j]))
	_check(minimum>=1.65,"Distinct physical resting places, min separation %.2fm"%minimum)
	preview_root=Node3D.new()
	root.add_child(preview_root)
	_setup_camera(preview_root)
	state.day_length_seconds=36000.0
	await _night(1)
	state.time_of_day=10.0
	state.current_phase=state.get_schedule_phase(state.time_of_day)
	await _steps(1200)
	await _night(2)
	_check(units.all(func(u):return is_instance_valid(u) and bed_records.get(str(u.unit_id),{}).get("slot",-5)==u.bed_slot_index and bed_records.get(str(u.unit_id),{}).get("home","")==str(u.home_hut_pos) and bed_records.get(str(u.unit_id),{}).get("target","")==str(Houses.bed_world_position(state,u))),"Same stored home/slot and physical destination after both nights")
	if _arg("--ui","0")=="1":
		await _ui_probe()
		await _repair_probe()
	var save: String="user://household_review_%d.save"%population
	# Capture exact post-probe state before using the actual restore API.
	bed_records.clear()
	_record_beds(state.get_faction_units(0,true))
	_check(state.save_game(save),"Actual isolated campaign save")
	if _arg("--load","0")=="1":
		_check(state.load_game(save),"Native campaign load (same process)")
		for i in 1600:
			await process_frame
			if state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():
				break
		var restored:Array=state.get_faction_units(0,true)
		_check(restored.size()==bed_records.size() and restored.all(func(u):return bed_records.has(str(u.unit_id)) and bed_records[str(u.unit_id)].home==str(u.home_hut_pos) and bed_records[str(u.unit_id)].slot==u.bed_slot_index),"Reload restores each exact ID/home/slot")
	var file:=FileAccess.open(out.path_join("household-results.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failures":failures,"population":population,"beds":bed_records,"nights":night_records,"min_separation":minimum,"families":family_pairs,"save":save}, "\t"))
	print("HOUSEHOLD VERIFICATION checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)


func _record_beds(units:Array)->void:
	for u in units:
		bed_records[str(u.unit_id)]={"name":u.unit_name,"home":str(u.home_hut_pos),"slot":u.bed_slot_index,"target":str(Houses.bed_world_position(state,u)),"role":u.role}


func _night(index:int)->void:
	state.time_of_day=22.0
	state.current_phase=state.get_schedule_phase(state.time_of_day)
	var eligible:Array=state.get_faction_units(0,true).filter(func(u):return not u.is_leader and not u.is_wounded and u.role!=Data.Role.WARRIOR)
	var arrived:={}
	var elapsed:=0
	var latest:=[]
	for tick in 3600:
		await physics_frame
		if movie_mode and index==3 and tick>=120 and tick<300 and tick%3==0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(out.path_join("motion-night-%04d.jpg"%tick),.82)
		if tick%60!=0:
			continue
		elapsed=tick/60
		latest=[]
		for u in eligible:
			if not is_instance_valid(u):
				continue
			var at: Vector3=Houses.bed_world_position(state,u)
			var d:=Vector2(u.global_position.x-at.x,u.global_position.z-at.z).length()
			if u.relax_activity=="RELAX_SLEEP" and d<=Houses.REST_REACH+.15:
				arrived[str(u.unit_id)]=true
			latest.append({"id":u.unit_id,"name":u.unit_name,"distance":d,"activity":u.relax_activity,"position":str(u.global_position),"bed":str(at)})
		if tick%600==0:
			print("NIGHT ",index," t=",elapsed," arrived=",arrived.size(),"/",eligible.size())
		if arrived.size()==eligible.size():
			break
	_check(arrived.size()==eligible.size(),"Night %d actual civilian rest arrivals: %d/%d within %.2fm (%ds)"%[index,arrived.size(),eligible.size(),Houses.REST_REACH+.15,elapsed])
	night_records.append({"night":index,"arrived":arrived.size(),"eligible":eligible.size(),"seconds":elapsed,"final":latest})
	if is_instance_valid(camera):
		camera.global_position=centre+Vector3(25,22,-34)
		camera.look_at(centre+Vector3(0,1,-22))
		view_label.text="HOUSEHOLD REVIEW | Night %d | %d/%d residents reached their personal resting place"%[index,arrived.size(),eligible.size()]
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("night-%d.jpg"%index),.88)


func _key(code:Key)->void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	root.push_input(e,true)
	e=InputEventKey.new()
	e.keycode=code
	root.push_input(e,true)


func _screen(name:String)->void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))


func _movie(name:String,count:int)->void:
	if not movie_mode:
		return
	for i in count:
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("motion-%s-%04d.jpg"%[name,i]),.82)


func _ui_probe()->void:
	Interaction=load("res://scripts/entities/player_interaction.gd")
	Portraits=load("res://scripts/ui/villager_portraits.gd")
	state.time_of_day=10.0
	state.current_phase=state.get_schedule_phase(state.time_of_day)
	var hud:Control=state.hud_controller
	var pc:Node=state.player_controller
	hud.show()
	if is_instance_valid(view_label):
		view_label.hide()
	if is_instance_valid(camera):
		camera.current=false
	pc.camera.make_current()
	var overlay:CanvasLayer=hud.get_world_prompts_overlay()
	var candidates:Array=state.get_faction_buildings(0,"SLEEPING_HUT",true).filter(func(h):return Houses.occupants_of_hut(state,0,h).size()>=2)
	var found:Node3D
	var target_point:Vector3
	if not pc.is_first_person:
		pc.toggle_first_person()
	for h in candidates:
		for at in Houses.rest_slots(state,h,0):
			if not at.is_finite() or at.distance_to(h.global_position)>5.35:
				continue
			Harness.place_unit(state,pc.leader_unit,at)
			var d:Vector3=h.global_position-at
			pc.cam_yaw=rad_to_deg(atan2(-d.x,-d.z))
			pc.fp_pitch=0.0
			pc._update_camera(0.0)
			await _steps(6)
			var target:Dictionary=Interaction.get_active_interact_target(pc)
			if target.get("kind","")=="home" and target.get("target")==h:
				found=h
				target_point=at
				break
		if found!=null:
			break
	if not _check(is_instance_valid(found),"Actual first-person aim resolves occupied home through native interaction authority"):
		return
	await _movie("hover",48)
	await _steps(80)
	var peek:Control=overlay._home_peek
	_check(peek.visible and peek.mouse_filter==Control.MOUSE_FILTER_IGNORE,"Dwell shows a passive household card")
	await _screen("household-hover-normal")
	var prefs=root.get_node("Preferences")
	prefs.set_value("ui_scale",1.1)
	await _steps(90)
	var card_rect:Rect2=peek.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,peek.size)
	print("LARGE UI visible=",peek.visible," viewport=",root.get_visible_rect()," card=",card_rect," raw=",peek.get_global_rect())
	_check(peek.visible and root.get_visible_rect().grow(1.0).encloses(card_rect),"Large interface scale keeps card on-screen")
	await _screen("household-hover-large")
	var member_count:int=Houses.occupants_of_hut(state,0,found).size()
	_key(prefs.get_keybind("interact"))
	await _movie("open",48)
	await _steps(90)
	var drawer:Control=hud._drawer_views.get("COLONY")
	_check(is_instance_valid(drawer) and drawer._home_focus_active and drawer._focused_home==found and hud.blocks_world_input(),"Actual Interact key opens the focused native household drawer")
	if is_instance_valid(drawer) and drawer._home_focus_active:
		_check(drawer.find_children("ResidentPortrait","TextureRect",true,false).size()==member_count,"Only actual assigned residents shown")
		var live_count:=0
		for u in Houses.occupants_of_hut(state,0,found):
			if Portraits._live.has(Portraits.live_portrait_key(u)):
				live_count+=1
		_check(live_count==member_count,"Individual live rendered portraits %d/%d"%[live_count,member_count])
		await _screen("household-drawer-large")
		prefs.set_value("ui_scale",1.0)
		await _steps(20)
		await _screen("household-drawer-normal")
		var back:Button=null
		for btn in drawer.find_children("*","Button",true,false):
			if btn.get_meta("drawer_focus","")=="all_households":
				back=btn
		if _check(is_instance_valid(back),"All households action is keyboard-focusable"):
			back.grab_focus()
			_key(KEY_ENTER)
			await _steps(8)
			_check(not drawer._home_focus_active,"Enter returns to the existing full household directory")
	_key(KEY_ESCAPE)
	await _steps(10)
	if hud.blocks_world_input():
		hud.close_drawer()
	pc.cam_yaw+=180.0
	pc._update_camera(0.0)
	await _movie("look-away",24)
	await _steps(30)
	_check(not peek.visible and Interaction.get_active_interact_target(pc).get("kind","")!="home","Look away hides the card immediately")
	Harness.place_unit(state,pc.leader_unit,target_point)
	var d:Vector3=found.global_position-target_point
	pc.cam_yaw=rad_to_deg(atan2(-d.x,-d.z))
	pc.fp_pitch=0.0
	pc._update_camera(0.0)
	await _steps(20)
	_key(prefs.get_keybind("build_drawer"))
	await _steps(12)
	_check(not peek.visible,"Build modal suppresses the world household card")
	_key(KEY_ESCAPE)
	await _steps(8)
	if pc.is_first_person:
		pc.toggle_first_person()
	pc.cam_distance=5.5
	pc.target_cam_distance=5.5
	pc.cam_pitch=12.0
	pc.camera.make_current()
	pc._update_camera(0.0)
	await _steps(15)
	var point:Vector2=pc.camera.unproject_position(found.global_position+Vector3.UP*1.65)
	var motion:=InputEventMouseMotion.new()
	motion.position=point
	motion.global_position=point
	root.push_input(motion,true)
	await _steps(30)
	var tp:Dictionary=Interaction.get_active_interact_target(pc)
	_check(tp.get("kind","")=="home" and tp.get("target")==found,"Native third-person cursor aim resolves the same home")
	await _screen("household-hover-third-person")


func _repair_probe()->void:
	var units:Array=state.get_faction_units(0,true)
	var first:Node=Harness.find_unit(state,family_pairs[0][0])
	var second:Node=Harness.find_unit(state,family_pairs[0][1])
	if not is_instance_valid(first) or not is_instance_valid(second):
		return
	var home:=Houses.find_hut_at(state,0,first.home_hut_pos)
	var before:Dictionary={}
	for u in units:
		before[str(u.unit_id)]=[u.home_hut_pos,u.bed_slot_index]
	# Legacy duplicate repair uses stable owner IDs, no eviction of the original claimant.
	second.bed_slot_index=first.bed_slot_index
	Houses.assign_bed(state,second)
	_check(first.home_hut_pos==second.home_hut_pos and first.bed_slot_index!=second.bed_slot_index,"Duplicate legacy slot repaired without evicting original family member")
	var displaced:=Houses.occupants_of_hut(state,0,home)
	var outside:Array=units.filter(func(u):return u not in displaced)
	home.take_damage(home.max_hp+1.0,5)
	await _steps(15)
	_check(home.is_destroyed and displaced.all(func(u):return u.home_hut_pos!=home.global_position and not Houses.is_homeless(state,u)),"Native destroyed home rehouses displaced family")
	_check(outside.all(func(u):return before[str(u.unit_id)][0]==u.home_hut_pos and before[str(u.unit_id)][1]==u.bed_slot_index),"Unrelated residents keep their reservations")
