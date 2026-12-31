extends SceneTree
## Opt-in development tool. Starts the real campaign in isolated appdata.
## --capital-mode=cycle|benchmark|preview, --population=30|45|60, --day-seconds=300, --out-dir=...
const Harness = preload("res://scripts/tools/verify_harness.gd")
const Data = preload("res://scripts/core/game_data.gd")
const Design = preload("res://scripts/tools/capital_layout.gd")
const POPS := [30,45,60]
const SEED := 3012
const ROLE_CYCLE := [0,2,3,8,7,0,2,3,4,8,6,7,5,0,1,2,3,8,7,4,6,5,0,2,3,7,8,1,6]
const ROLE_NAMES := ["forager","hunter","lumberjack","stoneknapper","builder_crafter","shaman","trainee","warrior","farmer"]
var state: Node
var out := ""
var mode := "benchmark"
var population := 30
var checks := 0
var failures := 0
var city: Dictionary
var centre := Vector3.ZERO
var camera: Camera3D
var view_label: Label
var housing: Script
var routines: Script
var carry: Script
var samples: Array = []
var frame_ms: Array[float] = []
var phys_ms: Array[float] = []
var process_ms: Array[float] = []
var draw_calls: Array[float] = []
var participants := {"gather":{},"haul":{},"delivery":{},"sleep":{},"social":{},"train":{},"rally":{},"craft":{}}
var delivered := {}
var before_stock := {}
var last_cargo := {}
var visits := {}
var maximum_stalled := 0
var max_target_group := 0
var actual_military: Array = []
var capture_index := 0
var rally_sent := false
var rally_result := ""
var craft_ok := false


func _initialize() -> void:
	call_deferred("_run")


func _arg(name: String, fallback: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(name+"="):
			return arg.substr(name.length()+1)
	return fallback


func _check(ok: bool, message: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
	print("PASS " if ok else "FAIL ",message)
	return ok


func _steps(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	out=_arg("--out-dir","")
	mode=_arg("--capital-mode","benchmark")
	population=int(_arg("--population","30"))
	if not _check(not out.is_empty() and Harness.isolated_user_data() and POPS.has(population) and mode in ["cycle","benchmark","preview"],"Fresh isolated sandbox and valid options"):
		quit(1)
		return
	seed(SEED)
	state=root.get_node("GameState")
	housing=load("res://scripts/core/housing_system.gd")
	routines=load("res://scripts/entities/unit_ai_routines.gd")
	carry=load("res://scripts/entities/carry_load.gd")
	root.add_child(load("res://scenes/main.tscn").instantiate())
	await process_frame
	if not _check(state.start_new_campaign("Preview Chief","Capital Sandbox",Data.Lineage.CRAG_BORN,"crown_ridges",true,SEED),"Actual seeded valley campaign"):
		quit(1)
		return
	for i in 1600:
		await process_frame
		if state.valley_nav != null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():
			break
	if not _check(state.valley_nav.is_ready(),"Valley navigation ready"):
		quit(1)
		return
	state.skip_awakening_guide()
	state.bandit_grace_remaining=10000.0
	# The same background world and loaded roster remain; disable remote
	# settlement directors in this one test to isolate resident workload.
	for key in state.faction_controllers:
		if int(key)!=0:
			state.faction_controllers[key].set_process(false)
	centre=state.valley_layout.camp_position(0)
	centre=state.ground_for_overhaul(centre)
	# The preview never modifies the authored camp map or save file.
	city=Design.build(state,centre)
	var actual_fire := centre
	for row in city.buildings:
		if row.id=="hearth":
			actual_fire=row.pos
	state.factions[0]["is_founded"]=true
	state.factions[0]["camp_position"]=actual_fire
	state.factions[0]["level"]=3
	state.factions[0]["tech_tier"]=1
	for k in ["food","wood","stone","flint","hide","bone","fiber"]:
		state.add_resource(0,k,500.0 if k=="food" else 20.0 if k in ["stone","flint"] else 100.0)
	var leader: Node3D=state.get_faction_leader(0)
	leader.global_position=state.ground_for_overhaul(centre+Vector3(5,0,5))
	state.spatial_index.update_unit(leader)
	_spawn_residents()
	var preview:=Node3D.new()
	preview.name="CapitalReviewPreview"
	root.add_child(preview)
	var segments:int=Design.paths(state,centre,city.occupied,preview)
	_check(city.missed.is_empty(),"All planned gameplay buildings loaded: "+str(city.missed))
	_check(city.buildings.size()==28,"28 fixed gameplay building instances")
	_check(state.get_faction_buildings(0,"SLEEPING_HUT",true).size()==15,"15 sleeping huts / 60 beds at every population")
	_check(city.fixtures.size()==10,"Ten actual gatherable worksite fixtures")
	_check(segments>40,"Readable terrain-following preview path segments")
	_check(state.get_faction_units(0,true).size()==population,"Exact starting resident count including chief")
	_check(city.rally!=Vector3.INF,"Rally ground available")
	var slots := {}
	for u in state.get_faction_units(0,true):
		if housing.assign_bed(state,u):
			var key:=str(u.home_hut_pos)+":"+str(u.bed_slot_index)
			slots[key]=true
	_check(slots.size()==population,"One unique assigned bed slot per resident")
	craft_ok=state.faction_controllers[0].queue_craft("spears")
	_check(craft_ok,"Real crafting-pit order queued")
	before_stock=state.factions[0]["resources"].duplicate(true)
	state.time_of_day=6.0 if mode=="cycle" else 10.0
	state.current_phase=state.get_schedule_phase(state.time_of_day)
	state.day_length_seconds=float(_arg("--day-seconds","300")) if mode=="cycle" else Data.DAY_LENGTH_SECONDS
	_setup_camera(preview)
	if mode=="cycle":
		await _cycle()
	elif mode=="preview":
		await _preview()
	else:
		await _benchmark()
	_write_results(segments)
	print("CAPITAL VERIFICATION checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)


func _spawn_residents() -> void:
	var fc: Node=state.faction_controllers[0]
	var have: int=state.get_faction_units(0,true).size()
	var positions: Array[Vector3]=[]
	for row in range(15):
		for col in range(13):
			var desired:=centre+Vector3((col-6)*1.8,0,(row+2)*1.8)
			var at: Vector3=state.ground_for_overhaul(desired)
			if not city.occupied.any(func(x):return Design.xy(x.pos).distance_to(Design.xy(at)) < float(x.radius)+.7) and state.world_node.footprint_obstruction(at,.55).is_empty():
				positions.append(at)
	if positions.size()<population-have:
		_check(false,"Insufficient clear worker spawn slots")
		return
	for i in range(population-have):
		var role:int=ROLE_CYCLE[i%ROLE_CYCLE.size()]
		var u:Node=fc.spawn_colonist(positions[i],Data.Lineage.CRAG_BORN,i%2,role)
		if role==Data.Role.WARRIOR:
			u.set_role_and_class(role,i%6)
			u.squad_order=Data.SquadOrder.GUARD_BASE


func _setup_camera(parent:Node3D)->void:
	if DisplayServer.get_name()=="headless":
		return
	camera=Camera3D.new()
	parent.add_child(camera)
	camera.global_position=centre+Vector3(46,43,55)
	camera.look_at(centre+Vector3(0,1,-5))
	camera.fov=56.0
	camera.make_current()
	if is_instance_valid(state.hud_controller):
		state.hud_controller.hide()
	var layer:=CanvasLayer.new()
	layer.layer=30
	parent.add_child(layer)
	view_label=Label.new()
	layer.add_child(view_label)
	view_label.position=Vector2(16,12)
	view_label.add_theme_font_size_override("font_size",27)
	view_label.add_theme_color_override("font_color",Color("#fff0cc"))
	view_label.add_theme_color_override("font_shadow_color",Color.BLACK)
	view_label.add_theme_constant_override("shadow_offset_x",2)
	view_label.add_theme_constant_override("shadow_offset_y",2)


func _rally()->void:
	if rally_sent or city.rally==Vector3.INF:
		return
	rally_sent=true
	rally_result=state.combat_command_system.issue_rally(city.rally)
	print("RALLY result=",rally_result)


func _observe()->Dictionary:
	var workers:Array=state.get_faction_units(0,true)
	var counts:Dictionary={}
	var roles:Dictionary={}
	var targets:Dictionary={}
	var sleeping:=0
	var social:=0
	var hauling:=0
	var training:=0
	var stalled:=0
	var stationary_seek:=0
	var rally_count:=0
	var used:Dictionary={}
	var stock:Dictionary=state.factions[0]["resources"]
	for u in workers:
		var id:=str(u.unit_id)
		var role:String=ROLE_NAMES[u.role] if u.role>=0 and u.role<ROLE_NAMES.size() else "other"
		roles[role]=int(roles.get(role,0))+1
		var activity:int=u._work_activity
		counts[str(activity)]=int(counts.get(str(activity),0))+1
		if activity==3:
			participants.craft[id]=true
		if activity==1 and u._is_working_this_frame:
			participants.gather[id]=true
		if activity==8:
			stalled+=1
		var amount:float=u._carry_amount
		var kind:String=u._carry_type
		if amount>0:
			hauling+=1
			participants.haul[id]=true
			last_cargo[id]=[kind,amount]
		elif last_cargo.has(id):
			if carry.handling(u)==carry.SET_DOWN:
				var prev:Array=last_cargo[id]
				delivered[prev[0]]=float(delivered.get(prev[0],0))+float(prev[1])
				participants.delivery[id]=true
			last_cargo.erase(id)
		if u.relax_activity=="RELAX_SLEEP":
			sleeping+=1
			participants.sleep[id]=true
		if u.relax_activity in ["RELAX_TALK","RELAX_LISTEN","RELAX_SIT","RELAX_EAT"]:
			social+=1
			participants.social[id]=true
		if activity==7 and (u.training_xp>0 or u.melee_rank>0 or u.ranged_rank>0):
			training+=1
			participants.train[id]=true
		if city.rally!=Vector3.INF and u.role==Data.Role.WARRIOR and u.global_position.distance_to(city.rally)<8.0:
			rally_count+=1
			participants.rally[id]=true
		if is_instance_valid(u._target_node):
			var key:=str(u._target_node.get_instance_id())
			targets[key]=int(targets.get(key,0))+1
			max_target_group=maxi(max_target_group,targets[key])
		if u.bed_slot_index>=0:
			used[str(u.home_hut_pos)+":"+str(u.bed_slot_index)]=true
		var last:Vector3=visits.get(id,u.global_position)
		if (u.global_position-last).length()<0.1 and activity==1 and not u._is_working_this_frame and amount<=0:
			stationary_seek+=1
		visits[id]=u.global_position
	maximum_stalled=maxi(maximum_stalled,stationary_seek)
	var result={"day":state.day_count,"hour":state.time_of_day,"residents":workers.size(),"roles":roles,"work":counts,"hauling":hauling,"sleeping":sleeping,"social":social,"training":training,"rally":rally_count,"bed_slots":used.size(),"no_gather_target":stalled,"stationary_seek":stationary_seek,"relations":state.social_system.records.size(),"stock":stock.duplicate(true),"deliveries":delivered.duplicate(true)}
	if view_label!=null:
		view_label.text="CAPITAL SANDBOX | %d residents | Day %d, %02d:%02d\n%s  •  Carrying %d   •   Resting %d   •   Training %d" % [workers.size(),state.day_count,int(state.time_of_day),int(fmod(state.time_of_day,1.0)*60.0),mode.to_upper(),hauling,sleeping+social,training]
	return result


func _cycle()->void:
	var start_day:int=state.day_count
	var stop:int=ceili(state.day_length_seconds*60.0)+720
	for i in stop:
		await process_frame
		if i==300:
			_rally()
		if i==2700:
			state.combat_command_system.issue_player_order(Data.SquadOrder.GUARD_BASE)
		if i%60==0:
			var row:=_observe()
			samples.append(row)
			if i%1800==0:
				print("CAPITAL CYCLE ",i," ",JSON.stringify(row))
		if state.day_count>start_day and state.time_of_day>=6.0:
			break
	_check(state.day_count>start_day and state.time_of_day>=6.0,"Completed actual dawn-to-dawn schedule with one midnight")
	_check(participants.gather.size()>0 and participants.haul.size()>0,"Observed actual gather and haul")
	_check(delivered.get("food",0)>0 and delivered.get("wood",0)>0,"Observed food and wood deposits at native set-down")
	_check(delivered.get("stone",0)>0 and delivered.get("flint",0)>0,"Observed stone and flint deposits")
	_check(participants.social.size()>0 and state.social_system.records.size()>0,"Observed leisure and actual social affinity")
	_check(participants.sleep.size()>0,"Observed native SleepLie schedule")
	_check(participants.train.size()>0 and rally_sent and rally_result.is_empty() and participants.rally.size()>0,"Observed actual training and warrior rally")
	_check(participants.craft.size()>0 and state.factions[0]["craft_queue"].is_empty(),"Observed crafting work and completed real crafting queue")


func _benchmark()->void:
	_rally()
	await _steps(300)
	var prev:=Time.get_ticks_usec()
	for i in 600:
		await process_frame
		var now:=Time.get_ticks_usec()
		frame_ms.append((now-prev)/1000.0)
		prev=now
		phys_ms.append(1000.0*Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
		process_ms.append(1000.0*Performance.get_monitor(Performance.TIME_PROCESS))
		draw_calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		if i%30==0:
			samples.append(_observe())
	_check(frame_ms.size()==600,"600 relative frame samples")
	_check(state.get_faction_units(0,true).size()==population,"Resident count maintained during benchmark")
	_check(camera==null or root.get_camera_3d()==camera,"Isolated overview camera owns viewport")
	# Capture is deliberately outside measured samples (JPEG I/O is excluded).
	if camera!=null:
		for i in 360:
			await process_frame
			if i%30==0:
				_observe()
			if i%2==0:
				await RenderingServer.frame_post_draw
				_capture("day")


func _preview()->void:
	for hour in [10.0,19.2,23.1]:
		state.time_of_day=hour
		state.current_phase=state.get_schedule_phase(hour)
		if camera!=null:
			camera.global_position=centre+Vector3(24,18,30) if hour<20 else centre+Vector3(-21,12,-25)
			camera.look_at(centre+Vector3(0,1,-4))
		await _steps(900)
		for i in 360:
			await process_frame
			if i%30==0:samples.append(_observe())
			if i%2==0 and camera!=null:
				await RenderingServer.frame_post_draw
				_capture("day" if hour<18 else "evening" if hour<21 else "night")
	_check(capture_index>=540,"Rendered staged day / evening / night preview")


func _capture(label:String)->void:
	var file:=out.path_join("%s-%05d.jpg"%[label,capture_index])
	var img:=root.get_texture().get_image()
	if img.save_jpg(file,.86)==OK:
		capture_index+=1


func _stat(values:Array[float])->Dictionary:
	if values.is_empty():return {}
	var sorted:=values.duplicate()
	sorted.sort()
	return {"n":sorted.size(),"median":sorted[sorted.size()/2],"p95":sorted[ceili(sorted.size()*.95)-1],"p99":sorted[ceili(sorted.size()*.99)-1],"max":sorted[-1]}


func _write_results(segments:int)->void:
	var result={"mode":mode,"seed":SEED,"population":population,"city":city,"checks":checks,"failures":failures,"path_segments":segments,"rally_result":rally_result,"craft_queued":craft_ok,"initial_stock":before_stock,"final_stock":state.factions[0]["resources"],"participants":participants,"deliveries":delivered,"max_shared_target_group":max_target_group,"max_stationary_seek":maximum_stalled,"samples":samples,"frame_ms":_stat(frame_ms),"physics_ms":_stat(phys_ms),"process_ms":_stat(process_ms),"draw_calls":_stat(draw_calls),"capture_frames":capture_index,"day_seconds":state.day_length_seconds}
	# JSON receives vectors as arrays for data/diagram consumers.
	var file:=FileAccess.open(out.path_join("capital-results.json"),FileAccess.WRITE)
	if file!=null:file.store_string(JSON.stringify(result,"\t"))
