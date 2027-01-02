extends "res://scripts/tools/verify_personal_party_review.gd"
## M3 native pen physics with real movement input. Only fixture positions/building and initial resources are placed.
const Pen=preload("res://scripts/core/modular_pen_review.gd")
const Farming=preload("res://scripts/core/farming_rules.gd")
var held:Dictionary={}
var frames:=0
func _capture_frame()->void:
	if _out.is_empty() or not "--m3-record" in OS.get_cmdline_user_args():return
	await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	img.resize(960,540)
	img.save_jpg(_out.path_join("motion-%05d.jpg"%frames),0.83)
	frames+=1

func _run()->void:
	if not Stroke.isolated_user_data() or not Pen.enabled():quit(1);return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):_out=arg.trim_prefix("--out-dir=")
	_state=root.get_node("GameState")
	_mount()
	await process_frame
	if await _start(false):await _exercise()
	for code in held.keys():Stroke.hold_key(held,code,false)
	_unmount()
	await process_frame
	if _checks<20:_failures+=1
	print("M3 MODULAR PEN ",_checks," checks, ",_failures," failures")
	quit(int(_failures!=0))

func _walk(code:Key,ticks:int)->void:
	Stroke.hold_key(held,code,true)
	for i in ticks:
		Stroke.keep_held_keys(held)
		await physics_frame
		if i%8==0:await _capture_frame()
	Stroke.hold_key(held,code,false)
	await _steps(10)

func _position(pen:Node3D,local:Vector3)->void:
	_place(_leader,pen.to_global(local))
	_leader.velocity=Vector3.ZERO
	_pc.set_first_person(false)
	_pc.cam_yaw=0.0
	_pc._look_needs_resume=false
	_pc._update_camera(0.0)
	await _steps(8)

func _site()->Vector3:
	var start:Vector3=_state.valley_layout.camp_position(0)
	var nav=_state.get_overhaul_navigation()
	for r in [26.0,35.0,45.0,55.0,70.0]:
		for i in 16:
			var pos:Vector3=_state.ground_for_overhaul(start+Vector3(cos(i*TAU/16.0),0,sin(i*TAU/16.0))*r)
			if not load("res://scripts/core/overhaul_ground_motion.gd").placement_message(nav,pos,Pen.half_size(2,2).length(),0.0).is_empty():continue
			if not _state.world_node.footprint_obstruction(pos,Pen.half_size(2,2).length()).is_empty():continue
			return pos
	return Vector3.INF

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
	var center:=_site()
	if not _check(center.is_finite(),"Dry clear full modular site found"):return
	var fc:Node=_state.faction_controllers[0]
	_state.factions[0].is_founded=true
	_state.factions[0].camp_position=center+Vector3.LEFT*25
	_state.factions[0].level=9
	var resources:Dictionary=_state.factions[0].resources
	resources.food=150;resources.wood=60;resources.stone=35
	var pen:Node3D=fc.spawn_building("ANIMAL_PEN",center,0.0,true)
	await _steps(10)
	if not _check(Pen.applies(pen) and is_instance_valid(pen.get_node_or_null("ModularPen")),"Native modular pen exists with actual physical fences"):return
	_check(Pen.half_for(pen)==Vector2(6,6) and not pen.pen_review_gate_open,"Starter 12m x12m, closed gate")
	var cap:int=Pen.capacity(pen,0)
	var nav=_state.get_overhaul_navigation()
	_check(not nav.has_pen_clearance(center,center+Vector3.BACK*10),"Closed gate blocks analytic direct route")
	_check(not nav.has_pen_clearance(center,center+Vector3.RIGHT*10),"Fence blocks analytic direct route")
	await _position(pen,Vector3(0,0,9))
	await _walk(KEY_W,130)
	var gate_z:float=pen.to_local(_leader.global_position).z
	print("M3 WALK GATE z=",gate_z)
	_check(gate_z>=6.0 and gate_z<8.5,"On-foot native movement stops at closed gate")
	await _shot("m3-closed-gate")
	await _position(pen,Vector3(9,0,0))
	await _walk(KEY_A,130)
	var wall_x:float=pen.to_local(_leader.global_position).x
	print("M3 WALK WALL x=",wall_x)
	_check(wall_x>=6.0 and wall_x<8.5,"On-foot native movement stops at solid fence")
	await _position(pen,Vector3(0,0,8.2))
	_check(Pen.toggle_gate(_state,pen) and pen.pen_review_gate_open,"Local gate opens through native authority")
	await _steps(5)
	_check(nav.has_pen_clearance(center,center+Vector3.BACK*10),"Open gate has precise route clearance")
	await _walk(KEY_W,130)
	var in_z:float=pen.to_local(_leader.global_position).z
	print("M3 WALK OPEN z=",in_z)
	_check(in_z<5.5 and in_z>-6.0,"Actual on-foot gate traversal enters interior")
	# Start at occupied gate threshold only to check denial, not as traversal evidence.
	await _position(pen,Vector3(0,0,6))
	_check(not Pen.toggle_gate(_state,pen),"Occupied gate refuses close")
	await _position(pen,Vector3(0,0,8.2))
	# Actual native tame from exterior, then observe route through open gate.
	var boar:Node3D=_state.world_node._spawn_animal("BOAR",_state.ground_for_overhaul(pen.to_global(Vector3(0,0,8.5))))
	_state.spatial_index.update_wildlife(boar)
	seed(1)
	var start_food:float=resources.food
	var attempts:=0
	for i in range(5):
		attempts+=1
		if boar.attempt_tame(_leader):break
		await _steps(365)
		boar.global_position=_state.ground_for_overhaul(pen.to_global(Vector3(0,0,8.5)))
		_state.spatial_index.update_wildlife(boar)
	if not _check(boar.owner_faction==0 and resources.food==start_food-attempts*Farming.TAME_COST,"Actual native paid tame assigns modular pen"):return
	# Clear player from the animal's intended route; no traversal teleport.
	await _position(pen,Vector3(3.0,0,9.0))
	print("M3 TAME NAV direct=",nav.can_traverse(boar.global_position,pen.global_position)," exact=",nav.has_pen_clearance(boar.global_position,pen.global_position)," velocity=",boar.velocity)
	for i in range(900):
		await physics_frame
		if Pen.contains(pen,boar.global_position,-0.35):break
	print("M3 TAME ARRIVAL local=",pen.to_local(boar.global_position))
	if not _check(Pen.contains(pen,boar.global_position,-0.35),"Native tamed animal walks through open gate, not a teleport"):return
	await _shot("m3-boar-arrival")
	# A second species uses the same gate and native paid tame.
	var deer:Node3D=_state.world_node._spawn_animal("DEER",_state.ground_for_overhaul(pen.to_global(Vector3(0,0,8.5))))
	_state.spatial_index.update_wildlife(deer)
	seed(1)
	start_food=resources.food;attempts=0
	for i in range(5):
		attempts+=1
		if deer.attempt_tame(_leader):break
		await _steps(365)
		deer.global_position=_state.ground_for_overhaul(pen.to_global(Vector3(0,0,8.5)))
		_state.spatial_index.update_wildlife(deer)
	if not _check(deer.owner_faction==0 and resources.food==start_food-attempts*Farming.TAME_COST,"Native deer paid tame uses same pen"):return
	var busy_review:bool="--whole-day-busy-pen-review" in OS.get_cmdline_user_args()
	if busy_review:await _position(pen,Vector3(3.0,0,8.0))
	for i in range(900):
		await physics_frame
		if i%8==0:await _capture_frame()
		if Pen.contains(pen,deer.global_position,-0.35):break
	if not _check(Pen.contains(pen,deer.global_position,-0.35),"Native deer walks through opening"):return
	if busy_review:
		var staged_wood:float=resources.wood;var staged_stone:float=resources.stone
		var occupied:bool=Pen.occupied_gate(_state,pen)
		print("BUSY native deer threshold ",pen.to_local(deer.global_position)," boar=",pen.to_local(boar.global_position)," reason=",Pen.expansion_refusal(_state,pen,"width"))
		_check(occupied and not Pen.expand(_state,pen,"width") and Pen.half_for(pen)==Vector2(6,6) and resources.wood==staged_wood and resources.stone==staged_stone,"Actual entering livestock denies expansion before payment")
	await _shot("m3-deer-arrival")
	# Let both native animals clear the threshold before testing a closed gate.
	for i in range(900):
		await physics_frame
		if Pen.contains(pen,deer.global_position,-2.0) and Pen.contains(pen,boar.global_position,-2.0):break
	if not _check(Pen.contains(pen,deer.global_position,-2.0) and Pen.contains(pen,boar.global_position,-2.0),"Both animals continue naturally into the pen and clear gate"):return
	for i in range(Farming.MOUNT_TRAINING):pen._feed_and_breed()
	if not _check(boar.can_mount(0),"Native trained adult boar available for ride"):return
	await _position(pen,pen.to_local(boar.global_position)+Vector3.RIGHT*0.7)
	# Existing native interaction mount (not a direct teleport as traversal proof); eligibility checked above.
	_pc._mount_livestock(boar)
	await _steps(6)
	_check(_pc.is_mounted() and boar.rider_unit_id==_leader.unit_id,"Native boar mounted with same identity")
	# Move on foot/mount through actual existing controls from fixture starting point.
	await _position(pen,Vector3(0,0,3))
	boar.sync_ridden_transform(_leader,Vector3.ZERO,0.0)
	await _steps(5)
	if not _check(Pen.toggle_gate(_state,pen) and not pen.pen_review_gate_open,"Clear gate can close while mounted player inside"):return
	await _walk(KEY_S,140)
	var mount_gate:float=pen.to_local(_leader.global_position).z
	print("M3 MOUNT GATE z=",mount_gate," rider_gap=",_leader.global_position.distance_to(boar.global_position))
	_check(mount_gate<4.62 and mount_gate>3.5 and _leader.global_position.distance_to(boar.global_position)<0.15,"Mounted native movement stops at closed gate without desync")
	await _shot("m3-mounted-closed")
	await _position(pen,Vector3(3,0,0))
	boar.sync_ridden_transform(_leader,Vector3.ZERO,0.0)
	await _steps(5)
	await _walk(KEY_D,140)
	var mount_wall:float=pen.to_local(_leader.global_position).x
	print("M3 MOUNT WALL x=",mount_wall)
	_check(mount_wall<4.62 and mount_wall>3.5 and _leader.global_position.distance_to(boar.global_position)<0.15,"Mounted native movement stops at solid side fence")
	await _position(pen,Vector3(0,0,3))
	boar.sync_ridden_transform(_leader,Vector3.ZERO,0.0)
	await _steps(5)
	if busy_review:
		var initial_gate_reason:=Pen.gate_refusal(_state,pen)
		print("BUSY reopening initial reason=",initial_gate_reason," boar=",pen.to_local(boar.global_position)," deer=",pen.to_local(deer.global_position))
		if not initial_gate_reason.is_empty():
			_check(not Pen.toggle_gate(_state,pen) and not pen.pen_review_gate_open,"Busy gate refusal leaves old geometry")
			for i in 1800:
				await physics_frame
				if Pen.gate_refusal(_state,pen).is_empty():break
			print("BUSY reopening after natural clearance reason=",Pen.gate_refusal(_state,pen))
	if not _check(Pen.toggle_gate(_state,pen) and pen.pen_review_gate_open,"Mounted chief can open safe entrance"):return
	await _walk(KEY_S,130)
	var mounted_out:float=pen.to_local(_leader.global_position).z
	print("M3 MOUNT OPEN z=",mounted_out)
	_check(mounted_out>6.5 and _leader.global_position.distance_to(boar.global_position)<0.15,"Native mounted gate crossing, same animal and rider")
	await _shot("m3-mounted-open")
	_pc.dismount_from(boar)
	await _position(pen,Vector3(-2.5,0,-2.5))
	for i in range(1800):
		await physics_frame
		if i%300==0:print("M3 RETURN i=",i," boar=",pen.to_local(boar.global_position)," deer=",pen.to_local(deer.global_position)," gate=",Pen.occupied_gate(_state,pen)," direct=",nav.can_traverse(boar.global_position,pen.global_position)," velocity=",boar.velocity)
		if Pen.contains(pen,boar.global_position,-2.0) and not Pen.occupied_gate(_state,pen):break
	if not _check(Pen.contains(pen,boar.global_position,-2.0) and not Pen.occupied_gate(_state,pen),"Returned boar has naturally cleared threshold before expansion"):return
	var pre_wood:float=resources.wood;var pre_stone:float=resources.stone
	var uid:int=boar.livestock_id
	var reason:=Pen.expansion_refusal(_state,pen,"width")
	var observed_reason:=reason
	if busy_review and not reason.is_empty():
		_check(not Pen.expand(_state,pen,"width") and resources.wood==pre_wood and resources.stone==pre_stone and Pen.half_for(pen)==Vector2(6,6),"Busy perimeter refuses without paying")
	for i in range(1800):
		if reason.is_empty():break
		if reason not in ["An actor is too close to the new perimeter.","Clear the gate before expansion."]:break
		await physics_frame
		reason=Pen.expansion_refusal(_state,pen,"width")
	print("M3 EXPANSION REFUSAL initial=",observed_reason," final=",reason)
	if not _check(Pen.expand(_state,pen,"width"),"Native pen expands width through paid candidate action"):return
	_check(Pen.half_for(pen)==Vector2(8,6) and Pen.capacity(pen,0)==cap+3 and resources.wood==pre_wood-10 and resources.stone==pre_stone-2,"16x12 modular expansion, exact materials and capacity")
	_check(boar.livestock_id==uid and boar.pen_position.is_equal_approx(pen.global_position),"Expansion preserves actual livestock and pen identity")
	await _shot("m3-expanded")
	var blocker:Node3D=fc.spawn_building("STORAGE_PIT",pen.to_global(Vector3(0,0,-10)),0.0,true)
	_check(not Pen.expand(_state,pen,"length") and Pen.half_for(pen)==Vector2(8,6),"Obstructed expansion refuses without changing module")
	if busy_review:_check(resources.wood==pre_wood-10 and resources.stone==pre_stone-2,"Obstruction failure does not charge")
	# Remove only our own test obstruction via native building destruction; test full 16x16.
	blocker._destroy(0)
	await _steps(5)
	for i in range(1800):
		if Pen.expansion_refusal(_state,pen,"length").is_empty():break
		await physics_frame
	if not _check(Pen.expand(_state,pen,"length") and Pen.half_for(pen)==Vector2(8,8) and Pen.capacity(pen,0)==cap+6,"Second axis expansion gives 16x16 and 12 base places"):return
	if busy_review:
		_check(resources.wood==pre_wood-20 and resources.stone==pre_stone-4,"Actual busy herd expansion charges each axis exactly once")
		_check(pen.get_herd().size()==2 and boar in pen.get_herd() and deer in pen.get_herd(),"Both original captured animals remain in same pen")
	await _shot("m3-full")
	_check(_state.save_game("user://m3-pen.json"),"Native modular pen save")
	_unmount();await process_frame;_mount();await process_frame
	if not _check(_state.load_game("user://m3-pen.json"),"Native cold Continue modular pen"):return
	await _steps(12)
	var pens:Array=_state.get_faction_buildings(0,"ANIMAL_PEN",true)
	var restored:Node3D
	for p in pens:
		if Pen.applies(p):restored=p;break
	if not _check(is_instance_valid(restored),"Restored explicit geometry"):return
	_check(Pen.half_for(restored)==Vector2(8,8) and restored.pen_review_gate_open and Pen.capacity(restored,0)==cap+6,"Size, gate and capacity survive Continue")
	_check(restored.get_herd().filter(func(a):return a.livestock_id==uid).size()==1,"No duplicate herd identity after Continue")
	if busy_review:_check(restored.get_herd().size()==2,"Both actual captured animals survive native reload")
